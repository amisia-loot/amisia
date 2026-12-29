# Spec: Charaktere: eigene Auktionen, Ruf und Währungen

Stand: 2026-12-29 · Status: freigegeben (Nutzer 2026-12-29 am Telefon: "Mach das", "Paket 2") ·
Feature: F-401 (Auktionen), F-402 (Ruf und Währungen) · Entscheidung: D-308

## Ziel

Wer Twinks hat, sieht ohne Umloggen, was welcher Charakter gerade im Auktionshaus hat und wann es abläuft, und bei welcher Fraktion wer wie weit ist.

## Was es tut

- **Auktionen:** Amisia merkt sich je Charakter die laufenden eigenen Auktionen (Item, Anzahl, Sofortkauf, Ende). Sie stehen
  - in der Übersicht unter **Taschen & Post** als Spalte "AH" (Zahl; orange, wenn eine zu Ende ist und der Briefkasten seitdem nicht offen war),
  - beim Charakter unter **Post & Auktionen** mit Ende und Preis,
  - als Ort "Auktionshaus" im Item-Tooltip, in der Suche und auf der Seite Gegenstände.
- **Neue Seite "Ruf & Währungen":** oben zwei Symbole. Ruf: je Fraktion eine Zeile, je Charakter eine Spalte mit dem Rang in Farbe; der genaue
  Stand im Tooltip. Währungen: je Währung die Menge und die Summe. Passen nicht alle Charaktere, blättern Pfeile wie bei den Raid-IDs.
- **Ein Charakter:** ein sechstes Symbol **Ruf & Währungen** mit seiner Liste.

## Was es ausdrücklich nicht tut

- Nichts einstellen, bieten, kaufen oder abbrechen; keine Gebote; keine Bewertung der Auktionen (kein Vermögenswert, D-219).
- Keine zugeklappten Überschriften im Ruf- oder Währungsfenster des Spiels aufklappen: das würde die Fenster des Spielers verändern.
- Keine neue Nachricht, nichts an die Gilde.

## Abläufe

Beim Öffnen des Auktionshauses fragt Amisia einmal nach den eigenen Auktionen, sobald der Client frei ist, und noch einmal 3 Sekunden nach dem letzten Einstellen oder Abbrechen; sonst hört es nur mit, wenn das Spiel sie
neu nennt (Reiter Auktionen). Ruf und Währungen liest es nach dem Einloggen und gesammelt 5 Sekunden nach einer Änderung, nie im Kampf.

## Abnahmekriterien

- Wenn du ein Item ins Auktionshaus stellst und danach Charaktere öffnest, dann steht es unter Taschen & Post als Zahl bei "AH" und beim Charakter unter Post & Auktionen mit Ende.
- Wenn du mit einem anderen Charakter auf dieses Item zeigst, dann nennt die Seite Gegenstände den Verkäufer mit "Auktionshaus".
- Wenn eine Auktion zu Ende ist, dann steht dort "zu Ende: verkauft oder in der Post", bis der Charakter seinen Briefkasten geöffnet hat.
- Wenn du "Ruf & Währungen" öffnest, dann steht je Fraktion, welcher Charakter welchen Rang hat, und der Tooltip nennt den Stand.
- Wenn du oben auf die Münze klickst, dann stehen dort die Währungen mit Summe.

## Sonderfälle

- **Verkaufte Auktionen**, deren Gold noch unterwegs ist, zählen nicht als Besitz, stehen aber wie abgelaufene als "zu Ende" da, bis der Briefkasten offen war. **Ohne genaue Restzeit** gilt das Ende der Zeitspanne, die das Spiel nennt.
- **Zugeklappte Überschriften:** Bekannte Fraktionen fragt Amisia direkt; eine neue Forever-Fraktion erscheint, sobald sie einmal aufgeklappt war. Bei Währungen ebenso.
- **Nie getroffene Fraktionen** und solche ohne Fortschritt lässt es weg. **Accountweite Währungen** stehen bei jedem gleich; dann gibt es keine Summe.
- **Modul Berufe** sucht im Auktionshaus selbst (Preise): Amisia fragt nach den Auktionen nur, solange der Client frei ist und keine Preissuche läuft, und nicht, während du deine Auktionen selbst ansiehst.
- **Verkauft, ohne dass du am Auktionshaus bist:** erfährt Amisia erst beim nächsten Besuch oder am angegebenen Ende.
- **Geheime Werte, leere Antworten** lassen den alten Stand stehen.

## Missbrauch/Vertrauen

Nichts Fremdes kommt herein. Die neuen Felder gehen wie die anderen nur an selbst gekoppelte Accounts und werden dort geprüft.

## Daten

- `AmisiaDB.chars` Eintrag: `ah = "ende:item:anzahl:kupfer,..."` (höchstens 100), `ahAt`, `coins = "währung:menge,..."`, `reps = "fraktion:rang:stand:spanne,..."` (höchstens 100).
- `settings.window.chars.rep` = "coins" oder nil. Neue Seite `charrep`. Neue Dateien: WoW einmal ganz neu starten.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-29: Nutzer: Paket 2, ohne Paket 3 -> D-308.
