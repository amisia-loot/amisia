-- /amisia selbsttest: checks in the real client every point the specs leave to an in-game check
-- (names, lockdowns, addon messages, packing, guild ranks, weekly reset, waypoints, loot method,
-- atlases, templates, client functions, events, item constants, the character's stat values with a
-- machine-readable line, saved data) and writes a compact report into a read-only box to copy.
-- Read-only: it sends nothing to chat or other players, and only "/amisia selbsttest wegpunkt" sets
-- a map waypoint. Every check runs protected; a failing check reports its error text instead of
-- raising.
local ADDON, ns = ...
ns.Load(function()
local L, N_ = ns.L, ns.N_

local ST = {}
ns.SelfTest = ST

local MAX_VALUE = 600     -- characters of one value in the report at most
local MAX_SHORT = 30      -- problem lines the short variant prints at most
local SV_BUDGET = 400000  -- table entries the saved-data estimate walks at most

---------------------------------------------------------------------------
-- What the client shows passively (nothing is ever sent for it): the raw sender of the last own
-- addon message echo and of a foreign one, the last whisper and the echo of an own whisper.
---------------------------------------------------------------------------
local seen = {}
local loginAt

local function isSecret(v)
    local fn = _G.issecretvalue
    if type(fn) ~= "function" then return false end
    local ok, s = pcall(fn, v)
    return ok and s and true or false
end

-- A raw name as it came, or a marker for a secret one.
local function rawName(v)
    if isSecret(v) then return { secret = true } end
    if type(v) ~= "string" then return { text = tostring(v) } end
    return { text = v }
end

local PREFIXES = { Amisia = true, AmisiaD = true }

ns.OnEvent("PLAYER_LOGIN", function() loginAt = GetTime() end)

ns.OnEvent("CHAT_MSG_ADDON", function(prefix, _, chan, sender)
    if isSecret(prefix) or not PREFIXES[prefix] then return end
    local entry = rawName(sender)
    entry.chan = not isSecret(chan) and tostring(chan) or "?"
    entry.at = GetTime()
    -- own: the name as it is, or without a "-Realm" ending
    local me = ns.UnitFullName and ns.UnitFullName("player")
    local text = entry.text
    local own = text and me and (ns.SameName(text, me) or (text:find("-", 1, true) and ns.SameName(text:match("^(.*)%-[^%-]*$"), me)))
    if own then seen.addonOwn = entry else seen.addonOther = entry end
end)

ns.OnEvent("CHAT_MSG_WHISPER", function(_, sender)
    local entry = rawName(sender)
    entry.at = GetTime()
    seen.whisper = entry
end)

ns.OnEvent("CHAT_MSG_WHISPER_INFORM", function(_, target)
    local entry = rawName(target)
    entry.at = GetTime()
    seen.inform = entry
end)

---------------------------------------------------------------------------
-- Formatting
---------------------------------------------------------------------------
local function cut(text)
    text = tostring(text or ""):gsub("[\r\n]+", " ")
    if #text > MAX_VALUE then text = text:sub(1, MAX_VALUE) .. "..." end
    return text
end

-- Any value as short text: strings quoted (spaces show), secret values marked, tables counted.
local function show(v)
    if isSecret(v) then return L["<geheim>"] end
    local t = type(v)
    if t == "nil" then return "nil" end
    if t == "string" then return '"' .. v .. '"' end
    if t == "number" then
        if v == math.floor(v) then return ("%d"):format(v) end
        return ("%.3f"):format(v)
    end
    if t == "boolean" then return tostring(v) end
    if t == "table" then
        local n = 0
        for _ in pairs(v) do n = n + 1 end
        return L["Tabelle(%d)"]:format(n)
    end
    return t
end

-- Several values separated by commas.
local function showAll(...)
    local out = {}
    for i = 1, select("#", ...) do out[i] = show((select(i, ...))) end
    if #out == 0 then return L["(nichts)"] end
    return table.concat(out, ", ")
end

local function seenText(e, withChan)
    if not e then return L["noch keins gesehen"] end
    local name = e.secret and L["<geheim>"] or ('"' .. tostring(e.text) .. '"')
    local ago = math.floor((GetTime() - (e.at or 0)) + 0.5)
    return name .. (withChan and e.chan and (" (" .. e.chan .. ")") or "") .. L[" vor %d s"]:format(ago)
end

-- A value of the client by its path ("C_Map.GetBestMapForUnit"), or nil.
local function lookup(path)
    local v = _G
    for part in path:gmatch("[^%.]+") do
        if type(v) ~= "table" then return nil end
        v = v[part]
    end
    return v
end

local function fn(path)
    local f = lookup(path)
    return type(f) == "function" and f or nil
end

-- Calls the client function at path; raises when it is missing (the check then says FEHLT).
local function call(path, ...)
    local f = fn(path)
    if not f then error({ missing = path }) end
    return f(...)
end

---------------------------------------------------------------------------
-- The report
---------------------------------------------------------------------------
-- The marks of the report lines (OK, FEHLT, FEHLER, WERT) are the report's internal codes (the
-- counts use them); the lines show them in the client's language.
local FEHLT = "FEHLT" -- l10n-ok: the internal mark, shown through MARKS
local MARKS = { FEHLT = L["FEHLT"], FEHLER = L["FEHLER"], WERT = L["WERT"] }

local function newReport()
    return { lines = {}, problems = {}, counts = { OK = 0, FEHLT = 0, WERT = 0, FEHLER = 0 }, section = "" }
end

