-- The SR window (F-309, spec docs/specs/2026-12-15-sr-fenster.md, AmisiaSRRoundFrame, tokens T.SRROUND): the round of
-- Raid/SoftResRound.lua as raiders reserve in it. Left: search (a shift-clicked link lands in it while focused) and views
-- "Meine SRs", "Alle SRs" (not in a hidden round), "Suche", bosses, "Trash"; right: the items with the action "Reservieren" /
-- "Zurücknehmen" ("wartet ..." until the host answered). The host closes, reopens, ends the round and takes a raider's SR
-- back (right click); a raider says "Ich will nichts reservieren". "SR-Runde starten" (AmisiaSRRoundStart) asks raid, SRs
-- per raider, an item more than once, hidden, the end and whether the loaded list stays.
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
local place, buildGrip
local xF, xAdd -- the window "Eigene Items" and its add (further down)
local chosen = { kind = "mine" } -- the shown view: { kind = mine/all/best/search/boss/trash/extra/recipe, i = index }
local search = ""
local onlyClass                 -- the class filter (F-386); nil: every class. The own class is kept (settings.srOwnClass), another until /reload
local unfolded = {}             -- the set tokens whose pieces show (F-387), kept until /reload
local WAITS = 3                 -- seconds after which a click without an answer says "wartet ..."

