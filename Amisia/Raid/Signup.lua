-- Raid sign-up (D-42, spec docs/specs/2026-10-10-raid-aufstellung.md part H): a raider signs up for a coming calendar date
-- ("Anmelden", "Vorläufig", "Abmelden", role, note); saved per character (AmisiaDB.signup), sent to the guild as AN, taken into
-- the lineup by officers (Raid/Lineup.lua). Queried by AQ (docs/ARCHITECTURE.md). Trust: the sender is the server's, AN only
-- from guild members, 4 nights per sender, 80 names per night (D-43). Part H3: the same click also signs up in the game
-- calendar when signup.calendar is on (Raid/CalendarWrite.lua).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local MAX_NIGHTS = 4
local MAX_CHARS = 12
local SEEN_MAX = 80
local NOTE_MAX = 40
local LOGIN_AFTER, LOGIN_SPREAD = 40, 30
local RESEND_EVERY = 1800
local ANSWER_EVERY = 600
local ANSWER_MAX = 4
local ANSWER_SPREAD = 20
local CLICK_TTL = 900

local IS_ROLE = { T = true, H = true, M = true, R = true }
local OWN = { A = true, V = true, X = true }
local ROLE_WORD = { t = "T", h = "H", n = "M", f = "R", m = "M", r = "R" } -- l10n-ok: the typed role letters

local DB
local terms
local loading = false
local resent, asked = false, false
local answered = {}

local function me() return ns.UnitFullName("player") end
local function tonight() return ns.NightOf(time()) end

local function posNum(v)
    v = tonumber(v)
    if v and v > 0 and v < 4294967296 then return math.floor(v) end
    return nil
end

function ns.SignupCleanNote(text)
    if type(text) ~= "string" then return nil end
    text = ns.StripCodes(text, " "):gsub("%c", " "):gsub("%s+", " ")
    return ns.CleanNote(text, NOTE_MAX)
end
local cleanNote = ns.SignupCleanNote

local function eventId(v)
    v = type(v) == "number" and ("%.0f"):format(v) or v
    return type(v) == "string" and #v <= 20 and v:match("^%d+$") and v or nil
end

-- k: how the calendar entry of the click went (part H3): "ok", "err", "off" (signup.calendar off)
local CAL_RESULT = { ok = true, err = true, off = true }
local function cleanRec(r)
    if type(r) ~= "table" or not OWN[r.s] or not posNum(r.t) then return nil end
    return { s = r.s, r = IS_ROLE[r.r] and r.r or nil, c = ns.LINEUP_CLASSES[r.c] and r.c or nil, t = posNum(r.t),
             w = cleanNote(r.w), e = eventId(r.e), k = CAL_RESULT[r.k] and r.k or nil }
end

-- AmisiaDB.signup = { v = 1, chars = { [name] = { [night] = { s, r, c, t, w, e, k } } }, sent, seen = { [night] = { [name] =
-- { s, r, c, t, w, e, g } } } }
local function validName(name)
    local cn = type(name) == "string" and ns.FullName(name)
    if cn and #cn <= 48 and not cn:find("[%d%c|]") then return cn end
    return nil
end

