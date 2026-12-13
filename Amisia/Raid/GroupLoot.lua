-- The master looter over group loot (F-301, D-226, spec docs/specs/2026-12-13-pluendermeister-gruppenbeute.md;
-- Forever only, where the client's own master loot leaves out some items): the loot of the chosen
-- qualities lands with one officer although the raid loots as a group. The master looter's client needs on
-- each such item, every raider who said yes passes by itself; the rest goes as always: a round from the
-- bags (F-299), the award, the trade.
--
-- The master looter starts it in the own portrait's menu, on the page Rolls or with /amisia beute start:
-- in an own raid, as its leader or assistant with an officer rank, under group loot (the leader's client
-- offers to switch). His window (GroupLootWindow.lua) lists who takes part; his chat names who rolled
-- although the item was his. A raider is asked once per raid and master looter, also after a new start;
-- the button "Automatisch passen: an" or the portrait's menu switches it off and on again.
--
-- What Amisia clicks: at a raider only "pass", never need or greed, and only after a yes; at the master
-- looter need, else greed, and only once somebody takes part. Never for a legendary item, a quest item, a
-- recipe or a pet, never for one the client does not let it read. A raider does not pass while the master
-- looter is offline or out of sight: the item would stay on the corpse for anyone.
--
-- Messages (Core/Comm.lua):
--   GL <run id> <R|E> <qualities 2-4|-> <start epoch>   the master looter -> RAID: at the start, every 60 s, soon
--      after somebody joined, at the end (E); WHISPER as the answer to GW
--   GA <run id> <Y|N|X|P>   a raider -> the master looter WHISPER: yes, no, switched off, asked just now
--   GW <run id>   a raider -> the master looter WHISPER after a /reload: does it still run?
-- Trust: GL only from a verified officer who is the raid's leader or assistant by the own roster; a running
-- one stays until it ends, its master looter leaves or says nothing for 5 minutes (the chat lockdown of a
-- boss fight does not count). Two started at once: the older one stays.
--
-- AmisiaDB.groupLoot = { run = { id, at, q = "34", seen, who = { [name] = Y|N|X|P } } (the own one),
--                        said = { from, a = Y|N|X, t, id, at, q } (the answer of this raid) }
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W = ns.W

local GL = {}
ns.GroupLoot = GL

local PASS, NEED, GREED = 0, 1, 2   -- RollOnLoot's numbers
local QUALITIES = { 2, 3, 4 }       -- never a legendary item
local DELAY = 0.2                   -- s after START_LOOT_ROLL: the client's own frame stands then
local BEAT = 60                     -- s between two GL
local SILENT = 300                  -- s without a GL until a raider rolls again
local WATCH = 30                    -- s between two looks at whether it still runs
local JOINED = 5                    -- s after a join until the next GL
local ASK_GAP = 30                  -- s between two questions at a raider
local KEEP = 12 * 3600              -- an answer and a run are for one raid night
local AWAY = 15 * 60                -- a run whose client was away longer is over
local LOGIN = 10                    -- s after the login until the group counts as read
local SWITCH = 5                    -- s the client has to switch the loot method
local BAG_LOW, BAG_GAP = 3, 60      -- free slots that warn, s between two warnings
local LOOK_EVERY, LOOK_FOR = 5, 120 -- the look at a roll's result
local CLASS_RECIPE, CLASS_QUEST, CLASS_MISC, SUB_PET = 9, 12, 15, 2
local LM = _G.Enum and Enum.LootMethod or {}
local GROUP, NBG = LM.Group or 3, LM.Needbeforegreed or 4

local run                  -- the own run: AmisiaDB.groupLoot.run
local ses                  -- a raider's view of the running one: { id, from, at, q, heard, a }
local lastAsk = -1e9
local started = 0          -- GetTime() of the login or /reload
local waiting = {}         -- rollID -> link: an own click the client may still refuse
local needed = {}          -- rollID -> roll type: an own need that may ask back (binds when picked up)
local bagAt = -1e9
local told = {}            -- what is said once per run
local sign

local function now() return GetTime() end
local function me() return ns.UnitFullName("player") end
local function fire() ns.FireSoon("GROUPLOOT") end

local function db()
    AmisiaDB.groupLoot = type(AmisiaDB.groupLoot) == "table" and AmisiaDB.groupLoot or {}
    return AmisiaDB.groupLoot
end

---------------------------------------------------------------------------
-- The raid as the client tells it
---------------------------------------------------------------------------
-- { name, rank = 0|1|2, online, unit } of a name in the own raid, or nil.
local function member(name)
    if not name or not ns.HomeRaid() then return nil end
    for i = 1, GetNumGroupMembers() or 0 do
        local raw, rank, _, _, _, _, _, online = GetRaidRosterInfo(i)
        local n = ns.FullName(ns.Plain(raw))
        if n and ns.SameNameInGroup(n, name) then
            return { name = n, rank = tonumber(ns.Plain(rank)) or 0, online = ns.Plain(online) ~= false, unit = "raid" .. i }
        end
    end
    return nil
end

-- Whether the raid loots as a group: true, false, or nil when the client does not say.
local function groupMethod()
    local ok, method = ns.LootMethod()
    if not ok or type(method) ~= "number" then return nil end
    return method == GROUP or method == NBG
end

local function threshold()
    local api = _G.C_PartyInfo
    local get = type(api) == "table" and api.GetLootThreshold or _G.GetLootThreshold
    if type(get) ~= "function" then return nil end
    local ok, q = pcall(get)
    return ok and tonumber(ns.Plain(q)) or nil
end

-- The same mode of another loot addon on this client (ForeignRoll.lua): two would click on one roll.
local function foreignRuns() return ns.ForeignMasterRuns ~= nil and ns.ForeignMasterRuns() end

-- The qualities as their digits ("34"), from the settings.
local function chosen()
    local s = ""
    for _, q in ipairs(QUALITIES) do
        if ns.Get("grouploot.q" .. q) then s = s .. q end
    end
    return s
end
local function covers(q, quality) return type(q) == "string" and q:find(tostring(quality), 1, true) ~= nil end

function GL.QualityName(q) return L[({ [2] = ns.N_("Grün"), [3] = ns.N_("Blau"), [4] = ns.N_("Episch") })[q]] end
function GL.QualityText(q)
    local out = {}
    for _, x in ipairs(QUALITIES) do
        if covers(q, x) then out[#out + 1] = GL.QualityName(x) end
    end
    return table.concat(out, ", ")
end

---------------------------------------------------------------------------
-- Who leads
---------------------------------------------------------------------------
-- Whether the running one of another still counts: heard lately, its master looter in the raid.
local function live()
    if not ses then return false end
    if ns.CommHeld and ns.CommHeld() then ses.heard = now() end
    return now() - ses.heard <= SILENT and ns.InMyGroup(ses.from)
end

-- Looks every WATCH seconds while another's runs: a long boss fight is no silence, also when the first
-- look after it comes with the loot; a silent one takes the sign from the screen.
local watching
local function watch()
    watching = nil
    if not ses then return end
    live()
    GL.SyncSign()
    watching = true
    C_Timer.After(WATCH, watch)
end
watch = ns.Perf.Wrap("Timer GroupLoot raider", watch)

function GL.Running() return run ~= nil end
function GL.Session() return live() and ses or nil end

-- The master looter over group loot: the own name, another's, or nil. The loot lead's clicks, the
-- announcement and the roll window follow it (LootAnnounce.lua, Need.lua).
function GL.Master()
    if not ns.HomeRaid() then return nil end
    if run then return me() end
    return live() and ses.from or nil
end

-- Whether this client may start one: true, or false and the reason.
function GL.CanStart()
    if not ns.HomeRaid() then return false, L["Den Plündermeister gibt es nur im Schlachtzug."] end
    if not ns.IsOfficerView() then return false, L["Nur in der Offiziersansicht."] end
    if not ns.SelfIsOfficer() then return false, L["Nur mit Offiziersrang in der Gilde: Die Raider nehmen es sonst nicht an."] end
    local m = member(me())
    if not m or m.rank < 1 then return false, L["Nur als Schlachtzugsleiter oder Assistent."] end
    if not (ns.CommReady and ns.CommReady()) then return false, L["Addon-Nachrichten sind aus oder nicht verfügbar."] end
    if type(_G.RollOnLoot) ~= "function" or type(_G.GetLootRollItemInfo) ~= "function" then
        return false, L["Dieser Client hat keine Gruppenwürfe."]
    end
    if foreignRuns() then return false, L["Ein anderes Loot-Addon macht das gerade schon. Bitte erst dort beenden."] end
    if live() then return false, L["%s ist schon Plündermeister."]:format(ses.from) end
    if chosen() == "" then return false, L["Bitte erst eine Qualität wählen."] end
    return true
end

---------------------------------------------------------------------------
-- The master looter: start, heartbeat, end
---------------------------------------------------------------------------
local function send(state, target)
    if not run then return end
    ns.CommSend("GL", { run.id, state, run.q ~= "" and run.q or "-", tostring(run.at) }, target and "WHISPER" or "RAID", target,
        { key = not target and "GL" or nil, ttl = state == "E" and 1800 or BEAT })
end

local beatArmed, joinArmed
local function beat()
    beatArmed = nil
    if not run then return end
    run.seen = math.floor(time())
    send("R")
    beatArmed = true
    C_Timer.After(BEAT, beat)
end
beat = ns.Perf.Wrap("Timer GroupLoot", beat)

-- Ends the own run. why: said in the chat; quiet: the raid was left, nobody to tell.
local function finish(why, quiet)
    if not run then return end
    if not quiet then send("E") end
    run, told = nil, {}
    db().run = nil
    ns.msg(why and L["Plündermeister beendet: %s"]:format(why) or L["Plündermeister beendet. Jeder würfelt wieder selbst."])
    fire()
end

local function begin()
    local ok, why = GL.CanStart()
    if not ok then ns.msg(why) return end
    if run then return end
    local t = math.floor(time())
    run = { id = ("%04x"):format(math.random(0, 65535)), at = t, seen = t, q = chosen(), who = {} }
    db().run, told = run, {}
    ses, db().said = nil, nil
    GL.SyncSign()
    send("R")
    if not beatArmed then
        beatArmed = true
        C_Timer.After(BEAT, beat)
    end
    ns.msg(L["Du bist Plündermeister für %s. Die Raider mit Amisia werden gefragt, ob sie automatisch passen. Deine Beute verteilst du mit Alt-Klick in den Taschen."]
        :format(GL.QualityText(run.q)))
    local th = threshold()
    if th and th > tonumber(run.q:sub(1, 1)) then
        ns.msg(L["Achtung: Das Spiel lässt erst ab einer höheren Qualität würfeln. Stell die Beuteschwelle im Porträt-Menü auf %s."]
            :format(GL.QualityName(tonumber(run.q:sub(1, 1)))))
    end
    if GL.Window then GL.Window.Show() end
    fire()
end

-- The leader's client switches the raid to group loot and starts once the client says so.
local function switch()
    if InCombatLockdown() then ns.msg(L["Die Plünderart lässt sich im Kampf nicht ändern."]) return end
    local api = _G.C_PartyInfo
    if type(api) == "table" and type(api.SetLootMethod) == "function" then pcall(api.SetLootMethod, GROUP)
    elseif type(_G.SetLootMethod) == "function" then pcall(_G.SetLootMethod, "group") end
    local tries = 0
    local function look()
        tries = tries + 1
        if groupMethod() ~= false then return begin() end
        if tries >= SWITCH then ns.msg(L["Die Plünderart steht noch nicht auf \"Plündern als Gruppe\", nicht gestartet."]) return end
        C_Timer.After(1, look)
    end
    C_Timer.After(1, look)
end

function GL.Start()
    if run then
        if GL.Window then GL.Window.Show() end
        return
    end
    local ok, why = GL.CanStart()
    if not ok then ns.msg(why) return end
    if groupMethod() ~= false then return begin() end
    local m = member(me())
    if m and m.rank == 2 then
        W.Confirm(L["Plündermeister starten"], L["Dafür muss der Schlachtzug auf \"Plündern als Gruppe\" stehen. Umstellen und starten?"],
            L["Umstellen"], switch)
    else
        ns.msg(L["Der Schlachtzugsleiter muss die Beute erst auf \"Plündern als Gruppe\" stellen."])
    end
end

function GL.Stop() finish() end

-- The qualities changed while it runs: the raiders learn it at once.
local function qualitiesChanged()
    if not run then return end
    run.q = chosen()
    send("R")
    fire()
end

-- The raid as the master looter's list: { { name, class, s = state, text, good } }, the missing ones first.
-- s: Y takes part, N said no, X switched it off, P asked, "-" Amisia without an answer, "0" no Amisia, "off" offline.
local ORDER = { ["0"] = 1, ["-"] = 2, N = 3, X = 4, P = 5, off = 6, Y = 7 }
local STATE = { Y = ns.N_("passt automatisch"), N = ns.N_("abgelehnt"), X = ns.N_("ausgeschaltet"), P = ns.N_("gefragt, noch keine Antwort"),
    ["-"] = ns.N_("keine Antwort (Amisia zu alt?)"), ["0"] = ns.N_("kein Amisia"), off = ns.N_("offline") }
function GL.Rows()
    local out, yes = {}, 0
    if not run then return out, yes end
    local has, own = {}, me()
    for _, e in ipairs(ns.VersionSeen and ns.VersionSeen() or {}) do has[e.name:lower()] = true end
    for i = 1, GetNumGroupMembers() or 0 do
        local raw, _, _, _, _, class, _, online = GetRaidRosterInfo(i)
        local n = ns.FullName(ns.Plain(raw))
        if n and not ns.SameName(n, own) then
            local s = run.who[n] or (has[n:lower()] and "-") or "0"
            if ns.Plain(online) == false then s = "off" end
            if s == "Y" then yes = yes + 1 end
            out[#out + 1] = { name = n, class = ns.Plain(class), s = s, text = L[STATE[s]] }
        end
    end
    table.sort(out, function(a, b)
        if a.s ~= b.s then return ORDER[a.s] < ORDER[b.s] end
        return a.name:lower() < b.name:lower()
    end)
    return out, yes
end

local function anyYes()
    for name, a in pairs(run.who) do
        if a == "Y" and ns.InMyGroup(name) then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- The raider: the question, the answer, the sign on the screen
---------------------------------------------------------------------------
local function answer(a)
    if ses then ns.CommSend("GA", { ses.id, a }, "WHISPER", ses.from, { key = "GA", ttl = 600 }) end
end

local function keepSaid()
    if not ses or not ses.a then return end
    db().said = { from = ses.from, a = ses.a, t = math.floor(time()), id = ses.id, at = ses.at, q = ses.q }
end

function GL.SyncSign()
    local show = not run and live() and ses.a == "Y"
    if show and not sign then
        sign = W.Button(UIParent, L["Automatisch passen: an"], 170, function() GL.SetPassing(false) end)
        sign:SetPoint("TOP", UIParent, "TOP", 0, -140)
        sign:SetMovable(true)
        sign:SetClampedToScreen(true)
        sign:RegisterForDrag("LeftButton")
        sign:SetScript("OnDragStart", sign.StartMoving)
        sign:SetScript("OnDragStop", sign.StopMovingOrSizing)
        W.FitChip(sign, 170)
        W.Tooltip(sign, L["Automatisch passen: an"],
            L["Der Plündermeister sammelt die Beute ein und verteilt sie. Ein Klick beendet das Passen für dich, Ziehen verschiebt den Knopf."])
        GL.sign = sign
    end
    if sign then sign:SetShown(show and true or false) end
end

-- The raider's own switch: the sign, the portrait's menu, /amisia beute an and aus.
function GL.SetPassing(on)
    if run or not live() then ns.msg(L["Gerade gibt es keinen Plündermeister."]) return end
    ses.a = on and "Y" or "X"
    keepSaid()
    answer(ses.a)
    GL.SyncSign()
    ns.msg((on and L["Amisia passt für dich bei der Beute von %s."] or L["Amisia passt nicht mehr für dich. Du würfelst selbst, %s sieht das."]):format(ses.from))
    fire()
end

local function ask()
    local s = ses
    local function reply(a)
        if ses ~= s or s.a then return end
        s.a = a
        keepSaid()
        answer(a)
        GL.SyncSign()
        if a == "Y" then
            ns.msg(L["Amisia passt für dich bei der Beute von %s. Ende: Klick auf den Knopf oben."]:format(s.from))
        else
            ns.msg(L["Du würfelst selbst. Doch mitmachen: Rechtsklick auf dein Porträt, \"Amisia: Automatisch passen\"."])
        end
    end
    answer("P")
    local wait = math.max(0, lastAsk + ASK_GAP - now())
    C_Timer.After(wait, function()
        W.AfterCombat(function()
            if ses ~= s or s.a or not live() then return end
            lastAsk = now()
            W.Confirm(L["Plündermeister"],
                L["%s verteilt die Beute: %s. Soll Amisia dafür automatisch für dich passen? Legendäre Items, Rezepte und Questitems würfelst du weiter selbst. Gilt für diesen Raid, jederzeit abschaltbar."]
                    :format(s.from, GL.QualityText(s.q)),
                L["Ja"], function() reply("Y") end, function() reply("N") end, L["Nein"])
        end)
    end)
end

local function ended(silent)
    if not ses then return end
    local passed, from = ses.a == "Y", ses.from
    ses = nil
    GL.SyncSign()
    if passed and not silent then ns.msg(L["%s ist nicht mehr Plündermeister. Du würfelst wieder selbst."]:format(from)) end
    fire()
end

-- An accepted GL from name.
local function heard(name, f)
    local id, state, q, at = f[1], f[2], f[3] == "-" and "" or f[3], tonumber(f[4]) or 0
    if run then
        if state ~= "R" then return end
        -- two at once: the older start stays, at the same second the first name
        if at < run.at or (at == run.at and name:lower() < me():lower()) then
            finish(L["%s ist schon Plündermeister."]:format(name))
        else
            send("R")
            return
        end
    end
    if state == "E" then
        if ses and ses.id == id and ns.SameName(ses.from, name) then ended() end
        return
    end
    if ses and not ns.SameName(ses.from, name) and live() and (ses.at < at or (ses.at == at and ses.from:lower() < name:lower())) then return end
    if ses and ses.id == id and ns.SameName(ses.from, name) then
        ses.heard, ses.q = now(), q
        GL.SyncSign()
        return
    end
    ses = { id = id, from = name, at = at, q = q, heard = now() }
    if not watching then watch() end
    local said = db().said
    if type(said) == "table" and ns.SameName(said.from, name) and time() - said.t < KEEP then
        ses.a = said.a
    elseif ns.Get("grouploot.ask") == "no" then
        ses.a = "N"
    end
    if ses.a then
        keepSaid()
        answer(ses.a)
        GL.SyncSign()
    else
        ask()
    end
    fire()
end

ns.CommOn("GL", function(sender, f, chan)
    if chan ~= "RAID" and chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name or ns.SameName(name, me()) or not ns.HomeRaid() then return end
    -- the end of the known one counts also from a master looter who has just lost his assist
    if f[2] == "E" and ses and ses.id == f[1] and ns.SameName(ses.from, name) then return heard(name, f) end
    ns.TrustWait(name, "officer", function(ok)
        local m = ok and member(name)
        if m and m.rank >= 1 then heard(name, f) end
    end)
end)

ns.CommOn("GA", function(sender, f, chan)
    if chan ~= "WHISPER" or not run or f[1] ~= run.id then return end
    local m = member(ns.TrustName(sender))
    if not m then return end
    local before = run.who[m.name]
    run.who[m.name] = f[2]
    if f[2] == "X" and before == "Y" then ns.msg(L["%s passt nicht mehr automatisch."]:format(m.name)) end
    fire()
end)

ns.CommOn("GW", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    local m = member(ns.TrustName(sender))
    if not m then return end
    if run then
        send("R", sender)
    else
        ns.CommSend("GL", { f[1], "E", "-", "0" }, "WHISPER", sender)
    end
end)

---------------------------------------------------------------------------
-- The rolls
---------------------------------------------------------------------------
-- Takes the client's roll frame of a roll away: a click from code does not always close it. clicked: not
-- when the client refused the click meanwhile (blocked below), the player needs the frame then.
local function hideFrame(rollID, clicked)
    C_Timer.After(0, function()
        if clicked and not waiting[rollID] then return end
        for i = 1, tonumber(rawget(_G, "NUM_GROUP_LOOT_FRAMES")) or 4 do
            local f = rawget(_G, "GroupLootFrame" .. i)
            if type(f) == "table" and f.rollID == rollID and f:IsShown() then
                local box, remove = rawget(_G, "GroupLootContainer"), rawget(_G, "GroupLootContainer_RemoveFrame")
                if not (box and type(remove) == "function" and pcall(remove, box, f)) then f:Hide() end
            end
        end
    end)
end

-- The item of a roll: { id, link, q, need, greed }; nil when the client does not let it be read; false for
-- one that everybody rolls for himself (legendary, quest item, recipe, pet).
local function itemOf(rollID)
    local ok, link = pcall(_G.GetLootRollItemLink, rollID)
    link = ok and ns.Plain(link) or nil
    local id = ns.ItemID(link)
    local ok2, _, _, _, q, _, need, greed = pcall(_G.GetLootRollItemInfo, rollID)
    q = ok2 and tonumber(ns.Plain(q)) or ns.LinkQuality(link)
    if not id or not q then return nil end
    local ok3, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, id)
    class, sub = ok3 and ns.Plain(class) or nil, ok3 and ns.Plain(sub) or nil
    if class == CLASS_QUEST or class == CLASS_RECIPE or (class == CLASS_MISC and sub == SUB_PET) then return false end
    return { id = id, link = link, q = q, need = ok2 and ns.Plain(need) and true or false, greed = ok2 and ns.Plain(greed) and true or false }
end

-- Clicks on a roll; false when the call failed.
local function click(rollID, kind, link)
    waiting[rollID] = link
    C_Timer.After(3, function() waiting[rollID] = nil end)
    if not pcall(_G.RollOnLoot, rollID, kind) then
        waiting[rollID] = nil
        ns.msg(L["Das Würfeln ging nicht: %s. Bitte selbst klicken."]:format(link))
        return false
    end
    hideFrame(rollID, true)
    return true
end

local function blocked(addon)
    if not next(waiting) or ns.Plain(addon) ~= ADDON then return end
    for id, link in pairs(waiting) do
        waiting[id], needed[id] = nil, nil
        ns.msg(L["Das Spiel hat Amisias Klick blockiert: %s. Bitte selbst klicken."]:format(link))
    end
end
ns.OnEvent("ADDON_ACTION_BLOCKED", blocked)
ns.OnEvent("ADDON_ACTION_FORBIDDEN", blocked)

-- Who rolled on an item of the master looter although it was his, once the roll is over (GroupRolls.lua).
local function look(rollID, link, till)
    if not run then return end
    local e = ns.GroupRolls and ns.GroupRolls.EntryOf(rollID)
    if (not e or not e.done or e.wait) and now() < till then
        C_Timer.After(LOOK_EVERY, function() look(rollID, link, till) end)
        return
    end
    if not e then return end
    local own, names = me(), {}
    for name, p in pairs(e.by) do
        if p.c and p.c ~= "P" and not ns.SameName(name, own) then
            names[#names + 1] = ("%s (%s)"):format(name, ns.GroupRolls.ChoiceText(p.c))
        end
    end
    table.sort(names)
    if #names > 0 then ns.msg(L["%s: nicht gepasst haben %s."]:format(link, table.concat(names, ", "))) end
    if e.win and ns.SameName(e.win, own) and not told.won and ns.Get("rolls.bagClick") then
        told.won = true
        ns.msg(L["%s gehört dir. Alt-Klick darauf in den Taschen startet die Runde."]:format(link))
    end
end

local function masterRoll(rollID, rollTime)
    local it = itemOf(rollID)
    if it == false or (it and not covers(run.q, it.q)) then return end
    if not it then
        ns.msg(L["Ein Item war nicht lesbar. Bitte selbst auf Bedarf klicken."])
        return
    end
    if not anyYes() then
        if not told.alone then
            told.alone = true
            ns.msg(L["Noch macht niemand mit, darum würfelt Amisia nicht für dich."])
        end
        return
    end
    local free = ns.FreeBagSlots and ns.FreeBagSlots()
    if free and free <= BAG_LOW and now() - bagAt >= BAG_GAP then
        bagAt = now()
        ns.msg(L["Nur noch %d freie Taschenplätze. Du bekommst gerade die ganze Beute."]:format(free))
    end
    local kind = it.need and NEED or it.greed and GREED or nil
    if not kind then
        ns.msg(L["Du kannst auf %s nicht würfeln. Die Raider passen trotzdem, das Item bleibt im Leichnam."]:format(it.link))
        return
    end
    needed[rollID] = kind
    if not click(rollID, kind, it.link) then needed[rollID] = nil end
    local secs = tonumber(ns.Plain(rollTime)) or 60000
    secs = secs >= 1000 and secs / 1000 or secs
    C_Timer.After(LOOK_EVERY, function() look(rollID, it.link, now() + secs + LOOK_FOR) end)
end

local function raiderRoll(rollID)
    if not live() or ses.a ~= "Y" then return end
    local it = itemOf(rollID)
    if it == false or (it and not covers(ses.q, it.q)) then return end
    if not it then
        ns.msg(L["Ein Item war nicht lesbar, Amisia hat nicht gepasst. Bitte selbst klicken."])
        return
    end
    -- nobody would need it: it would stay on the corpse for whoever comes first
    local m = member(ses.from)
    local why = not m and L["nicht im Raid"] or not m.online and L["offline"] or nil
    if not why then
        local ok, sees = pcall(_G.UnitIsVisible, m.unit)
        if ok and ns.Plain(sees) == false then why = L["zu weit weg"] end
    end
    if why then
        ns.msg(L["Nicht gepasst bei %s: %s ist %s. Bitte selbst würfeln."]:format(it.link, ses.from, why))
        return
    end
    if click(rollID, PASS, it.link) and not ses.told then
        ses.told = true
        ns.msg(L["Gepasst bei %s: %s verteilt die Beute. Das sagt Amisia nur einmal."]:format(it.link, ses.from))
    end
end

ns.OnEvent("START_LOOT_ROLL", function(rollID, rollTime)
    rollID = (run or ses) and ns.PlainNumber(rollID)
    if not rollID then return end
    C_Timer.After(DELAY, function()
        if foreignRuns() then return end
        if run then masterRoll(rollID, rollTime) elseif ses then raiderRoll(rollID) end
    end)
end)

-- An item that binds when picked up asks back: yes for the own need only.
ns.OnEvent("CONFIRM_LOOT_ROLL", function(rollID, kind)
    rollID = ns.PlainNumber(rollID)
    if not rollID or not needed[rollID] or type(_G.ConfirmLootRoll) ~= "function" then return end
    pcall(_G.ConfirmLootRoll, rollID, ns.PlainNumber(kind) or needed[rollID])
    if type(_G.StaticPopup_Hide) == "function" then pcall(_G.StaticPopup_Hide, "CONFIRM_LOOT_ROLL") end
    hideFrame(rollID)
end)
ns.OnEvent("CANCEL_LOOT_ROLL", function(rollID)
    rollID = ns.PlainNumber(rollID)
    if rollID then waiting[rollID], needed[rollID] = nil, nil end
end)

---------------------------------------------------------------------------
-- The raid changes, the login
---------------------------------------------------------------------------
-- Ends what no longer holds; not right after the login, when the group is not read yet.
local function check()
    if now() - started < LOGIN then return end
    if not ns.HomeRaid() then
        if run then finish(L["kein Schlachtzug mehr"], true) end
        ended(true)
        if AmisiaDB and AmisiaDB.groupLoot then AmisiaDB.groupLoot.said = nil end
        return
    end
    if run then
        local m = member(me())
        if m and m.rank < 1 then return finish(L["du bist kein Assistent mehr"]) end
        if groupMethod() == false then return finish(L["die Plünderart wurde geändert"]) end
    elseif ses and not ns.InMyGroup(ses.from) then
        ended()
    end
end

ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    if not run and not ses and not (AmisiaDB and AmisiaDB.groupLoot and AmisiaDB.groupLoot.said) then return end
    check()
    fire()
    if run and not joinArmed then
        joinArmed = true
        C_Timer.After(JOINED, function()
            joinArmed = nil
            if run then send("R") end
        end)
    end
end)
-- the client tells the new method a moment after its event
ns.OnEvent("PARTY_LOOT_METHOD_CHANGED", function() if run then C_Timer.After(1, check) end end)

-- On ADDON_LOADED (and in tests): the saved run and answer, checked.
local function plainQ(q)
    local out = ""
    for _, x in ipairs(QUALITIES) do if covers(q, x) then out = out .. x end end
    return out
end
function GL.Loaded(root)
    local src = type(root.groupLoot) == "table" and root.groupLoot or {}
    local t, out = time(), {}
    local r, s = src.run, src.said
    if type(r) == "table" and type(r.id) == "string" and r.id:match("^%x%x%x%x$") and tonumber(r.at) and t - r.at < KEEP
        and tonumber(r.seen) and t - r.seen < AWAY then
        out.run = { id = r.id, at = r.at, seen = r.seen, q = plainQ(r.q), who = {} }
        for name, a in pairs(type(r.who) == "table" and r.who or {}) do
            if type(name) == "string" and STATE[a] then out.run.who[name] = a end
        end
    end
    if type(s) == "table" and type(s.from) == "string" and (s.a == "Y" or s.a == "N" or s.a == "X") and tonumber(s.t) and t - s.t < KEEP then
        out.said = { from = s.from, a = s.a, t = s.t, id = s.id, at = s.at, q = s.q }
    end
    root.groupLoot = next(out) and out or nil
    run, ses = out.run, nil
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name ~= ns.ADDON or not AmisiaDB then return end
    started = now()   -- the roster events before the login's end say nothing yet
    GL.Loaded(AmisiaDB)
end)

ns.OnEvent("PLAYER_ENTERING_WORLD", function(login, reload)
    if not login and not reload then return end
    started = now()
    C_Timer.After(LOGIN, function()
        check()
        if run then
            ns.msg(L["Du bist weiter Plündermeister für %s."]:format(GL.QualityText(run.q)))
            beat()
            fire()
            return
        end
        local said = AmisiaDB and AmisiaDB.groupLoot and AmisiaDB.groupLoot.said
        if said and said.id and not ses and ns.InMyGroup(said.from) then
            ns.CommSend("GW", { said.id }, "WHISPER", said.from, { key = "GW", ttl = 600 })
        end
    end)
end)

---------------------------------------------------------------------------
-- The own portrait's menu, the settings, the command
---------------------------------------------------------------------------
local ICON = "|TInterface\\AddOns\\Amisia\\Media\\Icons\\Amisia:14:14|t "

local function entry(root, label, fn, tip)
    local b = root:CreateButton(ICON .. label, fn)
    if b and type(b.SetTooltip) == "function" then
        b:SetTooltip(function(t) t:SetText(tip, 1, 1, 1, 1, true) end)
    end
end

local function portrait(_, root)
    if not ns.HomeRaid() then return end
    if run then
        root:CreateDivider()
        entry(root, L["Amisia: Plündermeister-Liste"], function() GL.Window.Show() end, L["Wer automatisch passt, wer nicht, und welche Qualitäten du bekommst."])
        entry(root, "|cffff3333" .. L["Amisia: Plündermeister beenden"] .. "|r", GL.Stop, L["Danach würfelt wieder jeder selbst."])
        return
    end
    if live() then
        root:CreateDivider()
        local on = ses.a == "Y"
        entry(root, on and L["Amisia: Automatisch passen beenden"] or L["Amisia: Automatisch passen"], function() GL.SetPassing(not on) end,
            L["%s verteilt die Beute: %s. Amisia klickt für dich nur auf \"Passen\"."]:format(ses.from, GL.QualityText(ses.q)))
        return
    end
    local m = ns.IsOfficerView() and member(me())
    if m and m.rank >= 1 then
        root:CreateDivider()
        entry(root, "|cff1eff00" .. L["Amisia: Plündermeister starten"] .. "|r", GL.Start,
            L["Plündermeister über Gruppenbeute: Raider mit Amisia werden gefragt und passen dann automatisch. Du bekommst die Beute der gewählten Qualitäten und verteilst sie mit Würfelrunden und Vergabe."])
    end
end
if type(_G.Menu) == "table" and type(_G.Menu.ModifyMenu) == "function" then
    _G.Menu.ModifyMenu("MENU_UNIT_SELF", portrait)
end

local function quality(q, default)
    return { key = "grouploot.q" .. q, type = "toggle", officer = true, default = default, onChange = qualitiesChanged,
        label = L["Plündermeister bekommt: %s"]:format(GL.QualityName(q)),
        tip = L["Auf Items dieser Qualität würfelst nur du, die Teilnehmer passen. Aus: jeder würfelt wie immer. Legendäre Items, Rezepte und Questitems bleiben immer frei."] }
end
ns.RegisterSettings{ key = "grouploot", label = L["Plündermeister über Gruppenbeute"], order = 19, group = "raid", pages = { "rolls" }, forever = true, items = {
    { key = "grouploot.ask", type = "choice", label = L["Wenn ein Plündermeister fragt"], default = "ask",
      values = { { "ask", L["mich fragen"] }, { "no", L["immer ablehnen"] } },
      tip = L["Ein Offizier kann im Raid die Beute einsammeln, um sie zu verteilen. Sagst du \"Ja\", passt Amisia dafür automatisch für dich, nur in diesem Raid."] },
    quality(2, false), quality(3, true), quality(4, true),
}}

ns.RegisterSlash("beute", { en = "grouploot", args = L["start | stopp | an | aus"], desc = L["Plündermeister über Gruppenbeute"],   -- l10n-ok: the German command word
    run = function(rest)
        rest = (rest or ""):lower():match("^%s*(%a*)") or ""
        if rest == "start" then
            GL.Start()
        elseif rest == "stopp" or rest == "stop" then   -- l10n-ok: typed sub-words
            if run then GL.Stop() else ns.msg(L["Du bist nicht Plündermeister."]) end
        elseif rest == "an" or rest == "on" then   -- l10n-ok: typed sub-words
            GL.SetPassing(true)
        elseif rest == "aus" or rest == "off" then   -- l10n-ok: typed sub-words
            GL.SetPassing(false)
        elseif run then
            GL.Window.Show()
        else
            local master = GL.Master()
            ns.msg(master and L["%s ist Plündermeister."]:format(master) or L["Gerade gibt es keinen Plündermeister."])
        end
    end })
end)
