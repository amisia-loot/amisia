# Spec: Auktionshaus: fehlende Materialien und echte Preise

Stand: 2026-12-24 · Status: freigegeben ("Passt, bau das") ·
Feature: F-369

## Ziel

Am Auktionshaus soll neben dem Fenster stehen, was für Herstellliste, Route und Aufträge noch fehlt und was es dort kostet. Mit diesen Preisen rechnet
auch die Berufsroute ehrlich: Stoff, Kräuter und Erz haben dann einen Preis statt einer Schätzung. Gelöst ist es, wenn man mit einem Klick alle Preise
seiner Materialien hat und die Route einen anderen Weg nimmt, wenn der wirklich billiger ist.

## Was es tut

- **Fenster "Fehlt dir noch"** auch neben dem Auktionshaus (dasselbe wie beim Händler, F-368): je Zeile Symbol, Name, wie viel fehlt und der letzte Preis je
  Stück mit Alter ("12s, heute"). Was ein Händler billiger verkauft, trägt "beim Händler".
- **Knopf "Preise holen":** fragt mit einer Suche die Preise aller Materialien der Liste ab (der Client nimmt bis zu 100 Items auf einmal).
- **"Suchen" in einer Zeile** zeigt das Item in der Liste des Spiels. Gekauft wird dort, mit dem Knopf des Spiels.
- **Mithören:** sucht der Spieler selbst etwas, merkt sich Amisia den Preis, wenn das Item ein Berufsmaterial ist.
- **Route und Einkaufsliste** rechnen mit dem gemerkten Preis, wo kein Händler verkauft. Die Kosten heißen dann "etwa ..., Preise vom 24.12.".
- **Tooltip:** an Materialien eine graue Zeile "Auktionshaus: 12s je Stück (heute)".
- Einstellungen, Berufe: "Preise des Auktionshauses merken" und "Preis im Item-Tooltip".

## Was es ausdrücklich nicht tut

- Es kauft, bietet und verkauft nichts, auch nicht auf Klick. Am Auktionshaus ändern sich Preise zwischen Suchen und Kaufen; das bestätigt der Spieler im
  Fenster des Spiels.
- Kein Abfragen des ganzen Auktionshauses: das erlaubt der Server nur alle paar Minuten je Account, es dauert Minuten und nimmt es anderen Addons weg.
- Keine Preise aus dem Netz oder aus anderen Addons (D-03, D-04), kein Teilen mit der Gilde.
- Keine Gewinnrechnung, keine Preisverläufe, keine Warnung vor günstigen Angeboten.

## Abläufe

1. Der Spieler öffnet das Auktionshaus. Fehlt etwas, steht das Fenster daneben, mit den Preisen vom letzten Mal.
2. "Preise holen": eine Suche, wenige Sekunden später stehen die Preise da.
3. Klick auf eine Zeile: das Spiel zeigt das Item, der Spieler kauft dort. Das Gekaufte liegt im Briefkasten und zählt, sobald es in der Tasche ist.
4. Zu Hause: die Route zeigt ihre Kosten mit diesen Preisen. Ein neuer Weg kommt erst mit "Neu rechnen" (D-277: der Plan bleibt beim Herstellen stehen).

## Abnahmekriterien

- Wenn du mit einer Herstellliste das Auktionshaus öffnest, dann steht rechts daneben "Fehlt dir noch" mit den fehlenden Mengen.
- Wenn du "Preise holen" anklickst, dann stehen nach wenigen Sekunden Preise an den Zeilen, und sie stimmen mit der Suche des Spiels überein.
- Wenn du auf eine Zeile klickst, dann zeigt das Fenster des Spiels genau dieses Item; Amisia kauft nichts.
- Wenn du danach die Route öffnest und "Neu rechnen" anklickst, dann nennen die Kosten das Datum der Preise, und Materialien ohne Händler haben einen Preis.
- Wenn du "Preise des Auktionshauses merken" ausschaltest, dann rechnet die Route wie bisher.

## Sonderfälle

- **Ausreißer:** ein einzelnes Lockangebot macht den Preis falsch. Gemerkt wird je Item der zuletzt gesehene Preis des Tages (so stimmt er mit der Suche des
  Spiels überein), gerechnet mit dem mittleren der letzten fünf Tage, an denen man nachgesehen hat.
- **Alte Preise:** älter als 14 Tage zählen sie nicht mehr, die Route schätzt dann wieder.
- **Teure Auswahl:** mit echten Preisen kann die Route deutlich andere Rezepte nehmen; die Umstellung gilt erst nach "Neu rechnen".
- **Server beschäftigt:** der Client meldet, wann er wieder fragt; solange ist "Preise holen" grau. Eine verworfene Anfrage wird einmal wiederholt.
- **Andere Ansicht offen** (Kauf eines Items, Verkaufen, Auktionen): dort zeigt das Spiel seine Trefferliste nicht. "Suchen" sucht trotzdem, und das Fenster sagt,
  dass man zur Trefferliste zurückgehen soll; umschalten darf Amisia nicht.
- **Nichts im Angebot:** "heute nicht im Angebot" statt eines Preises.
- **Selbstversorger-Charaktere** dürfen das Auktionshaus nicht nutzen: kein Fenster.
- **Funktion fehlt im Client:** ob die Suche nach mehreren Items in Forever antwortet, zeigt erst das Spiel. Ohne sie fragt der Knopf Item für Item, höchstens 30.
- Kampf, `/reload`, englischer Client: wie beim Händlerfenster. TBC und Era: nicht geladen.

## Missbrauch/Vertrauen

Die Preise kommen nur aus dem eigenen Client, nichts wird gesendet oder empfangen. Ein absichtlich überhöhtes oder zu billiges Angebot verfälscht höchstens
die Schätzung der Route (mittlerer Preis, siehe oben); Gold gibt Amisia hier nie aus.

## Daten

- `AmisiaDB.prices = {["<Realm>|<A/H>"] = {[item] = {{Tag, Kupfer}, ...}}}`: höchstens fünf Tage je Item, nur Berufsmaterialien, nie gesendet.
- Einstellungen `prof.ahPrices` und `prof.ahTooltip`. Keine Nachrichten.
- Ändert den Beschluss vom 2026-11-06 in `2026-11-06-berufsroute.md` (keine Auktionshauspreise, kein Abfragen); bekommt eine eigene Entscheidung in
  `docs/DECISIONS.md`.

## Offene Fragen

Beantwortet, siehe Entscheidungen.

1. **Preise holen:** nur auf Klick (Vorschlag), oder von selbst, sobald man das Auktionshaus öffnet?
2. **Route:** mit den gemerkten Preisen rechnen (Vorschlag, abschaltbar), oder die Preise nur anzeigen?
3. **Tooltip:** Preis nur an Berufsmaterialien (Vorschlag), oder gar nicht?

## Entscheidungen

- 2026-12-24: Der Nutzer will das Paket nach einem ersten Nein doch geplant haben ("Ja"). Gebaut wird nach "passt".
- 2026-12-24: "Passt, bau das." -> alle drei Vorschläge: Preise nur auf Klick, die Route rechnet damit (abschaltbar), der Tooltip nur an Berufsmaterialien.
