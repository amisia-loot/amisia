-- Amisia and the sessions of the loot council addon over its addon messages (F-281, spec
-- docs/specs/2026-12-08-probe-und-fremde-loot-addons.md, parts D and E; DECISIONS D-209). Its format: a
-- command and a list of arguments, packed by ForeignWire.lua (text serializer, raw deflate, the channel
-- encoding, cut into parts of 255 bytes). Its lead is whoever it computes itself: the master looter, without
-- master loot the group leader (ns.IsLootBossName says the same).
-- As a raider (D): from that lead, "mldb" (buttons, timeout), "lootTable" and "reroll" (the items, each a
-- session; isRoll: a /roll 1-100), "awarded" (session, winner) and "session_end"; each item becomes a row of
-- the roll window (RollWindow.lua) with the lead's buttons and Passen; a click sends "response" (session,
-- { response = index | "PASS" }), a roll also "roll" (name, value, sessions), the end of the time "TIMEOUT";
-- "lootAck" tells the lead this client has the items (its council sees it as installed).
-- As the lead (E), only as master looter or leader: an own round sends "mldb" and a "lootTable" of one item
-- (a roll round: isRoll; a need/greed round: the buttons Bedarf and Gier), its end "session_end", the award of
-- its item a "history" entry; their "response" (pass, need, greed) and "roll" come back into the round.
-- Never its version check, never "StartHandleLoot" (its raiders would pass on group loot), never a council.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

