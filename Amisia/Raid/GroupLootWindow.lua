-- The master looter's window "Plündermeister" (F-301, D-226, AmisiaGroupLootFrame, tokens T.GROUPLOOT): the
-- qualities that go to him, how many raiders take part, and each raider with his state (GroupLoot.lua's
-- GL.Rows; whoever does not pass stands first). Opens at the start, from the own portrait's menu, the page
-- Rolls and /amisia beute; closing it ends nothing, the button below does. No protected frame.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local S = T.GROUPLOOT
local GL = ns.GroupLoot

local GW = {}
GL.Window = GW
local F

local function refresh()
    if not F or not F:IsShown() then return end
    local rows, yes = GL.Rows()
    local running = GL.Running()
    for q, c in pairs(F.checks) do c:SetChecked(ns.Get("grouploot.q" .. q)) end
    F.status:SetText(running and L["%d von %d passen automatisch"]:format(yes, #rows) or L["Läuft nicht."])
    F.list:SetItems(rows)
    F.go:SetText(running and L["Beenden"] or L["Starten"])
    W.FitChip(F.go, S.BUTTON_W)
end

local function build()
    local inner = S.W - 2 * T.WINDOW_PAD
    F = W.Window("AmisiaGroupLootFrame", S.W, S.H, { title = L["Plündermeister"], strata = "HIGH", onShow = refresh,
        resize = { minW = S.MIN_W, minH = S.MIN_H, maxW = S.MAX_W, maxH = S.MAX_H, fit = function(f, _, h)
            f.list:Fit(math.floor((h - S.LIST_Y - S.LIST_BOTTOM) / S.ROW_H))
        end } })
    F:SetPoint("CENTER", UIParent, "CENTER", S.X, 0)
    F.head = W.Text(F, T.FONT.hint, inner)
    F.head:SetPoint("TOPLEFT", T.WINDOW_PAD, -S.HEAD_Y)
    F.head:SetText(L["Diese Items bekommst du:"])
    F.checks, F.labels = {}, {}
    for i, q in ipairs({ 2, 3, 4 }) do
        local x = T.WINDOW_PAD + (i - 1) * S.CHECK_W
        local c = W.Toggle(F, function(v)
            ns.Set("grouploot.q" .. q, v)
            refresh()
        end)
        c:SetPoint("TOPLEFT", x, -S.CHECK_Y)
        F.checks[q] = c
        local t = W.Text(F, T.FONT.body, S.CHECK_W - T.TOGGLE - 8)
        t:SetPoint("LEFT", c, "RIGHT", 4, 0)
        t:SetText(GL.QualityName(q))
        F.labels[q] = t
    end
    F.status = W.Text(F, T.FONT.body, inner)
    F.status:SetPoint("TOPLEFT", T.WINDOW_PAD, -S.STATUS_Y)
    F.list = W.List(F, S.ROWS, S.ROW_H, function(r)
        r.name = W.Text(r, T.FONT.body, S.NAME_W)
        r.name:SetPoint("LEFT", 6, 0)
        r.state = W.Text(r, T.FONT.body)
        r.state:SetPoint("LEFT", r.name, "RIGHT", 6, 0)
        r.state:SetPoint("RIGHT", -6, 0)
    end, function(r, e)
        r.name:SetText(ns.ClassColored(e.name, e.class))
        r.state:SetText((e.s == "Y" and T.GREEN or e.s == "P" and T.GREY or e.s == "off" and T.GREY or T.RED) .. e.text .. "|r")
    end)
    F.list:SetPoint("TOPLEFT", T.WINDOW_PAD, -S.LIST_Y)
    F.list:SetPoint("TOPRIGHT", -(T.WINDOW_PAD + T.SCROLLBAR_GAP + 8), -S.LIST_Y)
    F.go = W.Button(F, L["Starten"], S.BUTTON_W, function()
        if GL.Running() then GL.Stop() else GL.Start() end
        refresh()
    end)
    F.go:SetPoint("BOTTOMRIGHT", -T.WINDOW_PAD, S.BOTTOM)
end

function GW.Show()
    if not F then build() end
    F:Show()
    refresh()
end
function GW.Shown() return F ~= nil and F:IsShown() end

ns.Listen("GROUPLOOT", function()
    if GL.Running() or GL.Session() then GL.SyncSign() end
    refresh()
end)
end)
