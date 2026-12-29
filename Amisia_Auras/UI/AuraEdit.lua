-- The right side of the page Auras (F-393, F-395, F-396, F-397): the fields of one aura in five parts (Auslöser, Anzeige, Text, Aktionen, Laden), the
-- fields of a group, and the window to share or paste. The page (UI/Pages/Auras.lua) hands over what is chosen and what a click does.
--   ns.AuraEdit.Build(f, page)       the inset for an aura; page = { sel = fn, choose = fn(id), pick = fn(kind, unit, id, how) }
--   ns.AuraEdit.BuildGroup(f, page)  the inset for a group; page.selGroup, page.chooseGroup, page.newMenu
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local A, S, B, C = ns.Auras, ns.AuraShow, ns.AuraBoss, ns.BossCast
local P = T.AURAS

local E = {}
ns.AuraEdit = E

E.KIND = { buff = L["Stärkungszauber"], debuff = L["Schwächungszauber"], cd = L["Abklingzeit"], boss = L["Boss-Timer"], item = L["Gegenstand"],
    weapon = L["Waffenverzauberung"], cast = L["Laufender Zauber"] }
E.SHOW = {
    aura = { { "on", L["wenn er wirkt"] }, { "off", L["wenn er fehlt"] }, { "always", L["immer"] } },
    cd = { { "on", L["wenn bereit"] }, { "off", L["während der Abklingzeit"] }, { "always", L["immer"] } },
    weapon = { { "on", L["wenn sie wirkt"] }, { "off", L["wenn sie fehlt"] }, { "always", L["immer"] } },
}
function E.ShowOf(a) return (a.kind == "cd" or a.kind == "item") and E.SHOW.cd or a.kind == "weapon" and E.SHOW.weapon or E.SHOW.aura end
local LOOK = { { "icon", L["Symbol"] }, { "bar", L["Balken"] } }
local LOOK_BOSS = { LOOK[1], LOOK[2], { "text", L["Text"] } }
local SOUNDS = { { "none", L["keiner"] }, { "warning", L["Schlachtzugswarnung"] }, { "ready", L["Bereitschaftscheck"] }, { "alarm", L["Wecker"] },
    { "clock", L["Wecker, leise"] }, { "bell", L["Glocke"] }, { "whisper", L["Bosswarnung"] }, { "emote", L["Bossruf"] }, { "ping", L["Kartensignal"] },
    { "tick", L["Countdown"] }, { "queue", L["Warteschlange"] } }

local TABS = { { "trigger", L["Auslöser"] }, { "look", L["Anzeige"] }, { "text", L["Text"] }, { "action", L["Aktionen"] }, { "load", L["Laden"] } }
local tab = "trigger"   -- the part of the fields that shows
function E.Tab() return tab end

