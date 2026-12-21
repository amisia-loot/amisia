-- F-345 (D-254): the Waylaid Crates with their bundles and counts, the Craftsman's Writs of the own faction with the
-- item asked and the customer, the trade camp's one-time quests, the trade faction's standing, the specialisations
-- (known, locked, missing, quests of the own faction, what to bring), the reputation measured at a writ's turn-in
-- (kept per writ, shown "approx" for another writ of its rank) and the item tooltip (only for crates and writs, off
-- with the setting). Hand-made data, not real.
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
local P = NS.PROFESSIONS
P.CRATE = { [248682] = "1:0:5:248765:80201.80200:2447:20,765:10", [248702] = "1:1:10:248770:80201.80200:2996:20",
    [248699] = "4:0:0:0:0.0:" }
P.WRIT = { [264020] = "94220:3471:1:2:164:80502::10:0:", [264023] = "94223:15869:1:2:164:0:H:20:0:1429/2620/3620",
    [264030] = "94230:2853:1:3:164:80502::20:0:", [264031] = "94231:2853:1:2:164:0::10:0:1429/1000/1000" }
P.FAVORQ = { [98247] = "50|A|0|80201|Shipping Label", [100360] = "25|A|98247|80201|You're Hired!",
    [98248] = "50|H|0|80200|Shipping Label" }
P.TFAC = { A = 2586, H = 2587 }
P.SPEC = { [9787] = "164:smith:0:225:40:5284.5302:2663", [9788] = "164:smith:0:225:40:5283:",
    [17039] = "164:master:9787:250:50:5307:" }
P.QC = { [5284] = "3853:4,7941:2" }
P.Q = { [5284] = "The Way of the Weaponsmith|40|A|80502|1429:4980:4500", [5302] = "The Way of the Weaponsmith|40|H|80200|",
    [5283] = "The Art of the Armorsmith|40|A|80502|", [5307] = "Corruption|50||80502|" }
NS.PROF_FAVOR_ITEMS = { [248682] = 1, [248702] = 1, [248699] = 1, [248765] = 2, [248770] = 2, [264020] = 3, [264023] = 3,
    [264030] = 3, [264031] = 3 }
NS.PROF_WRIT_QUESTS = { [94220] = 264020, [94223] = 264023, [94230] = 264030, [94231] = 264031 }
NS.Prof._reset()
for id, name in pairs({ [2447] = "Friedensblume", [765] = "Silberblatt", [2996] = "Leinenstoffballen", [3471] = "Kupferkettenweste",
    [2853] = "Kupferarmschienen", [248682] = "Gestohlene Kiste: Lehrlingskräuter", [264020] = "Handwerksauftrag: Kupferkettenweste",
    [3853] = "Mondstahlbreitschwert" }) do
    STUB.items[id] = { name = name, quality = 1 }
end
local PF = NS.ProfFavor
assert(PF and PF.Available(), "the data has crates")

