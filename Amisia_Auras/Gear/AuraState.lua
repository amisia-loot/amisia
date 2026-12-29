-- What the kinds of F-405 show that the client does not draw by itself (D-309): health and power, combo points, the swing timer, the global
-- cooldown, totems, the state of a spell and of the player; and the conditions that show and hide any loaded aura (mounted, a target, ...).
-- Health, power, totems and points may be secret in a fight: they go unread into bar, text and alpha ("under 20 %" is a curve the client reads).
-- Light: an event is listened to only while an aura that is loaded needs it, unit events for the units watched; nothing here runs with the
-- frames. Gear/AuraShow.lua owns the displays and asks:
--   V.Has(a)          whether the kind is one of these
--   V.Draw(r)         fills the display r (r.a, r.art, r.body) with the values of now
--   V.Shows(a)        whether there is something to show now (what is secret counts as yes: its alpha decides)
--   V.Gate(a)         whether the conditions of a hold now
--   V.Need(list)      the loaded auras: listens to their events, no others
--   V.On = fn(ids)    set by AuraShow: these auras may show or hide now
local ADDON, ns = ...
ns.Load(function()
local T = ns.Theme
local A, R = ns.Auras, ns.AuraArt
local D = T.AURAS

local V = {}
ns.AuraState = V

local COMBO = 4   -- Enum.PowerType.ComboPoints
local POWER = { mana = 0, rage = 1, energy = 3 }
local HANDS = { main = 0, off = 1, ranged = 2 }
local SLOTS = 19
local ATTACK, SHOT, WAND = 6603, 75, 5019   -- the spells Attack, Auto Shot and Shoot

local swing = {}          -- [0 / 1 / 2] = { from, len } the running swing of a hand
local shot, attack = false, false
local enc                 -- the encounter that runs

local function plain(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    return ns.Plain(a), ns.Plain(b)
end
-- What fn returns, maybe secret, nil after an error. Never tested or compared here.
local function raw(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return a end
end
local there = A.There
-- body takes the alpha v, which may be secret, or other when there is none.
local function setAlpha(body, v, other)
    if there(v) then body:SetAlpha(v) else body:SetAlpha(other) end
end
local function known(v) return ns.Plain(v) ~= nil end
local function alphaOf(a) return A.Look(a, "alpha") / 100 end

-- A step curve: before (a value) under at (0..1), after from there on. One per pair of values, kept.
local curves = {}
local function step(at, before, after)
    local U = _G.C_CurveUtil
    if not (U and U.CreateCurve and Enum.LuaCurveType) then return nil end
    -- no text as a key: this is asked with every change of health
    local x = curves[at]
    if not x then x = {} curves[at] = x end
    local y = x[before]
    if not y then y = {} x[before] = y end
    local c = y[after]
    if not c then
        c = U.CreateCurve()
        c:SetType(Enum.LuaCurveType.Step)
        c:AddPoint(0, before)
        c:AddPoint(at, after)
        y[after] = c
    end
    return c
end

-- Health and power
local function percent(a, curve)
    if a.what == "health" then return raw(_G.UnitHealthPercent, a.unit, true, curve) end
    return raw(_G.UnitPowerPercent, a.unit, POWER[a.what], false, curve)
end
local function amounts(a)
    if a.what == "health" then return raw(_G.UnitHealth, a.unit), raw(_G.UnitHealthMax, a.unit) end
    return raw(_G.UnitPower, a.unit, POWER[a.what]), raw(_G.UnitPowerMax, a.unit, POWER[a.what])
end
local function powerColor(a)
    if A.Look(a, "barColor") or a.what == "health" then return A.Look(a, "barColor") or D.COLOR.power end
    return D.POWER[POWER[a.what] or plain(_G.UnitPowerType, a.unit) or 0] or D.POWER[0]
end
local function shorter(n)
    if type(_G.AbbreviateNumbers) ~= "function" then return n end
    return _G.AbbreviateNumbers(n)
end
local function drawPower(r)
    local a, t = r.a, r.art
    local bar, time = R.Shape(a) == "bar", A.Look(a, "time")
    local full = alphaOf(a)
    if a.cut == "none" then
        r.body:SetAlpha(full)
    else
        local at = a.limit / 100
        local c = a.cut == "below" and step(at, full, 0) or a.cut == "above" and step(at, 0, full)
        local alpha
        if c then alpha = percent(a, c) end
        setAlpha(r.body, alpha, 0)
    end
    if bar or time and A.Look(a, "valueAs") ~= "percent" then
        local v, max = amounts(a)
        if ns.Plain(max) == 0 then max = 1 end
        if there(v) and there(max) then
            if bar then
                local I = Enum.StatusBarInterpolation
                t.bar:SetMinMaxValues(0, max)
                -- at once where the bar changes its unit, else gliding
                t.bar:SetValue(v, not r.jump and I and I.ExponentialEaseOut or 0)
            end
            if time then
                if A.Look(a, "valueAs") == "number" then t.time:SetText(shorter(v))
                elseif A.Look(a, "valueAs") == "both" then
                    local p = percent(a, _G.CurveConstants and _G.CurveConstants.ScaleTo100)
                    if there(p) then t.time:SetFormattedText("%s (%.0f %%)", shorter(v), p) end
                end
            end
        end
    end
    if time and A.Look(a, "valueAs") == "percent" then
        local p = percent(a, _G.CurveConstants and _G.CurveConstants.ScaleTo100)
        if there(p) then t.time:SetFormattedText("%.0f %%", p) end
    end
    if bar then
        local cr, cg, cb = R.Color(powerColor(a))
        local under = A.Look(a, "warn")
        if under > 0 then
            -- the colour under some percent: each of its three parts by a curve of its own
            local wr, wg, wb = R.Color(A.Look(a, "warnColor"))
            local x, y, z = step(under / 100, wr, cr), step(under / 100, wg, cg), step(under / 100, wb, cb)
            if x then
                x, y, z = percent(a, x), percent(a, y), percent(a, z)
                if there(x) and there(y) and there(z) then cr, cg, cb = x, y, z end
            end
        end
        if not A.Look(a, "barFade") then t.bar:SetStatusBarColor(cr, cg, cb) end
    end
    r.jump = nil
end
local function showsPower(a)
    if a.unit ~= "player" then
        if plain(_G.UnitExists, a.unit) == false or plain(_G.UnitIsDeadOrGhost, a.unit) == true then return false end
    end
    -- a power it does not have
    return a.what == "health" or plain(_G.UnitPowerMax, a.unit, POWER[a.what]) ~= 0
end

-- Combo points: they are on the target
local function drawCombo(r)
    local a, t = r.a, r.art
    local n = raw(_G.GetComboPoints, "player", "target")
    local max = plain(_G.UnitPowerMax, "player", COMBO) or 5
    if max < 1 then max = 5 end
    if R.Shape(a) == "bar" then
        t.bar:SetMinMaxValues(0, 1)
        t.bar:SetValue(0)
        -- the fields are drawn again only for another look or number of them, not with every point
        if r.fieldsOf ~= a or r.fieldsMax ~= max then
            r.fieldsOf, r.fieldsMax = a, max
            for i, f in ipairs(R.Fields(t, a, max)) do f:SetMinMaxValues(i - 1, i) end
        end
        if there(n) then for i = 1, max do t.fields[i]:SetValue(n) end end
    end
    if there(n) and A.Look(a, "time") then t.time:SetText(known(n) and tostring(n) or n) end
    local full = alphaOf(a)
    if a.from == 0 then
        r.body:SetAlpha(full)
    elseif known(n) then
        r.body:SetAlpha(n >= a.from and full or 0)
    else
        local c = step(math.min(1, (a.from - 0.5) / max), 0, full)
        local alpha
        if c then alpha = raw(_G.UnitPowerPercent, "player", COMBO, false, c) end
        setAlpha(r.body, alpha, full)
    end
end

-- The swing timer: the client tells of each own swing and how long it takes
local function swinging(a)
    local s = swing[HANDS[a.hand]]
    return s and s.from + s.len > GetTime() and s or nil
end
local function drawSwing(r)
    r.body:SetAlpha(alphaOf(r.a))
    local s = swinging(r.a)
    if s then V.Run(r, s.from, s.len) end
end

-- The global cooldown has no spell of its own here (the usual number is not in this client): it is read from a spell of the book that has no
-- cooldown of its own at the moment. gcdSpell: the one that served last; gcd: the one it runs on now, asked while the event is handled (only
-- then the client's answer counts).
local gcdSpell, gcd
local function onGCD(id)
    local ok, i = pcall(_G.C_Spell.GetSpellCooldown, id)
    if not ok or type(i) ~= "table" then return nil end
    return ns.Plain(i.isActive) == true, ns.Plain(i.isOnGCD) == true
end
local function globalCooldown()
    if not (_G.C_Spell and _G.C_Spell.GetSpellCooldown) then return nil end
    if gcdSpell then
        local active, global = onGCD(gcdSpell)
        if global then return gcdSpell end
        if active == false then return nil end
    end
    for _, b in ipairs(A.Book()) do
        local _, global = onGCD(b.id)
        if global then
            gcdSpell = b.id
            return b.id
        end
    end
end
local function drawGCD(r)
    r.body:SetAlpha(alphaOf(r.a))
    local d
    if gcd then d = raw(_G.C_Spell.GetSpellCooldownDuration, gcd, false) end
    if known(d) then V.RunFor(r, d) end
end

-- Totems: whether one stands, its name and icon may be secret
local function drawTotem(r)
    local a, t = r.a, r.art
    if type(_G.GetTotemInfo) ~= "function" then return r.body:SetAlpha(0) end
    local ok, have, name, _, _, icon = pcall(_G.GetTotemInfo, a.slot)
    if not ok or not there(have) then return r.body:SetAlpha(0) end
    local full = alphaOf(a)
    r.body:SetAlphaFromBoolean(have, a.show == "off" and 0 or full, a.show == "off" and full or 0)
    if a.show == "off" then return end
    if there(icon) and not a.pic then t.icon:SetTexture(icon) end
    if there(name) and not a.say and t.words then t.words:SetText(name) end
    local d = raw(_G.GetTotemDuration, a.slot)
    if known(d) then V.RunFor(r, d) end
end

-- The state of a spell and of the player: open in a fight. Each true or false, nil when the client does not say.
local spellOf = {
    usable = function(id) return (plain(_G.C_Spell.IsSpellUsable, id)) end,
    poor = function(id) local _, poor = plain(_G.C_Spell.IsSpellUsable, id) return poor end,
    glow = function(id) return (plain(_G.C_SpellActivationOverlay and _G.C_SpellActivationOverlay.IsSpellOverlayed, id)) end,
    range = function(id)
        local near = plain(_G.C_Spell.IsSpellInRange, id, "target")
        if near == nil then return nil end
        return near == false
    end,
    active = function(id) return (plain(_G.C_Spell.IsCurrentSpell, id)) end,
}
-- the lowest durability of a worn item in percent, nil without one
local function durability()
    local low
    for slot = 1, SLOTS do
        local now, max = plain(_G.GetInventoryItemDurability, slot)
        if now and max and max > 0 then low = math.min(low or 100, now / max * 100) end
    end
    return low
end
local function freeSlots()
    local n = 0
    for bag = 0, 4 do
        local free, family = plain(_G.C_Container and _G.C_Container.GetContainerNumFreeSlots, bag)
        if free and (family or 0) == 0 then n = n + free end
    end
    return n
end
local stateOf = {
    always = function() return true end,
    fight = function() return plain(_G.UnitAffectingCombat, "player") end,
    stealth = function() return plain(_G.IsStealthed) end,
    mount = function() return plain(_G.IsMounted) end,
    rest = function() return plain(_G.IsResting) end,
    move = function() return plain(_G.IsPlayerMoving) end,
    attack = function() return attack end,
    shot = function() return shot end,
    aggro = function()
        if plain(_G.UnitExists, "target") ~= true then return nil end
        return (plain(_G.UnitThreatSituation, "player", "target") or 0) >= 2
    end,
    nopet = function() return plain(_G.UnitExists, "pet") ~= true end,
    pvp = function() return plain(_G.UnitIsPVP, "player") end,
    repair = function(a) local low = durability() return low ~= nil and low <= a.limit, low end,
    bags = function(a) local n = freeSlots() return n <= a.limit, n end,
}
local function holds(a)
    local v, n
    if a.kind == "spell" then
        local id = A.CastSpell(a)
        if id and _G.C_Spell and spellOf[a.what] then v = spellOf[a.what](id) end
    else
        v, n = stateOf[a.what](a)
    end
    -- what the client does not say (no target to be in range of) shows nothing, on or off
    if v == nil then return false, n end
    return (v and true or false) == (a.show == "on"), n
end
local function drawState(r)
    local a = r.a
    r.body:SetAlpha(alphaOf(a))
    if a.what ~= "repair" and a.what ~= "bags" or not A.Look(a, "time") then return end
    local _, n = holds(a)
    r.art.time:SetText(n and (a.what == "repair" and ("%d %%"):format(n) or tostring(n)) or "")
end

local BAR_UNITS = { "UNIT_HEALTH", "UNIT_MAXHEALTH" }
local POWER_UNITS = { "UNIT_POWER_FREQUENT", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
local SPELL_EVENTS = {
    usable = { "SPELL_UPDATE_USABLE" }, poor = { "SPELL_UPDATE_USABLE" }, glow = { "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" },
    range = { "SPELL_RANGE_CHECK_UPDATE", "PLAYER_TARGET_CHANGED" }, active = { "CURRENT_SPELL_CAST_CHANGED", "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL" },
}
local STATE_EVENTS = {
    always = {}, fight = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }, stealth = { "UPDATE_STEALTH" }, mount = { "PLAYER_MOUNT_DISPLAY_CHANGED" },
    rest = { "PLAYER_UPDATE_RESTING" }, move = { "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING" }, attack = { "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT" },
    shot = { "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL" }, aggro = { "PLAYER_TARGET_CHANGED", units = { "UNIT_THREAT_SITUATION_UPDATE" }, target = { "UNIT_THREAT_LIST_UPDATE", "UNIT_FLAGS" } },
    nopet = { units = { "UNIT_PET" } }, pvp = { "PLAYER_FLAGS_CHANGED", units = { "UNIT_FACTION" } }, repair = { "UPDATE_INVENTORY_DURABILITY" }, bags = { "BAG_UPDATE_DELAYED" },
}
local CHANGED = { target = "PLAYER_TARGET_CHANGED", focus = "PLAYER_FOCUS_CHANGED" }

-- [kind] = { draw, shows, events = fn(a, on): on(event) or on(event, unit) for each it needs, rings = its sound comes when it appears }
local KINDS = {
    power = { draw = drawPower, shows = showsPower, events = function(a, on)
        for _, e in ipairs(a.what == "health" and BAR_UNITS or POWER_UNITS) do on(e, a.unit) end
        if CHANGED[a.unit] then on(CHANGED[a.unit]) on("UNIT_FLAGS", a.unit) end
        if a.unit == "pet" then on("UNIT_PET", "player") end
    end },
    combo = { draw = drawCombo, shows = function() return plain(_G.UnitPowerMax, "player", COMBO) ~= 0 end, events = function(_, on)
        on("UNIT_POWER_FREQUENT", "player") on("UNIT_POWER_UPDATE", "player") on("UNIT_MAXPOWER", "player") on("UNIT_DISPLAYPOWER", "player")
        on("PLAYER_TARGET_CHANGED") on("COMBO_TARGET_CHANGED")
    end },
    swing = { draw = drawSwing, shows = function(a) return swinging(a) ~= nil end, events = function(_, on) on("PLAYER_SWING") end },
    gcd = { draw = drawGCD, shows = function()
        -- over without an event
        if gcd and onGCD(gcd) == false then gcd = nil end
        return gcd ~= nil
    end, events = function(_, on) on("SPELL_UPDATE_COOLDOWN") end },
    totem = { draw = drawTotem, shows = function() return true end, events = function(_, on) on("PLAYER_TOTEM_UPDATE") end },
    spell = { draw = drawState, shows = holds, rings = true, events = function(a, on) for _, e in ipairs(SPELL_EVENTS[a.what]) do on(e) end end },
    state = { draw = drawState, shows = holds, rings = true, events = function(a, on)
        local list = STATE_EVENTS[a.what]
        for _, e in ipairs(list) do on(e) end
        for _, e in ipairs(list.units or {}) do on(e, "player") end
        for _, e in ipairs(list.target or {}) do on(e, "target") end
    end },
}
function V.Has(a) return KINDS[a.kind] ~= nil end
function V.Rings(a) return KINDS[a.kind] ~= nil and KINDS[a.kind].rings == true end
function V.Shows(a) return (KINDS[a.kind].shows(a)) end
function V.Draw(r) KINDS[r.a.kind].draw(r) end
-- The display's own swipe ran out.
function V.Done(a) if a.kind == "gcd" then gcd = nil end end
V.Step, V.There = step, there

-- The conditions of any aura
local function form()
    return plain(_G.GetShapeshiftForm)
end
local GATE = {
    mount = { function(v) local on = plain(_G.IsMounted) return on == nil or on == (v == "yes") end, "PLAYER_MOUNT_DISPLAY_CHANGED" },
    alive = { function(v) local dead = plain(_G.UnitIsDeadOrGhost, "player") return dead == nil or (not dead) == (v == "yes") end, "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" },
    stealth = { function(v) local on = plain(_G.IsStealthed) return on == nil or on == (v == "yes") end, "UPDATE_STEALTH" },
    foe = { function(v)
        local target = plain(_G.UnitExists, "target")
        if v == "none" then return target ~= true end
        if target ~= true then return false end
        if v == "some" then return true end
        local foe = plain(_G.UnitCanAttack, "player", "target")
        return foe == nil or foe == (v == "enemy")
    end, "PLAYER_TARGET_CHANGED" },
    form = { function(v) local now = form() return now == nil or now == v end, "UPDATE_SHAPESHIFT_FORM" },
    enc = { function(v) return enc == v end, "ENCOUNTER_START", "ENCOUNTER_END" },
}
function V.Gate(a)
    for key, g in pairs(GATE) do
        if a[key] ~= nil and not g[1](a[key]) then return false end
    end
    return true
end
function V.HasGate(a)
    for key in pairs(GATE) do if a[key] ~= nil then return true end end
    return false
end

-- Colours of a cooldown's icon (F-405): out of range, without the power for it. nil: its own.
function V.Tint(a, id)
    if A.Look(a, "tintRange") and spellOf.range(id) then return D.RANGE end
    if A.Look(a, "tintPoor") and spellOf.poor(id) then return D.POOR end
end
function V.Usable(id) return spellOf.usable(id) ~= false end

-- The events
local frames, listening = {}, {}          -- [unit or "all"] = the frame that listens for it; [event .. " " .. unit] = the ids that need it
local ranged = {}                          -- the spells the client watches the range of for us
local function told(where, event, ...)
    local key = event .. " " .. where
    if event == "PLAYER_SWING" then
        local len, hand = ...
        len, hand = tonumber(ns.Plain(len)), ns.Plain(hand)
        if len and hand and len > 0 then swing[hand] = { from = GetTime(), len = len } end
    elseif event == "SPELL_UPDATE_COOLDOWN" then gcd = globalCooldown()
    elseif event == "START_AUTOREPEAT_SPELL" then shot = true
    elseif event == "STOP_AUTOREPEAT_SPELL" then shot = false
    elseif event == "PLAYER_ENTER_COMBAT" then attack = true
    elseif event == "PLAYER_LEAVE_COMBAT" then attack = false
    elseif event == "ENCOUNTER_START" then enc = tonumber(ns.Plain((...)))
    elseif event == "ENCOUNTER_END" then enc = nil end
    local ids = listening[key]
    if ids and V.On then V.On(ids, event) end
end
local function frame(where)
    local f = frames[where]
    if not f then
        f = CreateFrame("Frame")
        f:SetScript("OnEvent", ns.Perf.Wrap("Event Auras State", function(_, event, ...) told(where, event, ...) end))
        frames[where] = f
    end
    return f
end

function V.Need(list)
    local want, spells = {}, {}
    for _, a in ipairs(list) do
        local function on(event, unit)
            local key = event .. " " .. (unit or "all")
            want[key] = want[key] or { event = event, unit = unit }
            want[key][a.id] = true
        end
        if KINDS[a.kind] then KINDS[a.kind].events(a, on) end
        for key, g in pairs(GATE) do if a[key] ~= nil then for i = 2, #g do on(g[i]) end end end
        if a.kind == "cd" and (A.Look(a, "tintPoor") or a.useOnly) then on("SPELL_UPDATE_USABLE") end
        local far = a.kind == "cd" and A.Look(a, "tintRange")
        if far then on("SPELL_RANGE_CHECK_UPDATE") on("PLAYER_TARGET_CHANGED") end
        if far or a.kind == "spell" and a.what == "range" then
            local id = A.CastSpell(a)
            if id then spells[id] = true end
        end
        if a.anchor == "plate" or a.group and (A.Group(a.group) or {}).anchor == "plate" then
            on("PLAYER_TARGET_CHANGED") on("NAME_PLATE_UNIT_ADDED") on("NAME_PLATE_UNIT_REMOVED")
        end
    end
    for key, x in pairs(listening) do
        if not want[key] then
            frame(x.unit or "all"):UnregisterEvent(x.event)
            if x.event == "ENCOUNTER_END" then enc = nil end
        end
    end
    for key, x in pairs(want) do
        if not listening[key] then
            -- what began while nobody listened
            if x.event == "PLAYER_ENTER_COMBAT" then attack = plain(_G.C_Spell and _G.C_Spell.IsCurrentSpell, ATTACK) == true
            elseif x.event == "START_AUTOREPEAT_SPELL" then
                local on = _G.C_Spell and _G.C_Spell.IsAutoRepeatSpell
                shot = plain(on, SHOT) == true or plain(on, WAND) == true
            end
            -- an event this client does not know is none
            if x.unit then pcall(frame(x.unit).RegisterUnitEvent, frame(x.unit), x.event, x.unit) else pcall(frame("all").RegisterEvent, frame("all"), x.event) end
        end
    end
    listening = want
    local watch = _G.C_Spell and _G.C_Spell.EnableSpellRangeCheck
    if watch then
        for id in pairs(ranged) do if not spells[id] then pcall(watch, id, false) end end
        for id in pairs(spells) do if not ranged[id] then pcall(watch, id, true) end end
        ranged = spells
    end
end
function V.Listening() return listening end   -- for the tests

ns.OnEvent("PLAYER_ENTERING_WORLD", function() if not InCombatLockdown() then enc = nil end end)
end)
