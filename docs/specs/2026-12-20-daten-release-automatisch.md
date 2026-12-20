# Spec: Daten-Release automatisch

Stand: 2026-12-20 · Status: Entwurf (wird "freigegeben", sobald der Nutzer "passt" sagt) ·
Feature: F-344

## Ziel

Neue Daten (Spielstand, offene Quellen, Client-Tabellen) sollen von selbst im Spiel ankommen, statt grün gebaut auf
einem `auto/*`-Branch liegen zu bleiben. Am 2026-12-20 fehlten deshalb die Tiefbrandmantelung und Umbrinoths zwölfte
Beute im Planer, obwohl sie seit 16:35 gebaut waren. Gelöst ist es, wenn ein grüner Datenbau ohne Zutun spätestens am
nächsten Morgen nach einem `/reload` im Spiel ist.

## Was es tut

- **Neuer Schritt E in `tools/auto_data.py`**, höchstens einmal am Tag, ab `RELEASE_HOUR` = 6 Uhr. Er nimmt den
  neuesten grünen, noch nicht übernommenen Stand der Branches `auto/data-*`, `auto/sources-*` und `auto/sv-*`.
- **Daten auf main:** Im eigenen Worktree (`~/addons/.amisia-auto`), losgelöst auf `origin/main`, läuft `build.py data`
  mit denselben Eingaben wie der Branch, dann `build.py check`. Das Ergebnis wird ein Commit
  "Daten vom <Datum> übernommen (automatisch, Prüfung grün)", gepusht nach `main`. Ein Datenbau auf dem neuesten
  `origin/main` statt eines Merges, damit nie ein veralteter Branch alte Dateien zurückschreibt.
- **Daten-Release:** Liegt auf `origin/main` seit dem letzten Release nur Erzeugtes (`*/Data/*`, die Archive in
  `tools/*.json`, `Amisia-Website/data/*`, `Amisia-Website/index.html`) und `CHANGELOG.md`, folgt ein Patch-Release
  X.Y.Z+1. `build.py release` läuft wie von Hand: Prüfung, Zip, Tag, GitHub-Release, CurseForge, Kopie auf den PC.
  Die Changelog-Zeile schreibt E selbst: `- data(gear): ... ` mit den Zahlen aus dem Bericht (neue Items, Quellen,
  Kills).
- **Bericht:** ein Block "Daten-Release" in `~/addons/_auto/amisia-data.txt`: was übernommen wurde, welche Version, oder
  warum nicht. Claude nennt ihn zu Beginn einer Sitzung wie die anderen Blöcke.
- **Aus:** `~/addons/_auto/amisia-release.off` oder `AMISIA_AUTO_RELEASE=0`. `--release-now` startet E sofort,
  `--dry-run` sagt nur, was E täte.

## Was es ausdrücklich nicht tut

- **Kein Code-Release.** Liegt auf `origin/main` seit dem letzten Release eine Änderung an Code, Locales, TOC oder Doku
  (außer `CHANGELOG.md`), übernimmt E nur die Daten nach `main` und veröffentlicht nicht. Code ist ungetestet, bis du
  ihn im Spiel abgenommen hast; den Release startest du dann wie bisher.
- **Nichts Rotes.** Ein Branch mit roter Prüfung, ein roter Datenbau oder eine rote Prüfung vor dem Release: nichts wird
  gepusht oder veröffentlicht, der Bericht sagt warum.
- **Nie den Arbeitsbaum `~/addons/Amisia` anfassen.** E arbeitet nur im eigenen Worktree. Lokale, ungepushte Commits
  einer Sitzung bleiben unberührt; die Sitzung holt die Daten mit `git pull --rebase` (CLAUDE.md).
- **Kein zweiter Release am Tag**, auch wenn danach noch Daten kommen: die warten bis zum nächsten Morgen.
- Keine neuen Netzzugriffe: E nutzt nur, was A bis D schon geladen haben.

## Abläufe

1. Abends spielst du, loggst aus; Syncthing bringt den Spielstand. C baut ihn wie heute auf `auto/sv-<Datum>`, D nachts
   die offenen Quellen auf `auto/sources-<Datum>`.
2. Ab 6 Uhr: E sieht einen grünen, nicht übernommenen Stand. `git fetch`, Datenbau auf `origin/main`, Prüfung, Commit,
   Push nach `main`.
