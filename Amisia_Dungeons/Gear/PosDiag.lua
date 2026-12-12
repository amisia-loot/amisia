-- What the own position in instances measured, and its test in the game (ns.PosDiag, F-290, D-218). Nobody can check
-- Gear/PosTrack.lua outside the game: how the client holds its marker at the screen's edge, the angle of its camera,
-- how late the marker comes, whether it tells its values in a fight. `/amisia selbsttest position` (en selftest
-- position), also a button in the settings section "Dungeonkarte", measures for 20 seconds and tells in the chat how
-- well; outdoors the client still tells the true place, and the measured one is compared with it. Everything
-- else goes into AmisiaDB.posDiag, which tools/pos_replay.py reads on the N100. `... position kampf` (en combat) reads
-- the marker for 15 seconds of a fight. With dungeonmap.diag on, sessions in an instance are recorded too.
--
--   D.Start(fight)       the test, or with fight the one in a fight; true when it runs
--   D.Running()          "test", "fight" or nil
--   D.Tick(now)          one frame (the OnUpdate of D.frame; a test calls it)
--   D.Parse(text)        the lines of a run as lists by their letter (below)
--   D.Analyse(data, o)   what they show (below); o = { nodes = NAV_ANCHORS, factors, windows (at most so many), pause,
--                        held (a list: gets every marker at the edge, seen and expected) }
--
-- AmisiaDB.posDiag = { v = 1, runs = { run, ... } }: the oldest first, at most RUNS, each at most CAP characters, half of
-- them kept free for each kind. Only numbers, words of this file and of Gear/PosTrack.lua; no names of players.
--   run    { at, build, v (Amisia), kind = "test" | "live" | "fight", out (true: outdoors), inst, side (1 Alliance, 2
--          Horde), w, h, fov, mark, scale (the picture, PosSolve.Geometry), dur, fps, first (seconds to the first place),
--          lines, counts (PosTrack.Counts of this run), lat (marker latency: [frames] = how often, none), over
--          ("pin" | "quest": which the client let lead), secret (names of functions that told a secret), locks (the
--          active addon restrictions), nopos (the client tells no position), back ("yes" "no" "none" "open": the followed
--          target came back), blocked (the client's blocked actions naming Amisia), stopped (why it ended early),
--          floor, door (instance: the floor and the yards to the entrance), read (fight: { ok, secret, none }),
--          res (D.Analyse), err (its error) }
--   lines  one per event, its letter, the seconds since the start, then (angles in degrees, places in yards: north, west):
--          G w h fov mark                        the screen's measures, again when they change
--          S id x y zoom kind                    a marker: pixels from the bottom left; f free, t top, l low, s side
--          F x y z yaw pitch rms n r free taken  a solution of the search (taken 1: it agrees with the place shown)
--          T x y z facing                        the truth outdoors (z 0: the client does not tell it)
--          P x y z yaw r                         the place shown at the moment of the T before it
--          E word a b                            an event of PosTrack.OnEvent; "phase" n of the test
--          C floor candidates                    the floor of the place, when it changes
--          K x y zoom word                       in a fight: the marker, "ok" "secret" or "none"
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local P = ns.PosTrack

local D = {}
ns.PosDiag = D

local RUNS, SHARE, CAP, TAIL = 12, 6, 40000, 2000   -- the last TAIL characters only for events
local STEP, STEPS = 5, 4            -- seconds of one step of the test, and how many
local TRUTH = 0.2                   -- seconds between two looks at the true place
local SETTLE, BACK_WAIT = 1, 2      -- seconds after the end: at least, and at most for the target to come back
local FIGHT_WAIT, FIGHT_READ = 180, 15
local LIVE_ALL, LIVE_EVERY, LIVE_FOR = 10, 10, 1.2  -- a live session: the first seconds, then some of every ten
local MOVED = 20                    -- pixels the marker jumps when it goes from one flight master to the next
local WINDOW, WINDOWS = 0.5, 14     -- markers so near in time are one look of the camera; looks computed in the game
local GOOD = 3                      -- pixels: a look with more rest had a turning camera and proves nothing
local FACTORS = { 0.5, 0.55, 0.58, 0.6, 0.62, 0.65, 0.7 }  -- the height of the view / cameraFov; PosSolve takes 0.6
local EYE = 2                       -- PosSolve's eye over the feet
local BESIDE = 8                    -- yards from a flight master: the player stands as high as it

local abs, sqrt, min, max, floor, huge = math.abs, math.sqrt, math.min, math.max, math.floor, math.huge
local sin, cos, rad, deg = math.sin, math.cos, math.rad, math.deg

local cur        -- the run being recorded
local test       -- the test: { kind, stage, ... }
local frame = CreateFrame("Frame")
frame:Hide()
D.frame = frame

local function now() return GetTime and GetTime() or 0 end
local function num(v) return type(v) == "number" and v == v and v < huge and v > -huge and v or nil end

---------------------------------------------------------------------------
-- Reading the client
---------------------------------------------------------------------------
-- fn's first three values; nil where it is missing or fails. A secret one is nil and its function noted.
local function ask(name, fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    local secret = _G.issecretvalue
    if type(secret) == "function" and (secret(a) or secret(b) or secret(c)) then
        if cur then cur.hidden[name] = true end
        return nil, nil, nil, true
    end
    return a, b, c
end

local function fighting()
    return ask("InCombatLockdown", _G.InCombatLockdown) == true or ask("UnitAffectingCombat", _G.UnitAffectingCombat, "player") == true
        or P.State() == "combat"
end

-- Where the client's marker stands, as Gear/PosTrack.lua counts; nil and "none" or "secret".
local function marker()
    local N, W = _G.C_Navigation, _G.WorldFrame
    local nav, _, _, hidden = ask("GetFrame", N and N.GetFrame)
    if hidden then return nil, "secret" end
    if type(nav) ~= "table" or not W then return nil, "none" end
    local x, y
    x, y, _, hidden = ask("GetCenter", nav.GetCenter, nav)
    if hidden then return nil, "secret" end
    x, y = num(x), num(y)
    local w, h = num((ask("WorldFrame", W.GetWidth, W))), num((ask("WorldFrame", W.GetHeight, W)))
    if not (x and y and w and h and h > 0) then return nil, "none" end
    local cx, cy = ask("WorldFrame", W.GetCenter, W)
    local ws = num((ask("WorldFrame", W.GetEffectiveScale, W))) or 1
    local k = num((ask("GetEffectiveScale", nav.GetEffectiveScale, nav))) or 1
    local px = ns.Theme.POS.REF_H / (h * ws)
    return (x * k - ((num(cx) or w / 2) - w / 2) * ws) * px, (y * k - ((num(cy) or h / 2) - h / 2) * ws) * px
end

-- UnitPosition tells north, west, height (the axes of the flight masters; `axes` of D.Analyse checks it).
local function truth()
    local x, y, z = ask("UnitPosition", _G.UnitPosition, "player")
    x, y = num(x), num(y)
    if x and y then return x, y, num(z) or 0, num((ask("GetPlayerFacing", _G.GetPlayerFacing))) end
end

---------------------------------------------------------------------------
-- Recording
---------------------------------------------------------------------------
-- A number with at most two decimals.
local function n2(v)
    v = num(v)
    if not v then return "-" end
    return ((("%.2f"):format(v):gsub("%.?0+$", "")):gsub("^%-0$", "0"))
end

local function line(letter, t, ...)
    local r = cur
    if not r then return end
    local out = { letter, n2(t - r.t0) }
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        out[#out + 1] = type(v) == "number" and n2(v) or (tostring(v):gsub("[%c%s]+", "_"):sub(1, 60))
    end
    local text = table.concat(out, " ")
    if r.len + #text + 1 > ((letter == "E" or letter == "C") and CAP or CAP - TAIL) then return end
    r.len = r.len + #text + 1
    r.buf[#r.buf + 1] = text
end

-- A word at most once in every seconds.
local function seldom(word, t, every)
    local at = cur.said[word]
    if at and t - at < every then return false end
    cur.said[word] = t
    return true
end

local function counts()
    local out = {}
    for k, v in pairs(P.Counts()) do if type(v) == "number" then out[k] = v end end
    return out
end

local function open(kind, t)
    local _, build = GetBuildInfo()
    local side = ns.OwnFaction()
    local inst = ns.RunTimes.InstanceNow()
    cur = { t0 = t, buf = {}, len = 0, said = {}, hidden = {}, before = counts(), blocked = {}, lat = {}, frames = 0,
        run = { at = time(), build = tonumber(build) or build, v = ns.VERSION, kind = kind, inst = inst or 0,
            side = side == "A" and 1 or side == "H" and 2 or nil } }
    return cur
end

local function store(run)
    if not AmisiaDB then return end
    local kept = AmisiaDB.posDiag
    if type(kept) ~= "table" or kept.v ~= 1 or type(kept.runs) ~= "table" then
        kept = { v = 1, runs = {} }
        AmisiaDB.posDiag = kept
    end
    local runs = kept.runs
    runs[#runs + 1] = run
    while #runs > RUNS do
        -- the kind with more than its half gives the oldest, so that live sessions never push the tests out
        local live = 0
        for _, r in ipairs(runs) do if r.kind == "live" then live = live + 1 end end
        for i, r in ipairs(runs) do
            if (r.kind == "live") == (live > SHARE) then table.remove(runs, i) break end
        end
    end
end

-- Ends the recording: the run as it is saved.
local function close(t)
    local c = cur
    if not c then return end
    cur = nil
    local run = c.run
    run.dur = floor((t - c.t0) * 10 + 0.5) / 10
    if c.frames > 0 and t > c.t0 then run.fps = floor(c.frames / (t - c.t0) + 0.5) end
    run.lines = table.concat(c.buf, "\n")
    run.counts = {}
    for k, v in pairs(counts()) do
        local n = v - (c.before[k] or 0)
        if n ~= 0 then run.counts[k] = n end
    end
    if next(c.lat) then run.lat = c.lat end
    if #c.blocked > 0 then run.blocked = c.blocked end
    local names = {}
    for k in pairs(c.hidden) do names[#names + 1] = k end
    table.sort(names)
    if #names > 0 then run.secret = table.concat(names, " ") end
    return run
end

local function geo(t)
    local g = P.Geo()
    if not g or cur.geo == g then return end
    cur.geo = g
    local r = cur.run
    if not r.w then
        r.w, r.h, r.fov, r.mark = floor(g.w * 100 + 0.5) / 100, g.h, g.fov, floor(g.mark * 100 + 0.5) / 100
        r.scale = num((ask("GetEffectiveScale", UIParent.GetEffectiveScale, UIParent)))
    end
    line("G", t, g.w, g.h, g.fov, g.mark)
end

local KINDS = { free = "f", top = "t", low = "l", side = "s" }
function P.OnSample(t, id, x, y, zoom, kind)
    if not cur or cur.run.kind == "fight" then return end
    geo(t)
    cur.lastKind = kind
    cur.any = true
    if cur.run.kind == "live" then
        local s = t - cur.t0
        if s > LIVE_ALL and s % LIVE_EVERY > LIVE_FOR then return end
    end
    line("S", t, id, x, y, zoom, KINDS[kind] or "f")
end

-- How long the marker takes to the next flight master: from here D.Tick watches it.
local function watch(t)
    local w = cur.watch
    if w then cur.lat.none = (cur.lat.none or 0) + 1 end
    local x, y = marker()
    cur.watch = x and { t = t, x = x, y = y, frames = 0 } or nil
end

local ENDS = { idle = true, off = true, closed = true, yield = true }
function P.OnEvent(t, word, a, b)
    if word == "state" and not cur and not test and (a == "acquire" or a == "track") and ns.Get("dungeonmap.diag") ~= false then
        open("live", t)
        D.Listen(true)
    end
    if not cur then return end
    local live = cur.run.kind == "live"
    if word == "lent" then
        if test and test.stage == "run" and cur.run.kind == "test" then watch(t) end
        return
    end
    if word == "returned" and test then test.returned = true end
    if word == "fix" then
        if type(a) == "table" and (not live or seldom("fix", t, 1)) then
            line("F", t, a.x, a.y, a.z, deg(a.yaw or 0), deg(a.pitch or 0), a.rms, a.n, a.r, a.free, b and 1 or 0)
        end
        return
    end
    if word == "cleared" then a = cur.lastKind end     -- does the client let go at the screen's edge?
    if (word == "none" or word == "turned" or word == "cleared") and not seldom(word, t, live and 1 or 0.2) then return end
    if word == "edges" then a, b = n2(a), n2(b) end
    if word == "closed" then marker() end              -- which function told a secret
    if b ~= nil then line("E", t, word, a, b) elseif a ~= nil then line("E", t, word, a) else line("E", t, word) end
    if live and word == "state" and ENDS[a] then
        local c = cur
        local run = close(t)
        D.Listen(false)
        if c.any or a == "closed" then store(run) end
    end
end

ns.Listen("POS_FIX", function(fix)
    if not cur or type(fix) ~= "table" or not fix.x then return end
    local t = now()
    if not cur.run.first and not cur.known then cur.run.first = floor((t - cur.t0) * 100 + 0.5) / 100 end
    local tm = cur.run.inst ~= 0 and seldom("floor", t, 1) and ns.PosFloor.Map(cur.run.inst)
    if tm then
        local i, cands = ns.PosFloor.Pick(tm, fix.x, fix.y, fix.z, nil, {})
        local text = table.concat(cands, ",")
        cur.run.floor = i
        if text ~= cur.cands then
            cur.cands = text
            line("C", t, i or 0, text)
        end
        local raw = (ns.Data("DUNGEON_MAPS") or {})[cur.run.inst]
        local e = raw and raw.e
        local fl = e and tm.floors[e[1]]
        local x, y
        if fl then x, y = ns.PosFloor.ToWorld(fl, e[2] / 100 * fl.w, e[3] / 100 * fl.h) end
        if x then cur.run.door = floor(sqrt((x - fix.x) ^ 2 + (y - fix.y) ^ 2) + 0.5) end
    end
end)

-- The client blocks an action and names the addon: what the feature must never cause.
local BLOCKED = { "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }
function D.Listen(on)
    for _, e in ipairs(BLOCKED) do pcall(on and frame.RegisterEvent or frame.UnregisterEvent, frame, e) end
end

---------------------------------------------------------------------------
-- What the lines show
---------------------------------------------------------------------------
function D.Parse(text)
    local out = { G = {}, S = {}, F = {}, T = {}, P = {}, E = {}, C = {}, K = {} }
    for row in tostring(text or ""):gmatch("[^\n]+") do
        local f = {}
        for w in row:gmatch("%S+") do f[#f + 1] = w end
        local list, t = out[f[1]], tonumber(f[2])
        if list and t then
            local r = { t = t }
            for i = 3, #f do r[i - 2] = num(tonumber(f[i])) or f[i] end
            list[#list + 1] = r
        end
    end
    return out
end

local function quantile(list, q)
    if #list == 0 then return nil end
    table.sort(list)
    return list[max(1, math.ceil(#list * q))]
end
local function r2(v) return v and floor(v * 100 + 0.5) / 100 or nil end

-- The true place at time t between two looks; nil outside of them.
local function placeAt(T, t)
    local a, b = 1, #T
    if b == 0 or t < T[1].t - TRUTH or t > T[b].t + TRUTH then return nil end
    while b - a > 1 do
        local m = floor((a + b) / 2)
        if T[m].t <= t then a = m else b = m end
    end
    local p, q = T[a], T[b]
    local k = q.t > p.t and max(0, min(1, (t - p.t) / (q.t - p.t))) or 0
    return p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k, p[3]
end

local scratch = {}
local function offBy(q, s, g)
    scratch[1], scratch[2], scratch[3], scratch[4], scratch[5] = s.tx, s.ty, q[1], q[2], q[3]
    local x, y = ns.PosSolve.Project(scratch, s, g)
    return x - s.x, y - s.y
end

-- The height, yaw and pitch q that put the markers of list where they stood, the place being known. Returns the root
-- mean square rest in pixels.
local DELTA = { 0.5, 1e-4, 1e-4 }
local function aim(q, list, g, work)
    local function sum(v)
        local s = 0
        for _, m in ipairs(list) do
            local dx, dy = offBy(v, m, g)
            s = s + min(dx * dx, 40000) + min(dy * dy, 40000)
        end
        work(#list)
        return s
    end
    local best, lambda = sum(q), 0.01
    for _ = 1, 20 do
        local A, B = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }, { 0, 0, 0 }
        for _, m in ipairs(list) do
            local dx, dy = offBy(q, m, g)
            if abs(dx) < 200 and abs(dy) < 200 then
                local jx, jy = {}, {}
                for k = 1, 3 do
                    local was = q[k]
                    q[k] = was + DELTA[k]
                    local ax, ay = offBy(q, m, g)
                    q[k] = was
                    jx[k], jy[k] = (ax - dx) / DELTA[k], (ay - dy) / DELTA[k]
                end
                for i = 1, 3 do
                    B[i] = B[i] + jx[i] * dx + jy[i] * dy
                    for k = 1, 3 do A[i][k] = A[i][k] + jx[i] * jx[k] + jy[i] * jy[k] end
                end
            end
        end
        work(#list * 4)
        local before, better = best, false
        for _ = 1, 5 do
            -- three equations by Cramer's rule
            local a, b, c = A[1], A[2], A[3]
            local d1, d2, d3 = a[1] * (1 + lambda) + 1e-9, b[2] * (1 + lambda) + 1e-9, c[3] * (1 + lambda) + 1e-9
            local m1, m2, m3 = d2 * d3 - b[3] * c[2], b[1] * d3 - b[3] * c[1], b[1] * c[2] - d2 * c[1]
            local det = d1 * m1 - a[2] * m2 + a[3] * m3
            if abs(det) > 1e-12 then
                local x = (B[1] * m1 - a[2] * (B[2] * d3 - b[3] * B[3]) + a[3] * (B[2] * c[2] - d2 * B[3])) / det
                local y = (d1 * (B[2] * d3 - b[3] * B[3]) - B[1] * m2 + a[3] * (b[1] * B[3] - B[2] * c[1])) / det
                local z = (d1 * (d2 * B[3] - B[2] * c[2]) - a[2] * (b[1] * B[3] - B[2] * c[1]) + B[1] * m3) / det
                local try = { q[1] - x, q[2] - y, max(-1.5, min(1.5, q[3] - z)) }
                local s = sum(try)
                if s < best then
                    q[1], q[2], q[3], best, better = try[1], try[2], try[3], s, true
                    lambda = max(1e-7, lambda / 5)
                    break
                end
            end
            lambda = lambda * 10
        end
        if not better or before - best < 1e-4 * before then break end
    end
    return sqrt(best / max(1, 2 * #list - 3))
end

-- The direction and height from nothing: every direction, the best three followed.
local function search(list, g, work)
    local all = {}
    for p = -10, 70, 10 do
        for turn = -180, 165, 15 do
            local q, score = { list[1].tz, rad(turn), rad(p) }, 0
            for _, m in ipairs(list) do
                local dx, dy = offBy(q, m, g)
                score = score + min(abs(dx), 900) + min(abs(dy), 900)
            end
            work(#list)
            q.score = score
            all[#all + 1] = q
        end
    end
    table.sort(all, function(a, b) return a.score < b.score end)
    local best, rest
    for i = 1, 3 do
        local r = aim(all[i], list, g, work)
        if not rest or r < rest then best, rest = all[i], r end
    end
    return best, rest
end

-- data: D.Parse. Compares the place shown with the true one; and from the true place it finds where the camera looked
-- by the free markers alone, so the rest of those held at the edge tells whether the assumed rule is the client's:
--   err    { n, med, p90, max, inside (share within the circle shown), swap (the median with the axes exchanged),
--          z (the height, where known) } in yards;  yaw (degrees between camera and facing while walking)
--   axes   { ok, swap }: how well the way walked agrees with the facing, 1 the best, as read and exchanged
--   looks, good: looks of the camera with 4 free markers or more, and those whose markers fit
--   factor the height of the view by cameraFov that fits best; fit = { [factor] = rest }
--   rest   { free, top, low, side = { n, med, p90 } } in pixels at the factor the solver uses
--   eye    { n, med }: the camera's point over the feet, beside a flight master or where the client tells the height
function D.Analyse(data, o)
    o = o or {}
    local T, res, done = data.T, {}, 0
    local function work(n)
        done = done + n
        if done >= 150 then
            done = 0
            if o.pause then o.pause() end
        end
    end
    local nodes = {}
    for id, text in pairs(o.nodes or {}) do
        local x, y, z = tostring(text):match("^([^:]+):([^:]+):([^:]+)")
        nodes[id] = { id = id, xw = tonumber(x), yw = tonumber(y), zw = tonumber(z) }
    end

    -- the place shown, the way walked
    local errs, swaps, highs, turns, inside = {}, {}, {}, {}, 0
    for _, p in ipairs(data.P) do
        local x, y, z = placeAt(T, p.t)
        if x then
            local e = sqrt((p[1] - x) ^ 2 + (p[2] - y) ^ 2)
            errs[#errs + 1] = e
            swaps[#swaps + 1] = sqrt((p[1] - y) ^ 2 + (p[2] - x) ^ 2)
            if e <= (tonumber(p[5]) or 0) then inside = inside + 1 end
            if z ~= 0 then highs[#highs + 1] = abs(p[3] - z) end
        end
    end
    local shown, way, axes = 1, 0, { ok = 0, swap = 0 }
    for i = 2, #T do
        local a, b = T[i - 1], T[i]
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local d, f = sqrt(dx * dx + dy * dy), tonumber(b[4])
        if d > 0.5 and d < 10 and f then
            f = rad(f)
            way = way + 1
            axes.ok, axes.swap = axes.ok + (dx * cos(f) + dy * sin(f)) / d, axes.swap + (dy * cos(f) + dx * sin(f)) / d
            while data.P[shown] and data.P[shown].t < b.t do shown = shown + 1 end
            local p = data.P[shown]
            if p and p.t == b.t and tonumber(p[4]) then turns[#turns + 1] = abs(deg(ns.PosSolve.Wrap(rad(p[4]) - f))) end
        end
    end
    if #errs > 0 then
        res.err = { n = #errs, inside = r2(inside / #errs), swap = r2(quantile(swaps, 0.5)), med = r2(quantile(errs, 0.5)),
            p90 = r2(quantile(errs, 0.9)), max = r2(errs[#errs]), z = r2(quantile(highs, 0.5)) }
    end
    if way > 0 then res.axes = { ok = r2(axes.ok / way), swap = r2(axes.swap / way) } end
    res.yaw = r2(quantile(turns, 0.5))

    -- the looks: markers of half a second, the true place known at each
    local G = data.G[1]
    if #T == 0 or not G then return res end
    local looks, look = {}, nil
    for _, s in ipairs(data.S) do
        local n = nodes[s[1]]
        local x, y, z = placeAt(T, s.t)
        if n and x and type(s[2]) == "number" and type(s[3]) == "number" then
            if not look or s.t - look.t > WINDOW then
                look = { t = s.t, free = {}, held = {} }
                looks[#looks + 1] = look
            end
            local m = { t = s.t, id = s[1], x = s[2], y = s[3], zoom = tonumber(s[4]) or 0, kind = s[5], xw = n.xw, yw = n.yw,
                zw = n.zw, tx = x, ty = y, tz = z }
            table.insert(s[5] == "f" and look.free or look.held, m)
        end
    end
    local use = {}
    for _, w in ipairs(looks) do if #w.free >= 4 then use[#use + 1] = w end end
    res.looks = #use
    if #use == 0 then return res end
    local most = o.windows or #use
    if #use > most then
        local some = {}
        for i = 1, most do some[i] = use[floor((i - 0.5) * #use / most) + 1] end
        use = some
    end
    -- the direction of each with the solver's own factor, then how well the other factors do from there
    res.fit = {}
    local geo6 = ns.PosSolve.Geometry(G[1], G[2], G[3], G[4])
    if not geo6 then return res end
    for _, w in ipairs(use) do
        local near
        for _, f in ipairs(data.F) do
            if not near or abs(f.t - w.t) < abs(near.t - w.t) then near = f end
        end
        if near and abs(near.t - w.t) <= 3 then
            w.q = { near[3], rad(near[4]), rad(near[5]) }
            w.rest = aim(w.q, w.free, geo6, work)
        end
        if not w.rest or w.rest > GOOD then
            local q, rest = search(w.free, geo6, work)
            if not w.rest or rest < w.rest then w.q, w.rest = q, rest end
        end
    end
    local best
    for _, f in ipairs(o.factors or FACTORS) do
        local g = ns.PosSolve.Geometry(G[1], G[2], G[3] * f / 0.6, G[4])
        local rests = {}
        for _, w in ipairs(use) do
            if g then rests[#rests + 1] = aim({ w.q[1], w.q[2], w.q[3] }, w.free, g, work) end
        end
        -- the better half: the camera turned during the others
        local r = quantile(rests, 0.3)
        if r then
            res.fit[("%.3f"):format(f)] = r2(r)
            if not best or r < best then best, res.factor = r, f end
        end
    end
    local rest, eyes = { free = {}, t = {}, l = {}, s = {} }, {}
    res.good = 0
    for _, w in ipairs(use) do
        if w.rest <= GOOD then
            res.good = res.good + 1
            for _, part in ipairs({ w.free, w.held }) do
                for _, m in ipairs(part) do
                    local dx, dy = offBy(w.q, m, geo6)
                    local list = part == w.free and rest.free or rest[m.kind]
                    if list then list[#list + 1] = sqrt(dx * dx + dy * dy) end
                    if o.held and part == w.held then
                        o.held[#o.held + 1] = { t = m.t, id = m.id, kind = m.kind, x = m.x, y = m.y, px = m.x + dx, py = m.y + dy }
                    end
                end
            end
            local m = w.free[1]
            local ground = m.tz ~= 0 and m.tz or nil
            for _, n in pairs(nodes) do
                if not ground and (n.xw - m.tx) ^ 2 + (n.yw - m.ty) ^ 2 <= BESIDE * BESIDE then ground = n.zw end
            end
            if ground then eyes[#eyes + 1] = w.q[1] + EYE - ground end
        end
    end
    res.rest = {}
    for k, name in pairs({ free = "free", t = "top", l = "low", s = "side" }) do
        if #rest[k] > 0 then
            res.rest[name] = { n = #rest[k], med = r2(quantile(rest[k], 0.5)), p90 = r2(quantile(rest[k], 0.9)) }
        end
    end
    if #eyes > 0 then res.eye = { n = #eyes, med = r2(quantile(eyes, 0.5)) } end
    return res
end

---------------------------------------------------------------------------
-- The test
---------------------------------------------------------------------------
-- What the client follows, and whether two looks at it are the same.
local FIELDS = { "kind", "quest", "pinType", "pinID", "waypoint", "contentType", "contentID", "vignette" }
local function same(a, b)
    for _, k in ipairs(FIELDS) do if a[k] ~= b[k] then return false end end
    return true
end
local function follows(a) return a.quest or a.pinID or a.waypoint or a.contentID or a.vignette end

function D.Running() return test and test.kind or nil end

local function quit()
    test, cur = nil, nil
    D.Listen(false)
    frame:Hide()
end

-- Why there is no test here, in words for the player.
local function refusal()
    local state, why = P.State()
    if state == "closed" then return L["Das Spiel zeigt deine Position hier nicht."] end
    if state == "off" then return L["Der Positionstest geht auf diesem Spielclient nicht."] end
    if state == "idle" and why == "dead" then return L["Der Positionstest geht nicht, solange du tot bist."] end
    if state == "idle" then return L["Für diesen Ort kennt Amisia keine Koordinaten. Der Positionstest geht draußen und in Dungeons mit Karte."] end
end

function D.Start(fight)
    if test then
        ns.msg(L["Der Positionstest läuft schon."])
        return false
    end
    if not P.Supported() then
        ns.msg(L["Der Positionstest geht auf diesem Spielclient nicht."])
        return false
    end
    local t, hot = now(), fighting()
    if hot and not fight then
        ns.msg(L["Der Positionstest geht nicht im Kampf. Starte ihn danach noch einmal."])
        return false
    end
    if cur then    -- a live session: it ends here for the records
        local c, run = cur, close(t)
        if c.any then store(run) end
    end
    local running = P.Session() ~= nil
    test = { kind = fight and "fight" or "test", stage = fight and "wait" or "run", t0 = t, step = 1, nextTruth = t,
        running = running, before = not hot and not running and P.Note() or nil }
    open(test.kind, t)
    local f = P.Fix()
    cur.known = f and f.live or nil
    local x = truth()
    cur.run.out, cur.run.nopos = cur.run.inst == 0 or nil, not x or nil
    local locks = {}
    for i = 0, 7 do if ns.AddOnRestricted(i) then locks[#locks + 1] = i end end
    if #locks > 0 then cur.run.locks = table.concat(locks, " ") end
    D.Listen(true)
    if not hot then
        P.Want("test", true)
        local why = refusal()
        if why then
            P.Want("test", false)
            quit()
            ns.msg(why)
            return false
        end
    end
    frame:Show()
    if fight then
        ns.msg(hot and L["Der Positionstest liest jetzt 15 Sekunden mit. Kämpf einfach weiter."]
            or L["Geh jetzt in einen Kampf: Amisia liest die ersten 15 Sekunden mit. Es wartet bis zu 3 Minuten."])
    else
        ns.msg(L["Positionstest, 20 Sekunden: Bleib jetzt stehen und lass die Kamera ruhig. Amisia sagt hier, wie es weitergeht."])
    end
    return true
end

local STEP_TEXT = {
    [2] = L["Lauf jetzt ein paar Schritte geradeaus."],
    [3] = L["Bleib stehen, dreh die Kamera ein Stück und lass sie los."],
    [4] = L["Stell die Kamera steil nach unten und lass sie los. Gleich fertig."],
}

-- The end of the reading: the target goes back.
local function finish(t, stopped)
    cur.run.stopped = stopped
    test.stage, test.ended = "back", t
    cur.watch = nil
    local s = P.Session()
    test.state, test.why = P.State()
    P.Want("test", false)
    -- another map of Amisia is open: the session goes on
    test.open = s ~= nil and P.Session() ~= nil or nil
end

local function look(t)
    if cur.run.kind == "test" and t >= test.nextTruth then
        test.nextTruth = t + TRUTH
        local x, y, z, facing = nil, nil, nil, nil
        if cur.run.out then x, y, z, facing = truth() end
        if x then line("T", t, x, y, z, facing and deg(facing) or "-") end
        local f = P.Fix()
        if f and f.live then line("P", t, f.x, f.y, f.z, f.yaw and deg(f.yaw) or "-", f.r) end
        -- does a flight master lead while a quest is followed too?
        local C = _G.C_SuperTrack
        if not fighting() and C and not cur.run.over then
            local quest, pin = ask("GetSuperTrackedQuestID", C.GetSuperTrackedQuestID), ask("GetSuperTrackedMapPin", C.GetSuperTrackedMapPin)
            local top = ask("GetHighestPrioritySuperTrackingType", C.GetHighestPrioritySuperTrackingType)
            local kinds = Enum and Enum.SuperTrackingType or {}
            if num(quest) and quest > 0 and pin and top then
                cur.run.over = top == (kinds.MapPin or 6) and "pin" or top == (kinds.Quest or 0) and "quest" or nil
            end
        end
    end
    local w = cur.watch
    if w and t > w.t then
        w.frames = w.frames + 1
        local x, y = marker()
        if x and (abs(x - w.x) > MOVED or abs(y - w.y) > MOVED) then
            cur.lat[w.frames] = (cur.lat[w.frames] or 0) + 1
            cur.watch = nil
        end
    end
end

-- In a fight: only the marker is read, nothing of what the client follows (D-62).
local function readFight(t)
    if t < test.nextTruth then return end
    test.nextTruth = t + TRUTH
    local x, y = marker()
    local word = x and "ok" or y
    local R = cur.run.read or { ok = 0, secret = 0, none = 0 }
    cur.run.read = R
    R[word] = R[word] + 1
    line("K", t, x or "-", x and y or "-", num((ask("GetCameraZoom", _G.GetCameraZoom))) or "-", word)
    truth()     -- only whether it is secret
end

local function tellFight(run)
    local R = run.read
    if not R then return ns.msg(L["Positionstest beendet: kein Kampf in 3 Minuten."]) end
    ns.msg(R.ok > 0 and L["Positionstest im Kampf: Das Spiel zeigt den Navigationspunkt auch im Kampf."]
        or R.secret > 0 and L["Positionstest im Kampf: Das Spiel hält den Navigationspunkt im Kampf geheim."]
        or L["Positionstest im Kampf: Es gab keinen Navigationspunkt zu lesen."])
end

local function tellTest(run)
    local e = run.res and run.res.err
    local fix = test.fix
    if run.stopped == "combat" then ns.msg(L["Der Kampf hat den Positionstest vorzeitig beendet."]) end
    if e then
        ns.msg(L["Position: auf etwa %s m genau (%d Vergleiche mit deinem echten Ort, höchstens %s m daneben)."]:format(
            ns.Num(e.med, 1), e.n, ns.Num(e.max, 1)))
    elseif fix then
        ns.msg(L["Position: gefunden, nach eigener Rechnung auf etwa %s m genau."]:format(ns.Num(fix, 1)))
    elseif test.state == "closed" then
        ns.msg(L["Das Spiel zeigt deine Position hier nicht."])
    elseif test.state == "paused" then
        ns.msg(L["Position: nicht gemessen, weil die Weltkarte oder ein Tooltip offen war. Schließ sie und starte den Test noch einmal."])
    elseif test.state == "yield" then
        ns.msg(L["Position: nicht gemessen, weil du oder ein anderes Addon dabei ein Ziel gewählt hat."])
    else
        ns.msg(L["Position: in dieser Zeit nicht gefunden. Die Messdaten helfen trotzdem."])
    end
end

local function tell(run)
    if run.kind == "fight" then tellFight(run) else tellTest(run) end
    if run.back == "yes" then ns.msg(L["Dein verfolgtes Ziel ist zurück."])
    elseif run.back == "no" then ns.msg(L["Dein verfolgtes Ziel kam nicht zurück, bitte wähle es neu."]) end
    if run.blocked then ns.msg(L["Das Spiel hat dabei eine Aktion von Amisia blockiert (%d Mal)."]:format(#run.blocked)) end
    ns.msg(L["Die Messdaten stehen nach /reload oder dem Ausloggen in deinem Spielstand."])
end

local function settled(t)
    if t - test.ended < SETTLE then return false end
    return test.open or test.returned or t - test.ended >= BACK_WAIT
end

-- The followed target after the test against the one before.
local function checkBack()
    if test.open then return "open" end
    local a, b = test.before, P.Note()
    if not a or not b then return nil end
    if not follows(a) then return follows(b) and "no" or "none" end
    return same(a, b) and "yes" or "no"
end

local function startCount(t)
    cur.run.back = checkBack()
    local run = close(t)
    D.Listen(false)
    test.run, test.stage = run, "count"
    if run.kind == "fight" then return end
    test.job = coroutine.create(function()
        return D.Analyse(D.Parse(run.lines), { nodes = ns.Data("NAV_ANCHORS"), windows = WINDOWS, pause = coroutine.yield })
    end)
end

-- About 1.5 ms of the analysis per frame; true when it is over.
local function countOn()
    local job = test.job
    if not job then return true end
    local clock = _G.debugprofilestop
    local t0 = clock and clock()
    for _ = 1, 20 do
        local ok, res = coroutine.resume(job)
        if not ok then
            test.run.err = tostring(res):sub(1, 200)
            return true
        end
        if coroutine.status(job) == "dead" then
            test.run.res = res
            return true
        end
        if clock and clock() - t0 >= 1.5 then return false end
    end
    return false
end

function D.Tick(t)
    if not test then return frame:Hide() end
    local stage, hot = test.stage, fighting()
    if cur then cur.frames = cur.frames + 1 end
    if stage == "wait" then
        if hot then
            test.stage, test.t0, test.nextTruth = "fight", t, t
            line("E", t, "fight", "on")
        elseif t - test.t0 > FIGHT_WAIT then
            finish(t, "time")
        end
    elseif stage == "fight" then
        if not hot or t - test.t0 >= FIGHT_READ then
            line("E", t, "fight", "off")
            finish(t)
        else
            readFight(t)
        end
    elseif stage == "run" then
        local f = P.Fix()
        if f and f.live then test.fix = f.r end
        if hot then return finish(t, "combat") end
        look(t)
        local state = P.State()
        local step = floor((t - test.t0) / STEP) + 1
        if state == "closed" or state == "off" then
            finish(t, state)
        elseif step > STEPS then
            finish(t)
        elseif step > test.step then
            test.step = step
            line("E", t, "phase", step)
            ns.msg(STEP_TEXT[step])
        end
    elseif stage == "back" then
        -- in a fight nothing goes back: wait
        if hot then test.ended = t elseif settled(t) then startCount(t) end
    elseif stage == "count" and countOn() then
        local run = test.run
        store(run)
        tell(run)
        quit()
    end
end

frame:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate PosDiag", function() D.Tick(now()) end))
frame:SetScript("OnEvent", function(_, event, addon, what)
    if not cur then return end
    addon, what = tostring(ns.Plain(addon)), tostring(ns.Plain(what))
    if addon:sub(1, 6) ~= "Amisia" then return end
    if #cur.blocked < 10 then cur.blocked[#cur.blocked + 1] = addon .. " " .. what:sub(1, 80) end
    line("E", now(), event == "ADDON_ACTION_FORBIDDEN" and "forbidden" or "blocked", addon, what)
end)

-- A /reload, a logout, another world: what was measured so far is kept.
local function cutOff()
    if test and test.stage == "count" then
        store(test.run)
    elseif cur then
        local c, run = cur, close(now())
        run.stopped = "world"
        if c.any or test then store(run) end
    end
    if test then
        quit()
        P.Want("test", false)
    end
    D.Listen(false)
end
ns.OnEvent("PLAYER_LOGOUT", cutOff)
ns.OnEvent("PLAYER_ENTERING_WORLD", function() if test then cutOff() end end)

-- For the tests.
D._CAP, D._RUNS = CAP, RUNS
function D._reset()
    if test then P.Want("test", false) end
    quit()
end
end)
