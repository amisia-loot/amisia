-- What a kept plan and its ticks must not do (F-366, second review): jump away in the middle of a step when another recipe is learned, tick what
-- was passed without buying, keep ticks after the profession was dropped, show a finished step by its last rank only; and what a way costs when a
-- recipe is left for a while or an intermediate is not made.
local R, Pr = NS.ProfRoute, NS.Prof
STUB.faction = "Alliance"
local none = function() return false end
C_Spell = { GetSpellName = function(id) return "Rezept " .. id end, GetSpellDescription = function() return "" end }
local function data(recipes, G, more)
    local d = { built = "2026-12-24", client = "1.60.1.1", source = "abc", P = { { 197, "tailoring" } }, R = { [197] = recipes }, I = {}, G = G,
        N = { [90001] = "Händlerin|1429:4000:4000|A", [90003] = "Lehrerin|1429:4100:6000|A" }, Q = {}, TR = { [197] = { 90003 } },
        V = { [2320] = "100:90001" }, S = {}, SP = {}, CD = {}, ST = {}, STN = {} }
    for k, v in pairs(more or {}) do d[k] = v end
    NS.PROFESSIONS = d
    Pr._reset()
    R._reset()
end
local function way(rt)
    local out = {}
    for _, s in ipairs(rt.steps) do
        if s.kind == "recipe" then
            out[#out + 1] = ("%s%d:%d-%d"):format(s.done and "x" or "", s.recipe.spell, s.done and s.since or s.from, s.to)
        elseif s.kind == "buy" then
            out[#out + 1] = (s.done and "x" or "") .. "buy"
        end
    end
    return table.concat(out, " ")
end
local rank, max, known = 1, 75, {}
Pr.Rank = function() return rank, max end
Pr.Known = function(spell, skill) if skill then return known[spell] == true end end   -- as the real one: nothing without the skill line
R.Have = function() return 0 end

-- in the middle of a step another recipe is learned that is cheaper by less than a change is worth: the plan stays with the recipe in hand
data({ "5001:6001:1:1:300:310:T1", "5002:6002:1:20:300:310:T1" }, { [5001] = "2320:100", [5002] = "2320:100" })
known[5001] = true
local r = R.Get(197, false)
for i = 2, 30 do rank = i r = R.Get(197, false) end
assert(way(r) == "5001:30-75", way(r))
known[5002] = true
r = R.Get(197, false)
assert(way(r) == "5001:30-75", "learned another: " .. way(r))
R.Renew(197)
assert(way(R.Get(197, false)) == "5001:30-75", "planned anew: the same")

-- a finished step shows all its ranks; a rank that fell takes the ticks ahead of it away
data({ "5001:6001:1:1:40:50:A", "5002:6002:1:30:300:310:T1" }, { [5001] = "2320:1", [5002] = "2320:2" })
known, rank = {}, 1
r = R.Get(197, false)
local first = r.steps[1].to
known[5002] = true
for i = 2, first + 2 do rank = i r = R.Get(197, false) end
assert(way(r):find("^x5001:1%-" .. first .. " 5002:"), way(r))
rank = 1
r = R.Get(197, false)
assert(not way(r):find("x", 1, true), "dropped and learned again: " .. way(r))

-- a recipe passed without buying it stands once and open; bought it is ticked once
data({ "5001:6001:1:1:300:310:A", "5010:6010:1:1:300:310:I7002" }, { [5001] = "2320:100", [5010] = "2320:10" },
    { I = { [7002] = "5010:5:0:0:V90001" }, V = { [2320] = "100:90001", [7002] = "60:90001" } })
known, rank = {}, 1
r = R.Get(197, true)
for i = 2, 12 do rank = i r = R.Get(197, true) end
local _, open = way(r):gsub("buy", "")
assert(open == 1 and not way(r):find("xbuy", 1, true), way(r))
known[5010] = true
rank = 13
r = R.Get(197, true)
assert(select(2, way(r):gsub("buy", "")) <= 1 and not way(r):find(" buy", 1, true), way(r))

-- learned once, left for a cheaper recipe and taken up again: the learning is not charged twice
data({ "5001:6001:1:2:300:310:T1", "5002:6002:1:30:40:44:T1" }, { [5001] = "2320:10", [5002] = "2320:2" }, { L = { [5001] = 9000 } })
r = R.Compute(197, { rank = 2, max = 75, known = none })
assert(way(r):find("^5001:2%-30 5002:30%-%d+ 5001:"), "comes back: " .. way(r))

-- an intermediate taken out is not priced as if it were still made: the way does not look cheaper without it
data({ "5004:6004:1:1:300:310:A", "5006:6005:1:1:2:3:A" }, { [5004] = "6005:2", [5006] = "2589:4" }, { S = { [2589] = 5, [6005] = 100 } })
local with = R.Compute(197, { rank = 5, max = 75, known = none })
local without = R.Compute(197, { rank = 5, max = 75, known = none, skip = { [5006] = true } })
local function worth(rt) local n = 0 for _, s in ipairs(rt.steps) do n = n + (s.worth or 0) end return n end
assert(with.steps[1].preEntry and not without.steps[1].preEntry and worth(without) > worth(with) * 2, worth(with) .. " / " .. worth(without))

-- a fight that begins between two slices ends the planning; the route follows after it
data({ "5001:6001:1:1:300:310:A" }, { [5001] = "2320:1" })
known, rank = {}, 1
local ranks, keepPause = 0, NS.Pause
local fight = false
InCombatLockdown = function() return fight end
NS.Pause = function() ranks = ranks + 1 if ranks == 5 then fight = true end end
local none_, late = R.Get(197, false)
assert(none_ == nil and late == true and ranks == 5, "stopped at the fifth rank: " .. ranks)
fight, NS.Pause = false, keepPause
local after = R.Get(197, false)
assert(after and way(after):find("^5001:1%-75"), tostring(after and way(after)))

-- what the step one is at still takes (F-368): nothing before the route was open, whole at its start, by the ranks left later on, no new way looked for
R._reset()
assert(#R.Opened() == 0)
data({ "5001:6001:1:1:300:310:A" }, { [5001] = "2320:2" })
known, rank = { [5001] = true }, 1
R.Get(197, false)
local step = R.Opened()
assert(#step == 1 and step[1].skill == 197 and step[1].need[2320] == 148, "74 points, 2 each: " .. tostring(step[1] and step[1].need[2320]))
local realCompute = R.Compute
local asked = 0
R.Compute = function(skill, o)
    asked = asked + 1
    assert(o.plan, "only the kept plan's amounts")
    return realCompute(skill, o)
end
rank = 38
assert(math.abs(R.Opened()[1].need[2320] - 74) < 1e-6, "half of it: " .. R.Opened()[1].need[2320])
R.Opened()
assert(asked == 1, "once per rank: " .. asked)
local none2 = R.Have
R.Have = function(item) return item == 2320 and 7 or 0 end
R.Opened()
R.Opened()
assert(asked == 2, "and once per stock: " .. asked)
R.Have = none2
R.Compute = realCompute
-- bolts already held count whole in the middle of a step, not only for the ranks left
local route = { steps = { { kind = "recipe", from = 1, to = 101, recipe = { spell = 1 }, reagents = { [2589] = 400, [2320] = 100 }, preTimes = 200,
    preEntry = { r = { item = 6005, count = 1 }, parts = { { item = 2589, n = 2 } } } } } }
local realHave = R.Have
R.Have = function(item) return item == 6005 and 60 or 0 end
R.Get(197, false)
local held = R.Shopping({ skill = 197, steps = { { kind = "recipe", reagents = { [2589] = 200, [2320] = 50 }, preTimes = 100, preEntry = route.steps[1].preEntry } } })
R._put(197, route)
rank = 51
local half = R.Opened()[1].need
for _, e in ipairs(held) do assert(half[e.item] == e.need, e.item .. ": " .. tostring(half[e.item]) .. " / " .. e.need) end
assert(half[2589] == 80 and half[6005] == 60 and half[2320] == 50, "60 of the 100 bolts still to make are there")
R.Have = realHave

-- more taken-out recipes than one menu holds: the last line shows the next ones, then the first again
local many = {}
for i = 1, 45 do many[i] = ("%d:%d:1:1:300:310:A"):format(5100 + i, 6100 + i) end
many[46] = "5001:6001:1:1:300:310:A"
data(many, { [5001] = "2320:1" })
known, rank = {}, 1
Pr.Own = function() return { { skill = 197, rank = rank, max = max } } end
for i = 1, 45 do Pr.SetRouteSkip(5100 + i, true) end
NS.ShowProfessions(197)
local f = NS.PageFrame("professions")
f.modeRoute:Click()
local shown
local keepMenu = NS.W.Menu
NS.W.Menu = function(_, entries) shown = entries end
local row = f.steps.rows[1]
assert(row.item.kind == "skipped", row.item.kind)
row:Click()
assert(#shown == 22 and shown[22][1]:find("45", 1, true), #shown)
shown[22][2]()
shown[22][2]()
assert(#shown == 7, "the last five: " .. #shown)
shown[7][2]()
assert(#shown == 22, "from the beginning")
NS.W.Menu = keepMenu
print("route keep ok")
