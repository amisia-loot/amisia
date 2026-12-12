-- Gear/PosFloor.lua (F-290): a place in the world on the floors of Data/DungeonMaps.lua and back, also on a turned floor;
-- the terrain tiles on the game's grid, entrances and bosses where the world has them; which floor a point lies on,
-- by tile, height and without flicker; the rectangle the solver gets. Every flight master of Data/NavAnchors.lua reads.
local F = NS.PosFloor
local function near(a, b, by) return math.abs(a - b) <= (by or 0.01) end
local function dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

-- there and back on every floor, the top left corner at pixel 0,0
local maps, floors, turned = 0, 0, 0
for inst in pairs(NS.Data("DUNGEON_MAPS")) do
    local tm = F.Map(inst)
    assert(tm, "a map without a place in the world: " .. inst)
    assert(F.Map(inst) == tm, "read once")
    maps = maps + 1
    for i, floor in ipairs(tm.floors) do
        floors = floors + 1
        if floor.a then turned = turned + 1 end
        local px, py = F.ToFloor(floor, floor.fx, floor.fy)
        assert(near(px, 0) and near(py, 0), inst .. ":" .. i .. " corner")
        local x, y = F.ToWorld(floor, 123, 45)
        px, py = F.ToFloor(floor, x, y)
        assert(near(px, 123) and near(py, 45), inst .. ":" .. i .. " there and back")
        assert(near(dist(x, y, floor.fx, floor.fy) * floor.s, math.sqrt(123 ^ 2 + 45 ^ 2)), "true to scale")
    end
end
assert(maps == 31 and floors == 67 and turned == 9, maps .. " maps, " .. floors .. " floors, " .. turned .. " turned")
assert(F.Map(1) == nil and F.Map(nil) == nil, "no instance, no map")

-- north is up, west is left: yards times s
local plain = { w = 100, h = 100, s = 2, fx = 50, fy = 30, tiles = {} }
local px, py = F.ToFloor(plain, 40, 25)
assert(px == 10 and py == 20, "10 yards south, 5 east")
-- a floor turned 90 degrees clockwise: north points right
plain.a = 90
px, py = F.ToFloor(plain, 60, 30)
assert(near(px, 20) and near(py, 0), "10 yards north go right: " .. px .. ", " .. py)
assert(near(F.Turn(plain, 0), -math.pi / 2), "an arrow to the north points right")
assert(F.ToFloor({ w = 1, h = 1, tiles = {} }, 0, 0) == nil, "a floor without a place")

-- the terrain tiles (533.33 yards) of the shipped floors lie on the game's grid, the Deadmines' four too
local GRID, land = 1600 / 3, {}
for inst in pairs(NS.Data("DUNGEON_MAPS")) do
    for _, floor in ipairs(F.Map(inst).floors) do
        for _, t in ipairs(floor.tiles) do
            if t[4] / floor.s > 500 then
                local x, y = F.ToWorld(floor, t[2], t[3])
                for _, v in ipairs({ x, y }) do
                    assert(near(v, math.floor(v / GRID + 0.5) * GRID, 1 + 1 / floor.s), inst .. ": tile " .. t[1] .. " off the grid")
                end
                land[inst] = (land[inst] or 0) + 1
            end
        end
    end
end
assert(land[36] == 4 and land[209] == 6 and land[2981] == 20, "terrain tiles")

-- entrances: the Classic teleport targets (world coordinates) lie within 10 yards of the maps' entrances
local function entrance(inst)
    local e, tm = NS.Data("DUNGEON_MAPS")[inst].e, F.Map(inst)
    local floor = tm.floors[e[1]]
    return F.ToWorld(floor, e[2] / 100 * floor.w, e[3] / 100 * floor.h)
end
for inst, at in pairs({ [389] = { 3.8, -14.8 }, [36] = { -16.4, -383.1 }, [43] = { -163.5, 132.9 }, [33] = { -229.1, 2109.2 },
    [47] = { 1943, 1544.6 }, [209] = { 1213.5, 841.6 } }) do
    local x, y = entrance(inst)
    assert(dist(x, y, at[1], at[2]) < 10, ("%d: the entrance is %.1f yards off"):format(inst, dist(x, y, at[1], at[2])))
