-- A Forever raid's boss loot in the Übersicht (F-286): the build writes it as raid sources (X, D-212), and the
-- bosses' index reads them like a dungeon's drops (D). One NPC is one boss: the build's bossNames may call it by
-- another figure of the fight ("Basaltus" for Council of Thorns, NPC 250080); its items stand under the name of the
-- game's order, never under an empty twin.
local D = NS.Dungeons

STUB.class, STUB.level, STUB.faction = "WARRIOR", 60, "Alliance"
NS.DROP_CHANCES = { OC = {}, OX = {} }     -- nor the kills of the open drop tables, which grow with every data build
NS.GEAR = { built = "test-raid-boss-loot", Z = {}, I = {}, S = {
    { "X", "Hyjal Summit", "Council of Thorns", 2981, 16597, 1, 0 },      -- 1
    { "X", "Hyjal Summit", "Sylvestris Dusksong", 2981, 16597, 1, 0 },    -- 2
    { "D", "Hyjal Summit", "Basaltus", nil, 2981, 16597, 250080 },        -- 3: the other name of the same NPC
} }
local function gear(id, name, loc, sources)
    STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_" .. loc, 4, 4, 60
    it.stats = { ITEM_MOD_STRENGTH_SHORT = 20 }
    local row = { loc, 4, 4, 60, 4, 1, 65, 0, 0, 0 }
    for _, n in ipairs(sources) do row[#row + 1] = n end
    NS.GEAR.I[id] = row
end
gear(901, "Dornenhelm", "HEAD", { 1 })
gear(902, "Dornenstiefel", "FEET", { 1 })
gear(903, "Basaltgürtel", "WAIST", { 3 })
gear(904, "Dämmersanghandschuhe", "HAND", { 2 })

-- the build's facts with their bossNames: 250080 is "Basaltus" there, the game's order says Council of Thorns
NS.BIS = { DG = {} }
for _, e in ipairs(NS.DUNGEON_FACTS.list) do
    local c = {}
    for k, v in pairs(e) do c[k] = v end
    if e.key == "hyjal" then
        c.bossNames = { [250080] = "Basaltus", [257638] = "Sylvestris Dusksong" }
        c.bosses = { 250080, 257638 }
    end
    NS.BIS.DG[#NS.BIS.DG + 1] = c
end
NS.Gear._reset()

local function ids(list)
    local out = {}
    for _, r in ipairs(list) do out[#out + 1] = r.id end
    table.sort(out)
    return table.concat(out, ",")
end

-- the raid sources reach the boss's loot, with or without its NPC
assert(ids(D.BossLoot("hyjal", "Sylvestris Dusksong", 257638)) == "904", ids(D.BossLoot("hyjal", "Sylvestris Dusksong", 257638)))
local council = ids(D.BossLoot("hyjal", "Council of Thorns", 250080))
assert(council == "901,902,903", "Council of Thorns with Basaltus' item: " .. council)
assert(ids(D.BossLoot("hyjal", "Council of Thorns")) == council, "by name alone the same")
assert(D.KnownLoot("hyjal", "Council of Thorns") == 3 and D.KnownLoot("hyjal", "Basaltus") == 3, "one boss, two names")

-- the Übersicht's bosses: one Council of Thorns at its place of the order (11), no twin "Basaltus"
local e = NS.DungeonInfo("hyjal")
local seen, rank = {}, nil
for _, jb in ipairs(D.JournalBosses("hyjal", e and e.bosses)) do
    seen[jb.name] = (seen[jb.name] or 0) + 1
    if jb.name == "Council of Thorns" then rank = jb.rank end
end
assert(seen["Council of Thorns"] == 1 and not seen["Basaltus"], "no twin of the NPC")
assert(rank == 11, "Council of Thorns at its place: " .. tostring(rank))

-- what a raid boss drops that is no gear (set tokens, quest items) comes from the build by its NPC (GEAR.BL, F-289)
STUB.item(905, "Verderbter Helm des Wächters", 4)
NS.GEAR.BL = { [257638] = { 904, 905 } }
STUB.level = 59   -- another state: the kept lists are made again
NS.Gear._reset()
assert(ids(D.BossLoot("hyjal", "Sylvestris Dusksong", 257638)) == "904,905", "the token, nothing twice: " .. ids(D.BossLoot("hyjal", "Sylvestris Dusksong", 257638)))
assert(ids(D.BossLoot("hyjal", "Council of Thorns", 250080)) == council, "no other boss's token")

-- what the Forever raids' loot tables name that no item table describes yet comes by boss name (GEAR.RB, F-319)
STUB.item(906, "Dornenring", 4)
STUB.item(907, "Dämmersangumhang", 4)
NS.GEAR.RB = { hyjal = { ["Council of Thorns"] = { 906, 901 }, [""] = { 907 } } }
STUB.level = 58
NS.Gear._reset()
assert(ids(D.BossLoot("hyjal", "Council of Thorns", 250080)) == "901,902,903,906", "its boss, nothing twice: "
    .. ids(D.BossLoot("hyjal", "Council of Thorns", 250080)))
assert(ids(D.BossLoot("hyjal", "Sylvestris Dusksong", 257638)) == "904,905", "the trash is no boss's loot")
