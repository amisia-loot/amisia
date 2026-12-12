-- The simulated camera of the position tests (F-290): what the client's navigation marker would show for a
-- flight master, written apart from Gear/PosSolve.lua (world vectors and geometry, not its formulas), so a
-- slip in the one does not hide in the other. Load it with
--     local sim = dofile(ADDON_DIR .. "/../tests/pos_sim.lua")
-- World: x north, y west, z up, yards. Screen: x right, y UP from the bottom left corner, in pixels.
--
--   sim.Camera(t)             a camera: the player's feet x, y, z; yaw (0 north, growing to the west) and pitch
--                             (down positive) in radians; zoom (yards behind the player's eyes); fov (cvar
--                             cameraFov, degrees), w, h (screen), mark (the marker's size), noise (pixels,
--                             standard deviation; 0 none), seed (of that noise). Missing fields take
--                             sim.DEFAULT's values. Plain fields: change them between two reads to move it.
--   sim.Screen(cam, node)     x, y, kind of the marker's centre over node { xw, yw, zw } as the client holds
--                             it: "free" inside the picture, "side", "top" or "low" held at that edge. cam may be a
--                             plain table with every field of sim.DEFAULT.
--   sim.Sample(cam, node, t)  that reading as the solver's sample { id, x, y, xw, yw, zw, zoom, kind, t }
--   sim.Samples(cam, nodes, t) one sample per node, all at time t (default 0)
--   sim.NODES                 the flight masters: { id, xw, yw, zw, side (1 Alliance, 2 Horde, 3 both), name }
--   sim.NODE[id]              the same by id
--   sim.INSTANCES[key]        { inst, minX, maxX, minY, maxY, z (middle of the height band), spots = { { x, y, z }, ... } }
--                             for ragefire, deadmines, wailing, stratholme: the solver's hint fields and places to stand
--   sim.Pick(place, side, n)  up to n nodes of a side (and the neutral ones) at least 500 yards outside the
--                             place's rectangle, spread over the directions, neighbours in the list far apart
--   sim.Random(seed)          a generator: r() uniform in 0..1, r(sd) normal around 0 (the same numbers for a seed)
--
-- The pinhole camera is certain; how the client holds a marker at the screen's edge is an assumption (the edge
-- rule of the GPL source named in Gear/PosSolve.lua). Tests with held markers prove the arithmetic, not the game.
local sim = {}

sim.DEFAULT = { x = 0, y = 0, z = 0, yaw = 0, pitch = 0.2, zoom = 8, fov = 90, w = 1920, h = 1080, mark = 16, noise = 0, seed = 1 }
sim.EYE = 2        -- yards from the player's feet to the point the camera turns around
local DEG = math.pi / 180

