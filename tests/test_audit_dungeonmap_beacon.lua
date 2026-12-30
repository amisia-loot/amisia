-- The light over the map pin and the tracked target (Gear/MapBeacon.lua, D-132), with several kinds followed side by side:
-- the player's stop holds through fights and loading screens, a quest that leads is not displaced, a new pin still goes
-- first, and the light does not stand on another kind's navigation frame (Gear/PosTrack.lua's flight masters).
local B, T = NS.MapBeacon, NS.Theme
STUB.instance = { type = "none" }
STUB.maps[1411] = { name = "Durotar", world = { 1, 0, 0, 1000, 1000 } }
STUB.place.map = 1411
STUB.map.pos = { x = 0.1, y = 0.1 }
-- the simulated tracking replaces the function Amisia hooked at load: both run
local hooked = C_SuperTrack.ClearAllSuperTracked
STUB.navigation({ nodes = {}, screen = function() return 0, 0 end })
local clearAll = C_SuperTrack.ClearAllSuperTracked
C_SuperTrack.ClearAllSuperTracked = function() clearAll() hooked() end
B._reset()
local wp, S = STUB.waypoint, C_SuperTrack
STUB.nav.frame = CreateFrame("Frame", nil, UIParent)
local function top() return S.GetHighestPrioritySuperTrackingType() end
local function newPin(x)
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(1411, x, x))
    S.SetSuperTrackedUserWaypoint(false)
    STUB.tick(1)
end
local function fight()
    STUB.fire("PLAYER_REGEN_DISABLED")
    STUB.fire("PLAYER_REGEN_ENABLED")
    STUB.tick(1)
end
local function loading()
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD")
    STUB.tick(1)
end

newPin(0.4)
assert(wp.superTracked and B.Shown(), "a new pin is followed")
-- the player clicks the pin: it stays unfollowed until a new one
S.SetSuperTrackedUserWaypoint(false)
STUB.tick(1)
fight()
assert(not wp.superTracked, "not after a fight")
loading()
assert(not wp.superTracked, "not after a loading screen")
newPin(0.5)
assert(wp.superTracked, "a new pin again")
-- a new pin over a followed one is no stop
newPin(0.6)
assert(wp.superTracked, "and the next")

-- a quest followed instead stays followed; a pin set after it goes first
S.SetSuperTrackedUserWaypoint(false)
S.SetSuperTrackedQuestID(77)
STUB.tick(1)
fight()
assert(top() == 0 and not wp.superTracked, "the quest leads on")
newPin(0.7)
assert(top() == 1 and B.Shown(), "the new pin leads")

-- the client's own ClearAllSuperTracked in a fight is no stop
STUB.tick(T.BEACON.REFOLLOW)
STUB.combat = true
S.ClearAllSuperTracked()
STUB.tick(1)
assert(not wp.superTracked)
STUB.combat = false
fight()
assert(wp.superTracked, "followed again after the fight")
-- what a loading screen ends is none either
STUB.fire("PLAYER_LEAVING_WORLD")
S.SetSuperTrackedUserWaypoint(false)
STUB.fire("PLAYER_ENTERING_WORLD")
STUB.tick(1)
assert(wp.superTracked, "followed again after the loading screen")

-- a flight master on top of the followed pin: the navigation frame is not the pin's
S.SetSuperTrackedMapPin(2, 5)
assert(wp.superTracked and top() == 6 and not B.Shown(), "no light on the flight master")
S.ClearSuperTrackedMapPin()
assert(top() == 1 and B.Shown(), "the light is back with the pin")
-- switching the setting on follows the pin, whatever was before
S.SetSuperTrackedUserWaypoint(false)
STUB.tick(1)
NS.Set("map.beacon", false)
NS.Set("map.beacon", true)
STUB.tick(1)
assert(wp.superTracked, "switched on: followed")
-- a client that does not tell what leads: the pin's flag alone counts
S.GetHighestPrioritySuperTrackingType = nil
B.Update()
assert(B.Shown(), "as before")
