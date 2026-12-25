-- The trash of a raid in the boss list: the game names every boss of a raid, so an NPC the guild looted there that it does
-- not name (Barrow Deeps, NPC 267969 and 268252) stands with the others in one entry "Trash" at the end, never as
-- "Boss 267969", however many kills are recorded. A boss of the game's order and a dungeon's unknown NPC stay as before.
local D = NS.Dungeons

STUB.class, STUB.level, STUB.faction = "WARRIOR", 60, "Alliance"
-- only the records below: the guild's own kills of these NPCs come with every new save (tools/drop_obs.json)
local base = {}
for k, v in pairs(NS.BIS) do base[k] = v end
base.O, base.OT, base.OI = {}, nil, nil
NS.BIS = base
NS.DROP_CHANCES = { OC = {}, OX = {} }     -- nor the kills of the open drop tables, which grow with every data build
NS.GEAR = { built = "test-raid-trash", Z = {}, I = {}, S = { { "X", "Barrow Deeps", "Chillhowl", 3052, 16591, 1, 0 } } }
local function gear(id, name, loc, sources, lv)
    STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_" .. loc, 4, 4, lv or 60
    it.stats = { ITEM_MOD_STRENGTH_SHORT = 20 }
    local row = { loc, 4, 4, lv or 60, 4, 1, 65, 0, 0, 0 }
    for _, n in ipairs(sources) do row[#row + 1] = n end
    NS.GEAR.I[id] = row
end
gear(911, "Heulerhelm", "HEAD", { 1 })
gear(912, "Trashstiefel", "FEET", {})
gear(913, "Trashgürtel", "WAIST", {})
gear(914, "Darkhallows Handschuhe", "HAND", {})
gear(915, "Hallenumhang", "CLOAK", {}, 14)
gear(916, "Ravus' Handschuhe", "HAND", {})
NS.Gear._reset()

local no, today = 0, NS.DropsToday()
local function kill(npc, inst, id, times)
    for _ = 1, times do
        no = no + 1
        assert(NS.DropsMerge({ h = ("0f%06x"):format(no), npc = npc, inst = inst, diff = 1, day = today, o = "aaaaaaaa", src = "G",
            it = { [id] = 1 } }) == "new")
    end
end
kill(267969, 3052, 912, 10)
kill(268252, 3052, 913, 1)
kill(259912, 3052, 914, 4)          -- Sonya Darkhallow: a boss of the order, her loot known from the records only
kill(259905, 3052, 916, 1)          -- Ravus, the other half of the Torment of the Sayaad (D-263)
kill(9300, 3065, 915, 4)            -- an unknown NPC of a dungeon

local function journal(key)
    local e = NS.DungeonInfo(key)
    return D.JournalBosses(key, e and e.bosses), e
end
local function ids(list)
    local out = {}
    for _, r in ipairs(list) do out[#out + 1] = r.id end
    table.sort(out)
    return table.concat(out, ",")
end

local list = journal("barrow")
local n = {}
for _, b in ipairs(list) do n[b.name] = (n[b.name] or 0) + 1 end
assert(not n["Boss 267969"] and not n["Boss 268252"], "no trash mob as a boss")
assert(n.Trash == 1 and list[#list].name == "Trash" and list[#list].npc == nil, "one entry Trash at the end, without an NPC")
assert(#list == #D.BossOrder("barrow") + 1, "the game's bosses and the trash: " .. #list)
assert(n["Sonya Darkhallow"] == 1, "a boss of the order once")
assert(ids(D.BossLoot("barrow", "Sonya Darkhallow", 259912)) == "914", ids(D.BossLoot("barrow", "Sonya Darkhallow", 259912)))

assert(ids(D.BossLoot("barrow", "Torment of the Sayaad", 259906)) == "916", "the loot of a fight's other creature is the boss's")

local loot = D.BossLoot("barrow", "Trash")
assert(ids(loot) == "912,913", "the loot of both mobs: " .. ids(loot))
for _, it in ipairs(loot) do
    assert(it.p == nil and it.rate == "Chance unbekannt", "no chance: only windows with rare loot are recorded")
end

-- a name learned later changes nothing; the name of a boss of the order is that boss
NS.DropsLearnNames({ [267969] = "Hügelwächter" })
list = journal("barrow")
assert(list[#list].name == "Trash" and #list == #D.BossOrder("barrow") + 1, "named trash stays trash")

-- a dungeon may hold a rare the order lacks: its unknown NPC stays an entry of its own
assert(ids(D.BossLoot("thanes", "Boss 9300", 9300)) == "915", "a dungeon's unknown NPC keeps its entry")
assert(#D.BossLoot("thanes", "Trash") == 0, "and is no trash there")
