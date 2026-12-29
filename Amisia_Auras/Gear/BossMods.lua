-- The timers of BigWigs and DBM for the boss timers here (F-397, D-305). Both tell other addons what they show; this passes on what they say and
-- takes nothing else of theirs (D-299). Listened to only while a boss timer wants it.
--   M.Need(on)
--   M.On = fn(what, src, id, spell, text, left)   what = "timer" (left = seconds to go), "cast" (it is being used now), "stop"
--                                                 src = "BigWigs"/"DBM", id = the timer's name there, spell = its number or nil
local ADDON, ns = ...
ns.Load(function()
local M = {}
ns.BossMods = M

local on = false
local dbm = {}   -- [DBM's timer id] = { spell, text }

local function plain(v, kind)
    v = ns.Plain(v)
    if kind == "number" then
        v = tonumber(v)
        return v and v == v and v or nil
    end
    return type(v) == "string" and v ~= "" and v or nil
end

local function say(what, src, id, spell, text, left)
    if M.On and id and (what == "stop" or left and left > 0 and left < 3600) then M.On(what, src, id, spell, text, left) end
end

local HANDLERS = {
    BigWigs_Timer = function(_, _, key, left, _, text)
        text = plain(text)
        say("timer", "BigWigs", text, plain(key, "number"), text, plain(left, "number"))
    end,
    BigWigs_CastTimer = function(_, _, key, left, _, text)
        text = plain(text)
        say("cast", "BigWigs", text, plain(key, "number"), text, plain(left, "number"))
    end,
    BigWigs_StopBar = function(_, _, text) say("stop", "BigWigs", plain(text)) end,
}
local DBM_HANDLERS = {
    DBM_TimerBegin = function(_, id, text, left, _, kind, spell)
        id, text, spell, kind = plain(id), plain(text), plain(spell, "number"), plain(kind)
        if not id or kind ~= "cd" and kind ~= "cast" then return end
        dbm[id] = kind == "cd" and { spell, text } or nil
        say(kind == "cd" and "timer" or "cast", "DBM", id, spell, text, plain(left, "number"))
    end,
    DBM_TimerUpdate = function(_, id, gone, len)
        id = plain(id)
        local d = id and dbm[id]
        gone, len = plain(gone, "number"), plain(len, "number")
        if d and gone and len then say("timer", "DBM", id, d[1], d[2], len - gone) end
    end,
    DBM_TimerStop = function(_, id)
        id = plain(id)
        if id and dbm[id] then
            dbm[id] = nil
            say("stop", "DBM", id)
        end
    end,
}

function M.Loaded() return type(_G.BigWigsLoader) == "table" or type(_G.DBM) == "table" end

local bw, db = false, false
function M.Need(want)
    on = want and true or false
    local B, D = _G.BigWigsLoader, _G.DBM
    if type(B) == "table" and type(B.RegisterMessage) == "function" and type(B.UnregisterMessage) == "function" and bw ~= on then
        bw = on
        for event, fn in pairs(HANDLERS) do
            if on then pcall(B.RegisterMessage, M, event, fn) else pcall(B.UnregisterMessage, M, event) end
        end
    end
    if type(D) == "table" and type(D.RegisterCallback) == "function" and type(D.UnregisterCallback) == "function" and db ~= on then
        db = on
        for event, fn in pairs(DBM_HANDLERS) do
            if on then pcall(D.RegisterCallback, D, event, fn) else pcall(D.UnregisterCallback, D, event, fn) end
        end
        dbm = {}
    end
end
function M.Listening() return bw or db end
end)
