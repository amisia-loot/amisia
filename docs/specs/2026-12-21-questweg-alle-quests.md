# Spec: Questweg für jede Quest, Schritt für Schritt

Stand: 2026-12-21 · Status: freigegeben (2026-12-21) ·
Feature: F-349 (der Klick aus dem Planer ist F-348 und schon gebaut)

## Ziel

Wunsch des Nutzers 2026-12-21: "die Quests richtig übersichtlich, einfacher, verständlicher machen mit den einzelnen
Schritten ... easy zu wissen, jeden Schritt, den ich machen muss für die Quest, für das Item." Heute klappt ein Klick auf
eine Quest der Seite Quests nur die Titel der Reihe und die Belohnungen auf. Wer annimmt, was zu tun ist, wo die Gegner
stehen und wo man abgibt, steht nirgends. Gelöst ist es, wenn man das Item "Geistjägerkopfputz" aus dem Planer
anklickt und die Quest "Frostmaw" allein mit Amisia schafft, auch ihre Vorquest.

Vorbild sind der Questweg der Dungeon-Quests (F-135, F-138: Schrittkarten mit Haken, Wegpunkt und "Nächster Schritt")
und das, was andere Quest-Addons gemeinsam haben (Recherche 2026-12-21, nicht im Repo genannt):
- eine Zeile pro Handlung: Symbol, Verb, Ziel und Ort;
- immer "Zone (x, y)" mit einem Knopf für die Karte;
- nur der nächste Schritt ist hervorgehoben;
- den Fortschritt liest Amisia aus dem Spiel, er wird nicht von Hand abgehakt.

## Was es tut

**Questansicht.** Ein Klick auf eine Quest der Seite Quests öffnet die Quest auf der ganzen Seite. Dasselbe tut ein
Klick auf das Quest-Symbol im Planer (F-348). Von oben nach unten:

1. **Kopf:** "< Alle Quests", dann der Titel, Level, Zone und die Fraktion. Dazu eine Plakette für den Status:
   - "Annehmbar" in Gold;
   - "Im Log" in Blau;
   - "Abgabebereit" in Grün;
   - "Erledigt" mit Haken;
   - "Gesperrt: <Grund>" in Rot.

   Darunter steht "Reihe 2/3", wenn die Quest Teil einer Reihe ist.
2. **Nächster Schritt:** ein goldener Kasten mit dem ersten offenen Schritt und einem großen Knopf "Hinführen". Der
   Knopf setzt Amisias Pfeil und den Wegpunkt des Spiels.
3. **So geht's:** nummerierte Schritte, und zwar für jede offene Quest der Reihe bis zu dieser Quest, nicht nur für
   diese. Erledigte Vorquests stehen zusammengefasst in einer Zeile "✓ 2 Vorquests erledigt"; ein Klick klappt sie
   auf. Über den Schritten jeder Quest steht ein kleiner Kopf "Quest 2 von 3: Frostmaw". Die Arten von Schritten, jede
   mit ihrem Symbol aus `T.ATLASES`:
   - **Annehmen** (gelbes !): "Nimm die Quest bei Melor Stonehoof an", grau "Donnerfels (61, 80)".
     - Startet die Quest durch ein Item: "Heb <Item> auf", grau "fällt von <Gegner>, <Zone> (x, y)".
   - **Töten** (Schwert): "Töte Frostmaw", grau "Alteracgebirge (37, 66)". Bei mehreren Orten steht der nächste,
     dahinter "+2 Orte"; der Tooltip nennt alle.
   - **Besorgen** (Beutel): "Besorge Frostmaw's Mähne", grau "fällt von Frostmaw, Alteracgebirge (37, 66)". Bei
     mehreren Gegnern stehen höchstens drei.
   - **Benutzen** (Zahnrad): "Untersuche Tome of Mel'Thandris", grau mit dem Ort.
   - **Erkunden** (Raute): "Erkunde Frostmane Hold", grau mit dem Ort.
   - **Mitnehmen**: "Hab <Item> dabei", für ein Item, das die Quest braucht, das aber kein Ziel ist.
   - **Abgeben** (gelbes ?): "Gib die Quest bei Melor Stonehoof ab", grau mit dem Ort.

   Ist die Quest im Log, nimmt Amisia die Zieltexte des Spiels, also deutsch und mit Stand, zum Beispiel "Frostmaw's
   Mähne: 0/1".
   - Ein erledigter Schritt bekommt einen grünen Haken und wird grau.
   - Der nächste Schritt bekommt einen goldenen Rand und "Jetzt".
   - Jeder Schritt mit Ort hat rechts den Pfeil (Wegpunkt) und die Raute (Weltkarte), wie die Schritte beim Zugang
     (F-266).
