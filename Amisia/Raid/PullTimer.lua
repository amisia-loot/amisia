-- Pull and break timer (F-164, D-94): `/amisia pull [Sekunden]` (3-60) and `/amisia raidpause [Minuten]` (1-30; "stop"
-- cancels). Raid leader or assistant, party leader; alone it runs only here. Never starts in combat. The group sees the
-- client's countdown (C_PartyInfo.DoCountdown, looked up when used) plus one chat line (raid warning when allowed, ns.Say);
-- without it the chat counts 5..1. The chat lockdown of a boss fight stops it quietly. Status in the main window
-- (ns.PullTimerStatus, event PULLTIMER). Nothing saved; /reload ends it here.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local PULL_MIN, PULL_MAX = 3, 60
local BREAK_MIN, BREAK_MAX = 1, 30
local COUNT_FROM = 5
local PULL_TTL = 1.5
local BREAK_TTL = 30

local PT = {}
ns.PullTimer = PT

local cur          -- the running timer: { kind = "pull"/"break", ends (GetTime), total, group, client, said = {} }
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
    end
    changed()
end

local function start(kind, seconds, mode)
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
    else
        ns.msg(line .. " " .. L["(nur bei dir: du bist in keiner Gruppe)"])
    end
    changed()
    return true
end

function PT.Stop(kind)
    if not cur or (kind and cur.kind ~= kind) then return false end
    local was = cur
    if was.group and was.kind == "pull" and was.client then
        local fn = countdownFn()
        if fn then pcall(fn, 0) end
    end
    local line = was.kind == "pull" and L["Pull abgebrochen!"] or L["Pause abgebrochen"]
    if was.group then say(line, BREAK_TTL) else ns.msg(line) end
    finish()
    return true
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

function ns.PullTimerMenu()
    local mode, why = PT.Mode()
    local function entry(kind, label, stopLabel, startFn, tip)
        if cur and cur.kind == kind then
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
        entry("break", L["Pause (%d min)"]:format(ns.Get("pull.minutes")), L["Pause abbrechen"], function() return PT.Break() end,
            L["Sagt die Pause im Raid an, mit Uhrzeit des Endes; eine Minute vorher und am Ende noch einmal. /amisia raidpause [Minuten]"]),
    }
end

ns.OnEvent("PLAYER_REGEN_DISABLED", function()
    if cur and cur.kind == "pull" then finish() end
end)

local STOP_WORDS = { stop = true, aus = true, abbrechen = true, cancel = true, off = true } -- l10n-ok: typed words
local function slash(kind, rest)
    local word = (type(rest) == "string" and rest:match("^%s*(%S*)") or ""):lower()
    if STOP_WORDS[word] or word == "0" then
        if not PT.Stop(kind) then ns.msg(kind == "pull" and L["Es läuft kein Pull-Timer."] or L["Es läuft keine Pause."]) end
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
      tip = L["So lange dauert die Pause, wenn du keine Zahl angibst (Menü der Statuszeile, /amisia raidpause)."] },
}}

PT._reset = function()
    cur = nil
    stopTicker()
end
end)
