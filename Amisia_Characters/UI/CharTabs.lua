-- The pictures that choose a part of a page (F-398, D-306): a row of small game icons, the chosen one bright in a gold frame with its name
-- beside it, the others dim; the name of each in its tooltip. C.IconTabs(parent, { { key, label, icon, tip } }, onPick) gives
-- { buttons by key, items = for page:Place, Choose(key) }.
local ADDON, ns = ...
ns.Load(function()
local W, T = ns.W, ns.Theme
local C = ns.Chars
local S = T.CHARS

function C.IconTabs(parent, defs, onPick)
    local tabs = { buttons = {}, items = {} }
    for i, d in ipairs(defs) do
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(S.TAB, S.TAB)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 1, -1)
        b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        b.icon:SetTexture(d[3])
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.edges = W.Border(b, 0, 0, 0, 1)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.15)
        W.Tooltip(b, d[2], d[4])
        b:SetScript("OnClick", function() onPick(d[1]) end)
        b.key = d[1]
        tabs.buttons[d[1]] = b
        tabs.items[i] = i > 1 and { b, gap = S.TAB_GAP } or b
    end
    tabs.name = W.Text(parent, T.FONT.title, S.TAB_NAME_W)
    tabs.items[#tabs.items + 1] = { tabs.name, gap = S.TAB_NAME_GAP }
    function tabs:Choose(key)
        for i, d in ipairs(defs) do
            local on = d[1] == key
            local b = self.buttons[d[1]]
            b.on = on
            b:SetAlpha(on and 1 or S.TAB_DIM)
            local g = on and T.GOLD or S.TAB_EDGE
            W.SetBorderColor(b.edges, g[1], g[2], g[3], 1)
            if on then self.name:SetText(defs[i][2]) end
        end
    end
    return tabs
end
end)
