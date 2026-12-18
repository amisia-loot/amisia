-- Amisia award dialog: one item, one raid, a winner from a list of names, the kind and a note.
-- Opened by Alt+Shift-click on an item link, by the awards page and by /amisia award without an
-- item. Nothing is ever awarded without it. With the item in the open loot window and master loot
-- possible, "Vergeben" hands it out through master loot and the confirmation writes the award;
-- otherwise "Eintragen" writes it directly as a manual award into the chosen raid.
--
-- On the Forever client names can be secret during a boss fight; every name goes through
-- ns.Plain and a secret one is left out of the list.
--
-- In a DKP or EPGP guild a row under the note takes the award's cost (DKP spent or GP charged),
-- filled with the bid or the cost of the item's points round, else the GP formula (PointsRounds.lua);
-- the rows below move down by PTS_DY. Rolling guilds see the dialog as before.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme

local KINDS = { "MS", "OS", "SR", "-" }
local PREFILL = 10 * 60      -- a finished round this recent fills the winner in
local WIDTH, HEIGHT = 392, 268   -- 356 between the margins (T.WINDOW_PAD)
local ASK_W = 60
local PTS_Y, PTS_DY = -120, 26          -- the cost row and how far it moves the rows under it

local GetItemInfo = C_Item.GetItemInfo
local GetItemInfoInstant = C_Item.GetItemInfoInstant
local GetItemIconByID = C_Item.GetItemIconByID

local D
local pointsOn             -- forward
local st = {}                -- s, item, link, winner, kind, note, pts, ptsTyped
local lootOpen = false

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function shortDate(iso)
    local y, m, d = tostring(iso or ""):match("^(%d+)%-(%d+)%-(%d+)$")
    if not d then return tostring(iso or "?") end
    return ns.FmtDay(time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }))
end

-- The loot slot of the item in the open loot window, when master loot has candidates for it. Only
-- for the running recording: the confirmed hand-out is written there, so for another raid (or with
-- the recording stopped) the dialog enters the award directly instead.
local function lootSlot(item)
    if not item or not st.s or st.s ~= ns.Active() or not lootOpen or type(GiveMasterLoot) ~= "function" or type(GetMasterLootCandidate) ~= "function" then return nil end
    for i = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        if ns.ItemID(ns.Plain(GetLootSlotLink(i))) == item then
            return ns.Plain(GetMasterLootCandidate(i, 1)) and i or nil
        end
    end
    return nil
end

-- The candidate index of a name for a loot slot: exactly one candidate fits, else nil (and true
-- when several fit). ns.LootCandidate, the rule the loot rules use too.
local function candidate(slot, name)
    if not slot then return nil end
    return ns.LootCandidate(slot, name)
end

