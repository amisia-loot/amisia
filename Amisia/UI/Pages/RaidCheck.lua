-- Raid-Check (officers only, F-098/F-099, D-46): "Buffs & Verbrauch" (flask, food, class buffs, Amisia version; read from auras
-- out of combat, out of sight the raider's own report), "Ausrüstung" (what each raider's Amisia says) and "Raid-IDs"
-- (who is free or locked, grouped by main). "Prüfen" asks the raid (XQ), "Raid-IDs abfragen" the guild (IQ),
-- "Im Raid-Chat sagen" (raidcheck.chat) says what is missing. Logic: Raid/RaidCheck.lua and Raid/RaidIDs.lua.
-- Raiders (no page) get the overview card "Mein Raid-Check" in a raid group or with a sign-up for tonight.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local GREY, ORANGE, RED, GREEN = T.GREY, T.ORANGE, T.RED, T.GREEN

local ROWS, ROW_H = 17, 20
local ID_ROWS = 15
local POLL = 10 -- the buffs are read again this often while the page is open
-- columns { key, x, width } of the three lists (590 wide: the page less the bar's room)
local BUFF_COLS = { { "g", 6, 14 }, { "name", 24, 136 }, { "flask", 162, 64 }, { "elixir", 228, 104 }, { "food", 334, 48 },
                    { "buffs", 384, 150 }, { "ver", 536, 54 } }
local GEAR_COLS = { { "g", 6, 14 }, { "name", 24, 140 }, { "ilvl", 168, 46 }, { "dur", 218, 70 }, { "empty", 292, 86 },
                    { "unench", 382, 86 }, { "free", 472, 44 }, { "at", 520, 64 } }
local ID_COLS = { { "name", 6, 170 }, { "level", 180, 34 }, { "state", 222, 228 }, { "by", 454, 130 } }
local ALT_X = 18 -- an alt's name, indented under its main

local page
-- "buffs", "gear" or "ids"; off Forever there is no buff list (Data/RaidCheckData.lua loads on Forever only, D-57)
local view = ns.FOREVER and "buffs" or "gear"
local onlyFree, onlyTop = false, false

local function color(c, text) return c .. text .. "|r" end

local classColored = ns.ClassColored

local function ago(at)
    local s = math.max(0, time() - (at or time()))
    if s < 60 then return L["gerade eben"] end
    return L["vor %d Min."]:format(math.floor(s / 60))
end

local function left(info)
    if not info or not info.left then return "" end
    return L[", noch %d Min."]:format(math.max(1, math.floor(info.left / 60 + 0.5)))
end

local STATE_WORD = { offline = L["offline"], dead = L["tot"], far = L["außer Sicht"] }

-- Opens the page, in a view when given ("buffs", "gear", "ids").
function ns.ShowRaidCheck(which)
    if (which == "buffs" and ns.FOREVER) or which == "gear" or which == "ids" then view = which end
    ns.ShowPage("raidcheck")
end

-- Rows
local function buffTooltip(owner, r)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(r.name, 1, 0.82, 0)
    if r.state ~= "ok" and not r.cons then
        GameTooltip:AddLine(STATE_WORD[r.state] or "", 0.85, 0.85, 0.85)
    end
    local c = r.cons
    if c then
        if r.src == "self" then
            GameTooltip:AddLine(L["Laut Amisia des Spielers (%s), außer Sicht."]:format(ago(r.rep and r.rep.at)), 0.85, 0.85, 0.85, true)
        end
        local function line(label, info)
            if info then
                GameTooltip:AddLine(("%s: %s%s"):format(label, ns.RaidCheck.NameOf(info) or (info.self and L["ja"]) or tostring(info.id or ""), left(info)), 0.4, 0.85, 0.5, true)
            end
        end
        line(L["Fläschchen"], c.flask)
        for _, e in ipairs(c.elixirs) do line(L["Elixier"], e) end
        line(L["Essen"], c.food)
        if not ns.RaidCheck.Supplied(c) then GameTooltip:AddLine(L["Kein Fläschchen und kein Elixier."], 0.88, 0.34, 0.29, true) end
        if not c.food then GameTooltip:AddLine(L["Kein Essen (Satt)."], 0.88, 0.34, 0.29, true) end
        for _, key in ipairs(ns.RaidCheck.GROUP_ORDER) do
            if c.have[key] then line(ns.RaidCheck.GROUP_NAME[key], c.have[key]) end
        end
        for _, key in ipairs(r.missing or {}) do
            GameTooltip:AddLine(L["Fehlt: %s"]:format(ns.RaidCheck.GROUP_NAME[key]), 0.88, 0.34, 0.29, true)
        end
    end
    if r.noRaid then
        GameTooltip:AddLine(L["Amisia %s ohne Raid-Modul: meldet nichts an den Raid-Check, nur Buffs."]:format(r.ver or "?"), 0.6, 0.6, 0.6, true)
    else
        GameTooltip:AddLine(r.ver and L["Amisia %s"]:format(r.ver) or L["Ohne Amisia: nur Buffs."], 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

-- The pictures of a cell of BUFF_COLS (what: flask, elixir, food), made once per row and place.
local function icons(row, what, list)
    local S = T.RAIDCHECK
    row.icons = row.icons or {}
    local pool = row.icons[what] or {}
    row.icons[what] = pool
    local x = row.iconX[what]
    -- more than fit: the last place says how many more
    local shown = #list <= S.ELIXIRS and #list or S.ELIXIRS - 1
    local files = {}
    for i = 1, shown do
        files[i] = ns.RaidCheck.IconOf(list[i])
        -- only counted (an older Amisia): no picture at all, the text says it
        if not files[i] then shown = 0 break end
    end
    for i = 1, math.max(shown, #pool) do
        local t = pool[i]
        if not t then
            t = row:CreateTexture(nil, "ARTWORK")
            t:SetSize(S.ICON, S.ICON)
            t:SetPoint("LEFT", x + (i - 1) * S.STEP, 0)
            t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            pool[i] = t
        end
        if i <= shown then t:SetTexture(files[i]) end
        t:SetShown(i <= shown)
    end
    return shown
end

-- One of them, or the text without a picture.
local function one(row, what, info, text)
    local n = icons(row, what, info and { info } or {})
    row[what]:SetText(n > 0 and "" or text)
end

local function elixirs(row, list, text)
    local n = icons(row, "elixir", list)
    row.elixir:ClearAllPoints()
    row.elixir:SetPoint("LEFT", row.iconX.elixir + n * T.RAIDCHECK.STEP, 0)
    row.elixir:SetText(n == 0 and text or n < #list and color(GREEN, "+" .. (#list - n)) or "")
end

local function fillBuff(row, r)
    row.g:SetText(color(GREY, tostring(r.g or "")))
    row.name:SetText(classColored(r.name, r.c) .. (r.src == "self" and color(GREY, " *") or ""))
    local c = r.cons
    if not c then
        one(row, "flask", nil, color(GREY, STATE_WORD[r.state] or "-"))
        elixirs(row, {}, "")
        one(row, "food", nil, "")
        row.buffs:SetText("")
    else
        local supplied = ns.RaidCheck.Supplied(c)
        one(row, "flask", c.flask, c.flask and color(GREEN, L["ja"]) or (supplied and color(GREY, "-") or color(RED, L["fehlt"])))
        local n = #c.elixirs
        elixirs(row, c.elixirs, n > 0 and color(GREEN, tostring(n)) or (supplied and color(GREY, "0") or color(RED, "0")))
        one(row, "food", c.food, c.food and color(GREEN, L["ja"]) or color(RED, L["fehlt"]))
        if r.src ~= "read" then
            row.buffs:SetText(color(GREY, L["laut Amisia"]))
        elseif #r.missing > 0 then
            local parts = {}
            for i, key in ipairs(r.missing) do parts[i] = ns.RaidCheck.GROUP_SHORT[key] end
            row.buffs:SetText(color(RED, table.concat(parts, ", ")))
        else
            row.buffs:SetText(color(GREEN, L["alle"]))
        end
    end
    row.ver:SetText(r.noRaid and color(GREY, L["ohne Raid"]) or (r.ver or color(GREY, "-")))
end

local function gearTooltip(owner, r)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(r.name, 1, 0.82, 0)
    local rep = r.rep
    if not rep then
        GameTooltip:AddLine(r.noRaid and L["Amisia %s ohne Raid-Modul: meldet nichts an den Raid-Check, nur Buffs."]:format(r.ver or "?")
            or L["Ohne Amisia: nur Buffs."], 0.85, 0.85, 0.85, true)
    else
        GameTooltip:AddLine(L["Laut Amisia des Spielers, %s."]:format(ago(rep.at)), 0.85, 0.85, 0.85, true)
        local names = ns.RaidCheck.SlotNames
        GameTooltip:AddLine(L["Leere Plätze: %s"]:format(names(rep.empty)), 1, 1, 1, true)
        GameTooltip:AddLine(L["Unverzaubert: %s"]:format(names(rep.unench)), 1, 1, 1, true)
        if rep.below and rep.below > 0 then
            GameTooltip:AddLine(L["%d Items unter %d %% Haltbarkeit"]:format(rep.below, ns.Get("raidcheck.durability") or 30), 0.88, 0.34, 0.29, true)
        end
    end
    GameTooltip:Show()
end

local function fillGear(row, r)
    row.g:SetText(color(GREY, tostring(r.g or "")))
    row.name:SetText(classColored(r.name, r.c))
    local rep = r.rep
    if not rep then
        for _, k in ipairs({ "ilvl", "dur", "empty", "unench", "free", "at" }) do row[k]:SetText(k == "ilvl" and color(GREY, "-") or "") end
        return
    end
    row.ilvl:SetText(rep.ilvl and ("%.1f"):format(rep.ilvl) or color(GREY, "-"))
    if rep.dur then
        local c = ns.RaidCheck.DurColor(rep.dur)
        local text = ("%d %%"):format(rep.dur) .. ((rep.below or 0) > 0 and (" (%d)"):format(rep.below) or "")
        row.dur:SetText(c == "red" and color(RED, text) or c == "orange" and color(ORANGE, text) or color(GREEN, text))
    else
        row.dur:SetText(color(GREY, "-"))
    end
    local function count(list)
        local n = #(list or {})
        return n > 0 and color(RED, tostring(n)) or color(GREEN, "0")
    end
    row.empty:SetText(count(rep.empty))
    row.unench:SetText(count(rep.unench))
    if rep.free then
        local top = type(GetMaxPlayerLevel) == "function" and tonumber(GetMaxPlayerLevel()) or 60
        local level = r.l or rep.level
        local text = tostring(rep.free)
        -- below the highest level free points are normal: grey
        row.free:SetText((level and level < top) and color(GREY, text) or (rep.free > 0 and color(RED, text) or color(GREEN, text)))
    else
        row.free:SetText(color(GREY, "-"))
    end
    row.at:SetText(color(GREY, ago(rep.at)))
end

local function idTooltip(owner, p)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(p.n, 1, 0.82, 0)
    local m = ns.RaidIDsChosen()
    if p.state == "locked" and p.id then
        GameTooltip:AddLine(L["Gesperrt: %s"]:format(ns.RaidIDText(p.id)), 0.88, 0.34, 0.29, true)
    elseif p.state == "free" then
        GameTooltip:AddLine(L["Frei"], 0.4, 0.85, 0.5)
    else
        GameTooltip:AddLine(L["Unbekannt: ohne Amisia oder nicht gemeldet."], 0.6, 0.6, 0.6, true)
    end
    if p.by then GameTooltip:AddLine(L["Laut %s (nicht vom Charakter selbst)."]:format(p.by), 0.6, 0.6, 0.6, true) end
    if m then
        local alts = ns.RaidIDFreeAlts(p.n, m)
        if #alts > 0 then GameTooltip:AddLine(L["Freie Twinks: %s"]:format(table.concat(alts, ", ")), 1, 1, 1, true) end
    end
    GameTooltip:Show()
end

local function fillId(row, p)
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", p.alt and ALT_X or ID_COLS[1][2], 0)
    row.name:SetWidth(ID_COLS[1][3] - (p.alt and (ALT_X - ID_COLS[1][2]) or 0))
    row.name:SetText(classColored(p.n, p.c))
    row.level:SetText(p.l and tostring(p.l) or "")
    if p.state == "locked" then
        row.state:SetText(color(RED, L["gesperrt (%s)"]:format(ns.RaidIDText(p.id))))
    elseif p.state == "free" then
        row.state:SetText(color(GREEN, L["frei##ID"]))
    else
        row.state:SetText(color(GREY, L["unbekannt"]))
    end
    row.by:SetText(p.by and color(GREY, L["laut %s"]:format(p.by)) or "")
end

local function wireRow(row, tip)
    row:SetScript("OnEnter", function(self) if self.item then tip(self, self.item) end end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The page
local function build(parent)
    local f = W.Page(parent)
    page = f
    local top = f:Bands({ "row", "line" })
    f.views = {
        buffs = W.Tab(f, L["Buffs & Verbrauch"], function() view = "buffs" ns.Refresh() end),
        gear = W.Tab(f, L["Ausrüstung"], function() view = "gear" ns.Refresh() end),
        ids = W.Tab(f, L["Raid-IDs"], function() view = "ids" ns.Refresh() end),
    }
    W.FitChip(f.views.buffs, 120)
    W.FitChip(f.views.gear, 90)
    W.FitChip(f.views.ids, 80)
    f.check = W.Button(f, L["Prüfen"], 80, function()
        local _, line = ns.RaidCheck.Ask()
        if line then ns.msg(line) end
        ns.Refresh()
    end)
    W.FitChip(f.check, 80)
    W.Tooltip(f.check, L["Prüfen"], L["Liest die Buffs aller Raider in Sichtweite neu und fragt die Amisia-Clients des Raids nach Haltbarkeit, Itemstufe, Verzauberungen und freien Talentpunkten. Nicht im Kampf."])
    f.say = W.Link(f, L["Im Raid-Chat sagen"], function()
        local n, why = ns.RaidCheck.Say()
        if not n and why then ns.msg(why) end
        ns.Refresh()
    end)
    W.FitChip(f.say)
    W.Tooltip(f.say, L["Im Raid-Chat sagen"], L["Schreibt in den Raid-Chat, wem Fläschchen, Essen oder Haltbarkeit fehlt (höchstens zwei Zeilen, nur Namen aus der Raidliste). Nie im Bosskampf."])
    f.ask = W.Button(f, L["Raid-IDs abfragen"], 140, function()
        local ok, why = ns.RaidIDsAsk()
        if ok then ns.msg(L["Raid-IDs: die Gilde ist gefragt, die Antworten kommen in bis zu 30 Sekunden."]) elseif why then ns.msg(why) end
        ns.Refresh()
    end)
    W.FitChip(f.ask, 140)
    W.Tooltip(f.ask, L["Raid-IDs abfragen"], L["Fragt die Amisia-Clients der Gilde nach den Raid-IDs ihrer Charaktere (höchstens alle 5 Minuten). Wer online ist, antwortet per Flüstern."])
    f:Place(1, { f.views.buffs, f.views.gear, f.views.ids }, { f.say, f.check, f.ask }, { shown = true })
    f.line = f:Line(2)
    f:Footer({ { "hint", lines = 2, help = true } })
    f.buffView = W.Page(f, { view = true, top = top })
    local _, bh = f.buffView:Columns(BUFF_COLS)
    bh.g:SetText(L["Gr.##Gruppe"])
    bh.name:SetText(L["Name##Spalte"])
    bh.flask:SetText(L["Fläschchen"])
    bh.elixir:SetText(L["Elixiere"])
    bh.food:SetText(L["Essen"])
    bh.buffs:SetText(L["Fehlende Buffs"])
    bh.ver:SetText(L["Amisia"])
    f.buffList = f.buffView:List(ROWS, ROW_H, function(row)
        W.Cells(row, BUFF_COLS)
        row.iconX = {}
        for _, c in ipairs(BUFF_COLS) do row.iconX[c[1]] = c[2] end
        wireRow(row, buffTooltip)
    end, fillBuff, { fill = true })
    f.gearView = W.Page(f, { view = true, top = top })
    local _, gh = f.gearView:Columns(GEAR_COLS)
    gh.g:SetText(L["Gr.##Gruppe"])
    gh.name:SetText(L["Name##Spalte"])
    gh.ilvl:SetText(L["Stufe##Item"])
    gh.dur:SetText(L["Haltbarkeit"])
    gh.empty:SetText(L["Leer##Platz"])
    gh.unench:SetText(L["Unverzaubert"])
    gh.free:SetText(L["Punkte"])
    gh.at:SetText(L["Stand"])
    f.gearList = f.gearView:List(ROWS, ROW_H, function(row)
        W.Cells(row, GEAR_COLS)
        wireRow(row, gearTooltip)
    end, fillGear, { fill = true })
    -- raid IDs: the instance and the filters in a band of their own
    f.idView = W.Page(f, { view = true, top = top })
    local idTop = f.idView:Bands({ "row" })
    f.inst = W.Picker(f.idView, 190, function(v)
        ns.RaidIDsChoose(v)
        ns.Refresh()
    end)
    f.onlyFree = W.TabCheck(f.idView, L["nur frei"], function()
        onlyFree = not onlyFree
        ns.Refresh()
    end)
    f.onlyTop = W.TabCheck(f.idView, L["nur Stufe 60"], function()
        onlyTop = not onlyTop
        ns.Refresh()
    end)
    W.FitChip(f.onlyFree)
    W.FitChip(f.onlyTop)
    f.idView:Place(1, { f.inst, f.onlyFree, f.onlyTop })
    local _, ih = f.idView:Columns(ID_COLS, { top = idTop })
    ih.name:SetText(L["Name##Spalte"])
    ih.level:SetText(L["Stufe"])
    ih.level:SetJustifyH("RIGHT")
    ih.state:SetText(L["Raid-ID"])
    ih.by:SetText(L["Quelle"])
    f.idList = f.idView:List(ID_ROWS, ROW_H, function(row)
        W.Cells(row, ID_COLS)
        row.level:SetJustifyH("RIGHT")
        wireRow(row, idTooltip)
    end, fillId, { fill = true })
    f.empty = f:Empty()
    -- the buffs are read again now and then while the page is open (never in combat)
    C_Timer.NewTicker(POLL, ns.Perf.Wrap("Ticker RaidCheck page", function()
        if page and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == "raidcheck" and view ~= "ids"
            and not ns.RaidCheck.Locked() then
            ns.Refresh()
        end
    end))
    return f
end

local function refresh(f)
    if view == "buffs" and not ns.FOREVER then view = "gear" end
    if not ns.FOREVER then f.views.buffs:Hide() end
    for k, c in pairs(f.views) do c:SetOn(k == view) end
    local ids = view == "ids"
    f.check:SetShown(not ids)
    f.say:SetShown(not ids and ns.Get("raidcheck.chat") == true)
    f.ask:SetShown(ids)
    f.say:SetEnabled(ns.RaidCheck.CanSay())
    f:Place(1, { f.views.buffs, f.views.gear, f.views.ids }, { f.say, f.check, f.ask }, { shown = true })
    f.buffView:SetShown(view == "buffs")
    f.gearView:SetShown(view == "gear")
    f.idView:SetShown(ids)
    f.empty:Hide()
    if ids then
        local wait = ns.RaidIDsAskWait()
        f.ask:SetEnabled(wait == 0)
        local list = ns.RaidIDsInstances()
        local values = {}
        for _, x in ipairs(list) do values[#values + 1] = { value = x.m, text = x.name } end
        f.inst:SetValues(values)
        local m = ns.RaidIDsChosen()
        f.inst:SetValue(m)
        f.onlyFree:SetOn(onlyFree)
        f.onlyTop:SetOn(onlyTop)
        f.onlyTop.label:SetText(L["nur Stufe %d"]:format(type(GetMaxPlayerLevel) == "function" and tonumber(GetMaxPlayerLevel()) or 60))
        W.FitChip(f.onlyTop)
        f.idView:Place(1, { f.inst, f.onlyFree, f.onlyTop })
        if not m then
            f.line:SetText("")
            f.idList:SetItems({})
            f.empty:Set(L["Noch keine Raid-IDs"], L["Amisia liest die Raid-IDs nach dem Login und nach einem Boss-Kill; \"Raid-IDs abfragen\" fragt die Gilde."])
            f.empty:Show()
        else
            local rows = ns.RaidIDsRows(m, { free = onlyFree, top = onlyTop })
            local n = { free = 0, locked = 0, unknown = 0 }
            for _, p in ipairs(ns.RaidIDsRows(m)) do n[p.state] = n[p.state] + 1 end
            f.line:SetText(L["%s: %d frei · %d gesperrt · %d unbekannt"]:format(ns.RaidIDsName(m), n.free, n.locked, n.unknown))
            f.idList:SetItems(rows)
        end
        f.hint:SetText(L["Grün frei, rot gesperrt, grau unbekannt (ohne Amisia). Twinks stehen eingerückt unter ihrem Main (Twink-Liste der Website). \"laut ...\": nicht vom Charakter selbst gemeldet."])
        return
    end
    local rows = ns.RaidCheck.Rows()
    f.check:SetEnabled(not rows.combat)
    if rows.combat then
        f.line:SetText(color(ORANGE, L["Im Kampf: Werte von %s"]:format(date("%H:%M", rows.at))))
    elseif view == "buffs" then
        f.line:SetText(ns.RaidCheck.MissingText(rows))
    else
        local with = 0
        for _, r in ipairs(rows.list) do if r.rep then with = with + 1 end end
        f.line:SetText(L["Laut Amisia der Raider: %d von %d mit Amisia."]:format(with, #rows.list))
    end
    if view == "buffs" then
        f.buffList:SetItems(rows.list)
        f.hint:SetText(L["Gelesen aus den Buffs (außerhalb des Kampfes); * laut Amisia des Spielers, wenn er außer Sicht ist. Versorgt: ein Fläschchen oder ein Elixier. Klassen-Buffs zählen nur, wenn die Klasse im Raid ist. Die Maus auf einer Zeile nennt jedes Fläschchen, Elixier und Essen mit Restzeit."])
    else
        f.gearList:SetItems(rows.list)
        f.hint:SetText(L["Was die Amisia jedes Raiders meldet (\"Prüfen\" oder Bereitschaftscheck). Haltbarkeit rot unter %d %%, orange unter 50 %%. Ohne Amisia: nur Buffs."]:format(ns.Get("raidcheck.durability") or 30))
    end
    if #rows.list == 0 then
        f.empty:Set(L["Im Kampf"], L["Die Werte kommen nach dem Kampf."])
        f.empty:Show()
    end
end

ns.RegisterPanel{ key = "raidcheck", label = L["Raid-Check"], sub = L["Fläschchen, Buffs, Ausrüstung und Raid-IDs der Gruppe."], icon = "Interface\\Icons\\INV_Potion_97", order = 16, group = "raid",
    officer = true, available = function() return ns.RaidCheckAllowed() end,
    create = build, refresh = refresh }

-- The raider's card "Mein Raid-Check" on the overview (RC.Own), for whoever has no page Raid-Check
local function signedTonight()
    local rec = ns.SignupOf and ns.NightOf and ns.SignupOf()[ns.NightOf(time())]
    return rec ~= nil and rec.s ~= "X"
end

-- The own raid check as the chat lines of /amisia raidcheck (a raider's).
local function ownLines()
    local out = { ns.RaidCheck.OwnLine() }
    for _, line in ipairs(ns.RaidIDsOwnLines and ns.RaidIDsOwnLines() or {}) do out[#out + 1] = line end
    return out
end

function ns.RaidCheckCardAvailable()
    if ns.RaidCheckAllowed() then return false end
    return IsInRaid() or signedTonight()
end

ns.RegisterCard{ key = "raidcheckOwn", order = 12, available = function() return ns.RaidCheckCardAvailable() end, fill = function(c)
    local RC = ns.RaidCheck
    c.title:SetText(L["Mein Raid-Check"])
    local o = RC.Own()
    local parts = {}
    if o.cons then
        parts[#parts + 1] = o.cons.flask and L["Fläschchen ja"] or (T.ORANGE .. L["Fläschchen fehlt"] .. "|r")
        parts[#parts + 1] = o.cons.food and L["Essen ja"] or (T.ORANGE .. L["Essen fehlt"] .. "|r")
    end
    local dur = o.dur and ("%d %%"):format(o.dur) or "-"
    if o.dur and o.dur < (ns.Get("raidcheck.durability") or 30) then dur = T.RED .. dur .. "|r" end
    parts[#parts + 1] = L["Haltbarkeit %s"]:format(dur)
    c.line1:SetText(table.concat(parts, " · "))
    local more = {}
    -- counts only (names would wrap past the card's two lines); the names in the tooltip
    if #o.empty > 0 then more[#more + 1] = L["%d leer"]:format(#o.empty) end
    if #o.unench > 0 then more[#more + 1] = L["%d unverzaubert"]:format(#o.unench) end
    if o.free and o.free > 0 then more[#more + 1] = L["freie Talentpunkte %s"]:format(tostring(o.free)) end
    c.line2:SetText(#more > 0 and table.concat(more, " · ") or L["Keine leeren oder unverzauberten Plätze, keine freien Talentpunkte."])
    if c.line2.SetMaxLines then c.line2:SetMaxLines(2) end
    c.tip = function()
        local tip = { L["Mein Raid-Check"] }
        for _, line in ipairs(ownLines()) do tip[#tip + 1] = line end
        return tip
    end
    c:SetAction(L["Im Chat zeigen"], function()
        for _, line in ipairs(ownLines()) do ns.msg(line) end
    end)
end }

local function again()
    if ns.CurrentPage and ns.CurrentPage() == "raidcheck" and ns.Refresh then ns.Refresh() end
end
ns.Listen("RAIDCHECK", again)
ns.Listen("RAIDIDS", again)
-- the roster comes in bursts (a raid forming, a group sort): one refresh 0.5 s after the first, only while the page is open
local rosterPending = false
ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    if rosterPending or not (ns.CurrentPage and ns.CurrentPage() == "raidcheck") then return end
    rosterPending = true
    C_Timer.After(0.5, function()
        rosterPending = false
        again()
    end)
end)
end)
