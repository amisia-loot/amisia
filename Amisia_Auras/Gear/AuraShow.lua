-- The own auras on the screen (F-393, F-396, D-300, D-304). Auras and cooldowns are secret in a fight, so nothing here reads or compares
-- one: the client's own aura container (CustomAuraContainerTemplate) finds the spell by its numbers and fills the icon, time, stacks and
-- bar we hand it; a cooldown's duration object goes straight into the client's swipe, bar and time text. The looks: Gear/AuraArt.lua.
-- Light: auras of the same unit, the same "when" and layer share one container (a slot each), so a changed buff is looked through once, not
-- once per aura. No OnUpdate; an event is listened to only while an aura needs it; the end of a cooldown comes from the client's swipe; an
-- aura that is not loaded has no frame, no slot and no sound.
-- "Fehlt" (show = "off"): a container of its own is as wide as the display while the aura is there and one pixel wide without it. The icon
-- hangs on its right edge inside a clipping window, so the aura pushes the icon out of the window; we never learn which of the two it is.
-- A boss timer (kind "boss", Gear/AuraBoss.lua) and an item are drawn by our own frames like a cooldown; their times are open.
-- A cast (kind "cast", Gear/BossCast.lua) too: its secret name, icon and time go unread into text, picture and swipe.
-- Health, points, totems and the like (F-405) are ours too, their values come from Gear/AuraState.lua. A list (kind "list") is an aura group of the
-- client in a container of its own: it finds, sorts and lines up its auras in a fight by itself.
-- What the client locks while auras are secret (its buttons) is changed after the fight (S.Waiting); our own frames go any time.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local A, R, V = ns.Auras, ns.AuraArt, ns.AuraState
local D = T.AURAS

local S = {}
ns.AuraShow = S

local regions = {}   -- by aura id
-- frames of auras that are gone or not loaded, used again (the client frees none), by the parts they have
local spare = { own = {}, aura = {}, weapon = {}, list = {} }
local SORT = { cd = "own", item = "own", boss = "own", cast = "own", buff = "aura", debuff = "aura", weapon = "weapon", list = "list",
    power = "own", combo = "own", swing = "own", gcd = "own", totem = "own", spell = "own", state = "own" }
