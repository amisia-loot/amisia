-- The own auras on the screen (F-393, D-300). Auras and cooldowns are secret in a fight, so nothing here reads or compares one: the
-- client's own aura container (CustomAuraContainerTemplate) finds the spell by its numbers and fills the icon, time, stacks and bar we
-- hand it; a cooldown's duration object goes straight into the client's swipe, bar and time text.
-- Light: auras of the same unit and the same "when" share one container (a slot each), so a changed buff is looked through once, not once
-- per aura. No OnUpdate; an event is listened to only while an aura needs it; the end of a cooldown comes from the client's swipe.
-- "Fehlt" (show = "off"): a container of its own is SIZE wide while the aura is there and one pixel wide without it. The icon hangs on
-- its right edge inside a clipping window, so the aura pushes the icon out of the window; we never learn which of the two it is.
-- What the client locks while auras are secret (its buttons) is changed after the fight (S.Waiting); our own frames go any time.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local A = ns.Auras
local D = T.AURAS

local S = {}
ns.AuraShow = S

local regions = {}   -- by aura id
local spare = { [true] = {}, [false] = {} }   -- frames of deleted auras, used again (the client frees none); a cooldown's (true) has other parts
local groups = {}    -- the shared containers: { unit, kind, fight, holder, c, n = slots made, free = { slot, ... } }
local moving, chosen = false, nil   -- the patterns of all auras, or of the one the page edits
local inFight, waiting = false, false

local GONE = "gone"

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

-- "Fehlt" has no time to run down: always an icon.
function S.Look(a) return a.kind ~= "cd" and a.show == "off" and "icon" or a.look end
function S.Size(a)
    if S.Look(a) == "bar" then return math.max(a.width, a.size * 2), a.size end
    return a.size, a.size
end

