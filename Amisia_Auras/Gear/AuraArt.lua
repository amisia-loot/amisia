-- How an own aura looks (F-393, F-396, D-300): the parts of one display (icon with swipe, bar, the texts, border, glow, the way it comes in)
-- and their places and styles after A.STYLE. Everything is set once when an aura changes; what moves is the client's (its swipe, bar, time
-- text and animations), so a display costs nothing while it stands. Parts only some auras have are made by the first that does.
--   ns.AuraArt.Make(p)            the parts on the frame p
--   ns.AuraArt.Place(t, a, button, still) their looks for the aura a; button: the client's aura button that owns them; still: no way in
--   ns.AuraArt.Size(a)            width and height of the display
local ADDON, ns = ...
ns.Load(function()
local T = ns.Theme
local A = ns.Auras
local D = T.AURAS

local R = {}
ns.AuraArt = R

-- "Fehlt" has no time to run down: always an icon.
function R.Shape(a) return a.kind ~= "cd" and a.kind ~= "item" and a.kind ~= "boss" and a.show == "off" and "icon" or a.look end

function R.Color(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end
local color = R.Color

local function px(a, share, size) return a.size * share * A.Look(a, "text") / 100 * A.Look(a, size) / 100 end

local function styleText(fs, a, height, on)
    fs:SetFont(T.LOOTTOAST.FONTS[A.Look(a, "font")] or T.LOOTTOAST.FONTS.friz, math.max(D.FONT_MIN, math.floor(height + 0.5)), D.OUTLINE[A.Look(a, "outline")])
    local off = D.SHADOW[A.Look(a, "shadow")]
    fs:SetShadowOffset(off, -off)
    fs:SetShadowColor(0, 0, 0, off > 0 and 1 or 0)
    fs:SetTextColor(color(A.Look(a, "textColor")))
    fs:SetShown(on)
end

local ruler   -- measures the words of the shape "text"
function R.Size(a)
    local shape = R.Shape(a)
    if shape == "bar" then
        local long = math.max(a.width, a.size * 2)
        if A.Look(a, "barUp") then return a.size, long end
        return long, a.size
    elseif shape == "text" and a.kind == "cast" then
        return a.width, a.size   -- how long the name will be the game does not tell
    elseif shape == "text" then
        ruler = ruler or UIParent:CreateFontString(nil, "ARTWORK", T.FONT.text)
        styleText(ruler, a, px(a, D.TEXT, "nameSize"), false)
        ruler:SetText(A.Title(a))
        local time = A.Look(a, "time") and px(a, D.TEXT, "timeSize") * D.TIME_W or 0
        return math.ceil((ruler:GetStringWidth() or 0) + time) + 2, a.size
    end
    return math.floor(a.size * A.Look(a, "wide") / 100 + 0.5), a.size
end

-- How far the window of a "fehlt" reaches beyond the icon on each side: border, glow, and a name beside it wherever it was dragged.
function R.Room(a)
    if A.Look(a, "nameAt") == "none" then return D.ROOM end
    ruler = ruler or UIParent:CreateFontString(nil, "ARTWORK", T.FONT.text)
    styleText(ruler, a, px(a, D.COUNT, "nameSize"), false)
    ruler:SetText(A.Title(a))
    local x, y = math.abs(A.Look(a, "nameX")), math.abs(A.Look(a, "nameY"))
    return math.ceil(math.max(D.ROOM, (ruler:GetStringWidth() or 0) + x + 8, (ruler:GetStringHeight() or 0) + y + 8))
end

function R.Make(p)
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
    t.name = t.bar:CreateFontString(nil, "OVERLAY", T.FONT.text)   -- the client writes the running spell's name here
    t.name:SetJustifyH("LEFT")
    t.name:SetWordWrap(false)
    t.over = CreateFrame("Frame", nil, p)
    t.over:SetAllPoints(p)
    t.over:SetFrameLevel(t.swipe:GetFrameLevel() + 3)
    t.time = t.over:CreateFontString(nil, "OVERLAY", T.FONT.text)
    t.count = t.over:CreateFontString(nil, "OVERLAY", T.FONT.text)
    return t
end

-- the ends of the upper, lower, left and right line on the display
local SIDES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }

local function styleBorder(t, a)
    local w = A.Look(a, "border")
    if w == 0 and not t.edges then return end
    if not t.edges then
        t.edges = {}
        for i = 1, 4 do t.edges[i] = t.over:CreateTexture(nil, "BORDER") end
    end
    local r, g, b = color(A.Look(a, "borderColor"))
    for i, e in ipairs(t.edges) do
        e:SetShown(w > 0)
        if w > 0 then
            e:SetColorTexture(r, g, b, 1)
            e:ClearAllPoints()
            -- outside the display: the upper and lower one over the corners too
            if i <= 2 then
                e:SetHeight(w)
                e:SetPoint(i == 1 and "BOTTOMLEFT" or "TOPLEFT", t.p, SIDES[i][1], -w, 0)
                e:SetPoint(i == 1 and "BOTTOMRIGHT" or "TOPRIGHT", t.p, SIDES[i][2], w, 0)
            else
                e:SetWidth(w)
                e:SetPoint(i == 3 and "TOPRIGHT" or "TOPLEFT", t.p, SIDES[i][1], 0, 0)
                e:SetPoint(i == 3 and "BOTTOMRIGHT" or "BOTTOMLEFT", t.p, SIDES[i][2], 0, 0)
            end
        end
    end
end

-- An animation the client starts on its aura buttons when the aura comes, and OnShow starts on our own frames.
local function playWith(t, frame, group, key, button, on)
    if t[key] == on then return end
    t[key] = on
    if button then
        if on then button:AddAuraShownAnimation(group) else button:RemoveAuraShownAnimation(group) end
    end
    if on then group:Play() else group:Stop() end
end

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
    playWith(t, t.glow, t.pulse, "pulsing", button, how == "pulse")
end

-- The way in: fading or shrinking to its size. One group each, made when first asked for.
local function styleEnter(t, a, button)
    -- a cooldown is hidden by its alpha and "fehlt" by its window, so their frames come at other times than what one sees
    local how = (a.kind == "cd" or a.kind == "item" or a.kind ~= "boss" and a.show == "off") and "none" or A.Look(a, "enter")
    if how == "none" and not t.enters then return end
    t.enters = t.enters or {}
    for _, kind in ipairs({ "fade", "zoom" }) do
        local g = t.enters[kind]
        if how == kind and not g then
            g = t.p:CreateAnimationGroup()
            local m = g:CreateAnimation(kind == "fade" and "Alpha" or "Scale")
            if kind == "fade" then
                m:SetFromAlpha(0)
                t.fade = m
            else
                m:SetScaleFrom(D.ZOOM_FROM, D.ZOOM_FROM)
                m:SetScaleTo(1, 1)
            end
            m:SetDuration(D.ENTER)
            t.enters[kind] = g
            if not button then t.p:HookScript("OnShow", function() if t["enter" .. kind] then g:Play() end end) end
        end
        if how == "fade" and t.fade then t.fade:SetToAlpha(A.Look(a, "alpha") / 100) end
        if g then playWith(t, t.p, g, "enter" .. kind, button, how == kind) end
    end
end

local TIME_AT = { center = { "CENTER", "CENTER", 0, 0 }, top = { "TOP", "TOP", 0, -1 }, bottom = { "BOTTOM", "BOTTOM", 0, 1 },
    above = { "BOTTOM", "TOP", 0, 2 }, below = { "TOP", "BOTTOM", 0, -2 } }
local NAME_AT = { below = { "TOP", "BOTTOM", 0, -2 }, above = { "BOTTOM", "TOP", 0, 2 }, right = { "LEFT", "RIGHT", 4, 0 }, left = { "RIGHT", "LEFT", -4, 0 } }

-- fs at its usual place, moved by what the player dragged it.
local function putText(fs, a, key, point, rel, relPoint, x, y)
    fs:ClearAllPoints()
    fs:SetPoint(point, rel, relPoint, x + A.Look(a, key .. "X"), y + A.Look(a, key .. "Y"))
end

-- The icon's picture without its edge, cut to the display's shape instead of squeezed.
local function crop(tex, a, w, h)
    local z = A.Look(a, "zoom") / 100
    local span = 1 - 2 * z
    local cutX, cutY = 0, 0
    if w > h then cutY = span * (1 - h / w) / 2 elseif h > w then cutX = span * (1 - w / h) / 2 end
    tex:SetTexCoord(z + cutX, 1 - z - cutX, z + cutY, 1 - z - cutY)
end

-- Words that never change while the aura runs: a label of ours, not the client's.
local function words(t, a, on)
    if not on then
        if t.words then t.words:Hide() end
        return nil
    end
    if not t.words then
        t.words = t.over:CreateFontString(nil, "OVERLAY", T.FONT.text)
        t.words:SetWordWrap(false)
    end
    t.words:SetText(A.Title(a))
    return t.words
end

function R.Place(t, a, button, still)
    local p, shape = t.p, R.Shape(a)
    local w, h = R.Size(a)
    local bar, up = shape == "bar", A.Look(a, "barUp")
    local side = A.Look(a, "barIcon")
    local icon = shape == "icon" or bar and side ~= "none"
    t.icon:ClearAllPoints()
    if bar then
        t.icon:SetSize(a.size, a.size)
        local point = up and (side == "right" and "TOP" or "BOTTOM") or side == "right" and "RIGHT" or "LEFT"
        t.icon:SetPoint(point, p, point, 0, 0)
        crop(t.icon, a, 1, 1)
    else
        t.icon:SetSize(w, h)
        t.icon:SetPoint("CENTER", p, "CENTER", 0, 0)
        crop(t.icon, a, w, h)
    end
    t.icon:SetShown(icon)
    t.icon:SetVertexColor(color(A.Look(a, "tint")))
    if t.icon.SetDesaturated then t.icon:SetDesaturated(A.Look(a, "grey")) end
    -- hidden by the alpha: whether the swipe shows is the client's
    t.swipe:SetAlpha(shape == "icon" and A.Look(a, "swipe") and 1 or 0)
    putText(t.count, a, "count", "BOTTOMRIGHT", icon and t.icon or p, "BOTTOMRIGHT", -1, 1)
    styleText(t.count, a, px(a, bar and D.BAR_COUNT or D.COUNT, "countSize"), A.Look(a, "count") and shape ~= "text")
    t.bar:SetShown(bar)
    local time = A.Look(a, "time")
    if shape == "text" then
        local fs = words(t, a, true)
        -- a bar may have cut it before; of another's cast the length is never known
        fs:SetWidth(a.kind == "cast" and math.max(10, w - (time and px(a, D.TEXT, "timeSize") * D.TIME_W or 0)) or 0)
        fs:SetJustifyH("LEFT")
        styleText(fs, a, px(a, D.TEXT, "nameSize"), true)
        putText(fs, a, "name", "LEFT", p, "LEFT", 0, 0)
        styleText(t.time, a, px(a, D.TEXT, "timeSize"), time)
        putText(t.time, a, "time", "RIGHT", p, "RIGHT", 0, 0)
    elseif bar then
        local first, last = icon and side == "left" and a.size + 1 or 0, icon and side == "right" and a.size + 1 or 0
        t.bar:ClearAllPoints()
        if up then
            t.bar:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -last)
            t.bar:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, first)
        else
            t.bar:SetPoint("TOPLEFT", p, "TOPLEFT", first, 0)
            t.bar:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -last, 0)
        end
        t.bar:SetOrientation(up and "VERTICAL" or "HORIZONTAL")
        t.fill:SetTexture(D.BARS[A.Look(a, "barTex")])
        t.bar:SetStatusBarColor(color(A.Look(a, "barColor") or D.COLOR[a.kind]))
        t.bar:SetReverseFill(A.Look(a, "barTurn"))
        t.back:SetColorTexture(0, 0, 0, A.Look(a, "barBack") / 100)
        local room = time and px(a, D.BAR_TEXT, "timeSize") * D.TIME_W or 0
        -- the client names the running spell itself; own words, or a kind it does not name, are ours. A standing bar has no room for one
        local name = A.Look(a, "name") and not up
        local own = name and (a.say ~= nil or button == nil)
        local fs = words(t, a, own)
        t.name:SetShown(name and not own)
        for _, f in ipairs({ t.name, fs }) do
            styleText(f, a, px(a, D.BAR_TEXT, "nameSize"), f == fs or name and not own)
            putText(f, a, "name", "LEFT", t.bar, "LEFT", D.PAD, 0)
            f:SetJustifyH("LEFT")
            f:SetWidth(math.max(10, w - first - last - room - 2 * D.PAD))
        end
        styleText(t.time, a, px(a, D.BAR_TEXT, "timeSize"), time)
        if up then putText(t.time, a, "time", "TOP", t.bar, "TOP", 0, -D.PAD)
        else putText(t.time, a, "time", "RIGHT", t.bar, "RIGHT", -D.PAD, 0) end
    else
        local at = TIME_AT[A.Look(a, "timeAt")]
        putText(t.time, a, "time", at[1], t.icon, at[2], at[3], at[4])
        styleText(t.time, a, px(a, D.TIME, "timeSize"), time)
        at = NAME_AT[A.Look(a, "nameAt")]
        local fs = words(t, a, at ~= nil)
        if fs then
            fs:SetWidth(0)
            styleText(fs, a, px(a, D.COUNT, "nameSize"), true)
            putText(fs, a, "name", at[1], t.icon, at[2], at[3], at[4])
        end
    end
    styleBorder(t, a)
    styleGlow(t, a, button)
    if not still then styleEnter(t, a, button) end
end

-- The colour of the time under a.warn seconds as the client wants it: { curve, property }, or nil without one. The client reads the time.
function R.TimeColor(a)
    local at, U, P = A.Look(a, "warn"), _G.C_CurveUtil, _G.Enum and Enum.DurationTextBindingProperty
    if at == 0 or not (U and U.CreateColorCurve and P and Enum.LuaCurveType and type(CreateColor) == "function") then return nil end
    local c = U.CreateColorCurve()
    c:SetType(Enum.LuaCurveType.Step)
    local r, g, b = color(A.Look(a, "warnColor"))
    c:AddPoint(0, CreateColor(r, g, b, 1))
    r, g, b = color(A.Look(a, "textColor"))
    c:AddPoint(at, CreateColor(r, g, b, 1))
    return { curve = c, property = P.RemainingDuration }
end
end)
