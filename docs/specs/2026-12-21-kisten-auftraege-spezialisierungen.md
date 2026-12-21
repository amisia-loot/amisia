# Spec: Händlergunst mit Kisten und Handwerksaufträgen, Berufs-Spezialisierungen

Stand: 2026-12-21 · Status: freigegeben (2026-12-21) ·
Feature: F-345

Nutzer 2026-12-21 mit Datendateien eines anderen Addons: "Helfen uns diese Dateien beim Modul für Berufe?", dann
"Spec schreiben". Die Dateien selbst tragen keine Lizenz und werden nicht übernommen (D-03, D-04, D-157); diese Spec
baut dieselben Inhalte aus Amisias eigenen Quellen.

## Ziel

Die Ansicht Händlergunst sagt heute nur "Gunst gibt es für volle Kisten und Handwerksaufträge". Danach soll ein Spieler
sehen: welche Kiste er womit füllt und was sie bringt, was ein Handwerksauftrag verlangt und wo der Kunde steht, und
wie er eine Berufs-Spezialisierung bekommt. Gelöst, wenn er eine Kiste oder einen Auftrag aus der Tasche ohne fremde
Seite abgibt.

## Was es tut

- **Händlergunst bekommt drei Reiter:** "Rezepte" (das Bisherige), "Kisten", "Aufträge", als Textreiter wie die
  übrigen Reiter der Seite (D-67).
- **Kisten:** je Stufe (Lehrling, Geselle, Experte, Fachmann) die Kisten für Rohstoffe (Kräuter, Erz, Stoffe,
  Kuriositäten) und für Hergestelltes (Gewebe, Barren, Teile). Bei jeder Kiste stehen die Bündel, von denen eines sie
  füllt, mit Menge, "hast" aus Taschen und Bank (wie die Einkaufsliste der Route) und grün, wenn eines reicht. Dazu die
  Gunst der versiegelten Kiste (Rohstoffe 5/10/15/20, Hergestelltes 10/20/30/40) und wo sie abgegeben wird (Marcy
  Baker im Rotkammgebirge, Dokimi im Brachland; ein Klick setzt den Wegpunkt). Kisten in deinen Taschen stehen oben.
- **Aufträge:** alle Handwerksaufträge nach Beruf und Rang (Geselle, Experte, Fachmann): das verlangte Item, ob du es
  hast, ob du das Rezept kennst und wer in der Gilde es herstellen kann (Daten von F-035), der Kunde mit Zone (Klick:
  Wegpunkt), Aufträge nur einer Fraktion nur bei ihr. Aufträge in deinen Taschen und angenommene Auftrags-Quests oben.
- **Einführungsquests:** über den Kisten die einmaligen Quests am Gunst-Händler ("Shipping Label", "You're Hired!",
  "Special Deliveries") mit ihrer Gunst und einem Haken, wenn erledigt.
- **Tooltips:** auf einer Kiste "Füllen mit einem von: …" mit "hast" und der Gunst; auf einem Auftrag das Item, der
  Kunde und wer in der Gilde es herstellen kann. Hinter einer Einstellung (Frage 2).
- **Spezialisierungen:** auf der Seite des Berufs (Schmiedekunst, Ingenieurskunst, Lederverarbeitung) eine Karte
  "Spezialisierung": die Wege (Rüstungsschmied, Waffenschmied und die drei Meister; Gnomen- und Goblin-Ingenieur;
  Drachenschuppen-, Elementar- und Stammeslederverarbeitung), je Weg Mindeststufe, die Quests der eigenen Fraktion mit
  Geber und Ort (Klick: Wegpunkt), was mitzubringen ist mit "hast", und welche Rezepte der Weg freischaltet. Die
  gelernte Spezialisierung ist markiert, die andere Seite einer Wahl (Gnom/Goblin, Rüstung/Waffe) ausgegraut mit
  "schließt sich mit … aus".

## Was es ausdrücklich nicht tut

- Kein Levelleitfaden aus fremden Seiten: die Route (F-137) rechnet den Weg weiter selbst.
- Keine Daten oder Texte aus den hochgeladenen Dateien und keine Links auf Fan-Seiten.
- Kein Austausch mit anderen Spielern: nichts Neues geht über das Netz.
- Keine Twinks: "hast" zählt den eigenen Charakter (Taschen und Bank), wie die Einkaufsliste ohne "Twinks".
- Keine Auswahl, welcher Auftrag sich am meisten lohnt (Ruf je Gold): erst wenn der Ruf bekannt ist (Frage 1).

