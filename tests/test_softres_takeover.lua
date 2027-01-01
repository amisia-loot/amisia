--[[clients Vulo_Sturmwind Kim_Eisherz Otto_Anders Pug]]
-- Taking an SR round over whose host is gone (F-428, D-327): nothing of it shows while the host is there; offline or out of the group,
-- an officer, the raid leader or the master looter takes it with every reservation under a higher round id; the raiders follow; the old
-- host gives his up when he is back, also after the new one ended it; two who click at once end with one host; a host who is back in
-- time keeps his round; a hidden round cannot be taken over but holds nobody up.
local VULO, KIM, OTTO, PUG = "Vulo Sturmwind", "Kim Eisherz", "Otto Anders", "Pug"
local ALL = { VULO, KIM, OTTO, PUG }
local A, B, C3, D4 = 900001, 900002, 900003, 900004
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

BUS.setRaid(ALL)
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 }, { name = OTTO, rank = 1 } })
local function dress(name)
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Pug"
        if not STUB.officer then NS.Set("ui.view", "raider"); STUB.inGuild = false end
        STUB.leader = false
        for id = 900001, 900005 do STUB.item(id, "Item " .. id, 4) end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
-- Everybody is raid assistant, so Pug, out of the guild, can check them too.
local function assistants()
    for _, name in ipairs(CLIENTS) do
        C(name, [[for _, m in ipairs(STUB.roster) do if m.name ~= "Pug" then m.rank = 1 end end; STUB.fire("GROUP_ROSTER_UPDATE")]])
    end
end
for _, name in ipairs(CLIENTS) do dress(name) end
assistants()
BUS.tick(30)

