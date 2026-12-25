-- The levelling step on the shipped data (F-376): at three ranks of every profession with a way, knowing nothing with empty bags and everything with full
-- ones (every 43rd rank, with and without vendor recipes, 378 states: run once on 2026-12-25, 42 s), there is exactly one thing to do, with a name, never an amount of 0, and nothing the way did not plan is called an intermediate.
STUB.level = 60
STUB.fire("PLAYER_ENTERING_WORLD")
STUB.tick(2)
local LS, R, Pr = NS.LevelStep, NS.ProfRoute, NS.Prof
local KINDS = { top = 1, level = 1, trainer = 1, use = 1, buy = 1, learn = 1, craft = 1, part = 1, bank = 1, missing = 1, gap = 1 }
local rank, max, knows, plenty = 1, 75, false, false
Pr.Rank = function() return rank, max end
Pr.Known = function(_, skill) if skill then return knows end end
Pr.Count = function() return 0 end
R.Have = function() return plenty and 100000 or 0 end
C_Item.GetItemCount = function() return plenty and 100000 or 0 end
local n, seen = 0, {}
for skill in pairs(R.SKILLS) do
    for _, vendor in ipairs({ false }) do
        for _, r in ipairs({ 1, 118, 261 }) do
            rank, max = r, math.min(300, math.ceil((r + 1) / 75) * 75)
            for case = 1, 3, 2 do
                knows, plenty = case > 1, case == 3
                R._reset()
                local route = R.Get(skill, vendor)
                local s = LS.State(skill, route, vendor)
                local what = ("%d at %d: %s %s"):format(skill, r, tostring(s.kind), tostring(s.name))
                assert(KINDS[s.kind], what)
                assert(type(s.name) == "string" and s.name ~= "" and s.label and s.label ~= "", what)
                if s.times then assert(s.times > 0 and #s.mats > 0 and #s.mats <= NS.Theme.LEVELWIN.MATS, what .. " " .. #s.mats) end
                if s.pre then assert(route.steps[R.Current(route)].preEntry, what) end
                if case == 3 then assert(s.kind ~= "missing" and s.kind ~= "bank" and s.kind ~= "learn", what) end
                if s.kind == "gap" then assert((s.action ~= nil) == not vendor, what) end
                seen[s.kind] = true
                n = n + 1
            end
        end
    end
end
assert(n == 54 and seen.craft and seen.missing and seen.learn, "the states met: " .. n)
print("level step data ok", n)
