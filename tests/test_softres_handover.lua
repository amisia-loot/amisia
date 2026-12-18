--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- Handing the SR round over (F-317, spec 2026-12-16-sr-uebergabe, D-237): Vulo Sturmwind (officer, raid leader) offers
-- his round to Kim Eisherz (officer); a change while the offer waits reaches Kim; Kim says yes and leads it with the same
-- round id; the raiders follow him; "!sr" to Vulo points to Kim; a "no" keeps the round where it is; no question comes
-- by itself when another leads the loot, and a group's leader who is no officer is no candidate.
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
-- by the button "Übergeben..." and its menu, as a player does (2.154.0 to 2.157.0 the menu raised a Lua error)
assert(C(VULO, "NS.SRRound.Window.Show(); AmisiaSRRoundFrame.give:Click()") == nil)
assert(C(VULO, "return AmisiaMenu:IsShown() and AmisiaMenu.buttons[1].label:GetText()"):find("Aus dem Raid kann übernehmen:", 1, true), "the head")
local line = C(VULO, "return AmisiaMenu.buttons[2].label:GetText()")
assert(has(line, KIM) and has(line, "Offizier"), "Kim and why: " .. tostring(line))
C(VULO, "AmisiaMenu.buttons[2]:Click()")
assert(C(VULO, "return NS.SRRound.Giving() ~= nil") == true, "the click offers the round")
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

-- only an officer, the raid leader or the master looter: Pug (no officer, the group's leader in a party) is none
BUS.tick(31)
local ok, why = C(KIM, ("return NS.SRRound.Handover(%q)"):format(PUG))
assert(ok == nil and has(why, "nicht übernehmen"), "Pug is refused before any offer")
assert(C(KIM, "NS.SRRound.Giving() == nil and NS.SRRound.Hosted() ~= nil"))
-- as master looter he is one, and then may take it
C(KIM, [[NS.MasterLooterNow = function() return "Pug" end
    AmisiaDB.sync.seen["Pug"] = AmisiaDB.sync.seen["Pug"] or { v = "2.154.0", at = time() }]])
C(PUG, [[NS.MasterLooterNow = function() return "Pug" end]])
assert(C(KIM, "local c = NS.SRRound.HandoverCandidates(); for _, n in ipairs(c) do if n == 'Pug' then return true end end") == true,
    "the master looter is a candidate")
-- an old Amisia without the handover is none
C(KIM, [[AmisiaDB.sync.seen["Pug"].v = "2.153.0"]])
assert(C(KIM, "local c = NS.SRRound.HandoverCandidates(); for _, n in ipairs(c) do if n == 'Pug' then return true end end") == nil,
    "an older Amisia is no candidate")

-- no question by itself when the loot lead changes
C(KIM, [[STUB.fire("PARTY_LOOT_METHOD_CHANGED"); STUB.fire("PARTY_LEADER_CHANGED")]])
BUS.tick(3)
assert(not C(KIM, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()"), "no question")

-- the master looter takes it, also without lead, assistant or officer
C(KIM, [[AmisiaDB.sync.seen["Pug"].v = "2.154.0"]])
BUS.tick(31)
assert(C(KIM, ("return NS.SRRound.Handover(%q)"):format(PUG)) == true)
BUS.tick(5)
assert(C(PUG, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()") == true, "Pug is asked")
C(PUG, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(10)
assert(C(PUG, "NS.SRRound.Hosted() and NS.SRRound.Hosted().id") == id, "Pug leads it")
assert(C(KIM, "NS.SRRound.Hosted()") == nil)

-- nobody can take it: the menu says who might and why not, its lines do nothing
C(PUG, [[AmisiaDB.sync.seen["Vulo Sturmwind"] = { v = "2.153.0", at = NS.ServerTime() }
    for _, e in pairs(AmisiaDB.sync.seen) do e.v = "2.153.0" end
    NS.SRRound.Window.Show(); AmisiaSRRoundFrame.give:Click()]])
assert(C(PUG, "return #NS.SRRound.HandoverCandidates()") == 0)
local function row(i) return C(PUG, ("local b = AmisiaMenu.buttons[%d]; return b and b:IsShown() and b.label:GetText() or ''"):format(i)) end
assert(has(row(2), "gerade niemand"), row(2))
assert(has(row(3), VULO .. " · Raidleiter · Amisia zu alt (2.153.0)"), "the raid leader, why not: " .. row(3))
assert(C(PUG, "AmisiaMenu.buttons[3].scripts.OnClick == nil") == true)
C(PUG, [[AmisiaDB.sync.seen = {}; AmisiaMenu:Hide(); AmisiaSRRoundFrame.give:Click()]])
assert(has(row(3), "kein Amisia"), row(3))
-- nobody who may at all: what it takes
C(PUG, [[local list = NS.SRRound.HandoverList; NS.SRRound.HandoverList = function() return {} end
    AmisiaMenu:Hide(); AmisiaSRRoundFrame.give:Click(); NS.SRRound.HandoverList = list]])
assert(has(row(3), "Nötig: Offizier"), row(3))
C(PUG, "AmisiaMenu:Hide()")

-- one who comes later (here: Vulo after a /reload, without the handover's note) takes Pug, the master looter, as host
BUS.reload(VULO)
C(VULO, [[NS.MasterLooterNow = function() return "Pug" end]])
BUS.tick(75)   -- the next state of the open round (every 60 s), then the ask
assert(C(VULO, "NS.SRRound.View() and NS.SRRound.View().hostName") == PUG, "the late one sees Pug's round")
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "with every reservation")

-- the question comes only when the leader changes and the new one also leads the loot (D-237 addendum 2026-12-17)
local function setLeader(name)
    for _, who in ipairs(CLIENTS) do
        C(who, ([[for _, m in ipairs(STUB.roster) do m.leader = m.name == %q; m.rank = m.name == %q and 2 or 0 end
            STUB.leader = STUB.player == %q]]):format(name, name, name))
    end
end
C(PUG, [[AmisiaDB.sync.seen["Vulo Sturmwind"] = { v = NS.VERSION, at = time() }
    AmisiaDB.sync.seen["Kim Eisherz"] = { v = NS.VERSION, at = time() }]])
local function asked() return C(PUG, "AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown() and AmisiaConfirmFrame.text:GetText()") end
-- someone joins, the leader stays: no question
C(PUG, [[STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(6)
assert(not asked(), "no question at a roster change")
-- Kim leads the group, Pug stays master looter: no question
setLeader(KIM)
C(PUG, [[STUB.fire("PARTY_LEADER_CHANGED")]])
BUS.tick(6)
assert(not asked(), "no question while another stays master looter")
-- Vulo leads the group and, without a master looter, the loot: the question
C(PUG, [[NS.MasterLooterNow = function() return nil end]])
setLeader(VULO)
C(PUG, [[STUB.fire("PARTY_LEADER_CHANGED")]])
BUS.tick(6)
assert(has(asked(), "Vulo Sturmwind führt jetzt die Gruppe und den Loot"), "the question for the new leader")
C(PUG, "AmisiaConfirmFrame.cancel:Click()")
C(PUG, [[STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(6)
assert(not asked(), "once per new leader")
assert(C(PUG, "NS.SRRound.Hosted() ~= nil and NS.SRRound.Giving() == nil"), "Behalten keeps the round")
