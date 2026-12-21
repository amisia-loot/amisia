# Spec: Neue Daten automatisch auf den PC

Stand: 2026-12-21 · Status: freigegeben (2026-12-21) ·
Feature: F-344

## Ziel

Neue Daten (Spielstand, offene Quellen, Client-Tabellen) sollen von selbst im eigenen Spiel ankommen, statt grün gebaut
auf einem `auto/*`-Branch liegen zu bleiben. Am 2026-12-20 fehlten deshalb die Tiefbrandmantelung und Umbrinoths zwölfte
Beute im Planer, obwohl sie seit 16:35 gebaut waren. Gelöst ist es, wenn ein grüner Datenbau ohne Zutun spätestens am
nächsten Morgen nach einem `/reload` im eigenen Spiel ist. Öffentlich (GitHub, Website, CurseForge, die Gilde) wird
weiter nur auf Zuruf veröffentlicht.

## Was es tut

- **Neuer Schritt E in `tools/auto_data.py`**, höchstens einmal am Tag, ab `PC_HOUR` = 6 Uhr. Er nimmt den neuesten
  grünen Stand der Branches `auto/data-*`, `auto/sources-*` und `auto/sv-*`, der noch nicht auf dem PC ist.
- **Kopie auf den PC:** E schreibt genau diesen Commit mit `git archive` in den Release-Ordner (`~/addons/_release/Amisia`,
  wie `tools/release_addon.sh`); Syncthing bringt ihn zum PC. Kein Push, kein Merge, keine neue Version, kein Tag.
- **Merkzettel:** `tools/release_addon.sh` und E schreiben die Commit-ID der Kopie nach
  `~/addons/_release/Amisia/.amisia-commit` (Syncthing schickt ihn mit, das Spiel liest ihn nicht).
- **Bericht:** ein Block "Auf dem PC" in `~/addons/_auto/amisia-data.txt`: welcher Stand kopiert wurde, oder warum nicht.
  Claude nennt ihn zu Beginn einer Sitzung wie die anderen Blöcke.
- **Sitzungsbeginn:** Ist der Arbeitsbaum sauber, holt Claude mit `git pull --rebase` die Änderungen anderer (z. B. eines
  gemergten Pull Requests); sonst nennt Claude sie nur.
- **Aus:** `~/addons/_auto/amisia-pc.off` oder `AMISIA_AUTO_PC=0`. `--pc-now` startet E sofort, `--dry-run` sagt nur,
  was E täte.

## Was es ausdrücklich nicht tut

- **Nichts Öffentliches.** Kein Push nach `main` (er würde über GitHub Pages die Website ändern), kein GitHub-Release, kein
  CurseForge. Die Daten bleiben auf ihrem `auto/*`-Branch, bis du einen Release verlangst; dann übernimmt Claude sie wie
  am 2026-12-21 (`build.py data` auf main, Commit, `build.py release`).
- **Nichts Rotes.** Ein Branch mit roter Prüfung kommt nie auf den PC.
- **Kein fremder Code.** Ein `auto/*`-Branch baut auf dem lokalen `main` auf. Liegt dort Code, der noch nicht
  veröffentlicht ist (seit dem letzten Tag `v*`), kopiert E nur, wenn genau dieser Code schon auf dem PC ist (der
  Merkzettel nennt einen Commit, der ihn enthält). So kommt nie ungetesteter Code nur durch die Daten ins Spiel.
- **Nie den Arbeitsbaum `~/addons/Amisia` anfassen** und nie eine Kopie überschreiben, die eine Sitzung gerade zum Testen
  auf den PC gelegt hat (Merkzettel mit einem Commit, den der Branch nicht enthält).
- Keine neuen Netzzugriffe: E nutzt nur, was A bis D gebaut haben.

## Abläufe

1. Abends spielst du, loggst aus; Syncthing bringt den Spielstand. C baut ihn wie heute auf `auto/sv-<Datum>`, D nachts
   die offenen Quellen auf `auto/sources-<Datum>`.
2. Ab 6 Uhr: E nimmt den neuesten grünen dieser Branches, prüft die Regeln oben und kopiert ihn in den Release-Ordner.
3. Du startest WoW oder machst `/reload`: die neuen Items und Quellen sind in deinem Spiel.
4. Willst du sie für alle: "Release" sagen. Claude übernimmt die Daten auf `main` und veröffentlicht wie immer.

## Abnahmekriterien

- Wenn du abends ausloggst und am nächsten Morgen nach 6 Uhr WoW startest, dann sind die Items und Quellen dieses Abends
  im Planer und im Journal.
- Wenn die Prüfung des Branches rot ist, dann bleibt der PC beim alten Stand, und `amisia-data.txt` nennt den Grund.
- Wenn eine Sitzung gerade ungepushten Code auf den PC kopiert hat, dann überschreibt E ihn nicht und sagt es im Bericht.
- Wenn `~/addons/_auto/amisia-pc.off` da ist, dann baut die Automatik wie heute und kopiert nichts.

## Sonderfälle

- **Mehrere grüne Branches am Morgen:** der neueste (der jüngste Commit); er enthält, was die älteren brachten, weil jeder
  Lauf auf `main` mit allen Archiven baut.
- **Ein Release kam dazwischen:** Ist der Branch älter als der letzte Tag `v*` (er enthält ihn nicht), kopiert E nicht:
  der Release ist neuer.
- **PC aus:** Syncthing bringt die Kopie, sobald er an ist.
- **Fehler aus dem Spiel** (BugGrabber nennt Amisia): E kopiert trotzdem, der Bericht nennt die Fehler.

## Missbrauch/Vertrauen

Nichts im Spiel ändert sich für andere: keine Nachricht, kein Austausch, nichts Öffentliches. Die Eingaben sind dieselben
wie heute (dein Spielstand, die erlaubten Quellen von D-157/D-201/D-211).

## Daten

Keine `AmisiaDB`-Schlüssel, keine Nachrichten. Neu: `~/addons/_auto/amisia-pc.json` (Zeit und Commit der letzten Kopie
von E), `~/addons/_auto/amisia-pc.off`, `~/addons/_release/Amisia/.amisia-commit`. DECISIONS: Nachträge zu D-51, D-122 und
D-211 ("nie main, nie Push, nie Release" bleibt; neu: grüne Daten gehen auf den eigenen PC); CLAUDE.md: Sitzungsbeginn
mit `git pull --rebase` bei sauberem Arbeitsbaum.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-20: Nutzer auf die Frage, wie weit die Automatik gehen soll ("bis zum Daten-Release" oder "nur bis main"):
  "Das erste."
- 2026-12-21: Nach der Erklärung und dem Einwand, dass ungeprüfte Daten sonst ohne seinen Blick öffentlich würden, auf den
  Vorschlag "Daten jeden Morgen auf deinen PC, öffentlich veröffentlichst du weiter selbst; 6 Uhr und automatisches Pullen
  ja": "Genau das, was du gesagt hast." Damit: kein Push, keine Releases, nur die Kopie auf den PC.
- 2026-12-21: Zur umgeschriebenen Spec: "Ja, passt so. Soll gebaut werden." 
