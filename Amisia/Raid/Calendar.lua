-- Amisia calendar reading (D-42, spec 2026-10-10 parts G and H): guild events of the game calendar and the invite list of one of
-- them, read only. Shared by the raid lineup (G), the raid sign-up (H) and the probe (/amisia selbsttest kalender). Every guild event
-- (GUILD_EVENT) counts, the raid type first (Forever offers "Schlachtzug" only with a raid instance); GetGuildEventSelectionInfo's
-- offsetMonths (the client's own code reads offsetMonth). An event is never opened while the client's calendar window is shown;
-- the invite list is read after CALENDAR_OPEN_EVENT (CALENDAR_UPDATE_INVITE_LIST counts too, client 70338 sends only the first) and
-- the event is closed after every read. Nothing here changes the calendar; Cal.Open only holds an event open for CalendarWrite.lua.
local ADDON, ns = ...
ns.Load(function()
local L, N_ = ns.L, ns.N_

local Cal = {}
ns.Cal = Cal

Cal.DAYS = 14             -- the dates shown: tonight's raid night up to 14 days ahead
Cal.WAIT = 10             -- seconds to wait for the client's answer
Cal.MAX_INVITES = 80      -- invites read of one event (the lineup's 80 names)
Cal.TITLE_MAX = 40
Cal.QUIET = 3             -- seconds after an own read in which calendar events are no change
Cal.STUCK = 5             -- an open or a wait still running this long after Cal.WAIT lost its answer
local DAY = 86400

-- Enum.CalendarStatus: client name, Amisia's code (the lineup's st) and the probe's word
Cal.STATUS = {
    [0] = { "Invited", "I", N_("eingeladen") }, [1] = { "Available", "A", N_("angemeldet") },
    [2] = { "Declined", "X", N_("abgesagt") }, [3] = { "Confirmed", "B", N_("bestätigt") },
    [4] = { "Out", "X", N_("abgesagt") }, [5] = { "Standby", "E", N_("Ersatz") },
    [6] = { "Signedup", "A", N_("angemeldet") }, [7] = { "NotSignedup", "O", N_("ohne Antwort") },
    [8] = { "Tentative", "V", N_("vorläufig") },
}
Cal.EVENT_TYPES = { [0] = "Raid", [1] = "Dungeon", [2] = "PvP", [3] = "Meeting", [4] = "Other", [5] = "HeroicDeprecated" }
Cal.INVITE_TYPES = { [0] = "Normal", [1] = "Signup" }
Cal.TYPE_WORD = { [0] = N_("Schlachtzug"), [1] = N_("Dungeon"), [2] = N_("PvP"), [3] = N_("Treffen"), [4] = N_("Sonstiges") }
local WEEKDAY = { N_("So##Tag"), N_("Mo##Tag"), N_("Di##Tag"), N_("Mi##Tag"), N_("Do##Tag"), N_("Fr##Tag"), N_("Sa##Tag") }

local plain = ns.Plain

local function api(name)
    local C = _G.C_Calendar
    local f = type(C) == "table" and C[name]
    return type(f) == "function" and f or nil
end

function Cal.Available()
    return api("OpenCalendar") ~= nil and api("GetNumGuildEvents") ~= nil and api("GetGuildEventInfo") ~= nil
end

function Cal.CanReadInvites()
    if not Cal.Available() then return false end
    for _, n in ipairs({ "GetGuildEventSelectionInfo", "OpenEvent", "GetNumInvites", "EventGetInvite", "CloseEvent" }) do
        if not api(n) then return false end
    end
    return true
end

-- The client's calendar window: true shown, false hidden, nil not loaded.
function Cal.WindowShown()
    local f = _G.CalendarFrame
    if type(f) ~= "table" or type(f.IsShown) ~= "function" then return nil end
    local ok, on = pcall(f.IsShown, f)
    return ok and on and true or false
end

-- "2026-10-11 20:00" and { year, month, day, hour, min } of a table with year, month, monthDay, hour, minute; nil if not plain numbers.
function Cal.Stamp(t)
    if type(t) ~= "table" then return nil end
    local y, m, d, h, mi = plain(t.year), plain(t.month), plain(t.monthDay), plain(t.hour), plain(t.minute)
    for _, v in ipairs({ y, m, d, h, mi }) do if type(v) ~= "number" then return nil end end
    return ("%04d-%02d-%02d %02d:%02d"):format(y, m, d, h, mi), { year = y, month = m, day = d, hour = h, min = mi }
end

function Cal.Epoch(t)
    local _, tbl = Cal.Stamp(t)
    if not tbl then return nil end
    local ok, at = pcall(time, tbl)
    return ok and type(at) == "number" and at or nil
end

-- The month offset of GetGuildEventSelectionInfo: offsetMonths (in game), else the name the client's own code reads.
function Cal.Offset(sel)
    return plain(sel.offsetMonths) or plain(sel.offsetMonth) or 0
end

local function isGuildEvent(info)
    local ct = type(info) == "table" and plain(info.calendarType)
    return ct == "GUILD_EVENT"
end

-- The text of a client error (a global string's name, as the client's popup shows it).
function Cal.ErrorText(name, extra)
    name = plain(name)
    local text = type(name) == "string" and _G[name]
    if type(text) == "string" and text ~= "" then
        if extra ~= nil and text:find("%%") then
            local ok, s = pcall(string.format, text, plain(extra))
            if ok then text = s end
        end
        return Cal.Clean(text, 200)
    end
    return type(name) == "string" and Cal.Clean(name, 200) or nil
end

-- The event to take from a list of { info = GetGuildEventInfo }: the first guild event of the raid type, else the first; nil if none.
function Cal.PickTarget(list)
    local any
    for _, ev in ipairs(list or {}) do
        local e = ev.info
        if isGuildEvent(e) then
            if plain(e.eventType) == 0 then return ev end
            any = any or ev
        end
    end
    return any
end

function Cal.WeekdayShort(wday) return L[WEEKDAY[wday] or WEEKDAY[1]] end

function Cal.When(at)
    if type(at) ~= "number" then return "?" end
    local d = date("*t", at)
    return ("%s %s"):format(L[WEEKDAY[d.wday]], date("%H:%M", at))
end

-- A calendar text (title, note) for display: codes and bars away, cut to max bytes.
function Cal.Clean(text, max)
    text = plain(text)
    if type(text) ~= "string" then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
    text = text:gsub("[%c|]", " ")
    return ns.CleanNote and ns.CleanNote(text, max or Cal.TITLE_MAX) or text:sub(1, max or Cal.TITLE_MAX)
end

local function call(name, ...)
    local f = api(name)
    if not f then return nil end
    local ok, a = pcall(f, ...)
    if not ok then return nil end
    return a
end
-- a C_Calendar function or nil, and a protected call of one (its first value, nil on an error); CalendarWrite uses them
Cal.api, Cal.call = api, call

-- The guild events loaded now, from tonight's raid night up to Cal.DAYS days ahead, by time: { { index, id (digits), title, at, type,
-- raid, own = status code or nil, tex = the event's texture or nil } }. The client lists what OpenCalendar loaded; nothing is asked here.
function Cal.Events()
    local out = {}
    local n = tonumber(plain(call("GetNumGuildEvents"))) or 0
    local now = time()
    local first = ns.NightOf and ns.NightOf(now) or date("%Y-%m-%d", now)
    local last = now + Cal.DAYS * DAY
    for i = 1, math.min(n, 100) do
        local e = call("GetGuildEventInfo", i)
        if isGuildEvent(e) then
            local at = Cal.Epoch(e)
            local night = at and (ns.NightOf and ns.NightOf(at) or date("%Y-%m-%d", at))
            if at and night >= first and at <= last then
                local id = plain(e.eventID)
                local typ = plain(e.eventType)
                local st = plain(e.inviteStatus)
                local tex = plain(e.texture)
                out[#out + 1] = { index = i, id = type(id) == "number" and ("%.0f"):format(id) or nil, at = at, night = night,
                    title = Cal.Clean(e.title) or "?", type = type(typ) == "number" and typ or nil, raid = typ == 0,
                    own = type(st) == "number" and Cal.STATUS[st] and Cal.STATUS[st][2] or nil,
                    tex = type(tex) == "number" and tex > 0 and tex or nil, info = e }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.at ~= b.at then return a.at < b.at end
        return a.index < b.index
    end)
    return out
end

function Cal.Next(list)
    return Cal.PickTarget(list)
end

-- Enum.CalendarStatus in groups: signed up (Available, Confirmed, Standby, Signedup), tentative, out (Invited, Declined, Out, NotSignedup).
Cal.IN = { [1] = true, [3] = true, [5] = true, [6] = true }
Cal.TENT = { [8] = true }
Cal.OUT = { [0] = true, [2] = true, [4] = true, [7] = true }

-- ev (an entry of Cal.Events()) in the events loaded now, found by id (else time and title; the index may have moved), and its
-- GetGuildEventSelectionInfo; nil when gone.
local function findEvent(ev)
    for _, e in ipairs(Cal.Events()) do
        if (ev.id and e.id == ev.id) or (not ev.id and e.at == ev.at and e.title == ev.title) then
            local sel = call("GetGuildEventSelectionInfo", e.index)
            if type(sel) ~= "table" then return nil end
            return e, sel
        end
    end
    return nil
end

-- An event of Cal.Events() as it stands now, found by its id, with its day event (GetDayEvent, read only): { ev, offset, day, index,
-- status (own), signup (guild event with sign-up), creator (nil: unknown, a write treats it so), modStatus, inviteType }; nil and "gone"
-- when not in the calendar any more or the day event at its place is another one (eventID).
function Cal.Target(ev)
    local now, sel = findEvent(ev)
    if not now then return nil, "gone" end
    local offset, day, index = Cal.Offset(sel), plain(sel.monthDay), plain(sel.eventIndex)
    local d = call("GetDayEvent", offset, day, index)
    d = type(d) == "table" and d or {}
    -- the day event at that place must be this event: the menu's sign-up selects it by its place
    local did = plain(d.eventID)
    if type(did) == "number" and now.id and ("%.0f"):format(did) ~= now.id then return nil, "gone" end
    local status = plain(d.inviteStatus)
    if type(status) ~= "number" then status = plain(now.info and now.info.inviteStatus) end
    local ctype = plain(d.calendarType) or plain(now.info and now.info.calendarType)
    local itype, mod = plain(d.inviteType), plain(d.modStatus)
    return { ev = now, offset = offset, day = day, index = index, status = type(status) == "number" and status or nil,
             signup = itype == 1 and ctype == "GUILD_EVENT", creator = (type(mod) == "string" or nil) and mod == "CREATOR",
             modStatus = mod, inviteType = itype }
end

-- Waiting for the client: one wait at a time
local held              -- the calendar probe runs (Cal.Hold)
local waiter            -- { want = { event = true }, done = fn(gotEvent) }
local busy = false      -- an own open is running
local busyAt = 0        -- since when (GetTime)
local quietUntil = 0    -- calendar events until then come from the own read

local CHANGE = { CALENDAR_UPDATE_EVENT_LIST = true, CALENDAR_UPDATE_GUILD_EVENTS = true, CALENDAR_UPDATE_INVITE_LIST = true,
                 CALENDAR_UPDATE_EVENT = true, CALENDAR_NEW_EVENT = true }

local function onEvent(event, ...)
    if waiter and waiter.want[event] then
        local w = waiter
        waiter = nil
        w.done(event, ...)
        return
    end
    if CHANGE[event] and not busy and not held and GetTime() >= quietUntil then ns.Fire("CALENDAR_CHANGED", event) end
end
for _, e in ipairs({ "CALENDAR_UPDATE_EVENT_LIST", "CALENDAR_UPDATE_GUILD_EVENTS", "CALENDAR_OPEN_EVENT",
                     "CALENDAR_UPDATE_INVITE_LIST", "CALENDAR_UPDATE_EVENT", "CALENDAR_NEW_EVENT" }) do
    ns.OnEvent(e, function(...) onEvent(e, ...) end)
end

-- Waits for one of the events in want (a list) for at most Cal.WAIT seconds; then fn(event or nil).
local function wait(want, fn)
    local set, token = {}, {}
    for _, e in ipairs(want) do set[e] = true end
    local finished = false
    local function done(event)
        if finished then return end
        finished = true
        if waiter and waiter.token == token then waiter = nil end
        -- next frame: the client fills its lists after the event's handlers
        C_Timer.After(0, function() fn(event) end)
    end
    waiter = { want = set, done = done, token = token, at = GetTime() }
    C_Timer.After(Cal.WAIT, function() done(nil) end)
    return function()
        finished = true
        if waiter and waiter.token == token then waiter = nil end
    end
end

-- An open or wait whose answer got lost (an error in a handler, a timer the client dropped) must not keep the calendar busy until
-- /reload: still running Cal.STUCK seconds after its time-out it counts as over (2.25.1).
local function unstick()
    local now = GetTime()
    if busy and now - busyAt > Cal.WAIT + Cal.STUCK then busy = false end
    if waiter and now - (waiter.at or 0) > Cal.WAIT + Cal.STUCK then waiter = nil end
end

-- Whether an own open runs or a calendar probe holds the calendar (nothing else may open or write an event then).
function Cal.Busy()
    unstick()
    return busy or held or false
end

-- The calendar probes open events themselves: while one runs, nothing here opens one, the write waits and no change is reported.
function Cal.Hold(on) held = on and true or false end

-- Loads the guild events (OpenCalendar) and calls fn(list) with Cal.Events(), or fn(nil, why) ("off": no calendar). An already
-- loaded list comes at once (OpenCalendar still asks for the newest state; a change comes as CALENDAR_CHANGED). While a load waits,
-- others wait with it; during another wait fn(list, "busy"): an empty list says nothing then.
function Cal.Load(fn)
    if not Cal.Available() then return fn(nil, "off") end
    unstick()
    local before = tonumber(plain(call("GetNumGuildEvents"))) or 0
    if before > 0 then
        pcall(C_Calendar.OpenCalendar)
        return fn(Cal.Events())
    end
    if waiter and waiter.loads then
        waiter.loads[#waiter.loads + 1] = fn
        return
    end
    if waiter then return fn(Cal.Events(), "busy") end
    local loads = { fn }
    wait({ "CALENDAR_UPDATE_GUILD_EVENTS", "CALENDAR_UPDATE_EVENT_LIST" }, function()
        for _, f in ipairs(loads) do
            local ok, err = pcall(f, Cal.Events())
            if not ok then ns.ReportError(err) end
        end
    end)
    waiter.loads = loads
    pcall(C_Calendar.OpenCalendar)
end

-- The invites of the event the client has open: { { name, class, level, code, status, note } } (at most Cal.MAX_INVITES;
-- secret and empty names left out) and the count the client named.
function Cal.ReadOpen()
    local out = {}
    local n = tonumber(plain(call("GetNumInvites"))) or 0
    for i = 1, math.min(n, Cal.MAX_INVITES) do
        local v = call("EventGetInvite", i)
        local name = type(v) == "table" and ns.FullName(plain(v.name)) or nil
        if name then
            local st = plain(v.inviteStatus)
            local class = plain(v.classFilename)
            out[#out + 1] = { name = name, class = type(class) == "string" and class or nil, level = tonumber(plain(v.level)),
                status = type(st) == "number" and st or nil, code = type(st) == "number" and Cal.STATUS[st] and Cal.STATUS[st][2] or nil,
                note = Cal.Clean(v.notes) }
        end
    end
    return out, n
end

local function openIs(ev)
    if not api("IsEventOpen") or call("IsEventOpen") ~= true then return false end
    local info = call("GetEventInfo")
    if type(info) ~= "table" then return false end
    return Cal.Clean(info.title) == ev.title and Cal.Epoch(info.time) == ev.at
end

local function close()
    pcall(C_Calendar.CloseEvent)
end

-- Whether the event the client opened is ev: start and title as far as readable (another open in between, a click in the
-- calendar window or the probe, opens another one).
local function openedIs(ev)
    local info = call("GetEventInfo")
    if type(info) ~= "table" then return true end
    local at, title = Cal.Epoch(info.time), Cal.Clean(info.title)
    if at and at ~= ev.at then return false end
    if title and title ~= ev.title then return false end
    return true
end

-- Whether the open event is ev, strictly, before a write: info readable, same title and start, a guild event with sign-up.
function Cal.OpenIsSignup(ev)
    local info = call("GetEventInfo")
    if type(info) ~= "table" or type(ev) ~= "table" then return false end
    if Cal.Clean(info.title) ~= ev.title or Cal.Epoch(info.time) ~= ev.at then return false end
    return plain(info.calendarType) == "GUILD_EVENT" and plain(info.inviteType) == 1
end

-- Opens ev (an entry of Cal.Events()) and calls use() while it is open, then closes it: fn(use's result) or fn(nil, why) with why
-- "off", "busy", "combat", "window" (never opened then), "gone", "open", "timeout", "other" (see Cal.Read). CalendarWrite uses it.
local function openFor(ev, use, fn)
    local now, sel = findEvent(ev)
    if not now then return fn(nil, "gone") end
    busy, busyAt = true, GetTime()
    local function finish(result, extra, keep)
        if not keep then close() end
        busy = false
        quietUntil = GetTime() + Cal.QUIET
        fn(result, extra)
    end
    local cancel = wait({ "CALENDAR_OPEN_EVENT", "CALENDAR_UPDATE_INVITE_LIST" }, function(event)
        if not event then return finish(nil, "timeout") end
        -- another event came open: not used; one the calendar window shows stays open
        if not openedIs(ev) then return finish(nil, "other", Cal.WindowShown()) end
        local a, b = use()
        finish(a, b)
    end)
    local ok, opened = pcall(C_Calendar.OpenEvent, Cal.Offset(sel), plain(sel.monthDay), plain(sel.eventIndex))
    if not ok or opened == false then
        cancel()
        close()
        busy = false
        quietUntil = GetTime() + Cal.QUIET
        return fn(nil, "open")
    end
end

function Cal.Open(ev, use, fn)
    if not Cal.CanReadInvites() then return fn(nil, "off") end
    unstick()
    if busy or waiter or held then return fn(nil, "busy") end
    if InCombatLockdown() then return fn(nil, "combat") end
    if Cal.WindowShown() then return fn(nil, "window") end
    openFor(ev, use, fn)
end

-- Reads the invite list of ev: fn(invites, n) or fn(nil, why) with why "off" (no calendar or function), "busy", "combat", "window"
-- (shows another event), "gone", "open" (OpenEvent refused), "timeout" (no answer within Cal.WAIT), "other" (another event came open).
-- With the window showing exactly ev it reads that and leaves it open; else it opens ev and always closes it.
function Cal.Read(ev, fn)
    if not Cal.CanReadInvites() then return fn(nil, "off") end
    unstick()
    if busy or waiter or held then return fn(nil, "busy") end
    if InCombatLockdown() then return fn(nil, "combat") end
    if Cal.WindowShown() then
        if openIs(ev) then return fn(Cal.ReadOpen()) end
        return fn(nil, "window")
    end
    openFor(ev, Cal.ReadOpen, fn)
end

-- A whole month (F-217, D-142): every guild event, guild announcement and own event or invite on the month sheet, read only.
-- The sheet shows these calendar types (no holidays, no raid resets: spec 2026-11-15, question 4).
Cal.MONTH_KINDS = { GUILD_EVENT = true, GUILD_ANNOUNCEMENT = true, PLAYER = true }
Cal.MONTH_WAIT = 3        -- seconds to wait for the events of a month loaded with SetAbsMonth
Cal.DAY_MAX = 20          -- events read per day

function Cal.CanReadMonth()
    for _, n in ipairs({ "GetMonthInfo", "GetNumDayEvents", "GetDayEvent", "SetAbsMonth", "OpenCalendar" }) do
        if not api(n) then return false end
    end
    return true
end

-- The month the client's calendar has set: index y * 12 + m - 1, y, m; nil if unknown.
function Cal.MonthSet()
    local info = call("GetMonthInfo", 0)
    local y, m = type(info) == "table" and plain(info.year), type(info) == "table" and plain(info.month)
    if type(y) ~= "number" or type(m) ~= "number" then return nil end
    return y * 12 + (m - 1), y, m
end

-- The events of the month at offset (from the set month), which is y, m (true when an event could not be read: a secret value in a
-- lockdown, the list is not whole): { { id, at, night, title, kind, type, raid, own, status, by, signup, creator, tex } } by time.
function Cal.ReadMonth(offset, y, m)
    local out, partial = {}, false
    local info = call("GetMonthInfo", offset)
    local days = type(info) == "table" and tonumber(plain(info.numDays)) or nil
    if not days or days < 28 or days > 31 then days = tonumber(date("%d", time({ year = y, month = m + 1, day = 0, hour = 12 }))) or 31 end
    for d = 1, days do
        local n = tonumber(plain(call("GetNumDayEvents", offset, d))) or 0
        for i = 1, math.min(n, Cal.DAY_MAX) do
            local e = call("GetDayEvent", offset, d, i)
            local kind = type(e) == "table" and plain(e.calendarType)
            if not kind then partial = true end
            -- an event of several days shows on its first only (the client marks the others)
            local seq = type(e) == "table" and plain(e.sequenceType)
            if kind and Cal.MONTH_KINDS[kind] and (seq == nil or seq == "" or seq == "START") then
                local at = Cal.Epoch(e.startTime)
                local t = at and date("*t", at)
                -- the day the client listed it under: an event read under another day is not this month's
                if t and t.year == y and t.month == m then
                    local id, typ, st = plain(e.eventID), plain(e.eventType), plain(e.inviteStatus)
                    local mod, itype, tex = plain(e.modStatus), plain(e.inviteType), plain(e.iconTexture)
                    out[#out + 1] = { id = type(id) == "number" and ("%.0f"):format(id) or nil, at = at,
                        night = ns.NightOf and ns.NightOf(at) or date("%Y-%m-%d", at), title = Cal.Clean(e.title) or "?",
                        kind = kind, type = type(typ) == "number" and typ or nil, raid = typ == 0 and kind == "GUILD_EVENT",
                        status = type(st) == "number" and st or nil, own = type(st) == "number" and Cal.STATUS[st] and Cal.STATUS[st][2] or nil,
                        by = Cal.Clean(e.invitedBy, 48), signup = itype == 1, creator = mod == "CREATOR",
                        tex = type(tex) == "number" and tex > 0 and tex or nil }
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.at ~= b.at then return a.at < b.at end
        return (a.id or "") < (b.id or "")
    end)
    return out, partial
end

-- Reads the month y, m (1-12): fn(list, partial) (partial: not whole, read again soon) or fn(nil, why) with why "off", "busy", "combat",
-- "window". The set month and its neighbours are loaded and read at once. Another one is set with SetAbsMonth, read after
-- CALENDAR_UPDATE_EVENT_LIST (at most Cal.MONTH_WAIT seconds), and the earlier month comes back; never while the client's calendar window is
-- shown (it shows the set month), in combat or while an event is open or a probe holds the calendar (offsets count from the set month).
function Cal.Month(y, m, fn)
    if not Cal.CanReadMonth() then return fn(nil, "off") end
    unstick()
    local cur, cy, cm = Cal.MonthSet()
    if not cur then return fn(nil, "off") end
    local off = y * 12 + (m - 1) - cur
    if off >= -1 and off <= 1 then return fn(Cal.ReadMonth(off, y, m)) end
    if busy or waiter or held then return fn(nil, "busy") end
    if InCombatLockdown() then return fn(nil, "combat") end
    if Cal.WindowShown() then return fn(nil, "window") end
    busy, busyAt = true, GetTime()
    local function back()
        -- the client's window opened meanwhile sets its own month (OnShow): left as it is
        if not Cal.WindowShown() then pcall(C_Calendar.SetAbsMonth, cm, cy) end
        busy = false
        quietUntil = GetTime() + Cal.QUIET
    end
    if not pcall(C_Calendar.SetAbsMonth, m, y) then
        back()
        return fn(nil, "off")
    end
    local set, token = { CALENDAR_UPDATE_EVENT_LIST = true }, {}
    local finished = false
    local function done(event)
        if finished then return end
        finished = true
        if waiter and waiter.token == token then waiter = nil end
        C_Timer.After(0, function()
            if Cal.MonthSet() ~= y * 12 + (m - 1) then
                back()
                return fn(nil, "window")
            end
            local list, partial = Cal.ReadMonth(0, y, m)
            back()
            fn(list, partial or event == nil)
        end)
    end
    waiter = { want = set, done = done, token = token, at = GetTime() }
    C_Timer.After(Cal.MONTH_WAIT, done)
end

local WHY = {
    off = N_("Kalender nicht verfügbar."),
    busy = N_("Der Kalender wird gerade gelesen."),
    combat = N_("Im Kampf liest Amisia den Kalender nicht. Nach dem Kampf noch einmal."),
    window = N_("Kalenderfenster schließen, dann Übernehmen."),
    gone = N_("Ereignis nicht mehr im Kalender."),
    open = N_("Der Kalender hat das Ereignis nicht geöffnet. Gleich noch einmal."),
    timeout = N_("Kalender antwortet nicht, gleich nochmal."),
    other = N_("Ein anderes Ereignis wurde gleichzeitig geöffnet. Gleich noch einmal."),
}
function Cal.Why(why) return L[WHY[why] or WHY.off] end

Cal._reset = function() waiter, busy, busyAt, quietUntil, held = nil, false, 0, 0, false end
end)