-- The fields: { key, part, label, kind, ... }. kind "choice" (values), "toggle", "number" (lim), "line", "place" (key and key2: two steppers),
-- "spells"; look = true: one of A.STYLE; color = the key of a colour beside it; when(a, shape) = shown for that aura.
local function aura(a) return a.kind == "buff" or a.kind == "debuff" end
local function timed(a) return a.kind == "cd" or a.kind == "item" end
local function isBoss(a) return a.kind == "boss" end
local function isCast(a) return a.kind == "cast" end
local function clocked(a) return a.kind == "boss" and a.src ~= "mods" end   -- goes by its own seconds, at least until a boss mod speaks
local SIGNS = { { "any", L["jeder Zauber"] }, { "target", L["mit Ziel"] }, { "free", L["ohne Ziel"] }, { "channel", L["kanalisiert"] } }
local SIGNS_BOSS = { { "none", L["nichts, nur die Uhr"] }, { "any", L["jeder Zauber nahe der Zeit"] }, SIGNS[2], SIGNS[3], SIGNS[4] }
-- tenths of a second as the player reads them
local function tenths(v) return L["%d,%d s"]:format(math.floor(v / 10), v % 10) end
local function bar(_, shape) return shape == "bar" end
local function icon(_, shape) return shape == "icon" end
local function counted(a, shape) return (aura(a) or a.kind == "item") and shape ~= "text" end
local function named(a, shape) return shape == "text" or shape == "bar" and not A.Look(a, "barUp") and A.Look(a, "name") or shape == "icon" and A.Look(a, "nameAt") ~= "none" end
local function hasTime(a) return A.Look(a, "time") end
local OFFSET = L["Vom üblichen Platz nach rechts und nach oben. Mit \"Verschieben\" lässt sich der Text auch mit der Maus ziehen."]
local FIELDS = {
    { "show", "trigger", L["Zu sehen"], "choice", when = function(a) return not isBoss(a) and not isCast(a) end },
    { "unit", "trigger", L["Auf wem"], "choice", when = function(a) return aura(a) or isCast(a) end,
        tip = L["Auf Ziel und Fokus zählen bei Stärkungszaubern nur Freunde, bei Schwächungszaubern nur Feinde. Mehr erlaubt das Spiel Addons nicht."],
        castTip = L["Der Boss zählt, solange ihn dein Ziel, dessen Ziel, dein Fokus oder eine Namensplakette zeigt."], castName = L["Von wem"] },
    { "mine", "trigger", L["Nur eigene"], "toggle", when = aura, tip = L["Zählt nur, was du selbst gewirkt hast."] },
    { "more", "trigger", L["Weitere Zauber"], "spells", when = aura, tip = L["Die Aura zeigt sich, wenn einer davon wirkt. Einen Eintrag wählen entfernt ihn wieder."] },
    { "hand", "trigger", L["Waffe"], "choice", when = function(a) return a.kind == "weapon" end, values = { { "main", L["Waffenhand"] }, { "off", L["Schildhand"] } } },
    { "src", "trigger", L["Zeiten"], "choice", when = isBoss,
        values = { { "auto", L["automatisch"] }, { "own", L["nur eigene"] }, { "mods", L["nur Bossmod"] } },
        tip = L["Automatisch: Meldet BigWigs oder DBM einen Timer für diese Fähigkeit, gilt der, sonst zählen die Sekunden hier. Bei \"Eigener Timer\" muss dein eigener Text im Timer des Bossmods vorkommen."] },
    { "first", "trigger", L["Erstes Mal nach"], "number", lim = A.LIM.first, when = clocked, tip = L["Sekunden vom Kampfbeginn bis zum ersten Einsatz."] },
    { "every", "trigger", L["Danach alle"], "number", lim = A.LIM.every, when = clocked, tip = L["Sekunden zwischen zwei Einsätzen; 0: nur einmal."] },
    { "lead", "trigger", L["Vorwarnung"], "number", lim = A.LIM.lead, when = isBoss,
        tip = L["So viele Sekunden vorher erscheint die Anzeige; 0: sie ist den ganzen Kampf zu sehen."] },
    { "sign", "trigger", L["Erkennen an"], "choice", when = function(a) return clocked(a) or isCast(a) end,
        tip = L["Welchen Zauber der Boss wirkt, verrät das Spiel nicht, wohl aber, ob er ein Ziel hat, kanalisiert ist und wie lange er dauert. Passt es, zählt die Uhr ab diesem Zauber. Was zu welcher Fähigkeit gehört, zeigt nach dem Kampf die Liste darunter."],
        castTip = L["Zeigt nur solche Zauber. Welcher es ist, liest Amisia nicht, es zeigt nur an, was das Spiel dazu liefert."], castName = L["Welche Zauber"] },
    { "long", "trigger", L["Dauer"], "step", lim = A.LIM.long, fmt = function(v) return v == 0 and L["egal"] or tenths(v) end,
        when = function(a) return clocked(a) and a.sign ~= "none" end,
        tip = L["Nur Zauber, die so lange dauern. Erkannt wird er dann erst an seinem Ende; die Uhr zählt trotzdem ab seinem Beginn."] },
    { "onme", "trigger", L["Nur auf mich"], "toggle", when = isCast, tip = L["Zeigt den Zauber nur, wenn du sein Ziel bist. Der Ton kommt trotzdem bei jedem: wen er trifft, sagt das Spiel nur der Anzeige."] },
    { "aim", "trigger", L["Ziel nennen"], "toggle", when = function(a, shape) return isCast(a) and named(a, shape) end, tip = L["Schreibt hinter den Namen des Zaubers, wen er trifft."] },

    { "look", "look", L["Form"], "choice", when = function(a) return timed(a) or isBoss(a) or a.show ~= "off" end },
    { "x", "look", L["Position"], "place", key2 = "y", tip = L["Von der Bildschirmmitte nach rechts und nach oben. Mit Umschalt in Zehnerschritten."],
        when = function(a) local g = a.group and A.Group(a.group) return not g or g.way == "free" end },
    { "size", "look", L["Größe"], "number", lim = A.LIM.size },
    { "wide", "look", L["Breite in %"], "number", look = true, when = icon, tip = L["100: so breit wie hoch. Das Bild wird zugeschnitten, nicht verzerrt."] },
    { "width", "look", L["Länge"], "number", lim = A.LIM.width, when = function(a, shape) return shape == "bar" or shape == "text" and isCast(a) end },
    { "alpha", "look", L["Deckkraft"], "number", look = true },
    { "faint", "look", L["Blass, wenn weg"], "number", look = true, when = function(a) return (aura(a) or a.kind == "weapon") and a.show == "always" end,
        tip = L["So deutlich steht das Symbol da, solange der Zauber nicht wirkt, in Prozent."] },
    { "zoom", "look", L["Zuschnitt"], "number", look = true, color = "tint", when = function(_, shape) return shape ~= "text" end,
        tip = L["Schneidet den Rand des Symbols weg, in Prozent. Die Farbe daneben färbt das Symbol ein."] },
    { "grey", "look", L["Grau"], "toggle", look = true, when = function(_, shape) return shape ~= "text" end },
    { "swipe", "look", L["Ablaufuhr"], "toggle", look = true, when = icon },
    { "border", "look", L["Rahmen"], "number", look = true, color = "borderColor" },
    { "glow", "look", L["Leuchten"], "choice", look = true, color = "glowColor",
        values = { { "none", L["keins"] }, { "still", L["ruhig"] }, { "pulse", L["pulsierend"] } } },
    { "enter", "look", L["Einblenden"], "choice", look = true, when = function(a) return not timed(a) and a.show ~= "off" end,
        values = { { "none", L["sofort"] }, { "fade", L["sanft"] }, { "zoom", L["mit Zoom"] } } },
    { "layer", "look", L["Ebene"], "choice", look = true, values = { { "low", L["hinten"] }, { "mid", L["Mitte"] }, { "high", L["vorn"] } } },
    { "barTex", "look", L["Balken"], "choice", look = true, color = "barColor", when = bar,
        values = { { "classic", L["klassisch"] }, { "flat", L["glatt"] }, { "smooth", L["glänzend"] }, { "relief", L["erhaben"] } } },
    { "barBack", "look", L["Hintergrund"], "number", look = true, when = bar, tip = L["Wie dunkel der leere Teil des Balkens ist, in Prozent."] },
    { "barIcon", "look", L["Symbol"], "choice", look = true, when = bar, values = { { "left", L["links oder unten"] }, { "right", L["rechts oder oben"] }, { "none", L["keins"] } } },
    { "barUp", "look", L["Senkrecht"], "toggle", look = true, when = bar },
    { "barTurn", "look", L["Andere Richtung"], "toggle", look = true, when = bar, tip = L["Der Balken läuft nach der anderen Seite leer."] },

    { "say", "text", L["Eigener Text"], "line", tip = L["Steht statt des Namens da, zum Beispiel: Weg von der Gruppe!"] },
    { "name", "text", L["Name"], "toggle", look = true, when = function(a, shape) return shape == "bar" and not A.Look(a, "barUp") end },
    { "nameAt", "text", L["Name"], "choice", look = true, when = icon, values = { { "none", L["keiner"] }, { "below", L["unter dem Symbol"] },
        { "above", L["über dem Symbol"] }, { "right", L["rechts daneben"] }, { "left", L["links daneben"] } } },
    { "nameSize", "text", L["Größe des Namens"], "number", look = true, when = named },
    { "nameX", "text", L["Platz des Namens"], "place", key2 = "nameY", look = true, when = named, tip = OFFSET },
    { "time", "text", L["Restzeit"], "toggle", look = true },
    { "timeAt", "text", L["Ort der Zeit"], "choice", look = true, when = function(a, shape) return shape == "icon" and hasTime(a) end, values = { { "center", L["in der Mitte"] },
        { "top", L["oben"] }, { "bottom", L["unten"] }, { "above", L["über dem Symbol"] }, { "below", L["unter dem Symbol"] } } },
    { "timeSize", "text", L["Größe der Zeit"], "number", look = true, when = hasTime },
    { "timeX", "text", L["Platz der Zeit"], "place", key2 = "timeY", look = true, when = hasTime, tip = OFFSET },
    { "warn", "text", L["Farbe unter s"], "number", look = true, color = "warnColor", when = hasTime,
        tip = L["Bleiben weniger Sekunden, bekommt die Zeit die Farbe daneben; 0: nie."] },
    { "count", "text", L["Stapel, Anzahl"], "toggle", look = true, when = counted },
    { "countSize", "text", L["Größe der Zahl"], "number", look = true, when = function(a, shape) return counted(a, shape) and A.Look(a, "count") end },
    { "countX", "text", L["Platz der Zahl"], "place", key2 = "countY", look = true, when = function(a, shape) return counted(a, shape) and A.Look(a, "count") end, tip = OFFSET },
    { "font", "text", L["Schriftart"], "choice", look = true, color = "textColor",
        values = { { "friz", "Friz Quadrata" }, { "arial", "Arial Narrow" }, { "skurri", "Skurri" }, { "morpheus", "Morpheus" } } },
    { "text", "text", L["Schriftgröße"], "number", look = true, tip = L["Alle Texte zusammen, in Prozent der Größe, die zu Symbol oder Balken passt."] },
    { "outline", "text", L["Umriss"], "choice", look = true, values = { { "none", L["Keiner"] }, { "thin", L["Dünn"] }, { "thick", L["Dick"] } } },
    { "shadow", "text", L["Schatten"], "choice", look = true, values = { { "none", L["Keiner"] }, { "soft", L["fein"] }, { "strong", L["kräftig"] } } },

    { "sound", "action", L["Ton"], "choice", values = SOUNDS, when = function(a) return a.kind ~= "weapon" end },
    { "soundEnd", "action", L["Ton am Ende"], "choice", values = SOUNDS, when = aura },
    { "soundAt", "action", L["Ton kommt"], "choice", values = { { "lead", L["bei der Vorwarnung"] }, { "due", L["wenn es so weit ist"] } },
        when = function(a) return isBoss(a) and a.sound ~= "none" end },

    { "on", "load", L["Eingeschaltet"], "toggle" },
    { "group", "load", L["Gruppe"], "choice" },
    { "who", "load", L["Für wen"], "choice", values = { { "me", L["diesen Charakter"] }, { "class", L["diese Klasse"] }, { "all", L["alle Charaktere"] } } },
    { "role", "load", L["Rolle"], "choice", values = { { "all", L["alle"] }, { "tank", L["Tank"] }, { "healer", L["Heiler"] }, { "damage", L["Schaden"] } },
        tip = L["Nur mit dieser Rolle in der Gruppe. Ohne eingetragene Rolle zählt jeder."] },
    { "fight", "load", L["Im Kampf"], "choice", when = function(a) return not isBoss(a) end,
        values = { { "always", L["immer"] }, { "in", L["nur im Kampf"] }, { "out", L["nur außerhalb"] } } },
    { "where", "load", L["Wo"], "choice", values = { { "all", L["überall"] }, { "world", L["offene Welt"] }, { "dungeon", L["Dungeon"] }, { "raid", L["Schlachtzug"] },
        { "pvp", L["Schlachtfeld"] } } },
    { "party", "load", L["Mit wem"], "choice", values = { { "any", L["egal"] }, { "solo", L["allein"] }, { "group", L["in einer Gruppe"] }, { "raid", L["im Schlachtzug"] } } },
}
E.FIELDS = FIELDS

