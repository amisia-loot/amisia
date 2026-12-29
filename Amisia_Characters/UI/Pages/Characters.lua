-- Übersicht (tab Charaktere, key "characters", F-292, F-398, D-219, D-306): one row per own character (Gear/Chars.lua) with class icon, name and
-- last login; pictures over the list choose what stands beside it: main (level, rest, item level, gold, marks: raid ID, ready cooldown,
-- expiring mail), bags (free places, durability, mail), profs, place. A head click sorts, a row click opens the character's
-- details (a view of this page, again with pictures: facts, items, professions, mail, raid IDs), a right click the menu: pin,
-- hide, forget. Also the card "Charaktere" on the Raid overview and /amisia charaktere.
-- Page state (no settings): settings.window.chars = { sort, desc, pin, hidden, view, tab, who, place, quality, slot, rep }.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C = ns.Chars
local S = T.CHARS
local GREY, RED, GREEN, ORANGE = T.GREY, T.RED, T.GREEN, T.ORANGE
local NONE = GREY .. "-|r"

local SORTS = { name = true, last = true, level = true, rest = true, il = true, gold = true, free = true, dur = true,
    bank = true, zone = true, home = true }
local DOWN = { last = true, level = true, rest = true, il = true, gold = true, free = true, bank = true }   -- the most first
local TAB_KEYS = { items = true, profs = true, mail = true, ids = true, rep = true }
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
    if d.view == "main" or not S.COLS[d.view or ""] then d.view = nil end
    if not TAB_KEYS[d.tab or ""] then d.tab = nil end
    if d.rep ~= "coins" then d.rep = nil end
    if type(d.pin) ~= "string" then d.pin = nil end
    return d
end
C.PageState = state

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
local function seenText(r)
    local s = r.me and L["jetzt"] or C.SeenText(r.at)
    return r.label and (s .. ", " .. r.label) or s
end

