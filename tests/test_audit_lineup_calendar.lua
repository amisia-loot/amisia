-- Two guild events in one raid night: the sign-up window, the raid calendar window and the calendar page keep them apart (by event id,
-- else start and title), the click signs up for the chosen one; a night alone means its raid. And a load of the calendar during
-- another one waits with it: the lineup never takes the not yet loaded list for an empty one.
STUB.player, STUB.class, STUB.officer = "Vulo Pala", "PALADIN", true
STUB.guild = { { name = "Vulo Pala", rank = 2, class = "PALADIN" }, { name = "Bob Eisherz", rank = 3, class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.Set("ui.view", "officer")
local cal = STUB.calendar({ writable = true, events = {
    { title = "Gildentreffen", days = 1, hour = 18, id = 21, eventType = 3, modStatus = "", inviteStatus = 7, inviteType = 1 },
    { title = "Molten Core", days = 1, hour = 20, id = 22, eventType = 0, modStatus = "", inviteStatus = 7, inviteType = 1 },
    { title = "Nachbesprechung", days = 1, hour = 23, noId = true, eventType = 3, modStatus = "", inviteStatus = 7, inviteType = 1 },
}, invites = { [22] = { { name = "Bob Eisherz", classFilename = "WARRIOR", inviteStatus = 6 } } } })
NS.SignupLoadTerms(); STUB.tick(1)
local terms = NS.SignupTerms()
local night = terms[1].night
assert(#terms == 3 and terms[3].night == night, "three dates of one night")
local function shows(fs, title) return (fs:GetText() or ""):find(title, 1, true) ~= nil end

-- the night alone: its raid
local F = NS.ShowSignup(night)
assert(shows(F.pick.label, "Molten Core"), F.pick.label:GetText())
-- the picker: each date, also the one without an id
for i, t in ipairs(terms) do
    F.pick.onPick(F.pick.values[i].value)
    assert(shows(F.pick.label, t.title), F.pick.label:GetText())
end
-- the click goes to the chosen event only
F.pick.onPick(F.pick.values[2].value)
STUB.inClick = true
F.yes:Click()
STUB.inClick = false
STUB.tick(6)
assert(cal.events[2].inviteStatus == 6 and cal.events[1].inviteStatus == 7, "signed up for Molten Core")
assert(NS.SignupOf()[night].e == "22", "the saved sign-up: one per night, with its event")

-- the raid calendar window: the row clicked
local W = NS.ShowRaidCalendar(night)
STUB.tick(1)
assert(W.head:GetText() == "Molten Core", W.head:GetText())
for i, t in ipairs(terms) do
    W.dates.rows[i]:Click()
    assert(W.head:GetText() == t.title, W.head:GetText())
    for k = 1, 3 do assert(W.dates.rows[k].sel:IsShown() == (k == i), "one row marked") end
end
W.dates.rows[1]:Click()
W.signup:Click()
assert(shows(F.pick.label, "Gildentreffen"), "its sign-up window at the same date")

-- the calendar page at the window's date, its "Anmelden ..." at the page's
W.page:Click()
local P = NS.PageFrame("calendar")
local function chosen() for _, b in ipairs(P.terms) do if b:IsShown() and b.sel:IsShown() then return b.term.title end end end
assert(chosen() == "Gildentreffen", tostring(chosen()))
P.terms[2]:Click()
P.signup:Click()
assert(shows(F.pick.label, "Molten Core"), F.pick.label:GetText())

-- loads during a load
local ev = terms[2]
local got
STUB.tick(5)
NS.LineupReadCalendar(ev, function(n) got = n end); STUB.tick(2)
assert(got == night and NS.LineupNight(night).cal, "the night has its event")
cal.loaded = false
local answers = 0
NS.SignupLoadTerms(function(list) assert(#list == 3) answers = answers + 1 end)
NS.SignupLoadTerms(function(list) assert(#list == 3) answers = answers + 1 end)
NS.LineupCalendarAgain(night)
assert(answers == 0 and not NS.LineupNight(night).cal.lost, "not loaded is not gone")
STUB.tick(15)
assert(answers == 2 and not NS.LineupNight(night).cal.lost, "everyone who asked got the list")
-- another wait (a month being set) runs: nothing is known yet
cal.loaded = false
NS.Cal._reset()
local why
NS.Cal.CanReadMonth = function() return true end
C_Calendar.GetMonthInfo = function() return { year = 2026, month = 1, numDays = 31 } end
C_Calendar.SetAbsMonth = function() end
NS.Cal.Month(2026, 9, function() end)
NS.Cal.Load(function(_, w) why = w end)
NS.LineupCalendarAgain(night)
assert(why == "busy" and not NS.LineupNight(night).cal.lost, "busy is no answer")
