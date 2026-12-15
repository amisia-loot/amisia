-- Amisia and the roll rounds of the other roll addon over its addon messages (F-280, spec
-- docs/specs/2026-12-08-probe-und-fremde-loot-addons.md, parts B and C; DECISIONS D-209, which widens D-44).
-- Its format: a table { a = action, b = content } packed by ForeignWire.lua (serialized, raw deflate, the
-- channel encoding, cut into parts of 255 bytes). Amisia reads and writes three actions only:
--   10 start  { item = "item:<id>", time = seconds, note, SupportedRolls = { { label, min, max, priority, isOS, plusOne } } }
--   11 stop   (no content; from the starter)
--   35 award  { { op = 1, Award = { checksum, itemLink, awardedTo, timestamp, winnerClass, OS } } | { op = 3, checksum } }
-- Reading (B): a start from the master looter (without master loot the leader) of the own group opens the
-- roll window (RollWindow.lua) with the round's own ranges, the loot lead's Amisia watches it (Rolls.lua);
-- the same round seen in the chat (RollWatch.lua) is one round. No officer rank is needed: the window only
-- offers a /roll. Writing (C): the loot lead's own roll round goes out as a start, its end as a stop, and an
-- award of its item (Awards.lua) as an award, a deleted award as op 3 with the same checksum. Never a
-- version, a sender name or any other action; nothing when the lead runs that addon itself (it sends).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