function S.Color(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end
local color = S.Color

-- The looks of one display
-- The parts on p: icon with swipe, bar with name, time and stacks. Border and glow are made by the first aura that has one.
local function makeArt(p)
    local t = { p = p }
    t.icon = p:CreateTexture(nil, "ARTWORK")
    t.swipe = CreateFrame("Cooldown", nil, p, "CooldownFrameTemplate")
    t.swipe:ClearAllPoints()
    t.swipe:SetAllPoints(t.icon)
    t.swipe:SetHideCountdownNumbers(true)
    t.swipe:SetDrawEdge(false)
    t.swipe:SetDrawBling(false)
    t.bar = CreateFrame("StatusBar", nil, p)
    -- once, before the client gets the bar; another look later changes the texture itself (the client may refuse the bar's own call then)
    t.bar:SetStatusBarTexture(D.BARS.classic)
    t.fill = t.bar:GetStatusBarTexture()
    t.back = t.bar:CreateTexture(nil, "BACKGROUND")
    t.back:SetAllPoints()
    t.name = t.bar:CreateFontString(nil, "OVERLAY", T.FONT.text)
    t.name:SetJustifyH("LEFT")
    t.name:SetWordWrap(false)
    t.over = CreateFrame("Frame", nil, p)
    t.over:SetAllPoints(p)
    t.over:SetFrameLevel(t.swipe:GetFrameLevel() + 3)
    t.time = t.over:CreateFontString(nil, "OVERLAY", T.FONT.text)
    t.count = t.over:CreateFontString(nil, "OVERLAY", T.FONT.text)
    return t
end

local function styleText(fs, a, px, on)
    fs:SetFont(T.LOOTTOAST.FONTS[A.Look(a, "font")] or T.LOOTTOAST.FONTS.friz,
        math.max(D.FONT_MIN, math.floor(px * A.Look(a, "text") / 100 + 0.5)), D.OUTLINE[A.Look(a, "outline")])
    local off = D.SHADOW[A.Look(a, "shadow")]
    fs:SetShadowOffset(off, -off)
    fs:SetShadowColor(0, 0, 0, off > 0 and 1 or 0)
    fs:SetTextColor(color(A.Look(a, "textColor")))
    fs:SetShown(on)
end

-- the ends of the upper, lower, left and right line on the display
local SIDES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }

local function styleBorder(t, a)
    local px = A.Look(a, "border")
    if px == 0 and not t.edges then return end
    if not t.edges then
        t.edges = {}
        for i = 1, 4 do t.edges[i] = t.over:CreateTexture(nil, "BORDER") end
    end
    local r, g, b = color(A.Look(a, "borderColor"))
    for i, e in ipairs(t.edges) do
        e:SetShown(px > 0)
        if px > 0 then
            e:SetColorTexture(r, g, b, 1)
            e:ClearAllPoints()
            -- outside the display: the upper and lower one over the corners too
            if i <= 2 then
                e:SetHeight(px)
                e:SetPoint(i == 1 and "BOTTOMLEFT" or "TOPLEFT", t.p, SIDES[i][1], -px, 0)
                e:SetPoint(i == 1 and "BOTTOMRIGHT" or "TOPRIGHT", t.p, SIDES[i][2], px, 0)
            else
                e:SetWidth(px)
                e:SetPoint(i == 3 and "TOPRIGHT" or "TOPLEFT", t.p, SIDES[i][1], 0, 0)
                e:SetPoint(i == 3 and "BOTTOMRIGHT" or "BOTTOMLEFT", t.p, SIDES[i][2], 0, 0)
            end
        end
    end
end

-- The glow: the client's own animation runs it, no script. button: the client's aura button plays it when the aura comes.
local function styleGlow(t, a, button)
    local how = A.Look(a, "glow")
    if how == "none" and not t.glow then return end
    if not t.glow then
        t.glow = CreateFrame("Frame", nil, t.p)
        t.glow:SetFrameLevel(t.over:GetFrameLevel() + 1)
        t.glow.tex = t.glow:CreateTexture(nil, "OVERLAY")
        t.glow.tex:SetAllPoints()
        t.glow.tex:SetTexture(D.GLOW_TEX)
        t.glow.tex:SetBlendMode("ADD")
        local g = t.glow:CreateAnimationGroup()
        g:SetLooping("BOUNCE")
        local fade = g:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0.2)
        fade:SetDuration(D.PULSE)
        t.pulse = g
        -- on our own frames: the client may stop a hidden animation; its aura buttons start theirs themselves
        if not button then t.glow:SetScript("OnShow", function() if t.pulsing then g:Play() end end) end
    end
    local out = math.max(2, a.size * D.GLOW) + A.Look(a, "border")
    t.glow:ClearAllPoints()
    t.glow:SetPoint("TOPLEFT", t.p, "TOPLEFT", -out, out)
    t.glow:SetPoint("BOTTOMRIGHT", t.p, "BOTTOMRIGHT", out, -out)
    t.glow.tex:SetVertexColor(color(A.Look(a, "glowColor")))
    t.glow:SetShown(how ~= "none")
    local pulse = how == "pulse"
    if t.pulsing ~= pulse then
        t.pulsing = pulse
        if button and pulse then button:AddAuraShownAnimation(t.pulse) elseif button then button:RemoveAuraShownAnimation(t.pulse) end
        if pulse then t.pulse:Play() else t.pulse:Stop() end
    end
end

local TIME_AT = { center = { "CENTER", "CENTER", 0, 0 }, top = { "TOP", "TOP", 0, -1 }, bottom = { "BOTTOM", "BOTTOM", 0, 1 },
    above = { "BOTTOM", "TOP", 0, 2 }, below = { "TOP", "BOTTOM", 0, -2 } }

