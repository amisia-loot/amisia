# Spec: Fehlende Materialien am Händler und "Gebraucht für" im Tooltip

Stand: 2026-12-24 · Status: freigegeben ("Mach erst Punkt 3") ·
Feature: F-368

## Ziel

Wer herstellt, soll am Händler nichts vergessen und beim Verkaufen nichts weggeben, was er noch braucht. Gelöst ist es, wenn das Händlerfenster von
selbst zeigt, was von der eigenen Herstellliste hier zu haben ist, und jedes Material im Tooltip sagt, wofür es gebraucht wird.

## Was es tut

- **Fenster "Fehlt dir noch"** rechts neben dem Händler, nur wenn er etwas verkauft, das fehlt: je Zeile Symbol, Name, wie viel fehlt, wofür, und der
  Knopf mit der Menge, die er kauft. Unten "Alles kaufen" mit dem Preis. Ab 1 Gold fragt Amisia nach.
- **Tooltip** an jedem Item, das gebraucht wird: "Du brauchst 24, hast 6" und darunter wofür: Herstellliste, Route, Gildenauftrag; dazu Kisten und
  Handwerksaufträge, die man bei sich hat und die das Item füllt.
- Zwei Schalter in den Einstellungen, Berufe, beide an: "Fehlende Materialien am Händler", "Wofür du ein Item brauchst im Tooltip".

## Was es ausdrücklich nicht tut

- Es kauft nie von selbst, nur auf Klick, und nie gegen Marken, Ruf-Währung oder Items: solche Zeilen haben keinen Knopf.
- Es zählt nicht die ganze Route, nur den nächsten Schritt: der Plan kann sich ändern, und Material für 200 Punkte im Voraus ist teuer.
- Keine Preise des Auktionshauses (Beschluss vom 2026-11-06), keine Materialien von Verzauberungs-Zielen (F-364: die Zielseite zeigt sie).
- Keine Zwischenprodukte auflösen: die Liste nennt, was das Rezept braucht (Stoffballen), wie die Herstellliste auch.

## Abläufe

1. Der Spieler merkt Rezepte auf der Herstellliste vor, nimmt einen Gildenauftrag an oder öffnet die Route.
2. Er spricht einen Händler an. Verkauft der etwas Fehlendes, steht das Fenster daneben. Ein Klick auf "12 kaufen" kauft 12.
3. Die Menge sinkt, sobald die Ware in der Tasche liegt; ist alles da, geht das Fenster zu.

## Abnahmekriterien

- Wenn du ein Rezept mit Faden, Phiole oder Flussmittel auf die Herstellliste setzt und den passenden Händler ansprichst, dann steht rechts daneben
  "Fehlt dir noch" mit der richtigen Menge.
- Wenn du auf den Knopf einer Zeile klickst, dann liegt genau diese Menge in der Tasche, bei Ware im Fünferpack auf volle Packungen aufgerundet.
- Wenn ein Kauf mehr als 1 Gold kostet, dann fragt Amisia erst; gehst du vom Händler weg, geht die Frage zu.
- Wenn du ein Rezept der Herstellliste herstellst, dann zählt seine Zeile herunter und verschwindet nach dem letzten.
- Wenn du mit der Maus auf ein Material der Liste gehst, dann steht im Tooltip, wie viel du brauchst, hast und wofür.
- Wenn du beide Schalter ausmachst, dann bleiben Fenster und Zeile weg.

## Sonderfälle

- **Kampf:** kein Datenaufbau im Kampf (D-28); das Fenster hat keine geschützten Knöpfe.
- **Packungen:** der Client zählt bei Ware im Pack je nach Version Stück oder Packungen. Amisia kauft sie deshalb Packung für Packung ohne Mengenangabe.
- **Begrenzter Vorrat, zu wenig Gold:** es kauft, was geht; der Knopf nennt genau diese Menge, ohne Gold ist er grau.
- **Unterwegs:** was gekauft und noch nicht angekommen ist, zählt als vorhanden, auch beim nächsten Händler. Sagt das Spiel, warum es nicht geht (Taschen
  voll, kein Gold), oder ändert sich 20 Sekunden nichts, gibt Amisia es auf, und die Zeile kommt zurück.
- **Ein Klick** kauft genau, was der Knopf nennt, höchstens 40 Käufe im Abstand von 0,2 Sekunden. Kostet es inzwischen mehr, kauft er nichts und zeigt den
  neuen Stand; ändert sich der Platz mittendrin, geht der Händler oder das Fenster zu,
  geht der Schalter aus oder fehlt das Item nicht mehr, hört er auf.
- **Nachfrage ab 1 Gold**, auch für eine einzelne Zeile. Die Antwort gilt nur bei dem Händler, bei dem gefragt wurde; mit ihm geht auch die Frage zu.
- **Hergestellt:** jede Herstellung zählt die Herstellliste herunter (zuerst einen angenommenen Auftrag dafür, auch wenn der Kunde das
  Material stellt; das bleibt über `/reload`). Eigene Aufträge zählen, solange sie offen sind:
  danach kann das Material schon übergeben sein.
- **Zwei Plätze mit demselben Item:** der billigere für Gold.
- **Route:** zählt, sobald sie in dieser Sitzung offen war; nach einem neuen Rang rechnet sie nur die Mengen des alten Plans neu.
- **Client auf Englisch, leere Liste, TBC und Era:** Texte übersetzt; ohne Bedarf kein Fenster; Berufe gibt es nur in Forever.

## Missbrauch/Vertrauen

Gildenaufträge kommen von anderen: gezählt werden nur Aufträge, die der Spieler selbst angenommen hat und bei denen der Hersteller das Material stellt,
und eigene, für die man es mitbringt. Fremde können also keinen Einkauf auslösen. Gekauft wird nur auf Klick, der Preis steht vorher da.

## Daten

Einstellungen `prof.vendorList` und `prof.needTooltip`. Gespeichert: `prof.lists[<Charakter>].made`, was für angenommene Aufträge schon hergestellt ist
(weg, sobald der Auftrag nicht mehr der eigene ist, spätestens nach 30 Tagen). Keine Nachrichten.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-24: Paket 3 des Vergleichs der Berufe: "Mach erst Punkt 3." -> gebaut wie oben.
