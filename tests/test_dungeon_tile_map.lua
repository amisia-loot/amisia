-- The tile map of the part Karte (F-270, D-202): a dungeon whose floors the client has no uiMap art for shows the
-- tiles of Data/DungeonMaps.lua (the client's minimap textures by file id, placed, sized and turned), the floors with
-- their names and arrows, the bosses' spots (without portraits here: the skull, the name on hover, dimmed when killed;
-- the portraits: tests/test_dungeon_map_view.lua) and the entrance; the
-- client's own art still wins; without both the old texts. The quarter turns are turns, never mirrors.
local P = NS.JournalParts
local TURN = P.TURN

-- the turns: q = 1 is the convention of ForeverDB's renderer (top edge points down); every one keeps the corners'
-- order around the square (a turn), none swaps it (a mirror)
local function same(a, b) for i = 1, 8 do if a[i] ~= b[i] then return false end end return true end
assert(same(TURN[0], { 0, 0, 0, 1, 1, 0, 1, 1 }), "q = 0 as stored")
assert(same(TURN[1], { 0, 1, 1, 1, 0, 0, 1, 0 }), "q = 1: the top-left corner top right")
assert(same(TURN[2], { 1, 1, 1, 0, 0, 1, 0, 0 }), "q = 2: upside down")
assert(same(TURN[3], { 1, 0, 0, 0, 1, 1, 0, 1 }), "q = 3: the top-left corner bottom left")
for q = 0, 3 do
    local c = TURN[q]
    -- UL -> UR on screen goes along the texture's edge from c(UL) to c(UR); UL -> LL along the next one clockwise
    local ax, ay = c[5] - c[1], c[6] - c[2]
    local bx, by = c[3] - c[1], c[4] - c[2]
    assert(ax * by - ay * bx == 1, "a turn, not a mirror: q = " .. q)
end

