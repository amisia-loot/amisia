--[[clients Vulo_Sturmwind Kim_Eisherz Anna]]
-- F-338 (user 2026-12-20, Onyxia: the raid leader started rounds from his bags right after the kill and nobody got the
-- roll window): the start of a round goes before every other waiting message, so a full queue no longer lets it fall
-- after its 5 s; a lead who may not send in a raid hears why, once per reason.
local VULO, KIM, ANNA = "Vulo Sturmwind", "Kim Eisherz", "Anna"
local LINK = "|cffa335ee|Hitem:32235::::::::70:::::|h[Cursed Vision of Sargeras]|h|r"
local function shown(name) return C(name, "AmisiaRollWindow ~= nil and AmisiaRollWindow:IsShown()") == true end
local function said(name, part)
    return C(name, ("for _, m in ipairs(STUB.messages) do if m:find(%q, 1, true) then return true end end return false"):format(part))
end

BUS.setRaid({ VULO, KIM, ANNA })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 4 }, { name = ANNA, rank = 4 } })
for i, name in ipairs(CLIENTS) do
    C(name, ([[STUB.item(32235, "Cursed Vision of Sargeras", 4)
        STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        STUB.leader = STUB.player == "Vulo Sturmwind"
        STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 3, nil, %d
        STUB.instance = { name = "Onyxia's Lair", type = "raid", id = 249 }
        RandomRoll = function() end
        STUB.fire("GUILD_ROSTER_UPDATE")
        STUB.fire("PLAYER_LOGIN")
        STUB.fire("PLAYER_ENTERING_WORLD")
        STUB.fire("GROUP_ROSTER_UPDATE")]]):format(i))
end
BUS.tick(30)
assert(C(VULO, "NS.IsLootLead()") == true, "group loot without a master looter: the raid leader leads")

-- the lead's queue is full (40 messages wait, at one a second), then a round starts from the bags
C(VULO, [[for i = 1, 40 do NS.CommSend("ZZ", { tostring(i) }, "RAID") end]])
assert(C(VULO, "return NS.CommQueueSize()") > 20, "the queue waits")
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(1.5)
assert(shown(KIM) and shown(ANNA), "the start went first: the raiders see the window")
assert(not said(VULO, "ging nicht rechtzeitig raus"), "nothing to say")
C(VULO, "NS.StopRoll()")
BUS.tick(2)
assert(C(KIM, "local r = AmisiaRollWindow.rows[1].r; return r.done == true"), "the end went first too")
BUS.tick(60)

-- a full queue (200 waiting, review 2026-12-20): the start is not the one that falls
C(VULO, [[for i = 1, 215 do NS.CommSend("ZZ", { tostring(i) }, "RAID") end]])
assert(C(VULO, "return NS.CommQueueSize()") >= 199, "the queue is full")
C(VULO, "STUB.messages = {}")
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(1.5)
assert(shown(KIM) and shown(ANNA), "the start did not fall: the raiders see the window")
assert(not said(VULO, "ging nicht rechtzeitig raus"), "nothing lost")
C(VULO, "NS.StopRoll()")
BUS.tick(240)

-- the lead hands the raid lead to Kim: the round cannot go out any more, the lead hears why, once
C(VULO, "STUB.leader = false; STUB.fire('GROUP_ROSTER_UPDATE')")
BUS.tick(2)
assert(C(VULO, "NS.IsLootLead()") == false)
C(VULO, "STUB.messages = {}")
C(VULO, ("NS.StartRoll(%q, 5)"):format(LINK))
BUS.tick(1)
assert(said(VULO, "Die Raider bekommen keins"), "the lead hears that the raiders get no window")
C(VULO, "NS.StopRoll()")
BUS.tick(8)
C(VULO, "STUB.messages = {}")
C(VULO, ("NS.StartRoll(%q, 5)"):format(LINK))
BUS.tick(1)
assert(not said(VULO, "Die Raider bekommen keins"), "once per reason")
print("roll window queue ok")
