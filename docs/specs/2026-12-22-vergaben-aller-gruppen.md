# Spec: Vergaben aller Raidgruppen für alle Offiziere

Stand: 2026-12-22 · Status: freigegeben ·
Feature: F-357

## Ziel

Die Gilde geht mit zwei Zehnergruppen in dieselbe Instanz. Jeder Offizier soll sehen, was in jeder Gruppe und in jedem Raid
gefallen ist und wer es bekam, auch wenn er nicht dabei war. Gelöst ist es, wenn auf der Seite Vergaben beide Gruppen
eines Abends stehen, getrennt als Gruppe 1 und Gruppe 2, bei jedem Offizier gleich.

Heute gleicht Amisia nur den laufenden Raid ab, und nur innerhalb der eigenen Raidgruppe (D-18). Zwei Gruppen am selben Abend
in derselben Instanz haben außerdem denselben Schlüssel (`Datum:Instanz`) und wären für Amisia ein Raid.

## Was es tut

- **Seite Vergaben, Raid-Auswahl:** alle Raids der Gilde. Gab es an einem Abend mehrere Gruppen, heißen sie "Die Tiefengrabhügel,
  21.12. · Gruppe 1" und "· Gruppe 2", mit der Raidleitung im Tooltip. Bei nur einer Gruppe bleibt der Name wie heute.
- **"Alle Raids" und die Suche** ("Name oder Item") finden auch, was in den anderen Gruppen vergeben wurde.
- **Raids anderer** tragen in der Kopfzeile "von <Offizier>, <Datum>" und lassen sich ansehen, nicht ändern.
- **Von selbst:** kein Knopf nötig. Wer ein paar Tage offline war, bekommt das Fehlende nach dem Login.
- **Einstellungen, Sync und Version:** "Vergaben mit den Offizieren der Gilde teilen", an ab Werk, nur für Offiziere sichtbar.

## Was es ausdrücklich nicht tut

- **Nichts zählt doppelt:** Raids, in denen man nicht war, zählen nicht für Plus-Eins, DKP/EPGP, Statistik, Übergabe-Liste, Export
  und die Zahl der aufbewahrten eigenen Raids. Sie liegen in einem eigenen Schlüssel, nicht bei den eigenen Raids.
- **Nicht für Raider:** wer keinen Offiziersrang hat, sieht weiter nur, was er heute sieht.
- **Kein Ändern fremder Raids.** Das kann nur ein Offizier, der dabei war; seine Änderung kommt dann bei allen an.
- Keine Soft-Reserves, Würfe, Taschen, Ersatzbank oder Bosskills; nur Vergaben (mit Boss als Quelle und Notiz) und die Teilnehmer mit Klasse.
- Nichts während des Raids (Forever sperrt dort zu viel); die Vergaben gehen danach hinaus.

## Abläufe

1. In jeder Gruppe nimmt mindestens ein Offizier mit Amisia den Raid auf, wie heute.
2. Verlässt er die Instanz und ist der Raid zu Ende, meldet sein Client der Gilde nach 1 bis 3 Minuten nur: Raid, Kennung, Prüfsumme,
   Anzahl. Ändert er später eine Vergabe, meldet er es wieder.
3. Der Client jedes anderen Offiziers, dem dieser Stand fehlt, holt ihn sich per Flüstern (4 bis 6 kleine Nachrichten je Raid).
4. Nach dem Login fragt ein Offizier einmal in die Gilde, was er verpasst hat. Antworten kann jeder Offizier, der es hat, auch
   wenn der Aufnehmende offline ist.
5. Haben mehrere Offiziere dieselbe Gruppe aufgenommen, macht Amisia daraus einen Raid: gleicher Abend, gleiche Instanz und mindestens
   die Hälfte der Teilnehmer gleich. Sonst sind es zwei Gruppen.
6. Gruppe 1 ist die, die früher begann, bei gleicher Zeit entscheidet der Name der Raidleitung. Der Beginn steht in der Aufnahme; so ist
   die Nummer bei allen dieselbe.
7. Beim ersten Mal gehen auch die gespeicherten Raids der letzten 60 Tage hinaus.

## Abnahmekriterien

- Wenn beide Zehnergruppen am selben Abend raiden und je ein Offizier mit Amisia dabei ist, dann stehen danach bei jedem Offizier beide als
  "Gruppe 1" und "Gruppe 2" auf der Seite Vergaben, mit Item, Gewinner und Boss. (braucht: Raid)
- Wenn ein Offizier an dem Abend offline war, dann hat er beide Gruppen wenige Minuten nach seinem nächsten Login. (braucht: Gilde)
- Wenn du ein Item suchst, das nur in der anderen Gruppe fiel, dann findet es die Suche unter "Alle Raids".
- Wenn jemand in Gruppe 2 zwei MS-Items bekam, dann ist sein Plus-Eins in Gruppe 1 trotzdem 0.
- Wenn ein Mitglied ohne Offiziersrang die Seite Vergaben öffnet, dann sieht es keine Raids, in denen es nicht war.