-- The received sign-ups (part I): nights tonight up to 14 days ahead, every field checked, the 80 newest clicks per night.
local function cleanSeen(seen)
    local out = {}
    for night, map in pairs(type(seen) == "table" and seen or {}) do
        if type(night) == "string" and ns.LineupSignupNight(night) and type(map) == "table" then
            local list = {}
            for name, r in pairs(map) do
                local cn, rec = validName(name), cleanRec(r)
                if cn and rec then
                    rec.k = nil
                    rec.g = posNum(type(r) == "table" and r.g)
                    list[#list + 1] = { name = cn, rec = rec }
                end
            end
            table.sort(list, function(a, b) return a.rec.t > b.rec.t end)
            if #list > 0 then
                local keep = {}
                for i = 1, math.min(#list, SEEN_MAX) do keep[list[i].name] = list[i].rec end
                out[night] = keep
            end
        end
    end
    return out
end

-- Nights before tonight go, 4 nights per character (the soonest), 12 characters (the newest clicks).
function ns.SignupLoaded(root)
    local s = type(root.signup) == "table" and root.signup or {}
    local first = tonight()
    local chars = {}
    for name, nights in pairs(type(s.chars) == "table" and s.chars or {}) do
        local cn = validName(name)
        if cn and type(nights) == "table" then
            local list = {}
            for night, r in pairs(nights) do
                local rec = type(night) == "string" and night:match("^%d%d%d%d%-%d%d%-%d%d$") and night >= first and cleanRec(r)
                if rec then list[#list + 1] = { night = night, rec = rec } end
            end
            table.sort(list, function(a, b) return a.night < b.night end)
            if #list > 0 then
                local map, newest = {}, 0
                for i = 1, math.min(#list, MAX_NIGHTS) do
                    map[list[i].night] = list[i].rec
                    newest = math.max(newest, list[i].rec.t)
                end
                chars[#chars + 1] = { name = cn, map = map, newest = newest }
            end
        end
    end
    table.sort(chars, function(a, b) return a.newest > b.newest end)
    local out = {}
    for i = 1, math.min(#chars, MAX_CHARS) do out[chars[i].name] = chars[i].map end
    root.signup = { v = 1, chars = out, sent = posNum(s.sent), seen = cleanSeen(s.seen) }
    DB = root
end

ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.SignupLoaded(AmisiaDB) end
end)

function ns.SignupState() return DB and DB.signup or nil end

function ns.SignupOf(name)
    local st = ns.SignupState()
    local map = st and st.chars[name or me() or ""]
    local out, first = {}, tonight()
    for night, rec in pairs(map or {}) do
        if night >= first then out[night] = rec end
    end
    return out
end

local function upcoming(name)
    local list = {}
    for night, rec in pairs(ns.SignupOf(name)) do list[#list + 1] = { night = night, rec = rec } end
    table.sort(list, function(a, b) return a.night < b.night end)
    return list
end

function ns.SignupAlts(night)
    local st = ns.SignupState()
    local out, mine = {}, (me() or ""):lower()
    for name, map in pairs(st and st.chars or {}) do
        if name:lower() ~= mine and map[night] then out[#out + 1] = { name = name, rec = map[night] } end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

function ns.SignupDefaultRole()
    local best, bt
    for _, it in ipairs(upcoming()) do
        if it.rec.r and (not bt or it.rec.t > bt) then best, bt = it.rec.r, it.rec.t end
    end
    if best then return best end
    local _, class = UnitClass("player")
    return ns.LINEUP_GUESS[ns.Plain(class) or ""] or "R"
end

-- The dates: the guild events of the next 14 days from the calendar
-- The dates read last (nil: not yet), and whether a read runs.
function ns.SignupTerms() return terms, loading end

function ns.SignupLoadTerms(fn)
    if not IsInGuild() then
        if fn then fn(nil, "guild") end
        return
    end
    if not ns.Cal.Available() then
        terms = nil
        if fn then fn(nil, "off") end
        return
    end
    loading = true
    ns.Cal.Load(function(list)
        loading = false
        terms = list or {}
        ns.Fire("SIGNUP")
        if fn then fn(terms) end
    end)
end

ns.Listen("CALENDAR_CHANGED", function(event)
    if terms and (event == "CALENDAR_UPDATE_GUILD_EVENTS" or event == "CALENDAR_UPDATE_EVENT_LIST") and ns.Cal.Available() then
        terms = ns.Cal.Events()
        ns.Fire("SIGNUP")
    end
end)

local function termOf(night, id)
    for _, t in ipairs(terms or {}) do
        if t.night == night and (not id or t.id == id) then return t end
    end
    return nil
end

-- A date by itself (a night can have two): its event id, else start and title.
function ns.SignupTermKey(t) return t.id or (tostring(t.at) .. "\t" .. tostring(t.title)) end

-- The date of night with that key; without a key, or once it is gone, the night's first raid, else its first date.
function ns.SignupTermAt(night, key)
    local any, raid
    for _, t in ipairs(terms or {}) do
        if t.night == night then
            if key and ns.SignupTermKey(t) == key then return t end
            any = any or t
            if t.raid then raid = raid or t end
        end
    end
    return raid or any
end

function ns.SignupTermText(t)
    return ("%s %s"):format(ns.Cal.When(t.at), t.title or "?")
end

local ROLE_NAME = { T = L["Tank"], H = L["Heiler"], M = L["Nahkampf"], R = L["Fernkampf"] }
local ROLE_SHORT = { T = L["T##Rolle"], H = L["H##Rolle"], M = L["N##Rolle"], R = L["F##Rolle"] }
ns.SIGNUP_ROLE_SHORT = ROLE_SHORT

function ns.SignupStateText(rec)
    if not rec then return L["noch offen"] end
    if rec.s == "X" then return L["abgemeldet"] end
    local word = rec.s == "V" and L["vorläufig"] or L["angemeldet"]
    return rec.r and ("%s (%s)"):format(word, ROLE_SHORT[rec.r]) or word
end

local function stateLong(rec)
    if rec.s == "X" then return L["abgemeldet"] end
    local role = ROLE_NAME[rec.r] or L["ohne Rolle"]
    return (rec.s == "V" and L["vorläufig als %s"] or L["angemeldet als %s"]):format(role)
end

-- Sending and the officer's side
-- The officer drops a second AN of a sender for the same night within 10 s (Core/Comm.lua, keyed gap): a message for a night
-- waits AN_GAP s after the last one for it, so a quick second click is not lost.
local AN_GAP = 11
local lastSent = {}

local function sendAN(night, rec, chan, target, opts)
    if not (ns.CommReady and ns.CommReady()) then return false end
    local fields = { night, rec.s, rec.r or "-", rec.c or "-", tostring(rec.t), rec.e or "-", rec.w or "-" }
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.when = function() return not lastSent[night] or GetTime() - lastSent[night] >= AN_GAP end
    o.sent = function() lastSent[night] = GetTime() end
    return ns.CommSend("AN", fields, chan, target, o) and true or false
end

local function officerOnline()
    local list = ns.GuildRoster and ns.GuildRoster()
    if not list then return nil end
    local mine = me()
    for _, m in ipairs(list) do
        if m.online and not ns.SameName(m.name, mine) and ns.IsOfficerRank(m.rank) then return true end
    end
    return false
end

local function takes()
    return ns.LineupAllowed and ns.LineupAllowed() and ns.Get("lineup.signups") ~= false
end

-- Every client keeps the sign-ups it receives (part I): name is the sender (a guild member), the sender's clock orders its
-- clicks, 4 nights per sender, 80 names per night. Returns whether it changed.
local function keepSeen(night, name, rec)
    if not DB or not ns.LineupSignupNight(night) then return false end
    rec = cleanRec(rec)
    if not rec then return false end
    local st = DB.signup
    st.seen = st.seen or {}
    local map = st.seen[night]
    local old = map and map[name]
    if old and old.t >= rec.t then return false end
    if not old then
        local nights, first = 0, tonight()
        for nt, m in pairs(st.seen) do if nt >= first and m[name] then nights = nights + 1 end end
        if nights >= MAX_NIGHTS then return false end
        local n = 0
        for _ in pairs(map or {}) do n = n + 1 end
        if n >= SEEN_MAX then return false end
    end
    rec.k, rec.g = nil, math.floor(time())
    map = map or {}
    map[name] = rec
    st.seen[night] = map
    ns.Fire("SIGNUP_SEEN", night)
    return true
end

function ns.SignupSeen(night)
    local st = ns.SignupState()
    -- heard by a character of another guild of this account (F-355): not shown here
    local out = {}
    for name, rec in pairs(st and st.seen and st.seen[night] or {}) do
        if ns.IsVerifiedMember(name) ~= false then out[name] = rec end
    end
    return out
end

function ns.SignupTakeOwn()
    if not takes() or not ns.LineupSignup then return 0 end
    local st = ns.SignupState()
    local n = 0
    for name in pairs(st and st.chars or {}) do
        for night, rec in pairs(ns.SignupOf(name)) do
            if ns.LineupSignup(night, name, rec, true) then n = n + 1 end
        end
    end
    return n
end

ns.CommOn("AN", function(sender, f)
    if not DB or not IsInGuild() then return end
    local name = ns.TrustName(sender)
    local night = f[1]
    if not name or not ns.LineupSignupNight(night) then return end
    local rec = { s = f[2], r = IS_ROLE[f[3]] and f[3] or nil, c = f[4] ~= "-" and f[4] or nil, t = tonumber(f[5]),
                  w = f[7] and f[7] ~= "-" and cleanNote(f[7]) or nil, e = f[6] ~= "-" and f[6] or nil }
    ns.TrustWait(name, "member", function(ok)
        if not ok then return end
        keepSeen(night, name, rec)
        if not takes() then return end
        local nights = ns.LineupSignupNights(name)
        if #nights >= MAX_NIGHTS then
            local has = false
            for _, x in ipairs(nights) do if x == night then has = true end end
            if not has then return end
        end
        ns.LineupSignup(night, name, rec, true)
    end)
end)

local function spread(n) return ns.Spread(n, me()) end

ns.CommOn("AQ", function(sender, f)
    if not DB or f[1] ~= "O" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "officer", function(ok)
        if not ok then return end
        local key = name:lower()
        if answered[key] and GetTime() - answered[key] < ANSWER_EVERY then return end
        local list = upcoming()
        if #list == 0 then return end
        answered[key] = GetTime()
        C_Timer.After(spread(ANSWER_SPREAD), function()
            for i = 1, math.min(#list, ANSWER_MAX) do
                sendAN(list[i].night, list[i].rec, "WHISPER", sender, { low = true })
            end
        end)
    end)
end)

function ns.SignupResend()
    if resent or not DB or not IsInGuild() or not (ns.CommReady and ns.CommReady()) then return 0 end
    resent = true
    local st = DB.signup
    if st.sent and time() - st.sent < RESEND_EVERY then return 0 end
    local list, n = upcoming(), 0
    for i = 1, math.min(#list, MAX_NIGHTS) do
        if sendAN(list[i].night, list[i].rec, "GUILD", nil, { low = true, key = "AN:" .. list[i].night, jitter = 5 }) then n = n + 1 end
    end
    if n > 0 then st.sent = math.floor(time()) end
    return n
end

function ns.SignupAsk()
    if asked or not DB or not IsInGuild() or not takes() or not (ns.CommReady and ns.CommReady()) then return false end
    asked = true
    return ns.CommSend("AQ", { "O", "0" }, "GUILD", nil, { key = "AQ", ttl = 120, low = true }) and true or false
end

local function loginWork()
    if InCombatLockdown() then
        local f = CreateFrame("Frame")
        f:RegisterEvent("PLAYER_REGEN_ENABLED")
        f:SetScript("OnEvent", function(self)
            self:UnregisterAllEvents()
            loginWork()
        end)
        return
    end
    ns.SignupLoadTerms()
    ns.SignupResend()
    ns.SignupAsk()
    ns.SignupTakeOwn()
end

local loginSeen = false
ns.OnEvent("PLAYER_LOGIN", function()
    if loginSeen then return end
    loginSeen = true
    C_Timer.After(LOGIN_AFTER + spread(LOGIN_SPREAD), loginWork)
end)

local calPending = {}
local calWhy = {}

function ns.SignupCalendarState(night) return calPending[night] == true, calWhy[night] end

local CAL_DONE = { A = L["Spielkalender: angemeldet."], V = L["Spielkalender: vorläufig."], X = L["Spielkalender: entfernt."] }

-- Part H3: the calendar entry of a click (never of a message). Writes rec.k ("ok", "err", "off") and says it in the chat once.
function ns.SignupCalendarWrite(term, rec)
    local night = term.night
    if ns.Get("signup.calendar") == false then
        rec.k = "off"
        return false
    end
    rec.k = nil
    calPending[night], calWhy[night] = true, nil
    ns.CalWrite.Write(term, rec.s, function(ok, why, detail)
        calPending[night] = nil
        rec.k = ok and "ok" or "err"
        if ok then
            if why == "creator" then
                ns.msg(L["Spielkalender: du hast das Ereignis angelegt, dort bleibt dein Stand."])
            elseif why == "officer" then
                local word = ns.Cal.STATUS[detail] and L[ns.Cal.STATUS[detail][3]] or tostring(detail)
                ns.msg(L["Spielkalender: ein Offizier hat deinen Stand gesetzt (%s), dort bleibt er."]:format(word))
            elseif why == "past" then
                ns.msg(L["Spielkalender: der Termin liegt an einem vergangenen Tag, dort ändert sich nichts mehr."])
            elseif why ~= "same" then
                ns.msg(CAL_DONE[rec.s])
            end
        else
            calWhy[night] = ns.CalWrite.Why(why)
            ns.msg(L["Spielkalender: nicht eingetragen (%s) Bitte auch im Kalender eintragen."]:format(calWhy[night]))
        end
        ns.Fire("SIGNUP")
    end)
    return true
end

-- Signs the own character up for term (ns.SignupTerms() entry) with status "A", "V" or "X", role (T/H/M/R) and note. Saves,
-- sends AN to the guild, takes it into the own lineup (officer). opts.click: the player's own click or command: the calendar
-- entry too (H3). Returns true and the chat line, or nil and the reason.
function ns.SignupSet(term, status, role, note, opts)
    if not DB then return nil, L["Amisia ist noch nicht geladen."] end
    if not IsInGuild() then return nil, L["Nur in einer Gilde."] end
    if type(term) ~= "table" or not term.night or not ns.LineupSignupNight(term.night) then
        return nil, L["Keine Raidtermine in den nächsten 14 Tagen."]
    end
    if not OWN[status] then return nil end
    local name = me()
    if not name then return nil end
    local _, class = UnitClass("player")
    local rec = { s = status, r = IS_ROLE[role] and role or nil, c = ns.LINEUP_CLASSES[ns.Plain(class) or ""] and ns.Plain(class) or nil,
                  t = math.floor(time()), w = cleanNote(note), e = eventId(term.id) }
    local st = DB.signup
    st.chars[name] = st.chars[name] or {}
    local map = st.chars[name]
    if map[term.night] and map[term.night].t >= rec.t then rec.t = map[term.night].t + 1 end
    map[term.night] = rec
    local nights = {}
    for night in pairs(map) do
        if night < tonight() then map[night] = nil else nights[#nights + 1] = night end
    end
    table.sort(nights)
    for i = MAX_NIGHTS + 1, #nights do map[nights[i]] = nil end
    if not map[term.night] then return nil, L["Höchstens %d Anmeldungen gleichzeitig."]:format(MAX_NIGHTS) end
    local line = L["Raid-Anmeldung: %s · %s."]:format(ns.SignupTermText(term), stateLong(rec))
    local sent = sendAN(term.night, rec, "GUILD", nil, { key = "AN:" .. term.night, ttl = CLICK_TTL })
    if takes() then ns.LineupSignup(term.night, name, rec, true) end
    if not sent then
        line = line .. " " .. L["Gespeichert, nicht gesendet (Addon-Nachrichten sind aus)."]
    elseif officerOnline() == false and not takes() then
        line = line .. " " .. L["Kein Offizier online: Amisia schickt es, sobald einer kommt."]
    else
        line = line .. " " .. L["Gesendet."]
    end
    if opts and opts.click then
        ns.msg(line)
        line = nil
        ns.SignupCalendarWrite(term, rec)
    end
    ns.Fire("SIGNUP")
    return true, line
end

function ns.SignupNextTerm()
    return ns.Cal.Next(terms or {})
end

ns.RegisterSettings{ key = "signup", label = L["Raid-Anmeldung"], order = 60, group = "guild", pages = { "calendar", "overview" }, items = {
    { key = "signup.calendar", type = "toggle", label = L["Auch im Spielkalender eintragen"], default = true,
      tip = L["Anmelden, Vorläufig und Abmelden in Amisia tragen dich auch im Spielkalender ein (nur bei Gildenereignissen mit Anmeldung, nie im Kampf). Geht es nicht, sagt Amisia es und bittet dich, es im Kalender selbst zu tun."] },
    { key = "signup.card", type = "toggle", label = L["Karte auf der Übersicht"], default = true,
      tip = L["Die Karte \"Raid-Anmeldung\" zeigt die nächsten drei Termine aus dem Spielkalender mit deiner Anmeldung."],
      onChange = function() if ns.Refresh then ns.Refresh() end end },
}}

local function usage()
    ns.msg(L["Aufruf: /amisia anmelden [T/H/N/F [Notiz]]"])
end

local function signupFor(status, role, note)
    if not IsInGuild() then
        ns.msg(L["Nur in einer Gilde."])
        return
    end
    ns.SignupLoadTerms(function(list, why)
        if not list then
            ns.msg(why == "off" and ns.Cal.Why("off") or L["Nur in einer Gilde."])
            return
        end
        local term = ns.SignupNextTerm()
        if not term then
            ns.msg(L["Keine Raidtermine in den nächsten 14 Tagen."])
            return
        end
        local old = ns.SignupOf()[term.night]
        local _, line = ns.SignupSet(term, status, role or (old and old.r) or ns.SignupDefaultRole(), note, { click = true })
        if line then ns.msg(line) end
    end)
end

ns.RegisterSlash("anmelden", { en = "signup", args = L["[T/H/N/F [Notiz]]"],
    desc = L["Raid-Anmeldung für den nächsten Termin aus dem Spielkalender"], run = function(rest)
        local word, more = (rest or ""):match("^(%S*)%s*(.-)$")
        word = (word or ""):lower()
        if not IsInGuild() then
            ns.msg(L["Nur in einer Gilde."])
            return
        end
        if word == "" then
            if ns.ShowSignup then ns.ShowSignup() end
            return
        end
        if not ROLE_WORD[word] then return usage() end
        signupFor("A", ROLE_WORD[word], more)
    end })
ns.RegisterSlash("abmelden", { en = "signoff", desc = L["Vom nächsten Termin aus dem Spielkalender abmelden"],
    run = function() signupFor("X") end })

ns._signup = { termOf = termOf, reset = function() resent, asked, answered, terms, loading, lastSent = false, false, {}, nil, false, {} end,
               MAX_NIGHTS = MAX_NIGHTS, SEEN_MAX = SEEN_MAX, keepSeen = keepSeen }
end)
