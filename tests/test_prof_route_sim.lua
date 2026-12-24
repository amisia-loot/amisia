-- The route while a player levels (F-366), with the shipped data: the materials of each step bought, random skill-ups, every craft asked anew.
-- The plan holds (no recipe the first plan did not name, none twice in a row back and forth), every rank lies in one step, amounts are whole.
STUB.level = 60
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local R, Pr = NS.ProfRoute, NS.Prof
math.randomseed(11)
local have, rank, max = {}, 1, 75
R.Have = function(item) return have[item] or 0 end
Pr.Rank = function() return rank, max end
for _, skill in ipairs({ 197, 202 }) do
    have, rank, max = {}, 100, 150
    R._reset()
    local first, changes, last = nil, 0, nil
    while rank < 225 do
        if rank >= max then max = max + 75 end
        local route = R.Get(skill, false)
        local cur, at = nil, route.start
        for _, s in ipairs(route.steps) do
            if not s.done and (s.kind == "recipe" or s.kind == "gap") then
                assert(s.from == at, ("%d: a step at %d after %d"):format(skill, s.from, at))
                at = s.to
                if s.from <= rank and rank < s.to then cur = s end
                if s.kind == "recipe" then
                    assert(s.times >= s.crafts - 1e-6 and s.cost >= 0 and s.luck >= 0)
                    for _, n in pairs(s.reagents) do assert(n >= 0 and n % 1 == 0) end
                end
            end
        end
        assert(at == route.top and cur, "the steps reach the top")
        if not first then
            first = 0
            for _, s in ipairs(route.steps) do if s.kind == "recipe" and s.from < 225 then first = first + 1 end end
        end
        if cur.kind == "gap" then
            rank = cur.to
        else
            local spell = cur.recipe.spell
            if spell ~= last then
                changes, last = changes + 1, spell
                for item, n in pairs(cur.reagents) do have[item] = (have[item] or 0) + n end
            end
            for _, g in ipairs(Pr.Reagents(spell)) do have[g[1]] = math.max(0, (have[g[1]] or 0) - g[2]) end
            if math.random() < R.Chance(cur.recipe, rank) then rank = rank + 1 end
        end
    end
    assert(changes <= first, ("%d: %d recipes used, the plan had %d"):format(skill, changes, first))
end
print("route while levelling ok")
