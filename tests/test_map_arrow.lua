--[[preload
C_Map.SetUserWaypoint = nil
C_Map.ClearUserWaypoint = nil
C_Map.GetUserWaypoint = nil
C_Map.HasUserWaypoint = nil
C_Map.CanSetUserWaypointOnMap = nil
C_Map.GetUserWaypointPositionForMap = nil
C_Map.GetUserWaypointHyperlink = nil
UiMapPoint = nil
C_SuperTrack = nil
]]
-- Amisia's own arrow on a client without the user waypoint functions (the preload takes them away;
-- Map.ClientWaypoints checks their types): shown with a target, outside instances and while the
-- position is readable; turned by the player's facing, or the direction in words where the client
-- cannot turn it; the distance; another continent; the tick at most ten times a second; arriving;
-- the setting map.arrow; the menu, the tooltip, dragging and the saved position; the target after
-- /reload; Latin-1 only. The arrow next to a refused waypoint is in test_map_waypoint.lua.
local Map = NS.Map
assert(not Map.ClientWaypoints(), "no user waypoint functions")
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function lastMsg() return STUB.messages[#STUB.messages] or "" end
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end

STUB.instance = { type = "none" }
STUB.item(100, "Lederhose der Wildnis", 2)
NS.GEAR = { game = "forever", cap = 60, built = "t-arrow", Z = {}, S = {
    { "V", "Gorn One Eye", 1411, nil, "Armorer" },
}, I = {
    [100] = { "LEGS", 4, 2, 10, 2, 1, 20, 0, 0, 0, 1 },
} }
NS.MAP = { game = "forever", built = "2026-10-05", G = {}, P = { ["V:Gorn One Eye"] = "1411:4720:3310" } }
STUB.maps[1411] = { name = "Durotar", world = { 1, 0, 0, 1000, 1000 } }
STUB.maps[1429] = { name = "Wald von Elwynn", world = { 0, 0, 0, 1000, 1000 } }
STUB.place.map = 1411
STUB.map.pos = { x = 0.1, y = 0.1 }
STUB.facing = 0
Map._reset()

-- no target, no arrow (and no tick)
assert(_G.AmisiaArrow == nil or not AmisiaArrow:IsShown(), "no arrow without a target")

assert(NS.MapSetTarget(100))
local t = NS.MapTarget()
assert(t and t.ours == false, "no waypoint functions: Amisia's own target")
local a = _G.AmisiaArrow
assert(a and a:IsShown(), "the arrow shows with a target")
assert(a.icon and a.icon.texture == "Interface\\AddOns\\Amisia\\Media\\Icons\\arrow", tostring(a.icon and a.icon.texture))
local TW = NS.Theme.TARGETWIN
local FULL_H, SMALL_H = TW.HEAD + TW.DIAL + TW.GAP + TW.CARD_H, TW.COMPACT_HEAD + TW.COMPACT_DIAL + TW.GAP + TW.COMPACT_CARD_H
assert(a.strata == "MEDIUM" and a._h == FULL_H and a._w >= TW.DIAL and a._w <= TW.TEXT_MAX + 2 * TW.PAD, "a dial and a card as wide as its text (F-404): " .. tostring(a._w))
assert(a.ring and a.ring.texture == "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\compass_ring", tostring(a.ring and a.ring.texture))
local p = a.points and a.points.TOP
assert(p and p.y == -120 and p.x == 0, "top middle at y -120 to start")
assert(a.label:GetText() == "Gorn One Eye", a.label:GetText())

-- the first tick: distance and turn (east 372, south 231 yards: bearing about 121.8 degrees)
local bearing = math.atan2(372, -231)
a.scripts.OnUpdate(a, 0.1)
assert(a.dist:GetText() == "438 m", tostring(a.dist:GetText()))
assert(a.icon:IsShown() and near(a.icon.rotation, -bearing), "turned towards the target: " .. tostring(a.icon.rotation))
-- the target's coordinates and zone under the distance; no time before he moves
assert(a.where:IsShown() and a.where:GetText() == "47,2 · 33,1  Durotar", tostring(a.where:GetText()))
assert(a.eta:GetText() == "", "no time standing still")
assert(near(a.ring.rotation or 0, 0), "facing north: the ring's north at the top")
-- the dial's letters and the heading (F-404): north at the top, east at the right
local function letter(i) local q = a.letters[i].points.CENTER; return q.x, q.y end
local far = TW.DIAL * TW.LETTERS
local nx, ny = letter(1)
local ex, ey = letter(2)
assert(a.letters[1]:GetText() == "N" and a.letters[2]:GetText() == "O" and near(nx, 0) and near(ny, far) and near(ex, far) and near(ey, 0), "the letters")
assert(a.heading:GetText() == "0° N", a.heading:GetText())
-- facing east (the client counts counterclockwise): east at the top, 90 degrees, at once and not only at the next distance
STUB.facing = 1.5 * math.pi
a.scripts.OnUpdate(a, 0.01)
ex, ey = letter(2)
assert(near(ex, 0) and near(ey, far) and a.heading:GetText() == "90° O", "facing east: " .. a.heading:GetText())
STUB.facing = 1
a.scripts.OnUpdate(a, 0.1)
assert(near(a.icon.rotation, -(bearing + 1)), "facing taken off")
assert(near(a.ring.rotation, -1), "the ring turns with the facing")
-- walking towards the target: a time that gets smaller
local etas = {}
for i = 1, 4 do
    STUB.map.pos = { x = 0.1 + 0.01 * i, y = 0.1 + 0.006 * i }
    a.scripts.OnUpdate(a, 1)
    etas[i] = a.eta:GetText()
end
assert(etas[4]:match("^%d+ s$") and tonumber(etas[4]:match("%d+")) < tonumber(etas[2]:match("%d+")), table.concat(etas, ","))
STUB.map.pos = { x = 0.1, y = 0.1 }
a.scripts.OnUpdate(a, 0.1)

-- at most ten times a second
STUB.map.pos = { x = 0.2, y = 0.1 }
a.scripts.OnUpdate(a, 0.05)
assert(a.dist:GetText() == "438 m", "not yet")
a.scripts.OnUpdate(a, 0.05)
assert(a.dist:GetText() ~= "438 m", "after 0.1 s")

-- where the client cannot turn it: the direction in words after the map's north
STUB.map.pos = { x = 0.1, y = 0.1 }
local facing = _G.GetPlayerFacing
_G.GetPlayerFacing = nil
a.scripts.OnUpdate(a, 0.1)
assert(not a.icon:IsShown() and a.dist:GetText() == "438 m Südost", tostring(a.dist:GetText()))
_G.GetPlayerFacing = facing
STUB.facing = nil
a.scripts.OnUpdate(a, 0.1)
assert(not a.icon:IsShown() and a.dist:GetText() == "438 m Südost", "facing unknown: words")
STUB.facing = 0
local turn = a.icon.SetRotation
a.icon.SetRotation = nil
a.scripts.OnUpdate(a, 0.1)
assert(not a.icon:IsShown() and a.dist:GetText() == "438 m Südost", "a texture without SetRotation: words")
a.icon.SetRotation = turn
a.scripts.OnUpdate(a, 0.1)
assert(a.icon:IsShown() and a.dist:GetText() == "438 m", "turning again")
-- the eight directions
local words = {}
for _, pos in ipairs({ { 0.472, 0.9 }, { 0.1, 0.7 }, { 0.1, 0.331 }, { 0.1, 0.1 }, { 0.472, 0.1 }, { 0.9, 0.1 }, { 0.9, 0.331 }, { 0.9, 0.7 } }) do
    STUB.map.pos = { x = pos[1], y = pos[2] }
    words[#words + 1] = Map.DirectionWord(Map.Bearing(t))
end
assert(table.concat(words, ",") == "Nord,Nordost,Ost,Südost,Süd,Südwest,West,Nordwest", table.concat(words, ","))
STUB.map.pos = { x = 0.1, y = 0.1 }

-- another continent: no arrow texture, a grey line
STUB.place.map = 1429
a.scripts.OnUpdate(a, 0.1)
assert(a:IsShown() and not a.icon:IsShown() and a.dist:GetText() == "Anderer Kontinent", tostring(a.dist:GetText()))
STUB.place.map = 1411

-- in an instance: no arrow; outside again it comes back
STUB.instance = { type = "party" }
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
assert(not a:IsShown(), "no arrow in an instance")
STUB.instance = { type = "none" }
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
assert(a:IsShown(), "back outside")
-- no readable position: hidden, the target stays
STUB.map.pos = nil
local unitPos = _G.UnitPosition
_G.UnitPosition = nil
a.scripts.OnUpdate(a, 0.1)
assert(not a:IsShown() and NS.MapTarget(), "no position: arrow off, target kept")
_G.UnitPosition = unitPos
STUB.map.pos = { x = 0.1, y = 0.1 }
STUB.fire("ZONE_CHANGED_NEW_AREA")
assert(a:IsShown())

-- the setting: off, on, auto (without the client's waypoint: on)
NS.Set("map.arrow", "off")
assert(not a:IsShown(), "off")
NS.Set("map.arrow", "on")
assert(a:IsShown(), "on")
NS.Set("map.arrow", "auto")
assert(a:IsShown(), "auto shows it where the client has no own guide")

-- the tooltip: source and item
local lines = {}
local addLine = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
a.scripts.OnEnter(a)
GameTooltip.AddLine = addLine
local tip = table.concat(lines, "|")
assert(has(tip, "Gorn One Eye") and has(tip, "Lederhose der Wildnis") and has(tip, "47,2 · 33,1  Durotar"), tip)
assert(has(tip, "Du 10,0 · 10,0"), "the player's own coordinates (F-404): " .. tip)
-- the X waits for the mouse, and stays while the mouse goes from the window to it
assert(a.close:GetAlpha() == 1, "the mouse on the window shows the X")
a.IsMouseOver = function() return true end
a.scripts.OnLeave(a)
assert(a.close:GetAlpha() == 1, "still over it")
a.IsMouseOver = function() return false end
a.scripts.OnLeave(a)
assert(a.close:GetAlpha() == 0, "gone with the mouse")

-- the menu: clear, show on the world map, hide the arrow
a.scripts.OnClick(a, "RightButton")
local menu = _G.AmisiaMenu
assert(menu and menu:IsShown() and menu.owner == a, "right click opens the menu")
local labels = {}
for i, b in ipairs(menu.buttons) do
    if b:IsShown() then labels[#labels + 1] = b.label:GetText() end
end
assert(table.concat(labels, ",") == "Ziel löschen,Auf der Weltkarte zeigen,Kompakt,Zielfenster ausblenden", table.concat(labels, ","))
WorldMapFrame:Hide()
menu.buttons[2]:Click()
assert(WorldMapFrame:IsShown() and WorldMapFrame:GetMapID() == 1411, "the world map on the target's zone")
WorldMapFrame:Hide()
-- compact by the menu: only the compass and the distance, and back by the switch
a.scripts.OnClick(a, "RightButton")
menu.buttons[3]:Click()
assert(NS.Get("map.compact") == true and a._h == SMALL_H and not a.label:IsShown() and not a.heading:IsShown() and not a.where:IsShown() and not a.eta:IsShown() and a.dist:IsShown(), "compact")
a.scripts.OnClick(a, "RightButton")
menu.buttons[3]:Click()
assert(NS.Get("map.compact") == false and a._h == FULL_H and a.label:IsShown() and a.heading:IsShown(), "detailed again")
a.scripts.OnClick(a, "RightButton")
menu.buttons[4]:Click()
assert(NS.Get("map.arrow") == "off" and not a:IsShown(), "arrow hidden by the menu")
NS.Dispatch("karte pfeil")
assert(NS.Get("map.arrow") == "auto" and a:IsShown(), "and back by the command")
a.scripts.OnClick(a, "RightButton")
menu.buttons[1]:Click()
assert(NS.MapTarget() == nil and not a:IsShown(), "target cleared by the menu")
-- the X clears it too
assert(NS.MapSetTarget(100) and a:IsShown())
a.close:Click()
assert(NS.MapTarget() == nil and not a:IsShown(), "target cleared by the X")
a.scripts.OnClick(a, "LeftButton")

-- dragging: the position is kept in the settings and can be reset
assert(NS.MapSetTarget(100))
a.scripts.OnDragStart(a)
a._point, a._x, a._y = "CENTER", 210, -55
a.scripts.OnDragStop(a)
local pos = AmisiaDB.settings.map.arrowPos
assert(type(pos) == "table" and pos[1] == "CENTER" and pos[3] == 210 and pos[4] == -55, "position saved")
NS.SettingItem("map.resetArrow").run()
assert(AmisiaDB.settings.map.arrowPos == nil and a.points.TOP and a.points.TOP.y == -120, "reset to the start")

-- arriving: the line, the target goes (map.autoClear); without it "Angekommen" in green
STUB.map.pos = { x = 0.472, y = 0.341 }
a.scripts.OnUpdate(a, 0.1)
assert(has(lastMsg(), "Ziel erreicht (Gorn One Eye)."), lastMsg())
assert(NS.MapTarget() == nil and not a:IsShown(), "cleared on arrival")
NS.Set("map.autoClear", false)
STUB.map.pos = { x = 0.1, y = 0.1 }
assert(NS.MapSetTarget(100))
STUB.map.pos = { x = 0.472, y = 0.341 }
a.scripts.OnUpdate(a, 0.1)
assert(NS.MapTarget() and a:IsShown() and a.dist:GetText() == "Angekommen", tostring(a.dist:GetText()))
NS.Set("map.autoClear", true)
NS.MapClearTarget()
STUB.map.pos = { x = 0.1, y = 0.1 }

-- after /reload the target and the arrow come back
assert(NS.MapSetTarget(100))
local fh = assert(io.open(ADDON_FILE("Gear/Map.lua"), "rb"))
local src = fh:read("*a")
fh:close()
assert(loadstring(src, "@Map.lua"))("Amisia", NS)
STUB.fire("ADDON_LOADED", "Amisia")
STUB.fire("PLAYER_ENTERING_WORLD", false, true)
assert(NS.MapTarget() and _G.AmisiaArrow:IsShown(), "target and arrow after /reload")
a = _G.AmisiaArrow
a.scripts.OnUpdate(a, 0.1)
assert(a.dist:GetText() == "438 m")

-- Latin-1 only, no arrow characters in the texts
for _, m in ipairs(STUB.messages) do
    for c in m:gmatch("[\196-\255][\128-\191]") do error("character above Latin-1 in chat: " .. m) end
end
for c in src:gmatch("[\196-\255][\128-\191]") do error("Map.lua: character above Latin-1: " .. c) end
assert(not src:find("->\"", 1, true) and not src:find("<-", 1, true), "no arrows made of characters")
