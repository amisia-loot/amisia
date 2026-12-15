-- The way on the instance map (F-308, D-232, UI/DungeonMapView.lua): the whole of it faint, the pieces to the next boss in
-- gold with arrows; the setting dungeonmap.way; the doors to other floors; the words on where a boss's place comes from;
-- a floor without a picture; a client without lines; the shipped data.
local V, T = NS.DungeonMapView, NS.Theme
local S = T.DMAP
local function near(a, b) return math.abs(a - b) < 1e-6 end

local thanes
for _, e in ipairs(NS.DUNGEON_FACTS.list) do if e.key == "thanes" then thanes = e end end
local keep = { maps = thanes.maps, enc = thanes.enc, data = NS.Data("DUNGEON_MAPS"), killed = NS.Runs.Killed }
thanes.maps, thanes.enc = nil, { 11, 12, 13, 14 }
NS.DUNGEON_MAPS = { [3065] = {
    f = { { "Upper Hall", 1000, 500, "500:0:0:1000:500:0" }, { "Vault", 400, 400, "" }, { "", 400, 400, "502:0:0:400:400:0" } },
    b = { { 1, 25, 50, "thanes", 1 }, { 1, 60, 50, "thanes", 2, "g" }, { 2, 50, 50, "thanes", 3, "?" } },
    w = {
        { "thanes", 1, 1, "0 250 250 250" },
        { "thanes", 2, 1, "250 250 250 100 600 100 600 250" },
        { "thanes", 3, 1, "600 250 900 250" },
        { "thanes", 3, 2, "0 0 200 200" },
        { "other", 1, 1, "0 0 10 10" },
        { "thanes", 3, 9, "0 0 10 10" },    -- a floor that is not there
        { "thanes", 3, 1, "5 5" },          -- no line
    },
    l = { { 1, 90, 50, 2 }, { 2, 10, 20, 1 }, { 1, 5, 5, 3 }, { 1, 50, 50, 7 } },
} }
local KILLED = {}
NS.Runs.Killed = function(k, i) return k == "thanes" and KILLED[i] == true end

local function view(opts, w, h)
    local v = V.New(UIParent, opts)
    v:SetPoint("CENTER")
    v:Show()
    v.clip.GetWidth, v.clip.GetHeight = function() return w end, function() return h end
    v.clip._left, v.clip._top = 0, h
    return v
end
local function lines(v)     -- the shown lines by their thickness
    local out = { n = 0 }
    for _, l in ipairs(v.lines) do
        if l:IsShown() then
            out.n = out.n + 1
            out[l.thickness] = (out[l.thickness] or 0) + 1
        end
    end
    return out
