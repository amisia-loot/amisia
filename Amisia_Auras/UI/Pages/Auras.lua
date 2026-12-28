-- The page Auras (tab Auras, F-393, D-300): left every aura of the list (Gear/Auras.lua), the played character's first, the others'
-- faint below; right the fields of the chosen one, or the spells to choose from for a new one ("Neue Aura") or another spell.
-- While the page shows, the chosen aura stands on the screen as a pattern one can drag; "Verschieben" shows all of them.
-- Also /amisia auras [verschieben].
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local A, S = ns.Auras, ns.AuraShow
local P = T.AURAS

local KIND = { buff = L["Stärkungszauber"], debuff = L["Schwächungszauber"], cd = L["Abklingzeit"] }
local UNIT = { player = L["auf dir"], pet = L["auf dem Begleiter"], target = L["auf dem Ziel"] }
local SHOW = {
    aura = { { "on", L["wenn er wirkt"] }, { "off", L["wenn er fehlt"] }, { "always", L["immer"] } },
    cd = { { "on", L["wenn bereit"] }, { "off", L["während der Abklingzeit"] }, { "always", L["immer"] } },
}
local LOOK = { { "icon", L["Symbol"] }, { "bar", L["Balken"] } }
local FIGHT = { { "always", L["immer"] }, { "in", L["nur im Kampf"] }, { "out", L["nur außerhalb"] } }
local FROM = { now = L["wirkt gerade"], book = L["Zauberbuch"], class = L["Klassenzauber"], id = L["Zauber-ID"] }

local page
local picker   -- the client's colour picker was opened for an aura
local sel    -- the id of the chosen aura
local pick   -- { kind, unit, id = the aura that gets another spell, text } while a spell is chosen

local function onPage() return page ~= nil and page:IsVisible() end

local function choose(id)
    sel, pick = id, nil
    ns.Refresh()
end

local function startPick(kind, unit, id)
    pick = { kind = kind, unit = unit, id = id, text = "" }
    if page then page.pick.search:SetText("") end
    ns.Refresh()
end

local function picked(spell)
    local p = pick
    if not p then return end
    pick = nil
    if p.id then
        A.Set(p.id, "spell", spell)
        sel = p.id
    else
        local a, why = A.Add(p.kind, spell, { unit = p.unit })
        if a then sel = a.id elseif why then ns.msg(why) end
    end
    ns.Refresh()
end

local function newMenu(owner)
    W.Menu(owner, {
        { L["Stärkungszauber"], function() startPick("buff", "player") end,
            tip = L["Ein Zauber, der auf dir, deinem Begleiter oder einem freundlichen Ziel wirkt."] },
        { L["Schwächungszauber auf dem Ziel"], function() startPick("debuff", "target") end,
            tip = L["Ein Zauber auf einem feindlichen Ziel. Schwächungszauber auf dir selbst lassen sich nicht einzeln anzeigen, das erlaubt das Spiel Addons nicht."] },
        { L["Abklingzeit"], function() startPick("cd", "player") end,
            tip = L["Ein Zauber aus deinem Zauberbuch: ob er bereit ist und wie lange er noch braucht."] },
    })
end

