# Spec: Auras ausgebaut: Gruppen, Laden, mehr Auslöser, freie Texte, Teilen

Stand: 2026-12-29 · Status: freigegeben (der Nutzer hat den Bau direkt beauftragt) ·
Feature: F-396

## Ziel

Auras soll sich anfühlen wie ein großes Auren-Addon, ohne so schwer zu sein. Nutzer, 2026-12-29: "'n bisschen mehr Funktionen", "ähnliche Einstellmöglichkeiten [...] mit Übersicht und wie es gestaltet ist",
"dass man die Icons und Text und Sound und alles schön verschieben kann an die Position, wo man will", "aber trotzdem irgendwie lightweight [...] und optimiert".

## Was es tut

- **Übersicht:** links Suche, Gruppen zum Auf- und Zuklappen, darunter "Geladen" und "Nicht geladen", je Zeile ein Auge, das die Aura als Muster zeigt. Rechts die Reiter Auslöser, Anzeige, Text, Aktionen, Laden.
- **Gruppen:** Name, an oder aus, zusammen verschieben, frei oder als Reihe/Spalte mit Abstand angeordnet, kopieren, auflösen oder mit Inhalt löschen. Eine Reihe lässt ungeladene Auren aus.
- **Neue Auslöser:** Gegenstand (Schmuckstücke, Item aus den Taschen mit Anzahl), Waffenverzauberung, der Fokus als Einheit, mehrere Zauber in einer Aura.
- **Anzeige:** Breite des Symbols, Ebene, Einfärben, Grau, senkrechte Balken, Einblenden (sanft oder mit Zoom).
- **Text:** Restzeit, Stapel und Name oder eigener Text mit eigener Größe und freiem Platz, auch mit der Maus; Farbwechsel, wenn weniger als X Sekunden bleiben.
- **Aktionen:** ein Ton, wenn der Zauber kommt oder endet, wenn eine Abklingzeit bereit ist, beim Boss-Timer wie bisher.
- **Laden:** für wen, Rolle, im Kampf, Ort (offene Welt, Dungeon, Raid, Schlachtfeld), allein, in Gruppe oder Schlachtzug.
- **Teilen:** eine Aura, eine Gruppe oder alles als Text zum Kopieren und Einfügen.

## Was es ausdrücklich nicht tut

- Kein eigener Code, keine Bedingungen über Werte, die das Spiel im Kampf geheim hält (Leben, Restzeit vergleichen, Auren zählen), keine sich im Kampf umsortierenden Reihen.
- Kein Einlesen von Texten anderer Auren-Addons. Keine Übertragung an andere Spieler; geteilt wird nur, was man selbst kopiert.

## Abläufe

1. Neue Aura oder Gruppe anlegen; mit "In Gruppe" oder in der Gruppe über "Neue Aura" einordnen.
2. Auge oder "Verschieben" zeigt Muster. Ist eine Gruppe gewählt, bewegt Ziehen die ganze Gruppe. Im Reiter Text lassen sich im Muster der gewählten Aura auch die Texte ziehen.
3. "Teilen" zeigt den Text; "Einfügen" legt daraus neue Auren in einer neuen Gruppe an.

## Abnahmekriterien

- Wenn du zwei Auren in eine Gruppe mit "Reihe nach rechts" legst, dann stehen sie nebeneinander, und Ziehen an einer bewegt beide.
- Wenn du unter "Laden" bei "Wo" den Schlachtzug wählst, dann steht die Aura draußen unter "Nicht geladen" und erscheint im Raid von selbst.
- Wenn du im Reiter Text bei "Verschieben" die Restzeit ziehst, dann bleibt sie dort, auch im Kampf.
- Wenn du bei einem Stärkungszauber einen Ton für "wenn er endet" wählst, dann hörst du ihn auch im Kampf.
- Wenn du eine Aura für ein Schmuckstück auf "wenn bereit" stellst und es benutzt, dann verschwindet sie und kommt wieder, wenn es bereit ist.
- Wenn du den Text aus "Teilen" auf einem anderen Charakter einfügst, dann hast du dort dieselben Auren.

## Sonderfälle

- **Kampf:** Aussehen und Zauber laufender Auren ändern sich danach; Plätze, Gruppen und Laden gehen sofort.
- **Töne bei Auren** spielt das Spiel selbst ab. Es achtet nicht darauf, von wem der Zauber ist, und nimmt die ersten 40 Ränge.
- **Eingefügter Text** ist unvertraut: nur bekannte Felder, jedes geprüft und begrenzt, höchstens 60 Auren und 20 Gruppen.

## Missbrauch/Vertrauen

Ein geteilter Text enthält nur Daten, nie Code. Eigene Texte verlieren Farbcodes und Links (`ns.CleanNote`).

## Daten

- Aura zusätzlich: `more` (weitere Zauber), `item`, `hand`, `where`, `party`, `role` (jetzt alle Arten), `say`, `sound`, `soundEnd`, `group`; neue Schlüssel in `st`.
- `AmisiaDB.auras.groups = { { id, name, way, gap, x, y, off, shut } }`.
- Text zum Teilen: `AMISIA-AURAS1:` und Base64 von CBOR (`ns.CommPack`).

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-29: gebaut wie im Auftrag; was Werte im Kampf vergleichen müsste, bleibt draußen (D-300, D-304).
