--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- Handing the SR round over (F-317, spec 2026-12-16-sr-uebergabe, D-237): Vulo Sturmwind (officer, raid leader) offers
-- his round to Kim Eisherz (officer); a change while the offer waits reaches Kim; Kim says yes and leads it with the same
-- round id; the raiders follow him; "!sr" to Vulo points to Kim; a "no" keeps the round where it is; the question
-- comes when another takes over the loot.
local VULO, KIM, PUG = "Vulo Sturmwind", "Kim Eisherz", "Pug"
local A, B, C3, D4 = 900001, 900002, 900003, 900004
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

BUS.setRaid({ VULO, KIM, PUG })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Pug"
        if not STUB.officer then NS.Set("ui.view", "raider") end
        if STUB.player == "Pug" then STUB.inGuild = false end
        STUB.leader = STUB.player == "Vulo Sturmwind"
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        for id = 900001, 900004 do STUB.item(id, "Item " .. id, 4) end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(30)

assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2, extra = { 900004 }, hard = { 900003 } })") == true)
BUS.tick(15)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
C(PUG, ("NS.SRRound.Request('+', %d); NS.SRRound.Request('n', 0)"):format(B))
BUS.tick(5)
local id = C(VULO, "NS.SRRound.Hosted().id")

-- who can take it: Kim (officer with Amisia), not Pug
assert(C(VULO, "local c = NS.SRRound.HandoverCandidates(); return #c == 1 and c[1]") == KIM, "Kim is the one")

-- the offer, a change while it waits, then Kim's yes
assert(C(VULO, ("return NS.SRRound.Handover(%q)"):format(KIM)) == true)
C(PUG, ("NS.SRRound.Request('+', %d)"):format(C3))   -- a hard reserve: refused, nothing changes
C(KIM, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(5)
assert(C(KIM, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()") == true, "Kim is asked")
assert(has(C(KIM, "return AmisiaConfirmFrame.text:GetText()"), "übergibt dir die SR-Runde"), "the question")
C(KIM, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(10)
assert(C(KIM, "NS.SRRound.Hosted() and NS.SRRound.Hosted().id") == id, "Kim leads it, the same round")
assert(C(KIM, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM and C(KIM, ("return #NS.ReservedBy(%d)"):format(B)) == 2,
    "every reservation, the one made while the offer waited too")
assert(C(KIM, "NS.HardReserveOf(900003) ~= nil and NS.SRRound.Hosted().extra[1] == 900004"), "hard reserves and own items")
assert(C(KIM, "NS.SRRound.Hosted().none['Pug'] == nil"), "Pug's 'nothing' went with his reservation")
assert(C(KIM, "NS.SRRound.CanCancel()") == false, "no Abbrechen after a handover")
assert(C(VULO, "NS.SRRound.Hosted()") == nil, "Vulo leads nothing any more")
assert(C(VULO, "AmisiaDB.softres.from") == KIM, "Vulo keeps the list as Kim's")
assert(C(KIM, [[for _, c in ipairs(STUB.chat) do if c.text:find("SR-Runde jetzt bei Kim Eisherz", 1, true) then return true end end]]),
    "the raid hears it")

-- the raiders follow Kim
assert(C(PUG, "NS.SRRound.View().hostName") == KIM, "Pug's window shows Kim")
C(PUG, ("NS.SRRound.Request('+', %d)"):format(D4))
BUS.tick(4)
assert(C(KIM, ("return NS.ReservedBy(%d)[1]"):format(D4)) == PUG, "Pug's next SR lands with Kim")

-- "!sr" to Vulo: where to whisper now
C(VULO, [[STUB.chat = {}; STUB.fire("CHAT_MSG_WHISPER", "!sr |cffa335ee|Hitem:900001::::::::60:::::|h[Item]|h|r", "Pug")]])
BUS.tick(2)
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do if c.target == "Pug" and c.text:find("führt jetzt Kim Eisherz", 1, true) then return true end end]]),
    "the hint")

-- Kim offers it back, Vulo says no: Kim keeps it
assert(C(KIM, ("return NS.SRRound.Handover(%q)"):format(VULO)) == true)
BUS.tick(5)
assert(C(VULO, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()") == true)
C(VULO, "AmisiaConfirmFrame.cancel:Click()")
BUS.tick(5)
assert(C(KIM, "NS.SRRound.Hosted() ~= nil and NS.SRRound.Giving() == nil"), "Kim leads on")
assert(C(VULO, "NS.SRRound.Hosted()") == nil)

-- one who may not run a round says no by himself: Pug
assert(C(KIM, "NS.SRRound.CanHost()") == true)
BUS.tick(31)
assert(C(KIM, ("return NS.SRRound.Handover(%q)"):format(PUG)) == true)
BUS.tick(5)
assert(C(KIM, "NS.SRRound.Giving() == nil and NS.SRRound.Hosted() ~= nil"), "Pug refused at once")

-- the question when another takes over the loot
C(KIM, [[NS.LootLeadNow = function() return "Vulo Sturmwind" end; STUB.fire("PARTY_LOOT_METHOD_CHANGED")]])
BUS.tick(3)
assert(C(KIM, "AmisiaConfirmFrame:IsShown()") == true and has(C(KIM, "return AmisiaConfirmFrame.text:GetText()"), "leitet jetzt den Loot"),
    "asked when Vulo leads the loot")
C(KIM, "AmisiaConfirmFrame.cancel:Click()")
BUS.tick(3)
C(KIM, [[STUB.fire("PARTY_LOOT_METHOD_CHANGED")]])
BUS.tick(3)
assert(C(KIM, "AmisiaConfirmFrame:IsShown()") == false, "asked once per new lead")
