-- Amisia leaves the client's waypoint, super tracking and world map alone where a call would taint the
-- objective tracker's next update while auras are secret (D-62): in an instance, in combat and in the
-- lockdown no waypoint is set or cleared and the map stays shut; Amisia's own target still changes,
-- and a waypoint it could not clear goes once that is safe again (leaving the instance, combat's end,
-- the lockdown's end), unless a new target of Amisia's stands there.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local Map = NS.Map
local W = STUB.waypoint

STUB.maps[1436] = { name = "Westfall", mapType = 3 }
STUB.instance = { name = "Westfall", type = "none", id = 0 }
NS.Map._reset()
assert(Map.ClientSafe(), "outside, out of combat")

-- outside: the waypoint and the guide
assert(NS.MapSetPoint({ map = 1436, x = 0.4, y = 0.5 }, "Draußen", "Q:1"))
assert(W.point and W.superTracked and NS.MapTarget().ours, "the client's waypoint outside")

-- in an instance: a new target is Amisia's alone, the old waypoint stays until the instance is left
STUB.instance = { name = "Die Todesminen", type = "party", id = 36 }
assert(not Map.ClientSafe(), "an instance")
local sets, clears = W.sets, W.clears
assert(NS.MapSetPoint({ map = 1436, x = 0.6, y = 0.7 }, "Drinnen", "Q:2"))
assert(W.sets == sets and W.clears == clears, "no waypoint call in the instance")
assert(NS.MapTarget().label == "Drinnen" and not NS.MapTarget().ours, "the target is Amisia's own")
STUB.messages = {}
WorldMapFrame:Hide()
assert(NS.MapShowOnWorldMap({ map = 1436, x = 0.6, y = 0.7 }) == false and not WorldMapFrame:IsShown(), "no map in an instance")
assert(has(table.concat(STUB.messages, "\n"), "In Instanzen öffnet Amisia die Weltkarte nicht."), table.concat(STUB.messages, "\n"))
assert(NS.MapClearTarget())
assert(W.clears == clears and W.point, "the old waypoint waits")
-- leaving: it goes now
STUB.instance = { name = "Westfall", type = "none", id = 0 }
STUB.fire("PLAYER_ENTERING_WORLD")
assert(W.point == nil and W.clears == clears + 1, "cleared after the instance")

-- arriving at a dungeon entrance and stepping in: the clear waits for the way out
assert(NS.MapSetPoint({ map = 1436, x = 0.4, y = 0.5 }, "Eingang", "I:36"))
assert(W.point and NS.MapTarget().ours)
STUB.instance = { name = "Die Todesminen", type = "party", id = 36 }
clears = W.clears
NS.MapClearTarget()
assert(W.clears == clears, "nothing inside")
-- a new target set outside before the pending clear ran keeps its waypoint
STUB.instance = { name = "Westfall", type = "none", id = 0 }
assert(NS.MapSetPoint({ map = 1436, x = 0.4, y = 0.5 }, "Wieder dort", "I:36"))
STUB.fire("PLAYER_ENTERING_WORLD")
assert(W.point and NS.MapTarget() and NS.MapTarget().ours, "the new target's waypoint stays")

-- combat: nothing; combat's end clears what waited
STUB.combat = true
assert(not Map.ClientSafe())
clears = W.clears
NS.MapClearTarget()
assert(W.clears == clears and W.point, "not in combat")
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED")
assert(W.point == nil and W.clears == clears + 1, "after combat")

-- the lockdown (boss fight): the same, its end clears
assert(NS.MapSetPoint({ map = 1436, x = 0.2, y = 0.2 }, "Boss", "Q:3"))
STUB.lockdown = true
local oldLocked = NS.ChatLocked
NS.ChatLocked = function() return true end
assert(not Map.ClientSafe())
clears = W.clears
NS.MapClearTarget()
assert(W.clears == clears and W.point, "not in the lockdown")
NS.ChatLocked = oldLocked
STUB.lockdown = nil
STUB.fire("ADDON_RESTRICTION_STATE_CHANGED")
assert(W.point == nil and W.clears == clears + 1, "after the lockdown")

-- a dungeon quest clicked inside: Amisia's target, no map, no waypoint
STUB.instance = { name = "Die Todesminen", type = "party", id = 36 }
sets = W.sets
WorldMapFrame:Hide()
NS.MapSetPoint({ map = 1436, x = 0.3, y = 0.3 }, "Questgeber", "Q:4")
assert(W.sets == sets and not WorldMapFrame:IsShown())
NS.MapClearTarget()
STUB.instance = { name = "Westfall", type = "none", id = 0 }

-- the own position in an instance (F-290, D-218) is the one exception: it lends the followed target to flight masters
-- out of combat and gives it back; waypoint and world map stay as untouched as before, and nothing happens in a fight
local sim = dofile(ADDON_DIR .. "/../tests/pos_sim.lua")
local P = NS.PosTrack
STUB.tick(5)
STUB.instance = { name = "Ragefireabgrund", type = "party", id = 389 }
STUB.faction = "Horde"
local nodes = {}
for id, text in pairs(NS.Data("NAV_ANCHORS")) do
    local x, y, z = text:match("^([^:]+):([^:]+):([^:]+)")
    nodes[id] = { id = id, xw = tonumber(x), yw = tonumber(y), zw = tonumber(z) }
end
local T = STUB.navigation({ nodes = nodes, screen = sim.Screen })
STUB.cam = sim.Camera({ x = 0.8, y = -8.2, z = -15, yaw = 2.5, zoom = 15 })
AmisiaDB.settings.dungeonmap = { live = true }
C_SuperTrack.SetSuperTrackedMapPin(0, 1234)
T.calls = {}
sets, clears = W.sets, W.clears
local opens = STUB.mapOpens
P.Want("journal", true)
for _ = 1, 90 do STUB.frame(1 / 60, P.frame) end
assert(P.State() == "track" and not Map.ClientSafe(), "measured in the instance, where the map stays unsafe")
STUB.combat = true
STUB.fire("PLAYER_REGEN_DISABLED")
for _ = 1, 60 do STUB.frame(1 / 60, P.frame) end
P.Want("journal", false)
for _ = 1, 60 do STUB.frame(1 / 60, P.frame) end
assert(T.hot == 0, "no call of C_SuperTrack in a fight")
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED")
for _ = 1, 90 do STUB.frame(1 / 60, P.frame) end
assert(T.pin[1] == 0 and T.pin[2] == 1234, "the player's map pin is back")
assert(W.sets == sets and W.clears == clears and STUB.mapOpens == opens and not WorldMapFrame:IsShown() and #STUB.mapWrites == 0)
for _, c in ipairs(T.calls) do
    assert(not c.combat and (c.fn == "SetSuperTrackedMapPin" or c.fn == "ClearSuperTrackedMapPin"), c.fn)
end
-- and in the file itself: one place changes the client's tracking, none its waypoint or map
local fh = assert(io.open(ADDON_FILE("Gear/PosTrack.lua"), "r"))
local code = fh:read("*a"):gsub("%-%-[^\n]*", "")
fh:close()
for _, word in ipairs({ "UserWaypoint%(", "OpenWorldMap", "hooksecurefunc", "SetAlpha%(", "SetScript%(\"OnShow", "C_SuperTrack%.Set" }) do
    for hit in code:gmatch("[%w_%.]*" .. word) do assert(hit == "HasUserWaypoint(", "PosTrack.lua uses " .. hit) end
end
print("map client safe ok")
