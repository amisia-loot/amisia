-- The small dungeon map (F-291, Gear/DungeonMapWindow.lua): the ways to it (the bar's segment, the page's link, the
-- minimap menu, the command, the key), never by itself unless asked to, what it shows, closing on leaving, Escape, the
-- place and the size, the settings section.
local MW, V, DBar, R, T = NS.DungeonMapWindow, NS.DungeonMapView, NS.DungeonBar, NS.Runs, NS.Theme
local RFC = { name = "Der Flammenschlund", type = "party", id = 389 }
local DEAD = { name = "Die Todesminen", type = "party", id = 36 }
local ONY = { name = "Onyxias Hort", type = "raid", id = 249 }
local OUT = { name = "Durotar", type = "none", id = 0 }
local function enter(i, login, reload)
    STUB.instance = i
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD", login, reload)
end
local function mmEntry()
    for _, e in ipairs(NS.MinimapMenuEntries()) do if e[1] == "Dungeonkarte zeigen" then return e end end
end

-- outside: nothing to show, the command says why
enter(OUT)
assert(not MW.Show() and _G.AmisiaDungeonMap == nil and not mmEntry() and not MW.CanShow())
assert(STUB.messages[#STUB.messages]:find("Die kleine Dungeonkarte zeigt den Dungeon", 1, true))

-- inside: not by itself; the segment opens and closes it
enter(RFC)
assert(_G.AmisiaDungeonMap == nil and mmEntry())
local seg = _G.AmisiaDungeonBar.seg.map
assert(seg:IsShown() and seg:GetText() == "Karte")
seg:Click()
local F = _G.AmisiaDungeonMap
assert(F and F:IsShown() and MW.Shown() == "rfc" and F.map.opts.small and F.map.tileMap)
assert(F:GetTitleText():GetText() == NS.Dungeons.Name(R.Fact("rfc")) and not mmEntry())
seg:Click()
assert(not F:IsShown())
seg.scripts.OnClick(seg, "RightButton")
assert(NS.CurrentPage() == "dungeons" and NS.PageFrame("dungeons").mapView:IsShown(), "a right click: the page's map")
NS.Set("dungeonbar.map", false)
assert(not seg:IsShown())
NS.Set("dungeonbar.map", true)
mmEntry()[2]()
assert(F:IsShown())
NS.Dispatch("karte klein")
assert(not F:IsShown())
NS.Dispatch("map small")
assert(F:IsShown())
AmisiaDungeonMapKey()
assert(not F:IsShown() and BINDING_NAME_AMISIA_DUNGEON_MAP == "Amisia: Dungeonkarte" and BINDING_HEADER_AMISIA == "Amisia")

-- the page's link: the dungeon it shows, until the next instance
NS.ShowDungeon("deadmines", "map")
local link = NS.PageFrame("dungeons").mapView.small
link:Click()
assert(MW.Shown() == "deadmines")
link:Click()
assert(not F:IsShown())
link:Click()
enter(DEAD)
assert(MW.Shown() == "deadmines")
enter(RFC)
assert(MW.Shown() == "rfc", "the map follows the instance stood in")
-- a ghost on its way back keeps it, leaving closes it
local ghost = UnitIsGhost
UnitIsGhost = function() return true end
enter(OUT)
assert(F:IsShown())
UnitIsGhost = function() return false end
STUB.fire("PLAYER_UNGHOST")
assert(not F:IsShown())
UnitIsGhost = ghost
-- opened outside from the page it stays there
MW.Show("deadmines")
enter(OUT)
assert(F:IsShown())
MW.Hide()

-- by itself only with the setting, once per entry, never in a raid or after a /reload
NS.Set("dungeonmap.auto", true)
enter(RFC)
assert(MW.Shown() == "rfc")
MW.Hide()
STUB.fire("ZONE_CHANGED_NEW_AREA")
assert(not F:IsShown(), "closed stays closed")
enter(ONY)
assert(not F:IsShown(), "a raid: by hand")
MW._reset()
enter(OUT)
enter(RFC, false, true)
assert(not F:IsShown(), "a /reload is no entry")
NS.Set("dungeonmap.auto", false)

-- in a fight too; Escape leaves it open
STUB.combat = true
assert(MW.Show())
STUB.combat = false
for _, n in ipairs(UISpecialFrames) do assert(n ~= "AmisiaDungeonMap", "Escape leaves it open") end

-- the grip: sized from the upper left corner, within the limits, saved; the reset
local D = T.DMAPWIN
assert(F:GetWidth() == D.W and F:GetHeight() == D.H)
local px, py, cursor = 0, 0, GetCursorPosition
GetCursorPosition = function() return px, py end
F.GetLeft, F.GetTop = function() return 100 end, function() return 600 end
F.grip.scripts.OnMouseDown(F.grip, "LeftButton")
px, py = 100, -50
F.grip.scripts.OnUpdate(F.grip, 0.1)
assert(F:GetWidth() == D.W + 100 and F:GetHeight() == D.H + 50)
px, py = -5000, 5000
F.grip.scripts.OnUpdate(F.grip, 0.1)
F.grip.scripts.OnMouseUp(F.grip, "LeftButton")
local st = AmisiaDB.settings.dungeonMapWin
assert(F:GetWidth() == D.MIN_W and st.w == D.MIN_W and st.h == D.MIN_H and st.point == "TOPLEFT" and st.x == 100)
assert(not F.grip.scripts.OnUpdate)
GetCursorPosition = cursor
st.asked = true
NS.ResetPositions()
assert(F:GetWidth() == D.W and st.point == nil and st.w == nil and st.asked, "place and size back, the answer stays")

-- the section
local def = { live = false, follow = true, portraits = true, next = true, auto = false, diag = true }
for k, v in pairs(def) do assert(NS.Get("dungeonmap." .. k) == v, k) end
assert(NS.Get("dungeonbar.map") == true)
F.settings:Click()
assert(NS.SettingsChosen() == "dungeonmap")
print("dungeon map window ok")
