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
    weapon = L["Waffenverzauberung"], cast = L["Laufender Zauber"], power = L["Leben und Ressource"], combo = L["Combopunkte"], swing = L["Schwungtimer"],
    gcd = L["Globale Abklingzeit"], totem = L["Totem"], spell = L["Zauber-Zustand"], state = L["Zustand"], list = L["Aurenreihe"] }
E.SHOW = {
    aura = { { "on", L["wenn er wirkt"] }, { "off", L["wenn er fehlt"] }, { "always", L["immer"] } },
    cd = { { "on", L["wenn bereit"] }, { "off", L["während der Abklingzeit"] }, { "always", L["immer"] } },
    weapon = { { "on", L["wenn sie wirkt"] }, { "off", L["wenn sie fehlt"] }, { "always", L["immer"] } },
    totem = { { "on", L["wenn es steht"] }, { "off", L["wenn keins steht"] } },
    state = { { "on", L["wenn es zutrifft"] }, { "off", L["wenn es nicht zutrifft"] } },
}
function E.ShowOf(a) return a.kind == "totem" and E.SHOW.totem or (a.kind == "spell" or a.kind == "state") and E.SHOW.state or (a.kind == "cd" or a.kind == "item") and E.SHOW.cd or a.kind == "weapon" and E.SHOW.weapon or E.SHOW.aura end
local LOOK = { { "icon", L["Symbol"] }, { "bar", L["Balken"] }, { "text", L["Text"] } }
local LOOK_LIST = { LOOK[1], LOOK[2] }
local SOUNDS = { { "none", L["keiner"] }, { "warning", L["Schlachtzugswarnung"] }, { "ready", L["Bereitschaftscheck"] }, { "alarm", L["Wecker"] },
    { "clock", L["Wecker, leise"] }, { "bell", L["Glocke"] }, { "whisper", L["Bosswarnung"] }, { "emote", L["Bossruf"] }, { "ping", L["Kartensignal"] },
    { "tick", L["Countdown"] }, { "queue", L["Warteschlange"] }, { "quest", L["Quest fertig"] }, { "level", L["Stufenaufstieg"] }, { "coin", L["Münzen"] }, { "invite", L["Einladung"] },
    { "tell", L["Flüstern"] }, { "role", L["Rollenabfrage"] }, { "loot", L["Epische Beute"] } }

local TABS = { { "trigger", L["Auslöser"] }, { "look", L["Anzeige"] }, { "text", L["Text"] }, { "action", L["Aktionen"] }, { "load", L["Laden"] } }
local tab = "trigger"   -- the part of the fields that shows
function E.Tab() return tab end

