# Spec: Gildenaufträge kommen an, auch wenn der Auftraggeber offline ist

Stand: 2026-12-27 · Status: freigegeben (Nutzer 2026-12-27) ·
Feature: F-382

## Ziel

Heute erfährt ein Hersteller von einem Auftrag nur, wenn er und der Auftraggeber gleichzeitig online sind. Künftig
reicht es, dass irgendein Gildenmitglied mit Amisia online ist, das den Auftrag kennt. Nutzer, 2026-12-27: "Kann der
Auftrag bestehen bleiben, wenn der Spieler offline ist, damit ich da auch so Benachrichtigungen bekomme".

## Was es tut

- Nach dem Einloggen fragt Amisia wie heute die Gilde nach Aufträgen. Neu: auch andere Mitglieder antworten, und zwar
  mit den Aufträgen, deren Auftraggeber gerade offline ist.
- Diese Aufträge stehen unter Berufe > Aufträge wie jeder andere, mit "offline, zuletzt gehört vor 2 Std., laut Anna".
- Die Zeile nach dem Einloggen ("2 Gildenaufträge kannst du herstellen. [Berufe > Aufträge]") zählt sie mit.
- Ein Auftrag, den einer deiner Charaktere herstellen kann, ist in der Liste leicht grün hinterlegt.
- Kommt der Auftraggeber online, gilt sofort wieder nur sein eigener Stand.

## Was es ausdrücklich nicht tut

- Kein Annehmen, solange der Auftraggeber offline ist (Frage 1): nur sein Client entscheidet, wer zuerst war (D-164).
- Kein Speicher außerhalb des Spiels: ist niemand online, der den Auftrag kennt, kommt er erst später an.
- Eigene Aufträge auf einem anderen eigenen Charakter gibt der Client nicht als eigene weiter.
- Kein neuer Schalter: "Gildenaufträge" aus heißt auch keine Weitergabe.

## Abläufe

1. Anna stellt einen Auftrag und geht offline. Bob war online und kennt ihn.
2. Ben loggt sich ein; sein Client fragt nach 30-60 s die Gilde.
3. Bobs Client wartet zufällig 3-25 s. Hat bis dahin niemand diesen Auftrag in gleicher oder neuerer Fassung genannt, sagt er
   ihn der Gilde; so antwortet meist nur einer, und alle anderen lernen gleich mit.
4. Ben sieht nach etwa zwei Minuten die Zeile im Chat, ein Klick öffnet den Auftrag. "Annehmen" ist grau: "Anna ist offline."
5. Anna kommt online, ihr Client nennt ihre Aufträge; Ben kann annehmen.

## Abnahmekriterien

- Wenn Anna einen Auftrag stellt, offline geht und du dich danach einloggst, während Bob online ist, dann steht der
  Auftrag nach etwa zwei Minuten unter Berufe > Aufträge mit "laut Bob" (braucht: Gilde, drei Spieler mit Amisia).
- Wenn du das Rezept kannst, dann zählt die Zeile nach dem Einloggen ihn mit, und ein Klick öffnet die Seite
  (braucht: Gilde).
- Wenn Anna den Auftrag zurückzieht und offline geht, dann bringt ihn niemand zurück, der das gehört hat (braucht: Gilde).
- Wenn Anna wieder online ist, dann verschwindet "laut Bob", und "Annehmen" geht (braucht: Gilde).

## Sonderfälle

- **Veralteter Auftrag:** Bob hat das Zurückziehen verpasst. Jede Fassung trägt ihre Revision, die höhere gewinnt; wer
  das Ende kennt, merkt es sich 14 Tage und antwortet mit "zu" statt zu schweigen. Kennt es keiner, der online ist, steht der Auftrag da, bis
  Anna online kommt, höchstens 14 Tage nach Annas letzter eigener Nachricht. Weitergeben verlängert diese Frist nie.
- **Inzwischen angenommen:** wie oben; es steht "angenommen von ..." mit der neuesten bekannten Fassung.
- **Kampfsperre, Schlachtfeld, Instanz:** wie die übrigen Nachrichten (D-12): nichts geht hinaus, es wartet.
- **Gilde verlassen:** Aufträge von Namen, die nicht im Roster stehen, werden weder gesendet noch genommen.
- **Alte Amisia-Versionen:** übergehen die neue Nachricht.
- **`/reload`:** keine neue Zeile im Chat.

## Missbrauch/Vertrauen

- Ein Mitglied könnte einen Auftrag im Namen eines anderen erfinden. Darum steht "laut <Name>" dabei (der Absender des
  Servers). Gold, Handel und Post berührt Amisia nie, und annehmen geht erst, wenn der Auftraggeber online ist; seine eigene
  Liste entscheidet dann.
- Weitergegebenes überschreibt nie, was der Auftraggeber selbst in gleicher oder neuerer Fassung gesagt hat, nie eigene Aufträge und
  gilt nur, solange der Auftraggeber laut Roster offline ist.
- Eine hohe erfundene Revision hält nur, bis der Auftraggeber selbst spricht: sein Stand gilt dann immer.
- Deckel: dieselben Feldprüfungen wie `OA`, 5 je Auftraggeber, 20 von einem Mitglied, 100 insgesamt, je Antwort höchstens 20 Aufträge (die
  jüngsten), je Mitglied höchstens eine Antwortrunde in der Minute (viele Einloggende bekommen so trotzdem alle Antwort).

## Daten

- **Nachrichtenart `OR`** (order relay), Mitglied -> GUILD, 3-25 s nach einem fremden `OQ` (low): Auftraggeber, dann die
  Felder von `OA`, dazu die Sekunden seit der letzten eigenen Nachricht des Auftraggebers. Ein Auftrag je Nachricht.
- **`AmisiaDB.orders`:** weitergegebene Aufträge bekommen `via` (von wem) und als `seen` den Zeitpunkt, zu dem der
  Auftraggeber es zuletzt selbst sagte; neu `gone = {[Auftraggeber] = {[id] = Zeitpunkt}}`, 14 Tage, höchstens 100.
- Keine neue Einstellung. ARCHITECTURE (Nachrichtenarten, `AmisiaDB`) und eine Entscheidung, die D-164 ergänzt, im selben
  Commit.

## Offene Fragen

1. **Annehmen, während der Auftraggeber offline ist?** Vorschlag: vorerst nein. Später möglich: "Vormerken", dein Client nimmt
   an, sobald ihr beide online seid.
2. **Eine Chatzeile je weitergegebenem Auftrag oder nur die Sammelzeile nach dem Einloggen?** Vorschlag: nur die
   Sammelzeile, damit der Chat beim Einloggen ruhig bleibt.

## Entscheidungen

2026-12-27, Nutzer im Sprachanruf: "Ja" zum Plan mit beiden Vorschlägen, und "hervorzuheben, ein bisschen wäre nicht schlecht" zu
den Aufträgen, die man selbst herstellen kann. Beim Bau kam dazu: die Sammelzeile kommt nach 110 statt 90 Sekunden und einmal
noch, wenn danach weitere Aufträge eintreffen.
