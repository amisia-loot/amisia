-- Übersicht (tab Charaktere, key "characters", F-292, D-219): one row per own character (Gear/Chars.lua) with its class
-- icon, name, last login and place, level, rest, item level, gold, free bag places, durability, professions and marks
-- (a raid ID, a ready cooldown, mail that expires soon). A click on a head sorts, a click on a row opens the character's
-- details (a view of this page: facts, professions, IDs, cooldowns, mail, worn gear), a right click the menu: pin on top,
-- hide, forget. Also the card "Charaktere" on the overview of the tab Raid and /amisia charaktere.
-- Page state (no settings): settings.window.chars = { sort, desc, pin = name, hidden = the hidden ones shown, who, place,
-- search = the page Gegenstände }.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C = ns.Chars
local S = T.CHARS
local GREY, RED, GREEN, ORANGE = T.GREY, T.RED, T.GREEN, T.ORANGE
local NONE = GREY .. "-|r"

local SORTS = { name = true, last = true, level = true, rest = true, il = true, gold = true, free = true, dur = true }
local DOWN = { last = true, level = true, rest = true, il = true, gold = true, free = true }   -- the most first
local RED_ICON = { 1, 0.45, 0.4 }

local page
local chosen   -- the character whose details show (nil: the list)
local missing = false   -- the details' items without a name at the last look

local function state()
    local s = AmisiaDB and AmisiaDB.settings
    if type(s) ~= "table" then return {} end
    s.window = type(s.window) == "table" and s.window or {}
    local d = type(s.window.chars) == "table" and s.window.chars or {}
    s.window.chars = d
    if not SORTS[d.sort] then d.sort, d.desc = nil, nil end
    d.desc = d.desc == true or nil
    d.hidden = d.hidden == true or nil
    if type(d.pin) ~= "string" then d.pin = nil end
    return d
end
C.PageState = state

---------------------------------------------------------------------------
-- Texts of a row
---------------------------------------------------------------------------
local function className(c)
    local names = _G.LOCALIZED_CLASS_NAMES_MALE
    return c and ((type(names) == "table" and names[c]) or (ns.Gear and ns.Gear.CLASS_NAMES and ns.Gear.CLASS_NAMES[c]) or c) or nil
end

local function xpPercent(r)
    local e = r.e
    if not e or not e.xpMax or e.xpMax <= 0 or (r.level or 0) >= C.MaxLevel() then return nil end
    return math.floor(e.xp / e.xpMax * 100)
end
local function levelText(r)
    if not r.level then return NONE end
    local pct = xpPercent(r)
    return pct and ("%d %s(%d %%)|r"):format(r.level, GREY, pct) or tostring(r.level)
end
-- "etwa 120 %" in the colour of the rested experience; long: "ausgeruht etwa 120 %"
local function restText(r)
    local part, guess = C.Rested(r.name, r.e)
    if not part then return NONE end
    local s = ("%d %%"):format(math.floor(part * 100 + 0.5))
    if guess then s = L["etwa %s"]:format(s) end
    return part > 0 and (S.REST .. s .. "|r") or (GREY .. s .. "|r")
end
local function durText(v)
    if not v then return NONE end
    local s = v .. " %"
    return v < S.LOW and (RED .. s .. "|r") or s
end
-- "heute, Sturmwind"
local function placeText(r)
    local s = r.me and L["jetzt"] or C.SeenText(r.at)
    -- another account's: its name, the place stands in the tooltip and the details
    if r.label then return s .. ", " .. r.label end
    if r.e and r.e.zone then s = s .. ", " .. r.e.zone end
    return s
end

