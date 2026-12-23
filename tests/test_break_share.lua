--[[clients Vulo_Sturmwind Kim_Eisherz Leo_Wacht Pug]]
-- The break at every raider (F-361, D-271, message BR, UI/BreakBar.lua): Leo leads the raid, Vulo assists, Kim and Pug raid. The
-- bar opens at all, counts by itself, moves on after a /reload, ends with the break, a cancel, a pull, a boss fight; only the
-- leader and assistants are believed; hidden by a right click or the setting.
local VULO, KIM, LEO, PUG = "Vulo Sturmwind", "Kim Eisherz", "Leo Wacht", "Pug"
local ALL = { VULO, KIM, LEO, PUG }
BUS.setRaid(ALL)
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 4 }, { name = LEO, rank = 1 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[
        STUB.leader = STUB.player == "Leo Wacht"
        if STUB.player == "Pug" then STUB.inGuild = false end
        _G.UnitIsGroupAssistant = function() return STUB.player == "Vulo Sturmwind" end
        for _, m in ipairs(STUB.roster or {}) do m.rank = m.name == "Leo Wacht" and 2 or m.name == "Vulo Sturmwind" and 1 or 0 end
        STUB.fire("GUILD_ROSTER_UPDATE") STUB.fire("PLAYER_LOGIN") STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(5)

local function shown(who) return C(who, "return AmisiaBreakBar ~= nil and AmisiaBreakBar:IsShown()") end
local function left(who) return C(who, "return (NS.PullTimer.BreakNow())") end
local function note(who) return C(who, "return AmisiaBreakBar.note:GetText()") end
local function run(who, cmd) C(who, ("NS.Dispatch(%q)"):format(cmd)) BUS.tick(2) end
local function lines(who) return C(who, "return #STUB.chat") end
local function none(what) for _, n in ipairs(ALL) do assert(not shown(n) and not left(n), what .. ": " .. n) end end

-- the leader's break is at everyone, also outside the guild; only he writes in the chat
for _, n in ipairs(ALL) do C(n, "STUB.chat = {}") end
run(LEO, "raidpause 3")
for _, n in ipairs(ALL) do assert(shown(n) and math.abs(left(n) - 178) <= 2, n .. " " .. tostring(left(n))) end
assert(note(KIM):find("angesagt von Leo Wacht", 1, true) and not note(LEO):find("angesagt", 1, true), note(KIM))
BUS.tick(60)
assert(math.abs(left(KIM) - 118) <= 3 and C(KIM, "return AmisiaBreakBar.time:GetText()"):match("^1:5%d$"), tostring(left(KIM)))
BUS.tick(125)
none("over")
assert(lines(LEO) == 3 and lines(KIM) == 0 and lines(VULO) == 0 and lines(PUG) == 0, "the three lines come from the leader alone")

-- after a /reload (or for a late joiner) the next repeat brings it back
run(LEO, "raidpause 5")
C(KIM, "NS.PullTimer._reset() NS.BreakBar.Update()")
assert(not shown(KIM))
BUS.tick(32)
assert(shown(KIM) and math.abs(left(KIM) - left(LEO)) <= 2 and C(KIM, "return (select(2, NS.PullTimer.BreakNow()))") == 300, "back, with the whole length")

-- hidden by a right click for this break only
C(PUG, "AmisiaBreakBar:GetScript('OnClick')(AmisiaBreakBar, 'RightButton')")
BUS.tick(35)
assert(not shown(PUG) and left(PUG), "stays hidden over a repeat")

-- a raider can't end it, an assistant can, for all
C(KIM, "STUB.messages = {}")
run(KIM, "raidpause stop")
assert(shown(LEO) and shown(KIM) and lines(KIM) == 0, "Kim's stop does nothing")
assert(C(KIM, "return STUB.messages[#STUB.messages]"):find("Nur als Leiter oder Assistent", 1, true))
assert(C(KIM, "for _, e in ipairs(NS.PullTimerMenu()) do if e[1] == 'Pause abbrechen' then return e[2] == nil and e.tip end end") == "Nur als Leiter oder Assistent")
run(VULO, "raidpause stop")
none("the assistant's stop")

-- the assistant's new break replaces the leader's, whose client then stops repeating its own
run(LEO, "raidpause 10")
run(VULO, "raidpause 2")
for _, n in ipairs(ALL) do assert(shown(n) and left(n) <= 120, n) end
BUS.tick(65)
for _, n in ipairs(ALL) do assert(left(n) and left(n) <= 60, n .. " keeps the new one: " .. tostring(left(n))) end
assert(note(LEO):find("angesagt von Vulo Sturmwind", 1, true), note(LEO))

-- a pull ends the break everywhere, and it stays ended
run(VULO, "pull 5")
BUS.tick(40)
none("a pull")

-- a raider's message is not believed, nor nonsense
C(KIM, "NS.CommSend('BR', { 'n', '600', '600' }, 'RAID')")
BUS.tick(3)
none("Kim may not")
C(LEO, "NS.CommSend('BR', { 'n', '99999', '600' }, 'RAID')")
BUS.tick(3)
none("out of range")

-- a boss fight ends it at each client; the setting switches the bar off, the count goes on in the status line
run(LEO, "raidpause 5")
C(KIM, "STUB.chatLock = true")
BUS.tick(2)
assert(not left(KIM) and left(PUG), "Kim fights")
C(KIM, "STUB.chatLock = false")
C(PUG, "NS.Set('pull.breakBar', false)")
BUS.tick(1)
assert(not shown(PUG) and C(PUG, "return NS.PullTimerStatus()"):find("Pause: noch", 1, true))
C(PUG, "NS.Set('pull.breakBar', true)")
BUS.tick(1)
assert(shown(PUG))
-- out of the group
C(PUG, "STUB.roster = {} STUB.fire('GROUP_ROSTER_UPDATE')")
assert(not left(PUG) and not shown(PUG), "left the raid")
-- a dragged place is kept and reset
C(LEO, "AmisiaBreakBar:ClearAllPoints() AmisiaBreakBar:SetPoint('CENTER', UIParent, 'CENTER', 40.4, 12) AmisiaBreakBar:GetScript('OnDragStop')(AmisiaBreakBar)")
assert(C(LEO, "local p = AmisiaDB.settings.breakBar return p.point .. p.x .. ',' .. p.y") == "CENTER40,12")
C(LEO, "NS.ResetPositions()")
assert(C(LEO, "return AmisiaDB.settings.breakBar == nil and (AmisiaBreakBar:GetPoint(1)) == 'TOP'"))
print("break share ok")
