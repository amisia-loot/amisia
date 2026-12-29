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
-- What the client locks while auras are secret (its buttons) is changed after the fight (S.Waiting); our own frames go any time.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local A, R = ns.Auras, ns.AuraArt
local D = T.AURAS

local S = {}
ns.AuraShow = S

local regions = {}   -- by aura id
-- frames of auras that are gone or not loaded, used again (the client frees none), by the parts they have
local spare = { own = {}, aura = {}, weapon = {} }
local SORT = { cd = "own", item = "own", boss = "own", cast = "own", buff = "aura", debuff = "aura", weapon = "weapon" }
local groups = {}    -- the shared containers: { unit, kind, fight, holder, c, n = slots made, free = { slot, ... } }
local places = {}    -- [aura id] = { x, y } from the screen's centre (a row's auras stand where the row puts them)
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

local function remaining() return Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1 end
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
    local sign = ("%d %s %s"):format(A.Look(a, "warn"), A.Look(a, "warnColor"), A.Look(a, "textColor"))
    if s.timeSign == sign then return end
    s.timeSign = sign
    local c = R.TimeColor(a)
    s.button:SetDurationText(s.art.time, c and { textColor = c } or nil)
end

-- Fills a button the client just made (it locks it right after: all of it is set here).
local function dress(s, b, a)
    b:EnableMouse(false)
    b:SetAlpha(alphaOf(a))
    local t = R.Make(b)
    t.swipe:SetReverse(true)
    s.button, s.art = b, t
    R.Place(t, a, b)
    b:SetIcon(t.icon)
    b:SetDurationCooldown(t.swipe)
    timeText(s, a)
    b:SetApplicationCount(t.count)
    b:SetSpellName(t.name)
    b:SetDurationBar(t.bar, { direction = remaining() })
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
        s.button:SetAlpha(alphaOf(a))
        R.Place(s.art, a, s.button)
        timeText(s, a)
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
        h.button:SetAlpha(alphaOf(a))
        R.Place(h.art, a, h.button)
        timeText(h, a)
        h.c:SetItemEnchantmentLayout({})
    end
    for k, o in pairs(r.hands) do (o.clip or o.c):SetShown(k == key) end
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
    local on = A.Loaded(a) and (a.fight == "always" or (a.fight == "in") == inFight) and (a.sound ~= "none" or a.soundEnd ~= "none")
    local key = on and table.concat({ a.unit, a.sound, a.soundEnd, r.spellKey }, " ") or nil
    if r.soundKey == key then return end
    dropSounds(r)
    if not on then return end
    r.soundKey = key
    for trigger, name in pairs({ Added = a.sound, Removed = a.soundEnd }) do
        local sound = A.SOUNDS[name]
        for i = 1, sound and math.min(#r.order, D.SOUND_MAX) or 0 do
            local ok, id = pcall(U.AddAuraSound, E[trigger], { unitToken = a.unit, spellID = r.order[i], soundFileID = sound[2], outputChannel = "Master", throttleSeconds = 1 })
            if ok and id then
                r.sounds = r.sounds or {}
                r.sounds[#r.sounds + 1] = id
            else
                r.soundKey = "refused"   -- the client may refuse in a fight: asked again when it ends
            end
        end
    end
end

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
    return b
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

local function runTime(r, d)
    r.art.swipe:SetCooldownFromDurationObject(d, true)
    if R.Shape(r.a) == "bar" then
        r.art.bar:SetTimerDuration(d, Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0, remaining())
    end
    if r.binding and A.Look(r.a, "time") then
        r.binding:SetDuration(d)
        r.binding:SetEnabled(true)
    end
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
    if d then runTime(r, d) end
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
    r.art.icon:SetTexture(c.icon)
    if r.art.words then
        local target = a.aim and c.target and _G.UnitSpellTargetName(c.unit) or nil
        local name = a.say or c.name
        r.art.words:SetText(target and ("%s: %s"):format(name, target) or name)
    end
    local on = a.onme and type(_G.PlayerIsSpellTarget) == "function"
    -- whether it is oneself stays secret: it goes into the alpha unread
    if on then r.body:SetAlphaFromBoolean(_G.PlayerIsSpellTarget(c.unit), alphaOf(a), 0) else r.body:SetAlpha(alphaOf(a)) end
    local d = ns.BossCast.Duration(c)
    if d then runTime(r, d) end
end

local function showOwn(r, a)
    if not r.body then
        r.body = CreateFrame("Frame", nil, r.live)
        r.body:SetAllPoints(r.live)
        r.art = R.Make(r.body)
        r.binding = timeBinding(r.art.time)
        -- the client tells when the swipe ran out: ready again, looked at a moment later
        r.done = function()
            if not isTimed(r.a) or regions[r.a.id] ~= r or not r.live:IsShown() then return end
            cooldown(r)
            A.PlaySound(r.a.sound)
        end
        r.art.swipe:SetScript("OnCooldownDone", function()
            if r.a.kind ~= "cast" then return C_Timer.After(0, r.done) end
            local c = r.cast
            C_Timer.After(0, function() ns.BossCast.Expire(c) end)
        end)
    end
    R.Place(r.art, a)
    if r.binding then
        local c = R.TimeColor(a)
        if c then r.binding:SetTextColorCurve(c.curve, c.property) else r.binding:ClearTextColorCurve() end
    end
    r.cast = a.kind == "cd" and A.CastSpell(a) or nil
    r.art.icon:SetTexture(r.cast and A.IconOf(r.cast) or A.Icon(a))
    local n = a.kind == "item" and A.ItemCount(a.item) or nil
    r.art.count:SetText(n and tostring(n) or "")
    if a.kind == "boss" then
        r.body:SetAlpha(alphaOf(a))
        bossTime(r)
    elseif a.kind == "cast" then
        castLook(r, castOf(a))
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
local function findPlaces()
    local at = {}
    places = {}
    for _, a in ipairs(A.List()) do
        local g = a.group and A.Group(a.group)
        if not g or g.way == "free" then
            places[a.id] = { a.x, a.y }
        elseif wanted(a) then
            local w, h = R.Size(a)
            local len = (g.way == "left" or g.way == "right") and w or h
            local last = at[g.id]
            local pos = last and last[1] + last[2] / 2 + g.gap + len / 2 or 0
            at[g.id] = { pos, len }
            local sx, sy = g.way == "right" and 1 or g.way == "left" and -1 or 0, g.way == "up" and 1 or g.way == "down" and -1 or 0
            places[a.id] = { g.x + sx * pos, g.y + sy * pos }
        end
    end
end

local function place(r)
    local p = places[r.a.id]
    if not p or r.dragging or r.px == p[1] and r.py == p[2] then return end
    r.px, r.py = p[1], p[2]
    r.frame:ClearAllPoints()
    r.frame:SetPoint("CENTER", UIParent, "CENTER", p[1], p[2])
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

-- After a drag: how far the frame went, saved for the aura, or for its whole group (a row, or the group the page edits).
function S.Dropped(r)
    if not r.dragging then return end
    r.dragging, r.px = nil, nil
    r.frame:StopMovingOrSizing()
    local x, y = centre(r.frame)
    local cx, cy = centre(UIParent)
    local id, p = r.a.id, places[r.a.id]
    if x and y and cx and cy and p then
        local nx, ny = math.floor(x - cx + 0.5), math.floor(y - cy + 0.5)
        local a = A.Get(id)
        local g = a and a.group and A.Group(a.group)
        if g and (g.way ~= "free" or chosenGroup == g.id) then
            A.MoveGroup(g.id, nx - math.floor(p[1] + 0.5), ny - math.floor(p[2] + 0.5))
        else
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
        R.Place(t, h.a, nil, true)
    end
    for key, fs in pairs({ time = t.time, count = t.count, name = t.words or false }) do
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
    c.art = R.Make(c)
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
    c:SetShown(on)
    if on and c.shows ~= a then
        c.shows = a
        R.Place(c.art, a, nil, true)
        c.art.icon:SetTexture(A.Icon(a))
        if a.off then c.art.icon:SetDesaturated(true) end
        c.art.time:SetText("12")
        c.art.count:SetText((a.kind == "buff" or a.kind == "debuff") and "2" or a.kind == "item" and tostring(A.ItemCount(a.item) or "") or "")
        c.art.bar:SetMinMaxValues(0, 1)
        c.art.bar:SetValue(0.6)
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
    if kind == "debuff" then return ns.Plain(UnitCanAttack("player", unit)) ~= false end
    return ns.Plain(UnitCanAssist("player", unit)) ~= false
end
local function shows(x)
    if x.kind == "boss" then return clocks[x.id] ~= nil end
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
    r.live:SetShown(live and shows(a) and true or false)
    if r.slot then slotOn(r.slot, live and true or false) end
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
        elseif a.kind ~= "cast" and (a.unit == "target" or a.unit == "focus") then   -- for a cast Gear/BossCast.lua listens
            target, focus = target or a.unit == "target", focus or a.unit == "focus"
            faint = faint or a.show ~= "on"
        elseif a.unit == "pet" then pet = true end
    end
    local asks = A.NeedsPlace()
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

local function unitChanged(unit, same)
    for _, g in pairs(groups) do
        if g.unit == unit then
            g.holder:SetShown(shows(g))
            -- the container hears of changed auras, not of another unit under the same name
            if not same then g.c:UpdateAllAuras() end
        end
    end
    for _, r in pairs(regions) do
        if r.a.unit == unit and r.sort == "aura" then
            visible(r)
            if r.gone and not same then r.gone.c:UpdateAllAuras() end
        end
    end
end

-- A burst of cooldown events is one look, on the next frame.
local cdSoon, dead = false, {}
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
HANDLERS.GROUP_ROSTER_UPDATE, HANDLERS.PLAYER_ROLES_ASSIGNED = placeChanged, placeChanged
events:SetScript("OnEvent", ns.Perf.Wrap("Event Auras", function(_, event, unit)
    local fn = HANDLERS[event]
    if fn then return fn(ns.Plain(unit)) end
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then itemsChanged() end
    if not cdSoon then
        cdSoon = true
        C_Timer.After(0, lookCooldowns)
    end
end))

-- What shows now: patterns, fight, target. Any time.
function S.Refresh()
    for _, g in pairs(groups) do g.holder:SetShown(shows(g)) end
    for _, r in pairs(regions) do visible(r) end
    cooldowns(cooldown)
    needs()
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

local function release(id)
    local r = regions[id]
    if not r then return end
    regions[id] = nil
    stopDrag(r)
    dropSlot(r)
    dropSounds(r)
    r.frame:Hide()
    r.built, r.px = nil, nil
    table.insert(spare[r.sort], r)
end

local function build(r, a, lock)
    r.a = a
    r.frame:SetSize(R.Size(a))
    r.frame:Show()
    if r.sort == "own" then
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
local DRAWN = { "kind", "spell", "unit", "show", "mine", "look", "size", "width", "say", "onme", "aim", "sign", "item", "hand", "fight", "off" }
local function sameLook(a, b)
    if a == b then return true end
    for _, k in ipairs(DRAWN) do if a[k] ~= b[k] then return false end end
    if table.concat(a.more or {}, ",") ~= table.concat(b.more or {}, ",") then return false end
    for key in pairs(A.STYLE) do if A.Look(a, key) ~= A.Look(b, key) then return false end end
    return true
end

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
            local r, sort = regions[a.id], SORT[a.kind]
            local loaded = A.Loaded(a)
            if r and r.built and not r.stale and r.loaded == loaded and sameLook(r.a, a) then
                r.a = a
            -- a button in use is locked in a fight, and a frame used before may hang on one; new ones are free
            elseif lock and sort ~= "own" and r then
                waiting = true
            else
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
        if not seen[id] then release(id) end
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
            if what == "start" and r.cast and r.live:IsShown() then A.PlaySound(r.a.sound) end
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
    for _, r in pairs(regions) do
        if r.a.kind == "cd" then r.stale = r.cast ~= A.CastSpell(r.a) or nil elseif r.sort == "aura" then r.stale = not sameSet(r.spells, (A.Spells(r.a))) or nil end
        any = any or r.stale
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