-- The marks of a row: { { key = "lock"/"ready"/"mail", text } }.
local function marksOf(r)
    local out = {}
    if r.ids and #r.ids > 0 then
        local parts = {}
        for _, x in ipairs(r.ids) do parts[#parts + 1] = ns.RaidIDsName(x.m) .. " " .. ns.RaidIDText(x) end
        out[#out + 1] = { key = "lock", text = L["Raid-ID: %s"]:format(table.concat(parts, "; ")) }
    end
    local ready = {}
    for _, l in ipairs(r.cds) do
        if ns.ProfCooldowns.LeftOf(l.at) <= 0 then ready[#ready + 1] = l.label end
    end
    if #ready > 0 then out[#out + 1] = { key = "ready", text = L["Bereit: %s"]:format(table.concat(ready, ", ")) } end
    local n, first = C.MailSoon(r.e)
    if n > 0 then
        out[#out + 1] = { key = "mail", text = n == 1 and L["Post läuft ab: 1 Brief %s"]:format(C.InText(first))
            or L["Post läuft ab: %d Briefe, der erste %s"]:format(n, C.InText(first)) }
    end
    return out
end

-- The two professions of a row (the primary ones first) and all of them, with key, name and symbol.
local PRIMARY = { [171] = 1, [164] = 1, [333] = 1, [202] = 1, [165] = 1, [197] = 1, [182] = 1, [186] = 1, [393] = 1 }
local profKey
local function profsOf(r)
    local Pr = ns.Prof
    if not profKey then
        profKey = {}
        for key, skill in pairs(Pr and Pr.SKILL_LINES or {}) do profKey[skill] = key end
    end
    local out = {}
    for _, p in ipairs(r.profs) do
        local key = profKey[p.skill]
        if key then
            out[#out + 1] = { skill = p.skill, rank = p.rank, max = p.max, name = Pr.NAMES[key] or key, icon = Pr.ICONS[key],
                primary = PRIMARY[p.skill] ~= nil }
        end
    end
    table.sort(out, function(a, b)
        if a.primary ~= b.primary then return a.primary end
        return a.name < b.name
    end)
    return out
end

---------------------------------------------------------------------------
-- The menu, hide and forget
---------------------------------------------------------------------------
local function forget(name)
    W.Confirm(L["Charakter vergessen"], L["%s aus der Liste löschen? Gold, Taschen, Bank und Post, die Amisia sich gemerkt hat, gehen verloren. Mit dem nächsten Login dieses Charakters steht er wieder da."]:format(name),
        L["Vergessen"], function()
            C.Forget(name)
            if state().pin == name then state().pin = nil end
            if chosen == name then chosen = nil end
            ns.Refresh()
        end)
end

local function menuOf(r)
    local st = state()
    local out = { { ns.ClassColored(r.name, r.class), head = true } }
    if st.pin == r.name then
        out[#out + 1] = { L["Nicht mehr oben anheften"], function() st.pin = nil ns.Refresh() end }
    else
        out[#out + 1] = { L["Als Hauptcharakter oben anheften"], function() st.pin = r.name ns.Refresh() end,
            tip = L["Steht dann immer in der ersten Zeile, egal wie die Liste sortiert ist."] }
    end
    -- (a hidden one's count nowhere, the page does not list it)
    if r.e and (r.e.bags or r.e.bank) and not r.hidden then
        out[#out + 1] = { L["Gegenstände zeigen"], function() ns.ShowCharItems("", r.name) end }
    end
    if r.hidden then
        out[#out + 1] = { L["Wieder einblenden##Charakter"], function() C.SetHidden(r.name, false) ns.Refresh() end }
    else
        out[#out + 1] = { L["Ausblenden"], function()
            C.SetHidden(r.name, true)
            if chosen == r.name then chosen = nil end
            ns.Refresh()
        end, tip = L["Der Charakter verschwindet aus Liste, Summen und Tooltips. \"Ausgeblendete zeigen\" über der Liste holt ihn zurück."] }
    end
    if r.account then
        out[#out + 1] = { L["Accounts ..."], function() ns.ShowPage("characcounts") end,
            tip = L["Der Charakter gehört zu %s. Auf der Seite Accounts kannst du ihn abgleichen oder den ganzen Account entfernen."]:format(r.label) }
    elseif not r.me then
        out[#out + 1] = { L["Vergessen ..."], function() forget(r.name) end,
            tip = L["Löscht, was Amisia sich von diesem Charakter gemerkt hat, zum Beispiel nach dem Löschen des Charakters."] }
    end
    return out
end
C.Menu = menuOf

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------
local function value(r, key)
    if key == "last" then return r.me and math.huge or r.at or 0 end
    if key == "level" then return (r.level or 0) + (xpPercent(r) or 0) / 1000 end
    if key == "rest" then return C.Rested(r.name, r.e) or -1 end
    if key == "il" then return r.il or -1 end
    if key == "gold" then return r.e and r.e.money or -1 end
    if key == "free" then return r.e and r.e.free or -1 end
    if key == "dur" then return r.e and r.e.dur or 101 end
    return nil
end

-- The characters in the page's order: the pinned one first, then by the chosen head (level without one), by name last.
local function sorted()
    local st = state()
    local rows, left = C.All(st.hidden)
    local key = st.sort or "level"
    local down = DOWN[key] ~= nil
    if st.desc then down = not down end
    local val = {}
    for _, r in ipairs(rows) do val[r] = value(r, key) end
    table.sort(rows, function(a, b)
        if (a.name == st.pin) ~= (b.name == st.pin) then return a.name == st.pin end
        local x, y = val[a], val[b]
        if x ~= y then
            if down then return x > y end
            return x < y
        end
        local la, lb = a.name:lower(), b.name:lower()
        if key == "name" and down then return la > lb end
        return la < lb
    end)
    return rows, left
end

local function rowTooltip(self)
    local r = self.item
    if not r then return end
    local e = r.e
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
    local about = {}
    if r.level then about[#about + 1] = L["Stufe %d"]:format(r.level) end
    if r.class then about[#about + 1] = className(r.class) end
    if r.guild then about[#about + 1] = "<" .. r.guild .. ">" end
    if #about > 0 then GameTooltip:AddLine(table.concat(about, " "), 0.85, 0.85, 0.85) end
    if r.label then
        GameTooltip:AddDoubleLine("Account", r.label, 1, 0.82, 0, 1, 1, 1)
        if e and e.zone then GameTooltip:AddDoubleLine(L["Ort##Charaktere"], e.zone, 1, 0.82, 0, 1, 1, 1) end
    end
    if not e or not e.bags then
        GameTooltip:AddLine(L["Einmal einloggen, dann kennt Amisia es."], 0.88, 0.64, 0.27, true)
    end
    if e and e.money then GameTooltip:AddDoubleLine("Gold", C.MoneyText(e.money), 1, 0.82, 0, 1, 1, 1) end
    local part, guess = C.Rested(r.name, e)
    if part then
        GameTooltip:AddDoubleLine(L["Ausgeruht"], restText(r), 1, 0.82, 0, 1, 1, 1)
        if guess then
            GameTooltip:AddLine(L["Hochgerechnet seit dem letzten Login; der nächste misst es nach."], 0.6, 0.6, 0.6, true)
        end
    end
    if e and e.slots then GameTooltip:AddDoubleLine(L["Freie Taschenplätze"], L["%d von %d"]:format(e.free or 0, e.slots), 1, 0.82, 0, 1, 1, 1) end
    if e and e.dur then
        GameTooltip:AddDoubleLine(L["Haltbarkeit"], L["%s im Schnitt, niedrigste %s"]:format(durText(e.durAvg), durText(e.dur)), 1, 0.82, 0, 1, 1, 1)
    end
    for _, p in ipairs(profsOf(r)) do
        GameTooltip:AddDoubleLine(("|T%s:14:14|t %s"):format(p.icon, p.name), ("%d/%d"):format(p.rank, p.max), 1, 0.82, 0, 1, 1, 1)
    end
    for _, m in ipairs(marksOf(r)) do GameTooltip:AddLine(m.text, 0.85, 0.85, 0.85, true) end
    GameTooltip:AddLine(L["Klick: Einzelheiten · Rechtsklick: anheften, ausblenden, vergessen"], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function buildRow(row)
    local cols = {}
    for i, c in ipairs(S.COLS) do
        -- the name has two lines, professions and marks are symbols
        cols[i] = { c[1], c[2], c[3], justify = c.justify, cell = not (c[1] == "name" or c[1] == "profs" or c[1] == "marks") }
    end
    W.Cells(row, cols)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(S.ICON, S.ICON)
    row.icon:SetPoint("LEFT", S.ICON_X, 0)
    local nc = S.COLS[1]
    row.name = W.Text(row, T.FONT.body, nc[3])
    row.name:SetPoint("LEFT", nc[2], S.LINE1_Y)
    row.sub = W.Text(row, T.FONT.hint, nc[3])
    row.sub:SetPoint("LEFT", nc[2], S.LINE2_Y)
    local px, mx
    for _, c in ipairs(S.COLS) do
        if c[1] == "profs" then px = c[2] elseif c[1] == "marks" then mx = c[2] end
    end
    row.profs, row.marks = {}, {}
    for i = 1, 2 do
        local p = row:CreateTexture(nil, "ARTWORK")
        p:SetSize(S.PROF, S.PROF)
        p:SetPoint("LEFT", px + (i - 1) * S.PROF_W + (S.PROF_W - S.PROF) / 2, S.PROF_Y)
        p:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        p.rank = W.Text(row, T.FONT.hint, S.PROF_W)
        p.rank:SetPoint("LEFT", px + (i - 1) * S.PROF_W, S.RANK_Y)
        p.rank:SetJustifyH("CENTER")
        row.profs[i] = p
    end
    for i = 1, 3 do
        local m = row:CreateTexture(nil, "ARTWORK")
        m:SetSize(S.MARK, S.MARK)
        m:SetPoint("LEFT", mx + (i - 1) * S.MARK_W, 0)
        row.marks[i] = m
    end
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnEnter", rowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self, button)
        local r = self.item
        if not r then return end
        GameTooltip:Hide()
        if button == "RightButton" then
            W.Menu(self, menuOf(r))
        else
            ns.ShowCharacter(r.name)
        end
    end)
end

local PIN = "|TInterface\\AddOns\\Amisia\\Media\\Icons\\dot:8:8:0:0|t"

local function fillRow(row, r)
    local e = r.e
    W.SetClassIcon(row.icon, r.class)
    row.name:SetText((state().pin == r.name and (PIN .. " ") or "") .. C.NameText(r, true))
    row.sub:SetText(placeText(r))
    row.level:SetText(levelText(r))
    row.rest:SetText(restText(r))
    row.il:SetText(r.il and tostring(r.il) or NONE)
    row.gold:SetText(e and e.money and C.MoneyText(e.money, true) or NONE)
    row.free:SetText(e and e.free and (e.free <= 2 and (ORANGE .. e.free .. "|r") or tostring(e.free)) or NONE)
    row.dur:SetText(durText(e and e.dur))
    local profs = profsOf(r)
    for i, p in ipairs(row.profs) do
        local x = profs[i]
        x = x and x.primary and x or nil
        p:SetShown(x ~= nil)
        p.rank:SetShown(x ~= nil)
        if x then
            p:SetTexture(x.icon)
            p.rank:SetText(tostring(x.rank))
        end
    end
    local marks = marksOf(r)
    for i, m in ipairs(row.marks) do
        local x = marks[i]
        m:SetShown(x ~= nil)
        if x then
            m:SetTexture(S.MARKS[x.key].file)
            if x.key == "mail" then m:SetVertexColor(unpack(RED_ICON)) else m:SetVertexColor(1, 1, 1) end
        end
    end
    row:SetAlpha(r.hidden and 0.5 or 1)
end

---------------------------------------------------------------------------
-- One character
---------------------------------------------------------------------------
-- The facts on the left: { label, text }.
local function facts(r)
    local e = r.e or {}
    local out = {}
    local function add(label, v) out[#out + 1] = { label, v or NONE } end
    local lv = r.level and tostring(r.level)
    if lv and className(r.class) then lv = lv .. " " .. className(r.class) end
    add(L["Stufe"], lv)
    local pct = xpPercent(r)
    if pct then add(L["Erfahrung"], L["%d %% (noch %s)"]:format(pct, C.Thousands(e.xpMax - e.xp))) end
    if (r.level or 0) < C.MaxLevel() then add(L["Ausgeruht"], restText(r)) end
    add(L["Itemstufe"], r.il and tostring(r.il))
    add("Gold", e.money and C.MoneyText(e.money))
    add(L["Taschen frei"], e.free and L["%d von %d"]:format(e.free, e.slots or e.free))
    add(L["Haltbarkeit"], e.dur and L["%s, niedrigste %s"]:format(durText(e.durAvg), durText(e.dur)))
    add(L["Ort##Charaktere"], e.zone)
    add(L["Gasthaus"], r.e and r.e.bags and (e.resting and L["ja, oder Hauptstadt"] or L["nein"]))
    add(L["Gilde"], r.guild)
    add("Realm", r.realm and (r.realm .. (r.faction and " " .. S.CRESTS[r.faction] or "")))
    add(L["Bank"], e.bankAt and L["%s gelesen"]:format(C.SeenText(e.bankAt)) or (GREY .. L["noch nie geöffnet"] .. "|r"))
    add(L["Post"], e.mailAt and L["%s gelesen"]:format(C.SeenText(e.mailAt)) or (GREY .. L["noch nie geöffnet"] .. "|r"))
    if r.label then add("Account", r.label) end
    add(L["Zuletzt gesehen"], r.me and L["jetzt"] or (r.at and r.at > 0 and C.SeenText(r.at) .. ", " .. date("%H:%M", r.at)) or nil)
    return out
end

local function mailText(m)
    local parts = {}
    if m[2] > 0 then parts[#parts + 1] = C.MoneyText(m[2]) end
    for item, n in m[3]:gmatch("(%d+):(%d+)") do
        parts[#parts + 1] = W.ItemText(tonumber(item)) .. (n ~= "1" and (" x" .. n) or "")
    end
    local soon = m[1] - time() <= C.LIM.mailSoon
    return ("%s%s|r: %s"):format(soon and RED or GREY, C.InText(m[1]), table.concat(parts, ", "))
end

-- What stands on the right: professions, raid IDs, cooldowns, mail.
local function doings(r)
    local out = {}
    local function head(s) out[#out + 1] = (#out > 0 and "\n" or "") .. T.GOLD_TEXT .. s .. "|r" end
    local function line(s) out[#out + 1] = "  " .. s end
    local function none(s) line(GREY .. s .. "|r") end
    head(L["Berufe"])
    local profs = profsOf(r)
    for _, p in ipairs(profs) do line(("|T%s:14:14:0:-1|t %s %d/%d"):format(p.icon, p.name, p.rank, p.max)) end
    if #profs == 0 then none(r.e and r.e.bags and L["keine"] or L["noch nicht bekannt"]) end
    head(L["Raid-IDs"])
    for _, x in ipairs(r.ids or {}) do line(ns.RaidIDsName(x.m) .. " " .. ns.RaidIDText(x)) end
    if not r.ids then none(L["noch nicht bekannt"]) elseif #r.ids == 0 then none(L["alle frei"]) end
    head(L["Abklingzeiten"])
    for _, l in ipairs(r.cds) do
        local miss = ns.ProfCooldowns.MissingText(r.name, l.spell)
        line(l.label .. " " .. ns.ProfCooldowns.TimeText(l.at) .. (miss and (" " .. GREY .. "(" .. miss .. ")|r") or ""))
    end
    if #r.cds == 0 then none(L["keine"]) end
    head(L["Post"])
    local mail = C.Mail(r.e)
    for _, m in ipairs(mail) do line(mailText(m)) end
    if not (r.e and r.e.mailAt) then none(L["Briefkasten noch nie geöffnet"])
    elseif #mail == 0 then none(L["nichts mit Gold oder Items"]) end
    if r.e and r.e.mailMore then none(L["und weitere im Briefkasten"]) end
    return table.concat(out, "\n")
end

local function buildDetail(f)
    local d = W.Page(f, { view = true, head = true, top = 0 })
    d:Bands({ "row" })
    d.back = W.Link(d, L["< Übersicht"], function()
        chosen = nil
        ns.Refresh()
    end)
    d.icon = CreateFrame("Frame", nil, d)
    d.icon:SetSize(S.HEAD_ICON, S.HEAD_ICON)
    d.icon.tex = d.icon:CreateTexture(nil, "ARTWORK")
    d.icon.tex:SetAllPoints()
    d.name = W.Text(d, T.FONT.big, 260)
    d.items = W.Link(d, L["Gegenstände"], function() if chosen then ns.ShowCharItems("", chosen) end end)
    d.more = W.Link(d, L["Mehr ..."], function(self)
        local r = C.Find(chosen)
        if r then W.Menu(self, menuOf(r)) end
    end)
    W.Tooltip(d.more, L["Mehr ..."], L["Oben anheften, ausblenden, vergessen."])
    for _, b in ipairs({ d.back, d.items, d.more }) do W.FitChip(b) end
    d:Place(1, { d.back, d.icon, d.name }, { d.items, d.more })
    local paneW = (T.PAGE_W - S.PANE_GAP) / 2
    d.left, d.right = W.Inset(d), W.Inset(d)
    for i, p in ipairs({ d.left, d.right }) do
        p.fill(0, 0, 0, 0.25)
        p:SetWidth(paneW)
        p:SetPoint("TOPLEFT", (i - 1) * (paneW + S.PANE_GAP), d.top)
        p:SetPoint("BOTTOMLEFT", (i - 1) * (paneW + S.PANE_GAP), S.WORN_H)
    end
    d.lines = {}
    for i = 1, S.LINES do
        local y = -S.PANE_PAD - (i - 1) * S.LINE_H
        local l = { label = W.Text(d.left, T.FONT.head, S.LABEL_W),
            value = W.Text(d.left, T.FONT.text, paneW - 2 * S.PANE_PAD - S.LABEL_W) }
        l.label:SetPoint("TOPLEFT", S.PANE_PAD, y)
        l.value:SetPoint("TOPLEFT", S.PANE_PAD + S.LABEL_W, y)
        d.lines[i] = l
    end
    d.text = W.ScrollText(d.right)
    d.text:SetPoint("TOPLEFT", S.PANE_PAD, -S.PANE_PAD)
    d.text:SetPoint("BOTTOMRIGHT", -S.PANE_PAD - T.SCROLL_ROOM, S.PANE_PAD)
    d.wornHead = W.Text(d, T.FONT.head, T.PAGE_W - 2 * T.LAYOUT.TEXT_X)
    d.wornHead:SetPoint("BOTTOMLEFT", T.LAYOUT.TEXT_X, S.WORN + 5)
    d.worn = {}
    for i = 1, 19 do
        local b = CreateFrame("Button", nil, d)
        b:SetSize(S.WORN, S.WORN)
        b:SetPoint("BOTTOMLEFT", T.LAYOUT.TEXT_X + (i - 1) * (S.WORN + S.WORN_GAP), 0)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.edges = W.Border(b, 1, 1, 1, 1)
        b:SetScript("OnEnter", function(self) ns.ItemKit.itemTooltip(self, self.itemID) end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self) ns.ItemKit.modifiedClick(self.itemID) end)
        b:Hide()
        d.worn[i] = b
    end
    return d
end

local function fillDetail(d, r)
    W.SetClassIcon(d.icon.tex, r.class)
    d.name:SetText(C.NameText(r))
    local has = r.e ~= nil and not r.hidden and (r.e.bags ~= nil or r.e.bank ~= nil)
    d.items:SetShown(has)
    d:Place(1, { d.back, d.icon, d.name }, has and { d.items, d.more } or { d.more })
    local list = facts(r)
    for i, l in ipairs(d.lines) do
        local x = list[i]
        l.label:SetText(x and x[1] or "")
        l.value:SetText(x and x[2] or "")
    end
    d.text:SetText(doings(r))
    -- another character's text starts at its top
    if d.shownName ~= r.name and d.text.SetVerticalScroll then d.text:SetVerticalScroll(0) end
    d.shownName = r.name
    ns.CharItems.NewLook()
    missing = false
    for _, m in ipairs(C.Mail(r.e)) do
        for item in m[3]:gmatch("(%d+):%d+") do
            if not ns.CharItems.NameOf(tonumber(item), true) then missing = true end
        end
    end
    local n = 0
    for item in (r.e and r.e.worn or ""):gmatch("(%d+):%d+") do
        n = n + 1
        local b = d.worn[n]
        if not b then break end
        item = tonumber(item)
        b.itemID = item
        b.icon:SetTexture(ns.CharItems.Icon(item) or "Interface\\Icons\\INV_Misc_QuestionMark")
        local info = ns.CharItems.NameOf(item, true)
        if not info then missing = true end
        local c = T.QUALITY_RGB[info and info.q or 1] or T.QUALITY_RGB[1]
        W.SetBorderColor(b.edges, c[1], c[2], c[3], 1)
        b:Show()
    end
    for i = n + 1, #d.worn do d.worn[i]:Hide() end
    d.wornHead:SetText(r.e and r.e.worn and L["Angelegt##Charaktere"] or (GREY .. L["Angelegt: noch nicht bekannt"] .. "|r"))
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local HEADS = { name = L["Name"], last = L["Zuletzt##Charaktere"], level = L["Stufe"], rest = L["Ruhe##Charaktere"], il = L["iLvl"], gold = "Gold",
    free = L["Frei##Charaktere"], dur = L["Haltb."], profs = L["Berufe##Spalte"], marks = L["Marken##Charaktere"] }
local HEAD_TIPS = {
    last = L["Wann du den Charakter zuletzt gespielt hast; unter dem Namen steht es mit dem Ort beim Ausloggen."],
    level = L["Die Stufe, unter der höchsten mit der Erfahrung in Prozent."],
    rest = L["Ausgeruht: so viel einer Stufe gibt doppelte Erfahrung für getötete Gegner. \"etwa\" ist hochgerechnet: im Gasthaus oder in einer Hauptstadt 5 % je 8 Stunden, draußen ein Viertel davon, höchstens 150 %."],
    il = L["Die durchschnittliche Itemstufe der angelegten Ausrüstung."],
    free = L["Freie Taschenplätze."],
    dur = L["Die niedrigste Haltbarkeit der angelegten Ausrüstung; unter 30 % rot."],
}

local function sortBy(key)
    if not SORTS[key] then return end
    local st = state()
    if (st.sort or "level") == key then st.desc = (not st.desc) or nil else st.sort, st.desc = key, nil end
    ns.Refresh()
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    f.main = W.Page(f, { view = true, head = true, top = 0 })
    local v = f.main
    v:Bands({ "row" })
    v.money = W.Link(v, "Gold", function() sortBy("gold") end)
    W.Tooltip(v.money, L["Gold gesamt"], function()
        local _, realms = C.Money()
        local out = {}
        for _, x in ipairs(realms) do out[#out + 1] = x.realm .. ": " .. C.MoneyText(x.copper) end
        for _, x in ipairs(ns.CharLinks.Accounts()) do
            out[#out + 1] = L["davon %s: %s"]:format(x.label, C.MoneyText(x.money))
        end
        out[#out + 1] = GREY .. L["Die Summe aller gezeigten Charaktere, wie Amisia sie zuletzt gesehen hat."] .. "|r"
        return table.concat(out, "\n")
    end)
    v.hiddenChip = W.TabCheck(v, L["Ausgeblendete zeigen##Charaktere"], function()
        state().hidden = (not state().hidden) or nil
        ns.Refresh()
    end)
    W.Tooltip(v.hiddenChip, L["Ausgeblendete zeigen##Charaktere"], L["Zeigt auch die Charaktere, die du ausgeblendet hast, blass; ein Rechtsklick blendet sie wieder ein."])
    v:Place(1, { v.money }, { v.hiddenChip })
    local cols = {}
    for _, c in ipairs(S.COLS) do
        local w = c[3]
        -- the head "Zuletzt" shares the name's column (its second line)
        if c[1] == "name" then
            w = c[3] / 2 - 4
            cols[#cols + 1] = { "last", c[2] + c[3] / 2, c[3] / 2, HEADS.last, justify = "RIGHT" }
        end
        cols[#cols + 1] = { c[1], c[2], w, HEADS[c[1]], justify = c.justify }
    end
    local _, heads = v:Columns(cols, { sort = sortBy })
    v.heads = heads
    for key, b in pairs(heads) do
        if SORTS[key] then
            local tip = L["Klicken sortiert, ein zweiter Klick dreht die Reihenfolge um."]
            W.Tooltip(b, HEADS[key], HEAD_TIPS[key] and (HEAD_TIPS[key] .. "\n" .. tip) or tip)
        end
    end
    W.Tooltip(heads.marks, L["Marken##Charaktere"], ("|T%s:14:14|t %s\n|T%s:14:14|t %s\n|T%s:14:14|t %s"):format(S.MARKS.lock.file,
        L["hat eine Raid-ID"], S.MARKS.ready.file, L["eine Berufs-Abklingzeit ist bereit"], S.MARKS.mail.file,
        L["Post läuft in höchstens 3 Tagen ab"]))
    W.Tooltip(heads.profs, L["Berufe"], L["Die Hauptberufe mit ihrer Fertigkeit, alle im Tooltip der Zeile."])
    v:Footer({ "hint" })
    v.list = v:List(S.ROWS, S.ROW_H, buildRow, fillRow, { fill = true })
    v.empty = v:Empty()
    f.detail = buildDetail(f)
    return f
end

local function refresh(f)
    local r = chosen and C.Find(chosen)
    if not r then chosen = nil end
    f.main:SetShown(r == nil)
    f.detail:SetShown(r ~= nil)
    if r then return fillDetail(f.detail, r) end
    local v, st = f.main, state()
    local rows, left = sorted()
    local shown = 0
    for _, x in ipairs(rows) do if x.hidden then shown = shown + 1 end end
    v.money:SetText(L["Gold gesamt: %s"]:format(C.MoneyText((C.Money()))))
    W.FitChip(v.money)
    v.hiddenChip:SetText(L["Ausgeblendete zeigen (%d)##Charaktere"]:format(left + shown))
    W.FitChip(v.hiddenChip)
    v.hiddenChip:SetOn(st.hidden == true)
    v.hiddenChip:SetShown(left + shown > 0)
    v:Place(1, { v.money }, { v.hiddenChip })
    W.MarkSortHead(v.heads, st.sort or "level")
    v.list:SetItems(rows)
    v.empty:Set(L["Noch keine Charaktere"], L["Amisia merkt sich jeden Charakter, sobald du ihn einmal spielst. Dieser steht in ein paar Sekunden hier."])
    v.empty:SetShown(#rows == 0)
    v.hint:SetText(L["Klick auf eine Zeile: Einzelheiten. Rechtsklick: anheften, ausblenden, vergessen."])
end

ns.RegisterPanel{ key = "characters", label = L["Übersicht"], sub = L["Alle deine Charaktere: Stufe, Ruhe, Gold, Taschen und was bei ihnen ansteht."],
    icon = "Interface\\Icons\\INV_Misc_GroupLooking", order = 80, group = "characters", forever = true,
    create = build, refresh = refresh }

local function onPage(key) return page ~= nil and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == key end
ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(function() return onPage("characters") end, 1))
-- the card on the overview
ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(function()
    return ns.CurrentPage and ns.CurrentPage() == "overview" end, 1))
W.RefreshOnItemNames(function() return missing end, function() return chosen ~= nil and onPage("characters") end)
-- a click on the page in the side bar (or the tab) goes back to the list
ns.Listen("PAGE_CHOSEN", function(key) if key == "characters" then chosen = nil end end)

-- Opens the page with a character's details (its name), without one the list.
function ns.ShowCharacter(name)
    chosen = name and C.Find(name) and name or nil
    ns.ShowPage("characters")
end
function C.Chosen() return chosen end

---------------------------------------------------------------------------
-- The card on the overview (tab Raid)
---------------------------------------------------------------------------
ns.RegisterCard{ key = "characters", order = 35, available = function() return ns.Get("chars.card") ~= false and #C.All() > 0 end, fill = function(c)
    local rows = C.All()
    local ready, rested, mail = {}, {}, 0
    for _, r in ipairs(rows) do
        if C.Ready(r) > 0 then ready[#ready + 1] = r.name end
        if (C.Rested(r.name, r.e) or 0) >= C.LIM.restedFrom then rested[#rested + 1] = r.name .. " " .. restText(r) end
        mail = mail + (C.MailSoon(r.e))
    end
    c.title:SetText(L["Charaktere"])
    local gold = C.MoneyText((C.Money()), true)
    c.line1:SetText(#rows == 1 and L["%s auf 1 Charakter"]:format(gold) or L["%s auf %d Charakteren"]:format(gold, #rows))
    local parts = {}
    if mail > 0 then parts[#parts + 1] = RED .. (mail == 1 and L["1 Brief läuft bald ab"] or L["%d Briefe laufen bald ab"]:format(mail)) .. "|r" end
    if #ready > 0 then parts[#parts + 1] = GREEN .. L["Abklingzeit bereit: %s"]:format(table.concat(ready, ", ")) .. "|r" end
    if #rested > 0 then parts[#parts + 1] = L["%d ausgeruht"]:format(#rested) end
    c.line2:SetMaxLines(2)
    c.line2:SetText(#parts > 0 and table.concat(parts, " · ") or L["Keine Abklingzeit bereit, keine Post läuft ab."])
    c.tip = { L["Charaktere"] }
    if #ready > 0 then c.tip[#c.tip + 1] = L["Abklingzeit bereit: %s"]:format(table.concat(ready, ", ")) end
    if #rested > 0 then c.tip[#c.tip + 1] = L["Ausgeruht (mindestens eine Stufe): %s"]:format(table.concat(rested, ", ")) end
    local line = C.MailLine()
    if line then c.tip[#c.tip + 1] = line end
    if #c.tip == 1 then c.tip = nil end
    c:SetAction(L["Öffnen"], function() ns.ShowCharacter() end)
end }

---------------------------------------------------------------------------
-- /amisia charaktere [item]
---------------------------------------------------------------------------
ns.RegisterSlash("charaktere", { en = "characters", aliases = { "charakter", "character", "chars" }, args = L["[Item]"], forever = true,
    desc = L["alle deine Charaktere auf einer Seite; mit einem Text: wer das Item hat"], run = function(rest)
        rest = tostring(rest or "")
        -- a link: its name
        local text = (rest:match("|h%[(.-)%]|h") or rest):match("^%s*(.-)%s*$")
        if text ~= "" then ns.ShowCharItems(text) else ns.ShowCharacter() end
    end })
end)
