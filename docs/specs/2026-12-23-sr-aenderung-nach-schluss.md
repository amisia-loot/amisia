# Spec: SR-Runde wieder geöffnet: Änderungen fallen auf

Stand: 2026-12-23 · Status: freigegeben ·
Feature: F-360

## Ziel

Alle haben reserviert, die Runde ist geschlossen. Dann kommt jemand nach, und die Lootleitung öffnet sie wieder. Heute kann in
dieser Zeit jeder still seine Reservierung tauschen, zum Beispiel weil er jetzt weiß, worauf sonst niemand reserviert hat. Gelöst ist
es, wenn die Lootleitung und der Raidleiter jede solche Änderung sofort sehen und sie mit einem Klick zurücknehmen können.

## Was es tut

**A. Der Stand beim Wiederöffnen gilt als Vergleich.** Mit "SRs wieder öffnen" merkt sich Amisia, wer was reserviert hat.

**B. Ein Fenster ploppt auf,** sobald jemand, der da schon reserviert hatte, etwas anderes stehen hat:
"SRs nach dem Schließen geändert", darunter je Raider eine Zeile: Name in Klassenfarbe, vorher -> jetzt, mit Itemlinks.
- "Zurücksetzen" stellt seinen alten Stand wieder her. Er bekommt es geflüstert.
- "Erlauben" nimmt die Zeile weg; sein neuer Stand gilt ab jetzt als Vergleich.
- Ändert er wieder zurück, verschwindet die Zeile von selbst.
- Mehrere Änderungen stehen in einem Fenster untereinander, es springen nicht mehrere auf. Dazu ein kurzer Ton.

**C. Wer es sieht:** die Lootleitung (sie führt die Runde) und der Raidleiter, wenn das jemand anderes ist und er Amisia hat. Der Raidleiter
sieht nur, die Knöpfe hat die Lootleitung.

**D. In der Übersicht "Raider"** steht hinter dem Namen "geändert", bis es erlaubt oder zurückgesetzt ist. So geht nichts verloren, wenn das
Fenster weggeklickt wird.

**E. Nur für Nachzügler öffnen** (Frage 1): Beim Wiederöffnen fragt Amisia "Für wen?": "Nur Nachzügler" oder "Alle". Mit "Nur Nachzügler" kann
niemand mehr tauschen, der schon reserviert hat; er bekommt "Nur noch für Nachzügler offen." Dann gibt es nichts zu melden.

## Was es ausdrücklich nicht tut

- Kein Pranger: nichts davon steht im Raidchat, andere Raider sehen es nicht.
- Kein automatisches Zurücksetzen. Ein Tausch kann abgesprochen sein; das entscheidet die Lootleitung.
- Keine Meldung für Nachzügler und für Raider, die beim Schließen noch nichts reserviert hatten. Sie tauschen nichts.
- Keine Meldung in der ersten Runde vor dem Schließen: da darf jeder tauschen.
- Nichts für Listen von softres.it: dort wird im Spiel nicht reserviert.

## Abläufe

1. Die Lootleitung schließt die SRs. Ein Nachzügler kommt, sie klickt "SRs wieder öffnen" und wählt, für wen.
2. Mit "Alle": Der Nachzügler reserviert, es passiert nichts weiter. Ein anderer Raider nimmt seine Reservierung zurück und wählt ein anderes
   Item. Beim Zurücknehmen wartet Amisia zehn Sekunden, damit aus "weg" und "neu" eine Zeile wird; dann springt das Fenster auf.
3. Die Lootleitung klickt "Zurücksetzen". Der Raider hat wieder sein altes Item und liest: "Amisia: Die Lootleitung hat deine
   Reservierung auf den Stand vor dem Wiederöffnen gesetzt."
4. Beim nächsten Schließen und Öffnen gilt der dann aktuelle Stand als Vergleich. Offene Zeilen bleiben bis dahin stehen.

## Abnahmekriterien

- Wenn du eine Runde schließt, wieder für alle öffnest und ein Raider sein Item tauscht, dann springt bei dir nach höchstens rund zehn
  Sekunden ein Fenster auf mit seinem Namen, dem alten und dem neuen Item (braucht: Raid).
- Wenn du dort "Zurücksetzen" klickst, dann steht unter "Alle SRs" wieder sein altes Item, und er bekommt es geflüstert (braucht: Raid).
- Wenn ein Nachzügler nach dem Wiederöffnen reserviert, dann springt nichts auf (braucht: Raid).
- Wenn du "Nur Nachzügler" wählst, dann kann ein Raider mit Reservierung nichts mehr ändern und liest den Grund; der Nachzügler kann reservieren
  (braucht: Raid).
- Wenn der Raidleiter jemand anderes ist, dann sieht er dasselbe Fenster ohne Knöpfe (braucht: Raid).

## Sonderfälle

