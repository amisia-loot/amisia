# Spec: Modul "Auras": eigene Anzeigen für Zauber

Stand: 2026-12-28 · Status: freigegeben (der Nutzer hat den Bau direkt beauftragt) ·
Feature: F-393

## Ziel

Der Spieler baut sich in Amisia eigene Anzeigen: ein Symbol oder einen Balken für einen Stärkungszauber, einen Schwächungszauber oder eine Abklingzeit, und legt sie dorthin, wo er sie sehen will.
Nutzer, 2026-12-28: "noch 'n Modul dazu machen, 'n eigenes [...] dass man an und ausmachen kannst", "nicht so groß. Man sollte halt Auren erstellen können und auf 'ne Position machen können",
"Auras", "richtig lightweight performancemäßig gut", "viele Einstellmöglichkeiten von Größe, Style, Schriftart. Schatten". Gelöst ist es, wenn eine Anzeige in unter einer Minute steht und im Bosskampf stimmt.

## Was es tut

- **Eigenes Modul** `Amisia_Auras` (Ordner, TOC, Einstellungen > Module), nur WoW Forever, braucht nur den Kern, ab Werk aus. Eigener Reiter "Auras" mit einer Seite.
- **Neue Aura:** Art wählen (Stärkungszauber, Schwächungszauber, Abklingzeit), dann den Zauber: aus einer Liste (was gerade wirkt, das eigene Zauberbuch, alle Klassenzauber), per Name oder per Zauber-ID.
  Alle Ränge eines Zaubers zählen mit.
- **Einstellen:** auf wem (ich, Begleiter, Ziel), wann zu sehen (wirkt / fehlt / immer; bei Abklingzeiten bereit / läuft / immer), nur eigene, Symbol oder Balken, Größe, Breite, im Kampf / außerhalb / immer,
  für diesen Charakter / die Klasse / alle, an oder aus.
- **Aussehen:** Deckkraft, Zuschnitt des Symbols, Uhr, Rahmen und Leuchten mit Farbe (ruhig oder pulsierend), beim Balken Art, Farbe, Hintergrund, Seite des Symbols und Richtung; "immer" zeigt das Symbol blass, solange der Zauber weg ist.
- **Text:** Restzeit und ihr Ort, Stapel, Name, Schriftart, Größe, Farbe, Umriss, Schatten. "Aussehen für alle übernehmen" gibt alles den anderen Auren weiter.
- **Wenig Last:** siehe D-300 (ein Behälter je Einheit, kein OnUpdate, Ereignisse nur bei Bedarf).
- **Position:** "Verschieben" zeigt alle Auren als Muster, ziehen mit der Maus; fein mit den Feldern X und Y. Rechtsklick auf ein Muster beendet das Verschieben, ein Kampf auch.
- Kopieren, Löschen mit Rückfrage. `/amisia auras` öffnet die Seite, `/amisia auras verschieben` schaltet das Verschieben um.

## Was es ausdrücklich nicht tut

- Keine Gruppen, eigene Animationen, eigener Lua-Code, Bedingungen, Töne, Import und Export. Das macht große Auren-Addons groß (und unsicher).
- Keine Schwächungszauber auf einem selbst nach Zauber: das Spiel erlaubt Addons diesen Filter nicht. Ebenso keine Stärkungszauber eines Gegners.
- Keine Gegenstände, Schmuckstücke, Lebens- oder Manabalken, keine Auren anderer Gruppenmitglieder.
- Nichts geht an andere Spieler.

## Abläufe

1. Einstellungen > Module > Auras an, neu laden. Reiter Auras, "Neue Aura", "Schwächungszauber auf dem Ziel".
2. Zauber suchen und anklicken. Die Aura steht in der Liste, rechts ihre Einstellungen, in der Bildschirmmitte ihr Muster.
3. "Verschieben", das Muster ziehen, "Verschieben" aus.

## Abnahmekriterien

- Wenn du Auras unter Einstellungen > Module anschaltest und neu lädst, dann gibt es den Reiter Auras; ausgeschaltet gibt es ihn nicht.
- Wenn du eine Aura für einen eigenen Stärkungszauber anlegst und ihn wirkst, dann erscheint das Symbol mit Restzeit, auch wenn du es im Kampf tust.
- Wenn du eine Aura "fehlt" für einen Stärkungszauber anlegst, dann siehst du sie nur, solange er nicht auf dir ist, auch im Kampf.
- Wenn du einen Schwächungszauber auf dem Ziel verfolgst und im Kampf das Ziel wechselst, dann zeigt die Aura den Stand des neuen Ziels.
- Wenn du eine Abklingzeit "bereit" verfolgst, dann verschwindet das Symbol beim Wirken und kommt wieder, sobald der Zauber bereit ist.
- Wenn du eine Aura verschiebst und neu lädst, dann steht sie am selben Ort.

## Sonderfälle

- **Kampf und Bosskampf:** Auren und Abklingzeiten sind dann geheim. Das Spiel zeichnet sie selbst (`AuraContainer`, `SetCooldownFromDurationObject`); Amisia liest und vergleicht nichts. Einstellungen, die eine
  laufende Anzeige ändern, warten bis nach dem Kampf; die Seite sagt das.
- **Login im Kampf:** die Anzeigen entstehen beim Laden, das erlaubt das Spiel.
- **"Fehlt" ohne Lesen:** der unsichtbare Behälter des Spiels wird breiter, sobald der Zauber da ist, und schiebt das Symbol aus seinem Ausschnitt.
- **Ziel:** ohne Ziel, bei einem toten Ziel oder dem falschen Lager (Schwächungszauber: Feind, Stärkungszauber: Freund) ist nichts zu sehen, auch kein "fehlt".
- **Zauber nicht im Zauberbuch** (anderer Charakter, verlernt): die Abklingzeit bleibt weg.
- Client ohne die Bausteine: die Seite sagt, dass es hier nicht geht, kein Fehler.

## Missbrauch/Vertrauen

Nichts kommt von anderen Spielern und nichts geht hinaus. Gespeicherte Werte werden beim Laden geprüft und begrenzt (höchstens 60 Auren).

## Daten

- `AmisiaDB.auras = { v = 1, next, list = { { id, kind, spell, unit, show, mine, look, size, width, x, y, fight, who, owner, off, st } } }`; `st` hält nur, was vom üblichen Aussehen abweicht.
- `Amisia_Auras/Data/AuraData.lua` (`tools/build_auras.py`): die Ränge der Klassenzauber und ob sie Freund oder Feind treffen, nur aus den Tabellen des Clients.
- Keine Nachricht, keine Einstellung, keine Exportzeile. Die Versionsmeldung nennt das Modul mit `a`.

## Offene Fragen

1. Ab Werk an oder aus? Vorschlag: aus, wie die anderen Zusatzmodule (D-158).

## Entscheidungen

- 2026-12-28: Frage 1: am Telefon verstand die Spracherkennung "das soll standardmäßig auch sein"; gelesen als "aus sein", bis der Nutzer etwas anderes sagt.
- 2026-12-28: Name: "Auras".
- 2026-12-28: viele Einstellungen fürs Aussehen und wenig Last ("viel wie [das Vorbild], aber nicht so groß").
