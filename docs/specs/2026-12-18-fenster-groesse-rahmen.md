# Spec: Alle Fenster ziehbar, Rahmen wie im Spiel

Stand: 2026-12-18 · Status: Entwurf ·
Feature: F-322

## Ziel

Jedes Fenster von Amisia lässt sich unten rechts größer und kleiner ziehen wie das Hauptfenster, und Rahmen und Hintergrund sehen aus wie die
Standardfenster von WoW Forever. Gelöst, wenn kein Fenster mehr einen Streifen, Versatz oder überstehenden Grund zeigt.

## Was es tut

- Griff unten rechts in jedem Fenster. Fenster mit Listen oder Text (Soft-Reserves, Hard-Reserves, Eigene Items, Plündermeister, Gewichte,
  beide Einfügefenster, Questgegenstände, Neuigkeiten, Selbsttest) bekommen mehr Platz; die übrigen werden als Ganzes skaliert.
- Die Größe bleibt je Fenster gespeichert; Rechtsklick auf den Griff: ursprüngliche Größe.
- Schattierung, Grund und linkes Metall nach den Maßen des Clients; der Grund der Kästen endet unter der Goldlinie.

## Was es ausdrücklich nicht tut

- Die schmalen Leisten ohne Fensterrahmen (Dungeon-Leiste, Abfahrten, Zielfenster, Routenleiste) bekommen keinen Griff.
- Keine neuen Einstellungen: Würfel-Fenster und Talentrechner behalten ihren Regler, der Griff setzt ihn.

## Abläufe

Griff ziehen: die Ecke oben links bleibt, das Fenster folgt der Maus. Loslassen speichert. Rechtsklick stellt zurück.

## Abnahmekriterien

- Wenn man am Griff zieht, dann ändert sich die Größe, und die Ecke oben links bleibt stehen.
- Wenn man nach `/reload` das Fenster öffnet, dann hat es die gezogene Größe.
- Wenn man mit rechts auf den Griff klickt, dann hat es seine ursprüngliche Größe.
- Wenn man ein Fenster ansieht, dann sind die Abstände zum Rahmen links und rechts gleich, ohne hellen Streifen links.

## Sonderfälle

Kampf: ein geschütztes Fenster (Quest-Startgegenstand) ändert seine Größe im Kampf nicht. Fenster zu, während man zieht: das Ziehen endet.
Kleinerer Bildschirm: die Größe wird beim Öffnen auf ihn begrenzt. Alte Clients ohne die Vorlage: das flache Fenster hat den Griff auch.

## Missbrauch/Vertrauen

Nichts.

## Daten

`AmisiaDB.settings.windowSize`.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-18: "alle Fenster, die wir öffnen, so unten rechts, kleiner größer ziehen wie im Hauptfenster"; Rahmen "original ... wie Standardfenster
  aus WoW Forever".
