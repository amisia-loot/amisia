# Spec: Dungeon-Journal wie aus einem Guss: Quests mit EP, Bosse mit Fähigkeiten, Karte mit Nummern, Quests für Einsteiger

Stand: 2026-12-21 · Status: freigegeben (2026-12-21) ·
Feature: F-350 (Dungeon-Quests), F-351 (Karte), F-352 (Boss-Fähigkeiten), F-353 (Seite Quests für Einsteiger)

## Ziel

Der Nutzer hat am 2026-12-21 per Sprache und mit Bildern eines anderen Addons fünf Wünsche geäußert. Dazu kommt ein
sechster für die eigene Seite Quests. Seine Worte:

- "wie wir es bei allen Dungeons machen sollen"
- "das richtig schön sauber, ordentlich ausarbeiten in jeder Dungeon und Raid"
- "wenn man als neuer Spieler diesen Tab öffnet, hat man keine Ahnung, was man hier macht"

Gelöst ist es, wenn drei Dinge gelten:

- Wer Blackfathom öffnet, sieht oben, wie viel Erfahrung die Quests bringen und welche Stufe man danach hat.
- Darunter stehen seine Quests nach "Im Log" und "Verfügbar", jede mit EP, Belohnungen, Pfeil und Raute; ein Klick klappt
  jeden Schritt auf.
- Ein Klick auf Lady Sarevess zeigt ihre wichtigsten Fähigkeiten mit Symbol und einem Satz über ihrer Beute.

Ideen stammen aus der Recherche vom 2026-12-21: Bilder des Nutzers und das Journal eines Addons unter "All Rights
Reserved". Von dort sind nur Ideen übernommen, nichts aus seinen Daten oder seinem Code (D-03, D-04). Die Notizen liegen
außerhalb des Repos.

## Was es tut

**1. Dungeon > Quests (F-350).** Der Reiter wird eine Liste über die ganze Breite und ersetzt das heutige Quest-Journal
mit Liste links und Quest rechts (F-138). Von oben nach unten:

- **EP-Kopf:** links groß "+29.475 EP" und darunter "6 Quests". Rechts steht "Nach diesen Quests: Stufe 30 > Stufe 31",
  "20 % in Stufe 31" und ein Balken: die eigene EP dunkel, die EP der Quests hell, mit "10.449 / 50.800" darin. Das gilt
  auch über mehrere Stufen hinweg. Fehlt für eine Quest der Wert, steht "~" davor ("geschätzt"). Die Werte kommen aus
  `ns.QuestXP`/`D.XPSum` wie heute. Der Kopf ersetzt die Zeile "Lauf: +… EP" im Bild (F-139).
- **Schalter und Knopf:** der Schalter "Erledigte ausblenden" (gibt es schon). Dazu der rote Knopf "Quests abholen": er
  setzt den Wegpunkt auf den nächsten Questgeber einer noch nicht angenommenen Quest. Jeder weitere Klick nimmt den
  nächsten, nach Nähe sortiert, wie die Route des Laufplaners (F-139). Quests, die im Dungeon starten, überspringt er.
- **Gruppen mit Zahl:** "Im Log 1", "Verfügbar 4", "Gesperrt 2" (mit Grund: Stufe, Vorquest) und "Erledigt 3". "Gesperrt"
  und "Erledigt" sind eingeklappt.
- **Zeile einer Quest:**
  - links das Questzeichen in einer Scheibe: gelbes "!" annehmbar, "?" im Log, gelbes "?" abgabebereit, Haken erledigt;
    eine Quest im Log hat dazu einen farbigen Rand links;
  - dann die Stufe in ihrer Farbe und der Titel; darunter die Marken "Teil 1 von 2", "Im Dungeon" oder "Draußen", die Zone
    und der Geber, bei einem Gegenstand als Start "Beute: <Item> (<Gegner>)";
  - rechts bis zu sechs Belohnungen als Symbole (Upgrade mit grünem Rand), die EP in Rosa, das Gruppensymbol mit der Zahl
    der Gruppenmitglieder, die sie haben (F-178), der Pfeil (Wegpunkt) und die Raute (Weltkarte).
