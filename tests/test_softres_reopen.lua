--[[clients Vulo_Sturmwind Kim_Eisherz Pug Leo_Wacht Spaet]]
-- The SR round opened again (F-360, spec 2026-12-23-sr-aenderung-nach-schluss, D-270): Vulo (officer, assistant) hosts, Leo leads the raid,
-- Kim and Pug had reserved, Spaet comes late. A swap opens the window at Vulo's (with actions) and Leo's (without); allowed,
-- set back, taken back by itself; an addition only marks; "late joiners only"; whispers, a /reload, a fight, a handover.
local VULO, KIM, PUG, LEO, LATE = "Vulo Sturmwind", "Kim Eisherz", "Pug", "Leo Wacht", "Spaet"
local A, B, C3, D4 = 900001, 900002, 900003, 900004
local ALL = { VULO, KIM, PUG, LEO, LATE }

local function setup(name)
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        if not STUB.officer then NS.Set("ui.view", "raider") end
        if STUB.player == "Pug" or STUB.player == "Spaet" then STUB.inGuild = false end
        STUB.leader = STUB.player == "Leo Wacht"
        for _, m in ipairs(STUB.roster or {}) do m.rank = m.name == "Leo Wacht" and 2 or m.name == "Vulo Sturmwind" and 1 or 0 end
        STUB.item(900001, "Kette des Frostes", 4) STUB.item(900002, "Ring der Tiefe", 4)
        STUB.item(900003, "Umhang der Gruft", 4) STUB.item(900004, "Stab des Grabes", 4)
        STUB.fire("GUILD_ROSTER_UPDATE") STUB.fire("PLAYER_LOGIN") STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.setRaid(ALL)
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 4 }, { name = LEO, rank = 4 } })
for _, name in ipairs(CLIENTS) do setup(name) end
BUS.tick(5)

local function ask(who, op, item) C(who, ("return NS.SRRound.Request('%s', %d)"):format(op, item)) BUS.tick(3) end
local function open(who) return C(who, "return NS.SRWatch.Window.Shown()") end
local function row(who, i, key)
    return C(who, ("local r = NS.SRWatch.Rows() r = r[%d] return r and r.%s"):format(i, key))
end
local function first(who, i, key) return C(who, ("local r = NS.SRWatch.Rows() r = r[%d] return r and r.%s[1]"):format(i, key)) end
local function said(who, target, part)
    return C(who, ([[for _, c in ipairs(STUB.chat) do
        if (c.target == %q or c.chan == %q) and c.text:find(%q, 1, true) then return true end end return false]]):format(target, target, part))
end
local function start(o)
    C(VULO, "if NS.SRRound.Hosted() then NS.SRRound.Finish() end")
    BUS.tick(4)
    assert(C(VULO, ("return NS.SRRound.Start({ key = 'barrow', max = 2 %s})"):format(o or "")) == true)
    BUS.tick(6)
    ask(KIM, "+", A)
    ask(KIM, "+", B)
    ask(PUG, "+", A)
end
local function again(late)
    C(VULO, "NS.SRRound.Close()")
    BUS.tick(4)
    C(VULO, ("STUB.chat = {} NS.SRRound.Reopen(%s)"):format(late and "true" or ""))
    BUS.tick(5)
end

-- before the first closing everybody may swap
start()
ask(KIM, "-", A)
ask(KIM, "+", C3)
BUS.tick(12)
assert(not open(VULO) and not open(LEO), "the first time round nobody is reported")
ask(KIM, "-", C3)
ask(KIM, "+", A)

-- open again for all: a late joiner reserves, nothing pops up
again(false)
assert(said(VULO, "RAID", "SR-Runde wieder offen:") and not said(VULO, "RAID", "nur für Nachzügler"))
assert(C(KIM, "return NS.SRRound.View().reopened") == true and C(KIM, "return NS.SRRound.View().late") == false, "the raiders know")
ask(LATE, "+", C3)
BUS.tick(12)
assert(not open(VULO) and not open(LEO), "a late joiner is no swap")

-- Kim swaps A for D4: at once for the host and the raid leader, for nobody else
ask(KIM, "-", A)
assert(not open(VULO), "only taken back so far: it waits for the new one")
ask(KIM, "+", D4)
BUS.tick(2)
assert(open(VULO) and open(LEO), "the window opens")
assert(not open(KIM) and not open(PUG) and not open(LATE), "nobody else sees it")
for _, who in ipairs({ VULO, LEO }) do
    assert(C(who, "return #NS.SRWatch.Rows()") == 1 and row(who, 1, "name") == KIM, who)
    assert(first(who, 1, "lost") == A and first(who, 1, "gained") == D4, who .. ": A -> D4, B untouched")
end
assert(C(VULO, "return AmisiaSRChangesFrame.list.rows[1].reset:IsShown()") == true)
assert(C(LEO, "return AmisiaSRChangesFrame.list.rows[1].reset:IsShown()") == false, "the raid leader only looks")
assert(C(VULO, "return NS.SRWatch.Kinds()('Kim Eisherz')") == "swap" and C(VULO, "return NS.SRWatch.Kinds()('Pug')") == nil)
assert(C(KIM, "return #NS.SRWatch.Changes()") == 0, "a raider's client reckons nothing")