-- gone: offline in everybody's raid, and nothing reaches him
local function offline(who, off)
    local there = {}
    for _, n in ipairs(ALL) do if not (off and n == who) then there[#there + 1] = n end end
    BUS.raid = there
    for _, name in ipairs(CLIENTS) do
        C(name, ([[for _, m in ipairs(STUB.roster) do if m.name == %q then m.online = %s end end
            STUB.fire("GROUP_ROSTER_UPDATE")]]):format(who, tostring(not off)))
    end
end
-- back after a lost connection: a new client with the saved round
local function back(who)
    offline(who, false)
    BUS.reload(who)
    assistants()
end
local function hosts()
    local out = {}
    for _, n in ipairs(ALL) do if C(n, "return NS.SRRound.Hosted() ~= nil") then out[#out + 1] = n end end
    return table.concat(out, ",")
end
local function hostId(n) return C(n, "return NS.SRRound.Hosted() and NS.SRRound.Hosted().id") end
local function lost(n) return C(n, "return NS.SRRound.Lost() ~= nil") end
local function sees(n) return C(n, "return NS.SRRound.View() and NS.SRRound.View().hostName") end
local function total(n) return C(n, "return AmisiaDB.softres and AmisiaDB.softres.count or 0") end
local function said(n, part)
    return C(n, ("local k = 0; for _, m in ipairs(STUB.messages) do if m:find(%q, 1, true) then k = k + 1 end end; return k"):format(part))
end
local function raidLines(n, part)
    return C(n, ("local k = 0; for _, c in ipairs(STUB.chat) do if c.text:find(%q, 1, true) then k = k + 1 end end; return k"):format(part))
end

assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2, extra = { 900004 }, hard = { 900005 } })") == true)
BUS.tick(15)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
C(PUG, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(5)
local first = hostId(VULO)

-- the host is there: no takeover anywhere, his "Übergeben..." as ever
assert(not lost(KIM) and not lost(OTTO) and not lost(PUG), "nothing to take over")
local ok, why = C(KIM, "return NS.SRRound.TakeOver()")
assert(ok == nil and has(why, "wieder da"), "refused while he is there")
C(KIM, "NS.SRRound.Window.Show()")
assert(C(KIM, "return AmisiaSRRoundFrame.take:IsShown()") == false, "no button")
C(VULO, "NS.SRRound.Window.Show()")
assert(C(VULO, "return AmisiaSRRoundFrame.give:IsShown() and not AmisiaSRRoundFrame.take:IsShown()") == true, "the handover stays")

-- offline: the officers can, a raider cannot; the chat says it once, after a moment
offline(VULO, true)
BUS.tick(6)
assert(lost(KIM) and lost(OTTO) and not lost(PUG), "who may")
assert(said(KIM, "ist offline, die SR-Runde läuft noch") == 0, "not at once")
assert(C(KIM, "return AmisiaSRRoundFrame.take:IsShown()") == true, "the button")
assert(C(PUG, "return NS.SRRound.View().stale") == true, "a raider sees that nobody answers")
BUS.tick(40)
assert(said(KIM, "ist offline, die SR-Runde läuft noch") == 1, "the hint, once")
assert(said(PUG, "ist offline, die SR-Runde läuft noch") == 0, "not for a raider")

-- Kim takes it
C(KIM, "STUB.chat = {}; AmisiaSRRoundFrame.take:Click()")
assert(has(C(KIM, "return AmisiaConfirmFrame.text:GetText()"), "Vulo Sturmwind ist offline. Die SR-Runde"), "the question")
assert(has(C(KIM, "return AmisiaConfirmFrame.text:GetText()"), "2 Reservierungen"), "with the number")
C(KIM, "AmisiaConfirmFrame.ok:Click()")
assert(hostId(KIM) == nil, "not before the others could object")
BUS.tick(15)
local second = hostId(KIM)
assert(second and second > first, "Kim leads it under a higher id")
assert(C(KIM, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM and C(KIM, ("return NS.ReservedBy(%d)[1]"):format(B)) == PUG, "every reservation")
assert(C(KIM, "return NS.HardReserveOf(900005) ~= nil and NS.SRRound.Hosted().extra[1] == 900004 and NS.SRRound.Hosted().max == 2") == true, "the round's rules")
assert(raidLines(KIM, "SR-Runde jetzt bei Kim Eisherz") > 0, "the raid hears it")
assert(sees(PUG) == KIM and sees(OTTO) == KIM, "the raiders follow")
assert(C(PUG, ("return NS.SRRound.MineCount(NS.SRRound.View(), %d)"):format(B)) == 1, "Pug's reservation stands")
C(PUG, ("NS.SRRound.Request('+', %d)"):format(C3))
BUS.tick(4)
assert(C(KIM, ("return NS.ReservedBy(%d)[1]"):format(C3)) == PUG, "and the next one lands with Kim")
assert(#C(OTTO, "return AmisiaDB.softresHistory") == 0, "no double among the old raids")
-- an older client refuses an SS with more fields: the ids taken over go as a message of their own
for _, m in ipairs(BUS.sent) do
    if m.kind == "SS" and m.sender == KIM then
        local _, n = m.text:gsub("\t", "")
        assert(n == 8, "eight fields in SS")
    end
end

-- Vulo is back with his saved round: he gives it up, nobody follows him
back(VULO)
assert(hostId(VULO) == first, "his save still has it")
BUS.tick(30)
assert(hosts() == KIM, "one host: " .. hosts())
assert(said(VULO, "Kim Eisherz hat sie übernommen") == 1, "Vulo hears it")
assert(sees(VULO) == KIM and sees(PUG) == KIM)
assert(C(VULO, "return AmisiaDB.softres.from") == KIM and total(VULO) == 3, "with Kim's list")
C(VULO, ("NS.SRRound.Request('+', %d)"):format(A))
BUS.tick(4)
assert(total(KIM) == 4, "he reserves like everybody")

-- Kim goes, Otto and Vulo click in the same moment: one of them leads, the raid hears one
offline(KIM, true)
BUS.tick(6)
for _, n in ipairs({ OTTO, VULO }) do assert(C(n, "STUB.chat = {}; return NS.SRRound.TakeOver()") == true, n) end
BUS.tick(20)
assert(hosts() == KIM .. "," .. OTTO, "Otto by name, Kim only in her own client: " .. hosts())
assert(said(VULO, "Otto Anders übernimmt sie gerade") == 1)
assert(raidLines(VULO, "SR-Runde jetzt bei") == 0, "no second line in the raid")
assert(total(OTTO) == 4 and sees(VULO) == OTTO and sees(PUG) == OTTO)
local third = hostId(OTTO)
assert(C(OTTO, "return table.concat(AmisiaDB.srTook[#AmisiaDB.srTook].ids, ',')") == first .. "," .. second, "both rounds before")

-- Otto ends it, a /reload, then Kim comes back: her round does not start again
C(OTTO, "NS.SRRound.Close(); NS.SRRound.Finish()")
BUS.tick(5)
BUS.reload(OTTO)
assistants()
assert(C(OTTO, "return #AmisiaDB.srTook[#AmisiaDB.srTook].ids") == 2, "kept over a /reload")
assert(not lost(VULO) and sees(PUG) == nil, "an ended round is nobody's to take")
back(KIM)
BUS.tick(20)
assert(hosts() == "", "nobody leads: " .. hosts())
assert(said(KIM, "und inzwischen beendet") == 1, "Kim hears it")
assert(sees(PUG) == nil and C(PUG, "return AmisiaSRRoundFrame == nil or not NS.SRRound.View()") == true, "the raiders see no old round")

-- two who did not hear each other: the higher id goes on, the other gives up
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(10)
C(PUG, ("NS.SRRound.Request('+', %d)"):format(D4))
BUS.tick(4)
offline(VULO, true)
BUS.tick(6)
BUS.drop(function(m) return m.sender == KIM or m.sender == OTTO end)
assert(C(OTTO, "return NS.SRRound.TakeOver()") == true)
BUS.tick(2)
assert(C(KIM, "return NS.SRRound.TakeOver()") == true)
BUS.tick(6)
assert(hostId(KIM) and hostId(OTTO) and hostId(KIM) > hostId(OTTO), "both lead")
BUS.drop(nil)
BUS.tick(75)
assert(hostId(KIM) and not hostId(OTTO), "one is left")
assert(sees(PUG) == KIM and sees(OTTO) == KIM and total(KIM) == 1, "with the reservation")
back(VULO)
BUS.tick(30)
assert(hosts() == KIM, "and Vulo follows too: " .. hosts())

-- back in time: he keeps his round
offline(KIM, true)
BUS.tick(6)
assert(C(OTTO, "return NS.SRRound.TakeOver()") == true)
BUS.tick(1)
offline(KIM, false)
BUS.tick(10)
assert(hosts() == KIM, "Kim is back before the three seconds are over")
assert(said(OTTO, "nicht übernommen: Kim Eisherz führt sie") == 1)

-- a boss fight: not now
offline(KIM, true)
BUS.tick(6)
BUS.lock(true)
ok, why = C(OTTO, "return NS.SRRound.TakeOver()")
assert(ok == nil and has(why, "Bosskampf"))
BUS.lock(false)

-- out of the group: still there to take, also for who opens the window only then
BUS.setRaid({ VULO, OTTO, PUG })
assistants()
BUS.tick(6)
assert(C(OTTO, "return NS.SRRound.View() == nil and NS.SRRound.Lost().why") == "left")
C(OTTO, "NS.SRRound.Window.Show()")
assert(has(C(OTTO, "return AmisiaSRRoundFrame.state:GetText()"), "lässt sich übernehmen"), "the window says so")
C(OTTO, "AmisiaSRRoundFrame.take:Click()")
assert(has(C(OTTO, "return AmisiaConfirmFrame.text:GetText()"), "hat die Gruppe verlassen"))
C(OTTO, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(15)
assert(hostId(OTTO) and total(OTTO) == 1 and sees(PUG) == OTTO, "Otto leads it")
-- the normal handover goes on with the same id and remembers the rounds before
C(OTTO, ("NS.SRRound.Handover(%q)"):format(VULO))
BUS.tick(5)
local id = hostId(OTTO)
C(VULO, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(10)
assert(hostId(VULO) == id and not hostId(OTTO), "handed over as ever")
assert(C(VULO, "local e = AmisiaDB.srTook[#AmisiaDB.srTook]; return e.mine and e.hand") == 1, "handed over once")
assert(C(OTTO, "return AmisiaDB.srTook[#AmisiaDB.srTook].mine") == nil, "no longer Otto's")
C(VULO, "NS.SRRound.Finish()")
BUS.tick(5)

-- a hidden round: only its host knows the entries; offline he blocks no new round
BUS.setRaid(ALL)
assistants()
C(KIM, "NS.SRRound.Finish(); AmisiaDB.softres = nil")
BUS.tick(5)
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 1, hidden = true })") == true)
BUS.tick(10)
assert(C(OTTO, "return NS.SRRound.OtherHost()") == VULO)
offline(VULO, true)
BUS.tick(6)
assert(not lost(OTTO) and C(OTTO, "return NS.SRRound.OtherHost()") == nil, "not taken over, not in the way")
assert(C(OTTO, "return NS.SRRound.Start({ key = 'barrow', max = 1 })") == true, "a new one starts")
BUS.tick(10)
assert(sees(PUG) == OTTO)
