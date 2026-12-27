-- A player who does exactly what the levelling window says (F-376) gets there in about the crafts the way planned, never crafts without material and is
-- not sent back and forth between an intermediate and the recipe (review of 2026-12-25: a rounded piece kept "Zuerst 1x" for ever, 426 crafts for 50).
STUB.level, STUB.faction = 60, "Alliance"
STUB.fire("PLAYER_ENTERING_WORLD")
STUB.tick(2)
local LS, R, Pr = NS.LevelStep, NS.ProfRoute, NS.Prof
local rank, max, bags = 1, 75, {}
Pr.Rank = function() return rank, max end
Pr.Known = function(_, skill) if skill then return true end end
local function count(item) return bags[item] or 0 end
Pr.Count, R.Have, C_Item.GetItemCount = count, count, count
math.randomseed(7)
for _, way in ipairs({ { 197, 30, 75 }, { 202, 75, 110 } }) do
    local skill, from, to = way[1], way[2], way[3]
    bags = setmetatable({}, { __index = function() return 100000 end })
    for _, r in ipairs(Pr.Recipes(skill)) do if r.item > 0 then bags[r.item] = 0 end end
    rank, max = from, math.ceil((from + 1) / 75) * 75
    R._reset()
    local planned, crafts, clicks, changes, last, main = 0, 0, 0, 0, nil, nil
    for _, s in ipairs(R.Get(skill, false).steps) do
        if s.kind == "recipe" and s.from < to then planned = planned + s.times + s.preTimes end
    end
    while rank < to do
        if rank >= max then max = max + 75 end
        local s = LS.State(skill, (R.Get(skill, false)), false, main)
        main = s.main
        assert(s.kind == "craft" or s.kind == "part", ("%d at %d: %s"):format(skill, rank, s.kind))
        local r = Pr.Recipe(s.action.spell)
        if last ~= r.spell then changes, last = changes + 1, r.spell end
        -- one click on the button (F-379)
        local n = LS.Crafts(s)
        assert(n > 0, "a click that does nothing")
        clicks = clicks + 1
        for _ = 1, n do
            for _, g in ipairs(Pr.Reagents(r.spell)) do
                bags[g[1]] = bags[g[1]] - g[2]
                assert(bags[g[1]] >= 0, "without material")
            end
            bags[r.item] = bags[r.item] + math.max(1, r.count)
            crafts = crafts + 1
            if rank < max and math.random() < R.Chance(r, rank) then rank = rank + 1 end
        end
        assert(crafts <= planned * 1.5 + 10, ("%d from %d: %d crafts at rank %d, planned %d"):format(skill, from, crafts, rank, planned))
    end
    assert(clicks <= crafts / 2, clicks .. " clicks for " .. crafts .. " crafts")
    print(("%d: %d crafts in %d clicks"):format(skill, crafts, clicks))
    assert(changes <= 10, "changes of recipe: " .. changes)
end
print("level step play ok")
