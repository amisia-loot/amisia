-- The reserve of the shopping list (F-377, prof.reserve): more material only for steps where a craft may give no point, at least one craft more, an intermediate by
-- its base reagents, held pieces first; off with 0; the amounts are enough in at least 90 of 100 tries.
local Pr, R = NS.Prof, NS.ProfRoute
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
local function need(route)
    local by = {}
    for _, e in ipairs(R.Shopping(route)) do by[e.item] = e end
    return by
end
local r = Pr.Recipe(3916)                                    -- 2 thread
local function step(times, unsure, more)
    local s = { kind = "recipe", recipe = r, entry = { r = r, parts = { { item = 2320, n = 2 } } }, times = times, unsure = unsure, reagents = { [2320] = times * 2 } }
    for k, v in pairs(more or {}) do s[k] = v end
    return s
end
assert(NS.Get("prof.reserve") == 10, "10 percent as it comes")
assert(need({ steps = { step(20, false) } })[2320].need == 40, "every craft a point: nothing more")
local e = need({ steps = { step(20, true) } })[2320]
assert(e.need == 44 and e.spare == 4, "two crafts more: " .. e.need)
assert(need({ steps = { step(3, true) } })[2320].need == 8, "at least one craft")
NS.Set("prof.reserve", 0)
assert(need({ steps = { step(20, true) } })[2320].need == 40, "off")
NS.Set("prof.reserve", 10)
-- an intermediate: the reserve's bolts by their linen; held bolts take their linen off the list
local bolt = { r = Pr.Recipe(2963), parts = { { item = 2589, n = 2 } } }
local with = step(20, true, { preEntry = bolt, preTimes = 20, entry = { r = r, parts = { { item = 2996, n = 1 }, { item = 2320, n = 1 } } }, reagents = { [2589] = 40, [2320] = 20 } })
local by = need({ steps = { with } })
assert(by[2589].need == 44 and by[2320].need == 22 and not by[2996], "linen for 22 bolts: " .. by[2589].need)
R.Have = function(item) return item == 2996 and 5 or 0 end
by = need({ steps = { with } })
assert(by[2589].need == 34 and by[2996].need == 5 and by[2996].enough, "five bolts held: " .. by[2589].need)
print("reserve ok")
