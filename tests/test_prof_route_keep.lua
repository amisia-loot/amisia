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
Pr.Known = function(spell) return known[spell] == true end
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
print("route keep ok")
