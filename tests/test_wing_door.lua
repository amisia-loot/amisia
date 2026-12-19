-- The wing of Dire Maul known on entering, before any kill (F-329, user 2026-12-19): the door nearest to the last place
-- outdoors tells it; a summon, a teleport, a place between the doors or too old a place tells nothing (the guess and all
-- wings as candidates, as before); a kill still corrects it; it survives a /reload.
local R, RT, Map = NS.Runs, NS.RunTimes, NS.Map
STUB.class, STUB.level, STUB.faction = "WARRIOR", 58, "Horde"
STUB.roster = {}
STUB.areas[2557] = "Düsterbruch"
STUB.maps[1414] = { name = "Kalimdor", mapType = 2, world = { 1, 0, 0, 20000, 20000 } }
-- Feralas as large as in the game (yards), another zone of the same continent and one of the other
STUB.maps[1444] = { name = "Feralas", parent = 1414, mapType = 3, world = { 1, 0, 0, 6950, 4633 } }
STUB.maps[1446] = { name = "Tanaris", parent = 1414, mapType = 3, world = { 1, 9000, 9000, 6900, 4600 } }
STUB.maps[1425] = { name = "Hinterland", parent = 1415, mapType = 3, world = { 0, 0, 0, 3850, 2567 } }
STUB.maps[1420] = { name = "Tirisfal", parent = 1415, mapType = 3, world = { 0, 0, 0, 4518, 3012 } }
local DM, OUT = { name = "Düsterbruch", type = "party", id = 429 }, { name = "Feralas", type = "none", id = 0 }
local E, N, W = { 0.6483, 0.3024 }, { 0.6248, 0.2448 }, { 0.6032, 0.3017 }

local function stand(map, at)
    STUB.instance = OUT
    STUB.place.map = map
    STUB.map.pos = CreateVector2D(at[1], at[2])
end
local function go(i)
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.instance = i
    STUB.fire("PLAYER_ENTERING_WORLD", false, false)
end
-- out at a place, in through the loading screen; the answer of R.Here
local function enter(map, at)
    stand(map, at)
    STUB.fire("PLAYER_ENTERING_WORLD", false, false)
    STUB.tick(3)
    go(DM)
    return R.Here()
end

-- each door tells its wing, sure, before any kill; a few yards beside it too
for key, at in pairs({ dmeast = E, dmwest = W, dmnorth = N }) do
    local k, sure = enter(1444, at)
    assert(k == key and sure == true, key .. ": " .. tostring(k) .. " " .. tostring(sure))
    k, sure = enter(1444, { at[1] + 0.003, at[2] - 0.004 })
    assert(k == key and sure == true, "beside the door of " .. key)
end
-- the East's other door, at the Lariss Pavilion: the East is the nearest by far
assert(enter(1444, { 0.7705, 0.3695 }) == "dmeast" and select(2, R.Here()) == true)

-- the clock runs under that wing from the first fight, and the bar names it
enter(1444, N)
STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED")
assert(RT.Live() and RT.Live().k == "dmnorth", "the clock of the North at once")
-- a /reload keeps it
STUB.fire("PLAYER_ENTERING_WORLD", false, true)
assert(R.Here() == "dmnorth" and select(2, R.Here()) == true, "after a /reload")
-- the saved run keeps it, a bad value goes
local run = NS.BisChar().run
assert(run.door == "dmnorth")
-- a kill in another wing (the wings are joined inside) corrects it
STUB.fire("ENCOUNTER_END", 350, "Tendris Warpwood", 1, 5, 1)
assert(R.Here() == "dmwest" and select(2, R.Here()) == true, "the kill wins")
RT.Stop()
-- the next entry asks the door again
assert(enter(1444, E) == "dmeast" and select(2, R.Here()) == true, "a new entry, a new door")
-- "Lauf zurücksetzen" inside: the same place, the same wing
R.Reset()
assert(R.Here() == "dmeast" and select(2, R.Here()) == true, "a reset inside")

