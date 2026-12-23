-- Pull and break timer (F-164, D-94): `/amisia pull [Sekunden]` (3-60) and `/amisia raidpause [Minuten]` (1-60; "stop"
-- cancels). Raid leader or assistant, party leader; alone it runs only here. Never starts in combat. The group sees the
-- client's countdown (C_PartyInfo.DoCountdown, looked up when used) plus one chat line (raid warning when allowed, ns.Say);
-- without it the chat counts 5..1. The chat lockdown of a boss fight stops it quietly. Status in the main window
-- (ns.PullTimerStatus, event PULLTIMER). Nothing saved; /reload ends it here.
-- A break also runs at every raider with Amisia (F-361, D-271, message BR, the bar in UI/BreakBar.lua): its starter says it at the
-- start and again every RESEND s (a /reload, a late joiner); the others count down by themselves and say nothing in the chat.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local PULL_MIN, PULL_MAX = 3, 60
local BREAK_MIN, BREAK_MAX = 1, 60
local BREAK_PICKS = { 1, 2, 3, 5, 10, 15, 20, 30 }   -- the menu's minutes
local RESEND = 30     -- seconds between two BR of a running break
local DRIFT = 2       -- a repeated BR moves the end only when it is off by more
local COUNT_FROM = 5
local PULL_TTL = 1.5
local BREAK_TTL = 30

local PT = {}
ns.PullTimer = PT

-- the running timer: { kind = "pull"/"break", ends (GetTime), total, group, client, said = {}, from = who runs a break heard by BR, sentAt }
local cur
local ticker

local function changed() ns.Fire("PULLTIMER") end

local function countdownFn()
    local api = _G.C_PartyInfo
    local fn = type(api) == "table" and api.DoCountdown
    return type(fn) == "function" and fn or nil
end

local function chatClosed()
    return ns.ChatLocked() or ns.AddOnRestricted(1) or ns.AddOnRestricted(5)
end

-- Who starts it: "group" (raid leader/assistant, party leader), "local" (alone), or nil and the reason.
function PT.Mode()
    if not IsInGroup() then return "local" end
    if UnitIsGroupLeader("player") then return "group" end
    if ns.HomeRaid() and UnitIsGroupAssistant("player") then return "group" end
    return nil, ns.HomeRaid() and L["Nur als Leiter oder Assistent"] or L["Nur als Gruppenleiter"]
end

-- A break to the group's other Amisia clients: op "n" new, "r" still running, "x" over.
local function tell(op, seconds, total)
    local chan = ns.HomeRaid() and "RAID" or ns.HomeGroup() and "PARTY" or nil
    if not chan then return end
    ns.CommSend("BR", { op, tostring(seconds), tostring(total) }, chan, nil, { ttl = 10, key = "BR", first = true })
end

local function stopTicker()
    if ticker then ticker:Cancel() end
    ticker = nil
end

local function finish()
    cur = nil
    stopTicker()
    changed()
end

local function say(text, ttl)
    if not cur or not cur.group then return true end
    if chatClosed() then
        finish()
        ns.msg(L["Timer angehalten: der Chat ist im Bosskampf gesperrt."])
        return false
    end
    local ok = ns.Say(text, "RAID_WARNING", nil, { ttl = ttl, key = "pulltimer" })
    if not ok then
        finish()
        ns.msg(L["Timer angehalten: die Zeile ging nicht in den Gruppenchat."])
        return false
    end
    return true
end

local function left()
    return cur and math.max(0, math.ceil(cur.ends - GetTime() - 0.001)) or 0
end

local function minutesText(m)
    if m == 1 then return L["1 Minute"] end
    return L["%d Minuten"]:format(m)
end