## Abläufe

1. Ein Spieler plündert eine "Waylaid Crate: Apprentice Herbs". Sein Tooltip sagt, womit er sie füllt; unter Berufe >
   Händlergunst > Kisten steht sie oben, das Bündel mit genug Kräutern grün.
2. Er füllt sie, klickt auf "abgeben bei", läuft zum Wegpunkt und gibt die versiegelte Kiste ab.
3. Er findet einen "Craftsman's Writ: Mithril Frag Bomb". Unter Aufträge steht er oben: Item fehlt, zwei Ingenieure der
   Gilde können es herstellen; er fragt sie (F-233), bekommt die Bombe und läuft zum Kunden.
4. Ein Schmied auf Stufe 40 öffnet Schmiedekunst > Spezialisierung, sieht Rüstungs- und Waffenschmied mit ihren Quests
   und Materialien und klickt den Geber an.

## Abnahmekriterien

- Wenn du unter Berufe > Händlergunst "Kisten" wählst, dann stehen 30 Kisten nach Stufe, jede mit ihren Bündeln,
  Mengen und der Gunst, und eine Kiste aus deinen Taschen steht oben.
- Wenn du von einem Bündel genug in Taschen oder Bank hast, dann ist seine Zeile grün.
- Wenn du "Aufträge" wählst, dann steht jeder Auftrag mit Item, Rang, Kunde und Zone; ein Klick auf den Kunden setzt
  den Wegpunkt; Aufträge der anderen Fraktion fehlen.
- Wenn ein Gildenmitglied das verlangte Item herstellen kann (braucht: Gilde), dann steht sein Name beim Auftrag.
- Wenn du als Ingenieur ab Stufe 30 die Karte "Spezialisierung" öffnest, dann siehst du Gnomen- und Goblin-Ingenieur
  mit den Quests deiner Fraktion; hast du eines gelernt, ist es markiert und das andere ausgegraut.

## Sonderfälle

- Client auf Deutsch: Kisten-, Bündel- und Item-Namen kommen aus dem Client (`GetItemInfo`), bis dahin der englische
  Name der Daten; Quest- und NPC-Namen englisch wie bei Zugang (D-199).
- Bank nie geöffnet: "hast" zählt nur die Taschen und sagt das.
- Eine Kiste, ein Auftrag oder eine Spezialisierungs-Quest ohne Ort in den Quellen: "Ort unbekannt", kein Wegpunkt.
- Ein neuer Client-Build mit neuen Kisten oder Aufträgen: sie kommen mit `build.py data`; eine Kiste, deren Bündel
  der Client nicht nennt, steht ohne Bündel mit "Inhalt unbekannt".
- Im Kampf: nur Anzeige, nichts Geschütztes; Wegpunkt wie bisher über `Map.ClientSafe()`.
- TBC/Era: die Berufe-Seite gibt es dort nicht; nichts davon lädt (F-228).

## Missbrauch/Vertrauen

Nichts Neues: alles kommt aus den eigenen Daten, dem eigenen Charakter und den Rezeptdaten der Gilde, die es heute
schon gibt (F-035, D-19). Keine Nachricht, kein Einfügen.

## Daten