-- crates: 25 Peacebloom in bags and bank, 3 Silverleaf, one crate carried
STUB.bags[0] = { 248682, 765, 765, 765 }
STUB.bank[2447] = 25
local c = PF.Crate(248682)
assert(c.tier == 1 and not c.made and c.favor == 5 and c.sealed == 248765 and c.have == 1, "the crate's fields and count")
assert(c.npc and c.npc.name == "Hilda", "the Alliance's turn-in NPC")
assert(c.bundles[1].item == 2447 and c.bundles[1].n == 20 and c.bundles[1].have == 25 and c.bundles[1].enough, "enough Peacebloom (bank)")
assert(c.bundles[2].have == 3 and not c.bundles[2].enough and c.full, "not enough Silverleaf, but the crate can be filled")
local list = PF.Crates()
assert(list[1].item == 248682 and #list == 3, "the carried crate first")
assert(list[2].item == 248702 and list[2].made and list[3].tier == 4, "then by tier, raw before made goods")
assert(#PF.Crate(248699).bundles == 0, "a crate without bundles")
STUB.faction = "Horde"
assert(PF.Crate(248682).npc.name == "Gor'mak", "the Horde's turn-in NPC")
STUB.faction = "Alliance"
-- the sealed crate names its crate; two sealed crates count once, not at every crate of their tier
assert(PF.SealedCrate(248765).item == 248682 and PF.SealedCrate(3471) == nil)
STUB.bags[2] = { 248765, 248765 }
local sealed = PF.Sealed()
assert(#sealed == 1 and sealed[1].item == 248765 and sealed[1].n == 2 and sealed[1].favor == 5, "one row per sealed crate")
assert(PF.Crates()[2].have == 0 and PF.Crates()[2].item == 248702, "a sealed crate does not make its tier's crates carried")
STUB.bags[2] = nil

-- writs: the Horde's writ is not shown to the Alliance; one carried, one taken
STUB.bags[1] = { 264030 }
STUB.questsActive[94231] = true
local writs = PF.Writs()
local ids = {}
for i, w in ipairs(writs) do ids[i] = w.writ end
assert(#writs == 3, "the Horde's writ is left out: " .. table.concat(ids, ","))
assert(writs[1].writ == 264031 and writs[2].writ == 264030, "taken (rank 2) and carried (rank 3) first, by rank")
assert(writs[3].writ == 264020 and writs[3].npc.name == "Brikk" and writs[3].item == 3471, "the customer from N")
local w31 = PF.Writ(264031)
assert(w31.npc == nil and w31.point.map == 1429 and math.abs(w31.point.x - 0.1) < 1e-9, "without a customer: the place")
assert(writs[3].recipe and writs[3].recipe.spell == 3321, "the data's recipe that makes the item")
assert(PF.Rep(writs[3]) == nil, "no reputation known yet")

-- the reputation measured at the turn-in: the line first, then QUEST_TURNED_IN; the trade faction's name
_G.FACTION_STANDING_INCREASED = "Euer Ruf bei der Fraktion '%s' hat sich um %d verbessert."
_G.GetFactionInfoByID = function(id)
    if id == 2586 then return "Azeroth-Handelsbehörde", "", 5, 3000, 9000, 4200 end
end
STUB.fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Euer Ruf bei der Fraktion 'Sturmwind' hat sich um 10 verbessert.")
STUB.fire("QUEST_TURNED_IN", 94220, 0, 0)
assert(not (AmisiaDB.prof and AmisiaDB.prof.writRep and AmisiaDB.prof.writRep[264020]), "another faction's gain does not count")
STUB.fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Euer Ruf bei der Fraktion 'Azeroth-Handelsbehörde' hat sich um 75 verbessert.")
assert(AmisiaDB.prof.writRep[264020] == 75, "the writ's gain kept")
assert(PF.Rep(PF.Writ(264020)) == 75)
local r, approx = PF.Rep(PF.Writ(264031))
assert(r == 75 and approx == true, "another writ of rank 2: about the same")
assert(PF.Rep(PF.Writ(264030)) == nil, "rank 3 still unknown")
-- a quest that is no writ's changes nothing, and its gain is not given to a writ turned in right after
STUB.fire("QUEST_TURNED_IN", 12345, 0, 0)
STUB.fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Euer Ruf bei der Fraktion 'Azeroth-Handelsbehörde' hat sich um 200 verbessert.")
assert(AmisiaDB.prof.writRep[264020] == 75 and AmisiaDB.prof.writRep[264030] == nil)
STUB.fire("QUEST_TURNED_IN", 12346, 0, 0)
STUB.fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Euer Ruf bei der Fraktion 'Azeroth-Handelsbehörde' hat sich um 50 verbessert.")
STUB.fire("QUEST_TURNED_IN", 94230, 0, 0)
assert(AmisiaDB.prof.writRep[264030] == nil, "the gain before belonged to another quest")
-- a higher reading later (a bonus) keeps the smaller one
STUB.tick(5)
STUB.fire("QUEST_TURNED_IN", 94220, 0, 0)
STUB.fire("CHAT_MSG_COMBAT_FACTION_CHANGE", "Euer Ruf bei der Fraktion 'Azeroth-Handelsbehörde' hat sich um 82 verbessert.")
assert(AmisiaDB.prof.writRep[264020] == 75, "the smallest reading stays")
-- the load check drops what is no whole writ id and gain
AmisiaDB.prof.writRep.x, AmisiaDB.prof.writRep[5] = 3, 0
NS.ProfFavorLoaded(AmisiaDB)
assert(AmisiaDB.prof.writRep.x == nil and AmisiaDB.prof.writRep[5] == nil and AmisiaDB.prof.writRep[264020] == 75)

-- the standing
local st = PF.Standing()
assert(st.name == "Azeroth-Handelsbehörde" and st.standing == 5 and st.value == 1200 and st.max == 6000)

-- the trade camp's quests: the Alliance's in chain order, done marked
STUB.questsDone[98247] = true
local intro = PF.Intro()
assert(#intro == 2 and intro[1].quest == 98247 and intro[1].done and intro[2].quest == 100360 and not intro[2].done)
assert(intro[1].favor == 50 and intro[1].npc.name == "Hilda")

-- specialisations: Weaponsmith known locks Armorsmith; the master path needs it; the Alliance's quest with its cost
_G.IsPlayerSpell = function(id) return id == 9787 end
assert(PF.HasSpecs(164) and not PF.HasSpecs(171))
local specs = PF.Specs(164)
local by = {}
for _, p in ipairs(specs) do by[p.spell] = p end
assert(by[9787].known and not by[9787].locked and by[9788].locked == by[9787], "the other path of the choice is locked")
assert(by[17039].missing == nil, "the master path's need is known")
assert(specs[#specs].spell == 17039, "a path that needs another last")
assert(#by[9787].quests == 1 and by[9787].quests[1].quest == 5284, "only the Alliance's quest")
local cost = by[9787].quests[1].cost
assert(cost[1].item == 3853 and cost[1].n == 4 and cost[2].n == 2, "what to bring")
assert(by[9787].unlocks[1] == 2663 and by[9787].level == 40 and by[9787].rank == 225)
_G.IsPlayerSpell = function() return false end
assert(PF.Specs(164)[3].missing == 9787, "without Weaponsmith the master path needs it")

-- the tooltip: only crates and writs, off with the setting
local lines = {}
local tip = { AddLine = function(_, text) lines[#lines + 1] = text end }
assert(PF.Tooltip(tip, 248682) == true)
assert(lines[1] == "Füllen mit einem von:" and lines[2]:find("20x Friedensblume", 1, true) and lines[4]:find("Gunst: 5", 1, true),
    table.concat(lines, " | "))
lines = {}
assert(PF.Tooltip(tip, 264020) == true and lines[1]:find("Kupferkettenweste", 1, true) and lines[2]:find("Brikk", 1, true)
    and lines[3] == "Ruf: +75", table.concat(lines, " | "))
lines = {}
assert(PF.Tooltip(tip, 248765) == true and lines[1]:find("Gunst: 5", 1, true), "the sealed crate")
assert(PF.Tooltip(tip, 2447) == false, "a bundle is no crate")
NS.Set("prof.favorTooltip", false)
assert(PF.Tooltip(tip, 248682) == false, "off with the setting")
NS.Set("prof.favorTooltip", true)

-- the page: the views open and fill
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
NS.Dispatch("berufe kisten")
local f = NS.PageFrame("professions")
assert(f and f:IsShown() and AmisiaDB.settings.professions.view == "crates", "/amisia berufe kisten")
assert(f.fvView:IsShown() and f.tabFavor.on and f.fvCrates.on and not f.list:IsShown(), "the crates' view under Händlergunst")
local heads, rows = {}, 0
for _, e in ipairs(f.fvList.items) do
    if e.head then heads[#heads + 1] = e.head elseif e.crate then rows = rows + 1 end
end
assert(table.concat(heads, ",") == "Einmalige Quests am Handelsposten,In deinen Taschen,Lehrling,Fachmann", table.concat(heads, ","))
assert(f.fvList.items[3].intro and f.fvList.items[3].intro.quest == 100360, "the open quest of the chain")
assert(rows == 3 and has(f.fvCounts:GetText(), "3 Kisten · 1 bei dir"), f.fvCounts:GetText())
NS.Dispatch("berufe handwerk")
assert(AmisiaDB.settings.professions.view == "writs" and f.fvWrits.on and f.fvView:IsShown())
assert(has(f.fvCounts:GetText(), "3 Handwerksaufträge · 2 bei dir"), f.fvCounts:GetText())
-- the favor's recipes show the switch, the writs' "Rezept" opens the recipe
NS.Dispatch("berufe gunst")
assert(f.swRec:IsShown() and f.swCrates:IsShown() and f.list:IsShown() and not f.fvView:IsShown(), "the switch beside the counts")
NS.Dispatch("berufe schmiedekunst")
assert(not f.swRec:IsShown() and f.specLink:IsShown(), "a profession with specialisations: the link in its head")
f.specLink:Click()
assert(AmisiaDB.settings.professions.view == "specs" and f.fvView:IsShown() and not f.fvCrates:IsShown())
local first = f.fvList.items[1]
assert(first.path and first.path.spell == 9787, "the paths in the list")
assert(has(f.fvCounts:GetText(), "Schmiedekunst: Spezialisierung"), f.fvCounts:GetText())
NS.Dispatch("berufe alchimie")
assert(not f.specLink:IsShown(), "no specialisations: no link")
print("test_prof_favor ok")
