-- The same target set again in a fight keeps the client's waypoint (Gear/Map.lua, D-62); an instance ends a ride
-- (Gear/TransportTimes.lua), a crossing's loading screen does not.
STUB.instance = { type = "none", name = "Durotar", id = 1 }
STUB.maps[1411] = { name = "Durotar", world = { 1, 0, 0, 1000, 1000 } }
STUB.place = { map = 1411 }
STUB.map.pos = { x = 0.1, y = 0.1 }
local p = { map = 1411, x = 0.5, y = 0.5 }
NS.MapSetPoint(p, "Ziel A")
assert(NS.MapTarget().ours)
STUB.combat = true
NS.MapSetPoint(p, "Ziel A")
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED")
assert(C_Map.GetUserWaypoint() and NS.MapTarget().ours, "the waypoint of the current target stays, and is Amisia's")
NS.MapClearTarget()
assert(not C_Map.GetUserWaypoint(), "so it goes with the target")

local Map, TT = NS.Map, NS.Transport
STUB.faction = "Horde"
STUB.maps[1413] = { name = "Brachland", parent = 1414, mapType = 3, world = { 1, 0, 0, 1000, 1000 } }
STUB.maps[1434] = { name = "Schlingendorntal", parent = 1415, mapType = 3, world = { 0, 0, 0, 1000, 1000 } }
NS.MAP = { game = "forever", built = "t-audit", G = {}, P = {}, E = {}, F = {}, T = {
    { 1413, 6000, 4000, "S", "N", { { 35, "Booty Bay", "RB", "A" } } },
    { 1434, 2600, 7300, "S", "N", { { 392, "Ratchet", "RB", "B" } } },
}, R = { RB = { 3000, 1500, 300, 200 } } }
Map._reset()
Map._resetPlaces()
TT._reset()
_G.GetUnitSpeed = function() return 0 end
STUB.fire("PLAYER_LOGIN")
STUB.place = { map = 1413 }
local function board()
    STUB.map.pos = { x = 0.6, y = 0.4 }
    STUB.tick(10)
    for i = 1, 10 do
        STUB.map.pos = { x = 0.6, y = 0.4 + i * 0.01 }
        STUB.tick(0.25)
    end
    assert(TT.Ride() and TT.Ride().route == "RB", "on board")
end
local function loading()
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD")
end
board()
loading()
assert(TT.Ride() and TT.Ride().route == "RB", "over the sea: still on board")
STUB.instance = { type = "pvp", name = "Warsong", id = 489 }
loading()
assert(TT.Ride() == nil, "in an instance: the ride is over")
local n = 0
NS.Listen("TRANSPORT_TICK", function() n = n + 1 end)
STUB.tick(60)
assert(n <= 32, "the slow probe only: " .. n)
