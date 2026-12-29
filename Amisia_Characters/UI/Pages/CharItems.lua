-- Gegenstände (tab Charaktere, key "charitems", F-293, D-219): every item of the own characters (Gear/CharItems.lua)
-- with how many and whose (bags, bank, mail, worn) and the guild bank as last counted. Head: search, one character
-- or all, the place (pictures), quality and gear slot (F-398). An item click opens its menu, Shift links it, Ctrl dresses it up. State: settings.window.chars
-- (who, place, quality, slot; the search is not kept).
-- The place "Getragen" without a search text is a grid (F-410): a row per slot, a column per character that wears something (the
-- class icon in its head, a click opens the character), each cell the item's icon in its quality's frame with its item level; as
-- many columns as fit, arrows turn on. Character, quality and slot pickers go meanwhile; a search text brings the list back.
-- Every other place without a search text is a grid of icons (F-414), as in a character's details: a head per kind of item (the
-- client's own word and how many), under it the icons in their quality's frame with the count, the best quality first; the
-- pickers filter it, the tooltip names the owners. With a search text the list with names and owners stands there. f.items: what is shown.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C, I = ns.Chars, ns.CharItems
local S = T.CHARS
local GREY = T.GREY

local page
local query = ""
local missing = false   -- items without a name at the last look

local PLACES = { { "all", L["Alle Orte"], S.PLACE_ICONS.all }, { "bags", L["Taschen##Filter"], S.PLACE_ICONS.bags }, { "bank", L["Bank##Filter"], S.PLACE_ICONS.bank },
    { "mail", L["Post##Filter"], S.PLACE_ICONS.mail }, { "ah", L["Auktionshaus##Charaktere"], S.PLACE_ICONS.ah },
    { "worn", L["Getragen"], S.PLACE_ICONS.worn } }
local QUALITIES = { { value = "all", text = L["Alle Qualitäten"] }, { value = "grey", text = L["nur graue"] }, { value = 2, text = L["ab grün"] },
    { value = 3, text = L["ab blau"] }, { value = 4, text = L["ab lila"] } }
