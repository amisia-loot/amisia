-- What a boss, the target or the focus is casting (F-397, D-305). Of another's cast the game hides number, name and times; open are only that
-- it runs, since when, whether it is channelled, whether it has a target, and the running number of its cast bar. So nothing here knows a spell:
-- its name and icon are kept unread for the display, and Gear/AuraBoss.lua tells casts apart by those open facts.
--   C.Need(boss, units)   what to follow: the boss of the running fight (true/false), "target"/"focus" as a set
--   C.Now(slot)           the running cast at "boss"/"target"/"focus", or nil:
--                         { slot, unit, bar, at, channel, target, partial = seen only midway, name, icon (both secret) }
--   C.Duration(cast)      the client's time object for swipe and bar
--   C.Seen()              the boss's casts of this or the last fight: { sec = since its start, len, ... as above }
-- Fires AURAS_CAST (what = "start"/"done"/"stop"/"time", cast): done = it went through, stop = broken off, time = pushed back.
-- Light: events only while somebody needs them, those of all units only during a boss fight; no OnUpdate, no scan of units.
local ADDON, ns = ...
ns.Load(function()
local A = ns.Auras

local C = {}
ns.BossCast = C

local SAME = 0.8          -- one cast reaches every unit that shows the boss, all within this time
local AGAIN = 5           -- a start seen midway, this soon after a cast that ended, is that one seen again
local LONGEST = 30        -- a start seen midway belongs to the running cast unless that is older than this
local SEEN_MAX = 60
local BAR = { cast = 10, channel = 11 }   -- where UnitCastingInfo and UnitChannelInfo answer with the bar's number

-- the units a boss can be: events come for these, once for each that shows him
local TOKENS = { target = true, targettarget = true, focus = true }
for i = 1, 40 do TOKENS["nameplate" .. i] = true end

local now, seen = {}, {}
local fight               -- { enc, at, raid, top = the highest level met } while a boss fight runs
local wantBoss, wantUnits = false, {}

-- The cast unit is on: { bar, channel, name, icon }, or nil. Name and icon are secret: tested for being there, never read.
local function look(unit)
    local function read(fn, channel)
        if type(fn) ~= "function" then return nil end
        local ok, name, shown, icon = pcall(fn, unit)
        if not (ok and A.There(name)) then return nil end
        if not A.There(shown) then shown = name end
        return { channel = channel, name = shown, icon = icon, bar = ns.Plain((select(channel and BAR.channel or BAR.cast, fn(unit)))) }
    end
    return read(_G.UnitCastingInfo, false) or read(_G.UnitChannelInfo, true)
end

local function aimed(unit)
    if type(_G.UnitSpellTargetName) ~= "function" then return false end
    return A.There(_G.UnitSpellTargetName(unit))
end

-- Whether unit is a boss of this fight: the skull's level in a raid; in a dungeon, where bosses have a level, the highest elite met.
local function isBoss(unit)
    if ns.Plain(UnitCanAttack("player", unit)) ~= true then return false end
    local level = ns.Plain(UnitLevel(unit))
    if level == -1 then
        fight.top = math.huge
        return true
    end
    if fight.raid or type(level) ~= "number" or level < fight.top then return false end
    local kind = ns.Plain(UnitClassification(unit))
    if kind ~= "elite" and kind ~= "rareelite" and kind ~= "worldboss" then return false end
    fight.top = level
    return true
end

local function tell(what, cast) ns.Fire("AURAS_CAST", what, cast) end

local function over(slot, what)
    local c = now[slot]
    if not c then return end
    now[slot] = nil
    c.len = GetTime() - c.at
    c.done = what == "done"
    tell(what, c)
end

local function begin(slot, unit, info, partial)
    local c = info
    c.slot, c.unit, c.at, c.target, c.partial = slot, unit, GetTime(), aimed(unit), partial or nil
    c.bars = { [c.bar or 0] = true }   -- the numbers this cast goes by: one per unit, and a new one when it restarts midway
    now[slot] = c
    if slot == "boss" then
        c.sec = c.at - fight.at
        if #seen < SEEN_MAX then seen[#seen + 1] = c end
        fight.last = c.at
    end
    tell("start", c)
end

-- A cast of the boss began on one of the units that show him. guid: nil when the client saw it begin only midway.
local function bossStart(unit, guid, bar, channel)
    local c, t = now.boss, GetTime()
    if c and c.channel == channel then
        local same = t - c.at < SAME or not guid and t - c.at < LONGEST
        if not same and unit ~= c.unit then
            -- another unit shows the same boss later, or another boss casts beside him: the first one counts
            local still = look(c.unit)
            if still and c.bars[still.bar or 0] then return end
        end
        if same or bar and c.bars[bar] then
            if bar then c.bars[bar] = true end
            return
        end
        over("boss", "stop")
    elseif c then
        -- a cast that turns into a channel went through
        over("boss", channel and "done" or "stop")
    elseif not guid and fight.last and t - fight.last < AGAIN then
        return
    end
    local info = look(unit)
    if info then begin("boss", unit, info, not guid) end
end

-- Target and focus: whatever that unit casts.
local function follow(slot, midway)
    local c, info = now[slot], look(slot)
    if c and info and c.channel == info.channel and (midway or c.bar ~= nil and c.bar == info.bar) then
        c.bar = info.bar
        return tell("time", c)
    end
    if c then over(slot, "stop") end
    if info then begin(slot, slot, info) end
end

local events, listening = CreateFrame("Frame"), {}
local ENDS = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_CHANNEL_STOP = true, UNIT_SPELLCAST_INTERRUPTED = true }
local STARTS = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true }
local CASTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_UPDATE" }

