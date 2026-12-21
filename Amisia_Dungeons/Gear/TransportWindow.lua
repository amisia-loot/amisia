-- The window "Abfahrten" at a dock (F-267, D-200, AmisiaTransportTimer, T.TRANSPORT): shows when the player stands within
-- 60 yards of a dock with a destination of his faction (outdoors, not in flight) and goes 10 s after he is over 100 yards
-- away; on board it shows the arrival ("Ankunft 1:12"). Per destination the dock tooltip's line (Map.DockTimes), width by
-- the longest line (T.TRANSPORT W to MAX_W); under them where the times come from, or how to measure one. Movable
-- (settings.map.transportPos); right-click: "Legt jetzt ab"/"Liegt jetzt an" per destination (by hand), "Fenster
-- ausblenden" (map.transportWindow off), "Einstellungen". Follows TransportTimes.lua's probe (TRANSPORT_TICK), no OnUpdate.
local ADDON, ns = ...
ns.Load(function()
local Map, TT = ns.Map, ns.Transport
local L = ns.L

local SHOW_AT, HIDE_AT, LINGER = 60, 100, 10     -- yards, yards, seconds
local REDRAW = 1                                 -- seconds between two redraws of the times

local TW = {}
ns.TransportWindow = TW

local win
local at          -- the dock the window shows
local awaySince   -- GetTime() since the player is farther than HIDE_AT from it
local drawnAt

local function wanted()
    return ns.Get("map.transportTimes") and ns.Get("map.transportWindow") and true or false
end

-- The dock's own place name ("Grom'gol"): the place its first route names it, else its zone.
local function placeOf(dock)
    for _, d in ipairs(dock.to) do
        if d.route then return TT.PlaceName(d.route, d.side) end
    end
    return Map.ZoneName(dock.point.map)
end

local function place(f)
    f:ClearAllPoints()
    local s = AmisiaDB and AmisiaDB.settings
    local pos = s and type(s.map) == "table" and s.map.transportPos
    if type(pos) == "table" and type(pos[1]) == "string" and type(pos[3]) == "number" and type(pos[4]) == "number" then
        f:SetPoint(pos[1], UIParent, type(pos[2]) == "string" and pos[2] or pos[1], pos[3], pos[4])
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, -220)
    end
end

-- How to measure, where nothing is measured yet: the window has the menu for it.
local function howTo()
    return L["Noch nicht gemessen: einmal mitfahren, oder beim Ablegen hier Rechtsklick und 'Legt jetzt ab' wählen."]
end

-- The rows of the window: { { left, right, r, g, b, route, side } } and the grey line, for the dock or the ride.
local function content()
    local ride = TT.Ride()
    if ride then
        local st = TT.State(ride.route, ride.to)
        local p = TT.Params(ride.route)
        local w = ride.to == "A" and p.wA or p.wB
        local time, c = "?", { 0.6, 0.6, 0.6 }
        if st.known and w then
            time, c = (st.calc and "~" or "") .. TT.Clock(st.kind == "arrive" and st.secs or 0), { 1, 1, 1 }
        end
        local note = st.entry and TT.SourceText(st.entry) or howTo()
        if st.known and st.calc then note = L["%s; ~ Runde berechnet"]:format(note) end
        return TT.PlaceName(ride.route, ride.to), { { L["Ankunft"], time, c[1], c[2], c[3] } }, note
    end
    if not at then return nil end
    local rows, note, measured = Map.DockTimes(at)
    if not measured then note = howTo() end
    return placeOf(at), rows, note
end

