# Spec: Auras voll einstellbar: neue Auslöser, Aurenreihen, viel mehr Aussehen

Stand: 2026-12-29 · Status: freigegeben (der Nutzer hat den Bau direkt beauftragt) ·
Feature: F-405, F-406 (Aussehen, Text, Ton), F-407 (Laden, Platz, Bedienen)

## Ziel

Auras soll fast alles können, was ein großes Auren-Addon kann, und dabei klein bleiben. Nutzer, 2026-12-29 (Sprachanruf): "noch mehr Funktionen", "mehr Einstellmöglichkeiten, viel mehr, fast alles",
"trotzdem noch relativ lightweight und optimiert", "jede Schalter, jeden Hebel, jede Funktion", "guck, was am besten für uns ist", "so gut personalisieren wie nur möglich".
Grundlage: eine Bestandsaufnahme eines großen Auren-Addons (66 Auslöser, 39 Ladebedingungen, 436 Einstellungen) und Blizzards Quellen für Build 1.60.1.71619.

## Was es tut

- **Neue Auslöser:** Leben und Ressource (ich, Begleiter, Ziel, Fokus; auch "nur unter X %"), Combopunkte, Schwungtimer, globale Abklingzeit, Totem, Zauber-Zustand (einsetzbar, leuchtet auf, außer Reichweite,
  zu wenig Mana, läuft), Zustand (im Kampf, getarnt, beritten, ausgeruht, in Bewegung, Autoangriff, automatischer Schuss, Aggro, kein Begleiter, PvP, Haltbarkeit, volle Taschen, immer).
- **Aurenreihe:** viele Auren auf einmal in einer Reihe oder einem Gitter, die auch im Kampf zusammenrückt: alle, eigene, kurze, entfernbare, vom Boss, Kontrolle, wichtige, große Schutzzauber, raubbare; mit oder ohne bestimmte Zauber, sortiert, begrenzt.
- **Mehr an den alten Auslösern:** Abklingzeit mit Aufladungen, globaler Abklingzeit, "nur wenn einsetzbar", Farbe außer Reichweite und ohne Mana; Gegenstand "nur unter Anzahl"; Leuchten ab X Stapeln; Rahmen in der Farbe der Zauberart; Tooltip und Entfernen per Rechtsklick.
- **Aussehen:** eigenes Symbol oder Bild, rund, gedreht, gespiegelt, leuchtend gemischt; Ablaufuhr mit Farbe, Richtung und Kante; Rahmenabstand und -deckkraft; drei Arten Leuchten mit Größe; Dauerbewegung (pulsieren, schweben, wackeln, blinken, drehen);
  Einblenden auch gleitend und drehend; Balken mit Verlauf, Funke, Teilstrichen, Füllrichtung und Hintergrundfarbe.
- **Text:** Zeit als "2m", "1:31" oder Sekunden, Nachkommastellen, erst in den letzten Sekunden; eigene Farbe für Name und Zahl; ein zusätzlicher freier Text; Text als Form für jede Aura.
- **Aktionen:** Tonkanal, Ton bei mehr Stapeln, Vorlesen.
- **Laden:** Stufe von/bis, Zone, gelernter Zauber, beritten, lebendig, Ziel, Haltung oder Gestalt, getarnt, nur bei einem Boss.
- **Platz:** am Bildschirm, an der Maus, am Namensschild des Ziels, am Spieler- oder Zielrahmen oder an einem gewählten Rahmen; Einrasten beim Ziehen.
- **Gruppen:** von der Mitte aus, mehrere Zeilen, Größe und Deckkraft für alle, eigener Bezugspunkt.
- **Bedienen:** fertige Anzeigen zum Anklicken, Aussehen kopieren und einfügen, Rückgängig (20 Schritte).

## Was es ausdrücklich nicht tut

- Kein eigener Code, kein Einlesen fremder Auren-Texte, keine Chatansagen, keine 3D-Modelle oder Filmstreifen, keine Auren je Gruppenmitglied, keine Schriften und Töne anderer Addons (keine fremden Bibliotheken).
- Nichts, was einen geheimen Wert vergleichen müsste: kein Ton bei "unter 20 % Leben", keine Bedingung "wenn der Zauber noch 3 s läuft" für das ganze Symbol, keine einzelnen Schwächungszauber auf einem selbst.

## Abläufe

1. "Neue Aura" zeigt die Arten nach Themen; "Fertige Anzeigen ..." legt eine eingestellte Aura an.
2. Rechts stehen je Reiter nur die Einstellungen, die zur gewählten Aura passen.
3. Rechtsklick auf eine Zeile: Aussehen kopieren, auf eine andere einfügen. "Rückgängig" nimmt die letzte Änderung zurück.

## Abnahmekriterien

- Wenn du "Leben und Ressource" anlegst und Schaden bekommst, dann läuft der Balken mit, auch im Kampf.
- Wenn du dort "Ziel" und "nur unter 20 %" einstellst, dann erscheint die Anzeige im Kampf erst, wenn das Ziel darunter fällt.
- Wenn du eine Aurenreihe "Schwächungszauber, Ziel, eigene" anlegst, dann stehen deine Schwächungszauber nebeneinander und rücken im Kampf auf, wenn einer endet.
- Wenn du als Schurke oder Katze Combopunkte aufbaust, dann füllt sich je Punkt ein Feld.
- Wenn du mit der Waffe zuschlägst, dann läuft der Schwungtimer bis zum nächsten Schlag.
- Wenn du bei einer Abklingzeit "Farbe außer Reichweite" einschaltest und dich vom Ziel entfernst, dann wird das Symbol rot.
- Wenn du als Bezugspunkt "Namensschild des Ziels" wählst, dann steht die Aura am Namensschild und wechselt mit dem Ziel.
- Wenn du unter "Laden" eine Zone einträgst, dann ist die Aura nur dort geladen.
- Wenn du "Rückgängig" anklickst, dann ist die letzte Änderung weg.

## Sonderfälle

- **Kampf:** Leben, Ressourcen, Totems, Aufladungen gehen ungelesen in Balken, Text und Deckkraft. Umgestellte Anzeigen von Auren gelten nach dem Kampf, alle anderen sofort.
- **Fehlt ein Baustein im Client,** bleibt die Anzeige weg oder nimmt die alte Form, ohne Fehler.
- **Kein Namensschild** des Ziels: Die Aura ist nicht zu sehen.

## Missbrauch/Vertrauen

Eingefügter Text ist unvertraut: jedes neue Feld geht durch dieselbe Prüfung. Bilder nur aus `Interface\`, Rahmennamen nur als Bezugspunkt, Zahlen begrenzt, höchstens 100 Auren.

## Daten

`AmisiaDB.auras`: neue Arten und Felder je Aura und Gruppe, neue Schlüssel in `st` (Tabelle in `docs/ARCHITECTURE.md`), `snap` (Einrasten). Alte Auren bleiben, wie sie sind.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-29: Auswahl wie oben (D-309); übernommen wurde nur, welche Funktionen es gibt, kein Code und keine Daten.
