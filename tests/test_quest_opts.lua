-- The own character as the quest data reads it (ns.QuestOpts, Gear/QuestFacts.lua): made once per state,
-- made again when the level the client tells differs from the kept one (PLAYER_LEVEL_UP may come while
-- UnitLevel still says the old level).
STUB.class, STUB.level, STUB.faction = "WARRIOR", 16, "Alliance"
NS.QuestFacts.Bump()
local o = NS.QuestOpts()
assert(o.level == 16 and o.faction == "A" and o.class == "WARRIOR", "the own character")
assert(NS.QuestOpts() == o, "kept while nothing changed")
STUB.fire("PLAYER_LEVEL_UP", 17)        -- the client still says 16
assert(NS.QuestOpts().level == 16, "the level the client tells")
STUB.level = 17                         -- now it says 17, no further event
assert(NS.QuestOpts().level == 17, "the new level without a further event")
-- F-391: the Skyborne (client race ids 95 Alliance, 96 Horde) are Amisia's races 9 and 10
local keepRace = UnitRace
local function raceOf(name, file, id)
    UnitRace = function() return name, file, id end
    NS.QuestFacts.Bump()
    return NS.QuestOpts().race
end
assert(raceOf("Mensch", "Human", 1) == 1 and raceOf("Troll", "Troll", 8) == 8, "the old races keep their ids")
assert(raceOf("Himmelsgeborener", "Skyborne", 95) == 9, "Skyborne of the Alliance")
assert(raceOf("Himmelsgeborener", "Skyborne", 96) == 10, "Skyborne of the Horde")
UnitRace = keepRace
NS.QuestFacts.Bump()
local text = NS.QuestFacts.RaceText
assert(text(4) == NS.L["Zwerg"] and text(4 + 64) == NS.L["Zwerg"] .. "/" .. NS.L["Gnom"], "the names of a mask")
assert(text(256) == NS.L["Himmelsgeborener"] and text(512) == NS.L["Himmelsgeborener"], "one side's Skyborne")
assert(text(256 + 512) == NS.L["Himmelsgeborener"], "both sides: named once")
print("quest opts ok")
