-- The SR window (F-309, spec docs/specs/2026-12-15-sr-fenster.md, AmisiaSRRoundFrame, tokens T.SRROUND): the round of
-- Raid/SoftResRound.lua as the raiders reserve in it. Under the title the raid, the loot lead, the free SRs and the
-- time left; on the left a search box (a shift-clicked item link lands in it while it has the focus) and the views
-- "Meine SRs", "Alle SRs" (not in a hidden round), "Suche", then the raid's bosses and "Trash"; on the right the items
-- with icon, name, reservers and the action "Reservieren" / "Zurücknehmen" ("wartet ..." until the host answered).
-- The host closes, opens again and ends the round at the bottom and takes a raider's SR back with a right click on
-- the row; a raider says "Ich will nichts reservieren". The window "SR-Runde starten" (AmisiaSRRoundStart) asks the
-- raid, the SRs per raider, an item more than once, hidden, the end and whether the loaded list stays.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local S = T.SRROUND
local R = ns.SRRound
local GREY, GREEN, ORANGE, RED = T.GREY, T.GREEN, T.ORANGE, "|cffff5050"
local RES = R.RESULT

local GetItemInfo = C_Item.GetItemInfo

local RW = {}
R.Window = RW
local F, startF
local chosen = { kind = "mine" }   -- the shown view: { kind = mine/all/search/boss/trash, i = boss index }
local search = ""

local RESULT_TEXT = {
    [RES.OK] = nil,
    [RES.FULL] = L["Du hast schon %d von %d."],
    [RES.DUP] = L["Das Item hast du schon reserviert."],
    [RES.CLOSED] = L["Die SR-Runde ist geschlossen."],
    [RES.ITEM] = L["Dieses Item ist nicht reservierbar."],
    [RES.RAID] = L["Du bist nicht im Raid der Lootleitung."],
    [RES.NOTRES] = L["Das Item hattest du nicht reserviert."],
    [RES.BUSY] = L["Zu viele Anfragen, kurz warten."],
}

local function itemIcon(id)
    local icon = C_Item and C_Item.GetItemIconByID and ns.Plain(C_Item.GetItemIconByID(id)) or nil
    return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function classOf(name)
    local ok, class = ns.InGroup(name)
    return ok and class or nil
end

