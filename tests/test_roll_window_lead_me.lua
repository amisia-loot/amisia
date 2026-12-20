--[[clients Vulo_Sturmwind Fraktur Kim_Eisherz]]
-- F-340: Fraktur (officer, assistant) leads the loot by "Immer ich" (loot.lead "me"). Kim trusts such a lead only by his
-- hello with "L" (Need.lua) when no recording runs; a Kim who came after that hello refused Fraktur's rounds without a word. Now the hello goes
-- first, before the round.
local VULO, FRAK, KIM = "Vulo Sturmwind", "Fraktur", "Kim Eisherz"
local LINK = "|cffa335ee|Hitem:32235::::::::70:::::|h[Cursed Vision of Sargeras]|h|r"
local function shown(name) return C(name, "AmisiaRollWindow ~= nil and AmisiaRollWindow:IsShown()") == true end

BUS.setRaid({ VULO, FRAK, KIM })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 1 }, { name = KIM, rank = 4 } })
for i, name in ipairs(CLIENTS) do
    C(name, ([[STUB.item(32235, "Cursed Vision of Sargeras", 4)
        STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Kim Eisherz"
        STUB.leader = STUB.player == "Vulo Sturmwind"
        STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 3, nil, %d
        STUB.instance = { name = "Onyxia's Lair", type = "raid", id = 249 }
        RandomRoll = function() end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD")
        STUB.fire("GROUP_ROSTER_UPDATE")]]):format(i))
end
BUS.tick(30)
C(FRAK, "NS.Set('loot.lead', 'me')")
assert(C(FRAK, "NS.IsLootLead()") == true, "Fraktur leads by Immer ich")
BUS.tick(150)
-- no raid recording runs (with one Fraktur keeps it and is trusted as its keeper), and Kim knows no hello of Fraktur's (he came later)
C(KIM, "NS.SyncKeeperName = function() return nil end")
C(KIM, [[for n in pairs(AmisiaDB.sync.seen or {}) do if n:find("Fraktur", 1, true) then AmisiaDB.sync.seen[n] = nil end end]])
assert(C(KIM, "NS.IsLootLeadName('Fraktur')") == false, "Kim does not know Fraktur as the loot lead")
assert(C(FRAK, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(2)
assert(shown(KIM), "Kim takes Fraktur's round: the hello went first")
assert(C(KIM, "NS.IsLootLeadName('Fraktur')") == true)
print("roll window lead me ok")