-- The fields: { key, part, label, kind, ... }. kind "head" (a heading, shown with the first field under it), "choice" (values), "toggle", "number" (lim),
-- "line" (max), "place" (key and key2: two steppers), "spells", "pick" (something chosen from the list on the right); look = true: one of A.STYLE;
-- color = the key of a colour beside it; when(a, shape) = shown for that aura; none = saved as nil.
local function aura(a) return a.kind == "buff" or a.kind == "debuff" end
local function isList(a) return a.kind == "list" end
local function timed(a) return a.kind == "cd" or a.kind == "item" end
local function isBoss(a) return a.kind == "boss" end
local function isCast(a) return a.kind == "cast" end
local function isPower(a) return a.kind == "power" end
local function client(a) return aura(a) or isList(a) or a.kind == "weapon" end   -- drawn by the client
local function clocked(a) return a.kind == "boss" and a.src ~= "mods" end   -- goes by its own seconds, at least until a boss mod speaks
local SIGNS = { { "any", L["jeder Zauber"] }, { "target", L["mit Ziel"] }, { "free", L["ohne Ziel"] }, { "channel", L["kanalisiert"] } }
local SIGNS_BOSS = { { "none", L["nichts, nur die Uhr"] }, { "any", L["jeder Zauber nahe der Zeit"] }, SIGNS[2], SIGNS[3], SIGNS[4] }
-- tenths of a second as the player reads them
local function tenths(v) return L["%d,%d s"]:format(math.floor(v / 10), v % 10) end
local function bar(_, shape) return shape == "bar" end
local function icon(_, shape) return shape == "icon" end
local function pictured(a, shape) return shape == "icon" or shape == "bar" and A.Look(a, "barIcon") ~= "none" end
local function counted(a, shape) return (aura(a) or isList(a) or a.kind == "item" or a.kind == "cd") and shape ~= "text" end
local function hasTime(a) return A.Look(a, "time") and ns.AuraArt.Timed(a) end
local function runs(a) return hasTime(a) and a.kind ~= "power" and a.kind ~= "combo" and a.kind ~= "state" end   -- a time, not a number
local function named(a, shape) return shape == "text" and ns.AuraArt.Named(a) or shape == "bar" and not A.Look(a, "barUp") and A.Look(a, "name") or shape == "icon" and A.Look(a, "nameAt") ~= "none" end
local function noted(a) return a.note ~= nil end
local function bordered(a) return A.Look(a, "border") > 0 or A.Look(a, "dispel") end
local function glows(a) return A.Look(a, "glow") ~= "none" end
local function own(a) local g = a.group and A.Group(a.group) return not g or g.way == "free" end   -- stands by itself, not in a row
local OFFSET = L["Vom üblichen Platz nach rechts und nach oben. Mit \"Verschieben\" lässt sich der Text auch mit der Maus ziehen."]
local ANY = { "any", L["egal"] }
local YES_NO = { ANY, { "yes", L["ja"] }, { "no", L["nein"] } }
E.ANCHORS = { { "screen", L["Bildschirm"] }, { "mouse", L["Mauszeiger"] }, { "plate", L["Namensschild des Ziels"] }, { "player", L["Spielerrahmen"] }, { "target", L["Zielrahmen"] }, { "frame", L["Rahmen wählen ..."] } }
E.ANCHOR_TIP = L["Wovon der Platz zählt. Am Namensschild ist die Aura nur zu sehen, solange das Ziel eins hat. \"Rahmen wählen\" nimmt den Rahmen, auf den du als Nächstes klickst, auch von anderen Addons."]
local FIELDS = {
    { "what", "trigger", L["Was"], "choice", when = function(a) return A.WHAT[a.kind] ~= nil end },
    { "harm", "trigger", L["Schädliche"], "toggle", when = isList, tip = L["An: Schwächungszauber. Aus: Stärkungszauber."] },
    { "show", "trigger", L["Zu sehen"], "choice", when = function(a)
        return aura(a) or timed(a) or a.kind == "weapon" or a.kind == "totem" or a.kind == "spell" or a.kind == "state" and a.what ~= "always" end },
    { "unit", "trigger", L["Auf wem"], "choice", when = function(a) return aura(a) or isCast(a) or isPower(a) or isList(a) end,
        tip = L["Auf Ziel und Fokus zählen bei Stärkungszaubern nur Freunde, bei Schwächungszaubern nur Feinde. Mehr erlaubt das Spiel Addons nicht."],
        castTip = L["Der Boss zählt, solange ihn dein Ziel, dessen Ziel, dein Fokus oder eine Namensplakette zeigt."], castName = L["Von wem"] },
    { "cut", "trigger", L["Wann"], "choice", when = isPower, values = { { "none", L["immer"] }, { "below", L["nur unter"] }, { "above", L["nur ab"] } },
        tip = L["Zeigt die Aura erst unter oder ab so viel Prozent, auch im Kampf. Ein Ton geht dabei nicht: den Wert kennt nur die Anzeige des Spiels."] },
    { "limit", "trigger", L["Grenze"], "number", lim = A.LIM.limit, when = function(a) return isPower(a) and a.cut ~= "none" or a.kind == "state" and a.limit ~= nil end,
        tip = L["Leben, Ressource und Haltbarkeit in Prozent, bei den Taschen freie Plätze."] },
    { "from", "trigger", L["Ab Punkten"], "number", lim = A.LIM.from, when = function(a) return a.kind == "combo" end, tip = L["Zeigt die Aura erst ab so vielen Combopunkten; 0: immer."] },
    { "slot", "trigger", L["Totem"], "choice", when = function(a) return a.kind == "totem" end, values = { { 1, L["Feuer"] }, { 2, L["Erde"] }, { 3, L["Wasser"] }, { 4, L["Luft"] } } },
    { "mine", "trigger", L["Nur eigene"], "toggle", when = aura, tip = L["Zählt nur, was du selbst gewirkt hast."] },
    { "longest", "trigger", L["Höchstens s"], "number", lim = A.LIM.longest, when = function(a) return isList(a) and a.what == "short" end, tip = L["Nur Auren, die insgesamt höchstens so viele Sekunden dauern."] },
    { "more", "trigger", L["Weitere Zauber"], "spells", when = function(a) return aura(a) or isList(a) end, tip = L["Die Aura zeigt sich, wenn einer davon wirkt. Einen Eintrag wählen entfernt ihn wieder."],
        castName = L["Zauber"], castTip = L["Nur diese Zauber, oder mit \"Diese nicht\" alle anderen. Einzelne Schwächungszauber auf dir selbst lässt das Spiel nicht aussuchen."] },
    { "without", "trigger", L["Diese nicht"], "toggle", when = function(a) return isList(a) and a.more ~= nil end },
    { "order", "trigger", L["Reihenfolge"], "choice", when = isList, values = { { "usual", L["wie im Spiel"] }, { "time", L["nach Restzeit"] }, { "name", L["nach Name"] }, { "new", L["neueste zuerst"] } } },
    { "back", "trigger", L["Umgekehrt"], "toggle", when = isList },
    { "max", "trigger", L["Höchstens"], "number", lim = A.LIM.many, when = isList, tip = L["So viele Auren höchstens."] },
    { "useOnly", "trigger", L["Nur einsetzbar"], "toggle", when = function(a) return a.kind == "cd" end, tip = L["Zeigt die Abklingzeit nur, solange der Zauber auch sonst geht: genug Mana, richtige Haltung, Überwältigen nach einem Ausweichen."] },
    { "gcd", "trigger", L["Globale mit"], "toggle", when = function(a) return a.kind == "cd" end, tip = L["Lässt auch die globale Abklingzeit über das Symbol laufen."] },
    { "few", "trigger", L["Nur unter Anzahl"], "number", lim = A.LIM.few, when = function(a) return a.kind == "item" and a.item > 19 end, tip = L["Zeigt den Gegenstand nur, wenn weniger davon in den Taschen sind; 0: immer."] },
    { "hand", "trigger", L["Waffe"], "choice", when = function(a) return a.kind == "weapon" or a.kind == "swing" end },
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

    { "hPlace", "look", L["Form und Platz"], "head" },
    { "look", "look", L["Form"], "choice" },
    { "x", "look", L["Position"], "place", key2 = "y", tip = L["Von der Bildschirmmitte nach rechts und nach oben. Mit Umschalt in Zehnerschritten."], when = own },
    { "anchor", "look", L["Bezugspunkt"], "choice", when = own, values = E.ANCHORS, tip = E.ANCHOR_TIP },
    { "size", "look", L["Größe"], "number", lim = A.LIM.size },
    { "wide", "look", L["Breite in %"], "number", look = true, when = icon, tip = L["100: so breit wie hoch. Das Bild wird zugeschnitten, nicht verzerrt."] },
    { "width", "look", L["Länge"], "number", lim = A.LIM.width, when = function(a, shape) return shape == "bar" or shape == "text" and isCast(a) end },
    { "way", "look", L["Richtung"], "choice", when = isList, values = { { "right", L["nach rechts"] }, { "left", L["nach links"] }, { "down", L["nach unten"] }, { "up", L["nach oben"] } } },
    { "line", "look", L["Je Zeile"], "number", lim = A.LIM.many, when = isList, tip = L["Nach so vielen beginnt die nächste Zeile oder Spalte."] },
    { "turn", "look", L["Zeilen andersrum"], "toggle", when = isList, tip = L["Neue Zeilen wachsen nach oben statt nach unten, neue Spalten nach links statt nach rechts."] },
    { "gap", "look", L["Abstand"], "number", lim = A.LIM.gap, when = function(a, shape) return isList(a) or a.kind == "combo" and shape == "bar" end },
    { "alpha", "look", L["Deckkraft"], "number", look = true },
    { "faint", "look", L["Blass, wenn weg"], "number", look = true, when = function(a) return (aura(a) or a.kind == "weapon") and a.show == "always" end,
        tip = L["So deutlich steht das Symbol da, solange der Zauber nicht wirkt, in Prozent."] },
    { "layer", "look", L["Ebene"], "choice", look = true, values = { { "low", L["hinten"] }, { "mid", L["Mitte"] }, { "high", L["vorn"] } } },
    { "mouse", "look", L["Tooltip"], "toggle", when = function(a) return aura(a) or isList(a) end, tip = L["Zeigt den Zauber, wenn die Maus darauf steht. Eigene Stärkungszauber entfernt dann ein Rechtsklick, wo das Spiel es erlaubt."] },

    { "hIcon", "look", L["Symbol"], "head" },
    { "pic", "look", L["Bild"], "pick", when = pictured, tip = L["Ein anderes Symbol, oder ein Bild des Spiels über seine Nummer oder seinen Pfad (Interface\\...)."] },
    { "zoom", "look", L["Zuschnitt"], "number", look = true, color = "tint", when = pictured,
        tip = L["Schneidet den Rand des Symbols weg, in Prozent. Die Farbe daneben färbt das Symbol ein."] },
    { "round", "look", L["Rund"], "toggle", look = true, when = icon },
    { "turnBy", "look", L["Drehung"], "number", look = "turn", when = pictured, tip = L["In Grad, gegen den Uhrzeigersinn."] },
    { "flip", "look", L["Gespiegelt"], "toggle", look = true, when = pictured },
    { "add", "look", L["Leuchtend"], "toggle", look = true, when = pictured, tip = L["Mischt das Bild hell in den Hintergrund; Schwarz wird durchsichtig."] },
    { "grey", "look", L["Grau"], "toggle", look = true, when = pictured },
    { "greyRun", "look", L["Grau, wenn läuft"], "toggle", look = true, when = function(a, shape) return timed(a) and pictured(a, shape) end, tip = L["Nimmt dem Symbol die Farbe, solange die Abklingzeit läuft."] },
    { "tintRange", "look", L["Rot, wenn zu weit"], "toggle", look = true, when = function(a, shape) return a.kind == "cd" and pictured(a, shape) end, tip = L["Färbt das Symbol, wenn dein Ziel außer Reichweite des Zaubers ist."] },
    { "tintPoor", "look", L["Blau ohne Mana"], "toggle", look = true, when = function(a, shape) return a.kind == "cd" and pictured(a, shape) end, tip = L["Färbt das Symbol, wenn Mana, Wut oder Energie nicht reichen."] },

    { "hSwipe", "look", L["Ablaufuhr"], "head" },
    { "swipe", "look", L["Ablaufuhr"], "toggle", look = true, when = icon },
    { "swipeDark", "look", L["Deckkraft"], "number", look = true, color = "swipeColor", when = function(a, shape) return shape == "icon" and A.Look(a, "swipe") end },
    { "swipeTurn", "look", L["Umgekehrt"], "toggle", look = true, when = function(a, shape) return shape == "icon" and A.Look(a, "swipe") end, tip = L["Deckt zu statt auf, oder andersherum."] },
    { "swipeEdge", "look", L["Helle Kante"], "toggle", look = true, when = function(a, shape) return shape == "icon" and A.Look(a, "swipe") end },

    { "hBar", "look", L["Balken"], "head" },
    { "barTex", "look", L["Balken"], "choice", look = true, color = "barColor", when = bar,
        values = { { "classic", L["klassisch"] }, { "flat", L["glatt"] }, { "smooth", L["glänzend"] }, { "relief", L["erhaben"] }, { "raid", L["Schlachtzug"] }, { "raidlow", L["Schlachtzug, flach"] } } },
    { "barFade", "look", L["Farbverlauf"], "toggle", look = true, color = "barEnd", when = bar, tip = L["Die Farbe geht zum Ende hin in die daneben über, bei Combopunkten von Feld zu Feld."] },
    { "barBack", "look", L["Hintergrund"], "number", look = true, color = "barBackColor", when = bar, tip = L["Wie dunkel der leere Teil des Balkens ist, in Prozent."] },
    { "barIcon", "look", L["Symbol"], "choice", look = true, when = bar, values = { { "left", L["links oder unten"] }, { "right", L["rechts oder oben"] }, { "none", L["keins"] } } },
    { "barGap", "look", L["Abstand Symbol"], "number", look = true, when = function(a, shape) return shape == "bar" and A.Look(a, "barIcon") ~= "none" end },
    { "barUp", "look", L["Senkrecht"], "toggle", look = true, when = bar },
    { "barTurn", "look", L["Andere Richtung"], "toggle", look = true, when = function(a, shape) return shape == "bar" and a.kind ~= "combo" end, tip = L["Der Balken läuft nach der anderen Seite leer."] },
    { "barFill", "look", L["Füllt sich"], "toggle", look = true, when = function(a, shape) return shape == "bar" and not isPower(a) and a.kind ~= "combo" end, tip = L["Der Balken wird voll statt leer."] },
    { "barSpark", "look", L["Funke"], "toggle", look = true, when = function(a, shape) return shape == "bar" and a.kind ~= "combo" end, tip = L["Ein heller Strich am Ende des Balkens."] },
    { "barParts", "look", L["Teilstriche"], "number", look = true, when = function(a, shape) return shape == "bar" and a.kind ~= "combo" end, tip = L["Teilt den Balken in so viele gleiche Teile; 0: keine Striche."] },

    { "hEdge", "look", L["Rahmen und Leuchten"], "head" },
    { "border", "look", L["Rahmen"], "number", look = true, color = "borderColor" },
    { "borderPad", "look", L["Rahmenabstand"], "number", look = true, when = bordered },
    { "borderFade", "look", L["Rahmendeckkraft"], "number", look = true, when = bordered },
    { "dispel", "look", L["Farbe der Art"], "toggle", look = true, when = function(a) return a.kind == "debuff" or isList(a) and a.harm end, tip = L["Der Rahmen zeigt, ob es Magie, Fluch, Krankheit oder Gift ist."] },
    { "glow", "look", L["Leuchten"], "choice", look = true, color = "glowColor",
        values = { { "none", L["keins"] }, { "still", L["ruhig"] }, { "pulse", L["pulsierend"] }, { "proc", L["wie die Aktionsleiste"] } } },
    { "glowSize", "look", L["Leuchtgröße"], "number", look = true, when = glows },
    { "stacks", "look", L["Leuchten ab"], "number", lim = A.LIM.stacks, when = function(a) return aura(a) and a.show ~= "off" and glows(a) end, tip = L["Leuchtet erst ab so vielen Stapeln, dann ruhig; 0: immer."] },

    { "hMove", "look", L["Bewegung"], "head" },
    { "enter", "look", L["Einblenden"], "choice", look = true, when = function(a) return not timed(a) and not isPower(a) and (a.show ~= "off" or not client(a)) end,
        values = { { "none", L["sofort"] }, { "fade", L["sanft"] }, { "zoom", L["mit Zoom"] }, { "slide", L["von oben"] }, { "spin", L["mit Drehung"] } } },
    { "move", "look", L["Dauernd"], "choice", look = true, values = { { "none", L["ruhig"] }, { "pulse", L["pulsieren"] }, { "bob", L["schweben"] }, { "wobble", L["wackeln"] }, { "blink", L["blinken"] }, { "spin", L["drehen"] } } },
    { "moveSpeed", "look", L["Tempo in %"], "number", look = true, when = function(a) return A.Look(a, "move") ~= "none" end },

    { "hName", "text", L["Name"], "head" },
    { "say", "text", L["Eigener Text"], "line", max = A.LIM.say, tip = L["Steht statt des Namens da, zum Beispiel: Weg von der Gruppe!"] },
    { "name", "text", L["Name"], "toggle", look = true, when = function(a, shape) return shape == "bar" and not A.Look(a, "barUp") or shape == "text" and hasTime(a) end },
    { "nameAt", "text", L["Name"], "choice", look = true, when = icon, values = { { "none", L["keiner"] }, { "below", L["unter dem Symbol"] },
        { "above", L["über dem Symbol"] }, { "right", L["rechts daneben"] }, { "left", L["links daneben"] }, { "mid", L["in der Mitte"] } } },
    { "nameSide", "text", L["Ausrichtung"], "choice", look = true, when = function(a, shape) return shape == "bar" and named(a, shape) end, values = { { "left", L["links"] }, { "center", L["in der Mitte"] }, { "right", L["rechts"] } } },
    { "nameSize", "text", L["Namensgröße"], "number", look = true, color = "nameColor", when = named },
    { "nameX", "text", L["Platz des Namens"], "place", key2 = "nameY", look = true, when = named, tip = OFFSET },

    { "hTime", "text", L["Zeit und Wert"], "head" },
    { "time", "text", L["Restzeit"], "toggle", look = true, when = function(a) return ns.AuraArt.Timed(a) end, castName = L["Wert"] },
    { "valueAs", "text", L["Als"], "choice", look = true, when = function(a) return isPower(a) and hasTime(a) end, values = { { "percent", L["Prozent"] }, { "number", L["Zahl"] }, { "both", L["Zahl und Prozent"] } } },
    { "timeAs", "text", L["Schreibweise"], "choice", look = true, when = runs, values = { { "short", "2m" }, { "clock", "1:31" }, { "secs", "91" } } },
    { "timeTenths", "text", L["Zehntel unter s"], "number", look = true, when = runs, tip = L["Bleiben weniger Sekunden, stehen Zehntel da; 0: nie."] },
    { "timeFrom", "text", L["Erst unter s"], "number", look = true, when = runs, tip = L["Die Zeit steht erst da, wenn weniger Sekunden bleiben; 0: immer."] },
    { "timeAt", "text", L["Ort der Zeit"], "choice", look = true, when = function(a, shape) return shape == "icon" and hasTime(a) end, values = { { "center", L["in der Mitte"] },
        { "top", L["oben"] }, { "bottom", L["unten"] }, { "above", L["über dem Symbol"] }, { "below", L["unter dem Symbol"] } } },
    { "timeSize", "text", L["Größe der Zeit"], "number", look = true, when = hasTime },
    { "timeX", "text", L["Platz der Zeit"], "place", key2 = "timeY", look = true, when = hasTime, tip = OFFSET },
    { "warn", "text", L["Farbe unter s"], "number", look = true, color = "warnColor", when = function(a, shape) return runs(a) or isPower(a) and shape == "bar" and not A.Look(a, "barFade") end,
        tip = L["Bleiben weniger Sekunden, bekommt die Zeit die Farbe daneben; 0: nie."], castName = L["Farbe unter %"], castTip = L["Unter so viel Prozent bekommt der Balken die Farbe daneben; 0: nie."] },

    { "hCount", "text", L["Stapel, Anzahl"], "head" },
    { "count", "text", L["Stapel, Anzahl"], "toggle", look = true, when = counted },
    { "countAt", "text", L["Ecke"], "choice", look = true, when = function(a, shape) return counted(a, shape) and A.Look(a, "count") end,
        values = { { "br", L["unten rechts"] }, { "bl", L["unten links"] }, { "tr", L["oben rechts"] }, { "tl", L["oben links"] }, { "mid", L["in der Mitte"] } } },
    { "countSize", "text", L["Größe der Zahl"], "number", look = true, color = "countColor", when = function(a, shape) return counted(a, shape) and A.Look(a, "count") end },
    { "countX", "text", L["Platz der Zahl"], "place", key2 = "countY", look = true, when = function(a, shape) return counted(a, shape) and A.Look(a, "count") end, tip = OFFSET },

    { "hNote", "text", L["Zusatztext"], "head" },
    { "note", "text", L["Zusatztext"], "line", max = A.LIM.say, tip = L["Ein weiterer Text neben Name und Zeit, frei zu platzieren."] },
    { "noteAt", "text", L["Wohin"], "choice", look = true, when = noted, values = { { "above", L["darüber"] }, { "below", L["darunter"] }, { "right", L["rechts daneben"] }, { "left", L["links daneben"] }, { "mid", L["in der Mitte"] } } },
    { "noteSize", "text", L["Größe"], "number", look = true, color = "noteColor", when = noted },
    { "noteX", "text", L["Platz"], "place", key2 = "noteY", look = true, when = noted, tip = OFFSET },

    { "hFont", "text", L["Schrift"], "head" },
    { "font", "text", L["Schriftart"], "choice", look = true, color = "textColor",
        values = { { "friz", "Friz Quadrata" }, { "arial", "Arial Narrow" }, { "skurri", "Skurri" }, { "morpheus", "Morpheus" } } },
    { "text", "text", L["Schriftgröße"], "number", look = true, tip = L["Alle Texte zusammen, in Prozent der Größe, die zu Symbol oder Balken passt."] },
    { "outline", "text", L["Umriss"], "choice", look = true, values = { { "none", L["Keiner"] }, { "thin", L["Dünn"] }, { "thick", L["Dick"] } } },
    { "shadow", "text", L["Schatten"], "choice", look = true, values = { { "none", L["Keiner"] }, { "soft", L["fein"] }, { "strong", L["kräftig"] } } },

    { "sound", "action", L["Ton"], "choice", values = SOUNDS, when = function(a) return a.sound ~= nil end },
    { "soundMore", "action", L["Ton bei Stapel"], "choice", values = SOUNDS, when = aura, tip = L["Kommt jedes Mal, wenn ein Stapel dazukommt."] },
    { "soundEnd", "action", L["Ton am Ende"], "choice", values = SOUNDS, when = aura },
    { "soundAt", "action", L["Ton kommt"], "choice", values = { { "lead", L["bei der Vorwarnung"] }, { "due", L["wenn es so weit ist"] } },
        when = function(a) return isBoss(a) and (a.sound ~= "none" or a.talk) end },
    { "talk", "action", L["Vorlesen"], "toggle", when = function(a) return a.sound ~= nil and not aura(a) end, tip = L["Die Stimme des Spiels liest deinen eigenen Text oder den Namen vor. Stimme und Tempo stellst du in den Optionen des Spiels unter Text zu Sprache ein."] },
    { "channel", "action", L["Tonkanal"], "choice", when = function(a) return a.sound ~= nil end, none = "Master",
        values = { { "Master", L["Gesamt"] }, { "SFX", L["Effekte"] }, { "Music", L["Musik"] }, { "Ambience", L["Umgebung"] }, { "Dialog", L["Dialog"] } } },

    { "hLoad", "load", L["Geladen"], "head" },
    { "on", "load", L["Eingeschaltet"], "toggle" },
    { "group", "load", L["Gruppe"], "choice" },
    { "who", "load", L["Für wen"], "choice", values = { { "me", L["diesen Charakter"] }, { "class", L["diese Klasse"] }, { "all", L["alle Charaktere"] } } },
    { "role", "load", L["Rolle"], "choice", values = { { "all", L["alle"] }, { "tank", L["Tank"] }, { "healer", L["Heiler"] }, { "damage", L["Schaden"] } },
        tip = L["Nur mit dieser Rolle in der Gruppe. Ohne eingetragene Rolle zählt jeder."] },
    { "where", "load", L["Wo"], "choice", values = { { "all", L["überall"] }, { "world", L["offene Welt"] }, { "dungeon", L["Dungeon"] }, { "raid", L["Schlachtzug"] },
        { "pvp", L["Schlachtfeld"] } } },
    { "zone", "load", L["Zone"], "line", max = A.LIM.zone, tip = L["Nur in dieser Zone oder diesem Ort, mehrere mit Komma. Leer: überall."] },
    { "party", "load", L["Mit wem"], "choice", values = { { "any", L["egal"] }, { "solo", L["allein"] }, { "group", L["in einer Gruppe"] }, { "raid", L["im Schlachtzug"] } } },
    { "lvMin", "load", L["Ab Stufe"], "number", lim = A.LIM.level, zero = true, tip = L["0: egal."] },
    { "lvMax", "load", L["Bis Stufe"], "number", lim = A.LIM.level, zero = true, tip = L["0: egal."] },
    { "needs", "load", L["Nur gelernt"], "pick", tip = L["Nur, wenn dieser Zauber im Zauberbuch steht, zum Beispiel einer aus deinen Talenten."] },

    { "hGate", "load", L["Nur zu sehen"], "head" },
    { "fight", "load", L["Im Kampf"], "choice", when = function(a) return not isBoss(a) end,
        values = { { "always", L["immer"] }, { "in", L["nur im Kampf"] }, { "out", L["nur außerhalb"] } } },
    { "enc", "load", L["Bei Boss"], "pick", when = function(a) return not isBoss(a) end, tip = L["Nur während des Kampfs gegen diesen Boss."] },
    { "foe", "load", L["Mit Ziel"], "choice", none = "any", values = { ANY, { "some", L["irgendeins"] }, { "enemy", L["ein Feind"] }, { "friend", L["ein Freund"] }, { "none", L["keins"] } } },
    { "mount", "load", L["Beritten"], "choice", none = "any", values = YES_NO },
    { "stealth", "load", L["Getarnt"], "choice", none = "any", values = YES_NO },
    { "alive", "load", L["Am Leben"], "choice", none = "any", values = YES_NO },
    { "form", "load", L["Haltung, Gestalt"], "number", lim = A.LIM.form, zero = true, tip = L["Die Nummer auf deiner Haltungsleiste, zum Beispiel 1 für Kampfhaltung oder Bärengestalt; 0: egal."] },
}
E.FIELDS = FIELDS