local function tick()
    if not cur then return stopTicker() end
    local s = left()
    -- somebody else's break: only the count, its lines come from him; a boss fight ends it
    if cur.from then
        if s <= 0 or chatClosed() then return finish() end
        return changed()
    end
    if cur.kind == "pull" then
        if s <= 0 then
            if cur.group and not cur.client then say(L["Pull!"], PULL_TTL) end
            if not cur.group then ns.msg(L["Pull!"]) end
            return finish()
        end
        if cur.group and not cur.client and s <= COUNT_FROM and not cur.said[s] then
            cur.said[s] = true
            if not say(tostring(s), PULL_TTL) then return end
        end
    else
        if cur.group and chatClosed() then
            finish()
            ns.msg(L["Timer angehalten: der Chat ist im Bosskampf gesperrt."])
            return
        end
        if s <= 0 then
            if cur.group then say(L["Pause vorbei"], BREAK_TTL) else ns.msg(L["Pause vorbei"]) end
            return finish()
        end
        if s <= 60 and cur.total > 60 and not cur.said.minute then
            cur.said.minute = true
            local line = L["Pause: noch %s"]:format(minutesText(1))
            if cur.group then
                if not say(line, BREAK_TTL) then return end
            else
                ns.msg(line)
            end
        end
        if cur.group and GetTime() - (cur.sentAt or 0) >= RESEND then
            cur.sentAt = GetTime()
            tell("r", s, cur.total)
        end
    end
    changed()
end

local function start(kind, seconds, mode)
    -- a pull ends the group's break everywhere
    if kind == "pull" and mode == "group" and cur and cur.kind == "break" and cur.group then tell("x", 0, 0) end
    stopTicker()
    cur = { kind = kind, ends = GetTime() + seconds, total = seconds, group = mode == "group", said = {} }
    ticker = C_Timer.NewTicker(0.25, ns.Perf.Wrap("Ticker PullTimer", tick))
end

-- Starts a pull timer of seconds (nil: the setting). Returns true, or nil and the reason (said by the caller).
function PT.Pull(seconds)
    seconds = tonumber(seconds) or ns.Get("pull.seconds")
    seconds = math.floor(seconds + 0.5)
    if seconds < PULL_MIN or seconds > PULL_MAX then
        return nil, L["Pull-Timer: %d bis %d Sekunden."]:format(PULL_MIN, PULL_MAX)
    end
    if InCombatLockdown() then return nil, L["Nicht im Kampf"] end
    local mode, why = PT.Mode()
    if not mode then return nil, why end
    if mode == "group" and chatClosed() then return nil, L["Der Chat ist im Bosskampf gesperrt."] end
    start("pull", seconds, mode)
    if mode == "group" then
        local fn = countdownFn()
        cur.client = fn ~= nil and pcall(fn, seconds) or false
        if not say(L["Pull in %d Sekunden"]:format(seconds), PULL_TTL + 1) then return nil end
    else
        ns.msg(L["Pull in %d Sekunden"]:format(seconds) .. " " .. L["(nur bei dir: du bist in keiner Gruppe)"])
    end
    changed()
    return true
end

function PT.Break(minutes)
    minutes = tonumber(minutes) or ns.Get("pull.minutes")
    minutes = math.floor(minutes + 0.5)
    if minutes < BREAK_MIN or minutes > BREAK_MAX then
        return nil, L["Pause: %d bis %d Minuten."]:format(BREAK_MIN, BREAK_MAX)
    end
    local mode, why = PT.Mode()
    if not mode then return nil, why end
    if mode == "group" and chatClosed() then return nil, L["Der Chat ist im Bosskampf gesperrt."] end
    if cur and cur.kind == "pull" then PT.Stop() end
    start("break", minutes * 60, mode)
    local line = L["Pause: %s (bis %s)"]:format(minutesText(minutes), date("%H:%M", time() + minutes * 60))
    if mode == "group" then
        if not say(line, BREAK_TTL) then return nil end
        cur.sentAt = GetTime()
        tell("n", minutes * 60, minutes * 60)
    else
        ns.msg(line .. " " .. L["(nur bei dir: du bist in keiner Gruppe)"])
    end
    changed()
    return true
end

-- Ends the running timer (of kind). Returns true, or false and the reason; the break of another only as leader or assistant.
function PT.Stop(kind)
    if not cur or (kind and cur.kind ~= kind) then return false end
    local was = cur
    if was.from then
        local mode, why = PT.Mode()
        if mode ~= "group" then return false, why end
    end
    if was.group and was.kind == "pull" and was.client then
        local fn = countdownFn()
        if fn then pcall(fn, 0) end
    end
    local line = was.kind == "pull" and L["Pull abgebrochen!"] or L["Pause abgebrochen"]
    if was.group then say(line, BREAK_TTL) else ns.msg(line) end
    if was.group and was.kind == "break" then tell("x", 0, 0) end
    finish()
    return true
