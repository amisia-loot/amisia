-- Amisia gear window (/amisia gear): class, spec and source switches, an overview with the best item
-- per slot for every level range, and a list of one range with names, sources and alternatives.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local Gear = ns.Gear
local W, T = ns.W, ns.Theme
local GOLD = W.GOLD
local W_WIDTH, W_HEIGHT = 820, 640
local PORTRAIT = "Interface\\AddOns\\Amisia\\Media\\Icons\\Amisia"
-- the class row starts right of the portrait (it reaches x 57, y -55), the spec chips 26 px after it
local CLASS_X, SPEC_X = 64, 408
local ROW_H = 26
local SLOT_W = 92
local QUALITY = T.QUALITY_HEX
local FILTERS = {
    { key = "Q", label = "Quests" }, { key = "D", label = "Dungeons" }, { key = "C", label = L["Berufe"] },
    { key = "V", label = L["Händler"] }, { key = "W", label = L["Weltdrops"] }, { key = "A", label = "AH" },
    { key = "P", label = "PvP" }, { key = "B", label = L["Ingenieur"] },
}
local CLASS_ICON = {
    WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
}

local F, overview, listView, altPanel, statusText
local classButtons, specButtons, filterButtons = {}, {}, {}
local kindButton, factionButton, viewButtons, colLabel = nil, nil, {}, nil
-- the link that offers the weighting "Raid" (F-225), and whether this session has shown it already
local raidHint, raidHintSeen
local cells, colHeads, listRows, altRows = {}, {}, {}, {}
local results = {}          -- column index -> Gear.Best result
local selSlot = "HEAD"
local refreshPending = false