-- Rows as in the client's table TaxiNodes (build 1.60.1.71346): Pos_0, Pos_1, Pos_2, Flags' two side bits.
local ROWS = {
    { 2, -8832.77, 478.623, 109.616, 1, "Stormwind" },
    { 4, -10628.89, 1036.68, 34.06, 1, "Sentinel Hill" },
    { 5, -9429.1, -2231.4, 68.65, 1, "Lakeshire" },
    { 6, -4821.78, -1155.44, 502.21, 1, "Ironforge" },
    { 7, -3792.26, -783.29, 9.06, 1, "Menethil Harbor" },
    { 8, -5421.91, -2930.01, 347.25, 1, "Thelsamar" },
    { 10, 478.86, 1536.59, 131.32, 2, "The Sepulcher" },
    { 11, 1568.62, 267.97, -43.1, 2, "Undercity" },
    { 12, -10515.46, -1261.65, 41.34, 1, "Darkshire" },
    { 13, -0.06, -859.91, 58.83, 2, "Tarren Mill" },
    { 14, -711.48, -515.48, 26.11, 1, "Southshore" },
    { 16, -1240.53, -2515.11, 22.16, 1, "Refuge Pointe" },
    { 17, -916.29, -3496.89, 70.45, 2, "Hammerfall" },
    { 18, -14444.29, 509.62, 26.2, 2, "Booty Bay" },
    { 19, -14473.05, 464.15, 36.43, 1, "Booty Bay" },
    { 20, -12414.18, 146.29, 3.28, 2, "Grom'gol" },
    { 21, -6633.99, -2180.05, 244.14, 2, "Kargath" },
    { 22, -1197.21, 29.71, 176.95, 2, "Thunder Bluff" },
    { 23, 1677.59, -4315.71, 61.17, 2, "Orgrimmar" },
    { 25, -441.8, -2596.08, 96.06, 2, "Crossroads" },
    { 26, 6341.38, 557.68, 16.29, 1, "Auberdine" },
    { 27, 8643.59, 841.05, 23.3, 1, "Rut'theran Village" },
    { 28, 2827.34, -289.24, 107.16, 1, "Astranaar" },
    { 29, 966.57, 1040.32, 104.27, 2, "Sun Rock Retreat" },
    { 30, -5407.71, -2414.3, 90.32, 2, "Freewind Post" },
    { 31, -4491.88, -775.89, -39.52, 1, "Thalanaar" },
    { 32, -3825.37, -4516.58, 10.44, 1, "Theramore" },
    { 33, 2681.13, 1461.68, 232.88, 1, "Stonetalon Peak" },
    { 37, 139.24, 1325.82, 193.5, 1, "Nijel's Point" },
    { 38, -1767.64, 3263.89, 4.94, 2, "Shadowprey Village" },
    { 39, -7223.97, -3734.59, 8.39, 1, "Gadgetzan" },
    { 40, -7048.89, -3780.36, 10.19, 2, "Gadgetzan" },
    { 41, -4373.8, 3338.65, 12.27, 1, "Feathermoon" },
    { 42, -4419.86, 199.31, 25.06, 2, "Camp Mojache" },
    { 43, 283.74, -2002.76, 194.74, 1, "Aerie Peak" },
    { 44, 3661.52, -4390.38, 113.05, 2, "Valormok" },
    { 45, -11112.25, -3435.74, 79.09, 1, "Nethergarde Keep" },
    { 48, 5068.4, -337.22, 367.41, 2, "Bloodvenom Post" },
    { 49, 7458.45, -2487.21, 462.33, 1, "Moonglade" },
    { 52, 6799.24, -4742.44, 701.5, 1, "Everlook" },
    { 53, 6813.06, -4611.12, 710.67, 2, "Everlook" },
    { 55, -3147.39, -2842.18, 34.61, 2, "Brackenwall Village" },
    { 56, -10456.97, -3279.25, 21.35, 2, "Stonard" },
    { 58, 3374.71, 996.97, 5.19, 2, "Zoram'gar Outpost" },
    { 61, 2302.39, -2524.55, 104.4, 2, "Splintertree Post" },
    { 62, 7793.61, -2403.47, 489.32, 1, "Nighthaven" },
    { 63, 7787.72, -2404.1, 489.56, 2, "Nighthaven" },
    { 64, 2721.99, -3880.64, 100.87, 1, "Talrendis Point" },
    { 65, 6205.88, -1949.63, 571.29, 1, "Talonbranch Glade" },
    { 66, 931.32, -1430.11, 64.67, 1, "Chillwind Camp" },
    { 67, 2271.09, -5340.8, 87.11, 1, "Light's Hope Chapel" },
    { 68, 2327.41, -5286.89, 81.78, 2, "Light's Hope Chapel" },
    { 69, 7470.39, -2123.38, 492.34, 2, "Moonglade" },
    { 70, -7504.03, -2187.54, 165.53, 2, "Flame Crest" },
    { 71, -8364.61, -2738.35, 185.46, 1, "Morgan's Vigil" },
    { 72, -6811.39, 836.74, 49.81, 2, "Cenarion Hold" },
    { 73, -6761.83, 772.03, 88.91, 1, "Cenarion Hold" },
    { 74, -6552.59, -1168.27, 309.31, 1, "Thorium Point" },
    { 75, -6554.93, -1100.05, 309.57, 2, "Thorium Point" },
    { 76, -635.26, -4720.5, 5.38, 2, "Revantusk Village" },
    { 77, -2380.67, -1882.67, 95.85, 2, "Camp Taurajo" },
    { 79, -6113.82, -1142.7, -187.63, 3, "Marshal's Refuge" },
    { 80, -894.59, -3773.01, 11.48, 3, "Ratchet" },
    { 84, 2998.71, -3050.1, 117.19, 3, "Plaguewood Tower" },
    { 85, 3109.31, -4285.13, 109.45, 3, "Northpass Tower" },
    { 86, 2499.23, -4742.85, 93.5, 3, "Eastwall Tower" },
    { 87, 1857.56, -3658.47, 143.73, 3, "Crown Guard Tower" },
    { 559, 5283.19, -3306.7, 1658.93, 3, "Summit of Eternity" },
    { 3203, -7923.74, -4782.96, 21.5817, 2, "Rog'mar" },
    { 3242, 4393.52, -2836.35, 1108.13, 3, "Tainted Foothills" },
    { 3276, -9104.1, -4830.47, 23.1903, 1, "Farholde Keep" },
}
sim.NODES, sim.NODE = {}, {}
for i, r in ipairs(ROWS) do
    local node = { id = r[1], xw = r[2], yw = r[3], zw = r[4], side = r[5], name = r[6] }
    sim.NODES[i], sim.NODE[node.id] = node, node
