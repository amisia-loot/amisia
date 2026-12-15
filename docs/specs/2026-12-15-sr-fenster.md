# Spec: SR-Fenster – Raider reservieren selbst im Spiel

Stand: 2026-12-15 · Status: freigegeben (2026-12-15) ·
Feature: F-309

Nutzer 2026-12-15, mit Bild des Fensters eines verbreiteten Reserve-Addons (links Bosse von Barrow Deeps,
rechts die Items): "können wir die sr so wie bei [dem Reserve-Addon] machen das wir ein fenster haben und alle
raider können darüber ihr srs machen und dann alles wie sonst mit dem verrollen".

## Ziel

Die Raider machen ihre Soft-Reserves im Spiel statt auf softres.it: Die Lootleitung öffnet eine SR-Runde,
jeder mit Amisia klickt in einem Fenster seine Items an, und die Liste ist sofort die Liste, mit der
Amisia wie bisher verrollt (SR vor MS vor OS, Lootfenster-Markierung, Tooltip, `!sr`). Gelöst ist es,
wenn ein Raidabend ohne softres.it-Link und ohne Einfügen auskommt.

## Was es tut

- **Lootleitung (Offiziersansicht):** Auf der Seite Soft-Reserves der Knopf "SR-Runde starten". Ein
  kleines Fenster fragt: Raid (die Raids aus den Daten, der aktuelle vorgewählt), SRs je Raider (1 bis 5,
  Vorschlag 2), "Ein Item mehrfach" (aus), "Verdeckt" (aus: jeder sieht nur seine eigenen), Ende nach
  Minuten (leer = bis "Schließen"). "Starten" sagt die Runde im Raidchat an und öffnet bei allen mit
  Amisia das SR-Fenster. Während der Runde: "SRs schließen" / "SRs wieder öffnen", im Fenster je Reservierung
  per Rechtsklick "Entfernen" (mit Flüstern an den Raider).
- **SR-Fenster (alle):** Aufbau wie im Bild, im Amisia-Stil (`W.Window`, Theme): oben Raid, Lootleitung,
  "Noch 1 von 2 frei" und die Restzeit; links "Meine SRs", "Alle SRs" (nicht bei verdeckt), "Suche"
  und die Bosse des Raids, unten "Trash"; rechts die Items des gewählten Bosses mit Symbol, Name in
  Qualitätsfarbe und den Reservierenden (Klassenfarbe). Klick auf ein Item: "Reservieren", nochmal:
  "Zurücknehmen"; bis zur Antwort steht das Item als "wartet". Unten "Ich will nichts reservieren"
  (zählt im Kasten "Im Raid ohne Reserve" als erledigt).
- Ein Item-Link per Umschalt-Klick ins Suchfeld findet es auch, wenn es in den Daten bei keinem Boss steht.
- Öffnen auch über die Seite Soft-Reserves ("SR-Fenster"), das Minimap-Menü und `/amisia sr fenster`.
- Nach dem Schließen der Runde ist die Liste die normale Soft-Reserve-Liste: Rolls, Markierungen,
  Tooltip, `!sr`, Erinnern, Export – alles wie nach einem Import.

## Was es ausdrücklich nicht tut

- Kein eigenes Verrollen: Runden, Roll-Fenster und Vergaben bleiben, wie sie sind ("alles wie sonst").
- Kein automatisches "Bedarf" bei Gruppenbeute auf reservierte Items (macht das Vorbild); Amisia hat dafür
  den Plündermeister über Gruppenbeute (F-301).
- Keine Favoriten, keine Sounds bei Gewinn/Verlust, keine Sperre nach Klassen (die Klasse bleibt ein
  Hinweis wie in F-109), kein "+1 je Raider" aus der Runde (das bleibt softres.it-Sache).
- Kein Code und keine Daten des Vorbilds: Es ist nicht GPL (D-03, D-157); nur der Ablauf ist abgeschaut,
  und im Repo steht sein Name nicht.
- softres.it bleibt: Import, Code, Link funktionieren weiter; eine Runde ersetzt sie nur, wenn man will.

## Abläufe

1. Die Lootleitung klickt "SR-Runde starten", wählt Barrow Deeps, 2 SRs, 30 Minuten, "Starten".
   Liegt schon eine eigene Liste (Import), steht im Startfenster "Geladene Liste behalten (N)" (an): an schreibt die Runde
   dazu, aus beginnt sie leer.
2. Raidchat: "Amisia SR-Runde für Barrow Deeps offen: 2 SRs je Raider, bis 20:30. Fenster: /amisia sr
   fenster. Ohne Amisia: '!sr [Item]' an Anna flüstern." Bei allen mit Amisia geht das Fenster auf
   (im Kampf erst danach; Einstellung "SR-Fenster beim Start öffnen", an).
