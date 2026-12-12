-- The position from the navigation marker's screen points (Gear/PosSolve.lua, F-290), against the camera of
-- tests/pos_sim.lua, which is written apart: accuracy in four dungeons for both sides, flat and steep cameras, and
-- above all no wrong place: too few markers, a turning camera, two places that fit, unreadable numbers give none.
-- The file needs nothing of the client or the addon, so the tests load it alone.
local sim = dofile(ADDON_DIR .. "/../tests/pos_sim.lua")
local own = { Load = function(fn) fn() end }
assert(loadfile(ADDON_DIR .. "/../Amisia_Dungeons/Gear/PosSolve.lua"))("Amisia_Dungeons", own)
local S = own.PosSolve
local rad = math.rad
local KEYS = { "ragefire", "deadmines", "wailing", "stratholme" }

local function geometry(cam) return S.Geometry(cam.w, cam.h, cam.fov, cam.mark) end
local function away(fix, cam) return math.sqrt((fix.x - cam.x) ^ 2 + (fix.y - cam.y) ^ 2) end
-- n markers of a place seen by the camera with the fields t from its spot
local function scene(key, spot, side, n, t)
    local I = sim.INSTANCES[key]
    local s = I.spots[spot]
    t.x, t.y, t.z = s[1], s[2], s[3]
    local cam, nodes = sim.Camera(t), {}
    for i, node in ipairs(sim.Pick(I, side, 24)) do if i <= n then nodes[i] = node end end
    return cam, nodes, I
end

