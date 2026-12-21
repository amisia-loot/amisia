-- Quests page: every quest of the world for the own character (Quests.lua) - in the log, open to take,
-- locked with the reason, done - with search, the zone pick and the filters behind "Filter". On top the box
-- "Was jetzt?" (F-353): the quests ready to hand in, the log, the quests to take near the player. The list:
-- "Im Log" first, then "Verfügbar in <Zone>" (the player's zone), then the other zones; each row with level,
-- title and chain progress, status, XP, the rewards' icons (an upgrade framed green), the arrow (waypoint to
-- the quest giver) and the diamond (world map). A click on a quest opens its view (F-349): the quest path with
-- every step of the open pre-quests and the quest (Gear/QuestSteps.lua), the next step with "Hinführen", the
-- rewards and what the quest needs.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, Q, T = ns.W, ns.Quests, ns.Theme
local GOLD_TEXT = T.GOLD_TEXT
local GREY = T.GREY
local GREEN = "|cff4fd16b"
local RED = "|cffff6040"
local YELLOW = "|cffffd100"
local QUALITY = T.QUALITY_HEX
local ICON = "Interface\\Icons\\INV_Misc_Book_08"
-- rows of 24 from the column heads (146, under the box and the counts) to the footer (442): 11
local ROWS, ROW_H = 11, 24
local GAP = 1            -- seconds between two rebuilds after changes
local STATUS_COLOR = { active = YELLOW, open = GREEN, locked = RED, done = GREY }
local HINT = L["Klick auf eine Quest: ihr Questweg mit allen Schritten. Pfeil: Wegpunkt zum Questgeber. Raute: Weltkarte."]
local VHINT = L["Pfeil: Wegpunkt zu diesem Schritt. Raute: Weltkarte. Haken und Zahlen kommen aus deinem Questlog."]
local V = T.QUESTVIEW
local P = T.QUESTPAGE
local QS = ns.QuestSteps
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "
local HELP = L["Hier findest du jede Quest für deine Figur: was als Nächstes dran ist, was du annehmen kannst und wohin du gehst."]

local page
local nameMissing = false

-- The window state in settings.questsPage (Quests.PageState): search, zone ("all", "here" or a
-- uiMapID), show (the statuses of the menu "Filter"), chains, upgrades, mine, collapsed (the zone heads folded,
-- Quests.LOG_GROUP the head "Im Log"), helpSeen (the first-open help line was shown, F-353); the quest view
-- (F-349): open (the quest shown), openItem (the reward the gear planner came from), openPre (the done
-- pre-quests unfolded), openNeeds (what the quest needs unfolded).
local function state()
    local q = Q.PageState()
    if type(q.show) ~= "table" then q.show = { open = true, active = true, locked = false, done = false } end
    if type(q.collapsed) ~= "table" then q.collapsed = {} end
    q.expanded = nil   -- the unfolded rows before the quest view (F-349)
    if q.mine == nil then q.mine = true end
    if type(q.search) ~= "string" then q.search = "" end
    if q.zone == nil then q.zone = "all" end
    return q
end

local longDate = ns.LongDate

local function itemText(id)
    local f = C_Item and C_Item.GetItemInfo
    local name, q, _
    if f then name, _, q = f(id) end
    if not name then nameMissing = true end
    return ("|c%s%s|r"):format(QUALITY[q or 1] or QUALITY[1], name or ("Item " .. tostring(id)))
end

-- The level in the quest log's colours (simplified): red when it cannot be taken yet, yellow around
-- the own level, green below, grey far below.
local function levelText(r)
    if (r.min or 0) <= 0 then return "" end
    local my = ns.QuestOpts().level
    local c
    if r.min > my then c = RED
    elseif r.min >= my - 2 then c = YELLOW
    elseif r.min >= my - 8 then c = GREEN
    else c = GREY end
    return c .. r.min .. "|r"
end

local function markText(e)
    if not e or not e.mark then return "" end
    local c = e.later and "|cffff9933" or (e.up and GREEN or GREY)
    return c .. e.mark .. "|r"
end

---------------------------------------------------------------------------
-- Rows: the list with the opened quests' chains and rewards
---------------------------------------------------------------------------

local function filterOf(s)
    local zone = s.zone
    if zone == "here" then zone = Q.HereZone() or -1 elseif zone == "all" then zone = nil end
    -- "Im Log" first, then the player's zone (F-353)
    return { zone = zone, search = s.search, show = s.show, chains = s.chains, upgrades = s.upgrades, mine = s.mine,
        collapsed = s.collapsed, logFirst = true, here = Q.HereZone() }
end

local function rowsOf(s)
    return ns.QuestList(filterOf(s))
end

-- the columns of the list (590 wide, 12 px for its scroll bar): level, title, status, XP, the rewards'
-- icons and the arrow and diamond (no text cells); a group's head starts at P.GROUP_X over the whole row
local COLS = { { "level", 4, 30, L["Stufe"] }, { "title", 40, 214, "Quest" }, { "status", 258, 128, "Status" },
    { "xp", 390, 50, L["EP"], justify = "RIGHT" }, { "reward", 448, 76, L["Belohnung"], cell = false },
    { "go", 528, 58, "", cell = false } }
local TITLE_X, TITLE_W = COLS[2][2], COLS[2][3]
local GROUP_W = COLS[4][2] + COLS[4][3] - P.GROUP_X

-- "1150", "~925" (an estimate: seen at another level), "" when never seen (Collect/QuestXP.lua)
local function xpText(qid)
    local QX = ns.QuestXP
    local v, how = nil, nil
    if QX and QX.For then v, how = QX.For(qid) end
    if not v then return "" end
    return P.XP .. ((how == "scaled" or how == "other") and ("~" .. v) or tostring(v)) .. "|r"
