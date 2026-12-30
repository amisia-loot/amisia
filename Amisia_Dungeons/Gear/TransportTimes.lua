-- Zeppelin and ship departure times (F-267, D-200, docs/specs/2026-12-05-abfahrtszeiten.md). No client function tells where a
-- transport is. Each route runs a fixed round; per realm only the phase (server time of one departure, tenths of a second) is
-- missing. The round comes from shipped data (MapData.lua R), the player's own full round, a member's period (ZA) or the
-- calculated round (mark "c", F-268, D-201, shown with "~"). The phase comes from the player's own ride (standing still while
-- his place wanders), the route's path (MapData.lua RT, F-278), "Legt jetzt ab" by hand, or a guild member (ZA, on request ZQ;
-- only own measurements are sent). Data shape of AmisiaDB.transports: see ARCHITECTURE.md. Nothing reads game objects, the
-- combat log or ClosestGameObjectPosition (D-20); nothing writes the map.
local ADDON, ns = ...
ns.Load(function()
local Map = ns.Map
local L = ns.L

local TT = {}
ns.Transport = TT

local WEEK = 7 * 86400 * 10          -- tenths
local MAX_AGE = WEEK                 -- a phase older than this is none
local DOCK_R = 80                    -- yards: a rest this close to a dock is at that dock
local NEAR = 150                     -- yards: the probe runs fast this close to a dock
local SLOW_EVERY, FAST_EVERY = 2, 0.25
local REST = 30                      -- tenths still before a departure, and before an arrival counts
local MOVE = 0.05                    -- yards between two samples: the ground moves
local JUMP = 60                      -- yards a second: faster is a teleport
local AWAY_END = 200                 -- tenths at rest away from every dock: off board, the ride ends
local DOCK_MAX = 6000                -- tenths docked without a departure: the player has left
local BLIND_MAX = 1200               -- tenths without a usable sample (walking, flying): the ride ends
local PER_MIN, PER_MAX = 600, 18000  -- a period between 1 and 30 minutes
local OBS_MAX = 60
local FUTURE = 600                   -- tenths a heard phase may lie ahead
local PER_TOL = 0.03                 -- a heard period off the known one by more: the message is dropped
local SEND_GAP = 600                 -- seconds between two own ZA of a route
local ANSWER_GAP = 60                -- seconds between two answers for a route
local ASK_GAP = 300                  -- seconds between two ZQ
local ASK_MAX = 8

local WHITE, GREEN, GREY = { 1, 1, 1 }, { 0.3, 0.9, 0.3 }, { 0.6, 0.6, 0.6 }

local function other(side) return side == "A" and "B" or "A" end
local function int(v, lo, hi)
    return type(v) == "number" and v == math.floor(v) and v >= lo and (not hi or v <= hi)
end
local function routeKey(k) return type(k) == "string" and k:match("^%u%u$") ~= nil end


local lastS, lastAt
function TT.Now()
    local s = GetServerTime and ns.Plain(GetServerTime())
    if type(s) ~= "number" then return nil end
    local g = GetTime()
    if s ~= lastS then lastS, lastAt = s, g end
    local frac = math.min(0.9, math.max(0, g - lastAt))
    return math.floor((s + frac) * 10 + 0.5)
end

local function lastReset(now)
    local f = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset
    local left = f and ns.Plain(f())
    if type(left) ~= "number" or left < 0 then return nil end
    return now - (7 * 86400 - left) * 10
end

local function realm()
    local r = GetRealmName and ns.Plain(GetRealmName())
    if type(r) ~= "string" or r == "" then r = GetNormalizedRealmName and ns.Plain(GetNormalizedRealmName()) end
    return type(r) == "string" and r ~= "" and r:sub(1, 64) or nil
end


-- Checks AmisiaDB.transports on ADDON_LOADED (the form in the head of this file). Running it twice changes nothing.
function ns.TransportsLoaded(root)
    local s = type(root.transports) == "table" and root.transports or {}
    root.transports = s
    s.v = 1
    local realms = {}
    for name, list in pairs(type(s.realms) == "table" and s.realms or {}) do
        if type(name) == "string" and name ~= "" and #name <= 64 and type(list) == "table" then
            local keep = {}
            for k, e in pairs(list) do
                if routeKey(k) and type(e) == "table" and int(e.ph, 1) and int(e.t, 1)
                    and (e.how == "r" or e.how == "h" or e.how == "g") then
                    keep[k] = { ph = e.ph, t = e.t, how = e.how, sd = e.sd == "B" and "B" or nil,
                        from = e.how == "g" and type(e.from) == "string" and e.from:gsub("[%c|]", ""):sub(1, 48) or nil }
                end
            end
            if next(keep) then realms[name] = keep end
        end
    end
    s.realms = realms
    local routes = {}
    for k, e in pairs(type(s.routes) == "table" and s.routes or {}) do
        if routeKey(k) and type(e) == "table" and int(e.per, PER_MIN, PER_MAX) then
            local function part(v) return int(v, 1, e.per) and v or nil end
            routes[k] = { per = e.per, dB = part(e.dB), wA = part(e.wA), wB = part(e.wB),
                t = int(e.t, 1) and e.t or nil, how = (e.how == "h" or e.how == "g") and e.how or "r" }
        end
    end
    s.routes = routes
    local obs = {}
    for _, o in ipairs(type(s.obs) == "table" and s.obs or {}) do
        if type(o) == "table" and type(o.realm) == "string" and o.realm ~= "" and #o.realm <= 64 and routeKey(o.route)
            and (o.side == "A" or o.side == "B") and (o.ev == "d" or o.ev == "a") and int(o.t, 1)
            and (o.how == "r" or o.how == "h") then
            obs[#obs + 1] = { realm = o.realm, route = o.route, side = o.side, ev = o.ev, t = o.t, how = o.how }
        end
    end
    while #obs > OBS_MAX do table.remove(obs, 1) end
    s.obs = obs
    for k in pairs(s) do
        if k ~= "v" and k ~= "realms" and k ~= "routes" and k ~= "obs" then s[k] = nil end
    end
    return s
end

if AmisiaDB then ns.TransportsLoaded(AmisiaDB) end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.TransportsLoaded(AmisiaDB) end
end)

local function store()
    if not AmisiaDB then return nil end
    local s = AmisiaDB.transports
    if type(s) ~= "table" or type(s.realms) ~= "table" or type(s.routes) ~= "table" or type(s.obs) ~= "table" then
        s = ns.TransportsLoaded(AmisiaDB)
    end
    return s
end

local function entryOf(key)
    local s, rl = store(), realm()
    local list = s and rl and s.realms[rl]
    return list and list[key] or nil
end


local routesBuilt, routesOf
function TT.Routes()
    local P = Map.Places()
    if routesOf == P then return routesBuilt end
    local out = {}
    for _, d in ipairs(P.docks) do
        for _, t in ipairs(d.to) do
            if t.route then
                local r = out[t.route] or { key = t.route, ship = d.ship, side = d.side }
                out[t.route] = r
                r[t.side] = { dock = d, dest = t }
            end
        end
    end
    for k, r in pairs(out) do
        if not (r.A and r.B) then out[k] = nil end
    end
    routesBuilt, routesOf = out, P
    return out
end

function TT.PlaceName(key, side)
    local r = TT.Routes()[key]
    local o = r and r[other(side)]
    return o and Map.DestName(o.dest) or key
end

local function sideOf(key, dock)
    local r = TT.Routes()[key]
    if not r then return nil end
    if r.A.dock == dock then return "A" end
    if r.B.dock == dock then return "B" end
    return nil
end

-- Round of a route: { per, dB, wA, wB, src = "data"/"own"/"guild"/"calc", filled = { [field] = true } } (tenths; nil where
-- unknown). Shipped data wins; the own measurement fills what it lacks when the periods agree. A calculated round (R[5]
-- "c", F-268) yields at once to the own round and a member's period, and fills only what they lack when periods agree.
function TT.Params(key)
    local data = ns.HasData("MAP") and ns.Data("MAP") or nil
    local R = type(data) == "table" and type(data.R) == "table" and data.R[key] or nil
    local s = store()
    local own = s and s.routes[key]
    local function num(v) return type(v) == "number" and v > 0 and v or nil end
    local p = {}
    local calc = type(R) == "table" and R[5] == "c" and num(R[1]) and R or nil
    if type(R) == "table" and num(R[1]) and not calc then
        p.per, p.dB, p.wA, p.wB, p.src = R[1], num(R[2]), num(R[3]), num(R[4]), "data"
        if own and math.abs(own.per - p.per) <= p.per * PER_TOL then
            p.dB, p.wA, p.wB = p.dB or own.dB, p.wA or own.wA, p.wB or own.wB
        end
    elseif own then
        p.per, p.dB, p.wA, p.wB = own.per, own.dB, own.wA, own.wB
        p.src = own.how == "g" and "guild" or "own"
        if calc and math.abs(own.per - calc[1]) <= own.per * PER_TOL then
            p.filled = {}
            for i, f in ipairs({ "dB", "wA", "wB" }) do
                if not p[f] and num(calc[i + 1]) then p[f], p.filled[f] = calc[i + 1], true end
            end
        end
    elseif calc then
        p.per, p.dB, p.wA, p.wB, p.src = calc[1], num(calc[2]), num(calc[3]), num(calc[4]), "calc"
    end
    return p
end

-- Where a route stands at a side now: { known, kind = "dock" (secs to departure), "arrive" (secs to arrival), "depart" (no
-- dwell known: secs to departure), secs, uncertain (measured before the last weekly reset), calc (F-268), entry }.
function TT.State(key, side, now)
    now = now or TT.Now()
    local e = entryOf(key)
    local p = TT.Params(key)
    if not now or not p.per or not e or now - e.t > MAX_AGE then return { known = false, entry = e } end
    local off = 0
    local filled = p.filled or {}
    local calc = p.src == "calc"
    if (e.sd or "A") ~= side then
        if not p.dB then return { known = false, entry = e } end
        off = side == "B" and p.dB or -p.dB
        calc = calc or filled.dB == true
    end
    local base = e.ph + off
    local dep = base + (math.floor((now - base) / p.per) + 1) * p.per
    local left = dep - now
    local w = side == "A" and p.wA or p.wB
    local reset = lastReset(now)
    if w and filled[side == "A" and "wA" or "wB"] then calc = true end
    local st = { known = true, entry = e, dep = dep, uncertain = reset ~= nil and e.t < reset, calc = calc }
    if w and left <= w then
        st.kind, st.secs = "dock", left / 10
    elseif w then
        st.kind, st.secs = "arrive", (left - w) / 10
    else
        st.kind, st.secs = "depart", left / 10
    end
    return st
end

function TT.Clock(secs)
    secs = math.max(0, math.floor((secs or 0) + 0.5))
    return ("%d:%02d"):format(math.floor(secs / 60), secs % 60)
end

function TT.Age(secs)
    secs = math.max(0, math.floor(secs or 0))
    if secs < 60 then return L["%d s"]:format(secs) end
    if secs < 7200 then return L["%d Min."]:format(math.floor(secs / 60)) end
    if secs < 172800 then return L["%d Std."]:format(math.floor(secs / 3600)) end
    return L["%d Tg."]:format(math.floor(secs / 86400))
end

function TT.SourceText(e, now)
    local age = TT.Age(((now or TT.Now() or e.t) - e.t) / 10)
    if e.how == "g" then return L["Von %s gemessen, vor %s"]:format(e.from or "?", age) end
    return L["Gemessen vor %s"]:format(age)
end

-- Right side of a destination's line and its colour: "0:45" white (to the arrival here), "legt ab 0:32" green (lies here),
-- "legt ab 0:45" white (no dwell known), "?" grey; grey "~" before a time measured before the last weekly reset; "~" in
-- the time's colour for a calculated round (F-268).
function TT.TimeText(st)
    if not st.known then return "?", GREY end
    local text = st.kind == "arrive" and TT.Clock(st.secs) or L["legt ab %s"]:format(TT.Clock(st.secs))
    if st.uncertain then return "~" .. text, GREY end
    if st.calc then text = "~" .. text end
    return text, st.kind == "dock" and GREEN or WHITE
end

local function unknownOf(dock)
    local out = {}
    for _, d in ipairs(dock.to) do
        if d.route and not TT.State(d.route, d.side).known then out[#out + 1] = d.route end
    end
    return out
end

-- A dock's destinations with times: { { "Zeppelin nach Orgrimmar", "0:45", r, g, b } }, the grey line under them (where the
-- newest phase comes from, or how to measure one) and whether any time is measured. Routes without a phase are asked
-- for in the guild (ZQ, at most every 5 minutes).
function Map.DockTimes(dock, now)
    now = now or TT.Now()
    local names = Map.DockLines(dock)
    local rows, newest, calc = {}, nil, false
    for i, d in ipairs(dock.to) do
        local st = d.route and TT.State(d.route, d.side, now) or { known = false }
        local text, c = TT.TimeText(st)
        if st.known and (not newest or st.entry.t > newest.t) then newest = st.entry end
        if st.known and st.calc then calc = true end
        rows[#rows + 1] = { names[i], text, c[1], c[2], c[3], route = d.route, side = d.side }
    end
    local unknown = unknownOf(dock)
    if #unknown > 0 then TT.Ask(unknown) end
    local note = newest and TT.SourceText(newest, now)
        or L["Noch nicht gemessen: einmal mitfahren, oder im Fenster am Anleger per Rechtsklick 'Legt jetzt ab' wählen."]
    if calc then note = L["%s; ~ Runde berechnet"]:format(note) end
    return rows, note, newest ~= nil
end


local ride        -- { cands = { { route, side } }, depT, route, docked = t, events = { { side, ev, t } }, calibrated }

-- A full round in the ride's events: two departures of one side with the other side's arrival and
-- departure and this side's arrival between them, in that order. Stores the round and says so once.
local function calibrate(r)
    local ev = r.events
    local j = #ev
    local last = ev[j]
    if not last or last.ev ~= "d" or r.calibrated then return nil end
    local i
    for k = j - 1, 1, -1 do
        if ev[k].ev == "d" and ev[k].side == last.side then i = k break end
    end
    if not i then return nil end
    local s, o = last.side, other(last.side)
    local want = { { o, "a" }, { o, "d" }, { s, "a" } }
    local got, n = {}, 1
    for k = i + 1, j - 1 do
        local w = want[n]
        if w and ev[k].side == w[1] and ev[k].ev == w[2] then
            got[n] = ev[k].t
            n = n + 1
        end
    end
    if n <= #want then return nil end
    local P = last.t - ev[i].t
    local x = got[2] - ev[i].t
    local wO, wS = got[2] - got[1], last.t - got[3]
    if P < PER_MIN or P > PER_MAX or wO <= 0 or wS <= 0 or wO >= P / 2 or wS >= P / 2 then return nil end
    local round = { per = P, t = last.t, how = "r" }
    if s == "A" then
        round.dB, round.wA, round.wB = x, wS, wO
    else
        round.dB, round.wB, round.wA = P - x, wS, wO
    end
    local st = store()
    if not st then return nil end
    st.routes[r.route] = round
    r.calibrated = true
    ns.msg(L["Abfahrtszeiten nach %s eingemessen."]:format(TT.PlaceName(r.route, o)))
    return round
end

-- One measured departure (ev "d") or arrival ("a") of a route's side at server time t (tenths), how r on board or h by
-- hand: kept for build.py data (obs) and as this realm's phase where the round tells it (a departure always, an arrival
-- with the dwell). An own phase goes to the guild (ZA, at most every 10 minutes a route).
function TT.Observe(key, side, ev, t, how)
    local s, rl = store(), realm()
    if not s or not rl or not TT.Routes()[key] then return nil end
    s.obs[#s.obs + 1] = { realm = rl, route = key, side = side, ev = ev, t = t, how = how }
    while #s.obs > OBS_MAX do table.remove(s.obs, 1) end
    local p = TT.Params(key)
    local ph
    if ev == "d" then
        ph = t
    else
        local w = side == "A" and p.wA or p.wB
        if w then ph = t + w end
    end
    if not ph then return nil end
    local sd = side
    -- a phase at B stays one at B while the departure there after A is only calculated (F-268): a measured
    -- round later reads it right
    local calcB = p.src == "calc" or (p.filled and p.filled.dB)
    if sd == "B" and p.dB and not calcB then ph, sd = ph - p.dB, "A" end
    local list = s.realms[rl] or {}
    s.realms[rl] = list
    list[key] = { ph = ph, sd = sd == "B" and "B" or nil, t = t, how = how }
    ns.Fire("TRANSPORT_TIMES")
    TT.Share(key)
    return list[key]
end

local function record(key, side, ev, t)
    if ride then ride.events[#ride.events + 1] = { side = side, ev = ev, t = t } end
    TT.Observe(key, side, ev, t, "r")
    if ride then calibrate(ride) end
end

local function endRide() ride = nil end

local function departed(dock, t)
    if ride and ride.route then
        local side = sideOf(ride.route, dock)
        if side then
            ride.docked = nil
            record(ride.route, side, "d", t)
            return
        end
    end
    local cands = {}
    for _, d in ipairs(dock.to) do
        if d.route and TT.Routes()[d.route] then cands[#cands + 1] = { d.route, d.side } end
    end
    if #cands == 0 then
        ride = nil
        return
    end
    ride = { cands = cands, depT = t, events = {} }
    if #cands == 1 then
        ride.route = cands[1][1]
        record(ride.route, cands[1][2], "d", t)
    end
end

local function arrived(dock, t)
    if not ride then return end
    if not ride.route then
        for _, c in ipairs(ride.cands) do
            local r = TT.Routes()[c[1]]
            if r and r[other(c[2])].dock == dock then
                ride.route = c[1]
                record(c[1], c[2], "d", ride.depT)
                break
            end
        end
        if not ride.route then
            ride = nil
            return
        end
    end
    local side = sideOf(ride.route, dock)
    if not side then
        ride = nil
        return
    end
    ride.docked = t
    record(ride.route, side, "a", t)
end

local spots, spotsOf
local function dockSpots()
    local P = Map.Places()
    if spotsOf == P then return spots end
    spots = {}
    for _, d in ipairs(P.docks) do
        local cont, wx, wy = Map.WorldOf(d.point.map, d.point.x, d.point.y)
        if cont then spots[#spots + 1] = { dock = d, cont = cont, wx = wx, wy = wy } end
    end
    spotsOf = P
    return spots
end

-- The nearest dock of the own faction with a destination to a world place, and its yards; nil on a
-- continent without one.
function TT.NearestDock(cont, wx, wy)
    local best, bd
    local mine = ns.OwnFaction()
    for _, s in ipairs(dockSpots()) do
        if s.cont == cont and #s.dock.to > 0 and Map.SideOk(s.dock.side, mine) then
            local d = math.sqrt((s.wx - wx) ^ 2 + (s.wy - wy) ^ 2)
            if not bd or d < bd then best, bd = s.dock, d end
        end
    end
    return best, bd
end

local probe = { moving = false }

-- One player sample: { t (tenths), ok (standing: no own speed, not flying, falling, dead), cont, wx, wy } or nil (no place:
-- instance, loading screen). Ground moving under a standing player is a transport: still at a dock 3 s, then moving, is a
-- departure; moving, then still at a dock 3 s, an arrival (stamped when the rest began). Own walking breaks the chain.
function TT.Step(s)
    if ride and s and s.t and not s.ok then
        ride.blindSince = ride.blindSince or s.t
        if s.t - ride.blindSince >= BLIND_MAX then endRide() end
    elseif ride and s and s.ok then
        ride.blindSince = nil
    end
    if not s or not s.ok or not s.cont then
        probe.last, probe.restSince, probe.restAt, probe.moving, probe.arrival = nil, nil, nil, false, false
        return
    end
    local last = probe.last
    probe.last = s
    if not last or last.cont ~= s.cont then
        probe.restSince, probe.restAt, probe.moving, probe.arrival = s.t, s, false, false
        return
    end
    local dt = (s.t - last.t) / 10
    if dt <= 0 then return end
    local d = math.sqrt((s.wx - last.wx) ^ 2 + (s.wy - last.wy) ^ 2)
    if d / dt > JUMP then
        endRide()
        probe.restSince, probe.restAt, probe.moving, probe.arrival = s.t, s, false, false
        return
    end
    if d > MOVE then
        if not probe.moving and probe.restSince and last.t - probe.restSince >= REST then
            local dock, yd = TT.NearestDock(probe.restAt.cont, probe.restAt.wx, probe.restAt.wy)
            if dock and yd <= DOCK_R then departed(dock, s.t) end
        end
        if ride and ride.docked then ride.docked = nil end
        probe.moving, probe.restSince, probe.restAt, probe.arrival = true, nil, nil, false
        return
    end
    if probe.moving then
        probe.restSince, probe.restAt, probe.moving = s.t, s, false
        probe.arrival = ride ~= nil
    elseif not probe.restSince then
        probe.restSince, probe.restAt = s.t, s
    end
    if not ride then return end
    local still = s.t - probe.restSince
    if probe.arrival and still >= REST then
        probe.arrival = false
        local dock, yd = TT.NearestDock(probe.restAt.cont, probe.restAt.wx, probe.restAt.wy)
        if dock and yd <= DOCK_R then arrived(dock, probe.restSince) end
    end
    if ride and not ride.docked and still >= AWAY_END then
        endRide()
    elseif ride and ride.docked and s.t - ride.docked >= DOCK_MAX then
        endRide()
    end
end

function TT.Ride()
    if ride and ride.route then
        local lastDep
        for k = #ride.events, 1, -1 do
            if ride.events[k].ev == "d" then lastDep = ride.events[k] break end
        end
        if lastDep and not ride.docked then return { route = ride.route, from = lastDep.side, to = other(lastDep.side) } end
    end
    return TT.FitRide()
end

function TT._reset()
    ride, probe = nil, { moving = false }
    routesOf, spotsOf = nil, nil
    TT.FitReset(true)
end


local FIT_NEAR = 40                  -- yards from the path a sample may lie
local FIT_SPEED = 16                 -- yards a second over the ground at least: faster than any mount, so carried
local FIT_EVERY = 10                 -- tenths between two samples used
local FIT_GAP = 50                   -- tenths: two samples farther apart do not tell a speed
local FIT_KEEP = 900                 -- tenths a sample is kept
local FIT_TOL = 50                   -- tenths the phases of one ride may differ
local FIT_MIN, FIT_SPAN = 8, 300     -- samples and tenths (from the first to the last) a ride needs
local FIT_LEAD = 1.25                -- the best route needs this many times the samples of the next one
local FIT_QUIET = 6000               -- tenths: an own phase this young stays, and the path writes a route once
local FIT_RIDE = 200                 -- tenths after the last sample on the path the ride is still shown
local DOCK_FIT = 100                 -- yards the path's stop at A may lie from the dock of the data

local fit = { cands = {}, wrote = {} }  -- last sample, cands[route] = { { t, ph } }, ride = { route, ph, at }
local tracks, tracksOf = {}, nil

-- Path of a route from RT: { per, a0, legs = { { cont, x1, y1, x2, y2, t1, t2 } }, box = { [cont] = { x0, x1, y0, y1 } } }
-- (tenths into its round, world yards), or nil. Its stop at A must lie at the data's dock, read in the client's axes (x and
-- y swapped when only that fits); else unused.
local function buildTrack(RT, r)
    local per, a0 = RT[1], RT[2]
    if type(per) ~= "number" or per <= 0 or type(a0) ~= "number" then return nil end
    local frames = {}
    for i = 3, #RT - 5, 6 do
        for k = i, i + 4 do
            if type(RT[k]) ~= "number" then return nil end
        end
        frames[#frames + 1] = { arr = RT[i], dep = RT[i + 1], cont = RT[i + 2], x = RT[i + 3], y = RT[i + 4],
            jump = RT[i + 5] == 1 }
    end
    if #frames < 2 then return nil end
    local stop
    for _, f in ipairs(frames) do
        if f.dep > f.arr and math.abs(f.dep - a0) <= 1 then stop = f break end
    end
    local cont, wx, wy = Map.WorldOf(r.A.dock.point.map, r.A.dock.point.x, r.A.dock.point.y)
    if not stop or not cont or cont ~= stop.cont then return nil end
    local swap
    if math.sqrt((stop.x - wx) ^ 2 + (stop.y - wy) ^ 2) <= DOCK_FIT then
        swap = false
    elseif math.sqrt((stop.y - wx) ^ 2 + (stop.x - wy) ^ 2) <= DOCK_FIT then
        swap = true
    else
        return nil
    end
    local tr = { per = per, a0 = a0, legs = {}, box = {} }
    for i, f in ipairs(frames) do
        local g = frames[i % #frames + 1]
        local t2 = g.arr + (i == #frames and per or 0)
        if not f.jump and f.cont == g.cont and t2 > f.dep then
            local x1, y1, x2, y2 = f.x, f.y, g.x, g.y
            if swap then x1, y1, x2, y2 = y1, x1, y2, x2 end
            tr.legs[#tr.legs + 1] = { cont = f.cont, x1 = x1, y1 = y1, x2 = x2, y2 = y2, t1 = f.dep, t2 = t2 }
            local b = tr.box[f.cont] or { math.huge, -math.huge, math.huge, -math.huge }
            tr.box[f.cont] = b
            b[1], b[2] = math.min(b[1], x1, x2), math.max(b[2], x1, x2)
            b[3], b[4] = math.min(b[3], y1, y2), math.max(b[4], y1, y2)
        end
    end
    return #tr.legs > 0 and tr or nil
end

local function trackOf(key)
    local data = ns.HasData("MAP") and ns.Data("MAP") or nil
    if data ~= tracksOf then tracks, tracksOf = {}, data end
    if tracks[key] == nil then
        local RT = type(data) == "table" and type(data.RT) == "table" and data.RT[key] or nil
        local r = TT.Routes()[key]
        tracks[key] = type(RT) == "table" and r and buildTrack(RT, r) or false
    end
    return tracks[key] or nil
end
TT.Track = trackOf

local function diff(a, b, per)
    local d = (a - b) % per
    if d > per / 2 then d = d - per end
    return d
end

local function bestGroup(list, per)
    local best
    for _, c in ipairs(list) do
        local n, lo, hi, sum, seen = 0, c.t, c.t, 0, {}
        for _, o in ipairs(list) do
            local d = diff(o.ph, c.ph, per)
            if not seen[o.t] and math.abs(d) <= FIT_TOL then
                seen[o.t] = true
                n, sum = n + 1, sum + d
                lo, hi = math.min(lo, o.t), math.max(hi, o.t)
            end
        end
        if not best or n > best.n then best = { n = n, span = hi - lo, ph = c.ph + sum / n, last = hi } end
    end
    return best
end

-- Takes the path's phase as this realm's, unless an own phase is younger than FIT_QUIET or the path wrote the
-- route that recently; says so in the chat when there was no own phase.
local function adopt(key, ph, now)
    local e = entryOf(key)
    if e and e.how ~= "g" and now - e.t < FIT_QUIET then return false end
    if fit.wrote[key] and now - fit.wrote[key] < FIT_QUIET then return false end
    local s, rl = store(), realm()
    if not s or not rl then return false end
    local per = TT.Params(key).per
    local list = s.realms[rl] or {}
    s.realms[rl] = list
    list[key] = { ph = math.floor(now - (now - ph) % per + 0.5), t = now, how = "r" }
    fit.wrote[key] = now
    if not e or e.how == "g" or now - e.t > MAX_AGE then
        local now_ride = TT.FitRide(now)
        ns.msg(L["Abfahrtszeiten nach %s beim Mitfahren gemessen."]:format(TT.PlaceName(key, now_ride and now_ride.to or "B")))
    end
    ns.Fire("TRANSPORT_TIMES")
    TT.Share(key)
    return true
end

-- One probe sample for the path: carried at a ship's speed near a route's path, its phase there (when the ship left A, by
-- the path's clock) is noted; 8+ agreeing within 5 s over 30 s of one route, and 1.25 times another route's, are a ride of
-- it: its phase is this realm's (adopt), TT.Ride shows it.
function TT.Fit(s)
    if not s or not s.t or not s.cont or s.taxi or s.dead then
        fit.last = nil
        return nil
    end
    local last = fit.last
    if last and s.t - last.t < FIT_EVERY and s.t >= last.t then return nil end
    fit.last = s
    if not last or last.cont ~= s.cont or s.t - last.t > FIT_GAP or s.t <= last.t then return nil end
    local v = math.sqrt((s.wx - last.wx) ^ 2 + (s.wy - last.wy) ^ 2) / ((s.t - last.t) / 10)
    if v < FIT_SPEED or v > JUMP then return nil end
    local groups = {}
    for key in pairs(TT.Routes()) do
        local tr = trackOf(key)
        local per = tr and TT.Params(key).per
        local b = tr and tr.box[s.cont]
        local list = fit.cands[key] or {}
        while list[1] and s.t - list[1].t > FIT_KEEP do table.remove(list, 1) end
        if per and b and s.wx >= b[1] - FIT_NEAR and s.wx <= b[2] + FIT_NEAR and s.wy >= b[3] - FIT_NEAR
            and s.wy <= b[4] + FIT_NEAR then
            for _, leg in ipairs(tr.legs) do
                if leg.cont == s.cont then
                    local dx, dy = leg.x2 - leg.x1, leg.y2 - leg.y1
                    local len2 = dx * dx + dy * dy
                    local u = len2 > 0 and ((s.wx - leg.x1) * dx + (s.wy - leg.y1) * dy) / len2 or 0
                    u = math.max(0, math.min(1, u))
                    local px, py = leg.x1 + u * dx, leg.y1 + u * dy
                    if (s.wx - px) ^ 2 + (s.wy - py) ^ 2 <= FIT_NEAR * FIT_NEAR then
                        local into = ((leg.t1 + u * (leg.t2 - leg.t1) - tr.a0) % tr.per) * per / tr.per
                        list[#list + 1] = { t = s.t, ph = s.t - into }
                    end
                end
            end
        end
        fit.cands[key] = list[1] and list or nil
        if list[1] then groups[key] = bestGroup(list, per) end
    end
    local bestKey, best, second
    for key, g in pairs(groups) do
        if not best or g.n > best.n then
            bestKey, second, best = key, best, g
        elseif not second or g.n > second.n then
            second = g
        end
    end
    if not best or best.n < FIT_MIN or best.span < FIT_SPAN or best.last ~= s.t then return nil end
    if second and best.n < FIT_LEAD * second.n then return nil end
    fit.ride = { route = bestKey, ph = best.ph, at = s.t }
    adopt(bestKey, best.ph, s.t)
    return bestKey
end

function TT.FitRide(now)
    local r = fit.ride
    now = now or TT.Now()
    if not r or not now or now - r.at > FIT_RIDE then return nil end
    local p = TT.Params(r.route)
    if not p.per or not p.dB then return nil end
    local into = (now - r.ph) % p.per
    if into < p.dB then return { route = r.route, from = "A", to = "B" } end
    return { route = r.route, from = "B", to = "A" }
end

function TT.FitReset(all)
    fit.last, fit.ride, fit.cands = nil, nil, {}
    if all then
        fit.wrote = {}
        tracksOf = nil
    end
end

-- By hand at the dock (the window's menu): the route's transport leaves (ev "d") or lies at (ev "a") the side now. Two
-- hand departures of one side 1 to 30 minutes apart give the period while none is known.
local manualDeps = {}
function TT.Manual(key, side, ev)
    local t = TT.Now()
    if not t then return nil end
    if ev == "d" then
        local k = key .. side
        local prev = manualDeps[k]
        manualDeps[k] = t
        local s = store()
        local src = TT.Params(key).src
        if s and prev and (not src or src == "calc" or src == "guild") and t - prev >= PER_MIN and t - prev <= PER_MAX then
            s.routes[key] = { per = t - prev, t = t, how = "h" }
            ns.msg(L["Abfahrtszeiten nach %s eingemessen."]:format(TT.PlaceName(key, other(side))))
        end
    end
    return TT.Observe(key, side, ev, t, "h")
end


local sentAt, answerAt, pending = {}, {}, {}
local askedAt

local function shareOn()
    return ns.Get("map.transportTimes") ~= false and ns.Get("map.transportShare") ~= false and ns.CommReady()
        and IsInGuild and IsInGuild() and true or false
end

local function ownEntry(key, now)
    local e = entryOf(key)
    now = now or TT.Now()
    if e and e.how ~= "g" and now and now - e.t <= MAX_AGE then return e end
    return nil
end

local function sendZA(key)
    local now = TT.Now()
    local e = ownEntry(key, now)
    if not e then return false end
    local s = store()
    local own = s and s.routes[key]
    if own and own.how == "g" then own = nil end   -- a member's period is not passed on
    return ns.CommSend("ZA", { key, tostring(e.ph), own and tostring(own.per) or "-", tostring(math.floor((now - e.t) / 10)),
        e.how, e.sd or "A" }, "GUILD", nil, { key = "ZA:" .. key }) and true or false
end

function TT.Share(key)
    if not shareOn() then return false end
    local g = GetTime()
    if sentAt[key] and g - sentAt[key] < SEND_GAP then return false end
    if not sendZA(key) then return false end
    sentAt[key] = g
    return true
end

function TT.Ask(keys)
    if not shareOn() then return false end
    local g = GetTime()
    if askedAt and g - askedAt < ASK_GAP then return false end
    local list, seen = {}, {}
    for _, k in ipairs(keys) do
        if #list < ASK_MAX and not seen[k] and TT.Routes()[k] then
            seen[k] = true
            list[#list + 1] = k
        end
    end
    if #list == 0 then return false end
    askedAt = g
    ns.CommSend("ZQ", { table.concat(list, ",") }, "GUILD")
    return true
end

-- A member's ZA: taken when the route is known, the phase at most 60 s ahead and measured at most 7 days ago, a sent period
-- at most 3 % off the known one (a calculated one does not count, F-268); an own phase is never replaced, a heard one only
-- by a newer. A sent period is kept as the round (how g) while no measured one is known, replacing the calculated one at
-- once. Our waiting answer for the route that is not newer stays unsent.
function TT.Heard(name, f)
    local key = f[1]
    if not TT.Routes()[key] then return false end
    local now = TT.Now()
    local ph, age = tonumber(f[2]), tonumber(f[4])
    if not now or not ph or not age or ph > now + FUTURE or age * 10 > MAX_AGE then return false end
    local t = now - age * 10
    if ph < t - PER_MAX or ph > t + PER_MAX then return false end
    local per = f[3] ~= "-" and tonumber(f[3]) or nil
    if per and not int(per, PER_MIN, PER_MAX) then per = nil end
    local p = TT.Params(key)
    if per and p.per and p.src ~= "calc" and math.abs(per - p.per) > p.per * PER_TOL then return false end
    local mine = ownEntry(key, now)
    if pending[key] and (not mine or t >= mine.t) then pending[key] = nil end
    if mine then return false end
    local s, rl = store(), realm()
    if not s or not rl then return false end
    local list = s.realms[rl] or {}
    local cur = list[key]
    if cur and cur.how == "g" and cur.t > t then return false end
    s.realms[rl] = list
    list[key] = { ph = ph, sd = f[6] == "B" and "B" or nil, t = t, how = "g", from = name }
    local held = s.routes[key]
    if per and (not p.src or p.src == "calc" or p.src == "guild") and (not held or held.how == "g" and (held.t or 0) <= t) then
        s.routes[key] = { per = per, t = t, how = "g" }
    end
    ns.Fire("TRANSPORT_TIMES")
    return true
end

-- A member's ZQ: each asked route with an own phase is answered after 3 to 15 s, unless a ZA of the route as new
-- comes first; at most one answer a minute per route.
function TT.Asked(text)
    local n = 0
    for key in (text .. ","):gmatch("([^,]*),") do
        local g = GetTime()
        if TT.Routes()[key] and ownEntry(key) and not pending[key] and not (answerAt[key] and g - answerAt[key] < ANSWER_GAP) then
            local token = {}
            pending[key] = token
            n = n + 1
            C_Timer.After(3 + math.random() * 12, function()
                if pending[key] ~= token then return end
                pending[key] = nil
                if not shareOn() then return end
                answerAt[key] = GetTime()
                sendZA(key)
            end)
        end
    end
    return n
end

local function fromGuild(handle)
    return function(sender, f, chan)
        if chan ~= "GUILD" or not shareOn() then return end
        local name = ns.TrustName(sender)
        if not name then return end
        ns.TrustWait(name, "member", function(ok)
            if ok then handle(name, f) end
        end)
    end
end
ns.CommOn("ZA", fromGuild(TT.Heard))
ns.CommOn("ZQ", fromGuild(function(_, f) TT.Asked(f[1]) end))


local function sample()
    local me = Map.PlayerPosition()
    if not me or not me.cont then return nil end
    local speed = GetUnitSpeed and ns.Plain(GetUnitSpeed("player"))
    local taxi = UnitOnTaxi and ns.Plain(UnitOnTaxi("player"))
    local fall = IsFalling and ns.Plain(IsFalling())
    local dead = UnitIsDeadOrGhost and ns.Plain(UnitIsDeadOrGhost("player"))
    return { t = TT.Now(), ok = speed == 0 and not taxi and not fall and not dead, taxi = taxi and true or false,
        dead = dead and true or false, cont = me.cont, wx = me.wx, wy = me.wy }
end

local fast
local function tick()
    if not ns.Get("map.transportTimes") then
        if fast then fast:Cancel() fast = nil end
        ride = nil
        ns.Fire("TRANSPORT_TICK", nil)
        return
    end
    local s = sample()
    TT.Step(s)
    TT.Fit(s)
    local near = false
    if s then
        local _, yd = TT.NearestDock(s.cont, s.wx, s.wy)
        near = yd ~= nil and yd <= NEAR
    end
    if (near or ride) and not fast then
        fast = C_Timer.NewTicker(FAST_EVERY, ns.Perf.Wrap("Ticker Transport fast", tick))
    elseif fast and not near and not ride then
        fast:Cancel()
        fast = nil
    end
    ns.Fire("TRANSPORT_TICK", s)
end
TT.Tick = tick

ns.OnEvent("PLAYER_LOGIN", function()
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(SLOW_EVERY, ns.Perf.Wrap("Ticker Transport", function()
            if not fast then tick() end
        end))
    end
end)
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    -- an instance ends the ride (no sample in there would), a crossing's loading screen does not
    if Map.InInstance() then
        endRide()
        TT.FitReset()
    end
    TT.Step(nil)
    TT.Fit(nil)
end)
ns.OnEvent("PLAYER_DEAD", function()
    endRide()
    TT.FitReset()
end)


local function sourceOf(e, p, now)
    local parts = {}
    if e then parts[#parts + 1] = TT.SourceText(e, now) else parts[#parts + 1] = L["keine Phase"] end
    parts[#parts + 1] = p.src == "data" and L["Runde aus den Daten"] or p.src == "own" and L["Runde selbst gemessen"]
        or p.src == "guild" and L["Runde aus der Gilde"] or p.src == "calc" and L["Runde berechnet (~)"]
        or L["Runde unbekannt"]
    return table.concat(parts, ", ")
end

function TT.Report()
    local now = TT.Now()
    local mine = ns.OwnFaction()
    local keys = {}
    for k, r in pairs(TT.Routes()) do
        if Map.SideOk(r.side, mine) then keys[#keys + 1] = k end
    end
    table.sort(keys)
    if #keys == 0 then
        ns.msg(L["Keine Routen deiner Fraktion in den Daten."])
        return 0
    end
    ns.msg(L["Abfahrten auf %s:"]:format(realm() or "?"))
    for _, k in ipairs(keys) do
        local function at(side)
            local st = TT.State(k, side, now)
            local text = TT.TimeText(st)
            if st.known and st.kind == "arrive" then
                text = L["Ankunft %s, legt ab %s"]:format(TT.Clock(st.secs), TT.Clock((st.dep - now) / 10))
            end
            return ("%s %s"):format(TT.PlaceName(k, side), text)
        end
        ns.msg(("%s: %s · %s (%s)"):format(k, at("A"), at("B"), sourceOf(entryOf(k), TT.Params(k), now)))
    end
    return #keys
end

ns.RegisterSlash("abfahrten", { en = "departures", desc = L["Abfahrtszeiten der Zeppeline und Schiffe"],
    run = function() TT.Report() end })
end)
