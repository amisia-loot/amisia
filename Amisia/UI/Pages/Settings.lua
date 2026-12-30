-- Settings: built from the registered sections; changed rows carry a dot and a reset button. Shows one section (chosen in the
-- page list, UI/MainFrame.lua), the sections of a page (head button "Einstellungen"), or the hits of every section while
-- the search box has text (D-49).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local GOLD = W.GOLD
local ROW_H, LABEL_W = 26, 300
local RESET_GAP = 8 -- the reset button right of its control

local rows = {} -- path -> row
local scroll, child, page
local touched -- the path of the row the player changed last: it keeps its place on screen
local placeAgain -- while set: put that row back in place when the client takes the new scroll range
local query = "" -- the search text, folded (ns.Fold; "" shows the chosen sections)
local fromTop -- the next layout starts at the top (a new search)
local forPage -- the page whose sections show (its head button); nil: the chosen section

function ns.SettingsRows() return rows end

local function valueText(it, v)
    if it.type == "time" then return ns.FormatTime(v) end
    if it.type == "toggle" then return v and L["an"] or L["aus"] end
    if it.type == "text" then return (v == nil or v == "") and L["leer"] or tostring(v) end
    if it.type == "choice" then
        for _, c in ipairs(it.values) do if c[1] == v then return c[2] end end
    end
    return tostring(v)
end

-- What is typed in a row counts before a reset, not after it.
local function dropFocus()
    for _, r in pairs(rows) do
        local c = r.control
        if c and c.HasFocus and c:HasFocus() then c:ClearFocus() end
    end
end

