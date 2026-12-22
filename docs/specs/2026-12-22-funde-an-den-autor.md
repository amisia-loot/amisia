# Spec: Funde an den Autor (Scan-Daten von Spielern außerhalb der Gilde)

Stand: 2026-12-22 · Status: Entwurf ·
Feature: F-356

## Ziel

Viele nutzen Amisia, ohne in Vulos Gilde zu sein. Was sie an Quests, Händlern und Weltdrops sehen, soll im Hintergrund
bei Vulo ankommen, damit er die Daten des Addons aktuell halten kann. Rezepte, Soft-Reserves und alles andere aus Gilde
und Raid bleiben draußen. Gelöst ist es, wenn der tägliche Bericht des N100 neue Funde fremder Spieler nennt.

Heute gibt es diesen Weg nicht: Quellen und Drops tauscht jeder nur mit der eigenen Gilde (D-12), an den Autor geht nur
das Feedback (D-61).

## Was es tut

- **Schalter "Funde an den Autor schicken"** (Einstellungen, Quellen-Sammler), aus ab Werk. Der Tooltip sagt, was mitgeht
  und was nicht.
- **Eine Frage, einmal:** nach dem Update im Fenster "Neu in", nur bei Spielern, die den Autor erreichen können: "Hilf mit,
  Amisia aktuell zu halten: Quests, Händler und Weltdrops, die du siehst, gehen an den Autor. Nichts über dich, deine Gilde
  oder deinen Raid." mit "Ja, gern" und "Nein". Danach fragt Amisia nie wieder.
- **Versand im Hintergrund**, ohne Chatzeile und ohne sichtbares Flüstern.
- **`/amisia quellen`** sagt zusätzlich, wie viele Funde warten und wie viele angekommen sind.
- **Beim Autor:** eine Zeile auf der Seite Feedback ("Funde: 128 neue von 9 Spielern") und "Funde verwerfen" je Absender.
- **Im Tagesbericht des N100** ein Block "Funde von Spielern": neu, bestätigt, widersprochen.

### Was mitgeht

| Art | Inhalt |
|---|---|
| Quests | Questnummer, Titel, Geber und Abgabe mit Ort, Belohnungen, Stufen, Fraktion, Vorquest |
| Händler | NPC, Ort, Waren mit Preis und Vorrat |
| Weltdrops | NPC, Ort, Items mit Anzahl |

Nur was der Spieler **selbst gesehen** hat, nie etwas aus seiner Gilde Gehörtes. Dazu der Tag und die Amisia-Version.

## Was es ausdrücklich nicht tut

- **Keine Rezepte der Spieler**, keine Berufe, Abklingzeiten, Soft-Reserves, Raids, Vergaben, Punkte, Bankdaten, Taschen
  oder Charakterlisten. Ein Rezept, das ein Händler verkauft, ist eine Ware und geht mit.
- **Keine Bossbeute** (erste Fassung). Ein erfundener Kill lässt sich nicht prüfen; deshalb zählen fürs Archiv nur Vulos
  eigene Drops (D-153).
- **Kein großer Item-Scan.** Er fragt den Client nach allen Items; Vulos eigener Scan deckt das ab.
- **Nichts geht direkt ins Addon.** Funde liegen getrennt, werden nicht an Vulos Gilde weitergegeben und erst auf dem N100
  geprüft. Veröffentlicht wird nur auf Zuruf (D-51).
- Kein Umweg über andere Spieler, kein Internet (Addons können das nicht).

## Abläufe

1. Ein Spieler klickt "Ja, gern". Amisia merkt sich ab dann, welche eigenen Funde noch nicht beim Autor sind.
2. 5 bis 10 Minuten nach dem Login, außerhalb von Instanz und Kampf, meldet sein Client dem Autor: Version, Anzahl und
   Prüfsummen. Ist der Autor offline, geschieht nichts; nächster Versuch nach 60 Minuten, höchstens 4 am Tag.
3. Der Autor-Client vergleicht mit dem, was er hat, und fragt nur nach dem Fehlenden. Ungefragt nimmt er nichts an.
4. Der Spieler schickt die Datensätze in kleinen Paketen, mit der niedrigsten Priorität. Der Autor-Client prüft jeden
   Satz und legt ihn getrennt ab.
5. Der N100 übernimmt den Spielstand wie jeden Tag (D-122), gleicht die Funde mit den Client-Tabellen ab und schreibt den
   Bericht.
6. Vulo sagt "veröffentlichen", wenn er die Daten im Addon haben will.

## Abnahmekriterien

- Wenn ein Spieler außerhalb der Gilde nach dem Update einloggt, dann fragt Amisia einmal, ob er Funde schicken will; nach
  "Nein" oder "Ja, gern" kommt die Frage nicht wieder. (braucht: zweiter Spieler)
- Wenn er zugestimmt hat und eine Quest annimmt, die Vulo noch nicht hat, dann steht sie bei Vulo unter "Funde", sobald
  beide online sind. (braucht: zweiter Spieler)
- Wenn der Schalter aus ist, dann schickt Amisia dem Autor keine Funde.
- Wenn Funde angekommen sind, dann stehen auf den Seiten Berufe und Soft-Reserves weder Name noch Rezept noch Reservierung
  dieses Spielers. (braucht: zweiter Spieler)