end
local function arrows(v)
    local out = {}
    for _, a in ipairs(v.arrows) do if a:IsShown() then out[#out + 1] = a end end
    return out
end
local function mark(v, what)
    for _, p in ipairs(v.spots) do
        if p:IsShown() and (p.boss and p.boss[2] == what or p.to and "door" .. p.to == what) then return p end
    end
end
local RIM = S.WAY_NEXT + 2 * S.WAY_RIM

-- before the first boss: one piece gold, four faint ones (three to the second, one to the third)
local v = view({ bar = true }, 600, 300)
V.Show(v, "thanes", 1)
assert(#v.tileMap.ways == 5 and #v.tileMap.links == 3, "pieces and doors to nowhere left out")
local l = lines(v)
assert(l[S.WAY_NEXT] == 1 and l[RIM] == 1 and l[S.WAY] == 4 and l.n == 6, l.n .. " lines")
local s = v.scale
for _, x in ipairs(v.lines) do
    if x.thickness == S.WAY_NEXT then
        assert(near(x.from[3], 0) and near(x.from[4], -250 * s) and near(x.to[3], 250 * s) and near(x.to[4], -250 * s), "in floor pixels")
    end
end
local a = arrows(v)
assert(#a == 1 and near(a[1].points.CENTER.x, 125 * s) and near(a[1].rotation, -math.pi / 2), "one arrow in the middle, to the right")

-- the first one dead: the gold goes on; its arrows follow the bends
KILLED = { [1] = true }
NS.Fire("BOSS_MARKS")
l, a = lines(v), arrows(v)
assert(l[S.WAY_NEXT] == 3 and l[S.WAY] == 2 and l.n == 8, l.n .. " lines")
assert(#a == math.floor(650 * s / S.WAY_ARROW_EVERY) and near(a[1].rotation, 0), "the first one up: " .. #a)
-- larger: more arrows, the same thickness
v.zoom = 4
V.Layout(v)
assert(#arrows(v) == S.WAY_ARROWS and lines(v)[S.WAY_NEXT] == 3)
v.zoom = 1
V.Layout(v)

-- the setting
AmisiaDB.settings.dungeonmap = { way = "next" }
NS.Fire("SETTING", "dungeonmap.way", "next")
l = lines(v)
assert(l[S.WAY_NEXT] == 3 and not l[S.WAY] and l.n == 6, "only to the next boss")
AmisiaDB.settings.dungeonmap = { way = "off" }
NS.Fire("SETTING", "dungeonmap.way", "off")
assert(lines(v).n == 0 and #arrows(v) == 0, "off")
AmisiaDB.settings.dungeonmap = nil
NS.Fire("SETTING", "dungeonmap.way", "all")
assert(lines(v).n == 8)

-- where the places come from
assert(mark(v, 1).tip:find("Classic", 1, true) and mark(v, 2).tip:find("Berichten", 1, true))

-- the doors: a click opens the other floor with its own door in the middle, at the same zoom; a drag does not
local door = mark(v, "door2")
assert(door and door.title == "Andere Ebene: Vault" and mark(v, "door3").title:find("Ebene 3 von 3", 1, true), tostring(door and door.title))
v.zoom = 2
V.Layout(v)
V.SetFollow(v, true)
door.scripts.OnMouseDown(door, "LeftButton")
door.scripts.OnMouseUp(door, "LeftButton")
assert(v.floor == 2 and not v.follow and v.zoom == 2, "through the door")
assert(near(v.oy, 0) and near(v.ox, 0), "its door near the corner: as far as the map goes")
assert(mark(v, "door1").lead, "the next boss is back there")
-- a floor without a picture: the ground, the boss (a guess), the way and a word about it
assert(not v.none:IsShown() and v.ground:IsShown() and v.hint:GetText():find("kein Bild", 1, true), v.hint:GetText())
assert(mark(v, 3).tip:find("Nur ungefähr", 1, true) and lines(v)[S.WAY] == 1 and mark(v, "door1"))
KILLED = { true, true }
NS.Fire("BOSS_MARKS")
assert(lines(v)[S.WAY_NEXT] == 1, "the last boss is there")
V.Show(v, "thanes", 1)
door = mark(v, "door2")
assert(door.lead and door.tip:find("nächsten Boss", 1, true) and door.back.vertexColor[1] == S.NEXT_COLOR[1]
    and not mark(v, "door3").lead, "the door to the next boss glows")
V.Show(v, "thanes", 2)
-- a mark used for a door is a boss again elsewhere
V.Show(v, "thanes", 3)
assert(lines(v).n == 0 and not mark(v, "door1") and not mark(v, 1), "nothing on the third floor")
V.Show(v, "thanes", 1)
assert(mark(v, 1) and mark(v, 1).to == nil and mark(v, 1).port:IsShown())
KILLED = { true, true, true, true }
NS.Fire("BOSS_MARKS")
assert(lines(v).n == 5 and not lines(v)[S.WAY_NEXT] and #arrows(v) == 0, "all dead: no gold")
-- a way in another order than the boss list's: gold from where the last dead one before it lies, over one still alive
-- (3), not over a gap (another wing)
NS.DUNGEON_MAPS = { [3065] = {
    f = { { "", 1000, 500, "500:0:0:1000:500:0", 2, 0, 0 } },
    b = { { 1, 25, 50, "thanes", 1 } },
    w = {
        { "thanes", 4, 1, "0 0 100 0" },        -- another wing, 450 yards away
        { "thanes", 2, 1, "0 400 900 400" }, { "thanes", 0, 1, "900 400 800 400" },
        { "thanes", 3, 1, "800 400 700 400" }, { "thanes", 1, 1, "700 400 600 400" },
    },
} }
local function gold(...)
    KILLED = {}
    for _, n in ipairs({ ... }) do KILLED[n] = true end
    V.Show(v, "thanes", 1)
    return lines(v)[S.WAY_NEXT] or 0
end
assert(gold() == 4, "from the beginning of this wing: " .. gold())
assert(gold(2) == 3 and gold(3) == 1 and gold(2, 4) == 3, "from the last dead one on")
assert(gold(1) == 1 and gold(1, 2) == 2 and gold(1, 2, 3) == 1, "the others as before")
-- a boss whose way comes by twice: only the last time counts once the others are dead
NS.DUNGEON_MAPS = { [3065] = {
    f = { { "", 1000, 500, "500:0:0:1000:500:0", 2, 0, 0 } },
    b = { { 1, 25, 50, "thanes", 1 } },
    w = { { "thanes", 3, 1, "0 400 100 400" }, { "thanes", 1, 1, "100 400 200 400" }, { "thanes", 2, 1, "200 400 300 400" },
        { "thanes", 3, 1, "300 400 400 400" }, { "thanes", 3, 1, "400 400 500 400" } },
} }
assert(gold(1, 2) == 2, "his last pieces only: " .. gold(1, 2))
-- two doors between the same floors: each leads to its own other side; an atlas's cut does not stay on a door
NS.DUNGEON_MAPS = { [3065] = {
    f = { { "", 1000, 1000, "500:0:0:1000:1000:0", 2, 0, 0 }, { "", 1000, 1000, "501:0:0:1000:1000:0", 2, 0, 0 } },
    b = {}, e = { 1, 50, 50 },
    l = { { 1, 20, 20, 2 }, { 1, 80, 80, 2 }, { 2, 79, 79, 1 }, { 2, 21, 21, 1 } },
} }
KILLED = {}
V.Show(v, "thanes", 1)
for i, want in ipairs({ 210, 790 }) do
    V.Show(v, "thanes", 1)
    v.zoom = 5
    V.Layout(v)
    local doors = {}
    for _, p in ipairs(v.spots) do if p:IsShown() and p.to == 2 then doors[#doors + 1] = p end end
    assert(#doors == 2 and doors[i].icon.texCoord and doors[i].icon.texCoord[1] == 0 and doors[i].icon.texCoord[2] == 1)
    doors[i].scripts.OnMouseDown(doors[i], "LeftButton")
    doors[i].scripts.OnMouseUp(doors[i], "LeftButton")
    assert(v.floor == 2 and v.zoom == 5 and math.abs((300 - v.ox) / v.scale - want) < 1, "the near side of door " .. i)
end
-- no map: no line stays
NS.DUNGEON_MAPS = {}
V.Show(v, "thanes")
assert(lines(v).n == 0 and #arrows(v) == 0)

-- the shipped data: every way on a floor of its map and inside of it, every boss number one of the order
thanes.maps, thanes.enc = keep.maps, keep.enc
NS.DUNGEON_MAPS, NS.Runs.Killed = keep.data, keep.killed
local orders, with, pieces = {}, 0, 0
for _, e in ipairs(NS.DUNGEON_FACTS.list) do orders[e.key] = e.order or {} end
for _, e in ipairs(NS.DUNGEON_FACTS.list) do
    local tm = V.TileMap(e.key)
    local mine = 0
    for _, w in ipairs(tm and tm.ways or {}) do
        if w.key == e.key then
            mine = mine + 1
            local fl = tm.floors[w.floor]
            assert(w.n >= 0 and w.n <= #orders[e.key], e.key .. ": boss " .. w.n)
            for i = 1, #w.pts, 2 do
                assert(w.pts[i] >= 0 and w.pts[i] <= fl.w and w.pts[i + 1] >= 0 and w.pts[i + 1] <= fl.h,
                    e.key .. ": a way off its floor " .. w.floor .. ": " .. w.pts[i] .. ", " .. w.pts[i + 1])
            end
        end
    end
    if mine > 0 then with = with + 1 end
    pieces = pieces + mine
end
assert(with == 34 and pieces > 250, with .. " dungeons with a way, " .. pieces .. " pieces")
-- Umbrinoth (Barrow Deeps, encounter 3488, new in build 1.60.1.71427): no source knows his place yet
local placeless = { barrow = 1 }
for _, k in ipairs({ "hyjal", "barrow", "lordaeron", "shaper" }) do
    local n = 0
    for _, x in ipairs(V.TileMap(k).spots) do if x.key == k then n = n + 1 end end
    assert(n == #orders[k] - (placeless[k] or 0) and n > 0, k .. ": every boss has his place: " .. n .. " of " .. #orders[k])
end
for _, k in ipairs({ "hyjal", "barrow", "lordaeron", "shaper", "thanes" }) do
    assert(V.TileMap(k).ent, k .. ": an entrance")
end

-- the position on a floor without a picture (PosFloor): only where nothing else is, or where the player says so
local F = NS.PosFloor
local two = { floors = { { s = 1, fx = 100, fy = 100, w = 100, h = 100, tiles = { { 1, 0, 0, 50, 100 } } },
    { s = 1, fx = 100, fy = 100, w = 100, h = 100, tiles = {} } } }
local best, cands, unsure = F.Pick(two, 50, 80, nil, nil, {})
assert(best == 1 and #cands == 2 and not unsure, "the floor with the picture first")
assert(F.Pick(two, 50, 10, nil, nil, {}) == 2, "nothing else there")
assert(F.Pick(two, 50, 80, nil, 2, {}) == 2, "the one chosen stays")
assert(F.Pick(two, 50, 80, nil, 1, {}) == 1 and F.Pick(two, 500, 80, nil, nil, {}) == nil)
print("dungeon ways ok")