local function makeRow(it)
    -- a custom item (the loot rules' editor) builds its own frame and sets its height when filled
    if it.type == "custom" then
        local r = it.build(child)
        r.it = it
        rows[it.key] = r
        return r
    end
    local r = CreateFrame("Frame", nil, child)
    r:SetSize(560, ROW_H)
    r:EnableMouse(true)
    r.dot = r:CreateTexture(nil, "ARTWORK")
    r.dot:SetSize(6, 6)
    r.dot:SetPoint("LEFT", 0, 0)
    r.dot:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    r.label = W.Text(r, T.FONT.text, LABEL_W)
    r.label:SetPoint("LEFT", 12, 0)
    r.label:SetText(it.label or it.key)
    local path = it.key
    if it.type == "toggle" then
        r.control = W.Toggle(r, function(v) touched = path; ns.Set(path, v); ns.Refresh() end)
    elseif it.type == "slider" then
        r.control = W.Stepper(r, 130, function(v) touched = path; ns.Set(path, v); ns.Refresh() end)
        r.control:Configure(it.min, it.max, it.step, it.fmt)
    elseif it.type == "time" then
        r.control = W.TimeBox(r, 70, function(text)
            touched = path
            local ok, why = ns.Set(path, text)
            if not ok then ns.msg((it.allowOff and L["%s Beispiel: 20:00 oder aus"] or L["%s Beispiel: 20:00"]):format(why)) end
            ns.Refresh()
        end)
    elseif it.type == "text" then
        r.control = W.LineEdit(r, 150, function(text)
            touched = path
            local ok, why = ns.Set(path, text)
            if not ok then ns.msg(why) end
            ns.Refresh()
        end)
    elseif it.type == "choice" then
        r.control = W.Choice(r, 180, function(v) touched = path; ns.Set(path, v); ns.Refresh() end)
        r.control:SetValues(it.values)
    elseif it.type == "button" then
        r.control = W.Link(r, it.label, function() touched = path; it.run() end)
        r.label:SetText("")
    end
    if r.control then r.control:SetPoint("LEFT", LABEL_W + 20, 0) end
    -- an action ("Position zurücksetzen") is a link where the label stands (D-67)
    if it.type == "button" then
        r.control:ClearAllPoints()
        r.control:SetPoint("LEFT", r.label, "LEFT", -T.TAB_PAD, 0)
    end
    if it.type ~= "button" and it.type ~= "desc" then
        -- the client's reset button (a chip's atlas carries a dropdown arrow, at 20 px it read "x >")
        r.reset = W.ResetButton(r, T.RESET, function() dropFocus(); touched = path; ns.Reset(path); ns.Refresh() end)
        -- right beside its control (D-57); without one where the widest control would end
        if r.control then
            r.reset:SetPoint("LEFT", r.control, "RIGHT", RESET_GAP, 0)
        else
            r.reset:SetPoint("LEFT", LABEL_W + 20 + 160, 0)
        end
        W.Tooltip(r.reset, L["Zurücksetzen"], L["Auf den Standard zurück."])
    end
    r:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(it.label or it.key, 1, 0.82, 0)
        if it.tip then GameTooltip:AddLine(it.tip, 0.85, 0.85, 0.85, true) end
        if it.default ~= nil then GameTooltip:AddLine(L["Standard: %s"]:format(valueText(it, it.default)), 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.it = it
    rows[path] = r
    return r
end

local function fillRow(r)
    if r.it.type == "custom" then
        r.it.fill(r)
        return
    end
    local it, v = r.it, ns.Get(r.it.key)
    if it.type == "toggle" then r.control:SetChecked(v)
    elseif it.type == "slider" then r.control:SetValue(v)
    elseif it.type == "time" then if not r.control:HasFocus() then r.control:SetText(ns.FormatTime(v)) end
    elseif it.type == "text" then if not r.control:HasFocus() then r.control:SetText(v ~= nil and tostring(v) or "") end
    elseif it.type == "choice" then r.control:SetValue(v) end
    local changed = it.type ~= "button" and not ns.IsDefault(it.key)
    if changed then r.dot:Show() else r.dot:Hide() end
    if r.reset then if changed then r.reset:Show() else r.reset:Hide() end end
end

local headers = {}

-- Whether text holds the search text (case and umlauts do not matter).
local function hit(text)
    local norm = ns.SearchIndex.Norm
    return type(text) == "string" and norm(text):find(norm(query), 1, true) ~= nil
end

-- An item matches by label, tip or choice names (ns.SettingHits, shared with the main window's search); a section by its name.
local function itemHits(it) return ns.SettingHits(it, query) end

-- The offset of a placed row or header from the top of the list (W.Column anchors TOPLEFT).
local function topOf(f)
    for i = 1, f.GetNumPoints and f:GetNumPoints() or 1 do
        local point, _, _, _, y = f:GetPoint(i)
        if point == "TOPLEFT" then return y and -y end
    end
end

-- A setting can show or hide sections above it: remember the row the player changed (else the topmost in view) and its
-- offset; the returned function scrolls so it sits there again.
local function holdPlace()
    local top, h = scroll:GetVerticalScroll() or 0, scroll:GetHeight() or 0
    local anchor = touched and rows[touched]
    local at = anchor and anchor:IsShown() and topOf(anchor)
    if not (at and at >= top and at < top + h) then
        anchor, at = nil, nil
        local function consider(f)
            local y = f:IsShown() and topOf(f)
            if y and y >= top and (not at or y < at) then anchor, at = f, y end
        end
        for _, f in pairs(rows) do consider(f) end
        for _, f in pairs(headers) do consider(f) end
    end
    if not anchor then return function() end end
    local screen = at - top
    local function apply()
        local now = anchor:IsShown() and topOf(anchor)
        if not now then return end
        if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
        local max = math.max(0, (child:GetHeight() or 0) - (scroll:GetHeight() or 0))
        scroll:SetVerticalScroll(math.max(0, math.min(max, now - screen)))
    end
    return function()
        apply()
        -- the client takes the new scroll range later (its bar keeps the old share and moved the row): place again on the range change
        -- and on the next frame
        placeAgain = apply
        if C_Timer and C_Timer.After then
            C_Timer.After(0, apply)
            C_Timer.After(0.3, function() if placeAgain == apply then placeAgain = nil end end)
        end
    end
end

-- Window state of the main window (settings.window): section, the section chosen last.
local function windowState()
    local s = AmisiaDB and AmisiaDB.settings
    if type(s) ~= "table" then return {} end
    s.window = type(s.window) == "table" and s.window or {}
    return s.window
end

-- The section shown: the one chosen last while visible, else the first visible one.
local function chosenSection()
    local groups = ns.SettingsGroups()
    local want = windowState().section
    for _, g in ipairs(groups) do
        for _, sec in ipairs(g.sections) do
            if sec.key == want then return sec end
        end
    end
    return groups[1] and groups[1].sections[1] or nil
end

-- What the page list shows under "Einstellungen": the chosen section's key, or the keys a page's head button opened; nil while searching.
function ns.SettingsChosen()
    if query ~= "" then return nil end
    if forPage then
        local set = {}
        for _, sec in ipairs(ns.SettingsSectionsOf(forPage)) do set[sec.key] = true end
        if next(set) then return nil, set end
    end
    local sec = chosenSection()
    return sec and sec.key or nil
end

local function clearSearch()
    query = ""
    if page and page.search then page.search:SetText("") end
end

-- Opens the settings with a search text (a section's name shows the whole section).
function ns.ShowSettings(text)
    if ns.ShowPage then ns.ShowPage("settings") end
    if page and page.search then
        page.search:SetText(text or "")
        query = ns.Fold(text or "")
        fromTop = true
        ns.Refresh()
    end
end

-- Opens the settings at one section (nil: the one chosen last).
function ns.ShowSettingsSection(key)
    if key then windowState().section = key end
    forPage = nil
    clearSearch()
    fromTop = true
    if ns.ShowPage then ns.ShowPage("settings") end
end

-- Opens the settings with the sections of a page (its head button), "Zurück zu <Seite>" above them.
function ns.ShowSettingsFor(pageKey)
    if #ns.SettingsSectionsOf(pageKey) == 0 then return ns.ShowSettingsSection() end
    forPage = pageKey
    clearSearch()
    fromTop = true
    if ns.ShowPage then ns.ShowPage("settings") end
end

-- The sections the page shows now (not while searching).
local function shownSections()
    if forPage then
        local list = ns.SettingsSectionsOf(forPage)
        if #list > 0 then return list end
        forPage = nil
    end
    local sec = chosenSection()
    return sec and { sec } or {}
end

local function sectionNames(list)
    local names = {}
    for _, sec in ipairs(list) do names[#names + 1] = sec.label end
    return table.concat(names, ", ")
end

ns.RegisterPanel{ key = "settings", label = L["Einstellungen"], sub = L["Alles, was du an Amisia einstellen kannst."], icon = "Interface\\Icons\\Trade_Engineering", order = 900, group = "amisia",
    create = function(parent)
        local f = W.Page(parent)
        -- head row: search and hit count; right "Zurück zu <Seite>" and "Zurücksetzen"
        local top = f:Bands({ "row" })
        f.search = W.SearchBox(f, 220, nil, L["Einstellung suchen"])
        f.search:HookScript("OnTextChanged", function(self)
            local text = ns.Fold((self:GetText() or ""):match("^%s*(.-)%s*$"))
            if text == query then return end
            query = text
            touched, fromTop = nil, true
            ns.Refresh()
        end)
        f.found = W.Text(f, T.FONT.hint)
        f.back = W.Link(f, L["Zurück"], function()
            local to = forPage
            forPage = nil
            if to and ns.ShowPage then ns.ShowPage(to) end
        end)
        f.reset = W.Link(f, L["Zurücksetzen"], function()
            local list = shownSections()
            W.Confirm(L["Zurücksetzen"], L["Alle Einstellungen in %s auf den Standard setzen?"]:format(sectionNames(list)),
                L["Zurücksetzen"], function()
                    dropFocus()
                    local n = ns.ResetSections(list)
                    ns.msg(L["%d Einstellungen auf den Standard gesetzt."]:format(n))
                end)
        end)
        W.FitChip(f.reset)
        f.reset:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["Zurücksetzen"], 1, 0.82, 0)
            GameTooltip:AddLine(L["Setzt alle Einstellungen in %s auf den Standard."]:format(sectionNames(shownSections())), 0.85, 0.85, 0.85, true)
            GameTooltip:Show()
        end)
        f.reset:HookScript("OnLeave", function() GameTooltip:Hide() end)
        f:Place(1, { f.search, { f.found, fill = true } }, { f.back, f.reset })
        -- leaving the page ends the sections of a page: the next open shows the chosen section
        f:HookScript("OnHide", function() forPage = nil end)
        -- a plain scroll frame with the client's thin bar 4 px to its right (inside the page)
        scroll = CreateFrame("ScrollFrame", nil, f)
        scroll:SetPoint("TOPLEFT", 0, top)
        scroll:SetPoint("BOTTOMRIGHT", -16, 0)
        child = CreateFrame("Frame", nil, scroll)
        child:SetSize(560, 10)
        scroll:SetScrollChild(child)
        f.scroll, f.child = scroll, child
        f.bar = W.Scroll(scroll, f)
        -- after the scroll bar's own handler (HookScript runs after it)
        scroll:HookScript("OnScrollRangeChanged", function() if placeAgain then placeAgain() end end)
        f.headers = headers
        page = f
        return f
    end,
    refresh = function()
        -- hide only what this pass leaves out: hiding a row would take the focus from its edit box
        local restore = holdPlace()
        if fromTop then
            fromTop = nil
            restore = function() placeAgain = nil; scroll:SetVerticalScroll(0) end
        end
        local column, placed, found = {}, {}, 0
        local list, searching = {}, query ~= ""
        if searching then
            for _, g in ipairs(ns.SettingsGroups()) do
                for _, sec in ipairs(g.sections) do list[#list + 1] = sec end
            end
        else
            list = shownSections()
        end
        for _, section in ipairs(list) do
            if ns.Visible(section) then
                local shown = {}
                local whole = not searching or hit(section.label)
                for _, it in ipairs(section.items) do
                    if it.key and ns.Visible(it) and (whole or itemHits(it)) then shown[#shown + 1] = it end
                end
                found = found + #shown
                if #shown > 0 then
                    local h = headers[section.key]
                    if not h then
                        -- the client's list header as the section's bar, without collapsing
                        h = W.SectionHeader(child, section.label, false)
                        headers[section.key] = h
                    end
                    h:Show()
                    placed[h] = true
                    column[#column + 1] = { h, gap = #column > 0 and T.SECTION_GAP or 0, right = 0 }
                    for _, it in ipairs(shown) do
                        local r = rows[it.key] or makeRow(it)
                        fillRow(r)
                        r:Show()
                        placed[r] = true
                        column[#column + 1] = r
                    end
                end
            end
        end
        for _, h in pairs(headers) do if not placed[h] then h:Hide() end end
        for _, r in pairs(rows) do if not placed[r] then r:Hide() end end
        -- the headers span the width, the rows keep theirs
        local bottom = W.Column(child, column, 0, 0, 0)
        child:SetHeight(math.max(10, -bottom + (#column > 0 and T.SECTION_GAP or 0)))
        local from = not searching and forPage and ns.Panel(forPage)
        if from then
            page.back:SetText(L["Zurück zu %s"]:format(from.label))
            W.FitChip(page.back, 90)
            page.back:Show()
        else
            page.back:Hide()
        end
        page:Place(1, { page.search, { page.found, fill = true } }, from and { page.back, page.reset } or { page.reset })
        local changed = false
        for _, sec in ipairs(searching and {} or list) do
            if ns.SectionChanged(sec) then changed = true end
        end
        page.reset:SetShown(not searching)
        page.reset:SetEnabled(changed)
        if not searching then
            page.found:SetText("")
        elseif found == 0 then
            page.found:SetText(L["Nichts gefunden. Manches nur als Offizier oder im Expertenmodus."])
        else
            page.found:SetText(L["%d Einstellungen gefunden"]:format(found))
        end
        restore()
    end }
end)