local function settings()
    AmisiaDB.settings.gear = AmisiaDB.settings.gear or {}
    local g = AmisiaDB.settings.gear
    local _, myClass = UnitClass("player")
    g.class = g.class or myClass or "WARRIOR"
    g.view = g.view or "overview"
    if g.sources == nil then g.sources = { Q = true, D = true, C = true, V = true, W = false, A = true, P = false, B = false } end
    -- the realistic sources (D-59): random world drops off once, the player may switch them on again
    if g.srcRule ~= 2 then g.sources.W, g.srcRule = false, 2 end
    if g.faction == nil then
        g.faction = ns.OwnFaction() == "H" and "H" or "A"
    end
    -- a saved column outside the table (an edited file, an older table) would index nothing
    local col = tonumber(g.col)
    if not (col and col >= 1 and col <= #Gear.COLUMNS and col == math.floor(col)) then
        g.col = Gear.ColumnOf(UnitLevel and UnitLevel("player") or 1)
    else
        g.col = col
    end
    g.specs = g.specs or {}
    return g
end

function Gear.ColumnOf(level)
    for i, c in ipairs(Gear.COLUMNS) do
        if level <= c[2] then return i end
    end
    return #Gear.COLUMNS
end

-- The level a column is planned for: its upper end, but in the column the player is in, the
-- player's own level, so nothing shows that needs a level (or a quest) they have not reached yet.
function Gear.ColumnLevel(col, class)
    local lo, hi = Gear.COLUMNS[col][1], Gear.COLUMNS[col][2]
    local my = UnitLevel and UnitLevel("player") or 0
    local _, myClass = UnitClass("player")
    if class == myClass and my >= lo and my < hi then return my end
    return hi
end

local function opts(col)
    local g = settings()
    local spec = g.specs[g.class] or (Gear.Specs(g.class)[1] or {}).key
    return {
        class = g.class, spec = spec, kind = ns.Get("bis.kind"), faction = g.faction ~= "both" and g.faction or nil,   -- l10n-ok: setting key
        sources = g.sources, level = Gear.ColumnLevel(col, g.class),
    }
end

local function classColor(token)
    local c = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(token)
    if c and c.r then return c.r, c.g, c.b end
    c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local function itemInfo(id)
    local name, link, q, _, _, _, _, _, _, icon = C_Item.GetItemInfo(id)
    return name, link, q, icon or Gear.Icon(id)
end

local function coloredName(id)
    local name, _, q = itemInfo(id)
    local row = Gear.Item(id)
    q = q or (row and row[5]) or 1
    return ("|c%s%s|r"):format(QUALITY[q] or QUALITY[1], name or Gear.ScanName(id) or (row and row.name) or ("Item " .. id))
end

---------------------------------------------------------------------------
-- Widgets (Widgets.lua loads before this file)
---------------------------------------------------------------------------

local text, flat, border, setBorderColor = W.Text, W.Flat, W.Border, W.SetBorderColor

local function quality(id)
    local _, _, q = itemInfo(id)
    local row = Gear.Item(id)
    return q or (row and row[5]) or 1
end

local function qualityRGB(q)
    local hex = (QUALITY[q] or QUALITY[1]):sub(3)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------

-- pick: the BiS pick the option is (Gear.Best's e.pick), shown with its note; its source stands in
-- when the data knows none.
local function showItemTooltip(owner, id, score, extra, pick)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local _, link = itemInfo(id)
    if link then
        GameTooltip:SetHyperlink(link)
    else
        GameTooltip:SetItemByID(id)
        Gear.ScanTooltip(GameTooltip, id, owner, function() showItemTooltip(owner, id, score, extra, pick) end)
    end
    GameTooltip:AddLine(" ")
    if pick and ns.BisPickText then
        GameTooltip:AddLine(ns.BisPickText(pick), 0.25, 1, 0.4, true)
    end
    local fx = Gear.EffectText(id)
    if fx then GameTooltip:AddLine(L["Effekt nicht gewertet: %s"]:format(fx), 0.6, 0.6, 0.6, true) end
    local o = opts(settings().col)
    local srcs = Gear.Sources(id, o)
    if #srcs == 0 then srcs = Gear.Sources(id) end
    GameTooltip:AddLine(L["Quelle"], GOLD[1], GOLD[2], GOLD[3])
    for i, rec in ipairs(srcs) do
        if i > 6 then
            GameTooltip:AddLine(L["... und %d weitere"]:format(#srcs - 6), 0.6, 0.6, 0.6)
            break
        end
        GameTooltip:AddLine(Gear.SourceText(rec), 1, 1, 1, true)
    end
    if #srcs == 0 and pick and type(pick.src) == "string" then GameTooltip:AddLine(pick.src, 1, 1, 1, true) end
    local row = Gear.Item(id)
    if row and row[6] == 2 then GameTooltip:AddLine(L["Beim Anlegen gebunden: auch im Auktionshaus zu finden."], 0.6, 0.8, 1, true) end
    if score then GameTooltip:AddDoubleLine(L["Wertung"], ("%.0f"):format(score), GOLD[1], GOLD[2], GOLD[3], 1, 1, 1) end
    if extra then GameTooltip:AddLine(extra, 0.6, 0.6, 0.6, true) end
    GameTooltip:AddLine(L["Shift-Klick: Link in den Chat"], 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function itemClick(id)
    if not id then return end
    local _, link = itemInfo(id)
    if link and HandleModifiedItemClick and ((IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown())) then
        HandleModifiedItemClick(link)
        return true
    end
    return false
end

---------------------------------------------------------------------------
-- Computing
---------------------------------------------------------------------------

-- One column through ns.BisFor (Bis.lua): the same calculation as the simulation, with the
-- table's faction and source switches.
local function bestOf(col)
    local o = opts(col)
    return ns.BisFor(o.class, o.spec, o.level, o)
end

-- What the results were computed for: the BiS stamp (gear, talents, settings, item data) and the
-- window's choices. A reopen or a click that changes none of them computes nothing.
local computedKey
local function computeKey()
    local g = settings()
    local spec = g.specs[g.class] or (Gear.Specs(g.class)[1] or {}).key
    local src = {}
    for k, v in pairs(g.sources) do src[#src + 1] = tostring(k) .. "=" .. tostring(v) end
    table.sort(src)
    return table.concat({ tostring(ns.BisStamp()), tostring(g.view), tostring(g.col), tostring(g.class), tostring(spec),
        tostring(ns.Get("bis.kind")), tostring(g.faction), table.concat(src, ","),   -- l10n-ok: setting key
        tostring(UnitLevel and UnitLevel("player")) }, "|")
end

-- force: compute even with the same key (item data arrived).
local function compute(force)
    local key = computeKey()
    if not force and key == computedKey then return end
    results = {}
    local g = settings()
    if g.view == "overview" then
        for c = 1, #Gear.COLUMNS do results[c] = bestOf(c) end
    else
        results[g.col] = bestOf(g.col)
    end
    computedKey = key
end

-- The equipped item's score, when the window shows the player's own class.
local function equippedScore(slot, col)
    local g = settings()
    local _, myClass = UnitClass("player")
    if g.class ~= myClass or not GetInventoryItemLink then return nil, nil end
    local link = GetInventoryItemLink("player", slot.inv)
    if not link then return nil, nil end
    return Gear.ScoreLink(link, slot.key, opts(col)), link
end

---------------------------------------------------------------------------
-- Overview
---------------------------------------------------------------------------

local function buildOverview(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", 14, -132)
    f:SetPoint("BOTTOMRIGHT", -14, 30)
    local cols = #Gear.COLUMNS
    local cellW = math.floor((W_WIDTH - 28 - SLOT_W) / cols)
    for c = 1, cols do
        local h = CreateFrame("Button", nil, f)
        h:SetSize(cellW, 18)
        h:SetPoint("TOPLEFT", SLOT_W + (c - 1) * cellW, 0)
        h.label = text(h, T.FONT.head)
        h.label:SetPoint("CENTER")
        h.label:SetJustifyH("CENTER")
        local lo, hi = Gear.COLUMNS[c][1], Gear.COLUMNS[c][2]
        h.label:SetText(lo == hi and tostring(lo) or (lo .. "-" .. hi))
        -- the own level range glows like a chosen row of the recipe list
        h.mark = W.SelectBar(h)
        local hl = h:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        h:SetScript("OnClick", function()
            settings().col = c
            settings().view = "list"
            ns.GearRefresh(true)
        end)
        h:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(L["Level %s"]:format(self.label:GetText()), 1, 0.82, 0)
            GameTooltip:AddLine(L["Klick: diesen Bereich als Liste mit Quellen und Alternativen"], 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        colHeads[c] = h
    end
    for r, slot in ipairs(Gear.SLOTS) do
        local y = -20 - (r - 1) * ROW_H
        local band = f:CreateTexture(nil, "BACKGROUND")
        band:SetPoint("TOPLEFT", 0, y)
        band:SetSize(W_WIDTH - 28, ROW_H - 1)
        band:SetColorTexture(1, 1, 1, (r % 2 == 0) and 0.03 or 0.055)
        local label = text(f, T.FONT.head, SLOT_W - 6)
        label:SetPoint("TOPLEFT", 6, y - 7)
        label:SetText(slot.name)
        cells[r] = {}
        for c = 1, cols do
            local b = CreateFrame("Button", nil, f)
            b:SetSize(ROW_H - 3, ROW_H - 3)
            b:SetPoint("TOPLEFT", SLOT_W + (c - 1) * cellW + math.floor((cellW - ROW_H + 3) / 2), y - 1)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetPoint("TOPLEFT", 1, -1)
            b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
            b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            b.edges = border(b, 1, 1, 1, 0.5)
            b.up = b:CreateTexture(nil, "OVERLAY")
            b.up:SetSize(9, 9)
            b.up:SetPoint("TOPRIGHT", 2, 2)
            b.up:SetColorTexture(0.3, 0.9, 0.4, 1)
            b.up:Hide()
            -- the own character has it (worn, bags or bank)
            b.own = b:CreateTexture(nil, "OVERLAY")
            b.own:SetSize(11, 11)
            b.own:SetPoint("TOPLEFT", -2, 2)
            b.own:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
            b.own:Hide()
            b.lvl = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
            b.lvl:SetPoint("BOTTOMRIGHT", 1, 0)
            b.empty = text(b, T.FONT.hint)
            b.empty:SetPoint("CENTER")
            b.empty:SetText("-")
            local hl = b:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetColorTexture(1, 1, 1, 0.15)
            b:SetScript("OnEnter", function(self)
                if self.id then
                    local note
                    if self.slotKey == "MAINHAND" and self.plan == "2H" then note = L["Zweihänder schlägt Waffenhand + Schildhand."] end
                    showItemTooltip(self, self.id, self.score, note, self.pick)
                elseif self.note then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(self.note, 0.8, 0.8, 0.8, true)
                    GameTooltip:Show()
                end
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b:SetScript("OnClick", function(self)
                if itemClick(self.id) then return end
                selSlot = slot.key
                settings().col = c
                settings().view = "list"
                ns.GearRefresh(true)
            end)
            b.slotKey = slot.key
            cells[r][c] = b
        end
    end
    return f
end

local function fillOverview()
    local g = settings()
    local myCol = Gear.ColumnOf(UnitLevel and UnitLevel("player") or 1)
    local _, myClass = UnitClass("player")
    for c, h in ipairs(colHeads) do
        if c == myCol and g.class == myClass then h.mark:Show() else h.mark:Hide() end
    end
    -- the own play style (F-124) keeps the upgrade dot off items it leaves out
    local own = g.class == myClass and ns.PlayStyle and ns.PlayStyle.Count() > 0 and ns.BisOpts() or nil
    for r, slot in ipairs(Gear.SLOTS) do
        for c, b in ipairs(cells[r]) do
            local res = results[c]
            local list = res and res[slot.key]
            local e = list and list[1]
            b.plan = res and res.plan
            b.note = nil
            b.pick = e and e.pick or nil
            if e then
                local _, _, _, icon = itemInfo(e[1])
                b.id, b.score = e[1], e[2]
                b.icon:SetTexture(icon or 134400)
                b.icon:Show()
                local q = quality(e[1])
                local rr, gg, bb = qualityRGB(q)
                setBorderColor(b.edges, rr, gg, bb, 0.9)
                local row = Gear.Item(e[1])
                b.lvl:SetText(row and row[4] > 0 and row[4] or "")
                b.empty:Hide()
                -- only upgrades over what the player wears, in the player's own range
                local mine, link = nil, nil
                if c == myCol then mine, link = equippedScore(slot, c) end
                if mine and own and ns.PlayStyle.Blocks(e[1], own) then mine = nil end
                if ns.Get("bis.upgradeDot") and mine and ns.BisIsUpgrade(e[2] - mine, mine) and link and ns.ItemID(link) ~= e[1] then b.up:Show() else b.up:Hide() end   -- l10n-ok: setting key
                if g.class == myClass and ns.BisOwned and ns.BisOwned(e[1]) then b.own:Show() else b.own:Hide() end
            else
                b.id, b.score = nil, nil
                b.icon:Hide()
                b.lvl:SetText("")
                b.up:Hide()
                b.own:Hide()
                setBorderColor(b.edges, 1, 1, 1, 0.08)
                b.empty:Show()
                if slot.key == "OFFHAND" and res and res.plan == "2H" then
                    b.note = L["Zweihänder in der Waffenhand"]
                    b.empty:SetText("2H")
                else
                    b.empty:SetText("-")
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- List of one range
---------------------------------------------------------------------------

local LIST_W = 540

local function buildList(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", 14, -132)
    f:SetPoint("BOTTOMRIGHT", -14, 30)
    local head = CreateFrame("Frame", nil, f)
    head:SetSize(LIST_W, 18)
    head:SetPoint("TOPLEFT")
    local function col(p, x, w, label, template)
        local fs = text(p, template or T.FONT.head, w)
        fs:SetPoint("LEFT", x, 0)
        if label then fs:SetText(label) end
        return fs
    end
    col(head, 6, 80, "Slot")
    col(head, 90, 200, "Item")
    col(head, 294, 28, L["Lvl"])
    col(head, 326, 172, L["Quelle"])
    col(head, 498, 40, L["Wert"])
    for r, slot in ipairs(Gear.SLOTS) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(LIST_W, ROW_H - 1)
        b:SetPoint("TOPLEFT", 0, -20 - (r - 1) * ROW_H)
        flat(b, 1, 1, 1, (r % 2 == 0) and 0.03 or 0.055)
        b.sel = W.SelectBar(b)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        b.slot = col(b, 6, 80, slot.name)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(20, 20)
        b.icon:SetPoint("LEFT", 90, 0)
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.name = col(b, 114, 176, nil, T.FONT.text)
        b.lvl = col(b, 294, 28, nil, T.FONT.text)
        b.src = col(b, 326, 170, nil, T.FONT.text)
        b.score = col(b, 498, 40, nil, T.FONT.text)
        b.slotKey = slot.key
        b:SetScript("OnEnter", function(self) if self.id then showItemTooltip(self, self.id, self.value, self.note, self.pick) end end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self)
            if itemClick(self.id) then return end
            selSlot = self.slotKey
            ns.GearRefresh(false)
        end)
        listRows[r] = b
    end

    -- the details beside the list in Forever's inset, as the profession window's
    altPanel = W.Inset(f)
    altPanel:SetPoint("TOPLEFT", LIST_W + 10, 0)
    altPanel:SetPoint("BOTTOMRIGHT", 0, 0)
    altPanel.fill(1, 1, 1, 0.03)
    altPanel.title = text(altPanel, T.FONT.title, 230)
    altPanel.title:SetPoint("TOPLEFT", 8, -6)
    altPanel.note = text(altPanel, T.FONT.hint, 230)
    altPanel.note:SetPoint("TOPLEFT", 8, -24)
    altPanel.note:SetWordWrap(true)
    for i = 1, 13 do
        local b = CreateFrame("Button", nil, altPanel)
        b:SetSize(234, 30)
        b:SetPoint("TOPLEFT", 4, -50 - (i - 1) * 31)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(22, 22)
        b.icon:SetPoint("LEFT", 4, 0)
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.name = text(b, T.FONT.text, 160)
        b.name:SetPoint("TOPLEFT", 32, -2)
        b.src = text(b, T.FONT.hint, 200)
        b.src:SetPoint("TOPLEFT", 32, -15)
        b.score = text(b, T.FONT.text, 40)
        b.score:SetPoint("TOPRIGHT", -4, -2)
        b.score:SetJustifyH("RIGHT")
        b:SetScript("OnEnter", function(self) if self.id then showItemTooltip(self, self.id, self.value) end end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self) itemClick(self.id) end)
        altRows[i] = b
    end
    return f
end

local function bestSourceText(id, o, pick)
    local srcs = Gear.Sources(id, o)
    local rec = srcs[1]
    if not rec then return (pick and type(pick.src) == "string") and pick.src or "" end
    local more = #srcs > 1 and (" |cff8f86a3+%d|r"):format(#srcs - 1) or ""
    return Gear.SourceText(rec, true) .. more
end

local function fillList()
    local g = settings()
    local res = results[g.col]
    local o = opts(g.col)
    local lo, hi = Gear.COLUMNS[g.col][1], Gear.COLUMNS[g.col][2]
    colLabel:SetText(L["Level %s"]:format(lo == hi and tostring(lo) or (lo .. "-" .. hi))
        .. (o.level < hi and L[" |cff8f86a3(bis Level %d, deine Stufe)|r"]:format(o.level) or ""))
    for r, slot in ipairs(Gear.SLOTS) do
        local b = listRows[r]
        local list = res and res[slot.key]
        local e = list and list[1]
        if slot.key == selSlot then b.sel:Show() else b.sel:Hide() end
        b.note = nil
        b.pick = e and e.pick or nil
        if e then
            local _, _, _, icon = itemInfo(e[1])
            b.id, b.value = e[1], e[2]
            b.icon:SetTexture(icon or 134400)
            b.icon:Show()
            b.name:SetText(coloredName(e[1]) .. (e.pick and L[" |cff8f86a3(BiS-Empfehlung)|r"] or ""))
            local row = Gear.Item(e[1])
            b.lvl:SetText(row and row[4] > 0 and row[4] or "-")
            b.src:SetText(bestSourceText(e[1], o, e.pick))
            local mine, link = equippedScore(slot, g.col)
            if mine and link and ns.ItemID(link) ~= e[1] then
                local gain = e[2] - mine
                b.score:SetText(gain >= 1 and ("|cff4fd06a+%d|r"):format(math.floor(gain + 0.5)) or ("%.0f"):format(e[2]))
                -- a percentage only means something when the worn item scores at all
                b.note = L["Angelegt: %.0f, dieses Item: %.0f%s"]:format(mine, e[2],
                    mine >= 20 and ("  (%+d %%)"):format(math.floor(gain / mine * 100 + 0.5)) or "")
            else
                b.score:SetText(("%.0f"):format(e[2]))
            end
        else
            b.id, b.value = nil, nil
            b.icon:Hide()
            b.lvl:SetText("")
            b.score:SetText("")
            b.src:SetText("")
            if slot.key == "OFFHAND" and res and res.plan == "2H" then
                b.name:SetText("|cff8f86a3" .. L["Zweihänder in der Waffenhand"] .. "|r")
            else
                b.name:SetText("|cff8f86a3" .. L["nichts gefunden"] .. "|r")
            end
        end
    end

    -- alternatives for the selected slot
    local slotName
    for _, s in ipairs(Gear.SLOTS) do if s.key == selSlot then slotName = s.name end end
    altPanel.title:SetText(L["Alternativen: %s"]:format(slotName or ""))
    local list = res and res[selSlot] or {}
    local note = ""
    if selSlot == "MAINHAND" and res then
        if res.plan == "2H" then
            note = L["Zweihänder %.0f gegen Waffenhand + Schildhand %.0f"]:format(res.twoHandScore or 0, res.oneHandScore or 0)
        elseif res.twoHandScore then
            note = L["Waffenhand + Schildhand %.0f gegen Zweihänder %.0f"]:format(res.oneHandScore or 0, res.twoHandScore or 0)
        end
    end
    altPanel.note:SetText(note)
    for i, b in ipairs(altRows) do
        local e = list[i]
        if e then
            local _, _, _, icon = itemInfo(e[1])
            b.id, b.value, b.pick = e[1], e[2], e.pick
            b.icon:SetTexture(icon or 134400)
            b.name:SetText(coloredName(e[1]) .. (e.pick and L[" |cff8f86a3(BiS-Empfehlung)|r"] or ""))
            local row = Gear.Item(e[1])
            b.src:SetText(((row and row[4] > 0) and ("L" .. row[4] .. "  ") or "") .. bestSourceText(e[1], o, e.pick))
            b.score:SetText(("%.0f"):format(e[2]))
            b:Show()
        else
            b.id, b.pick = nil, nil
            b:Hide()
        end
    end
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------

local function updateControls()
    local g = settings()
    for token, b in pairs(classButtons) do
        local on = token == g.class
        setBorderColor(b.edges, on and 1 or 0.3, on and 0.82 or 0.3, on and 0 or 0.3, on and 1 or 0.6)
        b.icon:SetDesaturated(not on)
        b.icon:SetAlpha(on and 1 or 0.7)
    end
    local specs = Gear.Specs(g.class)
    local cur = g.specs[g.class] or (specs[1] and specs[1].key)
    local row = {}
    for i, b in ipairs(specButtons) do
        local sp = specs[i]
        if sp then
            b.key = sp.key
            b.label:SetText(L[sp.name])
            W.FitChip(b, 60)
            row[#row + 1] = b
            b:SetOn(sp.key == cur)
            b:Show()
        else
            b:Hide()
        end
    end
    W.Row(F, row, T.CHIP_GAP, SPEC_X, -46)
    local sp = Gear.SpecInfo(g.class, cur)
    kindButton.label:SetText(sp and sp.all and L["Gewichtung: eigene"]
        or L["Gewichtung: %s"]:format(Gear.KindText(g.class, cur, ns.Get("bis.kind"))))   -- l10n-ok: setting key
    kindButton:SetOn(true)
    -- a character at the raid's level still on Speedrun is offered "Raid", once a session
    local raid = Gear.RaidModel()
    raidHint:SetShown(raid ~= nil and not raidHintSeen and ns.Get("bis.kind") == "Speedrun"   -- l10n-ok: setting key
        and (tonumber(ns.Plain(UnitLevel("player"))) or 1) >= (raid.level or 60))
    factionButton.label:SetText(g.faction == "A" and L["Allianz"] or g.faction == "H" and "Horde" or L["Beide"])
    factionButton:SetOn(true)
    for _, b in ipairs(filterButtons) do b:SetOn(g.sources[b.key] and true or false) end
    viewButtons.overview:SetOn(g.view == "overview")
    viewButtons.list:SetOn(g.view == "list")
    local r, gg, bb = classColor(g.class)
    F:SetTitle(L["Ausrüstung |cff%02x%02x%02x%s|r"]:format(r * 255, gg * 255, bb * 255, Gear.CLASS_NAMES[g.class] or g.class))
    colLabel:SetShown(g.view == "list")
    F.prevCol:SetShown(g.view == "list")
    F.nextCol:SetShown(g.view == "list")
    F.prevCol:SetEnabled(g.col > 1)
    F.nextCol:SetEnabled(g.col < #Gear.COLUMNS)
end

local function updateStatus()
    local g = settings()
    local res = results[g.col] or results[1]
    local loading = Gear.Loading()
    local total, missing = 0, 0
    for _, r in pairs(results) do total, missing = math.max(total, r.total), math.max(missing, r.missing) end
    if loading > 0 or missing > 0 then
        statusText:SetText(L["|cffe0a344Lade Itemdaten vom Server ...|r %d offen"]:format(math.max(loading, missing)))
    else
        statusText:SetText(L["%d passende Items bewertet. Shift-Klick verlinkt, Klick zeigt Quellen und Alternativen."]:format(total))
    end
    if not res then statusText:SetText("") end
end

-- recompute: false keeps the results; otherwise they are computed when their key changed (force:
-- always).
function ns.GearRefresh(recompute, force)
    if not F or not F:IsShown() then return end
    if recompute ~= false then compute(force) end
    updateControls()
    local g = settings()
    if g.view == "overview" then
        overview:Show(); listView:Hide()
        fillOverview()
    else
        overview:Hide(); listView:Show()
        fillList()
    end
    updateStatus()
end

-- While item data arrives, redraw at most once a second.
local pagePending
Gear.OnData(function()
    local cur = ns.CurrentPage and ns.CurrentPage()
    if not pagePending and (cur == "gear" or cur == "dungeons" or cur == "raidjournal") then
        pagePending = true
        C_Timer.After(1, function() pagePending = false; ns.Refresh() end)
    end
    if not F or not F:IsShown() or refreshPending then return end
    refreshPending = true
    C_Timer.After(1, function()
        refreshPending = false
        ns.GearRefresh(true, true)
    end)
end)

local function build()
    -- the client's portrait frame with the Amisia portrait and the profession ground; the strata of
    -- the main window (FULLSCREEN), below roll and soft-reserve windows (FULLSCREEN_DIALOG). The
    -- side tab of the main window follows it.
    F = W.Window("AmisiaGearFrame", W_WIDTH, W_HEIGHT, { portrait = PORTRAIT, strata = "FULLSCREEN",
        background = "Profession-Background-Overview",
        onShow = function() ns.GearRefresh(true) end,
        onVisibility = function() if ns.UpdateSideTabs then ns.UpdateSideTabs() end end })
    F:SetPoint("CENTER")

    -- class row, right of the portrait
    for i, token in ipairs(ns.GEAR_WEIGHTS.order) do
        local b = CreateFrame("Button", nil, F)
        b:SetSize(30, 30)
        b:SetPoint("TOPLEFT", CLASS_X + (i - 1) * 36, -42)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexture("Interface\\Icons\\ClassIcon_" .. CLASS_ICON[token])
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.edges = border(b, 0.3, 0.3, 0.3, 0.6)
        b:SetScript("OnClick", function()
            settings().class = token
            ns.GearRefresh(true)
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(Gear.CLASS_NAMES[token], classColor(token))
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        classButtons[token] = b
    end
    -- spec chips (placed in updateControls)
    for i = 1, 4 do
        local b = W.Tab(F, "", nil)   -- the specs as text tabs (D-67)
        b:SetScript("OnClick", function(self)
            settings().specs[settings().class] = self.key
            ns.GearRefresh(true)
        end)
        specButtons[i] = b
    end

    -- second row: weighting, faction, sources
    -- weighting and faction switch on a click: quiet links naming the value (D-67)
    kindButton = W.Link(F, "", function()
        -- round through the weightings; "Eigene" only where the shown spec has a chosen own set (F-230)
        local g = settings()
        local spec = g.specs[g.class] or (Gear.Specs(g.class)[1] or {}).key
        ns.Set("bis.kind", ns.NextKind(ns.Get("bis.kind"), Gear.OwnPick(g.class, spec) ~= nil))   -- l10n-ok: setting key
        ns.GearRefresh(true)
    end)
    kindButton:SetPoint("TOPLEFT", 14, -82)
    -- the chip's own hover look stays
    kindButton:SetScript("OnEnter", function(self)
        self:SetOver(true)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["Gewichtung"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Speedrun bewertet Schaden höher, Hardcore Ausdauer und Rüstung. Heiler und Tanks haben eigene Gewichte."], 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L["Raid rechnet einen Bosskampf auf Stufe 60: Ziel drei Stufen höher, Mana kaum knapp."], 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L["Eigene rechnet mit deinem gewählten Satz (Ausrüstungsplaner > Optionen > Gewichte); ohne Satz wie Speedrun."], 0.8, 0.8, 0.8, true)
        -- the shown range is below the raid's level: say what counts there
        local r, o = Gear.RaidModel(), opts(settings().col)
        if r and o.kind == "Raid" and o.level < (r.level or 60) then
            GameTooltip:AddLine(L["Raid gilt ab Stufe %d, bis dahin Speedrun."]:format(r.level or 60), 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    kindButton:SetScript("OnLeave", function(self)
        self:SetOver(false)
        GameTooltip:Hide()
    end)
    factionButton = W.Link(F, "", function()
        local g = settings()
        g.faction = g.faction == "A" and "H" or g.faction == "H" and "both" or "A"
        ns.GearRefresh(true)
    end)
    factionButton:SetPoint("LEFT", kindButton, "RIGHT", T.TAB_GAP, 0)
    local prev = factionButton
    for i, fdef in ipairs(FILTERS) do
        local b = W.TabCheck(F, fdef.label, function(self)
            local g = settings()
            g.sources[self.key] = not g.sources[self.key]
            ns.GearRefresh(true)
        end)
        b.key = fdef.key
        W.FitChip(b, 62)
        b:SetPoint("LEFT", prev, "RIGHT", i == 1 and 2 * T.TAB_GAP or T.TAB_GAP, 0)
        prev = b
        filterButtons[i] = b
    end

    -- third row: view, range, status
    viewButtons.overview = W.Tab(F, L["Übersicht"], function()
        settings().view = "overview"
        ns.GearRefresh(true)
    end)
    viewButtons.overview:SetPoint("TOPLEFT", 14, -108)
    viewButtons.list = W.Tab(F, L["Liste"], function()
        settings().view = "list"
        ns.GearRefresh(true)
    end)
    viewButtons.list:SetPoint("LEFT", viewButtons.overview, "RIGHT", T.TAB_GAP, 0)
    -- the column steps: the client's dropdown button turned left and right
    F.prevCol = ns.W.ArrowButton(F, "left", 22, function()
        local g = settings()
        g.col = math.max(1, g.col - 1)
        ns.GearRefresh(true)
    end)
    F.prevCol:SetPoint("LEFT", viewButtons.list, "RIGHT", 14, 0)
    colLabel = text(F, T.FONT.title, 90)
    colLabel:SetPoint("LEFT", F.prevCol, "RIGHT", 6, 0)
    colLabel:SetJustifyH("CENTER")
    F.nextCol = ns.W.ArrowButton(F, "right", 22, function()
        local g = settings()
        g.col = math.min(#Gear.COLUMNS, g.col + 1)
        ns.GearRefresh(true)
    end)
    F.nextCol:SetPoint("LEFT", colLabel, "RIGHT", 6, 0)
    local mine = W.Link(F, L["Mein Charakter"], function()
        local g = settings()
        local _, myClass = UnitClass("player")
        g.class = myClass or g.class
        g.col = Gear.ColumnOf(UnitLevel("player") or 1)
        ns.GearRefresh(true)
    end)
    mine:SetPoint("TOPRIGHT", -14, -108)
    mine:SetOn(false)
    raidHint = W.Link(F, L["Für Raids: Gewichtung Raid"], function()
        ns.Set("bis.kind", "Raid")   -- l10n-ok: setting key
        ns.GearRefresh(true)
    end)
    raidHint:SetPoint("RIGHT", mine, "LEFT", -T.TAB_GAP, 0)
    raidHint:SetOn(false)
    raidHint:Hide()
    W.Tooltip(raidHint, L["Gewichtung"], L["Raid rechnet einen Bosskampf auf Stufe 60: Ziel drei Stufen höher, Mana kaum knapp."])
    -- shown once: closing the window with the link on it is that once
    F:HookScript("OnHide", function() if raidHint:IsShown() then raidHintSeen = true end end)

    overview = buildOverview(F)
    listView = buildList(F)

    statusText = text(F, T.FONT.hint, W_WIDTH - 28)
    statusText:SetPoint("BOTTOMLEFT", 14, 10)

    -- the parts the layout tests read
    F.classButtons, F.specButtons, F.filterButtons = classButtons, specButtons, filterButtons
    F.kindButton, F.factionButton, F.viewButtons, F.mine = kindButton, factionButton, viewButtons, mine
    F.raidHint = raidHint
    F.colLabel, F.statusText, F.overview, F.listView = colLabel, statusText, overview, listView
    F.altPanel, F.colHeads, F.listRows = altPanel, colHeads, listRows
end

-- Test hook: the cells of the overview; the raid link's "shown this session" taken back.
ns._gearFrame = { cells = function() return cells end, resetRaidHint = function() raidHintSeen = nil end }

function ns.ResetGearPosition()
    if F then F:ClearAllPoints(); F:SetPoint("CENTER") end
end

function ns.ToggleGearFrame()
    if not Gear.Available() then
        -- the data files load only in WoW Forever (TOC load condition)
        ns.msg(L["Die Ausrüstungstabelle ist nicht verfügbar."])
        return
    end
    if not F then build() end
    if F:IsShown() then F:Hide() else F:Show() end
end

-- /amisia gear item <link>: what the planner reads from an item, to check the numbers.
function ns.GearDebug(arg)
    if not Gear.Available() then return end
    local id = ns.ItemID(arg) or tonumber(arg)
    if not id then
        ns.msg(L["Aufruf: /amisia gear item <Item-Link>"])
        return
    end
    local s = Gear.ReadStats(arg:find("item:") and arg or id)
    if not s then
        ns.msg(L["Keine Daten für %d, gleich nochmal versuchen."]:format(id))
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        return
    end
    local parts = {}
    for k, v in pairs(s) do
        if k ~= "CLASSES" then parts[#parts + 1] = k .. "=" .. v end
    end
    table.sort(parts)
    ns.msg(("%d: %s"):format(id, table.concat(parts, " ")))
    -- what the client itself answered, so a stat name the planner does not know shows up
    local raw = C_Item.GetItemStats(arg:find("item:") and arg or ("item:" .. id))
    if raw then
        local rawParts = {}
        for k, v in pairs(raw) do rawParts[#rawParts + 1] = (Gear.STAT[k] and "" or "|cffe0a344?|r") .. k .. "=" .. tostring(v) end
        table.sort(rawParts)
        ns.msg("Client: " .. table.concat(rawParts, " "))
    end
    local g = settings()
    local o = opts(g.col)
    local row = Gear.Item(id)
    local kind = row and Gear.GROUP_PLACE[Gear.GROUP[row[1]]]
    local w = Gear.Weights(o.class, o.spec, o.kind, o.level)
    ns.msg(L["Wertung %s/%s bei Level %d: %s%s"]:format(o.class, o.spec or "?", o.level, ns.Num(Gear.Score(s, w, o.level, kind, o.class), 1),
        row and "" or L[" (nicht in der Tabelle)"]))
end

ns.RegisterSlash("gear", { args = L["[item <Link>]"], desc = L["Ausrüstungstabelle (WoW Forever)"],
    run = function(rest)
        local sub, arg = rest:match("^(%S+)%s*(.*)$")
        if sub and sub:lower() == "item" then ns.GearDebug(arg) else ns.ToggleGearFrame() end
    end })
end)
