# Spec: Berufe als eigenes Modul "Amisia: Berufe" (F-370)

**Status:** freigegeben mit dem Auftrag des Nutzers vom 2026-12-25 (Sprachanruf), gebaut. **Ändert:** D-158 (Berufe immer im Kern). **Entscheidung:** D-281.

## Ziel
Der Reiter Berufe mit allem, was dazugehört, steht im Ordner `Amisia_Professions/` und lässt sich je Charakter an- und abschalten wie die anderen Module.

## Was es tut
- **Zieht um:** `Gear/Professions`, `ProfRoute`, `ProfStatus`, `ProfTrainers`, `ProfCooldowns`, `ProfBound`, `ProfFavor`, `ProfNeeds`, `Crafters`, `GuildOrders`, `AhPrices`,
  `MageScrolls`, die Fenster `UI/MerchantList` und `UI/AuctionList`, die Seiten Berufe und Schriftrollen, die Daten `ProfessionData` und `MageScrollData` und die Texte nur
  dieser Dateien (`Locales/enUS_professions.lua`). Die Pfade im Ordner bleiben.
- **Bleibt im Kern:** `Gear/ProfBase.lua` legt `ns.Prof` an: Namen, Symbole und Fertigkeitslinien, Berufe aus Gildennotizen, die eigenen Berufe mit Rang, die Worte des Spiels für
  Zauber und Items, dazu `ns.SkillLines`, `ns.BankTabs`, `ns.IsBanker`, `ns.AgeText`. Mitgliederliste, Spieler-Tooltip, Charaktere, Quests und Verzauberungen brauchen das auch ohne
  das Modul. Das Modul hängt seine Funktionen an dieselbe Tabelle.

## Was es ausdrücklich nicht tut
Keine neue Funktion, keine neue Nachricht, kein neuer gespeicherter Schlüssel. Raid und Gilde bleiben im Kern.

## Abläufe
1. Update: das Modul ist an, der Spieler merkt nichts.
2. Einstellungen > Allgemein > Module > Berufe aus, neu laden: der Reiter fehlt, alles andere läuft.
3. Wieder an, neu laden: Rezepte, Einkaufsliste und Hersteller sind wieder da.

## Abnahmekriterien
Die Prüfungen von F-370 in `docs/FEATURES.md`; `tests/test_without_professions.lua`; die Berufs-Tests laufen unverändert; `tools/modules.py` meldet nichts.

## Sonderfälle
- Ohne das Modul: die Seite Charaktere sagt bei den Abklingzeiten, dass sie das Modul Berufe brauchen; Verzauberungen zeigen Namen und Beruf, aber keine Reagenzien.
- Ein Amisia von vor 2.170.0 nennt im Versionsruf kein `p`, hatte die Berufe aber im Kern: es zählt als "vorhanden".
- TBC und Classic Era: das Modul lädt dort nicht, wie bisher die Berufe.

## Missbrauch/Vertrauen
Unverändert: dieselben Nachrichten mit denselben Prüfungen. Ausgeschaltet sendet und empfängt der Client nichts davon.

## Daten
`AmisiaDB.prof`, `crafters`, `orders`, `trainers` unverändert, sie bleiben auch bei ausgeschaltetem Modul liegen. Versionsruf Feld `m`: Buchstabe `p`.

## Offene Fragen
Keine.

## Entscheidungen
- **An ab Werk** (2026-12-25, nicht gefragt, dem Nutzer gesagt): die Berufe waren bei jedem da; mit `DefaultState: disabled` wäre der Reiter nach dem Update überall verschwunden, und der
  Gilde fehlten die Hersteller derer, die es nicht merken.
- **Braucht nur den Kern**; Ausrüstung, Dungeons & Raids und Charaktere nutzen es, wenn es da ist.
