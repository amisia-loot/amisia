-- The own run of a dungeon or raid (F-146, D-72): which bosses this character killed since entering
-- a fresh instance. The kills come from the client's kill events (ENCOUNTER_END with success,
-- BOSS_KILL: the encounter's id), a boss can be marked by hand; the run ends when the instance is
-- reset (the client's message naming it), when the character enters another instance, and in a
-- dungeon when it comes back after FRESH seconds outside (the client resets an empty instance by
-- then; leaving counts from the logout too), in a raid when its raid ID ran out (the lockout keeps
-- the kills until then). Kept per character in AmisiaDB.bis.chars[name].run = { inst, name, enc =
-- { [encounter id] = true }, npc = { [NPC id] = true }, at, left, reset } (Bis.lua checks it). npc: the
-- bosses the client has no encounter of (Ruuzlu, Darkreaver; D-152), killed once the character sees the
-- corpse (the target or the mouseover dead, its NPC id in the GUID) or a loot window comes from it
-- (GetLootSourceInfo), or by hand; they count in no "n/m". The pages Dungeons and Raids show
-- it (n/m on the cards, ticks on the bosses) and refresh on "RUN". An instance map that hosts several
-- dungeons (the halves of Blackrock Spire, the Scarlet Monastery's four wings; F-174, D-106) is one run
-- with each dungeon's own encounters; run.here names the dungeon of the last kill since the character
-- entered (R.Here: sure from the first kill on, before it by the door the character came in by, run.door, else a guess).
-- A reset the client did not tell (F-254, D-182): inside a 5-player dungeon of one dungeon per map, the first
-- creature seen (target, mouseover, name plate, loot source; Creature- or Vehicle- GUID of this instance map)
-- gives the run its copy (run.zuid, the zoneUID of the GUID); a creature with another zoneUID means a new copy
-- of the dungeon: the run ends as on the reset line and a fresh one begins with that copy. R.CopyInfo for the
-- self-test.
local ADDON, ns = ...
ns.Load(function()

local R = {}
ns.Runs = R

local FRESH = 30 * 60       -- outside longer than this: the next entry is a fresh instance
local RAID_WEEK = 7 * 24 * 3600
local MAX_ENC = 40          -- encounters kept per run at most (and as many NPC kills)
local MAX_ZUID = 2147483647 -- a zoneUID above this is no number of the client
local QUIET = 10            -- seconds after a world move (SHARD_TRANSFER) in which no creature tells a copy

local function now() return time() end

-- The facts of a dungeon or raid key (DungeonData.lua): inst, order, enc (encounter ids in the
-- game's order, lined up with order), maps, keys; nil for an unknown key.
function R.Fact(dkey)
    local F = ns.DUNGEON_FACTS
    for _, e in ipairs(type(F) == "table" and type(F.list) == "table" and F.list or {}) do
        if e.key == dkey then return e end
    end
    return nil
end

-- The instance the character stands in: its map id, kind ("party", "raid") and name; nil outside
-- (Gear/RunTimes.lua's, which loads after this file).
local function instanceNow() return ns.RunTimes.InstanceNow() end

-- When the character's raid ID of instance inst runs out (Raid/RaidIDs.lua), or nil.
local function lockEnd(inst)
    if not ns.RaidIDOf then return nil end   -- the raid module's (F-202)
    local me = ns.UnitFullName and ns.UnitFullName("player")
    if not me then return nil end
    local st, x = ns.RaidIDOf(me, inst)
    return st == "locked" and type(x) == "table" and tonumber(x.r) or nil
end

-- A new run of instance inst (name) in run table r.
local function fresh(r, inst, name)
    if r.inst ~= inst then r.door = nil end
    r.inst, r.name, r.enc, r.npc, r.at, r.left, r.reset, r.here = inst, name, {}, {}, now(), nil, nil, nil
    r.zuid = nil
end

-- The floors of the instances (D-72): Forever's client tables list no dungeon floors, so the
-- character learns them inside: the client's map of the place stood in and the other floors of its
-- map group. AmisiaDB.floors = { [instance map id] = { uiMapID, ... } } (top floor first), checked on
-- load (R.Migrate).
local MAX_FLOORS = 12
function R.Migrate(root)
    local t = type(root.floors) == "table" and root.floors or {}
    local drop = {}
    for inst, list in pairs(t) do
        local ok = type(inst) == "number" and inst > 0 and type(list) == "table" and #list > 0 and #list <= MAX_FLOORS
        for _, id in ipairs(ok and list or {}) do
            if type(id) ~= "number" or id < 1 then ok = false end
        end
        if not ok then drop[#drop + 1] = inst end
    end
    for _, k in ipairs(drop) do t[k] = nil end
    root.floors = t
    return t
end

local function floorsDB()
    if not AmisiaDB then return nil end
    if type(AmisiaDB.floors) ~= "table" then R.Migrate(AmisiaDB) end
    return AmisiaDB.floors
end

-- The learned floors of an instance (map id), or nil.
function R.Floors(inst)
    local t = floorsDB()
    return t and inst and t[inst] or nil
end

local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    return ok and ns.Plain(v) or nil
end

-- Learns the floors of instance inst from where the character stands.
local function learnFloors(inst)
    local M, t = C_Map, floorsDB()
    if not (inst and t and M) then return end
    local here = tonumber(call(M.GetBestMapForUnit, "player"))
    if not here then return end
    local list, seen = {}, {}
    local group = tonumber(call(M.GetMapGroupID, here))
    local members = group and call(M.GetMapGroupMembersInfo, group)
    if type(members) == "table" then
        local sorted = {}
        for _, m in ipairs(members) do
            if type(m) == "table" and tonumber(m.mapID) then sorted[#sorted + 1] = m end
        end
        table.sort(sorted, function(a, b)
            local ha, hb = tonumber(a.relativeHeightIndex) or 0, tonumber(b.relativeHeightIndex) or 0
            if ha ~= hb then return ha > hb end
            return a.mapID < b.mapID
        end)
        for _, m in ipairs(sorted) do
            if not seen[m.mapID] then seen[m.mapID] = true list[#list + 1] = m.mapID end
        end
    end
    -- the floor stood on, and the ones learned before, stay
    for _, id in ipairs({ here, unpack(t[inst] or {}) }) do
        if not seen[id] then seen[id] = true list[#list + 1] = id end
    end
    while #list > MAX_FLOORS do list[#list] = nil end
    local old = t[inst]
    local same = old and #old == #list
    for i = 1, same and #list or 0 do
        if old[i] ~= list[i] then same = false end
    end
    if not same then
        t[inst] = list
        ns.Fire("RUN")
    end
end

-- The character's run table, made on first use (nil before the saved data is there).
local function charRun(make)
    local c = ns.BisChar and ns.BisChar()
    if not c then return nil end
    if c.run == nil and make then c.run = { enc = {} } end
    return c.run
end

-- The keys of the facts on instance map inst, in the facts' order (several where one map hosts
-- several dungeons: the halves of Blackrock Spire, the Scarlet Monastery's four wings, D-106).
function R.KeysOf(inst)
    local out = {}
    local F = ns.DUNGEON_FACTS
    for _, e in ipairs(type(F) == "table" and type(F.list) == "table" and F.list or {}) do
        if inst and e.inst == inst then out[#out + 1] = e.key end
    end
    return out
end

-- The key among keys whose encounters hold enc, or nil.
local function keyOfEncounter(keys, enc)
    for _, k in ipairs(keys) do
        local f = R.Fact(k)
        for _, id in ipairs(f and type(f.enc) == "table" and f.enc or {}) do
            if id == enc then return k end
        end
    end
    return nil
end
R.KeyOfEncounter = function(inst, enc) return keyOfEncounter(R.KeysOf(inst), enc) end

-- The dungeon or raid key of the instance the character stands in, whether that is sure, and the
-- keys of its map; nil outside. A map of several dungeons (D-106): the one of the last kill since the
-- character entered (sure); before it the one whose door the character walked in by (run.door, F-329: sure where the
-- wings have doors of their own, Dire Maul); else a guess, the first of them without a kill in this run (else
-- the first), with all of them as the candidates. The client names no wing: one map, one area, and
-- the sub zone's names are no table Amisia has.
function R.Here()
    local inst = instanceNow()
    if not inst then return nil end
    local keys = R.KeysOf(inst)
    if #keys <= 1 then return keys[1], keys[1] ~= nil, keys end
    local run = charRun(false)
    local mine = run and run.inst == inst and type(run.enc) == "table"
    for _, told in ipairs(mine and { run.here or false, run.door or false } or {}) do
        for _, k in ipairs(keys) do
            if k == told then return k, true, keys end
        end
    end
    for _, k in ipairs(keys) do
        local f = R.Fact(k)
        local hit = false
        for _, id in ipairs(mine and f and type(f.enc) == "table" and f.enc or {}) do
            if run.enc[id] then hit = true end
        end
        if not hit then return k, false, keys end
    end
    return keys[1], false, keys
end

-- the pages Dungeons and Raids refresh on "RUN" (not DATA_CHANGED: no other part cares)
local function changed()
    ns.Fire("RUN")
end

-- Every entry into an instance counts (R.entry; not saved): a page opens the instance once per
-- entry (D-72). lastInst: the instance of the last world, nil outside.
R.entry = 0
local lastInst
-- the kind of the last world ("party" in a 5-player dungeon) and whether its map hosts several dungeons
-- (D-106): the copy check (F-254) asks these first, so it costs nothing outside a dungeon
local lastKind, lastSeveral

-- Entering or leaving a world: a new run for another instance or after a long time outside; the
-- time it was left. login, reload: PLAYER_ENTERING_WORLD's (the character stands where it stood: the
-- dungeon of the last kill stays known); any other entry forgets it (D-106).
function R.Update(login, reload)
    local inst, kind, name = instanceNow()
    local entered = false
    if inst ~= lastInst then
        lastInst = inst
        lastSeveral = inst ~= nil and #R.KeysOf(inst) > 1
        if inst then
            R.entry = R.entry + 1
            entered = not (login or reload)
        end
        changed()
    end
    lastKind = inst and kind or nil
    local run = charRun(inst ~= nil)
    if not run then return end
    if entered then
        run.here = nil
        -- by which door (F-329); fresh() below keeps it for the same instance only, so it is set after
        run.door = nil
    end
    local door = entered and lastSeveral and ns.Map and ns.Map.WingDoor and ns.Map.WingDoor(inst) or nil
    if inst then
        local stale
        if kind == "raid" then
            -- a raid's kills last while its raid ID does; without a known one (the raid module off, the ID not
            -- read before leaving) a week at most, the longest lockout
            if run.reset then
                stale = now() > run.reset
            else
                stale = run.at ~= nil and now() - run.at > RAID_WEEK
            end
        else
            stale = run.left ~= nil and now() - run.left > FRESH
        end
        if run.inst ~= inst or stale then
            fresh(run, inst, name)
            changed()
        end
        if door then
            run.door = door
            changed()
        end
        run.left = nil
        run.name = run.name or name
        if kind == "raid" then run.reset = lockEnd(inst) or run.reset end
        learnFloors(inst)
    elseif run.inst and not run.left then
        run.left = now()
    end
end

-- Leaving the world (a loading screen, the logout): the time the run's instance was left.
function R.Leave()
    local run = charRun(false)
    if run and run.inst and not run.left then run.left = now() end
end

-- A kill in the instance the character stands in (an encounter id).
function R.Kill(enc)
    enc = tonumber(ns.Plain(enc))
    local inst = instanceNow()
    if not enc or enc < 1 or not inst then return end
    local run = charRun(true)
    if not run then return end
    if run.inst ~= inst then fresh(run, inst, select(3, instanceNow())) end
    -- a map of several dungeons: the kill tells which one the character is in (D-106)
    local keys = R.KeysOf(inst)
    local here = #keys > 1 and keyOfEncounter(keys, enc) or nil
    -- the first kill of this entry also tells whose door the character came in by (F-330)
    if here and ns.Map and ns.Map.LearnDoor then ns.Map.LearnDoor(here) end
    local n = 0
    for _ in pairs(run.enc) do n = n + 1 end
    if not run.enc[enc] and n < MAX_ENC then
        run.enc[enc] = true
        run.here = here or run.here
        changed()
    elseif here and run.here ~= here then
        run.here = here
        changed()
    end
end

-- Whether the dungeon is done in the run: its final boss is dead where the facts name one (the guards of a Dire Maul
-- tribute run stay alive, F-328), else every boss of its order with an encounter but the bonus bosses (F-343).
function R.Done(dkey)
    local f = R.Fact(dkey)
    if f and f.final then
        local killed = R.Of(dkey)
        return killed ~= nil and killed[f.final] == true
    end
    local _, n, m = R.Of(dkey)
    return n ~= nil and m > 0 and n >= m
end

-- The run ends (the instance was reset; "Lauf zurücksetzen"). name: only when the run is of the
-- instance of that name (the client's message names it). Inside the instance a fresh run begins.
function R.Reset(name)
    local c = ns.BisChar and ns.BisChar()
    if not (c and c.run) then return end
    if name and c.run.name and c.run.name ~= name then return end
    local inst, _, here = instanceNow()
    if inst then fresh(c.run, inst, here) else c.run = nil end
    changed()
end

-- The encounter ids of a dungeon in the game's order (the facts' enc), or nil without them.
function R.Encounters(dkey)
    local f = R.Fact(dkey)
    return f and type(f.enc) == "table" and #f.enc > 0 and f.enc or nil
end

-- The bonus bosses of dungeon dkey: the set of their encounter ids (the facts' bonus: a raid's bosses its clear
-- does not need, F-343, D-250); an empty set without them. Kept per facts entry.
local NO_BONUS = {}
local bonusOf = setmetatable({}, { __mode = "k" })
function R.Bonus(dkey)
    local f = R.Fact(dkey)
    if not (f and type(f.bonus) == "table" and #f.bonus > 0) then return NO_BONUS end
    local set = bonusOf[f]
    if not set then
        set = {}
        for _, id in ipairs(f.bonus) do set[id] = true end
        bonusOf[f] = set
    end
    return set
end

-- Whether the i-th boss of dkey's order is a bonus boss.
function R.IsBonus(dkey, i)
    local encs = R.Encounters(dkey)
    return encs ~= nil and encs[i] ~= nil and R.Bonus(dkey)[encs[i]] == true
end

-- The encounter that ends a run of dungeon dkey: the facts' final, else the last of the order that is no bonus
-- boss (Umbrinoth stands after the Barrow Deeps' last boss, F-343); nil without encounters.
function R.Final(dkey)
    local f, encs = R.Fact(dkey), R.Encounters(dkey)
    if not encs then return nil end
    if f.final then return f.final end
    local bonus = R.Bonus(dkey)
    for i = #encs, 1, -1 do
        if not bonus[encs[i]] then return encs[i] end
    end
    return encs[#encs]
end

-- The run of dungeon dkey: killed (the set of encounter ids), n killed of m, both without the bonus bosses
-- (F-343); nil when the character's run is of another instance (or there is none) or the dungeon has no encounters.
function R.Of(dkey)
    local f, encs = R.Fact(dkey), R.Encounters(dkey)
    local run = charRun(false)
    if not f or not encs or not run or run.inst ~= f.inst then return nil end
    local bonus = R.Bonus(dkey)
    local n, m = 0, 0
    for _, id in ipairs(encs) do
        if not bonus[id] then
            m = m + 1
            if run.enc[id] then n = n + 1 end
        end
    end
    return run.enc, n, m
end

-- The i-th boss of the game's order (the facts' order) of dungeon dkey killed in the run.
function R.Killed(dkey, i)
    local killed = R.Of(dkey)
    local encs = R.Encounters(dkey)
    return killed ~= nil and encs ~= nil and encs[i] ~= nil and killed[encs[i]] == true
end

-- Marks the i-th boss of dkey's order killed (on) or not by hand; only for the instance the
-- character stands in or its current run. Answers whether it could.
function R.Mark(dkey, i, on)
    local f, encs = R.Fact(dkey), R.Encounters(dkey)
    if not f or not encs or not encs[i] then return false end
    local run = charRun(true)
    if not run then return false end
    if run.inst ~= f.inst then
        if instanceNow() ~= f.inst then return false end
        fresh(run, f.inst, select(3, instanceNow()))
    end
    run.enc[encs[i]] = on and true or nil
    changed()
    return true
end

---------------------------------------------------------------------------
-- Bosses without an encounter (D-152)
---------------------------------------------------------------------------
-- Whether npc is a boss of the item data (BisData.lua: bossNames) of dungeon dkey that the game's order
-- does not hold (no encounter) and that is no rare of the dungeon.
function R.NpcBoss(dkey, npc)
    if type(npc) ~= "number" then return false end
    local f = R.Fact(dkey)
    if not f then return false end
    for _, id in ipairs(type(f.npcs) == "table" and f.npcs or {}) do
        if id == npc then return false end
    end
    -- a rare of the data or learned in the game (F-235) is no boss
    if ns.RunTimes and ns.RunTimes.IsRare(dkey, npc) then return false end
    local B = ns.BIS
    for _, e in ipairs(type(B) == "table" and type(B.DG) == "table" and B.DG or {}) do
        if e.key == dkey then return type(e.bossNames) == "table" and type(e.bossNames[npc]) == "string" end
    end
    return false
end

-- Whether boss npc (one of R.NpcBoss) of dkey is killed in the run.
function R.NpcKilled(dkey, npc)
    local f = R.Fact(dkey)
    local run = charRun(false)
    return f ~= nil and run ~= nil and run.inst == f.inst and type(run.npc) == "table" and run.npc[npc] == true
end

-- Marks boss npc of dkey killed (on) or not; only for the instance the character stands in or its current
-- run. Answers whether it could.
function R.MarkNpc(dkey, npc, on)
    if not R.NpcBoss(dkey, npc) then return false end
    local f = R.Fact(dkey)
    local run = charRun(true)
    if not run then return false end
    if run.inst ~= f.inst then
        if instanceNow() ~= f.inst then return false end
        fresh(run, f.inst, select(3, instanceNow()))
    end
    run.npc = type(run.npc) == "table" and run.npc or {}
    if on then
        local n = 0
        for _ in pairs(run.npc) do n = n + 1 end
        if not run.npc[npc] and n >= MAX_ENC then return false end
    end
    run.npc[npc] = on and true or nil
    changed()
    return true
end

-- The NPC id in a creature's GUID ("Creature-0-3110-0-47-644-00002E7CF2" -> 644), or nil (Gear/RunGains.lua's,
-- which loads after this file).
local function npcOf(guid) return ns.RunGains.NpcOf(guid) end

-- A creature seen dead in the instance the character stands in: a boss without an encounter of one of its
-- dungeons is killed in the run.
local function seenDead(npc)
    local inst = npc and instanceNow()
    if not inst then return end
    local run = charRun(false)
    if run and run.inst == inst and type(run.npc) == "table" and run.npc[npc] then return end
    for _, k in ipairs(R.KeysOf(inst)) do
        if R.NpcBoss(k, npc) then
            R.MarkNpc(k, npc, true)
            return
        end
    end
end
R._seenDead = seenDead

---------------------------------------------------------------------------
-- The copy of the dungeon (F-254, D-182)
---------------------------------------------------------------------------
-- The instance map, zoneUID and server part of a creature's GUID ("Creature-0-<server>-<map>-<zoneUID>-<npc>-
-- <spawn>", also "Vehicle-"), and its NPC id; nil for anything else (players, pets, objects, a secret value).
local function copyOf(guid)
    guid = ns.Plain(guid)
    if type(guid) ~= "string" or #guid > 80 then return nil end
    local kind, server, map, zone, npc = guid:match("^(%a+)%-%d+%-(%d+)%-(%d+)%-(%d+)%-(%d+)%-%x+$")
    if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
    map, zone = tonumber(map), tonumber(zone)
    if not map or map < 1 or not zone or zone < 1 or zone > MAX_ZUID then return nil end
    return map, zone, tonumber(server), tonumber(npc)
end
R._copyOf = copyOf

local copy = { resets = 0 }   -- memory: the last creature read (zuid, map, server, npc, source, at), new copies seen
local quietUntil = 0

-- A creature (its GUID, read from source) seen in the instance the character stands in: in a 5-player dungeon of
-- one dungeon per map, the run's copy is learned or, when it differs, the run starts afresh.
local function seeCopy(guid, source)
    if lastKind ~= "party" or not lastInst then return end
    local map, zuid, server, npc = copyOf(guid)
    if map ~= lastInst then return end
    copy.zuid, copy.map, copy.server, copy.npc, copy.source, copy.at = zuid, map, server, npc, source, now()
    -- a map of several dungeons: each wing may be a copy of its own (D-106); the old rules hold there
    if lastSeveral or GetTime() < quietUntil then return end
    local run = charRun(false)
    if not (run and run.inst == lastInst) then return end
    if run.zuid == nil then
        run.zuid = zuid
        return
    end
    if run.zuid == zuid then return end
    -- another copy: the old run ended unseen (a reset by another member), this one starts now
    fresh(run, lastInst, select(3, instanceNow()) or run.name)
    run.zuid = zuid
    copy.resets = copy.resets + 1
    changed()
end
R._seeCopy = seeCopy

-- For the self-test: the run's copy (zoneUID or nil), the last creature read ({ zuid, map, server, npc, source,
-- at } or nil), how many new copies ended a run since the login, and why no check runs here (nil: it runs;
-- "outside", "several", "quiet").
function R.CopyInfo()
    local run = charRun(false)
    local mine = run and lastInst and run.inst == lastInst and run.zuid or nil
    local why = nil
    if lastKind ~= "party" then
        why = "outside"
    elseif lastSeveral then
        why = "several"
    elseif GetTime() < quietUntil then
        why = "quiet"
    end
    return mine, copy.zuid and copy or nil, copy.resets, why
end

local function seeUnit(unit)
    -- the cheap question first: UNIT_HEALTH of the target comes often in a fight
    if ns.Plain(call(UnitIsDead, unit)) ~= true then return end
    seenDead(npcOf(call(UnitGUID, unit)))
end

-- A unit seen anew (target, mouseover, name plate): its copy first, then a corpse.
local function seeNew(unit, source, dead)
    if lastKind == "party" then seeCopy(call(UnitGUID, unit), source) end
    if dead then seeUnit(unit) end
end

-- A loot window: the corpses it comes from (GetLootSourceInfo: GUID, count, GUID, count, ...).
local function seeLoot()
    if not instanceNow() or type(_G.GetLootSourceInfo) ~= "function" then return end
    local n = tonumber(ns.Plain(call(_G.GetNumLootItems))) or 0
    for slot = 1, math.min(n, 40) do
        local src = { pcall(_G.GetLootSourceInfo, slot) }
        if src[1] then
            for i = 2, math.min(#src, 21), 2 do
                seeCopy(src[i], "loot")
                seenDead(npcOf(src[i]))
            end
        end
    end
end

ns.OnEvent("PLAYER_TARGET_CHANGED", function() seeNew("target", "target", true) end)
ns.OnEvent("UNIT_HEALTH", function(unit) if ns.Plain(unit) == "target" then seeUnit("target") end end)
ns.OnEvent("UPDATE_MOUSEOVER_UNIT", function() seeNew("mouseover", "mouseover", true) end)
ns.OnEvent("NAME_PLATE_UNIT_ADDED", function(unit)
    if lastKind ~= "party" then return end
    unit = ns.Plain(unit)
    if type(unit) == "string" then seeNew(unit, "nameplate", false) end
end)
ns.OnEvent("LOOT_OPENED", seeLoot)
-- a world move (restart of the server's world): the copy is learned again, the creatures in view are the old ones
ns.OnEvent("SHARD_TRANSFER", function()
    quietUntil = GetTime() + QUIET
    local run = charRun(false)
    if run then run.zuid = nil end
end)

-- The client's "<instance> has been reset." (INSTANCE_RESET_SUCCESS) as a pattern: the instance's
-- name, or nil for another line.
local resetPattern
local function resetName(text)
    if not resetPattern and type(INSTANCE_RESET_SUCCESS) == "string" then
        -- every magic character escaped (the % of "%s" too), then the escaped "%s" as a capture
        local escaped = INSTANCE_RESET_SUCCESS:gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
        resetPattern = "^" .. escaped:gsub("%%%%s", "(.+)") .. "$"
    end
    return resetPattern and type(text) == "string" and text:match(resetPattern) or nil
end

ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then R.Migrate(AmisiaDB) end
end)
ns.OnEvent("PLAYER_ENTERING_WORLD", function(login, reload) R.Update(login, reload) end)
ns.OnEvent("ZONE_CHANGED_NEW_AREA", function() R.Update() end)
-- another floor of the instance
ns.OnEvent("ZONE_CHANGED", function() learnFloors(instanceNow()) end)
ns.OnEvent("ZONE_CHANGED_INDOORS", function() learnFloors(instanceNow()) end)
ns.OnEvent("ENCOUNTER_END", function(enc, _, _, _, success)
    if tonumber(ns.Plain(success)) == 1 then R.Kill(enc) end
end)
ns.OnEvent("BOSS_KILL", function(enc) R.Kill(enc) end)
-- the raid ID the first kill made (read after UPDATE_INSTANCE_INFO): the run's kills end with it
ns.Listen("RAIDIDS", function()
    local inst, kind = instanceNow()
    if kind ~= "raid" then return end
    local run = charRun(false)
    if run and run.inst == inst then run.reset = lockEnd(inst) or run.reset end
end)
ns.OnEvent("CHAT_MSG_SYSTEM", function(text)
    local name = resetName(ns.Plain(text))
    if name then R.Reset(name) end
end)
ns.OnEvent("PLAYER_LEAVING_WORLD", function() R.Leave() end)
end)