## Sonderfälle

- **Gruppe ohne Offizier mit Amisia:** von ihr kommt nichts. Frage 1.
- **Offizier wechselt in der Nacht die Gruppe:** sein Client nimmt am selben Abend in derselben Instanz einen Raid auf. Sind weniger als die
  Hälfte der Teilnehmer gleich, beginnt Amisia dafür einen neuen Raid (heute würde es den alten fortsetzen).
- **Zwei Aufnahmen derselben Gruppe widersprechen sich:** gezeigt wird die vollste Aufnahme, ergänzt um das, was nur andere haben. Gruppenbeute hat bei allen
  dieselbe Kennung (D-231) und erscheint nur einmal; dasselbe Item für denselben Gewinner binnen 10 Minuten auch. Was nur ein anderer
  Offizier der eigenen Gruppe aufnahm, steht in der eigenen Liste mit, nur zum Ansehen.
- **Gelöschte Vergabe:** wird mit übertragen und bleibt bei allen weg.
- **Twink in einer anderen Gilde:** bekommt nichts und schickt nichts von der Hauptgilde (D-258). Alte Raids ohne Gildennamen gehen nur
  hinaus, wenn mindestens die Hälfte der Teilnehmer in der Gildenliste steht.
- **Bosskampf, Kampfsperre, Instanz, Schlachtfeld:** nichts geht hinaus, es wartet.
- **TBC und Era:** gleich, der Raid-Teil läuft dort auch.
- **Rang verloren:** die Raids anderer verschwinden aus der Ansicht.

## Missbrauch/Vertrauen

- Angenommen wird nur von geprüften Offizieren der eigenen Gilde (Absender vom Server, Rang aus der Gildenliste, D-18), nur auf eigene
  Anfrage, jeder Satz geprüft wie im Raid-Abgleich.
- In die Gilde geht nur die Ankündigung ohne Namen und Items. Die Vergaben gehen per Flüstern an Offiziere.
- Ein Offizier könnte einen erfundenen Raid schicken. Er steht dann mit seinem Namen da und zählt nirgends.
- Deckel: je Absender 10 Raids in 10 Minuten, 200 Raids und 180 Tage im Speicher, Sendegrenze wie beim Gildenbank-Abgleich (D-171).

## Daten

- Nachrichtenarten (Präfix `Amisia`): `HR` Offizier -> GILDE (Raid, Kennung, Prüfsumme, Anzahl), `HQ` Offizier -> GILDE (nach dem Login: was
  ich habe) und WHISPER (schick mir diesen), Blob-Art `HO` mit einem Raid. Jede zählt zu den Gildendaten (D-258).
- Neuer Schlüssel `AmisiaDB.guildRaids` (eigene Kennungen, Kopien der anderen), je Gilde getrennt (`KEYS` in `Core/GuildData.lua`); neues Feld
  `sessions[].lead` (die Raidleitung).
- Neue Datei `Raid/RaidShare.lua`, neue Einstellung `sync.guildRaids`. Der Schlüssel des laufenden Raid-Abgleichs bleibt, wie er ist.
- Größe, gemessen an den sechs Raids im Spielstand vom 22.12.: 4 bis 6 Teile je Raid, gepackt höchstens 1,1 KB.

## Offene Fragen

1. **Gruppe ohne Offizier:** Soll auch die Raidleitung ohne Offiziersrang ihren Raid schicken dürfen? Vorschlag: nein, nur Offiziere; in
   jeder Gruppe muss dann einer mit Amisia sein.
2. **Plus-Eins und Punkte:** Sollen Gewinne in der anderen Gruppe mitzählen? Vorschlag: nein, jede Gruppe zählt für sich.
3. **Name der Gruppen:** "Gruppe 1/2" nach Startzeit (Vorschlag), oder fest je Raidleitung, damit dieselbe Gruppe jede Woche dieselbe
   Nummer hat?

## Entscheidungen

- 2026-12-22: Wunsch des Nutzers (mit Bild der Seite Vergaben): "Ich möchte es so, dass von beiden Zehnergruppen, das da reinkommt und dann
  irgendwie das eine nennst du Gruppe 1, Gruppe 2 oder so ... Also alle Offis alle Items sehen. In allen Gruppen, in allen Raids".
- 2026-12-22: "Passt, bauen" -> Frage 1: nur Offiziere; Frage 2: jede Gruppe zählt für sich; Frage 3: "Gruppe 1/2" nach Startzeit.
- 2026-12-29: "Nicht nur Offis sollen einen Raid aufzeichnen, auch Raider. Jeder, der das Addon hat." -> Frage 1 neu entschieden: Auch Raider ohne
  Rang schicken ihre Aufnahme an die Offiziere; sie gilt, wo kein Offizier aufgenommen hat (F-414, D-315).
