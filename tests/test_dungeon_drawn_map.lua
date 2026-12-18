-- The raids' drawn maps (F-320, D-240): the picture of a floor with its title and its rooms' names written over it, the
-- game's own drawn map of Onyxia's Lair, the setting back to the game's tiles, and every boss and way on the picture.
local V = NS.DungeonMapView
local S = NS.Theme.DMAP
AmisiaDB.settings.dungeonmap = { portraits = false }

local function shown(list)
    local out = {}
    for _, t in ipairs(list) do if t:IsShown() then out[#out + 1] = t end end
    return out
end
local function texts(v)
    local out = {}
    for _, t in ipairs(shown(v.names)) do out[#out + 1] = t:GetText() end
    return out
end

local v = V.New(UIParent, { bar = true })
v:SetSize(900, 640)
v:Show()
v.clip:SetSize(900, 600)

-- Barrow Deeps: one picture as large as the floor, the raid's name in the banner, twelve rooms
V.Show(v, "barrow")
local tiles = shown(v.tiles)
assert(#tiles == 1 and tiles[1].texture == "Interface\\AddOns\\Amisia_Dungeons\\Media\\Maps\\barrow", tostring(tiles[1].texture))
assert(v.art.drawn and v.art.w == 2048 and math.abs(tiles[1]._w - 2048 * v.scale) < 1e-6, "the whole floor")
assert(v.desk:IsShown() and not v.ground:IsShown() and not v.shade:IsShown(), "its own ground")
local words = texts(v)
assert(#words == 13 and words[1] == NS.Dungeons.Name(NS.Runs.Fact("barrow")), #words .. " " .. tostring(words[1]))
assert(words[2] == (NS.GERMAN and "Der Funguswald" or "Fungi Forest"), words[2])
-- the same names while it is zoomed, larger; none on a map too small for them
local before = v.scale
v.zoom = 3
V.Layout(v)
assert(v.scale > before and #texts(v) == 13)
local small = V.New(UIParent, { bar = true, small = true })
small:SetSize(330, 260)
small:Show()
small.clip:SetSize(320, 220)
V.Show(small, "barrow")
assert(small.scale < S.NAMES_FROM and #texts(small) <= 1, "a small map: no rooms' names")

-- Hyjal: a floor the game has no picture of has one now; the title is the floor's name
V.Show(v, "hyjal", 2)
assert(shown(v.tiles)[1].texture:find("hyjal_undergrove", 1, true) and texts(v)[1] == (NS.GERMAN and "Das Unterholz" or "The Undergrove"))
assert(not v.art.bare and not v.hint:GetText():find("kein Bild", 1, true), v.hint:GetText())

-- Onyxia: the twelve pieces of the game's own map, no words over it
V.Show(v, "onyxia")
tiles = shown(v.tiles)
assert(#tiles == 12 and tiles[1].texture == 448070 and tiles[12].texture == 448073, #tiles)
assert(math.abs(tiles[5].points.TOPLEFT.y + 256 * v.scale) < 1e-6 and tiles[5].points.TOPLEFT.x == 0, "four across")
assert(#texts(v) == 0, "its title is in the picture")

-- the setting: the game's tiles where it has some, the drawing where it has none
NS.Set("dungeonmap.style", "game")
V.Show(v, "barrow")
assert(#shown(v.tiles) > 100 and not v.art.drawn and #texts(v) == 0 and v.ground:IsShown() and not v.desk:IsShown(), "the tiles")
V.Show(v, "hyjal", 3)
assert(v.art.drawn and shown(v.tiles)[1].texture:find("hyjal_rootspire", 1, true), "no tiles there: the drawing")
NS.Set("dungeonmap.style", "drawn")

-- every mark and way of the raids lies on its map
for _, key in ipairs({ "barrow", "hyjal", "onyxia" }) do
    local tm = V.TileMap(key)
    for _, s in ipairs(tm.spots) do assert(s.x > 0 and s.x < 100 and s.y > 0 and s.y < 100, key) end
    for _, w in ipairs(tm.ways) do
        local fl = tm.floors[w.floor]
        for i = 1, #w.pts, 2 do assert(w.pts[i] > 0 and w.pts[i] < fl.w and w.pts[i + 1] > 0 and w.pts[i + 1] < fl.h, key) end
    end
    for i, fl in ipairs(tm.floors) do assert(fl.drawn and fl.s, key .. " " .. i) end
end
