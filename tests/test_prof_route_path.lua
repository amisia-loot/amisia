-- The route as one way over all ranks (F-366): a change of the recipe must save something, a one-time cost is paid where the recipe starts, no
-- recipe comes back for a few points; stations only where nothing else gives a point; the own pieces count and are used up; whole crafts in the
-- shopping list; recipes the player takes out; a recipe item nobody sells is no vendor recipe; the page: trainer waypoint, X, the row to bring back.
local R, Pr = NS.ProfRoute, NS.Prof
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
STUB.faction = "Alliance"
local none = function() return false end
C_Spell = { GetSpellName = function(id) return "Rezept " .. id end, GetSpellDescription = function() return "" end }
local function data(recipes, extra)
    local d = {
        built = "2026-12-24", client = "1.60.1.1", source = "abc", P = { { 197, "tailoring" } }, R = { [197] = recipes },
        I = { [7001] = "5009:1:0:0:", [7002] = "5010:1:0:0:V90001" },
        G = { [5001] = "2320:10", [5002] = "2320:11", [5003] = "2320:1", [5004] = "6005:2,2320:1", [5005] = "2589:3", [5006] = "2589:4",
              [5009] = "2320:1", [5010] = "2320:2" },
        N = { [90001] = "Händlerin|1429:4000:4000|A", [90003] = "Lehrerin|1429:4100:6000|A" }, Q = {}, TR = { [197] = { 90003 } },
        V = { [2320] = "100:90001", [7001] = "50:", [7002] = "60:90001" }, S = { [2589] = 25 }, SP = {}, CD = {},
        ST = { [5003] = 2250 }, STN = { [2250] = "Spinning Wheel|Spinnrad" },
    }
    for k, v in pairs(extra or {}) do d[k] = v end
    NS.PROFESSIONS = d
    Pr._reset()
    R._reset()
