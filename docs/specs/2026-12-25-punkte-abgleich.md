# Spec: DKP und EPGP von mehreren Offizieren (F-372)

**Status:** freigegeben mit dem Auftrag des Nutzers vom 2026-12-25 (Sprachanruf: "Können auch mehrere Offis die Punkte vergeben. Ohne Probleme"). **Entscheidung:** D-283.
**Ändert:** D-282 (dort steht noch, dass Korrekturen und Übertrag nur beim einzelnen Offizier liegen).

## Ziel
Jeder Offizier der Gilde darf Punkte vergeben, korrigieren und Raids aufnehmen, und alle Offiziere sehen denselben Stand, ohne etwas abzusprechen oder zu kopieren.

## Was es tut
- **Punktebuch** je Gilde (`AmisiaDB.points`): Korrekturen, ein kurzer Eintrag je Raid (wer wie viel bekam, was die Vergaben kosteten), der Startstand und die Punkte-Einstellungen.
  Die Offiziere gleichen es untereinander ab, von selbst, nur per Flüstern.
- **Derselbe Raid von mehreren** zählt einmal: Aufnahmen derselben Nacht und Instanz mit mindestens der Hälfte gleicher Spieler sind ein Raid (wie D-260). Je Spieler gilt die vollständigste
  Aufnahme, je Vergabe der zuletzt gesetzte Preis; was einer gelöscht hat, kostet nichts. Zwei Zehnergruppen einer Nacht bleiben zwei Raids.
- **Korrekturen** beider Offiziere zählen beide, jede genau einmal (feste Kennung).
- **"Zählt für Punkte"**: die zuletzt getroffene Wahl eines Offiziers gilt für den Raid.
- **Einstellungen** (Lootsystem, Punkte je Raid und Boss, Preise ...) gelten für die Gilde: die letzte Änderung eines Offiziers kommt bei den anderen an, der Chat nennt ihn.
- **"Punkte entfernen"** wird zum Neuanfang für alle: ab dann steht jeder auf 0, auch die Raids davor zählen nicht mehr. Nicht während des eigenen Raids; ein Raid, den ein
  anderer Offizier gerade aufnimmt, zählt ganz. `/amisia punkte zurück` nimmt ihn 30 Tage lang zurück.
- Die Seite Punkte zeigt, wann zuletzt mit wem abgeglichen wurde; die Geschichte eines Spielers nennt bei fremden Einträgen den Offizier.

## Was es ausdrücklich nicht tut
Raider bekommen nichts Neues (sie sehen im Raid weiter die geteilte Liste). Keine Punkte aus Gildennotizen. Keine Twink-Liste über das Netz: Einträge tragen den Charakter, den Main sucht jeder
Client selbst; damit alle dasselbe sehen, wird auch die Twink-Liste der Offiziere abgeglichen (siehe Daten).

## Abläufe
1. A bucht "+10". Sein Client schickt die Buchung sofort an alle Offiziere, die online sind. Wenige Sekunden später sagt er der Gilde eine Prüfsumme (keine Namen); wer eine andere hat,
   holt bei A, was ihm fehlt.
2. A und B nehmen denselben Raid auf, B kam später. Nach dem Raid hat jeder beide Einträge; jeder Spieler bekommt die Punkte der vollständigeren Aufnahme, einmal.
3. C war im Urlaub: nach dem Login holt sein Client alles, was fehlt, auch von einem Offizier, der es selbst nur geholt hat.
4. Ein Raid fällt aus dem Archiv: sein Eintrag im Punktebuch bleibt.

## Abnahmekriterien
- Drei Offiziere mit eigenen Buchungen und Aufnahmen zeigen nach dem Abgleich denselben Stand, in jeder Reihenfolge, auch wenn einer zwischendurch offline war.
- Kein Raid und keine Korrektur zählt doppelt. Ein erneuter Abgleich ändert nichts und sendet nichts.
- Ein Raider, ein Gast oder ein Mitglied unter Offiziersrang kann nichts in das Buch bringen und bekommt nichts daraus.

## Sonderfälle
- Ein von Hand gelöschter eigener Raid: der Eintrag geht bei allen (Grabstein); hat ein anderer Offizier denselben Raid aufgenommen, zählt dessen Eintrag.
- Zwei Neuanfänge oder zwei Einstellungen fast gleichzeitig: die spätere gilt, bei gleicher Zeit entscheidet die Prüfsumme, überall gleich.
- Ein Stand, der noch von der Website eingefügt war, ist der Startstand; hatten mehrere einen, gilt der neueste. Was er nicht enthielt, zählt nur dazu, solange er gilt.
- Offiziere mit einer Version vor 2.170.0 nehmen nicht teil.
- Mehr als 400 Raids oder 3000 Korrekturen: das älteste Viertel wird in den Startstand gerechnet, auf jedem Client gleich.

## Missbrauch/Vertrauen
Gehört wird nur, wer im eigenen Gildenkader Offiziersrang hat (`ns.TrustWait "officer"`), gesendet nur an solche. Jeder Eintrag wird ganz geprüft (Namen, Grenzen, Zeiten höchstens 10 Minuten in
der Zukunft), ein schlechter fällt weg, ohne die anderen mitzunehmen. Ein Offizier kann Punkte fälschen; das konnte er immer, jede Korrektur nennt jetzt ihren Urheber.

## Daten
- `points = { me, adj = {{id, name, n, pool, t, by, reason, x}}, raids = {[Kennung] = Eintrag}, own = {[Raid] = {id, h, at}}, base = {dkp/epgp = {asOf, list}}, reset, cfg = {[Einstellung] = {v, at, by}}, alts, shared }`.
- Nachrichten: `KD` (Prüfsummen je Woche), Blob `KG` (eine Woche holen, mit dem, was man schon hat), Blob `KB` (was fehlt); Twinks, Startstand und Einstellungen reisen als Woche 0.
- Twinks: je Eintrag die neuere Angabe (`points.alts`), auch das Entfernen.

## Offene Fragen
Keine.

## Entscheidungen
- **Prüfsummen je Woche** statt Listen: ein Abgleich ohne Unterschied kostet eine Nachricht.
- **Neuanfang statt Löschen** (2026-12-25, dem Nutzer gesagt): Gelöschtes käme sonst von den anderen Offizieren zurück.