local function placeArt(t, a, button)
    local p, h = t.p, a.size
    local bar, side = S.Look(a) == "bar", A.Look(a, "barIcon")
    local icon = not bar or side ~= "none"
    local zoom = A.Look(a, "zoom") / 100
    t.icon:ClearAllPoints()
    t.icon:SetSize(h, h)
    t.icon:SetPoint(bar and side == "right" and "RIGHT" or "LEFT", p, bar and side == "right" and "RIGHT" or "LEFT", 0, 0)
    t.icon:SetTexCoord(zoom, 1 - zoom, zoom, 1 - zoom)
    t.icon:SetShown(icon)
    -- hidden by the alpha: whether the swipe shows is the client's
    t.swipe:SetAlpha(not bar and A.Look(a, "swipe") and 1 or 0)
    t.count:ClearAllPoints()
    t.count:SetPoint("BOTTOMRIGHT", icon and t.icon or p, "BOTTOMRIGHT", -1, 1)
    styleText(t.count, a, h * (bar and D.BAR_COUNT or D.COUNT), A.Look(a, "count") and icon)
    t.time:ClearAllPoints()
    t.bar:SetShown(bar)
    if bar then
        local left, right = icon and side == "left" and h + 1 or 0, icon and side == "right" and h + 1 or 0
        t.bar:ClearAllPoints()
        t.bar:SetPoint("TOPLEFT", p, "TOPLEFT", left, 0)
        t.bar:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -right, 0)
        t.fill:SetTexture(D.BARS[A.Look(a, "barTex")])
        t.bar:SetStatusBarColor(color(A.Look(a, "barColor") or D.COLOR[a.kind]))
        t.bar:SetReverseFill(A.Look(a, "barTurn"))
        t.back:SetColorTexture(0, 0, 0, A.Look(a, "barBack") / 100)
        local time = A.Look(a, "time")
        t.name:ClearAllPoints()
        t.name:SetPoint("LEFT", t.bar, "LEFT", D.PAD, 0)
        t.name:SetPoint("RIGHT", t.bar, "RIGHT", -(time and h * D.BAR_TEXT * D.TIME_W * A.Look(a, "text") / 100 or 0) - D.PAD, 0)
        styleText(t.name, a, h * D.BAR_TEXT, A.Look(a, "name"))
        t.time:SetPoint("RIGHT", p, "RIGHT", -right - D.PAD, 0)
        styleText(t.time, a, h * D.BAR_TEXT, time)
    else
        local at = TIME_AT[A.Look(a, "timeAt")]
        t.time:SetPoint(at[1], t.icon, at[2], at[3], at[4])
        styleText(t.time, a, h * D.TIME, A.Look(a, "time"))
    end
    styleBorder(t, a)
    styleGlow(t, a, button)
end

-- The client's containers
local function filterOf(a) return (a.kind == "buff" and "HELPFUL" or "HARMFUL") .. (a.mine and "|PLAYER" or "") end

local function container(parent, unit)
    local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    if c.SetEditModePreviewEnabled then c:SetEditModePreviewEnabled(false) end
    c:SetUnit(unit)
    return c
end

local function groupOf(a)
    local key = a.unit .. "/" .. a.kind .. "/" .. a.fight
    local g = groups[key]
    if not g then
        g = { unit = a.unit, kind = a.kind, fight = a.fight, n = 0, free = {} }
        g.holder = CreateFrame("Frame", nil, UIParent)
        g.holder:SetFrameLevel(D.LEVEL)
        g.holder:SetSize(1, 1)
        g.holder:SetPoint("CENTER")
        g.c = container(g.holder, a.unit)
        g.c:SetAllPoints(g.holder)
        groups[key] = g
    end
    return g
end

