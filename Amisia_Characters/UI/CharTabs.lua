-- The pictures that choose a part of a page (F-398, D-306): a row of small game icons, the chosen one bright in a gold frame with its name
-- beside it, the others dim; the name of each in its tooltip. C.IconTabs(parent, { { key, label, icon, tip } }, onPick) gives
-- { buttons by key, items = for page:Place, Choose(key) }.
-- C.CharColumns: the columns of a table with one character each (IDs & Abklingzeiten, Ruf & Währungen), as many as fit, arrows turn on.
-- C.GridColumns, C.BuildGridRow: the grid of item icons.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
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

-- The heads of a table on page: a first column of firstW with the head label, then the characters, each S.COL_W wide; page gets range, prev, next (placed by
-- the caller), heads, and turns with ns.Refresh. Returns { MAX, X = where the characters start, shown = the characters with a column, Count(), Set(all) }.
function C.CharColumns(page, label, firstW)
    local m = { X = T.LAYOUT.TEXT_X + firstW, shown = {} }
    local first = 0   -- characters turned past
    m.MAX = math.floor((T.MAIN.W_MAX - T.MAIN.W + T.PAGE_W - T.SCROLL_ROOM - m.X) / S.COL_W)
    function m.Count()
        return math.max(1, math.min(m.MAX, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - m.X) / S.COL_W)))
    end
    local function turn(by)
        first = first + by
        ns.Refresh()
    end
    page.range = W.Text(page, T.FONT.hint, 170)
    page.range:SetJustifyH("RIGHT")
    page.prev = W.ArrowButton(page, "left", T.ARROW_SMALL, function() turn(-m.Count()) end)
    page.next = W.ArrowButton(page, "right", T.ARROW_SMALL, function() turn(m.Count()) end)
    W.Tooltip(page.prev, L["Vorherige Charaktere"])
    W.Tooltip(page.next, L["Weitere Charaktere"])
    function m.Heads()
        local cols = { { "first", T.LAYOUT.TEXT_X, firstW - 8, label } }
        for i = 1, m.MAX do cols[#cols + 1] = { "c" .. i, m.X + (i - 1) * S.COL_W, S.COL_W - 4, "" } end
        local _, heads = page:Columns(cols, { sort = function(key)
            local r = m.shown[tonumber(key:match("%d+")) or 0]
            if r then ns.ShowCharacter(r.name) end
        end })
        page.heads = heads
        for i = 1, m.MAX do
            local b = heads["c" .. i]
            b:SetScript("OnEnter", function(self)
                local r = m.shown[i]
                if not r then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
                GameTooltip:AddLine(L["Klick: Einzelheiten des Charakters"], 0.6, 0.6, 0.6)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
    end
    -- The characters to show; any: whether the table has rows at all.
    function m.Set(all, any)
        local n = m.Count()
        -- whole pages: the last one starts where the arrows bring it
        if first >= #all then first = math.max(0, math.floor((#all - 1) / n) * n) end
        first = math.max(0, first)
        m.shown = {}
        for i = 1, n do m.shown[i] = all[first + i] end
        for i = 1, m.MAX do
            local b, r = page.heads["c" .. i], m.shown[i]
            b:SetShown(r ~= nil)
            -- crest and realm stand in the tooltip
            if r then b.label:SetText(ns.ClassColored(r.name, r.class)) end
        end
        page.heads.first:SetShown(any)
        local more = any and #all > n
        for _, w in ipairs({ page.range, page.prev, page.next }) do w:SetShown(more) end
        page.prev:SetEnabled(first > 0)
        page.next:SetEnabled(first + n < #all)
        page.range:SetText(L["%d bis %d von %d Charakteren"]:format(math.min(first + 1, #all), math.min(first + n, #all), #all))
    end
    return m
end

-- A grid of item icons (Gegenstände, a character's bags): how many stand in a line, and its empty row (a head, buttons made when needed).
function C.GridColumns()
    return math.max(1, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - S.GRID_X + S.GRID_GAP) / (S.GRID + S.GRID_GAP)))
end
function C.BuildGridRow(row)
    row.head = W.Text(row, T.FONT.head, S.LINE_W)
    row.head:SetPoint("BOTTOMLEFT", S.GRID_X, S.GRID_GAP)
    row.buttons = {}
    row.hover:SetAlpha(0)
    row.bg:Hide()
end

-- The pinned character first, then the highest level, then by name.
function C.ByLevel(list)
    local pin = C.PageState().pin
    table.sort(list, function(a, b)
        if (a.name == pin) ~= (b.name == pin) then return a.name == pin end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return a.name < b.name
    end)
    return list
end
end)