end
local function recipes(route)
    local out = {}
    for _, s in ipairs(route.steps) do if s.kind == "recipe" then out[#out + 1] = s end end
    return out
end
local function way(route)
    local out = {}
    for _, s in ipairs(recipes(route)) do out[#out + 1] = ("%d:%d-%d"):format(s.recipe.spell, s.from, s.to) end
    return table.concat(out, " ")
end

-- 5001 costs 1000 a craft all the way, 5002 1100 but learning it costs nothing; a third recipe cheaper by a bit for ten ranks only
data({ "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" })
assert(way(R.Compute(197, { rank = 1, max = 74, known = none })) == "5001:1-74", "one recipe all the way")
-- a recipe with a station is never used while another gives a point, and is where none does
data({ "5001:6001:1:1:40:50:A", "5003:6003:1:1:75:90:A" })
local route = R.Compute(197, { rank = 1, max = 74, known = none })
local rs = recipes(route)
assert(rs[1].recipe.spell == 5001 and not rs[1].station and rs[2].recipe.spell == 5003 and rs[2].station == "Spinnrad" and rs[2].from >= 45,
    "the station only at the end: " .. way(route))
assert(R.Station(5003) == "Spinnrad" and R.Station(5001) == nil)
STUB.locale = "enUS"
assert(R.Station(5003) == "Spinning Wheel")
STUB.locale = "deDE"
-- a change for less than SWITCH does not pay
data({ "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" }, { G = { [5001] = "2320:10", [5002] = "2320:10,2321:1" }, V = { [2320] = "1:90001", [2321] = "1:90001" } })
assert(#recipes(R.Compute(197, { rank = 1, max = 74, known = none })) == 1)
-- the learning cost: paid once where the recipe starts, so a recipe that saves less over its ranks stays out
data({ "5001:6001:1:1:300:310:A", "5010:6010:1:2:300:310:T1" }, { L = { [5010] = 100000 } })
assert(way(R.Compute(197, { rank = 1, max = 74, known = none })) == "5001:1-74", "too dear to learn for what it saves")
data({ "5001:6001:1:1:300:310:A", "5010:6010:1:2:300:310:T1" }, { L = { [5010] = 10 } })
assert(way(R.Compute(197, { rank = 1, max = 74, known = none })) == "5001:1-2 5010:2-74", "cheap to learn: taken")

-- the own pieces: linen for the dearer recipe in the bags makes it the cheaper one, they cost nothing any more, and end
data({ "5001:6001:1:1:300:310:A", "5005:6005:1:1:300:310:A" }, { G = { [5001] = "2320:2", [5005] = "2589:3" } })
assert(way(R.Compute(197, { rank = 1, max = 74, known = none })) == "5001:1-74", "200 of thread against 300 of linen")
route = R.Compute(197, { rank = 1, max = 74, known = none, stock = function(item) return item == 2589 and 219 or 0 end })
rs = recipes(route)
assert(#rs == 1 and rs[1].recipe.spell == 5005 and rs[1].unpriced == 0 and rs[1].reagents[2589] == 219, "the own linen first: " .. way(route))
-- F-380: what is enough until the next trainer counts as enough, though the recipe would take far more to the end of the way; too little stays too little
do
    data({ "5001:6001:1:1:300:310:A", "5005:6005:1:1:300:310:A" }, { G = { [5001] = "2320:2", [5005] = "2589:3" }, T = { [197] = { "1:75:10", "2:150:500" } } })
    local function first(n)
        return recipes(R.Compute(197, { rank = 40, max = 75, known = none, stock = function(item) return item == 2589 and n or 0 end }))[1].recipe.spell
    end
    assert(first(0) == 5001 and first(20) == 5001, "too little")
    assert(first(105) == 5005 and first(80) == 5005, "enough for the 35 ranks to the trainer")
    -- a vendor on the other continent only: his material counts twice, one near by or a full list of vendors does not
    local worth = {}
    local place, dist = NS.Map.PlayerPosition, NS.Map.Distance
    NS.Map.PlayerPosition = function() return { cont = 1, wx = 0, wy = 0 } end
    local near = false
    NS.Map.Distance = function() return near and 10 or nil end
    local function taken(v)
        worth[2320] = v
        data({ "5001:6001:1:1:300:310:A", "5005:6005:1:1:300:310:A" }, { G = { [5001] = "2320:2", [5005] = "2589:3" }, V = worth })
        return way(R.Compute(197, { rank = 1, max = 74, known = none }))
    end
    assert(taken("100:90001") == "5005:1-74", "a far vendor")
    near = true
    assert(taken("100:90001") == "5001:1-74", "a near one")
    near = false
    assert(taken("100:90001,90001,90001,90001,90001,90001") == "5001:1-74", "the data names six at most: one may be near")
    NS.Map.PlayerPosition = function() return nil end
    assert(taken("100:90001") == "5001:1-74", "the place unknown")
    NS.Map.PlayerPosition, NS.Map.Distance = place, dist
end
-- half the thread in the bags: only the rest costs
data({ "5001:6001:1:1:300:310:A" }, { G = { [5001] = "2320:2" } })
route = R.Compute(197, { rank = 1, max = 74, known = none, stock = function(item) return item == 2320 and 48 or 0 end })
assert(route.total == (146 - 48) * 100, "only what is missing costs: " .. route.total)

-- whole crafts: 15 crafts of 7 pieces are 105, not what the average says; bad luck named apart
data({ "5001:6001:1:1:1:41:A" }, { G = { [5001] = "2320:7" } })
route = R.Compute(197, { rank = 1, max = 12, known = none })
local s = recipes(route)[1]
assert(s.times == math.ceil(s.crafts) and s.reagents[2320] == s.times * 7 and s.luck > 0, ("%s %s %s"):format(s.times, s.reagents[2320], s.luck))
assert(R.Shopping(route)[1].need == (s.times + R.Spare(s)) * 7 and R.Spare(s) == 2, "the list with its reserve")
-- an intermediate: its whole crafts by its base reagents; the pieces in the bags go first
data({ "5004:6004:1:1:75:90:A", "5006:6005:1:1:1:2:A" }, { V = { [2320] = "100:90001" } })
route = R.Compute(197, { rank = 1, max = 11, known = none })
s = recipes(route)[1]
assert(s.pre and s.pre.spell == 5006 and s.times == 10 and s.preTimes == 20 and s.reagents[2589] == 80 and s.reagents[2320] == 10, tostring(s.preTimes))
route = R.Compute(197, { rank = 1, max = 11, known = none, stock = function(item) return item == 6005 and 5 or 0 end })
s = recipes(route)[1]
assert(#recipes(route) == 1 and s.preTimes == 15 and s.reagents[6005] == 5 and s.reagents[2589] == 60, ("%s %s"):format(s.preTimes, tostring(s.reagents[6005])))

-- a recipe item with a price but nobody who sells it is none to plan
data({ "5009:6009:1:2:300:310:I7001", "5010:6010:1:2:300:310:I7002" })
assert(R.RecipePrice(7001) == nil and R.RecipePrice(7002) == 60)
assert(way(R.Compute(197, { rank = 1, max = 74, known = none, vendor = true })) == "5010:1-74", "only the one a vendor sells")

-- taken out: not planned, saved per character, back again
data({ "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" })
assert(way(R.Compute(197, { rank = 1, max = 74, known = none, skip = { [5001] = true } })) == "5002:1-74")
AmisiaDB.prof = nil
assert(next(Pr.RouteSkip()) == nil)
Pr.SetRouteSkip(5001, true)
local l = AmisiaDB.prof.lists[NS.UnitFullName("player")]
assert(l.skip[5001] == true and Pr.RouteSkipKey() == "5001" and #Pr.RouteSkipped(197) == 1 and #Pr.RouteSkipped(185) == 0)
Pr.SetRouteSkip(5001, false)
assert(l.skip == nil, "nothing left behind")

-- one own piece of what an intermediate is made of changes nothing (it once counted as if all of it were there)
data({ "5001:6001:1:1:300:310:A", "5004:6004:1:1:300:310:A", "5006:6005:1:1:1:2:A" }, { G = { [5001] = "2320:9", [5004] = "6005:2", [5006] = "2589:5" } })
local function stockOf(n) return function(item) return item == 2589 and n or 0 end end
local plain = way(R.Compute(197, { rank = 3, max = 74, known = none }))
assert(way(R.Compute(197, { rank = 3, max = 74, known = none, stock = stockOf(1) })) == plain and plain == "5001:3-74", plain)
assert(way(R.Compute(197, { rank = 3, max = 74, known = none, stock = stockOf(730) })) == "5004:3-74", "all of it there")
-- an intermediate learnable in the middle of a step: the ranks before took the pieces as they were
data({ "5004:6004:1:1:300:310:A", "5006:6005:1:40:41:42:T1" }, { G = { [5004] = "6005:2", [5006] = "2589:4" }, S = { [2589] = 1, [6005] = 25 } })
s = recipes(R.Compute(197, { rank = 30, max = 50, known = none }))[1]
assert(s.from == 30 and s.to == 50 and s.pre and s.reagents[6005] and s.reagents[6005] >= 18 and s.preTimes <= 22, ("%s %s"):format(tostring(s.reagents[6005]), tostring(s.preTimes)))

-- while the player crafts the plan stays: only amounts and costs follow the rank and the bags; "Neu rechnen" plans anew
data({ "5001:6001:1:1:300:310:A", "5005:6005:1:1:300:310:A" }, { G = { [5001] = "2320:2", [5005] = "2589:3" } })
local have, rank = {}, 1
local realHave, realRank = R.Have, Pr.Rank
R.Have = function(item) return have[item] or 0 end
Pr.Rank = function() return rank, 74 end
local r1 = R.Get(197, false)
assert(way(r1) == "5001:1-74" and R.Get(197, false) == r1, "the same table while nothing changed")
rank = 20
have[2589] = 500
local r2 = R.Get(197, false)
local open = {}
for _, x in ipairs(r2.steps) do if x.kind == "recipe" and not x.done then open[#open + 1] = x end end
assert(#open == 1 and open[1].recipe.spell == 5001 and open[1].from == 20, "linen in the bags: the planned recipe stays")
have[2320] = 40
local r3 = R.Get(197, false)
assert(r3 ~= r2 and r3.total == r2.total - 40 * 100, "thread bought: the costs follow at once")
R.Renew(197)
local r4 = R.Get(197, false)
open = {}
for _, x in ipairs(r4.steps) do if x.kind == "recipe" and not x.done then open[#open + 1] = x end end
assert(open[1].recipe.spell == 5005, "worked out anew: the own linen")
R.Have, Pr.Rank = realHave, realRank

-- the page's "lernbar": with the recipe item in hand less than the trainer asks
data({ "5012:6012:1:225:245:265:T3,I7012" }, { I = { [7012] = "5012:130:0:0:" }, G = { [5012] = "2320:1" } })
local boots = Pr.Recipe(5012)
assert(Pr.LearnRank(boots) == 225 and Pr.EarliestRank(boots) == 130 and Pr.Learnable(boots, 150) and Pr.Difficulty(boots, 150, false) == "orange")
assert(Pr.Difficulty(boots, 100, false) == "red")
data({ "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" })

-- the page
NS.ShowProfessions(197)
local f = NS.PageFrame("professions")
f.modeRoute:Click()
local function rowOf(kind) for _, r in ipairs(f.steps.rows) do if r:IsShown() and r.item and r.item.kind == kind then return r end end end
local row = rowOf("recipe")
assert(row and row.item.recipe.spell == 5001 and row.out:IsShown(), "the X on a recipe")
row.out:Click()
row = rowOf("recipe")
assert(row and row.item.recipe.spell == 5002, "worked out anew")
row.out:Click()
assert(rowOf("recipe") and rowOf("recipe").item.recipe.spell == 5002, "a double click takes one out")
local gone = f.steps.rows[1]
assert(gone.item.kind == "skipped" and has(gone.line1:GetText(), "1 herausgenommen") and has(gone.line1:GetText(), "Rezept 5001") and not gone.out:IsShown(), gone.line1:GetText())
-- all out: the row to bring them back is still there
Pr.SetRouteSkip(5002, true)
NS.Refresh()
assert(f.steps.rows[1].item.kind == "skipped" and rowOf("recipe") == nil)
f.steps.rows[1]:Click()
local menu = _G.AmisiaMenu
assert(menu:IsShown() and menu.buttons[1].label:GetText() == "Alle zurück" and has(menu.buttons[2].label:GetText(), "Rezept 5001"), "each one or all")
menu.buttons[2]:Click()
assert(not Pr.RouteSkip()[5001] and Pr.RouteSkip()[5002] and rowOf("recipe").item.recipe.spell == 5001, "one back")
f.steps.rows[1]:Click()
assert(next(Pr.RouteSkip()) == nil, "the last one at once")
assert(f.routeAnew:IsShown())
f.routeAnew:Click()
assert(rowOf("recipe").item.recipe.spell == 5001)
-- the trainer step: the nearest trainer on the map
local trainer = rowOf("trainer")
assert(trainer and has(trainer.line2:GetText(), "Lehrerin") and not trainer.out:IsShown(), trainer and trainer.line2:GetText())
local set
local old = NS.MapSetPoint
NS.MapSetPoint = function(point, name) set = { point, name } return true end
trainer:Click()
NS.MapSetPoint = old
assert(set and set[1].map == 1429 and set[2] == "Lehrerin", "the waypoint")
-- the station in the recipe's details
data({ "5003:6003:1:1:75:90:A" })
AmisiaDB.settings.professions.mode = nil
NS.ShowRecipe(197, 5003)
assert(has(f.rd.info:GetText(), "Braucht eine Station: Spinnrad"), f.rd.info:GetText())
-- what an earlier step learned is not charged again: the bolt 5006 pays for 5013 from 40 on, though 5011 needed it first
data({ "5011:6011:1:1:40:41:A", "5001:6001:1:1:300:310:A", "5013:6013:1:41:300:310:A", "5006:6005:1:2:3:4:T1" },
    { G = { [5011] = "6005:1", [5001] = "2320:10", [5013] = "6005:1", [5006] = "2589:9" }, L = { [5006] = 5000 }, S = { [2589] = 25, [6005] = 1000 } })
local once = R.Compute(197, { rank = 3, max = 74, known = none })
assert(way(once):find("5013:", 1, true), "paid already: " .. way(once))
print("route path ok")