-- How the end told by event leaves the cast c: "done", "stop", or nil when it is another cast's (one before a channel, an instant beside it).
local function ending(c, event, bar, by)
    if event ~= "UNIT_SPELLCAST_INTERRUPTED" and (event == "UNIT_SPELLCAST_CHANNEL_STOP") ~= c.channel then return nil end
    if bar ~= nil and not c.bars[bar] and bar ~= c.bar then return nil end
    -- a channel nobody broke off went through (by: who did, secret, only asked whether there is one)
    return event == "UNIT_SPELLCAST_CHANNEL_STOP" and not by and "done" or "stop"
end

local function cast(event, unit, guid, a5, a6)
    local bar, by
    if event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then bar, by = ns.Plain(a6), a5 else bar = ns.Plain(a5) end
    if wantUnits[unit] then
        local c = now[unit]
        if ENDS[event] then
            local how = c and ending(c, event, bar, by)
            if how then over(unit, how) end
        elseif event ~= "UNIT_SPELLCAST_SUCCEEDED" then
            follow(unit, STARTS[event] and not guid)
        end
    end
    if not (wantBoss and fight and TOKENS[unit]) then return end
    local c = now.boss
    if STARTS[event] then
        if isBoss(unit) then bossStart(unit, guid, bar, event == "UNIT_SPELLCAST_CHANNEL_START") end
    elseif c and isBoss(unit) then
        if not (bar and c.bars[bar]) and unit ~= c.unit then
            -- a unit that showed him too late for the start: its word counts once the first one says no more
            local still = look(c.unit)
            if still and c.bars[still.bar or 0] then return end
            bar = nil
        end
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            -- an instant beside a channel ends nothing, nor does one of another number beside a cast
            if not c.channel and (bar == nil and unit ~= c.unit or bar and c.bars[bar]) then over("boss", "done") end
        elseif ENDS[event] then
            local how = ending(c, event, bar, by)
            if how then over("boss", how) end
        elseif unit == c.unit then
            tell("time", c)
        end
    end
end

-- How the events are listened to now: nil, "units" (target and focus only) or "all".
local mode
local function needs()
    local units = next(wantUnits) ~= nil
    local want = wantBoss and fight and "all" or units and "units" or nil
    if want ~= mode then
        mode = want
        for _, e in ipairs(CASTS) do
            events:UnregisterEvent(e)
            if want == "all" then events:RegisterEvent(e) elseif want then events:RegisterUnitEvent(e, "target", "focus") end
            listening[e] = want
        end
    end
    for e, on in pairs({ PLAYER_TARGET_CHANGED = wantUnits.target or false, PLAYER_FOCUS_CHANGED = wantUnits.focus or false, ENCOUNTER_START = wantBoss, ENCOUNTER_END = wantBoss }) do
        if (listening[e] or false) ~= on then
            listening[e] = on
            if on then events:RegisterEvent(e) else events:UnregisterEvent(e) end
        end
    end
end
function C.Listening() return listening end   -- for the tests

local function fightOver()
    if not fight then return end
    fight = nil
    over("boss", "stop")
end

-- C.Fight: Gear/AuraBoss.lua says so too, whichever of the two hears of the fight first.
function C.Fight(enc)
    if fight and (fight.enc == enc or enc == nil) then return end
    local b = enc and A.Boss(enc)
    local place = A.Place()
    fight = { enc = enc, at = GetTime(), raid = b and b.raid or not b and place ~= "dungeon", top = 0 }
    now.boss, seen = nil, { enc = enc }
    needs()
end

events:SetScript("OnEvent", ns.Perf.Wrap("Event Auras Cast", function(_, event, unit, guid, _, a5, a6)
    if event == "PLAYER_TARGET_CHANGED" then return follow("target") end
    if event == "PLAYER_FOCUS_CHANGED" then return follow("focus") end
    if event == "ENCOUNTER_START" then return C.Fight(tonumber(ns.Plain(unit))) end
    if event == "ENCOUNTER_END" then
        fightOver()
        return needs()
    end
    unit = ns.Plain(unit)
    if unit and (TOKENS[unit] or wantUnits[unit]) then cast(event, unit, guid, a5, a6) end
end))

function C.Need(boss, units)
    boss = boss and true or false
    local had, start = wantUnits, boss and not wantBoss
    wantBoss, wantUnits = boss, units
    if not boss then
        fight = nil
        over("boss", "stop")
    end
    for slot in pairs(had) do if not units[slot] then over(slot, "stop") end end
    -- asked for in the middle of a fight (a reload, a new aura)
    local running = _G.IsEncounterInProgress
    if start and not fight and type(running) == "function" and ns.Plain(running()) == true then C.Fight(nil) end
    needs()
    for slot in pairs(units) do if not had[slot] then follow(slot) end end
end

function C.Now(slot) return now[slot] end
function C.Seen() return seen end
-- The display's own swipe ran out: the end was not heard, for nobody looks at the caster any more.
function C.Expire(c)
    if c and now[c.slot] == c then over(c.slot, c.slot == "boss" and "done" or "stop") end
end

function C.Duration(c)
    local fn = c.channel and _G.UnitChannelDuration or _G.UnitCastingDuration
    if type(fn) ~= "function" then return nil end
    local ok, d = pcall(fn, c.unit)
    -- the client may hide even the object: then no widget takes it from us, and the display stands without a time
    return ok and ns.Plain(d) or nil
end

ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    -- another place: whatever fight there was is over
    if fight and not InCombatLockdown() then
        fightOver()
        needs()
    end
end)
end)
