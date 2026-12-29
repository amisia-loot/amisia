-- Ruf & Währungen (tab Charaktere, key "charrep", F-402, D-308): a table with one column per own character. Pictures choose reputation (the standing in
-- its colour, the exact numbers in the tooltip) or currencies (the amount, and the sum). Read by Gear/CharRep.lua; nothing is kept here but
-- settings.window.chars.rep = "coins" (nil: reputation).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C = ns.Chars
local S = T.CHARS
local GREY = T.GREY

local TABS = { { "rep", L["Ruf##Charaktere"], S.TAB_ICONS.rep, L["Welcher Charakter bei welcher Fraktion wie weit ist."] },
    { "coins", L["Währungen"], S.TAB_ICONS.coins, L["Wie viel jeder Charakter von einer Währung hat."] } }

local page, cols

-- A standing in its colour; "Freundlich 3.400 / 6.000" with the numbers.
function C.RepText(x, whole)
    local s = S.REP_COLORS[x[1]] .. (ns.Prof.STANDING[x[1]] or "?") .. "|r"
    if whole and x[3] > 0 then s = s .. " " .. C.Thousands(x[2]) .. " / " .. C.Thousands(x[3]) end
    return s
end

local function cellTooltip(self)
    local r, item = cols.shown[self.col], self:GetParent().item
    local x = r and item and item.by[r.name]
    if not r or not item then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(item.name, 1, 0.82, 0)
    GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
    if type(x) == "table" then
        GameTooltip:AddLine(C.RepText(x, true), 1, 1, 1)
    elseif x then
        GameTooltip:AddLine(C.Thousands(x), 1, 1, 1)
    else
        GameTooltip:AddLine(item.best and L["Noch kein Ruf bei dieser Fraktion."] or L["Hat nichts davon."], 0.85, 0.85, 0.85, true)
    end
    GameTooltip:Show()
end

local function buildRow(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(S.REP_ICON, S.REP_ICON)
    row.icon:SetPoint("LEFT", T.LAYOUT.TEXT_X, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = W.Text(row, T.FONT.text)
    row.sum = W.Text(row, T.FONT.text, S.REP_SUM_W)
    row.sum:SetPoint("LEFT", T.LAYOUT.TEXT_X + S.REP_W - S.REP_SUM_W - 14, 0)
    row.sum:SetJustifyH("RIGHT")
    row.cells = {}
    for i = 1, cols.MAX do
        local c = CreateFrame("Frame", nil, row)
        c:SetSize(S.COL_W - 4, S.REP_H - 1)
        c:SetPoint("LEFT", cols.X + (i - 1) * S.COL_W, 0)
        c:EnableMouse(true)
        c.col = i
        c.text = W.Text(c, T.FONT.text, S.COL_W - 4)
        c.text:SetPoint("LEFT")
        c:SetScript("OnEnter", cellTooltip)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.cells[i] = c
    end
end

local function fillRow(row, item)
    local coin = item.sum ~= nil
    local x = T.LAYOUT.TEXT_X + (coin and S.REP_ICON + T.LAYOUT.ITEM_GAP or 0)
    row.icon:SetShown(coin)
    if coin then row.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark") end
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", x, 0)
    row.name:SetWidth(T.LAYOUT.TEXT_X + S.REP_W - 8 - x - (coin and S.REP_SUM_W + 10 or 0))
    row.name:SetText(item.name)
    row.sum:SetText(coin and (T.LABEL .. C.Thousands(item.sum) .. "|r") or "")
    for i, c in ipairs(row.cells) do
        local r = cols.shown[i]
        c:SetShown(r ~= nil)
        if r then
            local v = item.by[r.name]
            c.text:SetText(type(v) == "table" and C.RepText(v) or v and C.Thousands(v) or (GREY .. "-|r"))
        end
    end
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    f:Bands({ "row" })
    f.tabs = C.IconTabs(f, TABS, function(key)
        C.PageState().rep = key == "coins" and key or nil
        ns.Refresh()
    end)
    cols = C.CharColumns(f, L["Name"], S.REP_W)
    f:Place(1, f.tabs.items, { f.range, f.prev, f.next })
    cols.Heads()
    f:Footer({ "hint" })
    f.list = f:List(S.REP_ROWS, S.REP_H, buildRow, fillRow, { fill = true })
    f.empty = f:Empty()
    W.FollowWidth(f, function() if page:IsVisible() then ns.RefreshSoon() end end)
    return f
end

local function refresh(f)
    local key = C.PageState().rep or "rep"
    f.tabs:Choose(key)
    local field, chars = key == "coins" and "coins" or "reps", {}
    for _, r in ipairs(C.All()) do
        if r.e and (r.e[field] or "") ~= "" then chars[#chars + 1] = r end
    end
    C.ByLevel(chars)
    local rows = key == "coins" and C.CoinRows(chars) or C.RepRows(chars)
    if f.shownKey ~= key then f.list.offset = 0 end
    f.shownKey = key
    cols.Set(chars, #rows > 0)
    f.heads.first.label:SetText(key == "coins" and L["Währung"] or L["Fraktion"])
    f.list:SetItems(rows)
    f.empty:Set(L["Noch nichts bekannt"], L["Amisia liest Ruf und Währungen, sobald du einen Charakter spielst."])
    f.empty:SetShown(#rows == 0)
    f.hint:SetText(key == "coins" and L["Gelb steht, was alle zusammen haben. Fehlt eine Währung, klappe im Spiel ihre Überschrift einmal auf."]
        or L["Die Maus auf einem Rang zeigt den genauen Stand. Fehlt eine Fraktion, klappe im Spiel ihre Überschrift einmal auf."])
end

ns.RegisterPanel{ key = "charrep", label = L["Ruf & Währungen"], sub = L["Wie weit jeder Charakter bei den Fraktionen ist und welche Währungen er hat."],
    icon = S.TAB_ICONS.rep, order = 83, group = "characters", forever = true, create = build, refresh = refresh }

ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(function()
    return page ~= nil and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == "charrep"
end, 1))
end)
