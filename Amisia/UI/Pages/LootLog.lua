-- Beute (key "lootlog", F-261, D-194): the loot log of Raid/LootLog.lua, newest first, with a search, a
-- quality filter, the shown rows as CSV to copy (an addon writes no file) and "Leeren". For everyone.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local LL = ns.LootLog
local ROWS, ROW_H = 12, 22

local COLS = { { "when", 6, 92, L["Wann"] }, { "who", 102, 130, L["Spieler"] }, { "what", 236, 214, "Item" },
    { "boss", 454, 130, "Boss" } }
local QUALITIES = { { 3, L["Selten und besser"] }, { 4, L["Episch und besser"] }, { 5, L["Legendär"] } }
local MODE_TEXT = { raid = L["in Raids"], dungeon = L["in Raids und Dungeons"], always = L["überall"] }

local search, minQ = "", 3 -- kept until logout
local showCsv = false
local csvText = ""

local function whenText(t)
    return ns.SoftResShortDate(date("%Y-%m-%d", t)) .. " " .. date("%H:%M", t)
end

local function itemText(e)
    local s = W.ItemIcon(e.id) .. ("|c%s%s|r"):format(T.QUALITY_HEX[e.q or 0] or "ffffffff", LL.ItemName(e))
    if (e.n or 1) > 1 then s = s .. " x" .. e.n end
    return s
end

local function filtered()
    local src, out, words = LL.List(), {}, LL.Words(search)
    for i = #src, 1, -1 do
        if LL.Matches(src[i], minQ, words) then out[#out + 1] = src[i] end
    end
    return out, #src
end

local function setView(f, csv)
    showCsv = csv and true or false
    ns.Refresh()
end

ns.RegisterPanel{ key = "lootlog", label = L["Beute"], sub = L["Die zuletzt geplünderten blauen und besseren Items, zum Suchen und Kopieren."],
    icon = "Interface\\Icons\\INV_Misc_Bag_10", order = 33, group = "raid",
    create = function(parent)
        local f = W.Page(parent)
        local top = f:Bands({ "row", "line" })
        f:Footer({ "hint" })   -- before the list: it ends above the footer
        f.search = W.SearchBox(f, 150, function(text)
            search = text or ""
            ns.Refresh()
        end, L["Suchen"])
        -- the list follows every letter
        f.search:HookScript("OnTextChanged", function(self, user)
            if not user then return end
            search = self:GetText() or ""
            ns.Refresh()
        end)
        W.Tooltip(f.search, L["Suchen"], L["Spieler, Item, Boss oder Instanz; mehrere Wörter müssen alle passen."])
        f.quality = W.Choice(f, 150, function(v)
            minQ = tonumber(v) or 3
            ns.Refresh()
        end)
        f.quality:SetValues(QUALITIES)
        f.quality:SetValue(minQ)
        W.Tooltip(f.quality, L["Qualität"], L["Zeigt nur Items dieser Qualität und besser."])
        f.csv = W.Link(f, "CSV", function() setView(f, not showCsv) end)
        W.FitChip(f.csv)
        W.Tooltip(f.csv, "CSV", L["Zeigt die gefilterten Zeilen als CSV zum Kopieren (Strg+A, Strg+C); noch ein Klick bringt die Liste zurück."])
        f.clear = W.Button(f, L["Leeren"], 80, function()
            W.Confirm(L["Beute leeren"], L["Alle Einträge der Seite Beute löschen? Das lässt sich nicht rückgängig machen."], L["Leeren"], function()
                local n = LL.Clear()
                showCsv = false
                ns.msg(L["Beute geleert (%d Einträge)."]:format(n))
                ns.Refresh()
            end)
        end)
        W.FitChip(f.clear, 80)
        if f.clear.SetMotionScriptsWhileDisabled then f.clear:SetMotionScriptsWhileDisabled(true) end
        W.Tooltip(f.clear, L["Leeren"], L["Löscht nach einer Rückfrage alle Einträge dieser Seite."])
        local right = { f.csv, f.clear }
        if ns.ShowLootGrid then   -- the loot table needs the item data (Forever only)
            f.grid = W.Link(f, L["Loot-Tabelle"], function() ns.ShowLootGrid() end)
            W.FitChip(f.grid)
            W.Tooltip(f.grid, L["Loot-Tabelle"], L["Wer für welchen Platz was bekommen hat, mit Itemstufe."])
            table.insert(right, 1, f.grid)
        end
        f:Place(1, { f.search, f.quality }, right)
        f.state = f:Line(2)
        f.head = f:Columns(COLS)
        f.list = f:List(ROWS, ROW_H, function(r)
            W.Cells(r, COLS)
            r:RegisterForClicks("LeftButtonUp")
            r:SetScript("OnEnter", function(self)
                if not self.item then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink("item:" .. self.item.id)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
            r:SetScript("OnClick", function(self)
                if self.item and IsShiftKeyDown and IsShiftKeyDown() then W.InsertLink(W.ItemLink(self.item.id)) end
            end)
        end, function(r, e)
            r.when:SetText(whenText(e.t))
            r.who:SetText(e.who or "?")
            r.what:SetText(itemText(e))
            r.boss:SetText(e.boss or (e.zone and (T.GREY .. e.zone .. "|r")) or "")
        end, { fill = true })
        f.empty = f:Empty()
        f.csvArea = W.ReadOnlyArea(f, function() return csvText end)
        f.csvArea:SetPoint("TOPLEFT", 0, top)
        f.csvArea:SetPoint("BOTTOMRIGHT", 0, f:Bottom())
        f.csvArea:Hide()
        return f
    end,
    refresh = function(f)
        if f.grid then f.grid:SetShown(ns.IsOfficerView()) end   -- the loot table is the officers' (F-417)
        local list, total = filtered()
        local mode = MODE_TEXT[LL.Mode()] or MODE_TEXT.raid
        if total == 0 then
            f.state:SetText(L["Aufgezeichnet wird %s (Einstellungen, Aufnahme)."]:format(mode))
        else
            f.state:SetText(L["%d von %d Items (die letzten %d), aufgezeichnet %s."]:format(#list, total, LL.MAX, mode))
        end
        f.clear:SetEnabled(total > 0)
        f.csv:SetText(showCsv and L["Liste"] or "CSV")
        W.FitChip(f.csv)
        if showCsv then
            csvText = LL.CSV(list)
            f.csvArea.box:SetText(csvText)
            f.csvArea.box:SetCursorPosition(0)
            f.csvArea:Show()
            f.head:Hide()
            f.list:Hide()
            f.empty:Hide()
            f.hint:SetText(L["Strg+A, Strg+C kopiert den Text, z. B. in eine Tabelle."])
        else
            f.csvArea:Hide()
            f.head:Show()
            f.list:Show()
            f.list:SetItems(list)
            if total == 0 then
                f.empty:Set(L["Noch keine Beute"], L["Blaue und bessere Items, die jemand plündert, stehen hier. Aufgezeichnet wird %s."]:format(mode))
            else
                f.empty:Set(L["Nichts gefunden"], L["Kein Item passt zur Suche und zur Qualität."])
            end
            f.empty:SetShown(#list == 0)
            f.hint:SetText(L["Maus über einem Item: sein Tooltip. Umschalt-Klick: Link in den Chat."])
        end
    end }
end)
