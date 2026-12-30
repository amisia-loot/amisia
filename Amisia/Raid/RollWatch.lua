-- Rounds started with Gargul (spec docs/specs/2026-10-11-softres-gargul.md B1; D-05 exception, D-44). Amisia reads only Gargul's
-- raid chat lines ("You have 20 seconds to roll on [Item]", "Stop your rolls!", English and German), never its addon messages,
-- and sends nothing: raider clients open their roll window marked "(Gargul)" (rollwin.foreign); the loot lead's Amisia watches
-- silently (rolls.foreignWatch). A line counts only from the master looter (else the raid leader) in the own group with
-- officer rank (as D-38); a secret line (chat lockdown) cannot be read.
local ADDON, ns = ...
ns.Load(function()

local GAP = 1
local START_TTL = 5
local MAX_LINE = 400
local NOTE_MAX = 60

local START = {
    "You have (%d+) seconds to roll on ",
    "Du hast (%d+) Sekunden,? um auf ",     -- l10n-ok: Gargul's German line, read on every client
}
local STOP = { "stop your rolls", "stopp deine würfe" }   -- l10n-ok: Gargul's German line

local lastStart = {}

local inPvP = ns.InPvPInstance

-- Text of another addon made safe to show: no colours, bars or control characters, at most max characters (default NOTE_MAX); nil when nothing is left.
function ns.ForeignText(s, max)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", ""):gsub("%c", " "):match("^%s*(.-)%s*$")
    local out, n = {}, 0
    for ch in s:gmatch("[%z\1-\127\192-\253][\128-\191]*") do
        n = n + 1
        if n > (max or NOTE_MAX) then break end
        out[n] = ch
    end
    s = table.concat(out):match("^%s*(.-)%s*$")
    return s ~= "" and s or nil
end

function ns.ParseForeignRollStart(text)
    if type(text) ~= "string" or #text > MAX_LINE then return nil end
    local secs, rest
    for _, p in ipairs(START) do
        local _, e, n = text:find(p)
        if e then
            secs, rest = tonumber(n), text:sub(e + 1)
            break
        end
    end
    if not secs then return nil end
    local link = rest:match("^(|c%x+|Hitem:[^|]+|h.-|h|r)") or rest:match("^(|cn[%w_]+:|Hitem:[^|]+|h.-|h|r)")
        or rest:match("^(|Hitem:[^|]+|h.-|h)")
    local item = link and ns.ItemID(link)
    if not item then return nil end
    local after = rest:sub(#link + 1):gsub("^%s*zu würfeln", "")   -- l10n-ok: the end of Gargul's German line
    local note = after:match("^%s*%-%s*(.-)%s*$")
    return { link = link, item = item, secs = math.max(5, math.min(120, secs)), note = ns.ForeignText(note) }
end

function ns.IsForeignRollStop(text)
    if type(text) ~= "string" or #text > MAX_LINE then return false end
    local low = text:lower()
    for _, p in ipairs(STOP) do
        if low:find(p, 1, true) then return true end
    end
    return false
end

-- A round of the other addon started by name (chat line here, or its addon message, ForeignRoll.lua); s = { link, item,
-- secs, note, ranges }. Also ns.ForeignRollStarted.
local function started(s, name, sender, arrived)
    if ns.Get("rolls.foreignWatch") and ns.IsOfficerView() and ns.IsLootLead and ns.IsLootLead() and ns.WatchForeignRoll then
        ns.WatchForeignRoll(s.link, s.secs, name, s.ranges)
    end
    local me = ns.UnitFullName("player")
    if me and ns.SameName(name, me) then return end
    if ns.RollWindowForeign then ns.RollWindowForeign(s, name, sender, arrived) end
end

local function stopped(name)
    if ns.StopForeignRoll then ns.StopForeignRoll(name) end
    if ns.RollWindowForeignEnd then ns.RollWindowForeignEnd(name) end
end
ns.ForeignRollStarted, ns.ForeignRollStopped = started, stopped

-- A raid/party chat line or raid warning: a start or end of a Gargul round from the trusted loot lead. sender is the
-- server's sender, never part of the text.
local function onChat(text, sender)
    text, sender = ns.Plain(text), ns.Plain(sender)
    if type(text) ~= "string" or type(sender) ~= "string" or sender == "" then return end
    local start = ns.ParseForeignRollStart(text)
    local stop = not start and ns.IsForeignRollStop(text)
    if not start and not stop then return end
    if not IsInGroup() or inPvP() then return end
    if not (ns.Get("rolls.foreignWatch") or (ns.Get("rollwin.enabled") and ns.Get("rollwin.foreign"))) then return end
    local name = ns.TrustName(sender)
    if not name then return end
    -- the group roles first (no roster needed): a raider's lines never take a place in the queue of senders waiting for the
    -- guild roster (ns.TrustWait)
    if not ns.InMyGroup(name) or not (ns.IsLootBossName and ns.IsLootBossName(name)) then return end
    local arrived = GetTime()
    if start then
        local key = name:lower()
        if lastStart[key] and arrived - lastStart[key] < GAP then return end
        lastStart[key] = arrived
    end
    ns.TrustWait(name, "officer", function(ok)
        if not ok or not ns.InMyGroup(name) or not (ns.IsLootBossName and ns.IsLootBossName(name)) then return end
        if start then
            if GetTime() - arrived > START_TTL then return end
            started(start, name, sender, arrived)
        else
            stopped(name)
        end
    end)
end

for _, event in ipairs({ "CHAT_MSG_RAID_WARNING", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_PARTY",
                         "CHAT_MSG_PARTY_LEADER" }) do
    ns.OnEvent(event, function(text, sender)
        local ok, err = pcall(onChat, text, sender)
        if not ok then ns.ReportError(err) end
    end)
end
end)