-- its prefix and its folder (C_AddOns.IsAddOnLoaded: the lead's own copy sends itself); D-05 exception, D-209
local PREFIX, ADDON_NAME = "RCLC", "RCLootCouncil"
local MAX_JOIN = 20
local MAX_ITEMS = 10           -- items read from one loot table
local SHOWN = 3                -- rows the roll window shows of one session
local MAX_TEXT = 40            -- characters of a button text
local REQUEST_GAP = 5          -- seconds between answers to the same request
local ITEM_WAIT = 10
local ROLL_RANGE = { MS = { min = 1, max = 100 } }

local joins, nJoins = {}, 0
local mldbOf = {}              -- lower lead -> { labels = { texts }, timeout = n }
local answeredAt = {}          -- request kind -> GetTime()
local warned = false           -- "only the leader or the master looter" said once per session
local sessionOf = {}           -- lower lead -> number of its running session: an older one's clocks and items fall
local pendingOf = {}           -- lower lead -> { sender, items } the window could not show yet

local inPvP = ns.InPvPInstance

local function enabled() return ns.Get("rolls.foreignCouncil") ~= false end

local function ownCopy()
    local f = C_AddOns and C_AddOns.IsAddOnLoaded or _G.IsAddOnLoaded
    if type(f) ~= "function" then return false end
    local ok, loaded = pcall(f, ADDON_NAME)
    return ok and ns.Plain(loaded) == true
end

local function groupChan()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
    return nil
end

local function clean(s, max)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", ""):gsub("%c", " ")
    local out, n = {}, 0
    for ch in s:gmatch("[%z\1-\127\192-\253][\128-\191]*") do
        n = n + 1
        if n > (max or MAX_TEXT) then break end
        out[n] = ch
    end
    s = table.concat(out):match("^%s*(.-)%s*$")
    return s ~= "" and s or nil
end

local function send(command, data, chan, target)
    chan = chan or groupChan()
    if not chan then return nil end
    local parts = ns.Wire.PackAce(command, data or {})
    if not parts then return nil end
    return ns.CommSendForeign(PREFIX, parts, chan, target, { ttl = 30 })
end

-- The sender in its group spelling when it is the lead of the group (master looter, else leader); nil otherwise.
local function lootBoss(sender)
    if not IsInGroup() or inPvP() then return nil end
    local name = ns.TrustName and ns.TrustName(sender) or ns.FullName(sender)
    if not name or not ns.InMyGroup(name) then return nil end
    if not (ns.IsLootBossName and ns.IsLootBossName(name)) then return nil end
    return name
end

-- A value of a mldb table under its plain or its short key ("|8" buttons, "|11" responses, "|12" timeout,
-- "|14" default, "|5" numButtons, "|15" text).
local SHORT = { buttons = "|8", responses = "|11", timeout = "|12", default = "|14", numButtons = "|5", text = "|15" }
local function field(t, key)
    if type(t) ~= "table" then return nil end
    local v = t[key]
    if v == nil then v = t[SHORT[key]] end
    return v
end

---------------------------------------------------------------------------
-- As a raider
---------------------------------------------------------------------------
-- The default buttons when the lead's mldb leaves them unchanged.
local function defaultLabels() return { L["Bedarf"], L["Gier"], L["Kleines Upgrade"] } end

local function readMldb(m, name)
    if type(m) ~= "table" then return end
    local labels = defaultLabels()
    local def = field(field(m, "buttons"), "default")
    local n = tonumber(field(def, "numButtons"))
    if type(def) == "table" then
        for i = 1, 10 do
            local b = def[i]
            local text = clean(field(b, "text"))
            if text then labels[i] = text end
        end
    end
    if n then
        n = math.max(1, math.min(10, math.floor(n)))
        for i = #labels, n + 1, -1 do labels[i] = nil end
    end
    local timeout = tonumber(field(m, "timeout"))
    -- amisia: the lead is an Amisia lead whose raiders with Amisia have the round from WS already
    mldbOf[name:lower()] = { labels = labels, timeout = timeout and math.max(5, math.min(120, math.floor(timeout))) or nil,
                             amisia = m.amisia and true or nil }
end

local function sessionKey(name, ses) return ("c:%s:%d"):format(name:lower(), ses) end

local function sendLootAck(sessions)
    local response, roll = {}, {}
    for _, e in ipairs(sessions) do
        if e.isRoll then roll[e.ses] = "?" end
    end
    local ilvl = _G.GetAverageItemLevel and math.floor(tonumber(ns.Plain((select(2, _G.GetAverageItemLevel())))) or 0) or 0
    send("lootAck", { 0, ilvl, { gear1 = {}, gear2 = {}, diff = {}, response = response, roll = next(roll) and roll or nil } })
end

local showItem

-- The next item of lead name's session the window could not show yet (after an answer).
local function showNext(name)
    local p = pendingOf[name:lower()]
    local e = p and table.remove(p.items, 1)
    if not e then pendingOf[name:lower()] = nil return end
    showItem(name, p.sender, e, p.arrived)
end

-- One item of the lead's table as a row of the roll window.
showItem = function(name, sender, e, arrived)
    local lead = mldbOf[name:lower()] or { labels = defaultLabels() }
    local labels = {}
    for i = 1, math.min(4, #lead.labels) do labels[i] = lead.labels[i] end
    local secs = lead.timeout or 60
    local key = sessionKey(name, e.ses)
    local ses = e.ses
    local s = { link = e.link, secs = secs, addon = "rclc", key = key, keep = true, reroll = e.reroll }
    if e.isRoll then
        s.ranges = { MS = { label = L["Würfeln"], min = ROLL_RANGE.MS.min, max = ROLL_RANGE.MS.max } }
        s.onRolled = function(r, value)
            if send("roll", { ns.UnitFullName("player") or UnitName("player"), value, { ses } }) then
                r.councilAnswered = true
                showNext(name)
            end
        end
    else
        s.art, s.options = "C", labels
    end
    s.answerFn = function(r, what)
        local answer = what == "P" and "PASS" or tonumber(what)
        if not answer then return nil end
        local ok, why = send("response", { ses, { response = answer } })
        if ok then
            r.councilAnswered = true
            showNext(name)
        end
        return ok, why
    end
    local r = ns.RollWindowForeign and ns.RollWindowForeign(s, name, sender, arrived)
    if r and not r.councilAnswered then
        -- no answer before the time ends: the lead sees "TIMEOUT", as from its own window; never for a row
        -- the window had to let go (it could not be answered), for an older session or an older clock
        local low, clock = name:lower(), {}
        local session = sessionOf[low]
        r.councilClock = clock
        C_Timer.After(math.max(0, r.endsAt - GetTime()), function()
            if r.councilClock == clock and sessionOf[low] == session
                and not r.councilAnswered and r.choice == nil and not r.done and not r.dropped then
                r.councilAnswered = true
                send("response", { ses, { response = "TIMEOUT" } })
            end
        end)
    end
end

-- The lead's items: { { ses, link, isRoll } }; items the client does not have yet wait up to ITEM_WAIT.
local function onTable(list, name, sender, reroll)
    if type(list) ~= "table" then return end
    local lead = mldbOf[name:lower()]
    if lead and lead.amisia then return end
    local items = {}
    for i = 1, math.min(#list, MAX_ITEMS) do
        local e = list[i]
        if type(e) == "table" then
            local str = e.string
            local ses = reroll and tonumber(e.session) or i
            local id = type(str) == "string" and tonumber(str:match("^(%d+)"))
            if e.amisia then return end
            if id and ses then items[#items + 1] = { ses = math.floor(ses), item = "item:" .. str, isRoll = e.isRoll == true, reroll = reroll or nil } end
        end
    end
    if #items == 0 then return end
    local arrived = GetTime()
    local low = name:lower()
    if not reroll then
        sessionOf[low] = (sessionOf[low] or 0) + 1
        pendingOf[low] = nil
    end
    local session = sessionOf[low]
    local function go()
        if sessionOf[low] ~= session then return true end
        for _, e in ipairs(items) do
            if not e.link then
                local _, link = ns.ItemInfo(e.item)
                e.link = ns.Plain(link)
            end
            if not e.link then return false end
        end
        sendLootAck(items)
        -- the first sessions on top: shown last, as the window puts a new row first
        for i = math.min(#items, SHOWN), 1, -1 do showItem(name, sender, items[i], arrived) end
        if #items > SHOWN then
            ns.msg(L["%s hat %d Items zur Wahl gestellt; das Würfel-Fenster zeigt die ersten %d, die übrigen beantwortest du nach diesen."]:format(name, #items, SHOWN))
            local rest = {}
            for i = SHOWN + 1, #items do rest[#rest + 1] = items[i] end
            pendingOf[name:lower()] = { sender = sender, items = rest, arrived = arrived }
        end
        return true
    end
    if go() then return end
    for _, e in ipairs(items) do
        local id = tonumber(e.item:match("item:(%d+)"))
        if id and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    local ticker
    ticker = C_Timer.NewTicker(0.5, function()
        if not enabled() then ticker:Cancel() return end
        local ok, done = pcall(go)
        if not ok then ns.ReportError(done) end
        if not ok or done then ticker:Cancel() end
    end, ITEM_WAIT * 2)
end

---------------------------------------------------------------------------
-- As the lead
---------------------------------------------------------------------------
local NEED_COLOR, GREED_COLOR = { 0, 1, 0, 1 }, { 1, 0.5, 0, 1 }

local function mldbOfRound(r)
    local m = { timeout = r.seconds, autoGroupLoot = false, amisia = true }
    if r.mode == "pr" then
        m.buttons = { default = { numButtons = 2, { text = L["Bedarf"] }, { text = L["Gier"] } } }
        m.responses = { default = { { text = L["Bedarf"], color = NEED_COLOR, sort = 1 },
                                    { text = L["Gier"], color = GREED_COLOR, sort = 2 } } }
    end
    return m
end

-- Whether this client leads for the other addon's raiders now; says once why not.
local function leading()
    if not enabled() or ownCopy() or not groupChan() then return false end
    if not ns.CommForeign(PREFIX, true) then return false end
    if not (ns.NeedCanAsk and ns.NeedCanAsk()) then return false end
    local me = ns.UnitFullName("player")
    if not (me and ns.IsLootBossName and ns.IsLootBossName(me)) then
        if not warned then
            warned = true
            ns.msg(L["RCLootCouncil-Raider bekommen die Runde nicht: nur Leiter oder Plündermeister."])
        end
        return false
    end
    return true
end

-- Rolls.lua: an own round started (never a practice or watched round). A bid round does not go out.
function ns.CouncilRoundStarted(r)
    -- a tie-break is only for the tied: the other addon would open it for everyone
    if r.mode == "bid" or r.only or not leading() then return end
    local str = type(r.link) == "string" and r.link:match("|Hitem:([^|]+)|h")
    if not str then return end
    str = str:gsub(":+$", "")
    local entry = { string = str, amisia = true }
    if not r.mode then entry.isRoll = true end
    if not send("mldb", { mldbOfRound(r) }) then return end
    if send("lootTable", { { entry } }) then
        r.councilSent = true
    end
end

function ns.CouncilRoundEnded(r)
    if not r.councilSent or r.councilEnded then return end
    r.councilEnded = true
    send("session_end", {})
end

-- Awards.lua: the award of an own round's item goes into the other addon's loot history of its raiders.
function ns.CouncilAwarded(a)
    if not a or a.to ~= "player" or not enabled() then return end
    local round
    for _, r in ipairs(ns.RoundsOf and ns.RoundsOf(a.item) or {}) do
        if r.councilSent then round = r break end
    end
    if not round or not leading() then return end
    local _, class = ns.InGroup(a.name)
    local kind = a.kind == "OS" and L["Offspec"] or (a.kind == "SR" and L["Reserviert"]) or L["Mainspec"]
    local t = (GetServerTime and GetServerTime()) or time()
    local instance, _, difficulty, _, _, _, _, mapID = GetInstanceInfo()
    send("history", { a.name, { lootWon = round.link, date = date("%Y/%m/%d", t), time = date("%H:%M:%S", t),
        instance = ns.Plain(instance), boss = "Amisia", response = kind, responseID = a.kind == "OS" and 2 or 1,
        color = a.kind == "OS" and GREED_COLOR or NEED_COLOR, class = class, isAwardReason = false,
        difficultyID = ns.Plain(difficulty), mapID = ns.Plain(mapID), groupSize = GetNumGroupMembers and GetNumGroupMembers() or nil,
        id = ("%d-%s"):format(t, a.id) } })
end

-- A raider's answer to the own round: a pass, need or greed (a need/greed round), a roll (a roll round).
local function onAnswer(command, data, name, sender)
    local r = ns.CurrentRoll and ns.CurrentRoll()
    if not r or r.done or not r.councilSent then return end
    if command == "response" then
        local res = type(data[2]) == "table" and data[2].response
        if tonumber(data[1]) ~= 1 then return end
        r.passed = r.passed or {}
        if res == "PASS" or res == "TIMEOUT" then
            if res == "PASS" then r.passed[name] = true end
            if r.mode == "pr" and res == "PASS" and ns.PointsChatWord then ns.PointsChatWord("pass", sender, "", "WHISPER", name) end
        elseif r.mode == "pr" and (res == 1 or res == 2) and ns.PointsChatWord then
            r.passed[name] = nil
            ns.PointsChatWord(res == 1 and "need" or "greed", sender, "", "WHISPER", name)
        end
        if ns.OnRollChanged then ns.OnRollChanged(r) end
    elseif command == "roll" and not r.mode then
        -- "-": the raider passed in its roll window
        if data[2] == "-" then
            r.passed = r.passed or {}
            r.passed[name] = true
            if ns.OnRollChanged then ns.OnRollChanged(r) end
            return
        end
        local value = tonumber(data[2])
        if value and value >= 1 and value <= 100 and value % 1 == 0 and ns.CouncilRoll then ns.CouncilRoll(r, name, value) end
    end
end

-- A raider's request for the own lead data: answered again, at most every REQUEST_GAP seconds.
local function onRequest(command)
    local r = ns.CurrentRoll and ns.CurrentRoll()
    if not r or r.done or not r.councilSent then return end
    local t = GetTime()
    if answeredAt[command] and t - answeredAt[command] < REQUEST_GAP then return end
    answeredAt[command] = t
    if command == "MLdb_request" then
        send("mldb", { mldbOfRound(r) })
    elseif command == "council_request" then
        send("council", { {} })
    end
end

---------------------------------------------------------------------------
-- Incoming
---------------------------------------------------------------------------
local LEAD_ONLY = { mldb = true, lootTable = true, reroll = true, awarded = true, session_end = true }

local function handler(text, chan, sender)
    if not enabled() or not IsInGroup() then return end
    -- only the own group is read: nothing is joined or unpacked for anyone else
    local from = ns.TrustName and ns.TrustName(sender) or ns.FullName(sender)
    if not from or not ns.InMyGroup(from) then return end
    local whole
    whole, nJoins = ns.Wire.JoinFrom(joins, nJoins, MAX_JOIN, tostring(chan) .. ":" .. sender:lower(), text)
    if not whole then return end
    local command, data = ns.Wire.UnpackAce(whole)
    if type(command) ~= "string" or type(data) ~= "table" then return end
    if LEAD_ONLY[command] then
        if chan == "WHISPER" or ownCopy() then return end
        local name = lootBoss(sender)
        if not name then return end
        if command == "mldb" then
            readMldb(data[1], name)
        elseif command == "lootTable" then
            if ns.Get("rollwin.enabled") and ns.Get("rollwin.foreign") then onTable(data[1], name, sender, false) end
        elseif command == "reroll" then
            if ns.Get("rollwin.enabled") and ns.Get("rollwin.foreign") then onTable(data[1], name, sender, true) end
        elseif command == "awarded" then
            local ses, winner = tonumber(data[1]), ns.FullName(data[2])
            if ses and winner and ns.RollWindowForeignWinner then ns.RollWindowForeignWinner(name, nil, winner, sessionKey(name, ses)) end
        elseif command == "session_end" then
            local low = name:lower()
            pendingOf[low], sessionOf[low] = nil, (sessionOf[low] or 0) + 1
            if ns.RollWindowForeignSessionEnd then ns.RollWindowForeignSessionEnd(name) end
        end
        return
    end
    -- answers and requests to the own lead: from a member of the own group
    if command == "response" or command == "roll" or command == "MLdb_request" or command == "council_request" then
        if not IsInGroup() or inPvP() then return end
        local name = ns.TrustName and ns.TrustName(sender) or ns.FullName(sender)
        if not name or not ns.InMyGroup(name) then return end
        if command == "response" or command == "roll" then onAnswer(command, data, name, sender) else onRequest(command) end
    end
end

local function apply() ns.CommForeign(PREFIX, enabled(), handler) end
ns.OnEvent("PLAYER_LOGIN", apply)
ns.Listen("SETTING", function(path) if path == "rolls.foreignCouncil" then apply() end end)  -- l10n-ok: a setting key
end)
