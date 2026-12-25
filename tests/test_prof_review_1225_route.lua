-- The review of 2026-12-25 on the shipped data (F-375): "auch Händler" plans no recipe whose vendor also asks for tokens (the route
-- would name only the gold), and a specialisation's recipe a trainer offered to someone is not planned for a character off that path.
STUB.level = 60
STUB.fire("PLAYER_ENTERING_WORLD")
STUB.tick(2)
local R, Pr, S = NS.ProfRoute, NS.Prof, NS.ProfStatus
local d = NS.Data("PROFESSIONS")
local function compute(skill, rank, vendor)
    return R.Compute(skill, { known = function() return false end, rank = rank, max = 300, vendor = vendor })
end
for _, s in ipairs(compute(165, 180, true).steps) do
    if s.kind == "buy" then
        assert(#s.vendors > 0, "a vendor to go to")
        for _, npc in ipairs(s.vendors) do assert(not S.Cost(s.item, npc.id), "tokens for " .. s.item) end
    end
end
-- every specialisation recipe of blacksmithing, read cheap at a trainer by another character
local offers, spec = {}, {}
for _, s in pairs(d.SPEC) do
    for spell in tostring(s):match("([%d.]*)$"):gmatch("%d+") do
        local r = Pr.Recipe(tonumber(spell))
        if r and r.skill == 164 then
            offers[r.spell], spec[r.spell] = ("%d:%d:0"):format(math.max(r.learn, 1), 1), true
        end
    end
end
assert(next(offers), "the data has them")
AmisiaDB.trainers = { [7866] = { t = time() + 1e8, n = "Meister", s = offers } }
NS.ProfTrainers._reset()
R._reset()
for _, s in ipairs(compute(164, 230, false).steps) do
    if s.kind == "recipe" then
        assert(not spec[s.recipe.spell] and not (s.pre and spec[s.pre.spell]), "planned off the path: " .. s.recipe.spell)
    end
end
print("prof review route ok")
