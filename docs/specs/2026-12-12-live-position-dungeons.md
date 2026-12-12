# Spec: Eigene Position in Dungeons und Raids, kleine Dungeonkarte mit Bossbildern

Stand: 2026-12-12 · Status: gebaut, im Spiel ungeprüft (Auftrag des Nutzers 2026-12-12; was der Bau geändert hat, ist
eingearbeitet und steht kurz am Ende unter "Beim Bau geändert") ·
Feature: F-290 (Position), F-291 (kleine Dungeonkarte, Bossbilder, Folgen) · Entscheidung bei Freigabe: D-218

Auftrag des Nutzers 2026-12-12 mit Bildschirmfoto eines anderen Addons (Karte von Ragefireabgrund mit Bossporträts,
"Eingang" und einem Punkt, der mitläuft): ansehen, wie andere Addons Instanzkarten und die Position in Dungeons lösen,
und es in Amisia besser machen. Die Recherche mit Fundstellen liegt außerhalb des Repos
(`~/addons/_research/dungeon-position-2026-12-12.md`, D-05). Diese Spec ist länger als üblich, weil sie auf Wunsch
auch den Bauplan trägt.

## Ziel

Seit dem Spielupdate vom 2026-12-05 sagt das Spiel Addons in Instanzen weder Karte noch Position noch Blickrichtung
(D-210, im Selbsttest belegt); kurz darauf auch keine Entfernung zum verfolgten Ziel mehr. Amisias Karte zeigt dort
nur "Das Spiel zeigt deine Position hier nicht.". Gelöst ist es, wenn der Spieler in einem Dungeon auf Amisias Karte
einen Punkt sieht, der dort steht, wo er steht, mitläuft, ehrlich sagt, wie genau er ist, und verschwindet statt zu
lügen, sobald das Spiel auch diesen Weg schließt; und wenn die Karte dabei Bossbilder statt Totenköpfen zeigt und als
kleines Fenster neben dem Spiel offen bleiben kann.

Der Weg (wie ihn andere Addons heute gehen): Das Spiel hält seinen Navigationspunkt (`C_Navigation.GetFrame`) auch in
Instanzen über dem verfolgten Kartenpunkt. Amisia lässt das Spiel nacheinander Flugmeister verfolgen
(`C_SuperTrack.SetSuperTrackedMapPin`), deren Weltkoordinaten aus der Client-Tabelle TaxiNodes bekannt sind, liest je
Flugmeister den Bildschirmort des Navigationspunkts und rechnet daraus Kamera (Ort, Drehung, Neigung) und Spieler.

## Besser als andere

Ausdrücklich und nur, was sich bauen und prüfen lässt:

1. **Jede Instanz mit Karte auf einmal, ohne Handarbeit je Dungeon.** Die Kachelkarte bekommt je Ebene einen
   Weltrahmen aus den ForeverDB-Daten, die schon im Cache liegen (Felder `s, x, y, z`, bisher weggelassen). Geprüft:
   1.113 Kacheln in 19 Instanzen gegen eine zweite, unabhängige Platzierung, Abweichung im Median 0,47 m, höchstens
   1,71 m; die Geländekacheln der Todesminen liegen exakt auf dem 533,33-m-Raster. Andere messen jede ihrer
   Karten von Hand ein und haben Dungeons "ohne Position".
