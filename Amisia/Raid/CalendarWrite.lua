-- Amisia calendar writing (part H3 of docs/specs/2026-10-10-raid-aufstellung.md, D-42): the player signs up, tentative or off in the
-- game calendar with the same click that signs up in Amisia. Only the own character, only a guild event with sign-up (inviteType
-- Signup), never for an event the player created, in combat, with the client's calendar window shown, from a message (login re-send,
-- AQ answers) or retried from a timer. Calls are the client's own (Blizzard_Calendar.lua 2909-3070):
-- Anmelden   not signed up: ContextMenuSelectEvent + ContextMenuEventSignUp inside the click; tentative: RemoveEvent, then EventSignUp
-- Vorläufig  not signed up: EventTentative; signed up: RemoveEvent, then EventTentative
-- Abmelden   signed up or tentative: RemoveEvent
-- Afterwards the own status is read again; a blocked call (ADDON_ACTION_BLOCKED/FORBIDDEN), CALENDAR_UPDATE_ERROR or an unchanged
-- status ends with "err" and the window asks the player to sign up in the calendar. /amisia selbsttest kalender schreiben
-- (Core/SelfTestCalendarWrite.lua) tries every call; CW.PLAN is the place to change them.
local ADDON, ns = ...
ns.Load(function()
local L, N_ = ns.L, ns.N_

local CW = {}
ns.CalWrite = CW

CW.CHECK_AFTER = 2       -- seconds after the calls (or the first calendar event) before the status is read
CW.WAIT = 8              -- seconds until the status must have changed
local plain = ns.Plain

CW.IN, CW.TENT, CW.OUT = ns.Cal.IN, ns.Cal.TENT, ns.Cal.OUT
local WANT = { A = CW.IN, V = CW.TENT, X = CW.OUT }

-- What a click needs, by the wanted status and the group of the status now: a list of steps (client function names; "menu" =
-- ContextMenuSelectEvent + ContextMenuEventSignUp inside the click), nil when nothing is to do.
CW.PLAN = {
    A = { OUT = { "menu" }, TENT = { "RemoveEvent", "EventSignUp" } },
    V = { OUT = { "EventTentative" }, IN = { "RemoveEvent", "EventTentative" } },
    X = { IN = { "RemoveEvent" }, TENT = { "RemoveEvent" } },
}
-- Statuses an officer set (Invited, Declined, Confirmed, Out, Standby): the client offers "Anmelden" and "Vorläufig" only while not
-- signed up (7), so Amisia writes neither then; "Abmelden" stays RemoveEvent (offered for every status but 7).
CW.OFFICER = { [0] = true, [2] = true, [3] = true, [4] = true, [5] = true }

local function today()
    local C = _G.C_DateAndTime
    local f = type(C) == "table" and C.GetCurrentCalendarTime
    if type(f) == "function" then
        local ok, d = pcall(f)
        if ok and type(d) == "table" then
            local y, m, dd = plain(d.year), plain(d.month), plain(d.monthDay)
            if type(y) == "number" and type(m) == "number" and type(dd) == "number" then
                return ("%04d-%02d-%02d"):format(y, m, dd)
            end
        end
    end
    return date("%Y-%m-%d")
end

-- Whether ev is on a calendar day before today: the client takes no answer there (isTodayOrLater), also while the 00:00-06:00 raid night shows it.
function CW.Past(ev)
    return type(ev) == "table" and type(ev.at) == "number" and date("%Y-%m-%d", ev.at) < today()
end

CW.FUNCS = { "GetDayEvent", "ContextMenuSelectEvent", "ContextMenuEventSignUp", "EventSignUp", "EventTentative", "RemoveEvent" }

local api, call = ns.Cal.api, ns.Cal.call

function CW.Group(status)
    if CW.IN[status] then return "IN" end
    if CW.TENT[status] then return "TENT" end
    if CW.OUT[status] then return "OUT" end
    return nil
end

function CW.Plan(want, status)
    local p = CW.PLAN[want]
    local g = CW.Group(status)
    return p and g and p[g] or nil
end

function CW.Available()
    if not ns.Cal.CanReadInvites() then return false end
    for _, n in ipairs(CW.FUNCS) do
        if not api(n) then return false end
    end
    return true
end

CW.Target = ns.Cal.Target

-- Watching the client while a write runs
local BLOCK = { ADDON_ACTION_BLOCKED = true, ADDON_ACTION_FORBIDDEN = true }
local ERRORS = { CALENDAR_UPDATE_ERROR = true, CALENDAR_UPDATE_ERROR_WITH_COUNT = true, CALENDAR_UPDATE_ERROR_WITH_PLAYER_NAME = true }
local CHANGES = { CALENDAR_UPDATE_EVENT_LIST = true, CALENDAR_UPDATE_GUILD_EVENTS = true, CALENDAR_UPDATE_EVENT = true,
                  CALENDAR_UPDATE_INVITE_LIST = true }
CW.WATCH = {}
for _, t in ipairs({ BLOCK, ERRORS, CHANGES }) do
    for e in pairs(t) do CW.WATCH[#CW.WATCH + 1] = e end
end
table.sort(CW.WATCH)

local watcher, job

local function onEvent(_, event, ...)
    local j = job
    if not j then return end
    if BLOCK[event] then
        local who, what = ...
        if ns.OwnAddon(plain(who)) then j.blocked = j.blocked or tostring(plain(what) or "?") end
    elseif ERRORS[event] then
        j.error = j.error or tostring(plain((...)) or event)
    elseif CHANGES[event] and j.onChange then
        j.onChange()
    end
end

local function listen(on)
    if not watcher then
        watcher = CreateFrame("Frame")
        watcher:SetScript("OnEvent", onEvent)
    end
    for _, e in ipairs(CW.WATCH) do
        if on then pcall(watcher.RegisterEvent, watcher, e) else pcall(watcher.UnregisterEvent, watcher, e) end
    end
end

local function runSteps(t, steps)
    for _, s in ipairs(steps) do
        local ok, err
        if s == "menu" then
            ok, err = pcall(C_Calendar.ContextMenuSelectEvent, t.offset, t.day, t.index)
            if ok then ok, err = pcall(C_Calendar.ContextMenuEventSignUp) end
        else
            ok, err = pcall(C_Calendar[s])
        end
        if not ok then return false, tostring(err) end
    end
    return true
end

-- The write of a click. The reasons (chat and the hint's tooltip).
local WHY = {
    off = N_("Einstellung \"Auch im Spielkalender eintragen\" ist aus."),
    nofunc = N_("Der Spielkalender bietet die nötigen Funktionen nicht."),
    combat = N_("Im Kampf trägt Amisia nicht in den Kalender ein."),
    window = N_("Das Kalenderfenster des Spiels ist offen."),
    busy = N_("Der Kalender ist gerade beschäftigt."),
    gone = N_("Das Ereignis steht nicht mehr im Kalender."),
    nosignup = N_("Das Ereignis ist kein Gildenereignis mit Anmeldung."),
    blocked = N_("Das Spiel hat den Eintrag blockiert."),
    error = N_("Der Kalender meldet einen Fehler."),
    unchanged = N_("Der Kalender zeigt keinen neuen Stand."),
    open = N_("Der Kalender hat das Ereignis nicht geöffnet."),
    failed = N_("Der Aufruf im Kalender ging schief."),
    status = N_("Der Kalender nennt deinen Stand bei diesem Ereignis nicht."),
    unknown = N_("Der Kalender sagt nicht, wer das Ereignis angelegt hat."),
}
local OPEN_WHY = { combat = "combat", window = "window", other = "open" }
function CW.Why(why) return L[WHY[why] or WHY.failed] end

function CW.Busy() return job ~= nil end

local function finish(j, ok, why)
    if j.done then return end
    j.done = true
    if job == j then
        job = nil
        listen(false)
    end
    j.fn(ok, why, j.detail)
end

local verify

local function schedule(j, d)
    if j.done or j.pending then return end
    j.pending = true
    C_Timer.After(d, function()
        j.pending = false
        verify(j)
    end)
end

-- Reads the own status after the calls: the day event, every CW.CHECK_AFTER seconds; at CW.WAIT the opened event once more for the last word.
verify = function(j)
    if j.done then return end
    if j.blocked then return finish(j, false, "blocked") end
    if j.error then
        j.detail = j.error
        return finish(j, false, "error")
    end
    local t = CW.Target(j.ev)
    if t and WANT[j.want][t.status] then return finish(j, true) end
    if GetTime() - j.at < CW.WAIT then return schedule(j, CW.CHECK_AFTER) end
    ns.Cal.Open(j.ev, function()
        local info = call("GetEventInfo")
        return type(info) == "table" and plain(info.inviteStatus) or nil
    end, function(status, why)
        if j.done then return end
        if j.blocked then return finish(j, false, "blocked") end
        if type(status) == "number" and WANT[j.want][status] then return finish(j, true) end
        finish(j, false, status == nil and why == "window" and "window" or "unchanged")
    end)
end

-- The player's click: want (A/V/X) for term (an entry of ns.SignupTerms()). fn(ok, why) when done (ok true: the calendar shows it or
-- nothing to do; why "creator", "officer" (an officer set the status and the click is Anmelden/Vorläufig), "past": nothing written).
-- Returns false and why when nothing could start (fn is called too), true when it runs.
function CW.Write(term, want, fn)
    local function no(why)
        fn(false, why)
        return false, why
    end
    if not WANT[want] then return no("failed") end
    if not CW.Available() then return no("nofunc") end
    if InCombatLockdown() then return no("combat") end
    if job or ns.Cal.Busy() then return no("busy") end
    if ns.Cal.WindowShown() then return no("window") end
    local t, why = CW.Target(term)
    if not t then return no(why) end
    if not t.signup then return no("nosignup") end
    if CW.Past(t.ev) then
        fn(true, "past")
        return true, "past"
    end
    if t.creator then
        fn(true, "creator")
        return true, "creator"
    end
    -- the creator's remove may delete the event for everyone: unknown counts as no
    if t.creator == nil then return no("unknown") end
    if not CW.Group(t.status) then return no("status") end
    if want ~= "X" and CW.OFFICER[t.status] then
        fn(true, "officer", t.status)
        return true, "officer"
    end
    local steps = CW.Plan(want, t.status)
    if not steps then
        fn(true, "same")
        return true, "same"
    end
    local j = { ev = t.ev, want = want, fn = fn, at = GetTime() }
    job = j
    listen(true)
    j.onChange = function() if j.called then schedule(j, CW.CHECK_AFTER) end end
    local function after(ok, err)
        j.called = true
        if not ok then
            j.detail = err
            return finish(j, false, j.blocked and "blocked" or OPEN_WHY[err] or "failed")
        end
        if j.blocked then return finish(j, false, "blocked") end
        schedule(j, CW.CHECK_AFTER)
    end
    if steps[1] == "menu" then
        local ok, err = runSteps(t, steps)
        after(ok, err)
        return true
    end
    -- the event opened first: the client's buttons act on the open event
    ns.Cal.Open(t.ev, function()
        -- a fight that began while the client opened it, its calendar window opened meanwhile, or another event open: nothing is called
        if InCombatLockdown() then return { false, "combat" } end
        if ns.Cal.WindowShown() then return { false, "window" } end
        if not ns.Cal.OpenIsSignup(t.ev) then return { false, "other" } end
        return { runSteps(t, steps) }
    end, function(res, whyOpen)
        if j.done then return end
        if not res then return finish(j, false, whyOpen == "window" and "window" or "open") end
        after(res[1], res[2])
    end)
    return true
end

CW._reset = function() job = nil if watcher then listen(false) end end
end)