-- the gear slots by the names of the planner, both rings and trinkets once
local SLOTS, SLOT_KEYS = { { value = "all", text = L["Alle Plätze##Charaktere"] } }, {}
for _, x in ipairs(ns.Gear.SLOTS) do
    local key = x.key == "MAINHAND" and "WEAPON" or x.key:gsub("%d$", "")
    if not SLOT_KEYS[key] then
        SLOT_KEYS[key] = true
        SLOTS[#SLOTS + 1] = { value = key, text = key == "WEAPON" and L["Waffen##Filter"] or x.name }
    end
end

local function state()
    local st = C.PageState()
    if not I.PLACE_TEXT[st.place or ""] then st.place = nil end
    if type(st.who) ~= "string" then st.who = nil end
    if st.quality ~= "grey" and st.quality ~= 2 and st.quality ~= 3 and st.quality ~= 4 then st.quality = nil end
    if not SLOT_KEYS[st.slot or ""] then st.slot = nil end
    return st
end

-- The tooltip of an item of the list or the icons: the item, then its owners unless the item tooltip names them itself (or another
-- addon does, F-327), and what the guild bank holds.
local function itemTip(owner, e)
    ns.ItemKit.itemTooltip(owner, e.item)
    if not I.TipShows(e.item) and not I.OtherShows() then
        local g = S.TIP
        for _, o in ipairs(e.owners) do
            GameTooltip:AddDoubleLine(C.NameText(o.row), ("%d (%s)"):format(o.n, I.PlacesText(o)), 1, 1, 1, g[1], g[2], g[3])
        end
    end
    if owner.inGrid and e.guild then GameTooltip:AddLine(L["Gildenbank %d"]:format(e.guild), 0.6, 0.6, 0.6) end
    GameTooltip:Show()
end

local function buildRow(row)
    W.Cells(row, S.ITEM_COLS)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(S.ITEM_ICON, S.ITEM_ICON)
    row.icon:SetPoint("LEFT", 4, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row:RegisterForClicks("LeftButtonUp")
    row:SetScript("OnEnter", function(self)
        if self.item then itemTip(self, self.item) end
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        local e = self.item
        if not e or ns.ItemKit.modifiedClick(e.item) then return end
        W.Menu(self, ns.SearchIndex.ItemMenu(e.item))
    end)
end

local function fillRow(row, e)
    row.icon:SetTexture(I.Icon(e.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
    if e.name then
        row.name:SetText(("|c%s%s|r"):format(T.QUALITY_HEX[e.q or 1] or "ffffffff", e.name))
    else
        row.name:SetText(GREY .. L["lädt ..."] .. "|r")
    end
    row.n:SetText(e.n > 0 and tostring(e.n) or (GREY .. "0|r"))
    -- a wider window gives its room to the owners
    row.who:SetWidth(S.ITEM_COLS[3][3] + (T.PAGE_W_NOW or T.PAGE_W) - T.PAGE_W)
    row.who:SetText(I.OwnersText(e, state().place))
end

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

-- The icons of bags, bank, mail and all places (F-414)
local function iconColumns()
    return math.max(1, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - S.GRID_X + S.GRID_GAP) / (S.GRID + S.GRID_GAP)))
end

-- The list's items as rows: { head = "Handwerkswaren (37)" }, then lines of at most as many items as fit; the kinds in
-- I.KIND_ORDER, in a kind the best quality first, then by subclass (cloth with cloth) and name.
local function iconRows(list)
    local groups, by = {}, {}
    for _, e in ipairs(list) do
        local class, sub, title = I.KindOf(e.item)
        local g = by[class]
        if not g then
            g = { class = class, title = title, items = {} }
            by[class], groups[#groups + 1] = g, g
        end
        e.sub = sub
        g.items[#g.items + 1] = e
    end
    table.sort(groups, function(a, b)
        local x, y = I.KIND_ORDER[a.class] or 99, I.KIND_ORDER[b.class] or 99
        if x ~= y then return x < y end
        return a.class < b.class
    end)
    local out, n = {}, iconColumns()
    for _, g in ipairs(groups) do
        table.sort(g.items, function(a, b)
            local x, y = a.q or -1, b.q or -1
            if x ~= y then return x > y end
            if a.sub ~= b.sub then return a.sub < b.sub end
            x, y = a.low or "\255", b.low or "\255"
            if x ~= y then return x < y end
            return a.item < b.item
        end)
        out[#out + 1] = { head = ("%s (%d)"):format(g.title, #g.items) }
        for i = 1, #g.items, n do
            local line = {}
            for k = i, math.min(#g.items, i + n - 1) do line[#line + 1] = g.items[k] end
            out[#out + 1] = line
        end
    end
    return out
end

local function countText(n)
    if n <= 1 then return "" end
    if n >= S.BAG_K then return ("%dk"):format(math.floor(n / 1000)) end
    return tostring(n)
end

local function buildIconRow(row)
    row.head = W.Text(row, T.FONT.head, S.LINE_W)
    row.head:SetPoint("BOTTOMLEFT", S.GRID_X, S.GRID_GAP)
    row.buttons = {}
    row.hover:SetAlpha(0)
    row.bg:Hide()
end

local function iconButton(row, i)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(S.GRID, S.GRID)
    b:SetPoint("LEFT", S.GRID_X + (i - 1) * (S.GRID + S.GRID_GAP), 0)
    b.inGrid = true
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.edges = W.Border(b, 1, 1, 1, 1)
    b.count = W.Text(b, "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", -2, 2)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.15)
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnEnter", function(self) if self.e then itemTip(self, self.e) end end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        if not self.e or ns.ItemKit.modifiedClick(self.e.item) then return end
        W.Menu(self, ns.SearchIndex.ItemMenu(self.e.item))
    end)
    return b
end

local function fillIconRow(row, line)
    row.head:SetText(line.head or "")
    local n = line.head and 0 or #line
    for i = 1, n do
        local b = row.buttons[i]
        if not b then
            b = iconButton(row, i)
            row.buttons[i] = b
        end
        local e = line[i]
        b.e = e
        b.icon:SetTexture(I.Icon(e.item) or QUESTION)
        -- only the guild bank has it: dimmed
        b.icon:SetAlpha(e.n > 0 and 1 or S.BAG_DIM)
        local c = T.QUALITY_RGB[e.q or 1] or T.QUALITY_RGB[1]
        W.SetBorderColor(b.edges, c[1], c[2], c[3], 1)
        b.count:SetText(countText(e.n))
        b:Show()
    end
    for i = n + 1, #row.buttons do row.buttons[i]:Hide() end
end

local function buildIcons(f)
    local v = W.Page(f, { view = true })
    -- the footer is the page's: its room stays free
    v.Bottom = function() return f:Bottom() end
    v.list = v:List(S.BAG_ROWS, S.GRID + S.GRID_GAP, buildIconRow, fillIconRow, { fill = true })
    v:Hide()
    return v
end

-- The grid of the worn gear (F-410)
local FIRST_X = 6 + S.EQ_LABEL_W
local MAX_COLS = math.floor((T.MAIN.W_MAX - T.MAIN.W + T.PAGE_W - T.SCROLL_ROOM - FIRST_X) / S.EQ_COL)
local first = 0          -- characters turned past
local shownChars = {}    -- the characters of the columns
local SLOT_ROWS = {}
do
    local names = { SHIRT = L["Hemd"], TABARD = L["Wappenrock##Charaktere"] }
    -- both rings and both trinkets have one name: "Finger 1", "Finger 2"
    for _, x in ipairs(ns.Gear.SLOTS) do
        local nth = x.key:match("%d$")
        names[x.key] = nth and (x.name .. " " .. nth) or x.name
    end
    for _, key in ipairs(I.WORN_SLOTS) do SLOT_ROWS[#SLOT_ROWS + 1] = { key = key, name = names[key] or key } end
end

local function columns()
    return math.max(1, math.min(MAX_COLS, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - FIRST_X) / S.EQ_COL)))
end

-- The characters with a column: everyone who wears something, the pinned one first, then the played one, then by level.
local function wearers()
    local out, pin = {}, C.PageState().pin
    for _, r in ipairs(C.All()) do
        if r.e and type(r.e.worn) == "string" and r.e.worn ~= "" then out[#out + 1] = r end
    end
    table.sort(out, function(a, b)
        if (a.name == pin) ~= (b.name == pin) then return a.name == pin end
        if (a.me or false) ~= (b.me or false) then return a.me == true end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return a.name < b.name
    end)
    return out
end

-- The average item level of what a character wears (shirt and tabard aside): the game's own where the character told it, else of the items shown.
local function wornLevel(r)
    if (tonumber(r.il) or 0) > 0 then return tonumber(r.il) end
    local sum, n = 0, 0
    for key, item in pairs(I.WornBySlot(r.e)) do
        local lvl = key ~= "SHIRT" and key ~= "TABARD" and I.ItemLevel(item)
        if lvl then sum, n = sum + lvl, n + 1 end
    end
    return n > 0 and math.floor(sum / n + 0.5) or nil
end

-- What the page shows: "list" with a search text, else "worn" (the grid of the worn gear) for that place and "icons" for every other.
local function modeOf(st)
    local q = query:match("^%s*(.-)%s*$") or ""
    if #q >= T.MAIN.SEARCH_MIN then return "list" end
    return st.place == "worn" and "worn" or "icons"
end

local function cellTip(self)
    local r, slot = shownChars[self.col], self:GetParent().item
    if not r or not slot then return end
    if self.item then
        ns.ItemKit.itemTooltip(self, self.item)
        GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
    else
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(slot.name, 1, 0.82, 0)
        GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
        GameTooltip:AddLine(L["Nichts angelegt."], 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

local function buildGridRow(row)
    row.slot = W.Text(row, T.FONT.text, S.EQ_LABEL_W - 8)
    row.slot:SetPoint("LEFT", 6, 0)
    row.cells = {}
    for i = 1, MAX_COLS do
        local c = CreateFrame("Button", nil, row)
        c:SetSize(S.EQ_ICON, S.EQ_ICON)
        c:SetPoint("LEFT", FIRST_X + (i - 1) * S.EQ_COL, 0)
        c.col = i
        c.bg = W.Flat(c, S.EQ_EMPTY[1], S.EQ_EMPTY[2], S.EQ_EMPTY[3], S.EQ_EMPTY[4])
        c.icon = c:CreateTexture(nil, "ARTWORK")
        c.icon:SetPoint("TOPLEFT", 1, -1)
        c.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        c.edges = W.Border(c, S.EQ_EDGE[1], S.EQ_EDGE[2], S.EQ_EDGE[3], 1)
        c.plate = c:CreateTexture(nil, "ARTWORK", nil, 2)
        c.plate:SetPoint("BOTTOMLEFT", 1, 1)
        c.plate:SetPoint("BOTTOMRIGHT", -1, 1)
        c.plate:SetHeight(S.EQ_LVL_H)
        c.plate:SetColorTexture(S.EQ_PLATE[1], S.EQ_PLATE[2], S.EQ_PLATE[3], S.EQ_PLATE[4])
        c.lvl = W.Text(c, T.FONT.text, S.EQ_ICON - 2)
        c.lvl:SetPoint("BOTTOM", 0, 1)
        c.lvl:SetJustifyH("CENTER")
        local hl = c:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.15)
        c:RegisterForClicks("LeftButtonUp")
        c:SetScript("OnEnter", cellTip)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        c:SetScript("OnClick", function(self)
            if not self.item or ns.ItemKit.modifiedClick(self.item) then return end
            W.Menu(self, ns.SearchIndex.ItemMenu(self.item))
        end)
        row.cells[i] = c
    end
end

local function fillGridRow(row, slot)
    row.slot:SetText(slot.name)
    local n = columns()
    for i, c in ipairs(row.cells) do
        local r = i <= n and shownChars[i] or nil
        c:SetShown(r ~= nil)
        if r then
            local item = I.WornBySlot(r.e)[slot.key]
            c.item = item
            local info = item and I.NameOf(item, true)
            if item and not info then missing = true end
            local col = item and T.QUALITY_RGB[info and info.q or 1] or S.EQ_EDGE
            W.SetBorderColor(c.edges, col[1], col[2], col[3], 1)
            local lvl = item and I.ItemLevel(item)
            c.icon:SetShown(item ~= nil)
            if item then c.icon:SetTexture(I.Icon(item) or QUESTION) end
            c.plate:SetShown(lvl ~= nil)
            c.lvl:SetText(lvl and tostring(lvl) or "")
        end
    end
end

local function turn(by)
    first = first + by
    ns.Refresh()
end

local function buildGrid(f)
    local v = W.Page(f, { view = true })
    local cols = { { "slot", 6, S.EQ_LABEL_W - 8, L["Platz##Charaktere"] } }
    for i = 1, MAX_COLS do cols[#cols + 1] = { "c" .. i, FIRST_X + (i - 1) * S.EQ_COL, S.EQ_ICON, "" } end
    local _, heads = v:Columns(cols, { sort = function(key)
        local r = shownChars[tonumber(key:match("%d+")) or 0]
        if r then ns.ShowCharacter(r.name) end
    end })
    v.heads = heads
    for i = 1, MAX_COLS do
        local b = heads["c" .. i]
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(S.EQ_HEAD_ICON, S.EQ_HEAD_ICON)
        b.icon:SetPoint("CENTER", 0, 0)
        b:SetScript("OnEnter", function(self)
            local r = shownChars[i]
            if not r then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
            local parts = {}
            if (r.level or 0) > 0 then parts[#parts + 1] = L["Stufe %d"]:format(r.level) end
            local il = wornLevel(r)
            if il then parts[#parts + 1] = L["iLvl %d"]:format(il) end
            if #parts > 0 then GameTooltip:AddLine(table.concat(parts, " · "), 0.85, 0.85, 0.85) end
            GameTooltip:AddLine(L["Klick: Einzelheiten des Charakters"], 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    -- the footer is the page's: its room stays free
    v.Bottom = function() return f:Bottom() end
    v.list = v:List(S.EQ_ROWS, S.EQ_H, buildGridRow, fillGridRow, { fill = true })
    v:Hide()
    return v
end

local function refreshGrid(f)
    local all, n = wearers(), columns()
    -- whole pages: the last one starts where the arrows bring it
    if first >= #all then first = math.max(0, math.floor((#all - 1) / n) * n) end
    first = math.max(0, first)
    shownChars = {}
    for i = 1, n do shownChars[i] = all[first + i] end
    local v = f.grid
    for i = 1, MAX_COLS do
        local b, r = v.heads["c" .. i], shownChars[i]
        b:SetShown(r ~= nil)
        if r then W.SetClassIcon(b.icon, r.class) end
    end
    v.heads.slot:SetShown(#all > 0)
    I.NewLook()
    missing = false
    v.list:SetItems(#all > 0 and SLOT_ROWS or {})
    local more = #all > n
    f.prev:SetShown(more)
    f.next:SetShown(more)
    f.prev:SetEnabled(first > 0)
    f.next:SetEnabled(first + n < #all)
    f.counts:SetText(more and L["%d bis %d von %d Charakteren"]:format(first + 1, math.min(first + n, #all), #all)
        or #all == 1 and L["1 Charakter"] or L["%d Charaktere"]:format(#all))
    f.counts:SetShown(#all > 0)
    f.empty:Set(L["Noch nichts bekannt"], L["Amisia merkt sich Taschen und Ausrüstung jedes Charakters, sobald du ihn spielst, seine Bank und seine Post, sobald du sie öffnest."])
    f.empty:SetShown(#all == 0)
    f.hint:SetText(L["Klick auf ein Item: Menü. Umschalt-Klick: Link, Strg-Klick: Anprobe. Klick auf ein Klassensymbol: der Charakter."])
end

local function whoValues()
    local out = { { value = "all", text = L["Alle Charaktere"] } }
    for _, r in ipairs(C.All()) do
        if r.e and (r.e.bags or r.e.bank or r.e.mail or r.e.worn) then out[#out + 1] = { value = r.name, text = r.name } end
    end
    return out
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    f:Bands({ "row", "row" })
    f.search = W.SearchBox(f, S.SEARCH_W, function(text)
        query = text or ""
        ns.Refresh()
    end, L["Item suchen"])
    -- the list follows every letter
    f.search:HookScript("OnTextChanged", function(self, user)
        if not user then return end
        query = self:GetText() or ""
        ns.Refresh()
    end)
    W.Tooltip(f.search, L["Item suchen"], L["Ab zwei Zeichen. Groß, klein und Umlaute sind egal."])
    f.who = W.Picker(f, S.PICK_W, function(v)
        state().who = v ~= "all" and v or nil
        ns.Refresh()
    end)
    f.tabs = C.IconTabs(f, PLACES, function(key)
        state().place = key ~= "all" and key or nil
        ns.Refresh()
    end)
    f.places = f.tabs.buttons
    f.quality = W.Picker(f, S.PICK_W, function(v)
        state().quality = v ~= "all" and v or nil
        ns.Refresh()
    end)
    f.slot = W.Picker(f, S.PICK_W, function(v)
        state().slot = v ~= "all" and v or nil
        ns.Refresh()
    end)
    f.quality:SetValues(QUALITIES)
    f.slot:SetValues(SLOTS)
    f.counts = W.Text(f, T.FONT.hint, S.COUNT_W)
    f.counts:SetJustifyH("RIGHT")
    f.prev = W.ArrowButton(f, "left", T.ARROW_SMALL, function() turn(-columns()) end)
    f.next = W.ArrowButton(f, "right", T.ARROW_SMALL, function() turn(columns()) end)
    W.Tooltip(f.prev, L["Vorherige Charaktere"])
    W.Tooltip(f.next, L["Weitere Charaktere"])
    f.prev:Hide()
    f.next:Hide()
    f:Place(1, f.tabs.items, { f.counts })
    f:Place(2, { f.search, f.who, f.quality, f.slot })
    f.mode = "list"
    f.head = f:Columns({ { "name", S.ITEM_COLS[1][2], S.ITEM_COLS[1][3], "Item" },
        { "n", S.ITEM_COLS[2][2], S.ITEM_COLS[2][3], L["Anzahl"], justify = "RIGHT" },
        { "who", S.ITEM_COLS[3][2], S.ITEM_COLS[3][3], L["Wer##Charaktere"] } })
    f:Footer({ "hint" })
    f.list = f:List(S.ITEM_ROWS, S.ITEM_H, buildRow, fillRow, { fill = true })
    f.empty = f:Empty()
    f.grid = buildGrid(f)
    f.icons = buildIcons(f)
    -- a grid has as many columns as the window is wide
    W.FollowWidth(f, function() if page:IsVisible() and f.mode ~= "list" then ns.RefreshSoon() end end)
    return f
end

local function refresh(f)
    local st = state()
    local values, known = whoValues(), false
    for _, v in ipairs(values) do if v.value == st.who then known = true end end
    if st.who and not known then st.who = nil end
    if f.search:GetText() ~= query and not f.search:HasFocus() then
        f.search:SetText(query)
        f.search.lastCommit = query
    end
    f.who:SetValues(values)
    f.who:SetValue(st.who or "all")
    f.quality:SetValue(st.quality or "all")
    f.slot:SetValue(st.slot or "all")
    f.tabs:Choose(st.place or "all")
    -- "Getragen" without a search text: the grid, with the arrows where the pickers stood
    local mode = modeOf(st)
    local worn = mode == "worn"
    if (f.mode == "worn") ~= worn then
        if worn then f:Place(2, { f.search }, { f.prev, f.next }) else f:Place(2, { f.search, f.who, f.quality, f.slot }) end
    end
    f.mode = mode
    for _, w in ipairs({ f.who, f.quality, f.slot }) do w:SetShown(not worn) end
    for _, w in ipairs({ f.head, f.list }) do w:SetShown(mode == "list") end
    f.grid:SetShown(worn)
    f.icons:SetShown(mode == "icons")
    f.items = nil
    if worn then return refreshGrid(f) end
    f.prev:Hide()
    f.next:Hide()
    local list, unnamed = I.List({ text = query, place = st.place, char = st.who, quality = st.quality, slot = st.slot })
    missing = unnamed > 0
    f.items = list
    -- another search or choice starts at its top
    local key = table.concat({ query, st.place or "", st.who or "", st.quality or "", st.slot or "" }, "\0")
    if f.shownKey ~= key then f.list.offset, f.icons.list.offset = 0, 0 end
    f.shownKey = key
    if mode == "list" then f.list:SetItems(list) else f.icons.list:SetItems(iconRows(list)) end
    f.counts:SetText(#list == 1 and L["1 Item"] or L["%d verschiedene Items"]:format(#list))
    f.counts:SetShown(#list > 0)
    local r = st.who and C.Find(st.who)
    if #values == 1 then
        f.empty:Set(L["Noch nichts bekannt"], L["Amisia merkt sich Taschen und Ausrüstung jedes Charakters, sobald du ihn spielst, seine Bank und seine Post, sobald du sie öffnest."])
    elseif r and st.place == "bank" and not r.e.bankAt then
        f.empty:Set(L["Bank noch nie geöffnet"], L["Geh mit %s einmal zur Bank, dann steht hier, was darin liegt."]:format(r.name))
    elseif r and st.place == "mail" and not r.e.mailAt then
        f.empty:Set(L["Briefkasten noch nie geöffnet"], L["Geh mit %s einmal zum Briefkasten, dann steht hier, was darin liegt."]:format(r.name))
    else
        f.empty:Set(L["Nichts gefunden"], L["Kein Item passt. Bank und Post kennt Amisia nur, wenn du sie mit dem Charakter einmal geöffnet hast."])
    end
    f.empty:SetShown(#list == 0)
    f.hint:SetText(mode == "list" and L["Klick: Menü. Umschalt-Klick: Link in den Chat. Strg-Klick: Anprobe."]
        or L["Klick: Menü. Umschalt-Klick: Link, Strg-Klick: Anprobe. Ein Suchtext zeigt die Liste mit Namen und Besitzern."])
end

ns.RegisterPanel{ key = "charitems", label = L["Gegenstände"], sub = L["Wer von deinen Charakteren welches Item hat: Taschen, Bank, Post und Ausrüstung."],
    icon = "Interface\\Icons\\INV_Misc_Bag_08", order = 81, group = "characters", forever = true, create = build, refresh = refresh }

local function shown() return page ~= nil and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == "charitems" end
ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(shown, 1))
W.RefreshOnItemNames(function() return missing end, shown)

-- Opens the page with a search text and one character (both optional).
function ns.ShowCharItems(text, who)
    query = tostring(text or "")
    local st = state()
    st.who, st.place, st.quality, st.slot = who, nil, nil, nil
    if page and page.search then
        page.search:ClearFocus()
        page.search:SetText(query)
        page.search.lastCommit = query
    end
    ns.ShowPage("charitems")
end
end)