- **`/reload` bei der Lootleitung:** der Vergleichsstand liegt in der Runde, die Zeilen sind danach wieder da.
- **Reservieren per `!sr`:** zählt genauso, die Runde prüft beides an derselben Stelle.
- **Runde übergeben (F-317):** die neue Lootleitung nimmt den Stand der Übergabe als Vergleich; offene Zeilen gehen nicht mit. Der Übergabe-Dialog
  sagt es, wenn noch welche offen sind.
- **Verdeckte Runde:** nur die Lootleitung sieht das Fenster, der Raidleiter kennt die Einträge nicht.
- **Die Lootleitung ändert selbst eine Reservierung** oder entfernt Abwesende: keine Meldung, der Vergleich zieht mit. Tauscht sie ihre eigenen SRs, sieht es der
  Raidleiter, sie selbst nur die Markierung in der Übersicht.
- **Raider ist weg, bevor "Zurücksetzen" geklickt wird:** die Zeile bleibt, der alte Stand kommt trotzdem zurück.
- **Item inzwischen Hard-Reserve:** Zurücksetzen lässt es weg und sagt es.
- **`/reload` beim Raidleiter:** seine Zeilen sind weg, er vergleicht ab da neu; die der Lootleitung bleiben.
- **Übergabe an eine ältere Amisia-Version:** die Runde läuft dort als offene Runde ohne Vergleich weiter.
- **Kampf:** das Fenster kommt erst nach dem Kampf, die Übersicht zeigt es sofort.
- **Ältere Amisia-Version bei Raidern:** egal, geprüft wird bei der Lootleitung. Bei "Nur Nachzügler" lesen sie bei einem Tauschversuch "Die SR-Runde ist
  geschlossen."; ein Nachzügler mit älterer Version kann normal reservieren.

## Missbrauch/Vertrauen

- Es zählt wie bisher nur der Absender, den der Server nennt. Niemand kann für einen anderen tauschen oder ihn anschwärzen.
- Hin und her tauschen: höchstens eine Zeile je Raider und ein Ton je zehn Sekunden; die Grenze von 30 Anfragen je Minute gilt weiter.
- Der Raidleiter rechnet die Änderung selbst aus dem, was seine Kopie der Runde ohnehin zeigt. Es gibt keine Nachricht "X hat geschummelt", die jemand
  fälschen könnte.
- Der Raidleiter kann nichts zurücksetzen, nur die Lootleitung schreibt (D-233).

## Daten

- **`AmisiaDB.softres.round`:** `base = { [name] = { Item, ... } }` (Stand beim Wiederöffnen), `reopened = n` (wie oft), `late = true` (nur Nachzügler). Fällt mit der Runde weg.
- **Nachrichten:** eine neue kleine Steuer-Nachricht `SO <Runden-Id> <l|r> <n>` der Lootleitung: zum n-ten Mal wieder offen, `l` nur für Nachzügler, `r` für alle; mit
  jedem `SS` an den Raid und an jeden, der den Stand erfragt. `SS` und `SA` bleiben unverändert, denn ältere Versionen verwerfen dort jedes
  zusätzliche Feld und jedes neue Ergebnis; `SO` überhören sie und sehen einfach eine offene Runde. Wer schon reserviert hatte, bekommt das Ergebnis 3
  (geschlossen); neue Versionen schreiben mit `SO` den genauen Grund dazu. `SO <Runden-Id> k <Name>`: die Lootleitung hat es erlaubt oder selbst
  entfernt, die Zeile beim Raidleiter geht weg.
- **Einstellung** im Abschnitt "softres": `softres.changeWarn` "Melden, wenn jemand nach dem Wiederöffnen tauscht", an.
- Kein Export, kein Einfügeblock. Neue Regel in `docs/DECISIONS.md`.

## Offene Fragen

1. **Beim Wiederöffnen "Nur Nachzügler" anbieten?** Damit kann niemand schummeln, statt dass es nur auffällt. Vorschlag: ja, als erster Knopf; "Alle"
   daneben, und nur dort kommt die Warnung.
2. **Wer soll das Fenster sehen?** Vorschlag: Lootleitung mit Knöpfen, Raidleiter nur zum Ansehen. Andere Offiziere nicht.
3. **Jemand hatte erst eins von zwei SRs und nimmt jetzt das zweite dazu.** Das ist kein Tausch. Vorschlag: nicht melden, aber in der Übersicht als "ergänzt" zeigen.
4. **Soll der Raider vorher gewarnt werden?** Vorschlag: ja, in seinem SR-Fenster steht nach dem Wiederöffnen "Änderungen sieht die Lootleitung." Das
   schreckt schon ab.

## Entscheidungen

- 2026-12-23: Wunsch des Nutzers: "dass dann Raidlead gezeigt wird, falls jemand schummeln will und sein SR ändern will. Dass es dann aufploppt."
- 2026-12-23: "Passt, bauen" -> alle vier Fragen wie vorgeschlagen: "Nur Nachzügler" als erster Knopf; Lootleitung mit Knöpfen, Raidleiter nur
  zum Ansehen; ein dazugenommenes SR ist "ergänzt" ohne Fenster; der Hinweis im SR-Fenster der Raider.