3. Bob klickt [Choker] und "Reservieren". Sein Client flüstert der Lootleitung die Anfrage, ihr Client
   prüft (Runde offen, Bob im Raid, frei, Item erlaubt), trägt ein und antwortet. Bob sieht "Reserviert"
   und "Noch 1 von 2 frei"; alle anderen sehen ihn nach höchstens etwa 10 s in "Alle SRs" (über `SI`).
4. Raider ohne Amisia flüstern `!sr [Item]` (reservieren) bzw. `!sr weg [Item]`, solange die Runde offen
   ist; die Antwort kommt per Flüstern. `!sr` allein nennt wie bisher die eigenen.
5. Läuft die Zeit ab oder klickt die Lootleitung "Schließen": Raidchat "SR-Runde geschlossen: N
   Reservierungen von M Raidern", Fenster zeigen "Geschlossen", Klicks gehen nicht mehr.
6. Im Raid droppt [Choker]: Alt-Klick startet die Runde wie heute, Bob steht als SR vorn.

## Abnahmekriterien

- Wenn die Lootleitung im Raid eine SR-Runde für Barrow Deeps mit 2 SRs startet, dann steht die Ansage im
  Raidchat und bei jedem Raider mit Amisia öffnet sich das SR-Fenster mit den Bossen links. (braucht: Raid)
- Wenn ein Raider ein Item reserviert, dann steht es bei ihm nach höchstens 3 s als "Reserviert", oben
  "Noch 1 von 2 frei", und bei der Lootleitung auf der Seite Soft-Reserves. (braucht: Raid)
- Wenn ein Raider ein drittes Item reservieren will, dann sagt das Fenster "Du hast schon 2 von 2" und
  nichts ändert sich. (braucht: Raid)
- Wenn ein Raider ohne Amisia `!sr [Item]` flüstert, während die Runde offen ist, dann bekommt er die
  Antwort "Reserviert: [Item] (1 von 2)" und steht in der Liste. (braucht: Raid)
- Wenn die Runde geschlossen ist und das Item droppt, dann steht der Raider im Roll-Fenster als SR vorn.
  (braucht: Raid)

## Sonderfälle

- **Bosskampf / Kampfsperre (Forever):** Anfragen gehen in der Sperre nicht hinaus; das Fenster sagt
  "Im Bosskampf nicht möglich" und das Item bleibt unverändert (kein "wartet" ohne Ende: nach 30 s fällt
  es zurück).
- **Lootleitung geht offline / `/reload`:** Die Runde steht in ihrem `AmisiaDB.softres`; nach dem Login
  sagt sie den Stand neu an. Raider sehen nach 150 s ohne Ansage "Lootleitung nicht erreichbar", nach 8 Minuten ist die Runde bei ihnen weg; eine Runde, die älter als 12 Stunden ist, endet von selbst.
- **Raider kommt später in den Raid:** bekommt die Ansage der Runde (wie `SV` kurz nach einem Beitritt).
- **Zwei Leute starten eine Runde:** die neuere zählt (wie bei geteilten Listen); die ältere Lootleitung
  bekommt eine Zeile wie bei F-107.
- **Raider verlässt den Raid:** seine SRs bleiben (die Lootleitung kann sie entfernen), wie bei Importen.
- **Nachnamen (Forever), verbundene Realms:** Namen wie überall in Amisia (`ns.FullName`, Realm ab).
- **TBC Anniversary / Era:** Dort fehlen die Bossdaten; Runde und Fenster gibt es nur auf Forever
  (Entscheidung 2026-12-15). Ein Client auf TBC/Era ignoriert `SS`; `!sr` bleibt dort, wie es ist.
- **Englischer Client:** Ansagen deutsch, mit "Rundenansage auch auf Englisch" zusätzlich englisch.

## Missbrauch/Vertrauen

- Nur die Lootleitung schreibt die Liste: Anfragen ändern nur über ihren Client etwas; jede Anfrage gilt
  nur für den Absender, den der Server setzt (niemand reserviert für andere).
- Eine Runde nimmt ein Client nur von einem Offizier der eigenen Gilde oder vom Raidleiter/Assistenten
  seines eigenen Raids an (D-12, D-18); Ansagen von außerhalb der Gruppe fallen weg.
- Drossel: höchstens 30 Anfragen je Raider und Minute, den ganzen Stand (`?`) alle 10 s; Item-IDs nur aus der Liste des
  Raids oder als gültiger Link; höchstens 5 SRs je Raider, 100 Raider, 2000 Reservierungen (die Deckel
  der geteilten Liste).
- Verdeckte Runde: die Liste wird nicht geteilt (wie D-223); jeder erfährt nur seine eigenen.

## Daten