local function marksOf(r)
    local out = {}
    if r.ids and #r.ids > 0 then
        local parts = {}
        for _, x in ipairs(r.ids) do parts[#parts + 1] = ns.RaidIDsName(x.m) .. " " .. ns.RaidIDText(x) end
        out[#out + 1] = { key = "lock", text = L["Raid-ID: %s"]:format(table.concat(parts, "; ")) }
    end
    local ready = {}
    local PC = ns.ProfCooldowns   -- the module Berufe (F-370)
    if PC then
        for _, l in ipairs(r.cds) do
            if PC.LeftOf(l.at) <= 0 then ready[#ready + 1] = l.label end
        end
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
            out[#out + 1] = { key = key, skill = p.skill, rank = p.rank, max = p.max, name = Pr.NAMES[key] or key, icon = Pr.ICONS[key],
                primary = PRIMARY[p.skill] ~= nil }
        end
    end
    table.sort(out, function(a, b)
        if a.primary ~= b.primary then return a.primary end
        return a.name < b.name
    end)
    return out
end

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

local function value(r, key)
    if key == "last" then return r.me and math.huge or r.at or 0 end
    if key == "level" then return (r.level or 0) + (xpPercent(r) or 0) / 1000 end
    if key == "rest" then return C.Rested(r.name, r.e) or -1 end
    if key == "il" then return r.il or -1 end
    if key == "gold" then return r.e and r.e.money or -1 end
    if key == "free" then return r.e and r.e.free or -1 end
    if key == "bank" then return r.e and r.e.bankFree or -1 end
    if key == "dur" then return r.e and r.e.dur or 101 end
    if key == "zone" or key == "home" then return r.e and r.e[key] or "\255" end
    return nil
end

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
    if r.label then GameTooltip:AddDoubleLine("Account", r.label, 1, 0.82, 0, 1, 1, 1) end
    if e and e.zone then GameTooltip:AddDoubleLine(L["Ort##Charaktere"], e.zone, 1, 0.82, 0, 1, 1, 1) end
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

-- The columns of a view, made for a row when it first shows: { frame of the view, cells by key }.
local function cellsOf(row, view)
    local v = row.views[view]
    if v then return v end
    v = CreateFrame("Frame", nil, row)
    v:SetAllPoints()
    row.views[view] = v
    if view == "profs" then
        for _, c in ipairs(S.COLS.profs) do
            local p = CreateFrame("Frame", nil, v)
            p:SetSize(c[3], S.PROF)
            p:SetPoint("LEFT", c[2], 0)
            p.icon = p:CreateTexture(nil, "ARTWORK")
            p.icon:SetSize(S.PROF, S.PROF)
            p.icon:SetPoint("LEFT")
            p.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            p.rank = W.Text(p, T.FONT.text, c[3] - S.PROF - S.PROF_GAP)
            p.rank:SetPoint("LEFT", S.PROF + S.PROF_GAP, 0)
            v[c[1]] = p
        end
        return v
    end
    local cols = {}
    for i, c in ipairs(S.COLS[view]) do cols[i] = { c[1], c[2], c[3], justify = c.justify, cell = c[1] ~= "marks" } end
    W.Cells(v, cols)
    if view == "main" then
        v.marks = {}
        for i = 1, 3 do
            local m = v:CreateTexture(nil, "ARTWORK")
            m:SetSize(S.MARK, S.MARK)
            m:SetPoint("LEFT", S.COLS.main[5][2] + (i - 1) * S.MARK_W, 0)
            v.marks[i] = m
        end
    end
    return v
end

local function buildRow(row)
    row.views = {}
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(S.ICON, S.ICON)
    row.icon:SetPoint("LEFT", S.ICON_X, 0)
    row.name = W.Text(row, T.FONT.body, S.NAME[3])
    row.name:SetPoint("LEFT", S.NAME[2], S.LINE1_Y)
    row.sub = W.Text(row, T.FONT.hint, S.NAME[3])
    row.sub:SetPoint("LEFT", S.NAME[2], S.LINE2_Y)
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

-- "2 von 80", orange when hardly anything is free; "-" when unknown
local function roomText(free, all)
    if not free then return NONE end
    local s = all and L["%d von %d"]:format(free, all) or tostring(free)
    return free <= 2 and (ORANGE .. s .. "|r") or s
end

local function mailShort(e)
    if not e or not (e.mailAt or e.mail) then return NONE end
    local mail = C.Mail(e)
    if #mail == 0 then return GREY .. L["keine"] .. "|r" end
    local s = C.InText(mail[1][1])
    s = #mail == 1 and L["1 Brief, %s"]:format(s) or L["%d Briefe, %s"]:format(#mail, s)
    return mail[1][1] - time() <= C.LIM.mailSoon and (RED .. s .. "|r") or s
end

local FILL = {
    main = function(v, r, e)
        v.level:SetText(levelText(r))
        v.rest:SetText(restText(r))
        v.il:SetText(r.il and tostring(r.il) or NONE)
        v.gold:SetText(e and e.money and C.MoneyText(e.money, true) or NONE)
        local marks = marksOf(r)
        for i, m in ipairs(v.marks) do
            local x = marks[i]
            m:SetShown(x ~= nil)
            if x then
                m:SetTexture(S.MARKS[x.key].file)
                if x.key == "mail" then m:SetVertexColor(unpack(RED_ICON)) else m:SetVertexColor(1, 1, 1) end
            end
        end
    end,
    bags = function(v, _, e)
        v.free:SetText(roomText(e and e.free, e and e.slots))
        v.bank:SetText(roomText(e and e.bankFree, e and e.bankSlots))
        v.dur:SetText(durText(e and e.dur))
        v.mail:SetText(mailShort(e))
        local run, ended = C.Auctions(e)
        local n = tostring(#run)
        v.ah:SetText(not (e and e.ahAt) and NONE or #ended > 0 and (ORANGE .. n .. "|r") or #run == 0 and (GREY .. n .. "|r") or n)
    end,
    profs = function(v, r)
        local by, n = {}, 0
        for _, p in ipairs(profsOf(r)) do
            if p.primary then
                n = n + 1
                by["prof" .. n] = p
            else
                by[p.key] = p
            end
        end
        for _, c in ipairs(S.COLS.profs) do
            local cell, p = v[c[1]], by[c[1]]
            cell:SetShown(p ~= nil)
            if p then
                cell.icon:SetTexture(p.icon)
                cell.rank:SetText(p.rank >= p.max and p.max > 0 and (GREEN .. p.rank .. "|r") or tostring(p.rank))
            end
        end
    end,
    place = function(v, r, e)
        v.zone:SetText(e and e.zone or NONE)
        v.home:SetText(e and e.home or NONE)
        v.last:SetText(r.me and L["jetzt"] or (r.at or 0) > 0 and date("%d.%m. %H:%M", r.at) or NONE)
    end,
}

local function fillRow(row, r)
    local view = state().view or "main"
    W.SetClassIcon(row.icon, r.class)
    row.name:SetText((state().pin == r.name and (PIN .. " ") or "") .. C.NameText(r, true))
    row.sub:SetText(seenText(r))
    local v = cellsOf(row, view)
    for key, f in pairs(row.views) do f:SetShown(key == view) end
    FILL[view](v, r, r.e)
    row:SetAlpha(r.hidden and 0.5 or 1)
end

-- One character
-- When a character that is not played now is fully rested; nil at the highest level and without a reading.
local function fullText(r)
    local left = C.FullIn(r.name, r.e)
    if not left then return nil end
    if left <= 0 then return L["voll ausgeruht"] end
    if r.me then return nil end
    return L["voll ausgeruht %s (geschätzt)"]:format(C.InText(time() + left))
end

-- The tiles of the overview: { icon key, label, text, tooltip }, only what is known.
local function facts(r)
    local e = r.e or {}
    local out = {}
    local function add(icon, label, v, tip) if v then out[#out + 1] = { icon, label, v, tip } end end
    local lv = r.level and tostring(r.level)
    if lv and className(r.class) then lv = lv .. " " .. className(r.class) end
    local pct = xpPercent(r)
    add("level", L["Stufe"], lv, pct and L["Erfahrung: %d %% (noch %s)"]:format(pct, C.Thousands(e.xpMax - e.xp)))
    if C.Rested(r.name, r.e) then
        add("rest", L["Ausgeruht"], restText(r), fullText(r))
    end
    add("il", L["Itemstufe"], r.il and tostring(r.il))
    add("gold", "Gold", e.money and C.MoneyText(e.money))
    add("dur", L["Haltbarkeit"], e.dur and durText(e.dur), e.dur and L["%s im Schnitt, niedrigste %s"]:format(durText(e.durAvg), durText(e.dur)))
    add("free", L["Taschen frei"], e.free and roomText(e.free, e.slots))
    add("bank", L["Bank frei"], e.bankFree and roomText(e.bankFree, e.bankSlots) or not e.bankAt and (GREY .. L["noch nie geöffnet"] .. "|r"),
        e.bankAt and L["%s gelesen"]:format(C.SeenText(e.bankAt)))
    add("zone", L["Ort##Charaktere"], e.zone, e.bags and (e.resting and L["Im Gasthaus oder in einer Hauptstadt."] or L["Nicht im Gasthaus."]))
    add("home", L["Ruhestein"], e.home)
    add("guild", L["Gilde"], r.guild)
    add("realm", "Realm", r.realm and (r.realm .. (r.faction and " " .. S.CRESTS[r.faction] or "")))
    add("account", "Account", r.label)
    add("last", L["Zuletzt gesehen"], r.me and L["jetzt"] or (r.at and r.at > 0 and C.SeenText(r.at) .. ", " .. date("%H:%M", r.at)) or nil)
    return out
end

local TABS = { { "info", L["Überblick"], S.TAB_ICONS.info }, { "items", L["Taschen & Bank"], S.TAB_ICONS.items },
    { "profs", L["Berufe & Abklingzeiten"], S.TAB_ICONS.profs }, { "mail", L["Post & Auktionen"], S.TAB_ICONS.mail }, { "ids", L["Raid-IDs"], S.TAB_ICONS.ids },
    { "rep", L["Ruf & Währungen"], S.TAB_ICONS.rep } }

-- The rows of a list part: { icon, text, sub, right, tip = lines }; head = a gold line.
local function mailLines(r)
    local out = {}
    for _, m in ipairs(C.Mail(r.e)) do
        local parts, icon = {}, nil
        for item, n in m[3]:gmatch("(%d+):(%d+)") do
            icon = icon or ns.CharItems.Icon(tonumber(item))
            parts[#parts + 1] = W.ItemText(tonumber(item)) .. (n ~= "1" and (" x" .. n) or "")
        end
        local gold = m[2] > 0 and C.MoneyText(m[2]) or nil
        local soon = m[1] - time() <= C.LIM.mailSoon
        out[#out + 1] = { icon = icon or S.FACT_ICONS.gold, text = #parts > 0 and table.concat(parts, ", ") or gold, sub = #parts > 0 and gold or nil,
            right = (soon and RED or GREY) .. C.InText(m[1]) .. "|r", tip = parts }
    end
    if r.e and r.e.mailMore then out[#out + 1] = { text = GREY .. L["und weitere im Briefkasten"] .. "|r" } end
    local run, ended = C.Auctions(r.e)
    if #run + #ended > 0 then
        if #out > 0 then table.insert(out, 1, { head = L["Post"] }) end
        out[#out + 1] = { head = L["Auktionen (%d)"]:format(#run) }
        for i, list in ipairs({ run, ended }) do
            for _, a in ipairs(list) do
                out[#out + 1] = { icon = ns.CharItems.Icon(a[2]), text = W.ItemText(a[2]) .. (a[3] > 1 and (" x" .. a[3]) or ""), sub = a[4] > 0 and C.MoneyText(a[4]) or nil,
                    right = GREY .. (i == 1 and C.InText(a[1]) or L["zu Ende"]) .. "|r", tip = i == 2 and { W.ItemText(a[2]), L["Verkauft oder in der Post."] } or nil }
            end
        end
    end
    return out
end
local function repLines(r)
    local out, one = {}, { r }
    for _, c in ipairs(C.CoinRows(one)) do out[#out + 1] = { icon = c.icon, text = c.name, right = C.Thousands(c.sum) } end
    local reps = C.RepRows(one)
    if #reps > 0 then
        if #out > 0 then
            table.insert(out, 1, { head = L["Währungen"] })
            out[#out + 1] = { head = L["Ruf##Charaktere"] }
        end
        for _, f in ipairs(reps) do
            local x = f.by[r.name]
            out[#out + 1] = { text = f.name, right = C.RepText(x), sub = x[3] > 0 and (C.Thousands(x[2]) .. " / " .. C.Thousands(x[3])) or nil }
        end
    end
    return out
end
local function idLines(r)
    local out = {}
    for _, x in ipairs(r.ids or {}) do
        out[#out + 1] = { icon = S.TAB_ICONS.ids, text = ns.RaidIDsName(x.m), sub = L["frei ab %s"]:format(ns.Cal.When(x.r)), right = RED .. ("%d/%d"):format(x.k, x.t) .. "|r" }
    end
    return out
end
local function profLines(r)
    local out = {}
    for _, p in ipairs(profsOf(r)) do
        out[#out + 1] = { icon = p.icon, text = p.name, right = ("%d/%d"):format(p.rank, p.max) }
    end
    local PC = ns.ProfCooldowns
    if not PC then
        out[#out + 1] = { text = GREY .. L["Die Abklingzeiten brauchen das Modul Berufe (Einstellungen > Module)."] .. "|r" }
    elseif #r.cds > 0 then
        out[#out + 1] = { head = L["Abklingzeiten"] }
        for _, l in ipairs(r.cds) do
            local miss = PC.MissingText(r.name, l.spell)
            out[#out + 1] = { icon = S.FACT_ICONS.last, text = l.label, sub = miss, right = PC.TimeText(l.at) }
        end
    end
    return out
end
local LINES = { profs = profLines, mail = mailLines, ids = idLines, rep = repLines }
local function emptyText(key, r)
    if key == "profs" then return L["Keine Berufe"], r.e and r.e.bags and L["Dieser Charakter hat noch keinen Beruf gelernt."] or L["Einmal einloggen, dann kennt Amisia es."] end
    if key == "ids" then
        if not r.ids then return L["Noch nicht bekannt"], L["Einmal einloggen, dann kennt Amisia es."] end
        return L["Alle Raids frei"], L["Dieser Charakter hat keine Raid-ID."]
    end
    if key == "mail" then
        if not (r.e and r.e.mailAt) then return L["Briefkasten noch nie geöffnet"], L["Geh mit %s einmal zum Briefkasten, dann steht hier, was darin liegt."]:format(r.name) end
        return L["Keine Post"], r.e.ahAt and L["Im Briefkasten liegt nichts mit Gold oder Items, und im Auktionshaus läuft nichts."] or L["Im Briefkasten liegt nichts mit Gold oder Items."]
    end
    if key == "rep" then return L["Noch nichts bekannt"], L["Amisia liest Ruf und Währungen, sobald du einen Charakter spielst."] end
    return L["Noch nichts bekannt"], L["Amisia merkt sich Taschen und Ausrüstung jedes Charakters, sobald du ihn spielst, seine Bank und seine Post, sobald du sie öffnest."]
end

local function buildLine(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(S.LINE_ICON, S.LINE_ICON)
    row.icon:SetPoint("LEFT", S.LINE_X, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.text = W.Text(row, T.FONT.body, S.LINE_W)
    row.sub = W.Text(row, T.FONT.hint, S.LINE_W)
    row.sub:SetPoint("LEFT", S.LINE_TEXT_X, S.LINE2_Y)
    row.right = W.Text(row, T.FONT.body, S.LINE_RIGHT_W)
    row.right:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
    row.right:SetJustifyH("RIGHT")
    row:SetScript("OnEnter", function(self)
        local x = self.item
        if not x or not x.tip or #x.tip < 2 then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        for _, s in ipairs(x.tip) do GameTooltip:AddLine(s, 1, 1, 1) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local function fillLine(row, x)
    row.icon:SetShown(x.icon ~= nil)
    if x.icon then row.icon:SetTexture(x.icon) end
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", x.icon and S.LINE_TEXT_X or S.LINE_X, x.sub and S.LINE1_Y or 0)
    row.text:SetText(x.head and (T.GOLD_TEXT .. x.head .. "|r") or x.text or "")
    row.sub:SetPoint("LEFT", x.icon and S.LINE_TEXT_X or S.LINE_X, S.LINE2_Y)
    row.sub:SetText(x.sub or "")
    row.right:SetText(x.right or "")
end

-- The grid: rows of item icons, { head = text } between the places
local function gridColumns()
    return math.max(1, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - S.GRID_X + S.GRID_GAP) / (S.GRID + S.GRID_GAP)))
end
local function gridRows(r)
    local out, n = {}, gridColumns()
    for _, p in ipairs({ { "bags", L["Taschen##Filter"] }, { "bank", L["Bank##Filter"] } }) do
        local list, unnamed = ns.CharItems.PlaceItems(r.e, p[1])
        if unnamed > 0 then missing = true end   -- sorted again once their quality is known
        if #list > 0 then
            out[#out + 1] = { head = ("%s (%d)"):format(p[2], #list) }
            for i = 1, #list, n do
                local line = {}
                for k = i, math.min(#list, i + n - 1) do line[#line + 1] = list[k] end
                out[#out + 1] = line
            end
        end
    end
    return out
end
local function itemButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.edges = W.Border(b, 1, 1, 1, 1)
    b:SetScript("OnEnter", function(self) ns.ItemKit.itemTooltip(self, self.itemID) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        if not ns.ItemKit.modifiedClick(self.itemID) and self.menu then W.Menu(self, ns.SearchIndex.ItemMenu(self.itemID)) end
    end)
    return b
end
local function setItem(b, item)
    b.itemID = item
    b.icon:SetTexture(ns.CharItems.Icon(item) or "Interface\\Icons\\INV_Misc_QuestionMark")
    local info = ns.CharItems.NameOf(item, true)
    if not info then missing = true end
    local c = T.QUALITY_RGB[info and info.q or 1] or T.QUALITY_RGB[1]
    W.SetBorderColor(b.edges, c[1], c[2], c[3], 1)
    b:Show()
end
local function buildGrid(row)
    row.head = W.Text(row, T.FONT.head, S.LINE_W)
    row.head:SetPoint("BOTTOMLEFT", S.GRID_X, S.GRID_GAP)
    row.buttons = {}
    row.hover:SetAlpha(0)
    row.bg:Hide()
end
local function fillGrid(row, line)
    row.head:SetText(line.head or "")
    for i = 1, line.head and 0 or #line do
        local b = row.buttons[i]
        if not b then
            b = itemButton(row)
            b.menu = true
            b:SetSize(S.GRID, S.GRID)
            b:SetPoint("LEFT", S.GRID_X + (i - 1) * (S.GRID + S.GRID_GAP), 0)
            b.count = W.Text(b, "NumberFontNormal")
            b.count:SetPoint("BOTTOMRIGHT", -2, 2)
            row.buttons[i] = b
        end
        setItem(b, line[i].item)
        b.count:SetText(line[i].n > 1 and tostring(line[i].n) or "")
    end
    for i = (line.head and 0 or #line) + 1, #row.buttons do row.buttons[i]:Hide() end
end

local function buildInfo(d)
    local f = CreateFrame("Frame", nil, d)
    f:SetPoint("TOPLEFT", 0, d.top)
    f:SetPoint("BOTTOMRIGHT", 0, 0)
    f.tiles = {}
    for i = 1, S.TILES do
        local t = CreateFrame("Frame", nil, f)
        t:SetSize(S.TILE_W, S.TILE_H)
        W.Flat(t, 1, 1, 1, T.ROW_SHADE[1])
        t.icon = t:CreateTexture(nil, "ARTWORK")
        t.icon:SetSize(S.TILE_ICON, S.TILE_ICON)
        t.icon:SetPoint("LEFT", S.TILE_X, 0)
        t.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        t.label = W.Text(t, T.FONT.hint, S.TILE_W - S.TILE_TEXT_X - S.TILE_X)
        t.label:SetPoint("LEFT", S.TILE_TEXT_X, S.TILE_LABEL_Y)
        t.value = W.Text(t, T.FONT.body, S.TILE_W - S.TILE_TEXT_X - S.TILE_X)
        t.value:SetPoint("LEFT", S.TILE_TEXT_X, S.TILE_VALUE_Y)
        t:EnableMouse(true)
        t:SetScript("OnEnter", function(self)
            local x = self.fact
            if not x then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(x[2], 1, 0.82, 0)
            GameTooltip:AddLine(x[3], 1, 1, 1)
            if x[4] then GameTooltip:AddLine(x[4], 0.85, 0.85, 0.85, true) end
            GameTooltip:Show()
        end)
        t:SetScript("OnLeave", function() GameTooltip:Hide() end)
        f.tiles[i] = t
    end
    W.Grid(f, f.tiles, S.TILE_COLS, S.TILE_GAP, S.TILE_GAP, 0, 0)
    f.unknown = W.Text(f, T.FONT.hint, T.PAGE_W - 2 * T.LAYOUT.TEXT_X)
    f.wornHead = W.Text(f, T.FONT.head, T.PAGE_W - 2 * T.LAYOUT.TEXT_X)
    f.worn = {}
    for i = 1, 19 do
        local b = itemButton(f)
        b:SetSize(S.WORN, S.WORN)
        b:Hide()
        f.worn[i] = b
    end
    return f
end

local function fillInfo(f, r)
    local list = facts(r)
    for i, t in ipairs(f.tiles) do
        local x = list[i]
        t.fact = x
        t:SetShown(x ~= nil)
        if x then
            t.icon:SetTexture(S.FACT_ICONS[x[1]])
            t.label:SetText(x[2])
            t.value:SetText(x[3])
        end
    end
    -- the worn gear follows the last row of tiles
    local y = -math.ceil(#list / S.TILE_COLS) * (S.TILE_H + S.TILE_GAP) - T.LAYOUT.ITEM_GAP
    f.unknown:ClearAllPoints()
    f.unknown:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X, y)
    local known = r.e ~= nil and r.e.bags ~= nil
    f.unknown:SetText(known and "" or L["Einmal einloggen, dann kennt Amisia es."])
    f.wornHead:ClearAllPoints()
    f.wornHead:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X, y)
    f.wornHead:SetText(known and r.e.worn and r.e.worn ~= "" and L["Angelegt##Charaktere"] or "")
    local n = 0
    for item in (known and r.e.worn or ""):gmatch("(%d+):%d+") do
        n = n + 1
        local b = f.worn[n]
        if not b then break end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X + (n - 1) * (S.WORN + S.WORN_GAP), y - T.LAYOUT.COLHEAD_H)
        setItem(b, tonumber(item))
    end
    for i = n + 1, #f.worn do f.worn[i]:Hide() end
end

local function buildDetail(f)
    local d = W.Page(f, { view = true, head = true, top = 0 })
    d:Bands({ "row", "row" })
    d.back = W.Link(d, L["< Übersicht"], function()
        chosen = nil
        ns.Refresh()
    end)
    d.icon = CreateFrame("Frame", nil, d)
    d.icon:SetSize(S.HEAD_ICON, S.HEAD_ICON)
    d.icon.tex = d.icon:CreateTexture(nil, "ARTWORK")
    d.icon.tex:SetAllPoints()
    d.name = W.Text(d, T.FONT.big, 260)
    d.items = W.Link(d, L["In allen Gegenständen suchen"], function() if chosen then ns.ShowCharItems("", chosen) end end)
    d.more = W.Link(d, L["Mehr ..."], function(self)
        local r = C.Find(chosen)
        if r then W.Menu(self, menuOf(r)) end
    end)
    W.Tooltip(d.more, L["Mehr ..."], L["Oben anheften, ausblenden, vergessen."])
    for _, b in ipairs({ d.back, d.items, d.more }) do W.FitChip(b) end
    d.tabs = C.IconTabs(d, TABS, function(key)
        state().tab = key ~= "info" and key or nil
        ns.Refresh()
    end)
    d:Place(1, { d.back, d.icon, d.name }, { d.more })
    d.info = buildInfo(d)
    d.grid = d:List(S.GRID_ROWS, S.GRID + S.GRID_GAP, buildGrid, fillGrid, { fill = true })
    d.lines = d:List(S.LINE_ROWS, S.LINE_H, buildLine, fillLine, { fill = true })
    d.empty = d:Empty()
    W.FollowWidth(d, function() if d:IsVisible() and state().tab == "items" then ns.RefreshSoon() end end)
    return d
end

local function fillDetail(d, r)
    W.SetClassIcon(d.icon.tex, r.class)
    d.name:SetText(C.NameText(r))
    local tab = state().tab or "info"
    d.tabs:Choose(tab)
    local has = r.e ~= nil and not r.hidden and (r.e.bags ~= nil or r.e.bank ~= nil)
    d.items:SetShown(has and tab == "items")
    d:Place(2, d.tabs.items, has and tab == "items" and { d.items } or {})
    ns.CharItems.NewLook()
    missing = false
    local list = tab == "items" and gridRows(r) or LINES[tab] and LINES[tab](r) or nil
    if tab == "mail" then
        for _, auctions in ipairs({ C.Auctions(r.e) }) do
            for _, a in ipairs(auctions) do if not ns.CharItems.NameOf(a[2], true) then missing = true end end
        end
        for _, m in ipairs(C.Mail(r.e)) do
            for item in m[3]:gmatch("(%d+):%d+") do
                if not ns.CharItems.NameOf(tonumber(item), true) then missing = true end
            end
        end
    end
    d.info:SetShown(tab == "info")
    d.grid:SetShown(tab == "items" and #list > 0)
    d.lines:SetShown(LINES[tab] ~= nil and #list > 0)
    d.empty:SetShown(list ~= nil and #list == 0)
    local target = tab == "items" and d.grid or d.lines
    local key = r.name .. "\0" .. tab
    if d.shownKey ~= key then d.grid.offset, d.lines.offset = 0, 0 end
    d.shownKey = key
    if tab == "info" then
        fillInfo(d.info, r)
    else
        target:SetItems(list)
        if #list == 0 then d.empty:Set(emptyText(tab, r)) end
    end
end

local HEADS = { name = L["Name"], last = L["Zuletzt##Charaktere"], level = L["Stufe"], rest = L["Ruhe##Charaktere"], il = L["iLvl"], gold = "Gold",
    free = L["Taschen frei"], bank = L["Bank frei"], dur = L["Haltb."], mail = L["Post läuft ab"], ah = L["AH"], marks = L["Marken##Charaktere"],
    zone = L["Ort##Charaktere"], home = L["Ruhestein"], prof1 = L["Berufe"], prof2 = "", cooking = ns.Prof.NAMES.cooking, firstaid = ns.Prof.NAMES.firstaid,
    fishing = ns.Prof.NAMES.fishing }
local HEAD_TIPS = {
    level = L["Die Stufe, unter der höchsten mit der Erfahrung in Prozent."],
    rest = L["Ausgeruht: so viel einer Stufe gibt doppelte Erfahrung für getötete Gegner. \"etwa\" ist hochgerechnet: im Gasthaus oder in einer Hauptstadt 5 % je 8 Stunden, draußen ein Viertel davon, höchstens 150 %."],
    il = L["Die durchschnittliche Itemstufe der angelegten Ausrüstung."],
    free = L["Freie Taschenplätze."],
    bank = L["Freie Bankplätze, beim letzten Besuch der Bank."],
    dur = L["Die niedrigste Haltbarkeit der angelegten Ausrüstung; unter 30 % rot."],
    mail = L["Briefe mit Gold oder Items und wann der erste abläuft; rot in höchstens 3 Tagen."],
    ah = L["Laufende Auktionen im Auktionshaus. Orange: Mindestens eine ist zu Ende, und der Briefkasten war seitdem nicht offen."],
}
local VIEWS = { { "main", L["Überblick"], S.VIEW_ICONS.main, L["Stufe, Ruhe, Itemstufe, Gold und was ansteht."] },
    { "bags", L["Taschen & Post"], S.VIEW_ICONS.bags, L["Freie Plätze, Haltbarkeit, Briefe und Auktionen."] },
    { "profs", L["Berufe"], S.VIEW_ICONS.profs, L["Die Berufe mit ihrer Fertigkeit; grün, wer am Ende seiner Stufe ist."] },
    { "place", L["Ort##Charaktere"], S.VIEW_ICONS.place, L["Wo der Charakter steht, wohin sein Ruhestein führt und wann du ihn zuletzt gespielt hast."] } }

local function sortBy(key)
    if not SORTS[key] then return end
    local st = state()
    if (st.sort or "level") == key then st.desc = (not st.desc) or nil else st.sort, st.desc = key, nil end
    ns.Refresh()
end

-- The column heads of a view, made when it first shows.
local function headsOf(v, view)
    local h = v.heads[view]
    if not h then
        local cols = { { S.NAME[1], S.NAME[2], S.NAME[3], HEADS.name } }
        for i, c in ipairs(S.COLS[view]) do cols[i + 1] = { c[1], c[2], c[3], HEADS[c[1]], justify = c.justify } end
        h = v:Columns(cols, { sort = sortBy })
        v.heads[view] = h
        for key, b in pairs(h.cells) do
            local tip = SORTS[key] and L["Klicken sortiert, ein zweiter Klick dreht die Reihenfolge um."] or ""
            if HEAD_TIPS[key] then tip = HEAD_TIPS[key] .. (tip ~= "" and "\n" .. tip or "") end
            if tip ~= "" then W.Tooltip(b, HEADS[key], tip) end
        end
        if view == "main" then
            W.Tooltip(h.cells.marks, L["Marken##Charaktere"], ("|T%s:14:14|t %s\n|T%s:14:14|t %s\n|T%s:14:14|t %s"):format(S.MARKS.lock.file,
                L["hat eine Raid-ID"], S.MARKS.ready.file, L["eine Berufs-Abklingzeit ist bereit"], S.MARKS.mail.file,
                L["Post läuft in höchstens 3 Tagen ab"]))
        end
    end
    for key, x in pairs(v.heads) do x:SetShown(key == view) end
    return h
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    f.main = W.Page(f, { view = true, head = true, top = 0 })
    local v = f.main
    v:Bands({ "row" })
    v.tabs = C.IconTabs(v, VIEWS, function(key)
        state().view = key ~= "main" and key or nil
        ns.Refresh()
    end)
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
    v.heads = {}
    headsOf(v, "main")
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
    v.money:SetText(C.MoneyText((C.Money()), true))
    W.FitChip(v.money)
    v.hiddenChip:SetText(L["Ausgeblendete zeigen (%d)##Charaktere"]:format(left + shown))
    W.FitChip(v.hiddenChip)
    v.hiddenChip:SetOn(st.hidden == true)
    v.hiddenChip:SetShown(left + shown > 0)
    v.tabs:Choose(st.view or "main")
    v:Place(1, v.tabs.items, left + shown > 0 and { v.hiddenChip, v.money } or { v.money })
    W.MarkSortHead(headsOf(v, st.view or "main").cells, st.sort or "level")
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
ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(function()
    return ns.CurrentPage and ns.CurrentPage() == "overview" end, 1))
W.RefreshOnItemNames(function() return missing end, function() return chosen ~= nil and onPage("characters") end)
ns.Listen("PAGE_CHOSEN", function(key) if key == "characters" then chosen = nil end end)

-- Opens the page with a character's details (its name), without one the list.
function ns.ShowCharacter(name)
    chosen = name and C.Find(name) and name or nil
    ns.ShowPage("characters")
end
function C.Chosen() return chosen end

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

ns.RegisterSlash("charaktere", { en = "characters", aliases = { "charakter", "character", "chars" }, args = L["[Item]"], forever = true,
    desc = L["alle deine Charaktere auf einer Seite; mit einem Text: wer das Item hat"], run = function(rest)
        rest = tostring(rest or "")
        local text = (rest:match("|h%[(.-)%]|h") or rest):match("^%s*(.-)%s*$")
        if text ~= "" then ns.ShowCharItems(text) else ns.ShowCharacter() end
    end })
end)
