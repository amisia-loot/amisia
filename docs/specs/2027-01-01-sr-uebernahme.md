# Spec: SR-Runde übernehmen, wenn die Lootleitung weg ist

Stand: 2027-01-01 · Status: freigegeben (2027-01-01) ·
Feature: F-428

Ergänzt `2026-12-16-sr-uebergabe.md` (F-317). Die Übergabe dort bleibt, wie sie ist.

## Ziel

Fliegt der Leiter einer SR-Runde raus oder verlässt er die Gruppe, war die Runde bisher verloren: bis zu 8 Minuten ließ sich keine neue
starten, und die neue begann leer. Gelöst, wenn ein anderer sie mit allen Reservierungen weiterführt und niemand neu reserviert.

## Was es tut

- **Knopf "Runde übernehmen"** im SR-Fenster, nur solange der Leiter offline oder nicht mehr in der Gruppe ist, und nur bei
  Offizieren, dem Raidleiter und dem Plündermeister. Eine Rückfrage nennt Grund, Raid und Zahl der Reservierungen.
- **Chatzeile** bei denselben, einmal je Runde, wenn er 20 s weg ist und die Runde offen ist.
- **Raidchat** vom Neuen wie bei der Übergabe: "SR-Runde jetzt bei <Neu>: ...".
- **Der Alte** gibt seine Runde auf, sobald er zurück ist und den Neuen hört: "SR-Runde: <Neu> hat sie übernommen, während du weg warst."
- **Verdeckte Runde:** keine Übernahme (nur ihr Leiter kennt die Einträge); ist er offline, sperrt sie keine neue Runde mehr.

## Was es ausdrücklich nicht tut

- Keine Übernahme, solange der Leiter da ist: dann gilt allein die Übergabe mit seinem Angebot.
- Nichts von selbst: ohne Klick bleibt alles, wie es war.
- Wer "nichts" reservieren wollte, geht nicht mit: das weiß nur der alte Leiter. Diese Raider stehen wieder als offen da.

## Abläufe

1. Vulo führt die Runde und verliert die Verbindung. Kim (Offizier) sieht den Knopf, klickt und bestätigt.
2. Kims Client fragt die Gruppe (`SU w`) und wartet 3 s. Ist Vulo doch da, hat schon jemand übernommen oder klickte zugleich einer,
   dessen Name im Alphabet vor ihm steht, bricht er ab.
3. Sonst führt Kim die Runde unter einer neuen, höheren Nummer, mit den Einträgen, die sein Client von Vulo gehört hat. Vor jedem Stand
   (`SS`) sagt er höchstens alle 50 s, welche Runden er fortführt (`SU t`).
4. Die Raider folgen der höheren Nummer, auch mit älterem Amisia, und fragen wie bei jeder Runde nach dem ganzen Stand.
5. Vulo kommt zurück, sein Client sagt seine gespeicherte Runde an. Kim antwortet mit `SU t`, Vulo gibt auf und folgt Kim. Hat Kim sie
   schon beendet, antwortet er `SU x`, und Vulos Runde geht nicht wieder auf.

## Abnahmekriterien

- Wenn der Leiter einer SR-Runde offline geht, dann steht bei einem Offizier im SR-Fenster "Runde übernehmen". (braucht: Raid)
- Wenn der Offizier klickt und bestätigt, dann führt er nach etwa 3 s die Runde, und alle Reservierungen stehen noch da. (braucht: Raid)
- Wenn der alte Leiter zurückkommt, dann sagt sein Chat, wer übernommen hat, und er reserviert wie jeder Raider. (braucht: Raid)
- Wenn der Leiter da ist, dann gibt es den Knopf nirgends, und "Übergeben..." geht wie bisher. (braucht: Raid)

## Sonderfälle

- **Bosskampf:** keine Übernahme, solange die Nachrichten gesperrt sind.
- **Kurz weg:** Meldet sich der Leiter in den 3 s, behält er die Runde.
- **Woanders beendet:** Ist er 90 s wieder in der Gruppe und sagt keine Runde an, lässt sich nichts mehr übernehmen.
- **Absturz ohne Speichern:** Ist er danach online, ohne dass jemand übernahm, führt die Runde niemand (wie bisher, nach 8 Minuten weg).
- **Offizier ohne Assistent:** Raider außerhalb der Gilde nehmen ihn nicht an; sein Chat sagt es.
- **Beide weg, der Erste kommt zuerst zurück:** Die Raider bleiben bis zu 8 Minuten bei der Runde des Zweiten; ein Offizier kann sie übernehmen.
- **Zwei übernehmen, ohne sich zu hören:** Die höhere Nummer gilt, der andere gibt auf. Was in diesen Sekunden bei ihm landete, fehlt.
- **Der Neue fällt auch aus:** Der Nächste übernimmt; er nennt alle Runden davor (höchstens 8).
- **Unvollständiger Stand:** Die Rückfrage sagt, wie viele von wie vielen Reservierungen angekommen sind.
- **`/reload` dessen, der übernehmen könnte:** Er hat die Runde nicht mehr im Speicher; ein anderer kann.
- **Alter Leiter mit älterem Amisia:** Er gibt nicht auf, aber die Raider folgen der höheren Nummer.

## Missbrauch/Vertrauen

- `SU` zählt nur von dem, der eine Runde führen dürfte (`mayHost`: Leiter, Assistent, Plündermeister oder Offizier der eigenen Gilde).
- Ein Leiter gibt nur für eine höhere Nummer auf, die seine eigene Runde nennt, und nur, wenn er seit ihrem Start weg war
  (Neustart, `/reload` oder aus der Gruppe).
- Eine gefälschte "beendet"-Meldung (`SU x`) lässt die Raider eine laufende Runde übersehen. Das kann nur, wer selbst eine Runde führen dürfte.
- Zeigt die Gruppenliste den Leiter fälschlich als offline und geht auch seine Antwort verloren, bleiben zwei Leiter: Die Raider folgen der höheren
  Nummer, und der alte liest, dass es eine neuere Runde gibt.
- Das Angebot prüft der Client des Übernehmenden an der Gruppe, wie das Spiel sie zeigt; ein unlesbarer Wert gilt als "da".

## Daten

- Neue Nachricht `SU` (Steuerung, RAID oder PARTY): `<Runde> w`, `<neue Runde> t|x <übernommene Runden> <Leiter|-> <Zahl der Übergaben>`. Eigene Art, weil ältere Clients
  ein weiteres Feld in `SS` ablehnen.
- Neuer Schlüssel `srTook`: die übernommenen Runden, höchstens 8, je zwölf Stunden; neues Feld `softres.began`: Start der ersten Runde.

## Offene Fragen

Nichts.

## Entscheidungen

- 2027-01-01: "Mach 1 und 2, aber check, dass nix kaputt geht" -> Übernahme bauen.
- 2027-01-01: "will ich das trotzdem auch noch so lassen, wie es bei uns ist. Nur das noch dazu machen, falls passiert, dass irgendwie offline
  ist und gesperrt ist" -> die Übergabe bleibt unverändert, der Knopf kommt nur, wenn der Leiter weg ist.