- **Ein Klick klappt die Quest auf,** darunter von oben nach unten:
  - "Ort: Ashenvale 11.6, 34.3 · Je'neu Sancrea";
  - "Was zu tun ist" (der Zieltext);
  - "Schritte": der Questweg aus F-349 mit den Vorquests ("optional", "Erledigt" mit Haken), jeder Schritt mit Ort, Pfeil
    und Raute;
  - "Sammeln": die Symbole der Items, die man besorgen muss;
  - "Belohnung": die Items als Kacheln mit dem Vergleich zum Getragenen (gibt es schon).

  Ein zweiter Klick klappt sie wieder zu.

**2. Karte (F-351).** Auf der Dungeon- und Raidkarte trägt jedes Bossbild:

- unten rechts seine Nummer in der Reihenfolge;
- darüber "St. 25" in der Farbe der Stufe;
- einen grünen Haken, wenn er in diesem Lauf tot ist (heute wird er grau).

Ein Klick öffnet wie heute den Boss, jetzt aufgeklappt mit Fähigkeiten und Beute. Mit Rechtsklick lässt sich der Boss wie
heute markieren.

**3. Bosse mit Fähigkeiten (F-352).** Die Zeile eines Bosses im Reiter Bosse zeigt:

- das Bild mit der Nummer, die Stufe und den Namen;
- "Boss · 14 Gegenstände";
- rechts bis zu acht Beutesymbole.

Aufgeklappt stehen oben "Fähigkeiten": die vier bis fünf wichtigsten, jede mit Zaubersymbol, Name und einem Satz, was
passiert. Darunter steht "Beute" wie heute in zwei Spalten, mit Platz und Art, Dropchance und "Neu in Forever". Name, Symbol
und Satz liefert das Spiel selbst in seiner Sprache (`C_Spell.GetSpellName`, `GetSpellTexture`, `GetSpellDescription`, mit
ausgefüllten Zahlen). Amisia kennt nur die Zaubernummern je Boss. Ohne bekannte Fähigkeiten steht dort grau "Noch keine
Fähigkeiten bekannt."

**4. Seite Quests für Einsteiger (F-353).**

- Oben steht ein Kasten "Was jetzt?" mit drei Zeilen:
  - "Abgabebereit: 2", ein Klick öffnet die nächste;
  - "Im Log: 16", ein Klick zeigt sie;
  - "In deiner Nähe annehmbar: 5 (Stufe 24-30)", die besten fünf nach Nähe und Stufe, ein Klick auf eine öffnet ihren
    Questweg.
- Die Liste darunter gruppiert wie der Dungeon-Reiter: "Im Log", dann "Verfügbar in <Zone>", dann die anderen Zonen.
  Jede Zeile hat EP, Belohnungssymbole, Pfeil und Raute wie oben.
- Die Filter (Gesperrt, Erledigt, Reihen, Upgrades, Nur für mich) wandern hinter einen Knopf "Filter".
- Beim ersten Öffnen steht eine Zeile Hilfe: "Hier findest du jede Quest für deine Figur: was als Nächstes dran ist, was
  du annehmen kannst und wohin du gehst."

## Was es ausdrücklich nicht tut

- Kein Levelführer über viele Zonen und keine Taktik-Texte wie "geh aus dem Feuer". Die Sätze der Fähigkeiten sind die
  des Spiels: Sie sagen, was passiert, nicht, was man tun soll.
- Keine Fähigkeiten aus Addons ohne passende Lizenz. Dazu gehören das Addon der Vorlage, DBM und BigWigs, auch wenn sie
  Forever-Module haben (D-04). Wowhead nie.
- Kein Mitschreiben der Boss-Zauber im Spiel. Forever hält die Zauber fremder Einheiten geheim
  (`SecretWhenUnitSpellCastRestricted`), Amisia kann sie nicht speichern.
- Keine Pins aller Questziele auf der Weltkarte (F-349 Frage 5 bleibt offen).
- Gilden-, Rang- und Speedrun-Ranglisten gehören nicht dazu.

## Abläufe

1. Ein Druide auf Stufe 26 öffnet Dungeons & Raids > Blackfathom > Quests.
   - Oben steht "+29.475 EP · 6 Quests · Nach diesen Quests: Stufe 30 > 31".
   - Unter "Im Log 1" steht "Inmitten der Ruinen" mit blauem Rand.
   - Unter "Verfügbar 4" stehen "Treue zu den Alten Göttern" (Teil 1 von 2, "Beute: Feuchte Notiz (Blackfathom Tide
     Priestess)") und drei weitere.