-- What the part Aktionen says about its sound.
local function soundHint(a)
    if aura(a) then return L["Der erste Ton kommt, wenn der Zauber wirkt, der zweite, wenn er endet, auch im Kampf. Das Spiel spielt sie selbst und achtet dabei nicht darauf, von wem der Zauber ist."] end
    if timed(a) then return L["Der Ton kommt, wenn die Abklingzeit vorbei ist."] end
    if isCast(a) then return L["Der Ton kommt, wenn der Zauber beginnt."] end
    if isBoss(a) then return L["\"Testen\" spielt den Ablauf einmal ohne Boss ab."] end
    return L["Für Waffenverzauberungen kennt das Spiel keine Töne."]
end

local picker   -- the client's colour picker was opened for an aura
-- The page hid: the colour picker goes with it.
function E.Hidden()
    if picker and _G.ColorPickerFrame then _G.ColorPickerFrame:Hide() end
    picker = nil
end

-- A small field in a colour that opens the client's colour picker; fn(six hex digits) with every change, the old colour on cancel.
local function swatch(parent, sel, fn)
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
        local before, id, last = self.raw, sel(), self.hex
        local first, busy, more = last, false, false
        local r, g, bl = S.Color(self.hex)
        -- the picker reports every step of the mouse: one change per frame, the last one counts
        local function give(hex)
            if sel() ~= id or hex == last then return end
            last = hex
            if busy then more = true return end
            busy = true
            fn(hex)
            C_Timer.After(0, function()
                busy = false
                if more and sel() == id then fn(last) end
                more = false
            end)
        end
        F:SetupColorPickerAndShow({ r = r, g = g, b = bl, hasOpacity = false,
            swatchFunc = function()
                local x, y, z = F:GetColorRGB()
                give(("%02x%02x%02x"):format(math.floor(x * 255 + 0.5), math.floor(y * 255 + 0.5), math.floor(z * 255 + 0.5)))
            end,
            cancelFunc = function()
                if last == first or sel() ~= id then return end
                last, more = before, false
                fn(before)
            end })
        picker = true
        W.LiftDialog(F)
    end)
    W.Tooltip(b, L["Farbe"], L["Klicken öffnet die Farbwahl des Spiels."])
    return b
