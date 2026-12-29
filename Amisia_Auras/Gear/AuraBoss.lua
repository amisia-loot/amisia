-- Boss timers (F-395, F-397, D-303, D-305): own auras of kind "boss". The game keeps secret what a boss casts, so a clock runs from the start of
-- the fight (ENCOUNTER_START, open): an ability comes after a.first seconds, then every a.every. a.lead seconds before, the display shows
-- (0: all the time) and a sound plays. Two things set the clock right:
--   a.src   "auto": a boss mod's timer for this ability takes over from the own clock (Gear/BossMods.lua); "mods": only that; "own": never
--   a.sign  a cast of the boss that looks like the ability counts as it (Gear/BossCast.lua): "any" one near the expected time, one with a
--           "target", without one ("free"), a "channel"; with a.long also as long as that. Which spell it was is never read.
-- Cost: nothing without a boss timer; in a fight two waiting calls per timer and turn, no OnUpdate.
local ADDON, ns = ...
ns.Load(function()
local A, S, C, M = ns.Auras, ns.AuraShow, ns.BossCast, ns.BossMods

local B = {}
ns.AuraBoss = B

local NEAR = 3           -- seconds around the expected time in which just any cast counts
local LONG = 0.35        -- a cast's measured length may be off by this
local EARLY = 2          -- a boss mod may hear of the fight before this file; and how near its messages about one use lie together
local MOVED = 8          -- a boss mod's bar pushed back by up to this is the same use, by more the next one
local TEST = { first = 6, lead = 5 }

local fight              -- { enc, at } while a boss fight runs
-- [aura id] = { a, base = when the next use is due, due, from, last = the use before, set = that one is known by a cast, gen, test,
--   mod = { src, id } a boss mod's timer it follows, idle = waits for the mod's next one, rung = the sound of this use played, deaf = until when }
local running = {}
local gen = 0            -- waiting calls of an older plan know by it that they are over
local early = {}         -- a boss mod's timers from just before the fight began here

local plan

local function stop(id)
    if not running[id] then return end
    running[id] = nil
    S.Clock(id, nil)
end

-- What shows from now to the next use: S.Clock(id, from, due).
local function show(r)
    r.shown = true
    S.Clock(r.a.id, r.from, r.due)
end

local function every(r) return (r.mod or r.a.src == "mods") and 0 or r.a.every end

-- Nothing to count to until the boss mod says more, or for good.
local function rest(r)
    if r.test or not r.mod and r.a.src ~= "mods" then return stop(r.a.id) end
    gen = gen + 1
    r.gen, r.idle, r.shown = gen, true, false
    S.Clock(r.a.id, nil)
end

-- The sound of the use itself, once for each.
local function ringDue(r)
    if r.rung or not (r.a.soundAt == "due" or r.a.lead == 0) then return end
    r.rung = true
    A.PlaySound(r.a.sound)
end

local function due(r)
    local a = r.a
    ringDue(r)
    r.rung = r.mod and true or nil
    r.last, r.set = r.due, nil
    if r.test or every(r) == 0 then return rest(r) end
    r.base = r.due + a.every
    plan(r)
end

function plan(r)
    if r.idle then return rest(r) end
    local a, now = r.a, GetTime()
    gen = gen + 1
    local mine = gen
    r.gen, r.shown = mine, false
    -- the next use still to come
    r.due = r.base
    if r.due <= now then
        if every(r) == 0 then return rest(r) end
        r.due = r.base + math.ceil((now - r.base + 0.01) / a.every) * a.every
    end
    local lead = r.test and TEST.lead or a.lead
    r.from = lead > 0 and not r.keep and math.max(now, r.due - lead) or now
    r.keep = nil
    if r.from > now then
        S.Clock(a.id, nil)
        C_Timer.After(r.from - now, function()
            if r.gen ~= mine or running[a.id] ~= r then return end
            show(r)
            if a.soundAt == "lead" and lead > 0 then A.PlaySound(a.sound) end
        end)
    else
        show(r)
        if a.soundAt == "lead" and lead > 0 and not r.quiet then A.PlaySound(a.sound) end
    end
    r.quiet = nil
    C_Timer.After(r.due - now, function() if r.gen == mine and running[a.id] == r then due(r) end end)
end

local function wanted(a)
    return a.kind == "boss" and fight ~= nil and a.boss == fight.enc and A.Loaded(a)
end

-- Whether a boss mod's timer is about the aura's ability: the same number, the same name (a boss has several spells of one name), or, for
-- an own timer, its text in the bar's.
local function about(a, spell, text)
    if a.spell == 0 then return a.say ~= nil and text ~= nil and ns.Fold(text):find(ns.Fold(a.say), 1, true) ~= nil end
    if spell == a.spell then return true end
    local name = A.NameOf(a.spell)
    -- a number the client knows decides; the text only without one, for other abilities may hold this name in theirs
    if spell and spell > 0 and A.Known(spell) then return A.NameOf(spell) == name end
    return text ~= nil and ns.Fold(text):find(ns.Fold(name), 1, true) ~= nil
end

local function hear(r, what, src, id, spell, text, left)
    local a = r.a
    if r.test or a.src == "own" or r.mod and r.mod.src ~= src then return end
    if what == "stop" then
        if r.mod and r.mod.id == id and not r.idle then rest(r) end
        return
    end
    if not about(a, spell, text) then return end
    local now = GetTime()
    if what == "cast" then
        -- used now, earlier than its timer said: the sound for that did not play yet
        if r.mod and now > (r.deaf or 0) then ringDue(r) end
        return
    end
    local at = now + left
    local same = r.mod ~= nil and r.mod.id == id and not r.idle
    if same and r.due - now > 1 and at - r.due <= MOVED then
        -- the mod only moved its bar: what shows stays, without a second warning
        r.keep = r.shown or nil
        r.quiet = r.keep
    else
        -- the next use; the one before may have come earlier than its timer said
        if r.mod and not r.idle then ringDue(r) end
        r.rung, r.deaf = nil, now + EARLY
    end
    r.mod, r.base, r.idle = { src = src, id = id }, at, nil
    plan(r)
end

M.On = function(what, src, id, spell, text, left)
    if not fight then
        while early[1] and GetTime() - early[1][1] > EARLY do table.remove(early, 1) end
        if what == "timer" and #early < 40 then early[#early + 1] = { GetTime(), what, src, id, spell, text, left } end
        return
    end
    for _, r in pairs(running) do hear(r, what, src, id, spell, text, left) end
end

-- The running clocks against the list: new and changed ones are planned from the start of the fight, gone ones stop.
local function follow()
    local keep = {}
    for _, a in ipairs(A.List()) do
        local r = running[a.id]
        if wanted(a) then
            keep[a.id] = true
            if not r or r.a ~= a or r.test then
                -- a new place or look changes no time: the clock goes on without its sound
                local same = r and not r.test and r.a.first == a.first and r.a.every == a.every and r.a.src == a.src and r.a.spell == a.spell
                local new = { a = a, base = same and r.base or fight.at + a.first, quiet = same or nil, idle = a.src == "mods" or nil }
                if same then new.mod, new.idle, new.last, new.set, new.rung, new.deaf = r.mod, r.idle, r.last, r.set, r.rung, r.deaf end
                running[a.id] = new
                plan(new)
            end
        elseif r and r.test and r.a == a then
            keep[a.id] = true
        end
    end
    for id in pairs(running) do if not keep[id] then stop(id) end end
end

-- The course of one timer without a boss: shown after a second, due five seconds later.
function B.Test(id)
    local a = A.Get(id)
    if not a or a.kind ~= "boss" or fight then return false end
    stop(id)
    local r = { a = a, base = GetTime() + TEST.first, test = true }
    running[id] = r
    plan(r)
    return true
end
function B.Testing(id) return running[id] ~= nil and running[id].test == true end
function B.Running(id) return running[id] end

local function endFight()
    fight, early = nil, {}
    for id in pairs(running) do stop(id) end
end

local events, listening = CreateFrame("Frame"), {}
local function need(event, on)
    on = on and true or false
    if (listening[event] or false) == on then return end
    listening[event] = on
    if on then events:RegisterEvent(event) else events:UnregisterEvent(event) end
end
function B.Listening() return listening end

local function needs()
    local any, mods, boss, units = false, false, false, {}
    for _, a in ipairs(A.List()) do
        if a.kind == "boss" and not a.off and A.Mine(a) then
            any, mods = true, mods or a.src ~= "own"
        elseif a.kind == "cast" and A.Loaded(a) then
            if a.unit == "boss" then boss = true else units[a.unit] = true end
        end
    end
    need("ENCOUNTER_START", any)
    -- the end of a running fight also without a timer left: one switched on again later must not count from it
    need("ENCOUNTER_END", any or fight ~= nil)
    M.Need(mods)
    -- the boss's casts are followed with every timer in its fight: the page shows them afterwards, to set a.sign by
    C.Need(boss or fight ~= nil and next(running) ~= nil, units)
end

-- Whether the cast c looks like the ability; what = "start" or "done". A length is known only at the end.
local function fits(a, what, c)
    -- one seen only midway began nobody knows when
    if c.partial then return false end
    if a.sign == "none" or a.sign == "target" and (c.channel or not c.target) or a.sign == "free" and (c.channel or c.target)
        or a.sign == "channel" and not c.channel then return false end
    if a.long == 0 then return what == "start" end
    return what == "done" and math.abs(c.len - a.long / 10) <= LONG
end

-- The ability was used at the time at. loose: just any cast, so it counts only near the expected time.
local function used(r, at, loose)
    local a = r.a
    local near = a.every == 0 and NEAR or loose and math.min(NEAR, a.every / 4) or a.every / 2
    if r.last and at - r.last <= near then
        -- a little late, the clock had already turned; a second cast right after is not the next use
        if not r.set then
            r.last, r.set, r.base, r.quiet = at, true, at + a.every, true
            plan(r)
        end
    elseif not loose or r.due - at <= near then
        r.due = at
        due(r)
        r.set = true
    end
end

ns.Listen("AURAS_CAST", function(what, c)
    if not fight or c.slot ~= "boss" or what ~= "start" and what ~= "done" then return end
    for _, r in pairs(running) do
        if not r.test and not r.mod and r.a.src ~= "mods" and fits(r.a, what, c) then used(r, c.at, r.a.sign == "any" and r.a.long == 0) end
    end
end)

events:SetScript("OnEvent", ns.Perf.Wrap("Event Auras Boss", function(_, event, enc)
    if event == "ENCOUNTER_START" then
        fight = { enc = tonumber(ns.Plain(enc)), at = GetTime() }
        -- the role may have been set since
        if A.LookAround() then
            S.Apply()
            ns.Fire("AURAS_PLACE")
        end
        follow()
        needs()
        if next(running) then C.Fight(fight.enc) end
        for _, e in ipairs(early) do
            if GetTime() - e[1] <= EARLY then M.On(e[2], e[3], e[4], e[5], e[6], e[7] - (GetTime() - e[1])) end
        end
        early = {}
    else
        endFight()
        needs()
    end
end))

local function changed()
    follow()
    needs()
end
ns.Listen("AURAS_CHANGED", changed)
ns.Listen("AURAS_PLACE", changed)
ns.OnEvent("PLAYER_LOGIN", changed)
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    -- another place: whatever fight there was is over
    if fight and not InCombatLockdown() then endFight() end
    changed()
end)
end)
