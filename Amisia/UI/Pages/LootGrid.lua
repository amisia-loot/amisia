-- Loot-Tabelle (key "lootgrid", F-417, D-316): a row per character, a column per slot with the best item it was awarded there, its item level and how many
-- there were; a click on a row lists all of them. Only officers have the page (the user, 2026-12-29); its list would give a raider the own characters only
-- (as on Vergaben, D-36), should it ever be shown to one.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local LG = ns.LootGrid
local S = T.LOOTGRID
local GREY = T.GREY

local range, inst, classPick, query = "all", "all", "all", ""   -- kept until logout
local sortCol, sortDesc = "n", true
local open = {}          -- [character key] = true: its items are listed
local showCsv, csvText = false, ""
local missing = false    -- an item without a name yet
local page
local totals = {}        -- the shown table's items and characters per slot

local function classColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    return c and c.colorStr or "ffffffff"
end
local function className(class)
    local names = ns.Gear.CLASS_NAMES
    return names and names[class] or class or "?"
end

local function qualityOf(item)
    local name, _, q = ns.ItemInfo(item)
    if not name then missing = true end
    local known = AmisiaDB and AmisiaDB.itemNames and AmisiaDB.itemNames[item]
    local row = not q and ns.Gear.Item(item)
    return q or (known and (known.q or 0) > 0 and known.q) or (row and tonumber(row[5])) or 1
end

-- The columns' width: a wider window gives its room to the slots.
local function colW()
    return math.min(S.COL_MAX, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - S.FIRST_X) / #LG.SLOTS))
end
local function slotX(i) return S.FIRST_X + (i - 1) * colW() end

local function itemLine(e)
    return W.ItemLabel(e.item), ("%s%s · %s"):format(e.lvl and (L["iLvl %d"]:format(e.lvl) .. " · ") or "", ns.BossShown(e.src, e.inst), ns.FmtDay(e.t))
end

local function cellTip(self)
    local c = self:GetParent().item
    c = c and c.char
    if not c then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddDoubleLine(LG.SLOT_NAME[self.slot], ("|c%s%s|r"):format(classColor(c.class), c.name), 1, 0.82, 0, 1, 1, 1)
    local list = c.by[self.slot]
    if not list then
        GameTooltip:AddLine(L["Noch nichts für diesen Platz bekommen."], 0.6, 0.6, 0.6)
    else
        for i = 1, math.min(#list, S.TIP_ROWS) do
            local name, what = itemLine(list[i])
            GameTooltip:AddLine(name .. (list[i].kind ~= "-" and (GREY .. " " .. list[i].kind .. "|r") or ""), 1, 1, 1)
            GameTooltip:AddLine("     " .. what, 0.6, 0.6, 0.6)
        end
        if #list > S.TIP_ROWS then GameTooltip:AddLine(L["und %d weitere"]:format(#list - S.TIP_ROWS), 0.6, 0.6, 0.6) end
    end
    GameTooltip:Show()
end

local function toggle(row)
    local c = row.item and row.item.char
    if not c then return end
    open[c.key] = not open[c.key] or nil
    ns.Refresh()
end

local function buildCell(row, slot)
    local c = CreateFrame("Button", nil, row)
    c:SetSize(S.ICON, S.ICON)
    c.slot = slot
    c.bg = W.Flat(c, S.EMPTY[1], S.EMPTY[2], S.EMPTY[3], S.EMPTY[4])
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetPoint("TOPLEFT", 1, -1)
    c.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    c.edges = W.Border(c, S.EDGE[1], S.EDGE[2], S.EDGE[3], 1)
    -- the item level on a dark plate at the lower edge, how many items at the upper right
    c.plate = c:CreateTexture(nil, "ARTWORK", nil, 2)
    c.plate:SetPoint("BOTTOMLEFT", 1, 1)
    c.plate:SetPoint("BOTTOMRIGHT", -1, 1)
    c.plate:SetHeight(S.PLATE_H)
    c.plate:SetColorTexture(S.PLATE[1], S.PLATE[2], S.PLATE[3], S.PLATE[4])
    c.lvl = W.Text(c, T.FONT.text, S.ICON - 2)
    c.lvl:SetPoint("BOTTOM", 0, 0)
    c.lvl:SetJustifyH("CENTER")
    c.badge = c:CreateTexture(nil, "ARTWORK", nil, 2)
    c.badge:SetPoint("TOPRIGHT", -1, -1)
    c.badge:SetSize(S.BADGE_W, S.PLATE_H)
    c.badge:SetColorTexture(S.PLATE[1], S.PLATE[2], S.PLATE[3], S.PLATE[4])
    c.count = W.Text(c, T.FONT.head, S.BADGE_W)
    c.count:SetPoint("CENTER", c.badge, "CENTER", 0, 0)
    c.count:SetJustifyH("CENTER")
    local hl = c:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.15)
    c:RegisterForClicks("LeftButtonUp")
    c:SetScript("OnEnter", cellTip)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    c:SetScript("OnClick", function(self)
        if self.item and ns.ItemKit.modifiedClick(self.item) then return end
        toggle(row)
    end)
    return c