end

local function stepper(parent, w, give, lim)
    local c = W.Stepper(parent, w, give)
    c:Configure(lim[1], lim[2], 1)
    return c
end

local function line(parent, w, give, max)
    local c = W.LineEdit(parent, w, give)
    c:SetMaxLetters(max)
    c.SetValue = function(self, v) if not self:HasFocus() then self:SetText(v or "") end end
    return c
end

-- What is still being typed in the fields of an inset belongs to what was chosen: saved before something else is.
function E.Commit(e)
    for _, c in pairs(e.fields) do
        local box = c.edit or c
        if box.HasFocus and box:HasFocus() then box:ClearFocus() end
    end
end

-- The scrolling room for fields in the inset e, between the tabs and the links.
local function room(e, top)
    local sf = CreateFrame("ScrollFrame", nil, e)
    sf:SetPoint("TOPLEFT", P.INSET_PAD, -top)
    sf:SetPoint("BOTTOMRIGHT", -(P.INSET_PAD + T.SCROLL_ROOM), P.FIELDS_BOTTOM)
    local c = CreateFrame("Frame", nil, sf)
    c:SetSize(P.LABEL_W + P.FIELD_W, 10)
    sf:SetScrollChild(c)
    W.Scroll(sf, e)
    e.scroll, e.body = sf, c
    return c
