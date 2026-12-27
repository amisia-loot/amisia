# Spec: Offiziere löschen Gildenaufträge

Stand: 2026-12-27 · Status: Entwurf (wird "freigegeben", sobald der Nutzer "passt" sagt) ·
Feature: F-384

## Ziel

Ein Offizier kann einen Auftrag, der liegen geblieben oder unsinnig ist, für die ganze Gilde entfernen, ohne auf den
Auftraggeber zu warten. Nutzer, 2026-12-27: "dass wir die Aufträge [...] zur Not selber löschen können", "dann nochmal ein
kleines Fenster aufgeht, bist du dir sicher, dass du es löschen willst".

## Was es tut

- Unter Berufe > Aufträge steht für Offiziere an jedem fremden Auftrag zusätzlich "Löschen", als Wort, kein X.
- Ein Klick öffnet ein kleines Fenster: "Auftrag löschen? 1x Armschiene - Große Zaubermacht von Pentum Premium. Er
  verschwindet bei allen in der Gilde." mit "Löschen" und "Abbrechen".
- Nach "Löschen" ist der Auftrag bei allen weg. Der Auftraggeber liest im Chat: "Vulo hat deinen Gildenauftrag gelöscht:
  1x ...", wenn er offline war, beim nächsten Einloggen.

## Was es ausdrücklich nicht tut

- Kein Löschen durch normale Mitglieder. Den eigenen Auftrag nimmt jeder weiter mit "Zurückziehen" zurück.
- Kein Ändern fremder Aufträge (Anzahl, Notiz, Hersteller), kein "alle löschen".
- Keine Sperre: der Auftraggeber darf denselben Auftrag neu stellen.

## Abläufe

1. Der Offizier klickt "Löschen", bestätigt im Fenster; sein Client entfernt den Auftrag und sagt es der Gilde.
2. Jeder Client prüft über die Gildenliste, dass der Absender Offizier ist, entfernt den Auftrag und merkt sich das Ende.
3. Der Client des Auftraggebers schließt seinen Auftrag, zeigt die Chatzeile und nennt der Gilde den Stand "zu".
4. Ist der Auftraggeber offline: kommt er wieder und nennt den Auftrag als offen, antworten Offiziere, die das Ende
   kennen, ihm mit der Löschung; dann gilt Schritt 3.

## Abnahmekriterien

- Wenn du als Offizier unter Berufe > Aufträge bei einem fremden Auftrag auf "Löschen" klickst, dann öffnet sich ein
  Fenster mit Auftrag und Auftraggeber, und "Abbrechen" ändert nichts (braucht: Gilde).
- Wenn du dort "Löschen" klickst, dann ist der Auftrag bei dir und den anderen weg, und der Auftraggeber sieht im Chat, wer
  ihn gelöscht hat (braucht: Gilde).
- Wenn der Auftraggeber beim Löschen offline war, dann ist der Auftrag nach seinem Einloggen auch bei ihm weg, sobald ein
  Offizier online ist, der die Löschung kennt (braucht: Gilde).
- Wenn du kein Offizier bist, dann steht "Löschen" nirgends (braucht: Gilde).

## Sonderfälle

- **Schon angenommen:** Löschen geht trotzdem, das Fenster nennt den Hersteller ("angenommen von ..."); er liest es auch im Chat.
- **Zwei Offiziere gleichzeitig:** die zweite Löschung trifft auf einen geschlossenen Auftrag und tut nichts.
- **Kampfsperre, Schlachtfeld, Instanz:** die Löschung wartet wie die übrigen Nachrichten (D-12); bei dir ist der
  Auftrag gleich weg.
- **Gildenliste noch nicht lesbar:** die Nachricht wartet wie sonst höchstens 60 s auf die Prüfung, sonst zählt sie nicht.
- **Alte Amisia-Versionen:** übergehen die Nachricht; dort verschwindet der Auftrag, sobald der Auftraggeber "zu" sagt.
- **Offiziersansicht:** es zählt der Rang in der Gilde, nicht die gewählte Ansicht.

## Missbrauch/Vertrauen

- Löschen darf nur, wer laut Gildenliste jedes Empfängers einen Offiziersrang hat (`ns.IsVerifiedOfficer`); Absender ist der
  des Servers. Ein Feld in der Nachricht zählt dafür nie.
- Jede Löschung nennt den Namen des Offiziers beim Auftraggeber, damit nichts still verschwindet.
- Auch das Nachreichen in Schritt 4 zählt nur von einem Offizier.
- Deckel: höchstens 10 Löschungen je Offizier und Minute, darüber verworfen.

## Daten

- **Nachrichtenart `OX`** (Löschung), Offizier -> GUILD nach der Bestätigung, WHISPER beim Nachreichen: Auftraggeber,
  Auftrags-ID, Revision, die der Offizier sah. Eine neuere Fassung desselben Auftrags wird auch gelöscht.
- **`AmisiaDB.orders.gone`** aus F-382 (`{[Auftraggeber] = {[id] = Zeitpunkt}}`, 14 Tage), dazu der Name des Offiziers. Baut
  auf F-382 auf oder bringt den Schlüssel selbst mit, je nachdem, was zuerst gebaut wird.
- Keine neue Einstellung. ARCHITECTURE und eine Entscheidung, die D-164 ergänzt, im selben Commit.

## Offene Fragen

1. **Wer darf löschen?** Vorschlag: alle Offiziersränge, nicht nur der Gildenleiter.
2. **Soll der Auftraggeber lesen, wer gelöscht hat?** Vorschlag: ja.

## Entscheidungen

Der Nutzer im Sprachanruf vom 2026-12-27, noch ohne "passt" zum ganzen Entwurf: Löschen nur mit Rückfrage in einem kleinen
Fenster. Ob ein X oder das Wort "Löschen" ließ er offen; gewählt ist das Wort.