-- What an aura does, in one line.
local function lineOf(a)
    if not A.Mine(a) then
        local owner = a.owner or "?"
        local names = _G.LOCALIZED_CLASS_NAMES_MALE
        if a.who == "class" then owner = type(names) == "table" and names[owner] or owner end
        return L["für %s"]:format(owner)
    end
    local parts = { KIND[a.kind] }
    if a.kind ~= "cd" then parts[2] = UNIT[a.unit] end
    for _, x in ipairs(SHOW[a.kind == "cd" and "cd" or "aura"]) do
        if x[1] == a.show then parts[#parts + 1] = x[2] end
    end
    if a.off then parts = { L["ausgeschaltet"], parts[1] } end
    return table.concat(parts, ", ")
end

local function rows()
    local mine, other = {}, {}
    for _, a in ipairs(A.List()) do
        local t = A.Mine(a) and mine or other
        t[#t + 1] = a
    end
    local n = #mine
    for _, a in ipairs(other) do mine[#mine + 1] = a end
    return mine, n
end

local function buildRow(r)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(P.ICON, P.ICON)
    r.icon:SetPoint("LEFT", P.ICON_X, 0)
    r.icon:SetTexCoord(P.CROP, 1 - P.CROP, P.CROP, 1 - P.CROP)
    local w = T.LAYOUT.SPLIT_LIST_W - T.SCROLL_ROOM - P.TEXT_X
    r.name = W.Text(r, T.FONT.body, w)
    r.name:SetPoint("LEFT", P.TEXT_X, P.LINE1_Y)
    r.sub = W.Text(r, T.FONT.hint, w)
    r.sub:SetPoint("LEFT", P.TEXT_X, P.LINE2_Y)
    r.sel = W.SelectBar(r)
    r:SetScript("OnClick", function(self) if self.item then choose(self.item.id) end end)
end

local function fillRow(r, a)
    r.icon:SetTexture(A.IconOf(a.spell))
    local dim = a.off or not A.Mine(a)
    if r.icon.SetDesaturated then r.icon:SetDesaturated(dim and true or false) end
    r.name:SetText(A.NameOf(a.spell))
    r.sub:SetText(lineOf(a))
    r.name:SetAlpha(dim and 0.6 or 1)
    r.sel:SetShown(a.id == sel and not pick)
end

local function set(key)
    return function(v) if sel then A.Set(sel, key, v) end end
end
local function look(key)
    return function(v) if sel then A.SetLook(sel, key, v) end end
end

local function removeAura()
    local a = sel and A.Get(sel)
    if not a then return end
    W.Confirm(L["Aura löschen"], L["Die Aura \"%s\" löschen?"]:format(A.NameOf(a.spell)), L["Löschen"], function()
        A.Remove(a.id)
        choose(nil)
    end)
end

-- A small field in a colour that opens the client's colour picker; fn(six hex digits) with every change, the old colour on cancel.
local function swatch(parent, fn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(P.SWATCH, P.SWATCH)
    b.tex = W.Flat(b, 1, 1, 1, 1, "ARTWORK")
    W.Border(b, unpack(P.EDGE))
    -- raw: the saved colour (false: the kind's own), hex: the one it looks like
    function b:SetValue(raw, hex)
        self.raw, self.hex = raw, raw or hex
        self.tex:SetColorTexture(S.Color(self.hex))
    end
    b:SetScript("OnClick", function(self)
        local F = _G.ColorPickerFrame
        if not (F and F.SetupColorPickerAndShow) then return end
        local before, id, last = self.raw, sel, self.hex
        local r, g, bl = S.Color(self.hex)
        local function give(hex)
            if sel ~= id or hex == last then return end
            last = hex
            fn(hex)
        end
        F:SetupColorPickerAndShow({ r = r, g = g, b = bl, hasOpacity = false,
            swatchFunc = function()
                local x, y, z = F:GetColorRGB()
                give(("%02x%02x%02x"):format(math.floor(x * 255 + 0.5), math.floor(y * 255 + 0.5), math.floor(z * 255 + 0.5)))
            end,
            cancelFunc = function() if last ~= self.first then give(before) end end })
        self.first = last
        picker = true
        W.LiftDialog(F)
    end)
    W.Tooltip(b, L["Farbe"], L["Klicken öffnet die Farbwahl des Spiels."])
    return b
end

local TABS = { { "main", L["Allgemein"] }, { "look", L["Aussehen"] }, { "text", L["Text"] } }
local tab = "main"   -- the part of the fields that shows

-- The fields: { key, part, label, kind, ... }. kind "choice" (values), "toggle", "number" (step), "place"; look = true: one of A.STYLE;
-- color = the key of a colour beside it; when(a, bar) = shown for that aura.
local function isBar(_, bar) return bar end
local function noBar(_, bar) return not bar end
local FIELDS = {
    { "on", "main", L["Eingeschaltet"], "toggle" },
    { "show", "main", L["Zu sehen"], "choice" },
    { "unit", "main", L["Auf wem"], "choice", values = { { "player", L["ich"] }, { "pet", L["Begleiter"] }, { "target", L["Ziel"] } },
        when = function(a) return a.kind == "buff" end,
        tip = L["Auf dem Ziel zählen nur Freunde: Stärkungszauber eines Gegners darf ein Addon nicht einzeln anzeigen."] },
    { "mine", "main", L["Nur eigene"], "toggle", when = function(a) return a.kind ~= "cd" end, tip = L["Zählt nur, was du selbst gewirkt hast."] },
    { "fight", "main", L["Wann"], "choice", values = FIGHT },
    { "who", "main", L["Für wen"], "choice", values = { { "me", L["diesen Charakter"] }, { "class", L["diese Klasse"] }, { "all", L["alle Charaktere"] } } },
    { "x", "main", L["Position"], "place", tip = L["Waagerecht von der Bildschirmmitte, nach rechts mehr. Mit Umschalt in Zehnerschritten."] },
    { "look", "look", L["Form"], "choice", values = LOOK, when = function(a) return a.kind == "cd" or a.show ~= "off" end },
    { "size", "look", L["Größe"], "number", lim = A.LIM.size },
    { "width", "look", L["Breite"], "number", lim = A.LIM.width, when = isBar },
    { "alpha", "look", L["Deckkraft"], "number", look = true },
    { "faint", "look", L["Blass, wenn weg"], "number", look = true, when = function(a) return a.kind ~= "cd" and a.show == "always" end,
        tip = L["So deutlich steht das Symbol da, solange der Zauber nicht wirkt, in Prozent."] },
    { "zoom", "look", L["Zuschnitt"], "number", look = true, tip = L["Schneidet den Rand des Symbols weg, in Prozent."] },
    { "swipe", "look", L["Ablaufuhr"], "toggle", look = true, when = noBar },
    { "border", "look", L["Rahmen"], "number", look = true, color = "borderColor" },
    { "glow", "look", L["Leuchten"], "choice", look = true, color = "glowColor",
        values = { { "none", L["keins"] }, { "still", L["ruhig"] }, { "pulse", L["pulsierend"] } } },
    { "barTex", "look", L["Balken"], "choice", look = true, color = "barColor", when = isBar,
        values = { { "classic", L["klassisch"] }, { "flat", L["glatt"] }, { "smooth", L["glänzend"] }, { "relief", L["erhaben"] } } },
    { "barBack", "look", L["Hintergrund"], "number", look = true, when = isBar, tip = L["Wie dunkel der leere Teil des Balkens ist, in Prozent."] },
    { "barIcon", "look", L["Symbol"], "choice", look = true, when = isBar, values = { { "left", L["links"] }, { "right", L["rechts"] }, { "none", L["keins"] } } },
    { "barTurn", "look", L["Andere Richtung"], "toggle", look = true, when = isBar, tip = L["Der Balken läuft nach rechts leer statt nach links."] },
    { "time", "text", L["Restzeit"], "toggle", look = true },
    { "timeAt", "text", L["Ort der Zeit"], "choice", look = true, when = noBar, values = { { "center", L["in der Mitte"] }, { "top", L["oben"] },
        { "bottom", L["unten"] }, { "above", L["über dem Symbol"] }, { "below", L["unter dem Symbol"] } } },
    { "count", "text", L["Stapel"], "toggle", look = true, when = function(a) return a.kind ~= "cd" end },
    { "name", "text", L["Name"], "toggle", look = true, when = isBar },
    { "font", "text", L["Schriftart"], "choice", look = true, color = "textColor",
        values = { { "friz", "Friz Quadrata" }, { "arial", "Arial Narrow" }, { "skurri", "Skurri" }, { "morpheus", "Morpheus" } } },
    { "text", "text", L["Schriftgröße"], "number", look = true, tip = L["In Prozent der Größe, die zu Symbol oder Balken passt."] },
    { "outline", "text", L["Umriss"], "choice", look = true, values = { { "none", L["Keiner"] }, { "thin", L["Dünn"] }, { "thick", L["Dick"] } } },
    { "shadow", "text", L["Schatten"], "choice", look = true, values = { { "none", L["Keiner"] }, { "soft", L["fein"] }, { "strong", L["kräftig"] } } },
}

local function control(e, x)
    local key, kind = x[1], x[4]
    local give = x.look and look(key) or set(key)
    local w = x.color and P.FIELD_W - P.SWATCH_ROOM or P.FIELD_W
    if kind == "toggle" then
        return W.Toggle(e, key == "on" and function(v) set("off")(not v) end or give)
    elseif kind == "choice" then
        local c = W.Choice(e, w, give)
        c:SetValues(x.values or SHOW.aura)
        return c
    elseif kind == "place" then
        local c = W.Stepper(e, P.PLACE_W, give)
        c:Configure(-A.LIM.place, A.LIM.place, 1)
        return c
    end
    local lim = x.lim or A.STYLE[key][2]
    local c = W.NumberStepper(e, w, give)
    c:Configure(lim[1], lim[2], 1)
    return c
end

local function buildEdit(f)
    local e = W.Inset(f)
    e.layoutRole = "detail"
    e.icon = e:CreateTexture(nil, "ARTWORK")
    e.icon:SetSize(P.HEAD_ICON, P.HEAD_ICON)
    e.icon:SetPoint("TOPLEFT", P.INSET_PAD, -P.INSET_PAD)
    e.icon:SetTexCoord(P.CROP, 1 - P.CROP, P.CROP, 1 - P.CROP)
    local w = T.PAGE_W - P.INSET_X - 2 * P.INSET_PAD - P.HEAD_ICON - 8
    e.title = W.Text(e, T.FONT.title, w)
    e.title:SetPoint("TOPLEFT", e.icon, "TOPRIGHT", 8, 0)
    e.kind = W.Text(e, T.FONT.hint, w)
    e.kind:SetPoint("BOTTOMLEFT", e.icon, "BOTTOMRIGHT", 8, 0)
    e.tabs = {}
    local row = {}
    for i, x in ipairs(TABS) do
        local b = W.Tab(e, x[2], function()
            tab = x[1]
            ns.Refresh()
        end)
        W.FitChip(b)
        e.tabs[x[1]], row[i] = b, b
    end
    W.Row(e, row, T.TAB_GAP, P.INSET_PAD, -P.TABS_Y)
    e.fields, e.labels, e.colors = {}, {}, {}
    for _, x in ipairs(FIELDS) do
        local key = x[1]
        local label = W.Text(e, T.FONT.text, P.LABEL_W - 4)
        label:SetText(x[3])
        local c = control(e, x)
        if x.tip then W.Tooltip(c, x[3], x.tip) end
        e.labels[key], e.fields[key] = label, c
        if x.color then e.colors[key] = swatch(e, look(x.color)) end
    end
    e.y = W.Stepper(e, P.PLACE_W, set("y"))
    e.y:Configure(-A.LIM.place, A.LIM.place, 1)
    W.Tooltip(e.y, L["Position"], L["Senkrecht von der Bildschirmmitte, nach oben mehr. Mit Umschalt in Zehnerschritten."])
    e.spell = W.Link(e, L["Anderer Zauber"], function()
        local a = sel and A.Get(sel)
        if a then startPick(a.kind, a.unit, a.id) end
    end)
    e.copy = W.Link(e, L["Kopieren"], function()
        local a, why = A.Copy(sel)
        if a then choose(a.id) elseif why then ns.msg(why) end
    end)
    e.remove = W.Link(e, L["Löschen"], removeAura)
    W.Row(e, { e.spell, e.copy, e.remove }, T.TAB_GAP, P.INSET_PAD, P.INSET_PAD, { point = "BOTTOMLEFT" })
    e.forAll = W.Link(e, L["Aussehen für alle übernehmen"], function()
        local n = A.LookForAll(sel)
        ns.msg(n == 1 and L["1 Aura sieht jetzt auch so aus."] or L["%d Auren sehen jetzt auch so aus."]:format(n))
    end)
    W.Tooltip(e.forAll, L["Aussehen für alle übernehmen"], L["Gibt Farben, Rahmen, Leuchten und Schrift dieser Aura allen anderen dieses Charakters. Form, Größe und Platz bleiben."])
    W.Row(e, { e.forAll }, T.TAB_GAP, P.INSET_PAD, P.INSET_PAD + T.CHIP_H, { point = "BOTTOMLEFT" })
    return e
end

local function fillEdit(e, a)
    local bar = S.Look(a) == "bar"
    e.icon:SetTexture(A.IconOf(a.spell))
    e.title:SetText(A.NameOf(a.spell))
    e.kind:SetText(KIND[a.kind])
    for key, b in pairs(e.tabs) do b:SetOn(key == tab) end
    e.forAll:SetShown(tab ~= "main")
    e.fields.show:SetValues(a.kind == "cd" and SHOW.cd or SHOW.aura)
    e.y:SetValue(a.y)
    local y = -P.FIELDS_Y
    for _, x in ipairs(FIELDS) do
        local key, c, s = x[1], e.fields[x[1]], e.colors[x[1]]
        local on = x[2] == tab and (not x.when or x.when(a, bar))
        e.labels[key]:SetShown(on)
        c:SetShown(on)
        if s then s:SetShown(on) end
        if on then
            local v
            if key == "on" then v = not a.off elseif x.look then v = A.Look(a, key) else v = a[key] end
            if x[4] == "toggle" then c:SetChecked(v == true) else c:SetValue(v) end
            e.labels[key]:ClearAllPoints()
            e.labels[key]:SetPoint("LEFT", e, "TOPLEFT", P.INSET_PAD, y - P.FIELD_ROW / 2)
            c:ClearAllPoints()
            c:SetPoint("LEFT", e, "TOPLEFT", P.INSET_PAD + P.LABEL_W, y - P.FIELD_ROW / 2)
            if s then
                s:SetValue(A.Look(a, x.color), P.COLOR[a.kind])
                s:ClearAllPoints()
                s:SetPoint("LEFT", c, "RIGHT", P.SWATCH_ROOM - P.SWATCH, 0)
            end
            y = y - P.FIELD_ROW
        end
    end
    e.y:SetShown(tab == "main")
    e.y:ClearAllPoints()
    e.y:SetPoint("LEFT", e.fields.x, "RIGHT", T.LAYOUT.ITEM_GAP, 0)
end

local function buildPick(f)
    local e = W.Inset(f)
    e.layoutRole = "detail"
    local w = T.PAGE_W - P.INSET_X - 2 * P.INSET_PAD
    e.title = W.Text(e, T.FONT.title, w)
    e.title:SetPoint("TOPLEFT", P.INSET_PAD, -P.INSET_PAD)
    e.search = W.SearchBox(e, w, nil, L["Name oder Zauber-ID"])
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
        r.icon:SetTexture(x.icon)
        r.name:SetText(x.name)
        r.from:SetText(FROM[x.from])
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
        local found = A.Find(pick.kind, pick.unit, pick.text)
        self.list:SetItems(found)
        self.none:SetShown(#found == 0)
        self.none:SetText(pick.text == "" and L["Tippe den Namen des Zaubers oder seine Nummer."] or L["Kein Zauber gefunden. Mit der Zauber-ID geht jeder."])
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
    f.count = W.Text(f, T.FONT.hint)
    f.note = f:Line(2)
    f.list = f:List(P.ROWS, P.ROW_H, buildRow, fillRow, { width = T.LAYOUT.SPLIT_LIST_W - T.SCROLL_ROOM, fill = true })
    f.empty = f:Empty(T.LAYOUT.SPLIT_LIST_W - T.SCROLL_ROOM)
    f.edit, f.pick = buildEdit(f), buildPick(f)
    for _, e in ipairs({ f.edit, f.pick }) do
        e:SetPoint("TOPLEFT", P.INSET_X, f.top)
        e:SetPoint("BOTTOMRIGHT", 0, 0)
    end
    f:SetScript("OnHide", function()
        S.Choose(nil)
        if picker and _G.ColorPickerFrame then _G.ColorPickerFrame:Hide() end
        picker = nil
    end)
    return f
end

local function refresh(f)
    local can = S.Supported()
    local list, mine = rows()
    if sel and not A.Get(sel) then sel = nil end
    if not sel and not pick and list[1] and A.Mine(list[1]) then sel = list[1].id end
    local a = sel and A.Get(sel)
    f.new:SetEnabled(can)
    f.move:SetOn(S.Moving())
    f.count:SetText(mine == 1 and L["1 Aura"] or L["%d Auren"]:format(mine))
    f:Place(1, { f.new, f.move }, { f.count })
    f.note:SetText(not can and "" or S.Waiting() and (T.ORANGE .. L["Das Spiel sperrt Auren gerade (Kampf): Änderungen gelten danach."] .. "|r")
        or S.Moving() and L["Zieh die Muster an ihren Platz. Rechtsklick auf eines beendet das."]
        or not pick and a and L["Die gewählte Aura steht als Muster auf dem Bildschirm. \"Verschieben\" holt alle Muster vor dieses Fenster."] or "")
    f.list:SetItems(list)
    f.empty:SetShown(#list == 0)
    if can then
        f.empty:Set(L["Noch keine Auren"], L["Mit \"Neue Aura\" legst du ein Symbol oder einen Balken für einen Zauber an."])
    else
        f.empty:Set(L["Hier nicht möglich"], L["Diesem Spielclient fehlen die Bausteine, mit denen das Spiel Auren im Kampf anzeigt."])
    end
    f.edit:SetShown(not pick and a ~= nil)
    f.pick:SetShown(pick ~= nil)
    if pick then
        f.pick.title:SetText(L["%s wählen"]:format(KIND[pick.kind]))
        f.pick:Fill()
    elseif a then
        fillEdit(f.edit, a)
    end
    S.Choose(not pick and a and A.Mine(a) and a.id or nil)
end

ns.RegisterPanel{ key = "auras", label = "Auras", sub = L["Eigene Symbole und Balken für Zauber, dort wo du sie haben willst."],
    icon = "Interface\\Icons\\Spell_Holy_MagicalSentry", order = 90, group = "auras", forever = true, create = build, refresh = refresh }

for _, name in ipairs({ "AURAS_CHANGED", "AURAS_MOVING", "AURAS_FREE" }) do
    ns.Listen(name, function() if onPage() then ns.Refresh() end end)
end
ns.Listen("AURAS_BOOK", function() if onPage() and pick then ns.Refresh() end end)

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