2. **Der Punkt sagt, was er weiß.** Ein Kreis in der Größe der Unsicherheit (aus dem Filter: das Anderthalbfache der
   Standardabweichung, mindestens 1 m), blass, wenn
   die Messung älter wird, mit Wortlaut je Zustand ("Suche Position ...", "Im Kampf pausiert", "Das Spiel zeigt deine
   Position hier nicht."). Kein anderes Addon nennt eine Genauigkeit. Eine schwache Messung wird verworfen, nicht gezeigt.
3. **Das verfolgte Ziel des Spielers bleibt seins.** Gemessen wird nur, solange eine Karte von Amisia sichtbar ist.
   Quest, Kartenmarkierung, Kartenpunkt, Inhalt und Vignette werden gemerkt und in der Rangfolge des Spiels
   zurückgegeben; nimmt der Spieler (oder ein anderes Addon) inzwischen etwas anderes, gilt das und Amisia tritt
   zurück. Solange die Weltkarte oder das Questlog offen ist, schaltet Amisia nichts um. Steht der Spieler still,
   schaltet Amisia gar nicht mehr (ein gehaltener Flugmeister genügt, um zu merken, dass er losläuft).
4. **Im Kampf kein einziger Aufruf.** Amisia ruft im Kampf und in der Kampfsperre keine Verfolgungsfunktion auf
   (D-62); der Punkt bleibt blass am letzten Ort und läuft nach dem Kampf weiter.
5. **Im Spiel nachgemessen statt behauptet.** Draußen kennt das Spiel die echte Position noch. `/amisia selbsttest
   position` misst dort in 20 Sekunden den Fehler des Verfahrens gegen die Wahrheit und schreibt ihn auf. So wissen
   wir vor der Freigabe, wie genau es ist, und nach jedem Spielupdate, ob es noch stimmt.
6. **Folgen, kleine Karte, Bossbilder, nächster Boss.** Die Karte folgt dem Punkt und wechselt die Ebene selbst; ein
   kleines Fenster bleibt offen; Bosse stehen mit ihrem runden Bild auf der Karte (F-260), getötete grau, der nächste
   golden, dazu "Nächster Boss: Name, 85 m".
7. **Fällt leise aus.** Fehlt die Funktion, sind die Werte geheim oder antwortet das Spiel nicht mehr, gibt es eine
   Zeile auf der Karte und sonst nichts: keine Fehler, kein Dauerumschalten.

Was Amisia in Version 1 **nicht** besser kann und offen sagt: Messen im Kampf (zwei der gelesenen Addons tun es
ungeprüft), Position der Gruppenmitglieder.

## Was es tut

- **Punkt auf der Karte** (Reiter "Karte" der Seiten Dungeons und Raids, und im kleinen Fenster): ein Punkt in
  Klassenfarbe mit Unsicherheitskreis; ein kleiner Keil zeigt die Blickrichtung der Kamera, solange sie frisch ist,
  sonst die Laufrichtung, sonst nichts. Tooltip: "Deine Position (auf etwa 3 m)", bei blassem Punkt "Letzte bekannte
  Position".
- **Hinweiszeile** der Karte: "Position: an" · "Suche Position ..." · "Im Kampf pausiert" · "Pausiert, solange die
  Weltkarte offen ist" · "Ein anderes Addon nutzt die Verfolgung" · "Das Spiel zeigt deine Position hier nicht.".
- **Chip "Position"** in der Kartenleiste: schaltet `dungeonmap.live`. Beim ersten Einschalten ein Fenster (`W.Confirm`):
  "Amisia leiht sich dafür das verfolgte Ziel des Spiels, solange diese Karte offen ist: der Pfeil des Spiels zu
  deiner Quest ist so lange weg und kommt danach zurück."
- **Folgen** (Chip "Folgen", an): die Karte hält den Punkt im Bild und wechselt auf seine Ebene; Ziehen oder ein
  Ebenenpfeil beendet das Folgen bis zum nächsten Klick auf den Chip.
- **Bossbilder**: je Bossort das runde Porträt (`W.Portrait`, D-193) statt des Totenkopfs; getötet grau
  (`W.DimPortrait`), der nächste offene Boss der Reihenfolge mit Goldrand. Klick öffnet den Boss
  (`ns.ShowDungeonBoss`). Der Eingang bleibt das Dungeon-Symbol.
- **Nächster Boss**: mit Position steht unter der Karte "Nächster Boss: Name · 85 m" (Luftlinie in der Ebene; auf
  einer anderen Ebene "andere Ebene").
- **Kleine Dungeonkarte** (`AmisiaDungeonMap`): ein verschiebbares, in der Größe ziehbares Fenster nur mit der Karte,
  Ebenenpfeilen, den Chips "Position" und "Folgen" und dem Link "Einstellungen". Öffnen: Segment "Karte" der
  Dungeon-Leiste, Link "Kleine Karte" auf der Seite, "Dungeonkarte zeigen" im Minimap-Menü, `/amisia karte klein` (en `map small`),
  Tastenbelegung "Amisia: Dungeonkarte". Schließt beim
  Verlassen der Instanz.
- **Positionstest:** Knopf "Position testen" in den Einstellungen oder `/amisia selbsttest position` (en `selftest
  position`), dazu "Position im Kampf testen" oder `... position kampf` (siehe Bauplan, Selbsttest).
- **Einstellungen**, Abschnitt "Dungeonkarte" (Reiter Dungeons, Seiten Dungeons und Raids).

## Was es ausdrücklich nicht tut

- Keine Weltkarte: kein Öffnen, kein Schreiben, kein Datenlieferant (D-62, D-64). Die Taste M bleibt beim Spiel.
- Kein Wegpunkt und keine Kartenmarkierung in Instanzen (D-62 bleibt). Neu erlaubt wird nur, was D-218 nennt: das
  Verfolgen eines **Flugmeister-Kartenpunkts** und das Zurückgeben des vorigen Ziels, außerhalb von Kampf und Kampfsperre.
- Kein Messen ohne sichtbare Karte, nie im Kampf, nie tot oder als Geist, nie im Schlachtfeld.
- Keine Position anderer Spieler in Version 1 (Abschnitt "Später").
- Kein Erraten: ohne brauchbare Messung kein Punkt; kein Ort aus Raumnamen oder Bosskills.
- Kein Code, keine Daten und keine Bilder aus Addons ohne freie Lizenz; keine Namen anderer Addons im Spiel (D-05).
- Keine Garantie: das Spiel hat diesen Bereich in einer Woche zweimal absichtlich geschlossen. Das Feature ist
  klein gehalten und darf jederzeit wegfallen.

## Abläufe

**Einschalten.** Der Spieler steht in Ragefireabgrund, öffnet Dungeons & Raids, Reiter "Karte" (oder die kleine Karte)
und klickt "Position". Einmalig das Hinweisfenster; danach merkt sich Amisia sein verfolgtes Ziel, blendet den Pfeil des
Spiels aus, lässt das Spiel reihum Flugmeister verfolgen (höchstens einen Wechsel je Bild, höchstens 30 je Sekunde)
und zeigt "Suche Position ...". Nach etwa einer Sekunde steht der Punkt.

**Laufen.** Der Punkt gleitet mit (0,12 s), der Kreis zeigt die Unsicherheit. Kommen 3 Sekunden keine brauchbaren
Messungen (Kamera steil nach unten, zu wenige Marken im Bild), wird der Punkt blass; die Zeile sagt "Suche Position
...". Steht der Spieler und die Kamera, hört das Umschalten auf.

**Kampf.** Mit Kampfbeginn hört Amisia sofort auf umzuschalten und ruft bis zum Kampfende nichts auf; der Punkt
bleibt blass am letzten Ort, die Zeile sagt "Im Kampf pausiert". Der Pfeil des Spiels bleibt in dieser Zeit
ausgeblendet. Nach dem Kampf geht es weiter.

**Karte zu, Instanz verlassen, Weltkarte auf.** Schließt die letzte sichtbare Karte, gibt Amisia das gemerkte Ziel
zurück (nach einem Kampf, sobald er endet; bei offener Weltkarte, sobald sie zu ist) und zeigt den Pfeil des Spiels
wieder. Dasselbe beim Verlassen der Instanz, beim Ausloggen und vor `/reload`.

**Der Spieler wählt selbst.** Klickt er auf eine Quest in der Questverfolgung oder setzt ein anderes Addon ein Ziel,
sieht Amisia vor dem nächsten Wechsel, dass nicht mehr sein Flugmeister verfolgt wird: es hört auf, gibt nichts
zurück (die neue Wahl gilt) und wartet 5 Sekunden. Geschieht das dreimal in einer Minute, pausiert Amisia 60 Sekunden
mit "Ein anderes Addon nutzt die Verfolgung".

**Das Spiel schließt es.** Fehlt eine der Funktionen, kommt ein geheimer Wert, nimmt das Spiel keinen Flugmeister
mehr oder gibt 36 Wechsel lang keinen Navigationspunkt: Zustand "geschlossen" bis zum nächsten Login, die Karte zeigt
den Satz von D-210, einmal je Sitzung eine Chatzeile. Die Einstellung bleibt an (kommt es zurück, geht es wieder).

## Abnahmekriterien

- Wenn du in Orgrimmar oder Stormwind `/amisia selbsttest position` eingibst und tust, was der Chat sagt, dann nennt er
  nach gut 20 Sekunden den Fehler gegen die echte Position (Ziel: höchstens 3 m) und "Dein verfolgtes Ziel ist
  zurück.", und deine vorher verfolgte Quest ist wieder verfolgt.
- Wenn du in Ragefireabgrund den Reiter "Karte" öffnest und "Position" einschaltest, dann steht nach kurzer Zeit ein
  Punkt am Eingang, und er läuft mit, wenn du zu Oggleflint gehst (der Punkt erreicht dessen Bild, wenn du bei ihm stehst).
- Wenn du dabei eine Quest verfolgt hattest und die Karte schließt, dann zeigt das Spiel wieder seinen Pfeil zu
  dieser Quest; und es gab in der ganzen Zeit keinen Lua-Fehler und keine "blockierte Aktion" mit Amisia
  (`python3 tools/build.py errors` auf dem N100 bleibt leer).
- Wenn ein Kampf beginnt, dann wird der Punkt blass mit "Im Kampf pausiert" und läuft nach dem Kampf weiter.
- Wenn du die Kamera steil nach unten stellst, dann verschwindet der Punkt nicht an einen falschen Ort: er wird
  blass oder bleibt genau.
- Wenn du das Segment "Karte" der Dungeon-Leiste klickst, dann öffnet die kleine Dungeonkarte mit Bossbildern;
  ein getöteter Boss ist grau, der nächste hat einen Goldrand, und "Folgen" hält deinen Punkt im Bild.
- Wenn "Eigene Position in Dungeons zeigen" aus ist, dann ruft Amisia in Instanzen keine Verfolgungsfunktion auf
  (die Karte zeigt weiter "Das Spiel zeigt deine Position hier nicht.").
- Wenn du in den Todesminen von der Mine in die Bucht läufst, dann wechselt die Karte beim Folgen die Ebene nicht
  hin und her. (braucht: nichts; nur zweite Ebenen, z. B. Gnomeregan)

## Sonderfälle

- **Kampf, Kampfsperre, Bosskampf:** kein Aufruf von `C_SuperTrack`; gelesen wird höchstens (für die Messdaten, ob die
  Werte dort geheim sind). Geheime Werte: jeder Wert geht durch `ns.Plain`; ein geheimer Ort oder eine geheime Größe
  des Navigationspunkts außerhalb eines Kampfs schließt das Feature für die Sitzung.
- **Tot, Geist, Schlachtfeld, Arena:** keine Messung. **Fahrstuhl, Sturz, Teleport im Dungeon:** ein Sprung über 80 m
  gilt erst nach drei übereinstimmenden Messungen.
- **Kamera:** Ego-Sicht (Zoom 0) ist am genauesten. Drückt eine Wand die Kamera heran, steht der Punkt bis zur
  Zoomweite zu weit vorn (`GetCameraZoom` nennt die gewünschte, nicht die echte Entfernung); Version 1 zeigt das im
  Kreis nicht an, der Selbsttest misst es. Kamerafahrten (Bossintro), Fahrzeug, Geistheiler: keine brauchbaren Marken, blass.
- **Fenstergröße, UI-Skalierung, `cameraFov` geändert:** die Bildmaße werden bei `DISPLAY_SIZE_CHANGED`,
  `UI_SCALE_CHANGED`, `CVAR_UPDATE` neu gelesen, laufende Messungen verworfen.
- **Weltkarte oder Questlog offen, Tooltip sichtbar:** kein Wechsel (jeder Wechsel schließt dort die Questdetails
  bzw. lässt den Tooltip flackern); Rückgabe erst nach dem Schließen der Weltkarte.
- **`/reload` oder Absturz mitten in der Messung:** `PLAYER_LOGOUT` gibt zurück, wenn kein Kampf ist; sonst steht in
  `AmisiaDB.posState.borrowed` der geliehene Flugmeister, und der nächste Login löscht ihn als verfolgtes Ziel, wenn
  er noch verfolgt ist, und setzt das gemerkte Ziel.
- **Der Spieler verfolgt selbst einen Flugmeister:** wird wie jedes Ziel gemerkt und zurückgegeben; ein von Amisia
  übrig gebliebener gilt nicht als seine Wahl.
- **Instanz mehrerer Dungeons (Scharlachrotes Kloster, Blackrockspitze):** der Punkt steht auf der Ebene, auf der er
  liegt; die Bosse der Geschwister bleiben wie heute beschriftet. Der Schlüssel des Laufs ändert sich dadurch nicht.
- **Instanz ohne Kachelkarte oder mit uiMap-Grafik des Clients:** kein Punkt (die uiMap-Grafik hat keinen Weltrahmen
  aus unseren Daten); die Zeile sagt "Für diese Karte kennt Amisia keine Koordinaten.".
- **Raid:** wie Dungeon. Die kleine Karte öffnet in Raids nur von Hand.
- **Client auf Englisch:** alle Texte über `Locales/enUS_dungeons.lua`. **Andere Clients (TBC, Era):** das Modul ist
  nur Forever; ohne `C_Navigation.GetFrame` gibt es den Chip nicht.
- **Leere Daten:** ohne `NAV_ANCHORS` oder ohne Weltrahmen der Ebene kein Chip.
- **Zwei Addons messen gleichzeitig:** sie unterbrechen einander; Amisia erkennt es an fremden Wechseln und gibt nach.

## Missbrauch/Vertrauen

Version 1 sendet und empfängt nichts: rein lokal. Die Messdaten (`AmisiaDB.posDiag`) bleiben lokal, sind gedeckelt
und enthalten Bildpunkte, Kamerawerte, Instanznummer und draußen die eigene Weltposition, keine Namen. Für "Später"
(Gruppenmitglieder): nur an die eigene Gruppe (`PARTY`/`RAID`, nie Gilde, nie Flüstern), nur auf Anfrage eines
Mitglieds mit offener Karte, Absender gegen die Gruppenliste, Koordinaten gegen den Rahmen der Instanz geprüft,
höchstens eine Nachricht je Sekunde und Spieler, eigener Schalter (D-12, D-18, D-19, D-97).

## Daten

- **Einstellungen**, neuer Abschnitt `dungeonmap` ("Dungeonkarte", `group = "dungeons"`, Seiten Dungeons und Raids):
  - `dungeonmap.live` "Eigene Position in Dungeons zeigen", **aus**. Tooltip: was geliehen wird und wann.
  - `dungeonmap.follow` "Karte folgt mir", an.
  - `dungeonmap.portraits` "Bossbilder auf der Karte", an.
  - `dungeonmap.next` "Nächsten Boss mit Entfernung nennen", an.
  - `dungeonmap.auto` "Kleine Karte beim Betreten eines Dungeons öffnen", aus.
  - `dungeonmap.diag` "Messdaten der Position aufzeichnen", an (bis die Position im Spiel geprüft ist; danach aus).
  - Knöpfe `dungeonmap.test` "Position testen" und `dungeonmap.testFight` "Position im Kampf testen".
  - `dungeonbar.map` "Karte in der Leiste", an (Segment der Dungeon-Leiste).
- **Fensterzustand** (keine Einstellung, `tests/test_settings_state.lua`): `settings.dungeonMapWin = { point, x, y, w,
  h, asked }` (`asked`: das Hinweisfenster zum Leihen war schon da).
- **Einheit:** intern Yards des Spiels (Weltkoordinaten, TaxiNodes); angezeigt als "m" wie im Zielfenster (D-129).
  "m" in dieser Spec meint dasselbe.
- **`AmisiaDB.posState`** `{ v = 1, borrowed = TaxiNode-ID | nil, saved = { kind, pinType, pinID, quest, waypoint,
  contentType, contentID, vignette } | nil }`: nur während einer Messung gesetzt, für die Rückgabe nach `/reload`.
- **`AmisiaDB.posDiag`** `{ v = 1, runs = { run, ... } }`, höchstens 12 Läufe, je Lauf höchstens 40.000 Zeichen,
  ältere fallen heraus (Tests und Läufe im Dungeon behalten je die Hälfte der Plätze). Die Felder eines Laufs und
  alle Zeilenarten stehen maßgeblich im Kopf von `Gear/PosDiag.lua` (dazugekommen: `P` gezeigter Ort, `G` Bildmaße, `K` Marke
  im Kampf); im Grundsatz `{ at, build, kind = "test"|"live"|"fight", inst, w, h, fov, mark, scale, side, lines }`.
  `lines` sind Textzeilen (eine je Ereignis, Zahlen mit 2 Stellen): `S t id x y zoom k` (Marke: Zeit, Flugmeister,
  Bildpunkt, Zoom, Art frei/Rand), `F t x y z yaw pitch rms n r` (Lösung), `T t x y z facing` (Wahrheit draußen:
  `UnitPosition`, `GetPlayerFacing`), `E t wort` (Zustandswechsel, abgelehnte Flugmeister, geheimer Wert, Kampf an/aus,
  fremder Wechsel), `C t ebenen` (Ebenen-Kandidaten). Der Spielstand kommt wie immer zum N100 (D-122);
  `tools/pos_replay.py` liest die Läufe und rechnet sie mit dem Löser nach.
- **Erzeugte Daten:** `Amisia_Dungeons/Data/NavAnchors.lua` (neu, lazy `NAV_ANCHORS`, `tools/build_navanchors.py`,
  Schritt von `build.py data`, in `tools/modules.py` `DATA_HOME` unter `dungeons`, in der TOC nach `DungeonMaps.lua`);
  `Amisia_Dungeons/Data/DungeonMaps.lua` bekommt je Ebene den Weltrahmen (Format im Bauplan).
- **Keine** Addon-Nachricht, keine Blob-Art, keine Exportzeile, kein Einfügeblock, nichts auf der Website.
- **Lizenz:** der Löser (`PosSolve.lua`) und die Reihenfolge einer Sitzung (`PosTrack.lua`) sind Bearbeitungen eines Addons
  unter GPL-3.0-or-later, dazu dessen Kacheldaten für zwölf Instanzen; Quelle, Urheber und "geändert für Amisia" stehen
  im Dateikopf (englisch, nur dort) und in `Amisia/LICENSES/THIRD-PARTY.md`
  (neuer Abschnitt), der Lizenztext ist Amisias eigener (`LICENSE`, GPL-3.0). `OTHER_ADDONS` in
  `tools/tests/test_contracts.py` bekommt dafür die benannte, enge Ausnahme (nur die Köpfe dieser beiden Dateien und THIRD-PARTY.md;
  die erzeugten Kartendaten nennen ihre Quelle wie jede andere).
- **Dokumente im selben Commit:** ARCHITECTURE (Modulkarte, Einstellungen, `AmisiaDB`, TOC), DECISIONS D-218 (ändert
  D-62 um genau eine Ausnahme, ergänzt D-202 und D-210), FEATURES F-290 und F-291, CHANGELOG, Locales.

## Bauplan

### Module und Dateien

Alle im Modul Dungeons & Raids, jede Datei mit `ns.Load(function() ... end)` (D-128), Zahlen in `T.POS` und
`T.DMAP` (`UI/Theme.lua`), Texte in `L["…"]`.

| Datei | Inhalt |
|---|---|
| `Gear/PosSolve.lua` (neu) | `ns.PosSolve`: reine Mathematik, kein Client-Aufruf, im Test ohne Stub ladbar |
| `Gear/PosTrack.lua` (neu) | `ns.PosTrack`: Sitzung, Zustände, Leihen und Zurückgeben, Lesen des Navigationspunkts, der Filter |
| `Gear/PosFloor.lua` (neu) | `ns.PosFloor`: Welt zu Ebenen-Pixeln, Wahl der Ebene |
| `Gear/PosDiag.lua` (neu) | `ns.PosDiag`: Aufzeichnung, `/amisia selbsttest position` |
| `UI/DungeonMapView.lua` (neu) | `ns.DungeonMapView`: die Kartenansicht, aus `JournalParts.lua` herausgelöst |
| `UI/DungeonMapPlayer.lua` (neu) | `ns.DungeonMapPlayer`: Punkt, Kreis, Keil, "Position", "Folgen" und Zustandszeile auf einer Ansicht |
| `Gear/DungeonMapWindow.lua` (neu) | die kleine Dungeonkarte `AmisiaDungeonMap`, Abschnitt `dungeonmap` |
| `UI/Pages/JournalParts.lua` | `P.BuildMap`/`P.FillMap` rufen nur noch die Ansicht |
| `Gear/DungeonBar.lua` | Segment "Karte" |
| `Data/NavAnchors.lua`, `Data/DungeonMaps.lua` | erzeugt |
| `Bindings.xml` (neu, nicht in der TOC: das Spiel liest sie selbst) | eine Belegung "Amisia: Dungeonkarte" (einmal WoW neu starten) |
| `tools/import_dungeontiles.py`, `tools/forever_dungeon_tiles.json` (neu) | die Kacheln der zwölf Instanzen (Paket K) |

```lua
-- Gear/PosSolve.lua (Bearbeitung des GPL-Lösers: gleiche Kamera, eigene Tabellenführung ohne Müll je Runde)
S.Geometry(w, h, fov, mark)            -- -> g { w, h, cx, cy, focal = h / 2 / tan(0.3 * rad(fov)), mark, ... }
S.Kind(x, y, g)                        -- -> "free" | "top" | "low" | "side"
S.Project(q, sample, g)                -- q = { x, y, z, yaw, pitch } -> px, py (Kamera = Spieler - Zoom * Blick, Auge 2 m)
S.Solve(samples, g, hint, prev, opts)  -- -> fix | nil; sample = { id, x, y, xw, yw, zw, zoom, kind, t }
S.Start(samples, g, hint, prev, opts)  -- -> job (Koroutine)
S.Step(job, budgetMs)                  -- -> fix | nil, done
S.Radius(fix, samples, g)              -- -> Meter: 2 Standardabweichungen in der schlechtesten Richtung der Ebene
-- fix = { x, y, z, yaw, pitch, rms (px), n, free, r (m) }; hint = { minX, minY, maxX, maxY, x, y, z }
-- opts = { edges = bool (Randmarken rechnen mit), maxRms, minFree, maxRadius }

-- Gear/PosTrack.lua
P.Supported()                          -- -> bool, Grund ("api" | "data" | "client")
P.Want(owner, on)                      -- Ausleihe je Betrachter: "journal" | "mini" | "test"
P.State()                              -- -> "off" | "idle" | "acquire" | "track" | "lost" | "combat" | "yield" | "paused" | "closed", Grund
P.Fix()                                -- -> { x, y, z, inst, t, r, live, yaw, hx, hy } | nil
P.Tick(now)                            -- ein Schritt (OnUpdate des eigenen Rahmens; im Test direkt)
P.Note() / P.GiveBack(saved)           -- das verfolgte Ziel merken / zurückgeben (im Test einzeln geprüft)
-- ns.Fire("POS_FIX", fix) bei neuer Lösung, ns.Fire("POS_STATE", state, why) bei Zustandswechsel

-- Gear/PosFloor.lua
F.ToFloor(floor, x, y)                 -- -> px, py: px = (floor.fy - y) * floor.s, py = (floor.fx - x) * floor.s
F.ToWorld(floor, px, py)               -- -> x, y
F.Pick(tm, x, y, z, shown)             -- -> Ebenen-Index | nil, Kandidaten (Rahmen, Kachel darunter, Höhenband, Trägheit 3 Lösungen)
F.Bounds(tm)                           -- -> hint für den Löser (Rechteck aller Ebenen in Weltkoordinaten)

-- UI/DungeonMapView.lua
V.New(parent, opts)                    -- -> view; opts = { bar = bool, chips = bool, small = bool }
V.Show(view, dkey, floor)              -- füllt (uiMap-Grafik, Kachelkarte oder Text wie heute)
V.SetFollow(view, on) / V.Layout(view)
```

### Datenformat und Werkzeuge

- `tools/build_navanchors.py` (neu): liest die neueste Client-Tabelle `TaxiNodes` (`tools/client_tables.py`, nie das
  Netz, D-101) und schreibt `NavAnchors.lua`: `[Knoten-ID] = "x:y:z:seite"` (x Nord, y West, z Höhe in Metern mit
  2 Stellen; Seite aus `Flags`: Bit 1 Allianz, Bit 2 Horde, 3 beide; Knoten ohne Seite und ohne Kontinent 0 oder 1
  bleiben weg). Kopf nennt Erzeuger und Quelle (`test_every_generated_file_names_its_generator_and_sources`).
- `tools/build_dungeonmaps.py`: eine Ebene wird `{ name, w, h, "kacheln", s, fx, fy, z0, z1 }` (die fünf neuen
  Werte hinten: `s` Pixel je Meter, `fx` Nordwert der Oberkante, `fy` Westwert der linken Kante, `z0`/`z1` Höhenband;
  fehlen nur die Höhen, bleiben nur `z0`/`z1` weg; fehlt der Ort, hat die Ebene keinen Punkt; dazu `a` die Drehung der
  Ebene gegen Norden in Grad und `de` ihr deutscher Name). Ältere Leser sehen nur die
  ersten vier Felder. Der Bau prüft, dass jede Geländekachel (Breite über 1000 Pixel) auf dem 533,33-m-Raster liegt
  (Toleranz 1 m), sonst schreibt er den Rahmen der Instanz nicht.
- `tools/pos_replay.py` (neu): liest `posDiag` aus einem Spielstand, rechnet jede Marke mit `PosSolve` (über
  `tests/run.py`) nach und druckt je Lauf Fehler gegen die Wahrheit, Restfehler frei/Rand, den am besten passenden
  Blickwinkel-Faktor und die Augenhöhe. Aus echten Läufen werden Testdaten (`tests/pos_capture_*.lua`).

### Zustände

| Zustand | Bedeutung | Übergänge |
|---|---|---|
| `off` | Einstellung aus oder `P.Supported()` falsch | Einstellung an -> `idle` |
| `idle` | kein Betrachter, keine bekannte Instanz mit Weltrahmen, tot, Schlachtfeld | Betrachter + Instanz -> `acquire` (merken, Pfeil ausblenden) |
| `acquire` | Sitzung läuft, noch keine Lösung: reihum bis zu 24 Flugmeister (eigene Seite und neutrale, mindestens 500 m außerhalb des Instanzrahmens, nach Richtungen gemischt), Suche über das Raster | Lösung -> `track`; 20 s ohne -> 10 s Ruhe, dann wieder |
| `track` | Lösung frisch; Start aus der letzten Lösung; steht der Spieler und die Marke bleibt auf 1,5 Pixel: **Ruhe** (kein Wechsel, alle 0,25 s nachsehen) | 3 s ohne Lösung -> `lost`; Kampf -> `combat` |
| `lost` | Punkt blass am letzten Ort, Messung läuft weiter wie `acquire` | Lösung -> `track` |
| `combat` | `PLAYER_REGEN_DISABLED` oder Kampf-/Begegnungssperre: **kein Aufruf**, Punkt blass | `PLAYER_REGEN_ENABLED` und Sperre aus -> `acquire` (oder Rückgabe, wenn kein Betrachter mehr) |
| `paused` | Weltkarte, Questlog-Details oder Tooltip sichtbar: kein Wechsel | zu -> vorheriger Zustand |
| `yield` | fremder Wechsel der Verfolgung: Ende ohne Rückgabe, 5 s warten; dreimal je Minute -> 60 s | Zeit um -> `idle` |
| `closed` | Funktion fehlt, geheimer Wert, kein Flugmeister angenommen, 36 Wechsel ohne Navigationspunkt, Fehler im Löser | bis zum Login |

Jedes Ende einer Sitzung außer `yield` gibt zurück (`P.GiveBack`): erst ein eigener Flugmeister weg
(`ClearSuperTrackedMapPin`), dann die gemerkten Arten, die ranghöchste zuletzt; eine Quest nur, wenn sie noch im Log
und noch beobachtet ist; während der Sitzung führt Amisia die gemerkte Quest so nach, wie es das Spiel selbst täte
(`QUEST_ACCEPTED`, `QUEST_WATCH_LIST_CHANGED`, `QUEST_TURNED_IN`). Der Pfeil des Spiels wird über
`SuperTrackedFrame:SetTargetAlphaForState` aus- und mit den Werten des Spiels wieder eingeblendet, nie über `SetAlpha`.

Lesen einer Marke: nach dem Wechsel warten, bis `GetSuperTrackedMapPin` den eigenen Flugmeister nennt und zwei Bilder
vergangen sind; dann `GetCenter` des Navigationspunkts mal seinem Maßstab, auf `WorldFrame` bezogen. Springt eine
Marke während der Suche zwischen zwei Bildern um mehr als 3 Pixel, hat sich die Kamera bewegt: alle Marken weg. Marken
zählen 0,6 s im Stand, 0,35 s im Laufen. Die **erste** Lösung braucht mindestens 6 Marken mit mindestens 4 freien (Restfehler
höchstens `T.POS.MAX_RMS`, 2 Pixel) oder, mit weniger freien, mindestens 8 Marken (`MAX_RMS_EDGE`, 1 Pixel), Unsicherheit
höchstens `T.POS.MAX_R` (8 m). Randmarken rechnen mit: mit steiler Kamera gibt es keine freien (eigene Simulation über die
TaxiNodes: bei 5 bis 15 Grad Neigung im Median 9 bis 11 freie, bei 25 Grad 4 bis 6, bei 35 Grad keine).

Danach führt ein **erweiterter Kalman-Filter** (neun Größen: Ort, Höhe, Kamerarichtung, Tempo, Drehtempo) den Ort von Marke
zu Marke, denn ein laufender Spieler mit drehender Kamera liefert nie 6 Marken desselben Augenblicks. Eine Marke, die um
mehr als das 3,3-Fache ihrer Unsicherheit daneben liegt (`GATE`), zählt nicht; nach 4 solchen in Folge sucht er die Richtung neu.
Passen die Randmarken über 20 Marken nicht, die freien aber schon, zählen für diese Sitzung nur noch freie. Alle 2 s (`CHECK`)
prüft der Löser den Ort; widerspricht er, gilt sein Ort erst nach 2 übereinstimmenden Lösungen (über 80 m Abstand nach 3).
Der Kreis ist das 1,5-Fache der Standardabweichung (`SURE`), mindestens 1 m; über 12 m (`SHOW_R`) kommt kein neuer Ort.

### Leistung

- Ohne Sitzung: kein `OnUpdate` (der Rahmen ist versteckt), keine Ereignisse außer den zwei für Instanz und Einstellung.
- Lesen und Umschalten: höchstens 0,05 ms je Bild, kein Müll (Tabellen wiederverwendet).
- Löser: Koroutine mit höchstens 1,5 ms je Bild, im Mittel unter 0,5 ms; ohne Ort höchstens eine Suche je 0,1 s, mit Ort
  eine je 2 s. Die Arbeit
  läuft in `ns.Perf.Wrap`, `/amisia perf` zeigt sie.
- Umschalten: höchstens 30 Wechsel je Sekunde (jeder Wechsel meldet allen Addons `SUPER_TRACKING_CHANGED`), im Stand keiner.
- Kartenansicht: Layout nur bei Zoom, Ziehen, Größenänderung, Ebenenwechsel; der Punkt setzt je Bild nur seinen Anker.
- Speicher: `NavAnchors` unter 10 KB, `posDiag` unter 500 KB im Spielstand.

### Tests

- `tests/pos_sim.lua` (neu, Hilfsdatei): eine **unabhängig geschriebene** Lochkamera (Spielerort, Kameradrehung,
  Neigung, Zoom, Blickwinkel, Bildgröße) mit `sim.Screen(cam, node)` -> x, y, frei/Rand, optional Rauschen. Für Marken
  am Rand kennt sie nur unsere Annahme der Klemmregel: diese Tests belegen die Rechnung, nicht das Spiel.
- `tests/wow_stub.lua`: `STUB.cam` (die Kamera der Simulation, `nil` = kein Navigationspunkt), `C_SuperTrack` um
  `SetSuperTrackedMapPin`, `GetSuperTrackedMapPin`, `ClearSuperTrackedMapPin`, `GetHighestPrioritySuperTrackingType`,
  Quest/Inhalt/Vignette ergänzt (jeder Aufruf gezählt, mit `InCombatLockdown` zum Zeitpunkt), `C_Navigation.GetFrame`
  liefert einen Rahmen, dessen `GetCenter` aus `STUB.cam` und dem verfolgten Knoten kommt (ein Bild verzögert, wie im
  Spiel), `SuperTrackedFrame.SetTargetAlphaForState`, `GetCameraZoom`, `GetCVar("cameraFov")`, `WorldFrame`-Maße,
  `STUB.secretNav` (geheime Werte), `STUB.refuse[id]` (abgelehnte Flugmeister).
- `tests/test_pos_solve.lua`: bekannte Orte (Ragefireabgrund, Todesminen, Höhlen des Wehklagens, Stratholme), beide
  Seiten, Drehung rundum, Neigung 5 bis 25 Grad: ohne Rauschen Fehler unter 0,5 m; mit 0,3 Pixel Rauschen Median
  unter 3 m und **keine angenommene Lösung über 15 m**; unter 4 freien Marken keine Lösung; Kameradrehung zwischen den
  Marken: keine Lösung statt einer falschen; nur Randmarken mit `edges = false`: keine; NaN und leere Listen; die
  Koroutine gibt nach dem Budget ab; `S.Radius` wächst mit dem Rauschen.
- `tests/test_pos_track.lua`: `idle` -> `acquire` -> `track`; Ruhe im Stand (kein Aufruf über 2 s); `lost` nach 3 s;
  Kampf: null `C_SuperTrack`-Aufrufe zwischen `PLAYER_REGEN_DISABLED` und `_ENABLED`, danach weiter; Merken und
  Zurückgeben von Quest, Markierung, Kartenpunkt, Inhalt, Vignette in der Rangfolge; abgegebene Quest wird nicht
  zurückgesetzt; fremder Wechsel: `yield`, nichts überschrieben, dreimal -> 60 s; Weltkarte offen: kein Wechsel,
  Rückgabe nach dem Schließen; Verlassen der Instanz, `PLAYER_LOGOUT`, `posState.borrowed` nach `/reload`; geheimer
  Wert, fehlende Funktion, 36 stumme Wechsel -> `closed` ohne Fehler; Einstellung aus: kein Aufruf.
- `tests/test_pos_floor.lua`: Hin- und Rückrechnung; die Geländekacheln der Todesminen auf dem Raster; Eingang von
  Ragefireabgrund innerhalb 10 m vom Eingangspunkt der Daten; Höhenband und Trägheit (Gnomeregan, kein Flackern).
- `tests/test_dungeon_map_view.lua` und die bestehenden `test_dungeon_tile_map.lua`, `test_journal_parts.lua`,
  `test_journal_review.lua` bleiben grün (Umbau ohne sichtbare Änderung: `build.py snapshots --out A` vorher,
  `--out B --compare A` nachher); neu: Punkt, Kreis, blass, Folgen, Ebenenwechsel, Bossbild, grau, Goldrand, "Nächster Boss".
- `tests/test_dungeon_map_window.lua`, `tests/test_pos_diag.lua` (Deckel, Zeilenformat, Bericht),
  `tests/test_map_client_safe.lua` erweitert (D-62 gilt weiter für Wegpunkt und Weltkarte).
- `tools/tests/test_build_navanchors.py`, `tools/tests/test_build_dungeonmaps.py` (Rahmen übernommen, Raster-Prüfung,
  fehlende Felder), `tools/tests/test_pos_replay.py`, `tools/tests/test_contracts.py` (Dokumente, Lizenzhinweis, enge
  Ausnahme), `tools/tests/test_load_order.py`, `python3 tools/l10n.py check`.

### Selbsttest im Spiel

`/amisia selbsttest position` oder der Knopf "Position testen" (läuft 20 s in vier Schritten, die der Chat ansagt: stehen,
geradeaus laufen, Kamera drehen, Kamera steil nach unten; zeichnet immer auf, auch bei `dungeonmap.live` aus; nicht im Kampf):

- **Im Chat** nur, was der Spieler braucht: wie genau, ob das verfolgte Ziel zurück ist, ob das Spiel etwas blockiert hat.
  Die Zeilen unten druckt `tools/pos_replay.py` aus dem Spielstand.
- **Draußen** (das Spiel nennt `UnitPosition` und `GetPlayerFacing`): misst wie in einer Instanz und vergleicht: `Position: 212 Marken (148 frei, 64 Rand), 31 Lösungen, Fehler Median 1,4 m (max 5,2), Höhe 2,1 m,
  Blick 1,2°, Rest frei 0,3 px, Rand 1,9 px, Faktor 0,60 passt, abgelehnt 2 von 24, Verfolgung zurückgegeben: ja,
  blockiert: nichts`.
- **In einer Instanz:** `Position (Ragefireabgrund): Kartensperre an, Navigationspunkt da, geheim: nein, 24 Flugmeister
  (2 abgelehnt), 18 Lösungen, Rest 0,4 px, auf etwa 2 m, Ebene 1, Eingang 6 m entfernt, Verfolgung zurückgegeben: ja,
  blockiert: nichts`.
- **Im Kampf:** `/amisia selbsttest position kampf` oder "Position im Kampf testen" vor dem Kampf (wartet bis zu 3 Minuten)
  oder in ihm: dieser Lauf schaltet im Kampf nichts um, er liest 15 s nur den Navigationspunkt des zuletzt gehaltenen
  Flugmeisters und schreibt auf, ob die Werte im Kampf lesbar sind.

Die Testliste des Releases bittet um: einmal draußen, einmal in Ragefireabgrund (Eingang, bei einem Boss, einmal mit
Kampf), einmal mit steil gestellter Kamera, danach den Spielstand wie gewohnt.

### Arbeitspakete

Jedes Paket mit eigenen Tests grün; "parallel" heißt: berührt keine Datei eines anderen parallelen Pakets.

| Paket | Inhalt | Art | Hängt ab von | Parallel zu |
|---|---|---|---|---|
| A | `PosSolve.lua` + `tests/pos_sim.lua` + `test_pos_solve.lua`, Lizenzkopf | Kern (schwer) | - | B, C, D, G |
| B | `build_navanchors.py`, Rahmen in `build_dungeonmaps.py`, beide Datendateien, `modules.py`, TOC, Werkzeugtests | klein | - | A, C, D, G |
| C | `DungeonMapView.lua` aus `JournalParts.lua` herauslösen, Schnappschüsse gleich | klein bis mittel | - | A, B, D |
| D | `wow_stub.lua` (Kamera, Verfolgung) + `PosTrack.lua` + `test_pos_track.lua` | Kern (schwer) | Schnittstelle von A (`S.Start`/`S.Step`), sonst nur `pos_sim.lua` | B, C, G |
| E | `PosFloor.lua` + Test | klein | B (Format) | A, C, D |
| F | `PosDiag.lua`, Selbsttest, `pos_replay.py`, `AmisiaDB.posDiag`/`posState` | klein bis mittel | D | G, H |
| G | Bossbilder, grau, Goldrand auf der Ansicht (ohne Position) | klein | C | A, B, D, E |
| H | Punkt, Kreis, Zustandszeile, Chips, Folgen, "Nächster Boss" | klein bis mittel | C, D, E | F |
| I | kleine Dungeonkarte, Segment der Leiste, Abschnitt `dungeonmap`, Belegung | klein | C | A, B, D, E, F |
| J | Dokumente (ARCHITECTURE, D-218, F-290, F-291, CHANGELOG, THIRD-PARTY, Locales), Review gegen diese Spec | klein | alle | - |
| K | Karten der zwölf Instanzen ohne Kacheln (`import_dungeontiles.py`, `forever_dungeon_tiles.json`) | klein bis mittel | B | C bis I |

Reihenfolge der Releases: **Release 1** = A bis J, `dungeonmap.live` aus, `dungeonmap.diag` an. Der Nutzer macht die
Testliste; der Spielstand bringt `posDiag`. **Release 2** = Schwellen aus den Messungen, Entscheidung über die
Randmarken, über "im Kampf" und über den Standard von `dungeonmap.live`; die echten Läufe werden Testdaten.
C, G und I liefern auch ohne Position etwas Sichtbares (Bossbilder, kleine Karte) und dürfen vorab erscheinen.

## Was sich ohne Spieltest nicht belegen lässt

1. **Taint (D-62).** Amisia bekam 2026-11-05 "tainted by 'Amisia'" aus der Questverfolgung, nachdem es in einer
   Instanz Wegpunkt und Verfolgung angefasst hatte. Welcher Aufruf es war, wurde nie getrennt. Ob das Verfolgen
   eines Flugmeisters außerhalb des Kampfs dasselbe auslöst, zeigt nur der Lauf in Ragefireabgrund mit anschließendem
   Kampf und `build.py errors`. Fällt er durch, wird F-290 nicht freigeschaltet; F-291 bleibt.
2. **Geheime Werte im Kampf und im Bosskampf** (Lauf `kampf` des Selbsttests, nur lesend).
3. **Die Klemmregel am Bildrand** (Rest der Randmarken draußen gegen die Wahrheit).
4. **Faktor 0,6 des Blickwinkels und 2 m Augenhöhe** (drei Addons nennen dieselben Zahlen; der Messlauf bestätigt sie
   für diese Bildform, Rasse, Reittier).
5. **Kamera an der Wand**, **Ebenenwahl bei überlappenden Teilen**, **wie viele Flugmeister das Spiel ablehnt**.
6. **Ob der Navigationspunkt in der Instanz wirklich mit den Weltzahlen der Instanz rechnet** (Annahme aller
   gelesenen Addons; der Eingangstest in Ragefireabgrund zeigt es: Punkt am Eingang oder nicht).

## Später

- **Gruppenmitglieder:** neue Nachrichtenart `DP` auf `PARTY`/`RAID` (Instanz, x, y, z, Blick, live/alt), nur auf
  Anfrage eines Mitglieds mit offener Karte, 1 je Sekunde, nie in der Chatsperre, eigener Schalter; eigene Spec-Ergänzung.
- **Im Kampf weiter messen** (ein gehaltener Flugmeister plus Laufrichtung und `GetUnitSpeed`), nur wenn Punkt 1 und
  2 oben es erlauben.
- **Kamera an der Wand** ausgleichen; AreaPOI-Punkte als weitere Marken.
- **Gezeichnete Dungeonkarten des Spiels** per Datei-ID als zweiter Kartenstil (fehlen auf drei Client-Sprachen).
- **Position für den Sammler** (Drops und Questorte in Instanzen): ausdrücklich nicht ohne neue Entscheidung.

## Offene Fragen

1. Standard von "Eigene Position in Dungeons zeigen"? Vorschlag: **aus**, mit dem Chip "Position" gut sichtbar auf
   der Karte. Gründe: es leiht das verfolgte Ziel des Spiels (dein Questpfeil ist so lange weg), der Taint aus D-62
   ist für diesen Aufruf noch nicht ausgeschlossen, jeder Wechsel weckt andere Addons, und das Spiel hat den Bereich
   zweimal geschlossen. Nach bestandenem Spieltest fragen wir neu.
2. Das Spiel hat die Position in Instanzen absichtlich gesperrt; dieser Weg umgeht das. Bauen wir es trotzdem?
   Vorschlag: ja, klein, abschaltbar, ohne Gruppenversand in Version 1, und wir nehmen es heraus, sobald das Spiel es
   schließt oder die Regeln es verbieten.
3. Im Kampf: pausieren (Vorschlag, D-62) oder weiter messen wie andere? Vorschlag: pausieren, bis der Messlauf zeigt,
   dass Lesen und Umschalten im Kampf nichts stören.
4. Kleine Karte beim Betreten von selbst öffnen? Vorschlag: nein (die Dungeon-Leiste hat das Segment "Karte").
5. Der Löser ist eine Bearbeitung von GPL-Code eines anderen Addons, mit Namensnennung in `LICENSES/THIRD-PARTY.md`
   und im Dateikopf (D-157 erlaubt es, D-05 braucht dafür die enge Ausnahme). Einverstanden? Vorschlag: ja. Sein
   Randmodell übernehmen wir erst, wenn unser eigener Messlauf es bestätigt; bis dahin rechnen nur freie Marken.
6. Bossbilder auf der Karte statt Totenköpfen als Standard? Vorschlag: ja (abschaltbar).
7. Sollen die zwölf fehlenden Karten gleich danach als eigenes Paket kommen? Vorschlag: ja, zuerst die fünf einfach
   umrechenbaren (sfk, rfk, zf, barrow, hyjal).
8. Messdaten standardmäßig aufzeichnen, solange das Feature ungeprüft ist? Vorschlag: ja (lokal, gedeckelt, ohne Namen).

## Entscheidungen

2026-12-12, Auftrag des Nutzers ("ini maps und live posi tracking anschauen und es besser machen") -> D-218. Die
Vorschläge zu den Fragen 1 bis 4, 6 und 8 gelten, mit zwei Änderungen:

- **Frage 5, Randmarken:** sie rechnen von Anfang an mit (`opts.edges = true`), weil bei normaler, steiler Kamera
  keine freien Marken da sind. Eine Lösung mit weniger als 4 freien Marken braucht mindestens 8 Marken und die
  strengere Grenze `T.POS.MAX_RMS_EDGE`; stimmt das Randmodell nicht, verwirft der Restfehler sie, der Punkt bleibt
  blass. Der Messlauf schreibt frei und Rand getrennt auf. Passen sie im Spiel nicht, lässt der Filter sie weg.
- **Frage 7, fehlende Karten:** gleich mit (Paket K, nach B): die nach Norden ausgerichteten zuerst, die gedrehten,
  wenn freie Texturkoordinaten sauber gehen. Nur Datei-IDs und Platzierungen aus den GPL-Daten, keine Bilder.

**Beim Bau geändert (2026-12-12):**

- Nach der ersten Lösung führt ein Kalman-Filter den Ort, der Löser prüft nur noch; der Kreis kommt aus dem Filter.
- Punkt, Schalter und Zustandszeile stehen in einer eigenen Datei, `UI/DungeonMapPlayer.lua`.
- Der Positionstest startet auch mit einem Knopf in den Einstellungen und sagt jeden Schritt im Chat an.
- Die zwölf fehlenden Karten sind dabei (31 Instanzen, 67 Ebenen). Bei sfk, drowned, blackmaw, hyjal, alcaz, shaper, kroldok und
  barrow kennt keine Quelle die Höhen der Ebenen; dort entscheiden nur die Kacheln und die gezeigte Ebene.
- Alle Grenzen in `T.POS` sind Startwerte aus der Simulation (`tests/pos_sim.lua`) und bleiben es bis zur Messung im Spiel.
