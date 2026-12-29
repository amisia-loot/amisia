-- The page Auras (tab Auras, F-393, F-396, D-300, D-304): on the left the list, groups that fold with their auras under them, first what is
-- loaded, then the rest, with a search and an eye per row that keeps the aura's pattern on the screen; on the right the fields of the chosen
-- aura or group (UI/AuraEdit.lua), or the spells, bosses and items to choose from. While the page shows, the chosen one stands on the screen
-- as a pattern to drag; "Verschieben" shows all of them in front. Also /amisia auras [verschieben].
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local A, S, E = ns.Auras, ns.AuraShow, ns.AuraEdit
local P = T.AURAS
local KIND = E.KIND

local UNIT = { player = L["auf dir"], pet = L["auf dem Begleiter"], target = L["auf dem Ziel"], focus = L["auf dem Fokus"] }
local FROM = { now = L["wirkt gerade"], book = L["Zauberbuch"], class = L["Klassenzauber"], id = L["Nummer"], boss = L["des Bosses"], own = L["eigener Text"], file = L["Datei"],
    worn = L["angelegt"], bag = L["Tasche"] }

local page
local sel, selGroup    -- the id of the chosen aura or group
local pick   -- while something is chosen on the right: { kind, unit, id = the aura that gets it, how = "more", group, text, boss = the encounter }
local search = ""

local function onPage() return page ~= nil and page:IsVisible() end

local function commit()
    if not page then return end
    E.Commit(page.edit)
    E.Commit(page.group)
end
local function choose(id)
    commit()
    sel, selGroup, pick = id, nil, nil
    ns.Refresh()
end
local function chooseGroup(id)
    commit()
    sel, selGroup, pick = nil, id, nil
    ns.Refresh()
end

local function startPick(kind, unit, id, how, group)
    commit()
    pick = { kind = kind, unit = unit, id = id, how = how, group = group, text = "" }
    if page then page.pick.search:SetText("") end
    ns.Refresh()
end

