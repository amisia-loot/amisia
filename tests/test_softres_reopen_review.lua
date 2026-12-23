--[[clients Vulo_Sturmwind Kim_Eisherz Pug Leo_Wacht Spaet]]
-- The SR round opened again, the review's cases (F-360, D-270, 2026-12-23): what the host does himself is no swap at the raid leader's either, the late
-- joiner is never locked out, lost and held messages, hidden rounds, a renamed entry, who left. Same raid as test_softres_reopen.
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


local function rows(who) return C(who, "return #NS.SRWatch.Rows()") end
local function changes(who) return C(who, "return #NS.SRWatch.Changes()") end
local function items(name) return C(VULO, ("return table.concat(NS.SRRound.ItemsOf(AmisiaDB.softres, %q), ',')"):format(name)) end
local function swap(who, from, to) ask(who, "-", from) ask(who, "+", to) BUS.tick(2) end

-- the host takes the item swapped to: decided, no "A -> nothing" ten seconds later
start()
again(false)
swap(KIM, A, D4)
assert(rows(VULO) == 1)
C(VULO, ("NS.SRRound.Remove(%d, 'Kim Eisherz')"):format(D4))
BUS.tick(14)
assert(changes(VULO) == 0 and not open(VULO), "decided by the host")
assert(changes(LEO) == 0 and not open(LEO), "at the raid leader's too")

-- taken back twice: the second time waits its ten seconds as well
ask(PUG, "-", A)
ask(PUG, "+", A)
BUS.tick(60)
ask(PUG, "-", A)
assert(rows(VULO) == 0, "waits again")
ask(PUG, "+", B)
BUS.tick(2)
assert(rows(VULO) == 1 and open(VULO))
-- closed by hand: the same swap does not come back over a moment without it
C(VULO, "AmisiaSRChangesFrame:Hide()")
ask(PUG, "-", B)
ask(PUG, "+", B)
BUS.tick(2)
assert(not open(VULO), "seen is seen")
-- closing the round keeps the rows, at both
C(VULO, "NS.SRRound.Close()")
BUS.tick(4)
assert(rows(VULO) == 1 and rows(LEO) == 1, "still to decide")

-- closed and opened again at once, also while nothing can be sent: the new stand counts for both
C(VULO, "NS.SRRound.Reopen()")
BUS.tick(5)
assert(changes(VULO) == 0 and changes(LEO) == 0, "a new stand")
swap(PUG, B, C3)
BUS.lock(true)
C(VULO, "NS.SRRound.Close() NS.SRRound.Reopen()")
BUS.tick(5)
BUS.lock(false)
BUS.tick(8)
assert(changes(VULO) == 0 and changes(LEO) == 0, "after the lock as well")

-- the word that it is open again is lost: it comes with the next state
start()
C(VULO, "NS.SRRound.Close()")
BUS.tick(4)
BUS.drop(function(m) return m.kind == "SO" end)
C(VULO, "NS.SRRound.Reopen()")
BUS.tick(5)
BUS.drop(nil)
BUS.tick(65)
assert(C(KIM, "return NS.SRRound.View().reopened") == true, "told again")
swap(KIM, A, D4)
assert(rows(VULO) == 1 and rows(LEO) == 1 and open(LEO), "the raid leader sees it")
-- the host's own swap: the raid leader sees it, he himself needs no window
ask(VULO, "+", A)
C(VULO, "NS.SRRound.Close() NS.SRRound.Reopen()")
BUS.tick(5)
swap(VULO, A, C3)
assert(rows(VULO) == 0 and rows(LEO) == 1 and changes(VULO) == 1)

-- late joiners only: he joined while it was closed and it opens at once
BUS.setRaid({ VULO, KIM, PUG, LEO })
for _, n in ipairs(CLIENTS) do setup(n) end
start()
C(VULO, "NS.SRRound.Close()")
BUS.tick(20)
BUS.setRaid(ALL)
for _, n in ipairs(CLIENTS) do setup(n) end
BUS.tick(2)
C(VULO, "NS.SRRound.Reopen(true)")
BUS.tick(1)
C(LATE, ("NS.SRRound.Request('+', %d)"):format(C3))
BUS.tick(25)
assert(C(LATE, "return NS.SRRound.View().locked") == false, "never locked out of his own")
ask(LATE, "+", D4)
assert(items(LATE) == C3 .. "," .. D4, "both his SRs")
-- the host took Pug's only one: he may reserve again
assert(C(PUG, "return NS.SRRound.View().locked") == true)
C(VULO, ("NS.SRRound.Remove(%d, 'Pug')"):format(A))
BUS.tick(5)
ask(PUG, "+", C3)
assert(items(PUG) == tostring(C3), "he may again")

-- handed over while open for late joiners only: it stays that
C(LEO, "STUB.officer = true")
assert(C(VULO, "return NS.SRRound.Handover('Leo Wacht')") == true)
BUS.tick(6)
C(LEO, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(12)
assert(C(LEO, "return NS.SRRound.Hosted().late") == true, "the same rule")
ask(KIM, "-", A)
assert(C(LEO, "return #NS.SRRound.ItemsOf(AmisiaDB.softres, 'Kim Eisherz')") == 2, "refused by the new host")
C(LEO, "NS.SRRound.Finish()")
BUS.tick(4)

-- hidden: the raider sees what the host set back
start(", hidden = true ")
again(false)
swap(KIM, A, D4)
C(VULO, "NS.SRRound.ResetTo('Kim Eisherz')")
BUS.tick(5)
assert(C(KIM, "return table.concat(NS.SRRound.View().mine, ',')") == A .. "," .. B, "Kim's window follows")

-- twice the same item: set back whole, the count right
start(", dup = true ")
ask(PUG, "+", A)
again(false)
swap(PUG, A, B)
C(VULO, "NS.SRRound.ResetTo('Pug')")
BUS.tick(4)
assert(items(PUG) == A .. "," .. A and C(VULO, "return AmisiaDB.softres.count") == 4)

-- a name given to an entry: the stand goes with it, also the lock
start()
again(true)
C(VULO, "NS.RenameReserve('Pug', 'Spaet', true)")
assert(C(VULO, ("return (NS.SRRound.Handle('Spaet', '-', %d))"):format(A)) == 3, "locked under the new name")
assert(changes(VULO) == 0)

-- who left and is taken out leaves no row
start()
again(false)
swap(KIM, A, D4)
BUS.setRaid({ VULO, PUG, LEO, LATE })
C(VULO, "STUB.fire('GROUP_ROSTER_UPDATE') NS.SRRound.RemoveAbsent()")
BUS.tick(14)
assert(changes(VULO) == 0 and changes(LEO) == 0, "gone with him")
print("sr round opened again, review cases ok")
