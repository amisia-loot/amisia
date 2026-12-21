-- Export: the text block for the ledger's Import tab, of the new and changed raids or the selected ones.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme

local area, page
local exportText = ""

local function setExport(txt)
    exportText = txt or ""
    if not area then return end
    area.box:SetText(exportText)
    area.box:SetCursorPosition(0)
    -- an empty box says what the buttons fill in
    if page and page.empty then page.empty:SetShown(exportText == "") end
end

-- The number of ticked raids on the page Raid-Archiv.
local function selectedCount()
    local n = 0
    for _ in pairs(ns.RaidSelection or {}) do n = n + 1 end
    return n
end

-- Fills the export box. latestOnly: the newest session; else the selected ones, or every session new or changed since its last export.
-- What the box shows counts as exported from then on.
function ns.ShowExport(latestOnly)
    ns.ShowPage("export")
    -- hidden from raiders: nothing is shown, so nothing counts as exported
    if ns.CurrentPage() ~= "export" then return end
    local src, list = ns.Sessions(), {}
    local onlyNew = false
    if latestOnly then
        if src[#src] then list[1] = src[#src] end
    elseif next(ns.RaidSelection or {}) then
        for _, s in ipairs(src) do if ns.RaidSelection[s.id] then list[#list + 1] = s end end
    else
        list = ns.PendingExport(true)
        onlyNew = true
    end
    if #list == 0 then
        -- the bank count, needs and pledges, the bank log (BankPending also covers the last two)
        local bankOnly = onlyNew and ns.BankPending() or (not onlyNew and (ns.Bank() or ns.BankPending()))
        -- the loot prio edited in game goes to the site too
        local prioOnly = ns.LootPrioPending and ns.LootPrioPending() > 0
        if not bankOnly and not prioOnly then
            setExport("")
            if #src == 0 and not ns.Bank() then
                ns.msg(L["Noch keine Raids und keine Gildenbank-Zählung zum Exportieren."])
            else
                ns.msg(L["Nichts Neues seit dem letzten Export. Raids auf der Seite Raid-Archiv ankreuzen, um sie noch einmal zu exportieren."])
            end
            return
        end
    end
    setExport(ns.ExportText(list))
    ns.MarkExported(list)
    if onlyNew then
        ns.msg(L["Export: %d neue oder geänderte Raid(s)%s."]:format(#list, ns.Bank() and L[" und die Gildenbank"] or ""))
    end
    if area then
        area.box:SetFocus()
        area.box:HighlightText()
    end
    ns.Refresh()
end

-- In the tab Raid after the Raid-Archiv: exports from it (bank and loot prio come along).
ns.RegisterPanel{ key = "export", label = "Export", sub = L["Raids und Gildendaten als Text für die Website."], icon = "Interface\\Icons\\INV_Scroll_05", order = 36, group = "raid", officer = true,
    create = function(parent)
        local f = W.Page(parent)
        -- head row: what to export and how much is new
        local top = f:Bands({ "row", "line" })
        local newBtn = W.Button(f, L["Neue und geänderte"], 150, function()
            wipe(ns.RaidSelection)
            ns.ShowExport(false)
        end)
        W.FitChip(newBtn, 150)
        local selBtn = W.Link(f, L["Angekreuzte (%d)"]:format(0), function()
            if not next(ns.RaidSelection) then
                ns.msg(L["Zuerst Raids auf der Seite Raid-Archiv ankreuzen."])
                return
            end
            ns.ShowExport(false)
        end)
        W.FitChip(selBtn)
        -- disabled without ticked raids; the tooltip says where to tick them
        if selBtn.SetMotionScriptsWhileDisabled then selBtn:SetMotionScriptsWhileDisabled(true) end
        W.Tooltip(selBtn, L["Angekreuzte"], L["Exportiert die Raids, die auf der Seite Raid-Archiv (Gruppe Raid) angekreuzt sind, auch schon exportierte."])
        f.state = W.Text(f, T.FONT.hint)
        f:Place(1, { newBtn, selBtn, { f.state, fill = true } })
        local intro = f:Line(2)
        intro:SetText(L["Text für den Import-Tab der Amisia-Loot-Seite."])
        f:Footer({ "hint" })
        local hint = f.hint
        hint:SetText(L["Strg+A, Strg+C, im Import-Tab einfügen."])
        area = W.ReadOnlyArea(f, function() return exportText end)
        area:SetPoint("TOPLEFT", 0, top)
        area:SetPoint("BOTTOMRIGHT", 0, f:Bottom())
        -- over the empty box; clicks go through to the box
        f.empty = f:Empty(nil, area)
        f.empty:SetFrameLevel((area:GetFrameLevel() or 0) + 5)
        f.empty:Set(L["Noch kein Exporttext"], L["\"Neue und geänderte\" füllt das Feld mit allem, was seit dem letzten Export neu ist (Raids, Gildenbank, Loot-Prio); \"Angekreuzte\" mit den Raids, die im Raid-Archiv angekreuzt sind."])
        f.empty:SetShown(exportText == "")
        -- the parts the layout tests read
        f.intro, f.newBtn, f.selBtn, f.area, f.hint = intro, newBtn, selBtn, area, hint
        page = f
        return f
    end,
    refresh = function(f)
        local pending = #ns.PendingExport()
        f.state:SetText(pending > 0 and L["%d Raid(s) neu oder geändert"]:format(pending) or L["alles exportiert"])
        local n = selectedCount()
        f.selBtn:SetText(L["Angekreuzte (%d)"]:format(n))
        W.FitChip(f.selBtn, 120)
        f.selBtn:SetEnabled(n > 0)
        f.empty:SetShown(exportText == "")
    end }

ns.RegisterCard{ key = "export", order = 60, officer = true, fill = function(c)
    local pending = #ns.PendingExport()
    c.title:SetText("Export")
    c.line1:SetText(pending > 0 and L["%d Raid(s) neu oder geändert"]:format(pending) or L["Alles exportiert"])
    c.line2:SetText(ns.BankPending() and L["Die Gildenbank-Zählung ist auch neu."] or "")
    if pending > 0 or ns.BankPending() then c:SetAction(L["Exportieren"], function() wipe(ns.RaidSelection); ns.ShowExport(false) end) end
end }
end)