-- the shipped data: the Deadmines have no uiMap in the client; one floor with its 29 tiles, eight boss spots and
-- the entrance
local fact
for _, e in ipairs(NS.DUNGEON_FACTS.list) do if e.key == "deadmines" then fact = e end end
assert(fact and fact.inst == 36 and (fact.maps == nil or #fact.maps == 0), "the Deadmines without uiMaps")
AmisiaDB.settings.bis = AmisiaDB.settings.bis or {}
AmisiaDB.settings.bis.dview = "table"
AmisiaDB.settings.dungeonmap = { portraits = false, style = "game" }
NS.ShowDungeon("deadmines", "map")
local B = NS.PageFrame("dungeons")
local v = B.mapView
assert(v:IsShown() and not v.none:IsShown() and v.tileMap and v.tileMap.inst == 36, "the tile map")
local function shown(list) local n = 0 for _, t in ipairs(list) do if t:IsShown() then n = n + 1 end end return n end
assert(shown(v.tiles) == 29, "its tiles: " .. shown(v.tiles))
assert(not v.prev:IsShown() and not v.next:IsShown(), "one floor: no arrows")
local bosses, entrance = 0, 0
for _, p in ipairs(v.spots) do
    if p:IsShown() then
        if p.kind == "boss" then bosses = bosses + 1 else entrance = entrance + 1 end
    end
end
assert(bosses == 8 and entrance == 1, bosses .. " bosses, " .. entrance .. " entrances")
assert(v.hint:IsShown() and not v.pin:IsShown(), "zoom hint, no player arrow")

-- a fixture: the thanes on two floors, the second without tiles; the first boss on floor 2 (where the map opens)
local keepData = NS.Data("DUNGEON_MAPS")
NS.DUNGEON_MAPS = {
    [3065] = {
        f = {
            { "Upper Hall", 1000, 500, "500:0:0:257:257:0 501:256:0:257:129:1 502:-20:300:65:65:3 503:2000:0:65:65:0" },
            { "", 400, 400, "" },
        },
        b = { { 1, 25, 50, "thanes", 2 }, { 2, 50, 50, "thanes", 1 }, { 1, 90, 10 } },
        e = { 1, 10, 90 },
    },
}
local thanes
for _, e in ipairs(NS.DUNGEON_FACTS.list) do if e.key == "thanes" then thanes = e end end
local keepMaps = thanes.maps
thanes.maps = nil
NS.ShowDungeon("thanes", "map")
assert(v.tileMap and v.tileMap.inst == 3065 and v.floor == 2, "opens on the floor of the first boss: " .. tostring(v.floor))
assert(not v.none:IsShown() and shown(v.tiles) == 0 and shown(v.spots) == 1 and v.hint:GetText():find("kein Bild", 1, true),
    "a floor without tiles but with a boss: the ground, the boss and a word about it (F-308)")
local without = {}
for k, x in pairs(NS.DUNGEON_MAPS[3065]) do without[k] = x end
without.b = { { 1, 25, 50, "thanes", 2 } }
NS.DUNGEON_MAPS = { [3065] = without }
NS.DungeonMapView.Show(v, "thanes", 2)
assert(v.none:IsShown() and v.none:GetText() == "Für diese Instanz hat das Spiel keine Karte.", "nothing to show there: the old text")
without.b = { { 1, 25, 50, "thanes", 2 }, { 2, 50, 50, "thanes", 1 }, { 1, 90, 10 } }
NS.DUNGEON_MAPS = { [3065] = without }
NS.DungeonMapView.Show(v, "thanes", 2)
assert(v.label:GetText():find("Ebene 2 von 2", 1, true), v.label:GetText())
assert(v.prev:IsShown() and v.prev:IsEnabled() and not v.next:IsEnabled())
-- up a floor: three tiles, turned, placed by the scale
v.prev:Click()
assert(v.floor == 1 and not v.none:IsShown() and shown(v.tiles) == 3, "the first floor's tiles (one outside it left out)")
assert(v.label:GetText():find("Upper Hall", 1, true) and v.label:GetText():find("Ebene 1 von 2", 1, true), v.label:GetText())
assert(v.tiles[1].texture == 500 and v.tiles[2].texture == 501 and v.tiles[3].texture == 502)
assert(same(v.tiles[1].texCoord, TURN[0]) and same(v.tiles[2].texCoord, TURN[1]))
-- the tile reaching past the floor's left edge is cut: the 45 pixels inside, the texture's matching part, turned
local a0 = 20 / 65
assert(same(v.tiles[3].texCoord, { 1, a0, 0, a0, 1, 1, 0, 1 }), table.concat(v.tiles[3].texCoord, ","))
local s = v.scale
assert(s and s > 0 and v.tiles[2].points.TOPLEFT.x == 256 * s and v.tiles[3].points.TOPLEFT.y == -300 * s
    and v.tiles[3].points.TOPLEFT.x == 0 and math.abs(v.tiles[3]._w - 45 * s) < 1e-9, "placed in floor pixels")
-- the spots on this floor: two bosses (one unnamed) and the entrance, at their percent of the floor
local named, unnamed, ent
for _, p in ipairs(v.spots) do
    if p:IsShown() then
        if p.kind == "entrance" then ent = p elseif p.title == "Boss" then unnamed = p else named = p end
    end
end
assert(named and unnamed and ent and shown(v.spots) == 3, "two bosses and the entrance")
assert(named.title == thanes.order[2], named.title)
local cw = v.canvas:GetWidth()
assert(math.abs(named.points.CENTER.x - 0.25 * cw) < 1e-6 and named.icon.texture == "Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
-- hover: the boss's name and the Classic note
local lines = {}
local keepAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
named.scripts.OnEnter(named)
GameTooltip.AddLine = keepAdd
assert(lines[1] == thanes.order[2] and table.concat(lines, "|"):find("Classic", 1, true), table.concat(lines, "|"))
-- killed in the run: dimmed
local keepKilled = NS.Runs.Killed
NS.Runs.Killed = function(dkey, i) return dkey == "thanes" and i == 2 end
NS.Refresh()
assert(named.icon.desaturated and not unnamed.icon.desaturated, "the killed boss dimmed")
NS.Runs.Killed = keepKilled

-- the client's own art wins
thanes.maps = { 9001 }
local M = C_Map
local keepM = { M.GetMapArtLayers, M.GetMapArtLayerTextures }
M.GetMapArtLayers = function(id) if id == 9001 then return { { layerWidth = 512, layerHeight = 256, tileWidth = 256, tileHeight = 256 } } end end
M.GetMapArtLayerTextures = function(id) if id == 9001 then return { 11, 12 } end end
NS.Refresh()
assert(v.tileMap == nil and v.uiMap == 9001 and shown(v.tiles) == 2 and v.tiles[1].texture == 11, "the uiMap art")
assert(same(v.tiles[1].texCoord, TURN[0]), "its tiles unturned")
assert(shown(v.spots) == 0, "no spots on the client's art")
M.GetMapArtLayers, M.GetMapArtLayerTextures = keepM[1], keepM[2]

-- neither: the old text
thanes.maps = nil
NS.DUNGEON_MAPS = {}
NS.Refresh()
assert(v.none:IsShown() and v.none:GetText():find("noch nicht", 1, true) and shown(v.spots) == 0, "not known yet")

thanes.maps = keepMaps
NS.DUNGEON_MAPS = keepData
AmisiaDB.settings.dungeonmap = nil
print("dungeon tile map ok")