- Wenn der N100 den Spielstand übernommen hat, dann nennt der Tagesbericht, wie viele Funde neu, bestätigt und
  widersprochen sind.

## Sonderfälle

- **Autor offline:** alles wartet beim Spieler. Wer nie gleichzeitig mit Vulo online ist, erreicht ihn nicht.
- **Anderer Server, andere Fraktion:** wie beim Feedback nicht erreichbar; dann gibt es keine Frage, und der Schalter ist grau
  mit Erklärung. Den Server prüft Amisia heute nicht (D-61), siehe Frage 4.
- **Gildenmitglieder von Vulo:** ihre Funde kommen weiter über den Gildenaustausch; sie werden nicht gefragt.
- **Kampf, Kampfsperre, Instanz, Schlachtfeld, laufender Raid:** nichts geht hinaus, es wartet.
- **Englischer Client:** Nummern und Orte zählen; Titel und Namen gehen mit ihrer Sprache und ersetzen keine deutschen.
- **Alte Version:** Funde aus einem älteren Client-Build werden angenommen, im Bericht aber als alt gezählt.
- **`/reload`, Login mitten im Versand:** der Rest kommt beim nächsten Mal; doppelt Geschicktes zählt einmal.

## Missbrauch/Vertrauen

- **Falsche Funde** sind das Hauptrisiko: jeder kann einen veränderten Client haben. Ein Wert von Fremden zählt nur, wenn
  zwei verschiedene Absender dasselbe melden oder die Client-Tabellen ihn bestätigen, und nie gegen Vulos eigenen Wert (D-12).
- **Zwei Absender** heißt zwei Namen, die der Server gesetzt hat, nicht zwei Kennungen aus der Nachricht. Wer zwei Accounts
  hat, kann das umgehen; darum stehen neue Werte im Bericht, bevor sie ins Addon kommen.
- **Fluten:** je Absender 30 KB am Tag und ein Vorgang gleichzeitig, beim Autor insgesamt 300 KB am Tag und 3000 Sätze im
  Speicher. Ist er voll, nimmt er nichts mehr an, bis der N100 sie übernommen hat.
- **Neue Tür in `Core/Comm.lua`:** gepackte Daten nimmt Amisia bisher nur von Gildenmitgliedern. Die Ausnahme gilt nur für die
  neue Blob-Art, nur auf Vulos Client, nur als Antwort auf eine eigene Frage. Übergroße Daten sperren den Absender (D-258).
- **Datenschutz:** nur nach Zustimmung. Der Name des Absenders ist beim Flüstern technisch sichtbar; gespeichert wird nur eine
  Prüfsumme davon, zum Zählen und Sperren. Sie ist kein Klarname, aber auch nicht völlig anonym.
- **Falscher Empfänger:** jemand mit dem Namen "Vulo Vultrox" auf einem anderen Server bekäme die Funde. Es sind Spieldaten ohne
  Namen; Frage 4 schließt auch das.

## Daten

- Nachrichtenarten (Präfix `Amisia`, WHISPER): `UH` Spieler -> Autor (Version, Anzahl, Prüfsummen), `UW` Autor -> Spieler (was
  fehlt, oder "fertig"). Blob-Art `UK` mit den Datensätzen, geformt wie beim Gildenaustausch (`CK`).
- `opts.anyone` gilt damit außer für `FB` und `FA` auch für `UH`, `UW` und `UK` (ändert D-61).
- Neuer Schlüssel `AmisiaDB.finds`: beim Spieler Zustimmung, Stand und letzter Versuch; beim Autor die Funde je Absender-Prüfsumme.
- Neue Einstellung `collect.author` im vorhandenen Abschnitt `collect`.
- Neue Datei `Collect/FindsSync.lua`; `tools/build_scan.py` liest `finds` mit der Regel oben, `tools/auto_data.py` schreibt den
  Block im Bericht.
- Größe, gemessen an Vulos Spielstand vom 22.12.: 2885 Sätze sind etwa 310 KB, im Schnitt gut 100 Bytes je Satz. 30 KB sind also
  rund 250 Sätze am Tag und Spieler.

## Offene Fragen

1. **Zustimmung:** einmal fragen, aus ab Werk (Vorschlag), oder an ab Werk mit Hinweis? Vorschlag, weil Daten an eine fremde
   Person gehen und ein heimlicher Versand dem Ruf des Addons schaden würde. Es machen dann weniger Spieler mit.
2. **Umfang:** Quests, Händler und Weltdrops (Vorschlag). Bossbeute später, wenn es eine Prüfung dafür gibt?
3. **Absender:** nur die Prüfsumme des Namens speichern (Vorschlag) oder den Namen, um jemandem danken oder nachfragen zu können?
4. **Server:** soll der Server deines Charakters fest im Addon stehen, damit nur dort gesendet wird? Vorschlag: ja, dann bitte
   den Namen nennen.
5. **Dank:** eine einmalige Chatzeile "Danke, 25 deiner Funde sind beim Autor angekommen."? Vorschlag: ja, abschaltbar.

## Entscheidungen

- 2026-12-22: Wunsch des Nutzers: Items, Quests und Ähnliches von Leuten außerhalb der Gilde, im Hintergrund, damit das Addon aktuell
  bleibt; keine Rezepte und keine Soft-Reserves von ihnen.