end

-- The floors' world rectangles and heights (Data/DungeonMaps.lua's source) and two places in each.
sim.INSTANCES = {
    ragefire = { inst = 389, minX = -440.0, maxX = 127.0, minY = -132.6, maxY = 299.4, z = -3,
        spots = { { 0.8, -8.2, -15 }, { -147.5, 38.7, -28 } } },
    deadmines = { inst = 36, minX = -341.4, maxX = 21.1, minY = -898.4, maxY = -335.8, z = 47,
        spots = { { -14.6, -385.5, 62 }, { -69.3, -850.0, 40 } } },
    wailing = { inst = 43, minX = -413.0, maxX = 211.5, minY = -393.6, maxY = 562.4, z = -31,
        spots = { { -158.5, 131.6, -72 }, { -283.6, -310.9, -60 } } },
    stratholme = { inst = 329, minX = 3367.1, maxX = 4138.6, minY = -3799.8, maxY = -2904.3, z = 169,
        spots = { { 3395.0, -3380.0, 143 }, { 3663.3, -3619.0, 138 } } },
}

function sim.Random(seed)
    local state, spare = (seed or 1) % 2147483647, nil
    if state <= 0 then state = 12345 end
    local function uniform()
        state = (state * 16807) % 2147483647
        return state / 2147483647
    end
    for _ = 1, 5 do uniform() end
    return function(sd)
        if not sd then return uniform() end
        if spare then
            local v = spare
            spare = nil
            return v * sd
        end
        local len, turn = math.sqrt(-2 * math.log(uniform())), 2 * math.pi * uniform()
        spare = len * math.sin(turn)
        return len * math.cos(turn) * sd
    end
end

function sim.Camera(t)
    local cam = {}
    for k, v in pairs(sim.DEFAULT) do cam[k] = v end
    for k, v in pairs(t or {}) do cam[k] = v end
    return cam
end

local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b)
    return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
end

-- The camera's axes as world vectors: where it looks, its right, its up.
local function axes(cam)
    local look = { math.cos(cam.pitch) * math.cos(cam.yaw), math.cos(cam.pitch) * math.sin(cam.yaw), -math.sin(cam.pitch) }
    local right = { math.cos(cam.yaw - math.pi / 2), math.sin(cam.yaw - math.pi / 2), 0 }
    return look, right, cross(right, look)
end

-- v turned around the world's vertical by a (towards the west when positive).
local function turned(v, a)
    return { v[1] * math.cos(a) - v[2] * math.sin(a), v[1] * math.sin(a) + v[2] * math.cos(a), v[3] }
end

local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, lo, hi) return v < lo and lo or v > hi and hi or v end

