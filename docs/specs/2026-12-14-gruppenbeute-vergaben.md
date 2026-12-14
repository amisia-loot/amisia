# Spec: Gewinner der Gruppenbeute als Vergaben

Stand: 2026-12-14 · Status: freigegeben (Nutzer 2026-12-14: "Ja, eintragen") ·
Feature: F-307 · Entscheidung: D-231

## Ziel

Ohne Plündermeister würfelt jeder im Beutefenster des Spiels. Amisia schreibt diese Würfe seit F-031 mit, aber die Seite
Vergaben bleibt leer und die Website erfährt nicht, wer was bekam. Gelöst ist es, wenn nach einem Raid mit Gruppenbeute jeder
Gewinner mit Item und Boss bei den Vergaben steht, ohne dass jemand etwas einträgt.

## Was es tut

- Jeder gewonnene Wurf um ein blaues oder besseres Item in einem aufgenommenen Raid wird ein paar Sekunden nach dem Ergebnis eine Vergabe:
  Gewinner, Item, Uhrzeit, Boss als Quelle, Notiz "Gruppenbeute: Bedarf 87".
- Die Spalte "Art" zeigt Bedarf als MS und Gier, Zweitspec, Transmog und Entzaubern als OS, grau: sie zählen nicht als Plus-Eins und kosten keine Punkte.
- Discord-Text, Raid-Log, Raids, Statistik, Item-Tooltip und Export für die Website nehmen sie mit wie jede Vergabe.
- Ein Raid, der vor dieser Version mit Würfen aufgenommen wurde (höchstens 14 Tage alt, noch ohne Vergaben), bekommt sie nach dem Login nachgetragen.
- Einstellung `raidlog.groupAwards` "Gewinner der Gruppenbeute als Vergaben eintragen" (an).

## Was es ausdrücklich nicht tut

- Nicht in Dungeons (dort gibt es keine Aufnahme und keine Vergaben), keine grünen Items, keine Ansage im Chat.
- Nicht, wenn der Plündermeister über Gruppenbeute (F-301) das Item gewinnt: er verteilt es erst, und das ist dann die Vergabe.
- Kein Handel danach: gibt der Gewinner das Item weiter, ändert ein Offizier die Vergabe von Hand.

## Abläufe

1. Ein Item fällt, alle würfeln. Das Spiel meldet das Ergebnis, Amisia liest Gewinner, Wahl und Zahl.
2. Drei Sekunden später entsteht die Vergabe. Ist die Wahl noch geheim (Bosskampf), wartet Amisia bis zu einer Minute darauf.
3. Jeder Raider mit Amisia bildet dieselbe Vergabe mit derselben Kennung; der Raid-Abgleich führt sie zusammen statt sie zu verdoppeln.
4. Ein Offizier kann sie ändern oder löschen wie jede andere. Gelöschtes kommt nicht wieder.

## Abnahmekriterien

- Wenn in einem Raid mit Gruppenbeute ein blaues Item ausgewürfelt ist, dann steht es wenige Sekunden später auf der Seite Vergaben beim Gewinner,
  mit dem Boss als Quelle (braucht: Raid).
- Wenn der Gewinner Bedarf gewürfelt hat, dann steht in der Spalte Art ein graues "MS", und sein Plus-Eins bleibt, wie es war (braucht: Raid).
- Wenn du so eine Vergabe löschst, dann kommt sie auch nach `/reload` nicht wieder (braucht: Raid).

## Sonderfälle

- **Geheime Werte im Bosskampf:** Der Wurf wird nachgelesen (F-031); ohne Wahl entsteht die Vergabe nach einer Minute mit "Gruppenbeute".
- **Zwei gleiche Items an denselben Gewinner:** zwei Vergaben. **Alle gepasst:** keine. **`/reload` mitten im Wurf:** nach dem Login nachgetragen.
- **Ältere Amisia im Raid:** Die Vergabe hat dort die Art "-" und zählt ebenfalls nirgends.
- **Pausierte Aufnahme:** nichts.

## Missbrauch/Vertrauen

Nichts Neues kommt von außen: die Würfe meldet das Spiel. Im Abgleich gelten die bisherigen Regeln (nur Offiziere schicken Änderungen, der Hüter entscheidet).
Punkte und Plus-Eins können so nicht erschlichen werden.

## Daten

- Vergaben wie bisher in `sessions[].awards`, Art "-", Kennung `f007` + 8 Hex der Prüfsumme aus Raid, Item, Gewinner und laufender Nummer. An
  `f007` erkennt jeder Client die Gruppenbeute; eine neue Nachricht oder ein neues Feld gibt es nicht.
- Im Wurf (`rolls[]`): `q` Qualität, `award` die Kennung, `nb` = der Plündermeister gewann. Export: `A` mit MS oder OS, `AX` mit der Notiz.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-14: Nutzer fragt, ob Amisia in den Tiefengrabhügeln ohne Plündermeister speichert, wer was bekam, und sagt zum Vorschlag "Ja, eintragen" -> D-231.
