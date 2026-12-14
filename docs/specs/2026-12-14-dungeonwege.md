# Spec: Weg, Bosse und Durchgänge auf den Dungeon- und Raidkarten

Stand: 2026-12-14 · Status: freigegeben (Nutzer 2026-12-14: "Bosse und Weg (1+2)") ·
Feature: F-308 · Entscheidung: D-232

## Ziel

Auf den Karten der neuen Raids und einiger neuer Dungeons fehlen Bosse und Eingang, und keine Karte sagt, wo es langgeht. Gelöst ist es, wenn
jede Karte ihre Bosse zeigt und eine Linie vom Eingang zum nächsten Boss führt, auch über mehrere Ebenen.

## Was es tut

- **Bosse und Eingänge:** Tiefengrabhügel, Hyjalgipfel, Ruinen von Lordaeron, Terrasse des Formers, Hallen der Thane und die Lücken der alten
  Dungeons. Der Tooltip sagt, woher der Ort kommt: in Forever gesehen, nach Berichten anderer Spieler, nur ungefähr, Classic-Daten.
- **Weg:** eine blasse Linie über die ganze Karte in der üblichen Reihenfolge, das Stück zum nächsten Boss in Gold mit Pfeilen. Ist der Boss tot,
  rückt das Gold weiter. Es beginnt beim letzten toten Boss davor oder am Eingang und führt am Stück bis zum nächsten der Bossliste, auch
  wenn der übliche Weg an einem noch lebenden Boss vorbeikommt.
- **Durchgänge:** eine Tür, wo es auf eine andere Ebene geht. Ein Klick öffnet die Ebene an der Stelle, an der man herauskommt.
  Steht der nächste Boss auf einer anderen Ebene, leuchtet die Tür dorthin golden.
- **Ebenen ohne Bild:** Schattenseite von Dalaran, Unterholz, Wurzelspitze und Traumgebundene Spitze am Hyjal zeigen Bosse und Weg auf dunklem Grund.
- **Einstellung** `dungeonmap.way` "Weg auf der Karte": ganzer Weg (Vorgabe), nur zum nächsten Boss, aus.
- **Fehler behoben:** In den Schwarzfelstiefen und in Düsterbruch standen die Bosse am Platz ihres Nachbarn.

## Was es ausdrücklich nicht tut

- Keine Wegsuche vom eigenen Standort aus, keine Trashgruppen, keine Laufwege von Gegnern, keine Planung von Pulls.
- Keine Kartenbilder anderer Addons.
- Kein Weg, wo die Quelle keinen prüfbaren Platz in der Welt hat (Burg Schattenfang, Teile von Gnomeregan und anderen).

## Abläufe

1. Karte öffnen (Seite Dungeons oder Raids, Teil Karte, oder die kleine Karte): Der Weg liegt unter den Bossen, das goldene Stück führt zum nächsten.
2. Ein Boss stirbt: Das Gold springt auf das Stück zum nächsten.
3. Klick auf eine Tür: Die andere Ebene geht auf, im selben Zoom. "Folgen" endet dabei wie beim Pfeil für die Ebenen.

## Abnahmekriterien

- Wenn du die Karte der Tiefengrabhügel öffnest, dann stehen dort Eingang, acht Bosse und eine Linie (braucht: nichts).
- Wenn ein Boss tot ist, dann führt das goldene Stück zum nächsten (braucht: Gruppe in der Instanz).
- Wenn du am Hyjalgipfel auf eine Tür klickst, dann öffnet sich das Unterholz oder die Wurzelspitze ohne Bild, mit Weg (braucht: nichts).

## Sonderfälle

- Client mit eigener Kartengrafik (uiMap): wie bisher, ohne Weg. Client ohne `CreateLine`: kein Weg, sonst alles.
- Kein nächster Boss (alle tot, keine Reihenfolge): alles blass. Kein Weg zum nächsten Boss in den Daten: ebenso.
- Ein Stück, das über den Kartenrand führt, endet dort.

## Missbrauch/Vertrauen

Nur feste Daten im Addon, nichts von anderen Spielern.

## Daten

- `tools/forever_dungeon_ways.json` (`tools/import_dungeonways.py`, von Hand, liest nur Text): Wege, Bossorte, Eingänge, Durchgänge in Weltmetern.
- `Data/DungeonMaps.lua` bekommt je Instanz `w` (Schlüssel, Platz in der Reihenfolge, Ebene, Punkte) und `l` (Ebene, Ort, andere Ebene), die Bossorte
  die Marken `"g"` und `"?"`. Kein neuer Schlüssel in `AmisiaDB` außer der Einstellung.

## Offene Fragen

- Ohne Weg sind außerdem Varrox Bleakhoof, der Lordaeron Captain und King Op: Die Quelle führt an ihnen vorbei.
- Wie man zum Wild King und zu den drei Bossen hinter dem Gefängnistor der Tiefengrabhügel kommt, ist noch nicht bekannt; sie stehen dort als "nur ungefähr".

## Entscheidungen

- 2026-12-14: Nutzer lässt die besten Karten-Addons vergleichen und wählt aus den sieben Schritten die ersten zwei -> D-232.