local groups = {}    -- the shared containers: { unit, kind, fight, holder, c, n = slots made, free = { slot, ... } }
local places = {}    -- [aura id] = { x, y, anchor, its name } from the screen's or the anchor's centre (a row's auras stand where the row puts them)
local moving = false            -- the patterns of all auras
local chosen, chosenGroup       -- the aura or the group the page edits
local eyes = {}                 -- [aura id] = true: its pattern stands on the screen (the eye in the page's list)
local texts = false             -- the chosen aura's texts can be dragged in its pattern
local inFight, waiting = false, false
local clocks = {}   -- [id of a boss timer] = { from, due } while it shows

local GONE = "gone"
local LAYER = { low = "LOW", mid = "MEDIUM", high = "HIGH" }

-- Whether this client has the parts (a client without them shows no auras, the page says so).
function S.Supported()
    return ns.FOREVER and type(_G.CustomAuraContainerLayoutDefaults) == "table" and _G.C_Spell ~= nil
        and type(_G.C_Spell.GetSpellCooldownDuration) == "function"
end

local function locked()
    if InCombatLockdown() then return true end
    local C = _G.C_Secrets
    if C and type(C.ShouldAurasBeSecret) == "function" then return ns.Plain(C.ShouldAurasBeSecret()) ~= false end
    return false
end
function S.Waiting() return waiting end
function S.Locked() return locked() end
S.Look, S.Size, S.Color = R.Shape, R.Size, R.Color

local function direction(a)
    local E = Enum.StatusBarTimerDirection
    if A.Look(a, "barFill") then return E and E.ElapsedTime or 0 end
    return E and E.RemainingTime or 1
end
local function alphaOf(a) return A.Look(a, "alpha") / 100 end

-- The client's containers
local function filterOf(a) return (a.kind == "buff" and "HELPFUL" or "HARMFUL") .. (a.mine and "|PLAYER" or "") end

local function container(parent, unit)
    local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    if c.SetEditModePreviewEnabled then c:SetEditModePreviewEnabled(false) end
    c:SetUnit(unit)
    return c
end

local function groupOf(a)
    local layer = A.Look(a, "layer")
    local key = a.unit .. "/" .. a.kind .. "/" .. a.fight .. "/" .. layer
    local g = groups[key]
    if not g then
        g = { unit = a.unit, kind = a.kind, fight = a.fight, n = 0, free = {} }
        g.holder = CreateFrame("Frame", nil, UIParent)
        g.holder:SetFrameStrata(LAYER[layer])
        g.holder:SetFrameLevel(D.LEVEL)
        g.holder:SetSize(1, 1)
        g.holder:SetPoint("CENTER")
        g.c = container(g.holder, a.unit)
        g.c:SetAllPoints(g.holder)
        groups[key] = g
    end
    return g
end

local function slotOn(s, on)
    if s.on == on then return end
    s.on = on
    s.g.c:SetAuraSlotEnabled(s.key, on)
end

local function dropSlot(r)
    local s = r.slot
    if not s then return end
    r.slot = nil
    slotOn(s, false)
    s.g.free[#s.g.free + 1] = s
end

-- The time text of a client's button; again only when its colour below some seconds changed.
local function timeText(s, a)
    local sign = ("%d %s %s %s %d %d"):format(A.Look(a, "warn"), A.Look(a, "warnColor"), A.Look(a, "textColor"), A.Look(a, "timeAs"), A.Look(a, "timeTenths"), A.Look(a, "timeFrom"))
    if s.timeSign == sign then return end
    s.timeSign = sign
    local c, f = R.TimeColor(a), R.Formatter(a)
    s.button:SetDurationText(s.art.time, (c or f) and { textColor = c, textFormatter = f } or nil)
end

-- What of a client's button follows the look but is not drawn by Gear/AuraArt.lua: an own icon, which way its bar runs, the mouse.
local function wire(s, a)
    local b, t = s.button, s.art
    if a.pic then
        if s.pic == nil then b:ClearIcon() end
        t.icon:SetTexture(a.pic)
    elseif s.pic ~= nil or not s.wired then
        b:SetIcon(t.icon)
    end
    s.pic = a.pic
    local way = direction(a)
    if s.way ~= way then
        s.way = way
        b:SetDurationBar(t.bar, { direction = way })
    end
    if a.mouse or s.mouse then
        s.mouse = a.mouse
        b:EnableMouse(a.mouse == true)
        -- a buff on oneself goes with a right click, where the game allows it
        if b.SetCancelAuraButtons and a.unit == "player" and not (a.kind == "debuff" or a.harm) then b:SetCancelAuraButtons(a.mouse and "RightButtonUp" or nil) end
    end
    s.wired = true
    timeText(s, a)
end
-- A button in use takes another look.
local function redress(s, a)
    s.button:SetAlpha(alphaOf(a))
    R.Place(s.art, a, s.button)
    wire(s, a)
end

-- Fills a button the client just made (it locks it right after: all of it is set here).
local function dress(s, b, a)
    b:EnableMouse(false)
    b:SetAlpha(alphaOf(a))
    local t = R.Make(b)
    s.button, s.art = b, t
    R.Place(t, a, b)
    b:SetDurationCooldown(t.swipe)
    b:SetApplicationCount(t.count)
    b:SetSpellName(t.name)
    wire(s, a)
end
-- The client reports an error in there by itself and goes on.
local function dressed(s) if not s.art then error("the aura button was not made") end end   -- l10n-ok: for the error log

-- The aura while it is there: a slot of the group's container, its button over the aura's own frame.
local function showSlot(r, a, spells, lock)
    local g = groupOf(a)
    if r.slot and r.slot.g ~= g then dropSlot(r) end
    local s = r.slot or not lock and table.remove(g.free) or nil
    if s then
        s.button:ClearAllPoints()
        s.button:SetAllPoints(r.frame)
        redress(s, a)
        local filter = filterOf(a)
        if s.filter ~= filter then g.c:SetAuraSlotFilterString(s.key, filter) end
        -- each of these makes the client look through all auras again
        if s.spells ~= r.spellKey then g.c:SetAuraSlotCandidateFilters(s.key, { includeSpellIDs = spells }) end
    else
        g.n = g.n + 1
        s = { g = g, key = "s" .. g.n, on = true }
        g.c:AddAuraSlot(s.key, filterOf(a), { candidateFilters = { includeSpellIDs = spells }, initializeFrame = function(b)
            b:SetAllPoints(r.frame)
            dress(s, b, a)
        end })
        dressed(s)
    end
    s.filter, s.spells = filterOf(a), r.spellKey
    r.slot = s
end

-- The icon while the aura is not there (see the head). The window leaves room for border, glow and texts.
local function tiny(b)
    b:SetSize(1, 1)
    b:EnableMouse(false)
end
local function goneWindow(r, unit)
    local clip = CreateFrame("Frame", nil, r.live)
    clip:SetClipsChildren(true)
    local c = container(clip, unit)
    c:SetPoint("TOPLEFT", clip, "TOPLEFT", -1, 0)   -- one pixel wide when empty: its right edge is the window's left one
    c:SetAlpha(0)
    -- only a frame of this template may hang on a container that resizes itself
    local h = CreateFrame("Frame", nil, clip, "DisableUntrustedLayoutScriptsTemplate")
    h.art = R.Make(h)
    return { clip = clip, c = c, icon = h, live = r.live }
end
local function goneLook(n, a)
    local w, h = R.Size(a)
    local room = R.Room(a)
    if n.room ~= room then
        n.room = room
        n.clip:SetPoint("TOPLEFT", n.live, "TOPLEFT", -room, room)
        n.clip:SetPoint("BOTTOMRIGHT", n.live, "BOTTOMRIGHT", room, -room)
        n.icon:SetPoint("TOPLEFT", n.c, "TOPRIGHT", room, -room)
    end
    n.icon:SetSize(w, h)
    R.Place(n.icon.art, a)
    n.icon.art.icon:SetTexture(A.Icon(a))
    n.icon.art.time:Hide()
    n.clip:SetAlpha(alphaOf(a))
end
local function pushWidth(a) return { elementWidth = (R.Size(a)) + 2 * R.Room(a) + D.PUSH, elementHeight = 1 } end

local function showGone(r, a, spells)
    if not r.gone then
        r.gone = goneWindow(r, a.unit)
        r.gone.c:AddAuraGroup(GONE, filterOf(a), { maxFrameCount = 1, candidateFilters = { includeSpellIDs = spells }, layout = pushWidth(a),
            initializeFrame = tiny })
    else
        local c = r.gone.c
        c:SetUnit(a.unit)
        c:SetAuraGroupFilterString(GONE, filterOf(a))
        c:SetAuraGroupCandidateFilters(GONE, { includeSpellIDs = spells })
        c:SetAuraGroupLayout(GONE, pushWidth(a))
    end
    goneLook(r.gone, a)
end

-- A weapon's temporary enchantment (poison, oil, shaman's weapon): the client's container knows it by the hand. One per hand and use.
local function handSlot(a)
    local E = _G.AuraContainerItemEnchantmentSlot
    return a.hand == "off" and (E and E.OffHand or 1) or E and E.MainHand or 0
end
local function showWeapon(r, a)
    r.hands = r.hands or {}
    local slot, gone = handSlot(a), a.show == "off"
    local key = a.hand .. (gone and "gone" or "")
    local h = r.hands[key]
    if gone then
        if not h then
            h = goneWindow(r, "player")
            h.c:AddItemEnchantment(slot, { initializeFrame = tiny })
            r.hands[key] = h
        end
        h.c:SetItemEnchantmentLayout(pushWidth(a))
        goneLook(h, a)
    elseif not h then
        h = { c = container(r.live, "player") }
        h.c:SetPoint("TOPLEFT", r.live, "TOPLEFT", 0, 0)   -- the client lines its buttons up from here
        h.c:SetFrameLevel(r.live:GetFrameLevel() + 3)
        h.c:AddItemEnchantment(slot, { initializeFrame = function(b)
            b:SetSize(R.Size(a))
            dress(h, b, a)
        end })
        dressed(h)
        r.hands[key] = h
    else
        h.button:SetSize(R.Size(a))
        redress(h, a)
        h.c:SetItemEnchantmentLayout({})
    end
    for k, o in pairs(r.hands) do (o.clip or o.c):SetShown(k == key) end
end

-- Many auras at once: the client's own group in a container of its own.
local LIST = "list"
-- what a list takes: a word for the client's filter and a condition of its candidates
local ONLY = { mine = { "|PLAYER" }, dispel = { "|RAID" }, control = { "|CROWD_CONTROL" }, important = { "|IMPORTANT" }, defensive = { "|BIG_DEFENSIVE" },
    boss = { nil, "isBossAura" }, steal = { nil, "isStealable" } }
local SORT_BY = { usual = 0, time = 5, name = 7, new = 8 }   -- AuraContainerSortMethod
local function listFilter(a)
    local x = ONLY[a.what]
    return (a.harm and "HARMFUL" or "HELPFUL") .. (x and x[1] or "")
end
local function listWants(a, spells)
    local x, c = ONLY[a.what], {}
    if x and x[2] then c[x[2]] = true end
    if a.what == "short" then c.maxDuration = a.longest end
    if a.more then c[a.without and "excludeSpellIDs" or "includeSpellIDs"] = spells end
    return next(c) and c or nil
end
local function listLayout(a)
    local w, h = R.Size(a)
    return { elementSpacing = a.gap, lineSpacing = a.gap, elementWidth = w, elementHeight = h }
end
local function showList(r, a, spells)
    local filter, wants = listFilter(a), listWants(a, spells)
    local by, back = SORT_BY[a.order], (a.order == "new") ~= (a.back == true) and 1 or 0
    local c = r.list
    if not c then
        c = container(r.live, a.unit)
        r.list, r.buttons = c, {}
        -- the client makes further buttons when it needs them, in a fight too: each takes the look of then
        c:AddAuraGroup(LIST, filter, { maxFrameCount = a.max, candidateFilters = wants, sortMethod = by, sortDirection = back, layout = listLayout(a),
            initializeFrame = function(b)
                local s = {}
                b:SetSize(R.Size(r.a))
                dress(s, b, r.a)
                r.buttons[#r.buttons + 1] = s
            end })
        dressed(r.buttons[1] or {})
    else
        c:SetUnit(a.unit)
        c:SetAuraGroupFilterString(LIST, filter)
        c:SetAuraGroupCandidateFilters(LIST, wants)
        c:SetAuraGroupSortMethod(LIST, by, back)
        c:SetAuraGroupMaxFrameCount(LIST, a.max)
        c:SetAuraGroupLayout(LIST, listLayout(a))
        for _, s in ipairs(r.buttons) do
            s.button:SetSize(R.Size(a))
            redress(s, a)
        end
    end
    -- from which corner it grows, along which side, and where the next line goes
    local up, left = a.way == "up", a.way == "left"
    local tall = up or a.way == "down"
    if tall then left = a.turn == true else up = a.turn == true end
    local corner = (up and "BOTTOM" or "TOP") .. (left and "RIGHT" or "LEFT")
    local w, h = R.Size(a)
    c:ClearAllPoints()
    c:SetPoint(corner, r.live, corner, 0, 0)
    c:SetFlowLayoutAxis(tall and 1 or 0)
    c:SetFlowLayoutAnchorPoint(corner)
    c:SetFlowLayoutGrowthDirection(left and -1 or 1, up and 1 or -1)
    c:SetFlowLayoutMaximumLineSize(a.line < a.max and a.line * ((tall and h or w) + a.gap) - a.gap + 0.5 or nil)
    c:SetFrameLevel(r.live:GetFrameLevel() + 3)
end

-- The client plays a sound itself when one of these spells comes to the unit or leaves it; whose it was it does not ask.
-- They play while the aura is loaded and its "Im Kampf" fits, like its display. r.soundKey: what is registered now.
local function dropSounds(r)
    for _, id in ipairs(r.sounds or {}) do pcall(_G.C_UnitAuras.RemoveAuraSound, id) end
    r.sounds, r.soundKey = nil, nil
end
local function setSounds(r)
    local a, U, E = r.a, _G.C_UnitAuras, _G.Enum and Enum.UnitAuraSoundTrigger
    if r.sort ~= "aura" or not (U and U.AddAuraSound and U.RemoveAuraSound and E) then return end
    local on = A.Loaded(a) and (a.fight == "always" or (a.fight == "in") == inFight) and V.Gate(a) and (a.sound ~= "none" or a.soundEnd ~= "none" or a.soundMore ~= "none")
    local key = on and table.concat({ a.unit, a.sound, a.soundEnd, a.soundMore, a.channel or "", r.spellKey }, " ") or nil
    if r.soundKey == key then return end
    dropSounds(r)
    if not on then return end
    r.soundKey = key
    for trigger, name in pairs({ Added = a.sound, Removed = a.soundEnd, ApplicationsIncreased = a.soundMore }) do
        local sound = A.SOUNDS[name]
        for i = 1, sound and math.min(#r.order, D.SOUND_MAX) or 0 do
            local ok, id = pcall(U.AddAuraSound, E[trigger], { unitToken = a.unit, spellID = r.order[i], soundFileID = sound[2], outputChannel = a.channel or "Master", throttleSeconds = 1 })
            if ok and id then
                r.sounds = r.sounds or {}
                r.sounds[#r.sounds + 1] = id
            else
                r.soundKey = "refused"   -- the client may refuse in a fight: asked again when it ends
            end
        end
    end
end

S.Sounds = setSounds

-- Our own frames: a cooldown, an item, a boss timer
local function timeBinding(fs)
    local U, C = _G.C_DurationUtil, _G.C_StringUtil
    if not (U and U.CreateDurationTextBinding and C and C.CreateSecondsFormatter) then return nil end
    local b, f, E = U.CreateDurationTextBinding(), C.CreateSecondsFormatter(), Enum
    if E.SecondsFormatterAbbreviation then f:SetDefaultAbbreviation(E.SecondsFormatterAbbreviation.OneLetter) end
    f:SetCanRoundUpLastUnit(true)
    f:SetDesiredUnitCount(1)
    b:SetToDefaults()
    b:SetFormatter(f)
    b:SetZeroDurationText("")
    b:SetExpiredText("")
    b:SetFontString(fs)
    return b, f
end

-- A length of time of ours as the client's object, one per frame.
local function span(r, from, len)
    local U = _G.C_DurationUtil
    r.span = r.span or U and U.CreateDuration and U.CreateDuration()
    if r.span then r.span:SetTimeFromStart(from, len) end
    return r.span
end

local function durationOf(r)
    if r.a.kind == "item" then
        local from, len = A.ItemCooldown(r.a.item)
        return from and span(r, from, len) or nil
    end
    return r.cast and _G.C_Spell.GetSpellCooldownDuration(r.cast, true) or nil
end

-- With the global cooldown on it (a.gcd) the swipe's end is not always that of the spell: r.real = its own cooldown ran. The client's word on it
-- counts only while its event is handled.
local function ownRuns()
    for _, r in pairs(regions) do
        if r.a.kind == "cd" and r.a.gcd and r.cast and r.built then
            local ok, i = pcall(_G.C_Spell.GetSpellCooldown or error, r.cast)
            if ok and type(i) == "table" and ns.Plain(i.isActive) == true and ns.Plain(i.isOnGCD) == false then r.real = true end
        end
    end
end

-- What a cooldown shows beside its time (F-405): the charges, how long the next one takes, the global cooldown, grey while it runs, and the colour out
-- of range or without power. What may be secret goes on unread. Returns the duration to run instead of d.
local function cooldownLook(r, d)
    local a, t, id = r.a, r.art, r.cast
    local C = _G.C_Spell
    if a.kind == "cd" and id then
        local ok, c = pcall(C.GetSpellCharges or error, id)
        if ok and type(c) == "table" and (ns.Plain(c.maxCharges) or 0) > 1 then
            t.count:SetText(c.currentCharges)
            local okI, i = pcall(C.GetSpellCooldown or error, id)
            local empty = okI and type(i) == "table" and ns.Plain(i.isActive) == true
            if not empty and ns.Plain(c.isActive) == true and C.GetSpellChargeDuration then d = C.GetSpellChargeDuration(id) or d end
        end
        if a.gcd then d = C.GetSpellCooldownDuration(id, false) or d end
        local tint = V.Tint(a, id)
        if tint then t.icon:SetVertexColor(tint[1], tint[2], tint[3]) else t.icon:SetVertexColor(R.Color(A.Look(a, "tint"))) end
    end
    if A.Look(a, "greyRun") and not A.Look(a, "grey") and t.icon.SetDesaturation then
        local own, c = durationOf(r), V.Step(0.001, 0, 1)
        if own and c and own.EvaluateRemainingDuration then t.icon:SetDesaturation(own:EvaluateRemainingDuration(c)) end
    end
    return d
end

-- Nothing runs any more: a frame used before keeps the swipe and bar of the aura it showed. Clearing may count as an end for the client: nothing
-- is said of it (r.clearing, until the next frame).
local function stopTime(r)
    if r.ran then
        r.ran, r.clearing = nil, true
        r.art.swipe:Clear()
        C_Timer.After(0, function() r.clearing = nil end)
    end
    r.art.bar:SetMinMaxValues(0, 1)
    r.art.bar:SetValue(0)
    if r.binding then
        r.binding:SetEnabled(false)
        r.art.time:SetText("")
    end
end
local function runTime(r, d)
    r.ran = true
    r.art.swipe:SetCooldownFromDurationObject(d, true)
    if R.Shape(r.a) == "bar" then
        r.art.bar:SetTimerDuration(d, Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0, direction(r.a))
    end
    if r.binding and A.Look(r.a, "time") then
        r.binding:SetDuration(d)
        r.binding:SetEnabled(true)
    end
end
V.RunFor = runTime
function V.Run(r, from, len)
    local d = span(r, from, len)
    if d then runTime(r, d) end
end

-- Ready or not decides what shows; the answer may be secret, so it goes into the alpha unread. Returns the duration.
local function readyLook(r)
    local d = durationOf(r)
    if not d then r.body:SetAlpha(0) return nil end
    local show, full = r.a.show, alphaOf(r.a)
    if show == "on" then
        r.body:SetAlphaFromBoolean(d:IsZero(), full, 0)
    elseif show == "off" then
        r.body:SetAlphaFromBoolean(d:IsZero(), 0, full)
    else
        r.body:SetAlpha(full)
    end
    return d
end

local function cooldown(r)
    local d = readyLook(r)
    if d then runTime(r, cooldownLook(r, d)) end
end

local function isTimed(a) return a.kind == "cd" or a.kind == "item" end
local function cooldowns(fn)
    for _, r in pairs(regions) do
        if isTimed(r.a) and r.built and r.live:IsShown() then fn(r) end
    end
end

local function bossTime(r)
    local c = clocks[r.a.id]
    local d = c and span(r, c.from, math.max(0.01, c.due - c.from))
    if d then runTime(r, d) end
end

-- The running cast a display of kind "cast" shows, or nil.
local function castOf(a)
    local c = ns.BossCast and ns.BossCast.Now(a.unit)
    if not c then return nil end
    if a.sign == "target" and (c.channel or not c.target) or a.sign == "free" and (c.channel or c.target) or a.sign == "channel" and not c.channel then return nil end
    return c
end
local function castLook(r, c)
    local a = r.a
    r.cast = c
    if not c then return end
    if not a.pic then r.art.icon:SetTexture(c.icon) end
    if r.art.words then
        local name, target = a.say, nil
        if not name then name = c.name end
        if a.aim and c.target then target = _G.UnitSpellTargetName(c.unit) end
        if A.There(target) then r.art.words:SetFormattedText("%s: %s", name, target) else r.art.words:SetText(name) end
    end
    local on = a.onme and type(_G.PlayerIsSpellTarget) == "function"
    -- whether it is oneself stays secret: it goes into the alpha unread
    if on then r.body:SetAlphaFromBoolean(_G.PlayerIsSpellTarget(c.unit), alphaOf(a), 0) else r.body:SetAlpha(alphaOf(a)) end
    local d = ns.BossCast.Duration(c)
    if d then runTime(r, d) else stopTime(r) end
end

local function showOwn(r, a)
    if not r.body then
        r.body = CreateFrame("Frame", nil, r.live)
        r.body:SetAllPoints(r.live)
        -- the body is hidden by its alpha, so what moves lies in a frame of its own: a blinking one would set that alpha itself
        r.inner = CreateFrame("Frame", nil, r.body)
        r.inner:SetAllPoints(r.body)
        r.art = R.Make(r.inner)
        r.binding, r.format = timeBinding(r.art.time)
        -- the client tells when the swipe ran out: ready again, looked at a moment later
        r.done = function()
            if regions[r.a.id] ~= r or not r.live:IsShown() then return end
            if V.Has(r.a) then
                V.Done(r.a)
                S.Visible(r)
                if r.a.kind == "swing" and not r.live:IsShown() then A.Alert(r.a) end
                return
            end
            if not isTimed(r.a) then return end
            cooldown(r)
            if r.a.kind ~= "cd" or not r.a.gcd or r.real then A.Alert(r.a) end
            r.real = nil
        end
        r.art.swipe:SetScript("OnCooldownDone", function()
            if r.clearing then return end
            if r.a.kind ~= "cast" then return C_Timer.After(0, r.done) end
            local c = r.cast
            C_Timer.After(0, function() ns.BossCast.Expire(c) end)
        end)
    end
    R.Place(r.art, a)
    if r.binding then
        local c = R.TimeColor(a)
        if c then r.binding:SetTextColorCurve(c.curve, c.property) else r.binding:ClearTextColorCurve() end
        r.binding:SetFormatter(R.Formatter(a) or r.format)
        r.binding:SetEnabled(false)   -- until a time runs
        r.art.time:SetText("")
    end
    -- a cooldown or an item sets its own time right after
    if not isTimed(a) then stopTime(r) end
    r.cast = a.kind == "cd" and A.CastSpell(a) or nil
    r.art.icon:SetTexture(a.pic or r.cast and A.IconOf(r.cast) or A.Icon(a))
    local n = a.kind == "item" and A.ItemCount(a.item) or nil
    r.art.count:SetText(n and tostring(n) or "")
    if a.kind == "boss" then
        r.body:SetAlpha(alphaOf(a))
        bossTime(r)
    elseif a.kind == "cast" then
        castLook(r, castOf(a))
    elseif V.Has(a) then
        r.jump, r.rang, r.fieldsOf = true, nil, nil
        V.Draw(r)
    end
end

-- "Immer": the display faint under the aura.
local function showUnder(r, a)
    if not r.under then
        r.under = CreateFrame("Frame", nil, r.live)
        r.under:SetAllPoints(r.live)
        r.underArt = R.Make(r.under)
    end
    R.Place(r.underArt, a, nil, true)
    if r.underArt.glow then r.underArt.glow:Hide() end
    if r.underArt.note then r.underArt.note:Hide() end
    r.underArt.time:Hide()
    r.under:SetAlpha(A.Look(a, "faint") / 100)
    r.underArt.icon:SetTexture(A.Icon(a))
    r.underArt.icon:SetDesaturated(true)
end

-- Places and patterns
-- Where every aura stands: its own place, or in a row after the ones before it that show too.
local function wanted(a)
    if A.Loaded(a) then return true end
    return A.Mine(a) and (moving or chosen == a.id or eyes[a.id] == true or chosenGroup ~= nil and a.group == chosenGroup)
end
-- Lines up the displays of the row g: { { id, w, h }, ... } from its place on, g.wrap in a line, the next line below it or to the right.
local function layRow(g, items)
    local wide = g.way == "right" or g.way == "left" or g.way == "midH"
    local dir = (g.way == "left" or g.way == "down" or g.way == "midV") and -1 or 1
    local per = g.wrap > 0 and g.wrap or #items
    local across, before = 0, nil
    for from = 1, #items, per do
        local line, thick = {}, 0
        for i = from, math.min(#items, from + per - 1) do
            local it = items[i]
            local len = wide and it.w or it.h
            local last = line[#line]
            local pos = last and last.pos + last.len / 2 + g.gap + len / 2 or 0
            line[#line + 1] = { id = it.id, pos = pos, len = len }
            thick = math.max(thick, wide and it.h or it.w)
        end
        if before then across = across + before / 2 + g.gap + thick / 2 end
        before = thick
        local first, last = line[1], line[#line]
        local mid = (g.way == "midH" or g.way == "midV") and (last.pos + last.len / 2 - first.len / 2) / 2 or 0
        for _, x in ipairs(line) do
            local along = dir * (x.pos - mid)
            places[x.id] = wide and { g.x + along, g.y - across, g.anchor, g.anchorTo } or { g.x + across, g.y + along, g.anchor, g.anchorTo }
        end
    end
end
local function findPlaces()
    local rows = {}
    places = {}
    for _, a in ipairs(A.List()) do
        local g = a.group and A.Group(a.group)
        if not g or g.way == "free" then
            places[a.id] = { a.x, a.y, a.anchor, a.anchorTo }
        elseif wanted(a) then
            local w, h = R.Extent(A.View(a))
            rows[g.id] = rows[g.id] or {}
            table.insert(rows[g.id], { id = a.id, w = w, h = h })
        end
    end
    for id, items in pairs(rows) do layRow(A.Group(id), items) end
end

-- What a place counts from (F-405): the screen, the mouse, the nameplate of the target, a frame. nil: there is none now, the aura is not to be seen.
local cursor, follows
local function mouse()
    if not cursor then
        cursor = CreateFrame("Frame", nil, UIParent)
        cursor:SetSize(1, 1)
        -- runs only while an aura that shows hangs on it
        follows = CreateFrame("Frame")
        follows:Hide()
        follows:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate Auras Mouse", function()
            local x, y = GetCursorPosition()
            if x == follows.x and y == follows.y then return end
            follows.x, follows.y = x, y
            local scale = UIParent:GetEffectiveScale()
            cursor:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
        end))
    end
    return cursor
end
local function followMouse()
    if not follows then return end
    local on = false
    for _, r in pairs(regions) do on = on or r.rel == cursor and r.live:IsShown() end
    if on ~= follows:IsShown() then
        follows.x = nil
        follows:SetShown(on)
    end
end
local FRAMES = { player = "PlayerFrame", target = "TargetFrame" }
local function anchorOf(p, still)
    local how = p[3]
    if not how then return UIParent end
    if how == "mouse" then return still and UIParent or mouse() end
    if how == "plate" then
        if still then return UIParent end
        local get = _G.C_NamePlate and _G.C_NamePlate.GetNamePlateForUnit
        local ok, plate = pcall(get or error, "target")
        return ok and type(plate) == "table" and plate or nil
    end
    local f = _G[FRAMES[how] or p[4] or ""]
    if type(f) == "table" and type(f.GetCenter) == "function" and type(f.GetObjectType) == "function" and not (f.IsForbidden and f:IsForbidden()) then return f end
    return UIParent
end

local function place(r)
    local p = places[r.a.id]
    if not p or r.dragging then return end
    local rel = anchorOf(p, r.cover ~= nil and r.cover:IsShown())
    r.lost = rel == nil
    if not rel or r.px == p[1] and r.py == p[2] and r.rel == rel then return end
    r.px, r.py, r.rel = p[1], p[2], rel
    r.frame:ClearAllPoints()
    -- a frame of the game or another addon may refuse
    if rel == UIParent or not pcall(r.frame.SetPoint, r.frame, "CENTER", rel, "CENTER", p[1], p[2]) then
        r.frame:ClearAllPoints()
        r.frame:SetPoint("CENTER", UIParent, "CENTER", p[1], p[2])
    end
end

-- A drag cut off (a fight, the page closed, the aura gone): the frame leaves the mouse and goes back.
local function stopDrag(r)
    if not r.dragging then return end
    r.dragging, r.px = nil, nil
    r.frame:StopMovingOrSizing()
    place(r)
end

local function centre(f)
    local x, y = f:GetCenter()
    return ns.Plain(x), ns.Plain(y)
end
-- The centre of an anchor in the screen's own units.
local function middle(f)
    local x, y = centre(f)
    if f == UIParent or not (x and y) then return x, y end
    local k = (ns.Plain(f:GetEffectiveScale()) or 1) / UIParent:GetEffectiveScale()
    return x * k, y * k
end

-- v (a centre) moved so that an edge or the centre of a display len long lies on a line another one or the screen's middle has, when one is near.
local function snapped(v, len, lines)
    local best, by = D.SNAP + 1, 0
    for _, mine in ipairs({ v, v - len / 2, v + len / 2 }) do
        for _, line in ipairs(lines) do
            if math.abs(line - mine) < best then best, by = math.abs(line - mine), line - mine end
        end
    end
    return math.floor(v + by + 0.5)
end
local function snap(r, x, y)
    local p, xs, ys = places[r.a.id], { 0 }, { 0 }
    for id, o in pairs(places) do
        local other = regions[id]
        if id ~= r.a.id and other and o[3] == p[3] and o[4] == p[4] then
            local w, h = R.Extent(other.a)
            for _, k in ipairs({ -0.5, 0, 0.5 }) do
                xs[#xs + 1] = o[1] + k * w
                ys[#ys + 1] = o[2] + k * h
            end
        end
    end
    local w, h = R.Extent(r.a)
    return snapped(x, w, xs), snapped(y, h, ys)
end

-- After a drag: how far the frame went, saved for the aura, or for its whole group (a row, or the group the page edits).
function S.Dropped(r)
    if not r.dragging then return end
    r.dragging, r.px = nil, nil
    r.frame:StopMovingOrSizing()
    local x, y = centre(r.frame)
    local id, p = r.a.id, places[r.a.id]
    local cx, cy = middle(p and anchorOf(p, true) or UIParent)
    if x and y and cx and cy and p then
        local nx, ny = math.floor(x - cx + 0.5), math.floor(y - cy + 0.5)
        local a = A.Get(id)
        local g = a and a.group and A.Group(a.group)
        if g and (g.way ~= "free" or chosenGroup == g.id) then
            A.MoveGroup(g.id, nx - math.floor(p[1] + 0.5), ny - math.floor(p[2] + 0.5))
        else
            if A.Snap() then nx, ny = snap(r, nx, ny) end
            A.Batch(function()
                A.Set(id, "x", nx)
                A.Set(id, "y", ny)
            end)
        end
    end
    place(r)
end

-- The texts of the chosen aura's pattern, each to drag: a button over the text; the text hangs on it while it moves.
local function textHandles(c, a, on)
    if not on and not c.handles then return end
    c.handles = c.handles or {}
    local t = c.art
    -- put back where the look says: the text hung on the handle while it moved, and the handle is about to hang on the text
    local function letGo(h)
        h.dragging, c.shows = nil, nil
        h:StopMovingOrSizing()
        R.Place(t, h.a, nil, "pattern")
    end
    for key, fs in pairs({ time = t.time, count = t.count, name = t.words or false, note = t.note or false }) do
        local h = c.handles[key]
        if on and fs and not h then
            h = CreateFrame("Button", nil, c)
            h:SetFrameLevel(c:GetFrameLevel() + 8)
            h:SetMovable(true)
            W.Border(h, unpack(D.EDGE))
            h:RegisterForDrag("LeftButton")
            h:SetScript("OnDragStart", function(self)
                local x, y = centre(self)
                if not (x and y) then return end
                self.dragging, self.x0, self.y0 = true, x, y
                -- off the text first: the text is about to hang on it
                self:ClearAllPoints()
                self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
                self:StartMoving()
                self.fs:ClearAllPoints()
                self.fs:SetPoint("CENTER", self, "CENTER")
            end)
            h:SetScript("OnDragStop", function(self)
                if not self.dragging then return end
                local x, y = centre(self)
                letGo(self)
                local now = A.Get(self.id)
                if now and x and y then
                    local dx, dy = math.floor(x - self.x0 + 0.5), math.floor(y - self.y0 + 0.5)
                    A.Batch(function()
                        A.SetLook(self.id, key .. "X", A.Look(now, key .. "X") + dx)
                        A.SetLook(self.id, key .. "Y", A.Look(now, key .. "Y") + dy)
                    end)
                end
                S.Refresh()
            end)
            W.Tooltip(h, L["Text"], L["Ziehen verschiebt nur diesen Text."])
            c.handles[key] = h
        end
        if h then
            local show = on and fs and fs:IsShown() and (fs:GetText() or "") ~= ""
            if h.dragging and not (show and h.id == a.id) then letGo(h) end
            h:SetShown(show and true or false)
            if show and not h.dragging then
                h.id, h.fs, h.a = a.id, fs, a
                h:SetSize(math.max(12, fs:GetStringWidth() or 0) + 4, math.max(10, fs:GetStringHeight() or 0) + 4)
                h:ClearAllPoints()
                h:SetPoint("CENTER", fs, "CENTER")
            end
        end
    end
end

-- The pattern one sees and drags
local function cover(r)
    if r.cover then return r.cover end
    local c = CreateFrame("Button", nil, r.frame)
    c:SetAllPoints(r.frame)
    c:SetFrameLevel(D.LEVEL + D.COVER)
    c:Hide()   -- shown by pattern(), which then places it
    -- a list's pattern is one of its auras in the corner of its room
    c.one = CreateFrame("Frame", nil, c)
    c.art = R.Make(c.one)
    c.edges = W.Border(c, unpack(D.EDGE))
    c.label = W.Text(c, T.FONT.text)
    c.label:SetPoint("TOP", c, "BOTTOM", 0, -2)
    c:RegisterForDrag("LeftButton")
    c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    c:SetScript("OnDragStart", function()
        r.dragging = true
        r.frame:StartMoving()
    end)
    c:SetScript("OnDragStop", function() S.Dropped(r) end)
    c:SetScript("OnClick", function(_, button)
        if button == "RightButton" then S.Move(false) else ns.Fire("AURAS_PICKED", r.a.id) end
    end)
    W.Tooltip(c, "Auras", L["Ziehen verschiebt die Aura, bei einer Reihe oder der gewählten Gruppe alle zusammen. Klicken wählt sie, ein Rechtsklick beendet das Verschieben."])
    r.cover = c
    return c
end

local function pattern(r, on)
    if not on then stopDrag(r) end
    local layer = moving and "FULLSCREEN" or LAYER[A.Look(r.a, "layer")]
    if r.layer ~= layer then
        r.layer = layer
        -- the patterns of "Verschieben" lie over the main window, or one in the middle could not be reached
        r.frame:SetFrameStrata(layer)
    end
    if not on and not r.cover then return end
    local c, a = cover(r), r.a
    if c:IsShown() ~= on then
        c:SetShown(on)
        place(r)   -- a pattern of what hangs on the mouse or a nameplate stands on the screen
    end
    if on and c.shows ~= a then
        c.shows = a
        c.one:ClearAllPoints()
        if a.kind == "list" then
            c.one:SetSize(R.Size(a))
            local tall = a.way == "up" or a.way == "down"
            local up, left = a.way == "up" or not tall and a.turn, a.way == "left" or tall and a.turn
            local corner = (up and "BOTTOM" or "TOP") .. (left and "RIGHT" or "LEFT")
            c.one:SetPoint(corner, c, corner, 0, 0)
        else
            c.one:SetAllPoints(c)
        end
        R.Place(c.art, a, nil, "pattern")
        c.art.icon:SetTexture(A.Icon(a))
        if a.off then c.art.icon:SetDesaturated(true) end
        c.art.time:SetText(a.kind == "power" and D.SAMPLE[A.Look(a, "valueAs")] or a.kind == "combo" and "3" or "12")
        if a.kind == "combo" and R.Shape(a) == "bar" then for i, f in ipairs(R.Fields(c.art, a, 5)) do f:SetMinMaxValues(i - 1, i) f:SetValue(3) end end
        c.art.count:SetText((a.kind == "buff" or a.kind == "debuff") and "2" or a.kind == "item" and tostring(A.ItemCount(a.item) or "") or "")
        c.art.bar:SetMinMaxValues(0, 1)
        c.art.bar:SetValue(a.kind == "combo" and 0 or 0.6)
        c.label:SetText(R.Shape(a) == "icon" and A.Look(a, "nameAt") == "none" and A.Title(a) or "")
    end
    textHandles(c, a, on and texts and chosen == a.id)
end

-- What shows
-- Whether unit is one the aura can be on: a debuff on a living enemy, a buff on a friend. An answer we may not read counts as yes.
local function unitFits(unit, kind)
    if unit == "player" then return true end
    if ns.Plain(UnitExists(unit)) == false then return false end
    if unit == "pet" then return true end
    if ns.Plain(UnitIsDeadOrGhost(unit)) == true then return false end
    if kind == "list" then return true end   -- the client looks for whatever is there
    if kind == "debuff" then return ns.Plain(UnitCanAttack("player", unit)) ~= false end
    return ns.Plain(UnitCanAssist("player", unit)) ~= false
end
local function shows(x)
    if x.kind == "boss" then return clocks[x.id] ~= nil end
    if V.Has(x) then return (x.fight == "always" or (x.fight == "in") == inFight) and V.Shows(x) end
    if x.kind == "cd" and x.useOnly and x.id then
        local id = A.CastSpell(x)
        if id and not V.Usable(id) then return false end
    end
    if x.kind == "item" and x.few > 0 and (A.ItemCount(x.item) or 0) >= x.few then return false end
    if x.kind == "cast" then return castOf(x) ~= nil and (x.fight == "always" or (x.fight == "in") == inFight) end
    return unitFits(x.unit, x.kind) and (x.fight == "always" or (x.fight == "in") == inFight)
end

local function visible(r)
    local a = r.a
    -- a boss timer that runs (the page's "Testen") shows itself instead of its pattern
    local on = moving or clocks[a.id] == nil and (chosen == a.id or eyes[a.id] == true or chosenGroup ~= nil and a.group == chosenGroup)
    pattern(r, on)
    -- the test of a timer that is not loaded here still shows
    local live = not on and r.built and (A.Loaded(a) or clocks[a.id] ~= nil)
    -- the conditions, and an anchor that is there
    local test = clocks[a.id] ~= nil and ns.AuraBoss ~= nil and ns.AuraBoss.Testing(a.id)
    if live and not test and (r.lost or not V.Gate(a)) then live = false end
    local now = live and shows(a) and true or false
    r.live:SetShown(now)
    if r.slot then slotOn(r.slot, live and true or false) end
    if r.rel == cursor and cursor then followMouse() end
    -- a state that begins is heard; one that already was when the aura was made or shown again is not
    if V.Rings(a) then
        if now and r.rang == false then A.Alert(a) end
        if on then r.rang = nil else r.rang = now end   -- behind its pattern nothing begins
    end
end
S.Visible = visible

-- Something the auras ids asked for changed (Gear/AuraState.lua).
local JUMPS = { PLAYER_TARGET_CHANGED = true, PLAYER_FOCUS_CHANGED = true, UNIT_PET = true, UNIT_DISPLAYPOWER = true }
local QUIET = { UNIT_POWER_FREQUENT = true, UNIT_POWER_UPDATE = true, UNIT_MAXHEALTH = true }   -- change a value, not whether it shows
V.On = function(ids, event)
    -- the client still has the nameplate while it tells that it goes
    if event == "NAME_PLATE_UNIT_REMOVED" then return C_Timer.After(0, function() V.On(ids, "gone") end) end   -- l10n-ok: a word of ours
    for id in pairs(ids) do
        local r = id ~= "event" and id ~= "unit" and regions[id]
        if r and r.built then
            if JUMPS[event] then r.jump = true end
            if places[id] and places[id][3] == "plate" then place(r) end
            if not QUIET[event] then
                visible(r)
                if r.sort == "aura" and V.HasGate(r.a) then S.Sounds(r) end
            end
            if r.live:IsShown() then
                if V.Has(r.a) then V.Draw(r) elseif isTimed(r.a) then cooldown(r) end
            end
        end
    end
end

-- The events the auras need right now, no others; unit events of the one unit only.
local listen = {}
local events = CreateFrame("Frame")
local function need(event, on, ...)
    on = on and true or false
    if (listen[event] or false) == on then return end
    listen[event] = on
    if not on then events:UnregisterEvent(event) elseif ... then events:RegisterUnitEvent(event, ...) else events:RegisterEvent(event) end
end

local safety
local function needs()
    local target, focus, pet, cd, item, timed, faint = false, false, false, false, false, false, false
    for _, r in pairs(regions) do
        local a = r.a
        if isTimed(a) then
            cd, item = true, item or a.kind == "item"
            timed = timed or a.show ~= "always"
        elseif a.kind ~= "cast" and not V.Has(a) and (a.unit == "target" or a.unit == "focus") then   -- Gear/BossCast.lua and AuraState.lua listen themselves
            target, focus = target or a.unit == "target", focus or a.unit == "focus"
            faint = faint or a.show ~= "on"
        elseif a.unit == "pet" and not V.Has(a) then pet = true end
    end
    local loaded = {}
    for _, r in pairs(regions) do if A.Loaded(r.a) then loaded[#loaded + 1] = r.a end end
    V.Need(loaded)
    local asks, zone, level = A.NeedsPlace()
    for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do need(e, zone) end
    need("PLAYER_LEVEL_UP", level)
    need("GROUP_ROSTER_UPDATE", asks)
    need("PLAYER_ROLES_ASSIGNED", asks)
    need("PLAYER_TARGET_CHANGED", target)
    need("PLAYER_FOCUS_CHANGED", focus)
    need("UNIT_FLAGS", target or focus, "target", "focus")
    need("UNIT_FACTION", target or focus, "target", "focus")
    -- a death: only for what would show on a corpse ("fehlt", "immer")
    need("UNIT_HEALTH", faint, "target", "focus")
    need("UNIT_PET", pet, "player")
    need("SPELL_UPDATE_COOLDOWN", cd)
    need("SPELL_UPDATE_CHARGES", cd)
    need("BAG_UPDATE_COOLDOWN", item)
    need("BAG_UPDATE_DELAYED", item)
    need("PLAYER_EQUIPMENT_CHANGED", item)
    -- should the client's swipe ever keep silent, ready and running are looked at again once a second
    if timed and not safety then
        safety = C_Timer.NewTicker(D.CHECK, ns.Perf.Wrap("Ticker Auras", function()
            cooldowns(function(r) if r.a.show ~= "always" then readyLook(r) end end)
        end))
    elseif not timed and safety then
        safety:Cancel()
        safety = nil
    end
end

local dead = {}   -- [unit] = whether it was at its last health event
local function unitChanged(unit, same)
    if not same then dead[unit] = nil end
    for _, g in pairs(groups) do
        if g.unit == unit then
            g.holder:SetShown(shows(g))
            -- the container hears of changed auras, not of another unit under the same name
            if not same then g.c:UpdateAllAuras() end
        end
    end
    for _, r in pairs(regions) do
        if r.a.unit == unit and (r.sort == "aura" or r.sort == "list") then
            visible(r)
            if r.gone and not same then r.gone.c:UpdateAllAuras() end
            if r.list and not same then r.list:UpdateAllAuras() end
        end
    end
end

-- A burst of cooldown events is one look, on the next frame.
local cdSoon = false
local function lookCooldowns()
    cdSoon = false
    cooldowns(cooldown)
end
local function itemsChanged()
    for _, r in pairs(regions) do
        if r.a.kind == "item" and r.built then
            local n = A.ItemCount(r.a.item)
            r.art.count:SetText(n and tostring(n) or "")
            r.art.icon:SetTexture(A.Icon(r.a))
            if r.a.few > 0 then visible(r) end
        end
    end
end
local HANDLERS = {
    PLAYER_TARGET_CHANGED = function() unitChanged("target") end,
    PLAYER_FOCUS_CHANGED = function() unitChanged("focus") end,
    UNIT_PET = function(unit) if unit == "player" then unitChanged("pet") end end,
    UNIT_HEALTH = function(unit)
        if unit ~= "target" and unit ~= "focus" then return end
        local now = ns.Plain(UnitIsDeadOrGhost(unit)) == true
        if now ~= dead[unit] then
            dead[unit] = now
            unitChanged(unit, true)
        end
    end,
    UNIT_FLAGS = function(unit) if unit == "target" or unit == "focus" then unitChanged(unit, true) end end,
}
HANDLERS.UNIT_FACTION = HANDLERS.UNIT_FLAGS
local function placeChanged()
    if not A.LookAround() then return end
    S.Apply()
    ns.Fire("AURAS_PLACE")
end
for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do HANDLERS[e] = placeChanged end
-- the client counts the new level a moment later
HANDLERS.PLAYER_LEVEL_UP = function() C_Timer.After(1, placeChanged) end
events:SetScript("OnEvent", ns.Perf.Wrap("Event Auras", function(_, event, unit)
    local fn = HANDLERS[event]
    if fn then return fn(ns.Plain(unit)) end
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then itemsChanged() end
    if event == "SPELL_UPDATE_COOLDOWN" then ownRuns() end
    if not cdSoon then
        cdSoon = true
        C_Timer.After(0, lookCooldowns)
    end
end))

-- What shows now: patterns, fight, target. Any time.
function S.Refresh()
    needs()   -- first: what began while nobody listened is asked for there
    for _, g in pairs(groups) do g.holder:SetShown(shows(g)) end
    for _, r in pairs(regions) do
        visible(r)
        if r.built and V.Has(r.a) and r.live:IsShown() then V.Draw(r) end
    end
    followMouse()
    cooldowns(cooldown)
end

-- Making and changing
local function newRegion(sort)
    local r = { sort = sort, frame = CreateFrame("Frame", nil, UIParent) }
    r.frame:SetMovable(true)
    r.frame:SetClampedToScreen(true)
    r.live = CreateFrame("Frame", nil, r.frame)
    r.live:SetAllPoints(r.frame)
    return r
end

-- An aura that is not loaded any more gives its frames back. In a fight the client's buttons cannot take another aura, so there they wait under
-- their own (kept), or walking over a border back and forth would make new ones each time.
local kept = {}
local function free(r)
    dropSlot(r)
    r.built = nil
    table.insert(spare[r.sort], r)
end
local function release(id, lock)
    local r = regions[id]
    if not r then return end
    regions[id] = nil
    stopDrag(r)
    dropSounds(r)
    r.frame:Hide()
    r.px, r.rel, r.rang, r.lost, r.real = nil, nil, nil, nil, nil
    if lock and r.built and r.sort ~= "own" then
        if r.slot then slotOn(r.slot, false) end
        kept[id] = r
    else
        free(r)
    end
end
local function takeBack(a, sort)
    local r = kept[a.id]
    if not r then return nil end
    kept[a.id] = nil
    if r.sort ~= sort then free(r) return nil end
    regions[a.id] = r
    r.frame:Show()
    return r
end

local function build(r, a, lock)
    r.a = a
    r.frame:SetSize(R.Extent(a))
    r.frame:Show()
    if r.sort == "list" then
        local spells, order = A.Spells(a)
        r.spells, r.order, r.spellKey = spells, order, table.concat(order, ",")
        showList(r, a, spells)
    elseif r.sort == "own" then
        showOwn(r, a)
    elseif r.sort == "weapon" then
        showWeapon(r, a)
        if a.show == "always" then showUnder(r, a) end
        if r.under then r.under:SetShown(a.show == "always") end
    else
        local spells, order = A.Spells(a)
        local gone = a.show == "off"
        r.spells, r.order, r.spellKey = spells, order, table.concat(order, ",")
        if gone then
            dropSlot(r)
            showGone(r, a, spells)
        else
            showSlot(r, a, spells, lock)
        end
        if a.show == "always" then showUnder(r, a) end
        if r.under then r.under:SetShown(a.show == "always") end
        if r.gone then r.gone.clip:SetShown(gone) end
    end
    r.built, r.stale = true, nil
end

-- What a changed aura needs: nothing drawn anew when only its place, group or conditions changed.
local UNDRAWN = {}
for _, k in ipairs({ "id", "x", "y", "group", "who", "owner", "role", "where", "party", "lvMin", "lvMax", "zone", "needs", "mount", "alive", "foe", "form", "stealth", "enc", "anchor", "anchorTo",
    "sound", "soundEnd", "soundMore", "soundAt", "talk", "channel", "few", "useOnly", "first", "every", "lead", "src", "long", "boss" }) do UNDRAWN[k] = true end
local function sameLook(a, b) return a == b or A.Same(a, b, UNDRAWN) end

-- Draws every aura as the list has it; one that did not change is not touched. While the client locks its buttons only new ones are
-- made, the rest waits.
function S.Apply()
    if not S.Supported() then return end
    local lock, seen = locked(), {}
    waiting = false
    -- nobody may have asked for the place until now, so its events were not listened to
    local elsewhere = A.LookAround()
    findPlaces()
    for _, a in ipairs(A.List()) do
        if wanted(a) or clocks[a.id] then
            seen[a.id] = true
            local sort = SORT[a.kind]
            local r = regions[a.id] or takeBack(a, sort)
            local loaded = A.Loaded(a)
            a = A.View(a)
            if r and r.built and not r.stale and r.loaded == loaded and sameLook(r.a, a) then
                r.a = a
            -- a button in use is locked in a fight, and a frame used before may hang on one; new ones are free
            elseif lock and sort ~= "own" and r then
                waiting = true
            else
                if r and r.sort ~= sort then
                    release(a.id, lock)
                    r = nil
                end
                r = r or not (lock and sort ~= "own") and table.remove(spare[sort]) or newRegion(sort)
                regions[a.id] = r
                r.loaded = loaded
                local ok, err = pcall(build, r, a, lock)
                if not ok then
                    r.built, r.stale = nil, nil
                    ns.ReportError(err)
                end
            end
            place(r)
            if r.built then setSounds(r) end
        end
    end
    for id in pairs(regions) do
        if not seen[id] then release(id, lock) end
    end
    if not lock then
        for id, r in pairs(kept) do
            kept[id] = nil
            free(r)
        end
    end
    S.Refresh()
    if elsewhere then ns.Fire("AURAS_PLACE") end
end

-- The patterns of all auras to drag; off again by a second call, a right click on one or a fight.
function S.Move(on)
    on = on and not locked() and S.Supported() and true or false
    if on == moving then return end
    moving = on
    S.Apply()
    ns.Fire("AURAS_MOVING", moving)
end
function S.Moving() return moving end

-- The next click on a frame with a name gives that name to fn (nil: a right click, or a fight): a sheet over everything takes the click, and
-- under it the game tells what the mouse is over.
local sheet
function S.PickFrame(fn)
    if locked() then return fn(nil) end
    if not sheet then
        sheet = CreateFrame("Button", nil, UIParent)
        sheet:SetFrameStrata("TOOLTIP")
        sheet:SetAllPoints(UIParent)
        sheet:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        sheet.label = W.Text(sheet, T.FONT.title)
        sheet.label:SetPoint("TOP", sheet, "TOP", 0, -120)
        -- the sheet takes clicks but not the mouse over it, so the game goes on telling what lies under it
        if sheet.SetMouseClickEnabled then sheet:SetMouseClickEnabled(true) end
        if sheet.SetMouseMotionEnabled then sheet:SetMouseMotionEnabled(false) end
        local function under()
            local ok, list = pcall(_G.GetMouseFoci or error)
            for _, f in ipairs(ok and type(list) == "table" and list or {}) do
                -- the frame itself or the next one around it that has a name
                for _ = 1, 12 do
                    if type(f) ~= "table" or f == UIParent or f == _G.WorldFrame or f.IsForbidden and f:IsForbidden() then break end
                    local name = ns.Plain(f:GetName())
                    if type(name) == "string" and #name <= A.LIM.frame and name:match("^[%w_]+$") and _G[name] == f then return name end
                    f = f:GetParent()
                end
            end
        end
        local function finish(name)
            local give = sheet.fn
            sheet.fn = nil
            sheet:Hide()
            if give then give(name) end
        end
        sheet.finish = finish
        sheet:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate Auras Pick", function(self, elapsed)
            self.wait = (self.wait or 0) + (elapsed or 0)
            if self.wait < 0.1 then return end
            self.wait = 0
            self.name = under()
            self.label:SetText(L["Klick auf den Rahmen, an dem die Aura hängen soll. Rechtsklick bricht ab."] .. "\n" .. (self.name or "-"))
        end))
        sheet:SetScript("OnClick", function(self, button)
            if button == "RightButton" then return finish(nil) end
            if self.name then finish(self.name) end
        end)
    end
    sheet.fn, sheet.name = fn, nil
    sheet:Show()
    return sheet
end

-- The pattern of the aura or the group the page edits (nil: none); withTexts: its texts can be dragged too.
function S.Choose(id, group, withTexts)
    if locked() then id, group = nil, nil end
    withTexts = withTexts and true or false
    if chosen == id and chosenGroup == group and texts == withTexts then return end
    chosen, chosenGroup, texts = id, group, withTexts
    S.Apply()
end
function S.Chosen() return chosen end
-- The eye of a row: that aura's pattern stays on the screen.
function S.Eye(id, on)
    if locked() then return end
    eyes[id] = on and true or nil
    S.Apply()
end
function S.HasEye(id) return eyes[id] == true end
function S.Region(id) return regions[id] end
function S.PlaceOf(id) return places[id] end

-- A boss timer shows from now on until due (its bar and swipe run from from), or, without the times, no longer.
function S.Clock(id, from, due)
    clocks[id] = from and { from = from, due = due } or nil
    local r = regions[id]
    if not r or not r.built then
        if from then S.Apply() end
        return
    end
    if from then bossTime(r) end
    visible(r)
end
function S.Listening() return listen, safety ~= nil end   -- for the tests: what costs time now

ns.Listen("AURAS_CAST", function(what, c)
    for _, r in pairs(regions) do
        if r.a.kind == "cast" and r.a.unit == c.slot and r.built then
            castLook(r, castOf(r.a))
            visible(r)
            if what == "start" and r.cast and r.live:IsShown() then A.Alert(r.a, r.cast.name) end
        end
    end
end)

ns.Listen("AURAS_CHANGED", S.Apply)
local function sameSet(a, b)
    if not a then return false end
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end
-- other spells known (a new rank, the book loaded after the login): only an aura whose numbers changed is drawn again
ns.Listen("AURAS_BOOK", function()
    local any = false
    for _, a in ipairs(A.List()) do any = any or a.needs ~= nil end
    for _, r in pairs(regions) do
        if r.a.kind == "cd" then r.stale = r.cast ~= A.CastSpell(r.a) or nil elseif r.sort == "aura" or r.sort == "list" and r.a.more then r.stale = not sameSet(r.spells, (A.Spells(r.a))) or nil end
        -- the range of a spell's state is watched by the number the book gives
        any = any or r.stale or r.a.kind == "spell"
    end
    if any then S.Apply() end
end)
ns.OnEvent("PLAYER_LOGIN", function()
    A.LookAround()
    S.Apply()
end)
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    inFight = InCombatLockdown()
    A.LookAround()
    S.Apply()
    ns.Fire("AURAS_PLACE")
end)
ns.OnEvent("PLAYER_REGEN_DISABLED", function()
    inFight = true
    if sheet and sheet:IsShown() then sheet.finish(nil) end
    if next(regions) == nil then return end
    local was = moving
    local any = was or chosen or chosenGroup or next(eyes) ~= nil
    moving, chosen, chosenGroup, texts, eyes = false, nil, nil, false, {}
    -- with the patterns gone a row closes up again
    if any then S.Apply() else S.Refresh() end
    for _, r in pairs(regions) do if r.built then setSounds(r) end end
    if was then ns.Fire("AURAS_MOVING", false) end
end)
local function sounds()
    for _, r in pairs(regions) do if r.built then setSounds(r) end end
end
local function after()
    inFight = InCombatLockdown()
    if waiting then S.Apply() elseif next(regions) ~= nil then S.Refresh() end
    sounds()
end
ns.OnEvent("PLAYER_REGEN_ENABLED", function()
    after()
    ns.Fire("AURAS_FREE")
end)
ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
    if locked() then return end
    if not waiting then return sounds() end
    after()
    ns.Fire("AURAS_FREE")
end)
end)