-- the solver's camera is the simulation's, on usual and odd screens, for every kind of marker
do
    local r, kinds = sim.Random(3), {}
    local screens = { { 1920, 1080 }, { 1024, 768 }, { 2560, 1080 }, { 5120, 1440 } }
    for i = 1, 4000 do
        local size = screens[i % 4 + 1]
        local cam = sim.Camera({ x = r() * 400, y = r() * 400, z = r() * 100, yaw = r() * 2 * math.pi, pitch = r() * 1.6 - 0.3,
            zoom = r() * 30, w = size[1], h = size[2], fov = 50 + r() * 50 })
        local g, s = geometry(cam), sim.Sample(cam, sim.NODES[i % #sim.NODES + 1])
        local x, y = S.Project({ cam.x, cam.y, cam.z, cam.yaw, cam.pitch }, s, g)
        assert(math.abs(x - s.x) < 1e-6 and math.abs(y - s.y) < 1e-6, "the same point on the screen, case " .. i)
        assert(S.Kind(s.x, s.y, g) == s.kind, "the same kind, case " .. i)
        kinds[s.kind] = (kinds[s.kind] or 0) + 1
    end
    for _, k in ipairs({ "free", "side", "top", "low" }) do assert((kinds[k] or 0) > 50, "seen often enough: " .. k) end
end

-- Places, sides and directions all around: the errors sorted, the number of scenes, the fixes given.
local function survey(pitches, n, noise)
    local errors, total = {}, 0
    for k, key in ipairs(KEYS) do
        for side = 1, 2 do
            for _, pitch in ipairs(pitches) do
                for turn = side * 60, side * 60 + 240, 120 do
                    total = total + 1
                    local cam, nodes, I = scene(key, (turn / 120 + k) % 2 < 1 and 1 or 2, side, n,
                        { yaw = rad(turn + 7 * k), pitch = rad(pitch), noise = noise, seed = total })
                    local fix = S.Solve(sim.Samples(cam, nodes), geometry(cam), I)
                    if fix then
                        errors[#errors + 1] = away(fix, cam)
                        assert(fix.n == n and fix.r <= 8 and fix.rms <= 2, "a fix says how good it is")
                        assert(noise > 0 or math.abs(S.Wrap(fix.yaw - cam.yaw)) < rad(0.1), "and where the camera looks")
                    end
                end
            end
        end
    end
    table.sort(errors)
    return errors, total
end
local function median(list) return list[math.ceil(#list / 2)] end

-- without noise: under half a yard, and nearly always a fix
local e, total = survey({ 5, 25 }, 18, 0)
assert(e[#e] < 0.5, "exact markers, exact place: " .. e[#e])
assert(#e >= 0.95 * total, "nearly always a fix: " .. #e .. " of " .. total)
-- 0.3 pixels of noise: median under 3 yards, never one over 15
e, total = survey({ 5, 25 }, 18, 0.3)
assert(median(e) < 3 and e[#e] < 15, ("noise: median %.2f, worst %.2f"):format(median(e), e[#e]))
assert(#e >= 0.9 * total, "a fix in spite of the noise: " .. #e .. " of " .. total)
-- the few markers of a walking player
e, total = survey({ 10 }, 10, 0.3)
assert(median(e) < 3 and e[#e] < 15 and #e >= 0.9 * total, ("ten markers: median %.2f, worst %.2f"):format(median(e), e[#e]))
-- a steep camera, where most markers are held at the edge: fewer fixes, but right ones
for _, pitch in ipairs({ 35, 45 }) do
    e, total = survey({ pitch }, 18, 0.3)
    assert(median(e) < 3 and e[#e] < 15, ("%d degrees down: median %.2f, worst %.2f"):format(pitch, median(e), e[#e]))
    assert(#e >= 0.6 * total, ("%d degrees down: %d of %d"):format(pitch, #e, total))
end

-- what a solution needs
do
    -- a direction with both kinds in the picture
    local cam, nodes, I, g, free, held
    for turn = 0, 330, 30 do
        cam, nodes, I = scene("ragefire", 1, 2, 24, { yaw = rad(turn), pitch = rad(10) })
        g, free, held = geometry(cam), {}, {}
        for _, s in ipairs(sim.Samples(cam, nodes)) do
            local list = s.kind == "free" and free or held
            list[#list + 1] = s
        end
        if #free >= 4 and #held >= 12 then break end
    end
    local function mix(f, h)
        local out = {}
        for i = 1, f do out[#out + 1] = assert(free[i]) end
        for i = 1, h do out[#out + 1] = assert(held[i]) end
        return out
    end
    assert(#free >= 4 and #held >= 12, "the scene has both kinds")
    local fix, why = S.Solve(mix(4, 2), g, I, nil, { maxRadius = 100 })
    assert(fix and fix.free == 4 and fix.n == 6, "six markers, four of them free: " .. tostring(why))
    fix, why = S.Solve(mix(4, 1), g, I)
    assert(not fix and why == "few", "five are too few")
    fix, why = S.Solve(mix(3, 4), g, I)
    assert(not fix and why == "few", "seven with three free are too few")
    assert(S.Solve(mix(3, 9), g, I), "twelve with three free do")
    fix, why = S.Solve(mix(0, 12), g, I, nil, { edges = false })
    assert(not fix and why == "few", "held markers only, and they do not count")
    fix, why = S.Solve(mix(3, 12), g, I, nil, { edges = false })
    assert(not fix and why == "few", "nor do they make up for a missing free one")
    fix = S.Solve(mix(4, 12), g, I, nil, { edges = false, maxRadius = 100 })
    assert(fix and fix.n == 4 and away(fix, cam) < 0.5, "free markers alone")
    -- the stricter limit for mostly held markers: the same shake passes with four free ones, not with three
    local function shaken(list)
        local r = sim.Random(5)
        for i, s in ipairs(list) do
            local c = {}
            for k, v in pairs(s) do c[k] = v end
            c.x = (s.kind == "free" or s.kind == "low") and s.x + r(1) or s.x
            c.y = (s.kind == "free" or s.kind == "side") and s.y + r(1) or s.y
            list[i] = c
        end
        return list
    end
    local opts = { maxRms = 3, maxRmsEdge = 0.2, maxRadius = 100 }
    assert(S.Solve(shaken(mix(4, 12)), g, I, nil, opts), "four free: maxRms")
    fix, why = S.Solve(shaken(mix(3, 12)), g, I, nil, opts)
    assert(not fix and why == "rms", "three free: maxRmsEdge")
    fix, why = S.Solve(shaken(mix(4, 12)), g, I, nil, { maxRadius = 0.01 })
    assert(not fix and why == "radius", "never less sure than asked")
end

-- The camera turns between the markers: no place, or the right one, never a wrong one; with and without a last fix.
do
    local given, worst = 0, 0
    for k, key in ipairs(KEYS) do
        for _, pitch in ipairs({ 10, 35 }) do
            for _, step in ipairs({ 0.1, 0.5, 3 }) do
                for turn = 0, 270, 90 do
                    local cam, nodes, I = scene(key, 1, k % 2 + 1, 16, { yaw = rad(turn), pitch = rad(pitch) })
                    local prev = turn % 180 == 0 and { x = cam.x, y = cam.y, z = cam.z, yaw = cam.yaw, pitch = cam.pitch } or nil
                    local samples = {}
                    for i, node in ipairs(nodes) do
                        samples[i] = sim.Sample(cam, node, i / 30)
                        cam.yaw = cam.yaw + rad(step)
                    end
                    local fix = S.Solve(samples, geometry(cam), I, prev)
                    if fix then given, worst = given + 1, math.max(worst, away(fix, cam)) end
                end
            end
        end
    end
    assert(given == 0, "a turning camera gives no place: " .. given .. ", worst " .. worst)
end

-- Held markers that all stay at their edge while the place slides along the camera's up axis: the true place and
-- one 35 yards off fit exactly; that is no fix, not a guess.
do
    local I = sim.INSTANCES.stratholme
    local pick, cam = sim.Pick(I, 2, 24), sim.Camera({ x = 3395, y = -3380, z = 143, yaw = rad(312), pitch = rad(33) })
    local nodes = {}
    for i = 1, 12 do nodes[i] = pick[(i + 3) % #pick + 1] end
    local g, samples = geometry(cam), sim.Samples(cam, nodes)
    local up = { cam.x + 60 * math.sin(cam.pitch) * math.cos(cam.yaw), cam.y + 60 * math.sin(cam.pitch) * math.sin(cam.yaw),
        cam.z + 60 * math.cos(cam.pitch), cam.yaw, cam.pitch }
    for _, s in ipairs(samples) do
        local x, y = S.Project(up, s, g)
        assert(math.abs(x - s.x) < 1e-6 and math.abs(y - s.y) < 1e-6, "another place, the same picture")
    end
    local fix, why = S.Solve(samples, g, I)
    assert(not fix and why == "radius", "cannot be told: " .. tostring(why))
    assert(S.Radius({ x = cam.x, y = cam.y, z = cam.z, yaw = cam.yaw, pitch = cam.pitch }, samples, g) > 1000,
        "and the uncertainty says so")
end

-- unreadable numbers and empty lists
do
    local nan = 0 / 0
    local cam, nodes, I = scene("deadmines", 1, 1, 18, { yaw = 2, pitch = rad(15) })
    local g, samples = geometry(cam), sim.Samples(cam, nodes)
    assert(S.Geometry(nan, 1080, 90, 16) == nil and S.Geometry(1920, 0, 90, 16) == nil and S.Geometry(1920, 1080, nil, 16) == nil,
        "no screen without its numbers")
    assert(S.Solve({}, g, I) == nil and S.Solve(nil, g, I) == nil and S.Solve(samples, nil, I) == nil, "nothing to solve")
    assert(S.Solve(samples, g, nil) == nil, "no search without a place to start from")
    samples[3].x, samples[5].yw, samples[7].zoom = nan, math.huge, "8"
    local fix = S.Solve(samples, g, I)
    assert(fix and fix.n == 15 and away(fix, cam) < 0.5, "the unreadable markers left out")
    assert(away(S.Solve(samples, g, I, { x = nan, y = 0, z = 0, yaw = 0, pitch = 0 }), cam) < 0.5, "an unreadable last fix too")
    for _, s in ipairs(samples) do s.y = nan end
    local none, why = S.Solve(samples, g, I)
    assert(none == nil and why == "few", "nothing readable left")
end

-- the last fix: a walking player, the camera turned meanwhile, and a last fix that is wrong
do
    local cam, nodes, I = scene("wailing", 1, 2, 16, { yaw = 0.5, pitch = rad(20), noise = 0.1 })
    local g = geometry(cam)
    local prev = assert(S.Solve(sim.Samples(cam, nodes), g, I))
    for i = 1, 20 do
        cam.x, cam.y, cam.yaw = cam.x + 0.7 * math.cos(cam.yaw), cam.y + 0.7 * math.sin(cam.yaw), cam.yaw + 0.1
        prev = assert(S.Solve(sim.Samples(cam, nodes), g, I, prev), "step " .. i)
        assert(away(prev, cam) < 3, "follows, step " .. i)
    end
    cam.yaw = cam.yaw + 2.5
    prev = S.Solve(sim.Samples(cam, nodes), g, I, prev)
    assert(prev and away(prev, cam) < 3, "after a quick turn")
    cam.x, cam.y = cam.x - 150, cam.y - 250
    local fix = S.Solve(sim.Samples(cam, nodes), g, I, prev)
    assert(fix and away(fix, cam) < 3, "after a teleport")
    assert(away(S.Solve(sim.Samples(cam, nodes), g, nil, fix), cam) < 3, "the last fix does without the rectangle")
end

-- spread over frames: the same answer, and it stops at the budget
do
    local cam, nodes, I = scene("stratholme", 2, 1, 18, { yaw = 4, pitch = rad(20), noise = 0.2 })
    local g, samples = geometry(cam), sim.Samples(cam, nodes)
    local want = assert(S.Solve(samples, g, I))
    local function same(fix) return fix and fix.x == want.x and fix.y == want.y and fix.yaw == want.yaw and fix.r == want.r end
    -- a clock that gains a quarter of a millisecond with every look
    local ms, looks = 0, 0
    S.clock = function() ms, looks = ms + 0.25, looks + 1 return ms end
    local job, steps, fix, done = S.Start(samples, g, I), 0
    repeat
        local before = job.pulses
        looks = 0
        fix, done = S.Step(job, 1)
        steps = steps + 1
        assert(looks <= 5 and job.pulses - before <= 4, "gives way after its budget")
        assert(done or fix == nil, "no fix before the end")
    until done
    assert(steps > 10 and same(fix), "the same place over " .. steps .. " frames")
    local again, still = S.Step(job, 1)
    assert(again == fix and still, "a finished search keeps its answer")
    -- without any clock the work itself is counted
    S.clock = nil
    local client = _G.debugprofilestop
    _G.debugprofilestop = nil
    local a, b = S.Start(samples, g, I), S.Start({}, g, I)
    local fa, da = S.Step(a)
    local _, db, why = S.Step(b)
    assert(not fa and not da and a.pulses > 1, "pauses without a clock")
    assert(db and why == "few", "an empty search ends at once")
    -- two searches at a time do not touch each other's numbers
    cam.yaw, cam.seed = 1, 9
    local other = sim.Samples(cam, nodes)
    local wantB = assert(S.Solve(other, g, I))
    b = S.Start(other, g, I)
    local fb
    repeat
        if not da then fa, da = S.Step(a) end
        fb, db = S.Step(b)
    until da and db
    _G.debugprofilestop = client
    assert(same(fa) and fb and fb.x == wantB.x and fb.y == wantB.y, "side by side")
    -- an error of the arithmetic ends the search instead of the frame
    local broken = S.Start(samples, {}, I)
    local f, over, word = S.Step(broken)
    assert(f == nil and over and word == "error" and broken.error, "an error is an answer")
    assert(select(2, S.Step(nil)) == true, "no search, nothing to do")
end

-- the uncertainty grows with the noise and covers the error nearly always
do
    local last, inside, count = 0, 0, 0
    for _, noise in ipairs({ 0, 0.3, 1, 3 }) do
        local sum = 0
        for seed = 1, 10 do
            local cam, nodes, I = scene("ragefire", 2, 1, 18, { yaw = seed, pitch = rad(12), noise = noise, seed = seed })
            local g, samples = geometry(cam), sim.Samples(cam, nodes)
            local fix = assert(S.Solve(samples, g, I, nil, { maxRms = 20, maxRmsEdge = 20, maxRadius = 1000 }))
            local r = S.Radius(fix, samples, g)
            assert(math.abs(r - fix.r) < 1e-6 * r, "the fix carries the same number")
            sum, count = sum + r, count + 1
            if away(fix, cam) <= r then inside = inside + 1 end
        end
        assert(sum > last, "grows with the noise: " .. noise)
        last = sum
    end
    assert(inside >= 0.85 * count, "the place lies within it: " .. inside .. " of " .. count)
    assert(S.Radius(nil, {}, {}) == math.huge and S.Radius({ x = 0, y = 0, z = 0, yaw = 0, pitch = 0 }, {},
        S.Geometry(1920, 1080, 90, 16)) == math.huge, "unknown without markers")
end