2. Er klickt "Quests abholen". Der Pfeil zeigt zu Je'neu Sancrea in Ashenvale, der nächste Klick zum nächsten Geber.
3. Er klickt "Die Essenz von Aku'mai". Die Zeile klappt auf: Ort, was zu tun ist, die Schritte mit der optionalen Vorquest
   "Ärger in der Tiefe" (Erledigt) und unter "Sammeln" der Saphir.
4. Er wechselt zur Karte und klickt Lady Sarevess (Nummer 2, St. 25). Der Reiter Bosse öffnet sie mit "Fähigkeiten":
   Gabelblitzschlag, Frostnova, Verlangsamen, jede mit Symbol und Satz. Darunter steht ihre Beute mit Dropchance.
5. Ein neuer Spieler öffnet die Seite Quests. "Was jetzt?" zeigt "In deiner Nähe annehmbar: 5", ein Klick auf die erste
   öffnet ihren Questweg mit "Hinführen".

## Abnahmekriterien

- Wenn du Blackfathom > Quests öffnest, dann steht oben die EP aller offenen Quests mit "Nach diesen Quests: Stufe X > Y"
  und dem Balken, darunter die Gruppen "Im Log" und "Verfügbar" mit Zahl, jede Quest mit EP, Belohnungssymbolen, Pfeil und
  Raute.
- Wenn du dort eine Quest anklickst, dann klappt sie auf mit Ort, "Was zu tun ist", den Schritten samt Vorquests und
  "Sammeln"; der Pfeil eines Schritts setzt den Wegpunkt.
- Wenn du "Quests abholen" mehrmals klickst, dann zeigt der Wegpunkt nacheinander zu den Gebern der noch nicht angenommenen
  Quests, der nächste zuerst.
- Wenn du auf der Karte eines Dungeons einen Boss ansiehst, dann trägt sein Bild Nummer und Stufe; ein Klick öffnet ihn
  unter Bosse mit "Fähigkeiten" (Symbol, Name, Satz auf Deutsch) über seiner Beute.
- Wenn du die Seite Quests öffnest, dann steht oben "Was jetzt?" mit Abgabebereit, Im Log und den annehmbaren in deiner
  Nähe, und die Filter sind hinter "Filter".

## Sonderfälle

- **Englischer Client:** Die Fähigkeiten kommen in der Sprache des Clients. Steht `ui.language` anders, trotzdem in der des
  Clients, denn das Spiel liefert nur diese.
- **Bossmods:** Ein Zauber, den der Client nicht kennt (eine geänderte Nummer in Forever), fällt weg. Der Bau prüft jede
  Nummer gegen `SpellName` von wowf.
