# Spec: Charaktere: weniger voll, mit Symbolen, Post an Twinks, Rezept-Tooltip

Stand: 2026-12-29 · Status: freigegeben (Nutzer 2026-12-29: "Gold und Paket 1", dann "mit Icons so anzeigen", "nicht so voll", "übersichtlicher") ·
Feature: F-398 (Seiten mit Symbolen, Ruhestein, Ruhe, Bankplätze, Itemfilter), F-399 (Post an eigene Charaktere), F-400 (Rezept-Tooltip) · Entscheidung: D-306

## Ziel

Die Seiten des Moduls zeigen auf einmal nur, wonach man gerade schaut, und führen mit Symbolen dorthin. Dazu fehlten drei Dinge:
Verschicktes zählt erst, wenn der Twink den Briefkasten öffnet; ein Rezept sagt nicht, welcher Charakter es brauchen kann;
und das gespeicherte Gold war nach dem Ausloggen 0.

## Was es tut

- **Übersicht:** oben vier Symbole statt zehn Spalten: **Überblick** (Stufe, Ruhe, iLvl, Gold, Marken), **Taschen & Post**
  (freie Plätze von Taschen und Bank, Haltbarkeit, Briefe), **Berufe** (Symbole mit Skill, auch Kochkunst, Erste Hilfe, Angeln),
  **Ort** (Ort, Ruhestein, zuletzt gespielt). Der gewählte Bereich bleibt gemerkt.
- **Ein Charakter:** oben Symbole statt zweier Textblöcke: **Überblick** (Kacheln mit Symbol, darunter die Ausrüstung), **Taschen & Bank**
  (Items als Symbole mit Anzahl), **Berufe & Abklingzeiten**, **Post**, **Raid-IDs** (je eine Liste mit Symbol).
- **Gegenstände:** Orte als Symbole; "Wer und wo" nennt Name und Anzahl, der Ort steht im Tooltip und auf dem gewählten Ort-Symbol;
  zwei neue Filter: Qualität und Ausrüstungsplatz.
- **Kleine Angaben:** Ort des Ruhesteins, "voll ausgeruht in etwa 2 Tagen", freie Bankplätze.
- **Post an eigene Charaktere:** nach "Senden" steht der Brief sofort beim Empfänger (Items, Gold, 30 Tage), ebenso ein zurückgeschickter.
- **Rezept-Tooltip:** an einem Rezept "Kennt schon", "Kann es lernen" (mit Skill), "Später, ab 200" und "Rezepte noch nicht gelesen", je mit den Namen
  der eigenen Charaktere. Einstellung `prof.recipeOwners`, an.
- **Behoben:** Gold, Stufe und Erfahrung liest Amisia beim Ausloggen nicht mehr: der Client antwortet da mit 0 Gold und der Stufe vom Einloggen.

## Was es ausdrücklich nicht tut

- Keine eigenen Auktionen, Währungen, Ruf, Quests, Talente der Twinks (spätere Pakete).
- Keine Post an Gildenmitglieder verfolgen, nichts senden, keine neue Nachricht. Keine Vorschläge für Empfänger.
- Keine Wertung, ob ein Rezept Ruf oder eine Spezialisierung braucht: die Zeile nennt nur den Skill.

## Abläufe

Post: Amisia liest beim Senden Empfänger, Anhänge und Gold und trägt sie ein, sobald das Spiel den Versand bestätigt. Öffnet der Empfänger
seinen Briefkasten, ersetzt dessen Inhalt alles. Der Rest läuft wie in `2026-12-12-charaktere.md`.

## Abnahmekriterien

- Wenn du den Reiter "Charaktere" öffnest und oben auf das Taschen-Symbol klickst, dann stehen je Charakter freie Taschen- und Bankplätze, Haltbarkeit und Briefe da.
- Wenn du auf einen Charakter klickst und das Taschen-Symbol wählst, dann siehst du seine Items als Symbole mit Anzahl.
- Wenn du dich ausloggst und mit einem anderen Charakter einloggst, dann steht beim ersten sein Gold, nicht 0.
- Wenn du einem Twink ein Item schickst, dann nennt der Tooltip dieses Items ihn sofort mit "Post".
- Wenn du mit der Maus auf ein Rezept gehst, dann steht dort, welcher deiner Charaktere es kennt oder lernen kann.

## Sonderfälle

- **Nachnahme** zählt nicht. **Fehlgeschlagener Versand** trägt nichts ein. **Ein Empfänger, den Amisia nur dem Namen nach kennt**, bekommt einen Eintrag mit nur dieser Post.
  **Charaktere anderer Accounts** nicht: ihr nächster Abgleich würde den Brief wieder löschen.
- **Kampf:** Der Rezept-Tooltip lädt die Berufsdaten nur außerhalb des Kampfs und nur bei einem Rezept.
- **Altes Gold 0:** Einmal beim Laden wird eine gespeicherte 0 zu "unbekannt" ("-"), bis der Charakter wieder gespielt wird.
- **Modul Berufe aus:** kein Rezept-Tooltip. **Modul Charaktere aus:** Der Rezept-Tooltip geht weiter, Ausgeblendete kennt er dann nicht.
- **Andere Accounts:** Ihre Rezepte kennt Amisia nicht; sie stehen nicht im Rezept-Tooltip.

## Missbrauch/Vertrauen

Nichts Fremdes kommt herein. Die drei neuen Felder gehen wie die anderen an selbst gekoppelte Accounts und werden dort geprüft; ältere Versionen lassen sie weg.

## Daten

- `AmisiaDB.chars`: `v = 2`; Eintrag neu mit `home` (Ort des Ruhesteins), `bankFree`, `bankSlots`.
- `settings.window.chars`: neu `view` (Bereich der Übersicht), `tab` (Bereich der Einzelansicht), `quality`, `slot` (Filter der Gegenstände).
- Einstellung `prof.recipeOwners`. Neue Dateien `Amisia_Characters/Gear/CharMail.lua`, `Amisia_Characters/UI/CharTabs.lua`, `Amisia_Professions/Gear/RecipeOwners.lua`: WoW einmal ganz neu starten.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-29: Nutzer wählt "Gold und Paket 1" und will die Seiten mit Symbolen, "nicht so voll" -> D-306.