end

local function put(label, control, body, y)
    label:ClearAllPoints()
    label:SetPoint("LEFT", body, "TOPLEFT", 0, y - P.FIELD_ROW / 2)
    control:ClearAllPoints()
    control:SetPoint("LEFT", body, "TOPLEFT", P.LABEL_W, y - P.FIELD_ROW / 2)
end

local function head(e)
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
end

local function links(e, list, row) W.Row(e, list, T.TAB_GAP, P.INSET_PAD, P.INSET_PAD + row * T.CHIP_H, { point = "BOTTOMLEFT" }) end

function E.Build(f, page)
    local e = W.Inset(f)
    head(e)
    local function set(key) return function(v) if page.sel() then A.Set(page.sel(), key, v) end end end
    local function look(key) return function(v) if page.sel() then A.SetLook(page.sel(), key, v) end end end
    e.tabs = {}
    local row = {}
    for i, x in ipairs(TABS) do
        local b = W.Tab(e, x[2], function()
            tab = x[1]
            e.scroll:SetVerticalScroll(0)
            ns.Refresh()
        end)
        W.FitChip(b)
        e.tabs[x[1]], row[i] = b, b
    end
    W.Row(e, row, P.TABS_GAP, P.INSET_PAD - T.TAB_PAD, -P.TABS_Y)
    local body = room(e, P.FIELDS_Y)
    e.fields, e.seconds, e.labels, e.colors = {}, {}, {}, {}
    for _, x in ipairs(FIELDS) do
        local key, kind = x[1], x[4]
        local give, w = x.look and look(key) or set(key), x.color and P.FIELD_W - P.SWATCH_ROOM or P.FIELD_W
        local c
        if kind == "toggle" then
            c = W.Toggle(body, key == "on" and function(v) set("off")(not v) end or give)
        elseif kind == "line" then
            c = line(body, w, give, A.LIM.say)
        elseif kind == "place" then
            local lim = x.look and A.STYLE[key][2] or { -A.LIM.place, A.LIM.place }
            c = stepper(body, P.PLACE_W, give, lim)
            local c2 = stepper(body, P.PLACE_W, x.look and look(x.key2) or set(x.key2), lim)
            c2:SetPoint("LEFT", c, "RIGHT", T.LAYOUT.ITEM_GAP, 0)
            W.Tooltip(c2, x[3], x.tip)
            e.seconds[key] = c2
        elseif kind == "number" then
            c = W.NumberStepper(body, w, give)
            local lim = x.lim or A.STYLE[key][2]
            c:Configure(lim[1], lim[2], 1)
        elseif kind == "step" then
            c = W.Stepper(body, w, give)
            c:Configure(x.lim[1], x.lim[2], 1, x.fmt)
        elseif kind == "spells" then
            c = W.Choice(body, w, function(v)
                local a = A.Get(page.sel())
                if not a then return end
                if v == "add" then return page.pick(a.kind, a.unit, a.id, "more") end
                if v == "none" then return end
                local keep = {}
                for _, id in ipairs(a.more or {}) do if id ~= v then keep[#keep + 1] = id end end
                A.Set(a.id, "more", keep)
            end)
        else
            if key == "sound" or key == "soundEnd" then
                c = W.Choice(body, w, function(v)
                    give(v)
                    A.PlaySound(v)
                end)
            elseif key == "group" then
                c = W.Choice(body, w, function(v) give(v ~= 0 and v or nil) end)
            else
                c = W.Choice(body, w, give)
            end
            if x.values then c:SetValues(x.values) end
        end
        if x.castTip then
            W.Tooltip(c, x[3], function()
                local a = A.Get(page.sel())
                return a and isCast(a) and x.castTip or x.tip
            end)
        elseif x.tip then
            W.Tooltip(c, x[3], x.tip)
        end
        local label = W.Text(body, T.FONT.text, P.LABEL_W - 4)
        label:SetText(x[3])
        e.labels[key], e.fields[key] = label, c
        if x.color then e.colors[key] = swatch(body, page.sel, look(x.color)) end
    end
    e.hint = W.Text(body, T.FONT.hint, P.LABEL_W + P.FIELD_W, true)
    e.hint:SetJustifyV("TOP")
    -- what the boss cast in the last fight, a line each; the names are secret, so nothing here asks how long a line is
    e.seen = {}
    for i = 1, P.SEEN + 1 do
        e.seen[i] = W.Text(body, T.FONT.hint, P.LABEL_W + P.FIELD_W)
        e.seen[i]:SetHeight(P.SEEN_H)
    end
    e.copy = W.Link(e, L["Kopieren"], function()
        local a, why = A.Copy(page.sel())
        if a then page.choose(a.id) elseif why then ns.msg(why) end
    end)
    e.share = W.Link(e, L["Teilen"], function() E.Share("aura", page.sel()) end)
    e.remove = W.Link(e, L["Löschen"], function() E.Remove(page.sel(), page.choose) end)
    links(e, { e.copy, e.share, e.remove }, 0)
    e.spell = W.Link(e, L["Anderer Zauber"], function()
        local a = A.Get(page.sel())
        if a then page.pick(a.kind, a.unit, a.id) end
    end)
    links(e, { e.spell }, 1)
    e.forAll = W.Link(e, L["Aussehen für alle übernehmen"], function()
        local n = A.LookForAll(page.sel())
        ns.msg(n == 1 and L["1 Aura sieht jetzt auch so aus."] or L["%d Auren sehen jetzt auch so aus."]:format(n))
    end)
    W.Tooltip(e.forAll, L["Aussehen für alle übernehmen"], L["Gibt Farben, Rahmen, Leuchten und Schrift dieser Aura allen anderen dieses Charakters. Form, Größe und Platz bleiben."])
    links(e, { e.forAll }, 1)
    e.test = W.Link(e, L["Testen"], function() if page.sel() and not B.Test(page.sel()) then ns.msg(L["Im Bosskampf lässt sich kein Timer testen."]) end end)
    W.Tooltip(e.test, L["Testen"], L["Spielt den Ablauf einmal ohne Boss ab: nach einer Sekunde erscheint die Anzeige, fünf Sekunden später ist es so weit."])
    links(e, { e.test }, 1)
    return e
end

local function seenLine(c)
    local parts = { c.channel and L["kanalisiert"] or c.target and L["mit Ziel"] or L["ohne Ziel"] }
    if c.len and c.done and not c.partial then table.insert(parts, 1, tenths(math.floor(c.len * 10 + 0.5))) end
    if c.len and not c.done then parts[#parts + 1] = L["abgebrochen"] end
    return ("%d:%02d  %s  (%s)"):format(math.floor(c.sec / 60), math.floor(c.sec % 60), c.name, table.concat(parts, ", "))
end
-- The list under the fields of a boss timer from y down; returns where it ends.
local function fillSeen(e, a, y)
    local seen = tab == "trigger" and clocked(a) and C.Seen() or nil
    local n = seen and seen.enc == a.boss and math.min(#seen, P.SEEN) or 0
    for i, fs in ipairs(e.seen) do
        fs:SetShown(n > 0 and i <= n + 1)
        if n > 0 and i <= n + 1 then
            fs:SetText(i == 1 and L["Im letzten Kampf gewirkt:"] or seenLine(seen[i - 1]))
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", 0, y - 8 - (i - 1) * P.SEEN_H)
        end
    end
    if n > 0 and #seen > n then e.seen[n + 1]:SetText(L["... und %d weitere"]:format(#seen - n + 1)) end
    return n > 0 and y - 8 - (n + 1) * P.SEEN_H or y
end

function E.Fill(e, a)
    local shape = S.Look(a)
    e.icon:SetTexture(A.Icon(a))
    e.title:SetText(A.Title(a))
    local foe = isBoss(a) and A.Boss(a.boss)
    e.kind:SetText(foe and ("%s, %s"):format(foe.name, foe.place) or E.KIND[a.kind])
    for key, b in pairs(e.tabs) do b:SetOn(key == tab) end
    e.forAll:SetShown(tab == "look" or tab == "text")
    e.spell:SetShown(tab == "trigger" and a.kind ~= "weapon" and a.kind ~= "cast")
    e.spell:SetText(isBoss(a) and L["Anderer Boss"] or a.kind == "item" and L["Anderer Gegenstand"] or L["Anderer Zauber"])
    W.FitChip(e.spell)
    e.test:SetShown(isBoss(a) and tab == "action")
    e.fields.look:SetValues((isBoss(a) or isCast(a)) and LOOK_BOSS or LOOK)
    e.fields.sign:SetValues(isBoss(a) and SIGNS_BOSS or SIGNS)
    e.fields.show:SetValues(E.ShowOf(a))
    e.fields.unit:SetValues(isCast(a) and { { "boss", L["Boss"] }, { "target", L["Ziel"] }, { "focus", L["Fokus"] } } or a.kind == "debuff" and { { "target", L["Ziel"] }, { "focus", L["Fokus"] } }
        or { { "player", L["ich"] }, { "pet", L["Begleiter"] }, { "target", L["Ziel"] }, { "focus", L["Fokus"] } })
    local list = { { "none", a.more and (#a.more == 1 and L["1 weiterer"] or L["%d weitere"]:format(#a.more)) or L["keine"] }, { "add", L["Hinzufügen ..."] } }
    for _, id in ipairs(a.more or {}) do list[#list + 1] = { id, A.NameOf(id) } end
    e.fields.more:SetValues(list)
    list = { { 0, L["keine"] } }
    for _, g in ipairs(A.Groups()) do list[#list + 1] = { g.id, g.name } end
    e.fields.group:SetValues(list)
    local y = 0
    for _, x in ipairs(FIELDS) do
        local key, c, s, c2 = x[1], e.fields[x[1]], e.colors[x[1]], e.seconds[x[1]]
        local on = x[2] == tab and (not x.when or x.when(a, shape)) and true or false
        e.labels[key]:SetShown(on)
        if x.castName then e.labels[key]:SetText(isCast(a) and x.castName or x[3]) end
        c:SetShown(on)
        if s then s:SetShown(on) end
        if c2 then c2:SetShown(on) end
        if on then
            local v
            if key == "on" then v = not a.off
            elseif key == "more" then v = "none"
            elseif key == "group" then v = a.group or 0
            elseif x.look then v = A.Look(a, key) else v = a[key] end
            if x[4] == "toggle" then c:SetChecked(v == true) else c:SetValue(v) end
            if c2 then c2:SetValue(x.look and A.Look(a, x.key2) or a[x.key2]) end
            put(e.labels[key], c, e.body, y)
            if s then
                s:SetValue(A.Look(a, x.color), P.COLOR[a.kind])
                s:ClearAllPoints()
                s:SetPoint("LEFT", c, "RIGHT", P.SWATCH_ROOM - P.SWATCH, 0)
            end
            y = y - P.FIELD_ROW
        end
    end
    y = fillSeen(e, a, y)
    e.hint:SetShown(tab == "action")
    if tab == "action" then
        e.hint:SetText(soundHint(a))
        e.hint:ClearAllPoints()
        e.hint:SetPoint("TOPLEFT", 0, y - 6)
        y = y - 6 - (e.hint:GetStringHeight() or 40)
    end
    e.body:SetHeight(math.max(10, -y))
end

function E.Remove(id, after)
    local a = id and A.Get(id)
    if not a then return end
    W.Confirm(L["Aura löschen"], L["Die Aura \"%s\" löschen?"]:format(A.Title(a)), L["Löschen"], function()
        A.Remove(a.id)
        if after then after(nil) end
    end)
end

-- A group
function E.BuildGroup(f, page)
    local e = W.Inset(f)
    head(e)
    local body = room(e, P.TABS_Y)
    local function set(key) return function(v) if page.selGroup() then A.SetGroup(page.selGroup(), key, v) end end end
    e.fields, e.labels = {}, {}
    local function field(key, text, c, tip)
        local label = W.Text(body, T.FONT.text, P.LABEL_W - 4)
        label:SetText(text)
        if tip then W.Tooltip(c, text, tip) end
        e.fields[key], e.labels[key] = c, label
    end
    field("on", L["Eingeschaltet"], W.Toggle(body, function(v) set("off")(not v) end))
    field("name", L["Name"], line(body, P.FIELD_W, set("name"), A.LIM.name))
    local lined = W.Choice(body, P.FIELD_W, set("way"))
    lined:SetValues({ { "free", L["frei"] }, { "right", L["Reihe nach rechts"] }, { "left", L["Reihe nach links"] }, { "down", L["Spalte nach unten"] }, { "up", L["Spalte nach oben"] } })
    field("way", L["Anordnung"], lined, L["In einer Reihe oder Spalte rücken geladene Auren zusammen; eine, die gerade nur nicht zu sehen ist, behält ihren Platz."])
    field("gap", L["Abstand"], stepper(body, P.FIELD_W, set("gap"), A.LIM.gap))
    local x = stepper(body, P.PLACE_W, set("x"), { -A.LIM.place, A.LIM.place })
    e.y = stepper(body, P.PLACE_W, set("y"), { -A.LIM.place, A.LIM.place })
    e.y:SetPoint("LEFT", x, "RIGHT", T.LAYOUT.ITEM_GAP, 0)
    field("x", L["Position"], x, L["Der Platz der ersten Aura, von der Bildschirmmitte nach rechts und nach oben."])
    e.hint = W.Text(body, T.FONT.hint, P.LABEL_W + P.FIELD_W, true)
    e.hint:SetJustifyV("TOP")
    e.hint:SetText(L["Solange die Gruppe hier gewählt ist, bewegt Ziehen an einem Muster die ganze Gruppe."])
    e.new = W.Link(e, L["Neue Aura hier"], function(self) page.newMenu(self, page.selGroup()) end)
    e.copy = W.Link(e, L["Kopieren"], function()
        local g, why = A.CopyGroup(page.selGroup())
        if g then page.chooseGroup(g.id) elseif why then ns.msg(why) end
    end)
    e.share = W.Link(e, L["Teilen"], function() E.Share("group", page.selGroup()) end)
    links(e, { e.new, e.copy, e.share }, 1)
    e.open = W.Link(e, L["Auflösen"], function()
        A.RemoveGroup(page.selGroup(), false)
        page.chooseGroup(nil)
    end)
    W.Tooltip(e.open, L["Auflösen"], L["Die Gruppe verschwindet, ihre Auren bleiben."])
    e.remove = W.Link(e, L["Mit Auren löschen"], function() E.RemoveGroup(page.selGroup(), page.chooseGroup) end)
    links(e, { e.open, e.remove }, 0)
    return e
end

function E.FillGroup(e, g)
    local n = #A.Members(g.id)
    e.icon:SetTexture(P.GROUP_ICON)
    e.title:SetText(g.name)
    e.kind:SetText(n == 1 and L["Gruppe, 1 Aura"] or L["Gruppe, %d Auren"]:format(n))
    e.fields.on:SetChecked(not g.off)
    for _, key in ipairs({ "name", "way", "gap", "x" }) do e.fields[key]:SetValue(g[key]) end
    e.y:SetValue(g.y)
    local y, row = 0, g.way ~= "free"
    for _, key in ipairs({ "on", "name", "way", "gap", "x" }) do
        local on = row or key ~= "gap" and key ~= "x"
        e.labels[key]:SetShown(on)
        e.fields[key]:SetShown(on)
        if on then
            put(e.labels[key], e.fields[key], e.body, y)
            y = y - P.FIELD_ROW
        end
    end
    e.y:SetShown(row)
    e.hint:ClearAllPoints()
    e.hint:SetPoint("TOPLEFT", 0, y - 6)
    e.body:SetHeight(-y + 6 + (e.hint:GetStringHeight() or 30))
end

function E.RemoveGroup(id, after)
    local g = id and A.Group(id)
    if not g then return end
    W.Confirm(L["Gruppe löschen"], L["Die Gruppe \"%s\" mit allen Auren darin löschen?"]:format(g.name), L["Löschen"], function()
        A.RemoveGroup(id, true)
        if after then after(nil) end
    end)
end

-- The window with the text to copy, or an empty one to paste into.
local win
local function window()
    if win then return win end
    win = W.Window("AmisiaAuraShare", P.SHARE_W, P.SHARE_H, { strata = "FULLSCREEN_DIALOG" })
    win:SetPoint("CENTER")
    win.hint = W.Text(win, T.FONT.text, P.SHARE_W - 2 * T.WINDOW_PAD, true)
    win.hint:SetPoint("TOPLEFT", T.WINDOW_PAD, -(T.TITLE_H + 10))
    win.area = W.EditArea(win)
    win.area:SetPoint("TOPLEFT", T.WINDOW_PAD, -(T.TITLE_H + 44))
    win.area:SetPoint("BOTTOMRIGHT", -T.WINDOW_PAD, 44)
    win.ok = W.Button(win, L["Einfügen"], 100, function()
        local n, first = A.Import(win.area.box:GetText())
        if not n then return ns.msg(first) end
        win:Hide()
        ns.msg(n == 1 and L["1 Aura eingefügt."] or L["%d Auren eingefügt."]:format(n))
        if win.after then win.after(first) end
    end)
    win.ok:SetPoint("BOTTOMRIGHT", -T.WINDOW_PAD, 14)
    win.area.box:SetScript("OnTextChanged", function(self, byUser)
        if byUser and win.text then
            self:SetText(win.text)
            self:HighlightText()
        end
    end)
    return win
end
function E.Share(what, id)
    local text, why = A.Export(what, id)
    if not text then return ns.msg(why) end
    local w = window()
    w.text = text
    w:SetTitle(L["Auras teilen"])
    w.hint:SetText(L["Mit Strg+C kopieren. Der Text enthält nur diese Auren, nichts über dich."])
    w.ok:Hide()
    w.area.box:SetText(text)
    w:Show()
    if w.Raise then w:Raise() end
    w.area.box:SetFocus()
    w.area.box:HighlightText()
    return w
end
function E.Paste(after)
    local w = window()
    w.text, w.after = nil, after
    w:SetTitle(L["Auras einfügen"])
    w.hint:SetText(L["Text mit Strg+V einfügen. Die Auren kommen in eine neue Gruppe, deine bisherigen bleiben."])
    w.ok:Show()
    w.area.box:SetText("")
    w:Show()
    if w.Raise then w:Raise() end
    w.area.box:SetFocus()
    return w
end
end)