- **Forever-Dungeons:** Sie haben keine offene Quelle (Blackmaw Hold, Demon Fall Canyon, Karazhan Crypts, Ruins of
  Lordaeron, Drowned City, Krol'dok, Barrow ohne fünf Bosse). Dort steht "Noch keine Fähigkeiten bekannt", bis eine Quelle
  oder der Nutzer sie nennt (Frage 3).
- **Quest-EP auf Höchststufe:** Auf Stufe 60 zeigt der Kopf statt der Stufe "Höchststufe" und nur die EP.
- **Kampf:** Weltkarte und Wegpunkte des Spiels gehen nicht (`Map.ClientSafe`). Der Pfeil von Amisia geht.
- **Gruppe:** Die Zahl der Mitglieder mit der Quest kommt aus F-178. Ohne Gruppe fehlt das Symbol.

## Missbrauch/Vertrauen

Nichts Neues. Es gibt keine neue Nachricht, die Gruppenzahl kommt aus dem bestehenden Austausch (F-178).

## Daten

- **Boss-Fähigkeiten (F-352):** ein neues Datenstück `BOSS_SPELLS` (lazy) mit `[NPC] = { Zauber, ... }`, höchstens fünf je
  Boss, dazu das Symbol (FileDataID).
  - Quelle der klassischen Bosse ist CMaNGOS classic-db: `LICENSE.md` GPL-3.0, die Tabellen `creature_ai_scripts`
    (Zauber in EventAI), `creature_spell_list` und `creature_template`. Die Nummern der Skripte kommen aus den `SPELL_*` der
    ScriptDevAI-Dateien von mangos-classic (GPL-2.0-or-later, also GPL-3.0-fähig); dort werden nur die Nummern gelesen,
    kein Code übernommen. Laut Recherche haben damit 242 von 250 klassischen Bossen Zauber.
  - Quelle der Forever-Raids: MyBossSuite (GPL-3.0, aus Warcraft-Logs-Auswertungen) für 13 Bosse des Hyjalgipfels und 5 der
    Tiefengrabhügel, nur Dateien mit dem Kopf von `wcl-ingest` (Frage 2).
  - Geholt wird beides mit einem neuen `build.py bossdb` (GitHub-API, ein Abruf je Datei, Cache `~/addons/_cache/cmangos`),
    so wie `build.py questie`. `build.py data` liest nur den Cache.
  - Die Auswahl der wichtigsten macht der Bau. Es zählen nur Kampfzauber; passive Zauber, "Schießen" und "Werfen" sowie
    Nummern, die wowf nicht kennt, fallen weg. Die Rangfolge:
    - Kontrolle (Furcht, Betäuben, Verlangsamen, Bewegungsunfähigkeit): +3
    - Flächenschaden: +2
    - Beschwören: +2
    - Wut oder Schwelle (unter 30 %): +2
    - Debuff auf Spieler: +1
    - direkter Schaden: +1
    - Gleichstand: der häufigere zuerst
  - Dazu kommt `tools/boss_spells_hand.json` für Bosse, die der Nutzer im Spiel benennt, mit Quellenvermerk.
  - Lizenzvermerke kommen in `Amisia/LICENSES/THIRD-PARTY.md` (CMaNGOS, mangos-classic, MyBossSuite) und
    `DECISIONS` (neue D).
- **Quests (F-350, F-353):** keine neuen Daten. Es zählen EP (`ns.QuestXP`), die Ziele, Orte und Schritte aus F-349, die
  Gruppe aus F-178 und die Belohnungen aus `ns.QuestRewards`.
- **AmisiaDB:** `settings.bis.dquestOpen` (die aufgeklappte Quest im Dungeon-Reiter, nur bis `/reload`, also nicht
  gespeichert), `settings.questsPage.filtersOpen` und `settings.questsPage.helpSeen`. Sie kommen in
  `docs/ARCHITECTURE.md`.
- **Karte (F-351):** keine neuen Daten; die Stufe kommt aus den Bossdaten (`npcs`, Stufe aus dem NPC-Scan oder der
  Dungeonstufe).

## Offene Fragen

1. Darf CMaNGOS classic-db (GPL-3.0) als neue Quelle für die Zauber der klassischen Bosse dazukommen, mit Vermerk in
   `LICENSES`? Vorschlag: ja.
2. Darf MyBossSuite (GPL-3.0; die Werte stammen aus Warcraft-Logs-Auswertungen) für die Forever-Raidbosse dazukommen?
   Vorschlag: ja, nur die Dateien aus Logs.
3. Wie kommen die Fähigkeiten der Forever-Dungeons ohne Quelle zu uns: leer lassen, bis eine Quelle kommt, oder nennst du sie
   mir aus dem Spiel und ich trage sie von Hand ein? Vorschlag: zuerst leer mit "Noch keine Fähigkeiten bekannt", von Hand
   nur, was du meldest.
4. Ersetzt die neue Liste im Dungeon-Reiter Quests das Journal mit Liste links und Quest rechts (F-138) ganz? Vorschlag:
   ja, das Aufklappen zeigt alles, was rechts stand.
5. Seite Quests: Soll die Liste nach "Im Log" > "Verfügbar hier" > andere Zonen gruppiert sein statt nach Zonen A-Z?
   Vorschlag: ja, die Zonenwahl bleibt als Filter.
6. Reihenfolge des Baus: Vorschlag (1) Dungeon-Quests mit EP-Kopf, (2) Karte, (3) Fähigkeiten, (4) Seite Quests, jedes
   als eigenes Release-fertiges Stück.

## Entscheidungen

- 2026-12-21: alle sechs Fragen: "Passt, so bauen" -> die Vorschläge gelten: (1) CMaNGOS classic-db als Quelle der
  klassischen Boss-Zauber, (2) MyBossSuite nur mit den Dateien aus Warcraft-Logs-Auswertungen, (3) Forever-Dungeons ohne
  Quelle erst "Noch keine Fähigkeiten bekannt", von Hand nur, was der Nutzer meldet, (4) die neue Liste ersetzt das
  Quest-Journal F-138, (5) Seite Quests gruppiert nach Im Log > Verfügbar hier > andere Zonen, (6) Reihenfolge
  Dungeon-Quests, Karte, Fähigkeiten, Seite Quests.
