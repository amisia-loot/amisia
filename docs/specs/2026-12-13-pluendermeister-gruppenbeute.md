# Spec: Plündermeister über Gruppenbeute

Stand: 2026-12-13 · Status: freigegeben (2026-12-13) ·
Feature: F-301

Nutzer 2026-12-13, mit Bild des Rechtsklick-Menüs am eigenen Porträt ("... Plündermeister starten"):
"können wir das auch für amisia auch machen".

## Ziel

Die Beute landet beim Plündermeister, auch wenn im Spiel "Plündern als Gruppe" eingestellt ist: Alle mit
Amisia passen automatisch, der Plündermeister würfelt als Einziger. Danach verteilt er wie gewohnt mit
Runde, Vergabe und Handel. Gelöst ist es, wenn im Raid keiner mehr von Hand auf "Passen" klickt.

## Was es tut

- Rechtsklick auf das eigene Porträt: unten der Eintrag "Amisia: Plündermeister starten", während der Modus
  läuft "Amisia: Plündermeister beenden". Dasselbe als Knopf auf der Seite Rolls und als
  `/amisia beute start` und `/amisia beute stopp`.
- Beim Start wählt der Plündermeister je Qualität (Grün, Blau, Episch): "an mich" oder "normal würfeln".
- Jeder Raider sieht einmal pro Raid die Frage "Anna verteilt die Beute. Für dich automatisch passen?" mit
  "Ja" und "Nein". Solange der Modus läuft, steht bei ihm ein kleines Zeichen mit "Automatisch passen: an";
  ein Klick darauf beendet es für ihn.
- Der Plündermeister sieht eine Liste: wer mitmacht, wer abgelehnt hat, wer kein Amisia hat, wer nicht
  antwortet. Hat bei einem Item jemand nicht gepasst, nennt sein Chat den Namen.
- Hat er ein Item bekommen, steht es in seinen Taschen: Alt-Klick startet die Runde (F-299).

## Was es ausdrücklich nicht tut

- Kein "zufälliger Spieler" und kein fester Spieler je Qualität wie beim Vorbild: Das machen nach dem
  Einsammeln die Runde und der Vergabe-Dialog. Dafür müsste sonst bei einem Raider automatisch "Bedarf"
  gewürfelt werden.
- Keine Verbindung zum gleichen Modus anderer Addons: Deren Teilnahme lässt sich nicht nachbauen.
- Kein Würfeln für Raider: Amisia drückt bei ihnen nur "Passen", nie "Bedarf" oder "Gier".
- Kein Ändern der Plünderart ohne Klick.
- Nicht auf TBC Anniversary und Era: Dort gibt es den echten Plündermeister.

## Abläufe

1. Der Plündermeister (Leiter oder Assistent mit Offiziersrang) klickt auf "Plündermeister starten". Steht die
   Plünderart nicht auf "Gruppe", fragt Amisia den Leiter, ob es sie umstellen soll.
2. Alle Amisia-Clients im Raid bekommen die Ankündigung und fragen ihren Spieler (Frage 1).
3. Fällt ein Item der gewählten Qualität, passt jeder Teilnehmer sofort, und der Plündermeister würfelt "Bedarf",
   sonst "Gier".
4. Wer später dazukommt, wird gefragt, sobald er im Raid ist.
5. Der Modus endet mit dem Klick, mit dem Verlassen des Raids, mit dem Wechsel der Plünderart oder wenn der
   Plündermeister 5 Minuten nichts mehr sendet. Dann würfelt wieder jeder selbst.

## Abnahmekriterien

- Wenn du im Raid mit Rechtsklick auf dein Porträt "Amisia: Plündermeister starten" wählst, dann sehen Raider mit
  Amisia die Frage, und deine Liste zeigt ihre Antworten. (braucht: Raid)
- Wenn danach ein blaues Item fällt, dann passt jeder, der "Ja" gesagt hat, von selbst, und du bekommst es.
  (braucht: Raid)
- Wenn jemand "Nein" gesagt hat oder kein Amisia hat, dann bleibt sein Würfelfenster wie immer, und dein Chat nennt
  ihn, falls er gewürfelt hat. (braucht: Raid)
- Wenn du den Modus beendest, dann passt bei niemandem mehr etwas von selbst. (braucht: Raid)
- Wenn ein Raider sein Zeichen anklickt, dann würfelt er wieder selbst, und deine Liste zeigt es. (braucht: Raid)

## Sonderfälle

- **Bosskampf:** In der Kampfsperre gehen keine Nachrichten durch. Darum gilt die Zusage vorher für den ganzen
  Raid; pro Item wird nichts gesendet. Ob `RollOnLoot` im Bosskampf und ohne Klick geht, muss ein Test zeigen.