- **Nachrichten** (Präfix wie `SV`):
  - `SS` Lootleitung -> RAID: Runde, Stand (Runden-ID = Start-Epoch, Raid-Schlüssel, SRs je Raider,
    Flags mehrfach/verdeckt, Ende-Epoch oder `-`, offen/zu). Nach Änderung, alle 240 s, kurz nach Beitritt.
  - `SW` Raider -> Lootleitung WHISPER: Runden-ID, `+`/`-`, Item-ID (Abstand 1 s je Absender).
  - `SA` Lootleitung -> Raider WHISPER: Runden-ID, Item-ID, Ergebnis (ok, voll, zu, nicht erlaubt, nicht
    im Raid, schon reserviert), die eigenen Item-IDs, frei.
  - `SI` Lootleitung -> RAID nach einer Änderung (ein Item), WHISPER an einen Fragenden (alles): Runden-ID, `r`/`u`,
    Einträge `<item>=<namen>`. Blobs nimmt Amisia nur von Gildenmitgliedern; Randoms im Raid sähen sonst nichts (D-233).
    Das Teilen der Liste mit der Gilde (`SV`/`SQ`/Blob `SR`, F-107) läuft daneben wie bisher.
- **`AmisiaDB.softres`:** neue Felder `src = "round"` und `round = {id, key, max, dup, hidden, ends, open,
  none = {[name] = true}}`; `ns.MigrateSoftRes` prüft sie.
- **Einstellungen (Soft-Reserves):** `softres.roundOpen` "SR-Fenster beim Start einer Runde öffnen"
  (alle, an); `softres.roundChat` "Im Chat mit !sr reservieren lassen" (Lootleitung, an).
- **Dateien:** `Amisia/Raid/SoftResRound.lua` (Runde, Nachrichten, `!sr`-Reservieren), `Amisia/UI/SoftResWindow.lua`
  (das Fenster). Bosse und Items aus `Data/DungeonData.lua` (Kern), ohne das Modul Dungeons.
- ARCHITECTURE (Module, Nachrichten, `softres`-Zeile, Einstellungen), DECISIONS (neue D-Nummer: Runde,
  Vertrauen, Liste bleibt die normale Liste) im selben Commit.

## Offene Fragen

1. **Wer darf eine Runde starten?** Vorschlag: Offiziere der Gilde (Offiziersansicht) und Raidleiter/
   Assistent im eigenen Raid, damit es auch mit Randoms im Raid geht.
2. **`!sr [Item]` für Raider ohne Amisia:** reservieren lassen, solange eine Runde offen ist? Vorschlag: ja,
   `!sr [Item]` reserviert, `!sr weg [Item]` nimmt zurück; ohne offene Runde bleibt `!sr [Item]` die
   Frage, wer es reserviert hat.
3. **Vorbelegung:** SRs je Raider 2, "Ein Item mehrfach" aus, "Verdeckt" aus, kein Ende – passt das?
4. **TBC Anniversary / Era:** Dort gibt es keine Bossdaten in Amisia. Vorschlag: Fenster nur mit Suche
   über Umschalt-Klick-Links (oder Runde dort erst gar nicht anbieten)?
5. **Fenster automatisch öffnen:** bei Rundenstart bei allen automatisch (Vorschlag, abschaltbar), oder nur
   eine Chatzeile mit Klick?

## Entscheidungen

- 2026-12-15: Frage 1: "Offiziere + Raidleitung" -> Gildenoffiziere (Offiziersansicht) und Raidleiter/
  Assistent im eigenen Raid starten Runden.
- 2026-12-15: Frage 2: "Ja, mit !sr weg" -> `!sr [Item]` reserviert und `!sr weg [Item]` nimmt zurück,
  solange eine Runde offen ist; sonst bleibt `!sr [Item]` die Frage.
- 2026-12-15: Frage 4: "Nur Forever" -> Runde und Fenster nur auf Forever.
- 2026-12-15: Frage 5: "Automatisch, abschaltbar" -> das Fenster öffnet sich beim Start (im Kampf danach),
  Einstellung `softres.roundOpen`.
- 2026-12-15 (nach 2.146.0): "können wir die sr runde auch schon in der grp starten", "wie macht es [das andere Addon]" (auch in der
  Gruppe) -> Runde auch in einer eigenen Gruppe, Gruppenkanal, beim Umwandeln weiter im Raid; "trash und recipes pro raid" -> links "Trash"
  und "Rezepte" nach Beruf; "sr abbrechen button ... falscher raid" -> "Abbrechen" holt die Liste davor zurück und öffnet das Startfenster.
- 2026-12-15: Frage 3 und die ganze Spec: "Passt, bauen" -> Vorbelegung 2 SRs, mehrfach aus, verdeckt aus, kein Ende.