3. Seit dem letzten Release nur Daten auf `main`: E ruft `build.py release <nächste Version> -m "Daten vom <Datum>"`.
   Die Kopie landet in `~/addons/_release/Amisia`, Syncthing bringt sie zum PC.
4. Du startest WoW oder machst `/reload`: die neuen Daten sind da. "Neu in Amisia" zeigt nichts (nur `feat`-Zeilen).
5. Liegt Code auf `main`, endet E nach Schritt 2; der Bericht sagt "Daten auf main, Release wartet auf dich (Code seit
   <Version>)".

## Abnahmekriterien

- Wenn du abends ausloggst und am nächsten Morgen nach 6 Uhr WoW startest, dann sind die Items und Quellen dieses
  Abends im Planer und im Journal.
- Wenn seit dem letzten Release Code auf `main` liegt, dann kommen die Daten nach `main`, aber es gibt keinen Release,
  und `amisia-data.txt` sagt das.
- Wenn die Prüfung rot ist, dann wird nichts gepusht und nichts veröffentlicht, und `amisia-data.txt` nennt den Grund.
- Wenn `~/addons/_auto/amisia-release.off` da ist, dann baut die Automatik wie heute und hört vor `main` auf.

## Sonderfälle

- **Push abgelehnt** (ein Pull Request von Drnazir wurde gemergt): E holt `origin/main` neu und baut noch einmal; klappt
  es wieder nicht, versucht es der nächste Lauf. Nie `--force`.
- **Du testest gerade ungepushten Code im Spiel** (eine Sitzung hat ihn mit `tools/release_addon.sh` kopiert): ein
  Daten-Release würde ihn mit dem Stand von `origin/main` überschreiben. Deshalb schreibt `release_addon.sh` künftig die
  Commit-ID in `~/addons/_release/Amisia/.amisia-commit`; ist das ein Commit, den `origin/main` nicht enthält, kopiert E
  nicht auf den PC (Release ohne Kopie) und sagt es im Bericht.
- **Fehler aus dem Spiel** (BugGrabber nennt Amisia): Daten-Releases laufen trotzdem, der Bericht nennt die Fehler.
- **Neuer Client-Build:** A baut wie heute; ein grüner `auto/data-*` geht genauso durch E.
- **PC aus:** Syncthing bringt die Kopie, sobald er an ist.

## Missbrauch/Vertrauen

Nichts im Spiel ändert sich: keine Nachricht, kein Austausch mit anderen Spielern. Die Eingaben sind dieselben wie beim
Release von Hand (dein Spielstand, die erlaubten Quellen von D-157/D-201/D-211). E pusht mit deinem `gh`-Zugang als Admin
an der Branch-Regel von `main` vorbei, wie heute dein eigener Release; darum nur Daten, nur grün, nur einmal am Tag.

## Daten

Keine `AmisiaDB`-Schlüssel, keine Nachrichten. Neu: `~/addons/_auto/amisia-release.json` (Zeit und Ergebnis des letzten
Laufs von E, die übernommenen Branch-Commits), `~/addons/_auto/amisia-release.off`, `~/addons/_release/Amisia/.amisia-commit`.
DECISIONS: Nachträge zu D-51, D-122 und D-211 ("nie main, nie Release" gilt nicht mehr für Daten); CLAUDE.md: "release
only when the user asks" gilt nur noch für Code.

## Offene Fragen

1. Sollen die Daten-Releases auch zu CurseForge und als GitHub-Release raus, wie jeder Release? Vorschlag: ja, damit die
   Gilde dieselben Daten hat; die Changelog-Zeile sagt "data".
2. Uhrzeit: ab 6 Uhr morgens, damit der Abend und die nächtlichen Quellen in einem Release landen? Vorschlag: 6 Uhr.
3. Soll Claude zu Beginn einer Sitzung `git pull --rebase` von selbst machen, wenn E über Nacht gepusht hat? Vorschlag:
   ja, wenn der Arbeitsbaum sauber ist, sonst nur melden.

## Entscheidungen

- 2026-12-20: Nutzer auf die Frage, wie weit die Automatik gehen soll ("bis zum Daten-Release" oder "nur bis main"):
  "Das erste."
