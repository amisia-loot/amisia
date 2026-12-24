# Spec: Eine Verzauberung als Ziel wählen

Stand: 2026-12-24 · Status: freigegeben 2026-12-24 ·
Feature: F-364

## Ziel

Der Nutzer will Verzauberungen im Ausrüstungsplaner nicht nur sehen, sondern auswählen ("soll ich auch auswählen können"). Gelöst ist es, wenn ein Klick eine
Verzauberung zum Ziel eines Platzes macht, so wie heute ein Item, und man sieht, was dafür noch fehlt.

## Was es tut

- Ein Klick auf eine Zeile der Liste (F-363) macht sie zu "Deine Wahl" für diesen Platz; ein zweiter Klick hebt sie auf. Die Zeile ist markiert, die Wahl steht oben.
- Das Quadrat am Modell zeigt die gewählte Verzauberung: gelber Rand, solange sie fehlt, grün, wenn sie auf dem Item ist.
- Über der Liste steht "Materialien": alle gewählten, noch fehlenden Verzauberungen zusammen, je Reagenz "hast/brauchst" und wer in der Gilde sie kann.
- Die Quelle auf der Karte öffnet das Berufssymbol rechts in der Zeile, der Shift-Klick bleibt der Link.

## Was es ausdrücklich nicht tut

- Es verzaubert nichts, kauft nichts und fragt niemanden an.
- Die Wertung des Planers rechnet die Wahl nicht ein: sie vergleicht Items ohne Verzauberung, sonst wären sie nicht vergleichbar.
- Keine Wahl für eine andere Klasse oder für Gildenmitglieder.

## Abläufe

Quadrat am Platz anklicken, Verzauberung anklicken, "Materialien" ansehen, beim Verzauberer der Gilde machen lassen. Danach wird das Quadrat von selbst grün.

## Abnahmekriterien

- Wenn du in der Liste eine Verzauberung anklickst, dann ist sie als deine Wahl markiert und bleibt es nach `/reload`; ein zweiter Klick hebt sie auf.
- Wenn die gewählte Verzauberung auf dem Item ist, dann ist der Rand des Quadrats grün, vorher gelb.
- Wenn du "Materialien" öffnest, dann stehen dort die Reagenzien aller gewählten, noch fehlenden Verzauberungen zusammengezählt, mit dem, was du hast.

## Sonderfälle

Passt die gewählte Verzauberung nicht zum neu angelegten Item (Zweihänder statt Einhand), bleibt die Wahl gespeichert, wird aber nicht gezeigt und nicht gezählt. Jede
Spezialisierung hat ihre eigene Wahl. Client auf Englisch: gespeichert wird die Nummer, nicht der Name.

## Missbrauch/Vertrauen

Nichts wird gesendet oder empfangen, die Wahl ist nur auf dem eigenen Rechner.

## Daten

`AmisiaDB` je Charakter neben den Item-Wahlen: `ench[<Spezialisierung>][<Platz>] = <Nummer der Verzauberung>`. Keine Nachricht, keine Exportzeile.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-24, Nutzer: "Können wir das auch machen?" Damit gebaut wie vorgeschlagen: Klick wählt, die Karte kommt über das Symbol rechts in der Zeile.
- Liegt die fertige Rolle in der Tasche, zählt sie statt der Reagenzien.
