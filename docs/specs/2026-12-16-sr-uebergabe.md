# Spec: SR-Runde übergeben

Stand: 2026-12-16 · Status: freigegeben (2026-12-16) ·
Feature: F-317

Nutzer 2026-12-16: "wenn zum Beispiel ein Offi oder Raid Lead das erstellt hat und dann den Plündermeister abgibt, dass er auch
alles sieht und alles machen kann, dass es einfach reibungslos weitergeht." Teil 1 (alle haben die SRs live, D-236) ist in 2.153.0;
diese Spec ist Teil 2: die laufende SR-Runde selbst geht an den neuen Leiter.

## Ziel

Gibt der Leiter einer SR-Runde die Lootleitung ab, führt der Neue die Runde weiter: er nimmt Reservierungen an, schließt, öffnet
wieder, beendet und entfernt Einträge, ohne dass ein Raider etwas neu machen muss. Gelöst, wenn nach dem Wechsel niemand eine SR
verliert und `!sr` und das SR-Fenster beim Neuen landen.

## Was es tut

- **Angebot beim Wechsel:** Wird ein anderer Spieler Lootleitung (Plündermeister, über Gruppenbeute der Plündermeister von F-301,
  sonst der Raidleiter), der eine Runde führen darf (`R.CanHost`: Offiziersansicht, Leiter oder Assistent) und Amisia hat, fragt
  Amisia den bisherigen Leiter: "SR-Runde an <Name> übergeben?" ("Übergeben" / "Behalten").
- **Knopf:** Im SR-Fenster des Leiters zusätzlich "Übergeben …" (gerahmter Link): ein Menü mit allen in der Gruppe, die eine Runde
  führen dürfen und Amisia haben; für den Fall, dass die Lootleitung schon vorher gewechselt hat oder jemand anderes weiterführen soll.
- **Beim Neuen:** "<Name> übergibt dir die SR-Runde (<Raid>, 23 Reservierungen). Übernehmen?" ("Übernehmen" / "Ablehnen").
  Nach "Übernehmen" ist er der Leiter: sein SR-Fenster zeigt die Leiter-Knöpfe, seine Liste ist die Runde.
- **Raidchat** (vom Neuen): "SR-Runde jetzt bei <Neu>: '!sr [Item]' an <Neu> flüstern." (Englisch mit `rolls.announceEnglish`).
- **Der Alte** behält die Liste als Kopie (live, wie jeder Raider) und antwortet auf ein geflüstertes `!sr`:
  "Amisia: Die SR-Runde führt jetzt <Neu>: '!sr [Item]' an <Neu> flüstern."

## Was es ausdrücklich nicht tut

- Kein Übergeben ohne Zustimmung des Neuen (er soll nicht ungefragt Leiter werden) und keines an Spieler ohne Amisia.
- Keine Übergabe einer beendeten Runde: danach ist die Liste ohnehin bei allen (geteilt oder live behalten).
- Kein Zusammenführen zweier Runden, wenn der Neue selbst schon eine führt: das Angebot kommt dann nicht.
- "Abbrechen" (die Liste vor der Runde zurück) geht nach einer Übergabe nicht mehr: die Liste davor liegt nur beim Alten.

## Abläufe

1. Vulo führt die Runde für Hyjal, gibt den Plündermeister an Kim (Offizier). Bei Vulo: "SR-Runde an Kim übergeben?" → "Übergeben".
2. Vulos Client schickt Kim per Flüstern das Angebot (`SG o`: Runde, Raid, SRs je Raider, Schalter, Ende, Hash, Anzahl) und danach
   den ganzen Stand in Teilen (`SG e`: Einträge wie `SI`, `SG h`/`SG x`: Hard-Reserves und eigene Items, `SG n`: wer "nichts" will).
   Bis zur Antwort nimmt Vulo weiter Reservierungen an; jede Änderung schickt er Kim als Nachtrag.
3. Kim sieht die Frage. "Übernehmen": sein Client prüft den Hash gegen den empfangenen Stand, legt die Liste als eigene Runde an
   (gleiche Runden-Nummer), antwortet Vulo (`SK ok`) und kündigt die Runde selbst an (`SS` von Kim, gleiche Runden-Nummer).
4. Vulo legt beim `SK ok` seine Runde ab (die Liste bleibt als live Kopie von Kim) und schickt keine `SS` mehr.
5. Die Raider: ein `SS` mit derselben Runden-Nummer von einem anderen Leiter ersetzt den gehaltenen (auch bei älteren Amisia-Versionen,
   die das schon so tun); sie fragen Kim nach dem Stand, ihre offenen Anfragen gehen ab jetzt an Kim.
6. "Ablehnen" oder keine Antwort in 60 s: Vulo bekommt "Kim hat abgelehnt" bzw. "keine Antwort" und führt weiter.

## Abnahmekriterien

- Wenn der Leiter einer offenen SR-Runde den Plündermeister an einen Offizier mit Amisia gibt, dann fragt Amisia ihn
  "SR-Runde an <Name> übergeben?". (braucht: Raid)
- Wenn der Neue "Übernehmen" klickt, dann hat er im SR-Fenster "SRs schließen" und "Beenden", "Alle SRs" zeigt dieselben
  Reservierungen, und im Raidchat steht "SR-Runde jetzt bei <Neu>". (braucht: Raid)
- Wenn ein Raider danach im SR-Fenster reserviert, dann landet es beim Neuen (dort in "Alle SRs"), und der Alte hat keine
  Leiter-Knöpfe mehr. (braucht: Raid)
