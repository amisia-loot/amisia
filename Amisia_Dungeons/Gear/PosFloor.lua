-- From a place in the world to the instance map (ns.PosFloor, F-290): the floors of Data/DungeonMaps.lua carry their
-- place in the world, so a point in yards (x north, y west, as the game counts) becomes pixels of a floor and back, and
-- the point tells which floor it lies on. Pure arithmetic over the data, no call to the client.
--   floor  { w, h, tiles = { { fdid, x, y, w, h, ... } }, s, fx, fy, z0, z1, a }: the size and the tiles in floor pixels;
--          s pixels per yard, fx the north and fy the west of the top left corner, z0..z1 the heights (nil: no source
--          knows them), a degrees the floor is turned clockwise against north up (nil: 0). Without s no place.
--          trail { x, y, ... }: places known to lie on it (the bosses and ways of a map the game has drawn, F-321)
--   tm     { floors = { floor, ... } }: F.Map(instance map id), or the map view's table with F.Frame's fields
local ADDON, ns = ...
ns.Load(function()
local F = {}
ns.PosFloor = F

local rad, cos, sin, min, max, huge = math.rad, math.cos, math.sin, math.min, math.max, math.huge

local SLACK_PX = 8      -- floor pixels a point may lie beside a tile
local SLACK_Z = 3       -- yards a point may lie over or under a floor's heights
local TRAIL = 25        -- yards from a drawn floor's ways and bosses a point surely lies on it
local STREAK = 3        -- solutions in a row another floor must win before the shown one goes

-- Copies the place in the world of a floor of the data (raw = { name, w, h, tiles, s, fx, fy, z0, z1, a = , de = }) into
-- floor; returns floor.
function F.Frame(floor, raw)
    local s, fx, fy = tonumber(raw[5]), tonumber(raw[6]), tonumber(raw[7])
    if s and s > 0 and fx and fy then
        floor.s, floor.fx, floor.fy, floor.a = s, fx, fy, tonumber(raw.a)
        floor.z0, floor.z1 = tonumber(raw[8]), tonumber(raw[9])
    end
    return floor
end

-- The floors of an instance (its map id) with a place in the world: { inst, floors }, or nil when the data have none.
local maps = {}
function F.Map(inst)
    if not inst or not ns.HasData("DUNGEON_MAPS") then return nil end
    local all = ns.Data("DUNGEON_MAPS")
    if maps.src ~= all then maps = { src = all } end
    if maps[inst] ~= nil then return maps[inst] or nil end
    local tm, known = { inst = inst, floors = {} }, false
    local r = all[inst]
    for i, raw in ipairs(r and r.f or {}) do
        local tiles = {}
        for fd, x, y, w, h in (raw[4] or ""):gmatch("(%d+):(%-?%d+):(%-?%d+):(%d+):(%d+):%d") do
            tiles[#tiles + 1] = { tonumber(fd), tonumber(x), tonumber(y), tonumber(w), tonumber(h) }
        end
        tm.floors[i] = F.Frame({ w = raw[2], h = raw[3], tiles = tiles }, raw)
        known = known or tm.floors[i].s ~= nil
    end
    maps[inst] = known and tm or false
    return maps[inst] or nil
end

-- The pixels of a floor (right, down from its top left corner) of a world point; nil on a floor without a place.
function F.ToFloor(floor, x, y)
    if not floor.s then return nil end
    local east, south = (floor.fy - y) * floor.s, (floor.fx - x) * floor.s
    if not floor.a then return east, south end
    local c, n = cos(rad(floor.a)), sin(rad(floor.a))
    return east * c - south * n, east * n + south * c
end

-- The world point (north, west) of a floor's pixels.
function F.ToWorld(floor, px, py)
    if not floor.s then return nil end
    if floor.a then
        local c, n = cos(rad(floor.a)), sin(rad(floor.a))
        px, py = px * c + py * n, py * c - px * n
    end
    return floor.fx - py / floor.s, floor.fy - px / floor.s
end

-- How far an arrow that points up is turned on the floor (radians, against the clock, as SetRotation) for a direction
-- in the world (yaw: 0 north, growing to the west).
function F.Turn(floor, yaw)
    return yaw - rad(floor.a or 0)
end

-- 2 the floor's heights hold z, 1 nobody knows them, 0 they do not; nil when the point is not on the floor: outside of
-- it or with no tile under it. BARE: inside of a floor the client has no picture of, so nobody knows (F-308); a floor with a
-- trail (F-321) counts as known near it.
local BARE = 0.5
local function fit(floor, x, y, z)
    local px, py = F.ToFloor(floor, x, y)
    if not px or px < 0 or py < 0 or px > floor.w or py > floor.h then return nil end
    if not floor.tiles[1] then
        local near = floor.trail and (TRAIL * floor.s) ^ 2
        for i = 1, floor.trail and #floor.trail or 0, 2 do
            if (floor.trail[i] - px) ^ 2 + (floor.trail[i + 1] - py) ^ 2 <= near then return 1 end
        end
        return BARE
    end
    for _, t in ipairs(floor.tiles) do
        if px >= t[2] - SLACK_PX and px <= t[2] + t[4] + SLACK_PX and py >= t[3] - SLACK_PX and py <= t[3] + t[5] + SLACK_PX then
            if not (z and floor.z0 and floor.z1) then return 1 end
            return z >= floor.z0 - SLACK_Z and z <= floor.z1 + SLACK_Z and 2 or 0
        end
    end
end

-- The floor a world point lies on: its index (nil: none) and the candidates (the indices of every floor with a tile
-- under it). Of several the one whose heights fit best, then the shown one, then the first. The shown floor goes only
-- when the same other one wins STREAK times in a row (no flicker in a doorway); who shows the map keeps the count in
-- memo (a table of its own; without one the map's). Third: true when another candidate fits as well as the one told, so
-- that nothing but the order of the data or the floor shown speaks for it.
function F.Pick(tm, x, y, z, shown, memo)
    memo = memo or tm
    local best, rank, cands, fits = nil, -1, {}, {}
    for i, floor in ipairs(tm.floors) do
        local r = fit(floor, x, y, z)
        -- a floor without a picture counts last, but it stays the one the player chose with the arrows
        if r == BARE and i == shown and not floor.trail then r = 2 end
        if r then
            cands[#cands + 1] = i
            fits[r] = (fits[r] or 0) + 1
            if r > rank or r == rank and i == shown then best, rank = i, r end
        end
    end
    if not shown or not tm.floors[shown] or best == shown then
        memo.pickFloor, memo.pickCount = nil, nil
        return best, cands, (fits[rank] or 0) > 1
    end
    if not best then    -- between the tiles: still the shown floor while the point is on it
        local px, py = F.ToFloor(tm.floors[shown], x, y)
        local floor = tm.floors[shown]
        return px and px >= 0 and py >= 0 and px <= floor.w and py <= floor.h and shown or nil, cands
    end
    memo.pickCount = memo.pickFloor == best and memo.pickCount + 1 or 1
    memo.pickFloor = best
    if memo.pickCount < STREAK then return shown, cands end
    memo.pickFloor, memo.pickCount = nil, nil
    return best, cands, fits[rank] > 1
end

-- The rectangle of every floor with a place in the world, the hint of the solver: { minX, minY, maxX, maxY, x, y (its
-- middle), z (the middle of the known heights, nil: unknown) }, or nil when no floor has one.
function F.Bounds(tm)
    local x0, y0, x1, y1, z0, z1 = huge, huge, -huge, -huge, huge, -huge
    for _, floor in ipairs(tm.floors) do
        if floor.s then
            for k = 0, 3 do
                local x, y = F.ToWorld(floor, k % 2 * floor.w, k > 1 and floor.h or 0)
                x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
            end
            if floor.z0 and floor.z1 then z0, z1 = min(z0, floor.z0), max(z1, floor.z1) end
        end
    end
    if x0 > x1 then return nil end
    return { minX = x0, minY = y0, maxX = x1, maxY = y1, x = (x0 + x1) / 2, y = (y0 + y1) / 2,
        z = z0 <= z1 and (z0 + z1) / 2 or nil }
end
end)