end

-- the floor: one with a tile under the point; none far away
local rfc = F.Map(389)
local i, cands = F.Pick(rfc, 3.8, -14.8, -18)
assert(i == 1 and #cands == 1, "Ragefire's one floor")
i, cands = F.Pick(rfc, 5000, 5000, 0)
assert(i == nil and #cands == 0, "outside")

-- the heights decide, an unknown one stands between a fitting and a wrong one; the shown floor stays in doubt
local function level(z0, z1) return { w = 200, h = 200, s = 2, fx = 0, fy = 0, z0 = z0, z1 = z1, tiles = { { 1, 0, 0, 200, 100 } } } end
local tm = { floors = { level(0, 20), level(15, 40), level() } }
assert(F.Pick(tm, -10, -10, 30) == 2, "the second floor's height")
assert(F.Pick(tm, -10, -10, 5) == 1, "the first floor's")
assert(F.Pick(tm, -10, -10, 90) == 3, "no height fits: the floor nobody knows the heights of")
assert(F.Pick(tm, -10, -10, 18) == 1 and F.Pick(tm, -10, -10, 18, 2) == 2, "both fit: the shown one")
assert(F.Pick(tm, -10, -10, 42.5) == 2, "3 yards of slack")
i, cands = F.Pick(tm, -80, -10, 5)
assert(i == nil and #cands == 0, "no tile under it")
assert(F.Pick(tm, -80, -10, 5, 2) == 2, "between the tiles the shown floor stays")
-- three solutions in a row, not two and not three with another between; each view counts for itself
local a, b = {}, {}
assert(F.Pick(tm, -10, -10, 30, 1, a) == 1 and F.Pick(tm, -10, -10, 30, 1, a) == 1)
assert(F.Pick(tm, -10, -10, 30, 1, b) == 1, "another view starts its own count")
assert(F.Pick(tm, -10, -10, 5, 1, a) == 1, "back")
assert(F.Pick(tm, -10, -10, 30, 1, a) == 1 and F.Pick(tm, -10, -10, 30, 1, a) == 1, "the count began anew")
assert(F.Pick(tm, -10, -10, 30, 1, a) == 2, "the third in a row")

-- Gnomeregan's two floors overlap: walking over a doorway at any height the data allow never flips back and forth
local gnomer, shown, flips = F.Map(90), nil, 0
local h = F.Bounds(gnomer)
for n = 0, 400 do
    local x, y = h.x + math.sin(n / 5) * 40, h.y + n / 4 - 50
    local at = F.Pick(gnomer, x, y, -270 + (n % 2) * 8, shown)
    if at and at ~= shown then shown, flips = at, flips + 1 end
end
assert(shown and flips <= 3, flips .. " changes of floor")

-- the solver's hint: the rectangle over every floor, the middle of the known heights
assert(near(h.minX, math.min(gnomer.floors[1].fx - gnomer.floors[1].h / 2, gnomer.floors[2].fx - gnomer.floors[2].h / 2)))
assert(h.maxX > h.minX and h.maxY > h.minY and near(h.z, (-331.8 - 90.8) / 2), "heights " .. tostring(h.z))
local sfk = F.Bounds(F.Map(33))
assert(sfk.z == nil and sfk.minX < -252 and sfk.maxX > -77 and sfk.minY < 2121 and sfk.maxY > 2297, "a turned map")
assert(F.Bounds({ floors = { { w = 1, h = 1, tiles = {} } } }) == nil, "no place, no hint")

-- the flight masters
local count = 0
for id, text in pairs(NS.Data("NAV_ANCHORS")) do
    local x, y, z, side = text:match("^(%-?[%d.]+):(%-?[%d.]+):(%-?[%d.]+):([123])$")
    assert(type(id) == "number" and tonumber(x) and tonumber(y) and tonumber(z) and side, id .. " " .. text)
    count = count + 1
end
assert(count >= 60 and NS.Data("NAV_ANCHORS")[2] == "-8832.77:478.62:109.62:1", count .. " flight masters")