local RESULT_TEXT = {
    [RES.LOST] = L["Nicht angekommen, die Lootleitung hat nicht geantwortet. Klick noch einmal."],
    [RES.OK] = nil,
    [RES.FULL] = L["Du hast schon %d von %d."],
    [RES.DUP] = L["Das Item hast du schon reserviert."],
    [RES.CLOSED] = L["Die SR-Runde ist geschlossen."],
    [RES.ITEM] = L["Dieses Item ist nicht reservierbar."],
    [RES.NOTRES] = L["Das Item hattest du nicht reserviert."],
    [RES.BUSY] = L["Zu viele Anfragen, kurz warten."],
    [RES.HARD] = L["Das Item ist eine Hard-Reserve: niemand kann es reservieren."],
}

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
        -- one who is no longer in the group: grey, marked
        if not isMe and ns.HomeGroup() and not ns.InMyGroup(n) then
            parts[#parts + 1] = GREY .. text .. " " .. L["(nicht im Raid)"] .. "|r"
        else
            parts[#parts + 1] = isMe and (GREEN .. text .. "|r") or ns.ClassColored(text, classOf(n))
        end
    end
    return table.concat(parts, ", ")
end

-- What the lists hold
-- A boss of the raid's loot (SRRound.Loot) as its list names it: a bonus boss with its grey tag (F-343).
local function bossLabel(b)
    return b.bonus and (b.name .. " " .. GREY .. L["(Bonus-Boss)"] .. "|r") or b.name
end

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- What the class filter does to an item (F-389): 1 is for the class, 2 lighter armour it can wear too, 3 not for it.
local function fits(id)
    if not onlyClass then return 1 end
    if not R.ForClass(id, onlyClass) then return 3 end
    return R.IsLighter(id, onlyClass) and 2 or 1
end

-- How many of a list the left side counts: what is for the class, without the lighter armour.
local function countOf(ids)
    local n = 0
    for _, id in ipairs(ids) do if fits(id) == 1 then n = n + 1 end end
    return n
end

local function ownClass()
    local _, own = UnitClass("player")
    return ns.Plain(own)
end

-- F-422: the view "Beste Upgrades" (ns.RaidBest of the module Ausrüstung): the round's items that bring the own character the most, on top
-- as many as it has SRs. Kept (settings.srBest) as the view the window opens with.
local beforeBest = { kind = "mine" }
local function keepBest(on)
    AmisiaDB.settings = AmisiaDB.settings or {}
    AmisiaDB.settings.srBest = on or nil
end
local function setBest(on)
    if on then
        if chosen.kind ~= "raiders" and chosen.kind ~= "best" then beforeBest = chosen end
        chosen = { kind = "best" }
    else
        chosen = beforeBest
    end
    keepBest(on)
    RW.Refresh()
end

-- The answer of ns.RaidBest.Rank for the round's loot without recipes and hard reserves; nil without the module or a spec.
local function bestOf(v)
    if not ns.RaidBest then return nil end
    local loot, rows = R.Loot(v.key), {}
    local function add(ids, boss)
        for _, id in ipairs(ids or {}) do
            if not (v.hard and v.hard[id]) then rows[#rows + 1] = { id = id, boss = boss } end
        end
    end
    for _, b in ipairs(loot.bosses) do add(b.items, b.name) end
    add(loot.trash, L["Trash##SR"])
    add(v.extra, L["Eigene Items"])
    return ns.RaidBest.Rank(rows, v.max or 1)
end

local function setClass(class)
    -- "Beste Upgrades" is for the own spec alone: a class shows in the list before it ("Meine SRs" has no filter: the first boss)
    if chosen.kind == "best" then
        chosen = beforeBest.kind ~= "mine" and beforeBest or { kind = "boss", i = 1 }
        keepBest(false)
    end
    onlyClass = class
    AmisiaDB.settings = AmisiaDB.settings or {}
    AmisiaDB.settings.srOwnClass = class ~= nil and class == ownClass() or nil
    RW.Refresh()
end

local function filterText()
    return onlyClass and L["Klasse: %s"]:format(ns.SoftResClassName(onlyClass)) or L["Klasse: alle"]
end

local function filterMenu(owner)
    local function pick(class) return function() setClass(class) end end
    local own = ownClass()
    local entries = { { L["Alle Klassen"], pick(nil) } }
    if own then entries[2] = { L["Meine Klasse: %s"]:format(ns.ClassColored(ns.SoftResClassName(own), own)), pick(own) } end
    for _, class in ipairs(CLASSES) do
        if class ~= own then entries[#entries + 1] = { ns.ClassColored(ns.SoftResClassName(class), class), pick(class) } end
    end
    W.Menu(owner, entries)
end

local function categories(v)
    local out = { { kind = "mine", label = L["Meine SRs"], count = #v.mine } }
    if not v.hidden or v.host then
        -- the reservations, as "Meine SRs" counts them (an item two raiders want counts twice)
        local n = 0
        for _, names in pairs(v.items or {}) do n = n + #names end
        out[#out + 1] = { kind = "all", label = L["Alle SRs"], count = n }
    end
    if ns.RaidBest then out[#out + 1] = { kind = "best", label = L["Beste Upgrades"] } end
    if search ~= "" then out[#out + 1] = { kind = "search", label = L["Suche"] } end
    out[#out + 1] = { kind = "head", label = R.RaidName(v.key) }
    local loot = R.Loot(v.key)
    for i, b in ipairs(loot.bosses) do out[#out + 1] = { kind = "boss", i = i, label = bossLabel(b), count = countOf(b.items) } end
    if #loot.trash > 0 then out[#out + 1] = { kind = "trash", label = L["Trash##SR"], count = countOf(loot.trash) } end
    -- the loot lead's own items of the round (F-311, as "Custom Items" elsewhere)
    if v.extra and #v.extra > 0 then out[#out + 1] = { kind = "extra", label = L["Eigene Items"], count = countOf(v.extra) } end
    -- the recipes by profession, under a grey head as the raid's other groups
    if #loot.recipes > 0 then
        out[#out + 1] = { kind = "head", grey = true, label = L["Rezepte"] }
        for i, g in ipairs(loot.recipes) do
            out[#out + 1] = { kind = "recipe", i = i, label = "- " .. g.name, count = countOf(g.items) }
        end
    end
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

local function shownIds(v)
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
    elseif chosen.kind == "extra" then
        return v.extra or {}
    elseif chosen.kind == "recipe" then
        local g = loot.recipes[chosen.i]
        return g and g.items or {}
    elseif chosen.kind == "search" then
        local linked = ns.ItemID(search)
        if linked then return { linked } end
        local q, set = ns.Fold and ns.Fold(search) or search:lower(), {}
        local function look(id)
            local n = ns.ItemName(id)
            -- a set piece is found as the token it comes from
            if (ns.Fold and ns.Fold(n) or n:lower()):find(q, 1, true) then set[loot.piece[id] or id] = true end
        end
        for id in pairs(loot.all) do look(id) end
        for id in pairs(v.items or {}) do look(id) end
        for _, id in ipairs(v.extra or {}) do look(id) end
        return sortedIds(set)
    end
    return {}
end

-- The shown view's items in their order: with a class what is for it, its lighter armour, then the rest (dimmed, fillItem).
local function itemIds(v)
    local ids = shownIds(v)
    if chosen.kind == "mine" or chosen.kind == "extra" then return ids end   -- "extra": the lead's own order
    ids = R.Sorted(ids, onlyClass)
    if not onlyClass then return ids end
    local out = {}
    for step = 1, 3 do
        for _, id in ipairs(ids) do if fits(id) == step then out[#out + 1] = id end end
    end
    return out
end

-- The rows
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
        if e.kind == "best" then return setBest(true) end
        keepBest(false)
        chosen = { kind = e.kind, i = e.i }
        RW.Refresh()
    end)
end

local function fillCat(r, e)
    local head = e.kind == "head"
    r.label:SetText(head and ((e.grey and GREY or T.GOLD_TEXT) .. e.label .. "|r") or e.label)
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
        C_Timer.After(WAITS + 0.1, function() if RW.Refresh then RW.Refresh() end end)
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

local function toggle(e)
    if not e or not e.token then return end
    unfolded[e.id] = not unfolded[e.id] or nil
    GameTooltip:Hide()
    RW.Refresh()
end

-- The icon and texts of a row: step 1 for a set piece under its token; the name of a token makes room for the plus.
-- right: what stands at the right end of the row.
local function indent(r, step, plus, right)
    local x = step * S.FOLD_STEP
    r.icon:SetPoint("LEFT", S.ICON_X + x, 0)
    r.name:SetPoint("TOPLEFT", S.NAME_X + x + (plus and S.FOLD_STEP or 0), -3)
    r.who:SetPoint("TOPLEFT", S.NAME_X + x, S.WHO_Y)
    r.name:SetPoint("RIGHT", -(right + 12), 0)
    r.who:SetPoint("RIGHT", -(right + 12), 0)
end

-- Why an item stands in "Beste Upgrades", for its tooltip.
local function bestLines(x, res)
    local out = {}
    if x.rank then out[1] = T.GOLD_TEXT .. L["Empfehlung %d für deine SRs"]:format(x.rank) .. "|r" end
    if x.gain and ns.RaidBest then
        out[#out + 1] = GREEN .. ns.RaidBest.GainText(res, x.gain) .. "|r "
            .. (x.old and L["statt %s"]:format(W.ItemText(x.old)) or L["(Platz ist leer)"])
    else
        out[#out + 1] = L["Der Wert des Effekts ist nicht bekannt."]
    end
    if x.item ~= x.id then out[#out + 1] = L["Set-Marke für %s"]:format(W.ItemText(x.item)) end
    if x.bis then out[#out + 1] = L["Steht in der BiS-Liste von WoWSims für %s."]:format(res.spec) end
    return out
end

-- F-427: the dressing room beside the window; closed, the window goes back to its own place.
local function tryOn(id)
    return ns.ItemKit.tryOn(id, F, function()
        if F then W.PlaceWindow(F, place(), "CENTER", UIParent, "CENTER", 0, 40) end
    end)
end

local function buildItem(r)
    r.icon = CreateFrame("Button", nil, r)
    r.icon:SetSize(S.ICON, S.ICON)
    r.icon:SetPoint("LEFT", S.ICON_X, 0)
    r.icon.tex = r.icon:CreateTexture(nil, "ARTWORK")
    r.icon.tex:SetAllPoints()
    r.icon.edges = W.Border(r.icon, 1, 1, 1, 1)
    -- F-387: a set token's plus: its pieces by class and spec
    r.fold = CreateFrame("Button", nil, r)
    r.fold:SetSize(S.FOLD, S.FOLD)
    r.fold:SetPoint("TOPLEFT", S.NAME_X, -2)
    r.fold:SetScript("OnClick", function(self) toggle(self:GetParent().item) end)
    W.Tooltip(r.fold, L["Set-Marke"], L["Zeigt, welches Teil welche Klasse und Spezialisierung dafür bekommt. Reserviert wird die Marke."])
    r.fold:Hide()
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
        if not e or e.raider then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(W.ItemLink(e.id))
        if e.best then
            GameTooltip:AddLine(" ")
            for _, line in ipairs(bestLines(e.best, e.res)) do GameTooltip:AddLine(line, 0.85, 0.85, 0.85, true) end
        end
        if ns.ItemKit.dressable(e.id) then GameTooltip:AddLine(L["Klick auf das Symbol oder Strg-Klick: Anprobe"], 0.6, 0.6, 0.6, true) end
        GameTooltip:Show()
    end
    -- a dimmed row shows in full under the mouse
    local function leave()
        GameTooltip:Hide()
        r:SetAlpha(r.dim or 1)
    end
    r:SetScript("OnEnter", function(self) r:SetAlpha(1) enter(self) end)
    r:SetScript("OnLeave", leave)
    r.icon:SetScript("OnEnter", function(self) r:SetAlpha(1) enter(self) end)
    r.icon:SetScript("OnLeave", leave)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.icon:SetScript("OnClick", function(_, button)
        local e = r.item
        if not e or e.raider then return end
        if button ~= "RightButton" and not e.token and not (IsShiftKeyDown and IsShiftKeyDown()) and tryOn(e.id) then return end
        r:GetScript("OnClick")(r, button)
    end)
    r:SetScript("OnClick", function(self, button)
        local e = self.item
        if not e or e.raider then return end
        if button ~= "RightButton" and IsControlKeyDown and IsControlKeyDown() then
            tryOn(e.id)
            return
        end
        if IsShiftKeyDown and IsShiftKeyDown() then
            local _, link = GetItemInfo(e.id)
            if link then W.InsertLink(link) end
            return
        end
        if button ~= "RightButton" and e.token then return toggle(e) end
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

local RAIDER_STATE = {
    full = { GREEN, L["%d von %d · fertig"] }, part = { ORANGE, L["%d von %d##SR"] },
    none = { GREY, L["will nichts reservieren"] }, open = { RED, L["noch nichts reserviert"] },
}

-- F-360: behind the state for the host and the raid leader, after the round was opened again
local CHANGE_TEXT = { swap = RED .. " · " .. L["geändert"] .. "|r", added = GREY .. " · " .. L["ergänzt"] .. "|r" }

-- a row of the view "Raider": the class icon, the name in class colour, how far the raider is
local function fillRaider(r, e)
    W.SetClassIcon(r.icon.tex, e.class)
    r.icon.tex:Show()
    W.SetBorderColor(r.icon.edges, 0.3, 0.3, 0.3, 1)
    r.name:SetText(ns.ClassColored(e.name, e.class))
    local st = RAIDER_STATE[e.state] or RAIDER_STATE.open
    r.who:SetText(st[1] .. st[2]:format(e.n, e.max or 0) .. "|r" .. (e.change and CHANGE_TEXT[e.change] or ""))
    r.act:Hide()
    r.back:Hide()
end

local function fillItem(r, e)
    r.fold:SetShown(e.token and true or false)
    r.dim = S.DIM[e.fits or 1]
    r:SetAlpha(r.dim)
    -- "Zurück" stands beside the action only in a round with doubles
    indent(r, e.piece and 1 or 0, e.token, (e.raider or e.piece) and 0 or S.ACT_W + (e.dup and S.BACK_W + T.CHIP_GAP or 0))
    if e.raider then return fillRaider(r, e) end
    r.icon.tex:SetTexCoord(0, 1, 0, 1)
    r.act:Show()
    r.icon.tex:SetTexture(W.ItemTexture(e.id))
    local c = T.QUALITY_RGB[R.Quality(e.id) or 1] or T.QUALITY_RGB[1]
    W.SetBorderColor(r.icon.edges, c[1], c[2], c[3], 1)
    r.name:SetText((e.best and e.best.rank and T.GOLD_TEXT .. e.best.rank .. ".|r " or "") .. W.ItemText(e.id))
    if e.token then r.fold:SetNormalTexture(e.unfolded and S.MINUS or S.PLUS) end
    if e.piece then
        r.who:SetText(ns.ClassColored(ns.SoftResClassName(e.piece.class), e.piece.class) .. (e.spec ~= "" and (GREY .. " · " .. e.spec .. "|r") or ""))
        r.act:Hide()
        r.back:Hide()
        return
    end
    if e.hard then
        r.who:SetText(RED .. L["Hard-Reserve: nicht reservierbar"] .. "|r")
        r.act.label:SetText(L["Hard-Reserve"])
        r.act:SetOn(false)
        r.act:SetEnabled(false)
        r.back:Hide()
        return
    end
    if e.hidden and not e.host then
        r.who:SetText(e.mineN > 0 and (GREEN .. L["von dir reserviert"] .. "|r") or "")
    else
        r.who:SetText(#e.names > 0 and whoText(e.names) or (GREY .. L["noch niemand"] .. "|r"))
    end
    if e.best then
        local x = e.best
        r.who:SetText((x.gain and ns.RaidBest and GREEN .. ns.RaidBest.GainText(e.res, x.gain) .. "|r" or GREY .. L["Wert unbekannt"] .. "|r")
            .. (x.bis and T.GOLD_TEXT .. " · BiS|r" or "") .. GREY .. " · " .. x.boss .. " · |r" .. (r.who:GetText() or ""))
    elseif e.kind and e.kind ~= "" then r.who:SetText(GREY .. e.kind .. " · |r" .. (r.who:GetText() or "")) end
    -- shown as done at once (F-385); only an answer that takes long is worth a word
    if e.waits then r.who:SetText(GREY .. L["wartet ..."] .. "|r " .. (r.who:GetText() or "")) end
    local again = e.dup and e.mineN > 0 and e.left > 0
    local label
    if again then
        label = L["Nochmal (%dx)"]:format(e.mineN)
    elseif e.mineN > 0 then
        label = L["Zurücknehmen"]
    else
        label = L["Reservieren"]
    end
    r.act.label:SetText(label)
    r.act:SetOn(e.mineN > 0 and not again)
    r.act:SetEnabled(e.open and (e.mineN > 0 or e.left > 0))
    r.back:SetShown(again and e.open and true or false)
end

-- The window
local function stateText(v)
    local lost = not v and R.Lost()
    if lost then
        return T.GOLD_TEXT .. R.RaidName(lost.key) .. "|r · " .. ORANGE .. L["Lootleitung %s ist weg, die SR-Runde lässt sich übernehmen."]:format(lost.hostName) .. "|r"
    end
    if not v then
        return GREY .. L["Keine SR-Runde. Die Lootleitung startet sie auf der Seite Soft-Reserves, in der Gruppe oder im Raid."] .. "|r"
    end
    local parts = { T.GOLD_TEXT .. R.RaidName(v.key) .. "|r", L["Lootleitung: %s"]:format(v.hostName or "?") }
    if v.stale then
        parts[#parts + 1] = ORANGE .. L["Lootleitung nicht erreichbar"] .. "|r"
    elseif not v.open then
        parts[#parts + 1] = ORANGE .. L["Geschlossen"] .. "|r"
    elseif v.locked then
        parts[#parts + 1] = ORANGE .. L["Nur noch für Nachzügler"] .. "|r"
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

-- The second line of the bar the window folds to (F-323): the raid and what is open, for the host who has reserved.
local function barText(v)
    local text
    if v.stale then
        text = ORANGE .. L["nicht erreichbar"] .. "|r"
    elseif not v.open then
        text = ORANGE .. L["Geschlossen"] .. "|r"
    elseif v.locked and not v.host then
        text = ORANGE .. L["Nur noch für Nachzügler"] .. "|r"
    elseif v.host then
        local raiders, done = R.Raiders(v)
        text = raiders and L["Raider (%d/%d)"]:format(done, #raiders)
    elseif v.left then
        text = (v.left > 0 and GREEN or ORANGE) .. L["Noch %d von %d frei"]:format(v.left, v.max) .. "|r"
    end
    return R.RaidName(v.key) .. (text and " · " .. text or "")
end

local function refresh()
    if F and F.mini:IsShown() then
        -- folded: the bar follows the round and goes with it
        local v = R.View()
        if v then F.mini.page:SetText(barText(v)) else F.mini:Hide() end
    end
    if not F or not F:IsShown() then return end
    local v = R.View()
    F.state:SetText(stateText(v))
    local host = v and v.host
    -- only while the list before is known (the session that started the round)
    F.cancel:SetShown(host and R.CanCancel() or false)
    F.extra:SetShown(host and true or false)
    F.give:SetShown(host and not R.Giving() and true or false)
    local lost = R.Lost()
    F.take:SetShown(lost ~= nil)
    F.take:SetEnabled(lost ~= nil and not lost.busy)
    F.close:SetShown(host and v.open and true or false)
    F.reopen:SetShown(host and not v.open and true or false)
    F.finish:SetShown(host and true or false)
    F.none:SetShown(v and not host and v.open and #v.mine == 0 and not v.none and true or false)
    F.start:SetShown(not v and R.CanHost())
    -- who has reserved and who not (not for a raider of a hidden round)
    local raiders, done = R.Raiders(v)
    F.raiders:SetShown(raiders ~= nil)
    if raiders then
        F.raiders:SetText(L["Raider (%d/%d)"]:format(done, #raiders))
        W.FitChip(F.raiders, S.BUTTON_MIN)
        -- filled while the list of raiders shows
        F.raiders:SetOn(chosen.kind == "raiders")
    elseif chosen.kind == "raiders" then
        chosen = { kind = "mine" }
    end
    W.Row(F, { F.take, F.start, F.give, F.extra, F.cancel, F.close, F.reopen, F.finish, F.none }, T.CHIP_GAP, T.WINDOW_PAD, S.BUTTON_Y,
        { point = "BOTTOMRIGHT", right = true, shown = true })
    if not v then
        F.hint:SetText("")
        F.cats:SetItems({})
        F.items:SetItems({})
        F.empty:SetText("")
        return
    end
    if v.result and v.result.t ~= F.shownResult then
        F.shownResult = v.result.t
        local text = RESULT_TEXT[v.result.res]
        if v.result.res == RES.CLOSED and v.late then text = L["Die SR-Runde ist nur noch für Nachzügler offen; deine Reservierung steht."] end
        if text and v.result.res == RES.FULL then text = text:format(#v.mine, v.max or 0) end
        showResult(text and (ORANGE .. text .. "|r") or "")
    end
    F.hint:SetText(v.reopened and not v.late and not v.host and (GREY .. L["Wieder geöffnet: Änderungen sieht die Lootleitung."] .. "|r") or "")
    local cats = categories(v)
    -- a view that went (a hidden round, an empty search) falls back to the own SRs
    local found = chosen.kind == "raiders"
    for _, e in ipairs(cats) do if e.kind == chosen.kind and e.i == chosen.i then found = true end end
    if not found then chosen = { kind = "mine" } end
    F.cats:SetItems(cats)
    F.filter:SetText(filterText())
    W.FitChip(F.filter)
    F.filter:SetShown(chosen.kind ~= "raiders" and chosen.kind ~= "mine")
    F.own:SetShown(F.filter:IsShown())
    F.best:SetShown(ns.RaidBest ~= nil and chosen.kind ~= "raiders")
    F.best:SetOn(chosen.kind == "best")
    F.best:ClearAllPoints()
    if F.filter:IsShown() then F.best:SetPoint("LEFT", F.filter, "RIGHT", T.CHIP_GAP, 0) else F.best:SetPoint("TOPLEFT", S.ITEM_X, S.FILTER_Y) end
    W.SetClassIcon(F.own.tex, onlyClass or ownClass())
    F.own.tex:SetDesaturated(onlyClass == nil)
    F.own.tex:SetAlpha(onlyClass and 1 or 0.6)
    if onlyClass then W.SetBorderColor(F.own.edges, W.GOLD[1], W.GOLD[2], W.GOLD[3], 1) else W.SetBorderColor(F.own.edges, 0.3, 0.3, 0.3, 1) end
    -- another view starts at its top, a refresh of the same one keeps the place
    local shown = table.concat({ chosen.kind, chosen.i or "", chosen.kind == "search" and search or "", onlyClass or "" }, "|")
    if F.shownView ~= shown then F.items.offset = 0 end
    F.shownView = shown
    local rows = {}
    if chosen.kind == "raiders" then
        local kindOf = ns.SRWatch and ns.SRWatch.Kinds() or nil
        for _, e in ipairs(raiders or {}) do
            rows[#rows + 1] = { raider = true, name = e.name, class = e.class, n = e.n, max = v.max, state = e.state,
                change = kindOf and kindOf(e.name) or nil }
        end
        F.items:SetItems(rows)
        F.empty:SetText("")
        return
    end
    local res = chosen.kind == "best" and bestOf(v) or nil
    local best, ids = {}, chosen.kind == "best" and {} or itemIds(v)
    for i, x in ipairs(res and res.list or {}) do best[x.id], ids[i] = x, x.id end
    for _, id in ipairs(ids) do
        local mineN = R.MineCount(v, id)
        rows[#rows + 1] = { id = id, names = v.items and v.items[id] or {}, mineN = mineN, waits = v.pending and v.pending[id] ~= nil and GetTime() - v.pending[id].t >= WAITS,
            open = v.open and not v.locked, left = v.left or 0, max = v.max or 0, dup = v.dup, hidden = v.hidden, host = v.host,
            hard = v.hard and v.hard[id] and true or nil, kind = R.KindText(id),
            best = best[id], res = res,
            fits = (mineN > 0 or chosen.kind == "mine") and 1 or best[id] and (best[id].rank and 1 or 2) or fits(id) }
        local pieces = R.Pieces(id)
        if #pieces > 0 then
            local row = rows[#rows]
            row.token, row.unfolded = true, unfolded[id] or nil
            for _, class in ipairs(unfolded[id] and CLASSES or {}) do
                for _, p in ipairs(pieces) do
                    if p.class == class and (not onlyClass or onlyClass == class or fits(id) == 3) then
                        rows[#rows + 1] = { id = p.id, piece = p, spec = R.PieceSpecs(p), names = {}, mineN = 0, fits = row.fits }
                    end
                end
            end
        end
    end
    F.items:SetItems(rows)
    local emptyText = ""
    if #rows == 0 then
        if chosen.kind == "mine" then
            emptyText = L["Du hast noch nichts reserviert. Links einen Boss wählen."]
        elseif chosen.kind == "all" then
            emptyText = L["Noch hat niemand reserviert."]
        elseif chosen.kind == "best" then
            emptyText = not res and L["Für deine Spezialisierung kann Amisia nichts berechnen."]
                or res.loading and L["Die Werte der Items kommen noch ..."] or L["Kein Upgrade für dich: Was du hast, ist mindestens so gut."]
        elseif chosen.kind == "search" then
            emptyText = L["Nichts gefunden."]
        else
            emptyText = L["Für diesen Boss kennt Amisia keine Beute. Ein Item-Link in der Suche geht auch."]
        end
    end
    F.empty:SetText(GREY .. emptyText .. "|r")
end
RW.Refresh = refresh

-- Size and place of the window: settings.srWindow = { point, x, y, w, h }.
place = function()
    AmisiaDB.settings = AmisiaDB.settings or {}
    local st = AmisiaDB.settings.srWindow
    if type(st) ~= "table" then
        st = {}
        AmisiaDB.settings.srWindow = st
    end
    local w, h = tonumber(st.w), tonumber(st.h)
    st.w = (w and w >= S.MIN_W and w <= S.MAX_W) and math.floor(w) or nil
    st.h = (h and h >= S.MIN_H and h <= S.MAX_H) and math.floor(h) or nil
    return st
end

-- The lists' rows for the window's height.
function RW.Fit()
    if not F then return end
    local h = F:GetHeight() or S.H
    F.cats:Fit(math.floor((h + S.CAT_Y - S.LIST_BOTTOM) / S.CAT_ROW_H))
    F.items:Fit(math.floor((h + S.ITEM_Y - S.LIST_BOTTOM) / S.ITEM_ROW_H))
end

buildGrip = function()
    local g = W.GripButton(F)
    local sx, sy, sw, sh
    local function cursor()
        local x, y = GetCursorPosition()
        local scale = F:GetEffectiveScale()
        scale = scale > 0 and scale or 1
        return (x or 0) / scale, (y or 0) / scale
    end
    g:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        local left, top = F:GetLeft(), F:GetTop()
        if left and top then
            F:ClearAllPoints()
            F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        end
        sx, sy = cursor()
        sw, sh = F:GetWidth(), F:GetHeight()
        self:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate SR window resize", function()
            local x, y = cursor()
            F:SetSize(math.max(S.MIN_W, math.min(S.MAX_W, sw + (x - sx))), math.max(S.MIN_H, math.min(S.MAX_H, sh + (sy - y))))
        end))
    end)
    local function stop(self)
        if not sx then return end
        self:SetScript("OnUpdate", nil)
        sx, sy = nil, nil
        local st = place()
        st.w, st.h = math.floor(F:GetWidth() + 0.5), math.floor(F:GetHeight() + 0.5)
        local left, top = F:GetLeft(), F:GetTop()
        if left and top then
            F:ClearAllPoints()
            F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top - (UIParent:GetHeight() or 0))
        end
        W.SaveWindowPlace(F, st)
        refresh()
    end
    g:SetScript("OnMouseUp", stop)
    g:SetScript("OnHide", stop)
    W.Tooltip(g, L["Größe ändern"], L["Ziehen ändert die Größe des Fensters."])
    F.grip = g
end

local function build()
    F = W.Window("AmisiaSRRoundFrame", S.W, S.H, { title = L["SR-Fenster"], strata = "HIGH", onShow = refresh, resize = false,
        onDragStop = function(f) W.SaveWindowPlace(f, place()) end })
    local st = place()
    F:SetSize(st.w or S.W, st.h or S.H)
    W.PlaceWindow(F, st, "CENTER", UIParent, "CENTER", 0, 40)
    -- F-323: folds to a small bar as the main window
    F.mini = W.MiniBar(F, "AmisiaSRMiniBar", { title = L["SR-Fenster"], width = S.MINI_W, closeTip = L["Schließt die Leiste; die Seite Soft-Reserves öffnet das Fenster wieder."],
        back = function(right, top)
            if right and top then
                F:ClearAllPoints()
                F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", right - F:GetWidth(), top - (UIParent:GetHeight() or 0))
                W.SaveWindowPlace(F, place())
            end
            RW.Show()
        end })
    F.minBtn = W.MinButton(F, function()
        F.mini:Fold()
        refresh()
    end)
    F:HookScript("OnShow", function() F.mini:Hide() end)
    local pad = T.WINDOW_PAD
    -- the actions as framed links; "Raider" filled while its list shows
    F.raiders = W.FramedLink(F, L["Raider"], function()
        chosen = chosen.kind == "raiders" and { kind = "mine" } or { kind = "raiders" }
        refresh()
    end)
    F.raiders:SetPoint("TOPRIGHT", -pad, S.STATE_Y + S.RAIDERS_DY)
    W.Tooltip(F.raiders, L["Raider"], L["Alle in der Gruppe oder im Raid: wer seine SRs schon gemacht hat, wer erst einen Teil und wer noch nichts."])
    F.state = W.Text(F, T.FONT.text)
    F.state:SetPoint("TOPLEFT", pad, S.STATE_Y)
    F.state:SetPoint("RIGHT", F.raiders, "LEFT", -T.CHIP_GAP, 0)

    F.search = W.SearchBox(F, S.LEFT_W, function(text)
        search = (text or ""):match("^%s*(.-)%s*$")
        if search ~= "" then chosen = { kind = "search" } end
        refresh()
    end)
    F.search:SetPoint("TOPLEFT", pad, S.SEARCH_Y)
    -- F-389: the own class's icon switches the filter to it and off again with one click; the link beside it picks any class
    F.own = CreateFrame("Button", nil, F)
    F.own:SetSize(T.BUTTON_H, T.BUTTON_H)
    F.own:SetPoint("TOPLEFT", S.ITEM_X, S.FILTER_Y)
    F.own.tex = F.own:CreateTexture(nil, "ARTWORK")
    F.own.tex:SetAllPoints()
    F.own.edges = W.Border(F.own, 1, 1, 1, 1)
    F.own:SetScript("OnClick", function() setClass(not onlyClass and ownClass() or nil) end)
    W.Tooltip(F.own, L["Klasse"], function()
        return onlyClass and L["Klick: wieder alle Klassen."] or L["Klick: was für deine Klasse ist, nach oben, der Rest abgedunkelt. Amisia merkt es sich."]
    end)
    if AmisiaDB.settings and AmisiaDB.settings.srOwnClass == true then onlyClass = onlyClass or ownClass() end
    F.filter = W.FramedLink(F, filterText(), filterMenu)
    F.filter:SetPoint("LEFT", F.own, "RIGHT", T.CHIP_GAP, 0)
    W.Tooltip(F.filter, L["Klasse"], L["Was die Klasse tragen und brauchen kann, steht oben, dazu ihre Set-Marken. Der Rest steht abgedunkelt darunter und bleibt reservierbar. Rezepte und Anderes sind für alle."])

    F.best = W.FramedLink(F, L["Beste Upgrades"], function() setBest(chosen.kind ~= "best") end)
    W.Tooltip(F.best, L["Beste Upgrades"], function()
        local v = R.View()
        local res = v and bestOf(v)
        local text = L["Die Items dieses Raids, die dir am meisten bringen, verglichen mit dem, was du trägst, in den Taschen und auf der Bank hast. Oben stehen so viele, wie du SRs hast. Reservieren musst du selbst."]
        if not res then return text end
        local basis = res.sim and L["Werte: Simulation WoWSims."] or L["Werte: Amisias Gewichtung für Raids, WoWSims hat keine für die Spezialisierung."]
        if res.sets then basis = basis .. " " .. L["Im selben Platz geht die BiS-Liste von WoWSims vor."] end
        return text .. "\n\n" .. L["Gerechnet für: %s"]:format(res.who) .. "\n" .. basis
    end)
    if ns.RaidBest and AmisiaDB.settings and AmisiaDB.settings.srBest == true then chosen = { kind = "best" } end

    F.cats = W.List(F, S.CAT_ROWS, S.CAT_ROW_H, buildCat, fillCat)
    F.cats:SetPoint("TOPLEFT", pad, S.CAT_Y)
    F.cats:SetWidth(S.LEFT_W - T.SCROLL_ROOM)

    F.items = W.List(F, S.ITEM_ROWS, S.ITEM_ROW_H, buildItem, fillItem)
    F.items:SetPoint("TOPLEFT", S.ITEM_X, S.ITEM_Y)
    F.items:SetPoint("TOPRIGHT", -(pad + T.SCROLL_ROOM), S.ITEM_Y)
    F.empty = W.Text(F, T.FONT.text, nil, true)
    F.empty:SetPoint("TOPLEFT", S.ITEM_X + 8, S.ITEM_Y - 12)
    F.empty:SetPoint("RIGHT", -(pad + T.SCROLL_ROOM), 0)

    -- F-360: said beforehand to the raiders of a round opened again
    F.hint = W.Text(F, T.FONT.hint)
    F.hint:SetPoint("BOTTOMLEFT", pad, S.HINT_LINE_Y)
    F.result = W.Text(F, T.FONT.text, nil, true)
    F.result:SetPoint("BOTTOMLEFT", pad, S.RESULT_Y)
    F.result:SetPoint("RIGHT", -pad, 0)
    F.result:SetHeight(S.TEXT_H)
    F.result:SetJustifyV("TOP")

    F.start = W.Button(F, L["SR-Runde starten"], 130, function() RW.ShowStart() end)
    F.close = W.Button(F, L["SRs schließen"], 110, function()
        -- reservations of players no longer in the raid: asked to go first
        local gone, n = R.Absent()
        if n > 0 then
            W.Confirm(L["SRs schließen"], L["%d Reservierungen von Spielern, die nicht mehr im Raid sind (%s). Entfernen?"]
                :format(n, table.concat(gone, ", ")), L["Entfernen und schließen"], function()
                    R.RemoveAbsent()
                    R.Close()
                end, function() R.Close() end, L["Behalten und schließen"])
        else
            R.Close()
        end
    end)
    -- F-360: for whom; only the click on an entry opens the round
    F.reopen = W.Button(F, L["SRs wieder öffnen"], 110, function(self)
        W.Menu(self, {
            { L["Für wen wieder öffnen?"], head = true },
            { L["Nur Nachzügler"], function() R.Reopen(true) end,
              tip = L["Wer schon reserviert hat, kann nichts mehr ändern. Neue Raider und alle ohne Reservierung können noch."] },
            { L["Alle"], function() R.Reopen() end,
              tip = L["Jeder kann ändern. Tauscht jemand, der schon reserviert hatte, zeigt Amisia es dir."] },
        })
    end)
    -- a wrong raid chosen: the round goes, the list before comes back, the start window opens again
    F.cancel = W.FramedLink(F, L["Abbrechen##SR"], function()
        local v = R.View()
        local function go()
            R.Cancel()
            RW.ShowStart()
        end
        if v and (v.count or 0) > 0 then
            W.Confirm(L["SR-Runde abbrechen"], L["Die Runde abbrechen? Die %d Reservierungen dieser Runde gehen verloren (eine behaltene Liste bleibt mit ihnen)."]:format(v.count),
                L["Abbrechen##SR"], go, nil, L["Weiter##SR"])
        else
            go()
        end
    end)
    -- red as "SRs schließen": ending is a step of its own, not a side link
    F.finish = W.Button(F, L["Beenden##SR"], 110, function()
        W.Confirm(L["SR-Runde beenden"], L["Die Runde beenden? Die Liste bleibt als Soft-Reserve-Liste, die Raider können nichts mehr ändern."],
            L["Beenden##SR"], function() R.Finish() end)
    end)
    F.none = W.FramedLink(F, L["Ich will nichts reservieren"], function()
        local ok, why = R.Request("n", 0)
        if ok == nil then showResult(RED .. (why or "") .. "|r") end
    end)
    -- the loot lead's own items of the round (F-311): a window to add and remove them, the raid sees them at once
    F.extra = W.FramedLink(F, L["Eigene Items"], function()
        local v = R.View()
        if not (v and v.host) then return end
        RW.PickExtra(v.key, v.extra, function(ids)
            R.SetExtra(ids)
            RW.SaveExtra(v.key, ids)
        end)
    end)
    W.Tooltip(F.extra, L["Eigene Items"], L["Items, die Amisia für diesen Raid nicht kennt (z. B. neue Rezepte): hineinziehen oder verlinken. Alle Raider sehen sie unter \"Eigene Items\"."])
    -- F-317: the round to another who may run one (RW.HandoverMenu)
    F.give = W.FramedLink(F, L["Übergeben..."], function(self)
        W.Menu(self, RW.HandoverMenu(), { width = S.GIVE_W })
    end)
    W.Tooltip(F.give, L["Übergeben..."], L["Gibt die Runde an einen anderen, der sie weiterführt (er bestätigt). Danach nimmt er die SRs an, schließt und beendet sie."])
    -- F-428: only while the round's host is offline or out of the group
    F.take = W.FramedLink(F, L["Runde übernehmen"], function() RW.AskTakeLost() end)
    W.Tooltip(F.take, L["Runde übernehmen"], L["Die Lootleitung ist offline oder hat die Gruppe verlassen: du führst ihre SR-Runde mit allen Reservierungen weiter."])
    for _, b in ipairs({ F.take, F.start, F.give, F.extra, F.cancel, F.close, F.reopen, F.none }) do W.FitChip(b, S.BUTTON_MIN) end
    W.FitChip(F.finish, 110)
    W.Tooltip(F.cancel, L["Abbrechen##SR"], L["Falscher Raid? Bricht die Runde ab, die Liste davor kommt zurück, und das Startfenster geht wieder auf."])
    W.Tooltip(F.close, L["SRs schließen"], L["Keine Änderungen mehr. Die Raider sehen \"Geschlossen\"; im Raidchat steht, wie viele reserviert haben."])
    W.Tooltip(F.finish, L["Beenden##SR"], L["Beendet die Runde: die Fenster der Raider gehen zu, die Liste bleibt die Soft-Reserve-Liste."])
    W.Tooltip(F.none, L["Ich will nichts reservieren"], L["Sagt der Lootleitung, dass du nichts willst: du stehst dann nicht unter \"Im Raid ohne Reserve\"."])
    F:SetScript("OnSizeChanged", function() RW.Fit() end)
    buildGrip()
    RW.Fit()
    -- the time left ticks while the window is open
    local since = 0
    F:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate SR window", function(_, elapsed)
        since = since + (elapsed or 0)
        if since >= 5 then since = 0; refresh() end
    end))
    RW.F = F
end

-- The menu "Übergeben...": who of the group or raid can take the round (class colour, why: raid leader, master looter, officer), then in grey who might but has no or an old Amisia.
local ROLE = { leader = L["Raidleiter"], master = L["Plündermeister"], officer = L["Offizier"] }
-- F-360: swaps not decided yet stay behind; the question before a handover says so ("": none).
local function openChanges()
    local open = ns.SRWatch and #ns.SRWatch.Rows() or 0
    return open > 0 and "\n" .. L["Noch nicht entschiedene SR-Änderungen: %d. Sie gelten danach."]:format(open) or ""
end

function RW.HandoverMenu()
    local entries = { { ns.HomeRaid() and L["Aus dem Raid kann übernehmen:"] or L["Aus der Gruppe kann übernehmen:"], head = true } }
    local others, n = {}, 0
    for _, e in ipairs(R.HandoverList()) do
        if e.ok then
            n = n + 1
            entries[#entries + 1] = { ns.ClassColored(e.name, e.class) .. GREY .. " · " .. ROLE[e.role] .. "|r", function()
                local function go()
                    local ok, why = R.Handover(e.name)
                    if not ok and why then showResult(RED .. why .. "|r") end
                    RW.Refresh()
                end
                local open = openChanges()
                if open == "" then return go() end
                W.Confirm(L["SR-Runde übergeben"], L["Die SR-Runde an %s übergeben?"]:format(e.name) .. open, L["Übergeben"], go)
            end }
        elseif #others < S.GIVE_OTHERS then
            others[#others + 1] = { e.name .. " · " .. ROLE[e.role] .. " · "
                .. (e.v and L["Amisia zu alt (%s)"]:format(e.v) or L["kein Amisia"]) }
        end
    end
    if n == 0 then
        entries[#entries + 1] = { L["gerade niemand"] }
        if #others == 0 then entries[#entries + 1] = { L["Nötig: Offizier, Raidleiter oder Plündermeister mit aktuellem Amisia."] } end
    end
    for _, x in ipairs(others) do entries[#entries + 1] = x end
    return entries
end

-- F-317: the question when a new leader also leads the loot, and the one to the new host.
function RW.AskHandover(name)
    local text = L["%s führt jetzt die Gruppe und den Loot. Die SR-Runde an %s übergeben?"]:format(name, name)
    W.Confirm(L["SR-Runde übergeben"], text .. openChanges(),
        L["Übergeben"], function()
            local ok, why = R.Handover(name)
            if not ok and why then ns.msg(why) end
        end, nil, L["Behalten"])
end

-- F-318: the own round still runs after a login outside a group.
function RW.AskFinishOld(round)
    W.Confirm(L["SR-Runde läuft noch"], L["Deine SR-Runde (%s, gestartet %s) läuft noch. Beenden? Ihre Liste kommt dann zu den alten Raids."]
        :format(R.RaidName(round.key), date("%d.%m. %H:%M", round.id)), L["Beenden##SR"], function()
            R.Finish()
            local sr = AmisiaDB and AmisiaDB.softres
            if sr and sr.used and not ns.HomeGroup() and ns.SoftResArchive then ns.SoftResArchive() end
        end, nil, L["Weiterlaufen lassen"])
end

-- A list of his own is replaced by the round he takes: the question says so ("": none).
local function ownListGoes()
    local sr = AmisiaDB.softres
    local own = sr and not sr.from and tonumber(sr.count) or 0
    return own > 0 and "\n" .. L["Deine geladene Liste (%d Reservierungen) wird dabei ersetzt."]:format(own) or ""
end

-- F-428: the host is gone; what this client heard of his round is what goes on.
function RW.AskTakeLost()
    local lost = R.Lost()
    if not lost or lost.busy then return end
    local text = (lost.why == "left" and L["%s hat die Gruppe verlassen. Die SR-Runde (%s, %d Reservierungen) übernehmen?"]
        or L["%s ist offline. Die SR-Runde (%s, %d Reservierungen) übernehmen?"]):format(lost.hostName, R.RaidName(lost.key), lost.known)
    if lost.known < lost.count then
        text = text .. "\n" .. L["Bei dir sind nur %d von %d Reservierungen angekommen, der Rest fehlt danach."]:format(lost.known, lost.count)
    end
    W.Confirm(L["SR-Runde übernehmen"], text .. ownListGoes(), L["Übernehmen"], function()
        local ok, why = R.TakeOver()
        if ok then RW.Show() elseif why then ns.msg(why) end
    end)
end

function RW.AskTakeover(t)
    local text = L["%s übergibt dir die SR-Runde (%s, %d Reservierungen). Übernehmen?"]:format(t.fromName or "?", R.RaidName(t.key), t.count or 0)
        .. ownListGoes()
    W.Confirm(L["SR-Runde übernehmen"], text, L["Übernehmen"], function()
            local ok, why = R.AcceptHandover()
            if ok then RW.Show() elseif why then ns.msg(why) end
        end, function() if R.Taking() == t then R.DeclineHandover() end end, L["Ablehnen"])
end

function RW.Show()
    if not F then build() end
    F:Show()
    refresh()
end

function RW.Toggle()
    if not F then build() end
    if F.mini:IsShown() then F.mini:Open() elseif F:IsShown() then F:Hide() else RW.Show() end
end

function RW.Shown() return F ~= nil and F:IsShown() end

-- A link shift-clicked into the chat lands in the search while it has the focus.
local function onInsertLink(link)
    -- the box of "Eigene Items" (F-311): the link goes into the list at once
    if xF and xF:IsShown() and xF.box:HasFocus() and ns.ItemID(link) then
        xF.box:SetText("")
        xAdd(ns.ItemID(link))
        return
    end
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

-- item names arrive later: the open window shows them, once per burst
local function onItemNames(isShown, fill)
    local due = false
    ns.OnEvent("GET_ITEM_INFO_RECEIVED", function()
        if due or not isShown() then return end
        due = true
        C_Timer.After(0.5, function()
            due = false
            fill()
        end)
    end)
end
onItemNames(RW.Shown, refresh)

-- The window "Hard-Reserves wählen" (AmisiaSRHardPicker): the raid's bosses, trash and recipes left, items with a chip "HR" right;
-- "Fertig" keeps the choice for the start window and this raid (settings.srHard[raid key] = { item ids }).
local pickF
local pick = { key = nil, sel = {}, chosen = 1, onDone = nil }

local function savedHard(key)
    AmisiaDB.settings = AmisiaDB.settings or {}
    local all = AmisiaDB.settings.srHard
    if type(all) ~= "table" then all = {}; AmisiaDB.settings.srHard = all end
    local set = {}
    for _, id in ipairs(type(all[key]) == "table" and all[key] or {}) do
        id = tonumber(id)
        if id and id >= 1 and id <= 9999999 then set[id] = true end
    end
    return set
end

local function pickGroups()
    local loot = R.Loot(pick.key)
    local out = {}
    for _, b in ipairs(loot.bosses) do out[#out + 1] = { label = bossLabel(b), items = b.items } end
    if #loot.trash > 0 then out[#out + 1] = { label = L["Trash##SR"], items = loot.trash } end
    for _, g in ipairs(loot.recipes) do out[#out + 1] = { label = L["Rezepte"] .. ": " .. g.name, items = g.items } end
    return out
end

local function pickRefresh()
    if not pickF or not pickF:IsShown() then return end
    local groups = pickGroups()
    if not groups[pick.chosen] then pick.chosen = 1 end
    local cats = {}
    for i, g in ipairs(groups) do
        local n = 0
        for _, id in ipairs(g.items) do if pick.sel[id] then n = n + 1 end end
        cats[i] = { i = i, label = g.label, count = n, total = #g.items }
    end
    pickF.cats:SetItems(cats)
    local rows = {}
    for _, id in ipairs(groups[pick.chosen] and groups[pick.chosen].items or {}) do rows[#rows + 1] = { id = id } end
    pickF.items:SetItems(rows)
    pickF.state:SetText(T.GOLD_TEXT .. R.RaidName(pick.key) .. "|r · " .. L["%d Hard-Reserves gewählt"]:format(ns.Count(pick.sel)))
end

local function buildPick()
    pickF = W.Window("AmisiaSRHardPicker", S.PICK_W, S.PICK_H, { title = L["Hard-Reserves wählen"], strata = "DIALOG", onShow = pickRefresh,
        resize = { minW = S.MIN_W, minH = S.MIN_H, maxW = S.MAX_W, maxH = S.MAX_H, fit = function(f, _, h)
            f.cats:Fit(math.floor((h + S.SEARCH_Y - S.PICK_BOTTOM) / S.CAT_ROW_H))
            f.items:Fit(math.floor((h + S.SEARCH_Y - S.PICK_BOTTOM) / S.ITEM_ROW_H))
        end } })
    pickF:SetPoint("CENTER", 0, 40)
    local pad = T.WINDOW_PAD
    pickF.state = W.Text(pickF, T.FONT.text)
    pickF.state:SetPoint("TOPLEFT", pad, S.STATE_Y)
    pickF.state:SetPoint("RIGHT", -pad, 0)
    pickF.cats = W.List(pickF, S.PICK_ROWS, S.CAT_ROW_H, function(r)
        r.sel = W.SelectBar(r)
        r.label = W.Text(r, T.FONT.body, S.LEFT_W - 2 * S.CAT_PAD - 40)
        r.label:SetPoint("LEFT", S.CAT_PAD, 0)
        r.count = W.Text(r, T.FONT.text, 40)
        r.count:SetPoint("RIGHT", -S.CAT_PAD, 0)
        r.count:SetJustifyH("RIGHT")
        r:SetScript("OnClick", function(self)
            if self.item then pick.chosen = self.item.i; pickRefresh() end
        end)
    end, function(r, e)
        r.label:SetText(e.label)
        r.count:SetText(e.count > 0 and (RED .. e.count .. "|r") or (GREY .. e.total .. "|r"))
        r.sel:SetShown(e.i == pick.chosen)
    end)
    pickF.cats:SetPoint("TOPLEFT", pad, S.SEARCH_Y)
    pickF.cats:SetWidth(S.LEFT_W - T.SCROLL_ROOM)
    pickF.items = W.List(pickF, S.PICK_ITEM_ROWS, S.ITEM_ROW_H, function(r)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(S.ICON, S.ICON)
        r.icon:SetPoint("LEFT", S.ICON_X, 0)
        r.name = W.Text(r, T.FONT.body)
        r.name:SetPoint("LEFT", S.NAME_X, 0)
        r.name:SetPoint("RIGHT", -(S.HR_W + 8), 0)
        r.hr = W.Chip(r, L["HR##Markierung"], S.HR_W, function(self)
            local e = self:GetParent().item
            if not e then return end
            pick.sel[e.id] = (not pick.sel[e.id]) or nil
            pickRefresh()
        end)
        r.hr:SetPoint("RIGHT", -4, 0)
        r:SetScript("OnEnter", function(self)
            if not self.item then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(W.ItemLink(self.item.id))
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end, function(r, e)
        r.icon:SetTexture(W.ItemTexture(e.id))
        r.name:SetText(W.ItemText(e.id))
        r.hr:SetOn(pick.sel[e.id] == true)
        r.hr.label:SetText(pick.sel[e.id] and L["HR##Markierung"] or L["HR setzen"])
    end)
    pickF.items:SetPoint("TOPLEFT", S.ITEM_X, S.SEARCH_Y)
    pickF.items:SetPoint("TOPRIGHT", -(pad + T.SCROLL_ROOM), S.SEARCH_Y)
    local done = W.Button(pickF, L["Fertig"], 110, function()
        AmisiaDB.settings.srHard[pick.key] = ns.SortedKeys(pick.sel)
        pickF:Hide()
        if pick.onDone then pick.onDone() end
    end)
    done:SetPoint("BOTTOMRIGHT", -pad, S.BUTTON_Y)
    pickF.done = done
    local none = W.FramedLink(pickF, L["Keine##HR"], function()
        pick.sel = {}
        pickRefresh()
    end)
    W.FitChip(none, S.BUTTON_MIN)
    none:SetPoint("RIGHT", done, "LEFT", -T.CHIP_GAP, 0)
    pickF.none = none
    onItemNames(function() return pickF:IsShown() end, pickRefresh)
end

-- Opens the choice of hard reserves for the raid key; onDone after "Fertig".
function RW.PickHard(key, onDone)
    if not pickF then buildPick() end
    pick.key, pick.sel, pick.chosen, pick.onDone = key, savedHard(key), 1, onDone
    pickF:Show()
    pickRefresh()
end

-- The window "Eigene Items" (AmisiaSRExtraPicker, F-311): the loot lead's own items of a raid, for what Amisia's data lacks.
-- An item comes in by drag, link (shift-click while the box has the focus) or typed id; "Fertig" hands the list to onDone;
-- kept in settings.srExtra[raid key] = { item ids }.
local xpick = { key = nil, ids = {}, onDone = nil }
local EXTRA_MAX = 60

function RW.SavedExtra(key)
    AmisiaDB.settings = AmisiaDB.settings or {}
    local all = AmisiaDB.settings.srExtra
    if type(all) ~= "table" then all = {}; AmisiaDB.settings.srExtra = all end
    local out, seen = {}, {}
    for _, id in ipairs(type(all[key]) == "table" and all[key] or {}) do
        id = tonumber(id)
        if id and id >= 1 and id <= 9999999 and id % 1 == 0 and not seen[id] and #out < EXTRA_MAX then
            seen[id] = true
            out[#out + 1] = id
        end
    end
    return out
end

function RW.SaveExtra(key, ids)
    if not key then return end
    RW.SavedExtra(key)
    local out = {}
    for _, id in ipairs(ids or {}) do out[#out + 1] = id end
    AmisiaDB.settings.srExtra[key] = #out > 0 and out or nil
end

local function xRefresh()
    if not xF or not xF:IsShown() then return end
    local rows = {}
    for _, id in ipairs(xpick.ids) do rows[#rows + 1] = { id = id } end
    xF.items:SetItems(rows)
    xF.state:SetText(T.GOLD_TEXT .. R.RaidName(xpick.key) .. "|r · " .. L["%d Items##SR"]:format(#xpick.ids))
    xF.empty:SetShown(#rows == 0)
end

-- The item id of what the box holds: a link, an id, or the name of an item the client knows. nil when none.
local function readItem(text)
    text = (text or ""):match("^%s*(.-)%s*$")
    if text == "" then return nil end
    local id = ns.ItemID(text) or tonumber(text)
    if not id and C_Item and C_Item.GetItemInfoInstant then
        local ok, got = pcall(C_Item.GetItemInfoInstant, text)
        id = ok and tonumber(ns.Plain(got)) or nil
    end
    return id
end

-- Adds item id to the list; a line under the box says what happened.
xAdd = function(id)
    if not id or id < 1 or id > 9999999 or id % 1 ~= 0 or not R.Allowed(xpick.key, id) then
        xF.note:SetText(RED .. L["Kein Item: einen Item-Link, eine Item-ID oder ein Item aus den Taschen."] .. "|r")
        return
    end
    for _, x in ipairs(xpick.ids) do
        if x == id then
            xF.note:SetText(ORANGE .. L["%s steht schon in der Liste."]:format(W.ItemText(id)) .. "|r")
            return
        end
    end
    if #xpick.ids >= EXTRA_MAX then
        xF.note:SetText(RED .. L["Höchstens %d eigene Items."]:format(EXTRA_MAX) .. "|r")
        return
    end
    xpick.ids[#xpick.ids + 1] = id
    xF.note:SetText(GREEN .. L["%s hinzugefügt."]:format(W.ItemText(id)) .. "|r")
    xRefresh()
end

-- An item dropped on the window (bags, a link's icon, the loot window) goes into the list.
local function xDrop()
    local kind, id = GetCursorInfo()
    if kind ~= "item" then return end
    id = tonumber(ns.Plain(id))
    ClearCursor()
    xAdd(id)
end
local function xTakesDrops(f)
    f:SetScript("OnReceiveDrag", xDrop)
    if f.HookScript then
        f:HookScript("OnMouseUp", function() if GetCursorInfo() == "item" then xDrop() end end)
    end
end

local function buildExtra()
    xF = W.Window("AmisiaSRExtraPicker", S.XPICK_W, S.XPICK_H, { title = L["Eigene Items"], strata = "DIALOG", onShow = xRefresh,
        resize = { minW = S.XPICK_W, minH = S.MIN_H, maxW = S.MAX_W, maxH = S.MAX_H, fit = function(f, _, h)
            f.items:Fit(math.floor((h + S.XLIST_Y - S.XPICK_BOTTOM) / S.ITEM_ROW_H))
        end } })
    xF:SetPoint("CENTER", 0, 40)
    local pad = T.WINDOW_PAD
    xF.box = W.LineEdit(xF, S.ADD_BOX, function(text)
        if text:match("^%s*$") then return end
        xAdd(readItem(text))
        xF.box:SetText("")
    end)
    xF.box:SetPoint("TOPLEFT", pad, S.ADD_Y)
    xF.add = W.FramedLink(xF, L["Hinzufügen"], function()
        local text = xF.box:GetText()
        xAdd(readItem(text))
        xF.box:SetText("")
        xF.box:ClearFocus()
    end)
    W.FitChip(xF.add, S.BUTTON_MIN)
    xF.add:SetPoint("LEFT", xF.box, "RIGHT", T.CHIP_GAP, 0)
    xF.note = W.Text(xF, T.FONT.text)
    xF.note:SetPoint("TOPLEFT", pad, S.HINT_Y)
    xF.note:SetPoint("RIGHT", -pad, 0)
    xF.state = W.Text(xF, T.FONT.text)
    xF.state:SetPoint("BOTTOMLEFT", pad, S.BUTTON_Y + 6)
    xF.items = W.List(xF, S.XPICK_ROWS, S.ITEM_ROW_H, function(r)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(S.ICON, S.ICON)
        r.icon:SetPoint("LEFT", S.ICON_X, 0)
        r.name = W.Text(r, T.FONT.body)
        r.name:SetPoint("LEFT", S.NAME_X, 0)
        r.name:SetPoint("RIGHT", -(S.REMOVE_W + 8), 0)
        r.remove = W.FramedLink(r, L["Entfernen"], function(self)
            local e = self:GetParent().item
            if not e then return end
            for i, id in ipairs(xpick.ids) do
                if id == e.id then table.remove(xpick.ids, i) break end
            end
            xF.note:SetText("")
            xRefresh()
        end)
        r.remove:SetPoint("RIGHT", -4, 0)
        r:SetScript("OnEnter", function(self)
            if not self.item then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(W.ItemLink(self.item.id))
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        xTakesDrops(r)
    end, function(r, e)
        r.icon:SetTexture(W.ItemTexture(e.id))
        r.name:SetText(W.ItemText(e.id))
    end)
    xF.items:SetPoint("TOPLEFT", pad, S.XLIST_Y)
    xF.items:SetPoint("TOPRIGHT", -(pad + T.SCROLL_ROOM), S.XLIST_Y)
    xF.empty = W.Text(xF, T.FONT.text, nil, true)
    xF.empty:SetPoint("TOPLEFT", pad + 8, S.XLIST_Y - 12)
    xF.empty:SetPoint("RIGHT", -pad, 0)
    xF.empty:SetText(GREY .. L["Noch keine eigenen Items. Ein Item hierher ziehen, verlinken (Shift-Klick bei aktivem Feld) oder seine ID eingeben."] .. "|r")
    local done = W.Button(xF, L["Fertig"], 110, function()
        local ids = {}
        for _, id in ipairs(xpick.ids) do ids[#ids + 1] = id end
        xF:Hide()
        if xpick.onDone then xpick.onDone(ids) end
    end)
    done:SetPoint("BOTTOMRIGHT", -pad, S.BUTTON_Y)
    xF.done = done
    xTakesDrops(xF)
    onItemNames(function() return xF:IsShown() end, xRefresh)
end

-- Opens the own items of the raid key (ids: the list to start from); onDone(ids) after "Fertig".
function RW.PickExtra(key, ids, onDone)
    if not xF then buildExtra() end
    xpick.key, xpick.onDone = key, onDone
    xpick.ids = {}
    for _, id in ipairs(ids or {}) do xpick.ids[#xpick.ids + 1] = id end
    xF.note:SetText("")
    xF.box:SetText("")
    xF:Show()
    xRefresh()
end

-- The window "SR-Runde starten"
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
    startF.raid = W.Choice(startF, S.FIELD_W, function() RW.StartHardText() end)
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
    -- the hard reserves of the chosen raid (kept per raid): nobody reserves them
    startF.hard = W.FramedLink(startF, "", function()
        if not startF.raid.current then return end
        RW.PickHard(startF.raid.current, function() RW.StartHardText() end)
    end)
    startRow(6, L["Hard-Reserves"], startF.hard)
    W.Tooltip(startF.hard, L["Hard-Reserves"], L["Items dieses Raids, die niemand reservieren kann (z. B. für die Gilde). Amisia merkt sie sich je Raid."])
    -- the loot lead's own items of the chosen raid (F-311, kept per raid): everyone sees them under "Eigene Items"
    startF.extra = W.FramedLink(startF, "", function()
        local key = startF.raid.current
        if not key then return end
        RW.PickExtra(key, RW.SavedExtra(key), function(ids)
            RW.SaveExtra(key, ids)
            RW.StartHardText()
        end)
    end)
    startRow(7, L["Eigene Items"], startF.extra)
    W.Tooltip(startF.extra, L["Eigene Items"], L["Items, die Amisia für diesen Raid nicht kennt (z. B. neue Rezepte): hineinziehen oder verlinken. Amisia merkt sie sich je Raid."])
    startF.keep = W.Toggle(startF)
    startF.keepLabel = startRow(8, L["Geladene Liste behalten"], startF.keep)
    W.Tooltip(startF.keep, L["Geladene Liste behalten"], L["An: die Runde schreibt in die geladene Liste (z. B. einen softres.it-Import). Aus: die Runde beginnt mit einer leeren Liste."])
    startF.result = W.Text(startF, T.FONT.text, S.START_W - 2 * T.WINDOW_PAD, true)
    startF.result:SetPoint("BOTTOMLEFT", T.WINDOW_PAD, S.RESULT_Y)
    local go = W.Button(startF, L["Starten"], 110, function()
        local ok, why = R.Start({ key = startF.raid.current, max = startF.max.current, dup = startF.dup:GetChecked(),
            hidden = startF.hidden:GetChecked(), minutes = (startF.minutes.current or 0) > 0 and startF.minutes.current or nil,
            keep = startF.keep:IsShown() and startF.keep:GetChecked(),
            hard = ns.SortedKeys(savedHard(startF.raid.current or "")), extra = RW.SavedExtra(startF.raid.current or "") })
        if not ok then startF.result:SetText(RED .. (why or "") .. "|r") return end
        startF:Hide()
        RW.Show()
    end)
    go:SetPoint("BOTTOMRIGHT", -T.WINDOW_PAD, S.BUTTON_Y)
    startF.go = go
end

-- The start window's line of hard reserves: "keine" or "3 Items" for the chosen raid.
function RW.StartHardText()
    if not startF then return end
    local n = startF.raid.current and ns.Count(savedHard(startF.raid.current)) or 0
    startF.hard:SetText(n > 0 and L["%d Items · ändern"]:format(n) or L["keine · auswählen"])
    W.FitChip(startF.hard, S.BUTTON_MIN)
    local x = startF.raid.current and #RW.SavedExtra(startF.raid.current) or 0
    startF.extra:SetText(x > 0 and L["%d Items · ändern"]:format(x) or L["keine · hinzufügen"])
    W.FitChip(startF.extra, S.BUTTON_MIN)
end

function RW.ShowStart()
    if not R.CanHost() then
        ns.msg(L["Eine SR-Runde starten Offiziere oder die Leitung, in einer eigenen Gruppe oder einem Raid."])
        return
    end
    if R.OtherHost() then
        ns.msg(L["Die SR-Runde von %s läuft noch. Eine neue startet erst, wenn sie beendet ist."]:format(R.OtherHost()))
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
    RW.StartHardText()
    startF.result:SetText("")
    startF:Show()
end
end)