local function add(R, mark, label, value)
    R.counts[mark] = (R.counts[mark] or 0) + 1
    local line = ("%-6s %s: %s"):format(MARKS[mark] or mark, label, cut(value))
    R.lines[#R.lines + 1] = line
    if mark == FEHLT or mark == "FEHLER" then R.problems[#R.problems + 1] = "[" .. R.section .. "] " .. line end
end

local function section(R, title)
    R.section = title
    R.lines[#R.lines + 1] = ""
    R.lines[#R.lines + 1] = "== " .. title .. " =="
end

local function errorText(err)
    if type(err) == "table" and err.missing then return nil, err.missing end
    return cut(tostring(err))
end

-- One check: f() returns mark and value (mark nil: the check wrote its own lines). A missing client
-- function becomes FEHLT, any other error FEHLER with its text.
local function check(R, label, f)
    local ok, mark, value = pcall(f)
    if ok then
        if mark then add(R, mark, label, value) end
        return
    end
    local text, missing = errorText(mark)
    if missing then
        add(R, FEHLT, label, L["%s fehlt"]:format(missing))
    else
        add(R, "FEHLER", label, text)
    end
end

-- A whole section runs protected too, so an error between its checks stops only that section.
local function runSection(R, title, body, ...)
    section(R, title)
    local ok, err = pcall(body, R, ...)
    if not ok then add(R, "FEHLER", L["Abschnitt"], errorText(err) or tostring(err)) end
end

---------------------------------------------------------------------------
-- Client and place
---------------------------------------------------------------------------
local function currentMap()
    local f = fn("C_Map.GetBestMapForUnit")
    if not f then return nil end
    local ok, id = pcall(f, "player")
    if not ok or isSecret(id) then return nil end
    return tonumber(id)
end

local function sectionClient(R)
    check(R, "Amisia", function() return "WERT", tostring(ns.VERSION) end)
    check(R, "GetBuildInfo", function() return "WERT", showAll(call("GetBuildInfo")) end)
    -- D-57: Forever with every part, TBC and Era with the raid part only
    check(R, "Client", function()
        local name = ns.GAME_NAMES and ns.GAME_NAMES[ns.GAME] or tostring(ns.GAME)
        return "WERT", ns.FOREVER and name or L["%s (nur der Raid-Teil)"]:format(name)
    end)
    check(R, L["Zeit"], function()
        return "WERT", ("%s, Server %s"):format(date("%Y-%m-%d %H:%M:%S"), show(call("GetServerTime")))
    end)
    check(R, L["Seit dem Login"], function()
        if not loginAt then return "WERT", L["unbekannt (nach /reload)"] end
        return "WERT", ("%d s"):format(math.floor(GetTime() - loginAt + 0.5))
    end)
    -- the clocks of /amisia leistung (F-184): debugprofilestop, else GetTimePreciseSec; debugstack names
    -- where a handler was registered
    check(R, L["Zeitmessung"], function()
        local clockName = ns.Perf and ns.Perf.clockName
        local where = type(debugstack) == "function" and L["mit debugstack"] or L["ohne debugstack"]
        if not clockName then return "WERT", L["keine Uhr: /amisia leistung kann nicht messen"] end
        return "OK", ("%s, %s"):format(clockName, where)
    end)
    check(R, "C_Map.GetBestMapForUnit", function()
        local id = call("C_Map.GetBestMapForUnit", "player")
        local info = id and not isSecret(id) and fn("C_Map.GetMapInfo") and C_Map.GetMapInfo(id)
        local extra = type(info) == "table" and L[" %s, Typ %s, oben %s"]:format(show(info.name), show(info.mapType), show(info.parentMapID)) or ""
        return "WERT", show(id) .. extra
    end)
    check(R, "GetInstanceInfo", function()
        local name, kind, diff, diffName, _, _, _, id = call("GetInstanceInfo")
        return "WERT", showAll(name, kind, diff, diffName, id)
    end)
    check(R, "GetRealZoneText", function() return "WERT", show(call("GetRealZoneText")) end)
    -- F-254 (D-182): the copy of the dungeon the run learned from a creature's zoneUID, to check in the game that
    -- it stays the same in one copy and changes after a reset
    if ns.Runs and ns.Runs.CopyInfo then
        check(R, L["Dungeon-Kopie (zoneUID)"], function()
            local mine, last, resets, why = ns.Runs.CopyInfo()
            local lastText = last and L["zuletzt %d (Karte %d, Server %s, NPC %s, %s, vor %d s)"]:format(last.zuid, last.map,
                show(last.server), show(last.npc), tostring(last.source), math.max(0, time() - (last.at or time())))
                or L["noch keine Kreatur gelesen"]
            local state = (why == "outside" and L["nicht in einem 5er-Dungeon"]) or (why == "several" and L["Karte mehrerer Dungeons: keine Prüfung"])
                or (why == "quiet" and L["nach einem Weltwechsel: kurz keine Prüfung"])
                or (mine and L["Lauf in Kopie %d"]:format(mine)) or L["Lauf ohne Kopie"]
            return "WERT", L["%s; %s; %d neue Kopien seit dem Login"]:format(state, lastText, resets or 0)
        end)
    end
end

---------------------------------------------------------------------------
-- Lockdowns at the time of the test
---------------------------------------------------------------------------
local function sectionLock(R)
    check(R, "InCombatLockdown", function() return "WERT", show(call("InCombatLockdown")) end)
    check(R, "C_ChatInfo.InChatMessagingLockdown", function() return "WERT", show(call("C_ChatInfo.InChatMessagingLockdown")) end)
    local kinds = {}
    local enum = _G.Enum and Enum.AddOnRestrictionType
    if type(enum) == "table" then
        for name, v in pairs(enum) do if type(v) == "number" then kinds[#kinds + 1] = { v, name } end end
    end
    if #kinds == 0 then kinds = { { 1, "Encounter" }, { 5, "Chat" } } end
    table.sort(kinds, function(a, b) return a[1] < b[1] end)
    if not fn("C_RestrictedActions.IsAddOnRestrictionActive") then
        add(R, FEHLT, "C_RestrictedActions.IsAddOnRestrictionActive", L["fehlt"])
    else
        for _, k in ipairs(kinds) do
            check(R, ("IsAddOnRestrictionActive(%d %s)"):format(k[1], k[2]), function()
                return "WERT", show(C_RestrictedActions.IsAddOnRestrictionActive(k[1]))
            end)
        end
    end
    check(R, "C_InstanceEncounter.IsEncounterInProgress", function() return "WERT", show(call("C_InstanceEncounter.IsEncounterInProgress")) end)
    check(R, L["Amisia-Warteschlangen"], function()
        return "WERT", L["Chat %s, Addon %s, angehalten %s"]:format(show(ns.ChatQueueSize and ns.ChatQueueSize()),
            show(ns.CommQueueSize and ns.CommQueueSize()), show(ns.CommHeld and ns.CommHeld()))
    end)
end

---------------------------------------------------------------------------
-- Names: what the client hands out where
---------------------------------------------------------------------------
local function sectionNames(R)
    -- both values always: the question is what the second one holds (surname, realm or nil)
    check(R, "UnitName(\"player\")", function()
        local name, second = call("UnitName", "player")
        return "WERT", showAll(name, second)
    end)
    check(R, "UnitFullName(\"player\")", function()
        if not fn("UnitFullName") then return "WERT", L["fehlt"] end
        local name, second = UnitFullName("player")
        return "WERT", showAll(name, second)
    end)
    check(R, "GetNormalizedRealmName", function() return "WERT", show(call("GetNormalizedRealmName")) end)
    check(R, L["Amisia liest dich als"], function() return "WERT", show(ns.UnitFullName("player")) end)
    local n = 0
    check(R, "GetNumGroupMembers", function()
        n = tonumber(call("GetNumGroupMembers")) or 0
        return "WERT", show(n)
    end)
    local raid = fn("IsInRaid") and IsInRaid() or false
    for i = 1, math.min(n, 5) do
        check(R, ("GetRaidRosterInfo(%d)"):format(i), function()
            local name, rank, sub = call("GetRaidRosterInfo", i)
            local unit = raid and ("raid" .. i) or (i == 1 and "player" or ("party" .. (i - 1)))
            return "WERT", L["%s, Rang %s, Gruppe %s; UnitName(%s) = %s"]:format(show(name), show(rank), show(sub), unit,
                showAll(UnitName(unit), (select(2, UnitName(unit)))))
        end)
    end
    if n == 0 then add(R, "WERT", L["Raidliste"], L["nicht in einer Gruppe, nicht prüfbar"]) end
    check(R, L["Ziel##Selbsttest"], function()
        local exists = fn("UnitExists") and UnitExists("target")
        if exists == nil then exists = UnitName("target") ~= nil end
        if not isSecret(exists) and not exists then return "WERT", L["kein Ziel"] end
        local cls = fn("UnitClassification") and UnitClassification("target")
        return "WERT", L["UnitName %s, Art %s, GUID %s"]:format(showAll(UnitName("target")), show(cls), show(UnitGUID("target")))
    end)
    check(R, L["CHAT_MSG_ADDON eigenes Echo"], function() return "WERT", seenText(seen.addonOwn, true) end)
    check(R, L["CHAT_MSG_ADDON fremder Absender"], function() return "WERT", seenText(seen.addonOther, true) end)
    check(R, L["CHAT_MSG_WHISPER Absender"], function() return "WERT", seenText(seen.whisper) end)
    check(R, L["CHAT_MSG_WHISPER_INFORM Ziel"], function() return "WERT", seenText(seen.inform) end)
    check(R, "GetGuildRosterInfo(1)", function()
        if not (fn("IsInGuild") and IsInGuild()) then return "WERT", L["keine Gilde"] end
        local name, rankName, rankIndex = call("GetGuildRosterInfo", 1)
        return "WERT", showAll(name, rankName, rankIndex)
    end)
end

---------------------------------------------------------------------------
-- Addon messages and packing
---------------------------------------------------------------------------
local ENCODING = { "SerializeCBOR", "DeserializeCBOR", "CompressString", "DecompressString", "EncodeBase64", "DecodeBase64" }

local function same(a, b, depth)
    depth = depth or 0
    if depth > 20 then return false end
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then
        if type(a) == "number" then return math.abs(a - b) < 1e-9 end
        return a == b
    end
    for k, v in pairs(a) do if not same(v, b[k], depth + 1) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local SAMPLE = {
    name = "Vulo Sturmwind", text = "Grüße aus Sturmwind", n = 123456, f = 1.5, yes = true, -- l10n-ok: test data for the round trip, never shown
    list = { 1, 2, 3, 5, 8, 13 }, nested = { a = { b = { c = "tief" } }, filler = string.rep("Amisia ", 40) },
}

local function roundTrip(R)
    local api = _G.C_EncodingUtil
    local method = _G.Enum and Enum.CompressionMethod and Enum.CompressionMethod.Deflate
    check(R, "Enum.CompressionMethod.Deflate", function()
        if method == nil then return FEHLT, L["fehlt (Rückfall 0)"] end
        return "OK", show(method)
    end)
    method = method or 0
    local raw, packed, text, back
    check(R, "SerializeCBOR", function()
        raw = api.SerializeCBOR(SAMPLE)
        if type(raw) ~= "string" then return FEHLT, L["kein Text: %s"]:format(show(raw)) end
        return "OK", L["%d Bytes"]:format(#raw)
    end)
    if not raw then return end
    check(R, "CompressString(Deflate)", function()
        packed = api.CompressString(raw, method)
        if type(packed) ~= "string" then return FEHLT, L["kein Text: %s"]:format(show(packed)) end
        return "OK", L["%d Bytes"]:format(#packed)
    end)
    if not packed then return end
    check(R, "EncodeBase64", function()
        text = api.EncodeBase64(packed)
        if type(text) ~= "string" then return FEHLT, L["kein Text: %s"]:format(show(text)) end
        return "OK", L["%d Zeichen, %d Teile zu 200"]:format(#text, math.ceil(#text / 200))
    end)
    if not text then return end
    check(R, L["Zurück (Base64, Deflate, CBOR)"], function()
        local p = api.DecodeBase64(text)
        local r = type(p) == "string" and api.DecompressString(p, method)
        back = type(r) == "string" and api.DeserializeCBOR(r)
        if type(back) ~= "table" then return FEHLT, L["kein Ergebnis"] end
        if not same(SAMPLE, back) then return FEHLT, L["Ergebnis anders als das Original"] end
        return "OK", L["gleich"]
    end)
end

local function sectionComm(R)
    check(R, L["Präfixe"], function()
        local list = ns.CommPrefixResults and ns.CommPrefixResults() or {}
        if #list == 0 then return FEHLT, L["keine Anmeldung (Funktion fehlt)"] end
        local parts, bad = {}, false
        for _, r in ipairs(list) do
            local good = r.ok and (r.result == 0 or r.result == 1 or r.result == true)
            if not good then bad = true end
            parts[#parts + 1] = ("%s = %s"):format(r.prefix, r.ok and show(r.result) or L["Fehler %s"]:format(cut(r.result)))
        end
        return bad and FEHLT or "OK", table.concat(parts, ", ") .. L[" (0 neu, 1 schon angemeldet)"]
    end)
    if fn("C_ChatInfo.IsAddonMessagePrefixRegistered") then
        for _, p in ipairs({ "Amisia", "AmisiaD" }) do
            check(R, ("IsAddonMessagePrefixRegistered(%s)"):format(p), function()
                local on = C_ChatInfo.IsAddonMessagePrefixRegistered(p)
                return on and "OK" or FEHLT, show(on)
            end)
        end
    else
        add(R, "WERT", "C_ChatInfo.IsAddonMessagePrefixRegistered", L["fehlt"])
    end
    check(R, L["Addon-Nachrichten"], function()
        return "WERT", L["verfügbar %s, Abgleich an %s"]:format(show(ns.CommAvailable and ns.CommAvailable()), show(ns.RaidSyncReady and ns.RaidSyncReady()))
    end)
    check(R, L["Zähler"], function()
        local stats = ns.CommStats and ns.CommStats() or {}
        local keys = {}
        for k in pairs(stats) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        local parts = {}
        for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. show(stats[k]) end
        return "WERT", #parts > 0 and table.concat(parts, " ") or L["keine"]
    end)
    local api = _G.C_EncodingUtil
    if type(api) ~= "table" then
        add(R, FEHLT, "C_EncodingUtil", L["fehlt (kein Raid-Abgleich)"])
        return
    end
    local missing = {}
    for _, f in ipairs(ENCODING) do
        if type(api[f]) ~= "function" then missing[#missing + 1] = f end
    end
    if #missing > 0 then
        add(R, FEHLT, "C_EncodingUtil", L["%s fehlt"]:format(table.concat(missing, ", ")))
        return
    end
    add(R, "OK", "C_EncodingUtil", L["alle sechs Funktionen"])
    roundTrip(R)
    check(R, L["Abbild des neuesten Raids"], function()
        local s = ns.Active and ns.Active()
        if not s then
            local list = ns.Sessions and ns.Sessions() or {}
            s = list[#list]
        end
        if not s then return "WERT", L["noch kein Raid aufgezeichnet"] end
        if not ns.SyncBuild then return "WERT", L["nicht geladen"] end
        local sp, so = ns.SyncBuild(s)
        local pp, err = ns.CommPack(sp)
        local po = pp and ns.CommPack(so)
        if not pp or not po then return FEHLT, L["Packen fehlgeschlagen"] .. (err and (" (" .. err .. ")") or "") end
        local back = ns.CommUnpack(pp)
        return "OK", L["öffentlich %d Zeichen in %d Teilen, Offiziere %d Zeichen in %d Teilen, zurück %s"]:format(
            #pp, #ns.CommChunks(pp), #po, #ns.CommChunks(po), type(back) == "table" and L["lesbar"] or L["NICHT lesbar"])
    end)
end

---------------------------------------------------------------------------
-- Guild: roster readiness, rank flags, officer rights
---------------------------------------------------------------------------
local OFFICER_FLAG = 22

local function sectionGuild(R)
    local inGuild = false
    check(R, "IsInGuild", function()
        inGuild = call("IsInGuild") and true or false
        return "WERT", show(inGuild)
    end)
    if not inGuild then
        add(R, "WERT", L["Gilde"], L["nicht in einer Gilde, Gildenprüfungen entfallen"])
        return
    end
    check(R, "GetGuildInfo", function() return "WERT", showAll(call("GetGuildInfo", "player")) end)
    check(R, L["C_Club Gildenliste"], function()
        local id = call("C_Club.GetGuildClubId")
        if id == nil then return "WERT", L["keine Club-ID (noch nicht bereit?)"] end
        if isSecret(id) then return "WERT", L["Club-ID geheim"] end
        local members = call("C_Club.GetClubMembers", id)
        local count = type(members) == "table" and #members or 0
        local me
        if type(members) == "table" and fn("C_Club.GetMemberInfo") then
            for _, m in ipairs(members) do
                local info = C_Club.GetMemberInfo(id, m)
                if type(info) == "table" and not isSecret(info.isSelf) and info.isSelf then me = info break end
            end
        end
        local mine = me and L["; du: %s, Rang %s"]:format(show(me.name), show(me.guildRankOrder)) or L["; dich nicht gefunden"]
        return count > 0 and "OK" or "WERT", L["Club %s, %d Mitglieder%s"]:format(show(id), count, mine)
    end)
    check(R, "GetNumGuildMembers", function() return "WERT", showAll(call("GetNumGuildMembers")) end)
    local ranks = 0
    check(R, "GuildControlGetNumRanks", function()
        ranks = tonumber(call("GuildControlGetNumRanks")) or 0
        return "WERT", show(ranks)
    end)
    if not fn("C_GuildInfo.GuildControlGetRankFlags") then
        add(R, FEHLT, "C_GuildInfo.GuildControlGetRankFlags", L["fehlt (Rückfall über Rangzahl)"])
    else
        for r = 1, math.min(ranks, 10) do
            check(R, L["Rang %d"]:format(r), function()
                local name = fn("GuildControlGetRankName") and GuildControlGetRankName(r)
                local flags = C_GuildInfo.GuildControlGetRankFlags(r)
                if type(flags) ~= "table" then return "WERT", L["%s: keine Tabelle (%s)"]:format(show(name), show(flags)) end
                return "WERT", L["%s: %d Rechte, [%d] Offiziersrang = %s"]:format(show(name), #flags, OFFICER_FLAG, show(flags[OFFICER_FLAG]))
            end)
        end
    end
    check(R, "C_GuildInfo.IsGuildOfficer", function() return "WERT", show(call("C_GuildInfo.IsGuildOfficer")) end)
    check(R, "C_GuildInfo.CanEditOfficerNote", function() return "WERT", show(call("C_GuildInfo.CanEditOfficerNote")) end)
    check(R, L["Amisia hält dich für"], function()
        local verified = ns.IsVerifiedOfficer and ns.IsVerifiedOfficer(ns.UnitFullName("player"))
        return "WERT", L["Offiziersansicht %s, geprüfter Offizier %s"]:format(show(ns.IsOfficerView and ns.IsOfficerView()), show(verified))
    end)
end

---------------------------------------------------------------------------
-- Weekly reset, map and waypoint
---------------------------------------------------------------------------
local function sectionMap(R, opts)
    check(R, "C_DateAndTime.GetSecondsUntilWeeklyReset", function()
        local s = call("C_DateAndTime.GetSecondsUntilWeeklyReset")
        if type(s) ~= "number" or isSecret(s) then return "WERT", show(s) end
        return "WERT", L["%d s, also %s"]:format(s, date("%Y-%m-%d %H:%M", time() + s))
    end)
    local map = currentMap()
    check(R, "C_Map.CanSetUserWaypointOnMap", function()
        if not map then return "WERT", L["keine Karte"] end
        return "WERT", L["Karte %d: %s"]:format(map, show(call("C_Map.CanSetUserWaypointOnMap", map)))
    end)
    local pos
    check(R, "C_Map.GetPlayerMapPosition", function()
        if not map then return "WERT", L["keine Karte"] end
        pos = call("C_Map.GetPlayerMapPosition", map, "player")
        if type(pos) ~= "table" then return "WERT", show(pos) end
        local x, y = pos.x, pos.y
        if pos.GetXY then x, y = pos:GetXY() end
        pos = { x = x, y = y }
        return "WERT", showAll(x, y)
    end)
    -- the client's own entrances and flight points on this map: where it has them, Amisia shows none
    -- of that kind (MapPlaces.lua)
    for _, c in ipairs({ { "C_EncounterJournal.GetDungeonEntrancesForMap", "entrance", L["Eingänge"] },
                         { "C_TaxiMap.GetTaxiNodesForMap", "flight", L["Flugmeister"] } }) do
        check(R, c[1], function()
            if not fn(c[1]) then return "WERT", L["fehlt (Amisia zeigt die eigenen %s)"]:format(c[3]) end
            if not map then return "WERT", L["keine Karte"] end
            if not ns.Map or not ns.Map.ClientPlaces then return "WERT", L["keine Karte"] end
            local has, n, provider, pins = ns.Map.ClientPlaces(c[2], map)
            return "WERT", (has and L["Karte %d: %d Einträge, Anzeige der Karte %s, %d Pins des Spiels (Amisia zeigt keine eigenen %s)"]
                or L["Karte %d: %d Einträge, Anzeige der Karte %s, %d Pins des Spiels (Amisia zeigt die eigenen %s)"]):format(map, n or 0, show(provider), pins or 0, c[3])
        end)
    end
    check(R, "C_Map.HasUserWaypoint", function() return "WERT", show(call("C_Map.HasUserWaypoint")) end)
    check(R, "C_SuperTrack.IsSuperTrackingUserWaypoint", function() return "WERT", show(call("C_SuperTrack.IsSuperTrackingUserWaypoint")) end)
    check(R, "GetPlayerFacing", function() return "WERT", show(call("GetPlayerFacing")) end)
    -- the departure times (F-267): the own speed (0 while standing on a moving ship?), flight, the server's clock;
    -- ClosestGameObjectPosition only looked up, never called (D-20)
    for _, f in ipairs({ { "GetUnitSpeed", "player" }, { "UnitOnTaxi", "player" }, { "GetServerTime" } }) do
        check(R, f[1], function()
            if not fn(f[1]) then return "WERT", L["fehlt"] end
            return "WERT", showAll(call(f[1], f[2]))
        end)
    end
    check(R, "ClosestGameObjectPosition", function()
        return "WERT", fn("ClosestGameObjectPosition") and L["vorhanden (nicht aufgerufen)"] or L["fehlt"]
    end)
    if not opts.waypoint then
        add(R, "WERT", L["Wegpunkt setzen"], L["nicht versucht (/amisia selbsttest wegpunkt)"])
        return
    end
    check(R, L["Wegpunkt setzen"], function()
        if not map or not pos or type(pos.x) ~= "number" or isSecret(pos.x) then return FEHLT, L["keine Position auf der Karte"] end
        local point = call("UiMapPoint.CreateFromCoordinates", map, pos.x, pos.y)
        local ok = call("C_Map.SetUserWaypoint", point)
        if fn("C_SuperTrack.SetSuperTrackedUserWaypoint") then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
        local has = fn("C_Map.HasUserWaypoint") and C_Map.HasUserWaypoint()
        local tracked = fn("C_SuperTrack.IsSuperTrackingUserWaypoint") and C_SuperTrack.IsSuperTrackingUserWaypoint()
        return has and "OK" or FEHLT, L["Ergebnis %s, gesetzt %s, Wegweiser %s"]:format(show(ok), show(has), show(tracked))
    end)
end

---------------------------------------------------------------------------
-- Loot
---------------------------------------------------------------------------
local function lootMethodName(v)
    local enum = _G.Enum and Enum.LootMethod
    if type(enum) == "table" then
        for name, n in pairs(enum) do if n == v then return name end end
    end
    return nil
end

local function sectionLoot(R)
    check(R, L["Gruppe"], function()
        return "WERT", ("IsInGroup %s, IsInRaid %s"):format(show(fn("IsInGroup") and IsInGroup()), show(fn("IsInRaid") and IsInRaid()))
    end)
    check(R, "C_PartyInfo.GetLootMethod", function()
        local method, partyID, raidID = call("C_PartyInfo.GetLootMethod")
        local name = not isSecret(method) and lootMethodName(method)
        return "WERT", L["%s%s, Plündermeister Gruppe %s, Raid %s"]:format(show(method), name and (" " .. name) or "", show(partyID), show(raidID))
    end)
    check(R, "C_PartyInfo.GetAvailableLootMethods", function()
        if not fn("C_PartyInfo.GetAvailableLootMethods") then return "WERT", L["fehlt"] end
        if not (fn("IsInGroup") and IsInGroup()) then return "WERT", L["vorhanden, nur in einer Gruppe aussagekräftig"] end
        local r = { C_PartyInfo.GetAvailableLootMethods() }
        local list = {}
        local function addOne(v)
            local name = not isSecret(v) and lootMethodName(v)
            list[#list + 1] = show(v) .. (name and (" " .. name) or "")
        end
        if #r == 1 and type(r[1]) == "table" then
            for _, v in pairs(r[1]) do addOne(type(v) == "table" and (v.method or v.lootMethod) or v) end
        else
            for _, v in ipairs(r) do addOne(v) end
        end
        return "WERT", #list > 0 and table.concat(list, ", ") or L["(nichts)"]
    end)
    check(R, L["Lootfenster"], function()
        local n = fn("GetNumLootItems") and tonumber(GetNumLootItems()) or 0
        if n == 0 then return "WERT", L["keins offen (GetLootSourceInfo nicht prüfbar)"] end
        return "WERT", L["%d Plätze, GetLootSourceInfo(1) = %s"]:format(n, showAll(call("GetLootSourceInfo", 1)))
    end)
end

---------------------------------------------------------------------------
-- Atlases, templates, client functions, events
---------------------------------------------------------------------------
local ATLASES = {
    "Profession-Background-Overview", "Professions-background-summarylist", "Professions_Recipe_Active",
    "Professions_Recipe_Hover", "Professions-skillbar-bg", "Professions-skillbar-frame", "common-insideframe",
    "common-dropdown-bg", "common-search-border-left", "common-search-border-middle", "common-search-border-right",
    -- the quest giver marks on the world map, the dungeon and raid entrances (MapPlaces.lua)
    "QuestNormal", "Dungeon", "Raid",
    -- the badge of the dungeon quest givers on the world map (F-179, Gear/QuestGiverPins.lua)
    "questlog-questtypeicon-dungeon", "questlog-questtypeicon-raid",
    -- the page list and the search results: the auction house's category bars (W.NavBar)
    "auctionhouse-nav-button", "auctionhouse-nav-button-select", "auctionhouse-nav-button-highlight",
    "auctionhouse-nav-button-secondary", "auctionhouse-nav-button-secondary-select",
    "auctionhouse-nav-button-secondary-highlight",
}
for _, base in ipairs({ "common-dropdown-a-button", "common-dropdown-b-button" }) do
    ATLASES[#ATLASES + 1] = base
    for _, state in ipairs({ "hover", "pressed", "pressedhover", "open", "disabled" }) do
        ATLASES[#ATLASES + 1] = base .. "-" .. state
    end
end
for _, name in ipairs({ "common-dropdown-a-button-shadowless", "common-dropdown-a-button-hover-shadowless",
                        "common-dropdown-a-button-pressed-shadowless", "common-dropdown-a-button-pressedhover-shadowless",
                        "common-dropdown-a-button-open-shadowless", "common-dropdown-a-button-disabled-shadowless" }) do
    ATLASES[#ATLASES + 1] = name
end
-- the talent page (Pages/Talents.lua): the arrow heads of the client's talent window and its class
-- backgrounds
for _, name in ipairs({ "talents-arrow-head-yellow", "talents-arrow-head-gray", "talent-background-mage" }) do
    ATLASES[#ATLASES + 1] = name
end
-- the raid calendar window (UI/RaidCalendar.lua): the group finder's role and class icons
for _, name in ipairs({ "groupfinder-icon-role-large-tank", "groupfinder-icon-role-large-heal", "groupfinder-icon-role-large-dps",
                        "groupfinder-icon-class-warrior", "groupfinder-icon-class-priest" }) do
    ATLASES[#ATLASES + 1] = name
end

local function sectionAtlases(R)
    if not fn("C_Texture.GetAtlasInfo") then
        add(R, FEHLT, "C_Texture.GetAtlasInfo", L["fehlt (alle Atlanten im Rückfall)"])
        return
    end
    -- with the side bar's symbols (T.NAV_ICONS, D-70; the theme loads after this file)
    local atlases, files, taken = {}, {}, {}
    for _, a in ipairs(ATLASES) do atlases[#atlases + 1] = a end
    for key, def in pairs(ns.Theme and ns.Theme.NAV_ICONS or {}) do
        if def.atlas and not taken[def.atlas] then atlases[#atlases + 1] = def.atlas end
        if def.file and not taken[def.file] then files[#files + 1] = def.file end
        taken[def.atlas or def.file or key] = true
    end
    table.sort(files)
    local okCount = 0
    for _, a in ipairs(atlases) do
        local ok, info = pcall(C_Texture.GetAtlasInfo, a)
        if not ok then
            add(R, "FEHLER", "Atlas " .. a, cut(info))
        elseif type(info) == "table" then
            okCount = okCount + 1
        else
            add(R, FEHLT, "Atlas " .. a, L["nicht im Client"])
        end
    end
    add(R, okCount == #atlases and "OK" or "WERT", L["Atlanten"], L["%d von %d vorhanden"]:format(okCount, #atlases))
    -- the side bar's symbol files: a missing one leaves its row without a symbol
    if fn("GetFileIDFromPath") then
        local missing = {}
        for _, file in ipairs(files) do
            if GetFileIDFromPath(file) == nil then missing[#missing + 1] = file:match("[^\\]+$") or file end
        end
        add(R, #missing == 0 and "OK" or "WERT", L["Symbole der Seitenleiste"],
            #missing == 0 and L["%d von %d vorhanden"]:format(#files, #files) or L["fehlen: %s"]:format(table.concat(missing, ", ")))
    else
        add(R, "WERT", L["Symbole der Seitenleiste"], L["GetFileIDFromPath fehlt, nicht prüfbar"])
    end
    -- the sizes the layout scales from (dropdown arrow, head bar)
    local sizes = {}
    for _, name in ipairs({ "common-dropdown-a-button", "Professions-skillbar-bg", "Professions-skillbar-frame" }) do
        local info = C_Texture.GetAtlasInfo(name)
        sizes[#sizes + 1] = ("%s %sx%s"):format(name, info and tostring(info.width) or "?", info and tostring(info.height) or "?")
    end
    add(R, "WERT", L["Atlasgrößen"], table.concat(sizes, ", "))
end

-- The dungeon images (DungeonArt.lua): every file id of the client's loading screens, drawn once on
-- a hidden texture; SetTexture answers whether the client has the file. And the boss model's frame.
local artTexture, artModel, dollModel
local function sectionArt(R)
    local A = ns.DUNGEON_ART
    if not A or type(A) ~= "table" or type(A.D) ~= "table" then
        add(R, FEHLT, L["Dungeonbilder"], L["keine Bilddaten"])
        return
    end
    local ids, have = {}, {}
    local function take(a)
        if type(a) == "table" and type(a[1]) == "number" and not have[a[1]] then
            have[a[1]] = true
            ids[#ids + 1] = a[1]
        end
    end
    for _, a in pairs(A.D) do take(a) end
    for _, a in pairs(type(A.S) == "table" and A.S or {}) do take(a) end
    take(A.party)
    take(A.raid)
    table.sort(ids)
    -- the pictures of the addon's own folder (D-230)
    for _, path in pairs(type(A.P) == "table" and A.P or {}) do ids[#ids + 1] = path end
    if not artTexture then
        local f = CreateFrame("Frame", nil, UIParent)
        f:Hide()
        artTexture = f:CreateTexture()
    end
    local found, missing, silent = 0, {}, 0
    for _, id in ipairs(ids) do
        local good, res = pcall(artTexture.SetTexture, artTexture, id)
        if not good or res == false then
            missing[#missing + 1] = tostring(id)
        elseif res == true then
            found = found + 1
        else
            silent = silent + 1
        end
    end
    if #missing > 0 then
        add(R, FEHLT, L["Dungeonbilder"], L["%d von %d fehlen: %s"]:format(#missing, #ids, table.concat(missing, ", ")))
    elseif silent > 0 then
        add(R, "WERT", L["Dungeonbilder"], L["%d Dateien, SetTexture ohne Antwort"]:format(#ids))
    else
        add(R, "OK", L["Dungeonbilder"], L["%d von %d vorhanden"]:format(found, #ids))
    end
    -- which picture each raid shows (D-192): a journal picture by its file name, else where it came from
    local Dn = ns.Dungeons
    if Dn and Dn.Art and Dn.Facts then
        local SRC = { own = L["eigenes Ladebild"], picture = L["Bild aus Amisia"], stand = L["Ersatzbild"], general = L["allgemeines Bild"] }
        local parts = {}
        for _, e in ipairs(Dn.Facts() or {}) do
            if type(e) == "table" and e.kind == "raid" then
                local file, _, src = Dn.Art(e.key)
                local label = src == "journal" and (tostring(file):match("[^\\]+$") or "?") or SRC[src] or "-"
                parts[#parts + 1] = ("%s: %s"):format(e.name or e.key, label)
            end
        end
        if #parts > 0 then add(R, "WERT", L["Raidbilder"], table.concat(parts, ", ")) end
    end
    -- the display ids the round boss portraits read this session (D-193): NPC=display id ("-" none), after
    -- how many asks, "*" a probe used before, the newest first; the user compares them with the pictures
    local W = ns.W
    if type(SetPortraitTextureFromCreatureDisplayID) ~= "function" then
        add(R, "WERT", L["Bossbilder"], L["SetPortraitTextureFromCreatureDisplayID fehlt: Modelle statt Bilder"])
    elseif W and W.PortraitLog then
        local log, parts = W.PortraitLog(), {}
        for i = #log, 1, -1 do   -- the newest first: a long line is cut at its end
            local e = log[i]
            parts[#parts + 1] = ("%d=%s/%d%s"):format(e.npc, e.id and tostring(e.id) or "-", e.tries, e.again and "*" or "")
        end
        add(R, "WERT", L["Bossbilder"], #parts > 0 and L["%d gelernt: %s"]:format(#parts, table.concat(parts, ", "))
            or L["noch keins: erst eine Bossliste öffnen"])
    end
    check(R, L["Bossmodell"], function()
        -- made once per session, as the template frames
        if not artModel then
            local good, m = pcall(CreateFrame, "PlayerModel", nil, UIParent)
            artModel = good and m or false
        end
        local good, m = artModel ~= false, artModel
        if not good or not m then return "WERT", L["kein PlayerModel (kein Bossmodell)"] end
        m:Hide()
        if type(m.SetCreature) == "function" then return "OK", L["SetCreature vorhanden"] end
        return "WERT", L["SetCreature fehlt (kein Bossmodell)"]
    end)
    -- the character model of the page Ausrüstungsplaner (F-110, D-80): a DressUpModel that wears the
    -- player (SetUnit), undresses and tries items on
    check(R, L["Charaktermodell"], function()
        if not dollModel then
            local good, m = pcall(CreateFrame, "DressUpModel", nil, UIParent)
            dollModel = good and m or false
        end
        local m = dollModel
        if not m then return FEHLT, L["kein DressUpModel (keine Puppe im Ausrüstungsplaner)"] end
        m:Hide()
        local lacks = {}
        for _, method in ipairs({ "SetUnit", "Undress", "TryOn" }) do
            if type(m[method]) ~= "function" then lacks[#lacks + 1] = method end
        end
        if #lacks > 0 then return FEHLT, L["DressUpModel ohne %s (keine Puppe im Ausrüstungsplaner)"]:format(table.concat(lacks, ", ")) end
        return "OK", L["DressUpModel, SetUnit, Undress, TryOn vorhanden"]
    end)
    -- the slot buttons of the game's character window the right-click card hooks (F-125)
    check(R, L["Charakterfenster-Slots"], function()
        local n = ns.SlotCardHook and ns.SlotCardHook() or 0
        if n == 0 then return FEHLT, L["keine Slot-Knöpfe gefunden (kein Rechtsklick auf Slots)"] end
        if n < 17 then return "WERT", L["%d von 17 Slot-Knöpfen gefunden"]:format(n) end
        return "OK", L["17 Slot-Knöpfe, Rechtsklick an"]
    end)
end

-- kind, template, the parts Amisia needs from it (as the widgets probe them); forever: needed on Forever
-- only (TBC and Era draw the fallback, D-57)
local TEMPLATES = {
    { "Frame", "PortraitFrameTemplate", { "TitleContainer", "CloseButton", "SetTitle", "SetPortraitToAsset" } },
    { "Button", "UIPanelCloseButton", {} },
    { "Button", "SharedButtonSmallTemplate", { "Left", "Right", "Center" } },
    { "Button", "UIPanelButtonTemplate", {} },
    { "CheckButton", "MinimalCheckboxTemplate", { "SetChecked", "GetChecked" } },
    { "EditBox", "InputBoxTemplate", { "Left" } },
    { "EditBox", "SearchBoxTemplate", { "Left", "Instructions", "clearButton" } },
    { "Button", "ListHeaderVisualTemplate, ListHeaderCodeTemplate", { "ButtonText", "SetClickHandler", "SetHeaderText" }, forever = true },
    { "EventFrame", "MinimalScrollBar", { "SetScrollPercentage", "RegisterCallback" } },
    { "Frame", "LargeSideTabButtonTemplate", { "SetCustomOnMouseUpHandler", "Icon", "SetChecked" }, forever = true },
    { "Button", "PanelTabButtonTemplate", { "Text", "Left", "LeftActive" } },
    { "Button", "TooltipBackdropTemplate", { "NineSlice" } },
}

-- Test frames are made once per session and kept hidden under one hidden holder (a frame cannot be
-- destroyed); a second run reuses the answers.
local holder
local templateAnswers = {}

local function tryTemplate(t)
    local key = t[2]
    if templateAnswers[key] then return templateAnswers[key] end
    if not holder then
        holder = CreateFrame("Frame", nil, UIParent)
        holder:Hide()
    end
    local ok, f = pcall(CreateFrame, t[1], nil, holder, t[2])
    local answer
    if not ok then
        answer = { FEHLT, cut(f) }
    elseif not f then
        answer = { FEHLT, L["kein Rahmen"] }
    else
        if f.Hide then pcall(f.Hide, f) end
        local lacking = {}
        for _, part in ipairs(t[3]) do
            if f[part] == nil then lacking[#lacking + 1] = part end
        end
        if #lacking > 0 then
            answer = { FEHLT, L["Teile fehlen: %s"]:format(table.concat(lacking, ", ")) }
        else
            answer = { "OK", #t[3] > 0 and L["mit %s"]:format(table.concat(t[3], ", ")) or L["vorhanden"] }
        end
    end
    templateAnswers[key] = answer
    return answer
end

local function sectionTemplates(R)
    for _, t in ipairs(TEMPLATES) do
        check(R, t[2], function()
            local a = tryTemplate(t)
            if a[1] ~= "OK" and t.forever and not ns.FOREVER then return "WERT", L["fehlt, Ersatz von Amisia (nicht nötig)"] end
            return a[1], a[2]
        end)
    end
    if not ns.FOREVER then return end   -- the map pins load on Forever only
    -- Amisia's own layer of pins on the world map's canvas (no data provider, no pins of the canvas)
    check(R, L["Pin-Ebene der Weltkarte"], function()
        local layer = ns.Map and ns.Map.PinLayer and ns.Map.PinLayer()
        if layer then return "OK", L["vorhanden"] end
        -- before the login the layer is not made yet
        if not (IsLoggedIn and IsLoggedIn()) then return "WERT", L["noch nicht geladen"] end
        return FEHLT, L["fehlt (keine Pins auf der Karte)"]
    end)
end

-- Client functions Amisia calls; a missing one is a problem.
local REQUIRED = {
    "CreateFrame", "GetBuildInfo", "GetTime", "GetServerTime", "UnitName", "UnitGUID", "UnitClass", "UnitLevel",
    "UnitFactionGroup", "UnitIsUnit", "UnitIsDead", "UnitClassification", "UnitIsGroupLeader", "UnitIsGroupAssistant", "UnitPosition",
    "GetNormalizedRealmName", "GetNumGroupMembers", "GetRaidRosterInfo", "IsInGroup", "IsInRaid", "IsInInstance", "GetInstanceInfo",
    "GetRealZoneText", "GetZoneText", "InCombatLockdown", "IsAltKeyDown", "IsShiftKeyDown", "IsControlKeyDown",
    "GetCursorPosition", "IsInGuild", "GetGuildInfo", "GetNumGuildMembers", "GetGuildRosterInfo", "GuildControlGetNumRanks",
    "GuildControlGetRankName", "GetNumGuildBankTabs", "GetGuildBankTabInfo", "GetGuildBankItemInfo", "GetGuildBankItemLink",
    "GetCurrentGuildBankTab", "QueryGuildBankTab", "GetNumLootItems", "GetLootSlotInfo", "GetLootSlotLink", "GetLootSourceInfo",
    "GetMasterLootCandidate", "GiveMasterLoot", "GetLootRollItemLink", "HandleModifiedItemClick", "GetInventoryItemLink",
    "GetMerchantNumItems", "GetMerchantItemLink", "GetQuestID", "GetNumQuestRewards", "GetNumQuestChoices", "GetQuestItemLink",
    "GetQuestLogItemLink", "QuestInfo_Display", "GetTitleText", "GetObjectiveText", "C_MerchantFrame.GetItemInfo",
    "GetPlayerFacing", "StaticPopup_Show", "hooksecurefunc", "CreateVector2D", "CreateFromMixins",
    "Mixin", "issecretvalue",
    "C_ChatInfo.SendChatMessage", "C_ChatInfo.SendAddonMessage", "C_ChatInfo.RegisterAddonMessagePrefix",
    "C_ChatInfo.InChatMessagingLockdown", "C_RestrictedActions.IsAddOnRestrictionActive", "C_InstanceEncounter.IsEncounterInProgress",
    "C_PvP.IsActiveBattlefield", "C_Club.GetGuildClubId", "C_Club.GetClubMembers", "C_Club.GetMemberInfo",
    "C_GuildInfo.GuildControlGetRankFlags", "C_GuildInfo.IsGuildOfficer", "C_GuildInfo.CanEditOfficerNote", "C_GuildInfo.GuildRoster",
    "C_FriendList.GetNumFriends", "C_FriendList.GetFriendInfoByIndex", "C_PartyInfo.GetLootMethod",
    "C_DateAndTime.GetSecondsUntilWeeklyReset", "C_Item.GetItemInfo", "C_Item.GetItemInfoInstant", "C_Item.GetItemStats",
    "C_Item.GetItemCount", "C_Item.GetItemIconByID", "C_Item.RequestLoadItemDataByID", "C_Item.IsItemDataCachedByID",
    "C_Item.DoesItemExistByID", "C_Container.GetContainerNumSlots", "C_Container.GetContainerItemID",
    "C_Container.GetContainerItemLink", "C_Bank.FetchPurchasedBankTabIDs", "C_TooltipInfo.GetItemByID",
    "TooltipDataProcessor.AddTooltipPostCall", "C_QuestLog.IsQuestFlaggedCompleted", "C_QuestLog.GetTitleForQuestID",
    "C_SpecializationInfo.GetSpecializationInfo", "C_SkillInfo.GetNumSkillLines", "C_SkillInfo.GetSkillLineInfo",
    "C_ClassColor.GetClassColor", "C_AuctionHouse.GetBrowseResults", "C_Texture.GetAtlasInfo", "C_Timer.After", "C_Timer.NewTicker",
    "C_Map.GetBestMapForUnit", "C_Map.GetMapInfo", "C_Map.GetAreaInfo", "C_Map.GetPlayerMapPosition", "C_Map.GetMapRectOnMap",
    "C_Map.GetWorldPosFromMapPos", "C_Map.CanSetUserWaypointOnMap", "C_Map.SetUserWaypoint", "C_Map.ClearUserWaypoint",
    "C_Map.GetUserWaypoint", "C_Map.GetUserWaypointHyperlink", "C_Map.GetUserWaypointPositionForMap",
    "C_SuperTrack.SetSuperTrackedUserWaypoint", "UiMapPoint.CreateFromCoordinates", "ScrollUtil.InitScrollFrameWithScrollBar",
    "ChatFrameUtil.InsertLink",
}
ST.REQUIRED = REQUIRED

-- Functions only some clients have; Amisia copes without them, the report says which exist.
local OPTIONAL = {
    "ChatEdit_InsertLink", "UnitFullName", "GetItemStats", "GetItemInfo", "GetTalentTabInfo", "GetSkillLineInfo", "GetNumSkillLines",
    "GetCritChanceFromAgility", "GetSpellCritChanceFromIntellect", "GetAttackPowerForStat", "GetCombatRatingBonus",
    "C_PartyInfo.GetAvailableLootMethods", "C_ChatInfo.IsAddonMessagePrefixRegistered",
    "C_EventUtils.IsEventValid", "C_Map.HasUserWaypoint", "C_SuperTrack.IsSuperTrackingUserWaypoint", "C_QuestLog.IsOnQuest",
    -- how ns.MapShowOnWorldMap opens the world map: the client's own handler of WORLD_MAP_OPEN opens
    -- it untainted (D-64); without it Amisia asks for M
    "C_Map.OpenWorldMap",
    -- the source collector: the quest level from either generation of the quest log, the reputation
    -- line of a merchant's item
    "C_QuestLog.GetLogIndexForQuestID", "C_QuestLog.GetInfo", "GetQuestLogIndexByID", "GetQuestLogTitle",
    "C_TooltipInfo.GetMerchantItem",
    -- the merchant's prices before Forever 1.60.1.70245 (C_MerchantFrame.GetItemInfo since)
    "GetMerchantItemInfo",
    -- the quest tracker: all done quests in one call (else one call per quest), the race for race
    -- quests
    "C_QuestLog.GetAllCompletedQuestIDs", "UnitRace",
    -- the talent calculator: the live talents and the client's own texts
    "C_ClassTalents.GetActiveConfigID", "C_Traits.GetConfigInfo", "C_Traits.GetNodeInfo", "C_Traits.GetTreeCurrencyInfo",
    "C_Traits.GetTraitDescription", "C_Traits.GetGroupDisplayInfoByTreeID", "C_Spell.GetSpellName", "C_Spell.GetSpellTexture",
    -- the dungeon view: the dressing room on Ctrl-click, the quest XP
    "DressUpLink", "IsModifiedClick", "GetRewardXP", "GetQuestLogRewardXP",
    -- the quest scan's rewards by id (D-107; /amisia selbsttest daten names both forms and what they give)
    "GetNumQuestLogRewards", "GetQuestLogRewardInfo", "GetNumQuestLogChoices", "GetQuestLogChoiceInfo",
    "GetQuestLogRewardMoney", "C_QuestLog.GetQuestLogRewardXP",
    -- the professions page: a spell's description once the client has loaded it
    "C_Spell.RequestLoadSpellData", "C_Spell.IsSpellDataCached",
    -- the guild crafters: a whisper with a prefilled question (else the chat line opened by hand)
    "ChatFrameUtil.SendTellWithMessage", "ChatFrame_OpenChat",
    -- the group loot roll log: the client's own roll list (Forever's loot history), the item of a roll
    "C_LootHistory.GetSortedInfoForDrop", "C_LootHistory.GetAllEncounterInfos", "GetLootRollItemInfo", "RollOnLoot", "Menu.ModifyMenu",
    -- the scrolls page: which spells (charm, Study, Research) the mage knows
    "IsPlayerSpell", "C_SpellBook.IsSpellKnown", "IsSpellKnown",
    -- the guild bank log (BankLog.lua reads nothing without them)
    "QueryGuildBankLog", "GetNumGuildBankTransactions", "GetGuildBankTransaction", "GetNumGuildBankMoneyTransactions",
    "GetGuildBankMoneyTransaction",
    -- the trade helper: the bag item's GUID, bound state and trade time, the trade window, the cursor
    "C_Item.GetItemGUID", "C_Item.DoesItemExist", "C_Item.IsBound", "C_TooltipInfo.GetBagItem",
    "C_Container.GetContainerItemInfo", "C_Container.PickupContainerItem", "C_Container.SplitContainerItem", "ClickTradeButton",
    "GetTradePlayerItemInfo", "GetTradeTargetItemInfo", "GetTradeTargetItemLink", "GetPlayerTradeMoney", "GetTargetTradeMoney",
    "GetTradePlayerItemLink", "CursorHasItem", "ClearCursor", "GetGameMessageInfo",
    -- the places on the world map: the client's own entrances and flight points (then Amisia leaves
    -- that kind out)
    "C_EncounterJournal.GetDungeonEntrancesForMap", "C_TaxiMap.GetTaxiNodesForMap",
    -- the duellists' specialisation: inspecting them (Duels.lua, F-114)
    "NotifyInspect", "CanInspect", "ClearInspectPlayer",
    -- the player tooltip's gear line (UnitInfo.lua, F-169): another player's items, the inspect range
    "GetInventoryItemID", "CheckInteractDistance", "C_Item.GetDetailedItemLevelInfo", "GetAverageItemLevel",
    -- clearing quest items away (QuestItems.lua, F-173): the bag slot's quest mark, the turn-in's items,
    -- the log's objectives, the cursor and deleting it (only looked up here, never called)
    "C_Container.GetContainerItemQuestInfo", "GetQuestID", "GetNumQuestItems",
    "C_QuestLog.GetQuestObjectives", "C_QuestLog.GetNumQuestLogEntries", "GetCursorInfo", "DeleteCursorItem",
    "PickupContainerItem",
    -- the own characters (module Charaktere, F-292): gold, rest, the mailbox, free bag slots
    "GetMoney", "GetXPExhaustion", "IsResting", "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxItem",
    "GetInventoryItemDurability", "C_Container.GetContainerNumFreeSlots",
}
ST.OPTIONAL = OPTIONAL

-- Objects of the client Amisia builds on.
local OBJECTS = {
    "UIParent", "GameTooltip", "ItemRefTooltip", "DEFAULT_CHAT_FRAME", "Minimap", "WorldMapFrame", "UISpecialFrames",
    "StaticPopupDialogs", "RAID_CLASS_COLORS", "ChatFontNormal",
    "LOCALIZED_CLASS_NAMES_MALE", "GroupLootFrame1", "QuestInfoFrame", "QuestInfoRewardsFrame",
}
ST.OBJECTS = OBJECTS

-- One line for a list: OK with the count when all are there, else FEHLT naming the missing ones.
local function listLine(R, label, total, missing, what)
    if #missing == 0 then
        add(R, "OK", label, L["alle %d %s"]:format(total, what))
    else
        add(R, FEHLT, label, L["%d von %d fehlen: %s"]:format(#missing, total, table.concat(missing, ", ")))
    end
end

local function sectionFunctions(R)
    local missing = {}
    for _, path in ipairs(REQUIRED) do
        if not fn(path) then missing[#missing + 1] = path end
    end
    listLine(R, L["Funktionen"], #REQUIRED, missing, L["vorhanden"])
    local have, lack = {}, {}
    for _, path in ipairs(OPTIONAL) do
        if fn(path) then have[#have + 1] = path else lack[#lack + 1] = path end
    end
    add(R, "WERT", L["Wahlweise vorhanden"], #have > 0 and table.concat(have, ", ") or L["keine"])
    add(R, "WERT", L["Wahlweise fehlend"], #lack > 0 and table.concat(lack, ", ") or L["keine"])
    check(R, L["Chat-Link-Alias"], function()
        return "WERT", ("ChatEdit_InsertLink %s, ChatFrameUtil.InsertLink %s"):format(fn("ChatEdit_InsertLink") and L["da"] or L["fehlt"],
            fn("ChatFrameUtil.InsertLink") and L["da"] or L["fehlt"])
    end)
    -- the canvas Amisia's pin layer hangs on (read only)
    check(R, "WorldMapFrame.ScrollContainer.Child", function()
        local w = _G.WorldMapFrame
        local sc = type(w) == "table" and w.ScrollContainer
        local ok = type(sc) == "table" and type(sc.Child) == "table"
        return ok and "OK" or FEHLT, ok and L["vorhanden"] or L["fehlt (keine Pins auf der Karte)"]
    end)
    local lackObjects = {}
    for _, name in ipairs(OBJECTS) do
        if _G[name] == nil then lackObjects[#lackObjects + 1] = name end
    end
    listLine(R, L["Objekte"], #OBJECTS, lackObjects, L["vorhanden"])
end

local EVENTS = {
    "ACTIVE_TALENT_GROUP_CHANGED", "ADDON_LOADED", "ADDON_RESTRICTION_STATE_CHANGED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
    "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED", "BANKFRAME_OPENED",
    "BOSS_KILL", "CHARACTER_POINTS_CHANGED", "CHAT_MSG_ADDON", "CHAT_MSG_LOOT", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_RAID_WARNING", "CHAT_MSG_SYSTEM", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_CHANNEL",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "ENCOUNTER_END", "ENCOUNTER_START", "GET_ITEM_INFO_RECEIVED", "GROUP_ROSTER_UPDATE",
    "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_UPDATE_TABS", "GUILDBANKLOG_UPDATE", "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED",
    "ITEM_DATA_LOAD_RESULT", "ITEM_SEARCH_RESULTS_UPDATED", "LOOT_CLOSED",
    "LOOT_OPENED", "LOOT_SLOT_CLEARED", "MERCHANT_SHOW", "PLAYERBANKSLOTS_CHANGED", "PLAYER_ENTERING_WORLD",
    "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_LOGIN", "PLAYER_TALENT_UPDATE", "PLAYER_TARGET_CHANGED",
    "QUEST_ACCEPTED", "QUEST_COMPLETE", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_REMOVED", "QUEST_TURNED_IN", "SKILL_LINES_CHANGED", "START_LOOT_ROLL", "TRAIT_CONFIG_UPDATED", "USER_WAYPOINT_UPDATED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "NEW_RECIPE_LEARNED",
    "SPELL_DATA_LOAD_RESULT", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "GUILD_ROSTER_UPDATE",
    "LOOT_ROLLS_COMPLETE", "LOOT_ITEM_ROLL_WON", "LOOT_HISTORY_UPDATE_DROP",
    "TRADE_SHOW", "TRADE_CLOSED", "TRADE_ACCEPT_UPDATE", "TRADE_PLAYER_ITEM_CHANGED", "UI_INFO_MESSAGE",
    -- the learned entrances (MapPlaces.lua)
    "LOADING_SCREEN_ENABLED", "PLAYER_LEAVING_WORLD", "CONFIRM_SUMMON",
    -- the own characters (module Charaktere, F-292)
    "PLAYER_MONEY", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING", "UPDATE_INVENTORY_DURABILITY",
    "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
}
ST.EVENTS = EVENTS

local function sectionEvents(R)
    local valid = fn("C_EventUtils.IsEventValid")
    if not valid then
        add(R, "WERT", L["Ereignisse"], L["nicht prüfbar (C_EventUtils.IsEventValid fehlt)"])
        return
    end
    local missing = {}
    for _, e in ipairs(EVENTS) do
        local ok, on = pcall(valid, e)
        if not ok then
            add(R, "FEHLER", e, cut(on))
        elseif not on then
            missing[#missing + 1] = e
        end
    end
    listLine(R, L["Ereignisse"], #EVENTS, missing, L["bekannt"])
end

---------------------------------------------------------------------------
-- Item constants and the stat keys the scoring reads
---------------------------------------------------------------------------
local LOOT_STRINGS = { "LOOT_ITEM", "LOOT_ITEM_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED",
                       "LOOT_ITEM_PUSHED_MULTIPLE", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }

local function sectionItems(R)
    check(R, "Enum.ItemClass", function()
        local c = _G.Enum and Enum.ItemClass
        if type(c) ~= "table" then return FEHLT, L["fehlt (Rückfall Handwerkswaren 7, Reagenzien 5)"] end
        local bad = c.Tradegoods == nil or c.Reagent == nil
        return bad and FEHLT or "OK", ("Tradegoods %s, Reagent %s, Recipe %s"):format(show(c.Tradegoods), show(c.Reagent), show(c.Recipe))
    end)
    for _, key in ipairs({ "ITEM_MIN_SKILL", "ITEM_REQ_SKILL", "ITEM_CLASSES_ALLOWED", "RESISTANCE0_NAME" }) do
        check(R, key, function()
            local v = _G[key]
            if v == nil then return "WERT", L["fehlt"] end
            return "WERT", show(v)
        end)
    end
    -- the roll lines of group loot (GroupRolls.lua): a client without some of them still logs the rest
    local GR = ns.GroupRolls
    if GR and GR.LINES then
        local have, lack = 0, {}
        for _, d in ipairs(GR.LINES) do
            if type(_G[d[1]]) == "string" then have = have + 1 else lack[#lack + 1] = d[1] end
        end
        add(R, "WERT", L["Würfel-Texte"], L["%d von %d%s"]:format(have, #GR.LINES, #lack > 0 and L["; fehlen: %s"]:format(table.concat(lack, ", ")) or ""))
    end
    local lootMissing = {}
    for _, key in ipairs(LOOT_STRINGS) do
        if type(_G[key]) ~= "string" then lootMissing[#lootMissing + 1] = key end
    end
    if #lootMissing > 0 then
        add(R, FEHLT, L["Loot-Texte"], L["%s fehlt"]:format(table.concat(lootMissing, ", ")))
    else
        add(R, "OK", L["Loot-Texte"], L["alle %d (LOOT_ITEM ...)"]:format(#LOOT_STRINGS))
    end
    local stat = ns.Gear and ns.Gear.STAT
    check(R, L["ITEM_MOD-Texte"], function()
        if type(stat) ~= "table" then return "WERT", L["keine Wertungstabelle"] end
        local total, missing = 0, {}
        for key in pairs(stat) do
            if key:find("^ITEM_MOD_.*_SHORT$") or key:find("^EMPTY_SOCKET_") then
                total = total + 1
                if type(_G[key]) ~= "string" then missing[#missing + 1] = key end
            end
        end
        table.sort(missing)
        if #missing == 0 then return "OK", L["alle %d vorhanden"]:format(total) end
        return "WERT", L["%d von %d fehlen: %s"]:format(#missing, total, table.concat(missing, ", "))
    end)
    check(R, L["C_Item.GetItemStats (getragenes Item)"], function()
        local link
        for slot = 1, 18 do
            local l = fn("GetInventoryItemLink") and GetInventoryItemLink("player", slot)
            if type(l) == "string" and not isSecret(l) then link = l break end
        end
        if not link then return "WERT", L["nichts angelegt"] end
        local raw = call("C_Item.GetItemStats", link)
        if type(raw) ~= "table" then return "WERT", ("%s: %s"):format(link, show(raw)) end
        local keys, unknown = {}, {}
        for k in pairs(raw) do
            keys[#keys + 1] = tostring(k)
            if type(stat) == "table" and not stat[k] then unknown[#unknown + 1] = tostring(k) end
        end
        table.sort(keys)
        table.sort(unknown)
        return "WERT", ("%s: %s%s"):format(link, table.concat(keys, " "), #unknown > 0 and L["; unbekannt: %s"]:format(table.concat(unknown, " ")) or "")
    end)
    -- the trade helper (Handover.lua, spec question 9): the tooltip line, its text, the GUID of a bag item
    check(R, "Enum.TooltipDataLineType.TradeTimeRemaining", function()
        local e = _G.Enum and Enum.TooltipDataLineType
        local v = type(e) == "table" and e.TradeTimeRemaining or nil
        return v == 36 and "OK" or "WERT", show(v)
    end)
    for _, key in ipairs({ "BIND_TRADE_TIME_REMAINING", "ERR_TRADE_COMPLETE", "ERR_TRADE_CANCELLED" }) do
        check(R, key, function() return "WERT", show(_G[key]) end)
    end
    check(R, L["Item-GUID (Tasche 0, Platz 1)"], function()
        local IL = _G.ItemLocation
        if type(IL) ~= "table" or type(IL.CreateFromBagAndSlot) ~= "function" then error({ missing = "ItemLocation" }) end
        local loc = IL:CreateFromBagAndSlot(0, 1)
        if fn("C_Item.DoesItemExist") and not C_Item.DoesItemExist(loc) then return "WERT", L["Platz leer"] end
        return "WERT", show(call("C_Item.GetItemGUID", loc))
    end)
    check(R, L["Handelszeit in den Taschen"], function()
        local get = fn("C_TooltipInfo.GetBagItem")
        if not get or not fn("C_Container.GetContainerNumSlots") then error({ missing = "C_TooltipInfo.GetBagItem" }) end
        local found, first = 0, nil
        for bag = 0, tonumber(_G.NUM_BAG_SLOTS) or 4 do
            for slot = 1, tonumber(C_Container.GetContainerNumSlots(bag)) or 0 do
                local ok, data = pcall(get, bag, slot)
                for _, line in ipairs(ok and type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
                    if type(line) == "table" and line.type == 36 then
                        found = found + 1
                        if not first then
                            local secs = ns.HandoverParseLine and ns.HandoverParseLine(line.leftText)
                            first = ("%d/%d %s = %s s"):format(bag, slot, show(line.leftText), secs and tostring(secs) or "?")
                        end
                    end
                end
            end
        end
        if found == 0 then return "WERT", L["kein Item mit Handelszeit"] end
        return "WERT", L["%d Items, zuerst %s"]:format(found, first)
    end)
    -- F-255: the client's count of one item in the bags against Amisia's own count of its stacks, so the crafting
    -- counts, the mage scrolls and the bank-or-bag hint (C_Item.GetItemCount) can be trusted
    check(R, L["Anzahl in den Taschen"], function() return ST.BagCount() end)
    -- F-292: what the module Charaktere reads of this character now
    check(R, L["Charaktere"], function()
        if not ns.Chars then return "WERT", L["Modul nicht geladen"] end
        return "WERT", ns.Chars.ProbeText()
    end)
end

-- The first item in the bags that is not worn: the client's count (C_Item.GetItemCount, else GetItemCount, without
-- the bank) against the sum of its stacks (C_Container.GetContainerItemInfo) over the bags 0 .. NUM_BAG_SLOTS.
-- Returns mark and value as a check does.
function ST.BagCount()
    local slots, info = fn("C_Container.GetContainerNumSlots"), fn("C_Container.GetContainerItemInfo")
    if not (slots and info) then error({ missing = "C_Container.GetContainerItemInfo" }) end
    local count = fn("C_Item.GetItemCount") or fn("GetItemCount")
    if not count then error({ missing = "C_Item.GetItemCount" }) end
    local worn = {}
    local wornLink = fn("GetInventoryItemLink")
    for slot = 1, 19 do
        local link = wornLink and ns.Plain(wornLink("player", slot))
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if id then worn[id] = true end
    end
    local last = tonumber(_G.NUM_BAG_SLOTS) or 4
    local stacks, pick = {}, nil
    for bag = 0, last do
        for slot = 1, tonumber(ns.Plain(slots(bag))) or 0 do
            local ok, t = pcall(info, bag, slot)
            local id = ok and type(t) == "table" and tonumber(ns.Plain(t.itemID))
            local n = ok and type(t) == "table" and tonumber(ns.Plain(t.stackCount)) or 1
            if id then
                stacks[id] = (stacks[id] or 0) + n
                if not pick and not worn[id] then pick = id end
            end
        end
    end
    if not pick then return "WERT", L["keine Gegenstände in den Taschen"] end
    local ok, client = pcall(count, pick, false)
    client = ok and tonumber(ns.Plain(client)) or nil
    if client == nil then return "FEHLER", L["Gegenstand %d: keine Zahl vom Client"]:format(pick) end
    if client == stacks[pick] then
        return "OK", L["Gegenstand %d: %d, gleich gezählt"]:format(pick, client)
    end
    return "FEHLER", L["Gegenstand %d: Client %d, Taschen %d (Abweichung)"]:format(pick, client, stacks[pick])
end

---------------------------------------------------------------------------
-- Values: the character's stats and what the client derives from them. WoW Forever has no gt
-- tables for the conversions (agility to crit, rating to percent ...), so they are measured: one WERT
-- line per value and one machine-readable line for tools/bis_measured.json,
--   AMISIA-WERTE 1 <class> <level> race=<race> str=base,effective,pos,neg ... crm=rating,percent ...
-- A missing function is a WERT line "nicht vorhanden" (no FEHLT: some clients lack some of them),
-- a function that raises one "Fehler: ..."; neither goes into the machine line.
---------------------------------------------------------------------------
local VALUES_FORMAT = 1
local STATS = { { 1, "str", N_("Stärke") }, { 2, "agi", N_("Beweglichkeit") }, { 3, "sta", N_("Ausdauer") }, { 4, "int", N_("Intelligenz") },
                { 5, "spi", N_("Willenskraft") } }
-- the rating constants, where the client defines them, with their key in the machine line
local RATINGS = {
    { "CR_HIT_MELEE", "hm" }, { "CR_HIT_RANGED", "hr" }, { "CR_HIT_SPELL", "hs" },
    { "CR_CRIT_MELEE", "cm" }, { "CR_CRIT_RANGED", "cr" }, { "CR_CRIT_SPELL", "cs" },
    { "CR_HASTE_MELEE", "am" }, { "CR_HASTE_RANGED", "ar" }, { "CR_HASTE_SPELL", "as" },  -- l10n-ok: keys of the machine line
    { "CR_DEFENSE_SKILL", "def" }, { "CR_DODGE", "dr" }, { "CR_PARRY", "pr" }, { "CR_BLOCK", "br" }, { "CR_EXPERTISE", "exp" },
}

-- A number for the machine line: integers plain, else up to four decimals; nil for anything else.
local function num(v)
    if isSecret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    if v == math.floor(v) and math.abs(v) < 1e15 then return ("%d"):format(v) end
    local t = ("%.4f"):format(v):gsub("0+$", ""):gsub("%.$", "")
    return t
end

-- Numbers joined by commas, nil unless every one is a number.
local function nums(list, n)
    local out = {}
    for i = 1, n do
        local t = num(list[i])
        if not t then return nil end
        out[i] = t
    end
    return table.concat(out, ",")
end

local function sectionValues(R)
    local pairsOut = {}
    -- one value: the client function at path called with args; label for the WERT line, key for the
    -- machine line (nil: none), n how many results count
    local function value(label, key, n, path, ...)
        local f = fn(path)
        if not f then
            add(R, "WERT", label, L["nicht vorhanden"])
            return nil
        end
        local res = { pcall(f, ...) }
        if not res[1] then
            add(R, "WERT", label, L["Fehler: %s"]:format(cut(res[2])))
            return nil
        end
        table.remove(res, 1)
        local shown = {}
        for i = 1, n do shown[i] = show(res[i]) end
        add(R, "WERT", label, table.concat(shown, ", "))
        local text = key and nums(res, n)
        if text then pairsOut[#pairsOut + 1] = key .. "=" .. text end
        return res
    end

    local level = value("UnitLevel", nil, 1, "UnitLevel", "player")
    local cls = value("UnitClass", nil, 2, "UnitClass", "player")
    local race = value("UnitRace", nil, 2, "UnitRace", "player")
    local classFile = cls and not isSecret(cls[2]) and type(cls[2]) == "string" and cls[2] or "?"
    local raceFile = race and not isSecret(race[2]) and type(race[2]) == "string" and race[2] or nil
    if raceFile then pairsOut[#pairsOut + 1] = "race=" .. raceFile:gsub("[^%w_]", "") end
    value("UnitHealthMax", "hp", 1, "UnitHealthMax", "player")
    value("UnitPowerMax (Mana)", "mana", 1, "UnitPowerMax", "player", 0)

    local effective = {}
    for _, s in ipairs(STATS) do
        local res = value(L["UnitStat(%d %s): Basis, Wert, plus, minus"]:format(s[1], L[s[3]]), s[2], 4, "UnitStat", "player", s[1])
        effective[s[1]] = res and not isSecret(res[2]) and tonumber(res[2]) or nil
    end
    for _, s in ipairs(STATS) do
        if effective[s[1]] then
            value(("GetAttackPowerForStat(%d, %s)"):format(s[1], num(effective[s[1]]) or "?"), "ap" .. s[2], 1, "GetAttackPowerForStat",
                s[1], effective[s[1]])
        else
            add(R, "WERT", ("GetAttackPowerForStat(%d)"):format(s[1]), L["nicht vorhanden (kein Wert)"])
        end
    end
    value("GetCritChanceFromAgility", "critagi", 1, "GetCritChanceFromAgility", "player")
    value("GetSpellCritChanceFromIntellect", "critint", 1, "GetSpellCritChanceFromIntellect", "player")

    value("GetCritChance", "crit", 1, "GetCritChance")
    value("GetRangedCritChance", "rcrit", 1, "GetRangedCritChance")
    if fn("GetSpellCritChance") then
        for school = 2, 7 do value(("GetSpellCritChance(%d)"):format(school), "sc" .. school, 1, "GetSpellCritChance", school) end
    else
        add(R, "WERT", "GetSpellCritChance", L["nicht vorhanden"])
    end
    value("GetDodgeChance", "dodge", 1, "GetDodgeChance")
    value("GetParryChance", "parry", 1, "GetParryChance")
    value("GetBlockChance", "block", 1, "GetBlockChance")
    value(L["UnitAttackPower: Basis, plus, minus"], "ap", 3, "UnitAttackPower", "player")
    value(L["UnitRangedAttackPower: Basis, plus, minus"], "rap", 3, "UnitRangedAttackPower", "player")
    value(L["GetManaRegen: Grund, beim Zaubern"], "regen", 2, "GetManaRegen")
    value(L["UnitArmor: Basis, wirksam, Rüstung, plus, minus"], "armor", 5, "UnitArmor", "player")

    local haveRating, haveBonus = fn("GetCombatRating"), fn("GetCombatRatingBonus")
    local lacking = {}
    for _, r in ipairs(RATINGS) do
        local id = _G[r[1]]
        if type(id) ~= "number" then
            lacking[#lacking + 1] = r[1]
        else
            local label = L["%s (%d): Wertung, Prozent"]:format(r[1], id)
            if not haveRating and not haveBonus then
                add(R, "WERT", label, L["nicht vorhanden"])
            else
                local okR, rating = true, nil
                if haveRating then okR, rating = pcall(haveRating, id) end
                local okB, bonus = true, nil
                if haveBonus then okB, bonus = pcall(haveBonus, id) end
                local a = okR and (haveRating and show(rating) or L["nicht vorhanden"]) or L["Fehler: %s"]:format(cut(rating))
                local b = okB and (haveBonus and show(bonus) or L["nicht vorhanden"]) or L["Fehler: %s"]:format(cut(bonus))
                add(R, "WERT", label, a .. ", " .. b)
                local ta, tb = okR and num(rating), okB and num(bonus)
                if ta or tb then pairsOut[#pairsOut + 1] = r[2] .. "=" .. (ta or "") .. "," .. (tb or "") end
            end
        end
    end
    if #lacking > 0 then add(R, "WERT", L["CR-Konstanten nicht vorhanden"], table.concat(lacking, ", ")) end

    local lv = level and num(level[1]) or "?"
    R.values = ("AMISIA-WERTE %d %s %s"):format(VALUES_FORMAT, classFile, lv)
        .. (#pairsOut > 0 and (" " .. table.concat(pairsOut, " ")) or "")
    add(R, "WERT", L["Maschinenzeile"], L["steht oben im Bericht (AMISIA-WERTE)"])
end

---------------------------------------------------------------------------
-- Saved data: size estimate and counts
---------------------------------------------------------------------------
-- Bytes the client would about write for v at depth (indent, key, " = ", value, ",\n"); stops after
-- the budget of entries (state.cut).
---------------------------------------------------------------------------
-- Professions: the functions the professions page reads, the own professions, a recipe's reagents
-- without the profession window, names and descriptions from the client, the Merchant's Favor
---------------------------------------------------------------------------
local PROF_FUNCTIONS = {
    "GetProfessions", "GetProfessionInfo", "C_TradeSkillUI.GetRecipeSchematic", "C_TradeSkillUI.GetRecipeInfo",
    "C_TradeSkillUI.GetBaseProfessionInfo", "C_TradeSkillUI.IsTradeSkillLinked", "C_TradeSkillUI.IsTradeSkillGuild",
    "C_TradeSkillUI.IsNPCCrafting", "C_Spell.GetSpellName", "C_Spell.GetSpellDescription", "C_CurrencyInfo.GetCurrencyInfo",
}
ST.PROF_FUNCTIONS = PROF_FUNCTIONS
local PROF_RECIPE = 2663      -- Copper Bracers, a trainer recipe of blacksmithing
local PROF_CAMP = 1307392     -- the placement spell of the Sharpening Wheel
local PROF_CURRENCY = 3402    -- Merchant's Favor

local function sectionProfessions(R)
    local missing = {}
    for _, path in ipairs(PROF_FUNCTIONS) do
        if not fn(path) then missing[#missing + 1] = path end
    end
    listLine(R, L["Funktionen"], #PROF_FUNCTIONS, missing, L["vorhanden"])
    add(R, "WERT", L["Rezeptliste"], ("GetAllRecipeIDs %s, GetFilteredRecipeIDs %s, IsPlayerSpell %s"):format(
        fn("C_TradeSkillUI.GetAllRecipeIDs") and L["da"] or L["fehlt"], fn("C_TradeSkillUI.GetFilteredRecipeIDs") and L["da"] or L["fehlt"],
        fn("IsPlayerSpell") and L["da"] or L["fehlt"]))
    local Pr = ns.Prof
    check(R, L["Eigene Berufe"], function()
        local idx = { call("GetProfessions") }
        local parts, unknown = {}, {}
        for i = 1, 7 do
            if type(idx[i]) == "number" then
                local name, _, rank, max, _, _, skill = call("GetProfessionInfo", idx[i])
                parts[#parts + 1] = ("%s (%s) %s/%s"):format(show(name), show(skill), show(rank), show(max))
                if Pr and type(skill) == "number" and not Pr.Key(skill) then unknown[#unknown + 1] = tostring(skill) end
            end
        end
        if #parts == 0 then return "WERT", L["keine"] end
        if #unknown > 0 then return FEHLT, table.concat(parts, ", ") .. L["; nicht in den Daten: %s"]:format(table.concat(unknown, ", ")) end
        return "OK", table.concat(parts, ", ")
    end)
    check(R, L["Reagenzien ohne Fenster"], function()
        local sch = call("C_TradeSkillUI.GetRecipeSchematic", PROF_RECIPE, false)
        if type(sch) ~= "table" or type(sch.reagentSlotSchematics) ~= "table" then return FEHLT, L["keine Antwort für %d"]:format(PROF_RECIPE) end
        local parts = {}
        for _, slot in ipairs(sch.reagentSlotSchematics) do
            local first = type(slot.reagents) == "table" and slot.reagents[1]
            parts[#parts + 1] = ("%sx %s"):format(show(slot.quantityRequired), show(type(first) == "table" and first.itemID or nil))
        end
        return #parts > 0 and "OK" or FEHLT, ("%s: %s"):format(show(sch.name), #parts > 0 and table.concat(parts, ", ") or L["keine Plätze"])
    end)
    check(R, L["Rezeptname"], function()
        local name = call("C_Spell.GetSpellName", PROF_RECIPE)
        return type(name) == "string" and name ~= "" and "OK" or FEHLT, show(name)
    end)
    check(R, L["Lagerbeschreibung"], function()
        local text = call("C_Spell.GetSpellDescription", PROF_CAMP)
        if type(text) == "string" and text ~= "" then return "OK", show(text:sub(1, 120)) end
        -- the first ask after the login often finds the spell not loaded: a value, not a problem
        -- (the load is requested; the next run shows the text)
        if ns.Prof and ns.Prof.LoadSpell and ns.Prof.LoadSpell(PROF_CAMP) then return "WERT", L["noch nicht geladen"] end
        return FEHLT, show(text)
    end)
    check(R, L["Händlergunst"], function()
        local info = call("C_CurrencyInfo.GetCurrencyInfo", PROF_CURRENCY)
        if type(info) ~= "table" then return FEHLT, L["Währung %d unbekannt"]:format(PROF_CURRENCY) end
        return "OK", ("%s: %s"):format(show(info.name), show(info.quantity))
    end)
    check(R, L["Gespeicherter Stand"], function()
        local db = _G.AmisiaDB
        local c = type(db) == "table" and type(db.prof) == "table" and type(db.prof.chars) == "table"
            and db.prof.chars[ns.UnitFullName and ns.UnitFullName("player") or "?"]
        if type(c) ~= "table" then return "WERT", L["keiner (Berufsfenster einmal öffnen)"] end
        local parts, sample = {}, nil
        for skill, st in pairs(c) do
            local n = 0
            for spell in pairs(type(st) == "table" and type(st.known) == "table" and st.known or {}) do
                n = n + 1
                sample = sample or spell
            end
            parts[#parts + 1] = L["%s: Rang %s, %d bekannt"]:format(Pr and Pr.Name(skill) or tostring(skill),
                show(type(st) == "table" and st.rank or nil), n)
        end
        table.sort(parts)
        local spellText = ""
        if sample and fn("IsPlayerSpell") then
            spellText = ("; IsPlayerSpell(%d) = %s"):format(sample, show(call("IsPlayerSpell", sample)))
        end
        return "WERT", table.concat(parts, ", ") .. spellText
    end)
    -- F-232: does the client give a recipe's remaining cooldown with the profession window closed
    check(R, L["Abklingzeit eines Rezepts"], function()
        local PCd = ns.ProfCooldowns
        local ways = ("C_Spell.GetSpellCooldown %s, GetSpellCooldown %s, GetRecipeCooldown %s"):format(
            fn("C_Spell.GetSpellCooldown") and L["da"] or L["fehlt"], fn("GetSpellCooldown") and L["da"] or L["fehlt"],
            fn("C_TradeSkillUI.GetRecipeCooldown") and L["da"] or L["fehlt"])
        if not PCd then return "WERT", ways end
        local spell
        for _, spells in pairs(PCd._groups()) do
            for _, sp in ipairs(spells) do
                if not spell and PCd._knows(sp) then spell = sp end
            end
        end
        if not spell then return "WERT", L["kein Rezept mit Abklingzeit bekannt"] .. "; " .. ways end
        local left, way = PCd.Remaining(spell)
        local open = PCd._windowOwn()
        if left == nil then
            return open and FEHLT or "WERT", L["%s: keine Antwort (Berufsfenster %s)"]:format(PCd.SpellName(spell),
                open and L["offen"] or L["zu"]) .. "; " .. ways
        end
        return "OK", L["%s: %d s über %s (Berufsfenster %s)"]:format(PCd.SpellName(spell), left, way,
            open and L["offen"] or L["zu"])
    end)
    if Pr and Pr.Available() then
        local d = ns.Data("PROFESSIONS")
        add(R, "WERT", L["Daten"], L["%d Berufe, Client %s, gebaut %s"]:format(#d.P, show(d.client), show(d.built)))
    else
        add(R, "WERT", L["Daten"], L["keine Berufsdaten"])
    end
    -- the mage scrolls: the Comprehension rank and the charm spell as the client tells them
    local MS = ns.MageScrolls
    if MS and MS.Available() then
        check(R, L["Arkanes Verständnis"], function()
            local rank, max = MS.Rank()
            local d = MS.Data()
            return "WERT", L["Rang %s / %s, Talisman-Zauber %s, %d Schriftrollen in den Daten"]:format(show(rank), show(max),
                show(MS.Known(d.conjure)), #d.scrolls)
        end)
    end
end

local function svSize(v, depth, state)
    local t = type(v)
    if t == "string" then return #v + 2 end
    if t == "number" then return #tostring(v) end
    if t == "boolean" then return v and 4 or 5 end
    if t ~= "table" then return 3 end
    if depth > 30 then return 2 end
    local size = 2 + depth
    for k, item in pairs(v) do
        state.n = state.n + 1
        if state.n > SV_BUDGET then
            state.cut = true
            return size
        end
        local key = type(k) == "string" and (#k + 4) or (#tostring(k) + 2)
        size = size + depth + 1 + key + 3 + svSize(item, depth + 1, state) + 2
    end
    return size
end

local function kb(bytes) return ("%.1f KB"):format(bytes / 1024) end

local function sectionData(R)
    local db = _G.AmisiaDB
    if type(db) ~= "table" then
        add(R, FEHLT, "AmisiaDB", L["keine gespeicherten Daten"])
        return
    end
    check(R, L["Größe (geschätzt)"], function()
        local state = { n = 0 }
        local parts, total = {}, 0
        for k, v in pairs(db) do
            local s = svSize(v, 1, state) + #tostring(k) + 8
            total = total + s
            parts[#parts + 1] = { tostring(k), s }
        end
        table.sort(parts, function(a, b) return a[2] > b[2] end)
        local top = {}
        for i = 1, math.min(6, #parts) do top[i] = ("%s %s"):format(parts[i][1], kb(parts[i][2])) end
        return "WERT", (state.cut and L["mindestens %s in %d Einträgen; größte: %s"] or L["etwa %s in %d Einträgen; größte: %s"]):format(
            kb(total), state.n, table.concat(top, ", "))
    end)
    check(R, "Raids", function()
        local list = ns.Sessions and ns.Sessions() or {}
        local awards, items, kills = 0, 0, 0
        for _, s in ipairs(list) do
            awards = awards + (type(s.awards) == "table" and #s.awards or 0)
            items = items + (ns.ItemCount and ns.ItemCount(s) or 0)
            kills = kills + (type(s.kills) == "table" and #s.kills or 0)
        end
        return "WERT", L["%d Raids, %d Vergaben, %d Items, %d Bosskills%s"]:format(#list, awards, items, kills,
            ns.Active and ns.Active() and L[", Aufnahme läuft"] or "")
    end)
    check(R, L["Drop-Daten"], function()
        local d = ns.DropsStatus and ns.DropsStatus()
        if type(d) ~= "table" then return "WERT", L["keine"] end
        return "WERT", L["%d Kills (%d eigene, %d gehört), %d Bosse, neuester Tag %s"]:format(d.kills or 0, d.own or 0, d.heard or 0,
            d.bosses or 0, show(d.newest))
    end)
    check(R, L["Quellen-Sammler"], function()
        if not ns.CollectCounts or not ns.CollectBytes then return "WERT", L["nicht geladen"] end
        if ns.CollectDB then ns.CollectDB() end
        local c, sy = ns.CollectCounts(), ns.CollectSyncStats and ns.CollectSyncStats() or {}
        return "WERT", L["%d Quests, %d Händler, %d Weltdrop-NPCs, %s; gelernt %d, gesendet %s"]:format(c.q, c.s, c.w,
            kb(ns.CollectBytes()), (sy.new or 0) + (sy.merged or 0), kb(sy.bytes or 0))
    end)
    check(R, L["Hersteller der Gilde"], function()
        if not ns.Crafters or not ns.CraftersStats then return "WERT", L["nicht geladen"] end
        local n = 0
        for _ in pairs(type(db.crafters) == "table" and type(db.crafters.c) == "table" and db.crafters.c or {}) do n = n + 1 end
        local st = ns.CraftersStats()
        return "WERT", L["%d eigene, %d aus der Gilde; gelernt %d, gesendet %s"]:format(#ns.Crafters.Own(), n, st.crafters or 0,
            kb(st.bytes or 0))
    end)
    check(R, L["Materialien"], function()
        local list = ns.MatEntries and ns.MatEntries() or {}
        local hidden = 0
        for _, e in pairs(type(db.mats) == "table" and db.mats or {}) do
            if type(e) == "table" and e.hide then hidden = hidden + 1 end
        end
        return "WERT", L["%d in der Liste, %d ausgeblendet"]:format(#list, hidden)
    end)
    check(R, L["Itemnamen"], function()
        local n = 0
        for _ in pairs(type(db.itemNames) == "table" and db.itemNames or {}) do n = n + 1 end
        return "WERT", L["%d gemerkt"]:format(n)
    end)
end

---------------------------------------------------------------------------
-- Talents: what the calculator reads from the client (all optional: without it the page works
-- from its data)
---------------------------------------------------------------------------
local function sectionTalents(R)
    local T, d = ns.Talents, ns.Data("TALENTS")
    if not T or not T.Available() then
        add(R, "WERT", L["Talentdaten"], L["keine (TalentData.lua nicht geladen)"])
        return
    end
    local classes, nodes = T.Classes(), 0
    for _, cls in ipairs(classes) do nodes = nodes + #(T.Class(cls).data.nodes or {}) end
    add(R, "WERT", L["Talentdaten"], L["Build %s, %d Klassen, %d Talente, %d Punkte"]:format(tostring(d.build), #classes, nodes, T.Max()))
    local _, mine = UnitClass("player")
    local own = T.Class(mine)
    local config
    if fn("C_ClassTalents.GetActiveConfigID") then
        check(R, L["Aktive Konfiguration"], function()
            config = call("C_ClassTalents.GetActiveConfigID")
            if isSecret(config) then
                config = nil
                return "WERT", L["<geheim>"]
            end
            return "WERT", config and tostring(config) or L["keine"]
        end)
    else
        add(R, "WERT", L["Aktive Konfiguration"], L["%s fehlt"]:format("C_ClassTalents.GetActiveConfigID"))
    end
    if config and own then
        check(R, L["Talentbaum"], function()
            local info = call("C_Traits.GetConfigInfo", config)
            local ids = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}
            local found = false
            for _, id in ipairs(ids) do found = found or id == own.tree end
            return found and "OK" or "WERT", L["Client %s, Daten %d"]:format(#ids > 0 and table.concat(ids, ",") or L["keiner"], own.tree)
        end)
        check(R, L["Knoten im Client"], function()
            local known, total, other = 0, 0, 0
            for id, n in pairs(own.byId) do
                total = total + 1
                local info = call("C_Traits.GetNodeInfo", config, id)
                if type(info) == "table" and info.ID == id then
                    known = known + 1
                    if type(info.maxRanks) == "number" and info.maxRanks ~= n[ns.Talents.F.MAX] then other = other + 1 end
                end
            end
            local live = T.Live()
            return known == total and other == 0 and "OK" or "WERT",
                L["%d von %d bekannt, %d mit anderem Höchstrang; gesetzt %d Punkte"]:format(known, total, other,
                    live and T.Spent(live) or 0)
        end)
        check(R, L["Talentpunkte"], function()
            local list = call("C_Traits.GetTreeCurrencyInfo", config, own.tree, false)
            local c = type(list) == "table" and list[1]
            if type(c) ~= "table" then return "WERT", L["keine Angabe"] end
            return "WERT", L["frei %s, ausgegeben %s, höchstens %s"]:format(show(c.quantity), show(c.spent), show(c.maxQuantity))
        end)
    end
    -- another class: do its texts and tree names come without a configuration of that class?
    local other
    for _, cls in ipairs(classes) do
        if cls ~= mine then other = cls break end
    end
    local oc = other and T.Class(other)
    local n = oc and oc.order[1][1]
    if not n then return end
    local F = T.F
    if fn("C_Traits.GetTraitDescription") then
        check(R, L["Text fremde Klasse"], function()
            local text = call("C_Traits.GetTraitDescription", n[F.ENTRY], 1)
            return type(text) == "string" and text ~= "" and "OK" or "WERT", ("%s %s: %s"):format(other, show(n[F.NAME]), show(text))
        end)
    end
    if fn("C_Traits.GetGroupDisplayInfoByTreeID") then
        check(R, L["Baumnamen fremde Klasse"], function()
            local infos = call("C_Traits.GetGroupDisplayInfoByTreeID", oc.tree)
            local names = {}
            for _, info in ipairs(type(infos) == "table" and infos or {}) do names[#names + 1] = show(info.displayName) end
            return #names == 3 and "OK" or "WERT", #names > 0 and table.concat(names, ", ") or L["keine"]
        end)
    end
    if fn("C_Spell.GetSpellName") then
        check(R, "Spell-Name", function() return "WERT", show(call("C_Spell.GetSpellName", n[F.SPELL])) end)
    end
end

-- A probe's listen(on): its own event frame (made on the first call) calling onEvent, events
-- registered or unregistered (pcall: a client without the event must not stop the probe).
local function listener(onEvent, events)
    local watcher
    return function(on)
        if not watcher then
            watcher = CreateFrame("Frame")
            watcher:SetScript("OnEvent", onEvent)
        end
        for _, e in ipairs(events) do
            if on then pcall(watcher.RegisterEvent, watcher, e) else pcall(watcher.UnregisterEvent, watcher, e) end
        end
    end
end

-- A probe's safe(P, f): f protected, an error adds a FEHLER line and calls stop(P) instead of leaving
-- the probe hanging.
local function safeWith(stop)
    return function(P, f)
        return function(...)
            local ok, err = pcall(f, ...)
            if not ok then
                add(P.R, "FEHLER", L["Ablauf"], cut(tostring(err)))
                stop(P)
            end
        end
    end
end

-- The report helpers for the other probes (SelfTestCalendar.lua, SelfTestCalendarWrite.lua, SelfTestGroup.lua).
ST.Kit = { newReport = newReport, add = add, section = section, check = check, runSection = runSection, show = show,
           showAll = showAll, fn = fn, call = call, cut = cut, isSecret = isSecret, FEHLT = FEHLT, listLine = listLine,
           listener = listener, safeWith = safeWith }

---------------------------------------------------------------------------
-- Running it
---------------------------------------------------------------------------
-- The whole test: { lines, problems, counts, text }. opts.waypoint sets a waypoint at the own
-- position (the only change the test makes).
local finish

function ST.Run(opts)
    opts = opts or {}
    local R = newReport()
    runSection(R, "Client", sectionClient)
    runSection(R, L["Sperren jetzt"], sectionLock)
    runSection(R, L["Namen"], sectionNames)
    runSection(R, L["Addon-Nachrichten und Packen"], sectionComm)
    runSection(R, L["Gilde"], sectionGuild)
    runSection(R, L["Woche, Karte, Wegpunkt"], sectionMap, opts)
    runSection(R, "Loot", sectionLoot)
    runSection(R, L["Atlanten"], sectionAtlases)
    if ns.FOREVER then runSection(R, L["Dungeonbilder"], sectionArt) end   -- the Forever parts (D-57)
    runSection(R, L["Vorlagen"], sectionTemplates)
    runSection(R, L["Client-Funktionen"], sectionFunctions)
    runSection(R, L["Ereignisse"], sectionEvents)
    runSection(R, L["Item-Konstanten"], sectionItems)
    runSection(R, L["Werte"], sectionValues)
    if ns.FOREVER then runSection(R, L["Berufe"], sectionProfessions) end   -- the Forever parts (D-57)
    if ns.FOREVER then runSection(R, L["Talente"], sectionTalents) end   -- the Forever parts (D-57)
    runSection(R, L["Gespeicherte Daten"], sectionData)
    return finish(R, L["Amisia-Selbsttest %s | Client %s | %s"])
end

-- Puts the head on top of the report (first line from headFormat with version, build and date,
-- the counts, the values line, the problems) and joins R.text.
finish = function(R, headFormat)
    local c = R.counts
    local build = "?"
    local okBuild, version, number = pcall(GetBuildInfo)
    if okBuild then build = ("%s (%s)"):format(tostring(version), tostring(number)) end
    local head = {
        headFormat:format(tostring(ns.VERSION), build, date("%Y-%m-%d %H:%M")),
        L["Ergebnis: %d OK, %d FEHLT, %d FEHLER, %d WERT"]:format(c.OK, c.FEHLT, c.FEHLER, c.WERT),
    }
    -- the values in one line to paste (section "Werte")
    if R.values then head[#head + 1] = R.values end
    if #R.problems > 0 then
        head[#head + 1] = L["Probleme:"]
        for _, p in ipairs(R.problems) do head[#head + 1] = "  " .. p end
    end
    for i = #head, 1, -1 do table.insert(R.lines, 1, head[i]) end
    R.text = table.concat(R.lines, "\n")
    return R
end
ST.Kit.finish = finish

---------------------------------------------------------------------------
-- The dialog: the report in a read-only box to copy
---------------------------------------------------------------------------
local D, reportText, rerun

local function build()
    local W, PAD = ns.W, ns.Theme.WINDOW_PAD
    D = W.Window("AmisiaSelfTestFrame", 640, 500, { title = L["Amisia-Selbsttest"], strata = "FULLSCREEN_DIALOG",
        resize = { minW = 640, minH = 240, maxW = 1200, maxH = 1000, fit = function(f, w) f.intro:SetWidth(w - 2 * PAD) end } })
    D:SetPoint("CENTER", 0, 20)
    D.intro = W.Text(D, "GameFontHighlightSmall", 640 - 2 * PAD, true)
    D.intro:SetPoint("TOPLEFT", PAD, -32)
    D.intro:SetText(L["Prüft im Client alles, was die Pläne offen lassen. Nichts wird gesendet."])
    D.area = W.EditArea(D)
    D.area:SetPoint("TOPLEFT", PAD, -52)
    D.area:SetPoint("BOTTOMRIGHT", -PAD, 44)
    -- read-only like the export box: typing puts the text back and marks it
    D.area.box:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(reportText or "")
            self:HighlightText()
        end
    end)
    D.hint = W.Text(D, "GameFontDisableSmall", 330)
    D.hint:SetPoint("BOTTOMLEFT", PAD, 18)
    D.hint:SetText(L["Strg+A, Strg+C und im Chat an uns einfügen."])
    D.mark = W.Link(D, L["Alles markieren"], function()
        D.area.box:SetFocus()
        D.area.box:HighlightText()
    end)
    D.mark:SetPoint("BOTTOMRIGHT", -PAD, 12)
    D.again = W.Button(D, L["Erneut prüfen"], 120, function() if rerun then rerun() end end)
    D.again:SetPoint("RIGHT", D.mark, "LEFT", -6, 0)
end

-- Shows a report text in the dialog; "Erneut prüfen" then calls again().
function ST.ShowText(text, again)
    reportText, rerun = text, again
    if not D then build() end
    D.area.box:SetText(reportText)
    D:Show()
    D.area.box:SetFocus()
    D.area.box:HighlightText()
end

-- Runs the test and shows the report; returns it.
function ST.Show(opts)
    local R = ST.Run(opts)
    ST.ShowText(R.text, function() ST.Show() end)
    return R
end

function ST.Frame() return D end

-- The short variant: only the problems, in the own chat frame.
function ST.Short(opts)
    local R = ST.Run(opts)
    local c = R.counts
    if #R.problems == 0 then
        ns.msg(L["Selbsttest: keine Probleme (%d OK, %d Werte). Ganzer Bericht: /amisia selbsttest"]:format(c.OK, c.WERT))
        return R
    end
    ns.msg(L["Selbsttest: %d Problem(e). Ganzer Bericht: /amisia selbsttest"]:format(#R.problems))
    local chat = DEFAULT_CHAT_FRAME
    for i = 1, math.min(#R.problems, MAX_SHORT) do chat:AddMessage("  " .. R.problems[i]) end
    if #R.problems > MAX_SHORT then chat:AddMessage(L["  ... und %d weitere"]:format(#R.problems - MAX_SHORT)) end
    return R
end

ns.ShowSelfTest = function() return ST.Show() end

ns.RegisterSlash("selbsttest", { en = "selftest", args = L["[kurz] [wegpunkt] [kalender [schreiben]] [gruppe] [daten] [position [kampf]]"],
    desc = L["prüft den Client, Bericht zum Kopieren (kurz: nur Probleme im Chat; kalender: die Kalender-Prüfung; kalender schreiben: die Schreibprüfung, schreibt in den Kalender; gruppe: Einladen, Raid-IDs, Buffs, Haltbarkeit, Verzauberungen; daten: NPC-Namen, Quests und Modelle per Nummer; position: wie genau Amisia deinen Ort misst, 20 Sekunden)"], run = function(rest)
    local opts = {}
    local short, calendar, write, group, data = false, false, false, false, false
    local position, fight = false, false
    for word in tostring(rest or ""):lower():gmatch("%S+") do
        if word == "kurz" or word == "short" then -- l10n-ok: the German and English sub-words
            short = true
        elseif word == "wegpunkt" or word == "waypoint" then -- l10n-ok: the German and English sub-words
            opts.waypoint = true
        elseif word == "kalender" or word == "calendar" then -- l10n-ok: the German and English sub-words
            calendar = true
        elseif word == "schreiben" or word == "write" then -- l10n-ok: the German and English sub-words
            write = true
        elseif word == "gruppe" or word == "group" then -- l10n-ok: the German and English sub-words
            group = true
        elseif word == "daten" or word == "data" then -- l10n-ok: the German and English sub-words
            data = true
        elseif word == "position" then
            position = true
        elseif word == "kampf" or word == "combat" then -- l10n-ok: the German and English sub-words
            fight = true
        end
    end
    -- the position test (Gear/PosDiag.lua of the dungeon module, F-290): runs for 20 seconds
    if position then
        if ns.PosDiag then return ns.PosDiag.Start(fight) end
        return ns.msg(L["Der Positionstest gehört zum Modul Dungeons & Raids. Schalte es in den Einstellungen ein."])
    end
    -- the data probe (SelfTestData.lua): asks for NPCs and quests by id and waits for the answers
    if data and ST.Data then return ST.Data.Start() end
    -- the group probe (SelfTestGroup.lua): its first invite runs inside this key press
    if group and ST.Group then return ST.Group.Start() end
    -- the calendar write probe (SelfTestCalendarWrite.lua): asks first, then writes
    if calendar and write and ST.CalendarWrite then return ST.CalendarWrite.Start() end
    -- the calendar probe (SelfTestCalendar.lua) runs on its own: it waits for the client's answers
    if calendar and ST.Calendar then return ST.Calendar.Start() end
    if short then ST.Short(opts) else ST.Show(opts) end
end })
end)