local function dropSlot(r)
    local s = r.slot
    if not s then return end
    r.slot = nil
    s.g.c:SetAuraSlotEnabled(s.key, false)
    s.on = false
    s.g.free[#s.g.free + 1] = s
end

local function slotOn(s, on)
    if s.on == on then return end
    s.on = on
    s.g.c:SetAuraSlotEnabled(s.key, on)
end

-- The aura while it is there: a slot of the group's container, its button over the aura's own frame.
local function showSlot(r, a, spells, lock)
    local g = groupOf(a)
    if r.slot and r.slot.g ~= g then dropSlot(r) end
    local s = r.slot or not lock and table.remove(g.free) or nil
    if s then
        s.button:ClearAllPoints()
        s.button:SetAllPoints(r.frame)
        s.button:SetAlpha(A.Look(a, "alpha") / 100)
        placeArt(s.art, a, s.button)
        g.c:SetAuraSlotFilterString(s.key, filterOf(a))
        g.c:SetAuraSlotCandidateFilters(s.key, { includeSpellIDs = spells })
    else
        g.n = g.n + 1
        s = { g = g, key = "s" .. g.n, on = true }
        g.c:AddAuraSlot(s.key, filterOf(a), { candidateFilters = { includeSpellIDs = spells }, initializeFrame = function(b)
            -- the client locks the button right after this: all of it is set here
            b:SetAllPoints(r.frame)
            b:EnableMouse(false)
            b:SetAlpha(A.Look(a, "alpha") / 100)
            local t = makeArt(b)
            t.swipe:SetReverse(true)
            s.button, s.art = b, t
            placeArt(t, a, b)
            b:SetIcon(t.icon)
            b:SetDurationCooldown(t.swipe)
            b:SetDurationText(t.time)
            b:SetApplicationCount(t.count)
            b:SetSpellName(t.name)
            b:SetDurationBar(t.bar, { direction = Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1 })
        end })
        -- the client reports an error in there by itself and goes on
        if not s.art then error("the aura button was not made") end   -- l10n-ok: for the error log
    end
    r.slot = s
end

-- The icon while the aura is not there (see the head). The window leaves room for a border and glow.
local function showGone(r, a, spells)
    local layout = { elementWidth = a.size + 2 * D.ROOM + D.PUSH, elementHeight = 1 }
    if not r.gone then
        local clip = CreateFrame("Frame", nil, r.live)
        clip:SetPoint("TOPLEFT", r.live, "TOPLEFT", -D.ROOM, D.ROOM)
        clip:SetPoint("BOTTOMRIGHT", r.live, "BOTTOMRIGHT", D.ROOM, -D.ROOM)
        clip:SetClipsChildren(true)
        local c = container(clip, a.unit)
        c:SetPoint("TOPLEFT", clip, "TOPLEFT", -1, 0)   -- one pixel wide when empty: its right edge is the window's left one
        c:SetAlpha(0)
        c:AddAuraGroup(GONE, filterOf(a), { maxFrameCount = 1, candidateFilters = { includeSpellIDs = spells }, layout = layout,
            initializeFrame = function(b)
                b:SetSize(1, 1)
                b:EnableMouse(false)
            end })
        -- only a frame of this template may hang on a container that resizes itself
        local h = CreateFrame("Frame", nil, clip, "DisableUntrustedLayoutScriptsTemplate")
        h:SetPoint("TOPLEFT", c, "TOPRIGHT", D.ROOM, -D.ROOM)
        h.art = makeArt(h)
        r.goneClip, r.gone, r.goneIcon = clip, c, h
    else
        r.gone:SetUnit(a.unit)
        r.gone:SetAuraGroupFilterString(GONE, filterOf(a))
        r.gone:SetAuraGroupCandidateFilters(GONE, { includeSpellIDs = spells })
        r.gone:SetAuraGroupLayout(GONE, layout)
    end
    r.goneIcon:SetSize(a.size, a.size)
    placeArt(r.goneIcon.art, a)
    r.goneIcon.art.icon:SetTexture(A.IconOf(a.spell))
end

-- A cooldown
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

-- Ready or not decides what shows; the answer may be secret, so it goes into the alpha unread. Returns the duration.
local function readyLook(r)
    local d = r.cast and _G.C_Spell.GetSpellCooldownDuration(r.cast, true) or nil
    if not d then r.body:SetAlpha(0) return nil end
    local show, full = r.a.show, A.Look(r.a, "alpha") / 100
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
    if not d then return end
    r.art.swipe:SetCooldownFromDurationObject(d, true)
    if S.Look(r.a) == "bar" then
        r.art.bar:SetTimerDuration(d, Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0,
            Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1)
    end
    if r.binding and A.Look(r.a, "time") then
        r.binding:SetDuration(d)
        r.binding:SetEnabled(true)
    end
end

local function cooldowns(fn)
    for _, r in pairs(regions) do
        if r.cd and r.built and r.live:IsShown() then fn(r) end
    end
end

local function showCooldown(r, a)
    if not r.body then
        r.body = CreateFrame("Frame", nil, r.live)
        r.body:SetAllPoints(r.live)
        r.art = makeArt(r.body)
        r.binding = timeBinding(r.art.time)
        -- the client tells when the swipe ran out: ready again, looked at a moment later
        r.done = function() if regions[r.a.id] == r and r.live:IsShown() then cooldown(r) end end
        r.art.swipe:SetScript("OnCooldownDone", function() C_Timer.After(0, r.done) end)
    end
    placeArt(r.art, a)
    r.cast = A.CastSpell(a)
    r.art.icon:SetTexture(A.IconOf(r.cast or a.spell))
    r.art.name:SetText(A.NameOf(a.spell))
end

-- "Immer": the display faint under the aura.
local function showUnder(r, a)
    if not r.under then
        r.under = CreateFrame("Frame", nil, r.live)
        r.under:SetAllPoints(r.live)
        r.underArt = makeArt(r.under)
    end
    placeArt(r.underArt, a)
    if r.underArt.glow then r.underArt.glow:Hide() end
    r.under:SetAlpha(A.Look(a, "faint") / 100)
    r.underArt.icon:SetTexture(A.IconOf(a.spell))
    r.underArt.icon:SetDesaturated(true)
    r.underArt.name:SetText(A.NameOf(a.spell))
end

-- The pattern one sees and drags while moving
local function cover(r)
    if r.cover then return r.cover end
    local c = CreateFrame("Button", nil, r.frame)
    c:SetAllPoints(r.frame)
    c:SetFrameLevel(D.LEVEL + D.COVER)
    c.art = makeArt(c)
    c.edges = W.Border(c, unpack(D.EDGE))
    c.label = W.Text(c, T.FONT.text)
    c.label:SetPoint("TOP", c, "BOTTOM", 0, -2)
    c:RegisterForDrag("LeftButton")
    c:RegisterForClicks("RightButtonUp")
    c:SetScript("OnDragStart", function()
        r.dragging = true
        r.frame:StartMoving()
    end)
    c:SetScript("OnDragStop", function() S.Dropped(r) end)
    c:SetScript("OnClick", function() S.Move(false) end)
    W.Tooltip(c, "Auras", L["Ziehen verschiebt die Aura, ein Rechtsklick beendet das Verschieben."])
    r.cover = c
    return c
end

-- a: the aura as the list has it now (a change that waits for the end of a fight is not in r.a yet)
local function place(r, a)
    a = a or r.a
    r.frame:ClearAllPoints()
    r.frame:SetPoint("CENTER", UIParent, "CENTER", a.x, a.y)
end

-- A drag cut off (a fight, the page closed, the aura deleted): the frame leaves the mouse and goes back.
local function stopDrag(r)
    if not r.dragging then return end
    r.dragging = nil
    r.frame:StopMovingOrSizing()
    place(r)
end

-- After a drag: the new place from the screen's centre, saved.
function S.Dropped(r)
    if not r.dragging then return end
    r.dragging = nil
    r.frame:StopMovingOrSizing()
    local x, y = r.frame:GetCenter()
    local cx, cy = UIParent:GetCenter()
    x, y, cx, cy = ns.Plain(x), ns.Plain(y), ns.Plain(cx), ns.Plain(cy)
    if not (x and y and cx and cy) then return place(r) end
    x, y = math.floor(x - cx + 0.5), math.floor(y - cy + 0.5)
    local id = r.a.id
    A.Set(id, "x", x)
    A.Set(id, "y", y)
    place(r, A.Get(id))
end

-- What shows
-- Whether unit is one the aura can be on: a debuff on a living enemy, a buff on a friend. An answer we may not read counts as yes.
local function unitFits(unit, kind)
    if unit == "player" then return true end
    if ns.Plain(UnitExists(unit)) == false then return false end
    if unit ~= "target" then return true end
    if ns.Plain(UnitIsDeadOrGhost("target")) == true then return false end
    if kind == "debuff" then return ns.Plain(UnitCanAttack("player", "target")) ~= false end
    return ns.Plain(UnitCanAssist("player", "target")) ~= false
end
local function shows(x) return unitFits(x.unit, x.kind) and (x.fight == "always" or (x.fight == "in") == inFight) end

local function pattern(r, on)
    if not on and not r.cover then return end
    if not on then stopDrag(r) end
    local c, a = cover(r), r.a
    c:SetShown(on)
    -- the patterns of "Verschieben" lie over the main window, or one in the middle could not be reached
    r.frame:SetFrameStrata(moving and "FULLSCREEN" or "MEDIUM")
    if not on or c.shows == a then return end
    c.shows = a
    placeArt(c.art, a)
    c.art.icon:SetTexture(A.IconOf(a.spell))
    c.art.icon:SetDesaturated(a.off == true)
    c.art.name:SetText(A.NameOf(a.spell))
    c.art.time:SetText("12")
    c.art.count:SetText(a.kind ~= "cd" and "2" or "")
    c.art.bar:SetMinMaxValues(0, 1)
    c.art.bar:SetValue(0.6)
    c.label:SetText(S.Look(a) == "bar" and "" or A.NameOf(a.spell))
end

local function visible(r)
    local a = r.a
    local on = moving or chosen == a.id
    pattern(r, on)
    local live = not on and r.built and not a.off
    r.live:SetShown(live and shows(a) and true or false)
    if r.slot then slotOn(r.slot, live and true or false) end
end

-- The events the auras need right now, no others; unit events of the one unit only.
local listen = {}
local events = CreateFrame("Frame")
local function need(event, on, unit)
    on = on and true or false
    if (listen[event] or false) == on then return end
    listen[event] = on
    if not on then events:UnregisterEvent(event) elseif unit then events:RegisterUnitEvent(event, unit) else events:RegisterEvent(event) end
end

local safety
local function needs()
    local target, pet, cd, timed, faint = false, false, false, false, false
    for _, r in pairs(regions) do
        if r.cd then
            cd = true
            timed = timed or r.a.show ~= "always"
        elseif r.a.unit == "target" then
            target = true
            faint = faint or r.a.show ~= "on"
        elseif r.a.unit == "pet" then pet = true end
    end
    need("PLAYER_TARGET_CHANGED", target)
    need("UNIT_FLAGS", target, "target")
    need("UNIT_FACTION", target, "target")
    -- the target's death: only for what would show on a corpse ("fehlt", "immer")
    need("UNIT_HEALTH", faint, "target")
    need("UNIT_PET", pet, "player")
    need("SPELL_UPDATE_COOLDOWN", cd)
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
        if r.a.unit == unit and not r.cd then
            visible(r)
            if r.gone and not same then r.gone:UpdateAllAuras() end
        end
    end
end

-- A burst of cooldown events is one look, on the next frame.
local cdSoon, dead = false, nil
local function lookCooldowns()
    cdSoon = false
    cooldowns(cooldown)
end
events:SetScript("OnEvent", ns.Perf.Wrap("Event Auras", function(_, event, unit)
    if event == "SPELL_UPDATE_COOLDOWN" then
        if not cdSoon then
            cdSoon = true
            C_Timer.After(0, lookCooldowns)
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        unitChanged("target")
    elseif event == "UNIT_HEALTH" then
        if ns.Plain(unit) ~= "target" then return end
        local now = ns.Plain(UnitIsDeadOrGhost("target")) == true
        if now ~= dead then
            dead = now
            unitChanged("target", true)
        end
    elseif event == "UNIT_PET" then
        if ns.Plain(unit) == "player" then unitChanged("pet") end
    elseif ns.Plain(unit) == "target" then
        unitChanged("target", true)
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
local function newRegion(cd)
    local r = { cd = cd, frame = CreateFrame("Frame", nil, UIParent) }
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
    r.frame:Hide()
    r.built = nil
    table.insert(spare[r.cd], r)
end

local function build(r, a, lock)
    r.a = a
    r.frame:SetSize(S.Size(a))
    place(r)
    r.frame:Show()
    if a.kind == "cd" then
        showCooldown(r, a)
    else
        local spells, gone = A.Spells(a), a.show == "off"
        r.spells = spells
        if gone then
            dropSlot(r)
            showGone(r, a, spells)
            r.goneClip:SetAlpha(A.Look(a, "alpha") / 100)
        else
            showSlot(r, a, spells, lock)
        end
        if a.show == "always" then showUnder(r, a) end
        if r.under then r.under:SetShown(a.show == "always") end
        if r.goneClip then r.goneClip:SetShown(gone) end
    end
    r.built, r.stale = true, nil
end

local function wanted(a) return A.Mine(a) and (not a.off or moving or chosen == a.id) end

-- Draws every aura as the list has it; one that did not change is not touched. While the client locks its buttons only new ones are
-- made, the rest waits.
function S.Apply()
    if not S.Supported() then return end
    local lock, seen = locked(), {}
    waiting = false
    for _, a in ipairs(A.List()) do
        if wanted(a) then
            seen[a.id] = true
            local r, cd = regions[a.id], a.kind == "cd"
            if not (r and r.built and r.a == a and not r.stale) then
                -- a button in use is locked in a fight, and a frame used before may hang on one; new ones are free
                if lock and not cd and r then
                    waiting = true
                else
                    r = r or not (lock and not cd) and table.remove(spare[cd]) or newRegion(cd)
                    regions[a.id] = r
                    local ok, err = pcall(build, r, a, lock)
                    if not ok then
                        r.built, r.stale = nil, nil
                        ns.ReportError(err)
                    end
                end
            end
        end
    end
    for id in pairs(regions) do
        if not seen[id] then release(id) end
    end
    S.Refresh()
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

-- The pattern of the aura the page edits (nil: none).
function S.Choose(id)
    if locked() then id = nil end
    if chosen == id then return end
    chosen = id
    S.Apply()
end
function S.Chosen() return chosen end
function S.Region(id) return regions[id] end
function S.Listening() return listen, safety ~= nil end   -- for the tests: what costs time now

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
        if r.cd then r.stale = r.cast ~= A.CastSpell(r.a) or nil else r.stale = not sameSet(r.spells, A.Spells(r.a)) or nil end
        any = any or r.stale
    end
    if any then S.Apply() end
end)
ns.OnEvent("PLAYER_LOGIN", S.Apply)
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    inFight = InCombatLockdown()
    S.Apply()
end)
ns.OnEvent("PLAYER_REGEN_DISABLED", function()
    inFight = true
    if next(regions) == nil then return end
    local was = moving
    moving, chosen = false, nil
    S.Refresh()
    if was then ns.Fire("AURAS_MOVING", false) end
end)
local function after()
    inFight = InCombatLockdown()
    if waiting then S.Apply() elseif next(regions) ~= nil then S.Refresh() end
end
ns.OnEvent("PLAYER_REGEN_ENABLED", function()
    after()
    ns.Fire("AURAS_FREE")
end)
ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
    if not waiting or locked() then return end
    after()
    ns.Fire("AURAS_FREE")
end)
end)
