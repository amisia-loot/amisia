# Spec: Alte Raids auf der Seite Soft-Reserves

Stand: 2026-12-17 · Status: freigegeben (2026-12-17) ·
Feature: F-318

Nutzer 2026-12-17: "Wenn ich nicht im Raid bin und der Raid zu Ende ist, dann will ich nicht mehr, dass diese Liste im Soft-List
sind. Dann sollen die irgendwie auf alte Raids stehen und dann Datum-Raids und dann da die Soft-Reserves, aber nicht bei Items
aktuell und nicht Raider." Anlass: Ein Raider-Char sah nach einem Test-Raid die SRs noch unter "Items" und "Raider" (die live
Kopie der Runde bleibt nach D-236 bis zu 14 Stunden), und ein Raider kann sie nicht löschen.

## Ziel

"Items" und "Raider" zeigen nur die Liste des laufenden Raids. Ist der Raid vorbei, steht seine Liste unter einem neuen Reiter
"Alte Raids": mit Datum, Raid, wer welches Item reserviert hatte. Gelöst, wenn ein Raider nach dem Raid keine alten SRs mehr in
Tooltips, Lootfenster und Rolls hat, sie aber unter "Alte Raids" nachsehen kann.

## Was es tut

- **Wann eine Liste alt wird** (Antwort "Runde zu + Gruppe weg"): sobald sie im Raid benutzt wurde (man war mit ihr in einem
  Schlachtzug, oder sie gehört zu einer SR-Runde) und man seit 2 Minuten in keiner Gruppe mehr ist, ohne eine eigene laufende
  Runde. Eine vor dem Raid importierte Liste, die noch nie im Raid war, bleibt. Spätestens nach 14 Stunden wie bisher (D-236).
- **Reiter "Alte Raids"** neben "Items", "Raider", "Abgleich", für alle: je alter Raid eine Kopfzeile "17.12. · Hyjal Summit ·
  23 Reservierungen · von Vulo", ein Klick klappt sie auf oder zu (der neueste ist offen); darunter die Items mit den Namen.
- **Die letzten 10** (Antwort "Letzte 10 Raids"): ein elfter schiebt den ältesten hinaus. Dieselbe Runde zweimal (nach erneutem
  Beitritt) steht einmal.
- **Laden** (Antwort "Ja, Offiziere"): Offiziere haben in jeder Kopfzeile "Laden": der alte Raid wird wieder die aktuelle Liste
  (wie das bisherige "Wieder laden", gilt wieder einen Raidtag); eine aktuelle Liste geht dafür nach "Alte Raids".
- Das bisherige `softresOld` (ein Platz) geht in der neuen Liste auf.
- **Nachtrag (Vergleich mit anderen Loot-Addons, Nutzer "Baue alle 4"):** bei jedem Item "bekam: <Name>" aus den Vergaben jener
  Zeit und "N vergeben" in der Kopfzeile; "Entfernen" je alter Raid mit Rückfrage; ohne aktuelle Liste ein Link "Zu den alten
  Raids"; beim Einloggen ausserhalb einer Gruppe mit noch laufender eigener Runde die Frage, ob sie endet.

## Was es ausdrücklich nicht tut

- Kein Austausch alter Raids zwischen Spielern: jeder sieht die Listen, die er selbst hatte.
- "Löschen" bleibt Löschen (die Liste kommt nicht nach "Alte Raids").
- Keine Suche und kein Export in "Alte Raids".

## Abläufe

1. Raid mit SR-Runde; die Runde wird beendet; ein Raider verlässt die Gruppe.
2. Nach 2 Minuten ohne Gruppe geht seine Liste nach "Alte Raids"; Tooltips, Lootfenster und Rolls zeigen keine SRs mehr.
3. Auf der Seite Soft-Reserves zeigt "Alte Raids" den Raid; ein Offizier kann ihn mit "Laden" wieder zur aktuellen Liste machen.

## Abnahmekriterien

- Nach Rundenende und 2 Minuten ohne Gruppe ist die Liste unter "Alte Raids", nicht mehr unter "Items"/"Raider".
- Eine allein importierte Liste, die nie im Raid war, bleibt.
- Höchstens 10 alte Raids; dieselbe Runde nur einmal.
- Nur Offiziere sehen "Laden".

## Sonderfälle

- Kurz ohne Gruppe (Umbau, Disconnect): unter 2 Minuten passiert nichts.
- Eigene laufende Runde: die Liste bleibt, auch ohne Gruppe (die Runde endet nach 12 Stunden von selbst).
- Eine verdeckte Runde: Raider haben keine Kopie, also nichts unter "Alte Raids".

## Missbrauch/Vertrauen

Nichts Neues: "Alte Raids" sind nur die eigenen, gespeicherten Listen; es geht nichts übers Netz.

## Daten

- `AmisiaDB.softresHistory`: Liste, neueste zuerst, höchstens 10: `{ date, aside, raid, count, from, list }`.
- In der Liste: `used` (true, wenn sie im Raid war) und `raid` (Name des Raids).
- `AmisiaDB.softresOld` fällt weg (beim Laden in `softresHistory` übernommen).

## Offene Fragen

Keine.

## Entscheidungen

- Wann alt: "Runde zu + Gruppe weg" (Nutzer 2026-12-17).
- Wie viele: "Letzte 10 Raids" (Nutzer 2026-12-17).
- Laden: "Ja, Offiziere" (Nutzer 2026-12-17).

## Tests

`tests/test_softres_expiry.lua` (alt nach 14 h, Laden, Übernahme von `softresOld`), neu `tests/test_softres_history.lua`
(Raider verlässt die Gruppe nach der Runde, importierte Liste bleibt, 10er-Grenze, keine doppelte Runde, Reiter).