-- The names to pick from: the raid's members, in the recording the group too, and the master
-- loot candidates of the slot; secret values skipped, spellings of one character merged. Who wished
-- for the item on the website's list comes first (GuildWishes.lua, wishes.award), then who
-- answered upgrade or wish to "Wer braucht das?" (Need.lua).
local function names(s, slot, item)
    local out = {}
    local function add(name) ns.AddName(out, name) end
    for name in pairs(s.members or {}) do add(name) end
    if s == ns.Active() then
        for i = 1, GetNumGroupMembers() or 0 do add((GetRaidRosterInfo(i))) end
    end
    if slot then
        for i = 1, 40 do
            -- the end of the list is the first nil; a secret name is skipped, the rest still come.
            -- The raw answer is never compared, not even with nil (it may be secret in a boss fight):
            -- ns.Plain and type() only
            local c = GetMasterLootCandidate(slot, i)
            local plain = ns.Plain(c)
            if plain ~= nil then
                add(plain)
            elseif type(c) == "nil" then
                break
            end
        end
    end
    table.sort(out)
    local values = ns.GuildWishAwardValues and ns.GuildWishAwardValues(item, out)
    if not values then
        values = {}
        for _, n in ipairs(out) do values[#values + 1] = { value = n, text = n } end
    end
    -- who answered "Wer braucht das?" with an upgrade or a wish comes right after the wishers
    if ns.NeedAwardValues then values = ns.NeedAwardValues(item, values) end
    -- the players of the officers' prio list (LootPrio.lua) before everyone, in their order
    if ns.LootPrioAwardValues then values = ns.LootPrioAwardValues(item, values) end
    return values
end

-- The source of an item in raid s: what the raid itself knows (ns.AwardBoss: the loot window it was seen in, the
-- boss that drops it, the last kill), in the running recording else the current target (as /amisia award does),
-- else unknown.
local function sourceOf(s, item)
    return ns.AwardBoss(s, { item = item, t = time() }) or (s == ns.Active() and ns.LootSourceName(0)) or "?"
end

-- The newest finished round for the item with a winner, no older than PREFILL (ns.RoundsOf: also
-- one that ended before rounds of other items).
local function roundFor(item)
    for _, r in ipairs(ns.RoundsOf and ns.RoundsOf(item) or {}) do
        if r.done and r.winner and (time() - (r.started or 0)) <= PREFILL then return r end
    end
    return nil
end

local function itemIcon(id)
    local icon = GetItemInfoInstant and select(5, GetItemInfoInstant(id))
    if not icon and GetItemIconByID then icon = GetItemIconByID(id) end
    return icon
end

local function itemLabel()
    if not st.item then return "" end
    return st.link or ("Item " .. tostring(st.item))
end

-- Whether the dialog's raid was recorded with DKP or EPGP (the cost row shows): a raid that rolled
-- takes no cost afterwards.
pointsOn = function()
    return ns.PointsSession ~= nil and ns.PointsSession(st.s) ~= nil
end

-- The default cost of the dialog's item for its winner and kind (nil: none known).
local function defaultCost()
    if not st.item or not ns.PointsDefaultCost then return nil end
    if st.kind == "-" then
        local r = ns.PointsRoundOf and ns.PointsRoundOf(st.item)
        if not (r and r.mode == "bid" and st.winner) then return 0 end
    end
    return ns.PointsDefaultCost(st.item, st.winner, st.kind ~= "-" and st.kind or "MS", st.s)
end

---------------------------------------------------------------------------
-- Writing
---------------------------------------------------------------------------
-- Hands the item to a name through master loot and gives the kind and the note to the waiting
-- hand-out; true when the hand-out is on its way.
local function giveML(slot, name, kind, note)
    local before = ns.PendingAward(slot)
    ns.AwardFromRoll(name, st.item, st.link)
    local p = ns.PendingAward(slot)
    if p and p ~= before and p.item == st.item and ns.SameName(p.name, name) then
        p.kind, p.note = kind, note
        if kind ~= "-" and pointsOn() then p.pts = st.pts end
        return true
    end
    return false
end

-- Whether raid s still exists: the recording or a saved raid (it may be deleted while the dialog is open).
local function alive(s)
    if not s then return false end
    if s == ns.Active() then return true end
    for _, x in ipairs(ns.Sessions()) do
        if x == s then return true end
    end
    return false
end

-- Writes the award directly into the chosen raid, as a manual entry.
local function direct(name, to, hint)
    if not alive(st.s) then
        ns.msg(L["Der Raid wurde inzwischen gelöscht."])
        return false
    end
    local a, why = ns.AddAwardTo(st.s, {
        name = name, item = st.item, kind = to == "player" and st.kind or "-", src = sourceOf(st.s, st.item),
        t = time(), to = to, note = st.note, manual = true,
    })
    if not a then
        if why then ns.msg(why) end
        return false
    end
    if to == "player" and st.pts ~= nil and pointsOn() and ns.AwardCostOrSay then ns.AwardCostOrSay(st.s, a.id, st.pts) end
    local item = itemLabel()
    if to == "player" then
        ns.msg(L["Vergabe gespeichert: %s an %s (%s), von Hand eingetragen.%s"]:format(item, name, a.kind, hint and (" " .. hint) or ""))
    else
        local where = (lootOpen and ns.InLootWindow(st.item)) and L["im Lootfenster"] or L["in den Taschen"]
        ns.msg(L["Vergabe gespeichert: %s %s. Das Item liegt noch %s.%s"]:format(item, to == "bank" and L["an die Bank"] or L["zum Entzaubern"],
            where, hint and (" " .. hint) or ""))
    end
    return true
end

-- The note and the cost as they stand in the boxes, also when typed without Enter.
local function takeNote()
    st.note = ns.CleanNote(D.note:GetText())
    if D.pts:IsShown() then
        local n = tonumber(D.pts:GetText())
        st.pts = n and n >= 0 and n == math.floor(n) and n or nil
    end
end

-- Several candidates fit the name: nothing is given and nothing is written (a direct entry here
-- and then a give through the client's master loot menu, whose hook records too, made two awards);
-- the dialog stays open, the master looter gives it through the client's menu, Amisia records that.
local function unclearName(name)
    ns.msg(L["%s ist unter den Kandidaten für %s nicht eindeutig. Gib es über das Plündermeister-Menü des Spiels, Amisia zeichnet die Vergabe dann auf."]:format(name, itemLabel()))
end

local function give()
    if not st.item then return end
    takeNote()
    if not ns.FullName(st.winner) then
        ns.msg(L["Zuerst einen Gewinner wählen."])
        return
    end
    local slot = lootSlot(st.item)
    local done
    if slot then
        local idx, unclear = candidate(slot, st.winner)
        if idx then
            done = giveML(slot, st.winner, st.kind, st.note)
        elseif unclear then
            unclearName(st.winner)
        else
            done = direct(st.winner, "player",
                L["%s ist kein Kandidat für dieses Item (zu weit weg?), das Item liegt noch im Lootfenster."]:format(st.winner))
        end
    else
        done = direct(st.winner, "player")
    end
    if done then D:Hide() end
end

-- Bank or disenchant: master loot to the configured character when it is a candidate, else a
-- direct entry with the receiver "-". true when the award is written or on its way.
local function special(to)
    local who = ns.Get(to == "bank" and "awards.bankName" or "awards.deName")
    local slot = lootSlot(st.item)
    local done
    local idx, unclear
    if slot and type(who) == "string" and who ~= "" then idx, unclear = candidate(slot, who) end
    if idx then
        done = giveML(slot, who, "-", st.note)
    elseif unclear then
        unclearName(who)
    else
        local hint
        if slot and type(who) == "string" and who ~= "" then hint = L["%s ist kein Kandidat für dieses Item."]:format(who) end
        done = direct("-", to, hint)
    end
    return done
end

local function giveTo(to)
    if not st.item then return end
    takeNote()
    if special(to) then D:Hide() end
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local refresh

local function setItem(x)
    local id = ns.ItemID(x) or tonumber(x)
    if not id then return false end
    local link = (type(x) == "string" and x:find("|H", 1, true)) and x or nil
    if not link and GetItemInfo then
        local _, l = GetItemInfo(id)
        link = l
    end
    st.item, st.link = id, link
    st.ptsTyped = nil
    -- the round's winner and his kind, when a finished round for this item is recent
    local r = roundFor(id)
    if r then
        -- F-274: a round with copies offers the first winner who has no copy yet
        st.winner = (ns.RollNextWinner and ns.RollNextWinner(r)) or r.winner
        st.kind = ns.RollKind(id, st.winner)
        if st.kind == "-" then st.kind = "MS" end
    end
    return true
end

local PAD = T.WINDOW_PAD
local function build()
    -- a dialog in the client's frame without a portrait, the title in its bar; everything below
    -- starts at y -32, under the bar
    D = W.Window("AmisiaAwardDialog", WIDTH, HEIGHT, { title = L["Vergabe"], strata = "FULLSCREEN_DIALOG" })
    D:SetPoint("CENTER", 0, 120)
    D:SetScript("OnHide", function() st = {} end)

    D.icon = D:CreateTexture(nil, "ARTWORK")
    D.icon:SetSize(22, 22)
    D.icon:SetPoint("TOPLEFT", PAD, -32)
    D.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    D.itemText = W.Text(D, T.FONT.body, 180)
    D.itemText:SetPoint("LEFT", D.icon, "RIGHT", 6, 0)
    -- without an item: a box for a link (shift-click in the chat) or an item id
    D.itemEdit = W.LineEdit(D, 180, function(text)
        if setItem((text or ""):match("^%s*(.-)%s*$")) then
            refresh()
        elseif (text or "") ~= "" then
            ns.msg(L["Kein Item: Link per Shift-Klick einfügen oder Item-ID eingeben."])
        end
    end)
    D.itemEdit:SetPoint("LEFT", D.icon, "RIGHT", 6, 0)
    D.raidText = W.Text(D, T.FONT.text, 140)
    D.raidText:SetPoint("TOPRIGHT", -PAD, -36)
    D.raidText:SetJustifyH("RIGHT")

    local lab = W.Text(D, T.FONT.text, 56)
    lab:SetPoint("TOPLEFT", PAD, -66)
    lab:SetText(L["Gewinner"])
    D.winner = W.Picker(D, 136, function(v)
        -- a typed name is cleaned like an edit on the page does it
        st.winner = ns.FullName(v)
        refresh()
    end)
    D.winner:SetPoint("LEFT", lab, "RIGHT", 4, 0)
    local artLab = W.Text(D, T.FONT.text, 24)
    artLab:SetPoint("LEFT", D.winner, "RIGHT", 8, 0)
    artLab:SetText(L["Art"])
    D.kinds = {}
    local prev = artLab
    for _, k in ipairs(KINDS) do
        local chip = W.Tab(D, k, function()
            st.kind = k
            refresh()
        end)
        W.FitChip(chip, 28)
        chip:SetPoint("LEFT", prev, "RIGHT", prev == artLab and 2 or T.TAB_GAP, 0)
        D.kinds[k] = chip
        prev = chip
    end

    local noteLab = W.Text(D, T.FONT.text, 56)
    noteLab:SetPoint("TOPLEFT", PAD, -92)
    noteLab:SetText(L["Notiz"])
    D.note = W.LineEdit(D, 296, function(text)
        st.note = ns.CleanNote(text)
        refresh()
    end)
    D.note:SetPoint("LEFT", noteLab, "RIGHT", 4, 0)

    -- DKP or EPGP: the cost of the award
    D.ptsLabel = W.Text(D, T.FONT.text, 56)
    D.ptsLabel:SetPoint("TOPLEFT", PAD, PTS_Y - 4)
    D.pts = W.LineEdit(D, 80, function(text)
        local n = tonumber(text)
        st.pts = n and n >= 0 and n == math.floor(n) and n or nil
        st.ptsTyped = true
        refresh()
    end)
    D.pts:SetPoint("LEFT", D.ptsLabel, "RIGHT", 4, 0)
    D.pts:SetNumeric(true)
    D.pts:SetMaxLetters(6)
    D.ptsHint = W.Text(D, T.FONT.hint, 208)
    D.ptsHint:SetPoint("LEFT", D.pts, "RIGHT", 8, 0)

    D.roll = W.Text(D, T.FONT.text, 356)
    D.roll:SetPoint("TOPLEFT", PAD, -120)
    -- the officers' prio and note (LootPrio.lua), cut to the width
    D.prio = W.Text(D, T.FONT.text, 356)
    D.prio:SetPoint("TOPLEFT", PAD, -140)
    -- "Upgrade für:" from the raiders' answers (Need.lua), cut to the width, every answer as tooltip
    D.need = W.Text(D, T.FONT.text, 356)
    D.need:SetPoint("TOPLEFT", PAD, -160)
    D.needHit = CreateFrame("Frame", nil, D)
    D.needHit:SetSize(356, 16)
    D.needHit:SetPoint("TOPLEFT", PAD, -159)
    D.needHit:EnableMouse(true)
    D.needHit:SetScript("OnEnter", function(self)
        local lines = st.item and ns.NeedLines and ns.NeedLines(st.item)
        if not lines then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["Upgrade für"], 1, 0.82, 0)
        for _, l in ipairs(lines) do GameTooltip:AddLine(l, 0.85, 0.85, 0.85, true) end
        GameTooltip:Show()
    end)
    D.needHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    D.ask = W.Link(D, L["Fragen"], function()
        if not st.item or not ns.NeedAsk then return end
        local qid, why = ns.NeedAsk({ st.item })
        if not qid and why then ns.msg(why) end
        refresh()
    end)
    D.ask:SetPoint("TOPRIGHT", -PAD, -156)
    D.hint = W.Text(D, T.FONT.hint, 356, true)
    D.hint:SetPoint("TOPLEFT", PAD, -180)
    D.hint:SetHeight(40)
    D.hint:SetJustifyV("TOP")

    -- 90 + 60 + 90 + 86 and the gaps fit the 356 px between the margins
    D.give = W.Button(D, L["Vergeben"], 90, give)
    D.give:SetPoint("BOTTOMLEFT", PAD, 12)
    D.bank = W.Link(D, "Bank", function() giveTo("bank") end)
    D.bank:SetPoint("LEFT", D.give, "RIGHT", T.TAB_GAP, 0)
    D.de = W.Link(D, L["Entzaubern"], function() giveTo("de") end)
    D.de:SetPoint("LEFT", D.bank, "RIGHT", T.TAB_GAP, 0)
    D.cancel = W.Link(D, L["Abbrechen"], function() D:Hide() end)
    D.cancel:SetPoint("BOTTOMRIGHT", -PAD, 12)
end

-- Moves the rows under the note down by dy (the cost row) and the window with them.
local function place(dy)
    if D.dy == dy then return end
    D.dy = dy
    D:SetHeight(HEIGHT + dy)
    local function at(f, point, x, y)
        f:ClearAllPoints()
        f:SetPoint(point, x, y - dy)
    end
    at(D.roll, "TOPLEFT", PAD, -120)
    at(D.prio, "TOPLEFT", PAD, -140)
    at(D.need, "TOPLEFT", PAD, -160)
    at(D.needHit, "TOPLEFT", PAD, -159)
    at(D.ask, "TOPRIGHT", -PAD, -156)
    at(D.hint, "TOPLEFT", PAD, -180)
end

-- The cost row: shown for DKP and EPGP, filled with the default until an officer types a number.
local function showPoints()
    local on = pointsOn()
    place(on and PTS_DY or 0)
    D.ptsLabel:SetShown(on)
    D.pts:SetShown(on)
    D.ptsHint:SetShown(on)
    if not on then return end
    local sys = ns.PointsSession(st.s).sys
    D.ptsLabel:SetText(sys == "epgp" and "GP" or "DKP")
    if not st.ptsTyped then st.pts = defaultCost() end
    if not D.pts:HasFocus() then D.pts:SetText(st.pts and tostring(st.pts) or "") end
    local e = st.winner and ns.PointsOf(st.winner, { sys = sys })
    if not e then
        D.ptsHint:SetText("")
    elseif sys == "epgp" then
        D.ptsHint:SetText(L["EP %d · GP %d · PR %s"]:format(e.a, e.b, ns.PointsPRText(e.pr)))
    else
        D.ptsHint:SetText(L["Stand: %d DKP"]:format(e.a))
    end
end

refresh = function()
    if not D or not D:IsShown() then return end
    local s = st.s
    showPoints()
    local slot = lootSlot(st.item)
    if st.item then
        D.itemEdit:Hide()
        D.itemText:Show()
        D.itemText:SetText(itemLabel())
        D.icon:SetTexture(itemIcon(st.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
    else
        D.itemText:Hide()
        D.itemEdit:Show()
        if not D.itemEdit:HasFocus() then D.itemEdit:SetText("") end
        D.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    end
    D.raidText:SetText(("Raid: %s, %s"):format(s.zone or "?", shortDate(s.date)))
    D.winner:SetValues(names(s, slot, st.item), L["Anderer Name"])
    D.winner:SetValue(st.winner)
    for _, k in ipairs(KINDS) do D.kinds[k]:SetOn(st.kind == k) end
    if not D.note:HasFocus() then D.note:SetText(st.note or "") end
    -- the round's result
    local r = st.item and roundFor(st.item)
    if r and r.mode and ns.PointsResultText then
        local e = r.rolls[r.winner]
        D.roll:SetText(e and L["Runde: %s (%s)"]:format(r.winner, ns.PointsResultText(r, e)) or "")
    elseif r then
        local e = r.rolls[r.winner]
        local list = ns.RollRanking(r)
        D.roll:SetText(("Roll: %s %d (%s) · +1: %d"):format(r.winner, e and e.value or 0, (list[1] and list[1].rank) or "?", ns.PlusCount(r.winner)))
    else
        D.roll:SetText(st.item and L["Kein Roll-Ergebnis für dieses Item."] or "")
    end
    D.prio:SetText(st.item and ns.LootPrioLine and ns.LootPrioLine(st.item) or "")
    -- who needs it: the answers, else "Fragen" while nothing was asked
    local needText = st.item and ns.NeedText and ns.NeedText(st.item)
    -- the button only where asking works (loot lead, own raid, officer rank, messages on)
    local canAsk = st.item ~= nil and ns.NeedCanAsk ~= nil and needText == nil and ns.NeedCanAsk() and true or false
    if needText then
        D.need:SetText(L["Upgrade für: %s"]:format(needText))
    else
        D.need:SetText(canAsk and L["Upgrade für: noch nicht gefragt"] or "")
    end
    D.need:SetWidth(canAsk and (356 - ASK_W - 6) or 356)
    D.needHit:SetWidth(canAsk and (356 - ASK_W - 6) or 356)
    if canAsk then D.ask:Show() else D.ask:Hide() end
    -- the way the hand-out goes
    if not st.item then
        D.hint:SetText(L["Item-Link per Shift-Klick einfügen oder Item-ID eingeben."])
    elseif slot then
        D.hint:SetText(L["Das Item liegt im Lootfenster: Vergeben geht über Master Loot, die Vergabe wird nach der Übergabe gespeichert."])
    else
        D.hint:SetText(L["Kein Lootfenster mit Master Loot: die Vergabe wird in den Raid eingetragen, die Übergabe machst du selbst."])
    end
    D.give:SetText(slot and L["Vergeben"] or L["Eintragen"])
    D.give:SetEnabled(st.item ~= nil and ns.FullName(st.winner) ~= nil)
    D.bank:SetEnabled(st.item ~= nil)
    D.de:SetEnabled(st.item ~= nil)
end

-- Opens the dialog for an item link or id (nil: the item is entered in the dialog) in raid s
-- (nil: the running recording, else the newest raid). winner: the name chosen already.
function ns.ShowAwardDialog(item, s, winner)
    s = s or ns.NewestRaid()
    if not s then
        ns.msg(L["Noch kein Raid aufgezeichnet: Vergaben brauchen einen Raid."])
        return nil
    end
    if not D then build() end
    if D:IsShown() then D:Hide() end
    st = { s = s, kind = "-" }
    if item ~= nil then setItem(item) end
    if winner then
        st.winner = winner
        st.kind = st.item and ns.RollKind(st.item, winner) or "-"
        if st.kind == "-" then st.kind = "MS" end
    end
    D:Show()
    refresh()
    return D
end

StaticPopupDialogs["AMISIA_DISENCHANT"] = {
    text = L["%s an %s zum Entzaubern geben?"],
    button1 = L["Entzaubern"],
    button2 = L["Abbrechen"],
    OnAccept = function(_, data)
        if not data then return end
        if data.s ~= ns.Active() then
            ns.msg(L["Keine laufende Aufnahme: zum Entzaubern geben geht nur im Raid."])
            return
        end
        -- the dialog's own way without its window
        if D and D:IsShown() then D:Hide() end
        st = { s = data.s }
        setItem(data.link)
        st.kind, st.winner = "-", nil
        local ok, err = pcall(special, "de")
        st = {}
        if not ok then ns.ReportError(err) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Asks, then gives an item of the loot window or the bags to the disenchanter of the settings (F-299),
-- as "Entzaubern" in the dialog does.
function ns.DisenchantItem(link)
    if not ns.ItemID(link) then return end
    local s = ns.Active()
    if not s then
        ns.msg(L["Keine laufende Aufnahme: zum Entzaubern geben geht nur im Raid."])
        return
    end
    local who = ns.FullName(ns.Get("awards.deName"))
    if not who then
        ns.msg(L["Kein Entzauberer eingetragen: Einstellungen, Vergaben, \"Entzauberer\"."])
        return
    end
    W.LiftDialog(StaticPopup_Show("AMISIA_DISENCHANT", link, who, { link = link, s = s }))
end

ns.OnEvent("LOOT_OPENED", function()
    lootOpen = true
    refresh()
end)
ns.OnEvent("LOOT_CLOSED", function()
    lootOpen = false
    refresh()
end)
-- answers to "Wer braucht das?" arrive
ns.Listen("NEED", function() if refresh then refresh() end end)
ns.Listen("LOOT_PRIO", function() if refresh then refresh() end end)

-- A link shift-clicked into the chat lands in the item box of an open dialog without an item. The
-- client calls ChatFrameUtil.InsertLink. ChatEdit_InsertLink is its deprecated alias, defined only
-- with the client's deprecation fallbacks switched on and bound to the unhooked function, so it
-- gets a hook of its own for callers that still use it.
local function onInsertLink(link)
    if D and D:IsShown() and not st.item and ns.ItemID(link) and setItem(link) then refresh() end
end
if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
    hooksecurefunc(ChatFrameUtil, "InsertLink", ns.Perf.Wrap("Hook InsertLink AwardDialog", onInsertLink))
end
if type(ChatEdit_InsertLink) == "function" then
    hooksecurefunc("ChatEdit_InsertLink", ns.Perf.Wrap("Hook ChatEdit_InsertLink AwardDialog", onInsertLink))
end

-- Alt+Shift-click on an item link opens the dialog, in the officer view and with awards.modClick.
if type(HandleModifiedItemClick) == "function" then
    hooksecurefunc("HandleModifiedItemClick", ns.Perf.Wrap("Hook HandleModifiedItemClick AwardDialog", function(link)
        if not (IsAltKeyDown() and IsShiftKeyDown()) then return end
        if not ns.Get("awards.modClick") or not ns.IsOfficerView() then return end
        link = ns.Plain(link)
        if ns.ItemID(link) then ns.ShowAwardDialog(link) end
    end))
end
end)
