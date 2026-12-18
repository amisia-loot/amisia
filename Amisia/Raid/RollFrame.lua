-- Amisia roll window: the running round with its rolls in winning order, a hand-out button per
-- row, stop, tie-break and close. Alt-click on an item in the loot window starts a round.
-- A hand-out is only offered once the round is over, and always asks first: while rolls come in
-- the rows re-sort, so a click could land on the row that just moved up.
-- Below the list a row enters rolls by hand (the roll chat is secret in a boss fight on Forever);
-- a finished round changed that way is announced with "Ergebnis ansagen". While the loot window has
-- something to announce, "Erneut ansagen" beside it says it again (LootAnnounce.lua, as /amisia ansage).
-- Under the item a line names everyone the item is an upgrade or a wish for (the answers to "Wer
-- braucht das?", asked by the window itself when a round starts, the guild wishes and the own
-- comparison, ns.UpgradeOf), and each row shows its roller's part of it. For green and blue items
-- bound on pickup a hint says the appearance is already granted (rolls.lookHint): a hint, no rule.
-- Above them the officers' loot prio of the item (LootPrio.lua: "Prio: 1. Anna (Tank), 2. Krieger
-- Furor" and the note, everything in its tooltip), "P1", "P2" in the rows of the listed rollers
-- (gold by name, grey by class) and, for officers, a "Prio" button that edits it.
-- In a DKP or EPGP guild the rows are bids (with the bidder's standing) or need/greed sorted by PR
-- (EP/GP beside it); the entry row then takes a bid, or need (MS) and greed (OS) without a number.
-- A row's tooltip names what its roller already got (AwardHistory.lua), for officers.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme

local ROWS = 12
local ROW_H = 18
local WIDTH = 452
local PAD = T.WINDOW_PAD
local ROW_W = WIDTH - 2 * PAD
local PRIO_Y = -48                               -- the officers' prio under the item
local UP_Y = -62                                 -- the upgrade line under it
local LOOK_Y = -76                               -- the appearance hint under that, two lines
local LIST_TOP = 106
local ENTRY_Y = -(LIST_TOP + ROWS * ROW_H + 4)   -- the entry row under the list
local HINT_Y = ENTRY_Y - 24                      -- the hint under it, two lines
local HEIGHT = -HINT_Y + 26 + 10 + 22 + 8        -- hint, gap, buttons, margin
local GREY = "|cff8f86a3"
local UP_GREEN, UP_ORANGE, UP_BLUE = "|cff4fe673", "|cffff9933", "|cff66b3ff"
local PRIO_GOLD = "|cffffb347"
local LINE_NAMES = 6
local QUALITY_GREEN, QUALITY_BLUE, BIND_PICKUP = 2, 3, 1
local LOOK_TEXT = L["Aussehen: bekommen laut Blizzard alle Berechtigten schon beim Plündern. Nicht nur fürs Aussehen würfeln."]

local F, header, timer, stopBtn, againBtn, hint
local fitTimer   -- the top right text, sized to its room (below)
local rows = {}
local pendRows = {}   -- F-310: the rows of "Noch zu verrollen"
local listMode = false  -- the list shown over a finished round (the link "Noch zu verrollen")
local PEND_KEEP = 3   -- the list is read again after this (the bags' trade lines cost a tooltip each)
local pendCache, pendAt
local lootOpen = false
local entryKind = "MS"

local text = W.Text

local function classColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    return c and c.colorStr or "ffffffff"
end

-- Whether an item currently lies in the open loot window.
function ns.InLootWindow(id)
    for i = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        if ns.ItemID(ns.Plain(GetLootSlotLink(i))) == id then return true end
    end
    return false
end

-- F-273, F-274: the open loot window. With id: how many of its slots hold that item (the copies of a
-- round, 0 while it is shut). Without: how many items at or above the loot threshold still lie there
-- (money and currency not counted), nil while it is shut.
function ns.LootWindowCount(id)
    local slots = GetNumLootItems and tonumber(GetNumLootItems()) or 0
    if slots == 0 and not lootOpen then return id and 0 or nil end
    local threshold = 0
    if not id and type(_G.GetLootThreshold) == "function" then
        local ok, v = pcall(_G.GetLootThreshold)
        v = ok and ns.Plain(v) or nil
        if type(v) == "number" then threshold = v end
    end
    local n = 0
    for i = 1, slots do
        local link = ns.Plain(GetLootSlotLink(i))
        local iid = type(link) == "string" and ns.ItemID(link)
        if iid and id then
            if iid == id then n = n + 1 end
        elseif iid then
            local q = GetLootSlotInfo and ns.Plain((select(5, GetLootSlotInfo(i))))
            if type(q) ~= "number" then q = ns.LinkQuality(link) end
            if (tonumber(q) or 0) >= threshold then n = n + 1 end
        end
    end
    return n
end

-- Hands an item (by default the current round's) to a name through master loot, when the loot
-- window still holds it.
function ns.AwardFromRoll(name, item, link)
    local r = ns.CurrentRoll() or ns.LastRoll()
    item = item or (r and r.item)
    link = link or (r and r.item == item and r.link) or nil
    if not item or not name then return end
    if not lootOpen or type(GiveMasterLoot) ~= "function" or not GetMasterLootCandidate then
        ns.msg(L["Lootfenster öffnen und Master Loot nutzen, oder /amisia award %s %s"]:format(name, link or tostring(item)))
        return
    end
    local slot
    for i = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        if ns.ItemID(ns.Plain(GetLootSlotLink(i))) == item then slot = i break end
    end
    if not slot then
        ns.msg(L["Das Item liegt nicht mehr im Lootfenster."])
        return
    end
    -- exactly one candidate must fit (ns.LootCandidate): a first name two raiders share gives nothing
    local idx, unclear = ns.LootCandidate(slot, name)
    if idx then
        GiveMasterLoot(slot, idx)
        return
    end
    if unclear then
        ns.msg(L["%s ist unter den Kandidaten für %s nicht eindeutig. Das Item bleibt liegen."]:format(name, link or ("Item " .. item)))
        return
    end
    ns.msg(L["%s ist kein Kandidat für dieses Item (zu weit weg?)."]:format(name))
end

-- The row button: asks before handing out. The item travels with the question, so a round started
-- while the question is open cannot swap the item.
local function confirmGive(name)
    local r = ns.CurrentRoll() or ns.LastRoll()
    if not r or not name then return end
    if not r.done then
        ns.msg(L["Erst vergeben, wenn die Runde beendet ist (Stopp oder Zeit abgelaufen)."])
        return
    end
    -- F-299: a round from the bags ends in the award dialog: it writes the award, the trade helper does the rest
    if not r.practice and ns.Active() and ns.BagHolds and not ns.InLootWindow(r.item) and ns.BagHolds(r.item) then
        ns.ShowAwardDialog(r.link or r.item, ns.Active(), name)
        return
    end
    -- F-273: the question warns when the winner said at the start that the bags are full
    local full = ns.RollBagsFull and ns.RollBagsFull(r, name)
    -- F-279: a practice round asks the same and hands out nothing
    local which = r.practice and (full and "AMISIA_GIVE_PRACTICE_FULL" or "AMISIA_GIVE_PRACTICE")
        or (full and "AMISIA_GIVE_FULL" or "AMISIA_GIVE")
    -- the question above the roll frame (its layer is higher than the dialogs')
    W.LiftDialog(StaticPopup_Show(which, r.link or r.name, name, { name = name, item = r.item, link = r.link }))
end

local function practiceGiven(_, data)
    if not data then return end
    ns.msg(L["Probe: %s wäre an %s gegangen. Nichts vergeben, nichts eingetragen."]:format(data.link or ("Item " .. tostring(data.item)), data.name))
end

StaticPopupDialogs["AMISIA_GIVE_PRACTICE"] = {
    text = L["[Probe] %s an %s vergeben?"],
    button1 = L["Vergeben"],
    button2 = L["Abbrechen"],
    OnAccept = practiceGiven,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["AMISIA_GIVE_PRACTICE_FULL"] = {
    text = L["[Probe] %s an %s vergeben? Volle Taschen bei Rundenbeginn."],
    button1 = L["Vergeben"],
    button2 = L["Abbrechen"],
    OnAccept = practiceGiven,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["AMISIA_GIVE"] = {
    text = L["%s an %s vergeben?"],
    button1 = L["Vergeben"],
    button2 = L["Abbrechen"],
    OnAccept = function(_, data)
        if data then ns.AwardFromRoll(data.name, data.item, data.link) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

StaticPopupDialogs["AMISIA_GIVE_FULL"] = {
    text = L["%s an %s vergeben? Volle Taschen bei Rundenbeginn."],
    button1 = L["Vergeben"],
    button2 = L["Abbrechen"],
    OnAccept = StaticPopupDialogs["AMISIA_GIVE"].OnAccept,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- The names to pick from: the group and the running recording, plain, sorted; for a practice round
-- (F-279) its practice raiders and the player.
local function entryNames(r)
    local set, out = {}, {}
    if r and r.practice then
        for _, n in ipairs(r.roster or {}) do out[#out + 1] = { value = n, text = n } end
        table.sort(out, function(a, b) return a.text < b.text end)
        return out
    end
    for _, n in ipairs(ns.GroupRoster()) do set[n] = true end
    local s = ns.Active and ns.Active()
    for n in pairs(s and s.members or {}) do
        n = ns.FullName(ns.Plain(n))
        if n then set[n] = true end
    end
    for n in pairs(set) do out[#out + 1] = { value = n, text = n } end
    table.sort(out, function(a, b) return a.text < b.text end)
    return out
end

-- The hint line: a reason from the last entry (red), the lockdown, else the alt-click hint; in front
-- of it, while the raiders' roll windows have the round, who passed and who has not answered
-- ("passt: 3 · ohne Antwort: 5", RollWindow.lua).
local function showHint(r)
    if F.reason and F.reasonRound ~= r then F.reason = nil end
    local tally = r and ns.RollWindowTally and ns.RollWindowTally(r)
    local line
    if F.reason then
        line = "|cffe05050" .. F.reason .. "|r"
    elseif r and r.practice then
        line = "|cffe0a344" .. L["Probe: nur bei dir, nichts geht in den Chat, nichts wird vergeben."] .. "|r"
    elseif r and r.foreign then
        -- a round the lead started with Gargul: watched, Gargul decides (RollWatch.lua)
        line = "|cffe0a344" .. L["Gargul-Runde: Gargul sagt den Gewinner an."] .. "|r"
    elseif r and r.lockdown then
        line = "|cffe0a344" .. L["Bosskampf: Würfe im Chat nicht lesbar (%d Zeilen). Würfe von Hand eintragen."]:format(r.hidden or 0) .. "|r"
    elseif r and r.mode and ns.PointsRoundHint then
        line = GREY .. ns.PointsRoundHint(r) .. "|r"
    else
        line = GREY .. L["Alt-Klick im Lootfenster startet eine Runde."] .. "|r"
    end
    -- F-273: what still lies in the open loot window
    local left = ns.LootWindowCount()
    if left and left > 0 then
        local word = left == 1 and L["Im Lootfenster: noch 1 Item"] or L["Im Lootfenster: noch %d Items"]:format(left)
        tally = tally and (word .. " · " .. tally) or word
    end
    hint:SetText(tally and (GREY .. tally .. " · |r" .. line) or line)
    hint:Show()
end

local function setKind(kind)
    entryKind = kind
    F.msChip:SetOn(kind == "MS")
    F.osChip:SetOn(kind == "OS")
end

local refresh

---------------------------------------------------------------------------
-- F-310: what can still be rolled for, and items dropped on the window
---------------------------------------------------------------------------
-- The open loot window's items at the loot threshold (each id once, with its copies), then the items in the bags that
-- still show a trade time and have a copy no award waits for (ns.BagTradeTimed, Forever); each { id, link, count,
-- src = "loot"/"bag", bag, slot, left }. Read again after PEND_KEEP seconds or on demand (fresh).
local function pendingItems(fresh)
    local t = GetTime()
    if not fresh and pendCache and t - pendAt < PEND_KEEP then return pendCache end
    local out, at = {}, {}
    local threshold = 2
    if type(_G.GetLootThreshold) == "function" then
        local ok, v = pcall(_G.GetLootThreshold)
        v = ok and ns.Plain(v) or nil
        if type(v) == "number" then threshold = v end
    end
    for i = 1, (GetNumLootItems and tonumber(GetNumLootItems()) or 0) do
        local link = ns.Plain(GetLootSlotLink(i))
        local id = type(link) == "string" and ns.ItemID(link)
        if id then
            local q = GetLootSlotInfo and ns.Plain((select(5, GetLootSlotInfo(i))))
            if type(q) ~= "number" then q = ns.LinkQuality(link) end
            if (tonumber(q) or 0) >= threshold then
                if at[id] then
                    at[id].count = at[id].count + 1
                else
                    at[id] = { id = id, link = link, count = 1, src = "loot" }
                    out[#out + 1] = at[id]
                end
            end
        end
    end
    for _, c in ipairs(ns.BagTradeTimed and ns.BagTradeTimed() or {}) do
        if not at[c.id] then
            local free = ns.BagFreeCopies and ns.BagFreeCopies(c.id) or 1
            if free > 0 then
                at[c.id] = { id = c.id, link = c.link, count = free, src = "bag", bag = c.bag, slot = c.slot, left = c.left }
                out[#out + 1] = at[c.id]
            end
        elseif at[c.id].src == "bag" and c.left and (not at[c.id].left or c.left < at[c.id].left) then
            -- the copy whose trade time ends first goes first
            at[c.id].bag, at[c.id].slot, at[c.id].left = c.bag, c.slot, c.left
        end
    end
    pendCache, pendAt = out, t
    return out
end
ns.RollPending = pendingItems

local function startPending(e)
    if not e then return end
    if e.src == "bag" then
        if ns.RollFromBag then ns.RollFromBag(e.link, e.id, e.bag, e.slot) end
    elseif not ns.IsOfficerView() then
        ns.msg(L["Runden startet die Lootleitung (Offiziersansicht)."])
        return
    else
        local ok, why = ns.StartRoll(e.link)
        if ok then ns.ShowRollFrame() elseif why then ns.msg(why) end
    end
    listMode = false
    pendCache = nil
    refresh()
end

-- An item dropped on the window: a round for it (from the bags with the bags' checks), the cursor emptied.
local function onDrop()
    local kind, id, link = GetCursorInfo()
    if kind ~= "item" then return end
    id, link = tonumber(ns.Plain(id)), ns.Plain(link)
    local loc = C_Cursor and C_Cursor.GetCursorItem and ns.Plain(C_Cursor.GetCursorItem()) or nil
    local bag, slot
    if ns.RollBagOf then bag, slot = ns.RollBagOf(loc) end
    -- the client gives no place (Forever, user 2026-12-16): the locked bag slot of that item, read before the
    -- cursor lets go of it
    if not bag and id and ns.LockedBagSlotOf then bag, slot = ns.LockedBagSlotOf(id) end
    ClearCursor()
    if not id or type(link) ~= "string" then return end
    if not ns.IsOfficerView() then
        ns.msg(L["Runden startet die Lootleitung (Offiziersansicht)."])
    elseif ns.InLootWindow(id) then
        -- the same item lies in the open loot window: its round (with the loot window's copies)
        local ok, why = ns.StartRoll(link)
        if ok then ns.ShowRollFrame() elseif why then ns.msg(why) end
    elseif bag then
        if ns.RollFromBag then ns.RollFromBag(link, id, bag, slot) end
    else
        -- worn, in the bank or from elsewhere: no item of the raid's loot
        ns.msg(L["Ins Roll-Fenster ziehen: Items aus deinen Taschen."])
    end
    listMode = false
    pendCache = nil
    refresh()
end
local function takesDrops(f)
    f:SetScript("OnReceiveDrag", onDrop)
    if f.HookScript then
        f:HookScript("OnMouseUp", function() if GetCursorInfo() == "item" then onDrop() end end)
    end
end

-- "Lootfenster", "Taschen · noch 1:12 h" for an entry of the list.
local function pendSource(e)
    if e.src == "loot" then return L["Lootfenster"] end
    local out = L["Taschen"]
    if e.left then
        local m = math.floor(math.max(0, e.left) / 60)
        out = out .. " · " .. (m >= 60 and L["noch %d:%02d h"]:format(math.floor(m / 60), m % 60) or L["noch %d min"]:format(m))
    end
    return out
end

-- Shows the list (rows hidden) when no round runs or listMode; returns whether it did.
local function showPending(r)
    -- a running round: nothing of the list (its bag reading costs a tooltip per slot)
    if r and not r.done then
        F.pendLink:Hide()
        F.pendEmpty:SetText("")
        for _, row in ipairs(pendRows) do row.e = nil; row:Hide() end
        return false
    end
    local list = pendingItems()
    local show = (not r) or (r.done and listMode)
    F.pendLink:SetShown(r ~= nil and r.done and (listMode or #list > 0) and not r.practice and true or false)
    F.pendLink:SetText(listMode and L["Zur Runde"] or L["Noch zu verrollen (%d)"]:format(#list))
    W.FitChip(F.pendLink)
    for i, row in ipairs(pendRows) do
        local e = show and list[i] or nil
        row.e = e
        if e then
            local icon = C_Item and C_Item.GetItemIconByID and ns.Plain(C_Item.GetItemIconByID(e.id)) or nil
            row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText(e.link .. (e.count > 1 and (" x" .. e.count) or ""))
            row.src:SetText(GREY .. pendSource(e) .. "|r")
            row:Show()
        else
            row:Hide()
        end
    end
    if not show then
        F.pendEmpty:SetText("")
        return false
    end
    for i = 1, ROWS do rows[i]:Hide() end
    if #list > 0 then
        header:SetText(L["Noch zu verrollen (%d)"]:format(#list))
        F.pendEmpty:SetText("")
    else
        header:SetText(L["Keine Roll-Runde. Alt-Klick auf ein Item im Lootfenster startet eine."])
        F.pendEmpty:SetText(GREY .. L["Nichts mehr zu verrollen. Ein Item aus den Taschen hierher ziehen startet eine Runde."] .. "|r")
    end
    return true
end

---------------------------------------------------------------------------
-- Upgrades and the appearance hint
---------------------------------------------------------------------------

local report = ns.ReportError

local function compareOn()
    -- the upgrade comparison is the module Ausrüstung's (F-228)
    return (ns.HasModule("gear") and ns.Gear and ns.Gear.Available() and ns.Get("bis.compare") ~= false) and true or false  -- l10n-ok: setting key
end

-- Asks the raid once per round who needs the item, unless it was asked in the last 30 minutes
-- (the loot announcement asks too) or this client may not ask.
local function askFor(r)
    -- a practice round (F-279) asks nobody; a watched round of another addon neither asks twice
    if not r or r.done or r.needAsked or r.practice or not compareOn() then return end
    r.needAsked = true
    if ns.Get("need.ask") == false or not ns.NeedAsk or not ns.NeedCanAsk or not ns.NeedCanAsk() then return end
    if ns.NeedOf and ns.NeedOf(r.item) then return end
    ns.NeedAsk({ r.item })
end

local function pctText(e) return ns.UpgradePctText(e) end

-- What the round's item is for whom: { up = { { name, pct, total, alt, own } } (best first, as
-- ns.UpgradeSortValue; pct 999 = empty slot),
-- wish = { names }, need = ns.NeedOf, own = ns.UpgradeOf of this client }.
local function upgradeInfo(r)
    local info = { up = {}, wish = {} }
    local need = ns.NeedOf and ns.NeedOf(r.item)
    info.need = need
    local me = ns.UnitFullName("player")
    -- the own comparison is the gear module's (Gear/Bis.lua, F-202)
    local own = ns.UpgradeOf and ns.UpgradeOf(r.link or r.item)
    info.own = own
    for _, e in ipairs(need and need.up or {}) do
        info.up[#info.up + 1] = { name = e.name, pct = e.pct, total = e.total, alt = e.alt }
    end
    if own and own.up and me then info.up[#info.up + 1] = { name = me, pct = own.pct or 999, total = own.total, own = true } end
    table.sort(info.up, function(a, b)
        local va, vb = ns.UpgradeSortValue(a), ns.UpgradeSortValue(b)
        if va ~= vb then return va > vb end
        return a.name:lower() < b.name:lower()
    end)
    local function wish(name)
        for _, n in ipairs(info.wish) do if ns.SameName(n, name) then return end end
        info.wish[#info.wish + 1] = name
    end
    for _, e in ipairs(need and need.wish or {}) do wish(e.name) end
    for _, e in ipairs(ns.WishersOf and ns.WishersOf(r.item, true) or {}) do wish(e.name) end
    return info
end

-- The roller's part: "+12%", "neu", "W", "ab 58" (the own row), coloured; "" when nothing is known.
local function rollerText(info, name)
    for _, e in ipairs(info.up) do
        if ns.SameName(e.name, name) then return UP_GREEN .. pctText(e) .. "|r" end
    end
    for _, n in ipairs(info.wish) do
        if ns.SameName(n, name) then return UP_BLUE .. "W|r" end
    end
    if info.own and ns.UpgradeShort and ns.SameName(name, ns.UnitFullName("player")) then
        local short = ns.UpgradeShort(info.own)
        if short then return (info.own.later and UP_ORANGE or GREY) .. short .. "|r" end
    end
    return ""
end

-- "Upgrade für: Anna +25 %, du +12 % · Wunsch: Bob", "Für niemanden ein Upgrade (3 Antworten)",
-- "Upgrade für: warte auf Antworten" or, not asked, the own result alone.
local function upgradeLine(info, r)
    local parts = {}
    for i, e in ipairs(info.up) do
        if i > LINE_NAMES then
            parts[#parts + 1] = L["und %d weitere"]:format(#info.up - LINE_NAMES)
            break
        end
        parts[#parts + 1] = (e.own and L["du"] or e.name) .. " " .. pctText(e)
    end
    local line
    if #parts > 0 then line = L["Upgrade für: %s"]:format(table.concat(parts, ", ")) end
    if #info.wish > 0 then
        local w = L["Wunsch: %s"]:format(table.concat(info.wish, ", ", 1, math.min(#info.wish, LINE_NAMES)))
        line = line and (line .. " · " .. w) or w
    end
    if line then return UP_GREEN .. line .. "|r" end
    local need = info.need
    if need and need.none > 0 then
        return GREY .. L["Für niemanden ein Upgrade (%d Antworten)"]:format(need.none) .. "|r"
    elseif need then
        return GREY .. L["Upgrade für: warte auf Antworten"] .. "|r"
    end
    -- a practice round (F-279) asks nobody
    if r and r.practice then return GREY .. L["Für dich kein Upgrade. In der Probe wird niemand gefragt."] .. "|r" end
    return GREY .. L["Für dich kein Upgrade, die anderen wurden nicht gefragt."] .. "|r"
end

-- Whether the appearance hint shows for the round's item: green or blue, bound on pickup, and in a
-- dungeon (rolls.lookHint "dungeon") or anywhere ("all").
local function lookHint(r)
    local mode = ns.Get("rolls.lookHint") or "dungeon"
    if not r or mode == "off" then return false end
    local info = C_Item and C_Item.GetItemInfo
    if type(info) ~= "function" then return false end
    local ok, _, _, quality, _, _, _, _, _, _, _, _, _, _, bind = pcall(info, r.link or r.item)
    quality, bind = ok and ns.Plain(quality), ok and ns.Plain(bind)
    if (quality ~= QUALITY_GREEN and quality ~= QUALITY_BLUE) or bind ~= BIND_PICKUP then return false end
    if mode == "all" then return true end
    local _, kind = IsInInstance()
    return ns.Plain(kind) == "party"
end

-- The upgrade line and the appearance hint of a round (nil: none); returns the upgrade info for the
-- rows, nil when switched off.
local function showUpgrades(r)
    local info
    if r and compareOn() then
        local ok, res = pcall(upgradeInfo, r)
        if ok then info = res else report(res) end
    end
    if info then
        F.upLine:SetText(upgradeLine(info, r))
        F.upLine:Show()
    else
        F.upLine:SetText("")
        F.upLine:Hide()
    end
    local ok, look = pcall(lookHint, r)
    if not ok then report(look) end
    look = ok and look
    F.lookLine:SetText(look and LOOK_TEXT or "")
    if look then F.lookLine:Show() else F.lookLine:Hide() end
    return info
end

-- The prio line of a round and the officers' button; returns whether the item has a prio.
local function showPrio(r)
    local line = r and ns.LootPrioLine and ns.LootPrioLine(r.item)
    F.prioLine:SetText(line and (PRIO_GOLD .. line .. "|r") or "")
    F.prioLine:SetShown(line ~= nil)
    F.prioHit:SetShown(line ~= nil)
    F.prioBtn:SetShown((r ~= nil and ns.IsOfficerView() and ns.ShowPrioDialog ~= nil) and true or false)
    return line ~= nil
end

-- A roller's place in the prio: "P1" gold (by name), "P2" grey (by class), "" when not listed.
local function prioMark(r, e)
    if not ns.LootPrioRank then return "" end
    local rank, how = ns.LootPrioRank(r.item, e.name, e.class)
    if not rank then return "" end
    return (how == "name" and PRIO_GOLD or GREY) .. "P" .. rank .. "|r"
end

-- The tooltip of a roller's row: the name (an alt with its main), what the player got in the last
-- four weeks (every character, MS/OS/SR) and the newest item with its day (AwardHistory.lua).
local function rowTooltip(row)
    if not row.who or not ns.AwardHistoryLines or not ns.IsOfficerView() then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    local main = ns.AltMain(row.who)
    GameTooltip:AddLine(row.who .. (main and L[" (Twink von %s)"]:format(main) or ""), 1, 0.82, 0)
    -- F-273: full bags at the start of the round
    local r = ns.CurrentRoll() or ns.LastRoll()
    if ns.RollBagsFull and ns.RollBagsFull(r, row.who) then GameTooltip:AddLine(L["Taschen voll bei Rundenbeginn"], 1, 0.3, 0.3) end
    for _, line in ipairs(ns.AwardHistoryLines(row.who)) do GameTooltip:AddLine(line, 0.85, 0.85, 0.85) end
    GameTooltip:Show()
end

-- Enters the roll of the entry row; a reason stays in the hint line until the next try.
local function addEntry()
    local e, why = ns.AddManualRoll(F.namePick:GetValue(), F.valueEdit:GetText(), entryKind)
    if e then
        F.reason = nil
        F.valueEdit:SetText("")
    else
        F.reason, F.reasonRound = why, ns.CurrentRoll() or ns.LastRoll()
    end
    refresh()
end

-- The text in the top right corner (the time left, the winner, the tie): large while it fits the room
-- right of the prio button, else smaller, else only short (the winner's name without "Gewinner:").
local TIMER_W = WIDTH - PAD - 290           -- from the prio button's right edge to the frame's margin
local TIMER_FONTS = { T.FONT.big, "GameFontNormal", "GameFontNormalSmall" }
fitTimer = function(full, short)
    timer:SetWidth(TIMER_W)
    for _, line in ipairs(short and { full, short } or { full }) do
        for _, font in ipairs(TIMER_FONTS) do
            timer:SetFontObject(font)
            timer:SetText(line)
            -- the client's GetStringWidth stops at the string's own width: the unbounded one tells the truth
            local w = timer.GetUnboundedStringWidth and timer:GetUnboundedStringWidth() or timer:GetStringWidth()
            if (w or 0) <= TIMER_W then return end
        end
    end
end

refresh = function()
    if not F or not F:IsShown() then return end
    F.announceBtn:SetShown(ns.LootAnnounceReady and ns.LootAnnounceReady() or false)
    local r = ns.CurrentRoll() or ns.LastRoll()
    F.namePick:SetValues(entryNames(r), L["Anderer Name"])
    showHint(r)
    -- a bid needs the number only, need and greed the chips only
    local mode = r and r.mode
    F.valueEdit:SetShown(mode ~= "pr")
    F.valueEdit:SetMaxLetters(mode == "bid" and 6 or 3)
    F.msChip:SetShown(mode ~= "bid")
    F.osChip:SetShown(mode ~= "bid")
    if r and not r.done then listMode = false end
    if showPending(r) and r then
        -- the list over a finished round: its buttons stay as they were, its rows wait
        return
    end
    if not r then
        timer:SetText("")
        for i = 1, ROWS do rows[i]:Hide() end
        stopBtn:Disable()
        againBtn:Disable()
        F.resultBtn:Disable()
        showUpgrades(nil)
        showPrio(nil)
        return
    end
    header:SetText((r.practice and L["Probe: "] or "") .. (r.link or r.name) .. (r.copies and (" (%dx)"):format(r.copies) or ""))
    local info = showUpgrades(r)
    local hasPrio = showPrio(r)
    if r.done then
        local won = r.winners and #r.winners > 1 and table.concat(r.winners, ", ") or r.winner
        if won then
            fitTimer(L["Gewinner: %s"]:format(won), won)
        else
            fitTimer(r.tie and L["Gleichstand"] or L["Beendet"])
        end
    else
        fitTimer(("%d s"):format(r.leftAt or 0))
    end
    if r.done then stopBtn:Disable() else stopBtn:Enable() end
    if r.done and r.tie and not r.foreign then againBtn:Enable() else againBtn:Disable() end
    F.resultBtn:SetEnabled((r.done and r.dirty and not r.foreign) and true or false)
    local list = ns.RollRanking(r)
    local i = 0
    for _, e in ipairs(list) do
        i = i + 1
        if i > ROWS then break end
        local row = rows[i]
        row.who = e.name
        -- an alt names its main in grey: its plus-one is the main's
        local main = ns.AltMain(e.name)
        row.name:SetText(("|c%s%s|r"):format(classColor(e.class), e.name) .. (main and (" |cff9d9d9d(" .. main .. ")|r") or ""))
        if r.mode and ns.PointsRowText then
            local kind, value, up = ns.PointsRowText(r, e)
            row.kind:SetText(kind)
            row.value:SetText(value)
            row.up:SetText(up)
        else
            local plus = ns.PlusLabel(r, e.name)
            row.kind:SetText((e.rank or e.kind or "") .. (plus and (" " .. plus) or ""))
            row.value:SetText(tostring(e.value))
            row.up:SetText(info and rollerText(info, e.name) or "")
        end
        row.prio:SetText(hasPrio and prioMark(r, e) or "")
        -- F-273: a roller whose bags were full at the start: "voll" in red (a hand roll keeps "Hand")
        local full = not e.manual and ns.RollBagsFull and ns.RollBagsFull(r, e.name)
        row.hand:SetText(e.manual and L["Hand##Wurf"] or (full and (T.RED .. L["voll##Taschen"] .. "|r")) or "")
        -- F-274: every winner of a round with copies
        local winner = r.winner == e.name or (ns.RollIsWinner and ns.RollIsWinner(r, e.name))
        row.why:SetText(winner and ("|cff4fbf7a" .. L["Gewinner"] .. "|r") or "")
        row.reason:SetText("")
        row.award:SetEnabled(r.done and true or false)
        row.award:Show()
        -- the winner's "Vergeben" (and those of a tie) always shows, the others' under the mouse (D-67)
        local tied = false
        for _, n in ipairs(r.tie or {}) do tied = tied or n == e.name end
        W.PinRowActions(row, winner or tied)
        row:Show()
    end
    for _, e in ipairs(r.ignored) do
        i = i + 1
        if i > ROWS then break end
        local row = rows[i]
        row.who = nil
        row.name:SetText(("|cff8f86a3%s|r"):format(e.name))
        row.kind:SetText("")
        row.value:SetText("|cff8f86a3" .. ns.PointsShort(e.value) .. "|r")
        row.up:SetText("")
        row.prio:SetText("")
        row.hand:SetText("")
        row.why:SetText("")
        -- the reason takes the room of the hand mark, the winner mark and the hidden button
        row.reason:SetText(e.why or "")
        row.award:Hide()
        row:Show()
    end
    for j = i + 1, ROWS do rows[j]:Hide() end
end

local function build()
    -- a dialog in the client's frame without a portrait, the title in its bar; Escape leaves it open
    -- as before (it stays through the loot), the side tab of the main window follows it
    F = W.Window("AmisiaRollFrame", WIDTH, HEIGHT, { title = "Amisia Rolls", strata = "FULLSCREEN_DIALOG",
        onShow = refresh, escape = false,
        onVisibility = function() if ns.UpdateSideTabs then ns.UpdateSideTabs() end end })
    -- the top stays where it was before the upgrade lines made the window taller (toast above it)
    F:SetPoint("CENTER", 260, 52)

    -- the item on the left, the time (it sat under the close button) on the right of the same line
    header = text(F, T.FONT.body, 220)
    header:SetPoint("TOPLEFT", PAD, -30)
    timer = text(F, T.FONT.big, TIMER_W)
    timer:SetPoint("TOPRIGHT", -PAD, -28)
    timer:SetJustifyH("RIGHT")
    -- officers: the item's loot prio in a small dialog
    F.prioBtn = W.Button(F, "Prio", 44, function()
        local r = ns.CurrentRoll() or ns.LastRoll()
        if r and ns.ShowPrioDialog then ns.ShowPrioDialog(r.link or r.item) end
    end, { height = 20 })
    W.FitChip(F.prioBtn, 44)
    F.prioBtn:SetPoint("TOPLEFT", 246, -28)
    F.prioBtn:Hide()
    -- the officers' prio, cut to the width; the tooltip holds all of it
    F.prioLine = text(F, T.FONT.text, ROW_W)
    F.prioLine:SetPoint("TOPLEFT", PAD, PRIO_Y)
    F.prioHit = CreateFrame("Frame", nil, F)
    F.prioHit:SetSize(ROW_W, 14)
    F.prioHit:SetPoint("TOPLEFT", PAD, PRIO_Y + 1)
    F.prioHit:EnableMouse(true)
    F.prioHit:SetScript("OnEnter", function(self)
        local r = ns.CurrentRoll() or ns.LastRoll()
        local p = r and ns.LootPrioOf and ns.LootPrioOf(r.item)
        if not p then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["Loot-Prio"], 1, 0.82, 0)
        for i, e in ipairs(p.prio) do GameTooltip:AddLine((ns.LootPrioText({ e }):gsub("^1%.", i .. ".")), 0.85, 0.85, 0.85, true) end
        if p.note ~= "" then GameTooltip:AddLine(L["Notiz: %s"]:format(p.note), 0.85, 0.85, 0.85, true) end
        GameTooltip:Show()
    end)
    F.prioHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- who it is an upgrade for, then the appearance hint (two lines)
    F.upLine = text(F, T.FONT.text, ROW_W)
    F.upLine:SetPoint("TOPLEFT", PAD, UP_Y)
    F.lookLine = text(F, T.FONT.hint, ROW_W)
    F.lookLine:SetPoint("TOPLEFT", PAD, LOOK_Y)
    F.lookLine:SetWordWrap(true)
    F.lookLine:SetMaxLines(2)

    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, F)
        row:SetSize(ROW_W, ROW_H)
        row:SetPoint("TOPLEFT", PAD, -LIST_TOP - (i - 1) * ROW_H)
        local rb = row:CreateTexture(nil, "BACKGROUND")
        rb:SetAllPoints()
        rb:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.03 or 0.06)
        row.name = text(row, T.FONT.text, 110)
        row.name:SetPoint("LEFT", 4, 0)
        row.kind = text(row, T.FONT.text, 44)
        row.kind:SetPoint("LEFT", 116, 0)
        -- a roll, a bid or a standing: at most "9999", "999k" or "-9999" (ns.PointsShort)
        row.value = text(row, T.FONT.text, 28)
        row.value:SetPoint("LEFT", 162, 0)
        -- the roller's upgrade ("+12%", "neu", "W"); in a points round the standing ("2200/1500")
        row.up = text(row, T.FONT.text, 52)
        row.up:SetPoint("LEFT", 190, 0)
        -- the roller's place in the officers' prio ("P1")
        row.prio = text(row, T.FONT.text, 26)
        row.prio:SetPoint("LEFT", 244, 0)
        row.hand = text(row, T.FONT.hint, 28)
        row.hand:SetPoint("LEFT", 270, 0)
        row.why = text(row, T.FONT.text, 44)
        row.why:SetPoint("LEFT", 300, 0)
        -- why a roll was not counted, on rows without a button
        row.reason = text(row, T.FONT.hint, ROW_W - 190 - 4)
        row.reason:SetPoint("LEFT", 190, 0)
        row.award = W.Button(row, L["Vergeben"], 64, function() if row.who then confirmGive(row.who) end end, { height = ROW_H })
        W.FitChip(row.award, 64)
        row.award:SetPoint("RIGHT", -2, 0)
        W.RowAction(row, row.award)
        -- the roller's award history in the row's tooltip (officers, as on the page Statistik)
        row:EnableMouse(true)
        row:SetScript("OnEnter", rowTooltip)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:Hide()
        rows[i] = row
    end

    -- entry row: [Name v] [87] [MS] [OS] [Eintragen]; Enter in the number box enters too
    F.namePick = W.Picker(F, 120, function() F.valueEdit:SetFocus() end)
    F.namePick:SetPoint("TOPLEFT", PAD, ENTRY_Y)
    F.valueEdit = W.LineEdit(F, 40)
    F.valueEdit:SetPoint("TOPLEFT", 142, ENTRY_Y)
    F.valueEdit:SetNumeric(true)
    F.valueEdit:SetMaxLetters(3)
    F.valueEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        addEntry()
    end)
    F.msChip = W.Tab(F, "MS", function() setKind("MS") end)
    F.osChip = W.Tab(F, "OS", function() setKind("OS") end)
    W.FitChip(F.msChip, 30)
    W.FitChip(F.osChip, 30)
    F.addBtn = W.Button(F, L["Eintragen"], 76, addEntry, { height = 20 })
    W.Row(F, { F.msChip, F.osChip, { F.addBtn, gap = 6 } }, 2, 186, ENTRY_Y)
    setKind("MS")

    hint = text(F, T.FONT.hint, ROW_W)
    hint:SetPoint("TOPLEFT", PAD, HINT_Y)
    hint:SetWordWrap(true)
    F.lockHint = hint

    stopBtn = W.Button(F, L["Stopp"], 80, function() ns.StopRoll() end)
    stopBtn:SetPoint("BOTTOMLEFT", PAD, 10)

    -- framed links, plainly buttons (user 2026-12-16)
    againBtn = W.FramedLink(F, L["Nochmal"], function() ns.RerollTie() end)
    againBtn:SetPoint("LEFT", stopBtn, "RIGHT", 6, 0)

    F.resultBtn = W.FramedLink(F, L["Ergebnis ansagen"], function() ns.AnnounceRollResult(ns.CurrentRoll() or ns.LastRoll()) end)
    F.resultBtn:SetPoint("BOTTOMRIGHT", -PAD, 10)
    -- the open loot window once more in the raid chat (as /amisia ansage), while it has something to say
    F.announceBtn = W.FramedLink(F, L["Erneut ansagen"], function() if ns.LootAnnounceAgain then ns.LootAnnounceAgain() end end)
    F.announceBtn:SetPoint("RIGHT", F.resultBtn, "LEFT", -T.LAYOUT.ITEM_GAP, 0)
    W.Tooltip(F.announceBtn, L["Erneut ansagen"], L["Sagt die Items des offenen Lootfensters noch einmal im Schlachtzugschat an."])
    F.announceBtn:Hide()
    -- F-310: the list "Noch zu verrollen" in the rows' place (a click starts the round), the link to it over a finished
    -- round, and every part of the window takes an item dropped on it
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, F)
        row:SetSize(ROW_W, ROW_H)
        row:SetPoint("TOPLEFT", PAD, -LIST_TOP - (i - 1) * ROW_H)
        local rb = row:CreateTexture(nil, "BACKGROUND")
        rb:SetAllPoints()
        rb:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.03 or 0.06)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(ROW_H - 2, ROW_H - 2)
        row.icon:SetPoint("LEFT", 2, 0)
        row.name = text(row, T.FONT.text, 250)
        row.name:SetPoint("LEFT", ROW_H + 4, 0)
        row.src = text(row, T.FONT.hint, 140)
        row.src:SetPoint("RIGHT", -4, 0)
        row.src:SetJustifyH("RIGHT")
        row:SetScript("OnClick", function(self) startPending(self.e) end)
        row:SetScript("OnEnter", function(self)
            if not self.e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(self.e.link)
            GameTooltip:AddLine(L["Klick: Runde starten"], 0.85, 0.85, 0.85)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        takesDrops(row)
        row:Hide()
        pendRows[i] = row
    end
    F.pendEmpty = text(F, T.FONT.text, ROW_W, true)
    F.pendEmpty:SetPoint("TOPLEFT", PAD, -LIST_TOP)
    F.pendLink = W.FramedLink(F, L["Noch zu verrollen (%d)"]:format(0), function()
        listMode = not listMode
        pendCache = nil
        refresh()
    end)
    F.pendLink:SetPoint("TOPRIGHT", -PAD, PRIO_Y + 4)
    F.pendLink:Hide()
    W.Tooltip(F.pendLink, L["Noch zu verrollen"], L["Die Items im Lootfenster und die noch handelbaren Raid-Drops in deinen Taschen, die noch niemandem vergeben sind. Ein Klick startet die Runde; ein Item aus den Taschen hierher ziehen geht auch."])
    takesDrops(F)
    for _, row in ipairs(rows) do takesDrops(row) end
    F.pendRows = pendRows
    F.rows = rows
    -- the parts the layout tests read
    F.header, F.timer, F.stopBtn, F.againBtn = header, timer, stopBtn, againBtn
    ns.RollFrame = F
end

function ns.ShowRollFrame()
    if not F then build() end
    F:Show()
    F:Raise()
    refresh()
end

function ns.ToggleRollFrame()
    if not F then build() end
    if F:IsShown() then F:Hide() else ns.ShowRollFrame() end
end

ns.OnRollChanged = function(r)
    local ok, err = pcall(askFor, r or ns.CurrentRoll())
    if not ok then report(err) end
    refresh()
end
ns.Listen("NEED", function() refresh() end)
ns.Listen("LOOT_PRIO", function() refresh() end)
ns.Listen("LOOT_WINDOW", function() pendCache = nil; refresh() end)
-- F-310: the list follows the bags (a traded or looted item) while the window shows it
local bagDue = false
ns.OnEvent("BAG_UPDATE_DELAYED", function()
    if bagDue or not (F and F:IsShown()) then return end
    bagDue = true
    C_Timer.After(0.5, function()
        bagDue = false
        pendCache = nil
        refresh()
    end)
end)
ns.Listen("SETTING", function(path)
    if path == "bis.compare" or path == "rolls.lookHint" or path == "bis.minTotal" then refresh() end  -- l10n-ok: setting keys
end)

ns.OnEvent("LOOT_OPENED", function() lootOpen = true end)
ns.OnEvent("LOOT_CLOSED", function() lootOpen = false end)

-- Alt-click on an item in the open loot window starts a round for it; Alt+Shift belongs to the
-- award dialog. Only in the officer view: the switch sits in an officers' section, a raider could
-- not turn it off.
if type(HandleModifiedItemClick) == "function" then
    hooksecurefunc("HandleModifiedItemClick", ns.Perf.Wrap("Hook HandleModifiedItemClick RollFrame", function(link)
        if not ns.IsOfficerView() then return end
        local id = ns.ItemID(ns.Plain(link))
        if ns.Get("rolls.altClick") and lootOpen and IsAltKeyDown() and not IsShiftKeyDown() and id and ns.InLootWindow(id) then
            local ok, why = ns.StartRoll(link)
            if ok then ns.ShowRollFrame() elseif why then ns.msg(why) end
        end
    end))
end

ns.RegisterSlash("rolls", { officer = true, desc = L["Roll-Fenster öffnen oder schließen"], run = function() ns.ToggleRollFrame() end })
end)