-- closed by hand it stays closed for this swap, a new one opens it again
C(VULO, "AmisiaSRChangesFrame:Hide()")
BUS.tick(15)
assert(not open(VULO), "seen is seen")
ask(PUG, "-", A)
ask(PUG, "+", B)
BUS.tick(2)
assert(open(VULO) and C(VULO, "return #NS.SRWatch.Rows()") == 2, "both rows in one window")

-- set back: the list, everybody's view, the whisper
C(VULO, "STUB.chat = {} AmisiaSRChangesFrame.list.rows[1].reset:Click()")
BUS.tick(4)
assert(C(VULO, "return table.concat(NS.SRRound.ItemsOf(AmisiaDB.softres, 'Kim Eisherz'), ',')") == A .. "," .. B, "Kim has the old ones")
assert(C(KIM, "return table.concat(NS.SRRound.View().mine, ',')") == A .. "," .. B, "and sees it")
assert(said(VULO, KIM, "auf den Stand vor dem Wiederöffnen gesetzt"))
assert(C(VULO, "return AmisiaDB.softres.count") == 4, "Kim 2, Pug 1, Spaet 1")
assert(C(LEO, "return #NS.SRWatch.Rows()") == 1, "gone at the raid leader's too")
-- allowed: his new one counts from here
C(VULO, "AmisiaSRChangesFrame.list.rows[1].permit:Click()")
BUS.tick(2)
assert(not open(VULO) and C(VULO, "return AmisiaDB.softres.round.base['Pug'][1]") == B, "empty: it closes")
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(C3)) == LATE)
BUS.tick(4)
assert(not open(LEO) and C(LEO, "return #NS.SRWatch.Changes()") == 0, "allowed: gone at the raid leader's too")

-- taken back and nothing new: a row after ten seconds; changed back by himself it goes
ask(KIM, "-", B)
assert(C(VULO, "return #NS.SRWatch.Rows()") == 0)
BUS.tick(11)
assert(open(VULO) and first(VULO, 1, "lost") == B and first(VULO, 1, "gained") == nil, "B -> nothing")
ask(KIM, "+", B)
BUS.tick(2)
assert(not open(VULO) and C(VULO, "return #NS.SRWatch.Changes()") == 0, "as before: nothing to show")

-- an addition is no swap: only marked
ask(PUG, "+", D4)
BUS.tick(12)
assert(not open(VULO) and C(VULO, "return NS.SRWatch.Kinds()('Pug')") == "added")
C(VULO, [[NS.SRRound.Window.Show() AmisiaSRRoundFrame.raiders:Click()]])
assert(C(VULO, [[for _, r in ipairs(AmisiaSRRoundFrame.items.rows) do
    if r.item and r.item.name == "Pug" then return r.who:GetText():find("ergänzt", 1, true) ~= nil end end]]) == true, "in the view Raider")

-- a whisper counts the same; the host's own removal is no swap
C(VULO, [[STUB.fire("CHAT_MSG_WHISPER", "!sr weg |cffa335ee|Hitem:900002::::::::60:::::|h[Ring der Tiefe]|h|r", "Pug")]])
BUS.tick(12)
assert(open(VULO) and row(VULO, 1, "name") == PUG, "B gone, D4 new: a swap after all")
C(VULO, "AmisiaSRChangesFrame.list.rows[1].permit:Click()")
C(VULO, ("NS.SRRound.Remove(%d, 'Kim Eisherz')"):format(A))
BUS.tick(13)
assert(not open(VULO) and C(VULO, "return #NS.SRWatch.Changes()") == 0, "the host took it himself")
assert(not open(LEO) and C(LEO, "return #NS.SRWatch.Changes()") == 0, "nor at the raid leader's")
-- only the host says so: from anybody else it counts for nothing
C(PUG, ("NS.CommSend('SO', { '%d', 'l' }, 'RAID')"):format(C(VULO, "return AmisiaDB.softres.round.id")))
BUS.tick(3)
assert(C(KIM, "return NS.SRRound.View().late") == false, "forged")

-- switched off no window opens, the mark stays; in a fight it waits
C(VULO, "NS.Set('softres.changeWarn', false)")
ask(KIM, "-", B)
ask(KIM, "+", C3)
BUS.tick(3)
assert(not open(VULO) and C(VULO, "return NS.SRWatch.Kinds()('Kim Eisherz')") == "swap")
C(VULO, "NS.Set('softres.changeWarn', true) STUB.combat = true")
ask(KIM, "-", C3)
ask(KIM, "+", D4)
BUS.tick(3)
assert(not open(VULO), "not in a fight")
C(VULO, "STUB.combat = false STUB.fire('PLAYER_REGEN_ENABLED')")
BUS.tick(3)
assert(open(VULO), "after it")