end

local function placeCells(row)
    local w = colW()
    if row.colW == w then return end
    row.colW = w
    for i, c in ipairs(row.cells) do
        c:ClearAllPoints()
        c:SetPoint("LEFT", slotX(i) + math.floor((w - S.ICON) / 2), 0)
    end
end

local function buildRow(row)
    row.sign = row:CreateTexture(nil, "ARTWORK")
    row.sign:SetSize(S.SIGN, S.SIGN)
    row.sign:SetPoint("LEFT", S.SIGN_X, 0)
    W.Cells(row, S.COLS)
    row.cells = {}
    for i, k in ipairs(LG.SLOTS) do row.cells[i] = buildCell(row, k) end
    placeCells(row)
    -- a listed item of an opened character
    W.Cells(row, S.LINE_COLS)
    row:RegisterForClicks("LeftButtonUp")
    row:SetScript("OnClick", function(self)
        local e = self.item and self.item.e
        if e then ns.ItemKit.modifiedClick(e.item) else toggle(self) end
    end)
    row:SetScript("OnEnter", function(self)
        local it = self.item
        if not it then return end
        if it.e then
            ns.ItemKit.itemTooltip(self, it.e.item)
            return
        end
        local c = it.char
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(("|c%s%s|r"):format(classColor(c.class), c.name), 1, 1, 1)
        GameTooltip:AddLine(L["%s · %d Items in %d Raids"]:format(className(c.class), c.n, c.raids), 0.85, 0.85, 0.85)
        if c.avg then GameTooltip:AddLine(L["Itemstufe im Schnitt: %s"]:format(ns.Num(c.avg, 1)), 0.85, 0.85, 0.85) end
        local none = {}
        for _, k in ipairs(LG.SLOTS) do if k ~= "OTHER" and not c.by[k] then none[#none + 1] = LG.SLOT_NAME[k] end end
        if #none > 0 and c.n > 0 then GameTooltip:AddLine(L["Noch nichts für: %s"]:format(table.concat(none, ", ")), 0.6, 0.6, 0.6, true) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function fillCell(c, list)
    local e = list and list[1]
    c.item = e and e.item or nil
    c.icon:SetShown(e ~= nil)
    c.plate:SetShown(e ~= nil and e.lvl ~= nil)
    c.lvl:SetText(e and e.lvl and tostring(math.floor(e.lvl + 0.5)) or "")
    c.badge:SetShown(e ~= nil and #list > 1)
    c.count:SetText(e and #list > 1 and tostring(#list) or "")
    local rgb = S.EDGE
    if e then
        c.icon:SetTexture(ns.Gear.Icon(e.item) or S.QUESTION)
        rgb = T.QUALITY_RGB[qualityOf(e.item)] or T.QUALITY_RGB[1]
    end
    W.SetBorderColor(c.edges, rgb[1], rgb[2], rgb[3], 1)
end

local function fillRow(row, it)
    local e, c = it.e, it.char
    row.sign:SetShown(c ~= nil and c.n > 0)
    for _, col in ipairs(S.COLS) do row[col[1]]:SetShown(c ~= nil) end
    for _, col in ipairs(S.LINE_COLS) do row[col[1]]:SetShown(e ~= nil) end
    placeCells(row)
    for i, k in ipairs(LG.SLOTS) do
        row.cells[i]:SetShown(c ~= nil)
        if c then fillCell(row.cells[i], c.by[k]) end
    end
    if c then
        row.sign:SetTexture(open[c.key] and S.MINUS or S.PLUS)
        row.name:SetText(("|c%s%s|r"):format(classColor(c.class), c.name))
        row.n:SetText(c.n > 0 and tostring(c.n) or (GREY .. "0|r"))
        row.avg:SetText(c.avg and tostring(math.floor(c.avg + 0.5)) or (GREY .. "-|r"))
    else
        if not ns.ItemInfo(e.item) then missing = true end
        row.iSlot:SetText(GREY .. LG.SLOT_NAME[e.slot] .. "|r")
        row.iName:SetText(W.ItemLabel(e.item))
        row.iLvl:SetText(e.lvl and tostring(math.floor(e.lvl + 0.5)) or "")
        row.iKind:SetText(e.kind ~= "-" and e.kind or "")
        row.iSrc:SetText(ns.BossShown(e.src, e.inst))
        row.iWhen:SetText(ns.FmtDay(e.t))
    end
end

local function placeHeads(f)
    local w = colW()
    for i, k in ipairs(LG.SLOTS) do
        local b = f.heads[k]
        b:ClearAllPoints()
        b:SetPoint("LEFT", slotX(i), 0)
        b:SetWidth(w)
    end
end

local function create(parent)
    local f = W.Page(parent)
    page = f
    f:Bands({ "row", "line" })
    f:Footer({ { "hint", help = true } })
    f.search = W.SearchBox(f, S.SEARCH_W, function(text)
        query = text or ""
        ns.Refresh()
    end, L["Name oder Item"])
    f.raid = W.Picker(f, S.PICK_W, function(v) inst = v or "all" ns.Refresh() end)
    f.class = W.Picker(f, S.CLASS_W, function(v) classPick = v or "all" ns.Refresh() end)
    f.weeks = W.Tab(f, L["4 Wochen"], function() range = range == "4w" and "all" or "4w" ns.Refresh() end)
    W.FitChip(f.weeks)
    W.Tooltip(f.weeks, L["4 Wochen"], L["Zeigt nur die Raids der letzten 4 Wochen; noch ein Klick zeigt wieder alle."])
    f.csv = W.Link(f, "CSV", function() showCsv = not showCsv ns.Refresh() end)
    W.FitChip(f.csv)
    W.Tooltip(f.csv, "CSV", L["Zeigt die Tabelle als CSV zum Kopieren (Strg+A, Strg+C); noch ein Klick bringt sie zurück."])
    f:Place(1, { f.search, f.raid, f.class }, { f.weeks, f.csv })
    f.state = f:Line(2)

    local cols = {}
    for _, c in ipairs(S.COLS) do cols[#cols + 1] = { c[1], c[2], c[3], c[1] == "name" and L["Spieler"] or c[1] == "n" and L["Zahl##Items"] or L["iLvl##Kopf"], justify = c.justify } end
    for i, k in ipairs(LG.SLOTS) do cols[#cols + 1] = { k, slotX(i), S.ICON, "" } end
    f.head, f.heads = f:Columns(cols, { sort = function(key)
        if sortCol == key then sortDesc = not sortDesc else sortCol, sortDesc = key, key ~= "name" end
        ns.Refresh()
    end })
    W.Tooltip(f.heads.name, L["Spieler"], L["Jeder Charakter, der in einem der Raids war, auch wer noch nichts bekam."] .. " " .. L["Klicken sortiert."])
    W.Tooltip(f.heads.n, "Items", L["Vergebene Items, ohne Bank und Entzaubern."] .. " " .. L["Klicken sortiert."])
    W.Tooltip(f.heads.avg, L["Ø Itemstufe"], L["Die Itemstufe aller bekommenen Items im Schnitt, ohne Rezepte und Sonstiges."] .. " " .. L["Klicken sortiert."])
    for _, k in ipairs(LG.SLOTS) do
        local b = f.heads[k]
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(S.HEAD_ICON, S.HEAD_ICON)
        b.icon:SetPoint("CENTER", 0, 0)
        b.icon:SetTexture(S.HEAD_ART[k])
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b:SetScript("OnEnter", function(self)
            local t = totals[k] or { items = 0, chars = 0 }
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(LG.SLOT_NAME[k], 1, 0.82, 0)
            GameTooltip:AddLine(L["%d Items an %d Charaktere"]:format(t.items, t.chars), 0.85, 0.85, 0.85)
            if k == "OTHER" then GameTooltip:AddLine(L["Rezepte, Questgegenstände und alles, was man nicht anlegt."], 0.6, 0.6, 0.6, true) end
            GameTooltip:AddLine(L["Klicken sortiert."], 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    placeHeads(f)
    f.list = f:List(S.ROWS, S.ROW_H, buildRow, fillRow, { fill = true })
    f.empty = f:Empty()
    f.csvArea = W.ReadOnlyArea(f, function() return csvText end)
    f.csvArea:SetPoint("TOPLEFT", 0, f.top)
    f.csvArea:SetPoint("BOTTOMRIGHT", 0, f:Bottom())
    f.csvArea:Hide()
    W.FollowWidth(f, function()
        placeHeads(f)
        if f:IsVisible() then ns.RefreshSoon() end
    end)
    W.RefreshOnItemNames(function() return missing end, function() return f:IsVisible() end)
    return f
end

local function refresh(f)
    missing = false
    local officer = ns.IsOfficerView()
    local res = LG.Build({ range = range, inst = inst ~= "all" and inst or nil, class = officer and classPick ~= "all" and classPick or nil, text = query })
    totals = res.slots
    LG.Sort(res.chars, sortCol, sortDesc)

    local zones = { { value = "all", text = L["Alle Raids"] } }
    for _, z in ipairs(res.zones) do zones[#zones + 1] = { value = z.id, text = z.name } end
    f.raid:SetValues(zones)
    f.raid:SetValue(inst)
    local classes = {}
    for class in pairs(res.classes) do classes[#classes + 1] = { value = class, text = className(class) } end
    table.sort(classes, function(a, b) return a.text < b.text end)
    table.insert(classes, 1, { value = "all", text = L["Alle Klassen"] })
    f.class:SetValues(classes)
    f.class:SetValue(classPick)
    f.class:SetShown(officer)
    f.weeks:SetOn(range == "4w")
    f.csv:SetText(showCsv and L["Tabelle"] or "CSV")
    W.FitChip(f.csv)
    f:Place(1, { f.search, f.raid, f.class }, { f.weeks, f.csv })
    f.state:SetText(L["%d Charaktere · %d Items · %d Raids"]:format(#res.chars, res.items, res.raids))

    f.csvArea:SetShown(showCsv)
    f.head:SetShown(not showCsv)
    f.list:SetShown(not showCsv)
    f.empty:SetShown(not showCsv and #res.chars == 0)
    if showCsv then
        csvText = LG.CSV(res.chars, className)
        f.csvArea.box:SetText(csvText)
        f.csvArea.box:SetCursorPosition(0)
        f.hint:SetText(L["Strg+A, Strg+C kopiert den Text, z. B. in eine Tabelle."])
        return
    end
    W.MarkSortHead(f.heads, sortCol)
    for _, k in ipairs(LG.SLOTS) do f.heads[k].icon:SetAlpha(k == sortCol and 1 or S.HEAD_ALPHA) end
    local rows = {}
    for _, c in ipairs(res.chars) do
        rows[#rows + 1] = { char = c }
        if open[c.key] then
            for _, k in ipairs(LG.SLOTS) do for _, e in ipairs(c.by[k] or {}) do rows[#rows + 1] = { e = e } end end
        end
    end
    f.list:SetItems(rows)
    if #res.chars == 0 then
        if res.raids == 0 and query == "" then f.empty:Set(L["Noch kein Raid aufgezeichnet"], L["Die Tabelle füllt sich mit jedem Raid, den Amisia aufzeichnet."])
        else f.empty:Set(L["Nichts gefunden"], L["Kein Eintrag passt zu den Filtern."]) end
    end
    f.hint:SetText(officer and L["Je Platz das Item mit der höchsten Itemstufe; die Zahl oben rechts sagt, wie viele es dort gab. Klick auf eine Zeile: alle Items des Charakters. Umschalt-Klick auf ein Item: Link in den Chat."]
        or L["Deine Charaktere. Die Beute anderer sehen nur Offiziere. Klick auf eine Zeile: alle Items des Charakters."])
end

-- Opens the page; with name only that character, opened. Officers only.
function ns.ShowLootGrid(name)
    if not ns.IsOfficerView() then return end
    if type(name) == "string" and name ~= "" then
        query, range, inst, classPick, showCsv = name, "all", "all", "all", false
        open[name:lower()] = true
        if page then page.search:SetText(name) end
    end
    ns.ShowPage("lootgrid")
end

ns.RegisterPanel{ key = "lootgrid", label = L["Loot-Tabelle"], sub = L["Wer für welchen Platz was bekommen hat, mit Itemstufe."],
    icon = "Interface\\Icons\\INV_Chest_Plate16", order = 33.5, group = "raid", officer = true, create = create, refresh = refresh }

ns.RegisterSlash("loottabelle", { en = "loottable", officer = true, args = L["[Name]"], desc = L["Seite Loot-Tabelle öffnen"], run = function(rest) ns.ShowLootGrid(rest) end })
end)
