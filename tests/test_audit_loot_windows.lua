-- Audit 2026-12-30: hiding the interface (Alt+Z) runs OnHide of the windows shown, they come back with their state; two copies given out
-- quickly leave from two slots; an award from the bags leaves the list "Noch zu verrollen" at once.
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf", class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = assert(NS.Active())
local link = STUB.item(32235, "Cursed Vision of Sargeras", 4)

-- the award dialog
NS.ShowAwardDialog(link, s, "Fraktur")
local D = AmisiaAwardDialog
D.scripts.OnHide(D)
assert(D:IsShown())
STUB.fire("LOOT_OPENED"); STUB.fire("LOOT_CLOSED")
assert(D.winner:GetValue() == "Fraktur" and D.itemText:GetText():find("Cursed Vision", 1, true), "its choice is kept")
D:Hide()

-- the raiders' roll window: the round goes on and ends
NS.StartPracticeRoll("")
local F = AmisiaRollWindow
F.scripts.OnHide(F)
assert(F:IsShown() and #NS._rollWindow.rounds() == 1, "the round is kept")
STUB.tick(60)
assert(not F:IsShown(), "closed after the round")
NS.StartPracticeRoll("")
F:Hide()
assert(#NS._rollWindow.rounds() == 0, "closed by hand: the round is gone")
NS.StopRoll()

-- two copies, the second given before the first slot is cleared
STUB.loot = { { link = link, name = "x", src = "Creature-0-1-1-1-22917-1" }, { link = link, name = "x", src = "Creature-0-1-1-1-22917-1" } }
STUB.fire("LOOT_OPENED")
NS.AwardFromRoll("Fraktur", 32235, link)
NS.ShowAwardDialog(link, s, "Chorf")
D.give:Click()
assert(NS.PendingAward(1).name == "Fraktur" and NS.PendingAward(2) and NS.PendingAward(2).name == "Chorf", "a slot each")
STUB.fire("LOOT_SLOT_CLEARED", 1); STUB.fire("LOOT_SLOT_CLEARED", 2)
assert(#s.awards == 2 and s.awards[1].name == "Fraktur" and s.awards[2].name == "Chorf")
STUB.loot = {}
STUB.fire("LOOT_CLOSED")

-- the list of what is still to roll for
local free = 1
NS.BagTradeTimed = function() return { { id = 32235, link = link, bag = 0, slot = 1, left = 3600 } } end
NS.BagFreeCopies = function() return free end
NS.StartRoll(STUB.item(32837, "Warglaive of Azzinoth", 5)); NS.StopRoll()
STUB.tick(4)
NS.ShowRollFrame()
assert(NS.RollFrame.pendLink:IsShown() or NS.RollFrame.pendRows[1]:IsShown(), "one item to roll for")
free = 0
NS.AddAwardTo(s, { name = "Fraktur", item = 32235, kind = "MS" })
assert(not NS.RollFrame.pendLink:IsShown() and not NS.RollFrame.pendRows[1]:IsShown(), "gone with the award")
print("audit loot windows ok")