end

-- Whether name may announce a break to this client: the raid's leader or an assistant, a party's leader.
local function mayAnnounce(name)
    if not ns.HomeGroup() then return false end
    for i = 1, GetNumGroupMembers() or 0 do
        local raw, rank = GetRaidRosterInfo(i)
        local n = ns.FullName(ns.Plain(raw))
        if n and ns.SameNameInGroup(n, name) then
            return (tonumber(ns.Plain(rank)) or 0) >= (ns.HomeRaid() and 1 or 2)
        end
    end
    return false
end

-- A new break replaces the running one, whoever ran it; a repeated one only starts or corrects the same sender's break. A pull timer
-- of the own client goes on: the next repeat brings the break back only if it still runs.
ns.CommOn("BR", function(sender, f, chan)
    if chan ~= "RAID" and chan ~= "PARTY" then return end
    if not mayAnnounce(sender) then return end
    local op, seconds, total = f[1], tonumber(f[2]), tonumber(f[3])
    if op == "x" then
        if cur and cur.kind == "break" and cur.group then finish() end
        return
    end
    if cur and cur.kind == "pull" then return end
    if op == "r" and cur then
        if not cur.from or not ns.SameName(cur.from, sender) then return end
        local ends = GetTime() + seconds
        if math.abs(ends - cur.ends) > DRIFT then cur.ends = ends end
        return
    end
    if seconds <= 0 or chatClosed() then return end
    start("break", seconds, "group")
    cur.total, cur.from = math.max(total, seconds), sender
    changed()
end)

-- The running break for the bar: seconds left, all its seconds, who runs it (nil: this client) and the timer itself (a new break is
-- another one); nil without one.
function PT.BreakNow()
    if not cur or cur.kind ~= "break" then return nil end
    return left(), cur.total, cur.from, cur
end

function PT.Running()
    if not cur then return nil end
    return cur.kind, left(), cur.group
end

function ns.PullTimerStatus()
    if not cur then return nil end
    local s = left()
    if cur.kind == "pull" then return L["Pull in %d s"]:format(s) end
    return L["Pause: noch %d:%02d"]:format(math.floor(s / 60), s % 60)
end

-- Another length by hand: minutes, whole.
local function dialogBox(d) return (d.GetEditBox and d:GetEditBox()) or d.editBox or d.EditBox end
local function breakFrom(d)
    local box = dialogBox(d)
    local n = box and tonumber((box:GetText() or ""):match("^%s*(%d+)%s*$"))
    local ok, why
    if n then ok, why = PT.Break(n) else why = L["Pause: %d bis %d Minuten."]:format(BREAK_MIN, BREAK_MAX) end
    if not ok and why then ns.msg(why) end