4. **Belohnung:** die Items als Kacheln, ein Upgrade mit dem Zuwachs in Grün. Das Item, über das man aus dem Planer
   kam, ist markiert.
5. **Voraussetzungen** (eingeklappt): Level, Beruf, Fraktion, Klasse, Rasse und Vorquests, jede Zeile mit grünem
   Haken oder rotem Kreuz. Hinweis-Quests stehen gesondert als "optional".

**Liste.** Die Liste der Seite bleibt, wie sie ist (Zonen, Filter, Suche). Nur der Klick auf eine Quest öffnet jetzt
die Ansicht, statt Reihe und Belohnungen einzuklappen. Der Wegpunkt-Knopf der Zeile bleibt.

**Texte.**
- Verben und Sätze sind deutsch.
- NPC-Namen nimmt Amisia aus dem eigenen NPC-Scan (deDE), sonst stehen sie englisch.
- Item-Namen kommen vom Spiel.
- Questtitel wie bisher: deutsch, sobald das Spiel die Quest kennt.

## Was es ausdrücklich nicht tut

- Kein Levelführer: keine Reihenfolge über viele Quests und keine Route durch eine Zone. Das wäre eine eigene Spec.
- Keine Pins aller Ziele auf der Weltkarte. Die Karte zeigt nur das gewählte Ziel, wie heute.
- Kein Pfeil, der von allein zum nächsten Schritt springt. Der Nutzer klickt "Hinführen".
- Keine Dropchancen bei Quest-Items: die erlaubten Quellen (QuestieDB) haben keine.
- Keine Ziele für Quests, die QuestieDB für Forever nicht kennt. Das sind 3150 von 4611 Quests. Bei den anderen steht
  "Ziel siehst du im Questlog, sobald du die Quest hast" und, wo bekannt, der Abgeber.
- Der Questweg der Dungeon-Quests (F-138) bleibt seine eigene Seite. Er bekommt nur dieselben Zielzeilen (Frage 4).
- Keine Daten von Wowhead (D-03).

## Abläufe

1. Ein Tauren-Druide auf Stufe 34 klickt im Planer beim Kopf auf das Quest-Symbol von "Geistjägerkopfputz". Die Seite
   Quests öffnet "Frostmaw" mit "Gesperrt: erst Vorquest" und seiner Reihe bei Melor Stonehoof in Donnerfels
   (... > Steelsnap > Frostmaw).
   - "Nächster Schritt" nennt das Annehmen der ersten offenen Vorquest, mit Ort und "Hinführen".
2. Er macht die Vorquests. Jeder erledigte Schritt bekommt den Haken, und "Nächster Schritt" springt weiter.
   - Danach kommt "Frostmaw": Annehmen bei Melor Stonehoof, Donnerfels (61, 80).
   - "Hab Frisches Aas dabei" (der Köder, er fällt von vier Gegnern).
   - "Besorge Frostmaw's Mähne, fällt von Frostmaw, Alteracgebirge (x, y)".
   - "Gib die Quest bei Melor Stonehoof ab".
3. Hat er "Frostmaw" im Log, steht beim Besorgen "Frostmaw's Mähne: 0/1". Nach dem Kill steht dort "1/1" mit Haken,
   und das Abgeben ist "Jetzt".
4. "< Alle Quests" führt zurück zur Liste, mit derselben Suche und demselben Filter.

## Abnahmekriterien

- Wenn du im Planer auf das Quest-Symbol eines Quest-Items klickst, dann öffnet sich die Seite Quests mit der Ansicht
  dieser Quest, und ihr Item ist unter "Belohnung" markiert.
- Wenn die Quest eine offene Vorquest hat, dann beginnen die Schritte bei der Vorquest, und "Nächster Schritt" nennt
  deren Annehmen mit Ort.
