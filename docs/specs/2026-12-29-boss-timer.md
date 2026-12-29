# Spec: Boss-Timer im Modul Auras

Stand: 2026-12-29 · Status: freigegeben (der Nutzer hat den Bau direkt beauftragt) ·
Feature: F-395

## Ziel

Ein Tank sieht rechtzeitig, wann der Boss seine Fähigkeit wieder einsetzt, dort wo er es sehen will, und hört es auf Wunsch. Nutzer, 2026-12-29, mit einem Bild von Umbrinoth ("Infernal Slash, about every 20 seconds"): "dass man eine
Anzeige kriegt oder einen Timer kriegt bei unseren amisia Auras, wann er die Attack macht. Für den Tank. Und dass man die Aura dann oder das Icon Textnachricht so schieben kann an die Position, wo man haben will, oder Sound auch noch".

## Was es tut

- **Neue Aura > Boss-Timer:** erst der Boss (Raids und Dungeons, Suche), dann die Fähigkeit: die bekannten des Bosses, eine Zauber-ID oder ein eigener Timer mit eigenem Text.
- **Uhr ab Kampfbeginn:** "Erstes Mal nach" und "Danach alle" in Sekunden. "Vorwarnung": so viele Sekunden vorher erscheint die Anzeige; 0 zeigt sie den ganzen Kampf.
- **Anzeige** als Symbol, Balken oder Text ("Infernal Slash 5 s"), mit allen Einstellungen fürs Aussehen und frei verschiebbar wie jede Aura. Ein eigener Text ersetzt den Namen ("Weg von der Gruppe!").
- **Ton:** keiner oder einer von sechs Tönen des Spiels, bei der Vorwarnung oder wenn es so weit ist. Beim Auswählen spielt er kurz.
- **Für welche Rolle:** alle, Tank, Heiler, Schaden (die Rolle in der Gruppe; ohne Rolle zählt jeder).
- **Testen** spielt den Ablauf einmal ohne Boss ab.
- **Vorgabe:** Infernal Slash bei Umbrinoth mit 20 Sekunden (vom Nutzer). Alle anderen Zeiten trägt der Spieler ein.
- **Nach dem Boss richten:** siehe `docs/specs/2026-12-29-boss-erkennen.md` (F-397).

## Was es ausdrücklich nicht tut

- Es liest nicht, welchen Zauber der Boss wirkt: das hält das Spiel geheim. Allein geht die Uhr nach der Zeit, bei "etwa alle 20 Sekunden" also ungefähr.
- Keine Phasen, keine Zeiten aus Bossmods (Lizenz, D-299), keine Ansagen im Chat, nichts an andere Spieler.

## Abläufe

1. Neue Aura > Boss-Timer > Umbrinoth > Infernal Slash. Die Zeiten stehen auf 20 Sekunden, die Vorwarnung auf 5.
2. Ton wählen, "Testen", Platz und Aussehen einstellen.
3. Im Kampf läuft die Uhr von selbst und endet mit dem Kampf.

## Abnahmekriterien

- Wenn du bei einem Boss-Timer auf "Testen" klickst, dann erscheint die Anzeige mit Countdown, der gewählte Ton kommt, und danach ist sie weg.
- Wenn der Kampf gegen den Boss beginnt, dann erscheint die Anzeige so viele Sekunden vor jedem Einsatz, wie du als Vorwarnung eingestellt hast (braucht: Raid).
- Wenn der Kampf endet, auch durch einen Wipe, dann verschwindet sie sofort (braucht: Raid).
- Wenn du die Rolle auf "Tank" stellst und nicht Tank bist, dann siehst und hörst du nichts (braucht: Gruppe).

## Sonderfälle

- **`/reload` im Bosskampf:** der Kampfbeginn ist nicht mehr bekannt, die Uhr bleibt bis zum nächsten Kampf aus.
- **Änderung im Kampf:** gilt sofort, die Anzeige gehört ganz Amisia.
- **Zwei Bosse in einem Kampf** haben eine Nummer; beide stehen in der Liste.
- **Boss ohne bekannte Nummer:** steht nicht in der Liste.

## Missbrauch/Vertrauen

Nichts kommt von anderen Spielern und nichts geht hinaus.

## Daten

- Die Aura bekommt `kind = "boss"` und `boss` (Nummer des Kampfes), `first`, `every`, `lead`, `sound`, `soundAt`, `role`, `say` (eigener Text); `spell` darf 0 sein (eigener Timer).
- `tools/boss_spells_hand.json`: Infernal Slash (1295687) bei Umbrinoth, vom Nutzer genannt. Dadurch steht sie auch im Journal.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-29: gebaut wie im Auftrag; das Richten nach dem Boss kam mit F-397.
