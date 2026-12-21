-- Every boss its portrait (F-170, D-100): the NPC of a boss name (Dungeons.lua D.BossNpc) from the facts'
-- order (DungeonData.lua npcs), else the build's bossNames (BisData.lua), else the id in an item-data name
-- "NPC 4442"; the part Übersicht lists every boss of the game's order (D.JournalBosses), a given boss at
-- its place by name or NPC; each dungeon of a map of several (the halves of Blackrock Spire, the Scarlet
-- Monastery's four wings, D-106) has only its own bosses; the real data: the Scarlet Monastery's wings,
-- Blackrock Spire, the Drowned City and the Sunken Temple have their bosses and NPCs.
local Dn = NS.Dungeons
assert(type(NS.BIS) == "table" and type(NS.BIS.DG) == "table", "the build's data")

---------------------------------------------------------------------------
-- D.BossNpc
---------------------------------------------------------------------------
assert(Dn.BossNpc("smcath", "High Inquisitor Whitemane") == 3977, "the Cathedral's order (its wing of ATT)")
assert(Dn.BossNpc("smcath", "high inquisitor whitemane") == 3977, "names compare without case")
assert(Dn.BossNpc("smcath", "Scarlet Commander Mograine") == 3976, "no encounter: the build's bossNames")
assert(Dn.BossNpc("smgy", "Ironspine") == 6489, "a rare of the Graveyard (the build's bossNames)")
assert(Dn.BossNpc("drowned", "Zul'Alai") == 258905 and Dn.BossNpc("drowned", "Min'loth the Serpent") == 260243)
assert(Dn.BossNpc("bfd", "Geilhast") == 6243, "the client's spelling of Gelihast (boss_alias)")
assert(Dn.BossNpc("thanes", "Infurnus") == 261316 and Dn.BossNpc("thanes", "Magmatus") == 261316,
    "the client's name by the order, the item data's by the build's bossNames")
assert(Dn.BossNpc("ulda", "The Lost Dwarves") == 6906, "a group: Baelog stands for it")
assert(Dn.BossNpc("brd", "Ring of Law") == 10096, "an encounter by its first creature")
assert(Dn.BossNpc("rfk", "NPC 4442") == 4442, "the id of a nameless NPC of the item data")
assert(Dn.BossNpc("scholo", "Lady Illucia Barov") == 10502, "named by the guild's observed kills (D-193)")
assert(Dn.BossNpc("scholo", "Lady Nobody") == nil, "no source names her")
assert(Dn.BossNpc("nowhere", "Zul'Alai") == nil and Dn.BossNpc("smgy", nil) == nil)

---------------------------------------------------------------------------
-- D.JournalBosses
---------------------------------------------------------------------------
local function names(list)
    local out = {}
    for _, b in ipairs(list) do out[#out + 1] = b.name end
    return table.concat(out, ",")
end
local function find(list, name) for _, b in ipairs(list) do if b.name == name then return b end end end
-- the Drowned City without loot for the character: its six bosses in the game's order (DungeonEncounter, D-101),
-- each with its NPC, then its rares ("Pyromancer" Braxton since AllTheThings 212110ee83, Umbra and Gill since 0350e3ff92)
local dr = Dn.JournalBosses("drowned", {})
assert(names(dr) == "Zul'Alai,Var'Taka,Captain Dreadrise,Deathless Guardians,Primeval Elemental,Min'loth the Serpent,\"Pyromancer\" Braxton,Umbra,Gill", names(dr))
for _, b in ipairs(dr) do assert(type(b.npc) == "number" and b.npc > 0 and b.b.npc == b.npc and #b.b.items == 0, b.name) end
-- a given boss at its place by name, another by its NPC, an unknown one after the order
local given = { { name = "Captain Dreadrise", npc = 260042, items = { {} } }, { name = "Odd One", items = {} },
    { name = "Serpent of the Depths", npc = 260243, items = {} } }
dr = Dn.JournalBosses("drowned", given)
assert(names(dr) == "Zul'Alai,Var'Taka,Captain Dreadrise,Deathless Guardians,Primeval Elemental,Serpent of the Depths,\"Pyromancer\" Braxton,Umbra,Gill,Odd One",
    names(dr))
assert(find(dr, "Captain Dreadrise").b == given[1], "the given boss itself")
-- Blackrock Spire: each half only its own bosses (D-106: each its own order)
local lower, upper = Dn.JournalBosses("lbrs", {}), Dn.JournalBosses("ubrs", {})
assert(find(lower, "Highlord Omokk") and not find(lower, "General Drakkisath"), names(lower))
assert(find(upper, "General Drakkisath") and not find(upper, "Highlord Omokk"), names(upper))
local function bossesOnly(list)
    local out = {}
    for _, b in ipairs(list) do if not b.rare then out[#out + 1] = b end end
    return out
end
assert(#bossesOnly(lower) == #Dn.BossOrder("lbrs") and #bossesOnly(upper) == #Dn.BossOrder("ubrs"), "every boss in one half")
-- the rares after the bosses (F-235): every rare of the data once, without loot rows, after the order
local rares = NS.RunTimes.Rares("lbrs")
assert(#rares > 0 and #lower == #Dn.BossOrder("lbrs") + #rares, names(lower))
for i, r in ipairs(rares) do
    local b = lower[#Dn.BossOrder("lbrs") + i]
    assert(b.rare and b.npc == r[1] and b.name == r[2] and #b.b.items == 0, b.name)
end
-- a rare that has loot rows (given) stands once, as the given boss
local withLoot = Dn.JournalBosses("lbrs", { { name = rares[1][2], npc = rares[1][1], items = { {} } } })
local seen = 0
for _, b in ipairs(withLoot) do if b.npc == rares[1][1] then seen = seen + 1 end end
assert(seen == 1 and #withLoot == #lower, "no rare twice")
-- a rare learned in the game joins them (F-235)
AmisiaDB.rares = { v = 1, list = { lbrs = { [99001] = { n = "Gelernter Rarer", t = 100 } } } }
local learned = Dn.JournalBosses("lbrs", {})
assert(#learned == #lower + 1 and learned[#learned].npc == 99001 and learned[#learned].name == "Gelernter Rarer"
    and learned[#learned].rare, names(learned))
AmisiaDB.rares = nil
-- Mor Grayhoof (build 1.60.1.71346) joins the lower half
assert(#Dn.BossOrder("lbrs") == 10 and #Dn.BossOrder("ubrs") == 5, "10 below, 5 above")
-- the Scarlet Monastery: four wings, each its own bosses in the game's order, every boss with its NPC
local wings = { smgy = "Interrogator Vishas,Bloodmage Thalnos", smlib = "Houndmaster Loksey,Arcanist Doan",
    smarm = "Herod", smcath = "High Inquisitor Fairbanks,High Inquisitor Whitemane" }
for key, order in pairs(wings) do
    local list = bossesOnly(Dn.JournalBosses(key, {}))
    assert(names(list) == order, key .. ": " .. names(list))
    for _, b in ipairs(list) do assert(b.npc, key .. ": " .. b.name) end
end
assert(not Dn.BossOrder("sm"), "the old key is gone")
-- known loot of a boss without loot for the character
assert(Dn.KnownLoot("drowned", "Zul'Alai") > 0 and Dn.KnownLoot("drowned", "Deathless Guardians") == 0)
assert(find(Dn.JournalBosses("drowned", {}), "Zul'Alai").b.known > 0)
-- an unknown dungeon: the given bosses as they are
assert(names(Dn.JournalBosses("fake", { { name = "B" }, { name = "A" } })) == "B,A")

---------------------------------------------------------------------------
-- the Sunken Temple (F-183, D-115): a dungeon of the facts with the client's order, every boss its NPC
---------------------------------------------------------------------------
local stOrder = Dn.BossOrder("st")
assert(stOrder and #stOrder == 8 and stOrder[1] == "Atal'alarion", "the client's eight encounters")
local st = Dn.JournalBosses("st", {})
assert(#st == 8, names(st))
for _, b in ipairs(st) do assert(type(b.npc) == "number" and b.npc > 0, "st: " .. b.name) end
assert(find(st, "Avatar of Hakkar") and find(st, "Jammal'an the Prophet") and find(st, "Dreamscythe"), names(st))
assert(Dn.BossNpc("st", "Shade of Eranikus") == 5709, "AllTheThings' spelling Erankikus (boss_alias)")
assert(Dn.BossNpc("st", "Hazzas") == 5722 and Dn.BossNpc("st", "Morphaz") == 5719 and Dn.BossNpc("st", "Weaver") == 5720,
    "the dragons AllTheThings names only as creatures of its encounter Wardens of the Dream")
local stFact
for _, e in ipairs(NS.DUNGEON_FACTS.list) do if e.key == "st" then stFact = e end end
assert(stFact and stFact.inst == 109 and stFact.kind == "party" and type(stFact.lvl) == "number", "map 109, the client's level")
STUB.maps[1435] = { name = "Swamp of Sorrows", mapType = 3 }
NS.Map._reset()
local stDoor, stKey = NS.DungeonEntrance("st")
assert(stDoor and stDoor.map == 1435 and stKey == "I:109", "the entrance in the Swamp of Sorrows")
local _, stStatus = NS.DungeonQuests("st")
assert(stStatus == "ok", "the quest data knows the temple: " .. tostring(stStatus))

print("boss portraits: BossNpc, order, alias, group, nameless, JournalBosses, halves, known loot, Sunken Temple")