- Wenn ein Raider ohne Amisia danach dem Alten `!sr [Item]` flüstert, dann antwortet der Alte mit dem Hinweis auf den Neuen.
- Wenn der Neue "Ablehnen" klickt, dann führt der Alte die Runde weiter und sieht "<Name> hat abgelehnt".

## Sonderfälle

- **Bosskampf:** Nachrichten warten auf das Kampfende (Comm-Sperre); das Angebot kommt erst danach, die Frage beim Alten auch.
- **Verdeckte Runde:** der Neue bekommt den Stand trotzdem ganz (sonst kennt er die SRs nicht); die Raider bleiben verdeckt.
- **Gruppe statt Raid:** gleich, über die Gruppe; der Neue muss Gruppenleiter oder Offizier sein.
- **/reload** eines der beiden mitten in der Übergabe: das Angebot verfällt (60 s), der Alte führt weiter; nach "Übernehmen" ist die
  Runde beim Neuen gespeichert wie jede eigene Runde.
- **Der Alte verlässt den Raid** ohne Übergabe: wie heute, die Runde verschwindet nach 8 Minuten bei den Raidern, ihre live Kopie bleibt.
- **Der Neue führt schon eine eigene Runde**, oder hält eine fremde andere: kein Angebot.
- **Zwei Angebote kurz nacheinander** (Plündermeister hin und her): nur das letzte gilt; ein `SK ok` zu einem alten Angebot wird
  verworfen.
- **Großer Stand** (40 Raider, je 5 SRs): in Teilen wie `SI`, höchstens ein paar Dutzend Nachrichten; die Drossel reicht (einige Sekunden).

## Missbrauch/Vertrauen

- Ein Angebot nimmt der Client nur vom Leiter der gehaltenen Runde (gleiche Runden-Nummer, `fromHost`), und nur wenn er selbst eine
  Runde führen dürfte; der Spieler muss zustimmen.
- `SK ok` zählt nur vom Spieler, dem das laufende Angebot galt, mit dessen Nummer.
- Die Raider nehmen den neuen Leiter mit derselben Prüfung wie jeden (`mayHost`: Leiter/Assistent im eigenen Raid oder Offizier der
  eigenen Gilde). Ein Fremder kann also keine Runde "übernehmen" und sich die Reservierungen schicken lassen.
- Der Stand wird am Ende mit dem Hash geprüft; stimmt er nicht, fragt der Neue einmal nach (`SG ?`) und übernimmt erst dann.
- Teile nur mit dem Deckel wie bei `SI` (250 Bytes, höchstens 40 Einträge je Nachricht); höchstens ein Angebot je 30 s.

## Daten

- Neue Nachrichten (Steuerung, Präfix wie die anderen SR-Nachrichten):
  - `SG` alter Leiter → neuer, WHISPER: Runden-Nummer, Angebots-Nummer, Art `o` (Angebot: Raid, SRs, Schalter, Ende, Zustand,
    Hash, Anzahl), `e` (Einträge `<item>=<namen>`, `r` erster Teil / `a` weitere), `h` Hard-Reserves, `x` eigene Items,
    `n` Namen mit "nichts", `?` (neu → alt: noch einmal alles).
  - `SK` neuer Leiter → alter, WHISPER: Runden-Nummer, Angebots-Nummer, `ok` / `no`.
- Kein neuer gespeicherter Schlüssel: der Neue speichert die Runde in `softres.round` wie eine eigene; das Angebot lebt nur im Speicher.
- ~~Eine Einstellung `softres.roundHandover` (an): die Frage beim Wechsel der Lootleitung~~ (gestrichen 2026-12-17, D-237 Nachtrag: nur der Knopf "Übergeben …", nur an Offizier, Raidleiter oder Plündermeister).
- ARCHITECTURE: die Zeilen `SG`, `SK`, die Einstellung; DECISIONS: Nachtrag zu D-233/D-236.

## Offene Fragen

1. Soll Amisia beim Wechsel der Lootleitung von selbst fragen, oder nur der Knopf "Übergeben …"? Vorschlag: beides (die Frage
   abschaltbar).
2. Muss der Neue zustimmen, oder übernimmt sein Client still? Vorschlag: zustimmen (ein Klick), damit niemand ungefragt Leiter wird.
3. Wer darf übernehmen: wie beim Starten (Offizier, Raidleiter oder Assistent) oder nur Offiziere? Vorschlag: wie beim Starten.
4. Soll der Neue "Abbrechen" behalten können (dann müsste die Liste von vor der Runde mitgeschickt werden)? Vorschlag: nein, nach
   einer Übergabe nur noch Schließen und Beenden.

## Entscheidungen

- 2026-12-16: Frage 1: "Frage + Knopf" -> beim Wechsel der Lootleitung die Frage (abschaltbar) und immer der Knopf "Übergeben …".
- 2026-12-16: Frage 2: "Ja, ein Klick" -> der Neue bestätigt mit "Übernehmen".
- 2026-12-16: Frage 3: "Wie beim Starten" -> übernehmen darf, wer eine Runde starten darf (`R.CanHost`).
- 2026-12-16: Frage 4: "Nein" -> nach einer Übergabe kein "Abbrechen", nur Schließen, Wieder öffnen, Beenden.
- 2026-12-16: "Passt, bauen". Beim Bauen dazu: ein Raider außerhalb der Gilde kann einen Offizier nicht prüfen; der alte Leiter sagt
  dem Raid darum nach der Übergabe, wer die Runde jetzt führt (`SG t`), und die Raider nehmen ihn für diese Runde an.
