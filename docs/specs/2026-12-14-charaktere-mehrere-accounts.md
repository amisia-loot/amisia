# Spec: Charaktere mehrerer Accounts auf einer Seite

Stand: 2026-12-14 · Status: freigegeben (Nutzer 2026-12-14: "Automatisch und Code") ·
Feature: F-305 · Entscheidung: D-229 (ändert D-219: "rein lokal")

## Ziel

Wer zwei oder mehr WoW-Accounts spielt, sieht im Reiter Charaktere bisher nur die Charaktere des Accounts, mit dem er
gerade eingeloggt ist: SavedVariables gehören dem Account. Gelöst ist es, wenn die Charaktere aller eigenen Accounts in
derselben Übersicht stehen, überall mitzählen und von selbst aktuell bleiben, sobald beide Accounts online sind.

## Was es tut

- **Neue Seite "Accounts"** im Reiter Charaktere (Schlüssel `characcounts`): je Account eine Zeile mit Name, Zahl der
  Charaktere, Gold, Art des Abgleichs ("automatisch", "per Code") und Stand. Klick auf eine Zeile: Umbenennen, Jetzt
  abgleichen, Kopplung beenden, Entfernen.
- **Automatisch:** "Account koppeln" fragt nach dem Namen des Charakters, der auf dem anderen Account gerade online ist.
  Dort steht die Anfrage als Chatzeile und auf der Seite Accounts; ein Klick darauf und "Koppeln" verbindet die beiden.
  Auf beiden Seiten steht dieselbe vierstellige Zahl. Danach gleichen sie sich ab, sobald beide online sind.
- **Per Code:** "Code kopieren" gibt einen Text mit allen eigenen Charakteren, "Code einfügen" liest ihn auf dem
  anderen Account. Geht auch nacheinander am selben PC und ohne gemeinsame Gilde; ein neuer Code aktualisiert.
- **Überall dabei:** Übersicht, Gold gesamt, Gegenstände, Item-Tooltip, IDs & Abklingzeiten, Suche, Karte und Posthinweis
  zählen die Charaktere der anderen Accounts mit. Der Account steht grau hinter dem Namen, in der Übersicht in der zweiten Zeile.
- **Einstellung** `chars.sync` "Gekoppelte Accounts automatisch abgleichen" (an; ohne Kopplung geschieht nichts).

## Was es ausdrücklich nicht tut

- Nichts an Gilde, Raid, Website, Export oder Feedback. Nur an einen Account, den der Nutzer selbst gekoppelt hat.
- Die Charaktere anderer Accounts gelten der Gilde nicht als Twinks: `AC`, `IV`, `PC`, `PB` melden weiter nur die eigenen.
- Keine Weitergabe über Dritte: ein Account schickt nur seine eigenen Charaktere, nie die eines anderen Accounts.
- Kein automatischer Abgleich ohne gemeinsame Gilde (Blob-Teile nimmt Amisia nur von Gildenmitgliedern an, D-12); dafür der Code.

## Abläufe

1. **Koppeln:** A tippt den Namen von B (Mitglied der Gilde, online) -> `JA` an B. B sieht die Anfrage mit der Zahl, klickt
   sie an und bestätigt die Rückfrage -> `JO` mit der zweiten Hälfte des Schlüssels. Beide speichern den Account mit Schlüssel.
2. **Abgleich:** 20 bis 40 s nach dem Login und dann alle 30 s schaut Amisia in der Gildenliste nach, ob ein bekannter
   Charakter eines gekoppelten Accounts online ist. Wenn ja, schickt es ihm die Liste der eigenen Charaktere mit je einer
   Prüfsumme (`JL`); der andere antwortet mit seiner. Wer Neues sieht, holt es Charakter für Charakter (`JW` -> Blob `JC`).
   Ändert sich etwas, geht die Liste frühestens alle 2 Minuten wieder.
3. **Code:** kopieren, umloggen, einfügen. Die Vorschau nennt die Zahl der Charaktere und den Stand, "Übernehmen" speichert.

## Abnahmekriterien

- Wenn du auf Account 1 unter Charaktere > Accounts "Code kopieren" drückst und den Text auf Account 2 unter "Code
  einfügen" übernimmst, dann stehen die Charaktere von Account 1 dort in der Übersicht, mit "Account 2" in der zweiten Zeile.
- Wenn danach ein Item auf Account 1 in einer Bank liegt, dann nennt der Item-Tooltip auf Account 2 den Charakter mit Anzahl.
- Wenn beide Accounts online und in derselben Gilde sind und du auf einem "Account koppeln" mit dem Namen des anderen drückst,
  dann erscheint dort eine Chatzeile und auf der Seite Accounts die Anfrage mit derselben Zahl (braucht: Gilde, zwei Clients).
