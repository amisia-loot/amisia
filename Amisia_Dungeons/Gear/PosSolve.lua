-- Where the player stands, from the screen points of the client's navigation marker (ns.PosSolve, F-290, D-218).
-- Adapted from ForeverDungeonRoutes 1.7.0, Projection.lua, Copyright (c) 2026 Checkov23, licensed
-- GPL-3.0-or-later (Amisia: GPL-3.0, LICENSE); see LICENSES/THIRD-PARTY.md. Changed for Amisia (2026-12): the
-- camera, the rule for markers held at the screen's edge and the least squares fit are that file's; the screen's
-- measures come in as numbers (no client call), the tables are reused, and new are the search for a first place,
-- the check for a second place that fits as well, the uncertainty (S.Radius) and the rules a solution must meet.
--
-- Pure arithmetic: Gear/PosTrack.lua reads the client, this file only counts. World: x north, y west, z up, in
-- yards; yaw 0 looks north and grows to the west, pitch grows downwards. Screen: from the bottom left corner, y up.
--   q       { x, y, z, yaw, pitch }: the player's feet and the camera's direction. The camera stands zoom yards
--           behind the point EYE yards over the feet.
--   sample  { id, x, y, xw, yw, zw, zoom, kind, t }: the marker's centre over a place of known coordinates
--   hint    { minX, minY, maxX, maxY, x, y, z }: the instance's rectangle; x, y (its middle) and z may be missing
--   prev    the last fix (x, y, z, yaw, pitch), or nil
--   opts    { edges (default true: held markers count), maxRms 2, maxRmsEdge 1, minFree 4, minEdge 8, maxRadius 8 }
--   fix     { x, y, z, yaw, pitch, rms, n, free, r }
-- A solution with minFree free markers needs MIN_SAMPLES markers and maxRms, one with fewer needs minEdge markers
-- and maxRmsEdge; both need r <= maxRadius. Anything doubtful is nil and a word why: "few" (markers), "none" (no
-- place fits), "rms", "radius", "ambiguous" (two places fit).
local ADDON, ns = ...
ns.Load(function()
local S = {}
ns.PosSolve = S

local abs, sqrt, min, max, huge = math.abs, math.sqrt, math.min, math.max, math.huge
local sin, cos, atan2 = math.sin, math.cos, math.atan2
local PI, rad = math.pi, math.rad

local EYE = 2               -- yards: the point the camera looks at over the player's feet
local MIN_SAMPLES = 6
local HELD = 0.75           -- pixels from the edge that still count as held there
local CAP = 200             -- a residual beyond this many pixels says no more than one of this size
local STEEP = rad(85)       -- no solution looks more steeply
local AROUND = 100          -- yards a solution may lie outside the hint's rectangle
local TALL = 1600           -- and over or under its height
local NEAR = 30             -- yards from prev within which prev itself settles which of two places it is
local NOISE, DOUBT = 0.2, 4 -- the uncertainty counts this many more readings with a rest of NOISE pixels
local SURE = 2              -- and is this many standard deviations: about 19 of 20 places lie within it
local ROUNDS = 14           -- of one fit
local SEEDS = 6             -- directions a search fits from
local APART = 10            -- yards: two solutions farther apart are two places
local RIVAL, RIVAL_PX = 3, 0.5   -- a second place with at most this many times the rest of the first, or this rest
local PULSE = 40            -- markers computed between two looks at the clock
local PULSES = 8            -- pulses per S.Step without a clock

-- The clock of S.Step in milliseconds; a test sets its own. nil: the client's, else pulses are counted.
S.clock = nil

local function wrap(a) return (a + PI) % (2 * PI) - PI end

-- A number that is one (not NaN, not infinite).
local function real(v) return type(v) == "number" and v == v and v < huge and v > -huge end

-- The screen: w, h its size, fov the cvar cameraFov in degrees, mark the marker's size, all in the marker's units.
function S.Geometry(w, h, fov, mark)
    if not (real(w) and real(h) and real(fov) and real(mark)) then return nil end
    if w <= 0 or h <= 0 or fov <= 0 or fov >= 300 or mark < 0 or mark >= min(w, h) then return nil end
    local angle = rad(fov)
    local g = { w = w, h = h, cx = w / 2, cy = h / 2, mark = mark, half = mark / 2, fov = fov }
    g.focal = h / 2 / math.tan(0.3 * angle)
    -- the edge rule, by the angle off the look direction: from front on the marker moves to the side edge (over
    -- pull) and sinks, at back it has reached the bottom and wanders along it to the middle (over blend before)
    g.front = 0.3 * angle * w / h - rad(10)
    g.back = rad(160) - 0.3 * angle * w / h
    g.blend, g.pull = rad(5), rad(20)
    g.sideSpan = g.back - g.front
    g.blendStart = g.back - g.blend
    g.blendSpan = PI - g.blendStart
    return g
end

function S.Kind(x, y, g)
    local e = g.half + HELD
    if x <= e or x >= g.w - e then return "side" end
    if y >= g.h - e then return "top" end
    if y <= e then return "low" end
    return "free"
end

-- The camera of q with its sines, into v (a reused table).
local function look(v, x, y, z, yaw, pitch)
    v.x, v.y, v.z = x, y, z + EYE
    v.cy, v.sy, v.cp, v.sp = cos(yaw), sin(yaw), cos(pitch), sin(pitch)
end

local function project(v, s, g)
    local cy, sy, cp, sp = v.cy, v.sy, v.cp, v.sp
    local zoom, focal, half, cx = s.zoom or 0, g.focal, g.half, g.cx
    local dx = s.xw - v.x + cp * cy * zoom
    local dy = s.yw - v.y + cp * sy * zoom
    local dz = s.zw - v.z - sp * zoom
    local level = dx * cy + dy * sy
    local right = dx * sy - dy * cy
    local ahead = level * cp - dz * sp
    local depth = max(abs(ahead), 1e-6)
    local px = cx + right * focal / depth
    local py = g.cy + (level * sp + dz * cp) * focal / depth
    local topLine = g.h - half
    if py < half then
        px = px + (cx - px) * (half - py) / (g.cy + half - py)
        py = half
    elseif py > topLine then
        px = px + (cx - px) * (topLine - py) / (g.cy - half - py)
        py = topLine
    end
    px = max(half, min(g.w - half, px))

    local side, across = 1, right
    if right < 0 then side, across = -1, -right end
    local round = atan2(across, ahead)
    if round > g.front then
        local edgeX = cx + side * (cx - half)
        if round < g.back then
            -- the height it had when it left the picture, sinking on the way round
            local beyond = round - g.front
            local level2 = cos(beyond) * level + sin(beyond) * across
            local depth2 = abs(level2 * cp - dz * sp)
            local top = g.h - g.mark
            if depth2 > 1e-6 then top = min(top, g.cy + (level2 * sp + dz * cp) * focal / depth2 + half) end
            top = max(g.mark, top)
            top = top - (top - g.mark) * min(beyond / g.sideSpan, 1)
            local pull = min(beyond / g.pull, 1)
            px = px + (edgeX - px) * pull
            py = py + (top - half - py) * pull
        else
            px, py = edgeX, half
        end
    end
    if round > g.blendStart then
        local target = cx + (1 - (round - g.blendStart) / g.blendSpan) * side * (cx - half)
        local pull = round < g.back and (round - g.blendStart) / g.blend or 1
        px = px + (target - px) * pull
        py = py + (half - py) * pull * pull
    end
    return px, py
end

local scratch = {}
function S.Project(q, sample, g)
    look(scratch, q[1], q[2], q[3], q[4], q[5])
    return project(scratch, sample, g)
end

-- One solution's tables. Two searches may run side by side, so each takes its own set and gives it back.
local pool = {}
local function borrow()
    local ws = table.remove(pool)
    if ws then return ws end
    ws = { view = {}, r = {}, t = {}, u = {}, J = {}, A = {}, b = {}, M = {}, step = {}, try = {}, use = {}, seeds = {}, found = {} }
    for i = 1, 5 do ws.J[i], ws.A[i], ws.M[i] = {}, {}, {} end
    return ws
end
local function giveBack(ws)
    ws.async = nil
    if #pool < 3 then pool[#pool + 1] = ws end
end

-- n markers were computed: a search in a coroutine pauses now and then.
local function worked(ws, n)
    ws.work = ws.work + n
    if ws.work >= PULSE then
        ws.work = 0
        if ws.async then coroutine.yield() end
    end
end

-- Solves the n equations M (rows with the right side in column n + 1) into out; false when a
-- pivot is no more than least (1e-12).
local function gauss(M, n, out, least)
    for col = 1, n do
        local pivot = col
        for row = col + 1, n do
            if abs(M[row][col]) > abs(M[pivot][col]) then pivot = row end
        end
        M[col], M[pivot] = M[pivot], M[col]
        local top = M[col]
        if not (abs(top[col]) > (least or 1e-12)) then return false end   -- luacheck: ignore 581 (NaN)
        for row = col + 1, n do
            local m = M[row]
            local f = m[col] / top[col]
            for k = col, n + 1 do m[k] = m[k] - f * top[k] end
        end
    end
    for row = n, 1, -1 do
        local m = M[row]
        local v = m[n + 1]
        for k = row + 1, n do v = v - m[k] * out[k] end
        out[row] = v / m[row]
    end
    return true
end

-- The pixels each marker of use lies off under q, into out; with a prior also how far q is from that place.
-- Returns the count and the capped sum of squares.
local function residuals(ws, x, y, z, yaw, pitch, use, g, prior, out)
    local v, n, sum = ws.view, 0, 0
    look(v, x, y, z, yaw, pitch)
    for i = 1, #use do
        local s = use[i]
        local px, py = project(v, s, g)
        px, py = px - s.x, py - s.y
        out[n + 1], out[n + 2] = px, py
        n = n + 2
        sum = sum + min(px * px, CAP * CAP) + min(py * py, CAP * CAP)
    end
    if prior then
        local a, b, c = (x - prior.x) * 0.05, (y - prior.y) * 0.05, (z - prior.z) * 0.01
        out[n + 1], out[n + 2], out[n + 3] = a, b, c
        n, sum = n + 3, sum + a * a + b * b + c * c
    end
    worked(ws, #use)
    return n, sum
end

-- The residuals with the unknown k of q moved by d.
local function moved(ws, q, k, d, use, g, prior, out)
    return (residuals(ws, q[1] + (k == 1 and d or 0), q[2] + (k == 2 and d or 0), q[3] + (k == 3 and d or 0),
        q[4] + (k == 4 and d or 0), q[5] + (k == 5 and d or 0), use, g, prior, out))
end

-- The slopes of every residual into ws.J (a column per unknown): from r, the residuals at q, or to both sides
-- (r nil), which is exact enough to tell a direction without any slope from one with little.
local function slopes(ws, q, use, g, prior, r)
    local t, u = ws.t, ws.u
    for k = 1, 5 do
        local d, col = k <= 3 and 0.5 or 1e-4, ws.J[k]
        local n = moved(ws, q, k, d, use, g, prior, t)
        if r then
            for i = 1, n do col[i] = (t[i] - r[i]) / d end
        else
            moved(ws, q, k, -d, use, g, prior, u)
            for i = 1, n do col[i] = (t[i] - u[i]) / (2 * d) end
        end
    end
end

-- ws.A = J^T J and ws.b = J^T r over the n residuals, those beyond the cap left out.
local function normal(ws, r, n)
    local J, A, b = ws.J, ws.A, ws.b
    for i = 1, 5 do
        local ci, row = J[i], A[i]
        local v = 0
        for k = 1, n do if abs(r[k]) < CAP then v = v + ci[k] * r[k] end end
        b[i] = v
        for j = i, 5 do
            local cj, a = J[j], 0
            for k = 1, n do if abs(r[k]) < CAP then a = a + ci[k] * cj[k] end end
            row[j], A[j][i] = a, a
        end
    end
end

-- Moves q to the nearest place that fits (Levenberg-Marquardt), in place; returns the capped sum of squares.
local function refine(ws, q, use, g, prior)
    local r, try, step, M, A, b = ws.r, ws.try, ws.step, ws.M, ws.A, ws.b
    local lambda = 0.01
    local n, sum = residuals(ws, q[1], q[2], q[3], q[4], q[5], use, g, prior, r)
    for _ = 1, ROUNDS do
        slopes(ws, q, use, g, prior, r)
        normal(ws, r, n)
        local before, better = sum, false
        for _ = 1, 6 do
            for i = 1, 5 do
                local m, a = M[i], A[i]
                for j = 1, 5 do m[j] = a[j] end
                m[i] = a[i] + lambda * (a[i] + 1e-3)
                m[6] = b[i]
            end
            if gauss(M, 5, step) then
                for i = 1, 5 do try[i] = q[i] - step[i] end
                try[4] = wrap(try[4])
                try[5] = max(rad(-89), min(rad(89), try[5]))
                local _, s = residuals(ws, try[1], try[2], try[3], try[4], try[5], use, g, prior, ws.t)
                if s < sum then
                    for i = 1, 5 do q[i] = try[i] end
                    sum, better = s, true
                    lambda = max(1e-7, lambda / 5)
                    break
                end
            end
            lambda = lambda * 10
        end
        if not better then break end
        n = residuals(ws, q[1], q[2], q[3], q[4], q[5], use, g, prior, r)
        if sum < 1e-8 or before - sum < 1e-4 * before then break end
    end
    return sum
end

-- How sure q is: the root mean square rest per reading that can move at all (a held marker's fixed coordinate
-- always fits and would only flatter), and the uncertainty in the plane: SURE times the largest standard deviation,
-- the covariance being (J^T J)^-1 times the mean square rest. A handful of readings may fit well by chance, so the
-- rest is averaged with DOUBT readings of NOISE pixels; that mean square is the third value.
local function judge(ws, q, use, g)
    local r = ws.r
    local n = residuals(ws, q[1], q[2], q[3], q[4], q[5], use, g, nil, r)
    slopes(ws, q, use, g, nil, nil)
    local J, count, sum = ws.J, 0, 0
    for k = 1, n do
        sum = sum + r[k] * r[k]
        -- a turn of the camera moves every reading that is not held
        if abs(J[4][k]) > 1 or abs(J[5][k]) > 1 then count = count + 1 end
    end
    if count <= 5 then return huge, huge end
    local rms, var = sqrt(sum / count), (sum + DOUBT * NOISE * NOISE) / (count - 5 + DOUBT)
    normal(ws, r, n)
    local A, M, out = ws.A, ws.M, ws.step
    -- each unknown in its own measure, so that a direction the markers say nothing about shows as a zero pivot
    -- (every marker held: the place may slide along the camera's up axis without moving any)
    local xx, xy, yy
    local scale = ws.t
    for i = 1, 5 do scale[i] = 1 / sqrt(max(A[i][i], 1e-12)) end
    for side = 1, 2 do
        for i = 1, 5 do
            for j = 1, 5 do M[i][j] = A[i][j] * scale[i] * scale[j] end
            M[i][6] = i == side and 1 or 0
        end
        if not gauss(M, 5, out, 1e-9) then return rms, huge end
        if side == 1 then xx, xy = out[1] * scale[1] * scale[1], out[2] * scale[1] * scale[2]
        else yy = out[2] * scale[2] * scale[2] end
    end
    local mid, half = (xx + yy) / 2, sqrt((xx - yy) * (xx - yy) / 4 + xy * xy)
    local top = (mid + half) * var
    if not (xx > 0 and yy > 0 and top >= 0 and top < huge) then return rms, huge end
    return rms, SURE * sqrt(top), var
end

-- Whether s has every number the arithmetic needs.
local function usable(s)
    return type(s) == "table" and real(s.x) and real(s.y) and real(s.xw) and real(s.yw) and real(s.zw)
        and (s.zoom == nil or real(s.zoom))
end

-- The markers that count into ws.use; returns how many were readable and how many of them are free.
local function take(ws, samples, g, edges)
    local use, seen, free = ws.use, 0, 0
    for i = #use, 1, -1 do use[i] = nil end
    for i = 1, #samples do
        local s = samples[i]
        if usable(s) then
            seen = seen + 1
            local isFree = (s.kind or S.Kind(s.x, s.y, g)) == "free"
            if isFree then free = free + 1 end
            if isFree or edges then use[#use + 1] = s end
        end
    end
    return seen, free
end

function S.Radius(fix, samples, g)
    if not (fix and samples and g) then return huge end
    local ws = borrow()
    ws.work, ws.async = 0, nil
    take(ws, samples, g, true)
    local _, r = judge(ws, { fix.x, fix.y, fix.z, fix.yaw, fix.pitch }, ws.use, g)
    giveBack(ws)
    return r
end

local function within(q, hint)
    for i = 1, 5 do if not real(q[i]) then return false end end
    if abs(q[5]) >= STEEP then return false end
    if not hint then return true end
    return (not hint.minX or q[1] >= hint.minX - AROUND and q[1] <= hint.maxX + AROUND)
        and (not hint.minY or q[2] >= hint.minY - AROUND and q[2] <= hint.maxY + AROUND)
        and abs(q[3] - (hint.z or 0)) <= TALL
end

-- The directions that fit best from the place x, y, z, best first and none beside another, into ws.seeds.
local function directions(ws, x, y, z, use, g, pitch, want)
    local v, seeds, all = ws.view, ws.seeds, {}
    for i = #seeds, 1, -1 do seeds[i] = nil end
    local low, high = rad(-20), rad(80)
    if pitch then low, high = max(low, pitch - rad(20)), min(high, pitch + rad(20)) end
    for p = low, high + 1e-6, rad(10) do
        for turn = 0, 23 do
            local yaw, score = wrap(turn * rad(15)), 0
            look(v, x, y, z, yaw, p)
            for i = 1, #use do
                local px, py = project(v, use[i], g)
                score = score + min(abs(px - use[i].x), g.cx) + min(abs(py - use[i].y), g.cy)
            end
            all[#all + 1] = { x, y, z, yaw, p, score = score }
            worked(ws, #use)
        end
    end
    table.sort(all, function(a, b) return a.score < b.score end)
    for i = 1, #all do
        local q, fresh = all[i], true
        for k = 1, #seeds do
            if abs(wrap(q[4] - seeds[k][4])) < rad(20) and abs(q[5] - seeds[k][5]) < rad(15) then fresh = false end
        end
        if fresh then seeds[#seeds + 1] = q end
        if #seeds >= want then break end
    end
    return seeds
end

local function solveNow(ws, samples, g, hint, prev, opts)
    opts = opts or {}
    if type(samples) ~= "table" or not g then return nil, "few" end
    local seen, free = take(ws, samples, g, opts.edges ~= false)
    local use = ws.use
    local enough = free >= (opts.minFree or 4)
    if seen < MIN_SAMPLES or not enough and #use < (opts.minEdge or 8) then return nil, "few" end
    local maxRms = enough and (opts.maxRms or 2) or (opts.maxRmsEdge or 1)
    local maxRadius = opts.maxRadius or 8

    -- Whether the place can slide maxRadius along the camera's up axis and fit all the same: held markers say
    -- nothing about that axis as long as each stays at its edge, which the slopes at q alone may not show.
    local function slides(q, var)
        local sp, cp = sin(q[5]), cos(q[5])
        local d = (maxRadius + 2) / max(abs(sp), 1e-6)
        if d > 60 then return false end
        local _, here = residuals(ws, q[1], q[2], q[3], q[4], q[5], use, g, nil, ws.t)
        for way = -1, 1, 2 do
            local x, y, z = q[1] + way * d * sp * cos(q[4]), q[2] + way * d * sp * sin(q[4]), q[3] + way * d * cp
            local _, sum = residuals(ws, x, y, z, q[4], q[5], use, g, nil, ws.t)
            if sum - here <= 6 * var then return true end
        end
        return false
    end

    -- q as a fix, or nil and why not
    local function accept(q)
        if not within(q, hint) then return nil, "none" end
        local rms, r, var = judge(ws, q, use, g)
        if not (rms <= maxRms) then return nil, "rms" end   -- luacheck: ignore 581 (NaN)
        if not (r <= maxRadius) then return nil, "radius" end   -- luacheck: ignore 581 (NaN)
        if not enough and slides(q, var) then return nil, "radius" end
        return { x = q[1], y = q[2], z = q[3], yaw = wrap(q[4]), pitch = q[5], rms = rms, n = #use, free = free, r = r }
    end

    -- from the last fix: the player walked a little, the camera may have turned
    if prev and real(prev.x) and real(prev.y) and real(prev.z) and real(prev.yaw) and real(prev.pitch) then
        local function warm(q)
            refine(ws, q, use, g, prev)
            refine(ws, q, use, g)
            local dx, dy = q[1] - prev.x, q[2] - prev.y
            if dx * dx + dy * dy <= NEAR * NEAR then return accept(q) end
        end
        local fix = warm({ prev.x, prev.y, prev.z, prev.yaw, prev.pitch })
        if fix then return fix end
        local seeds = directions(ws, prev.x, prev.y, prev.z, use, g, prev.pitch, 2)
        for i = 1, #seeds do
            fix = warm(seeds[i])
            if fix then return fix end
        end
    end

    -- from nothing: every direction from the middle of the instance, then the fits compared
    if not (hint and hint.minX and hint.maxX and hint.minY and hint.maxY) then return nil, "none" end
    local found = ws.found
    for i = #found, 1, -1 do found[i] = nil end
    local function fit(q)
        local sum = refine(ws, q, use, g)
        if within(q, hint) then
            q.sum = sum
            found[#found + 1] = q
        end
    end
    local midX, midY = hint.x or (hint.minX + hint.maxX) / 2, hint.y or (hint.minY + hint.maxY) / 2
    local z = hint.z or 0
    local seeds = directions(ws, midX, midY, z, use, g, nil, SEEDS)
    local yaw, pitch = seeds[1][4], seeds[1][5]
    for i = 1, #seeds do fit(seeds[i]) end
    -- and from the four quarters with the best direction: a place in a far corner, or a second one
    local qx, qy = (hint.maxX - hint.minX) / 4, (hint.maxY - hint.minY) / 4
    for i = 0, 3 do
        fit({ midX + (i < 2 and -qx or qx), midY + (i % 2 == 0 and -qy or qy), z, yaw, pitch })
    end
    if #found == 0 then return nil, "none" end
    local function bySum(a, b) return a.sum < b.sum end
    table.sort(found, bySum)
    -- and from the best place pushed along the camera's up axis, where held markers hide a second one best
    local top = found[1]
    local sp, cp = sin(top[5]), cos(top[5])
    for way = -60, 60, 40 do
        fit({ top[1] + way * sp * cos(top[4]), top[2] + way * sp * sin(top[4]), top[3] + way * cp, top[4], top[5] })
    end
    table.sort(found, bySum)
    local fix, why = accept(found[1])
    if not fix then return nil, why end
    local apart = max(APART, 3 * fix.r)
    for i = 2, #found do
        local q = found[i]
        local dx, dy = q[1] - fix.x, q[2] - fix.y
        if dx * dx + dy * dy > apart * apart then
            local rms = judge(ws, q, use, g)
            if rms <= max(RIVAL * fix.rms, RIVAL_PX) then return nil, "ambiguous" end
        end
    end
    return fix
end

-- The place the samples show, now (without a pause): fix, or nil and why.
function S.Solve(samples, g, hint, prev, opts)
    local ws = borrow()
    ws.work, ws.async = 0, nil
    local fix, why = solveNow(ws, samples, g, hint, prev, opts)
    giveBack(ws)
    return fix, why
end

-- The same spread over frames: S.Step(job) until it says done. The samples list must not change meanwhile.
function S.Start(samples, g, hint, prev, opts)
    local ws = borrow()
    ws.work, ws.async = 0, true
    return {
        n = type(samples) == "table" and #samples or 0, pulses = 0, ws = ws,
        thread = coroutine.create(function() return solveNow(ws, samples, g, hint, prev, opts) end),
    }
end

-- Counts for about budgetMs milliseconds (1.5). Returns the fix or nil, whether the search is over, and why
-- there is none (job.error holds the text of an error of the arithmetic: "error").
function S.Step(job, budgetMs)
    if not job then return nil, true end
    if job.done then return job.fix, true, job.why end
    local clock = S.clock or _G.debugprofilestop
    local budget, started, pulses = budgetMs or 1.5, clock and clock(), 0
    while true do
        local ok, fix, why = coroutine.resume(job.thread)
        job.pulses, pulses = job.pulses + 1, pulses + 1
        if not ok then
            job.done, job.error, job.why = true, tostring(fix), "error"
        elseif coroutine.status(job.thread) == "dead" then
            job.done, job.fix, job.why = true, fix, why
            giveBack(job.ws)
        end
        if job.done then
            job.thread, job.ws = nil, nil
            return job.fix, true, job.why
        end
        if clock then
            if clock() - started >= budget then return nil, false end
        elseif pulses >= PULSES then
            return nil, false
        end
    end
end

-- An angle brought into -pi .. pi.
S.Wrap = wrap
end)
