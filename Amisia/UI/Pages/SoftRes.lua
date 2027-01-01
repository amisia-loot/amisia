-- Soft-reserves: the loaded list in three views (items, raiders, check against the raid), the old raids (F-318), plus-ones,
-- name fixes, the list's link, import and clear for officers, and the overview card.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
-- rows of 22 from the column heads (90) to the footer (458): 16
local ROWS, ROW_H = 16, 22
local GREY, ORANGE, RED = T.GREY, T.ORANGE, "|cffff5050"
local MAX_CHIPS, CHIP_MAX_W = 3, 100
local SEARCH_W = 200
-- columns of a row; the list is 590 px wide (602 less 12 for its scroll bar)
local COL_A, COL_A_W, COL_B, COL_B_W, COL_C, COL_C_W = 6, 228, 238, 30, 272, 312
-- the raider view takes the plus-one out of the end of the name column (F-298)
local COL_P, COL_P_W, NAME_W = 206, 28, 194
-- F-318: the room of "Entfernen" and "Laden" at the end of an old raid's head row
local OLD_LINKS_W = 130
local COLS = { { "a", COL_A, COL_A_W }, { "p", COL_P, COL_P_W }, { "b", COL_B, COL_B_W }, { "c", COL_C, COL_C_W } }

local page
local view = "items" -- the chosen view, kept until logout
local search = "" -- F-386: the search over the list's items, names and classes, kept until logout
local oldOpen = {} -- F-318: old raids opened or closed by a click (aside -> true|false; the newest starts open)

local function plural(n, one, many) return n == 1 and one or many end

local itemText, itemLink, insertLink = W.ItemText, W.ItemLink, W.InsertLink

local function times(sr, item, name) return ns.SoftResTimes(sr, item, name) end

local function withTimes(text, n) return n > 1 and ("%s x%d"):format(text, n) or text end

local function set(list)
    local out = {}
    for _, v in ipairs(list or {}) do out[v] = true end
    return out
end

-- What a refresh works with: the list, roster, check, class of every member and the list names outside the raid (none while in neither group).
local function context()
    local sr = AmisiaDB and AmisiaDB.softres
    local roster, label, rosterClasses = ns.SoftResRoster(true)
    local ctx = { sr = sr, roster = roster, label = label, classes = {}, absent = {} }
    ctx.check = sr and ns.SoftResCheck(sr, roster, rosterClasses) or nil
    if label and (IsInRaid() or ns.HomeGroup()) then
        ctx.classes = rosterClasses
        if ctx.check then ctx.absent = set(ctx.check.absent) end
    end
    return ctx
end

-- The class of a list name: the raid member it means, by spelling, else by ns.SameName.
local function classOf(ctx, name)
    local class = ctx.classes[name:lower()]
    if class then return class end
    for _, r in ipairs(ctx.roster) do
        if ns.SameName(r, name) then return ctx.classes[r:lower()] end
    end
    return nil
end

local function coloured(ctx, name)
    if ctx.absent[name] then return GREY .. name .. L[" (nicht im Raid)|r"] end
    return ns.ClassColored(name, classOf(ctx, name))
end

