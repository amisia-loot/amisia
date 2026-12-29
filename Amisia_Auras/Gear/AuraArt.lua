-- How an own aura looks (F-393, F-396, D-300): the parts of one display (icon with swipe, bar, the texts, border, glow, the way it comes in)
-- and their places and styles after A.STYLE. Everything is set once when an aura changes; what moves is the client's (its swipe, bar, time
-- text and animations), so a display costs nothing while it stands. Parts only some auras have are made by the first that does.
--   ns.AuraArt.Make(p)            the parts on the frame p
--   ns.AuraArt.Place(t, a, button, still) their looks for the aura a; button: the client's aura button that owns them; still: no way in and no
--                                 movement ("pattern": what one drags, which shows a sample of what only the client knows)
--   ns.AuraArt.Size(a)            width and height of the display (of a list: of one of its auras)
--   ns.AuraArt.Extent(a)          the room it takes: a list's whole grid
--   ns.AuraArt.Formatter(a)       how its time is written, or nil for the usual way; ns.AuraArt.Fields(t, a, n): n fields in the bar (combo points)
local ADDON, ns = ...
ns.Load(function()
local T, W = ns.Theme, ns.W
local A = ns.Auras
local D = T.AURAS

local R = {}
ns.AuraArt = R

-- "Fehlt" has no time to run down: an icon or a text.
local function gone(a) return a.show == "off" and (a.kind == "buff" or a.kind == "debuff" or a.kind == "weapon") end
function R.Shape(a) return gone(a) and a.look ~= "text" and "icon" or a.look end
-- Whether a time, a number or a value stands on it.
local function timed(a)
    return not gone(a) and a.kind ~= "spell" and (a.kind ~= "state" or a.what == "repair" or a.what == "bags")
end
R.Timed = timed
local function hasTime(a) return A.Look(a, "time") and timed(a) end
-- how wide that is, in heights of its letters
local function timeWide(a)
    if a.kind == "power" then return D.VALUE_W[A.Look(a, "valueAs")] end
    return D.TIME_W
end

function R.Color(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end
local color = R.Color

local function px(a, share, size) return a.size * share * A.Look(a, "text") / 100 * A.Look(a, size) / 100 end

local function styleText(fs, a, height, on, own)
    local fonts = T.LOOTTOAST.FONTS
    local size, line = math.max(D.FONT_MIN, math.floor(height + 0.5)), D.OUTLINE[A.Look(a, "outline")]
    fs:SetFont(fonts[A.Look(a, "font")] or fonts.friz, size, line)
    local off = D.SHADOW[A.Look(a, "shadow")]
    fs:SetShadowOffset(off, -off)
    fs:SetShadowColor(0, 0, 0, off > 0 and 1 or 0)
    fs:SetTextColor(color(own and A.Look(a, own) or A.Look(a, "textColor")))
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
        ruler:SetText(R.Named(a) and A.Title(a) or "")
        local time = hasTime(a) and px(a, D.TEXT, "timeSize") * timeWide(a) or 0
        return math.ceil((ruler:GetStringWidth() or 0) + time) + 2, a.size
    end
    return math.floor(a.size * A.Look(a, "wide") / 100 + 0.5), a.size
end

-- Whether the shape "text" has its words: switched off only where a time or value is left to stand there.
function R.Named(a) return A.Look(a, "name") or not hasTime(a) end

-- The room of the whole display: a list has a.max places in lines of a.line.
function R.Extent(a)
    local w, h = R.Size(a)
    if a.kind ~= "list" then return w, h end
    local per = math.min(a.line, a.max)
    local lines = math.ceil(a.max / a.line)
    if a.way == "up" or a.way == "down" then per, lines = lines, per end
    return math.max(1, per * (w + a.gap) - a.gap), math.max(1, lines * (h + a.gap) - a.gap)
end

-- How far the window of a "fehlt" reaches beyond the icon on each side: border, glow, and a name beside it wherever it was dragged.
function R.Room(a)
    if R.Shape(a) == "text" or A.Look(a, "nameAt") == "none" then return D.ROOM end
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

local function mask(p, on, tex)
    local m = p:CreateMaskTexture()
    m:SetTexture(W.DISC, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(on)
    tex:AddMaskTexture(m)
    return m
end

-- A frame around the display: four lines w wide and pad away from it, or for a round icon a disc behind it. set keeps its textures.
local function styleEdges(t, set, a, w, pad, r, g, b, alpha)
    local round = w > 0 and A.Look(a, "round") and R.Shape(a) == "icon"
    if round and not set.ring then
        set.ring = t.p:CreateTexture(nil, "BACKGROUND")
        mask(t.p, set.ring, set.ring)
    end
    if set.ring then
        set.ring:SetShown(round)
        if round then
            set.ring:SetColorTexture(r, g, b, alpha)
            set.ring:ClearAllPoints()
            set.ring:SetPoint("TOPLEFT", t.p, "TOPLEFT", -w - pad, w + pad)
            set.ring:SetPoint("BOTTOMRIGHT", t.p, "BOTTOMRIGHT", w + pad, -w - pad)
        end
    end
    local lines = w > 0 and not round
    if lines and not set[1] then for i = 1, 4 do set[i] = t.over:CreateTexture(nil, "BORDER") end end
    for i, e in ipairs(set) do
        e:SetShown(lines)
        if lines then
            e:SetColorTexture(r, g, b, alpha)
            e:ClearAllPoints()
            -- outside the display: the upper and lower one over the corners too
            if i <= 2 then
                local y = i == 1 and pad or -pad
                e:SetHeight(w)
                e:SetPoint(i == 1 and "BOTTOMLEFT" or "TOPLEFT", t.p, SIDES[i][1], -w - pad, y)
                e:SetPoint(i == 1 and "BOTTOMRIGHT" or "TOPRIGHT", t.p, SIDES[i][2], w + pad, y)
            else
                local x = i == 3 and -pad or pad
                e:SetWidth(w)
                e:SetPoint(i == 3 and "TOPRIGHT" or "TOPLEFT", t.p, SIDES[i][1], x, pad)
                e:SetPoint(i == 3 and "BOTTOMRIGHT" or "BOTTOMLEFT", t.p, SIDES[i][2], x, -pad)
            end
        end
    end
    return round
end

local function styleBorder(t, a, button, pattern)
    local w, pad = A.Look(a, "border"), A.Look(a, "borderPad")
    local typed = A.Look(a, "dispel") and (a.kind == "debuff" or a.kind == "list" and a.harm) and (button ~= nil or pattern)
    if w > 0 or t.edges then
        t.edges = t.edges or {}
        local r, g, b = color(A.Look(a, "borderColor"))
        styleEdges(t, t.edges, a, w, pad, r, g, b, A.Look(a, "borderFade") / 100)
    end
    -- in the colour of the spell's type: the client tints and shows these over the plain ones; the pattern shows a spell of the type magic
    if not typed and not t.typed then return end
    t.typed = t.typed or {}
    if button then button:ClearDispelTypeTextures() end
    -- which of them show is asked of our own answer: the client keeps it secret once it has the textures
    local round = styleEdges(t, t.typed, a, typed and math.max(w, D.TYPED_MIN) or 0, pad, 1, 1, 1, 1)
    local shown = round and { t.typed.ring } or t.typed
    for _, e in ipairs(typed and shown or {}) do
        if button then
            button:AddDispelTypeTexture(e, { style = D.TYPED_STYLE, showWhenHelpful = true })
        else
            e:SetVertexColor(unpack(D.TYPED_PATTERN))
        end
    end
end

-- An animation the client starts on its aura buttons when the aura comes, and OnShow starts on our own frames.
local function playWith(t, frame, group, key, button, on)
    if (t[key] or false) == on then return end
    t[key] = on
    if button then
        if on then button:AddAuraShownAnimation(group) else button:RemoveAuraShownAnimation(group) end
    end
    if on then group:Play() else group:Stop() end
end

-- One glow of the display; on = the frame it hangs on (with a.stacks a bar the client shows from that many stacks on).
local function glowFrame(t, on, button)
    local g = CreateFrame("Frame", nil, on)
    g:SetFrameLevel(t.over:GetFrameLevel() + 1)
    g.tex = g:CreateTexture(nil, "OVERLAY")
    g.tex:SetAllPoints()
    g.tex:SetTexture(D.GLOW_TEX)
    g.tex:SetBlendMode("ADD")
    local pulse = g:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.2)
    fade:SetDuration(D.PULSE)
    g.pulse = pulse
    -- on our own frames: the client may stop a hidden animation; its aura buttons start theirs themselves
    if not button then g:SetScript("OnShow", function()
        if g.pulsing then pulse:Play() end
        if g.running then g.run:Play() end
    end) end
    return g
end
-- The glow of the action bars, a film the client plays.
local function procGlow(g)
    if g.film then return end
    g.film = g:CreateTexture(nil, "OVERLAY")
    g.film:SetAllPoints()
    g.film:SetAtlas(D.PROC.ATLAS)
    g.film:SetDesaturated(true)
    local run = g:CreateAnimationGroup()
    run:SetLooping("REPEAT")
    local f = run:CreateAnimation("FlipBook")
    f:SetTarget(g.film)
    f:SetDuration(D.PROC.TIME)
    f:SetFlipBookRows(D.PROC.ROWS)
    f:SetFlipBookColumns(D.PROC.COLS)
    f:SetFlipBookFrames(D.PROC.FRAMES)
    g.run = run
end

local function styleGlow(t, a, button)
    local how, from = A.Look(a, "glow"), button and a.stacks or 0
    if how == "proc" and not W.HasAtlas(D.PROC.ATLAS) then how = "pulse" end
    -- the client starts an animation with the button, not when the stacks are reached: there it only shines
    if from > 0 and how ~= "none" then how = "still" end
    t.glows = t.glows or {}
    if how == "none" and next(t.glows) == nil then return end
    if from > 0 and how ~= "none" then
        if not t.stack then
            t.stack = CreateFrame("StatusBar", nil, t.p)
            t.stack:SetAllPoints(t.p)
        end
        if t.stackFrom ~= from then
            t.stackFrom = from
            button:SetApplicationBar(t.stack, { minApplications = from, maxApplications = from })
        end
    end
    local use = from > 0 and "stack" or "all"
    if how ~= "none" and not t.glows[use] then t.glows[use] = glowFrame(t, from > 0 and t.stack or t.p, button) end
    local size = a.size
    local out = math.max(2, size * D.GLOW) * A.Look(a, "glowSize") / 100 + A.Look(a, "border")
    if how == "proc" then out = size * D.PROC.OUT * A.Look(a, "glowSize") / 100 end
    for key, g in pairs(t.glows) do
        local on = key == use and how ~= "none"
        if on then
            if how == "proc" then procGlow(g) end
            g:ClearAllPoints()
            g:SetPoint("TOPLEFT", t.p, "TOPLEFT", -out, out)
            g:SetPoint("BOTTOMRIGHT", t.p, "BOTTOMRIGHT", out, -out)
            local r, gr, b = color(A.Look(a, "glowColor"))
            g.tex:SetVertexColor(r, gr, b)
            g.tex:SetShown(how ~= "proc")
            if g.film then
                g.film:SetVertexColor(r, gr, b)
                g.film:SetShown(how == "proc")
            end
        end
        g:SetShown(on)
        playWith(g, g, g.pulse, "pulsing", button, on and how == "pulse")
        if g.run then playWith(g, g, g.run, "running", button, on and how == "proc") end
    end
    t.glow = t.glows[use]
end

-- The ways in (once) and the movements (without end): what each animation is made of. a: the animation.
local ENTER = {
    fade = { "Alpha", function(m) m:SetFromAlpha(0) end },
    zoom = { "Scale", function(m) m:SetScaleFrom(D.ZOOM_FROM, D.ZOOM_FROM) m:SetScaleTo(1, 1) end },
    -- up first without time, then down to its place
    slide = { "Translation", function(m) m:SetOffset(0, D.SLIDE) m:SetDuration(0) m:SetOrder(1) end, function(m) m:SetOffset(0, -D.SLIDE) m:SetDuration(D.ENTER) m:SetOrder(2) end },
    spin = { "Rotation", function(m) m:SetDegrees(360) end },
}
local MOVE = {
    pulse = { "Scale", 0.6, "BOUNCE", function(m) m:SetScaleFrom(1, 1) m:SetScaleTo(D.MOVE.SCALE, D.MOVE.SCALE) end },
    bob = { "Translation", 0.7, "BOUNCE", function(m) m:SetOffset(0, D.MOVE.BOB) end },
    wobble = { "Rotation", 0.35, "BOUNCE", function(m) m:SetDegrees(D.MOVE.WOBBLE) end },
    blink = { "Alpha", 0.45, "BOUNCE", function(m) m:SetFromAlpha(1) m:SetToAlpha(D.MOVE.BLINK) end },
    spin = { "Rotation", 3, "REPEAT", function(m) m:SetDegrees(360) end },
}

local function again(t, g, key, button)
    if not button then t.p:HookScript("OnShow", function() if t[key] then g:Play() end end) end
end

-- One group each, made when first asked for.
local function styleEnter(t, a, button)
    -- a cooldown is hidden by its alpha and "fehlt" by its window, so their frames come at other times than what one sees
    local how = (a.kind == "cd" or a.kind == "item" or a.kind == "power" or gone(a)) and "none" or A.Look(a, "enter")
    if how == "none" and not t.enters then return end
    t.enters = t.enters or {}
    for kind, x in pairs(ENTER) do
        local g = t.enters[kind]
        if how == kind and not g then
            g = t.p:CreateAnimationGroup()
            for i = 2, #x do
                local m = g:CreateAnimation(x[1])
                m:SetDuration(D.ENTER)
                x[i](m)
                if kind == "fade" then t.fade = m end
            end
            t.enters[kind] = g
            again(t, g, "enter" .. kind, button)
        end
        -- the client's button carries its alpha itself, ours lies in a frame that does
        if how == "fade" and t.fade then t.fade:SetToAlpha(button and A.Look(a, "alpha") / 100 or 1) end
        if g then playWith(t, t.p, g, "enter" .. kind, button, how == kind) end
    end
end

local function styleMove(t, a, button)
    local how = A.Look(a, "move")
    if how == "none" and not t.moves then return end
    t.moves = t.moves or {}
    for kind, x in pairs(MOVE) do
        local g = t.moves[kind]
        if how == kind and not g then
            g = t.p:CreateAnimationGroup()
            g:SetLooping(x[3])
            g.part = g:CreateAnimation(x[1])
            x[4](g.part)
            t.moves[kind] = g
            again(t, g, "move" .. kind, button)
        end
        if how == kind then
            g.part:SetDuration(x[2] * 100 / A.Look(a, "moveSpeed"))
            if kind == "blink" then
                local full = button and A.Look(a, "alpha") / 100 or 1
                g.part:SetFromAlpha(full)
                g.part:SetToAlpha(full * D.MOVE.BLINK)
            end
        end
        if g then playWith(t, t.p, g, "move" .. kind, button, how == kind) end
    end
end

local TIME_AT = { center = { "CENTER", "CENTER", 0, 0 }, top = { "TOP", "TOP", 0, -1 }, bottom = { "BOTTOM", "BOTTOM", 0, 1 },
    above = { "BOTTOM", "TOP", 0, 2 }, below = { "TOP", "BOTTOM", 0, -2 } }
local NAME_AT = { below = { "TOP", "BOTTOM", 0, -2 }, above = { "BOTTOM", "TOP", 0, 2 }, right = { "LEFT", "RIGHT", 4, 0 }, left = { "RIGHT", "LEFT", -4, 0 }, mid = { "CENTER", "CENTER", 0, 0 } }
local COUNT_AT = { br = { "BOTTOMRIGHT", -1, 1 }, bl = { "BOTTOMLEFT", 1, 1 }, tr = { "TOPRIGHT", -1, -1 }, tl = { "TOPLEFT", 1, -1 }, mid = { "CENTER", 0, 0 } }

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
    local left, right = z + cutX, 1 - z - cutX
    if A.Look(a, "flip") then left, right = right, left end
    tex:SetTexCoord(left, right, z + cutY, 1 - z - cutY)
end

-- The picture's own looks: round, turned, blended into what lies behind it.
local function stylePicture(t, a, round)
    if round and not t.mask then t.mask = mask(t.p, t.icon, t.icon) t.masked = true end
    if t.mask and t.masked ~= round then
        t.masked = round
        if round then t.icon:AddMaskTexture(t.mask) else t.icon:RemoveMaskTexture(t.mask) end
    end
    local turn = A.Look(a, "turn")
    if turn ~= 0 or t.turned then
        t.turned = turn ~= 0
        t.icon:SetRotation(math.rad(turn))
    end
    if A.Look(a, "add") or t.added then
        t.added = A.Look(a, "add")
        t.icon:SetBlendMode(t.added and "ADD" or "BLEND")
    end
end

local function styleSwipe(t, a, button, round)
    local s = t.swipe
    local r, g, b = color(A.Look(a, "swipeColor"))
    local dark = A.Look(a, "swipeDark") / 100
    if round or t.roundSwipe then
        t.roundSwipe = round
        s:SetSwipeTexture(round and W.DISC or D.BARS.flat, r, g, b, dark)
        s:SetUseCircularEdge(round)
    else
        s:SetSwipeColor(r, g, b, dark)
    end
    s:SetDrawEdge(A.Look(a, "swipeEdge"))
    -- the client's auras run the other way round than a cooldown
    s:SetReverse((button ~= nil) ~= A.Look(a, "swipeTurn"))
end

-- What stands on a bar: a spark where it ends, lines that part it; its colour may fade into a second one.
local function styleBar(t, a, up, long)
    local r, g, b = color(A.Look(a, "barColor") or D.COLOR[a.kind])
    t.bar:SetStatusBarColor(r, g, b)
    if (A.Look(a, "barFade") or t.faded) and type(CreateColor) == "function" then
        t.faded = A.Look(a, "barFade")
        local r2, g2, b2 = r, g, b
        if t.faded then r2, g2, b2 = color(A.Look(a, "barEnd")) end
        t.fill:SetGradient(up and "VERTICAL" or "HORIZONTAL", CreateColor(r, g, b, 1), CreateColor(r2, g2, b2, 1))
    end
    local on, turned = A.Look(a, "barSpark"), A.Look(a, "barTurn")
    if on and not t.spark then
        t.spark = t.bar:CreateTexture(nil, "OVERLAY")
        t.spark:SetTexture(D.SPARK)
        t.spark:SetBlendMode("ADD")
    end
    if t.spark then
        t.spark:SetShown(on)
        t.spark:SetSize(math.max(8, a.size * 0.6), a.size * 2)
        t.spark:SetRotation(up and math.rad(90) or 0)
        t.spark:ClearAllPoints()
        t.spark:SetPoint("CENTER", t.fill, up and (turned and "BOTTOM" or "TOP") or turned and "LEFT" or "RIGHT", 0, 0)
    end
    local n = A.Look(a, "barParts")
    if n == 0 and not t.parts then return end
    t.parts = t.parts or {}
    for i = 1, math.max(n - 1, #t.parts) do
        local p = t.parts[i]
        if not p then
            p = t.bar:CreateTexture(nil, "OVERLAY")
            p:SetColorTexture(0, 0, 0, 0.8)
            t.parts[i] = p
        end
        p:SetShown(i < n)
        if i < n then
            p:ClearAllPoints()
            local at = long * i / n
            if up then
                p:SetSize(a.size, 1)
                p:SetPoint("CENTER", t.bar, "BOTTOM", 0, at)
            else
                p:SetSize(1, a.size)
                p:SetPoint("CENTER", t.bar, "LEFT", at, 0)
            end
        end
    end
end

-- n fields side by side in the bar, each filled from its own number on (combo points): bars that take a number unread.
function R.Fields(t, a, n)
    t.fields = t.fields or {}
    local w, h = R.Size(a)
    local up = A.Look(a, "barUp")
    if A.Look(a, "barIcon") ~= "none" then if up then h = h - a.size - A.Look(a, "barGap") else w = w - a.size - A.Look(a, "barGap") end end
    local len = ((up and h or w) - (n - 1) * a.gap) / n
    for i = 1, math.max(n, #t.fields) do
        local f = t.fields[i]
        if not f then
            f = CreateFrame("StatusBar", nil, t.bar)
            f:SetStatusBarTexture(D.BARS.classic)
            f.back = f:CreateTexture(nil, "BACKGROUND")
            f.back:SetAllPoints()
            f:SetMinMaxValues(i - 1, i)
            t.fields[i] = f
        end
        f:SetShown(i <= n)
        if i <= n then
            f:SetStatusBarTexture(D.BARS[A.Look(a, "barTex")])
            local r, g, b = color(A.Look(a, "barColor") or D.COLOR.combo)
            if A.Look(a, "barFade") and n > 1 then
                local r2, g2, b2 = color(A.Look(a, "barEnd"))
                local k = (i - 1) / (n - 1)
                r, g, b = r + (r2 - r) * k, g + (g2 - g) * k, b + (b2 - b) * k
            end
            f:SetStatusBarColor(r, g, b)
            r, g, b = color(A.Look(a, "barBackColor"))
            f.back:SetColorTexture(r, g, b, A.Look(a, "barBack") / 100)
            f:ClearAllPoints()
            local at = (i - 1) * (len + a.gap)
            if up then
                f:SetSize(w, math.max(1, len))
                f:SetPoint("BOTTOM", t.bar, "BOTTOM", 0, at)
            else
                f:SetSize(math.max(1, len), h)
                f:SetPoint("LEFT", t.bar, "LEFT", at, 0)
            end
        end
    end
    t.back:Hide()
    return t.fields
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

local function styleNote(t, a, on)
    if not a.note and not t.note then return end
    if not t.note then t.note = t.over:CreateFontString(nil, "OVERLAY", T.FONT.text) end
    styleText(t.note, a, px(a, R.Shape(a) == "text" and D.TEXT or D.COUNT, "noteSize"), a.note ~= nil, "noteColor")
    t.note:SetText(a.note or "")
    local at = NAME_AT[A.Look(a, "noteAt")]
    putText(t.note, a, "note", at[1], on, at[2], at[3], at[4])
end

function R.Place(t, a, button, still)
    local p, shape = t.p, R.Shape(a)
    local w, h = R.Size(a)
    local bar, up = shape == "bar", A.Look(a, "barUp")
    local side, gap = A.Look(a, "barIcon"), A.Look(a, "barGap")
    local icon = shape == "icon" or bar and side ~= "none"
    local round = shape == "icon" and A.Look(a, "round")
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
    stylePicture(t, a, round)
    -- hidden by the alpha: whether the swipe shows is the client's
    t.swipe:SetAlpha(shape == "icon" and A.Look(a, "swipe") and 1 or 0)
    styleSwipe(t, a, button, round)
    local corner = COUNT_AT[A.Look(a, "countAt")]
    putText(t.count, a, "count", corner[1], icon and t.icon or p, corner[1], corner[2], corner[3])
    styleText(t.count, a, px(a, bar and D.BAR_COUNT or D.COUNT, "countSize"), A.Look(a, "count") and shape ~= "text", "countColor")
    t.bar:SetShown(bar)
    local time = hasTime(a)
    if shape == "text" then
        local fs = words(t, a, R.Named(a))
        if fs then
            -- a bar may have cut it before; of another's cast the length is never known
            fs:SetWidth(a.kind == "cast" and math.max(10, w - (time and px(a, D.TEXT, "timeSize") * D.TIME_W or 0)) or 0)
            fs:SetJustifyH("LEFT")
            styleText(fs, a, px(a, D.TEXT, "nameSize"), true, "nameColor")
            putText(fs, a, "name", "LEFT", p, "LEFT", 0, 0)
        end
        styleText(t.time, a, px(a, D.TEXT, "timeSize"), time)
        putText(t.time, a, "time", "RIGHT", p, "RIGHT", 0, 0)
    elseif bar then
        local first, last = icon and side == "left" and a.size + gap or 0, icon and side == "right" and a.size + gap or 0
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
        t.bar:SetReverseFill(A.Look(a, "barTurn"))
        styleBar(t, a, up, (up and h or w) - first - last)
        local r, g, b = color(A.Look(a, "barBackColor"))
        t.back:SetColorTexture(r, g, b, A.Look(a, "barBack") / 100)
        t.back:Show()
        for _, f in ipairs(a.kind ~= "combo" and t.fields or {}) do f:Hide() end
        local room = time and px(a, D.BAR_TEXT, "timeSize") * timeWide(a) or 0
        -- the client names the running spell itself; own words, or a kind it does not name, are ours. A standing bar has no room for one
        local name = A.Look(a, "name") and not up
        local own = name and (a.say ~= nil or button == nil)
        local fs = words(t, a, own)
        t.name:SetShown(name and not own)
        for _, f in ipairs({ t.name, fs }) do
            styleText(f, a, px(a, D.BAR_TEXT, "nameSize"), f == fs or name and not own, "nameColor")
            putText(f, a, "name", "LEFT", t.bar, "LEFT", D.PAD, 0)
            f:SetJustifyH(A.Look(a, "nameSide"):upper())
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
            styleText(fs, a, px(a, D.COUNT, "nameSize"), true, "nameColor")
            putText(fs, a, "name", at[1], t.icon, at[2], at[3], at[4])
        end
    end
    styleNote(t, a, p)
    styleBorder(t, a, button, still == "pattern")
    styleGlow(t, a, button)
    if still then return end
    styleEnter(t, a, button)
    styleMove(t, a, button)
end

-- How the time of a is written, as the client's rules by the seconds left; nil: its usual way. The client writes it, we never see the time.
function R.Formatter(a)
    local as, tenths, from = A.Look(a, "timeAs"), A.Look(a, "timeTenths"), A.Look(a, "timeFrom")
    if as == "short" and tenths == 0 and from == 0 then return nil end
    local C, up, down = _G.C_StringUtil, 1, 2   -- Enum.NumericRuleFormatRounding
    if not (C and C.CreateNumericRuleFormatter) then return nil end
    local rules = {}
    local function rule(at, r)
        if from > 0 and at >= from then return end
        r.threshold = at
        -- two that begin at the same second: the later one
        local n = #rules
        rules[n > 0 and rules[n].threshold == at and n or n + 1] = r
    end
    if tenths > 0 then rule(0, { format = "%.1f" }) end
    rule(tenths, { format = "%d", step = 1, rounding = up })
    if as == "clock" and tenths <= 60 then
        rule(60, { format = "%d:%02d", components = { { div = 60, step = 1, rounding = down }, { mod = 60, step = 1, rounding = down } } })
    elseif as == "short" then
        for _, x in ipairs(D.UNITS) do
            if x[1] >= tenths then rule(x[1], { format = "%d" .. x[2], components = { { div = x[1], step = 1, rounding = up } } }) end
        end
    end
    if from > 0 then rules[#rules + 1] = { threshold = from, format = "" } end
    local ok, f = pcall(function()
        local f = C.CreateNumericRuleFormatter()
        f:SetBreakpoints(rules)
        return f
    end)
    return ok and f or nil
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
