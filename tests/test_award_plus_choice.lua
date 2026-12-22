-- F-354: the tick "Zählt als +1" at an award (award dialog, roll window, page Vergaben): what counts, what the round
-- hands on, undo, and that without a click everything counts as before.
local function lastMsg() return STUB.messages[#STUB.messages] or "" end
local function roll(name, v, lo, hi) STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format(name, v, lo, hi)) end

STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf", class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = NS.Active()
local link = STUB.item(32235, "Cursed Vision of Sargeras", 4)
local blue = STUB.item(30000, "Blaues Ding", 3)

---------------------------------------------------------------------------
-- the book: the choice beats the kind, bank and disenchant never count
---------------------------------------------------------------------------
local ms = NS.AddAwardTo(s, { name = "Fraktur", item = 32235, kind = "MS", src = "?" })
assert(ms.plus == nil and NS.PlusCount("Fraktur") == 1, "no choice: the kind's rule")
assert(NS.EditAward(s, ms.id, { plus = "no" }) and ms.plus == "no" and NS.PlusCount("Fraktur") == 0 and not NS.PlusAward(ms), "taken off")
assert(NS.UndoAward() and ms.plus == nil and NS.PlusCount("Fraktur") == 1, "undo brings the count back")
NS.EditAward(s, ms.id, { plus = "no" })
NS.EditAward(s, ms.id, { kind = "OS" })
assert(ms.plus == "no" and NS.PlusCount("Fraktur") == 0, "another kind keeps the choice")
NS.EditAward(s, ms.id, { plus = "" })
assert(ms.plus == nil and NS.PlusCount("Fraktur") == 1, "back to the rule")
local sr = NS.AddAwardTo(s, { name = "Chorf", item = 32235, kind = "SR", src = "?", plus = "yes" })
assert(NS.PlusCount("Chorf") == 1, "a ticked reserve counts")
NS.EditAward(s, sr.id, { to = "bank" })
assert(NS.PlusCount("Chorf") == 0, "the bank never")
assert(NS.AddAwardTo(s, { name = "Chorf", item = 30000, kind = "MS", src = "?", to = "de", plus = "yes" }).plus == nil)
assert(NS.AddAwardTo(s, { name = "Vuloo", item = 30000, kind = "SR", src = "?", plus = "quatsch" }).plus == nil, "only yes and no")
assert(NS.PlusChoice("MS", true) == nil and NS.PlusChoice("MS", false) == "no" and NS.PlusChoice("SR", true) == "yes" and NS.PlusChoice("-", false) == nil)
NS.Set("rolls.plusOS", false)
assert(NS.PlusChoice("OS", false) == nil and NS.PlusChoice("OS", true) == "yes", "relative to the guild's setting")
NS.Reset("rolls.plusOS")

---------------------------------------------------------------------------
-- the award dialog, without a loot window (direct entry)
---------------------------------------------------------------------------
local base = NS.PlusCount("Vuloo")
NS.ShowAwardDialog(blue, s, "Vuloo")
local D = AmisiaAwardDialog
assert(D.plus:IsShown() and D.kinds.MS.on and D.plus.on, "MS: ticked")
D.kinds.SR:Click(); assert(not D.plus.on, "SR: not ticked by itself")
D.kinds.OS:Click(); assert(D.plus.on, "OS counts by default")
D.plus:Click(); assert(not D.plus.on)
D.kinds.MS:Click(); assert(not D.plus.on, "a clicked tick stays with another kind")
D.give:Click()
local a = s.awards[#s.awards]
assert(a.item == 30000 and a.kind == "MS" and a.plus == "no" and NS.PlusCount("Vuloo") == base, "entered without a plus-one")
assert(lastMsg():find("Zählt nicht als +1.", 1, true), lastMsg())
NS.ShowAwardDialog(blue, s, "Vuloo")
assert(D.plus.on, "the next award starts ticked again")
D.give:Click()
assert(s.awards[#s.awards].plus == nil and NS.PlusCount("Vuloo") == base + 1)
assert(not lastMsg():find("+1", 1, true), lastMsg())

---------------------------------------------------------------------------
-- the roll window: the round's tick reaches the hand-out through master loot
---------------------------------------------------------------------------
local function handOut(item, name)
    STUB.loot = { { link = item, name = "x", src = "Creature-0-1-1-1-22917-1" } }
    STUB.fire("LOOT_OPENED")
    NS.AwardFromRoll(name, NS.ItemID(item), item)
    STUB.fire("LOOT_SLOT_CLEARED", 1)
    STUB.fire("LOOT_CLOSED")
    return s.awards[#s.awards]
end
assert(NS.StartRoll(blue, 10)); NS.ShowRollFrame()
local F, r = NS.RollFrame, NS.CurrentRoll()
assert(F.plusBox:IsShown() and F.plusBox.on, "a round starts ticked")
F.plusBox:Click()
assert(r.noPlus and not F.plusBox.on, "taken off")
F.plusBox:Click(); assert(not r.noPlus and F.plusBox.on, "and on again")
F.plusBox:Click()
roll("Fraktur", 87, 1, 100); roll("Chorf", 87, 1, 100)
NS.StopRoll()
assert(r.tie)
NS.RerollTie()
r = NS.CurrentRoll()
assert(r.only and r.noPlus and not F.plusBox.on, "the tie-break keeps it")
roll("Fraktur", 9, 1, 100); roll("Chorf", 3, 1, 100)
NS.StopRoll()
local n = NS.PlusCount("Fraktur")
a = handOut(blue, "Fraktur")
assert(a.name == "Fraktur" and a.kind == "MS" and a.plus == "no" and NS.PlusCount("Fraktur") == n, "the winner gets no plus-one")
-- the dialog shows the round's choice and may overrule it
NS.ShowAwardDialog(blue, s)
assert(D.winner:GetValue() == "Fraktur" and not D.plus.on, "the round's tick in the dialog")
STUB.loot = { { link = blue, name = "x", src = "Creature-0-1-1-1-22917-1" } }
STUB.fire("LOOT_OPENED")
D.plus:Click(); assert(D.plus.on)
D.give:Click()
STUB.fire("LOOT_SLOT_CLEARED", 1); STUB.fire("LOOT_CLOSED")
assert(s.awards[#s.awards].plus == nil and NS.PlusCount("Fraktur") == n + 1, "the dialog's tick wins over the round's")
-- another item is untouched
assert(NS.StartRoll(link, 10))
assert(not NS.CurrentRoll().noPlus and F.plusBox.on, "another item starts ticked")
roll("Chorf", 50, 1, 100)
NS.StopRoll()
n = NS.PlusCount("Chorf")
assert(handOut(link, "Chorf").plus == nil and NS.PlusCount("Chorf") == n + 1)
print("award plus choice ok")