end

local function titleAt(r, group)
    r.title:ClearAllPoints()
    r.title:SetPoint("LEFT", group and P.GROUP_X or TITLE_X, 0)
    r.title:SetWidth(group and GROUP_W or TITLE_W)
end

local function fillRow(r, e)
    r.way:Hide()
    r.map:Hide()
    for _, b in ipairs(r.rw) do b:Hide() end
    r.title:SetTextColor(1, 1, 1)
    if e.kind == "zone" then
        titleAt(r, true)
        r.title:SetText(GOLD_TEXT .. (e.collapsed and "+ " or "- ") .. e.name .. (" (%d)"):format(e.n) .. "|r")
        r.level:SetText("")
        r.status:SetText("")
        r.xp:SetText("")
        return
    end
    titleAt(r, false)
    local info = e.info or ns.QuestState(e.qid)
    local rec = info.rec
    local color = STATUS_COLOR[info.status] or ""
    local c = ns.QuestChain(e.qid)
    local title = info.title
    if info.status == "done" then title = GREY .. title .. "|r" end
    r.title:SetText(title .. (c and (GREY .. " [" .. Q.ChainText(c) .. "]|r") or ""))
    r.level:SetText(levelText(rec))
    if info.status == "active" and QS.IsReady(e.qid) then
        r.status:SetText(GREEN .. L["abgabebereit"] .. "|r")
    else
        r.status:SetText(color .. Q.StatusText(info) .. "|r")
    end
    r.xp:SetText(info.status == "done" and "" or xpText(e.qid))
    local rw = ns.QuestRewards(e.qid)
    for i = 1, math.min(P.ICONS, #rw.list) do
        local x, b = rw.list[i], r.rw[i]
        b.id = x.id
        local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(x.id)
        b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        local q
        if C_Item and C_Item.GetItemInfo then q = select(3, C_Item.GetItemInfo(x.id)) end
        if not q then nameMissing = true end
        local col = x.up and P.UP or T.QUALITY_RGB[q or 1] or T.QUALITY_RGB[1]
        W.SetBorderColor(b.edges, col[1], col[2], col[3], x.up and 1 or 0.6)
        b:Show()
    end
    if Q.HasPlace(e.qid) then
        r.way:Show()
        r.map:Show()
    end
end

-- A quest's tooltip at owner: title, level, state with the reasons, start, chain, rewards; the list's
-- row (kind "quest") and the box's nearby quest (kind "near") add what a click does.
local function questTipAt(owner, qid, kind)
    local info = qid and ns.QuestState(qid)
    if not info then return end
    local e = { qid = qid, kind = kind }
    local r = info.rec
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(info.title, 1, 0.82, 0)
    if r.min > 0 then GameTooltip:AddLine(L["ab Level %s"]:format(r.min), 0.85, 0.85, 0.85) end
    GameTooltip:AddLine(Q.STATUS_TEXT[info.status], 0.85, 0.85, 0.85)
    for _, reason in ipairs(info.reasons) do GameTooltip:AddLine(reason.text, 1, 0.38, 0.25, true) end
    if info.note then GameTooltip:AddLine(L["%s (nicht prüfbar)"]:format(info.note), 0.85, 0.85, 0.85, true) end
    local where = ns.QuestStartText(e.qid)
    if where ~= "" then GameTooltip:AddLine(L["Start: %s"]:format(where), 0.85, 0.85, 0.85, true) end
    local c = ns.QuestChain(e.qid)
    if c then
        GameTooltip:AddLine(L["Reihe %s (Quest %d von %d)"]:format(Q.ChainText(c), c.pos, c.total), 0.89, 0.72, 0.34)
        for i, id in ipairs(c.ids) do
            if i > 12 then
                GameTooltip:AddLine(L["... und %d weitere"]:format(#c.ids - 12), 0.6, 0.6, 0.6)
                break
            end
            local s = ns.QuestState(id)
            GameTooltip:AddLine(("%d. %s%s"):format(i, s.title, s.status == "done" and L[" (erledigt)"] or ""), 0.6, 0.6, 0.6, true)
        end
    end
    for _, x in ipairs(ns.QuestRewards(e.qid).list) do
        GameTooltip:AddLine(L["Belohnung: %s"]:format(itemText(x.id) .. (x.mark and (" " .. markText(x)) or "")), 0.85, 0.85, 0.85, true)
    end
    if r.breadcrumb then GameTooltip:AddLine(L["Hinweis-Quest: führt zu einer anderen Quest."], 0.6, 0.6, 0.6, true) end
    if r.repeatable then GameTooltip:AddLine(L["Wiederholbar."], 0.6, 0.6, 0.6) end
    if r.classic then GameTooltip:AddLine(L["Aus den Classic-Daten, für Forever noch nicht bestätigt."], 0.6, 0.6, 0.6, true) end
    if e.kind == "quest" or e.kind == "near" then GameTooltip:AddLine(L["Klick: der Questweg mit allen Schritten."], 0.31, 0.82, 0.42) end
    GameTooltip:Show()
end

local function questTip(self)
    local e = self.item
    if e and e.qid then questTipAt(self, e.qid, e.kind) end
end

local function say(ok, why)
    if not ok and why then ns.msg(why) end
end

-- Opens the quest view of qid (item: the reward to mark); nil closes it.
local function openQuest(qid, item)
    local s = state()
    s.open, s.openItem, s.openPre = qid, item, nil
    if page and page.view and page.view.list then page.view.list.offset = 0 end
    ns.Refresh()
end

local function onRowClick(self, button)
    local e = self.item
    if not e then return end
    local s = state()
    if e.kind == "zone" then
        s.collapsed[e.zone] = not s.collapsed[e.zone] or nil
        ns.Refresh()
    elseif e.kind == "quest" then
        openQuest(e.qid)
    end
end

-- The point a quest starts at, the nearest (for the diamond); nil without one.
local function startPoint(qid)
    local r, points = Q.Start(qid)
    local Map = ns.Map
    if not (r and points and Map and Map.ParsePoints and ns.MapNearest) then return nil end
    return (ns.MapNearest(Map.ParsePoints(points)))
end

-- The arrow: the waypoint to the quest giver; the diamond: that and the world map there.
local function goQuest(qid, open)
    if not qid then return end
    local ok, why = ns.QuestWaypoint(qid)
    if ok and open and ns.MapShowOnWorldMap then
        local p = startPoint(qid)
        if p then ns.MapShowOnWorldMap(p) end
    end
    say(ok, why)
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local function zoneValues(counts, s)
    local here = Q.HereZone()
    local values = { { value = "all", text = L["Alle Zonen"] },
        { value = "here", text = L["Hier: %s"]:format(here and Q.ZoneName(here) or L["unbekannt"]) } }
    local found = false
    for _, z in ipairs(counts.zones or {}) do
        values[#values + 1] = { value = z.zone, text = ("%s (%d)"):format(z.name, z.n) }
        if z.zone == s.zone then found = true end
    end
    if type(s.zone) == "number" and not found then values[#values + 1] = { value = s.zone, text = Q.ZoneName(s.zone) .. " (0)" } end
    return values
end

-- The state "Filter zurücksetzen" leaves: every zone and status, no chain or upgrade filter, no
-- search. "Nur für mich" stays (it hides quests the character can never take).
local function isReset(s)
    return s.zone == "all" and s.search == "" and not s.chains and not s.upgrades
        and s.show.open and s.show.active and s.show.locked and s.show.done
end

local function resetFilters()
    local s = state()
    s.zone, s.search, s.chains, s.upgrades = "all", "", nil, nil
    s.show = { open = true, active = true, locked = true, done = true }
    if page and page.search then
        page.search:SetText("")
        page.search:ClearFocus()
    end
    ns.Refresh()
end

local function countsText(counts)
    return L["%d im Log · %d annehmbar · %d gesperrt · %d erledigt"]:format(counts.active, counts.open, counts.locked, counts.done)
end

---------------------------------------------------------------------------
-- The quest view (F-349): head, next step, the path's steps, rewards, needs
---------------------------------------------------------------------------

local VT = {
    back = L["< Alle Quests"], next = L["Nächster Schritt: %s"], go = L["Hinführen"],
    goTip = L["Setzt Amisias Pfeil und, wo es geht, den Wegpunkt des Spiels auf den nächsten Schritt."],
    allDone = L["Erledigt. Alle Schritte sind geschafft."], noStep = L["Kein offener Schritt."],
    questOf = L["Quest %d von %d: %s"], optHead = L["Optional: %s"], oneOf = L["eine von %d"], target = L["diese Quest"],
    folded = L["%d Vorquests erledigt"], foldedOne = L["1 Vorquest erledigt"], cut = L["... und %d frühere Quests"],
    rewards = L["BELOHNUNG"], needs = L["VORAUSSETZUNGEN"], planner = L["aus dem Planer"],
    level = L["ab Stufe %d"], allMet = L["Du erfüllst alles, um sie anzunehmen."],
    now = L["Jetzt"], chain = L["Reihe %d/%d"], zoneOnly = L["nur %s"],
    status = { done = L["Erledigt"], ready = L["Abgabebereit"], active = L["Im Log"], open = L["Annehmbar"],
        locked = L["Gesperrt: %s"] },
    way = L["Wegpunkt"], map = L["Weltkarte"], wayTip = L["Setzt Amisias Ziel und, wo es geht, den Wegpunkt des Spiels auf diesen Schritt."],
    mapTip = L["Setzt das Ziel und öffnet die Weltkarte dort (nicht in Instanzen und im Kampf)."],
    noPlace = L["Für diesen Schritt kennt Amisia keinen Ort."], places = L["Orte:"],
}
local BLUE = "|cff4fa8ff"

local function colored(c, text) return ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, text) end

-- A quest's state as a coloured word: "Erledigt", "Abgabebereit", "Im Log", "Annehmbar", "Gesperrt: <Grund>".
local function statusWord(q)
    if q.status == "done" then return colored(V.DONE, VT.status.done) end
    if q.ready then return colored(V.DONE, VT.status.ready) end
    if q.status == "active" then return BLUE .. VT.status.active .. "|r" end
    if q.status == "locked" then
        local why = q.info.reasons[1] and q.info.reasons[1].text or L["gesperrt"]
        return colored(V.LOCK, VT.status.locked:format(why))
    end
    return colored(V.NOW, VT.status.open)
end

-- The view's rows of a path: the done pre-quests folded (or each), the quests with their steps, the
-- rewards and what the quest needs (folded).
local function viewRows(path, s)
    local out = {}
    if path.doneBefore > 0 then
        out[#out + 1] = { kind = "fold", n = path.doneBefore, open = s.openPre and true or false }
        if s.openPre then
            for _, qid in ipairs(path.doneList) do out[#out + 1] = { kind = "doneq", qid = qid } end
        end
    end
    if path.cut > 0 then out[#out + 1] = { kind = "cut", n = path.cut } end
    for _, q in ipairs(path.quests) do
        out[#out + 1] = { kind = "qhead", q = q, total = path.total }
        for _, st in ipairs(q.steps) do out[#out + 1] = { kind = "step", st = st, q = q } end
    end
    local rw = ns.QuestRewards(path.target)
    if #rw.list > 0 then
        out[#out + 1] = { kind = "sect", key = "rewards" }
        for _, e in ipairs(rw.list) do out[#out + 1] = { kind = "reward", e = e, mine = s.openItem == e.id } end
    end
    out[#out + 1] = { kind = "sect", key = "needs", open = s.openNeeds and true or false }
    if s.openNeeds then
        local info = ns.QuestState(path.target)
        local r = info.rec
        if (r.min or 0) > 0 then
            out[#out + 1] = { kind = "need", ok = ns.QuestOpts().level >= r.min, text = VT.level:format(r.min) }
        end
        for _, reason in ipairs(info.reasons) do
            if reason.kind ~= "level" then out[#out + 1] = { kind = "need", ok = false, text = reason.text } end
        end
        if info.note then out[#out + 1] = { kind = "need", text = L["%s (nicht prüfbar)"]:format(info.note) } end
        if #info.reasons == 0 and info.status ~= "done" then out[#out + 1] = { kind = "need", ok = true, text = VT.allMet } end
    end
    return out
end

local function goStep(st, open)
    if not st then return end
    if open then say(QS.ShowOnMap(st)) else say(QS.Go(st)) end
end

local function buildViewRow(r)
    r.mark = r:CreateTexture(nil, "ARTWORK")
    r.mark:SetSize(V.MARK, V.MARK)
    r.mark:SetPoint("LEFT", V.MARK_X, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(V.ICON, V.ICON)
    r.icon:SetPoint("LEFT", V.MARK_X - 3, 0)
    r.l1 = W.Text(r, T.FONT.text)
    r.l2 = W.Text(r, T.FONT.hint)
    for _, fs in ipairs({ r.l1, r.l2 }) do
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        if fs.SetMaxLines then fs:SetMaxLines(1) end
    end
    r.right = W.Text(r, T.FONT.text, V.STATUS_W / 2 - 8)
    r.right:SetJustifyH("RIGHT")
    if r.right.SetWordWrap then r.right:SetWordWrap(false) end
    r.map = W.IconButton(r, V.BTN, { atlas = "QuestNormal", file = V.ART.explore }, function(self)
        local e = self:GetParent().item
        goStep(e and e.st, true)
    end, "?")
    r.map:SetPoint("RIGHT", -6, 0)
    r.way = W.IconButton(r, V.BTN, { file = "Interface\\Minimap\\MiniMap-QuestArrow" }, function(self)
        local e = self:GetParent().item
        goStep(e and e.st, false)
    end, "»")
    r.way:SetPoint("RIGHT", r.map, "LEFT", -V.BTN_GAP, 0)
    for _, b in ipairs({ r.way, r.map }) do
        b:SetScript("OnEnter", function(self)
            local e = self:GetParent().item
            local way = self == self:GetParent().way
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(way and VT.way or VT.map)
            GameTooltip:AddLine((e and e.st and e.st.point) and (way and VT.wayTip or VT.mapTip) or VT.noPlace, 0.85, 0.85, 0.85, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    r:SetScript("OnClick", function(self)
        local e = self.item
        if not e then return end
        local s = state()
        if e.kind == "fold" then
            s.openPre = not s.openPre or nil
            ns.Refresh()
        elseif e.kind == "sect" and e.key == "needs" then
            s.openNeeds = not s.openNeeds or nil
            ns.Refresh()
        elseif e.kind == "step" then
            if e.st.point then goStep(e.st, false) end
        elseif e.kind == "reward" and HandleModifiedItemClick and IsModifiedClick and IsModifiedClick() then
            local f = C_Item and C_Item.GetItemInfo
            local link = f and select(2, f(e.e.id))
            if link then HandleModifiedItemClick(link) end
        end
    end)
    r:SetScript("OnEnter", function(self)
        local e = self.item
        if not e then return end
        if e.kind == "reward" then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if GameTooltip.SetItemByID then GameTooltip:SetItemByID(e.e.id) else GameTooltip:SetHyperlink("item:" .. e.e.id) end
            GameTooltip:Show()
        elseif e.kind == "step" then
            local st = e.st
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(st.text or "?", V.NOW[1], V.NOW[2], V.NOW[3], true)
            if st.where and st.where ~= "" then GameTooltip:AddLine(st.where, 0.7, 0.7, 0.7, true) end
            if st.points and #st.points > 1 then
                GameTooltip:AddLine(VT.places, 0.85, 0.85, 0.85)
                for i, p in ipairs(st.points) do
                    if i > 8 then break end
                    GameTooltip:AddLine(("%s %s"):format(Q.ZoneName(p.map), ns.Map.Coords(p)), 0.6, 0.6, 0.6)
                end
            end
            GameTooltip:AddLine(st.point and L["Klick: Wegpunkt zu diesem Schritt."] or VT.noPlace, 0.31, 0.82, 0.42, true)
            GameTooltip:Show()
        elseif e.kind == "qhead" or e.kind == "doneq" then
            questTipAt(self, e.q and e.q.qid or e.qid, "view")
        end
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function setArt(t, file)
    t:SetTexture(file)
    t:SetTexCoord(0, 1, 0, 1)
    t:SetVertexColor(1, 1, 1)
end

-- the kinds of row with one line (in the row's middle) and those that start at the left edge
local ONE_LINE = { qhead = true, fold = true, doneq = true, cut = true, sect = true, reward = true, need = true }
local AT_EDGE = { qhead = true, sect = true, cut = true }

local function fillViewRow(r, e)
    local x = AT_EDGE[e.kind] and V.MARK_X or V.TEXT_X
    local room = (e.kind == "step") and (V.BTN * 2 + V.BTN_GAP + 12) or V.STATUS_W / 2
    for i, fs in ipairs({ r.l1, r.l2 }) do
        local y = ONE_LINE[e.kind] and V.ONE_Y or V.LINE_Y[i]
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", x, y)
        fs:SetPoint("TOPRIGHT", -room, y)
        fs:SetText("")
    end
    r.right:ClearAllPoints()
    r.right:SetPoint("RIGHT", -8, 0)
    r.right:SetText("")
    r.mark:Hide()
    r.icon:Hide()
    r.way:Hide()
    r.map:Hide()
    if e.kind == "qhead" then
        local q = e.q
        local head = q.no and VT.questOf:format(q.no, e.total, q.title) or VT.optHead:format(q.title)
        local tags = {}
        if q.target then tags[#tags + 1] = VT.target end
        if q.oneOf then tags[#tags + 1] = VT.oneOf:format(#q.oneOf.list) end
        r.l1:SetText(GOLD_TEXT .. head .. "|r" .. (#tags > 0 and (GREY .. "  (" .. table.concat(tags, ", ") .. ")|r") or ""))
        r.right:SetText(statusWord(q))
    elseif e.kind == "fold" then
        setArt(r.mark, V.ART.done)
        r.mark:Show()
        r.l1:SetText(GREY .. (e.open and "- " or "+ ") .. (e.n == 1 and VT.foldedOne or VT.folded:format(e.n)) .. "|r")
    elseif e.kind == "doneq" then
        setArt(r.mark, V.ART.done)
        r.mark:Show()
        r.l1:SetText(GREY .. Q.Title(e.qid) .. "|r")
    elseif e.kind == "cut" then
        r.l1:SetText(GREY .. VT.cut:format(e.n) .. "|r")
    elseif e.kind == "step" then
        local st = e.st
        setArt(r.mark, st.done and V.ART.done or V.ART[st.kind] or V.ART.goal)
        if not st.done and not st.now then r.mark:SetVertexColor(0.6, 0.6, 0.6) end
        r.mark:Show()
        local text = st.text or "?"
        if st.done then
            text = GREY .. text .. "|r"
        elseif st.now then
            text = colored(V.NOW, text) .. "  " .. colored(V.NOW, "« " .. VT.now)
        end
        r.l1:SetText(text)
        r.l2:SetText(GREY .. (st.where or "") .. "|r")
        r.way:Show()
        r.map:Show()
        local has = st.point ~= nil
        r.way:SetEnabled(has)
        r.map:SetEnabled(has)
        r.way:SetAlpha(has and 1 or 0.4)
        r.map:SetAlpha(has and 1 or 0.4)
    elseif e.kind == "sect" then
        local word = e.key == "rewards" and VT.rewards or VT.needs
        if e.key == "needs" then word = (e.open and "- " or "+ ") .. word end
        r.l1:SetText(GOLD_TEXT .. word .. "|r")
    elseif e.kind == "reward" then
        local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.e.id)
        r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.icon:Show()
        r.l1:SetText(itemText(e.e.id) .. (e.mine and ("  " .. GOLD_TEXT .. "« " .. VT.planner .. "|r") or ""))
        r.right:SetText(markText(e.e))
    elseif e.kind == "need" then
        if e.ok ~= nil then
            setArt(r.mark, e.ok and V.ART.done or V.ART.no)
            r.mark:Show()
        end
        r.l1:SetText(e.ok == false and colored(V.LOCK, e.text) or e.text)
    end
end

-- The facts line under the title: "Stufe 26 · Donnerfels · nur Horde · Reihe 2/3".
local function factsText(info, path)
    local r = info.rec
    local parts = {}
    if (r.min or 0) > 0 then parts[#parts + 1] = VT.level:format(r.min) end
    local dz = Q.DisplayZone(r.zone)
    if dz and dz > 0 then parts[#parts + 1] = Q.ZoneName(dz) end
    if r.fac == "A" then parts[#parts + 1] = VT.zoneOnly:format(L["Allianz"]) elseif r.fac == "H" then parts[#parts + 1] = VT.zoneOnly:format(L["Horde"]) end
    if path.total > 1 then parts[#parts + 1] = VT.chain:format(path.done, path.total) end
    return GREY .. table.concat(parts, " · ") .. "|r"
end

local function refreshView(f, qid)
    local D = f.view
    local s = state()
    local path = QS.Path(qid)
    if not path then return false end
    local info = ns.QuestState(qid)
    local target = path.quests[#path.quests]
    D.status:SetText(target and target.qid == qid and statusWord(target) or "")
    D.title:SetText(GOLD_TEXT .. info.title .. "|r  " .. factsText(info, path))
    local st = path.next
    if st then
        local where = (st.where and st.where ~= "") and (GREY .. " · " .. st.where .. "|r") or ""
        D.next:SetText(VT.next:format(colored(V.NOW, st.text or "?")) .. where)
        D.go:SetEnabled(st.point ~= nil)
    else
        D.next:SetText(info.status == "done" and colored(V.DONE, VT.allDone) or GREY .. VT.noStep .. "|r")
        D.go:SetEnabled(false)
    end
    D.path = path
    nameMissing = false
    D.list:SetItems(viewRows(path, s))
    return true
end

---------------------------------------------------------------------------
-- The box "Was jetzt?" (F-353) and the menu "Filter"
---------------------------------------------------------------------------

local NEAR_N = P.NEAR_COLS * P.NEAR_ROWS

-- Only the quests in the log: the statuses to "Im Log" alone.
local function showLog()
    local s = state()
    s.show = { open = false, active = true, locked = false, done = false }
    s.collapsed[Q.LOG_GROUP] = nil
    ns.Refresh()
end

local function refreshBox(f)
    local B = f.box
    local now = Q.WhatNow()
    local ready, log, near = now and now.ready or {}, now and now.log or {}, now and now.near or {}
    B.readyQid = ready[1]
    B.ready:SetText(L["Abgabebereit: %d"]:format(#ready))
    B.ready:SetEnabled(#ready > 0)
    B.log:SetText(L["Im Log: %d"]:format(#log))
    B.log:SetEnabled(#log > 0)
    if #near == 0 then
        B.nearHead:SetText(GREY .. L["Keine annehmbare Quest in deiner Nähe."] .. "|r")
    elseif now.lo == now.hi then
        B.nearHead:SetText(L["In deiner Nähe annehmbar: %d (Stufe %d)"]:format(#near, now.lo))
    else
        B.nearHead:SetText(L["In deiner Nähe annehmbar: %d (Stufe %d-%d)"]:format(#near, now.lo, now.hi))
    end
    for i, b in ipairs(B.near) do
        local e = near[i]
        b.qid = e and e.qid
        if e then
            local info = ns.QuestState(e.qid)
            b:SetText(("%s (%s)"):format(info and info.title or Q.Title(e.qid), L["St. %d"]:format(e.min)))
            b:Show()
        else
            b:Hide()
        end
    end
end

-- The box over the list: a client inset filling band 1 of the list's view; its rows P.LINE high from P.PAD.
local function createBox(f, LV)
    local B = W.Inset(LV)
    f.box = B
    B:SetPoint("TOPLEFT", LV.bands[1], "TOPLEFT", 0, 0)
    B:SetPoint("BOTTOMRIGHT", LV.bands[1], "BOTTOMRIGHT", 0, 0)
    local rows = {}
    for i = 1, 2 + P.NEAR_ROWS do
        local row = CreateFrame("Frame", nil, B)
        row:SetPoint("TOPLEFT", P.PAD, -P.PAD - (i - 1) * P.LINE)
        row:SetPoint("TOPRIGHT", -P.PAD, -P.PAD - (i - 1) * P.LINE)
        row:SetHeight(P.LINE)
        rows[i] = row
    end
    B.rows = rows
    B.title = W.Text(rows[1], T.FONT.text)
    B.title:SetText(GOLD_TEXT .. L["Was jetzt?"] .. "|r")
    B.title:SetWidth(math.ceil(B.title:GetStringWidth() or 0) + 2)
    B.ready = W.Link(rows[1], L["Abgabebereit: %d"]:format(0), function() if B.readyQid then openQuest(B.readyQid) end end)
    W.Tooltip(B.ready, L["Abgabebereit"], L["Quests in deinem Log, die fertig sind. Klick: die erste mit ihrem Weg zum Abgeben."])
    B.log = W.Link(rows[1], L["Im Log: %d"]:format(0), showLog)
    W.Tooltip(B.log, L["Im Log"], L["Klick: die Liste zeigt nur die Quests in deinem Questlog."])
    for _, b in ipairs({ B.ready, B.log }) do b:SetHeight(P.LINE) end
    W.Row(rows[1], { B.title, { B.ready, gap = 12 }, B.log }, T.TAB_GAP, 0, 0, { point = "LEFT" })
    B.nearHead = W.Text(rows[2], T.FONT.text)
    B.nearHead:SetPoint("LEFT", 0, 0)
    B.nearHead:SetPoint("RIGHT", 0, 0)
    B.near = {}
    for i = 1, NEAR_N do
        local c, rr = (i - 1) % P.NEAR_COLS, math.floor((i - 1) / P.NEAR_COLS)
        local b = W.Link(rows[3 + rr], "", function(self) if self.qid then openQuest(self.qid) end end)
        b:SetHeight(P.LINE)
        b.label:SetWidth(P.NEAR_W - 2 * T.TAB_PAD - 4)
        b.label:SetWordWrap(false)
        W.FitChip(b, nil, P.NEAR_W - 4)
        b:SetPoint("LEFT", rows[3 + rr], "LEFT", P.NEAR_X + c * P.NEAR_W, 0)
        b:SetScript("OnEnter", function(self) if self.qid then questTipAt(self, self.qid, "near") end end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        B.near[i] = b
    end
    return B
end

-- The menu "Filter": the statuses and the filters, checkable, then "Filter zurücksetzen".
local FILTERS = {
    { "open", L["Annehmbar"], L["Quests, die du jetzt annehmen kannst."], status = true },
    { "active", L["Im Log"], L["Quests in deinem Questlog."], status = true },
    { "locked", L["Gesperrt"], L["Quests, die dir noch fehlen: Vorquest, Level, Beruf. Der Grund steht in der Zeile."], status = true },
    { "done", L["Erledigt"], L["Abgegebene Quests."], status = true },
    { "chains", L["Reihen"], L["Nur Quests mit Vorquest oder Folgequest."] },
    { "upgrades", "Upgrades", L["Nur Quests, deren Belohnung ein Upgrade für dich ist."] },
    { "mine", L["Nur für mich"], L["Quests anderer Fraktionen, Völker und Klassen ausblenden."] },
}

local function filterEntries()
    local s = state()
    local out = {}
    for _, d in ipairs(FILTERS) do
        local key, isStatus = d[1], d.status
        local on = isStatus and s.show[key] or (not isStatus and s[key])
        out[#out + 1] = { (on and CHECK or "") .. d[2], function()
            local st = state()
            if isStatus then st.show[key] = not st.show[key] else st[key] = not st[key] end
            ns.Refresh()
        end, tipTitle = d[2], tip = d[3] }
    end
    out[#out + 1] = { L["Filter zurücksetzen"], function() resetFilters() end, tip = L["Zeigt alle Zonen und alle vier Status, schaltet Reihen und Upgrades aus und leert die Suche. \"Nur für mich\" bleibt."] }
    return out
end

local function filterMenu(self)
    W.Menu(self, filterEntries())
end

local function refreshList(f, s)
    local rows, counts, why = rowsOf(s)
    f.zone:SetValues(zoneValues(counts, s))
    f.zone:SetValue(s.zone)
    if not f.search:HasFocus() and f.search:GetText() ~= s.search then f.search:SetText(s.search) end
    -- the first open: one line of help instead of the counts (F-353), until the page was hidden once
    if not s.helpSeen then
        f.counts:SetText(HELP)
        f.helpShown = true
    else
        f.counts:SetText(countsText(counts))
    end
    refreshBox(f)
    local safe = ns.QuestItems and ns.QuestItems.SafeCount() or 0
    f.clean:SetText(safe > 0 and L["Aufräumen (%d)"]:format(safe) or L["Aufräumen"])
    -- every filter, the statuses too: a change starts the list at the top
    local key = table.concat({ tostring(s.zone), s.search, tostring(s.chains), tostring(s.upgrades), tostring(s.mine),
        tostring(s.show.open), tostring(s.show.active), tostring(s.show.locked), tostring(s.show.done) }, "|")
    if key ~= f.listKey then f.list.offset = 0 end
    f.listKey = key
    nameMissing = false
    f.list:SetItems(rows)
    local whyText = Q.WhyText(why)
    if #rows > 0 then
        f.empty:Hide()
    else
        f.empty:Set(L["Nichts gefunden"], whyText or L["Keine Quests für diese Auswahl. Unter \"Filter\" weitere Status einschalten, Filter ausschalten oder die Suche leeren."])
        f.empty:Show()
    end
    -- with data and an empty list: the filters back to everything (only when that changes something)
    f.reset:SetShown(#rows == 0 and not whyText and not isReset(s))
end

local function refresh(f)
    local s = state()
    local viewing = s.open ~= nil and refreshView(f, s.open)
    if s.open ~= nil and not viewing then s.open, s.openItem = nil, nil end
    f.view:SetShown(viewing)
    f.listView:SetShown(not viewing)
    for _, w in ipairs({ f.zone, f.search, f.filter, f.clean }) do w:SetShown(not viewing) end
    f.hint:SetText(viewing and VHINT or HINT)
    if not viewing then refreshList(f, s) end
    local d = ns.Data("QUEST_DATA")
    if type(d) == "table" then
        f.data:SetText(L["Questdaten vom %s · %d Quests · Namen englisch, bis der Client die Quest kennt."]:format(longDate(d.built), d.count or 0))
    else
        f.data:SetText("")
    end
end

-- The quest view: a page of its own over the whole page (its head row with "< Alle Quests"), the title
-- line, the next step with "Hinführen", the rows to the bottom.
local function createView(f)
    local D = W.Page(f, { view = true, head = true, top = 0 })
    f.view = D
    D:Bands({ "row", "line", "row" })
    D.back = W.Link(D, VT.back, function() openQuest(nil) end)
    D.status = W.Text(D, T.FONT.text, V.STATUS_W)
    D.status:SetJustifyH("RIGHT")
    if D.status.SetWordWrap then D.status:SetWordWrap(false) end
    D:Place(1, { D.back }, { D.status })
    D.title = D:Line(2)
    D.next = W.Text(D, T.FONT.text)
    if D.next.SetWordWrap then D.next:SetWordWrap(false) end
    D.go = W.Button(D, VT.go, V.NEXT_GO_W, function()
        local path = D.path
        if path and path.next then goStep(path.next, false) end
    end)
    W.Tooltip(D.go, VT.go, VT.goTip)
    D:Place(3, { { D.next, fill = true } }, { D.go })
    D.list = D:List(V.MIN_ROWS, V.ROW_H, buildViewRow, fillViewRow, { fill = true })
    D:Hide()
    return D
end

local function create(parent)
    local f = W.Page(parent)
    page = f
    -- the head row: zone and search, "Filter" and "Aufräumen"; the list's view under it: the box, the counts, the list
    f:Bands({ "row" })
    f.zone = W.Picker(f, 200, function(v)
        state().zone = (v == "all" or v == "here") and v or tonumber(v) or "all"
        ns.Refresh()
    end)
    f.search = W.SearchBox(f, 190, function(text)
        state().search = (text or ""):match("^%s*(.-)%s*$") or ""
        ns.Refresh()
    end, L["Quest, Questgeber, Zone"])
    -- F-173: the window "Questgegenstände aufräumen", with the count of the sure ones
    f.clean = W.Link(f, L["Aufräumen"], function()
        if ns.QuestItemsWindow then ns.QuestItemsWindow.Toggle() end
    end)
    W.Tooltip(f.clean, L["Questgegenstände aufräumen"], L["Welche Questgegenstände in deinen Taschen du nicht mehr brauchst. Die Zahl: so viele sind sicher überflüssig."])
    -- F-353: the statuses and filters behind "Filter" (the client's menu with check marks)
    f.filter = W.Link(f, L["Filter"], filterMenu)
    W.Tooltip(f.filter, L["Filter"], L["Welche Quests die Liste zeigt: Annehmbar, Im Log, Gesperrt, Erledigt, Reihen, Upgrades, Nur für mich."])
    f:Place(1, { f.zone, f.search }, { f.filter, f.clean })
    f:Footer({ { "hint", help = true }, { "data", help = true } })
    f.hint:SetText(HINT)
    -- the help line of the first open: seen once the page was hidden after it showed
    f:HookScript("OnHide", function()
        if f.helpShown and AmisiaDB and AmisiaDB.settings then
            state().helpSeen = true
            f.helpShown = nil
        end
    end)

    local LV = W.Page(f, { view = true })
    f.listView = LV
    -- the box "Was jetzt?", the counts (or the help), the columns, the list
    LV:Bands({ { "line", lines = P.BOX_LINES }, "line" })
    createBox(f, LV)
    f.counts = LV:Line(2)

    f.headFrame, f.head = LV:Columns(COLS)
    f.list = LV:List(ROWS, ROW_H, function(r)
        W.Cells(r, COLS)
        r.title:SetWordWrap(false)
        -- the rewards' icons in the column "Belohnung"; a plain click opens the quest as the row does
        r.rw = {}
        for i = 1, P.ICONS do
            local b = CreateFrame("Button", nil, r)
            b:SetSize(P.ICON, P.ICON)
            b:SetPoint("LEFT", COLS[5][2] + (i - 1) * (P.ICON + P.ICON_GAP), 0)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetAllPoints()
            b.edges = W.Border(b, 1, 1, 1, 1)
            b:SetScript("OnEnter", function(self)
                if not self.id then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.id) else GameTooltip:SetHyperlink("item:" .. self.id) end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b:SetScript("OnClick", function(self, button)
                if HandleModifiedItemClick and IsModifiedClick and IsModifiedClick() then
                    local f2 = C_Item and C_Item.GetItemInfo
                    local link = f2 and select(2, f2(self.id))
                    if link then HandleModifiedItemClick(link) end
                    return
                end
                onRowClick(self:GetParent(), button)
            end)
            b:Hide()
            r.rw[i] = b
        end
        -- the arrow (waypoint to the quest giver) and the diamond (world map there), as the steps of the view
        r.map = W.IconButton(r, P.BTN, { atlas = "QuestNormal", file = V.ART.explore }, function(self)
            local e = self:GetParent().item
            goQuest(e and e.qid, true)
        end, "?")
        r.map:SetPoint("RIGHT", -4, 0)
        r.way = W.IconButton(r, P.BTN, { file = "Interface\\Minimap\\MiniMap-QuestArrow" }, function(self)
            local e = self:GetParent().item
            goQuest(e and e.qid, false)
        end, "»")
        r.way:SetPoint("RIGHT", r.map, "LEFT", -P.BTN_GAP, 0)
        for _, b in ipairs({ r.way, r.map }) do
            b:SetScript("OnEnter", function(self)
                local way = self == self:GetParent().way
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(way and VT.way or VT.map)
                GameTooltip:AddLine(way and L["Setzt Amisias Ziel und, wo es geht, den Wegpunkt des Spiels auf den Questgeber."] or VT.mapTip, 0.85, 0.85, 0.85, true)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b:Hide()
        end
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnClick", onRowClick)
        r:SetScript("OnEnter", questTip)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end, fillRow, { fill = true })
    f.empty = LV:Empty()
    -- under the empty state's help; a child of the list it stands over (the list holds it)
    f.reset = W.Link(f.list, L["Filter zurücksetzen"], resetFilters)
    W.FitChip(f.reset)
    f.reset:SetPoint("TOP", f.empty.text, "BOTTOM", 0, -T.EMPTY.BUTTON_GAP)
    f.reset:Hide()
    W.Tooltip(f.reset, L["Filter zurücksetzen"], L["Zeigt alle Zonen und alle vier Status, schaltet Reihen und Upgrades aus und leert die Suche. \"Nur für mich\" bleibt."])
    createView(f)
    return f
end

-- Opens the page at the view of quest qid (F-348, F-349: a click on a quest source in the gear planner;
-- item: the reward the planner came from, marked). The list's filters stay as they are. false and why
-- when it cannot.
function ns.ShowQuest(qid, item)
    qid = tonumber(qid)
    if not (qid and AmisiaDB and AmisiaDB.settings) then return false end
    -- why not: the page off, the data after /reload or missing, a quest the data does not know
    local idx, why = ns.QuestIndex()
    if not idx then return false, Q.WhyText(why) end
    if not ns.QuestState(qid) then return false, L["Diese Quest kennt die Questliste von Amisia nicht."] end
    local s = state()
    s.open, s.openItem, s.openPre = qid, tonumber(item), nil
    if page and page.view and page.view.list then page.view.list.offset = 0 end
    if ns.ShowPage then ns.ShowPage("quests") end
    return true
end

ns.RegisterPanel{ key = "quests", label = "Quests", sub = L["Deine Quests mit dem nächsten Schritt und der Belohnung."], icon = ICON, order = 54, group = "dungeons",
    available = function() return ns.Get("quests.enabled") ~= false end,
    create = create, refresh = refresh,
    -- the parsed quests and the list, made in slices first (D-247)
    prepare = function() rowsOf(state()) end }

---------------------------------------------------------------------------
-- Changes: rebuilt while the page shows, at most once a second
---------------------------------------------------------------------------

local function shown()
    return page ~= nil and page:IsShown() and ns.CurrentPage and ns.CurrentPage() == "quests"
end

local schedule = W.RefreshWhileShown(shown, GAP)

ns.Listen("QUESTS_CHANGED", schedule)
ns.Listen("BIS_CHANGED", schedule)
ns.Listen("QUEST_ITEMS", schedule)
ns.Listen("COLLECT_CHANGED", function(kind) if kind == nil or kind == "q" then schedule() end end)
-- the quest view's counts and bags (F-349): the log's objectives and the items to carry; the list's quests
-- ready to hand in (the box and the rows, F-353): the log too
local function viewing()
    return AmisiaDB and AmisiaDB.settings and Q.PageState().open ~= nil
end
ns.OnEvent("QUEST_LOG_UPDATE", schedule)
ns.OnEvent("BAG_UPDATE_DELAYED", function() if viewing() then schedule() end end)
-- the player's zone: "Verfügbar in <Zone>" and the quests nearby (F-353)
ns.OnEvent("ZONE_CHANGED_NEW_AREA", schedule)

-- Item names the client did not have at the last fill: the rows again once the answers are in.
W.RefreshOnItemNames(function() return nameMissing end, shown)
end)
