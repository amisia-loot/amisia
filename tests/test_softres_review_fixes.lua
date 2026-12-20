--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- Review 2026-12-20 of the SR round: a handover is the new host's only once the old host confirms it (a late yes gave the
-- round two hosts, an ended round came back); "Laden" of an old raid ends the own round first (it went aside unended and
-- the raiders reserved into nothing); the page's "Entfernen" keeps its own text (test_softres_expiry.lua).
local VULO, KIM, PUG = "Vulo Sturmwind", "Kim Eisherz", "Pug"
local A, B = 900001, 900002
local function said(name, part)
    return C(name, ("for _, m in ipairs(STUB.messages) do if m:find(%q, 1, true) then return true end end return false"):format(part))
end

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
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
C(PUG, ("NS.SRRound.Request('+', %d)"):format(A))
BUS.tick(5)
local id = C(VULO, "NS.SRRound.Hosted().id")

-- 1. Kim answers only after Vulo stopped waiting (60 s): Kim does not lead, Vulo leads on, Pug's next SR lands with Vulo
assert(C(VULO, ("return NS.SRRound.Handover(%q)"):format(KIM)) == true)
BUS.tick(5)
assert(C(KIM, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()") == true, "Kim is asked")
BUS.tick(70)
assert(C(VULO, "NS.SRRound.Giving()") == nil, "Vulo stopped waiting")
C(KIM, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(30)
assert(C(KIM, "NS.SRRound.Hosted()") == nil, "a late yes leads nothing")
assert(C(VULO, "NS.SRRound.Hosted() and NS.SRRound.Hosted().id") == id, "Vulo leads on")
C(PUG, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(4)
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(B)) == PUG, "Pug's SR lands with the one host")

-- 2. Vulo offers, then ends the round before Kim says yes: the yes brings nothing back, Kim hears why
BUS.tick(31)
assert(C(VULO, ("return NS.SRRound.Handover(%q)"):format(KIM)) == true)
BUS.tick(5)
assert(C(KIM, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()") == true)
C(VULO, "NS.SRRound.Finish()")
assert(C(VULO, "NS.SRRound.Giving()") == nil, "the offer goes with the round")
C(KIM, "STUB.messages = {}; AmisiaConfirmFrame.ok:Click()")
BUS.tick(30)
assert(C(KIM, "NS.SRRound.Hosted()") == nil and C(VULO, "NS.SRRound.Hosted()") == nil, "the ended round stays ended")
assert(said(KIM, "Übergabe kam nicht zustande"), "Kim hears it")
BUS.tick(10)
assert(C(PUG, "NS.SRRound.View()") == nil, "Pug's window has no round")

-- 3. "Laden" of an old raid while the own round runs: the round ends for the raid first, the loaded list runs none
C(VULO, "NS.SoftResArchive()")
assert(C(VULO, "return #NS.SoftResHistory()") >= 1)
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
assert(C(PUG, "NS.SRRound.View() ~= nil"), "Pug sees the new round")
C(VULO, "NS.SoftResRestoreOld(1)")
BUS.tick(5)
assert(C(VULO, "NS.SRRound.Hosted()") == nil and C(VULO, "AmisiaDB.softres.round") == nil, "no round runs")
assert(C(VULO, "for _, e in ipairs(NS.SoftResHistory()) do if e.list.round then return false end end return true"),
    "nothing aside keeps a running round")
assert(C(PUG, "NS.SRRound.View()") == nil, "the raid heard the end")

-- 4. F-340: Pug misses the "deleted" (Vulo's client held it in a fight longer than its 30 s): a repeat takes the copy away
C(VULO, "AmisiaDB.softres = nil")
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
BUS.tick(6)
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "Pug holds a live copy")
BUS.lock(true)
C(VULO, "NS.ClearSoftRes()")
BUS.tick(40)
BUS.lock(false)
BUS.tick(5)
assert(C(PUG, "AmisiaDB.softres == nil"), "the repeat reached Pug: the deleted list is gone")
print("softres review fixes ok")
