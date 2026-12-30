-- The raiders' roll window folds to a bar (F-425): the round goes on there, a click opens it again, the next item too, the bar's x ends it.
-- Rounds one after another: a line between them, the buttons rest a moment when another round takes their place, the window hangs by its top,
-- and it opens beside the loot lead's big window, never under it.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Kim Eisherz", class = "MAGE" } }
STUB.playerRaidIndex, STUB.class = 1, "PRIEST"
STUB.fire("GROUP_ROSTER_UPDATE")
STUB.item(32235, "Cursed Vision of Sargeras", 4)
STUB.item(32837, "Warglaive of Azzinoth", 5)
local rolls = 0
RandomRoll = function() rolls = rolls + 1 end
local RW = NS._rollWindow
local function start(rid, item, opts) return RW.start({ rid, "item:" .. (item or 32235), "20", "R", "-", "-", "-", "-", "-" }, "Fraktur", "Fraktur", opts) end
local function says(name, value) STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format(name, value, 1, 100)) end

start("0001")
local F = AmisiaRollWindow
local bar = F.mini
assert(F:IsShown() and not bar:IsShown() and F.minBtn.points.TOPRIGHT.rel == F.CloseButton, "open, the minus beside the x")
F._right, F._top = 1300, 700
F.minBtn:Click()
assert(not F:IsShown() and bar:IsShown() and #RW.rounds() == 1, "folded, the round goes on")
assert(bar.points.TOPRIGHT.x == 1300 and has(bar.name:GetText(), "Cursed Vision"), bar.name:GetText())
says("Kim Eisherz", 84)
assert(has(bar.page:GetText(), "20 s · Vorn: ") and has(bar.page:GetText(), "84 (Mainspec)"), bar.page:GetText())
STUB.tick(4)
assert(has(bar.page:GetText(), "16 s"), "the clock goes on: " .. bar.page:GetText())
bar.scripts.OnMouseDown(bar, "LeftButton")
bar:Click()
assert(F:IsShown() and not bar:IsShown() and F.rows[1].r.rid == "0001" and has(F.rows[1].leader:GetText(), "84"), "open again")

-- the result on the bar, then both go
F.minBtn:Click()
RW.finish("0001", "Fraktur", "Kim Eisherz", "84:MS", false, "D")
assert(has(bar.page:GetText(), "Gewinner: Kim Eisherz (84, MS)"), bar.page:GetText())
STUB.tick(6)
assert(not bar:IsShown() and not F:IsShown() and #RW.rounds() == 0, "over")

-- the next item opens the window; the bar's x ends the round here
start("0002")
F.minBtn:Click()
start("0003", 32837)
assert(F:IsShown() and not bar:IsShown() and F.rows[1].r.rid == "0003", "the next item opens the window")
F.minBtn:Click()
bar.close:Click()
assert(not bar:IsShown() and not F:IsShown() and #RW.rounds() == 0, "closed by its x")

-- a drag of the bar keeps the place
start("0004")
F.minBtn:Click()
bar._right, bar._top = 900, 500
bar.scripts.OnDragStart(bar); bar.scripts.OnDragStop(bar)
local st = AmisiaDB.settings.rollWindow
assert(st.point == "TOPLEFT" and st.x == 900 - F:GetWidth(), "the place after a drag: " .. tostring(st.x))
bar.close:Click()
NS.ResetRollWindowPosition()

-- one after another: a click meant for the first does not roll for the second
start("0005")
F.rows[1].ms:Click()
assert(rolls == 1, "the first round's buttons work at once")
start("0006", 32837)
assert(not F.rows[1].ms:IsEnabled(), "they rest for a moment")
F.rows[1].ms:Click()
assert(rolls == 1, "no roll for the new item")
STUB.tick(0.7)
assert(F.rows[1].ms:IsEnabled())
F.rows[1].ms:Click()
assert(rolls == 2, "then they work")
-- the result under the running round: a line and a gap between them
RW.finish("0006", "Fraktur", "Kim Eisherz", "95:MS", false, "D")
start("0007")
local a, b = F.rows[1], F.rows[2]
assert(b:IsShown() and b.rule and not a.rule, "a line over the second")
local ya, yb = select(5, a:GetPoint(1)), select(5, b:GetPoint(1))
assert(ya - yb == a:GetHeight() + 10, "a gap: " .. (ya - yb))
F.CloseButton:Click()

-- a place saved by another corner: from now on the window hangs by its top
st = AmisiaDB.settings.rollWindow
st.point, st.x, st.y = "BOTTOM", 0, 100
F._left, F._top = 300, 400
start("0008")
assert(F:GetPoint(1) == "TOPLEFT" and select(4, F:GetPoint(1)) == 300, tostring(F:GetPoint(1)))
F.CloseButton:Click()

-- the loot lead's big window over it: it moves beside it, and back to its place without it
NS.ResetRollWindowPosition()
F._left, F._top = 500, 600
start("0009")
NS.ShowRollFrame()
local big = NS.RollFrame
big:Hide()
big._left, big._top = 700, 650
NS.ShowRollFrame()
assert(select(4, F:GetPoint(1)) == 700 - 8 - F:GetWidth(), "left of it: " .. tostring(select(4, F:GetPoint(1))))
assert(AmisiaDB.settings.rollWindow.x == nil, "not saved")
F.CloseButton:Click()
big:Hide()
start("000a")
assert(F:GetPoint(1) == "TOPLEFT" and select(4, F:GetPoint(1)) == 500 or F:GetPoint(1) == "TOP", "its own place again")
F.CloseButton:Click()
print("roll window mini ok")