- Wenn die Quest im Log ist, dann stehen die Ziele mit Stand ("0/1"); ein fertiges Ziel hat den Haken, und "Abgeben"
  wird "Jetzt".
- Wenn du bei einem Schritt "Töten" oder "Besorgen" den Pfeil klickst, dann zeigen Amisias Pfeil und der Wegpunkt zum
  nächsten Ort der Gegner.
- Wenn du eine Quest ohne bekannte Ziele öffnest, dann stehen Annehmen und Abgeben, dazwischen "Ziel siehst du im
  Questlog". Es kommt kein Fehler.

## Sonderfälle

- Englischer Client: die Verben sind englisch, die Namen kommen aus den Daten.
- Kampf: die Weltkarte öffnet sich nicht (wie heute, `Map.ClientSafe`), der Pfeil geht.
- Ein Gegner nur im Dungeon: der Ort ist "im Dungeon (Eingang: Zone x, y)", und der Pfeil zeigt zum Eingang.
- "Eine von": eine Vorquest, die eine von mehreren sein darf, steht als "Eine von: A, B" (wie beim Zugang).
- Eine Reihe mit mehr als 15 Quests: wie F-135 die letzten 15, davor "… und N frühere".
- `/reload`: die Ansicht bleibt offen (`questsPage.open`).
- Eine Quest der anderen Fraktion: die Ansicht geht, "Gesperrt: nur Allianz".
- Modul Quests aus: der Klick im Planer sagt, wie man es einschaltet (F-348).

## Missbrauch/Vertrauen

Nichts. Es gibt keine Nachricht und keinen Austausch; alles bleibt lokal.

## Daten

- **`QUEST_DATA`** (`tools/build_quests.py`, Quelle QuestieDB, schon erlaubt nach D-157) bekommt neue Teile:
  - je Quest den Abgeber und die Ziele: Gegner, Items, Objekte, Erkunden mit Ort, und die mitzunehmenden Items;
  - in `N` die Gegner der Ziele und die Gegner, die die Ziel-Items droppen, mit höchstens drei Orten je Zone,
    zusammengefasst zu Ortsmitten;
  - eine Tabelle `O` für Objekte;
  - eine Tabelle `I` für Ziel-Item -> Gegner, höchstens vier.

  Gemessen: 3038 Gegner und 440 Objekte. Die Datei wächst geschätzt um 150 bis 250 KB. Sie wird nur geladen, wenn die
  Seite Quests offen ist (LazyData).
- **AmisiaDB:** `settings.questsPage.open` (die offene Quest, eine Zahl) und `settings.questsPage.openPre` (ob die
  erledigten Vorquests aufgeklappt sind). Beides steht in `docs/ARCHITECTURE.md`.
- Keine neue Nachricht, keine Exportzeile, kein Einfügeblock.

## Offene Fragen

1. Soll der Klick auf eine Quest der Liste die neue Ansicht öffnen, statt Reihe und Belohnungen in der Liste
   aufzuklappen? Vorschlag: ja. Das Aufklappen fällt weg, die Ansicht zeigt beides besser.
2. Sollen die Schritte die ganze offene Reihe bis zur Quest zeigen, mit den erledigten Vorquests in einer Zeile?
   Vorschlag: ja.
3. Welcher Ort der Gegner steht vorn? Vorschlag: der nächste zur eigenen Position, mit "+N Orte" und allen im Tooltip.
4. Sollen die Dungeon-Quests (F-138) dieselben Zielzeilen bekommen? Vorschlag: ja, im selben Zug. Dort fehlen sie
   heute auch.
5. Pins aller Ziele der offenen Quest auf der Weltkarte, wie bei den großen Quest-Addons? Vorschlag: nicht jetzt,
   sondern als eigene kleine Spec danach.

## Entscheidungen

- 2026-12-21: alle fünf Fragen: "Passt." -> die Vorschläge gelten: (1) der Klick in der Liste öffnet die Ansicht, das
  Aufklappen fällt weg; (2) die ganze offene Reihe, erledigte Vorquests in einer Zeile; (3) der nächste Ort vorn, alle im
  Tooltip; (4) die Dungeon-Quests bekommen dieselben Zielzeilen; (5) keine Pins aller Ziele, später eigene Spec.