-- What the part Aktionen says about its sound.
local function soundHint(a)
    if aura(a) then return L["Der erste Ton kommt, wenn der Zauber wirkt, der zweite, wenn er endet, auch im Kampf. Das Spiel spielt sie selbst und achtet dabei nicht darauf, von wem der Zauber ist."] end
    if timed(a) then return L["Der Ton kommt, wenn die Abklingzeit vorbei ist."] end
    if a.kind == "swing" then return L["Der Ton kommt, wenn der nächste Schlag bereit ist."] end
    if a.kind == "spell" or a.kind == "state" then return L["Der Ton kommt, sobald die Anzeige erscheint."] end
    if isCast(a) then return L["Der Ton kommt, wenn der Zauber beginnt."] end
    if isBoss(a) then return L["\"Testen\" spielt den Ablauf einmal ohne Boss ab."] end
    if a.kind == "weapon" then return L["Für Waffenverzauberungen kennt das Spiel keine Töne."] end
    return L["Hier geht kein Ton: den Wert kennt nur die Anzeige des Spiels, nicht Amisia."]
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

-- Whether a field has its second name and explanation (castName, castTip) for a: another caster, another meaning.
function E.Other(a, key)
    if key == "time" then return a.kind == "power" or a.kind == "combo" or a.kind == "state" end
    if key == "warn" then return a.kind == "power" end
    if key == "more" then return a.kind == "list" end
    return isCast(a)