-- its prefix and its folder (C_AddOns.IsAddOnLoaded: the lead's own copy sends itself); D-05 exception, D-209
local PREFIX, ADDON_NAME = "GargulComm2", "Gargul"
local START, STOP, AWARD = 10, 11, 35
local GAP = 0.5                -- at most two starts a second per sender
local MAX_JOIN = 20            -- senders with an unfinished message at once
local ITEM_WAIT = 10           -- seconds an unknown item may take to load
local NOTE_MAX = 60
local MAX_RANGE = 1000000
local MAX_AWARDS = 25          -- award entries read from one message

local joins, nJoins = {}, 0    -- channel and lower sender -> the join state of an unfinished message
local lastStart = {}           -- lower sender -> GetTime()
local startSeq = {}            -- lower sender -> number of its newest start (an older one still loading falls)
local sentChecksum = {}        -- own award id -> checksum sent

local inPvP = ns.InPvPInstance

local function enabled() return ns.Get("rolls.foreignRoll") ~= false end

local function ownCopy()
    local f = C_AddOns and C_AddOns.IsAddOnLoaded or _G.IsAddOnLoaded
    if type(f) ~= "function" then return false end
    local ok, loaded = pcall(f, ADDON_NAME)
    return ok and ns.Plain(loaded) == true
end

-- Whether the other addon's own master looter over group loot runs on this client (F-301): its raiders and
-- its master looter roll by themselves then, so GroupLoot.lua keeps its hands off.
function ns.ForeignMasterRuns()
    local g = rawget(_G, ADDON_NAME)
    local box = type(g) == "table" and rawget(g, ADDON_NAME .. "MasterLoot")
    local mode = type(box) == "table" and box.Mode
    if type(mode) ~= "table" or type(mode.isActive) ~= "function" then return false end
    local ok, on = pcall(mode.isActive, mode)
    return ok and on == true
end

---------------------------------------------------------------------------
-- The same keys (D-209 Nachtrag, user 2026-12-15): the other addon starts its own round, award or disenchant on the
-- clicks Amisia uses too, so one click starts both. Once a session, in the officer view, a chat line names the keys
-- it shares with Amisia's switched-on clicks and where they are turned off there. Read from its settings, never set.
---------------------------------------------------------------------------
local SHARED_KEYS = {
    { path = "ShortcutKeys.rollOffOrAuction", value = "ALT_CLICK", own = { "rolls.altClick", "rolls.bagClick" }, label = L["Alt-Klick (Würfeln)"] },
    { path = "ShortcutKeys.rollOff", value = "ALT_CLICK", own = { "rolls.altClick", "rolls.bagClick" }, label = L["Alt-Klick (Würfeln)"] },
    { path = "ShortcutKeys.award", value = "ALT_SHIFT_CLICK", own = { "awards.modClick" }, label = L["Alt+Shift-Klick (Vergeben)"] },
    { path = "ShortcutKeys.disenchant", value = "CTRL_SHIFT_CLICK", own = { "awards.deClick" }, label = L["Strg+Shift-Klick (Entzaubern)"] },
}

-- The keys both use now: { label, ... } (each once), {} when none or the other addon is not there.
function ns.ForeignKeyClashes()
    local out, seen = {}, {}
    if not ownCopy() then return out end
    local g = rawget(_G, ADDON_NAME)
    local st = type(g) == "table" and rawget(g, "Settings")
    if type(st) ~= "table" or type(st.get) ~= "function" then return out end
    for _, k in ipairs(SHARED_KEYS) do
        local ok, v = pcall(st.get, st, k.path)
        local mine = false
        for _, key in ipairs(k.own) do mine = mine or ns.Get(key) ~= false end
        if ok and v == k.value and mine and not seen[k.label] then
            seen[k.label] = true
            out[#out + 1] = k.label
        end
    end
    return out
end

local keysSaid = false
local function sayKeys()
    if keysSaid or not ns.IsOfficerView() then return end
    local clash = ns.ForeignKeyClashes()
    if #clash == 0 then return end
    keysSaid = true
    ns.msg(L["%s nutzt dieselben Tasten wie Amisia: %s. Ein Klick startet dann beide. Abschalten dort: /gl, Settings, Shortcut Keys, auf \"Disabled\" stellen (oder in Amisia: Einstellungen, Roll-Runden und Vergaben)."]
        :format(ADDON_NAME, table.concat(clash, ", ")))
end
ns.ForeignKeysSay = sayKeys

local keysDue = false
local function sayKeysSoon(wait)
    if keysSaid or keysDue then return end
    keysDue = true
    C_Timer.After(wait, function()
        keysDue = false
        local ok, err = pcall(sayKeys)
        if not ok then ns.ReportError(err) end
    end)
end
ns.OnEvent("PLAYER_LOGIN", function() sayKeysSoon(15) end)
-- in a group again (the officer view may have come with it)
ns.OnEvent("GROUP_ROSTER_UPDATE", function() if IsInGroup() then sayKeysSoon(5) end end)

local function groupChan()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
    return nil
end

-- A note: no codes, no bars, at most 60 characters (UTF-8 kept whole); nil when empty.
local function cleanNote(s)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", ""):gsub("%c", " ")
    local out, n = {}, 0
    for ch in s:gmatch("[%z\1-\127\192-\253][\128-\191]*") do
        n = n + 1
        if n > NOTE_MAX then break end
        out[n] = ch
    end
    s = table.concat(out):match("^%s*(.-)%s*$")
    return s ~= "" and s or nil
end

-- The ranges of a start: { MS = { label, min, max }, OS = { ... } } (the first range without and the first
-- with the offspec flag), nil when it has none Amisia can offer.
local function rangesOf(list)
    if type(list) ~= "table" then return nil end
    local out
    for i = 1, math.min(#list, 10) do
        local e = list[i]
        if type(e) == "table" then
            local label, lo, hi, os = e[1], tonumber(e[2]), tonumber(e[3]), e[5] == true
            if lo and hi and lo >= 0 and hi > lo and hi <= MAX_RANGE and lo % 1 == 0 and hi % 1 == 0 then
                local kind = os and "OS" or "MS"
                out = out or {}
                if not out[kind] then
                    out[kind] = { label = cleanNote(type(label) == "string" and label or nil) or kind, min = lo, max = hi }
                end
            end
        end
    end
    return out
end

-- The sender in its group spelling when it is the master looter (without master loot the leader) of the
-- own group; nil otherwise.
local function lootBoss(sender)
    if not IsInGroup() or inPvP() then return nil end
    local name = ns.TrustName and ns.TrustName(sender) or ns.FullName(sender)
    if not name or not ns.InMyGroup(name) then return nil end
    if not (ns.IsLootBossName and ns.IsLootBossName(name)) then return nil end
    return name
end

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------
local function linkOf(itemString)
    local _, link = ns.ItemInfo(itemString)
    return ns.Plain(link)
end

local function onStart(b, sender, name)
    if type(b) ~= "table" or type(b.item) ~= "string" then return end
    -- a round an Amisia lead sent out for the other addon's raiders: Amisia raiders have it from WS already
    if b.amisia then return end
    local id = tonumber(b.item:match("^item:(%d+)"))
    local secs = tonumber(b.time)
    if not id or not secs then return end
    local key = sender:lower()
    local t = GetTime()
    if lastStart[key] and t - lastStart[key] < GAP then return end
    lastStart[key] = t
    local seq = (startSeq[key] or 0) + 1
    startSeq[key] = seq
    local s = { item = id, secs = math.max(5, math.min(120, math.floor(secs))), note = cleanNote(b.note),
                ranges = rangesOf(b.SupportedRolls), via = "comm" }
    local itemString = "item:" .. id
    local function go(arrived)
        if startSeq[key] ~= seq or not enabled() then return true end
        s.link = linkOf(itemString)
        if not s.link then return false end
        -- the time the item took to load is gone from the round
        s.secs = math.max(5, s.secs - math.floor(GetTime() - arrived))
        if ns.ForeignRollStarted then ns.ForeignRollStarted(s, name, sender, arrived) end
        return true
    end
    if go(t) then return end
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    local ticker
    ticker = C_Timer.NewTicker(0.5, function()
        local ok, done = pcall(go, t)
        if not ok then ns.ReportError(done) end
        if not ok or done then ticker:Cancel() end
    end, ITEM_WAIT * 2)
end

local function onAward(b, name)
    if type(b) ~= "table" then return end
    for i = 1, math.min(#b, MAX_AWARDS) do
        local m = b[i]
        local a = type(m) == "table" and tonumber(m.op) == 1 and type(m.Award) == "table" and m.Award
        if a and type(a.awardedTo) == "string" and type(a.itemLink) == "string" then
            local id = tonumber(a.itemLink:match("item:(%d+)"))
            local winner = ns.FullName(a.awardedTo)
            if id and winner and ns.RollWindowForeignWinner then ns.RollWindowForeignWinner(name, id, winner) end
        end
    end
end

local function handler(text, chan, sender)
    if not enabled() or chan == "WHISPER" then return end
    local whole
    whole, nJoins = ns.Wire.JoinFrom(joins, nJoins, MAX_JOIN, chan .. ":" .. sender:lower(), text)
    if not whole then return end
    -- only three actions matter, and only from the loot lead: everything else is left unread
    local name = lootBoss(sender)
    if not name then return end
    local msg = ns.Wire.UnpackSerial(whole)
    if type(msg) ~= "table" then return end
    local a = tonumber(msg.a)
    if a == START then
        onStart(msg.b, sender, name)
    elseif a == STOP then
        -- a start whose item still loads is over as well
        local key = sender:lower()
        startSeq[key] = (startSeq[key] or 0) + 1
        if ns.ForeignRollStopped then ns.ForeignRollStopped(name) end
    elseif a == AWARD then
        onAward(msg.b, name)
    end
end

---------------------------------------------------------------------------
-- Writing: the loot lead's own rounds and awards
---------------------------------------------------------------------------
-- "item:19019" from a link: its item part without the empty fields at the end.
local function itemString(link)
    local s = type(link) == "string" and link:match("|H(item:[^|]+)|h")
    if not s then return nil end
    return (s:gsub(":+$", ""))
end

-- ttl: how long it may wait in the queue (a start held by the boss fight lockdown must not open a window
-- for a round that is over)
local function send(content, ttl)
    local chan = groupChan()
    if not chan then return nil end
    local parts = ns.Wire.PackSerial(content)
    if not parts then return nil end
    return ns.CommSendForeign(PREFIX, parts, chan, nil, { ttl = ttl or 30 })
end

-- Whether this client sends for its rounds now: switched on, the prefix taken, the lead's own copy of the
-- other addon not loaded, the verified loot lead of its group (the checks of WS).
local function sending()
    return enabled() and ns.CommForeign(PREFIX, true, handler) and not ownCopy()
        and ns.NeedCanAsk and ns.NeedCanAsk() and groupChan() ~= nil
end

-- Rolls.lua: an own roll round started (never a practice or watched round). A points round (bids,
-- need/greed) is not a roll, and a tie-break is only for the tied (the other addon would open it for
-- everyone): they do not go out.
function ns.RollAddonRoundStarted(r)
    if r.mode or r.only or not sending() then return end
    local item = itemString(r.link)
    if not item then return end
    local ok = send({ a = START, b = { item = item, time = r.seconds, note = "Amisia", amisia = 1,
        SupportedRolls = { { "MS", 1, 100, 2, false, false }, { "OS", 1, 99, 3, true, false } } } },
        math.min(r.seconds, 5))
    if ok then r.rollAddonSent = true end
end

-- Rolls.lua: the round ended. Only an early end (Stopp) goes out: at its full time the other addon's
-- raiders have ended it themselves, and a late stop would make them say that none runs.
function ns.RollAddonRoundEnded(r)
    if not r.rollAddonSent or r.rollAddonStopped then return end
    r.rollAddonStopped = true
    if time() < (r.started or 0) + (r.seconds or 0) - 1 then send({ a = STOP }, 3) end
end

local CLASS_NUMBER = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }

-- Awards.lua: award a of the running recording. It goes out when an own round of its item was sent.
function ns.RollAddonAwarded(a)
    if not a or a.to ~= "player" or not enabled() then return end
    local round
    for _, r in ipairs(ns.RoundsOf and ns.RoundsOf(a.item) or {}) do
        if r.rollAddonSent then round = r break end
    end
    if not round or not sending() then return end
    local item = itemString(round.link)
    if not item then return end
    local checksum = ("AM%s%06d"):format(a.id, a.item % 1000000)
    local _, class = ns.InGroup(a.name)
    local ok = send({ a = AWARD, b = { { op = 1, Award = { checksum = checksum, itemLink = item, awardedTo = a.name,
        timestamp = (GetServerTime and GetServerTime()) or time(), winnerClass = CLASS_NUMBER[class or ""],
        OS = a.kind == "OS" or nil } } } })
    if ok then sentChecksum[a.id] = checksum end
end

-- Awards.lua: an award with this id was deleted: one that went out is taken back.
function ns.RollAddonAwardGone(id)
    local checksum = id and sentChecksum[id]
    if not checksum then return end
    sentChecksum[id] = nil
    if sending() then send({ a = AWARD, b = { { op = 3, checksum = checksum } } }) end
end

-- the prefix is taken while the switch is on (and before the first group message arrives)
local function apply() ns.CommForeign(PREFIX, enabled(), handler) end
ns.OnEvent("PLAYER_LOGIN", apply)
ns.Listen("SETTING", function(path) if path == "rolls.foreignRoll" then apply() end end)  -- l10n-ok: a setting key
end)