-- "du x2, Anna, Bob" in class colours, oneself green.
local function whoText(names)
    local count, order = {}, {}
    for _, n in ipairs(names or {}) do
        if not count[n] then order[#order + 1] = n end
        count[n] = (count[n] or 0) + 1
    end
    local self = ns.UnitFullName("player")
    local parts = {}
    for _, n in ipairs(order) do
        local isMe = self and ns.SameName(n, self)
        local text = isMe and L["du"] or n
        if count[n] > 1 then text = ("%s x%d"):format(text, count[n]) end
        parts[#parts + 1] = isMe and (GREEN .. text .. "|r") or ns.ClassColored(text, classOf(n))
    end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- What the lists hold
---------------------------------------------------------------------------
local function categories(v)
    local out = { { kind = "mine", label = L["Meine SRs"], count = #v.mine } }
    if not v.hidden or v.host then
        local n = 0
        for _ in pairs(v.items or {}) do n = n + 1 end
        out[#out + 1] = { kind = "all", label = L["Alle SRs"], count = n }
    end
    if search ~= "" then out[#out + 1] = { kind = "search", label = L["Suche"] } end
    out[#out + 1] = { kind = "head", label = R.RaidName(v.key) }
    local loot = R.Loot(v.key)
    for i, b in ipairs(loot.bosses) do out[#out + 1] = { kind = "boss", i = i, label = b.name, count = #b.items } end
    if #loot.trash > 0 then out[#out + 1] = { kind = "trash", label = L["Trash##SR"], count = #loot.trash } end
    return out
end

local function sortedIds(set)
    local out = {}
    for id in pairs(set) do out[#out + 1] = id end
    table.sort(out, function(a, b)
        local na, nb = ns.ItemName(a), ns.ItemName(b)
        if na ~= nb then return na < nb end
        return a < b
    end)
    return out
end

local function itemIds(v)
    local loot = R.Loot(v.key)
    if chosen.kind == "mine" then
        local set = {}
        for _, id in ipairs(v.mine) do set[id] = true end
        return sortedIds(set)
    elseif chosen.kind == "all" then
        return sortedIds(v.items or {})
    elseif chosen.kind == "boss" then
        local b = loot.bosses[chosen.i]
        return b and b.items or {}
    elseif chosen.kind == "trash" then
        return loot.trash
    elseif chosen.kind == "search" then
        local linked = ns.ItemID(search)
        if linked then return { linked } end
        local q, set = ns.Fold and ns.Fold(search) or search:lower(), {}
        local function look(id)
            local n = ns.ItemName(id)
            if (ns.Fold and ns.Fold(n) or n:lower()):find(q, 1, true) then set[id] = true end
        end
        for id in pairs(loot.all) do look(id) end
        for id in pairs(v.items or {}) do look(id) end
        return sortedIds(set)
    end
    return {}
end

---------------------------------------------------------------------------
-- The rows
---------------------------------------------------------------------------
local function buildCat(r)
    r.sel = W.SelectBar(r)
    r.label = W.Text(r, T.FONT.body, S.LEFT_W - 2 * S.CAT_PAD - 30)
    r.label:SetPoint("LEFT", S.CAT_PAD, 0)
    r.count = W.Text(r, T.FONT.text, 30)
    r.count:SetPoint("RIGHT", -S.CAT_PAD, 0)
    r.count:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self)
        local e = self.item
        if not e or e.kind == "head" then return end
        chosen = { kind = e.kind, i = e.i }
        RW.Refresh()
    end)
end

local function fillCat(r, e)
    local head = e.kind == "head"
    r.label:SetText(head and (T.GOLD_TEXT .. e.label .. "|r") or e.label)
    r.count:SetText(e.count and e.count > 0 and (GREY .. e.count .. "|r") or "")
    r.sel:SetShown(not head and e.kind == chosen.kind and e.i == chosen.i)
    r.bg:SetShown(not head)
end

local function showResult(text)
    if F then F.result:SetText(text or "") end
end

local function request(e, op)
    local ok, why = R.Request(op, e.id)
    if ok == nil then showResult(RED .. (why or "") .. "|r") return end
    if ok == false and type(why) == "number" then
        local v = R.View()
        local text = RESULT_TEXT[why]
        if why == RES.FULL and v then text = text:format(#v.mine, v.max) end
        showResult(ORANGE .. (text or "") .. "|r")
    else
        showResult("")
    end
end

-- the main action: reserve while the raider has none of it (or may take it again), else take it back
local function act(self)
    local e = self:GetParent().item
    if not e then return end
    request(e, (e.mineN == 0 or (e.dup and e.left > 0)) and "+" or "-")
end

-- "Zurück" beside "Nochmal" in a round where an item may be taken more than once
local function back(self)
    local e = self:GetParent().item
    if e then request(e, "-") end
end

local function buildItem(r)
    r.icon = CreateFrame("Button", nil, r)
    r.icon:SetSize(S.ICON, S.ICON)
    r.icon:SetPoint("LEFT", S.ICON_X, 0)
    r.icon.tex = r.icon:CreateTexture(nil, "ARTWORK")
    r.icon.tex:SetAllPoints()
    r.icon.edges = W.Border(r.icon, 1, 1, 1, 1)
    r.name = W.Text(r, T.FONT.body)
    r.name:SetPoint("TOPLEFT", S.NAME_X, -3)
    r.name:SetPoint("RIGHT", -(S.ACT_W + S.BACK_W + 12), 0)
    r.who = W.Text(r, T.FONT.text)
    r.who:SetPoint("TOPLEFT", S.NAME_X, S.WHO_Y)
    r.who:SetPoint("RIGHT", -(S.ACT_W + S.BACK_W + 12), 0)
    r.act = W.Chip(r, "", S.ACT_W, act)
    r.act:SetPoint("RIGHT", -4, 0)
    r.back = W.Chip(r, L["Zurück##SR"], S.BACK_W, back)
    r.back:SetPoint("RIGHT", r.act, "LEFT", -T.CHIP_GAP, 0)
    local function enter(self)
        local e = (self.item or self:GetParent().item)
        if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(W.ItemLink(e.id))
        GameTooltip:Show()
    end
    r:SetScript("OnEnter", enter)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.icon:SetScript("OnEnter", enter)
    r.icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        local e = self.item
        if not e then return end
        if IsShiftKeyDown and IsShiftKeyDown() then
            local _, link = GetItemInfo(e.id)
            if link then W.InsertLink(link) end
            return
        end
        -- the host takes a raider's SR back (right click): one entry per reserver
        if button == "RightButton" and e.host and #e.names > 0 then
            local entries, seen = {}, {}
            for _, n in ipairs(e.names) do
                if not seen[n] then
                    seen[n] = true
                    entries[#entries + 1] = { L["Entfernen: %s"]:format(n), function() R.Remove(e.id, n) end }
                end
            end
            W.Menu(self, entries)
        end
    end)
end

local function fillItem(r, e)
    r.icon.tex:SetTexture(itemIcon(e.id))
    local c = T.QUALITY_RGB[R.Quality(e.id) or 1] or T.QUALITY_RGB[1]
    W.SetBorderColor(r.icon.edges, c[1], c[2], c[3], 1)
    r.name:SetText(W.ItemText(e.id))
    if e.hidden and not e.host then
        r.who:SetText(e.mineN > 0 and (GREEN .. L["von dir reserviert"] .. "|r") or "")
    else
        r.who:SetText(#e.names > 0 and whoText(e.names) or (GREY .. L["noch niemand"] .. "|r"))
    end
    local again = e.dup and e.mineN > 0 and e.left > 0
    local label
    if e.pending then
        label = L["wartet ..."]
    elseif again then
        label = L["Nochmal (%dx)"]:format(e.mineN)
    elseif e.mineN > 0 then
        label = L["Zurücknehmen"]
    else
        label = L["Reservieren"]
    end
    r.act.label:SetText(label)
    r.act:SetOn(e.mineN > 0 and not again)
    r.act:SetEnabled(e.open and not e.pending and (e.mineN > 0 or e.left > 0))
    r.back:SetShown(again and not e.pending and e.open and true or false)
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function stateText(v)
    if not v then
        return GREY .. L["Keine SR-Runde. Die Lootleitung startet sie auf der Seite Soft-Reserves."] .. "|r"
    end
    local parts = { T.GOLD_TEXT .. R.RaidName(v.key) .. "|r", L["Lootleitung: %s"]:format(v.hostName or "?") }
    if v.stale then
        parts[#parts + 1] = ORANGE .. L["Lootleitung nicht erreichbar"] .. "|r"
    elseif not v.open then
        parts[#parts + 1] = ORANGE .. L["Geschlossen"] .. "|r"
    elseif v.left == nil then
        parts[#parts + 1] = GREY .. L["wartet auf die Lootleitung ..."] .. "|r"
    elseif v.none and #v.mine == 0 then
        parts[#parts + 1] = GREY .. L["Du willst nichts reservieren."] .. "|r"
    else
        parts[#parts + 1] = (v.left > 0 and GREEN or ORANGE) .. L["Noch %d von %d frei"]:format(v.left, v.max) .. "|r"
    end
    if v.open and v.ends then
        local rest = math.max(0, v.ends - ns.ServerTime())
        parts[#parts + 1] = L["bis %s (%d min)"]:format(date("%H:%M", v.ends), math.ceil(rest / 60))
    end
    if v.host then parts[#parts + 1] = L["%d SRs von %d Raidern"]:format(v.count or 0, v.reservers or 0) end
    return table.concat(parts, " · ")
end

local function refresh()
    if not F or not F:IsShown() then return end
    local v = R.View()
    F.state:SetText(stateText(v))
    local host = v and v.host
    F.close:SetShown(host and v.open and true or false)
    F.reopen:SetShown(host and not v.open and true or false)
    F.finish:SetShown(host and true or false)
    F.none:SetShown(v and not host and v.open and #v.mine == 0 and not v.none and true or false)
    F.start:SetShown(not v and R.CanHost())
    W.Row(F, { F.start, F.close, F.reopen, F.finish, F.none }, T.CHIP_GAP, T.WINDOW_PAD, S.BUTTON_Y,
        { point = "BOTTOMRIGHT", right = true, shown = true })
    if not v then
        F.cats:SetItems({})
        F.items:SetItems({})
        F.empty:SetText("")
        return
    end
    if v.result and v.result.t ~= F.shownResult then
        F.shownResult = v.result.t
        local text = RESULT_TEXT[v.result.res]
        if text and v.result.res == RES.FULL then text = text:format(#v.mine, v.max or 0) end
        showResult(text and (ORANGE .. text .. "|r") or "")
    end
    local cats = categories(v)
    -- a view that went (a hidden round, an empty search) falls back to the own SRs
    local found = false
    for _, e in ipairs(cats) do if e.kind == chosen.kind and e.i == chosen.i then found = true end end
    if not found then chosen = { kind = "mine" } end
    F.cats:SetItems(cats)
    local rows = {}
    for _, id in ipairs(itemIds(v)) do
        local mineN = R.MineCount(v, id)
        rows[#rows + 1] = { id = id, names = v.items and v.items[id] or {}, mineN = mineN, pending = v.pending and v.pending[id] ~= nil,
            open = v.open, left = v.left or 0, max = v.max or 0, dup = v.dup, hidden = v.hidden, host = v.host }
    end
    F.items:SetItems(rows)
    local emptyText = ""
    if #rows == 0 then
        if chosen.kind == "mine" then
            emptyText = L["Du hast noch nichts reserviert. Links einen Boss wählen."]
        elseif chosen.kind == "all" then
            emptyText = L["Noch hat niemand reserviert."]
        elseif chosen.kind == "search" then
            emptyText = L["Nichts gefunden."]
        else
            emptyText = L["Für diesen Boss kennt Amisia keine Beute. Ein Item-Link in der Suche geht auch."]
        end
    end
    F.empty:SetText(GREY .. emptyText .. "|r")
end
RW.Refresh = refresh

local function build()
    F = W.Window("AmisiaSRRoundFrame", S.W, S.H, { title = L["SR-Fenster"], strata = "HIGH", onShow = refresh })
    F:SetPoint("CENTER", 0, 40)
    local pad = T.WINDOW_PAD
    F.state = W.Text(F, T.FONT.text, S.W - 2 * pad)
    F.state:SetPoint("TOPLEFT", pad, S.STATE_Y)

    F.search = W.SearchBox(F, S.LEFT_W, function(text)
        search = (text or ""):match("^%s*(.-)%s*$")
        if search ~= "" then chosen = { kind = "search" } end
        refresh()
    end)
    F.search:SetPoint("TOPLEFT", pad, S.SEARCH_Y)

    F.cats = W.List(F, S.CAT_ROWS, S.CAT_ROW_H, buildCat, fillCat, { bar = false })
    F.cats:SetPoint("TOPLEFT", pad, S.CAT_Y)
    F.cats:SetWidth(S.LEFT_W)

    F.items = W.List(F, S.ITEM_ROWS, S.ITEM_ROW_H, buildItem, fillItem)
    F.items:SetPoint("TOPLEFT", S.ITEM_X, S.ITEM_Y)
    F.items:SetWidth(S.W - S.ITEM_X - pad - T.SCROLL_ROOM)
    F.empty = W.Text(F, T.FONT.text, S.W - S.ITEM_X - pad - T.SCROLL_ROOM, true)
    F.empty:SetPoint("TOPLEFT", S.ITEM_X + 8, S.ITEM_Y - 12)

    F.result = W.Text(F, T.FONT.text, S.W - 2 * pad, true)
    F.result:SetPoint("BOTTOMLEFT", pad, S.RESULT_Y)
    F.result:SetHeight(S.TEXT_H)
    F.result:SetJustifyV("TOP")

    F.start = W.Button(F, L["SR-Runde starten"], 130, function() RW.ShowStart() end)
    F.close = W.Button(F, L["Schließen##SR"], 110, function() R.Close() end)
    F.reopen = W.Button(F, L["Wieder öffnen"], 110, function() R.Reopen() end)
    F.finish = W.Link(F, L["Beenden##SR"], function()
        W.Confirm(L["SR-Runde beenden"], L["Die Runde beenden? Die Liste bleibt als Soft-Reserve-Liste, die Raider können nichts mehr ändern."],
            L["Beenden##SR"], function() R.Finish() end)
    end)
    F.none = W.Link(F, L["Ich will nichts reservieren"], function()
        local ok, why = R.Request("n", 0)
        if ok == nil then showResult(RED .. (why or "") .. "|r") end
    end)
    for _, b in ipairs({ F.start, F.close, F.reopen, F.finish, F.none }) do W.FitChip(b) end
    W.Tooltip(F.close, L["Schließen##SR"], L["Keine Änderungen mehr. Die Raider sehen \"Geschlossen\"; im Raidchat steht, wie viele reserviert haben."])
    W.Tooltip(F.finish, L["Beenden##SR"], L["Beendet die Runde: die Fenster der Raider gehen zu, die Liste bleibt die Soft-Reserve-Liste."])
    W.Tooltip(F.none, L["Ich will nichts reservieren"], L["Sagt der Lootleitung, dass du nichts willst: du stehst dann nicht unter \"Im Raid ohne Reserve\"."])
    -- the time left ticks while the window is open
    local since = 0
    F:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate SR window", function(_, elapsed)
        since = since + (elapsed or 0)
        if since >= 5 then since = 0; refresh() end
    end))
    RW.F = F
end

function RW.Show()
    if not F then build() end
    F:Show()
    refresh()
end

function RW.Toggle()
    if not F then build() end
    if F:IsShown() then F:Hide() else RW.Show() end
end

function RW.Shown() return F ~= nil and F:IsShown() end

-- A link shift-clicked into the chat lands in the search while it has the focus.
local function onInsertLink(link)
    if F and F.search and F.search:HasFocus() and ns.ItemID(link) then
        F.search:SetText(link)
        search = link
        chosen = { kind = "search" }
        refresh()
    end
end
if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
    hooksecurefunc(ChatFrameUtil, "InsertLink", ns.Perf.Wrap("Hook InsertLink SR", onInsertLink))
end
if type(ChatEdit_InsertLink) == "function" then
    hooksecurefunc("ChatEdit_InsertLink", ns.Perf.Wrap("Hook ChatEdit_InsertLink SR", onInsertLink))
end

-- item names arrive later: the open window shows them
local due = false
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function()
    if due or not (F and F:IsShown()) then return end
    due = true
    C_Timer.After(0.5, function()
        due = false
        refresh()
    end)
end)

---------------------------------------------------------------------------
-- The window "SR-Runde starten"
---------------------------------------------------------------------------
local function startRow(i, label, field)
    local y = S.ROWS_Y - (i - 1) * S.ROW_H
    local t = W.Text(startF, T.FONT.body, S.LABEL_W)
    t:SetPoint("TOPLEFT", T.WINDOW_PAD, y - 4)
    t:SetText(label)
    field:SetPoint("TOPLEFT", S.FIELD_X, y)
    return t
end

local function buildStart()
    startF = W.Window("AmisiaSRRoundStart", S.START_W, S.START_H, { title = L["SR-Runde starten"], strata = "DIALOG" })
    startF:SetPoint("CENTER", 0, 80)
    startF.raid = W.Choice(startF, S.FIELD_W)
    startRow(1, L["Raid"], startF.raid)
    startF.max = W.Stepper(startF, S.FIELD_W)
    startF.max:Configure(1, 5, 1)
    startRow(2, L["SRs je Raider"], startF.max)
    startF.dup = W.Toggle(startF)
    startRow(3, L["Ein Item mehrfach"], startF.dup)
    startF.hidden = W.Toggle(startF)
    startRow(4, L["Verdeckt"], startF.hidden)
    W.Tooltip(startF.hidden, L["Verdeckt"], L["Jeder sieht nur seine eigenen Reservierungen; die Liste wird nicht geteilt."])
    startF.minutes = W.NumberStepper(startF, S.FIELD_W)
    startF.minutes:Configure(0, 600, 5, function(m) return m == 0 and L["kein Ende"] or L["%d Minuten##SR"]:format(m) end)
    startRow(5, L["Ende nach"], startF.minutes)
    startF.keep = W.Toggle(startF)
    startF.keepLabel = startRow(6, L["Geladene Liste behalten"], startF.keep)
    W.Tooltip(startF.keep, L["Geladene Liste behalten"], L["An: die Runde schreibt in die geladene Liste (z. B. einen softres.it-Import). Aus: die Runde beginnt mit einer leeren Liste."])
    startF.result = W.Text(startF, T.FONT.text, S.START_W - 2 * T.WINDOW_PAD, true)
    startF.result:SetPoint("BOTTOMLEFT", T.WINDOW_PAD, S.RESULT_Y)
    local go = W.Button(startF, L["Starten"], 110, function()
        local ok, why = R.Start({ key = startF.raid.current, max = startF.max.current, dup = startF.dup:GetChecked(),
            hidden = startF.hidden:GetChecked(), minutes = (startF.minutes.current or 0) > 0 and startF.minutes.current or nil,
            keep = startF.keep:IsShown() and startF.keep:GetChecked() })
        if not ok then startF.result:SetText(RED .. (why or "") .. "|r") return end
        startF:Hide()
        RW.Show()
    end)
    go:SetPoint("BOTTOMRIGHT", -T.WINDOW_PAD, S.BUTTON_Y)
    startF.go = go
end

function RW.ShowStart()
    if not R.CanHost() then
        ns.msg(L["Eine SR-Runde starten Offiziere oder die Raidleitung, in einem eigenen Raid."])
        return
    end
    if not startF then buildStart() end
    local values = {}
    for _, r in ipairs(R.Raids()) do values[#values + 1] = { r.key, r.name } end
    startF.raid:SetValues(values)
    local here = R.HereKey()
    startF.raid:SetValue(here or startF.raid.current or (values[1] and values[1][1]))
    startF.max:SetValue(startF.max.current or 2)
    startF.minutes:SetValue(startF.minutes.current or 0)
    local sr = AmisiaDB.softres
    local own = sr and not sr.from and (tonumber(sr.count) or 0) > 0
    startF.keep:SetShown(own and true or false)
    startF.keepLabel:SetShown(own and true or false)
    if own then
        startF.keepLabel:SetText(L["Geladene Liste behalten (%d)"]:format(tonumber(sr.count) or 0))
        startF.keep:SetChecked(true)
    end
    -- a list hidden on softres.it stays hidden when the round keeps it
    startF.hidden:SetChecked(own and sr.hidden and true or false)
    startF.result:SetText("")
    startF:Show()
end
end)