-- nothing clear: no sure answer, all three as candidates
local function unclear(why)
    local _, sure, keys = R.Here()
    assert(sure == false and #keys == 3 and NS.BisChar().run.door == nil, why)
end
enter(1444, { (E[1] + W[1]) / 2, (E[2] + W[2]) / 2 + 0.2 })
unclear("between two doors")
enter(1446, { 0.5, 0.5 })
unclear("far away on the same continent")
enter(1425, { 0.25, 0.45 })
unclear("from the other continent (a teleport)")
stand(1444, W)
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
STUB.tick(3)
STUB.fire("CONFIRM_SUMMON")
go(DM)
unclear("a summon")
STUB.tick(200)
stand(1444, W)
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
STUB.tick(3)
STUB.map.pos = nil
STUB.tick(30)
go(DM)
unclear("a place too old")

-- the Scarlet Monastery (F-330, user 2026-12-19): its four doors stand in one hall; the data has the Library's, the others
-- are learned at the first kill of an entry
local SM = { name = "Scharlachrotes Kloster", type = "party", id = 189 }
local function monastery(at, map)
    stand(map or 1420, at)
    STUB.fire("PLAYER_ENTERING_WORLD", false, false)
    STUB.tick(3)
    go(SM)
    return R.Here()
end
local function kill(enc) STUB.fire("ENCOUNTER_END", enc, "Boss", 1, 5, 1) end
local GY, LIB, CATH = { 0.8484, 0.3035 }, { 0.8536, 0.3232 }, { 0.8510, 0.3090 }
local doors = function() return AmisiaDB.entrances.doors or {} end
local k, sure, keys = monastery(LIB)
assert(k == "smlib" and sure == true, "the Library's door is in the data: " .. tostring(k))
k, sure = monastery({ LIB[1] + 0.001, LIB[2] - 0.001 })
assert(k == "smlib" and sure == true, "a few yards beside it")
kill(446)
assert(next(doors()) == nil, "a door of the data is not learned again")
-- an unknown door: no answer; its first boss tells it, from then on it is known
k, sure, keys = monastery(GY)
assert(sure == false and #keys == 4, "the Graveyard's door is not known yet")
kill(444)
assert(doors().smgy and doors().smgy.m == 1420 and doors().smgy.x == 8484 and doors().smgy.y == 3035, "learned")
kill(449)
assert(doors().smcath == nil, "only the first kill of an entry tells a door")
k, sure = monastery(GY)
assert(k == "smgy" and sure == true, "known the next time")
assert(monastery(LIB) == "smlib" and select(2, R.Here()) == true, "and the Library still")
-- another door of the hall, not learned yet: too far from any known one
k, sure = monastery(CATH)
assert(sure == false, "the Cathedral is not taken for the Graveyard")
kill(449)
k, sure = monastery(CATH)
assert(k == "smcath" and sure == true)
-- two doors seen at the same place: no answer rather than a wrong one
doors().smarm = { m = 1420, x = 8484, y = 3036, t = 1 }
assert(select(2, monastery(GY)) == false, "two doors at one place tell nothing")
doors().smarm = nil
-- a summon learns nothing
stand(1420, { 0.8560, 0.3160 })
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
STUB.tick(3)
STUB.fire("CONFIRM_SUMMON")
go(SM)
kill(448)
assert(doors().smarm == nil, "a summon is no door")
STUB.tick(200)
-- the entrance of the whole is learned as before; the doors survive the check on load, bad ones go
assert(AmisiaDB.entrances.list[189].m == 1420 and AmisiaDB.entrances.list[429] ~= nil)
AmisiaDB.entrances.doors.x = { m = 0, x = 1, y = 1, t = 1 }
AmisiaDB.entrances.doors["a b"] = { m = 1420, x = 1, y = 1, t = 1 }
NS.EntrancesLoaded(AmisiaDB)
assert(doors().smgy and doors().smcath and doors().x == nil and doors()["a b"] == nil)
-- Blackrock Spire's halves share their door and are no wings: nothing learned, nothing told
STUB.maps[1428] = { name = "Brennende Steppe", parent = 1415, mapType = 3, world = { 0, 20000, 0, 3000, 2000 } }
stand(1428, { 0.3, 0.3 })
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
STUB.tick(3)
go({ name = "Schwarzfelsspitze", type = "party", id = 229 })
kill(267)
assert(doors().lbrs == nil and NS.BisChar().run.door == nil)
print("wing door ok")
