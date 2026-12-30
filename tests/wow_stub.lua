-- Just enough of the WoW client API for the Amisia modules to run under plain Lua 5.1.
-- Everything a test may poke at hangs on STUB.
STUB = {
    chat = {}, messages = {}, roster = {}, items = {}, loot = {}, timers = {}, frames = {}, requested = {},
    now = 1789000000, clock = 0, player = "Vuloo", leader = true, alt = false,
    instance = { name = "Black Temple", type = "raid", id = 564 },
}

_G.Enum = {}
_G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
_G.tinsert = table.insert
_G.strmatch = string.match
_G.time = function(t) if type(t) == "table" then return os.time(t) end return STUB.now end
_G.date = function(fmt, t) return os.date(fmt, t or STUB.now) end
_G.GetServerTime = function() return STUB.now end
_G.GetTime = function() return STUB.clock end
-- the profiling clock in milliseconds: STUB.ms, set by a test (it does not move by itself; F-184)
STUB.ms = 0
_G.debugprofilestop = function() return STUB.ms end
-- the client's stack text from a level on (1: the function calling debugstack), "File.lua:12: in ..." lines
_G.debugstack = function(start, count1)
    local text = debug.traceback("", (start or 1) + 1)
    local out = {}
    for line in text:gmatch("\n\t([^\n]+)") do
        out[#out + 1] = line
        if count1 and #out >= count1 then break end
    end
    return table.concat(out, "\n") .. "\n"
end
-- "party1" to "party4": the roster's members but the player, in order (their leader by roster[i].leader)
local function partyMember(u)
    local i = type(u) == "string" and tonumber(u:match("^party(%d)$"))
    if not i then return nil, false end
    local k = 0
    for _, m in ipairs(STUB.roster) do
        if m.name ~= STUB.player then
            k = k + 1
            if k == i then return m, true end
        end
    end
    return nil, true
end
STUB.partyMember = partyMember
_G.UnitName = function(u)
    local m, isParty = partyMember(u)
    if isParty then return m and m.name or nil end
    if u == "target" then return STUB.target end
    if u == "npc" or u == "NPC" then return STUB.npc end
    if u == "mouseover" then return STUB.mouseover end
    return STUB.player
end
-- the NPC of an open quest or merchant window (STUB.npcGUID) and the mouseover (STUB.mouseoverGUID);
-- any other unit (a name plate's "nameplate3") from STUB.unitGUIDs[unit]
STUB.unitGUIDs = {}
_G.UnitGUID = function(u)
    if STUB.unitGUIDs[u] ~= nil then return STUB.unitGUIDs[u] end
    if u == "target" then return STUB.targetGUID end
    if u == "npc" then return STUB.npcGUID end
    if u == "mouseover" then return STUB.mouseoverGUID end
    return "Player-1-1"
end
-- The own realm as the client writes it behind a sender ("Name-Realm"); STUB.realm changes it.
_G.GetNormalizedRealmName = function() return STUB.realm or "Realm" end
_G.GetNumGroupMembers = function() return #STUB.roster end
_G.GetRaidRosterInfo = function(i)
    local m = STUB.roster[i]
    if not m then return nil end
    return m.name, m.rank or 0, 1, 70, m.class, m.class, m.zone or "Black Temple", m.online ~= false
end
-- What a player controls (a pet, a guardian, a player): STUB.controlled[unit] (UnitPlayerControlled) and
-- STUB.otherPet[unit] (UnitIsOtherPlayersPet); the layer (F-185) skips those units.
STUB.controlled, STUB.otherPet = {}, {}
_G.UnitPlayerControlled = function(u) return STUB.controlled[u] and true or false end
_G.UnitIsOtherPlayersPet = function(u) return STUB.otherPet[u] and true or false end
-- Group categories: STUB.instanceGroup makes the group an instance group (a battleground or a
-- finder group), so IsInRaid(LE_PARTY_CATEGORY_HOME) is false while IsInRaid() stays true.
_G.LE_PARTY_CATEGORY_HOME, _G.LE_PARTY_CATEGORY_INSTANCE = 1, 2
-- STUB.party makes the roster a party of five (IsInGroup true, IsInRaid false).
_G.IsInGroup = function(cat)
    if #STUB.roster == 0 then return false end
    if cat == LE_PARTY_CATEGORY_HOME then return not STUB.instanceGroup end
    if cat == LE_PARTY_CATEGORY_INSTANCE then return STUB.instanceGroup and true or false end
    return true
end
_G.IsInRaid = function(cat)
    if STUB.party then return false end
    return IsInGroup(cat)
end
-- "player" is the leader with STUB.leader; a raid unit "raid<i>" with STUB.roster[i].leader (the
-- player's own raid unit, STUB.playerRaidIndex, follows STUB.leader when that is not set).
_G.UnitIsGroupLeader = function(u)
    local pm, isParty = STUB.partyMember(u)
    if isParty then return pm and pm.leader and true or false end
    local i = type(u) == "string" and tonumber(u:match("^raid(%d+)$"))
    if i then
        local m = STUB.roster[i]
        if m and m.leader ~= nil then return m.leader and true or false end
        if STUB.playerRaidIndex == i then return STUB.leader end
        return false
    end
    return STUB.leader
end
_G.UnitIsGroupAssistant = function() return false end
_G.GetInstanceInfo = function() local i = STUB.instance; return i.name, i.type, i.diff or 0, "", 0, 0, false, i.id end
_G.InCombatLockdown = function() return STUB.combat and true or false end
_G.IsAltKeyDown = function() return STUB.alt end
-- In a guild unless STUB.inGuild is false.
_G.GetGuildInfo = function() if STUB.inGuild == false then return nil end return "Amisia" end
_G.IsInGuild = function() return STUB.inGuild ~= false end
-- errors inside protected handlers still fail the test
_G.geterrorhandler = function() return function(e) error(e, 0) end end
-- The client is WoW Forever (1.60.1, interface 16001, game type camelot).
STUB.toc = 16001
-- Forever's project (Blizzard_ProjectConstants/Camelot); a "--[[game tbc]]" test runs as TBC (5) or
-- Classic Era (2), where WOW_PROJECT_CAMELOT does not exist (run.py)
_G.WOW_PROJECT_CAMELOT, _G.WOW_PROJECT_ID = 18, 18
_G.GetBuildInfo = function() return "1.60.1", "70205", "Oct 1 2026", STUB.toc end
-- The client's locale: German unless a test (run.py --locale, a "--[[locale enUS]]" line) sets another.
STUB.locale = "deDE"
_G.GetLocale = function() return STUB.locale end
-- The TOC's "## Field: value" lines (run.py fills them from Amisia/Amisia.toc).
STUB.tocMeta = {}
-- The addons the client knows besides Amisia: name -> { loadable = bool, enabled = bool } (run.py sets
-- the modules Amisia_Raid and Amisia_Gear a test loads, F-202); a name not listed is not installed.
STUB.addons = {}
_G.C_AddOns = { GetAddOnMetadata = function(addon, field)
    if addon ~= "Amisia" then
        -- a module: its own version (STUB.addons[name].version), else the core's TOC (one release)
        local a = STUB.addons[addon]
        if not a then return nil end
        if field == "Version" and a.version then return a.version end
        return STUB.tocMeta[field]
    end
    return STUB.tocMeta[field]
end }
-- name, title, notes, loadable, reason as the client answers (an unknown name: not loadable, "MISSING")
C_AddOns.GetAddOnInfo = function(name)
    if name == "Amisia" then return name, name, "", true, nil end
    local a = STUB.addons[name]
    if not a then return name, nil, nil, false, "MISSING" end
    return name, name, "", a.loadable ~= false, a.loadable == false and "DISABLED" or nil
end
C_AddOns.IsAddOnLoadable = function(name)
    local _, _, _, loadable, reason = C_AddOns.GetAddOnInfo(name)
    return loadable, reason
end
-- 0 off, 2 on for every character (name first, the character second as in C_AddOns)
C_AddOns.GetAddOnEnableState = function(name)
    local a = name == "Amisia" and {} or STUB.addons[name]
    return (a and a.enabled ~= false) and 2 or 0
end
C_AddOns.IsAddOnLoadOnDemand = function() return false end
-- the AddOn list's check box for a character (F-202): the state an installed addon has after the next
-- /reload; every call noted in STUB.addonSwitch ({ name, on, character })
STUB.addonSwitch = {}
local function switch(name, on, character)
    STUB.addonSwitch[#STUB.addonSwitch + 1] = { name = name, on = on, character = character }
    local a = STUB.addons[name]
    if a then a.enabled = on end
end
C_AddOns.EnableAddOn = function(name, character) switch(name, true, character) end
C_AddOns.DisableAddOn = function(name, character) switch(name, false, character) end
-- loaded right now: Amisia and the addons a test lists in STUB.loaded (F-220: the other layer addon)
STUB.loaded = {}
C_AddOns.IsAddOnLoaded = function(name)
    local on = name == "Amisia" or STUB.loaded[name] == true
    return on, on
end
-- The world restart (F-220): GetEvictionTimeRemaining answers STUB.eviction (seconds, nil: none announced)
_G.GetEvictionTimeRemaining = function() return STUB.eviction end
STUB.officer = true
_G.C_GuildInfo = { CanEditOfficerNote = function() return STUB.officer end }
_G.MouseIsOver = function() return false end
_G.IsShiftKeyDown = function() return STUB.shift and true or false end
_G.IsControlKeyDown = function() return false end
-- Seconds until the weekly reset; nil means the client does not know (the fallback is tested).
STUB.weekReset = nil
_G.C_DateAndTime = { GetSecondsUntilWeeklyReset = function() return STUB.weekReset end }
-- Values a test puts into STUB.secret count as secret, as in a boss fight on the Forever client.
STUB.secret = {}
_G.issecretvalue = function(v) return STUB.secret[v] == true end

-- math.random is fixed: a small generator with a known seed, so ids and draws repeat from run to
-- run. Values put into STUB.randomQueue come out first (to force a collision in a test).
STUB.seed, STUB.randomQueue = 12345, {}
math.random = function(lo, hi)
    local r
    if #STUB.randomQueue > 0 then
        r = table.remove(STUB.randomQueue, 1)
    else
        STUB.seed = (STUB.seed * 16807) % 2147483647
        r = STUB.seed
    end
    if not lo then return (r % 1000000) / 1000000 end
    if not hi then lo, hi = 1, lo end
    return lo + (r % (hi - lo + 1))
end

local function itemId(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
-- Forever has the item functions only in C_Item (no GetItemInfo, GetItemInfoInstant or GetItemStats
-- globals). GetItemStats answers STUB.items[id].stats ({ ITEM_MOD_..._SHORT = n }).
_G.C_Item = {
    GetItemInfo = function(x)
        local it = STUB.items[itemId(x)]
        if not it then return nil end
        return it.name, it.link, it.quality, it.ilvl or 141, it.minLevel or 70, "Armor", "Cloth", 1, it.equipLoc or "INVTYPE_HEAD", it.icon or 134, 0, it.classID or 4, it.subclassID or 1, it.bind or 1
    end,
    GetItemInfoInstant = function(x)
        local id = itemId(x)
        -- an item only the server describes (STUB.serverOnly[id]): not in the client's item table
        if STUB.serverOnly and STUB.serverOnly[id] then return nil end
        local it = STUB.items[id]
        return id, "Armor", "Cloth", it and it.equipLoc or "INVTYPE_HEAD", it and it.icon or 134, it and it.classID or 4, it and it.subclassID or 1
    end,
    GetItemStats = function(x)
        local it = STUB.items[itemId(x)]
        return it and it.stats
    end,
    RequestLoadItemDataByID = function(id) STUB.requested[#STUB.requested + 1] = id end,
    GetItemIconByID = function(x) local it = STUB.items[itemId(x)]; return it and it.icon or 134 end,
    -- an item the client holds (no server question): the registered ones
    IsItemDataCachedByID = function(x) return STUB.items[itemId(x)] ~= nil end,
}
-- Area names (C_Map.GetAreaInfo) and faction names (GetFactionInfoByID) the client knows.
STUB.areas, STUB.factions = {}, {}
_G.C_Map = { GetAreaInfo = function(id) return STUB.areas[id] end }
_G.GetFactionInfoByID = function(id) return STUB.factions[id] end
_G.GetNumLootItems = function() return #STUB.loot end
_G.GetLootSlotLink = function(s) return STUB.loot[s] and STUB.loot[s].link end
-- As the client: texture, item name, quantity, currencyID, quality, locked (STUB.loot[s].quality, else the
-- quality of the registered item).
_G.GetLootSlotInfo = function(s)
    local l = STUB.loot[s]
    local q = l and l.quality
    if l and q == nil and l.link then
        local it = STUB.items[tonumber(tostring(l.link):match("item:(%d+)"))]
        q = it and it.quality
    end
    return "icon", l and l.name, l and l.qty or 1, nil, q, false
end
_G.GetLootSourceInfo = function(s) local l = STUB.loot[s]; return l and l.src or "Creature-0-1-1-1-22917-1", l and l.qty or 1 end
_G.GetMasterLootCandidate = function(slot, i) return STUB.roster[i] and STUB.roster[i].name end
_G.GiveMasterLoot = function(slot, i) STUB.given = { slot = slot, i = i } end
-- The loot threshold of the group (STUB.lootThreshold, default 2: uncommon).
_G.GetLootThreshold = function() return STUB.lootThreshold or 2 end
-- The chat's link insertion: remembers the last link handed to it. The client calls
-- ChatFrameUtil.InsertLink; its deprecated alias ChatEdit_InsertLink exists only with the
-- deprecation fallbacks switched on, so the stub has none.
_G.ChatFrameUtil = { InsertLink = function(link) STUB.inserted = link; return true end }
-- A modified click on an item: shift puts the link into the chat, as the client does.
_G.HandleModifiedItemClick = function(link)
    STUB.modifiedClick = link
    if IsShiftKeyDown() then return ChatFrameUtil.InsertLink(link) end
    return false
end
-- Chat messages go through C_ChatInfo.SendChatMessage (no global SendChatMessage). The chat
-- lockdown of a boss fight: STUB.chatLock. The client announces a change with
-- ADDON_RESTRICTION_STATE_CHANGED (a test fires it through STUB.fire).
_G.C_ChatInfo = {
    SendChatMessage = function(text, chan, lang, target)
        if STUB.sendError then error(STUB.sendError) end
        STUB.chat[#STUB.chat + 1] = { text = text, chan = chan, target = target }
    end,
    InChatMessagingLockdown = function() return STUB.chatLock and true or false end,
}
-- "raid<STUB.playerRaidIndex>" is the player, as the raid unit of one's own character is.
_G.UnitIsUnit = function(a, b)
    if a == b then return true end
    local me = STUB.playerRaidIndex and ("raid" .. STUB.playerRaidIndex)
    return me ~= nil and ((a == me and b == "player") or (a == "player" and b == me))
end
-- The loot method: STUB.lootMethod (Enum.LootMethod.Masterlooter = 2) with the master looter's
-- party (STUB.mlPartyID) and raid index (STUB.mlRaidID).
_G.C_PartyInfo = { GetLootMethod = function() return STUB.lootMethod or 0, STUB.mlPartyID, STUB.mlRaidID end }
-- Group loot: the item link of a roll (STUB.rolls[rollID]).
STUB.rolls = {}
_G.GetLootRollItemLink = function(rollID) return STUB.rolls[rollID] end
-- The target's classification ("worldboss", "elite", ...) and death: STUB.targetClass, STUB.targetDead.
_G.UnitClassification = function(u)
    if u == "target" then return STUB.targetClass or "normal" end
    if u == "mouseover" then return STUB.mouseoverClass or "normal" end
    return "normal"
end
_G.UnitIsDead = function(u) if u == "target" then return STUB.targetDead and true or false end return false end
-- A boss fight in progress (STUB.encounter) and the addon restriction of an encounter (STUB.restricted,
-- restriction type 1); the client announces a change with ADDON_RESTRICTION_STATE_CHANGED.
_G.C_InstanceEncounter = { IsEncounterInProgress = function() return STUB.encounter and true or false end }
-- Restriction type 5 (addon chat) follows the chat lockdown STUB.chatLock.
_G.C_RestrictedActions = { IsAddOnRestrictionActive = function(kind)
    if kind == 5 then return STUB.chatLock and true or false end
    return (STUB.restricted and kind == 1) and true or false
end }

-- Addon messages. RegisterAddonMessagePrefix remembers the prefixes (STUB.prefixes) and answers
-- STUB.prefixResult when set (0 success, 1 duplicate otherwise). SendAddonMessage notes every try in
-- STUB.addonTries ({ prefix, text, chan, target, t, result }) and what went out in STUB.addon; the
-- result is STUB.addonResult when set, else 11 during STUB.chatLock, 5 RAID without a home raid,
-- 10 GUILD outside a guild, 6 WHISPER without a target, 2 over 255 bytes, 3 when ten messages of this
-- prefix went out within the last second of stub time, else 0. A sent message goes to BUS_SEND too
-- (the multi-client bus of run.py).
STUB.prefixes, STUB.addon, STUB.addonTries = {}, {}, {}
C_ChatInfo.RegisterAddonMessagePrefix = function(prefix)
    if STUB.prefixResult then return STUB.prefixResult end
    if STUB.prefixes[prefix] then return 1 end
    STUB.prefixes[prefix] = true
    return 0
end
C_ChatInfo.SendAddonMessage = function(prefix, text, chan, target)
    local result = STUB.addonResult
    if not result then
        if STUB.chatLock then result = 11
        elseif chan == "RAID" and not IsInRaid(LE_PARTY_CATEGORY_HOME) then result = 5
        elseif chan == "PARTY" and not IsInGroup(LE_PARTY_CATEGORY_HOME) then result = 5
        elseif chan == "GUILD" and not IsInGuild() then result = 10
        elseif chan == "WHISPER" and (type(target) ~= "string" or target == "") then result = 6
        elseif type(text) ~= "string" or #text > 255 then result = 2
        else
            local recent = 0
            for _, m in ipairs(STUB.addon) do
                if m.prefix == prefix and m.t > STUB.clock - 1 then recent = recent + 1 end
            end
            result = recent >= 10 and 3 or 0
        end
    end
    local m = { prefix = prefix, text = text, chan = chan, target = target, t = STUB.clock, result = result }
    STUB.addonTries[#STUB.addonTries + 1] = m
    if result == 0 then
        STUB.addon[#STUB.addon + 1] = m
        if BUS_SEND then BUS_SEND(STUB.player, prefix, text, chan, target) end
    end
    return result
end
-- Battlegrounds: STUB.battlefield (an instance of type "pvp" or "arena" comes from STUB.instance).
_G.C_PvP = { IsActiveBattlefield = function() return STUB.battlefield and true or false end }
-- Battleground queues (F-227): STUB.bgTypes the client's battlegrounds { { name, id } } in its language
-- (C_PvP.GetBattlegroundInfo on Forever; the returns of the global GetBattlegroundInfo on TBC and Era, a test
-- takes the first away in its preload); STUB.queues[slot] = { status = "queued" | "confirm" | "active", map = the
-- battleground's name, since = STUB.clock when the wait began (else waited = ms), est = ms (0 unknown), expire = s
-- left of the port, teamSize = an arena's (0 a battleground) } (a missing slot: "none"); STUB.maxBattlefield (3);
-- AcceptBattlefieldPort(slot, accept) is listed in STUB.ports.
STUB.bgTypes = { { name = "Alteractal", id = 1 }, { name = "Kriegshymnenschlucht", id = 2 }, { name = "Arathibecken", id = 3 } }
STUB.queues, STUB.ports, STUB.maxBattlefield = {}, {}, 3
C_PvP.GetBattlegroundInfo = function(i)
    local b = STUB.bgTypes[i]
    if not b then return nil end
    return { name = b.name, battlegroundID = b.id, canEnter = true, isHoliday = false, isRandom = false }
end
_G.GetNumBattlegroundTypes = function() return #STUB.bgTypes end
_G.GetBattlegroundInfo = function(i)
    local b = STUB.bgTypes[i]
    if not b then return nil end
    return b.name, true, false, false, b.id
end
_G.GetMaxBattlefieldID = function() return STUB.maxBattlefield end
_G.GetBattlefieldStatus = function(i)
    local q = STUB.queues[i]
    if not q then return "none", nil, 0 end
    return q.status, q.map, q.teamSize or 0
end
_G.GetBattlefieldTimeWaited = function(i)
    local q = STUB.queues[i]
    if not q or q.status ~= "queued" then return 0 end
    if q.since then return math.floor((STUB.clock - q.since) * 1000) end
    return q.waited or 0
end
_G.GetBattlefieldEstimatedWaitTime = function(i) local q = STUB.queues[i]; return q and q.est or 0 end
_G.GetBattlefieldPortExpiration = function(i)
    local q = STUB.queues[i]
    return q and q.status == "confirm" and (q.expire or 0) or 0
end
_G.AcceptBattlefieldPort = function(i, accept) STUB.ports[#STUB.ports + 1] = { i, accept and true or false } end
Enum.SendAddonMessageResult = { Success = 0, InvalidPrefix = 1, InvalidMessage = 2, AddonMessageThrottle = 3, InvalidChatType = 4,
    NotInGroup = 5, TargetRequired = 6, InvalidChannel = 7, ChannelThrottle = 8, GeneralError = 9, NotInGuild = 10,
    AddOnMessageLockdown = 11, TargetOffline = 12 }
Enum.RegisterAddonMessagePrefixResult = { Success = 0, DuplicatePrefix = 1, InvalidPrefix = 2, MaxPrefixes = 3 }
Enum.AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 }
Enum.AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 }
Enum.CompressionMethod = { Deflate = 0, Zlib = 1, Gzip = 2 }

-- C_EncodingUtil as a stand-in: SerializeCBOR is a deterministic Lua serializer (no real CBOR; a
-- round trip for numbers, strings, booleans and nested tables), CompressString only marks the text
-- (a round trip that checks the mark), EncodeBase64 and DecodeBase64 are real Base64. Bad input makes
-- the decoders return nothing (DeserializeCBOR raises). STUB.noEncoding (preload) takes it away.
do
    local function ser(v, out, depth)
        if depth > 100 then error("too deep") end
        local t = type(v)
        if t == "nil" then out[#out + 1] = "z"
        elseif t == "boolean" then out[#out + 1] = v and "T" or "F"
        elseif t == "number" then out[#out + 1] = "n" .. ("%.17g"):format(v) .. ";"
        elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
        elseif t == "table" then
            local keys = {}
            for k in pairs(v) do keys[#keys + 1] = k end
            table.sort(keys, function(a, b)
                if type(a) ~= type(b) then return type(a) == "number" end
                return a < b
            end)
            out[#out + 1] = "t"
            for _, k in ipairs(keys) do ser(k, out, depth + 1); ser(v[k], out, depth + 1) end
            out[#out + 1] = "e"
        else
            error("cannot serialize a " .. t)
        end
    end
    local function deser(s, pos, depth)
        if depth > 100 then error("too deep") end
        local c = s:sub(pos, pos)
        if c == "z" then return nil, pos + 1
        elseif c == "T" then return true, pos + 1
        elseif c == "F" then return false, pos + 1
        elseif c == "n" then
            local e = s:find(";", pos, true)
            local n = e and tonumber(s:sub(pos + 1, e - 1))
            if not n then error("bad number") end
            return n, e + 1
        elseif c == "s" then
            local e = s:find(":", pos, true)
            local len = e and tonumber(s:sub(pos + 1, e - 1))
            if not len or e + len > #s then error("bad string") end
            return s:sub(e + 1, e + len), e + len + 1
        elseif c == "t" then
            local t = {}
            pos = pos + 1
            while s:sub(pos, pos) ~= "e" do
                if pos > #s then error("open table") end
                local k, v
                k, pos = deser(s, pos, depth + 1)
                v, pos = deser(s, pos, depth + 1)
                if k == nil then error("nil key") end
                t[k] = v
            end
            return t, pos + 1
        end
        error("bad value at " .. pos)
    end
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local B64INV = {}
    for i = 1, 64 do B64INV[B64:sub(i, i)] = i - 1 end
    local function encode64(s)
        local out = {}
        for i = 1, #s, 3 do
            local a, b, c = s:byte(i, i + 2)
            local n = a * 65536 + (b or 0) * 256 + (c or 0)
            local q = { math.floor(n / 262144) % 64, math.floor(n / 4096) % 64, math.floor(n / 64) % 64, n % 64 }
            out[#out + 1] = B64:sub(q[1] + 1, q[1] + 1) .. B64:sub(q[2] + 1, q[2] + 1)
                .. (b and B64:sub(q[3] + 1, q[3] + 1) or "=") .. (c and B64:sub(q[4] + 1, q[4] + 1) or "=")
        end
        return table.concat(out)
    end
    local function decode64(s)
        if #s % 4 ~= 0 then return nil end
        local out = {}
        for i = 1, #s, 4 do
            local chunk = s:sub(i, i + 3)
            local pad = select(2, chunk:gsub("=", ""))
            if pad > 2 or (pad > 0 and i + 3 < #s) or chunk:find("=[^=]") then return nil end
            local n = 0
            for j = 1, 4 do
                local ch = chunk:sub(j, j)
                local v = ch == "=" and 0 or B64INV[ch]
                if not v then return nil end
                n = n * 64 + v
            end
            local bytes = string.char(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
            out[#out + 1] = bytes:sub(1, 3 - pad)
        end
        return table.concat(out)
    end
    STUB.encodingCalls = 0
    _G.C_EncodingUtil = {
        SerializeCBOR = function(v)
            STUB.encodingCalls = STUB.encodingCalls + 1
            local out = {}
            ser(v, out, 0)
            return "CB1" .. table.concat(out)
        end,
        DeserializeCBOR = function(s)
            if type(s) ~= "string" or s:sub(1, 3) ~= "CB1" then error("not CBOR") end
            local v, pos = deser(s, 4, 0)
            if pos ~= #s + 1 then error("trailing bytes") end
            return v
        end,
        CompressString = function(s, method) return "DF" .. tostring(method or 0) .. ":" .. s end,
        DecompressString = function(s, method)
            -- zlib (1): only the fixtures run.py unpacked with Python (STUB.inflate), else nothing
            if method == 1 then return type(s) == "string" and STUB.inflate[s] or nil end
            local mark = "DF" .. tostring(method or 0) .. ":"
            if type(s) ~= "string" or s:sub(1, #mark) ~= mark then return nil end
            return s:sub(#mark + 1)
        end,
        EncodeBase64 = function(s) return encode64(s) end,
        DecodeBase64 = function(s) return decode64(s) end,
        DeserializeJSON = function(s) return STUB.json(s) end,
    }
    -- The zlib texts of tests/fixtures/softres_*.txt, by their Base64 code: run.py unpacks them
    -- with Python's zlib (the stub has no inflate) and hands them over with STUB.addInflate.
    STUB.inflate = {}
    function STUB.addInflate(code, text)
        local raw = decode64(code)
        if raw then STUB.inflate[raw] = text end
    end
end

-- A small JSON reader for the stub's DeserializeJSON: objects, arrays (1-based), strings with the
-- usual escapes (\u to UTF-8), numbers, true, false, null (nil). Bad input raises, as the client does.
function STUB.json(s)
    if type(s) ~= "string" then error("not a string") end
    local pos = 1
    local function ws() pos = s:find("[^ \t\r\n]", pos) or (#s + 1) end
    local value
    local function str()
        local out = {}
        pos = pos + 1
        while true do
            local c = s:sub(pos, pos)
            if c == "" then error("open string") end
            if c == '"' then pos = pos + 1 break end
            if c == "\\" then
                local e = s:sub(pos + 1, pos + 1)
                local map = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
                if map[e] then
                    out[#out + 1] = map[e]
                    pos = pos + 2
                elseif e == "u" then
                    local n = tonumber(s:sub(pos + 2, pos + 5), 16)
                    if not n then error("bad escape") end
                    if n < 128 then out[#out + 1] = string.char(n)
                    elseif n < 2048 then out[#out + 1] = string.char(192 + math.floor(n / 64), 128 + n % 64)
                    else out[#out + 1] = string.char(224 + math.floor(n / 4096), 128 + math.floor(n / 64) % 64, 128 + n % 64) end
                    pos = pos + 6
                else
                    error("bad escape")
                end
            else
                out[#out + 1] = c
                pos = pos + 1
            end
        end
        return table.concat(out)
    end
    value = function(depth)
        if depth > 50 then error("too deep") end
        ws()
        local c = s:sub(pos, pos)
        if c == "{" then
            local t = {}
            pos = pos + 1
            ws()
            if s:sub(pos, pos) == "}" then pos = pos + 1 return t end
            while true do
                ws()
                if s:sub(pos, pos) ~= '"' then error("key expected at " .. pos) end
                local k = str()
                ws()
                if s:sub(pos, pos) ~= ":" then error(": expected at " .. pos) end
                pos = pos + 1
                t[k] = value(depth + 1)
                ws()
                local d = s:sub(pos, pos)
                pos = pos + 1
                if d == "}" then return t end
                if d ~= "," then error(", expected at " .. pos) end
            end
        elseif c == "[" then
            local t, n = {}, 0
            pos = pos + 1
            ws()
            if s:sub(pos, pos) == "]" then pos = pos + 1 return t end
            while true do
                n = n + 1
                t[n] = value(depth + 1)
                ws()
                local d = s:sub(pos, pos)
                pos = pos + 1
                if d == "]" then return t end
                if d ~= "," then error(", expected at " .. pos) end
            end
        elseif c == '"' then
            return str()
        elseif s:sub(pos, pos + 3) == "true" then pos = pos + 4 return true
        elseif s:sub(pos, pos + 4) == "false" then pos = pos + 5 return false
        elseif s:sub(pos, pos + 3) == "null" then pos = pos + 4 return nil
        end
        local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
        if not num or num == "" then error("bad value at " .. pos) end
        pos = pos + #num
        return tonumber(num) or error("bad number")
    end
    local v = value(0)
    ws()
    if pos <= #s then error("trailing text at " .. pos) end
    return v
end

-- Any value as Lua source ("return " .. STUB.dump(v) gives it back): tables with sorted keys,
-- functions and cycles as nil. The multi-client runner hands tables between runtimes with it.
function STUB.dump(v, seen)
    local t = type(v)
    if t == "string" then return ("%q"):format(v):gsub("\r", "\\r"):gsub("\n", "\\n") end
    if t == "number" then
        if v ~= v then return "(0/0)" end
        if v == math.huge then return "math.huge" end
        if v == -math.huge then return "-math.huge" end
        return ("%.17g"):format(v)
    end
    if t == "boolean" then return tostring(v) end
    if t ~= "table" then return "nil" end
    seen = seen or {}
    if seen[v] then return "nil" end
    seen[v] = true
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
        if type(a) ~= type(b) then return type(a) < type(b) end
        if type(a) == "number" or type(a) == "string" then return a < b end
        return tostring(a) < tostring(b)
    end)
    local parts = {}
    for _, k in ipairs(keys) do
        local kt = type(k)
        if kt == "string" or kt == "number" or kt == "boolean" then
            parts[#parts + 1] = "[" .. STUB.dump(k) .. "]=" .. STUB.dump(v[k], seen)
        end
    end
    seen[v] = nil
    return "{" .. table.concat(parts, ",") .. "}"
end

-- The guild roster: STUB.guild = { { name, class (token), online, rank, level, zone, note, onote (officer
-- note), status (0, 1 AFK, 2 DND), last = { years, months, days, hours } offline } } (rank: rank order, 1 = guild master, default
-- 3; zone "Shattrath" by default); requests are counted.
STUB.guild, STUB.guildRequests = {}, 0
C_GuildInfo.GuildRoster = function() STUB.guildRequests = STUB.guildRequests + 1 end
C_GuildInfo.IsGuildOfficer = function() return STUB.officer and true or false end
-- Rank permissions: STUB.rankFlags[rank] = { [flag] = true } (22 is "officer rank"); every other
-- flag is false. Calls are counted.
STUB.rankFlags, STUB.rankFlagCalls = {}, 0
C_GuildInfo.GuildControlGetRankFlags = function(rank)
    STUB.rankFlagCalls = STUB.rankFlagCalls + 1
    local out = {}
    for i = 1, 24 do out[i] = false end
    for k, v in pairs(STUB.rankFlags[rank] or {}) do out[k] = v end
    return out
end
STUB.rankNames = { "Gildenmeister", "Offizier", "Veteran", "Mitglied", "Rekrut" }
_G.GuildControlGetNumRanks = function() return #STUB.rankNames end
_G.GuildControlGetRankName = function(i) return STUB.rankNames[i] end
-- The guild as a club (C_Club): one club id while in a guild, its members from STUB.guild. Calls of
-- GetClubMembers and GetMemberInfo are counted (STUB.clubCalls).
STUB.clubCalls = 0
_G.C_Club = {
    GetGuildClubId = function() if not IsInGuild() then return nil end return 77 end,
    GetClubMembers = function(club)
        STUB.clubCalls = STUB.clubCalls + 1
        local out = {}
        if club ~= 77 then return out end
        for i = 1, #STUB.guild do out[i] = 1000 + i end
        return out
    end,
    GetMemberInfo = function(club, id)
        STUB.clubCalls = STUB.clubCalls + 1
        local m = club == 77 and STUB.guild[id - 1000]
        if not m then return nil end
        local last = m.online == false and m.last or nil
        return { isSelf = m.name == STUB.player, memberId = id, name = m.name, guildRankOrder = m.rank or 3,
                 guid = "Player-1-" .. id, presence = m.online == false and 3 or (m.status == 2 and 5) or ((m.status == 1 or type(m.status) == "string") and 4) or 1, classID = STUB.classIDs[m.class],
                 level = m.level or 70, guildRank = STUB.rankNames[m.rank or 3], zone = m.zone or "Shattrath",
                 memberNote = m.note or "", officerNote = m.onote or "",
                 lastOnlineYear = last and last[1], lastOnlineMonth = last and last[2], lastOnlineDay = last and last[3],
                 lastOnlineHour = last and last[4] }
    end,
}
-- Officer notes: the client shows them to an officer (STUB.officer) unless STUB.officerNotes says.
C_GuildInfo.CanViewOfficerNote = function()
    if STUB.officerNotes ~= nil then return STUB.officerNotes end
    return STUB.officer and true or false
end
-- Class ids and GetClassInfo(id): localized name, class token, id.
STUB.classIDs = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
_G.GetClassInfo = function(id)
    for file, n in pairs(STUB.classIDs) do
        if n == id then return file:sub(1, 1) .. file:sub(2):lower(), file, n end
    end
    return nil
end
_G.GetNumGuildMembers = function()
    local online = 0
    for _, m in ipairs(STUB.guild) do if m.online ~= false then online = online + 1 end end
    return #STUB.guild, online, online
end
_G.GetGuildRosterInfo = function(i)
    local m = STUB.guild[i]
    if not m then return nil end
    local rank = m.rank or 3
    return m.name, STUB.rankNames[rank] or "Mitglied", rank - 1, m.level or 70, m.class, m.zone or "Shattrath", m.note or "",
        m.onote or "", m.online ~= false, m.status or 0, m.class
end
-- Offline since: m.last = { years, months, days, hours } of an offline member; nothing while online.
_G.GetGuildRosterLastOnline = function(i)
    local m = STUB.guild[i]
    if not m or m.online ~= false or not m.last then return nil end
    return m.last[1], m.last[2], m.last[3], m.last[4]
end
-- Friends: STUB.friends = { { name, className (localized), online } }.
STUB.friends = {}
_G.C_FriendList = {
    GetNumFriends = function() return #STUB.friends end,
    GetFriendInfoByIndex = function(i)
        local f = STUB.friends[i]
        if not f then return nil end
        return { name = f.name, className = f.className, connected = f.online ~= false, level = 70 }
    end,
}

_G.hooksecurefunc = function(a, b, c)
    if type(a) == "string" then
        local orig = _G[a]
        _G[a] = function(...) local r = { orig(...) }; b(...); return unpack(r) end
    else
        local orig = a[b]
        a[b] = function(...) local r = { orig(...) }; c(...); return unpack(r) end
    end
end

_G.C_Timer = {
    After = function(s, fn) STUB.timers[#STUB.timers + 1] = { at = STUB.clock + s, fn = fn } end,
    NewTicker = function(s, fn)
        local t = { at = STUB.clock + s, fn = fn, every = s }
        t.Cancel = function() t.dead = true end
        STUB.timers[#STUB.timers + 1] = t
        return t
    end,
}
-- Advances the fake clock, firing timers in order. time() moves along with it.
function STUB.tick(seconds)
    local target = STUB.clock + seconds
    local due = STUB.now + seconds
    while true do
        local nextT
        for _, t in ipairs(STUB.timers) do
            if not t.dead and t.at <= target + 1e-9 and (not nextT or t.at < nextT.at) then nextT = t end
        end
        if not nextT then break end
        STUB.now = STUB.now + (nextT.at - STUB.clock)
        STUB.clock = nextT.at
        if nextT.every then nextT.at = nextT.at + nextT.every else nextT.dead = true end
        nextT.fn()
    end
    STUB.now = STUB.now + (target - STUB.clock)
    -- timers at odd moments leave rounding dust on the epoch, which the client's time() never has
    if math.abs(STUB.now - due) < 1e-3 then STUB.now = due end
    STUB.clock = target
    -- one frame at the end (the world map's OnUpdate scripts)
    if STUB.onFrame then STUB.onFrame(seconds) end
end

local NOOP = function() end
-- Anchors are recorded (points[point] = { rel, relPoint, x, y }, rel nil for the parent), so a test
-- can lay out a row and check that nothing overlaps or leaves its frame.
local POINT_ORDER = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }

local function getNumPoints(self)
    local n = 0
    for _ in pairs(self.points or {}) do n = n + 1 end
    return n
end

local function getPoint(self, i)
    local k = 0
    for _, p in ipairs(POINT_ORDER) do
        local e = self.points and self.points[p]
        if e then
            k = k + 1
            if k == (i or 1) then return p, e.rel, e.relPoint, e.x, e.y end
        end
    end
    return "CENTER", nil, "CENTER", 0, 0
end

local function setPoint(self, point, a, b, c, d)
    local rel, relPoint, x, y
    if type(a) == "table" then
        rel = a
        if type(b) == "string" then relPoint, x, y = b, c, d else relPoint, x, y = point, b, c end
    else
        relPoint, x, y = point, a, b
    end
    self.points = self.points or {}
    self.points[point] = { rel = rel, relPoint = relPoint, x = x or 0, y = y or 0 }
end
local function setAllPoints(self, rel)
    self.points = { TOPLEFT = { rel = rel, relPoint = "TOPLEFT", x = 0, y = 0 },
                    BOTTOMRIGHT = { rel = rel, relPoint = "BOTTOMRIGHT", x = 0, y = 0 } }
end
-- Every frame and region is kept in its parent's kids (in the order made), with its kind, draw layer
-- and font object (the template of CreateFontString, or SetFontObject), so tools/ui_layout.py can
-- draw a page and check its layout.
local function adopt(parent, child)
    if type(parent) == "table" then
        parent.kids = parent.kids or {}
        parent.kids[#parent.kids + 1] = child
    end
    -- a part a client template made (its art, its own buttons), not the addon's layout
    if (STUB.tplDepth or 0) > 0 then child.tplPart = true end
end
local function fontName(obj)
    if type(obj) == "table" then return obj.fontName end
    return obj
end
STUB.fontName = fontName
local function region(parent, kind, layer, template)
    local f = { text = "", shown = true, parent = parent, kind = kind, _kind = kind, layer = layer }
    if kind == "FontString" then f.font = template end
    adopt(parent, f)
    for _, m in ipairs({ "SetPoint", "SetWidth", "SetHeight", "SetSize", "SetJustifyH", "SetWordWrap", "SetTextColor", "SetFontObject",
                          "SetAllPoints", "AddMaskTexture", "SetColorTexture", "SetTexture", "SetTexCoord", "SetAlpha", "SetDrawLayer", "SetFont", "SetShadowOffset",
                          "SetDesaturated", "SetVertexColor", "ClearAllPoints", "SetJustifyV", "SetNonSpaceWrap", "SetSpacing", "SetMaxLines",
                          "SetBlendMode", "SetHorizTile", "SetVertTile", "SetSnapToPixelGrid", "SetTexelSnappingBias", "SetScale" }) do
        f[m] = NOOP
    end
    -- colours are kept, so a test can tell gold from grey
    f.SetTextColor = function(self, r, g, b, a) self.textColor = { r, g, b, a } end
    f.SetColorTexture = function(self, r, g, b, a) self.color = { r, g, b, a }; self.atlas = nil end
    f.SetAlpha = function(self, a) self.alpha = a end
    f.GetAlpha = function(self) return self.alpha or 1 end
    f.SetPoint = setPoint
    f.SetAllPoints = setAllPoints
    -- a font set by file is kept (the item display's font settings, F-158); the shadow's offset too
    f.SetFont = function(self, file, size, flags) self.fontFile, self.fontSize, self.fontFlags = file, size, flags; return true end
    f.GetFont = function(self) return self.fontFile, self.fontSize, self.fontFlags end
    f.SetShadowOffset = function(self, x, y) self.shadowX, self.shadowY = x, y end
    f.SetShadowColor = function(self, r, g, b, a) self.shadowColor = { r, g, b, a } end
    f.GetNumPoints, f.GetPoint = getNumPoints, getPoint
    f.GetSize = function(self) return self._w, self._h end
    f.ClearAllPoints = function(self) self.points = {} end
    f.SetWidth = function(self, w) self._w = w end
    f.SetHeight = function(self, h) self._h = h end
    f.SetSize = function(self, w, h) self._w, self._h = w, h end
    f.SetTexture = function(self, t) self.texture = t end
    f.SetDesaturated = function(self, on) self.desaturated = on and true or false end
    f.SetFontObject = function(self, obj) self.font = fontName(obj) end
    f.SetWordWrap = function(self, on) self.wordWrap = on and true or false end
    f.SetJustifyH = function(self, j) self.justifyH = j end
    f.SetDrawLayer = function(self, layer) self.layer = layer end
    f.SetBlendMode = function(self, mode) self.blend = mode end
    -- the line limit of a font string is kept, so a test can tell a clamped one
    f.SetMaxLines = function(self, n) self.maxLines = n end
    -- an atlas of the client's art by name; the test reads it back. Every call is counted
    -- (STUB.atlasCalls); an atlas the client lacks draws nothing and answers false, as in the client.
    f.SetTexCoord = function(self, ...) self.texCoord = { ... } end
    f.SetVertexColor = function(self, r, g, b, a) self.vertexColor = { r, g, b, a } end
    f.SetAtlas = function(self, name, useAtlasSize)
        assert(type(name) == "string" and name ~= "", "SetAtlas needs an atlas name")
        STUB.atlasCalls[name] = (STUB.atlasCalls[name] or 0) + 1
        if not C_Texture.GetAtlasInfo(name) then
            self.atlas = nil
            return false
        end
        self.atlas, self.texture, self.color = name, nil, nil
        return true
    end
    f.GetAtlas = function(self) return self.atlas end
    f.SetText = function(self, t) self.text = t end
    -- the client writes secret values too (STUB.open: a fixture's way to look at one)
    f.SetFormattedText = function(self, format, ...)
        local v = { ... }
        for i = 1, select("#", ...) do v[i] = STUB.open and STUB.open(v[i]) or v[i] end
        self.text = format:format(unpack(v))
    end
    f.SetGradient = function(self, how, from, to) assert((how == "VERTICAL" or how == "HORIZONTAL") and from.r and to.r) self.gradient = { from, to } end
    f.RemoveMaskTexture = NOOP
    f.GetText = function(self) return self.text end
    f.Show = function(self) self.shown = true end
    f.Hide = function(self) self.shown = false end
    f.IsShown = function(self) return self.shown end
    f.SetShown = function(self, on) self.shown = on and true or false end
    -- the width the client would draw the text in, estimated per character and font object
    -- (tests/textwidth.py through STUB.measure, which run.py sets); 6 px a character without it
    f.GetStringWidth = function(self)
        if STUB.measure then return STUB.measure(tostring(self.text or ""), self.font) end
        return #tostring(self.text or "") * 6
    end
    f.GetStringHeight = function(self) return 14 end
    -- a region's size: what was set, else a font string's text extent (a texture without one is 0)
    f.GetWidth = function(self)
        if self._w then return self._w end
        return self._kind == "FontString" and self:GetStringWidth() or 0
    end
    f.GetHeight = function(self)
        if self._h then return self._h end
        return self._kind == "FontString" and self:GetStringHeight() or 0
    end
    -- a texture turns (radians, counter-clockwise); STUB.noRotation makes regions without it
    if not STUB.noRotation then f.SetRotation = function(self, r) self.rotation = r end end
    return f
end
-- The client's atlases Amisia and the templates it inherits use, with their size (Forever 1.60.1;
-- the sizes are only plausible, the names are the client's). C_Texture.GetAtlasInfo answers them;
-- STUB.missingAtlases[name] makes one go missing (a patch renamed it).
STUB.missingAtlases, STUB.atlasCalls = {}, {}
STUB.atlases = {
    ["Profession-Background-Overview"] = { 750, 594 },
    ["Professions-background-summarylist"] = { 304, 480 },
    ["Professions_Recipe_Active"] = { 270, 20 },
    ["Professions_Recipe_Hover"] = { 270, 20 },
    ["common-insideframe"] = { 420, 420 },
    ["questlog-icon-setting"] = { 15, 16 },   -- UIPanelIconDropdownButtonTemplate (SharedXML/Mainline)
    ["Professions-skillbar-bg"] = { 453, 18 },
    ["Professions-skillbar-frame"] = { 451, 29 },
    ["common-dropdown-bg"] = { 128, 128 },
    ["common-search-border-left"] = { 8, 20 },
    ["common-search-border-middle"] = { 10, 20 },
    ["common-search-border-right"] = { 8, 20 },
    ["common-search-magnifyingglass"] = { 10, 10 },
    ["common-search-clearbutton"] = { 10, 10 },
    ["common-sidetab"] = { 43, 50 },
    ["common-button-list-collapseExpand"] = { 300, 25 },
    ["common-button-list-minus"] = { 12, 12 },
    ["common-button-list-plus"] = { 12, 12 },
    ["checkbox-minimal"] = { 30, 29 },
    ["checkmark-minimal"] = { 30, 29 },
    ["checkmark-minimal-disabled"] = { 30, 29 },
    ["RedButton-Exit"] = { 24, 24 },
    ["RedButton-Highlight"] = { 24, 24 },
}
for _, base in ipairs({ "common-dropdown-a-button", "common-dropdown-b-button" }) do
    STUB.atlases[base] = { 26, 26 }
    for _, s in ipairs({ "hover", "pressed", "pressedhover", "open", "disabled" }) do
        STUB.atlases[base .. "-" .. s] = { 26, 26 }
        if base == "common-dropdown-a-button" then STUB.atlases[base .. "-" .. s .. "-shadowless"] = { 26, 26 } end
    end
end
STUB.atlases["common-dropdown-a-button-shadowless"] = { 26, 26 }
-- the filter button is wide (its arrow sits in its right end), the reset button a small circle
for _, s in ipairs({ "", "-hover", "-pressed", "-pressedhover", "-open", "-disabled" }) do
    STUB.atlases["common-dropdown-b-button" .. s] = { 143, 26 }
end
STUB.atlases["auctionhouse-ui-filter-redx"] = { 23, 23 }
-- the auction house's category bars (Blizzard_AuctionHouseUI/Mainline AuctionHouseFilterButton_SetUp)
STUB.atlases["auctionhouse-nav-button"] = { 136, 32 }
STUB.atlases["auctionhouse-nav-button-select"] = { 132, 21 }
STUB.atlases["auctionhouse-nav-button-highlight"] = { 132, 21 }
STUB.atlases["auctionhouse-nav-button-secondary"] = { 133, 32 }
STUB.atlases["auctionhouse-nav-button-secondary-select"] = { 122, 21 }
STUB.atlases["auctionhouse-nav-button-secondary-highlight"] = { 122, 21 }
-- the client's talent window (Blizzard_SharedTalentUI, Blizzard_PlayerSpells/Camelot)
STUB.atlases["UI-HUD-ActionBar-IconFrame-Mask"] = { 64, 64 }
STUB.atlases["UI-HUD-ActionBar-IconFrame"] = { 46, 45 }
for _, name in ipairs({ "talents-node-square-yellow", "talents-node-square-green", "talents-node-square-gray",
                        "talents-arrow-head-yellow", "talents-arrow-head-gray" }) do
    STUB.atlases[name] = { 44, 44 }
end
for _, cls in ipairs({ "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" }) do
    STUB.atlases["talent-background-" .. cls] = { 1612, 750 }
end
-- the quest icon of the map legend (Forever loads the mainline MapLegendFrameData): the quest giver marks
STUB.atlases["QuestNormal"] = { 28, 28 }
-- the dungeon and raid entrance marks of the world map (Forever has them under these names)
STUB.atlases["Dungeon"], STUB.atlases["Raid"] = { 32, 32 }, { 32, 32 }
-- the quest log's dungeon and raid quest marks (the badge of the dungeon quest givers' pins, F-179):
-- not yet confirmed on Forever; `/amisia selbsttest` reports them, the pins fall back to the two above
STUB.atlases["questlog-questtypeicon-dungeon"], STUB.atlases["questlog-questtypeicon-raid"] = { 16, 16 }, { 16, 16 }
-- the side bar's symbols (D-70): the favourite star (AuctionHouseSearchBar) and the gold coin (MoneyFrame), both on Forever
STUB.atlases["auctionhouse-icon-favorite"], STUB.atlases["coin-gold"] = { 13, 13 }, { 12, 12 }
-- the group finder's role and class icons (Blizzard_UIPanelTemplates/Camelot, Blizzard_GroupFinder_VanillaStyle)
for _, r in ipairs({ "tank", "heal", "dps" }) do STUB.atlases["groupfinder-icon-role-large-" .. r] = { 18, 18 } end
for _, cls in ipairs({ "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" }) do
    STUB.atlases["groupfinder-icon-class-" .. cls] = { 18, 18 }
end
for _, part in ipairs({ "128-RedButton-Left", "128-RedButton-Right", "_128-RedButton-Center" }) do
    for _, s in ipairs({ "", "-Pressed", "-Disabled" }) do STUB.atlases[part .. s] = { part:find("Center") and 64 or 114, 128 } end
end
STUB.atlases["128-RedButton-Highlight"] = { 441, 128 }
_G.C_Texture = {
    GetAtlasInfo = function(name)
        local a = type(name) == "string" and not STUB.missingAtlases[name] and STUB.atlases[name]
        if not a then return nil end
        return { width = a[1], height = a[2], file = 1, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
    end,
}

-- Colours and strings of the client (the German one).
local function color(r, g, b, a)
    return { r = r, g = g, b = b, a = a or 1, GetRGB = function(self) return self.r, self.g, self.b end,
             GetRGBA = function(self) return self.r, self.g, self.b, self.a end }
end
_G.NORMAL_FONT_COLOR = color(1, 0.82, 0)
_G.HIGHLIGHT_FONT_COLOR = color(1, 1, 1)
_G.DISABLED_FONT_COLOR = color(0.5, 0.5, 0.5)
_G.SEARCH = "Suchen"
_G.BaseScrollBoxEvents = { OnScroll = "OnScroll" }
_G.ScrollBoxConstants = { NoScrollInterpolation = true }

-- HideUIPanel and ShowUIPanel are blocked for an addon's call in combat ("Aktion blockiert"):
-- the stub raises then.
_G.HideUIPanel = function(frame)
    if InCombatLockdown() then error("HideUIPanel: action blocked in combat") end
    if frame then frame:Hide() end
end
_G.ShowUIPanel = function(frame)
    if InCombatLockdown() then error("ShowUIPanel: action blocked in combat") end
    if frame then frame:Show() end
end
_G.UIPanelCloseButton_OnClick = function(self)
    local parent = self:GetParent()
    if parent then HideUIPanel(parent) end
end

-- The templates of the client Amisia inherits, by name: each builder makes the parts and methods
-- of the template Amisia touches (Blizzard_SharedXML of Forever 1.60.1). The template's own
-- scripts are set as in the client, so a test can tell whether the addon kept them (HookScript)
-- or threw them away (SetScript); they count their runs in tplRuns[script].
local TEMPLATES = {}
STUB.templates = TEMPLATES
STUB.missingTemplates = {}
local function tplScript(f, script, fn)
    f.scripts[script] = function(self, ...)
        self.tplRuns = self.tplRuns or {}
        self.tplRuns[script] = (self.tplRuns[script] or 0) + 1
        if fn then return fn(self, ...) end
    end
end
local function part(f, key, layer, globalSuffix)
    local t = f:CreateTexture(nil, layer)
    f[key] = t
    if globalSuffix and f.name then _G[f.name .. globalSuffix] = t end
    return t
end
local function closeButton(f, kind, name)
    f.tplW, f.tplH = 24, 24
    f:SetFrameLevel(510)
    tplScript(f, "OnClick", UIPanelCloseButton_OnClick)
end
TEMPLATES.UIPanelCloseButton = closeButton
TEMPLATES.UIPanelCloseButtonNoScripts = function(f)
    f.tplW, f.tplH = 24, 24
    f:SetFrameLevel(510)
end
-- the red "-" (Blizzard_SharedXML/Mainline: RedButton-MiniCondense), no scripts of its own
TEMPLATES.UIPanelHideButtonNoScripts = function(f)
    f.tplW, f.tplH = 24, 24
    f:SetFrameLevel(510)
end
TEMPLATES.UIPanelCloseButtonDefaultAnchors = function(f, kind, name)
    closeButton(f, kind, name)
    f:SetPoint("TOPRIGHT", -2, 1)
end
-- the client's tooltip (an own GameTooltip, e.g. the duel request card)
TEMPLATES.GameTooltipTemplate = function() end
TEMPLATES.UIPanelButtonTemplate = function(f)
    f.Text = f:CreateFontString()
    f.Left, f.Middle, f.Right = f:CreateTexture(), f:CreateTexture(), f:CreateTexture()
end
TEMPLATES.UIPanelScrollFrameTemplate = function(f)
    f.ScrollBar = CreateFrame("Slider", nil, f)
end
TEMPLATES.PortraitFrameTemplate = function(f, kind, name)
    f.tplW, f.tplH = 338, 424
    f.NineSlice = CreateFrame("Frame", nil, f)
    f.NineSlice:SetFrameLevel(500)
    f.NineSlice:SetAllPoints()
    local bg = part(f, "Bg", "BACKGROUND", "Bg")
    bg.texture = "Interface\\FrameGeneral\\UI-Background-Rock"
    bg:SetPoint("TOPLEFT", 2, -21)
    bg:SetPoint("BOTTOMRIGHT", -2, 2)
    local streaks = part(f, "TopTileStreaks", "BORDER")
    streaks:SetPoint("TOPLEFT", 6, -21)
    streaks:SetPoint("TOPRIGHT", -2, -21)
    f.PortraitContainer = CreateFrame("Frame", nil, f)
    f.PortraitContainer:SetFrameLevel(400)
    f.PortraitContainer:SetSize(1, 1)
    f.PortraitContainer:SetPoint("TOPLEFT")
    local portrait = f.PortraitContainer:CreateTexture(nil, "OVERLAY")
    portrait:SetSize(62, 62)
    portrait:SetPoint("TOPLEFT", -5, 7)
    f.PortraitContainer.portrait = portrait
    if name then _G[name .. "Portrait"] = portrait end
    f.TitleContainer = CreateFrame("Frame", nil, f)
    f.TitleContainer:SetFrameLevel(510)
    f.TitleContainer:SetHeight(20)
    f.TitleContainer:SetPoint("TOPLEFT", 58, -1)
    f.TitleContainer:SetPoint("TOPRIGHT", -24, -1)
    local title = f.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -5)
    title:SetPoint("LEFT")
    title:SetPoint("RIGHT")
    f.TitleContainer.TitleText = title
    if name then _G[name .. "TitleText"] = title end
    f.CloseButton = CreateFrame("Button", name and (name .. "CloseButton") or nil, f, "UIPanelCloseButtonDefaultAnchors")
    -- a template's children are shown, as in the client
    f.NineSlice.shown, f.PortraitContainer.shown, f.TitleContainer.shown, f.CloseButton.shown = true, true, true, true
    f.SetPortraitToAsset = function(self, tex) self.portraitAsset = tex; self.PortraitContainer.portrait:SetTexture(tex) end
    f.SetPortraitShown = function(self, on) self.PortraitContainer.portrait:SetShown(on) end
    f.SetBorder = function(self, layout) self.border = layout end
    f.GetTitleText = function(self) return self.TitleContainer.TitleText end
    f.SetTitle = function(self, t) self.TitleContainer.TitleText:SetText(t) end
    f.SetTitleOffsets = function(self, l, r)
        self.TitleContainer:SetPoint("TOPLEFT", self, "TOPLEFT", l or 58, -1)
        self.TitleContainer:SetPoint("TOPRIGHT", self, "TOPRIGHT", r or -24, -1)
    end
end
-- the three-slice red button: its slices follow the state and the height (UpdateScale)
TEMPLATES.SharedButtonSmallTemplate = function(f)
    f.tplW, f.tplH = 138, 28
    f.Left, f.Right, f.Center = f:CreateTexture(nil, "BACKGROUND"), f:CreateTexture(nil, "BACKGROUND"), f:CreateTexture(nil, "BACKGROUND")
    f.Left:SetPoint("TOPLEFT")
    f.Right:SetPoint("TOPRIGHT")
    f.Text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.Text:SetPoint("CENTER")
    local setText = f.SetText
    f.SetText = function(self, t) setText(self, t); self.Text:SetText(t) end
    for _, s in ipairs({ "OnMouseDown", "OnMouseUp", "OnShow", "OnEnable", "OnDisable", "OnEnter", "OnLeave", "OnSizeChanged" }) do
        tplScript(f, s)
    end
    f.motionScriptsWhileDisabled = true
end
TEMPLATES.ListHeaderVisualTemplate = function(f)
    f.CollapseButton = CreateFrame("Button", nil, f)
    f.CollapseButton:SetSize(20, 20)
    f.CollapseButton.shown = true
    f.CollapseButton:SetPoint("RIGHT", -6, 0)
    f.CollapseButton.Icon = f.CollapseButton:CreateTexture(nil, "ARTWORK")
    f.ButtonText = f:CreateFontString(nil, "OVERLAY", "Game15Font_Shadow")
    f.ButtonText:SetPoint("LEFT", 8, 0)
    f.ButtonText:SetPoint("RIGHT", f.CollapseButton, "LEFT", -4, 0)
    f.SetHeaderText = function(self, t) self.ButtonText:SetText(t) end
    f.SetTitleColor = function(self, useHighlight, c)
        self.titleColors = self.titleColors or {}
        self.titleColors[useHighlight] = c
        if not useHighlight then self.ButtonText:SetTextColor(c:GetRGB()) end
    end
    f.GetCollapseButton = function(self) return self.CollapseButton end
end
TEMPLATES.ListHeaderCodeTemplate = function(f)
    f.SetClickHandler = function(self, fn) self.customClickHandler = fn end
    tplScript(f, "OnClick", function(self, button) if self.customClickHandler then self.customClickHandler(self, button) end end)
    for _, s in ipairs({ "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp" }) do tplScript(f, s) end
    f.UpdateCollapsedState = function(self, collapsed)
        self.collapsed = collapsed
        if self.CollapseButton then
            self.CollapseButton.collapsed = collapsed
            self.CollapseButton.Icon.atlas = collapsed and "common-button-list-plus" or "common-button-list-minus"
        end
    end
end
-- the side tab: a Frame (no Button); a click comes through the custom mouse-up handler
TEMPLATES.LargeSideTabButtonTemplate = function(f)
    f.tplW, f.tplH = 43, 50
    f.Icon = f:CreateTexture(nil, "ARTWORK")
    f.SelectedTexture = f:CreateTexture(nil, "OVERLAY")
    f.SelectedTexture:Hide()
    -- as SidePanelTabButtonMixin: SetChecked lays the icon over the tab's interior when fillToInterior
    f.SetChecked = function(self, on)
        self.checked = on and true or false
        self.SelectedTexture:SetShown(self.checked)
        if self.fillToInterior then
            self.Icon:ClearAllPoints()
            self.Icon:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -5)
            self.Icon:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -5, 5)
        end
    end
    f.SetCustomOnMouseUpHandler = function(self, fn) self.customMouseUpHandler = fn end
    tplScript(f, "OnMouseUp", function(self, button, upInside)
        if self.customMouseUpHandler then self.customMouseUpHandler(self, button, upInside) end
    end)
end
function STUB.clickTab(tab) tab.scripts.OnMouseUp(tab, "LeftButton", true) end
-- The minimap's quick menu flat: each tab's entry replaced by its pages (without "Zurück"), then
-- the rest; { { label, fn } } in the order a player meets them.
function STUB.quickMenu()
    local ns = NS
    local out = {}
    for _, e in ipairs(ns.MinimapMenuEntries()) do
        if e.sub then
            local sub = ns.MinimapMenuEntries(e.sub)
            for i = 1, #sub - 1 do out[#out + 1] = sub[i] end
        else
            out[#out + 1] = e
        end
    end
    return out
end
-- The bottom tab of a panel (PanelTabButtonTemplate, Blizzard_SharedXML): the six slices of its
-- art (atlases the template sets, so they are not counted as the addon's), the label in Text (its
-- normal font GameFontNormalSmall); the client's PanelTemplates_* functions below size and select it.
TEMPLATES.PanelTabButtonTemplate = function(f)
    f.tplW, f.tplH = 10, 32
    local atl = { Left = "uiframe-tab-left", Middle = "_uiframe-tab-center", Right = "uiframe-tab-right",
                  LeftActive = "uiframe-activetab-left", MiddleActive = "_uiframe-activetab-center",
                  RightActive = "uiframe-activetab-right" }
    f.TabTextures = {}
    for _, key in ipairs({ "LeftActive", "RightActive", "MiddleActive", "Left", "Right", "Middle" }) do
        local t = part(f, key, "BACKGROUND")
        t.atlas = atl[key]
        -- the edge pieces: 20 px on Forever, 35 on the classic clients (STUB.classicTabs)
        t._w = key:find("Middle") and nil or (STUB.classicTabs and 35 or 20)
        f.TabTextures[#f.TabTextures + 1] = t
    end
    f.Text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.Text:SetPoint("CENTER", 0, 2)
    local setText = f.SetText
    f.SetText = function(self, t) setText(self, t); self.Text:SetText(t) end
    f.GetFontString = function(self) return self.Text end
    f.SetDisabledFontObject = function(self, obj) self.disabledFont = STUB.fontName(obj) end
    -- PanelTabButtonMixin: sized again on show and on DISPLAY_SIZE_CHANGED by the parent's fields
    local function resize(self)
        local p = self:GetParent() or {}
        if _G.PanelTemplates_TabResize then _G.PanelTemplates_TabResize(self, p.tabPadding, nil, p.minTabWidth, p.maxTabWidth) end
    end
    tplScript(f, "OnShow", resize)
    tplScript(f, "OnEvent", function(self) if self:IsVisible() then resize(self) end end)
    if f.RegisterEvent then f:RegisterEvent("DISPLAY_SIZE_CHANGED") end
    f.motionScriptsWhileDisabled = true
end
-- the client's tab helpers (SharedUIPanelTemplates.lua of Forever 1.60.1), as far as Amisia calls them
-- The classic clients' PanelTemplates_TabResize (Blizzard_SharedXML/Classic of TBC 2.5.6 and Era 1.15.9):
-- text + padding (24 without one), at least minWidth, and then both edge pieces on top.
local function classicTabResize(tab, padding, absoluteSize, minWidth, maxWidth)
    local sides = 2 * tab.Left:GetWidth()
    tab.Text:SetWidth(0)
    local textWidth = tab.Text:GetStringWidth()   -- a width of 0 measures the whole text
    local width, tabWidth
    if absoluteSize then
        width = math.max(1, absoluteSize - sides)
        tabWidth = math.max(sides, absoluteSize)
    else
        width = textWidth + (padding or 24)
        if maxWidth and width > maxWidth then width = maxWidth + (padding or 24) end
        if minWidth and width < minWidth then width = minWidth end
        tabWidth = width + sides
    end
    if tab.Middle then tab.Middle:SetWidth(width) end
    tab:SetWidth(tabWidth)
end
_G.PanelTemplates_TabResize = function(tab, padding, absoluteSize, minWidth, maxWidth)
    if STUB.classicTabs then return classicTabResize(tab, padding, absoluteSize, minWidth, maxWidth) end
    tab.Text:SetWidth(0)
    local width = tab.Text:GetStringWidth() + 20 + (padding or 0)
    local sides = tab.Left:GetWidth() + tab.Right:GetWidth()
    minWidth = minWidth or sides
    if absoluteSize then width = math.max(sides, absoluteSize)
    elseif maxWidth and width > maxWidth then width = maxWidth
    elseif minWidth and width < minWidth then width = minWidth end
    tab.Text:SetWidth(width - 20 - (padding or 0))
    tab:SetWidth(width)
end
_G.PanelTemplates_SelectTab = function(tab)
    tab.Left:Hide(); tab.Middle:Hide(); tab.Right:Hide()
    tab:Disable()
    tab.Text:SetPoint("CENTER", tab, "CENTER", 0, -3)
    tab.LeftActive:Show(); tab.MiddleActive:Show(); tab.RightActive:Show()
    tab.selected = true
end
_G.PanelTemplates_DeselectTab = function(tab)
    tab.Left:Show(); tab.Middle:Show(); tab.Right:Show()
    tab:Enable()
    tab.Text:SetPoint("CENTER", tab, "CENTER", 0, 2)
    tab.LeftActive:Hide(); tab.MiddleActive:Hide(); tab.RightActive:Hide()
    tab.selected = false
end
local function inputVisual(f)
    f.tplH = 20
    f.Left = f:CreateTexture(nil, "BACKGROUND")
    f.Left:SetSize(8, 20)
    f.Left:SetPoint("LEFT", -5, 0)
    f.Right = f:CreateTexture(nil, "BACKGROUND")
    f.Right:SetSize(8, 20)
    f.Right:SetPoint("RIGHT", 0, 0)
    f.Middle = f:CreateTexture(nil, "BACKGROUND")
    f.Middle:SetHeight(20)
    f.Middle:SetPoint("LEFT", f.Left, "RIGHT")
    f.Middle:SetPoint("RIGHT", f.Right, "LEFT")
end
TEMPLATES.InputBoxTemplate = function(f)
    inputVisual(f)
    tplScript(f, "OnEscapePressed", function(self) self:ClearFocus() end)
    tplScript(f, "OnEditFocusLost")
    tplScript(f, "OnEditFocusGained")
    tplScript(f, "OnTabPressed")
end
TEMPLATES.SearchBoxTemplate = function(f)
    TEMPLATES.InputBoxTemplate(f)
    f.Instructions = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    f.Instructions:SetPoint("TOPLEFT", 16, 0)
    f.Instructions:SetPoint("BOTTOMRIGHT", -20, 0)
    f.Instructions:SetText(SEARCH)
    f.searchIcon = f:CreateTexture(nil, "OVERLAY")
    f.searchIcon:SetPoint("LEFT", 1, -1)
    f.clearButton = CreateFrame("Button", nil, f)
    f.clearButton:SetSize(17, 17)
    f.clearButton:SetPoint("RIGHT", -3, 0)
    f.clearButton.shown = false
    tplScript(f.clearButton, "OnClick", function(self)
        local box = self:GetParent()
        box:SetText("")
        if box.scripts.OnTextChanged then box.scripts.OnTextChanged(box, false) end
        box:ClearFocus()
    end)
    tplScript(f, "OnEscapePressed", function(self) self:ClearFocus() end)
    tplScript(f, "OnEnterPressed", function(self) self:ClearFocus() end)
    tplScript(f, "OnEditFocusLost", function(self) if self:GetText() == "" then self.clearButton:Hide() end end)
    tplScript(f, "OnEditFocusGained", function(self) self.clearButton:Show() end)
    tplScript(f, "OnTextChanged", function(self)
        self.clearButton:SetShown(self:HasFocus() or self:GetText() ~= "")
        self.Instructions:SetShown(self:GetText() == "")
    end)
end
-- the minimal scroll bar: visible (extent), pan and scroll as percentages; a change of the scroll
-- runs the OnScroll callbacks (owner, percentage), as the client's does
local function clamp01(v) return math.max(0, math.min(1, v or 0)) end
TEMPLATES.MinimalScrollBar = function(f)
    f.tplW, f.tplH = 8, 560
    f.visible, f.pan, f.scroll, f.callbacks = 0, 0, 0, {}
    local function update(self)
        if self.hideIfUnscrollable then self:SetShown(self:HasScrollableExtent()) end
    end
    f.HasScrollableExtent = function(self) return self.visible > 1e-5 and self.visible < 1 - 1e-5 end
    f.SetVisibleExtentPercentage = function(self, p) self.visible = clamp01(p); update(self) end
    f.GetVisibleExtentPercentage = function(self) return self.visible end
    f.SetPanExtentPercentage = function(self, p) self.pan = clamp01(p) end
    f.GetPanExtentPercentage = function(self) return self.pan end
    f.GetScrollPercentage = function(self) return self.scroll end
    f.SetHideIfUnscrollable = function(self, on) self.hideIfUnscrollable = on; update(self) end
    f.RegisterCallback = function(self, event, fn, owner)
        self.callbacks[#self.callbacks + 1] = { event = event, fn = fn, owner = owner }
    end
    f.SetScrollPercentage = function(self, p)
        self.scroll = clamp01(p)
        update(self)
        for _, c in ipairs(self.callbacks) do
            if c.event == BaseScrollBoxEvents.OnScroll then c.fn(c.owner, self.scroll) end
        end
    end
    f.ScrollStepInDirection = function(self, dir) self:SetScrollPercentage(self.scroll + self.pan * dir) end
    -- the controller's wheel: the pan extent times wheelPanScalar (2.0 unless the owner sets one)
    f.wheelPanScalar = 2.0
    tplScript(f, "OnMouseWheel", function(self, value)
        local step = clamp01(self.pan * self.wheelPanScalar)
        self:SetScrollPercentage(self.scroll + (value < 0 and step or -step))
    end)
end
function STUB.scrollBar(bar, pct) bar:SetScrollPercentage(pct) end
TEMPLATES.MinimalCheckboxTemplate = function(f, kind)
    if kind ~= "CheckButton" then error("MinimalCheckboxTemplate needs a CheckButton", 3) end
    f.tplW, f.tplH = 30, 29
    -- the state textures come with useAtlasSize: the atlas's own 30 x 29, no anchors
    for _, key in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "CheckedTexture", "DisabledCheckedTexture" }) do
        local t = part(f, key, "ARTWORK")
        t._w, t._h = 30, 29
    end
end
TEMPLATES.TooltipBackdropTemplate = function(f)
    f.NineSlice = CreateFrame("Frame", nil, f)
    f.NineSlice:SetAllPoints()
end
-- The client's secure action button (SecureTemplates.lua): a protected frame. In combat
-- (InCombatLockdown) an addon may not show, hide, move, size or re-parent it, set its attributes, nor do
-- any of that to the frames it hangs on: its parents (up to UIParent) and the frames it is anchored to.
-- The stub records such a call in STUB.blocked and raises, so a test sees it. A click (f:Click(), the
-- template's own OnClick) records the attributes in STUB.secureUses as the template would use them
-- (type "item": the item given); PreClick and PostClick run around it, as in the client.
STUB.blocked, STUB.secureUses = {}, {}
local PROTECTED_METHODS = { "Show", "Hide", "SetPoint", "SetAllPoints", "ClearAllPoints", "SetSize", "SetWidth", "SetHeight",
    "SetParent", "SetScale", "StartMoving", "StopMovingOrSizing", "SetAttribute", "EnableMouse", "SetFrameStrata", "Raise" }
local function protectFrame(fr)
    if type(fr) ~= "table" or fr == UIParent or fr.protectedGuard then return end
    fr.protectedGuard = true
    fr.IsProtected = function() return true, false end
    for _, m in ipairs(PROTECTED_METHODS) do
        local orig = fr[m]
        if type(orig) == "function" then
            fr[m] = function(self, ...)
                if InCombatLockdown() then
                    STUB.blocked[#STUB.blocked + 1] = { frame = self, method = m }
                    error(("%s: action blocked in combat (protected frame)"):format(m), 2)
                end
                return orig(self, ...)
            end
        end
    end
end
STUB.protectFrame = protectFrame
-- The client's aura parts for addons (Blizzard_AuraContainer, Forever 1.60.1.71619; F-393). STUB.auras[unit] = { { id =, name =, icon =,
-- harmful =, mine =, stacks = }, ... } is what is on a unit. A container looks at it on UpdateAllAuras (the client: when its unit's auras
-- change), never on another target by itself. Its buttons may be touched in initializeFrame, later only while auras are not secret.
STUB.auras = {}
TEMPLATES.CooldownFrameTemplate = function(f)
    for _, m in ipairs({ "SetHideCountdownNumbers", "SetDrawEdge", "SetDrawBling" }) do f[m] = function() end end
    f.SetReverse = function(self, on) self.reverse = on end
    f.SetDrawEdge = function(self, on) self.edge = on end
    f.SetSwipeColor = function(self, r, g, b, a) assert(r and g and b and a) self.swipeColor = { r, g, b, a } end
    f.SetSwipeTexture = function(self, file, r, g, b, a) assert(r and g and b and a) self.swipeFile, self.swipeColor = file, { r, g, b, a } end
    f.SetUseCircularEdge = function(self, on) assert(type(on) == "boolean") self.circular = on end
    f.SetCooldownFromDurationObject = function(self, d) self.duration = assert(d, "a duration object") end
    f.Clear = function(self) self.duration = nil end
end
TEMPLATES.DisableUntrustedLayoutScriptsTemplate = function(f) f.layoutScriptsOff = true end
_G.CustomAuraContainerLayoutDefaults = {}
local FILTER_WORDS = {}
for w in ("HELPFUL HARMFUL PLAYER RAID CANCELABLE EXTERNAL_DEFENSIVE CROWD_CONTROL RAID_IN_COMBAT RAID_PLAYER_DISPELLABLE BIG_DEFENSIVE IMPORTANT DISPELLABLE"):gmatch("%S+") do FILTER_WORDS[w] = true end
local FILTER_KEYS = { includeSpellIDs = "table", excludeSpellIDs = "table", includeDispelTypes = "table", excludeDispelTypes = "table", maxDuration = "number", isBossAura = "boolean",
    isStealable = "boolean", isFromPlayerOrPlayerPet = "boolean" }
TEMPLATES.CustomAuraContainerTemplate = function(f, kind)
    assert(kind == "AuraContainer", "CustomAuraContainerTemplate is an AuraContainer")
    f.unit, f.parts = "none", {}
    local function check(filter, options)
        for word in filter:gmatch("[^|]+") do assert(FILTER_WORDS[word], "filter " .. filter) end
        local ids = options.candidateFilters and options.candidateFilters.includeSpellIDs
        for k, v in pairs(options.candidateFilters or {}) do assert(FILTER_KEYS[k] == type(v), "candidate filter " .. k) end
        -- a group may take whatever is there (F-405)
        if options.many and ids == nil then return nil end
        assert(type(ids) == "table" and next(ids) ~= nil, "includeSpellIDs is a map")
        for id, on in pairs(ids) do assert(type(id) == "number" and on == true, "includeSpellIDs is a map") end
        return ids
    end
    local function button(options)
        local b = CreateFrame("Button", nil, f)
        b.shown = false
        for _, m in ipairs({ "SetIcon", "SetDurationCooldown", "SetDurationText", "SetApplicationCount", "SetSpellName", "SetDurationBar" }) do
            b[m] = function(self, part, o)
                assert(type(part) == "table", m .. " needs a part")
                self[m:sub(4)] = part
                part.handed = true
                self.barOptions = m == "SetDurationBar" and o or self.barOptions
            end
        end
        b.anims = {}
        b.AddAuraShownAnimation = function(self, g) assert(not self.anims[g], "added already") self.anims[g] = true end
        b.RemoveAuraShownAnimation = function(self, g) self.anims[g] = nil end
        b.ClearIcon = function(self) self.Icon = nil end
        b.SetApplicationBar = function(self, bar, o) assert(bar.kind == "StatusBar" and o.maxApplications and o.minApplications <= o.maxApplications) self.stackBar, self.stackFrom = bar, o.minApplications end
        b.typed = {}
        b.AddDispelTypeTexture = function(self, tex, o)
            assert(type(tex) == "table" and o.style == 3)
            for _, t in ipairs(self.typed) do assert(t ~= tex, "added already") end
            self.typed[#self.typed + 1] = tex
        end
        b.ClearDispelTypeTextures = function(self) self.typed = {} end
        b.SetCancelAuraButtons = function(self, s) assert(s == nil or #s > 0, "at least one click token") self.cancel = s end
        if options.initializeFrame then options.initializeFrame(b) end
        for _, m in ipairs({ "SetSize", "SetPoint", "SetAllPoints", "ClearAllPoints", "SetAlpha", "Show", "Hide", "EnableMouse", "CreateTexture" }) do
            local orig = b[m]
            b[m] = function(...)
                assert(not InCombatLockdown(), "aura button: access denied while auras are secret (" .. m .. ")")
                return orig(...)
            end
        end
        return b
    end
    f.SetEditModePreviewEnabled = function() end
    f.SetUnit = function(self, unit) self.unit = unit self:UpdateAllAuras() end
    f.AddAuraSlot = function(self, key, filter, options)
        assert(not self.parts[key], "aura slot exists")
        self.parts[key] = { filter = filter, ids = check(filter, options), button = button(options) }
        self:UpdateAllAuras()
        return self.parts[key].button
    end
    f.AddAuraGroup = function(self, key, filter, options)
        assert(not self.parts[key], "aura group exists")
        options.many = (options.maxFrameCount or 0) ~= 1
        assert(options.sortMethod == nil or options.sortMethod >= 0 and options.sortMethod <= 8)
        self.parts[key] = { filter = filter, ids = check(filter, options), button = button(options), layout = options.layout, many = options.many, want = options.candidateFilters,
            max = options.maxFrameCount, sort = options.sortMethod, back = options.sortDirection }
        self:UpdateAllAuras()
    end
    f.SetAuraGroupSortMethod = function(self, key, by, back) self.parts[key].sort, self.parts[key].back = by, back end
    f.SetAuraGroupMaxFrameCount = function(self, key, n) self.parts[key].max = n self:UpdateAllAuras() end
    f.SetFlowLayoutAxis = function(self, v) assert(v == 0 or v == 1) self.axis = v end
    f.SetFlowLayoutAnchorPoint = function(self, v) assert(type(v) == "string") self.corner = v end
    f.SetFlowLayoutGrowthDirection = function(self, h, v) assert((h == 1 or h == -1) and (v == 1 or v == -1)) self.grow = { h, v } end
    f.SetFlowLayoutMaximumLineSize = function(self, v) assert(v == nil or type(v) == "number") self.lineSize = v end
    for _, what in ipairs({ "Slot", "Group" }) do
        f["SetAura" .. what .. "FilterString"] = function(self, key, filter) self.parts[key].filter = filter self:UpdateAllAuras() end
        f["SetAura" .. what .. "CandidateFilters"] = function(self, key, c)
            self.parts[key].ids, self.parts[key].want = check(self.parts[key].filter, { candidateFilters = c, many = self.parts[key].many }), c
            self:UpdateAllAuras()
        end
    end
    f.SetAuraSlotEnabled = function(self, key, on)
        assert(type(on) == "boolean", "enabled must be a boolean")
        self.parts[key].off = not on
        self:UpdateAllAuras()
    end
    -- a weapon's enchantment: STUB.enchants = { [0] = true (main hand), [1] = true (off hand) }
    f.AddItemEnchantment = function(self, slot, options)
        assert(slot == 0 or slot == 1, "an enchantment slot")
        self.hand = { slot = slot, button = button(options) }
        self:UpdateAllAuras()
        return self.hand.button
    end
    f.SetItemEnchantmentLayout = function(self, layout) self.hand.layout = layout self:UpdateAllAuras() end
    f.SetAuraGroupLayout = function(self, key, layout) self.parts[key].layout = layout self:UpdateAllAuras() end
    -- by spell only a helpful aura of a friend or a harmful one of an enemy (CanApplyIdentityCandidateFilters)
    f.UpdateAllAuras = function(self)
        self.looks = (self.looks or 0) + 1
        if self.hand then
            self.hand.found = STUB.enchants ~= nil and STUB.enchants[self.hand.slot] == true
            self._w = self.hand.found and (self.hand.layout and self.hand.layout.elementWidth or self.hand.button:GetWidth()) or 1
        end
        for _, p in pairs(self.parts) do if p.many then
            -- a list: every aura that fits, at most max; by number only what the client lets one ask for
            local list, harmful = {}, p.filter:find("HARMFUL", 1, true) ~= nil
            local byNumber = harmful == (STUB.auras[self.unit] ~= nil and STUB.auras[self.unit].enemy == true)
            for _, a in ipairs(STUB.auras[self.unit] or {}) do
                local w = p.want or {}
                local fits = (a.harmful == true) == harmful and (a.mine or not p.filter:find("PLAYER", 1, true)) and (not w.maxDuration or (a.length or math.huge) <= w.maxDuration)
                    and (not w.isBossAura or a.boss == true) and (not p.ids or byNumber and p.ids[a.id] == true) and not (w.excludeSpellIDs and byNumber and w.excludeSpellIDs[a.id])
                if fits and #list < (p.max or math.huge) then list[#list + 1] = a end
            end
            p.list = list
        else
            local harmful, own, found = p.filter:find("HARMFUL", 1, true) ~= nil, p.filter:find("PLAYER", 1, true) ~= nil, nil
            for _, a in ipairs(STUB.auras[self.unit] or {}) do
                if p.ids[a.id] and (a.harmful == true) == harmful and (a.mine or not own) and harmful == (STUB.auras[self.unit].enemy == true) then
                    found = found or a
                end
            end
            if p.off then found = nil end
            p.found, p.button.shown = found, found ~= nil
            if p.layout then self._w = found and p.layout.elementWidth or 1 end
        end end
    end
end
TEMPLATES.SecureActionButtonTemplate = function(f, kind)
    if kind ~= "Button" and kind ~= "CheckButton" then error("SecureActionButtonTemplate needs a button", 3) end
    f.attrs, f.secure = {}, true
    f.SetAttribute = function(self, k, v) self.attrs[k] = v end
    f.GetAttribute = function(self, k) return self.attrs[k] end
    f.IsProtected = function() return true, true end
    -- anchoring it to a frame makes that frame protected too
    local sp, sap = f.SetPoint, f.SetAllPoints
    f.SetPoint = function(self, point, rel, ...)
        if type(rel) == "table" then protectFrame(rel) end
        return sp(self, point, rel, ...)
    end
    f.SetAllPoints = function(self, rel)
        if type(rel) == "table" then protectFrame(rel) end
        return sap(self, rel)
    end
    f.scripts.OnClick = function(self, button)
        local t = self.attrs.type1 or self.attrs.type
        STUB.secureUses[#STUB.secureUses + 1] = { type = t, item = self.attrs.item1 or self.attrs.item, button = button or "LeftButton" }
    end
    f.Click = function(self, button)
        if not self.enabled then return end
        if self.scripts.PreClick then self.scripts.PreClick(self, button or "LeftButton", false) end
        if self.scripts.OnClick then self.scripts.OnClick(self, button or "LeftButton", false) end
        if self.scripts.PostClick then self.scripts.PostClick(self, button or "LeftButton", false) end
    end
    protectFrame(f)
    local p = f.parent
    while type(p) == "table" and p ~= UIParent do
        protectFrame(p)
        p = p.parent
    end
end

local ANIMATIONS = { Alpha = { "SetFromAlpha", "SetToAlpha" }, Scale = { "SetScaleFrom", "SetScaleTo" }, Translation = { "SetOffset" }, Rotation = { "SetDegrees" },
    FlipBook = { "SetFlipBookRows", "SetFlipBookColumns", "SetFlipBookFrames" } }
local frameMethods = { "SetPoint", "SetSize", "SetWidth", "SetHeight", "SetFrameStrata", "SetClampedToScreen", "SetMovable", "EnableMouse",
    "RegisterForDrag", "SetAllPoints", "SetScrollChild", "SetVerticalScroll", "SetMultiLine", "SetMaxLetters", "SetAutoFocus", "SetFontObject",
    "SetCursorPosition", "HighlightText", "SetFocus", "ClearFocus", "EnableMouseWheel", "SetFrameLevel", "SetToplevel", "StartMoving",
    "StopMovingOrSizing", "SetBackdrop", "SetBackdropColor", "SetNormalTexture", "SetHighlightTexture", "SetPushedTexture", "SetScale", "SetID",
    "SetEnabled", "Disable", "Enable", "SetTextColor", "ClearAllPoints", "SetResizable", "SetHitRectInsets", "RegisterForClicks",
    "Raise", "Lower", "SetUserPlaced", "SetJustifyH", "SetJustifyV", "SetTextInsets", "SetNumeric", "SetHighlightFontObject", "SetNormalFontObject",
    "SetHyperlink" }
function _G.CreateFrame(kind, name, parent, template)
    local f = { kind = kind, _kind = kind, name = name, shown = false, scripts = {}, events = {}, text = "", parent = parent }
    adopt(parent, f)
    for _, m in ipairs(frameMethods) do f[m] = NOOP end
    f.SetScript = function(self, k, fn) self.scripts[k] = fn end
    f.GetScript = function(self, k) return self.scripts[k] end
    f.HookScript = function(self, k, fn)
        local o = self.scripts[k]
        self.scripts[k] = function(...) if o then o(...) end fn(...) end
    end
    f.RegisterEvent = function(self, e) self.events[e] = true; STUB.frames[self] = true end
    f.UnregisterEvent = function(self, e) self.events[e] = nil end
    f.IsEventRegistered = function(self, e) return self.events[e] == true end
    -- a frame starts hidden here (tests ask IsShown), but the client shows a new frame until it is hidden:
    -- vis keeps what the addon did (nil: never shown or hidden), for the layout tools
    f.Show = function(self) self.shown = true; self.vis = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
    f.Hide = function(self) self.shown = false; self.vis = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
    f.IsShown = function(self) return self.shown end
    f.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
    f.IsVisible = f.IsShown
    -- a slider: its range, step and value; a new value runs OnValueChanged (userInput false), as the client
    if kind == "Slider" then
        f.min, f.max, f.value = 0, 1, 0
        f.SetMinMaxValues = function(self, a, b) self.min, self.max = a, b end
        f.GetMinMaxValues = function(self) return self.min, self.max end
        f.SetValueStep = function(self, st) self.step = st end
        f.SetObeyStepOnDrag = function(self, on) self.obey = on end
        f.SetOrientation = function(self, o) self.orientation = o end
        f.SetThumbTexture = function(self, t) self.thumb = t end
        f.GetThumbTexture = function(self) return self.thumb end
        f.GetValue = function(self) return self.value end
        f.SetValue = function(self, v)
            v = math.max(self.min, math.min(self.max, v))
            if v == self.value then return end
            self.value = v
            if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v, false) end
        end
    end
    -- a status bar that runs with a duration object (F-393)
    if kind == "StatusBar" then
        f.SetOrientation = function(self, o) assert(o == "VERTICAL" or o == "HORIZONTAL") self.orientation = o end
        f.SetReverseFill = function(self, on) self.reverseFill = on end
        f.SetStatusBarTexture = function(self, t)
            assert(not self.handed, "the client may refuse this once it has the bar")
            self.fill = self.fill or self:CreateTexture()
            self.fill:SetTexture(t)
        end
        f.GetStatusBarTexture = function(self) return self.fill end
        f.min, f.max, f.value = 0, 1, 0
        f.SetMinMaxValues = function(self, lo, hi) self.min, self.max = lo, hi end
        f.SetValue = function(self, v) self.value = v end
        f.SetStatusBarColor = function(self, r, g, b) self.barColor = { r, g, b } end
        f.SetTimerDuration = function(self, d, _, direction) self.duration, self.direction = assert(d, "a duration object"), direction end
    end
    f.RegisterUnitEvent = f.RegisterUnitEvent or function(self, event, unit)
        assert(type(unit) == "string", "RegisterUnitEvent needs a unit")
        self:RegisterEvent(event)
    end
    if kind ~= "GameTooltip" and not f.CreateAnimationGroup then
        f.CreateAnimationGroup = function()
            local g = { SetLooping = function(self, how) self.looping = how end, Play = function(self) self.playing = true end, Stop = function(self) self.playing = false end }
            g.parts = {}
            g.CreateAnimation = function(self, kind)
                local a = { kind = kind, SetOrder = function() end, SetTarget = function(me, t) assert(type(t) == "table") me.target = t end, SetDuration = function(me, s) assert(s >= 0) me.length = s end }
                for _, m in ipairs(ANIMATIONS[kind] or error("no animation " .. tostring(kind))) do a[m] = function(_, v) assert(type(v) == "number", m) end end
                self.parts[#self.parts + 1] = a
                return a
            end
            return g
        end
    end
    f.SetClipsChildren = f.SetClipsChildren or function(self, on) self.clips = on end
    -- an edit box keeps at most its max letters (characters, not bytes), as the client does
    f.SetMaxLetters = function(self, n) self.maxLetters = n; if n and n > 0 then self:SetText(self.text) end end
    f.GetMaxLetters = function(self) return self.maxLetters or 0 end
    f.SetText = function(self, t)
        local max = self.maxLetters
        if max and max > 0 and type(t) == "string" then
            local n, cut = 0, nil
            for pos, ch in t:gmatch("()([%z\1-\127\194-\244][\128-\191]*)") do
                n = n + 1
                if n > max then cut = pos - 1 break end
            end
            if cut then t = t:sub(1, cut) end
        end
        self.text = t
    end
    f.GetText = function(self) return self.text end
    -- Insert puts the text at the cursor; the stub has no cursor and appends it (within the max letters)
    f.Insert = function(self, t) self:SetText((self.text or "") .. (t or "")) end
    f.CreateFontString = function(self, _, layer, template) return region(self, "FontString", layer, template) end
    f.CreateTexture = function(self, _, layer) return region(self, "Texture", layer) end
    f.CreateMaskTexture = function(self, _, layer) return region(self, "MaskTexture", layer) end
    -- a line between two points (STUB.noLines: a client without lines); its ends and thickness are kept
    if not STUB.noLines then
        f.CreateLine = function(self, _, layer)
            local l = region(self, "Line", layer)
            l.SetStartPoint = function(me, point, rel, x, y) me.from = { point, rel, x or 0, y or 0 } end
            l.SetEndPoint = function(me, point, rel, x, y) me.to = { point, rel, x or 0, y or 0 } end
            l.SetThickness = function(me, t) me.thickness = t end
            return l
        end
    end
    f.SetFontObject = function(self, obj) self.font = fontName(obj) end
    f.SetNormalFontObject = function(self, obj) self.font = fontName(obj) end
    f.SetJustifyH = function(self, j) self.justifyH = j end
    f.SetScrollChild = function(self, child) self.scrollChild = child; if child then child.scrollParent = self end end
    -- a frame's alpha (its children fade with it), kept for the tests
    f.SetAlpha = function(self, a) self.alpha = a end
    f.GetAlpha = function(self) return self.alpha or 1 end
    f.GetParent = function() return parent end
    f.GetName = function() return name end
    f.SetPoint = setPoint
    f.SetAllPoints = setAllPoints
    f.ClearAllPoints = function(self) self.points = {} end
    -- level, top-level flag and raises are recorded for the stacking tests
    f.SetFrameLevel = function(self, l) self._level = l end
    f.GetFrameLevel = function(self) return self._level or (parent and parent.GetFrameLevel and parent:GetFrameLevel() + 1) or 1 end
    f.SetToplevel = function(self, on) self.toplevel = on and true or false end
    f.Raise = function(self) self.raised = (self.raised or 0) + 1 end
    f.GetFrameStrata = function(self) return self.strata or (parent and parent.GetFrameStrata and parent:GetFrameStrata()) or "MEDIUM" end
    -- the points in the client's order (TOPLEFT first); a frame without one reads as CENTER 0 0,
    -- a moved one (_point) as where the test moved it
    f.GetNumPoints = getNumPoints
    f.GetPoint = function(self, i)
        -- a test that simulates a drag sets _point, _x, _y (StartMoving leaves one point)
        if self._point then return self._point, nil, self._point, self._x or 0, self._y or 0 end
        return getPoint(self, i)
    end
    -- a template's own size (tplW, tplH) counts until the addon sets one
    f.GetWidth = function(self) return self._w or self.tplW or 400 end
    f.GetHeight = function(self) return self._h or self.tplH or 300 end
    f.GetScale = function(self) return self._scale or 1 end
    f.SetScale = function(self, s) self._scale = s end
    -- the screen place (a test sets _left, _top; nil like an unplaced frame in the client)
    f.GetEffectiveScale = function(self)
        local p = self.parent
        return (self._scale or 1) * (p and p.GetEffectiveScale and p:GetEffectiveScale() or 1)
    end
    f.GetLeft = function(self) return self._left end
    f.GetTop = function(self) return self._top end
    f.GetRight = function(self) return self._right end
    f.GetBottom = function(self) return self._bottom end
    f.SetSize = function(self, w, h) self._w, self._h = w, h end
    f.SetWidth = function(self, w) self._w = w end
    f.SetHeight = function(self, h) self._h = h end
    f.GetChecked = function(self) return self.checked end
    f.SetFrameStrata = function(self, s) self.strata = s end
    f.EnableMouse = function(self, on) self.mouseEnabled = on and true or false end
    f.SetClampRectInsets = function(self, l, r, t, b) self.clampInsets = { l, r, t, b } end
    -- one edit box holds the keyboard focus; gaining and losing it runs the scripts, as in the client
    f.SetFocus = function(self)
        local old = STUB.focus
        if old == self then return end
        STUB.focus = self
        if old and old.scripts.OnEditFocusLost then old.scripts.OnEditFocusLost(old) end
        if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    f.ClearFocus = function(self)
        if STUB.focus ~= self then return end
        STUB.focus = nil
        if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    f.HasFocus = function(self) return STUB.focus == self end
    f.IsMouseOver = function() return false end
    f.SetOwner = NOOP
    f.AddLine = NOOP
    f.AddDoubleLine = NOOP
    f.NumLines = function() return 0 end
    -- the item a tooltip shows: STUB.showTooltip sets shownLink, a test may set shownName too
    f.GetItem = function(self) return self.shownName, self.shownLink end
    -- a disabled button ignores clicks, as in the client
    -- a change of the state runs OnEnable or OnDisable, as in the client
    f.enabled = true
    f.SetEnabled = function(self, on)
        on = on and true or false
        if self.enabled == on then return end
        self.enabled = on
        local s = self.scripts[on and "OnEnable" or "OnDisable"]
        if s then s(self) end
    end
    f.Enable = function(self) self:SetEnabled(true) end
    f.Disable = function(self) self:SetEnabled(false) end
    f.IsEnabled = function(self) return self.enabled end
    f.Click = function(self) if self.enabled and self.scripts.OnClick then self.scripts.OnClick(self) end end
    f.SetTextInsets = function(self, l, r, t, b) self.insets = { l, r, t, b } end
    f.SetVerticalScroll = function(self, v) self.vscroll = v end
    f.GetVerticalScroll = function(self) return self.vscroll or 0 end
    f.GetVerticalScrollRange = function(self) return self.vrange or 0 end
    -- a check button turns itself over before OnClick runs, as in the client
    if kind == "CheckButton" then
        f.SetChecked = function(self, on) self.checked = on and true or false end
        f.checked = false
        f.Click = function(self)
            if not self.enabled then return end
            self.checked = not self.checked
            if self.scripts.OnClick then self.scripts.OnClick(self, "LeftButton") end
        end
    end
    -- the character model of the goals window (STUB.noDressUp: the client has none of its methods)
    if kind == "DressUpModel" and not STUB.noDressUp then
        f.SetUnit = function(self, unit) self.unit = unit; self.tried = {}; self.hands = {}; self.undressed = false end
        f.Undress = function(self) self.undressed = true; self.tried = {}; self.hands = {} end
        f.TryOn = function(self, link, hand)
            self.tried = self.tried or {}; self.tried[#self.tried + 1] = link
            self.hands = self.hands or {}; self.hands[#self.hands + 1] = hand or ""
        end
        f.SetRotation = function(self, r) self.rotation = r end
        f.GetRotation = function(self) return self.rotation or 0 end
        f.SetPortraitZoom = function(self, z) self.zoom = z end
        f.SetPosition = function(self, x, y, z) self.position = { x, y, z } end
        f.RefreshUnit = function(self) end
    end
    if name then _G[name] = f end
    if template ~= nil then
        f.inherits, f.template = {}, template
        for t in tostring(template):gmatch("[^,]+") do
            t = t:match("^%s*(.-)%s*$")
            local build = not STUB.missingTemplates[t] and TEMPLATES[t]
            if not build then
                if name then _G[name] = nil end
                error(("CreateFrame: unknown template '%s'"):format(t), 2)
            end
            f.inherits[t] = true
            STUB.tplDepth = (STUB.tplDepth or 0) + 1
            local ok, err = pcall(build, f, kind, name)
            STUB.tplDepth = STUB.tplDepth - 1
            if not ok then error(err, 0) end
        end
    end
    return f
end
function STUB.fire(event, ...)
    -- the frames registered when the event comes: one that registers while it is handed out (a file's
    -- body run on ADDON_LOADED, D-128) does not get it, and the list does not change under the loop
    local list = {}
    for f in pairs(STUB.frames) do list[#list + 1] = f end
    for _, f in ipairs(list) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, t) STUB.messages[#STUB.messages + 1] = t end }
_G.UIParent = CreateFrame("Frame", "UIParent")
_G.GetCursorPosition = function() return STUB.cursorX or 0, STUB.cursorY or 0 end
-- the mouse buttons held (STUB.mouseDown = { LeftButton = true })
_G.IsMouseButtonDown = function(b) return STUB.mouseDown ~= nil and STUB.mouseDown[b or "LeftButton"] == true end
UIParent:SetSize(1920, 1080)   -- a 1080p screen at scale 1 (the main window clamps its height to it)
_G.GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
_G.ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip")
_G.UISpecialFrames = {}
-- The client's four group loot roll frames, each with its item icon and the rollID it shows.
_G.NUM_GROUP_LOOT_FRAMES = 4
for i = 1, 4 do
    local f = CreateFrame("Frame", "GroupLootFrame" .. i, UIParent)
    f.IconFrame = CreateFrame("Button", nil, f)
end
-- Quest rewards as Forever's QuestInfo (Mainline) shows them: QuestInfo_Display(template) fills
-- QuestInfoFrame.rewardsFrame.RewardButtons (each with type "choice"/"reward", objectType, its index
-- as ID and an Icon); QuestInfoFrame.questLog is set from the template. The links come from
-- GetQuestItemLink(type, index) (quest giver, STUB.questItems) and GetQuestLogItemLink(type, index)
-- (quest log, STUB.questLogItems). STUB.questButton(i, type, index, objectType) sets up button i.
STUB.questItems, STUB.questLogItems = { choice = {}, reward = {} }, { choice = {}, reward = {} }
_G.GetQuestItemLink = function(t, i) return STUB.questItems[t] and STUB.questItems[t][i] end
_G.GetQuestLogItemLink = function(t, i) return STUB.questLogItems[t] and STUB.questLogItems[t][i] end
_G.QuestInfoRewardsFrame = CreateFrame("Frame", "QuestInfoRewardsFrame", UIParent)
QuestInfoRewardsFrame.RewardButtons = {}
_G.QuestInfoFrame = CreateFrame("Frame", "QuestInfoFrame", UIParent)
QuestInfoFrame.rewardsFrame = QuestInfoRewardsFrame
_G.QUEST_TEMPLATE_DETAIL, _G.QUEST_TEMPLATE_LOG = { questLog = nil }, { questLog = true }
_G.QuestInfo_Display = function(template) QuestInfoFrame.questLog = template and template.questLog end
function STUB.questButton(i, kind, index, objectType)
    local buttons = QuestInfoFrame.rewardsFrame.RewardButtons
    local b = buttons[i]
    if not b then
        b = CreateFrame("Button", nil, QuestInfoFrame.rewardsFrame)
        b.Icon = b:CreateTexture()
        b.GetID = function(self) return self._id end
        buttons[i] = b
    end
    b.type, b.objectType, b._id = kind, objectType or "item", index
    b:Show()
    return b
end
_G.StaticPopupDialogs = {}
-- The last dialog shown; STUB.acceptPopup() presses its first button.
_G.StaticPopup_Show = function(which, a1, a2, data)
    STUB.popup = { which = which, a1 = a1, a2 = a2, data = data }
    return STUB.popup
end
function STUB.acceptPopup()
    local p = STUB.popup
    STUB.popup = nil
    local d = p and StaticPopupDialogs[p.which]
    if d and d.OnAccept then d.OnAccept(p, p.data) end
end
_G.SlashCmdList = {}
-- the client's font objects by name (the ones a template or a SetFontObject call names)
for _, n in ipairs({ "ChatFontNormal", "GameFontNormal", "GameFontHighlight", "GameFontHighlightSmall", "GameFontNormalSmall",
                     "GameFontDisable", "GameFontDisableSmall", "GameFontNormalLarge", "NumberFontNormalSmall",
                     "NumberFontNormal" }) do
    _G[n] = { fontName = n }
end
_G.RAID_CLASS_COLORS = {
    WARRIOR = { r = 0.78, g = 0.61, b = 0.43, colorStr = "ffc79c6e" },
    SHAMAN = { r = 0, g = 0.44, b = 0.87, colorStr = "ff0070de" },
    PRIEST = { r = 1, g = 1, b = 1, colorStr = "ffffffff" },
}
_G.LOOT_ITEM = "%s receives loot: %s."
_G.LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
_G.LOOT_ITEM_SELF = "You receive loot: %s."
_G.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
_G.LOOT_ITEM_PUSHED = "%s receives item: %s."
_G.LOOT_ITEM_PUSHED_MULTIPLE = "%s receives item: %sx%d."
_G.LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
_G.LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
_G.RANDOM_ROLL_RESULT = "%s rolls %d (%d-%d)"
Enum.TooltipDataType = { Item = 0, Unit = 2 }
Enum.LootMethod = { Freeforall = 0, Masterlooter = 2 }
Enum.BankType = { Character = 0 }

-- The tooltip data processor: every registered post call is kept in STUB.tdp ({ kind, fn }); the
-- shown item comes from TooltipUtil.GetDisplayedItem (here the tooltip's GetItem).
-- STUB.showTooltip(tip, link) builds an item tooltip: it runs the item post calls, as the client
-- does after every SetHyperlink, SetBagItem, SetLootItem and the like.
STUB.tdp = {}
_G.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) STUB.tdp[#STUB.tdp + 1] = { kind = kind, fn = fn } end }
_G.TooltipUtil = { GetDisplayedItem = function(tip) return tip:GetItem() end }
function STUB.showTooltip(tip, link)
    if link ~= nil then tip.shownLink = link end
    for _, e in ipairs(STUB.tdp) do
        if e.kind == Enum.TooltipDataType.Item then e.fn(tip, { hyperlink = tip.shownLink }) end
    end
end

-- The loot window: a scroll box with two element frames that show other slots as it scrolls (no
-- LootButton frames, no LootFrame_Update). Each element has its icon button (Item) and the quality
-- text at its own top right. LootFrame.ScrollBox:ShowFrom(first) runs the initialised-frame
-- callbacks, as the client does after its initializer.
ScrollBoxListMixin = { Event = { OnInitializedFrame = "OnInitializedFrame" } }
do
    local box = { frames = {}, callbacks = {} }
    function box:ForEachFrame(fn) for _, f in ipairs(self.frames) do fn(f, f.data) end end
    function box:RegisterCallback(event, fn, owner)
        for _, c in ipairs(self.callbacks) do
            if c.event == event and c.owner == owner then c.fn = fn return owner end
        end
        self.callbacks[#self.callbacks + 1] = { event = event, fn = fn, owner = owner }
        return owner
    end
    function box:ShowFrom(first)
        for i, f in ipairs(self.frames) do
            f.slotIndex = first + i - 1
            f.data = { slotIndex = f.slotIndex }
            for _, c in ipairs(self.callbacks) do
                if c.event == ScrollBoxListMixin.Event.OnInitializedFrame then c.fn(c.owner, f, f.data) end
            end
        end
    end
    ScrollUtil = {
        AddInitializedFrameCallback = function(scrollBox, callback, owner, iterateExisting)
            if iterateExisting then scrollBox:ForEachFrame(callback) end
            scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, function(o, frame, data) callback(o, frame, data) end, owner)
        end,
        -- a plain scroll frame with a minimal scroll bar: the pair is kept (STUB.scrollPairs), the
        -- wheel steps the bar and the bar scrolls the frame, as ScrollUtil.lua does
        InitScrollFrameWithScrollBar = function(sf, bar)
            STUB.scrollPairs[#STUB.scrollPairs + 1] = { sf, bar }
            sf:SetScript("OnMouseWheel", function(_, delta) bar:ScrollStepInDirection(-delta) end)
            sf:SetScript("OnScrollRangeChanged", function() end)
            sf:SetScript("OnVerticalScroll", function() end)
            bar:RegisterCallback(BaseScrollBoxEvents.OnScroll, function(o, pct) sf:SetVerticalScroll(pct * sf:GetVerticalScrollRange()) end, sf)
        end,
    }
    STUB.scrollPairs = {}
    for i = 1, 2 do
        local f = CreateFrame("Frame", nil, nil)
        f.Item = CreateFrame("Button", nil, f)
        f.QualityText = f:CreateFontString()
        f.QualityText:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -2)
        f.GetSlotIndex = function(self) return self.slotIndex end
        f.slotIndex = i
        box.frames[i] = f
    end
    LootFrame = { ScrollBox = box }
end

-- The player's own character for the best-item targets: class, level, faction (STUB.class,
-- STUB.level, STUB.faction), what is worn (STUB.worn[inventory slot] = link), the bags and the
-- bank (STUB.bags[bag] = { link or item id, ... }), the counts the client knows without a bank
-- visit (STUB.bank[id] = count in the bank), the purchased tabs of the character bank
-- (STUB.bankTabs = { bag ids }, through C_Bank), the talent points per tree (STUB.talents =
-- { 0, 31, 30 }), the skill lines (STUB.skills = { { name, rank, header, id } }, through
-- C_SkillInfo) and where the player is (STUB.place = { map = uiMapID }, with
-- STUB.maps[uiMapID] = { name, parentMapID, mapType }). PlaySound counts in STUB.sounds.
-- STUB.level stays nil until a test sets it (a client that answers no level, as older tests expect)
STUB.class, STUB.level, STUB.faction = "WARRIOR", nil, "Alliance"
STUB.worn, STUB.bags, STUB.bank, STUB.talents, STUB.skills, STUB.place, STUB.maps, STUB.sounds = {}, {}, {}, nil, nil, {}, {}, {}
STUB.bankTabs = {}
local CLASS_LOCAL = { WARRIOR = "Krieger", PALADIN = "Paladin", HUNTER = "Jäger", ROGUE = "Schurke", PRIEST = "Priester",
    SHAMAN = "Schamane", MAGE = "Magier", WARLOCK = "Hexenmeister", DRUID = "Druide" }
_G.UnitClass = function() return CLASS_LOCAL[STUB.class] or STUB.class, STUB.class end
_G.UnitLevel = function() return STUB.level end
-- the own XP (STUB.xp = { current, needed }; nil: a client that answers none)
_G.UnitXP = function() return STUB.xp and STUB.xp[1] end
_G.UnitXPMax = function() return STUB.xp and STUB.xp[2] end
_G.UnitFactionGroup = function() return STUB.faction end
_G.GetInventoryItemLink = function(_, slot) return STUB.worn[slot] end
_G.NUM_BAG_SLOTS = 4
_G.C_Bank = {
    FetchPurchasedBankTabIDs = function(kind)
        if kind ~= Enum.BankType.Character then return {} end
        local out = {}
        for i, id in ipairs(STUB.bankTabs) do out[i] = id end
        return out
    end,
}
local function bagEntry(bag, slot)
    local b = STUB.bags[bag]
    local v = b and b[slot]
    if type(v) == "number" then return v, STUB.items[v] and STUB.items[v].link or ("item:" .. v) end
    if type(v) == "string" then return itemId(v), v end
    return nil
end
_G.C_Container = {
    GetContainerNumSlots = function(bag) return STUB.bags[bag] and #STUB.bags[bag] or 0 end,
    GetContainerItemID = function(bag, slot) return (bagEntry(bag, slot)) end,
    GetContainerItemLink = function(bag, slot) return select(2, bagEntry(bag, slot)) end,
    -- free slots and the bag family (0 = any item): one free slot per bag unless STUB.freeSlots[bag] says
    -- otherwise (the roll window's bags-full note, F-247)
    GetContainerNumFreeSlots = function(bag) return (STUB.freeSlots and STUB.freeSlots[bag]) or 1, 0 end,
}
-- The trade helper's client (Handover.lua). Per bag slot STUB.bagInfo[bag][slot] = { guid, trade =
-- the text of the tooltip line TradeTimeRemaining (type 36) or nil, bound = true/false/nil, count =
-- the stack size (1) }; the cursor holds STUB.cursor = { bag, slot } after PickupContainerItem
-- ({ bag, slot, count } after SplitContainerItem); ClickTradeButton(i) puts it into
-- STUB.tradeSlots[i] (the bag slot is then locked). UnitName("NPC") is the trade partner
-- (STUB.npc). STUB.gameMessages[type] is GetGameMessageInfo's name of a message type.
STUB.bagInfo, STUB.tradeSlots, STUB.gameMessages, STUB.cursor = {}, {}, {}, nil
local function slotInfo(bag, slot)
    local b = STUB.bagInfo[bag]
    return b and b[slot]
end
local function lockedSlot(bag, slot)
    for _, t in pairs(STUB.tradeSlots) do
        if t.bag == bag and t.slot == slot then return true end
    end
    return STUB.cursor ~= nil and STUB.cursor.bag == bag and STUB.cursor.slot == slot
end
C_Container.GetContainerItemInfo = function(bag, slot)
    local id, link = bagEntry(bag, slot)
    if not id then return nil end
    local i = slotInfo(bag, slot)
    return { itemID = id, hyperlink = link, stackCount = i and i.count or 1, isLocked = lockedSlot(bag, slot), iconFileID = 134 }
end
C_Container.SplitContainerItem = function(bag, slot, n)
    if STUB.cursor then return end
    if bagEntry(bag, slot) then STUB.cursor = { bag = bag, slot = slot, count = n } end
end
C_Container.PickupContainerItem = function(bag, slot)
    if STUB.cursor then
        STUB.cursor = nil
        return
    end
    if bagEntry(bag, slot) then STUB.cursor = { bag = bag, slot = slot } end
end
_G.CursorHasItem = function() return STUB.cursor ~= nil end
_G.ClearCursor = function() STUB.cursor = nil end
STUB.clicks = {}
_G.ClickTradeButton = function(i)
    STUB.clicks[#STUB.clicks + 1] = i
    if not STUB.cursor or STUB.tradeSlots[i] then return end
    local c = STUB.cursor
    STUB.tradeSlots[i] = { bag = c.bag, slot = c.slot, link = select(2, bagEntry(c.bag, c.slot)), count = c.count }
    STUB.cursor = nil
end
_G.GetTradePlayerItemLink = function(i) local t = STUB.tradeSlots[i]; return t and t.link end
_G.GetGameMessageInfo = function(kind) return STUB.gameMessages[kind] end
_G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
C_Item.DoesItemExist = function(loc) return bagEntry(loc.bag, loc.slot) ~= nil end
C_Item.GetItemGUID = function(loc)
    local i = slotInfo(loc.bag, loc.slot)
    return i and i.guid
end
C_Item.IsBound = function(loc)
    local i = slotInfo(loc.bag, loc.slot)
    if i and i.bound ~= nil then return i.bound end
    return true
end
_G.C_TooltipInfo = _G.C_TooltipInfo or {}
C_TooltipInfo.GetBagItem = function(bag, slot)
    local id = bagEntry(bag, slot)
    if not id then return nil end
    local lines = { { type = 0, leftText = STUB.items[id] and STUB.items[id].name or ("Item " .. id) } }
    local i = slotInfo(bag, slot)
    if i and i.trade then lines[#lines + 1] = { type = 36, leftText = i.trade } end
    return { lines = lines }
end
Enum.TooltipDataLineType = { TradeTimeRemaining = 36 }
_G.BIND_TRADE_TIME_REMAINING = "Ihr könnt diesen Gegenstand innerhalb von %s (inklusive Zeit offline) mit anderen Spielern handeln, die ebenfalls berechtigt waren, diesen Gegenstand zu plündern."
_G.ERR_TRADE_COMPLETE = "Handel abgeschlossen."
_G.ERR_TRADE_CANCELLED = "Handel abgebrochen."
-- counts over bags 0-4 and worn items; with includeBank also the bank bags and STUB.bank
C_Item.GetItemCount = function(item, includeBank)
    local id = itemId(item)
    local n = 0
    for bag, list in pairs(STUB.bags) do
        if (bag >= 0 and bag <= 4) or includeBank then
            for slot = 1, #list do if bagEntry(bag, slot) == id then n = n + 1 end end
        end
    end
    for _, link in pairs(STUB.worn) do if itemId(link) == id then n = n + 1 end end
    if includeBank then n = n + (STUB.bank[id] or 0) end
    return n
end
_G.C_SpecializationInfo = {
    GetSpecializationInfo = function(i)
        local pts = STUB.talents and STUB.talents[i]
        if not pts then return 0 end
        return 100 + i, "Baum " .. i, "", 0, "DAMAGER", 1, pts, "", 0, true
    end,
}
-- one table per skill line, with the fields of SkillLineAttributes (SkillInfoDocumentation.lua)
_G.C_SkillInfo = {
    GetNumSkillLines = function() return STUB.skills and #STUB.skills or 0 end,
    GetSkillLineInfo = function(i)
        local s = STUB.skills and STUB.skills[i]
        if not s then return nil end
        return { name = s.name, skillID = s.id or 0, isHeader = s.header and true or false, isCollapsed = s.folded and true or false,
                 rank = s.rank or 0, tempPoints = 0, modifier = 0, maxRank = s.max or 300 }
    end,
}
C_Map.GetBestMapForUnit = function() return STUB.place.map end
C_Map.GetMapInfo = function(id)
    local m = STUB.maps[id]
    if not m then return nil end
    return { mapID = id, name = m.name, parentMapID = m.parent or 0, mapType = m.mapType or 3 }
end
-- Quests the character has turned in: STUB.questsDone[questID] = true (C_QuestLog).
-- Quests in the log: STUB.questsActive[questID] = true (C_QuestLog.IsOnQuest).
STUB.questsDone, STUB.questsActive = {}, {}
_G.C_QuestLog = { IsQuestFlaggedCompleted = function(id) return STUB.questsDone[id] == true end,
    IsOnQuest = function(id) return STUB.questsActive[id] == true end }
_G.SOUNDKIT = { RAID_WARNING = 8959 }
_G.PlaySound = function(kit) STUB.sounds[#STUB.sounds + 1] = kit; return true end
_G.IsInInstance = function()
    local t = STUB.instance and STUB.instance.type or "none"
    return t ~= "none", t
end

local QCOLOR = { [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee", [5] = "ffff8000" }
function STUB.link(id, name, q)
    return ("|c%s|Hitem:%d::::::::70:::::|h[%s]|h|r"):format(QCOLOR[q or 4] or "ffffffff", id, name)
end
-- Registers an item the fake client "knows" and returns its link.
function STUB.item(id, name, q)
    STUB.items[id] = { name = name, quality = q or 4, link = STUB.link(id, name, q) }
    return STUB.items[id].link
end

-- The map. Where the player stands on STUB.place.map: STUB.map.pos = { x, y } (0-1; nil = unknown,
-- as in an instance). Where a map lies in the world: STUB.maps[id].world = { continent, x0, y0, w, h }
-- (world x = x0 + x * w, world y = y0 + y * h, in yards). Zone rectangles on a continent:
-- STUB.map.rects["<zone>><continent>"] = { left, right, top, bottom }.
STUB.map = { pos = nil, rects = {} }
_G.CreateVector2D = function(x, y) return { x = x, y = y, GetXY = function(self) return self.x, self.y end } end
C_Map.GetPlayerMapPosition = function(mapID, unit)
    local p = STUB.map.pos
    if unit ~= "player" or not p or mapID ~= STUB.place.map then return nil end
    return CreateVector2D(p.x, p.y)
end
C_Map.GetWorldPosFromMapPos = function(mapID, pos)
    local m = STUB.maps[mapID]
    local w = m and m.world
    if not w then return nil end
    return w[1], CreateVector2D(w[2] + pos.x * w[4], w[3] + pos.y * w[5])
end
C_Map.GetMapRectOnMap = function(mapID, top)
    local r = STUB.map.rects[tostring(mapID) .. ">" .. tostring(top)]
    if not r then return nil end
    return r[1], r[2], r[3], r[4]
end
-- The client's user waypoint (Forever): STUB.waypoint.point = { uiMapID, position } or nil;
-- STUB.waypoint.blocked[uiMapID] = true for a map that takes none; superTracked is the guide arrow.
-- Setting or clearing it fires USER_WAYPOINT_UPDATED, as the client does; sets and clears count the
-- calls. A test's preload takes these away for a client without them.
STUB.waypoint = { point = nil, blocked = {}, superTracked = false, sets = 0, clears = 0 }
C_Map.CanSetUserWaypointOnMap = function(id) return not STUB.waypoint.blocked[id] end
C_Map.SetUserWaypoint = function(point)
    if STUB.waypoint.blocked[point.uiMapID] then return false end
    STUB.waypoint.point = { uiMapID = point.uiMapID, position = CreateVector2D(point.position.x, point.position.y) }
    STUB.waypoint.sets = STUB.waypoint.sets + 1
    STUB.fire("USER_WAYPOINT_UPDATED")
    return true
end
C_Map.ClearUserWaypoint = function()
    STUB.waypoint.point, STUB.waypoint.superTracked = nil, false
    STUB.waypoint.clears = STUB.waypoint.clears + 1
    STUB.fire("USER_WAYPOINT_UPDATED")
end
C_Map.GetUserWaypoint = function() return STUB.waypoint.point end
C_Map.HasUserWaypoint = function() return STUB.waypoint.point ~= nil end
C_Map.GetUserWaypointPositionForMap = function(id)
    local p = STUB.waypoint.point
    if p and p.uiMapID == id then return CreateVector2D(p.position.x, p.position.y) end
    return nil
end
C_Map.GetUserWaypointHyperlink = function()
    local p = STUB.waypoint.point
    if not p then return nil end
    return ("|cffffff00|Hworldmap:%d:%d:%d|h[Kartenmarkierung]|h|r"):format(p.uiMapID,
        math.floor(p.position.x * 10000 + 0.5), math.floor(p.position.y * 10000 + 0.5))
end
_G.UiMapPoint = { CreateFromCoordinates = function(id, x, y, z) return { uiMapID = id, position = CreateVector2D(x, y), z = z } end }
_G.C_SuperTrack = {
    SetSuperTrackedUserWaypoint = function(on) STUB.waypoint.superTracked = on and true or false end,
    IsSuperTrackingUserWaypoint = function() return STUB.waypoint.superTracked end,
    -- what Forever's own navigation frame calls when the place goes to or comes from the screen's edge
    ClearAllSuperTracked = function()
        STUB.waypoint.superTracked = false
        STUB.fire("SUPER_TRACKING_CHANGED")
    end,
}
-- The client's navigation (Forever): STUB.nav.frame the frame it keeps over the followed place (nil: none),
-- valid (the place has a screen position), clamped (held at the screen's edge), distance in yards.
STUB.nav = { frame = nil, valid = true, clamped = false, distance = nil }
_G.C_Navigation = {
    GetFrame = function() return STUB.nav.frame end,
    HasValidScreenPosition = function() return STUB.nav.valid end,
    WasClampedToScreen = function() return STUB.nav.clamped end,
    GetDistance = function() return STUB.nav.distance end,
}
-- The player's facing in radians (STUB.facing; nil = unknown).
_G.GetPlayerFacing = function() return STUB.facing end
-- The world map: shown or not and the map it shows (mapID); OpenWorldMap opens it on a map. Its
-- canvas (ScrollContainer.Child, 1000 x 700, scale 1: a test sets another scale for a zoom) is where
-- Amisia's own layer of pins hangs. Showing or hiding the map runs OnShow/OnHide of every shown frame
-- below it, and STUB.tick ends with one frame: OnUpdate of every shown frame below the shown map.
--
-- Amisia never writes into the map, its scroll container or canvas, never adds a data provider and
-- never takes a pin of the canvas: the three are guarded tables whose writes from an addon
-- file raise ("@<file>" chunks; the stub's own code and the tests write freely, hooksecurefunc
-- writes from here as in the client), and AddDataProvider, RemoveDataProvider, AcquirePin,
-- RemoveAllPinsByTemplate and RefreshAllDataProviders raise when an addon file calls them.
-- STUB.mapWrites lists the writes refused.
function STUB.isAddonCode(level)
    local info = debug.getinfo(level + 1, "S")
    local src = info and info.source or ""
    return src:sub(1, 1) == "@" and not src:find("tests", 1, true)
end
STUB.mapWrites = {}
local function guarded(real, what)
    return setmetatable({}, {
        __index = real,
        __newindex = function(_, k, v)
            if STUB.isAddonCode(2) then
                STUB.mapWrites[#STUB.mapWrites + 1] = what .. "." .. tostring(k)
                error(("Amisia writes into %s.%s"):format(what, tostring(k)), 2)
            end
            real[k] = v
        end,
        real = real,
    })
end
local function notFromAddon(name, fn)
    return function(...)
        if STUB.isAddonCode(2) then error("Amisia calls WorldMapFrame:" .. name, 2) end
        return fn(...)
    end
end

local mapReal = CreateFrame("Frame", "WorldMapFrame", UIParent)
local scrollReal = CreateFrame("ScrollFrame", nil, mapReal)
local canvasReal = CreateFrame("Frame", nil, scrollReal)
scrollReal.shown, canvasReal.shown = true, true
canvasReal._w, canvasReal._h = 1000, 700
canvasReal._level = 3
STUB.mapCanvas = guarded(canvasReal, "WorldMapFrame.ScrollContainer.Child")
scrollReal.Child = STUB.mapCanvas
mapReal.ScrollContainer = guarded(scrollReal, "WorldMapFrame.ScrollContainer")
mapReal.EnumeratePinsByTemplate = function(self, template)
    local pool = self.pinPools[template]
    return ipairs(pool and pool.active or {})
end
mapReal.GetMapID = function(self) return self.mapID end
-- the canvas's zoom, 0 to 1 (a test sets STUB.mapZoom)
mapReal.GetCanvasZoomPercent = function() return STUB.mapZoom or 0 end
_G.WorldMapFrame = guarded(mapReal, "WorldMapFrame")
-- The client's Lua functions that open the map raise when an addon file calls them (their run is
-- tainted, D-64); C_Map.OpenWorldMap fires WORLD_MAP_OPEN, whose handler in the map's own code opens
-- it (STUB.mapOpens counts; STUB.noOpenWorldMap = true: a client without the function).
_G.OpenWorldMap = notFromAddon("OpenWorldMap", function(id)
    WorldMapFrame:Show()
    if id then WorldMapFrame:SetMapID(id) end
end)
_G.ToggleWorldMap = notFromAddon("ToggleWorldMap", function() WorldMapFrame:SetShown(not WorldMapFrame:IsShown()) end)
STUB.mapOpens = 0
local function cOpenWorldMap(id)
    STUB.mapOpens = STUB.mapOpens + 1
    OpenWorldMap(id)
end
setmetatable(C_Map, { __index = function(_, k)
    if k == "OpenWorldMap" and not STUB.noOpenWorldMap then return cOpenWorldMap end
end })

-- Mixins and the map canvas as both clients' FrameXML has them (Blizzard_MapCanvas): the client's own
-- data providers sit in WorldMapFrame.dataProviders, its pins in pinPools[template].active (a test
-- puts the client's pins there).
_G.Mixin = function(object, ...)
    for i = 1, select("#", ...) do
        for k, v in pairs((select(i, ...))) do object[k] = v end
    end
    return object
end
_G.CreateFromMixins = function(...) return Mixin({}, ...) end
_G.MapCanvasDataProviderMixin = {
    OnAdded = function(self, map) self.owningMap = map end,
    OnRemoved = function(self) self.owningMap = nil end,
    RemoveAllData = NOOP, RefreshAllData = NOOP, OnShow = NOOP, OnHide = NOOP, OnCanvasScaleChanged = NOOP,
    OnMapChanged = function(self) self:RefreshAllData() end,
    GetMap = function(self) return self.owningMap end,
}
_G.MapCanvasPinMixin = {
    OnLoad = NOOP, OnAcquired = NOOP, OnReleased = NOOP, OnClick = NOOP, OnMouseEnter = NOOP, OnMouseLeave = NOOP,
    SetPosition = function(self, x, y) self.normalizedX, self.normalizedY = x, y end,
    GetMap = function(self) return self.owningMap end,
}
-- what the mixins held when the stub was made: a test compares (nothing may write into them)
STUB.mixinCopy = {}
for _, name in ipairs({ "MapCanvasDataProviderMixin", "MapCanvasPinMixin" }) do
    local copy = {}
    for k, v in pairs(_G[name]) do copy[k] = v end
    STUB.mixinCopy[name] = copy
end
mapReal.dataProviders, mapReal.pinPools = {}, {}
mapReal.AddDataProvider = notFromAddon("AddDataProvider", function(self, p)
    self.dataProviders[p] = true
    p:OnAdded(self)
end)
mapReal.RemoveDataProvider = notFromAddon("RemoveDataProvider", function(self, p)
    p:RemoveAllData()
    self.dataProviders[p] = nil
    p:OnRemoved(self)
end)
mapReal.AcquirePin = notFromAddon("AcquirePin", function() error("the stub's canvas makes no pins") end)
mapReal.RemoveAllPinsByTemplate = notFromAddon("RemoveAllPinsByTemplate", function(self, template)
    local pool = self.pinPools[template]
    if pool then pool.active = {} end
end)
mapReal.RefreshAllDataProviders = notFromAddon("RefreshAllDataProviders", function(self)
    for p in pairs(self.dataProviders) do p:RefreshAllData() end
end)
mapReal.SetMapID = notFromAddon("SetMapID", function(self, id)
    if self.mapID == id then return end
    self.mapID = id
    for p in pairs(self.dataProviders) do p:OnMapChanged() end
end)
mapReal.scripts.OnShow = function(self)
    for p in pairs(self.dataProviders) do p:RefreshAllData(true) end
    for p in pairs(self.dataProviders) do p:OnShow() end
end
mapReal.scripts.OnHide = function(self)
    for p in pairs(self.dataProviders) do p:OnHide() end
end

-- the scripts of the shown frames below a frame (frames only, not their textures)
local function below(f, script, ...)
    for _, k in ipairs(f.kids or {}) do
        if type(k) == "table" and k.scripts and k.shown then
            if k.scripts[script] then k.scripts[script](k, ...) end
            below(k, script, ...)
        end
    end
end
local mapShow, mapHide = mapReal.Show, mapReal.Hide
mapReal.Show = function(self)
    local was = mapReal.shown
    mapShow(self)
    if not was then below(mapReal, "OnShow") end
end
mapReal.Hide = function(self)
    local was = mapReal.shown
    mapHide(self)
    if was then below(mapReal, "OnHide") end
end
mapReal.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
-- one frame of the map: OnUpdate of every shown frame below it while it shows
function STUB.mapFrame(elapsed)
    if mapReal.shown then below(mapReal, "OnUpdate", elapsed or 0) end
end
STUB.onFrame = STUB.mapFrame

-- The client's super tracking and its navigation marker for the position in instances (F-290): a test calls
-- STUB.navigation(opts) to put them in place (no other test sees any of it) and gets STUB.track back:
--   STUB.cam         the simulated camera (tests/pos_sim.lua); nil: no navigation frame
--   STUB.frame(dt, f)  one frame of the client: the clock moves on, the marker shows what was followed and where
--                    the camera stood opts.delay frames ago (1), then f's OnUpdate runs while f is shown
--   STUB.track       pin = { type, id }, quest, content = { type, id }, vignette (the waypoint stays in
--                    STUB.waypoint.superTracked); order (the kinds followed, the one with priority last);
--                    calls (every C_SuperTrack call that changes something: { fn, a, b, combat, t }), reads
--                    (the others, counted), hot (calls of any kind in combat), sets (pins set); refuse[id]: the
--                    client takes no such flight master; outrank = true: a pin never has priority
--   STUB.secretNav   the marker's place is secret
--   STUB.arrow       the client's opacity of its arrow by Enum.NavigationState (SuperTrackedFrame)
--   STUB.questWatched[id]  a quest of the log that is watched (STUB.questsActive: in the log)
-- opts: nodes = { [id] = { xw, yw, zw } }, screen = function(cam, node) -> x, y (sim.Screen), delay
function STUB.navigation(opts)
    local PIN, TAXI = 6, 2
    local T = { order = {}, calls = {}, reads = 0, hot = 0, sets = 0, refuse = {} }
    STUB.track, STUB.questWatched = T, {}
    Enum.SuperTrackingMapPinType = { AreaPOI = 0, QuestOffer = 1, TaxiNode = TAXI, DigSite = 3 }
    Enum.SuperTrackingType = { Quest = 0, UserWaypoint = 1, Corpse = 2, Scenario = 3, Content = 4, PartyMember = 5,
        MapPin = PIN, Vignette = 7 }
    Enum.NavigationState = { Invalid = 0, Occluded = 1, InRange = 2, Disabled = 3 }
    local function rank(kind, on)
        for i = #T.order, 1, -1 do if T.order[i] == kind then table.remove(T.order, i) end end
        if on then table.insert(T.order, (kind == PIN and T.outrank) and 1 or #T.order + 1, kind) end
        STUB.fire("SUPER_TRACKING_CHANGED")
    end
    local S = _G.C_SuperTrack
    local function hot() if STUB.combat then T.hot = T.hot + 1 end end
    local function act(name, fn)
        S[name] = function(a, b)
            hot()
            T.calls[#T.calls + 1] = { fn = name, a = a, b = b, combat = STUB.combat and true or false, t = STUB.clock }
            fn(a, b)
        end
    end
    local function read(name, fn) S[name] = function() hot() T.reads = T.reads + 1 return fn() end end
    act("SetSuperTrackedMapPin", function(kind, id)
        T.sets = T.sets + 1
        if T.refuse[id] then return end
        T.pin = { kind, id }
        rank(PIN, true)
    end)
    act("ClearSuperTrackedMapPin", function() T.pin = nil rank(PIN, false) end)
    act("SetSuperTrackedQuestID", function(id) T.quest = id ~= 0 and id or nil rank(0, T.quest ~= nil) end)
    act("SetSuperTrackedUserWaypoint", function(on) STUB.waypoint.superTracked = on and true or false rank(1, on) end)
    act("SetSuperTrackedContent", function(kind, id) T.content = { kind, id } rank(4, true) end)
    act("SetSuperTrackedVignette", function(guid) T.vignette = guid rank(7, guid ~= nil) end)
    act("ClearAllSuperTracked", function()
        T.pin, T.quest, T.content, T.vignette, T.order = nil, nil, nil, nil, {}
        STUB.waypoint.superTracked = false
        STUB.fire("SUPER_TRACKING_CHANGED")
    end)
    read("GetSuperTrackedMapPin", function() if T.pin then return T.pin[1], T.pin[2] end end)
    read("GetSuperTrackedQuestID", function() return T.quest or 0 end)
    read("IsSuperTrackingUserWaypoint", function() return STUB.waypoint.superTracked end)
    read("GetSuperTrackedContent", function() if T.content then return T.content[1], T.content[2] end end)
    read("GetSuperTrackedVignette", function() return T.vignette end)
    read("GetHighestPrioritySuperTrackingType", function() return T.order[#T.order] end)
    C_QuestLog.GetLogIndexForQuestID = function(id) return STUB.questsActive[id] and 1 or nil end
    C_QuestLog.GetQuestWatchType = function(id) return STUB.questWatched[id] and 1 or nil end

    -- the world's frame is 768 units high whatever the screen; the marker has a scale of its own
    local SCALE, queue, shown = 0.8, {}, nil
    local function unit() return 768 / STUB.cam.h end
    local world = CreateFrame("Frame", "WorldFrame")
    world.GetWidth = function() return STUB.cam and STUB.cam.w * unit() or 1365 end
    world.GetHeight = function() return 768 end
    world.GetCenter = function() return world.GetWidth() / 2, 384 end
    world.GetEffectiveScale = function() return 1 end
    local nav = CreateFrame("Frame")
    nav.GetSize = function() local s = STUB.cam.mark * unit() / SCALE return s, s end
    nav.GetEffectiveScale = function() return SCALE end
    STUB.secret[0.987654321] = true
    nav.GetCenter = function()
        if STUB.secretNav then return 0.987654321, 0.987654321 end
        if shown then return shown.x, shown.y end
    end
    C_Navigation.GetFrame = function() if STUB.nav.frame then return STUB.nav.frame end return STUB.cam and shown and nav or nil end
    C_Navigation.HasValidScreenPosition = function() return STUB.nav.valid end
    function STUB.frame(dt, f)
        STUB.tick(dt)
        if #queue >= (opts.delay or 1) then shown = table.remove(queue, 1) or nil end
        if f and f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end
        -- what this frame draws, seen by a later one
        local node = T.pin and T.pin[1] == TAXI and T.order[#T.order] == PIN and opts.nodes[T.pin[2]]
        local place = false
        if node and STUB.cam then
            local x, y = opts.screen(STUB.cam, node)
            place = { x = x * unit() / SCALE, y = y * unit() / SCALE, id = T.pin[2] }
        end
        queue[#queue + 1] = place
    end
    _G.GetCameraZoom = function() return STUB.cam and STUB.cam.zoom or 0 end
    _G.GetCVar = function(name) if name == "cameraFov" then return tostring(STUB.cam and STUB.cam.fov or 90) end end
    _G.IsPlayerMoving = function() return STUB.moving and true or false end
    _G.GetUnitSpeed = function() return STUB.moving and (STUB.speed or 7) or 0 end
    _G.UnitIsDeadOrGhost = function() return STUB.dead and true or false end
    STUB.arrow = { [0] = 0, [1] = 0.6, [2] = 1, [3] = 0 }
    local arrow = CreateFrame("Frame", "SuperTrackedFrame", UIParent)
    arrow.SetTargetAlphaForState = function(_, state, alpha) STUB.arrow[state] = alpha end
    return T
end

-- A game calendar (C_Calendar) for the raid lineup and sign-up (Raid/Calendar.lua): STUB.calendar(opts)
-- installs it and returns its state. opts.events: guild events { title, days (from now), hour (or at,
-- an epoch),
-- eventType, calendarType (default GUILD_EVENT), inviteStatus, id }; opts.invites[id]: the invite
-- list of an event { { name, classFilename, level, inviteStatus, notes } }. The state: calls (every
-- call's name), opens, closes, open (an event is open), writes (a write function was called: it
-- raises). OpenCalendar loads the list after 0.5 s (CALENDAR_UPDATE_GUILD_EVENTS); OpenEvent fires
-- CALENDAR_OPEN_EVENT at once, like the client 70338 (no CALENDAR_UPDATE_INVITE_LIST).
function STUB.calendar(opts)
    opts = opts or {}
    local cal = { calls = {}, opens = 0, closes = 0, writes = 0, loaded = opts.loaded ~= false, events = {}, invites = opts.invites or {} }
    local function log(n) cal.calls[#cal.calls + 1] = n end
    function cal.set(events)
        cal.events = {}
        for i, e in ipairs(events or {}) do
            local t = os.date("*t", e.at or (STUB.now + (e.days or 1) * 86400))
            local id = e.id or (1000 + i)
            if e.noId then id = nil end   -- an event the client gives no id
            cal.events[i] = { eventID = id, year = t.year, month = t.month, monthDay = t.day, weekday = t.wday,
                hour = e.at and t.hour or e.hour or 20, minute = e.at and t.min or e.minute or 0, eventType = e.eventType or 0, title = e.title or "Molten Core",
                calendarType = e.calendarType or "GUILD_EVENT", inviteStatus = e.inviteStatus or 7, texture = 0, clubID = 77,
                inviteType = e.inviteType, modStatus = e.modStatus }
        end
    end
    cal.set(opts.events or { { title = "Molten Core", days = 1 } })
    local C = {}
    C.OpenCalendar = function()
        log("OpenCalendar")
        C_Timer.After(0.5, function()
            cal.loaded = true
            STUB.fire("CALENDAR_UPDATE_GUILD_EVENTS")
        end)
    end
    C.GetNumGuildEvents = function() log("GetNumGuildEvents") return cal.loaded and #cal.events or 0 end
    C.GetGuildEventInfo = function(i) log("GetGuildEventInfo") return cal.loaded and cal.events[i] or nil end
    C.GetGuildEventSelectionInfo = function(i)
        log("GetGuildEventSelectionInfo")
        local e = cal.events[i]
        return e and { offsetMonths = 0, monthDay = e.monthDay, eventIndex = i } or nil
    end
    C.OpenEvent = function(offset, day, index)
        log("OpenEvent")
        if opts.refuse then return false end
        cal.opens = cal.opens + 1
        cal.open = cal.events[index]
        -- opts.onOpen(cal, index): what happens while the client opens it (the player opens the
        -- calendar window, another event comes open)
        if opts.onOpen then opts.onOpen(cal, index) end
        if not opts.silent then STUB.fire("CALENDAR_OPEN_EVENT", "GUILD_EVENT") end
        return true
    end
    C.IsEventOpen = function() return cal.open ~= nil end
    C.GetEventInfo = function()
        local e = cal.open
        if not e then return nil end
        return { title = e.title, calendarType = e.calendarType, eventType = e.eventType, inviteType = e.inviteType or 1,
                 inviteStatus = e.inviteStatus, modStatus = e.modStatus,
                 time = { year = e.year, month = e.month, monthDay = e.monthDay, hour = e.hour, minute = e.minute } }
    end
    local function list() return cal.open and cal.invites[cal.open.eventID] or {} end
    C.GetNumInvites = function() log("GetNumInvites") return #list() end
    C.EventGetInvite = function(i) log("EventGetInvite") return list()[i] end
    C.EventGetInviteResponseTime = function() return nil end
    C.CloseEvent = function() log("CloseEvent") cal.open = nil cal.closes = cal.closes + 1 end
    for _, name in ipairs({ "ContextMenuSelectEvent", "ContextMenuEventSignUp", "ContextMenuInviteTentative", "ContextMenuInviteAvailable",
                            "ContextMenuInviteDecline", "EventSignUp", "EventAvailable", "EventTentative", "EventDecline", "RemoveEvent",
                            "AddEvent", "UpdateEvent", "EventInvite", "EventSetInviteStatus", "EventRemoveInvite" }) do
        C[name] = function() cal.writes = cal.writes + 1 error("calendar write called: " .. name) end
    end
    -- opts.writable: the write functions act like the client's on a guild event with sign-up (the
    -- own status of the event: e.inviteStatus; e.inviteType 1, e.modStatus): the menu's sign-up and
    -- EventSignUp only while not signed up (7/0), EventTentative only while not signed up unless
    -- opts.switch, RemoveEvent back to 7 (not for the creator), EventDecline only with opts.decline,
    -- ContextMenuInviteTentative only with opts.menuTentative. Each change fires
    -- CALENDAR_UPDATE_EVENT_LIST after 0.2 s and changes the own row of the invite list.
    -- opts.block[name]: ADDON_ACTION_BLOCKED for Amisia instead; opts.fail[name]: CALENDAR_UPDATE_ERROR;
    -- opts.ignore[name]: no change. cal.log: every write { name, when = STUB.now, inClick = STUB.inClick }.
    if opts.writable then
        cal.log = {}
        local NS7 = { [7] = true, [0] = true }
        local function setOwn(e, status)
            e.inviteStatus = status
            local list = cal.invites[e.eventID] or {}
            cal.invites[e.eventID] = list
            local row
            for _, v in ipairs(list) do if v.name == STUB.player then row = v end end
            if status == 7 and row then
                for i, v in ipairs(list) do if v == row then table.remove(list, i) break end end
            elseif status ~= 7 then
                if not row then
                    row = { name = STUB.player, classFilename = STUB.class, level = 60 }
                    list[#list + 1] = row
                end
                row.inviteStatus = status
            end
            C_Timer.After(0.2, function() STUB.fire("CALENDAR_UPDATE_EVENT_LIST") end)
        end
        local function act(name, e, fn)
            cal.log[#cal.log + 1] = { name = name, when = STUB.now, inClick = STUB.inClick, event = e and e.eventID }
            cal.writes = cal.writes + 1
            if (opts.block or {})[name] then
                STUB.fire("ADDON_ACTION_BLOCKED", "Amisia", "C_Calendar." .. name .. "()")
                return
            end
            if (opts.fail or {})[name] then
                STUB.fire("CALENDAR_UPDATE_ERROR", "CALENDAR_ERROR_EVENT_INVALID")
                return
            end
            if (opts.ignore or {})[name] or not e then return end
            fn(e)
        end
        C.GetDayEvent = function(offset, day, index)
            local e = cal.events[index]
            if not e then return nil end
            return { eventID = e.eventID, title = e.title, calendarType = e.calendarType, eventType = e.eventType,
                     inviteStatus = e.inviteStatus, inviteType = e.inviteType or 1, modStatus = e.modStatus or "" }
        end
        C.ContextMenuSelectEvent = function(offset, day, index)
            cal.log[#cal.log + 1] = { name = "ContextMenuSelectEvent", when = STUB.now, inClick = STUB.inClick }
            cal.selected = cal.events[index]
        end
        C.ContextMenuEventSignUp = function()
            act("ContextMenuEventSignUp", cal.selected, function(e) if NS7[e.inviteStatus] then setOwn(e, 6) end end)
        end
        C.ContextMenuInviteTentative = function()
            act("ContextMenuInviteTentative", cal.selected, function(e) if opts.menuTentative then setOwn(e, 8) end end)
        end
        C.EventSignUp = function()
            act("EventSignUp", cal.open, function(e) if NS7[e.inviteStatus] then setOwn(e, 6) end end)
        end
        C.EventTentative = function()
            act("EventTentative", cal.open, function(e) if NS7[e.inviteStatus] or opts.switch then setOwn(e, 8) end end)
        end
        C.EventDecline = function()
            act("EventDecline", cal.open, function(e) if opts.decline then setOwn(e, 2) end end)
        end
        C.RemoveEvent = function()
            act("RemoveEvent", cal.open, function(e) if e.modStatus ~= "CREATOR" then setOwn(e, 7) end end)
        end
    end
    -- opts.month: the month view (F-217): a list of day events { title, at (epoch) or days, hour,
    -- minute, calendarType, eventType, inviteStatus, modStatus, invitedBy, id, inviteType, sequenceType }.
    -- GetMonthInfo/GetNumDayEvents/GetDayEvent count from the set month (cal.setY, cal.setM; this month
    -- at first); SetAbsMonth sets it and fires CALENDAR_UPDATE_EVENT_LIST after 0.5 s (opts.monthSilent:
    -- not). cal.monthSets: every SetAbsMonth { m, y }.
    if opts.month then
        local d0 = os.date("*t", STUB.now)
        cal.setY, cal.setM, cal.monthSets, cal.month = d0.year, d0.month, {}, {}
        function cal.setMonthEvents(list)
            cal.month = {}
            for i, e in ipairs(list or {}) do
                local at = e.at or os.time({ year = d0.year, month = d0.month, day = d0.day + (e.days or 1), hour = e.hour or 20, min = e.minute or 0 })
                local t = os.date("*t", at)
                cal.month[i] = { eventID = e.id or (5000 + i), title = e.title or "Termin", isCustomTitle = true,
                    startTime = { year = t.year, month = t.month, monthDay = t.day, hour = t.hour, minute = t.min, weekday = t.wday },
                    calendarType = e.calendarType or "GUILD_EVENT", sequenceType = e.sequenceType or "", eventType = e.eventType or 4,
                    inviteStatus = e.inviteStatus or 7, modStatus = e.modStatus or "", invitedBy = e.invitedBy or "",
                    inviteType = e.inviteType or 1, iconTexture = 0,
                    description = e.description, textureIndex = e.textureIndex, canEdit = e.canEdit, canRemove = e.canRemove }
            end
        end
        cal.setMonthEvents(opts.month)
        local function ym(off)
            local i = cal.setY * 12 + cal.setM - 1 + (off or 0)
            return math.floor(i / 12), i % 12 + 1
        end
        local function onDay(off, day)
            local y, m = ym(off)
            local out = {}
            for _, e in ipairs(cal.month) do
                local s = e.startTime
                if s.year == y and s.month == m and s.monthDay == day then out[#out + 1] = e end
            end
            return out
        end
        cal.onDay = onDay
        C.GetMonthInfo = function(off)
            local y, m = ym(off)
            local days = tonumber(os.date("%d", os.time({ year = y, month = m + 1, day = 0, hour = 12 })))
            return { year = y, month = m, numDays = days, firstWeekday = os.date("*t", os.time({ year = y, month = m, day = 1, hour = 12 })).wday }
        end
        C.SetAbsMonth = function(m, y)
            log("SetAbsMonth")
            cal.setY, cal.setM = y, m
            cal.monthSets[#cal.monthSets + 1] = { m = m, y = y }
            if not opts.monthSilent then C_Timer.After(0.5, function() STUB.fire("CALENDAR_UPDATE_EVENT_LIST") end) end
        end
        C.GetNumDayEvents = function(off, day) return #onDay(off, day) end
        C.GetDayEvent = function(off, day, i) return onDay(off, day)[i] end
    end
    -- opts.create: the entry of a new event (F-217). opts.textures[type] = { { title }, ... } of
    -- EventGetTextures; opts.maxDays: GetMaxCreateDate that many days ahead; opts.createFail: AddEvent
    -- answers CALENDAR_UPDATE_ERROR; opts.createSilent: no answer; opts.hw: AddEvent outside a click
    -- (STUB.inClick) is ADDON_ACTION_BLOCKED for Amisia. cal.draft the event being made, cal.made every
    -- AddEvent { draft fields, inClick }; a made event joins the month (opts.month) after its answer.
    if opts.create then
        cal.made = {}
        local function new(kind)
            return function()
                log("Create" .. kind)
                cal.draft = { calendarType = kind, inClick = STUB.inClick }
            end
        end
        C.CreateGuildSignUpEvent = new("GUILD_EVENT")
        C.CreateGuildAnnouncementEvent = new("GUILD_ANNOUNCEMENT")
        local function set(name, fn)
            C[name] = function(...)
                log(name)
                if not cal.draft then error("no event being made: " .. name) end
                fn(cal.draft, ...)
            end
        end
        set("EventSetDate", function(d, m, day, y) d.month, d.monthDay, d.year = m, day, y end)
        set("EventSetTitle", function(d, t) d.title = t end)
        set("EventSetDescription", function(d, t) d.description = t end)
        set("EventSetTime", function(d, h, mi) d.hour, d.minute = h, mi end)
        set("EventSetType", function(d, t) d.eventType = t end)
        set("EventSetTextureID", function(d, i) d.textureIndex = i end)
        C.CreatePlayerEvent = new("PLAYER")
        -- opts.texturesOpen: the list only while an event is being made (the client's own picker asks
        -- after CreatePlayerEvent; seen on Forever 2026-11-29: "Das Spiel nennt keine Instanzen.")
        C.EventGetTextures = function(t)
            if opts.texturesOpen and not cal.draft then return {} end
            return (opts.textures or {})[t] or {}
        end
        C.CanAddEvent = function() return cal.draft ~= nil and cal.draft.title ~= nil and cal.draft.title ~= "" end
        C.IsActionPending = function() return cal.pending == true end
        C.GetMaxCreateDate = function()
            local t = os.date("*t", STUB.now + (opts.maxDays or 365) * 86400)
            return { year = t.year, month = t.month, monthDay = t.day, hour = 0, minute = 0 }
        end
        C.CloseEvent = function() log("CloseEvent") cal.open = nil cal.draft = nil cal.closes = cal.closes + 1 end
        C.AddEvent = function()
            log("AddEvent")
            local d = cal.draft
            local rec = {}
            for k, v in pairs(d or {}) do rec[k] = v end
            rec.inClick = STUB.inClick
            cal.made[#cal.made + 1] = rec
            if opts.hw and not STUB.inClick then
                STUB.fire("ADDON_ACTION_BLOCKED", "Amisia", "C_Calendar.AddEvent()")
                return
            end
            if opts.createFail then
                C_Timer.After(0.3, function() STUB.fire("CALENDAR_UPDATE_ERROR", "CALENDAR_ERROR_EVENT_INVALID") end)
                return
            end
            if opts.createSilent then return end
            cal.pending = true
            C_Timer.After(0.3, function()
                cal.pending = false
                if cal.month and d then
                    cal.month[#cal.month + 1] = { eventID = 9000 + #cal.made, title = d.title, isCustomTitle = true,
                        startTime = { year = d.year, month = d.month, monthDay = d.monthDay, hour = d.hour, minute = d.minute },
                        calendarType = d.calendarType, sequenceType = "", eventType = d.eventType or 4, inviteStatus = 6,
                        modStatus = "CREATOR", invitedBy = STUB.player, inviteType = 1, iconTexture = 0 }
                end
                STUB.fire("CALENDAR_NEW_EVENT", false)
                STUB.fire("CALENDAR_UPDATE_EVENT_LIST")
            end)
        end
    end
    -- opts.edit (with opts.month): edit and delete of the month's events (F-222). An event may be
    -- changed and deleted by its creator (modStatus "CREATOR") unless its canEdit / canRemove says
    -- otherwise. OpenEvent(offset, day, index) opens the day's event (CALENDAR_OPEN_EVENT at once),
    -- GetEventInfo names its description and textureIndex, GetEventIndex its place. The EventSet*
    -- calls of an open event collect in cal.pendingEdit; UpdateEvent writes them after 0.3 s
    -- (CALENDAR_UPDATE_EVENT, CALENDAR_UPDATE_EVENT_LIST); ContextMenuSelectEvent +
    -- ContextMenuEventRemove take the event out of the month after 0.3 s (CALENDAR_UPDATE_EVENT_LIST).
    -- cal.fail[name]: CALENDAR_UPDATE_ERROR instead; cal.block[name]: ADDON_ACTION_BLOCKED for Amisia;
    -- cal.quiet[name]: no answer; opts.hw: outside a click (STUB.inClick) UpdateEvent is blocked.
    -- cal.updates: every UpdateEvent { id, changes, inClick }; cal.removed: every remove { id, inClick,
    -- selectedInClick }. CloseEvent fires CALENDAR_CLOSE_EVENT.
    if opts.edit and opts.month then
        cal.updates, cal.removed, cal.fail, cal.block, cal.quiet = {}, {}, {}, {}, {}
        local function can(e, key)
            if e[key] ~= nil then return e[key] end
            return e.modStatus == "CREATOR"
        end
        C.ContextMenuEventCanEdit = function(off, day, i)
            local e = cal.onDay(off, day)[i]
            return e ~= nil and can(e, "canEdit")
        end
        C.ContextMenuEventCanRemove = function(off, day, i)
            local e = cal.onDay(off, day)[i]
            return e ~= nil and can(e, "canRemove")
        end
        C.OpenEvent = function(off, day, i)
            log("OpenEvent")
            local e = cal.onDay(off, day)[i]
            if not e or opts.refuse then return false end
            cal.opens = cal.opens + 1
            cal.open, cal.openAt, cal.pendingEdit = e, { offsetMonths = off, monthDay = day, eventIndex = i }, {}
            if opts.onOpen then opts.onOpen(cal, i) end
            if not opts.silent then STUB.fire("CALENDAR_OPEN_EVENT", e.calendarType) end
            return true
        end
        C.IsEventOpen = function() return cal.open ~= nil end
        local baseInfo = C.GetEventInfo
        C.GetEventInfo = function()
            local e = cal.open
            if not e then return nil end
            if not e.startTime then return baseInfo() end
            local s = e.startTime
            return { title = e.title, description = e.description or "", calendarType = e.calendarType, eventType = e.eventType,
                     textureIndex = e.textureIndex, inviteType = e.inviteType or 1, inviteStatus = e.inviteStatus, modStatus = e.modStatus,
                     time = { year = s.year, month = s.month, monthDay = s.monthDay, hour = s.hour, minute = s.minute } }
        end
        C.GetEventIndex = function() return cal.open and cal.openAt or nil end
        C.EventCanEdit = function() return cal.open ~= nil and can(cal.open, "canEdit") end
        local function set(name, fn)
            local base = C[name]
            C[name] = function(...)
                if cal.open and not cal.draft then
                    log(name)
                    fn(cal.pendingEdit, ...)
                    return
                end
                if base then return base(...) end
                error("no event open: " .. name)
            end
        end
        set("EventSetTitle", function(d, t) d.title = t end)
        set("EventSetDescription", function(d, t) d.description = t end)
        set("EventSetTime", function(d, h, mi) d.hour, d.minute = h, mi end)
        set("EventSetType", function(d, t) d.eventType = t end)
        set("EventSetTextureID", function(d, i) d.textureIndex = i end)
        C.EventHaveSettingsChanged = function() return cal.open ~= nil and next(cal.pendingEdit or {}) ~= nil end
        C.IsActionPending = function() return cal.pending == true end
        local function refused(name)
            if cal.block[name] or (name == "UpdateEvent" and opts.hw and not STUB.inClick) then
                STUB.fire("ADDON_ACTION_BLOCKED", "Amisia", "C_Calendar." .. name .. "()")
                return true
            end
            if cal.fail[name] then
                C_Timer.After(0.3, function() STUB.fire("CALENDAR_UPDATE_ERROR", "CALENDAR_ERROR_EVENT_INVALID") end)
                return true
            end
            return cal.quiet[name] == true
        end
        C.UpdateEvent = function()
            log("UpdateEvent")
            local e, changes = cal.open, {}
            for k, v in pairs(cal.pendingEdit or {}) do changes[k] = v end
            cal.updates[#cal.updates + 1] = { id = e and e.eventID, changes = changes, inClick = STUB.inClick }
            if refused("UpdateEvent") or not e then return end
            cal.pending = true
            C_Timer.After(0.3, function()
                cal.pending = false
                for k, v in pairs(changes) do
                    if k == "hour" or k == "minute" then e.startTime[k] = v else e[k] = v end
                end
                cal.pendingEdit = {}
                STUB.fire("CALENDAR_UPDATE_EVENT")
                STUB.fire("CALENDAR_UPDATE_EVENT_LIST")
            end)
        end
        C.ContextMenuSelectEvent = function(off, day, i)
            log("ContextMenuSelectEvent")
            cal.selected, cal.selectedInClick = cal.onDay(off, day)[i], STUB.inClick
        end
        C.ContextMenuEventRemove = function()
            log("ContextMenuEventRemove")
            local e = cal.selected
            cal.removed[#cal.removed + 1] = { id = e and e.eventID, inClick = STUB.inClick, selectedInClick = cal.selectedInClick }
            if refused("ContextMenuEventRemove") or not e then return end
            C_Timer.After(0.3, function()
                for i, x in ipairs(cal.month) do
                    if x == e then table.remove(cal.month, i) break end
                end
                STUB.fire("CALENDAR_UPDATE_EVENT_LIST")
            end)
        end
        C.CloseEvent = function()
            log("CloseEvent")
            local was = cal.open ~= nil or cal.draft ~= nil
            cal.open, cal.draft, cal.pendingEdit = nil, nil, nil
            cal.closes = cal.closes + 1
            if was then STUB.fire("CALENDAR_CLOSE_EVENT") end
        end
    end
    _G.C_Calendar = C
    return cal
end

-- What officers enter over weeks, set in one go for a test ("_" is the space of a name).
-- STUB.alts("Bob Anna_Amboss\nZed Anna_Amboss"): the alt list, a line per alt and its main
function STUB.alts(text)
    NS.ClearAlts()
    for alt, main in text:gmatch("(%S+) (%S+)") do assert(NS.SetAlt((alt:gsub("_", " ")), (main:gsub("_", " ")))) end
    return true
end
-- STUB.points("dkp\nCFG raid=0 mode=bid\nP Vuloo 100"): the system, its settings and the standings as the carry (P <main> <EP> <GP> in EPGP)
local POINT_KEYS = { raid = "raid", boss = "boss", time = "onTime", bench = "bench", min = "minBid", step = "bidStep", price = "price",
    base = "gpBase", minep = "minEp", scale = "gpScale", ref = "gpRef", os = "osPct", seal = "sealed", mode = "dkpMode", pub = "pub" }
function STUB.points(text)
    local sys, list = text:match("^(%w+)"), {}
    for name, a, b in text:gmatch("\nP (%S+) (%-?%d+) ?(%-?%d*)") do
        name = name:gsub("_", " ")
        list[name:lower()] = { name = name, a = tonumber(a), b = tonumber(b) or 0 }
    end
    for k, v in text:gmatch("(%w+)=(%w+)") do
        if k == "seal" or k == "pub" then v = v == "1" else v = tonumber(v) or v end
        NS.Set("points." .. assert(POINT_KEYS[k], k), v)
    end
    AmisiaDB.points = { adj = AmisiaDB.points and AmisiaDB.points.adj or {}, base = { ids = {}, [sys] = { asOf = 1791300000, list = list } } }
    NS.Set("points.system", sys)
    NS.Fire("POINTS")
    return true
end
-- STUB.prio("32235 1788000000 p:Anna:Tank,o Erst Tanks"): loot prio entries, a line per item: id, epoch, order, note
function STUB.prio(text)
    AmisiaDB.prio = AmisiaDB.prio or { edits = {} }
    AmisiaDB.prio.edits = AmisiaDB.prio.edits or {}
    for line in text:gmatch("[^\n]+") do
        local id, at, token, note = line:match("^(%d+) (%d+) (%S+) ?(.*)$")
        AmisiaDB.prio.edits[tonumber(id)] = { at = tonumber(at), by = "Vuloo", prio = assert(NS.ParsePrioToken(token), line), note = note }
    end
    NS.Fire("LOOT_PRIO")
    return true
end
