-- Raid recording: who was in each raid, looted materials and blue-or-better items, opened loot windows and the guild bank
-- count. Split from Core/Core.lua (F-202, D-130): the core keeps the event frame, loot
-- line parser and AmisiaDB load.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

-- Tracked guild bank materials: [itemID] = fallback name until the item is cached; MAT_ORDER orders the counts,
-- GEMS the ids summed as gems. Mats.lua fills MATS and MAT_ORDER in place from the learned list; while empty nothing
-- is counted. GEMS stays empty.
ns.MATS = {}
ns.MAT_ORDER = {}
ns.GEMS = {}

function ns.HasMats() return ns.MAT_ORDER[1] ~= nil end

-- "Name n, Name n" over the tracked materials of counts. With more than three only those with a count, at most max of them
-- ("und n weitere"); "" when none.
function ns.MatSummary(counts, max)
    local parts, more = {}, 0
    local all = #ns.MAT_ORDER <= 3
    for _, id in ipairs(ns.MAT_ORDER) do
        local n = counts and counts[id] or 0
        if all or n > 0 then
            if max and #parts >= max then
                more = more + 1
            else
                parts[#parts + 1] = ("%s %d"):format(ns.ItemName(id), n)
            end
        end
    end
    if more > 0 then parts[#parts + 1] = L["und %d weitere"]:format(more) end
    return table.concat(parts, ", ")
end

function ns.GemCount(counts)
    local n = 0
    for id in pairs(ns.GEMS) do n = n + (counts[id] or 0) end
    return n
end

function ns.MatLine(counts)
    if not ns.HasMats() then return "" end
    local total = 0
    for _, id in ipairs(ns.MAT_ORDER) do total = total + (counts[id] or 0) end
    local gems = ns.GemCount(counts)
    if total + gems == 0 then return "" end
    local line = ns.MatSummary(counts, 3)
    if next(ns.GEMS) then line = line .. L[", Edelsteine %d"]:format(gems) end
    return line
end

ns.MIN_QUALITY = 3
-- Blue or better items that are no raid loot worth listing: disenchanting results.
ns.IGNORE = {
    [20725] = true,
    [14344] = true,
    [14343] = true,
}

local ROSTER_EVERY  = 60

local nightStart = ns.NightStart

local DB
local active
local ticker
local rosterPending

local msg = ns.msg

local function refresh()
    if ns.RefreshSoon then ns.RefreshSoon() elseif ns.Refresh then ns.Refresh() end
end

local parseLoot = ns.ParseLootLink

local function raidInstance()
    local name, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
    return instanceType == "raid", name, instanceID
end

-- The moment a raider still counts as punctual: the settings' raid start time on this raid night's calendar day; before
-- 06:00 means the night after.
local function lateCutoff(t)
    local mins = ns.Get("record.lateAt")
    if not mins then return nil end
    local d = date("*t", t - nightStart())
    local midnight = time({ year = d.year, month = d.month, day = d.day, hour = 0, min = 0, sec = 0 })
    if not midnight then return nil end
    return midnight + mins * 60 + ((mins * 60 < nightStart()) and (24 * 60 * 60) or 0)
end

local function lateAfter(s)
    if not s or not s.lateAt then return nil end
    return math.max(s.lateAt, s.firstScan or s.start or 0)
end
ns.LateAfter = lateAfter

-- Only the first raid of a night decides who is late (a second raid, e.g. Hyjal then Black Temple, marks nobody).
local function firstRaidOfNight(night, instanceID)
    for _, o in ipairs(DB.sessions) do
        if o.date == night and o.instanceID ~= instanceID then return false end
    end
    return true
end

-- Keeps record.keepSessions raids, oldest first out; the record of a raid that goes stays in the points book.
local function trimSessions()
    local list = DB.sessions
    local keep = ns.Get("record.keepSessions") or 60
    while #list > keep and #list > 1 do
        ns.PointsBook.Keep(list[1])
        table.remove(list, 1)
    end
end

local function newSession(zone, instanceID)
    local t = time()
    local night = ns.NightOf(t)
    local s = {
        id = date("%Y%m%d%H%M%S", t) .. "-" .. tostring(instanceID or 0),
        start = t,
        last = t,
        date = night,
        zone = zone or "?",
        instanceID = instanceID or 0,
        guild = ns.GuildDataName(),   -- F-355: the week's plus-one and the points count the own guild's raids only
        members = {},
        loot = {},
        items = {},
        -- epoch seconds: whoever shows up after this is marked late
        lateAt = firstRaidOfNight(night, instanceID or 0) and lateCutoff(t) or nil,
        drops = {},
        awards = {},
        gone = {},
        kills = {},
        bench = {},
        outside = {},
    }
    DB.sessions[#DB.sessions + 1] = s
    trimSessions()
    if ns.TakeBenchNext then ns.TakeBenchNext(s) end
    if ns.PointsNewSession then ns.PointsNewSession(s) end
    return s
end

-- The players of the own raid group now (names the client keeps secret left out) as a raid's members.
local function groupNow()
    local out, n = {}, 0
    for _, name in ipairs(ns.GroupRoster()) do out[name], n = true, n + 1 end
    return out, n
end

local function findReusable(instanceID)
    local t = time()
    local group, size = groupNow()
    for i = #DB.sessions, 1, -1 do
        local s = DB.sessions[i]
        if s.instanceID == instanceID and not ns.PointsBook.Closed(s) and (t - (s.last or s.start or 0)) <= (ns.Get("record.resumeHours") or 2) * 3600
            -- another raid group of the same night is another raid (F-357): fewer than half of the players the same
            and (size < 5 or ns.MemberCount(s) < 5 or ns.GuildRaids.SameGroup(group, s.members)) then
            return s
        end
    end
    return nil
end

local function noteMember(s, name, class, t)
    local m = s.members[name]
    if m then
        m.last = t
        if class and class ~= "" then m.class = class end
    else
        -- whoever comes from this raid's bench is never late: an entry an officer made, or an own entry (!bench) made before the
        -- late line; a late !bench changes nothing
        local after = lateAfter(s)
        local e = s.bench and next(s.bench) ~= nil and ns.IsBenched and ns.IsBenched(s, name)
        if type(e) == "table" and (not e.self or e.by or not after or (e.t or 0) <= after) then
            s.members[name] = { class = class or "", first = t, last = t, bench = true }
        else
            s.members[name] = { class = class or "", first = t, last = t, late = (after and t > after) or nil }
        end
    end
end
ns.NoteMember = noteMember

local function snapshotRoster()
    if not active then return end
    local t = time()
    active.firstScan = active.firstScan or t
    local n = GetNumGroupMembers() or 0
    -- The recorder's roster line gives the zone string meaning "inside the raid". Names and zones go through ns.Plain: in a boss
    -- fight on Forever they may be secret; such a line is skipped, readable ones still count.
    local me, here, hereSecret = ns.UnitFullName("player"), nil, false
    for i = 1, n do
        local name, _, _, _, _, _, zone = GetRaidRosterInfo(i)
        name = ns.Plain(name)
        if name and ns.SameName(name, me) then
            here = ns.Plain(zone)
            hereSecret = here == nil and type(zone) ~= "nil"
            break
        end
    end
    active.outside = active.outside or {}
    for i = 1, n do
        local name, rank, _, _, _, class, zone, online = GetRaidRosterInfo(i)
        name, zone, online, class = ns.Plain(name), ns.Plain(zone), ns.Plain(online), ns.Plain(class)
        local full = type(name) == "string" and not ns.NoName(name) and ns.FullName(name)
        if full and ns.Plain(rank) == 2 then active.lead = full end   -- the raid leader (F-357)
        if full and online then
            if hereSecret then
                if active.members[full] then noteMember(active, full, nil, t) end
            elseif not here or zone == here then
                noteMember(active, full, type(class) == "string" and class or nil, t)
            elseif type(zone) == "string" then
                active.outside[full] = t
            end
        end
    end
    active.last = t
    refresh()
end

local function startTicker()
    if ticker then return end
    ticker = C_Timer.NewTicker(ROSTER_EVERY, ns.Perf.Wrap("Ticker Roster", function() snapshotRoster() end))
end

local function stopTicker()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function stopRecording()
    if not active then return end
    -- once the recorder is outside, the players around him are not the raid's
    local isRaid, _, instanceID = raidInstance()
    if isRaid and instanceID == active.instanceID then snapshotRoster() end
    msg(L["Aufnahme beendet: %s, %d Raider."]:format(active.zone, ns.MemberCount(active)))
    local old = active
    active = nil
    stopTicker()
    ns.Fire("RECORDING", nil, old)
    refresh()
end

local function evaluate()
    if not DB then return end
    if not ns.Get("record.enabled") then
        stopRecording()
        return
    end
    local isRaid, zone, instanceID = raidInstance()
    if isRaid and IsInRaid() then
        local started = false
        if not active or active.instanceID ~= instanceID then
            if active then stopRecording() end
            local s = findReusable(instanceID)
            if s then
                active = s
                if ns.TakeBenchNext then ns.TakeBenchNext(s) end
                msg(L["Aufnahme fortgesetzt: %s (%s)."]:format(s.zone, s.date))
            else
                active = newSession(zone, instanceID)
                msg(L["Aufnahme gestartet: %s. /amisia zeigt die Liste."]:format(active.zone))
            end
            started = true
        end
        startTicker()
        snapshotRoster()
        if started then ns.Fire("RECORDING", active) end
    elseif active then
        stopRecording()
    else
        refresh()
    end
end

local function rememberItem(id, link, q)
    if not DB then return end
    local name = type(link) == "string" and link:match("|h%[(.-)%]|h")
    local known = DB.itemNames[id]
    DB.itemNames[id] = { n = name or (known and known.n) or ("Item " .. id), q = q or (known and known.q) or 0 }
end
ns.RememberItem = rememberItem

function ns.KnownItem(id) return DB and DB.itemNames[id] ~= nil end

function ns.AddAward(name, item, kind, src, t)
    return ns.AddAwardTo(active, { name = name, item = item, kind = kind, src = src, t = t })
end


function ns.RemoveLastAward()
    if not active or #active.awards == 0 then return nil end
    return (ns.DeleteAward(active, active.awards[#active.awards].id))
end

local function onLoot(text)
    if not active then return end
    local who, id, count, link = parseLoot(text)
    if not who then return end
    local t = time()
    if ns.LearnMat then ns.LearnMat(id, link) end
    if ns.MATS[id] then
        active.loot[#active.loot + 1] = { name = who, item = id, count = count, t = t }
    else
        local q = ns.LinkQuality(link)
        if not q or q < ns.MIN_QUALITY or ns.IGNORE[id] then return end
        rememberItem(id, link, q)
        active.items[#active.items + 1] = { name = who, item = id, count = count, t = t }
    end
    noteMember(active, who, nil, t)
    refresh()
end

-- What lies in a loot window the recorder opens (boss or trash corpse, raid chest). The slots of one window are added up (a
-- boss can drop a token twice); reopening a corpse keeps the larger total.
local function onLootOpened()
    if not active or not GetNumLootItems or not GetLootSlotLink then return end
    -- the target's GUID and name may be secret in an instance on Forever: never a table key or stored source name then (loot
    -- counts under "?")
    local targetGUID = UnitGUID and ns.Plain(UnitGUID("target"))
    local targetName = ns.Plain(UnitName("target"))
    local seen = {}
    for slot = 1, GetNumLootItems() or 0 do
        local link = ns.Plain(GetLootSlotLink(slot))
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        local q = id and ns.LinkQuality(link)
        local source = id and ns.Plain((GetLootSourceInfo and GetLootSourceInfo(slot))) or targetGUID or ("?" .. (targetName or ""))
        local drop = type(source) == "string" and not source:find("^Item%-")
        if id and drop and ns.LearnMat then ns.LearnMat(id, link, q) end
        if id and q and q >= ns.MIN_QUALITY and not ns.MATS[id] and not ns.IGNORE[id] then
            if drop then
                local _, _, qty = GetLootSlotInfo(slot)
                seen[source] = seen[source] or {}
                seen[source][id] = (seen[source][id] or 0) + (tonumber(ns.Plain(qty)) or 1)
                rememberItem(id, link, q)
            end
        end
    end
    local t, any = time(), false
    for source, items in pairs(seen) do
        local d = active.drops[source]
        if not d then
            d = { src = "?", t = t, items = {} }
            active.drops[source] = d
        end
        if d.src == "?" then
            d.src = targetName and source == targetGUID and targetName or ns.DropSource(active, source, d) or "?"
        end
        for id, n in pairs(items) do
            d.items[id] = math.max(d.items[id] or 0, n)
        end
        any = true
    end
    if any then refresh() end
end

-- Guild bank count
-- Counts the tracked materials in every viewable tab. A tab's items arrive only after QueryGuildBankTab, announced by
-- GUILDBANKBAGSLOTS_CHANGED, so each such event triggers a fresh count.
local BANK_SLOTS = 98
local HAS_BANK_API = GetGuildBankItemInfo and GetGuildBankItemLink and QueryGuildBankTab
    and GetNumGuildBankTabs and GetGuildBankTabInfo
local bankOpen, bankCounted, bankPending, bankNeedTabs = false, false, false, false

-- minFilled: when counting as the bank closes, fewer filled tabs than the last count means the client already dropped tab
-- data: the result is thrown away.
local function countBank(minFilled)
    bankPending = false
    if not bankOpen or not DB or not ns.HasMats() then return end
    local tabs = GetNumGuildBankTabs() or 0
    if tabs == 0 then return end
    local counts, viewable, filled = {}, 0, 0
    for id in pairs(ns.MATS) do counts[id] = 0 end
    for tab = 1, tabs do
        local _, _, isViewable = GetGuildBankTabInfo(tab)
        if isViewable then
            viewable = viewable + 1
            local any = false
            for slot = 1, BANK_SLOTS do
                local link = GetGuildBankItemLink(tab, slot)
                if link then
                    any = true
                    local id = tonumber(link:match("item:(%d+)"))
                    if id and counts[id] then
                        local _, count = GetGuildBankItemInfo(tab, slot)
                        counts[id] = counts[id] + (tonumber(count) or 1)
                    end
                end
            end
            if any then filled = filled + 1 end
        end
    end
    if filled == 0 then return end
    if minFilled and filled < minFilled then return end
    DB.bank = {
        at = time(),
        by = UnitName("player") or "?",
        guild = (GetGuildInfo("player")) or "",
        counts = counts,
        tabs = viewable,
        filled = filled,
        total = tabs,
    }
    bankCounted = true
    if ns.BankShareCounted then ns.BankShareCounted() end
    refresh()
end

local function scheduleBankCount()
    if bankPending then return end
    bankPending = true
    C_Timer.After(0.5, countBank)
end

local function queryBankTabs()
    local tabs = GetNumGuildBankTabs() or 0
    if tabs == 0 then
        bankNeedTabs = true
        return
    end
    bankNeedTabs = false
    local current = GetCurrentGuildBankTab and GetCurrentGuildBankTab()
    for tab = 1, tabs do
        local _, _, isViewable = GetGuildBankTabInfo(tab)
        if isViewable and tab ~= current then QueryGuildBankTab(tab) end
    end
    if current and current >= 1 and current <= tabs then QueryGuildBankTab(current) end
    scheduleBankCount()
end

local function bankOpened(frame)
    if not ns.Get("bank.count") then return end
    if not HAS_BANK_API or not ns.HasMats() then return end
    if not bankOpen then bankCounted = false end
    bankOpen = true
    frame:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED")
    frame:RegisterEvent("GUILDBANK_UPDATE_TABS")
    queryBankTabs()
end

local function bankClosed(frame, quiet)
    if not bankOpen then return end
    if bankPending and not quiet then
        countBank((bankCounted and DB and DB.bank and DB.bank.filled) or 1)
    end
    bankOpen, bankNeedTabs = false, false
    frame:UnregisterEvent("GUILDBANKBAGSLOTS_CHANGED")
    frame:UnregisterEvent("GUILDBANK_UPDATE_TABS")
    if not quiet and bankCounted and DB and DB.bank then
        local sum = ns.MatSummary(DB.bank.counts, 6)
        msg(L["Gildenbank gezählt: %s (%d Tabs)."]:format(sum ~= "" and sum or L["keine Materialien"], DB.bank.tabs or 0))
        if (DB.bank.total or 0) > (DB.bank.tabs or 0) then
            msg(L["%d von %d Tabs sind für dich nicht sichtbar. Ihr Inhalt fehlt in dieser Zählung."]:format(
                (DB.bank.total or 0) - (DB.bank.tabs or 0), DB.bank.total or 0))
        end
        if (DB.bank.filled or 0) < (DB.bank.tabs or 0) then
            msg(L["Nur %d von %d Tabs haben Gegenstände geliefert. Sind die übrigen nicht leer, die Bank beim nächsten Mal länger offen lassen."]:format(
                DB.bank.filled or 0, DB.bank.tabs or 0))
        end
    end
end

-- The last guild bank count, or nil when none or no material is tracked (counts of untracked materials stay in AmisiaDB.bank,
-- not shown).
function ns.Bank()
    if not (DB and DB.bank and ns.HasMats()) then return nil end
    return DB.bank
end

-- The count the Bank page shows: ns.Bank(), else an officer's count (BankShare.lua, F-238) while this client has learned no
-- material; then true as well, and the count's own items are the list.
function ns.BankShown()
    local bank = ns.Bank()
    if bank then return bank, false end
    bank = DB and DB.bank
    if type(bank) == "table" and bank.via and type(bank.counts) == "table" and next(bank.counts) then return bank, true end
    return nil, false
end

function ns.Sessions() return DB and DB.sessions or {} end
function ns.Active() return active end

function ns.RaidById(id)
    for _, s in ipairs(ns.Sessions()) do
        if s.id == id then return s end
    end
    return nil
end

function ns.RaidsNewestFirst()
    local src, out, act = ns.Sessions(), {}, ns.Active()
    if act then out[1] = act end
    for i = #src, 1, -1 do
        if src[i] ~= act then out[#out + 1] = src[i] end
    end
    return out
end
function ns.IsEnabled() return DB ~= nil and ns.Get("record.enabled") end

function ns.SetEnabled(on)
    if not DB then return end
    ns.Set("record.enabled", on and true or false)
    msg(on and L["Aufnahme aktiv."] or L["Aufnahme pausiert."])
end

function ns.LateTime()
    local mins = ns.Get("record.lateAt")
    if not mins then return nil end
    return ("%02d:%02d"):format(math.floor(mins / 60), mins % 60)
end

function ns.SetLateTime(text)
    return (ns.Set("record.lateAt", text)) or nil
end

ns.RegisterSettings{ key = "record", label = L["Aufnahme"], order = 10, group = "raid", pages = { "raidlog", "overview", "lootlog" }, items = {
    { key = "record.enabled", type = "toggle", label = L["Aufnahme im Raid"], default = true,
      tip = L["Zeichnet in Raidinstanzen mit Raidgruppe Anwesenheit und Loot auf."],
      onChange = function() evaluate() end },
    { key = "record.lateAt", type = "time", allowOff = true, label = L["Raidbeginn (zu spät ab)"], default = 20 * 60,
      tip = L["Wer danach zum ersten Mal im Raid steht, wird als zu spät vermerkt. \"aus\" schaltet es ab."] },
    -- the loot log (F-261)
    { key = "record.lootLog", type = "choice", label = L["Beute aufzeichnen"], default = "raid",
      values = { { "raid", L["In Raids"] }, { "dungeon", L["In Raids und Dungeons"] }, { "always", L["Immer"] } },
      tip = L["Wo die Seite Beute blaue und bessere Items mitschreibt, die jemand plündert (die letzten 200). Nur für dich, nichts wird gesendet."] },
    { key = "record.keepSessions", type = "slider", label = L["Raids aufbewahren"], default = 60, min = 10, max = 200, step = 10, tip = L["So viele Raids bleiben gespeichert, die ältesten gehen zuerst."] },
    { key = "record.resumeHours", type = "slider", label = L["Fortsetzen innerhalb von (Std.)"], default = 2, min = 1, max = 6,
      expert = true, tip = L["Wer denselben Raid innerhalb dieser Zeit wieder betritt, setzt die Aufnahme fort."] },
    { key = "record.nightStart", type = "time", label = L["Raidnacht beginnt um"], default = 6 * 60, expert = true,
      tip = L["Ein Raid vor dieser Uhrzeit zählt zur Nacht davor."] },
}}
-- everyone's since F-238: the shared log and count reach every member, who may switch them off
ns.RegisterSettings{ key = "bank", label = L["Gildenbank"], order = 63, group = "guild", pages = { "bank" }, items = {
    { key = "bank.count", type = "toggle", label = L["Beim Öffnen der Gildenbank zählen"], default = true,
      tip = L["Zählt die Gildenmaterialien in allen sichtbaren Tabs."] },
    { key = "bank.log", type = "toggle", label = L["Gildenbank-Protokoll mitschreiben"], default = true,
      tip = L["Liest beim Öffnen der Gildenbank das Protokoll jedes sichtbaren Tabs und das Goldprotokoll."] },
    { key = "bank.share", type = "toggle", label = L["Gildenbank-Protokoll mit der Gilde abgleichen"], default = true,
      tip = L["Offiziere senden neue Protokolleinträge und die letzte Zählung an alle Amisia-Nutzer der Gilde; jeder nimmt sie nur von Offizieren an. Aus: nichts senden, nichts annehmen."] },
    { key = "bank.logDays", type = "slider", label = L["Protokoll aufbewahren (Tage)"], default = 90, min = 14, max = 365, step = 1,
      tip = L["Ältere Einträge fallen heraus; höchstens 1000 Einträge."] },
    { key = "bank.pledgeDays", type = "slider", label = L["Spendenzusagen gelten (Tage)"], default = 7, min = 1, max = 30,
      tip = L["Danach fällt eine Zusage aus der Bedarfsliste."] },
}}

function ns.LateCount(s)
    local n = 0
    for _, m in pairs(s.members or {}) do
        if m.late then n = n + 1 end
    end
    return n
end

function ns.MemberCount(s)
    local n = 0
    for _ in pairs(s.members) do n = n + 1 end
    return n
end

function ns.ItemCount(s)
    local n = 0
    for _, l in ipairs(s.items or {}) do n = n + (l.count or 1) end
    return n
end

function ns.MatCounts(s)
    local c = {}
    for _, l in ipairs(s.loot) do
        c[l.item] = (c[l.item] or 0) + (l.count or 1)
    end
    return c
end

function ns.DeleteSessions(ids)
    if not DB then return 0 end
    local keep, removed = {}, 0
    for _, s in ipairs(DB.sessions) do
        if ids[s.id] and s ~= active then
            ns.PointsBook.Drop(s)
            removed = removed + 1
        else
            keep[#keep + 1] = s
        end
    end
    DB.sessions = keep
    refresh()
    return removed
end

-- Events
-- After the core loaded AmisiaDB (Core/Core.lua): raids and item names, cleaned; the first ADDON_LOADED
-- handler, as this file follows Core/Core.lua.
ns.OnEvent("ADDON_LOADED", function()
    DB = AmisiaDB
    DB.sessions = DB.sessions or {}
    DB.itemNames = DB.itemNames or {}
    local loadedAt, tonight = time(), ns.NightOf(time())
    for _, s in ipairs(DB.sessions) do
        s.members = s.members or {}
        s.loot = s.loot or {}
        s.items = s.items or {}
        s.drops = s.drops or {}
        s.awards = s.awards or {}
        s.gone = s.gone or {}
        s.kills = s.kills or {}
        s.bench = s.bench or {}
        s.outside = s.outside or {}
        -- the sync state of a raid (2.1): a table with a raid key, waiting wishes younger than a day, conflicts only of tonight (20
        -- at most); an award's revision only as a number >= 0
        local sy = s.sync
        if sy ~= nil and (type(sy) ~= "table" or type(sy.key) ~= "string" or not sy.key:match("^%d%d%d%d%-%d%d%-%d%d:%d+$")) then
            s.sync = nil
        elseif sy then
            if type(sy.rev) ~= "number" or sy.rev < 0 then sy.rev = 0 end
            if type(sy.pending) == "table" then
                local keep = {}
                for _, p in ipairs(sy.pending) do
                    if type(p) == "table" and type(p.t) == "number" and loadedAt - p.t < 86400 then keep[#keep + 1] = p end
                end
                sy.pending = keep
            elseif sy.pending ~= nil then
                sy.pending = nil
            end
            if type(sy.conflicts) == "table" then
                local keep = {}
                if s.date == tonight then
                    for _, c in ipairs(sy.conflicts) do
                        if type(c) == "table" and #keep < 20 then keep[#keep + 1] = c end
                    end
                end
                sy.conflicts = keep
            elseif sy.conflicts ~= nil then
                sy.conflicts = nil
            end
        end
        for _, list in ipairs({ s.awards, s.gone }) do
            for _, a in ipairs(list) do
                if a.v ~= nil and (type(a.v) ~= "number" or a.v < 0) then a.v = nil end
            end
        end
    end
    if ns.MatsLoaded then ns.MatsLoaded(DB) end
    if ns.RaidLogLoaded then ns.RaidLogLoaded() end
    if ns.BenchLoaded then ns.BenchLoaded() end
    ns.MigrateAwards(DB)
    if ns.MigrateSoftRes then ns.MigrateSoftRes(DB) end
end)

-- The recording's events, registered on the core frame (ns.OnEvent); this file follows Core/Core.lua, so its handlers run
-- before other files'. The guild bank's tab events only while the bank is open, on a frame of their own.
local bankFrame
local function onEvent(event, arg1)
    if event == "CHAT_MSG_LOOT" then
        -- a secret line of a boss fight is skipped
        local text = ns.Plain(arg1)
        if active and type(text) == "string" then
            onLoot(text)
        end
    elseif event == "LOOT_OPENED" then
        onLootOpened()
    elseif event == "GROUP_ROSTER_UPDATE" then
        if not rosterPending then
            rosterPending = true
            C_Timer.After(2, function()
                rosterPending = false
                evaluate()
            end)
        end
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if Enum and Enum.PlayerInteractionType and arg1 == Enum.PlayerInteractionType.GuildBanker then
            if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then bankOpened(bankFrame) else bankClosed(bankFrame) end
        end
    elseif event == "GUILDBANKFRAME_OPENED" then
        bankOpened(bankFrame)
    elseif event == "GUILDBANKFRAME_CLOSED" then
        bankClosed(bankFrame)
    elseif event == "GUILDBANK_UPDATE_TABS" then
        if bankOpen then
            if bankNeedTabs then queryBankTabs() else scheduleBankCount() end
        end
    elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
        if bankOpen then scheduleBankCount() end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        if event == "PLAYER_ENTERING_WORLD" then bankClosed(bankFrame, true) end
        C_Timer.After(1, evaluate)
    end
end

for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "CHAT_MSG_LOOT", "LOOT_OPENED" }) do
    ns.OnEvent(ev, function(arg1) onEvent(ev, arg1) end)
end
if HAS_BANK_API then
    bankFrame = CreateFrame("Frame")
    bankFrame:SetScript("OnEvent", ns.Perf.Wrap("Event GUILDBANK", function(_, event, arg1) onEvent(event, arg1) end))
    for _, ev in ipairs({ "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
                          "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" }) do
        ns.OnEvent(ev, function(arg1) onEvent(ev, arg1) end)
    end
end

-- Slash command
-- alone the recording's switch; with minutes or "stop" the break timer of Raid/PullTimer.lua (F-164, D-94)
ns.RegisterSlash("pause", { desc = L["Aufnahme pausieren oder fortsetzen"], run = function(rest)
    if type(rest) == "string" and rest:match("%S") and ns.PullTimer then return ns.PullTimer.Slash("break", rest) end
    ns.SetEnabled(not ns.IsEnabled())
end })
ns.RegisterSlash("spaet", { en = "late", args = L["<HH:MM>|aus"], desc = L["Raidbeginn für die Zu-spät-Markierung"],
    run = function(rest)
        if rest == "" then
            local at = ns.LateTime()
            msg(at and L["Raidbeginn %s. Wer danach zum ersten Mal im Raid steht, wird als zu spät vermerkt. /amisia spaet aus schaltet es ab."]:format(at)
                or L["Verspätungen werden nicht vermerkt. /amisia spaet 20:00 schaltet sie ein."])
        elseif ns.SetLateTime(rest) then
            local at = ns.LateTime()
            msg(at and L["Raidbeginn %s: wer danach zum ersten Mal im Raid steht, ist zu spät."]:format(at)
                or L["Verspätungen werden nicht mehr vermerkt."])
        else
            msg(L["Aufruf: /amisia spaet <HH:MM> | aus"])
        end
    end })
ns.RegisterSlash("status", { desc = L["Stand der Aufnahme und der Gildenbank"], run = function()
    if active then
        local c = ns.MatCounts(active)
        local late = ns.LateCount(active)
        local sum = ns.HasMats() and ns.MatSummary(c, 6) or ""
        local mats = sum ~= "" and (", " .. sum) or ""
        msg(L["Aufnahme: %s, %d Raider%s%s."]:format(active.zone, ns.MemberCount(active),
            late > 0 and L[", %d zu spät"]:format(late) or "", mats))
    else
        msg(ns.IsEnabled() and L["Keine Aufnahme. Sie startet in einer Raidinstanz mit Raidgruppe."] or L["Aufnahme pausiert. Fortsetzen im Minimap-Menü oder am Pfeil der Statuszeile des Amisia-Fensters."])
    end
    if not ns.HasMats() then return end
    local bank = ns.Bank()
    if bank and bank.counts then
        local sum = ns.MatSummary(bank.counts, 6)
        msg(L["Gildenbank vom %s: %s."]:format(ns.FmtDayTime(bank.at), sum ~= "" and sum or L["keine Materialien"]))
    else
        msg(L["Gildenbank noch nicht gezählt. Öffne sie einmal."])
    end
end })
end)
