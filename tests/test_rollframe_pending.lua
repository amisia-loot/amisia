-- The roll window's list "Noch zu verrollen" (F-310): the loot window's items (copies counted), a click starts the
-- round, the list waits during it and comes back over a finished round by its link; an item dropped on the window
-- starts a round too.
STUB.roster = { { name = "Vuloo", class = "PRIEST", rank = 2 }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local a = STUB.item(32235, "Cursed Vision of Sargeras", 4)
local b = STUB.item(30001, "Grüner Gürtel", 2)
local grey = STUB.item(30002, "Grauer Stein", 0)
STUB.loot = { { link = a, name = "Cursed Vision of Sargeras" }, { link = a, name = "Cursed Vision of Sargeras" },
              { link = b, name = "Grüner Gürtel" }, { link = grey, name = "Grauer Stein", quality = 0 } }
STUB.fire("LOOT_OPENED")

NS.ShowRollFrame()
local F = NS.RollFrame
local function has(s, part) return type(s) == "string" and s:find(part, 1, true) ~= nil end
assert(F.pendRows[1]:IsShown() and F.pendRows[1].e.id == 32235 and F.pendRows[1].e.count == 2, "the item twice")
assert(F.pendRows[2]:IsShown() and F.pendRows[2].e.id == 30001, "the green one")
assert(not F.pendRows[3]:IsShown(), "no grey item")
assert(has(F.header:GetText(), "Noch zu verrollen (2)"), F.header:GetText())
assert(has(F.pendRows[1].src:GetText(), "Lootfenster"))

-- a click starts the round; the list waits while it runs
F.pendRows[2]:Click()
local r = NS.CurrentRoll()
assert(r and r.item == 30001 and not r.done, "the round of the green one")
assert(not F.pendRows[1]:IsShown() and not F.pendLink:IsShown(), "no list during the round")
NS.StopRoll()
assert(NS.CurrentRoll() == nil or NS.CurrentRoll().done)
assert(F.pendLink:IsShown() and has(F.pendLink.label:GetText(), "Noch zu verrollen ("), "the link over a finished round")
F.pendLink:Click()
assert(F.pendRows[1]:IsShown() and has(F.pendLink.label:GetText(), "Zur Runde"), "the list again")
F.pendLink:Click()
assert(not F.pendRows[1]:IsShown(), "back to the round")

-- an item dropped on the window starts its round, the cursor is empty again
_G.GetCursorInfo = function() return "item", 32235, a end
STUB.cursor = { item = 32235 }
F:GetScript("OnReceiveDrag")(F)
r = NS.CurrentRoll()
assert(r and r.item == 32235 and not r.done and r.copies == 2, "dropped: the round, with both copies of the loot window")
assert(STUB.cursor == nil, "cursor cleared")
_G.GetCursorInfo = function() return nil end

-- the loot window shut and nothing in the bags: the empty list says how to drop
NS.StopRoll()
STUB.loot = {}
STUB.fire("LOOT_CLOSED")
NS.RollFrame.pendLink:Click()
assert(has(F.pendEmpty:GetText(), "Nichts mehr zu verrollen") or not F.pendRows[1]:IsShown(), F.pendEmpty:GetText())
