-- The run window folds to a bar (F-324): the clock and the bosses go on there, "folded" holds for the next run, a click
-- opens the window where the bar is, an unfinished end closes both, /amisia zeiten opens the window. German and English.
local EN = GetLocale() == "enUS"
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local RT, TW = NS.RunTimes, NS.RunTimer
_G.INSTANCE_RESET_SUCCESS = "%s has been reset."
local DM = { name = "Die Todesminen", type = "party", id = 36 }
local OUT = { name = "", type = "none", id = 0 }
local function enter(i)
    STUB.instance = i
    STUB.fire("PLAYER_LEAVING_WORLD"); STUB.fire("PLAYER_ENTERING_WORLD")
end
local function fight() STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED") end
STUB.roster = {}
enter(DM); fight()
local F = _G.AmisiaRunTimer
local bar = F.mini
assert(F:IsShown() and not bar:IsShown() and F.minBtn.points.TOPRIGHT.rel == F.CloseButton, "open, the minus beside the x")

-- folded: the bar at the corner with the time and the bosses, which go on
F._right, F._top = 1300, 700
F.minBtn:Click()
assert(not F:IsShown() and bar:IsShown() and bar.points.TOPRIGHT.x == 1300, "folded")
assert(has(bar.page:GetText(), EN and "0/8 bosses" or "0/8 Bosse"), bar.page:GetText())
STUB.tick(65)
bar.scripts.OnUpdate(bar, 1.1)
assert(has(bar.page:GetText(), "1:0"), "the clock goes on: " .. bar.page:GetText())
STUB.fire("ENCOUNTER_END", 2741, "Boss", 1, 5, 1)
assert(has(bar.page:GetText(), "1/8"), "a kill counts: " .. bar.page:GetText())
assert(not F:IsShown() and AmisiaDB.settings.runTimerWindow.folded == true)

-- the dungeon reset: the unfinished run's bar goes; the next run comes as the bar again
STUB.fire("CHAT_MSG_SYSTEM", "Die Todesminen has been reset.")
enter(OUT)
assert(not bar:IsShown() and not F:IsShown(), "the run is over")
enter(DM); fight()
assert(bar:IsShown() and not F:IsShown(), "the next run folded")
assert(has(bar.page:GetText(), "0/8"), bar.page:GetText())

-- a drag keeps the place, a click opens the window there
bar._right, bar._top = 900, 500
bar.scripts.OnDragStart(bar); bar.scripts.OnDragStop(bar)
assert(AmisiaDB.settings.runTimerWindow.x == 900 - F:GetWidth(), "the place after a drag")
bar.scripts.OnMouseDown(bar, "LeftButton")
bar:Click()
assert(F:IsShown() and not bar:IsShown() and F.points.TOPLEFT.x == 900 - F:GetWidth(), "open where the bar was")
assert(AmisiaDB.settings.runTimerWindow.folded == nil, "no longer folded")

-- the bar's x closes it for this run only; the command opens the window
F.minBtn:Click()
bar.close:Click()
assert(not bar:IsShown() and not F:IsShown())
TW.Show("deadmines")
assert(F:IsShown() and not bar:IsShown() and AmisiaDB.settings.runTimerWindow.folded == nil, "opened by hand")
-- stopped while folded
F.minBtn:Click()
RT.Stop()
assert(not bar:IsShown() and not F:IsShown(), "stopped: both closed")
enter(OUT)
print("run window mini ok")