- **Plündermeister kann kein "Bedarf":** Dann "Gier". Kann er auch das nicht, warnt sein Chat, und die Teilnehmer
  passen trotzdem: Das Item liegt danach für alle im Leichnam.
- **Volle Taschen beim Plündermeister:** Warnung ab drei freien Plätzen, denn er sammelt alles ein.
- **`/reload` und Verbindungsabbruch:** Der Plündermeister macht nach dem Neuladen weiter; ein Raider fragt nach,
  ob der Modus noch läuft, und passt bis zur Antwort nicht.
- **Beim Aufheben gebunden:** Das Item bleibt zwei Stunden handelbar, aber nur an die, die beim Kill dabei waren.
- **Zwei starten gleichzeitig:** Es gilt der gewählte Plündermeister nach D-27; der zweite bekommt eine Meldung.
- **Gargul läuft daneben im gleichen Modus:** Amisia startet dann nicht und sagt warum.

## Missbrauch/Vertrauen

Ein Fremder könnte alle passen lassen und die Beute selbst nehmen. Dagegen:

- Die Ankündigung zählt nur von einem Leiter oder Assistenten der eigenen Gruppe mit Offiziersrang in der eigenen
  Gilde (Absender vom Server, Rang aus der eigenen Gildenliste), wie bei den Würfelrunden (D-38).
- Ohne "Ja" passt nichts. Es gilt für diesen Raid und diesen Plündermeister, nicht für den nächsten.
- Legendäre Items sind immer ausgenommen: Da würfelt jeder selbst.
- Amisia drückt nur "Passen". Das Zeichen zeigt jederzeit, dass es an ist.
- Höchstens eine Frage je 30 s.

## Daten

- Nachrichten über Amisias Präfix: `GL` (Plündermeister -> RAID: Start, alle 60 s, Ende; Kennung, Qualitäten),
  `GA` (Raider -> Plündermeister, geflüstert: ja, nein, aus), `GW` (Raider -> Plündermeister, geflüstert nach
  `/reload`: "läuft der Modus noch?").
- Einstellungen im Abschnitt Roll-Runden: "Bei Plündermeister-Anfragen" (fragen, immer ablehnen; siehe Frage 1).
- `AmisiaDB.groupLoot`: der laufende Modus für das Weitermachen nach `/reload`, gelöscht beim Ende.
- Keine Exportzeile, nichts auf der Website: Die Vergaben laufen wie immer.

## Offene Fragen

1. Fragen oder automatisch? Vorschlag: Jeder Raider wird einmal pro Raid gefragt. Das Vorbild stimmt bei der
   eigenen Gilde von selbst zu; dann merkt aber keiner, dass er nicht mehr würfelt.
2. Ab welcher Qualität ab Werk? Vorschlag: Blau und Episch an den Plündermeister, Grün normal würfeln.
3. Reicht "alles an den Plündermeister", ohne "zufälliger Spieler" und "fester Spieler"? Vorschlag: Ja, der Rest
   geht mit Runde und Vergabe.
4. Auch in 5er-Gruppen? Vorschlag: Nein, nur im Schlachtzug.
5. Vorab-Test im Spiel: Darf ein Addon im Bosskampf und ohne Klick passen? Vorschlag: zuerst eine kleine
   Testversion nur mit dem automatischen Passen, dann der Rest.

## Entscheidungen

- 2026-12-13: "passt, bauen" -> Fragen 1 bis 5 wie vorgeschlagen: jeder Raider wird einmal pro Raid gefragt; Blau und
  Episch an den Plündermeister, Grün normal, Legendäres immer normal; alles an den Plündermeister, kein zufälliger oder
  fester Spieler; nur im Schlachtzug; zuerst die Testversion.
- Stufe 1 (F-302, D-226): automatisches Passen nur auf dem eigenen Client, Start im Porträt-Menü. Damit der Test schnell
  Ergebnisse bringt, passt er schon ab Grün und auch in 5er-Gruppen.
- Stufe 2, der Rest dieser Spec: erst, wenn `AmisiaDB.groupLoot.test` zeigt, dass das Spiel das Passen annimmt.
- 2026-12-13, nach dem Test-Eintrag im Spiel: "ich will nicht", "sondern das" (Bild: "Plündermeister starten"), "schau wie gargul es
  macht" -> Stufe 2 ohne Testergebnis gebaut, der Test entfällt (Nachtrag zu D-226). Abweichungen von oben: Die Kennung und die Antworten
  stehen in `AmisiaDB.groupLoot.run`, die Einstellungen in einem eigenen Abschnitt "Plündermeister über Gruppenbeute"; Rezepte und
  Begleiter würfelt jeder selbst; ohne ein "Ja" würfelt auch der Plündermeister selbst; bei zwei Starts gilt der ältere.