end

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
    e.fields, e.seconds, e.labels, e.colors, e.heads = {}, {}, {}, {}, {}
    for _, x in ipairs(FIELDS) do
        local key, kind = x[1], x[4]
        -- key: the field's name here; stored under it, or under x.look when that names a key of A.STYLE
        local style = x.look and (x.look == true and key or x.look)
        local give, w = style and look(style) or set(key), x.color and P.FIELD_W - P.SWATCH_ROOM or P.FIELD_W
        if x.none then give = function(v) set(key)(v ~= x.none and v or nil) end end
        if x.zero then give = function(v) set(key)(v ~= 0 and v or nil) end end
        local c
        if kind == "head" then
            e.heads[key] = W.Text(body, T.FONT.title, P.LABEL_W + P.FIELD_W)
            e.heads[key]:SetText(x[3])
        elseif kind == "toggle" then
            c = W.Toggle(body, key == "on" and function(v) set("off")(not v) end or give)
        elseif kind == "line" then
            c = line(body, w, give, x.max)
        elseif kind == "place" then
            local lim = x.look and A.STYLE[key][2] or { -A.LIM.place, A.LIM.place }
            c = stepper(body, P.PLACE_W, give, lim)
            local c2 = stepper(body, P.PLACE_W, x.look and look(x.key2) or set(x.key2), lim)
            c2:SetPoint("LEFT", c, "RIGHT", T.LAYOUT.ITEM_GAP, 0)
            W.Tooltip(c2, x[3], x.tip)
            e.seconds[key] = c2
        elseif kind == "number" then
            c = W.NumberStepper(body, w, give)
            local lim = x.lim or A.STYLE[style][2]
            c:Configure(lim[1], lim[2], 1)
        elseif kind == "step" then
            c = W.Stepper(body, w, give)
            c:Configure(x.lim[1], x.lim[2], 1, x.fmt)
        elseif kind == "pick" then
            c = W.Choice(body, w, function(v)
                if v == "add" then page.pick(key, "player", page.sel(), key) elseif v == "none" then set(key)(nil) else E.Fill(e, A.Get(page.sel())) end
            end)
        elseif kind == "spells" then
            c = W.Choice(body, w, function(v)
                local a = A.Get(page.sel())
                if not a then return end
                if v == "add" then return page.pick(a.kind == "list" and (a.harm and "debuff" or "buff") or a.kind, a.unit, a.id, "more") end
                if v == "none" then return end
                local keep = {}
                for _, id in ipairs(a.more or {}) do if id ~= v then keep[#keep + 1] = id end end
                A.Set(a.id, "more", keep)
            end)
        else
            if x.values == SOUNDS then
                c = W.Choice(body, w, function(v)
                    give(v)
                    A.PlaySound(v)
                end)
            elseif key == "group" then
                c = W.Choice(body, w, function(v) give(v ~= 0 and v or nil) end)
            elseif key == "anchor" then
                c = W.Choice(body, w, function(v)
                    local id = page.sel()
                    if v ~= "frame" then return give(v ~= "screen" and v or nil) end
                    S.PickFrame(function(name)
                        if name then A.SetAnchor(id, name) else ns.Refresh() end
                    end)
                end)
            else
                c = W.Choice(body, w, give)
            end
            if x.values then c:SetValues(x.values) end
        end
        if c then
            if x.castTip then
                W.Tooltip(c, x[3], function()
                    local a = A.Get(page.sel())
                    return a and E.Other(a, key) and x.castTip or x.tip
                end)
            elseif x.tip then
                W.Tooltip(c, x[3], x.tip)
            end
            local label = W.Text(body, T.FONT.text, P.LABEL_W - 4)
            label:SetText(x[3])
            e.labels[key], e.fields[key] = label, c
            if x.color then e.colors[key] = swatch(body, page.sel, look(x.color)) end
        end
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
    if not a then return end
    local shape = S.Look(a)
    e.icon:SetTexture(A.Icon(a))
    e.title:SetText(A.Title(a))
    local foe = isBoss(a) and A.Boss(a.boss)
    e.kind:SetText(foe and ("%s, %s"):format(foe.name, foe.place) or E.KIND[a.kind])
    for key, b in pairs(e.tabs) do b:SetOn(key == tab) end
    e.forAll:SetShown(tab == "look" or tab == "text")
    e.spell:SetShown(tab == "trigger" and (aura(a) or timed(a) or isBoss(a) or a.kind == "spell"))
    e.spell:SetText(isBoss(a) and L["Anderer Boss"] or a.kind == "item" and L["Anderer Gegenstand"] or L["Anderer Zauber"])
    W.FitChip(e.spell)
    e.test:SetShown(isBoss(a) and tab == "action")
    e.fields.look:SetValues(isList(a) and LOOK_LIST or LOOK)
    if A.WHAT[a.kind] then
        local values = {}
        for _, w in ipairs(A.WHAT[a.kind]) do
            local harmful = isList(a) and A.LIST_FOR[w]
            if type(harmful) ~= "boolean" or not isList(a) or harmful == (a.harm == true) then values[#values + 1] = { w, A.WHAT_NAME[a.kind][w] } end
        end
        e.fields.what:SetValues(values)
    end
    e.fields.hand:SetValues(a.kind == "swing" and { { "main", L["Waffenhand"] }, { "off", L["Schildhand"] }, { "ranged", L["Fernkampf"] } } or { { "main", L["Waffenhand"] }, { "off", L["Schildhand"] } })
    e.fields.sign:SetValues(isBoss(a) and SIGNS_BOSS or SIGNS)
    e.fields.show:SetValues(E.ShowOf(a))
    e.fields.unit:SetValues(isCast(a) and { { "boss", L["Boss"] }, { "target", L["Ziel"] }, { "focus", L["Fokus"] } } or a.kind == "debuff" and { { "target", L["Ziel"] }, { "focus", L["Fokus"] } }
        or { { "player", L["ich"] }, { "pet", L["Begleiter"] }, { "target", L["Ziel"] }, { "focus", L["Fokus"] } })
    local entries = { { "none", a.more and (#a.more == 1 and L["1 weiterer"] or L["%d weitere"]:format(#a.more)) or L["keine"] }, { "add", L["Hinzufügen ..."] } }
    for _, id in ipairs(a.more or {}) do entries[#entries + 1] = { id, A.NameOf(id) } end
    e.fields.more:SetValues(entries)
    entries = { { 0, L["keine"] } }
    for _, g in ipairs(A.Groups()) do entries[#entries + 1] = { g.id, g.name } end
    e.fields.group:SetValues(entries)
    local boss = a.enc and A.Boss(a.enc)
    for key, text in pairs({ pic = a.pic and L["eigenes"] or false, needs = a.needs and A.NameOf(a.needs) or false, enc = a.enc and (boss and boss.name or tostring(a.enc)) or false }) do
        e.fields[key]:SetValues(text and { { "now", text }, { "add", L["Anderes wählen ..."] }, { "none", L["Entfernen"] } } or { { "none", L["egal"] }, { "add", L["Wählen ..."] } })
    end
    if not a.pic then e.fields.pic:SetValues({ { "none", L["das des Zaubers"] }, { "add", L["Wählen ..."] } }) end
    local y, title = 0, nil
    for _, h in pairs(e.heads) do h:Hide() end
    for _, x in ipairs(FIELDS) do if x[4] == "head" then title = x[2] == tab and e.heads[x[1]] or nil else
        local key, c, s, c2 = x[1], e.fields[x[1]], e.colors[x[1]], e.seconds[x[1]]
        local on = x[2] == tab and (not x.when or x.when(a, shape)) and true or false
        e.labels[key]:SetShown(on)
        if x.castName then e.labels[key]:SetText(E.Other(a, key) and x.castName or x[3]) end
        c:SetShown(on)
        if s then s:SetShown(on) end
        if c2 then c2:SetShown(on) end
        if on then
            if title then
                y = y - (y < 0 and P.HEAD_GAP or 0)
                title:ClearAllPoints()
                title:SetPoint("LEFT", e.body, "TOPLEFT", 0, y - P.FIELD_ROW / 2)
                title:Show()
                title, y = nil, y - P.FIELD_ROW
            end
            local v
            if key == "on" then v = not a.off
            elseif key == "more" then v = "none"
            elseif x[4] == "pick" then v = a[key] and "now" or "none"
            elseif key == "anchor" then v = a.anchor or "screen"
            elseif key == "group" or x.zero then v = a[key] or 0
            elseif x.look then v = A.Look(a, x.look == true and key or x.look) else v = a[key] end
            if v == nil then v = x.none end
            if x[4] == "toggle" then c:SetChecked(v == true) else c:SetValue(v) end
            if c2 then c2:SetValue(x.look and A.Look(a, x.key2) or a[x.key2]) end
            put(e.labels[key], c, e.body, y)
            if s then
                s:SetValue(A.Look(a, x.color), x.color == "barColor" and P.COLOR[a.kind] or A.Look(a, "textColor"))
                s:ClearAllPoints()
                s:SetPoint("LEFT", c, "RIGHT", P.SWATCH_ROOM - P.SWATCH, 0)
            end
            y = y - P.FIELD_ROW
        end
    end end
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
    lined:SetValues({ { "free", L["frei"] }, { "right", L["Reihe nach rechts"] }, { "left", L["Reihe nach links"] }, { "midH", L["Reihe von der Mitte aus"] },
        { "down", L["Spalte nach unten"] }, { "up", L["Spalte nach oben"] }, { "midV", L["Spalte von der Mitte aus"] } })
    field("way", L["Anordnung"], lined, L["In einer Reihe oder Spalte rücken geladene Auren zusammen; eine, die gerade nur nicht zu sehen ist, behält ihren Platz."])
    field("gap", L["Abstand"], stepper(body, P.FIELD_W, set("gap"), A.LIM.gap))
    field("wrap", L["Je Zeile"], stepper(body, P.FIELD_W, set("wrap"), A.LIM.wrap), L["Nach so vielen beginnt die nächste Zeile oder Spalte; 0: alles in einer."])
    local x = stepper(body, P.PLACE_W, set("x"), { -A.LIM.place, A.LIM.place })
    e.y = stepper(body, P.PLACE_W, set("y"), { -A.LIM.place, A.LIM.place })
    e.y:SetPoint("LEFT", x, "RIGHT", T.LAYOUT.ITEM_GAP, 0)
    field("x", L["Position"], x, L["Der Platz der ersten Aura, von der Bildschirmmitte nach rechts und nach oben."])
    local anchor = W.Choice(body, P.FIELD_W, function(v)
        local id = page.selGroup()
        if v ~= "frame" then return set("anchor")(v ~= "screen" and v or nil) end
        S.PickFrame(function(name) if name then A.SetAnchor(id, name, true) else ns.Refresh() end end)
    end)
    anchor:SetValues(E.ANCHORS)
    field("anchor", L["Bezugspunkt"], anchor, E.ANCHOR_TIP)
    field("scale", L["Größe in %"], stepper(body, P.FIELD_W, set("scale"), A.LIM.scale), L["Macht alle Auren der Gruppe größer oder kleiner."])
    field("fade", L["Deckkraft"], stepper(body, P.FIELD_W, set("fade"), A.LIM.fade), L["Zusammen mit der Deckkraft jeder Aura."])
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
    for _, key in ipairs({ "name", "way", "gap", "wrap", "x", "scale", "fade" }) do e.fields[key]:SetValue(g[key]) end
    e.fields.anchor:SetValue(g.anchor or "screen")
    e.y:SetValue(g.y)
    local y, row = 0, g.way ~= "free"
    for _, key in ipairs({ "on", "name", "way", "gap", "wrap", "x", "anchor", "scale", "fade" }) do
        local on = row or key ~= "gap" and key ~= "x" and key ~= "wrap" and key ~= "anchor"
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