local function place(cam, node)
    local look, right, up = axes(cam)
    local to = { node.xw - cam.x + look[1] * cam.zoom, node.yw - cam.y + look[2] * cam.zoom,
        node.zw - (cam.z + sim.EYE) + look[3] * cam.zoom }
    local midX, midY, half = cam.w / 2, cam.h / 2, cam.mark / 2
    -- the picture plane lies so far away that 0.6 of the field of view fills the height
    local plane = midY / math.tan(0.6 * cam.fov * DEG / 2)
    local function picture(v)
        local far = math.max(math.abs(dot(v, look)), 1e-6)
        return midX + plane * dot(v, right) / far, midY + plane * dot(v, up) / far
    end
    local x, y = picture(to)
    -- over or under the picture: where the line to the point half a marker past the middle meets the edge
    local edge = y < half and half or y > cam.h - half and cam.h - half or nil
    if edge then
        local aimY = y < half and midY + half or midY - half
        x, y = lerp(x, midX, (edge - y) / (aimY - y)), edge
    end
    x = clamp(x, half, cam.w - half)

    -- beside and behind: the angle off the look direction, seen from the camera's top
    local off = math.atan2(math.abs(dot(to, right)), dot(to, look))
    local hand = dot(to, right) < 0 and -1 or 1
    local wide = 0.6 * cam.fov / 2 * cam.w / cam.h      -- degrees from the middle to the side, about
    local leaves, gone, melt = (wide - 10) * DEG, (160 - wide) * DEG, 5 * DEG
    if off > leaves then
        local border = midX + hand * (midX - half)
        if off >= gone then
            x, y = border, half
        else
            -- the height it had where it left the picture, sinking to the bottom on its way round
            local _, high = picture(turned(to, hand * (off - leaves)))
            high = clamp(high + half, cam.mark, cam.h - cam.mark)
            high = lerp(high, cam.mark, math.min((off - leaves) / (gone - leaves), 1)) - half
            local t = math.min((off - leaves) / (20 * DEG), 1)
            x, y = lerp(x, border, t), lerp(y, high, t)
        end
    end
    -- behind: along the bottom edge, straight behind in the middle
    local from = gone - melt
    if off > from then
        local share = hand * (math.pi - off) / (math.pi - from)
        local t = off < gone and (off - from) / melt or 1
        x, y = lerp(x, midX + share * (midX - half), t), lerp(y, half, t * t)
    end
    return x, y
end

function sim.Screen(cam, node)
    local x, y = place(cam, node)
    local lo, hiX, hiY = cam.mark / 2, cam.w - cam.mark / 2, cam.h - cam.mark / 2
    if (cam.noise or 0) > 0 then
        if cam.noiseSeed ~= cam.seed then cam.noiseSeed, cam.random = cam.seed, sim.Random(cam.seed) end
        -- an edge holds the marker exactly: noise only where it can move
        local dx, dy = cam.random(cam.noise), cam.random(cam.noise)
        if x > lo + 1e-6 and x < hiX - 1e-6 then x = clamp(x + dx, lo, hiX) end
        if y > lo + 1e-6 and y < hiY - 1e-6 then y = clamp(y + dy, lo, hiY) end
    end
    local near = 0.75       -- pixels from the edge that still count as held
    local kind = "free"
    if math.min(x - lo, hiX - x) <= near then kind = "side"
    elseif hiY - y <= near then kind = "top"
    elseif y - lo <= near then kind = "low" end
    return x, y, kind
end

function sim.Sample(cam, node, t)
    local x, y, kind = sim.Screen(cam, node)
    return { id = node.id, x = x, y = y, xw = node.xw, yw = node.yw, zw = node.zw, zoom = cam.zoom, kind = kind, t = t or 0 }
end

function sim.Samples(cam, nodes, t)
    local out = {}
    for i, node in ipairs(nodes) do out[i] = sim.Sample(cam, node, t) end
    return out
end

function sim.Pick(p, side, n)
    local midX, midY = (p.minX + p.maxX) / 2, (p.minY + p.maxY) / 2
    local list = {}
    for _, node in ipairs(sim.NODES) do
        local dx = math.max(p.minX - node.xw, node.xw - p.maxX, 0)
        local dy = math.max(p.minY - node.yw, node.yw - p.maxY, 0)
        if (node.side == side or node.side == 3) and math.sqrt(dx * dx + dy * dy) >= 500 then
            list[#list + 1] = node
        end
    end
    local function bearing(node) return math.atan2(node.yw - midY, node.xw - midX) end
    table.sort(list, function(a, b)
        local ba, bb = bearing(a), bearing(b)
        if ba ~= bb then return ba < bb end
        return a.id < b.id
    end)
    n = math.min(n or 24, #list)
    local ring, out = {}, {}
    for i = 1, n do ring[i] = list[math.floor((i - 1) * #list / n) + 1] end
    -- every fifth or so around the ring, each once
    local step = math.max(1, math.floor(n / 5))
    for first = 1, step do
        for i = first, n, step do out[#out + 1] = ring[i] end
    end
    return out
end

return sim