-- Every list name with its items { item, n } and the sum of its reservations.
local function byName(sr)
    local out = {}
    for item, names in pairs(sr and sr.byItem or {}) do
        for _, name in ipairs(names) do
            local e = out[name]
            if not e then
                e = { name = name, items = {}, n = 0 }
                out[name] = e
            end
            local n = times(sr, item, name)
            e.items[#e.items + 1] = { item = item, n = n, sort = ns.ItemName(item) }
            e.n = e.n + n
        end
    end
    for _, e in pairs(out) do
        table.sort(e.items, function(a, b) if a.sort ~= b.sort then return a.sort < b.sort end return a.item < b.item end)
    end
    return out
end

local function itemsText(items)
    local parts = {}
    for _, it in ipairs(items) do parts[#parts + 1] = withTimes(W.ItemLabel(it.item), it.n) end
    return table.concat(parts, ", ")
end

-- "Abgleich mit Raid (25): 22 reserviert · 3 ohne · ..." from the check.
local function checkLine(ctx)
    local c = ctx.check
    if not c then return "" end
    if not ctx.label then return L["Kein Raid zum Abgleichen."] end
    local parts = { L["Abgleich mit %s: %d reserviert"]:format((ctx.label:gsub("^letzter ", "letztem ")), #c.ok) }   -- l10n-ok: German case of the label (English has no match)
    if #c.missing > 0 then parts[#parts + 1] = L["%d ohne"]:format(#c.missing) end
    if #c.absent > 0 then parts[#parts + 1] = L["%d nicht im Raid"]:format(#c.absent) end
    if #c.unclear > 0 then parts[#parts + 1] = L["%d unklar"]:format(#c.unclear) end
    if #c.over > 0 then parts[#parts + 1] = L["%d zu viel"]:format(#c.over) end
    if #c.class > 0 then parts[#parts + 1] = L["%d Klasse falsch"]:format(#c.class) end
    return table.concat(parts, " · ")
end

local function itemRows(ctx, me)
    local out = {}
    for item, names in pairs(ctx.sr and ctx.sr.byItem or {}) do
        local parts, mine = {}, false
        for _, name in ipairs(names) do
            local label = withTimes(name, times(ctx.sr, item, name))
            parts[#parts + 1] = ctx.absent[name] and (GREY .. label .. L[" (nicht im Raid)|r"]) or label
            if me and ns.SameName(name, me) then mine = true end
        end
        out[#out + 1] = { kind = "item", item = item, sort = ns.ItemName(item), text = table.concat(parts, ", "), mine = mine }
    end
    table.sort(out, function(a, b) if a.sort ~= b.sort then return a.sort < b.sort end return a.item < b.item end)
    return out
end

local function raiderRows(ctx, me)
    local limit = tonumber(ns.Get("softres.limit")) or 0
    local out = {}
    for name, e in pairs(byName(ctx.sr)) do
        out[#out + 1] = { kind = "raider", name = name, n = e.n, plus = ns.PlusCount(name), over = limit > 0 and e.n > limit,
                          text = itemsText(e.items), mine = me and ns.SameName(name, me) or false,
                          was = ctx.sr and ctx.sr.renamed and ctx.sr.renamed[name] or nil }
    end
    for _, name in ipairs(ctx.check and ctx.check.missing or {}) do
        out[#out + 1] = { kind = "raider", name = name, n = 0, plus = ns.PlusCount(name), text = L["keine"], mine = me and ns.SameName(name, me) or false }
    end
    table.sort(out, function(a, b)
        local la, lb = a.name:lower(), b.name:lower()
        if la ~= lb then return la < lb end
        return a.n > b.n
    end)
    return out
end

-- F-386: the rows a search leaves: the item's or raider's name, who reserved it or what he reserved, or the class of one of them.
local function found(ctx, rows)
    if search == "" then return rows end
    local q, out = ns.Fold(search), {}
    local function has(text) return type(text) == "string" and ns.Fold(ns.StripCodes(text)):find(q, 1, true) ~= nil end
    local function class(name)
        local token = classOf(ctx, name) or ns.SoftResClassToken(ctx.sr and ctx.sr.classes and ctx.sr.classes[name])
        return token and has(ns.SoftResClassName(token))
    end
    for _, row in ipairs(rows) do
        local hit = has(row.name) or has(row.sort) or has(row.text)
        if not hit and row.name then hit = class(row.name) end
        if not hit and row.item and ctx.sr then
            for _, name in ipairs(ctx.sr.byItem[row.item] or {}) do hit = hit or class(name) end
        end
        if hit then out[#out + 1] = row end
    end
    return out
end

-- F-318: the old raids, newest first: a head row each, an open one with its items and who reserved them.
local function oldRows(me)
    local out = {}
    for i, e in ipairs(ns.SoftResHistory()) do
        local open = oldOpen[e.aside]
        if open == nil then open = i == 1 end
        -- who got the reserved items (the awards of that time)
        local rows, given = itemRows({ sr = e.list, absent = {} }, me), 0
        for _, row in ipairs(rows) do
            local got = ns.SoftResHistoryGot(e, row.item)
            if #got > 0 then
                given = given + 1
                row.text = row.text .. GREY .. " · |r" .. T.GREEN .. L["bekam: %s"]:format(table.concat(got, ", ")) .. "|r"
            end
        end
        local head = { kind = "oldhead", index = i, aside = e.aside, open = open,
                       label = T.GOLD_TEXT .. ns.SoftResShortDate(e.date) .. " · " .. (e.raid or L["Raid##unbekannt"]) .. "|r",
                       text = L["%d Reservierungen"]:format(e.count or 0) .. (e.from and L[" von %s"]:format(e.from) or "")
                           .. (given > 0 and L[" · %d vergeben"]:format(given) or "") }
        out[#out + 1] = head
        if open then
            for _, row in ipairs(rows) do out[#out + 1] = row end
        end
    end
    return out
end

-- One row per finding: unclear, too many, without a reservation, not in the raid, doubles.
local function checkRows(ctx)
    local c, sr = ctx.check, ctx.sr
    local out = {}
    if not c then return out end
    local names = byName(sr)
    local unclear = {}
    for _, u in ipairs(c.unclear) do
        unclear[u.name] = true
        out[#out + 1] = { kind = "unclear", name = u.name, suggest = u.suggest,
                          label = ORANGE .. L["Unklar:|r %s"]:format(u.name) .. (u.kind == "surname" and L[" (ohne Nachnamen)"] or L[" (Schreibweise?)"]) }
    end
    local limit = tonumber(ns.Get("softres.limit")) or 0
    for _, o in ipairs(c.over) do
        out[#out + 1] = { kind = "over", name = o.name, label = RED .. L["Zu viel:|r %s"]:format(o.name),
                          text = L["%d Reservierungen, erlaubt %d"]:format(o.n, limit) }
    end
    for _, f in ipairs(c.class) do
        out[#out + 1] = { kind = "class", name = f.name, label = ORANGE .. L["Klasse:|r %s"]:format(f.name),
                          text = ns.SoftResClassText(f) .. (f.raider ~= f.name and (" (" .. f.raider .. ")") or "") }
    end
    local reminded = sr and sr.reminded or {}
    for _, name in ipairs(c.missing) do
        local at = tonumber(reminded[name])
        out[#out + 1] = { kind = "missing", name = name, label = L["Ohne Reserve: %s"]:format(name),
                          text = at and L["erinnert %s"]:format(date("%H:%M", at)) or "" }
    end
    for _, name in ipairs(c.absent) do
        if not unclear[name] then
            out[#out + 1] = { kind = "absent", name = name, label = GREY .. L["Nicht im Raid:|r %s"]:format(name),
                              text = names[name] and itemsText(names[name].items) or "" }
        end
    end
    for _, m in ipairs(c.multi) do
        out[#out + 1] = { kind = "multi", name = m.name, label = GREY .. L["Mehrfach:|r %s"]:format(m.name),
                          text = withTimes(W.ItemLabel(m.item), m.n) }
    end
    return out
end


-- Opens the page on one view ("items", "raider", "check", "old").
function ns.ShowSoftRes(v)
    if v == "items" or v == "raider" or v == "check" or v == "old" then view = v end
    ns.ShowPage("softres")
end

local function chooseView(v)
    view = v
    ns.Refresh()
end

local function col(parent, x, w, template)
    local fs = W.Text(parent, template or T.FONT.text, w)
    fs:SetPoint("LEFT", x, 0)
    return fs
end

local HEADS = {
    items = { "Item", "", L["Reserviert von"] },
    raider = { L["Raider##Spalte"], "SR", "Items" },
    check = { L["Befund"], "", L["Vorschläge und Details"] },
    old = { L["Raid##Spalte"], "", L["Reserviert von"] },
}

-- The whole text of a row's last column in lines for a tooltip: its parts (split at " · "), each in lines of at most FULL_PER names; a part in one colour keeps it on every line.
local FULL_PER = 4
local function fullLines(text)
    local out = {}
    for seg in (tostring(text or "") .. GREY .. " · |r"):gmatch("(.-)" .. GREY:gsub("%p", "%%%0") .. " · |r") do
        local code, inner = seg:match("^(|c%x%x%x%x%x%x%x%x)(.*)|r$")
        if not (code and not inner:find("|r", 1, true)) then code, inner = nil, seg end
        local names = {}
        for x in (inner .. ", "):gmatch("(.-), ") do names[#names + 1] = x end
        for i = 1, #names, FULL_PER do
            local line = table.concat(names, ", ", i, math.min(#names, i + FULL_PER - 1)) .. (i + FULL_PER <= #names and "," or "")
            out[#out + 1] = code and (code .. line .. "|r") or line
        end
    end
    return out
end

local function buildRow(r)
    r.sel = W.SelectBar(r)
    r.a = col(r, COL_A, COL_A_W)
    r.p = col(r, COL_P, COL_P_W)
    r.b = col(r, COL_B, COL_B_W)
    r.c = col(r, COL_C, COL_C_W)
    -- F-318: an officer loads an old raid again
    r.load = W.Link(r, L["Laden##SR"], function(self)
        if self.index and ns.SoftResRestoreOld(self.index) then oldOpen = {} end
    end)
    r.load:SetPoint("RIGHT", -4, 0)
    W.FitChip(r.load)
    W.Tooltip(r.load, L["Laden##SR"], L["Lädt diesen Raid wieder als aktuelle Liste; sie gilt dann wieder einen Raidtag lang. Eine aktuelle Liste kommt dafür zu den alten Raids."])
    r.load:Hide()
    -- F-318: an old raid goes for good (a test, a wrong import), after a question
    r.drop = W.Link(r, L["Entfernen##SR"], function(self)
        local i, label = self.index, self.raidLabel
        if not i then return end
        W.Confirm(L["Alten Raid entfernen"], L["%s aus den alten Raids entfernen? Das lässt sich nicht zurücknehmen."]:format(label or "?"),
            L["Entfernen##SR"], function() ns.SoftResHistoryRemove(i) end)
    end)
    W.FitChip(r.drop)
    r.drop:Hide()
    r.chips = {}
    for i = 1, MAX_CHIPS do
        local chip = W.Chip(r, "", 60, function(self)
            if not self.from or not self.to then return end
            local from, to = self.from, self.to
            if ns.RenameReserve(from, to, true) > 0 then
                ns.msg(L["Soft-Reserves: %s heißt jetzt %s, auch in kommenden Listen."]:format(from, to))
            end
        end)
        if i == 1 then
            chip:SetPoint("LEFT", COL_C, 0)
        else
            chip:SetPoint("LEFT", r.chips[i - 1], "RIGHT", 4, 0)
        end
        chip:SetOn(false)
        chip:Hide()
        r.chips[i] = chip
    end
    r:SetScript("OnClick", function(self)
        local e = self.item
        if e and e.kind == "oldhead" then
            oldOpen[e.aside] = not e.open
            ns.Refresh()
            return
        end
        if e and e.kind == "item" and IsShiftKeyDown and IsShiftKeyDown() then insertLink(itemLink(e.item)) return end
        -- a click shows the whole row, a second one the usual tooltip again
        if e and (e.kind == "item" or e.kind == "raider") and e.text and e.text ~= "" then
            self.whole = not self.whole
            self:GetScript("OnEnter")(self)
        end
    end)
    r:SetScript("OnEnter", function(self)
        local e = self.item
        if not e then return end
        if self.whole and (e.kind == "item" or e.kind == "raider") then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(e.kind == "item" and itemText(e.item) or (page and page.ctx and coloured(page.ctx, e.name) or e.name), 1, 0.82, 0)
            for _, line in ipairs(fullLines(e.text)) do GameTooltip:AddLine(line, 1, 1, 1) end
            GameTooltip:Show()
        elseif e.kind == "item" and GameTooltip.SetHyperlink then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(itemLink(e.item))
            GameTooltip:Show()
        elseif e.kind == "unclear" then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(e.name, 1, 0.82, 0)
            GameTooltip:AddLine(L["Ein Klick auf einen Vorschlag korrigiert den Namen in der Liste und merkt die Korrektur für kommende Listen."],
                0.85, 0.85, 0.85, true)
            GameTooltip:Show()
        elseif e.kind == "raider" and e.was then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(e.name, 1, 0.82, 0)
            GameTooltip:AddLine(L["In der Liste als %s, korrigiert."]:format(e.was), 0.85, 0.85, 0.85, true)
            if ns.SoftResAlias(e.was) then
                GameTooltip:AddLine(L["Die Korrektur gilt auch für kommende Listen. \"/amisia sr vergessen %s\" nimmt sie zurück, ohne Namen vergisst es alle gemerkten Korrekturen."]:format(e.was),
                    0.85, 0.85, 0.85, true)
            end
            GameTooltip:Show()
        end
    end)
    r:SetScript("OnLeave", function(self) self.whole = nil; GameTooltip:Hide() end)
end

-- Every field of a pooled row is set here, so nothing of an earlier entry stays.
local function fillRow(r, e)
    local ctx = page and page.ctx
    local raiderView = not ns.IsOfficerView()
    r.a:SetWidth(e.kind == "raider" and NAME_W or COL_A_W)
    r.p:SetText("")
    r.b:SetText("")
    r.c:SetText("")
    local shownChips = 0
    local head = e.kind == "oldhead"
    r.load.index = head and e.index or nil
    r.load:SetShown(head and ns.IsOfficerView() or false)
    -- not .label: that is the link's own text (a hover over it read a string)
    r.drop.index, r.drop.raidLabel = head and e.index or nil, head and e.label or nil
    r.drop:SetShown(head)
    r.drop:ClearAllPoints()
    if r.load:IsShown() then r.drop:SetPoint("RIGHT", r.load, "LEFT", -4, 0) else r.drop:SetPoint("RIGHT", -4, 0) end
    -- the links take the end of the last column in a head row
    r.c:SetWidth(head and (COL_C_W - OLD_LINKS_W) or COL_C_W)
    if head then
        r.a:SetText((e.open and "- " or "+ ") .. e.label)
        r.c:SetText(GREY .. e.text .. "|r")
    elseif e.kind == "item" then
        r.a:SetText(W.ItemLabel(e.item))
        r.c:SetText(e.text)
    elseif e.kind == "raider" then
        local was = e.was
        r.a:SetText((ctx and coloured(ctx, e.name) or e.name) .. (was and (GREY .. L[" (Liste: %s)|r"]:format(was)) or ""))
        r.p:SetText(e.plus > 0 and tostring(e.plus) or (GREY .. "0|r"))
        r.b:SetText(e.over and (RED .. e.n .. "|r") or tostring(e.n))
        r.c:SetText(e.text)
    else
        r.a:SetText(e.label)
        if e.kind == "unclear" then
            for i, name in ipairs(e.suggest or {}) do
                if i > MAX_CHIPS then break end
                local chip = r.chips[i]
                chip.label:SetText(name)
                W.FitChip(chip, nil, CHIP_MAX_W)
                chip.from, chip.to = e.name, name
                chip:SetOn(false)
                chip:Show()
                shownChips = i
            end
        else
            r.c:SetText(e.text or "")
        end
    end
    for i = shownChips + 1, MAX_CHIPS do
        local chip = r.chips[i]
        chip.from, chip.to = nil, nil
        chip:Hide()
    end
    if raiderView and e.mine then r.sel:Show() else r.sel:Hide() end
end

ns.RegisterPanel{ key = "softres", label = L["Soft-Reserves"], sub = L["Die Reservierungen des Raids: wer welches Item will."], icon = "Interface\\Icons\\INV_Scroll_03", order = 14, group = "raid",
    create = function(parent)
        local f = W.Page(parent)
        page = f
        -- head row: the list, import and clear on the right; then the check; then the views with remind and post (officers)
        f:Bands({ "row", "row", "row" })
        f.state = W.Text(f, T.FONT.body)
        f.clear = W.Link(f, L["Löschen##Knopf"], function() ns.ClearSoftRes() end)
        f.import = W.Button(f, L["Importieren"], 110, function() ns.ToggleSoftResFrame() end)
        f.take = W.Button(f, L["Liste übernehmen"], 130, function() ns.TakeSoftResOffer() end)
        W.Tooltip(f.take, L["Liste übernehmen"], L["Ersetzt deine Liste durch die neuere, die ein anderer Offizier mit dem Raid geteilt hat."])
        -- F-309: the SR round (Forever): start it (officers, the raid's lead) and its window (everyone in a round)
        -- the start green, as "Importieren" but not red; the window a quiet link
        f.round = W.Button(f, L["SR-Runde starten"], 130, function() ns.SRRound.Window.ShowStart() end, { green = true })
        -- yellow: the round's window a step of its own, apart from the green start
        f.window = W.Button(f, L["SR-Fenster"], 110, function() ns.SRRound.Window.Toggle() end, { yellow = true })
        -- while another officer's round runs, the start waits (only who started it ends it)
        W.Tooltip(f.round, L["SR-Runde starten"], function()
            local other = ns.SRRound and ns.SRRound.OtherHost()
            if other then return L["Die SR-Runde von %s läuft noch. Eine neue startet erst, wenn sie beendet ist."]:format(other) end
            return L["Die Raider reservieren selbst im Spiel: im SR-Fenster oder mit '!sr [Item]' an dich. Danach verrollst du wie nach einem Import."]
        end)
        W.FitChip(f.round, 130)
        W.FitChip(f.window, 110)
        W.FitChip(f.clear)
        W.FitChip(f.import, 110)
        W.FitChip(f.take, 130)
        -- F-318: no current list but old raids: one click to the newest
        f.toOld = W.Link(f, L["Zu den alten Raids"], function() oldOpen = {}; chooseView("old") end)
        W.FitChip(f.toOld)
        f:Place(1, { { f.state, fill = true } }, { f.take, f.toOld, f.round, f.window, f.import, f.clear }, { shown = true })
        f.check = W.Text(f, T.FONT.text)
        f.search = W.SearchBox(f, SEARCH_W, function(text)
            search = (text or ""):match("^%s*(.-)%s*$")
            f.list.offset = 0
            ns.Refresh()
        end, L["Item, Name oder Klasse"])
        f:Place(2, { { f.check, fill = true } }, { f.search }, { shown = true })
        f.views = {}
        f.views.items = W.Tab(f, "Items", function() chooseView("items") end)
        f.views.raider = W.Tab(f, L["Raider##Spalte"], function() chooseView("raider") end)
        f.views.check = W.Tab(f, L["Abgleich"], function() chooseView("check") end)
        f.views.old = W.Tab(f, L["Alte Raids"], function() chooseView("old") end)
        for _, c in pairs(f.views) do W.FitChip(c) end
        f.post = W.Link(f, L["Im Raid posten"], function()
            local n, why = ns.PostSoftResSummary()
            if not n and why then ns.msg(why) end
        end)
        f.remind = W.Link(f, L["Erinnern"], function() ns.ConfirmSoftResReminders() end)
        W.FitChip(f.post)
        f.link = W.Link(f, L["SR-Link posten"], function()
            local ok, why = ns.PostSoftResLink()
            if not ok and why then ns.msg(why) end
        end)
        W.FitChip(f.link)
        W.Tooltip(f.link, L["SR-Link posten"], L["Der Link zu eurer Liste auf softres.it, in den Schlachtzugschat. Geht nur nach einem Import mit dem Gargul-Code: nur darin steht, welche Liste es ist."])
        W.Tooltip(f.remind, L["Erinnern"], L["Flüstert jedem im Raid ohne Reservierung einmal pro Liste, nach einer Rückfrage."])
        W.Tooltip(f.post, L["Im Raid posten"], L["Wie viele reserviert haben und wer noch nicht, in den Schlachtzugschat."])
        f:Place(3, { f.views.items, f.views.raider, f.views.check, f.views.old }, { f.remind, f.post, f.link })
        f:Footer({ "hint" })
        local _, heads = f:Columns(COLS)
        f.heads = { heads.a, heads.b, heads.c }
        f.plusHead = heads.p
        f.list = f:List(ROWS, ROW_H, buildRow, fillRow)
        f.empty = f:Empty()
        return f
    end,
    refresh = function(f)
        local officer = ns.IsOfficerView()
        local ctx = context()
        f.ctx = ctx
        local sr = ctx.sr
        if sr then
            local old = ns.SoftResAge(sr) or 0
            local warn = old > (ns.Get("softres.warnDays") or 7)
            local reservers = ctx.check and ctx.check.reservers or 0
            f.state:SetText(L["%sListe vom %s%s:|r %d Reservierungen von %d %s%s"]:format(warn and ORANGE or "|cff4fbf7a",
                ns.SoftResShortDate(sr.date), sr.from and L[" von %s"]:format(sr.from) or "", sr.count or 0, reservers,
                plural(reservers, L["Raider##von"], L["Raidern##von"]), warn and L[", %d Tage alt"]:format(old) or ""))
        else
            local old = ns.SoftResHistory()[1]
            if old then
                f.state:SetText(GREY .. L["Keine aktuelle Liste. Die vom %s steht unter \"Alte Raids\"."]
                    :format(ns.SoftResShortDate(old.date)) .. "|r")
            else
                f.state:SetText(GREY .. L["Keine Soft-Reserves geladen."] .. "|r")
            end
        end
        f.toOld:SetShown(not sr and view ~= "old" and ns.SoftResHistory()[1] ~= nil or false)
        local offer = officer and ns.SoftResOffer and ns.SoftResOffer()
        local line = checkLine(ctx)
        if offer then
            line = ORANGE .. L["Neuere Liste von %s (%s, %d Reservierungen)"]:format(offer.from, date("%H:%M", offer.at), offer.n)
                .. "|r" .. (line ~= "" and (" · " .. line) or "")
        end
        f.check:SetText(line)
        f.take:SetShown(offer and true or false)
        local R = ns.SRRound
        f.window:SetShown(R and R.Window and (R.View() or R.Lost()) ~= nil or false)
        f.round:SetShown(R and R.Window and not R.Hosted() and R.CanHost() or false)
        f.round:SetEnabled(not (R and R.OtherHost and R.OtherHost()))
        f.views.items:Show(); f.views.raider:Show(); f.views.old:Show()
        if officer then
            f.import:Show(); f.clear:Show()
            f.clear:SetEnabled(sr ~= nil)
            f.views.check:Show()
            local raid = IsInRaid() and sr ~= nil
            local open = raid and #ns.SoftResReminders(ctx.check) or 0
            f.remind:SetText(L["Erinnern (%d)"]:format(open))
            W.FitChip(f.remind)
            f.remind:SetEnabled(raid and open > 0)
            f.post:SetEnabled(raid)
            f.link:SetEnabled(raid and ns.SoftResLink() ~= nil)
            f.remind:Show(); f.post:Show(); f.link:Show()
        else
            f.import:Hide(); f.clear:Hide()
            f.views.check:Hide()
            f.remind:Hide(); f.post:Hide(); f.link:Hide()
        end
        f:Place(1, { { f.state, fill = true } }, { f.take, f.toOld, f.round, f.window, f.import, f.clear }, { shown = true })
        f:Place(3, { f.views.items, f.views.raider, f.views.check, f.views.old }, { f.remind, f.post, f.link }, { shown = true })
        local history = ns.SoftResHistory()
        if view == "old" then
            f.empty:Set(L["Noch keine alten Raids"], L["Ist ein Raid vorbei und du nicht mehr in der Gruppe, steht seine Liste hier."])
        elseif not sr then
            f.empty:Set(L["Keine Soft-Reserves"], officer and L["Importieren nimmt eine softres.it-CSV, ihren Gargul-Code oder Zeilen wie 'Name [Item-Link]'."]
                or L["Die Lootleitung hat noch keine Liste geladen."])
        end
        f.empty:SetShown(view == "old" and #history == 0 or view ~= "old" and not sr)
        local shown = view
        if shown == "check" and not officer then shown = "items" end
        for key, chip in pairs(f.views) do chip:SetOn(key == shown) end
        for i, text in ipairs(HEADS[shown]) do f.heads[i]:SetText(text) end
        f.heads[1]:SetWidth(shown == "raider" and NAME_W or COL_A_W)
        f.plusHead:SetText(shown == "raider" and "+1" or "")
        -- another view starts at its top; a refresh of the same one keeps the place
        if f.shownView ~= shown then f.list.offset = 0 end
        f.shownView = shown
        local me = ns.UnitFullName("player")
        local list
        if shown == "raider" then
            list = found(ctx, raiderRows(ctx, me))
        elseif shown == "check" then
            list = checkRows(ctx)
        elseif shown == "old" then
            list = oldRows(me)
        else
            list = found(ctx, itemRows(ctx, me))
        end
        f.search:SetShown(sr ~= nil and (shown == "items" or shown == "raider"))
        f:Place(2, { { f.check, fill = true } }, { f.search }, { shown = true })
        if #list == 0 and search ~= "" and f.search:IsShown() then
            f.empty:Set(L["Nichts gefunden."], L["Gesucht wird in Items, Namen und Klassen der Liste."])
            f.empty:Show()
        end
        f.list:SetItems(list)
        if shown == "old" then
            f.hint:SetText(#history > 0 and L["Ein Klick auf einen Raid klappt ihn auf oder zu, auf eine Zeile zeigt sie ganz. Bis zu %d Raids."]:format(10) or "")
        elseif not sr then
            -- the empty state over the list says how to import
            f.hint:SetText("")
        elseif shown == "check" then
            f.hint:SetText(#list == 0 and L["Nichts zu prüfen."] or L["Vorschläge korrigieren den Namen und gelten auch für kommende Listen."])
        elseif shown == "items" then
            f.hint:SetText(L["Ein Klick zeigt die ganze Zeile, Shift-Klick auf ein Item fügt den Link in den Chat ein."])
        else
            f.hint:SetText("")
        end
    end }

-- The roster changed: the check may have changed with it. A burst of updates (a 40-man raid forming) makes one refresh half a second later.
local rosterPending = false
ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    if rosterPending then return end
    rosterPending = true
    C_Timer.After(0.5, function()
        rosterPending = false
        local cur = ns.CurrentPage and ns.CurrentPage()
        if cur == "softres" or cur == "overview" then ns.Refresh() end
    end)
end)

ns.RegisterCard{ key = "softres", order = 20, fill = function(c)
    local sr = AmisiaDB and AmisiaDB.softres
    c.title:SetText(L["Soft-Reserves"])
    if not sr then
        c.line1:SetText(L["Keine Liste geladen"])
        if ns.IsOfficerView() then c:SetAction(L["Importieren"], function() ns.ToggleSoftResFrame() end) end
        return
    end
    c.line1:SetText(L["%d Reservierungen, vom %s"]:format(sr.count or 0, ns.SoftResShortDate(sr.date)))
    local roster, label, classes = ns.SoftResRoster(true)
    local chk = ns.SoftResCheck(sr, roster, classes)
    local unclear = chk and #chk.unclear or 0
    local tail = unclear > 0 and L[" · %d %s unklar"]:format(unclear, plural(unclear, L["Name##Anzahl"], L["Namen##Anzahl"])) or ""
    if not label or not chk then
        c.line2:SetText("")
    elseif IsInRaid() then
        c.line2:SetText(L["%d von %d im Raid reserviert"]:format(#chk.ok, chk.roster) .. tail)
    elseif ns.HomeGroup() then
        c.line2:SetText(L["%d von %d in der Gruppe reserviert"]:format(#chk.ok, chk.roster) .. tail)
    else
        c.line2:SetText(L["Abgleich mit letztem Raid: %s"]:format(#chk.missing > 0 and L["%d ohne Reserve"]:format(#chk.missing)
            or L["alle reserviert"]) .. tail)
    end
    if ns.IsOfficerView() and unclear > 0 then
        c:SetAction(L["Prüfen"], function() ns.ShowSoftRes("check") end)
    else
        c:SetAction(L["Öffnen"], function() ns.ShowPage("softres") end)

    end
end }
end)
