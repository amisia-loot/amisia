-- Which trainer teaches which tier (F-412, D-313), on the shipped data: a step "Zum Lehrer" names only a trainer whom the data gives that tier, never just the
-- nearest or one in a capital (the Undead alchemist at 225 was sent to Doctor Marsh, who teaches up to 150; Rogvar in the Swamp of Sorrows teaches 300). The
-- upper tiers of cooking, first aid and fishing come from a book and a quest. Data without the trainers' tiers behaves as before.
local Pr, LS, R = NS.Prof, NS.LevelStep, NS.ProfRoute
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
local ALCH, SMITH, ENCH, ENGI, LEATHER, TAILOR, COOK, AID, FISH = 171, 164, 333, 202, 165, 197, 185, 129, 356
local MARSH, HALSEY, ROGVAR, KYLANNA, ANNORA = 4609, 4611, 1386, 7948, 11073
NS.MapNearest = function(points) return points[1] end
local function side(f)
    STUB.faction = f
    Pr._reset()
    R._reset()
end
local function ids(list) local out = {} for _, n in ipairs(list) do out[n.id] = n end return out end

side("Horde")
assert(Pr.HasTrainerTiers(ALCH) and Pr.TrainerTier(ALCH, MARSH) == 2 and Pr.TrainerTier(ALCH, HALSEY) == 3 and Pr.TrainerTier(ALCH, ROGVAR) == 4,
    ("Marsh %s, Halsey %s, Rogvar %s"):format(tostring(Pr.TrainerTier(ALCH, MARSH)), tostring(Pr.TrainerTier(ALCH, HALSEY)), tostring(Pr.TrainerTier(ALCH, ROGVAR))))
local all, four, three = ids(Pr.Trainers(ALCH)), ids(Pr.Trainers(ALCH, 4)), ids(Pr.Trainers(ALCH, 3))
assert(all[MARSH] and all[HALSEY] and all[ROGVAR] and not all[KYLANNA], "all of the own side, none of the other")
assert(four[ROGVAR] and not four[MARSH] and not four[HALSEY], "the fourth tier: Rogvar, neither doctor of Undercity")
assert(three[HALSEY] and three[ROGVAR] and not three[MARSH], "the third: Halsey and who teaches more, not Marsh")
local who = LS.TierTeacher(ALCH, 4)
assert(who and four[who.id] and who.id ~= MARSH, "the step's teacher is one of them: " .. tostring(who and who.name))
-- the nearest trainer does not count when he does not teach it
NS.MapNearest = function(points)
    for _, p in ipairs(points) do if p.map == 1458 then return p end end
    return points[1]
end
assert(Pr.NearestTrainer(ALCH).point.map == 1458 and LS.TierTeacher(ALCH, 4).point.map ~= 1458, "standing in Undercity changes nothing")
assert(LS.TierTeacher(ALCH, 3).id == HALSEY and LS.TierTeacher(ALCH, 2).point.map == 1458, "Halsey for the third, anyone in town for the second")
NS.MapNearest = function(points) return points[1] end
-- the step as the levelling window shows it
local rank, max = 225, 225
Pr.Rank = function(skill) if skill == ALCH then return rank, max end end
Pr.Own = function() return { { skill = ALCH, rank = rank, max = max } } end
Pr.Known = function(_, skill) if skill then return true end end
local route = R.Compute(ALCH, { rank = rank, max = max, known = function() return true end })
local s = LS.State(ALCH, route, false)
assert(s.kind == "trainer" and has(s.name, "(bis 300)") and four[s.action and s.action.point and (function()
    for id, n in pairs(four) do if n.point.map == s.action.point.map and n.point.x == s.action.point.x then return id end end
end)() or 0], tostring(s.sub))
assert(not has(s.sub, "Marsh") and not has(s.sub, "Halsey") and s.note == nil, "no doctor, and no hint at the capitals: " .. tostring(s.sub))

side("Alliance")
four = ids(Pr.Trainers(ALCH, 4))
assert(four[KYLANNA] and not four[ROGVAR], "the Alliance learns it in Feralas")

-- every craft: nobody in a capital teaches the fourth tier, and somebody does teach it
for _, f in ipairs({ "Horde", "Alliance" }) do
    side(f)
    for _, skill in ipairs({ ALCH, SMITH, ENCH, ENGI, LEATHER, TAILOR }) do
        local list = Pr.Trainers(skill, 4)
        assert(#list > 0, f .. ": nobody teaches the fourth tier of " .. skill)
        for _, n in ipairs(list) do assert(n.order ~= 1 and n.tier == 4, ("%s: %s of %d stands in a capital"):format(f, tostring(n.name), skill)) end
        for tier = 1, 3 do assert(#Pr.Trainers(skill, tier) >= #Pr.Trainers(skill, tier + 1), "who teaches more teaches the less too") end
    end
    -- Annora, inside Uldaman: the only one for enchanting, at the entrance in the Badlands
    local e = Pr.Trainers(ENCH, 4)
    assert(#e == 1 and e[1].id == ANNORA and e[1].point.map == 1418, tostring(e[1] and e[1].id))
end

-- cooking, first aid, fishing: no trainer beyond the second tier; a book, then a quest
side("Horde")
for _, x in ipairs({ { COOK, 16072, { 6610 } }, { AID, 16084, { 6622 } }, { FISH, 16083, { 6607 } } }) do
    local skill = x[1]
    assert(#Pr.Trainers(skill, 2) > 0 and #Pr.Trainers(skill, 3) == 0 and LS.TierTeacher(skill, 3) == nil, "no trainer for the third tier of " .. skill)
    local w = LS.TierWhere(skill, 3)
    assert(w and w.kind == "book" and w.item == x[2] and w.npc and w.npc.point, "a book for " .. skill)
    w = LS.TierWhere(skill, 4)
    assert(w and w.kind == "quest" and w.quest == x[3][1] and w.npc and w.npc.point, "a quest for " .. skill .. ": " .. tostring(w and w.quest))
    assert(LS.TierWhere(skill, 2).kind == "trainer")
end
side("Alliance")
assert(LS.TierWhere(AID, 4).quest == 6624, "the Alliance's own quest")
side("Horde")
Pr.Rank = function(skill) if skill == COOK then return 150, 150 end end
Pr.Own = function() return { { skill = COOK, rank = 150, max = 150 } } end
route = R.Compute(COOK, { rank = 150, max = 150, known = function() return true end })
s = LS.State(COOK, route, false)
assert(s.kind == "trainer" and s.label == "Buch kaufen" and s.action and s.action.kind == "way" and has(s.name, "(bis 225)"), tostring(s.label) .. " " .. tostring(s.sub))

-- data without the trainers' tiers (an older file): as before, and the window says that it does not know
local d = NS.Data("PROFESSIONS")
local tt = d.TT
d.TT = nil
assert(not Pr.HasTrainerTiers(ALCH) and Pr.TrainerTier(ALCH, MARSH) == nil and #Pr.Trainers(ALCH, 4) == #Pr.Trainers(ALCH))
who = LS.TierTeacher(ALCH, 4)
assert(who and who.order == 1, "the capital first, as before")
Pr.Rank = function(skill) if skill == ALCH then return 225, 225 end end
Pr.Own = function() return { { skill = ALCH, rank = 225, max = 225 } } end
route = R.Compute(ALCH, { rank = 225, max = 225, known = function() return true end })
s = LS.State(ALCH, route, false)
assert(s.kind == "trainer" and has(s.note, "sagen die Daten nicht"), tostring(s.note))
d.TT = tt
print("trainer tiers ok")