local function picked(value)
    local p = pick
    if not p then return end
    if p.how == "pic" or p.how == "needs" or p.how == "enc" then
        -- one field of the chosen aura
        pick, sel = nil, p.id
        A.Set(p.id, p.how, value)
        return ns.Refresh()
    end
    if p.kind == "boss" and not p.boss then
        -- the boss first, then its ability
        p.boss, p.text = value, ""
        page.pick.search:SetText("")
        return ns.Refresh()
    end
    pick = nil
    local key = p.kind == "item" and "item" or "spell"
    if p.id and p.how == "more" then
        local a = A.Get(p.id)
        local more = {}
        for _, id in ipairs(a and a.more or {}) do more[#more + 1] = id end
        more[#more + 1] = value
        A.Set(p.id, "more", more)
        sel = p.id
    elseif p.id then
        if p.boss then A.Set(p.id, "boss", p.boss) end
        A.Set(p.id, key, value)
        sel = p.id
    else
        local a, why = A.Add(p.kind, key == "spell" and value or 0, { unit = p.unit, boss = p.boss, item = key == "item" and value or nil, group = p.group })
        if a then sel, selGroup = a.id, nil elseif why then ns.msg(why) end
    end
    ns.Refresh()
end

-- An aura made at once, without a list to choose from.
local function made(a, why)
    if a then choose(a.id) elseif why then ns.msg(why) end
end
local function presets(owner, group)
    local list = { { L["Fertige Anzeigen"], head = true } }
    for _, x in ipairs(A.Presets()) do list[#list + 1] = { x[1], function() made(x[3](group)) end, tip = x[2] } end
    W.Menu(owner, list)
end

local function newMenu(owner, group)
    local list = {
        { L["Fertige Anzeigen ..."], function() presets(owner, group) end, tip = L["Eingestellte Auren zum Anklicken: Lebensbalken, Combopunkte, Schwungtimer, Hinrichten und mehr."] },
        { L["Zauber"], head = true },
        { L["Stärkungszauber"], function() startPick("buff", "player", nil, nil, group) end,
            tip = L["Ein Zauber, der auf dir, deinem Begleiter, einem freundlichen Ziel oder Fokus wirkt."] },
        { L["Schwächungszauber"], function() startPick("debuff", "target", nil, nil, group) end,
            tip = L["Ein Zauber auf einem feindlichen Ziel oder Fokus. Schwächungszauber auf dir selbst lassen sich nicht einzeln anzeigen, das erlaubt das Spiel Addons nicht."] },
        { L["Abklingzeit"], function() startPick("cd", "player", nil, nil, group) end,
            tip = L["Ein Zauber aus deinem Zauberbuch: ob er bereit ist und wie lange er noch braucht."] },
        { L["Zauber-Zustand"], function() startPick("spell", "player", nil, nil, group) end,
            tip = L["Ob ein Zauber einsetzbar ist, aufleuchtet, außer Reichweite ist oder das Mana fehlt."] },
        { L["Aurenreihe"], function() made(A.Add("list", 0, { harm = true, unit = "target", what = "mine", group = group })) end,
            tip = L["Viele Auren auf einmal nebeneinander, zum Beispiel alle deine Schwächungszauber auf dem Ziel. Die Reihe rückt auch im Kampf zusammen."] },
        { L["Gegenstand"], function() startPick("item", "player", nil, nil, group) end,
            tip = L["Ein Schmuckstück oder etwas aus den Taschen: ob es bereit ist und wie viele du hast."] },
        { L["Waffenverzauberung"], function() made(A.Add("weapon", 0, { show = "off", group = group })) end, tip = L["Gift, Öl oder Schamanenwaffe: ob die Waffe gerade verzaubert ist."] },
        { L["Charakter"], head = true },
        { L["Leben und Ressource"], function() made(A.Add("power", 0, { look = "bar", size = 20, width = 220, group = group })) end,
            tip = L["Leben, Mana, Wut oder Energie von dir, Begleiter, Ziel oder Fokus, auch erst unter so viel Prozent."] },
        { L["Combopunkte"], function() made(A.Add("combo", 0, { look = "bar", size = 14, width = 200, group = group, st = { barIcon = "none", time = false } })) end, tip = L["Ein Feld je Punkt, oder die Zahl."] },
        { L["Schwungtimer"], function() made(A.Add("swing", 0, { look = "bar", size = 14, width = 200, group = group })) end, tip = L["Läuft bis zum nächsten Schlag oder Schuss."] },
        { L["Globale Abklingzeit"], function() made(A.Add("gcd", 0, { look = "bar", size = 8, width = 200, group = group, st = { barIcon = "none", time = false, name = false } })) end,
            tip = L["Läuft nach jedem Zauber, bis der nächste geht."] },
        { L["Totem"], function() made(A.Add("totem", 0, { group = group })) end, tip = L["Ob das Totem eines Elements steht und wie lange noch."] },
        { L["Zustand"], function() made(A.Add("state", 0, { what = "fight", group = group })) end,
            tip = L["Im Kampf, getarnt, beritten, Aggro, kein Begleiter, Haltbarkeit, volle Taschen, oder ein fester Text."] },
        { L["Boss"], head = true },
        { L["Boss-Timer"], function() startPick("boss", "player", nil, nil, group) end,
            tip = L["Zählt ab Kampfbeginn herunter, wann ein Boss seine Fähigkeit einsetzt, als Symbol, Balken oder Text und auf Wunsch mit Ton."] },
        { L["Boss wirkt gerade"], function() made(A.Add("cast", 0, { look = "bar", size = 26, width = 240, group = group })) end, tip = L["Der laufende Zauber des Bosses, deines Ziels oder deines Fokus: Name, Symbol und Restzeit, auf Wunsch mit Ton."] },
    }
    if not group then
        list[#list + 1] = { L["Ordnen und teilen"], head = true }
        list[#list + 1] = { L["Gruppe"], function()
            local g, why = A.AddGroup(L["Neue Gruppe"])
            if g then chooseGroup(g.id) elseif why then ns.msg(why) end
        end, tip = L["Fasst Auren zusammen: gemeinsam verschieben, als Reihe anordnen, an- und ausschalten."] }
        list[#list + 1] = { L["Einfügen ..."], function() E.Paste(chooseGroup) end, tip = L["Auren aus einem geteilten Text."] }
        list[#list + 1] = { L["Alle teilen ..."], function() E.Share("all") end, tip = L["Alle Auren und Gruppen als Text zum Kopieren."] }
    end
    W.Menu(owner, list)
end

-- What an aura does, in one line; for one that is not loaded, why.
local function lineOf(a)
    if not A.Mine(a) then
        local owner = a.owner or "?"
        local names = _G.LOCALIZED_CLASS_NAMES_MALE
        if a.who == "class" then owner = type(names) == "table" and names[owner] or owner end
        return L["für %s"]:format(owner)
    end
    if a.off then return L["ausgeschaltet"] end
    if a.kind == "boss" then
        local b = A.Boss(a.boss)
        if a.src == "mods" then return L["%s, nach dem Bossmod"]:format(b and b.name or KIND.boss) end
        if a.every == 0 then return L["%s, nach %d s"]:format(b and b.name or KIND.boss, a.first) end
        return L["%s, alle %d s"]:format(b and b.name or KIND.boss, a.every)
    end
    local parts = { KIND[a.kind] }
    if a.kind == "cast" or a.kind == "combo" or a.kind == "swing" or a.kind == "gcd" or a.kind == "state" then return parts[1] end
    if a.kind == "list" then return ("%s, %s"):format(parts[1], A.WHAT_NAME.list[a.what]) end
    if a.kind == "power" then
        if a.cut ~= "none" then parts[2] = (a.cut == "below" and L["nur unter %d %%"] or L["nur ab %d %%"]):format(a.limit) end
        return table.concat(parts, ", ")
    end
    if a.kind == "buff" or a.kind == "debuff" then parts[2] = UNIT[a.unit] end
    for _, x in ipairs(E.ShowOf(a)) do if x[1] == a.show then parts[#parts + 1] = x[2] end end
    return table.concat(parts, ", ")
end

local function hits(a) return search == "" or ns.Fold(A.Title(a)):find(search, 1, true) ~= nil end

-- The rows: { head = text } a heading, { g = group, n = how many } , { a = aura, deep = in a group }.
local function rows()
    local on, off, nOn, nOff = {}, {}, 0, 0
    for _, a in ipairs(A.List()) do if A.Loaded(a) then nOn = nOn + 1 else nOff = nOff + 1 end end
    for _, g in ipairs(A.Groups()) do
        local members, loaded, found = A.Members(g.id), false, {}
        local byName = search ~= "" and ns.Fold(g.name):find(search, 1, true) ~= nil
        for _, a in ipairs(members) do
            loaded = loaded or A.Loaded(a)
            if byName or hits(a) then found[#found + 1] = a end
        end
        if search == "" or byName or #found > 0 then
            local t = (loaded or #members == 0 and not g.off) and on or off
            t[#t + 1] = { g = g, n = #members }
            if not g.shut or search ~= "" then for _, a in ipairs(found) do t[#t + 1] = { a = a, deep = true } end end
        end
    end
    for _, a in ipairs(A.List()) do
        if not a.group and hits(a) then
            local t = A.Loaded(a) and on or off
            t[#t + 1] = { a = a }
        end
    end
    local out = {}
    if #on > 0 then
        out[1] = { head = L["Geladen (%d)"]:format(nOn) }
        for _, x in ipairs(on) do out[#out + 1] = x end
    end
    if #off > 0 then
        out[#out + 1] = { head = L["Nicht geladen (%d)"]:format(nOff) }
        for _, x in ipairs(off) do out[#out + 1] = x end
    end
    return out
end

local function rowMenu(r, x)
    if x.g then
        local id = x.g.id
        return W.Menu(r, {
            { x.g.name, head = true },
            { x.g.off and L["Einschalten"] or L["Ausschalten"], function() A.SetGroup(id, "off", not x.g.off) end },
            { L["Neue Aura hier"], function() newMenu(r, id) end },
            { L["Nach oben"], function() A.Shift(id, -1, true) end },
            { L["Nach unten"], function() A.Shift(id, 1, true) end },
            { L["Kopieren"], function()
                local g, why = A.CopyGroup(id)
                if g then chooseGroup(g.id) elseif why then ns.msg(why) end
            end },
            { L["Teilen"], function() E.Share("group", id) end },
            { L["Mit Auren löschen"], function() E.RemoveGroup(id, chooseGroup) end },
        })
    end
    local a = x.a
    local list = {
        { A.Title(a), head = true },
        { a.off and L["Einschalten"] or L["Ausschalten"], function() A.Set(a.id, "off", not a.off) end },
        { L["Nach oben"], function() A.Shift(a.id, -1) end },
        { L["Nach unten"], function() A.Shift(a.id, 1) end },
    }
    for _, g in ipairs(A.Groups()) do
        if g.id ~= a.group then list[#list + 1] = { L["In Gruppe: %s"]:format(g.name), function() A.Set(a.id, "group", g.id) end } end
    end
    if a.group then list[#list + 1] = { L["Aus der Gruppe nehmen"], function() A.Set(a.id, "group", nil) end } end
    list[#list + 1] = { L["Aussehen kopieren"], function() A.CopyLook(a.id) end }
    if A.HasLook() then list[#list + 1] = { L["Aussehen einfügen"], function() A.PasteLook(a.id) end } end
    list[#list + 1] = { L["Kopieren"], function() made(A.Copy(a.id)) end }
    list[#list + 1] = { L["Teilen"], function() E.Share("aura", a.id) end }
    list[#list + 1] = { L["Löschen"], function() E.Remove(a.id, choose) end }
    return W.Menu(r, list)
end

local LIST_W = T.LAYOUT.SPLIT_LIST_W - T.SCROLL_ROOM

local function buildRow(r)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(P.ICON, P.ICON)
    r.fold = CreateFrame("Button", nil, r)
    r.fold:SetSize(P.FOLD, P.FOLD)
    r.fold:SetPoint("LEFT", P.ICON_X, 0)
    r.fold.tex = r.fold:CreateTexture(nil, "ARTWORK")
    r.fold.tex:SetAllPoints()
    r.fold:SetScript("OnClick", function() if r.item and r.item.g then A.SetGroup(r.item.g.id, "shut", not r.item.g.shut) end end)
    r.head = W.Text(r, T.FONT.title, LIST_W - 12)
    r.head:SetPoint("LEFT", 6, 0)
    r.name = W.Text(r, T.FONT.body)
    r.sub = W.Text(r, T.FONT.hint)
    r.eye = W.IconButton(r, P.EYE, { file = P.EYE_ICON }, function()
        local a = r.item and r.item.a
        if not a then return end
        if S.Locked() then return ns.msg(L["Im Kampf lassen sich Auren nicht verschieben."]) end
        S.Eye(a.id, not S.HasEye(a.id))
        ns.Refresh()
    end)
    r.eye:SetPoint("RIGHT", -6, 0)
    W.Tooltip(r.eye, L["Muster zeigen"], L["Lässt das Muster dieser Aura auf dem Bildschirm stehen, auch wenn du eine andere wählst."])
    r.sel = W.SelectBar(r)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        local x = self.item
        if not x or x.head then return end
        if button == "RightButton" then return rowMenu(self, x) end
        if x.g then chooseGroup(x.g.id) else choose(x.a.id) end
    end)
end

local function fillRow(r, x)
    local g, a = x.g, x.a
    r.head:SetShown(x.head ~= nil)
    r.head:SetText(x.head or "")
    r.fold:SetShown(g ~= nil)
    for _, f in ipairs({ r.icon, r.name, r.sub }) do f:SetShown(x.head == nil) end
    r.eye:SetShown(a ~= nil and A.Mine(a))
    r.sel:SetShown(not pick and (a ~= nil and a.id == sel or g ~= nil and g.id == selGroup) or false)
    if x.head then return end
    local left = g and P.ICON_X + P.FOLD + 4 or P.ICON_X + (x.deep and P.INDENT or 0)
    r.icon:ClearAllPoints()
    r.icon:SetPoint("LEFT", left, 0)
    local w = LIST_W - left - P.ICON - 8 - P.EYE - 12
    for fs, y in pairs({ [r.name] = P.LINE1_Y, [r.sub] = P.LINE2_Y }) do
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", left + P.ICON + 7, y)
        fs:SetWidth(w)
    end
    local dim
    if g then
        dim = g.off == true
        r.fold.tex:SetTexture(g.shut and P.PLUS or P.MINUS)
        r.icon:SetTexture(P.GROUP_ICON)
        r.icon:SetTexCoord(0, 1, 0, 1)
        r.name:SetText(g.name)
        r.sub:SetText(g.off and L["ausgeschaltet"] or x.n == 1 and L["1 Aura"] or L["%d Auren"]:format(x.n))
    else
        dim = not A.Loaded(a)
        r.icon:SetTexture(A.Icon(a))
        r.icon:SetTexCoord(P.CROP, 1 - P.CROP, P.CROP, 1 - P.CROP)
        r.name:SetText(A.Title(a))
        r.sub:SetText(lineOf(a))
        r.eye:SetAlpha(S.HasEye(a.id) and 1 or 0.35)
    end
    if r.icon.SetDesaturated then r.icon:SetDesaturated(dim) end
    r.name:SetAlpha(dim and 0.6 or 1)
end

local function buildPick(f)
    local e = W.Inset(f)
    e.layoutRole = "detail"
    local w = T.PAGE_W - P.INSET_X - 2 * P.INSET_PAD
    e.title = W.Text(e, T.FONT.title, w)
    e.title:SetPoint("TOPLEFT", P.INSET_PAD, -P.INSET_PAD)
    e.search = W.SearchBox(e, w, nil, L["Name oder Nummer"])
    e.search:SetPoint("TOPLEFT", P.INSET_PAD, -(P.INSET_PAD + 20))
    e.search:HookScript("OnTextChanged", function(self)
        if not pick then return end
        local text = self:GetText() or ""
        if text ~= pick.text then
            pick.text = text
            e:Fill()
        end
    end)
    e.list = W.List(e, P.SPELL_ROWS, P.SPELL_H, function(r)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(P.SPELL_ICON, P.SPELL_ICON)
        r.icon:SetPoint("LEFT", 3, 0)
        r.icon:SetTexCoord(P.CROP, 1 - P.CROP, P.CROP, 1 - P.CROP)
        r.from = W.Text(r, T.FONT.hint, P.FROM_W)
        r.from:SetPoint("RIGHT", -4, 0)
        r.from:SetJustifyH("RIGHT")
        r.name = W.Text(r, T.FONT.text, w - T.SCROLL_ROOM - P.SPELL_ICON - P.FROM_W - 16)
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r:SetScript("OnClick", function(self) if self.item then picked(self.item.id) end end)
    end, function(r, x)
        -- a boss has no icon, his place stands on the right
        r.icon:SetTexture(x.icon or P.BOSS_ICON)
        r.name:SetText(x.name)
        r.from:SetText(x.place or FROM[x.from])
    end)
    e.list:SetPoint("TOPLEFT", P.INSET_PAD, -(P.INSET_PAD + 48))
    e.list:SetWidth(w - T.SCROLL_ROOM)
    e.none = W.Text(e, T.FONT.hint, w, true)
    e.none:SetPoint("TOPLEFT", P.INSET_PAD, -(P.INSET_PAD + 52))
    e.cancel = W.Link(e, L["Abbrechen"], function()
        pick = nil
        ns.Refresh()
    end)
    W.Row(e, { e.cancel }, T.TAB_GAP, P.INSET_PAD, P.INSET_PAD, { point = "BOTTOMLEFT" })
    function e:Fill()
        local found
        if pick.kind == "item" then found = A.FindItems(pick.text)
        elseif pick.kind == "pic" then found = A.FindPictures(pick.text)
        elseif pick.kind == "enc" then found = A.FindBosses(pick.text)
        elseif pick.kind ~= "boss" then found = A.Find(pick.kind, pick.unit, pick.text)
        elseif pick.boss then found = A.FindAbilities(pick.boss, pick.text)
        else found = A.FindBosses(pick.text) end
        self.list:SetItems(found)
        self.none:SetShown(#found == 0)
        self.none:SetText(pick.text == "" and L["Tippe den Namen oder die Nummer."] or L["Nichts gefunden. Mit der Nummer geht jeder Zauber und jeder Gegenstand."])
    end
    return e
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    f:Bands({ "row", "line" })
    f.new = W.Button(f, L["Neue Aura"], nil, function(self) newMenu(self) end)
    W.FitChip(f.new, 90)
    f.move = W.TabCheck(f, L["Verschieben"], function()
        if S.Locked() then ns.msg(L["Im Kampf lassen sich Auren nicht verschieben."]) return end
        S.Move(not S.Moving())
    end)
    W.Tooltip(f.move, L["Verschieben"], L["Zeigt alle deine Auren als Muster, auch die gerade nicht sichtbaren. Zieh sie mit der Maus an ihren Platz; ein Rechtsklick auf ein Muster beendet das Verschieben."])
    f.snap = W.TabCheck(f, L["Einrasten"], function()
        A.SetSnap(not A.Snap())
        ns.Refresh()
    end)
    W.Tooltip(f.snap, L["Einrasten"], L["Beim Loslassen rückt eine Aura an die Kanten und Mitten der anderen und an die Bildschirmmitte, wenn sie nahe daran liegt."])
    f.undo = W.Link(f, L["Rückgängig"], function()
        commit()
        A.Undo()
    end)
    W.Tooltip(f.undo, L["Rückgängig"], L["Nimmt die letzte Änderung zurück, bis zu 20 Schritte seit dem Einloggen."])
    f.search = W.SearchBox(f, P.SEARCH_W, nil, L["Aura suchen"])
    f.search:HookScript("OnTextChanged", function(self)
        local text = ns.Fold((self:GetText() or ""):match("^%s*(.-)%s*$"))
        if text == search then return end
        search = text
        f.list:SetItems(rows())
    end)
    f.note = f:Line(2)
    f.list = f:List(P.ROWS, P.ROW_H, buildRow, fillRow, { width = LIST_W, fill = true })
    f.empty = f:Empty(LIST_W)
    local ctx = { sel = function() return sel end, choose = choose, pick = startPick, selGroup = function() return selGroup end, chooseGroup = chooseGroup, newMenu = newMenu }
    f.edit, f.group, f.pick = E.Build(f, ctx), E.BuildGroup(f, ctx), buildPick(f)
    for _, e in ipairs({ f.edit, f.group, f.pick }) do
        e:SetPoint("TOPLEFT", P.INSET_X, f.top)
        e:SetPoint("BOTTOMRIGHT", 0, 0)
    end
    f:SetScript("OnHide", function()
        S.Choose(nil)
        E.Hidden()
    end)
    return f
end

local function noteText(can)
    if not can then return "" end
    if S.Waiting() then return T.ORANGE .. L["Das Spiel sperrt Auren gerade (Kampf): Änderungen gelten danach."] .. "|r" end
    if S.Moving() then return L["Zieh die Muster an ihren Platz. Rechtsklick auf eines beendet das."] end
    if pick or not sel and not selGroup then return "" end
    return L["Was du wählst, steht als Muster auf dem Bildschirm. \"Verschieben\" holt alle Muster vor dieses Fenster."]
end

local function refresh(f)
    local can = S.Supported()
    if sel and not A.Get(sel) then sel = nil end
    if selGroup and not A.Group(selGroup) then selGroup = nil end
    if not sel and not selGroup and not pick then
        for _, a in ipairs(A.List()) do if A.Mine(a) then sel = a.id break end end
    end
    local a, g = sel and A.Get(sel), selGroup and A.Group(selGroup)
    f.new:SetEnabled(can)
    f.move:SetOn(S.Moving())
    f.snap:SetOn(A.Snap())
    f.snap:SetShown(#A.List() > 0)
    f.undo:SetShown(A.CanUndo())
    f:Place(1, { f.new, f.move, f.snap, f.undo }, { f.search })
    f.note:SetText(noteText(can))
    f.list:SetItems(rows())
    f.empty:SetShown(#A.List() == 0 and #A.Groups() == 0)
    if can then
        f.empty:Set(L["Noch keine Auren"], L["Mit \"Neue Aura\" legst du ein Symbol oder einen Balken für einen Zauber an."])
    else
        f.empty:Set(L["Hier nicht möglich"], L["Diesem Spielclient fehlen die Bausteine, mit denen das Spiel Auren im Kampf anzeigt."])
    end
    f.edit:SetShown(not pick and a ~= nil)
    f.group:SetShown(not pick and g ~= nil)
    f.pick:SetShown(pick ~= nil)
    if pick then
        local b = pick.boss and A.Boss(pick.boss)
        f.pick.title:SetText(b and L["%s: Fähigkeit wählen"]:format(b.name) or (pick.kind == "boss" or pick.kind == "enc") and L["Boss wählen"] or pick.kind == "pic" and L["Symbol wählen: Zauber, Nummer oder Interface\\..."]
            or pick.kind == "needs" and L["Gelernten Zauber wählen"] or L["%s wählen"]:format(KIND[pick.kind]))
        f.pick:Fill()
    elseif a then
        E.Fill(f.edit, a)
    elseif g then
        E.FillGroup(f.group, g)
    end
    S.Choose(not pick and a and A.Mine(a) and a.id or nil, not pick and g and g.id or nil, E.Tab() == "text")
end

ns.RegisterPanel{ key = "auras", label = "Auras", sub = L["Eigene Symbole und Balken für Zauber, dort wo du sie haben willst."],
    icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", order = 90, group = "auras", forever = true, create = build, refresh = refresh }

for _, name in ipairs({ "AURAS_CHANGED", "AURAS_MOVING", "AURAS_FREE", "AURAS_PLACE" }) do
    ns.Listen(name, function() if onPage() then ns.Refresh() end end)
end
ns.Listen("AURAS_BOOK", function() if onPage() and pick then ns.Refresh() end end)
-- a click on a pattern chooses it
ns.Listen("AURAS_PICKED", function(id) if onPage() then choose(id) end end)

ns.RegisterSlash("auras", { aliases = { "aura", "auren" }, args = L["[verschieben]"], forever = true,
    desc = L["eigene Anzeigen für Zauber; verschieben: ihre Plätze ändern"], run = function(rest)
        local word = ns.Fold(tostring(rest or ""):match("^%s*(%S*)"))
        if word == "verschieben" or word == "move" then -- l10n-ok: typed words, both work
            if S.Locked() then return ns.msg(L["Im Kampf lassen sich Auren nicht verschieben."]) end
            S.Move(not S.Moving())
            return
        end
        ns.ShowPage("auras")
    end })
end)