local function redraw()
    if not win then return end
    local title, rows, note = content()
    if not title then return end
    local S = ns.Theme.TRANSPORT
    win.title:SetText(title)
    local need = win.title:GetStringWidth() - S.TIME_W
    for i, r in ipairs(rows) do
        local row = win.rows[i]
        if not row then
            row = CreateFrame("Frame", nil, win)
            row:SetHeight(S.ROW_H)
            row.left = ns.W.Text(row, ns.Theme.FONT.head, S.W - 2 * S.PAD - S.TIME_W)
            row.left:SetPoint("LEFT", 0, 0)
            if row.left.SetWordWrap then row.left:SetWordWrap(false) end
            row.right = ns.W.Text(row, ns.Theme.FONT.text, S.TIME_W)
            row.right:SetPoint("RIGHT", 0, 0)
            row.right:SetJustifyH("RIGHT")
            win.rows[i] = row
        end
        row.left:SetText(r[1])
        need = math.max(need, row.left:GetStringWidth())
        row.right:SetText(r[2])
        row.right:SetTextColor(r[3], r[4], r[5])
        row.route, row.side = r.route, r.side
        row:Show()
    end
    for i = #rows + 1, #win.rows do win.rows[i]:Hide() end
    -- as wide as the longest line needs: a long place name is not cut
    local width = math.max(S.W, math.min(S.MAX_W, math.ceil(need) + S.TIME_W + 2 * S.PAD))
    win:SetWidth(width)
    win.title:SetWidth(width - 2 * S.PAD)
    for i = 1, #rows do win.rows[i].left:SetWidth(width - 2 * S.PAD - S.TIME_W) end
    local list = { win.title }
    for i = 1, #rows do list[#list + 1] = { win.rows[i], gap = i == 1 and S.GAP or 0 } end
    list[#list + 1] = { win.note, gap = S.NOTE_GAP }
    win.note:SetWidth(width - 2 * S.PAD)
    win.note:SetText(note or "")
    win.note:SetHeight(0)
    win.note:SetHeight(math.max(S.NOTE_H, math.ceil(win.note:GetStringHeight() or 0)))
    local bottom = ns.W.Column(win, list, 0, S.PAD, -S.TOP, { right = S.PAD })
    win:SetHeight(math.floor(-bottom + S.PAD + 0.5))
    drawnAt = GetTime()
end
TW.Redraw = redraw

local function hideWindow()
    win:Hide()
    ns.msg(L["Fenster an Anlegern aus. Wieder an: Einstellungen, Karte und Wegpunkt."])
end

-- The menu: per destination of the dock the measurement by hand, then off and the settings.
function TW.MenuEntries()
    local entries = {}
    local seen = {}
    for _, d in ipairs(at and at.to or {}) do
        if d.route and not seen[d.route] then
            seen[d.route] = true
            local line = Map.DockLine(at, d)
            entries[#entries + 1] = { L["Legt jetzt ab: %s"]:format(line), function()
                TT.Manual(d.route, d.side, "d")
                redraw()
            end }
            entries[#entries + 1] = { L["Liegt jetzt an: %s"]:format(line), function()
                TT.Manual(d.route, d.side, "a")
                redraw()
            end }
        end
    end
    entries[#entries + 1] = { L["Fenster ausblenden"], function()
        ns.Set("map.transportWindow", false)
        if win then hideWindow() end
    end }
    entries[#entries + 1] = { L["Einstellungen"], function()
        if ns.ShowSettingsSection then ns.ShowSettingsSection("map") end
    end }
    return entries
end

local function make()
    local W, T = ns.W, ns.Theme
    local S = T.TRANSPORT
    local f = CreateFrame("Button", "AmisiaTransportTimer", UIParent)
    f:SetSize(S.W, 80)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:RegisterForClicks("RightButtonUp")
    W.Flat(f, 0, 0, 0, S.SHADE)
    W.Border(f, T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.5)
    f.title = W.Text(f, T.FONT.title, S.W - 2 * S.PAD)
    f.title:SetHeight(S.HEAD_H)
    f.note = W.Text(f, T.FONT.hint, S.W - 2 * S.PAD, true)
    f.note:SetHeight(S.NOTE_H)
    f.note:SetJustifyV("TOP")
    f.rows = {}
    f:SetScript("OnDragStart", function(self)
        if InCombatLockdown and InCombatLockdown() then return end
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        local s = AmisiaDB and AmisiaDB.settings
        if s and point then
            s.map = type(s.map) == "table" and s.map or {}
            s.map.transportPos = { point, relPoint or point, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    f:SetScript("OnClick", function(self, button)
        if button == "RightButton" then W.Menu(self, TW.MenuEntries()) end
    end)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        -- what the times mean, and what the clicks do
        GameTooltip:AddLine(L["Abfahrten"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Weiß: Zeit bis zur Ankunft hier."], 1, 1, 1)
        GameTooltip:AddLine(L["Grün \"legt ab\": liegt an, Zeit bis zur Abfahrt."], 0.3, 0.9, 0.3)
        GameTooltip:AddLine(L["~ geschätzt (Runde berechnet oder vor dem Wochenreset gemessen), ? noch nicht gemessen."], 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L["Ziehen: verschieben. Rechtsklick: Abfahrt von Hand melden, ausblenden."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:Hide()
    place(f)
    return f
end

-- What the window does with one sample of the probe (nil: no place, the switch off).
function TW.Update(s)
    if not wanted() or not s or s.taxi then
        at, awaySince = nil, nil
        if win then win:Hide() end
        return
    end
    local ride = TT.Ride()
    local dock, yd = TT.NearestDock(s.cont, s.wx, s.wy)
    if not ride then
        if dock and yd <= SHOW_AT then
            at, awaySince = dock, nil
        elseif at then
            local d = Map.Distance(at.point, { cont = s.cont, wx = s.wx, wy = s.wy })
            if not d or d > HIDE_AT then
                awaySince = awaySince or GetTime()
                if GetTime() - awaySince >= LINGER then at, awaySince = nil, nil end
            else
                awaySince = nil
            end
        end
    end
    if not ride and not at then
        if win then win:Hide() end
        return
    end
    win = win or make()
    if not win:IsShown() or not drawnAt or GetTime() - drawnAt >= REDRAW - 1e-6 then redraw() end
    win:Show()
end

-- Puts the window back to its start (ns.ResetPositions): the dragged place is forgotten.
function ns.ResetTransportWindowPosition()
    local s = AmisiaDB and AmisiaDB.settings
    if s and type(s.map) == "table" then s.map.transportPos = nil end
    if win then place(win) end
end

ns.Listen("TRANSPORT_TICK", function(s) TW.Update(s) end)
ns.Listen("TRANSPORT_TIMES", function() if win and win:IsShown() then redraw() end end)
ns.Listen("SETTING", function(path)
    if (path == "map.transportWindow" or path == "map.transportTimes") and win and not wanted() then
        at, awaySince = nil, nil
        win:Hide()
    end
end)
end)