-- a /reload of the host: the stand is saved, the row is there again
BUS.reload(VULO)
setup(VULO)
BUS.tick(4)
assert(C(VULO, "return AmisiaDB.softres.round.reopened") == 1 and first(VULO, 1, "lost") == B and first(VULO, 1, "gained") == D4, "after a /reload")
-- a hard reserve of today stays out when set back
C(VULO, ("AmisiaDB.softres.hard = { [%d] = { to = '', note = '' } } NS.SRRound.ResetTo('Kim Eisherz')"):format(B))
BUS.tick(3)
assert(C(VULO, "return #NS.SRRound.ItemsOf(AmisiaDB.softres, 'Kim Eisherz')") == 0)

-- only for late joiners: who had reserved can change nothing, by window or whisper; the others can
start()
again(true)
assert(said(VULO, "RAID", "nur für Nachzügler"))
assert(C(KIM, "return NS.SRRound.View().locked") == true and C(LATE, "return NS.SRRound.View().locked") == false)
local ok, why = C(KIM, ("return NS.SRRound.Request('-', %d)"):format(A))
assert(ok == nil and why:find("nur noch für Nachzügler", 1, true), tostring(why))
C(VULO, [[STUB.chat = {} STUB.fire("CHAT_MSG_WHISPER", "!sr weg |cffa335ee|Hitem:900001::::::::60:::::|h[Kette des Frostes]|h|r", "Pug")]])
BUS.tick(2)
assert(said(VULO, PUG, "nur noch für Nachzügler") and C(VULO, ("return #NS.ReservedBy(%d)"):format(A)) == 2, "refused at the host's too")
-- an older client asks all the same: the host refuses with the result it knows
local roundId = C(VULO, "return AmisiaDB.softres.round.id")
C(PUG, ("NS.CommSend('SW', { '%d', '-', '%d' }, 'WHISPER', 'Vulo Sturmwind')"):format(roundId, A))
BUS.tick(3)
assert(C(VULO, ("return #NS.ReservedBy(%d)"):format(A)) == 2, "nothing changed")
assert(BUS.count(function(m) return m.kind == "SA" and m.sender == VULO and m.target == PUG and m.text:find("\t3", 1, true) ~= nil end) > 0, "answered: closed")
ask(LATE, "+", C3)
ask(LATE, "-", C3)
ask(LATE, "+", D4)
BUS.tick(12)
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(D4)) == LATE, "the late joiner may, and may change his mind")
assert(not open(VULO), "nothing to report")
-- a raider who reloads hears it with the whole state
BUS.reload(KIM)
setup(KIM)
BUS.tick(75)
assert(C(KIM, "return NS.SRRound.View() and NS.SRRound.View().late") == true, "told again")

-- a hidden round: the host sees it, the raid leader does not know the entries
start(", hidden = true ")
again(false)
ask(KIM, "-", A)
ask(KIM, "+", D4)
BUS.tick(3)
assert(open(VULO) and not open(LEO) and C(LEO, "return #NS.SRWatch.Changes()") == 0, "hidden from the raid leader")

-- the end: every window closes
C(VULO, "NS.SRRound.Finish()")
BUS.tick(4)
assert(not open(VULO), "over")
-- handed over while open again: the new host compares with what he took over, open rows stay behind
C(LEO, [[STUB.officer = true]])
start()
again(false)
ask(KIM, "-", A)
ask(KIM, "+", D4)
C(VULO, "NS.SRRound.Window.AskHandover('Leo Wacht')")
assert(C(VULO, "return AmisiaConfirmFrame.text:GetText():find('SR-Änderungen: 1', 1, true) ~= nil") == true, "so does the question on a new leader")
C(VULO, [[AmisiaConfirmFrame.cancel:Click()
    for _, e in ipairs(NS.SRRound.Window.HandoverMenu()) do if e[1]:find("Leo Wacht", 1, true) then e[2]() end end]])
assert(C(VULO, "return NS.SRRound.Giving()") == nil, "the menu asks first too")
assert(C(VULO, "return AmisiaConfirmFrame.text:GetText():find('SR-Änderungen: 1', 1, true) ~= nil") == true, "the question names it")
C(VULO, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(6)
C(LEO, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(12)
assert(C(LEO, "return NS.SRRound.Hosted() ~= nil and NS.SRRound.Hosted().reopened ~= nil") == true, "Leo leads it, still opened again")
assert(not open(VULO) and C(LEO, "return #NS.SRWatch.Rows()") == 0, "the old row is gone")
ask(PUG, "-", A)
ask(PUG, "+", B)
BUS.tick(2)
assert(open(LEO) and row(LEO, 1, "name") == PUG and not open(VULO), "a new swap shows at Leo's")
C(LEO, "NS.SRRound.Finish()")
BUS.tick(4)

-- a damaged stand goes, the round stays
start()
again(true)
assert(C(VULO, [[AmisiaDB.softres.round.base = { [5] = 3, Kim = { "x" } } NS.MigrateSoftRes(AmisiaDB)
    local r = AmisiaDB.softres.round return r ~= nil and r.late == nil]]) == true)
print("sr round opened again ok")