- **Quellen (alle schon erlaubt):**
  - Kisten aus den Client-Tabellen: das Item "Waylaid Crate: …" (`ItemSparse`), sein Zauber "Stock Crate"
    (`ItemXItemEffect`, `ItemEffect`), dessen Beschreibung die Bündel nennt (`Spell.Description_lang`: "$M3
    Peacebloom …") und dessen Effekte die Mengen (`SpellEffect` `EffectBasePointsF`); Namen zu Item-IDs über
    `ItemSparse` (geprüft 2026-12-21: alle 30 Kisten lösen sich auf; die leere "Waylaid Crate" hat keine). Gunst, versiegelte Kiste, Abgabe-Quest und Abgabe-NPC mit Ort aus AllTheThings
    (`expansion features/waylaid crates.lua`, MIT, D-157).
  - Aufträge: Item "Craftsman's Writ: …" mit `StartQuestID` und `RequiredLevel` aus dem Client (177 Stück);
    verlangtes Item, Kunde mit Ort und Rang aus AllTheThings (`craftsman's writs.lua`); Fraktion des Kunden aus
    QuestieDB (D-157).
  - Spezialisierungen: neue Datei `tools/prof_specs.json` mit nur den IDs (Weg, Zauber, Beruf, Mindeststufe,
    Startquests je Fraktion, Gegenstück der Wahl, freigeschaltete Rezepte aus den Rezeptdaten `S`); Ketten, Geber,
    Orte und mitzubringende Items aus QuestieDB über `tools/questie_data.py`, wie Zugang (D-199). Gelernt:
    `IsSpellKnown`.
- **Gebaute Daten:** `tools/build_professions.py` schreibt in `Amisia/Data/ProfessionData.lua` neben `FAVOR` die
  Tabellen `CRATE` (Kiste → Stufe, Art, Gunst, Bündel "item:n,…", Abgabe-NPC je Fraktion), `WRIT` (Auftrag → Quest,
  Item, Rang, Kunde, Fraktion; ersetzt `FAVOR.writ`), `FAVORQ` (die Einführungsquests) und `SPEC`; der Kopf der Datei
  beschreibt sie.
- **Neu im Spiel:** eine Einstellung im Abschnitt Berufe für die Tooltips (Frage 2); sonst kein neuer
  `AmisiaDB`-Schlüssel, keine Nachricht, keine Exportzeile. Ruf je Auftrag nur nach Frage 1.
- Beim Bau: ARCHITECTURE (Einstellung, Daten), DECISIONS (Quellen-Regel für Kisten und Aufträge), Locales.

## Offene Fragen

1. **Ruf je Auftrag:** Keine erlaubte Quelle nennt ihn. Vorschlag: zunächst nur den Rang zeigen; Amisia merkt sich beim
   Abgeben den Rufgewinn (Chatzeile des Clients) im Scan (`AmisiaDB.scan`, D-34), und ab dem ersten gemessenen Wert je
   Rang steht er da. Alternative: ganz weglassen.
2. **Tooltips auf Kiste und Auftrag:** Vorschlag: eigene Einstellung "Kisten und Aufträge im Item-Tooltip", ab Werk an
   (die Material-Zeile F-160 ist ab Werk aus, aber diese Items sind ohne Erklärung kaum zu gebrauchen).
3. **Spezialisierungen:** Vorschlag: als Karte auf der Seite des Berufs. Alternative: ein vierter Reiter unter
   Händlergunst oder ein eigener Punkt "Spezialisierungen" unter Berufe > Weiteres.
4. **Ruf der Handelsfraktion** (Azeroth Commerce Authority bzw. Durotar Supply and Logistics): Vorschlag: im Kopf von
   "Aufträge" der eigene Stand ("Wohlwollend 1200/6000"), wenn der Client die Fraktion nennt.

## Entscheidungen

Nutzer 2026-12-21: "Passt, alle Vorschläge" ->
- Frage 1: Ruf je Auftrag misst Amisia beim Abgeben selbst (Scan, D-34); bis dahin nur der Rang.
- Frage 2: eigene Einstellung "Kisten und Aufträge im Item-Tooltip", ab Werk an.
- Frage 3: Spezialisierungen als Karte auf der Seite des Berufs.
- Frage 4: der eigene Stand bei der Handelsfraktion im Kopf von "Aufträge".

Beim Bau (2026-12-21, DECISIONS D-254) geändert:
- Der Umschalter heißt "Rezepte | Kisten | Handwerksaufträge": "Aufträge" heißen auf der Seite schon die Gildenaufträge (F-231).
- Die Spezialisierungen sind ein Link "Spezialisierung" im Kopf des Berufs, der ihre eigene Ansicht öffnet; für eine Karte hat der
  Kopf keinen Platz.
- Die Spezialisierungs-Quests (Geber, Ort, Stufe, Rang, was mitzubringen ist) kommen aus AllTheThings statt QuestieDB: QuestieDB
  kennt die Mengen nicht.
- Die Fraktion eines Auftrags nennt keine Quelle: alle Aufträge stehen für beide Fraktionen da (das Abnahmekriterium "Aufträge der
  anderen Fraktion fehlen" gilt erst, wenn eine Quelle sie nennt). 13 Aufträge haben keinen Kunden: dort der Ort aus AllTheThings.