- Wenn du sie annimmst, dann stehen nach spätestens einer Minute auf beiden Accounts die Charaktere des anderen (braucht: Gilde).
- Wenn du auf einem Account Gold bekommst, dann steht es nach wenigen Minuten auch auf dem anderen (braucht: Gilde).

## Sonderfälle

- **Bosskampf, Kampf, Instanz:** Amisia beginnt dort keinen Abgleich; die Sendeschlange hält die Kampfsperre ein.
- **Derselbe Charakter in zwei Beständen** (Account auf zwei PCs, kopierter WTF-Ordner, gelöschte SavedVariables): es zählt der
  neuere Stand, der gespielte Charakter ist immer der eigene. Haben beide Bestände dieselbe Kennung (kopierter Ordner), gibt sich der
  annehmende Account beim Koppeln eine neue; beim Einfügen bietet das Fenster "Neue Kennung" an. Mitkopierte Schlüssel fallen dabei weg.
- **Beide fragen einander gleichzeitig:** eine Annahme erledigt beide Anfragen; nehmen beide zugleich an, gilt der Schlüssel der
  Anfrage mit dem kleineren Token. Eine zweite Anfrage an denselben Namen behält ihre Zahl und geht frühestens nach 31 s wieder.
- **Älterer Code:** überschreibt nichts Neueres, löscht nichts und bringt keinen gelöschten Charakter zurück.
- **Gelöschte oder ausgeblendete Charaktere** des anderen Accounts verschwinden mit dem nächsten Abgleich. Auf der
  Empfängerseite lässt sich ein Charakter ausblenden, aber nicht "vergessen": er käme zurück.
- **Beide loggen einen ganz neuen Charakter ein:** keiner kennt den anderen; der Abgleich beginnt, sobald einer mit einem
  bekannten Charakter online ist.
- **Ein Account verliert seine Daten:** er kennt den Schlüssel nicht mehr und antwortet `JX`; der andere beendet die Kopplung und sagt es.
- **Uhren:** Zeiten in der Zukunft gelten als jetzt. **Englisch:** `Locales/enUS_characters.lua`. **TBC, Era:** das Modul lädt nicht.

## Missbrauch/Vertrauen

- Gold und Taschen gehen nur an einen Absender mit dem Schlüssel der Kopplung (64 Bit, nur per Flüstern verschickt), der in der
  Gilde ist. Den Schlüssel bekommt nur, wer gekoppelt ist; vor dem ersten Gruß muss
  die GUID des Charakters in der Gildenliste die bekannte sein; ohne GUID auf einer Seite geht nichts hinaus.
- **Fremde Kopplungsanfrage** (ein Gildenmitglied will mitlesen): nie ein Fenster von selbst, nur eine Chatzeile und die Zeile auf der
  Seite mit "Annehmen ..." und "Ablehnen" (die Rückfrage zu schließen ist keine Antwort); die Rückfrage sagt, was der andere dann sieht, und dass es nur der eigene Account sein darf. Höchstens drei offene
  Anfragen, 5 Minuten gültig, eine je Absender in 30 s.
- **Gefälschte Inhalte:** nur angefragte Blobs, jedes Feld geprüft wie beim Laden, höchstens 50 Charaktere je Account, 10 Accounts.
- **Fluten:** ein Charakter nach dem anderen, höchstens 120 Antworten in 10 Minuten je Account.
- **Der Code** ist nicht verschlüsselt: wer ihn bekommt, kann ihn lesen. Das steht im Fenster. Er enthält keinen Schlüssel.

## Daten

- `AmisiaDB.charLinks = { v = 1, id = eigene Kennung (8 Hex), list = { [Kennung] = { label, at, via = "code"/"sync", key (16 Hex, nur
  gekoppelt), since, hidden = { [Name] = true }, list = { [voller Name] = Zustand } } } }`. Der Zustand hat die Felder von
  `AmisiaDB.chars` und dazu `il`, `guild`, `profs`, `ids`, `cds` und `h` (Prüfsumme des Absenders).
- Nachrichten (Präfix `Amisia`, nur WHISPER): `JA`, `JO`, `JL`, `JW`, `JX`; Blob `JC` (Schlüssel `0000-00-03:<Anfrage>`).
- Einstellung `chars.sync`. Neue Dateien `Gear/CharLinks.lua`, `Gear/CharSync.lua`, `UI/Pages/CharAccounts.lua`, Symbol `characcounts`.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-14: Nutzer fragt nach Charakteren mehrerer Accounts und wählt "Automatisch und Code" -> D-229.
