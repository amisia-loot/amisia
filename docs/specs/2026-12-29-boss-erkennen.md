# Spec: Boss-Fähigkeiten erkennen in Auras

Stand: 2026-12-29 · Status: freigegeben (der Nutzer hat allen drei Teilen zugestimmt) ·
Feature: F-397

## Ziel

Ein Boss-Timer geht nach dem Boss, nicht nur nach der Uhr. Nutzer, 2026-12-29: "Die Grenze kann es doch aber umgehen, oder? Wie macht das Bigwix mit den Zaubern, der im Boss wirkt?", danach "Ja" zu den drei Teilen unten.

## Was es tut

- **Timer der Bossmods:** Läuft BigWigs oder DBM und meldet einen Timer für die gewählte Fähigkeit, richtet sich die Aura danach, mit ihrem eigenen Platz, Aussehen und Ton. "Zeiten": automatisch (Bossmod, sonst die eigene Uhr), nur eigene, nur Bossmod.
- **Selbst erkennen:** "Erkennen an": nichts, jeder Zauber nahe der Zeit, mit Ziel, ohne Ziel, kanalisiert; dazu "Dauer" in Zehntelsekunden. Passt ein Zauber des Bosses, zählt die Uhr ab dessen Beginn.
- **Was der Boss zuletzt gewirkt hat:** Der Reiter Auslöser zeigt die Zauber des letzten Kampfs mit Sekunde, Name, Dauer und Ziel. Daran sieht man, was man einstellen muss.
- **Neue Art "Boss wirkt gerade":** Name, Symbol und Balken des laufenden Zaubers, vom Boss, vom Ziel oder vom Fokus; auf Wunsch nur Zauber mit Ziel, ohne Ziel oder kanalisierte, nur solche auf einen selbst, und mit dem Namen des Ziels.

## Was es ausdrücklich nicht tut

- Es liest keinen Zauber aus: Nummer, Name und Zeiten fremder Zauber hält das Spiel geheim. Name und Symbol gehen ungelesen in die Anzeige.
- Keine Zeiten, Zaubernummern oder Regeln aus Bossmods in Amisia (D-299). Mitgelesen wird nur, was sie anderen Addons ohnehin melden.
- Keine fertigen Regeln je Boss, keine Phasen, keine Daten an andere Spieler.

## Abläufe

1. Neue Aura > Boss-Timer wie bisher. Mit BigWigs oder DBM ist nichts weiter einzustellen.
2. Ohne Bossmod: einen Kampf machen, im Reiter Auslöser nachsehen, was der Boss gewirkt hat, "Erkennen an" und die Zeiten danach stellen.
3. Neue Aura > "Boss wirkt gerade": Platz, Form und Ton wählen.

## Abnahmekriterien

- Wenn BigWigs oder DBM im Kampf einen Timer für die gewählte Fähigkeit zeigt, dann läuft die Aura auf dieselbe Sekunde ab (braucht: Raid, Bossmod).
- Wenn du bei Umbrinoth "Erkennen an" auf "mit Ziel" stellst und den Boss im Ziel hast, dann beginnt die Uhr bei jedem Infernal Slash neu (braucht: Raid).
- Wenn du "Boss wirkt gerade" anlegst und ein Boss etwas wirkt, dann siehst du Name, Symbol und Restzeit seines Zaubers (braucht: Dungeon oder Raid).
- Wenn der Kampf vorbei ist, dann steht im Reiter Auslöser des Boss-Timers, was der Boss gewirkt hat (braucht: Raid).

## Sonderfälle

- **Sofortzauber** haben keinen Zauberbalken und bleiben unsichtbar.
- **Den Boss muss man sehen:** als Ziel, Ziel des Ziels, Fokus oder über seine Namensplakette.
- **Zwei Bosse zugleich** lassen sich nicht unterscheiden: der erste laufende Zauber zählt.
- **Dungeon:** Bosse haben dort keinen Totenkopf; es zählt der höchste Elite-Gegner des Kampfs.
- **Ein schon laufender Zauber,** den man erst mittendrin sieht, hat keine bekannte Dauer.
- **Beide Bossmods:** der erste, der einen passenden Timer meldet, zählt für diesen Kampf.

## Missbrauch/Vertrauen

Nichts kommt von anderen Spielern, nichts geht hinaus. Meldungen der Bossmods laufen durch `ns.Plain` und die Prüfung auf Zahl und Text.

## Daten

- Boss-Timer: `src` = auto/own/mods, `sign` = none/any/target/free/channel, `long` = Zehntelsekunden (0: egal); `sync` entfällt (war nie veröffentlicht).
- Neue Art `kind = "cast"`: `unit` = boss/target/focus, `sign`, `onme`, `aim`.
- Die Zauber des letzten Kampfs stehen nur im Speicher.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-29: DECISIONS D-305.