end
StaticPopupDialogs["AMISIA_BREAK"] = {
    text = L["Wie viele Minuten Pause? (1 bis 60)"],
    button1 = L["Pause ansagen"],
    button2 = L["Abbrechen"],
    hasEditBox = true,
    maxLetters = 2,
    OnShow = function(self)
        local box = dialogBox(self)
        if box then
            box:SetText("")
            box:SetFocus()
        end
    end,
    OnAccept = function(self) breakFrom(self) end,
    EditBoxOnEnterPressed = function(box)
        local d = box:GetParent()
        breakFrom(d)
        d:Hide()
    end,
    EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- The second menu of "Pause ansagen ...": the lengths (the setting's own among them), then any other.
function PT.BreakMenu()
    local picks, own = {}, ns.Get("pull.minutes")
    for _, m in ipairs(BREAK_PICKS) do
        if own and own < m then picks[#picks + 1] = own own = nil end
        if own == m then own = nil end
        picks[#picks + 1] = m
    end
    if own then picks[#picks + 1] = own end
    local out = {}
    for i, m in ipairs(picks) do
        out[i] = { minutesText(m), function()
            local ok, why = PT.Break(m)
            if not ok and why then ns.msg(why) end
        end }
    end
    out[#out + 1] = { L["Andere Dauer ..."], function() ns.W.LiftDialog(StaticPopup_Show("AMISIA_BREAK")) end }
    return out
end

-- owner: what the lengths' menu hangs on (the button of the menu these entries stand in).
function ns.PullTimerMenu(owner)
    local mode, why = PT.Mode()
    local function entry(kind, label, stopLabel, startFn, tip)
        if cur and cur.kind == kind then
            -- another's break: only a leader or assistant ends it
            if cur.from and mode ~= "group" then return { stopLabel, nil, tip = why } end
            return { stopLabel, function() PT.Stop(kind) end, tip = tip }
        end
        return { label, mode and function()
            local ok, err = startFn()
            if not ok and err then ns.msg(err) end
        end or nil, tip = mode and tip or why }
    end
    return {
        entry("pull", L["Pull-Timer (%d s)"]:format(ns.Get("pull.seconds")), L["Pull-Timer abbrechen"], function() return PT.Pull() end,
            L["Zählt bis zum Pull herunter: der Countdown des Spiels für alle (wenn es ihn hat) und eine Zeile im Raid. Als Leiter oder Assistent; allein nur bei dir. /amisia pull [Sekunden]"]),
        entry("break", L["Pause ansagen ..."], L["Pause abbrechen"], function()
            ns.W.Menu(owner or UIParent, PT.BreakMenu())
            return true
        end, L["Du wählst die Minuten. Alle im Raid mit Amisia sehen dann eine Leiste mit der Restzeit, dazu steht die Pause mit Uhrzeit im Chat; eine Minute vorher und am Ende noch einmal. /amisia raidpause [Minuten]"]),
    }
end

ns.OnEvent("PLAYER_REGEN_DISABLED", function()
    if cur and cur.kind == "pull" then finish() end
end)

-- out of the group: its break is none of ours any more
ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    if cur and cur.from and not IsInGroup() then finish() end
end)

local STOP_WORDS = { stop = true, aus = true, abbrechen = true, cancel = true, off = true } -- l10n-ok: typed words
local function slash(kind, rest)
    local word = (type(rest) == "string" and rest:match("^%s*(%S*)") or ""):lower()
    if STOP_WORDS[word] or word == "0" then
        local ok, why = PT.Stop(kind)
        if not ok then ns.msg(why or (kind == "pull" and L["Es läuft kein Pull-Timer."] or L["Es läuft keine Pause."])) end
        return
    end
    if word ~= "" and not tonumber(word) then
        ns.msg(kind == "pull" and L["Aufruf: /amisia pull [Sekunden | stop]"] or L["Aufruf: /amisia raidpause [Minuten | stop]"])
        return
    end
    local ok, why
    if kind == "pull" then ok, why = PT.Pull(tonumber(word)) else ok, why = PT.Break(tonumber(word)) end
    if not ok and why then ns.msg(why) end
end
PT.Slash = slash

ns.RegisterSlash("pull", { en = "pull", args = L["[Sekunden | stop]"], desc = L["Pull-Timer für die Gruppe (Leiter oder Assistent)"],
    run = function(rest) slash("pull", rest) end })
ns.RegisterSlash("raidpause", { en = "break", args = L["[Minuten | stop]"], desc = L["Pause für die Gruppe ansagen (Leiter oder Assistent)"],
    run = function(rest) slash("break", rest) end })

ns.RegisterSettings{ key = "pull", label = L["Pull- und Pausen-Timer"], order = 14, group = "raid", items = {
    { key = "pull.seconds", type = "slider", label = L["Pull-Timer: Sekunden"], default = 10, min = PULL_MIN, max = PULL_MAX,
      tip = L["So lange zählt der Pull-Timer, wenn du keine Zahl angibst (Menü der Statuszeile, /amisia pull)."] },
    { key = "pull.minutes", type = "slider", label = L["Pause: Minuten"], default = 5, min = BREAK_MIN, max = BREAK_MAX,
      tip = L["So lange dauert die Pause, wenn du bei /amisia raidpause keine Zahl angibst. Im Menü der Statuszeile wählst du die Minuten jedes Mal."] },
    { key = "pull.breakBar", type = "toggle", label = L["Pausenleiste zeigen"], default = true,
      tip = L["Sagt die Raidleitung eine Pause an, zeigt eine kleine Leiste auf dem Bildschirm, wie lange sie noch dauert. Ziehen verschiebt sie, Rechtsklick blendet sie für diese Pause aus."],
      onChange = function() changed() end },
}}

PT._reset = function()
    cur = nil
    stopTicker()
end
end)
