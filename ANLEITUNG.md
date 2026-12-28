# Anleitung: An Amisia mitarbeiten

Schritt für Schritt, fast alles mit der Maus. Wo doch ein Befehl nötig ist, steht er fertig zum Kopieren da.

**Kurz vorweg:** Dieses Repo enthält das ganze Amisia: das Hauptaddon `Amisia/`, die Module
`Amisia_Gear/`, `Amisia_Dungeons/`, `Amisia_Talents/`, `Amisia_Quests/`, `Amisia_Characters/`, `Amisia_Professions/` und `Amisia_Auras/`, Werkzeuge
(`tools/`), Tests (`tests/`) und Dokumente (`docs/`). Du arbeitest an deiner eigenen Kopie. Bei
GitHub landet deine Arbeit erst, wenn mrvulo sie freigegeben hat. Kaputt machen kannst du also nichts.

---

## Teil 1: Einrichten (nur einmal)

### 1. Programme installieren

1. **GitHub Desktop**: https://desktop.github.com/ installieren, starten, mit deinem GitHub-Konto anmelden
   (**Sign in to GitHub.com**).
2. **Visual Studio Code**: https://code.visualstudio.com/ installieren. Danach links auf das Symbol mit den
   vier Kästchen (Erweiterungen) klicken, nach **Lua** suchen und die Erweiterung „Lua“ von *sumneko*
   installieren.
3. **Python** (für zwei kleine Werkzeuge, siehe Teil 2): https://www.python.org/downloads/ installieren.
   Beim Installieren unten den Haken bei **Add python.exe to PATH** setzen.

### 2. Das Repo holen

1. In GitHub Desktop: **File** → **Clone repository…**
2. Reiter **GitHub.com**, **amisia-loot/amisia** auswählen.
3. **Local path**: einen normalen Ordner nehmen, **nicht** den WoW-Ordner. Zum Beispiel
   `C:\Users\<du>\Documents\GitHub\amisia` (das schlägt GitHub Desktop meistens schon vor).
4. **Clone** klicken. Den Pfad merkst du dir, du brauchst ihn gleich.

### 3. Die Amisia-Version von CurseForge entfernen

Damit WoW gleich deine Arbeitskopie lädt und nicht die von CurseForge:

1. In der CurseForge-App **Amisia deinstallieren** (bei jeder WoW-Version, in der du es hast).
2. Im Ordner `World of Warcraft\_forever_\Interface\AddOns` dürfen danach **keine** Ordner `Amisia`,
   `Amisia_Gear`, `Amisia_Dungeons`, `Amisia_Talents`, `Amisia_Quests`, `Amisia_Characters`, `Amisia_Professions` und `Amisia_Auras` mehr liegen. Falls doch: löschen.
   Das Gleiche gilt für den Ordner `Amisia` in `_anniversary_` und `_classic_era_`, falls du die spielst.
3. Deine Einstellungen gehen dabei **nicht** verloren. Die liegen woanders, im Ordner `WTF`.

**Wichtig:** Installiere Amisia danach nie wieder über CurseForge. Die App würde die Verknüpfungen aus
Schritt 4 beim nächsten Update kaputt machen.

### 4. WoW mit deiner Arbeitskopie verbinden

WoW soll Amisia direkt aus deinem Repo-Ordner laden. Dann siehst du jede Änderung nach einem `/reload`.
Dafür gibt es ein fertiges Skript, das Verknüpfungen anlegt. Es kopiert nichts und löscht keine echten Ordner.

1. Auf das Windows-Startmenü rechtsklicken → **Terminal (Administrator)** oder **Windows PowerShell (Administrator)**.
2. Diese Zeile kopieren, die **zwei Pfade anpassen** (dein Repo-Ordner aus Schritt 2 und dein WoW-Ordner)
   und mit Enter ausführen. Mit `-DryRun` am Ende zeigt das Skript nur an, was es tun würde:
   ```
   powershell -ExecutionPolicy Bypass -File "C:\Users\<du>\Documents\GitHub\amisia\tools\install_junctions.ps1" -Release "C:\Users\<du>\Documents\GitHub\amisia" -WowDir "C:\Program Files (x86)\World of Warcraft" -DryRun
   ```
3. Sieht das gut aus: dieselbe Zeile **ohne** `-DryRun` noch einmal ausführen.
4. WoW **komplett neu starten** (ein `/reload` reicht hier nicht).
5. In der AddOn-Liste sollten Amisia und auf WoW Forever die drei Module stehen. Im Spiel `/amisia` eintippen.

Das musst du nur einmal machen. Ab jetzt lädt WoW immer, was gerade in deinem Repo-Ordner liegt.

---

## Teil 2: Eine Änderung machen (jedes Mal)

### 1. Neuesten Stand holen

1. GitHub Desktop öffnen.
2. Oben bei **Current branch** muss **main** stehen. Falls nicht: draufklicken und **main** wählen.
3. Oben rechts **Fetch origin** klicken. Steht dort danach **Pull origin**, auch das klicken.

### 2. Vorher kurz absprechen

Für einen kleinen Fehler kannst du einfach loslegen. Für ein **neues Feature** sag mrvulo vorher kurz
Bescheid. Größere Features bekommen in Amisia erst eine Beschreibung (`docs/specs`) und eine Nummer
(`F-…` in `docs/FEATURES.md`). Das spart dir Arbeit, die nachher nicht passt.

### 3. Eigenen Branch anlegen

1. Oben auf **Current branch** → **New branch**.
2. Kurzer Name ohne Leerzeichen, z. B. `fix-wuerfelfenster` oder `talente-export`.
3. **Create branch**.

Oben steht jetzt dein Branch-Name. Ab jetzt lädt WoW auch diesen Stand, denn es liest ja direkt aus deinem
Ordner.

### 4. Ändern und im Spiel testen

1. In GitHub Desktop: **Repository** → **Open in Visual Studio Code**.
2. Ändern, speichern (Strg+S), im Spiel `/reload`, ausprobieren.
3. Für Fehlermeldungen im Spiel einmal eintippen: `/console scriptErrors 1`
4. **Neue Dateien oder neue Bilder** sieht WoW erst nach einem kompletten Neustart des Spiels.

### 5. Die Regeln von Amisia

Daran hängt, ob die automatische Prüfung grün wird. Am einfachsten ist es, eine Datei, die schon so etwas
macht wie du, als Vorlage zu nehmen.

- **Jede Lua-Datei** beginnt mit `local ADDON, ns = ...` und packt ihren Inhalt direkt danach in
  `ns.Load(function()` … `end)`. Ausnahmen sind nur die erzeugten `Data/*`-Dateien und `Locales/Locale.lua`.
- **Texte für Spieler** stehen im Code auf **Deutsch** in `L["…"]`, zum Beispiel `L["Würfelfenster"]`.
  Die **englische** Übersetzung kommt in die Datei `Locales/enUS_<bereich>.lua` im selben Addon-Ordner,
  zum Beispiel `L["Würfelfenster"] = "Roll window"`.
- **Größen, Schriften und Farben** kommen aus `Amisia/UI/Theme.lua`, nicht als feste Zahlen in deine Datei.
- **Nie von Hand ändern:**
  - die Dateien in den `Data/`-Ordnern, die erzeugt das Werkzeug
  - `Amisia/Data/WhatsNew.lua`
  - die `…_TBC.toc`- und `…_Vanilla.toc`-Dateien
  - `## Version` in den `.toc`-Dateien
- **Neue Datei?** Trag sie nur in die Haupt-`.toc` ihres Ordners ein (z. B. `Amisia_Gear/Amisia_Gear.toc`).
  Dann im Repo-Ordner einmal das Werkzeug laufen lassen, das die TBC- und Vanilla-Fassungen nachzieht.
  Dazu in VS Code **Terminal** → **New Terminal** öffnen und eintippen:
  ```
  python tools/build.py tocs
  ```
- **Übersetzungen prüfen** geht genauso, das Ergebnis sollte `0 problems` sein:
  ```
  python tools/l10n.py check
  ```
- **Daten:** nie etwas von Wowhead übernehmen und nie Code aus anderen Addons kopieren.
- **Größere Umbauten** (Nachrichten zwischen Spielern, gespeicherte Einstellungen, neue Einstellungs-
  bereiche): vorher `docs/ARCHITECTURE.md` und `docs/DECISIONS.md` lesen, denn die müssen dann mitgeändert
  werden. Im Zweifel mrvulo fragen.

### 6. Im Changelog eintragen

Merken Spieler etwas von deiner Änderung, kommt in `CHANGELOG.md` unter `## Unreleased` ein Eintrag auf
**Englisch**, genau in dieser Form: eine Zeile, eine Leerzeile, dann ein **eingerückter** Absatz (4 Leerzeichen):

```
## Unreleased

- fix(rolls): keep the roll window open after a reload (F-247)

    The roll window closed after a /reload during a round. It now opens again with the round's rolls.
```

- Vorne steht die Art: `feat` (neu), `fix` (Fehler behoben), `perf` (schneller), `refactor` (umgebaut, ohne dass
  Spieler etwas merken).
- In Klammern steht der Bereich, z. B. `rolls`, `gear`, `dungeons`, `talents`, `professions`.
- Am Ende steht die Nummer des Features aus `docs/FEATURES.md`, zu dem es gehört. Kennst du sie nicht, lass sie
  weg und frag im Pull Request.

### 7. Speichern bei GitHub (Commit und Push)

1. Zurück zu GitHub Desktop. Links siehst du alle geänderten Dateien.
2. Unten links bei **Summary** in einem Satz schreiben, was du gemacht hast.
3. **Commit to <dein Branch>** klicken.
4. Oben rechts **Publish branch** klicken (beim nächsten Mal heißt der Knopf **Push origin**).

### 8. Pull Request öffnen

1. In GitHub Desktop **Create Pull Request** klicken. Der Browser geht auf.
2. Kurz beschreiben, was sich ändert und wie du es im Spiel getestet hast.
3. **Create pull request** klicken.

### 9. Prüfung und Freigabe

- GitHub prüft automatisch alles: Syntax, Tests, Übersetzungen, Layout und `.toc`. Das dauert ein paar Minuten.
  Unten im Pull Request steht danach ein **grüner Haken** oder ein **rotes X**.
- **Rotes X:** auf **Details** klicken und ganz nach unten scrollen, dort steht, was nicht passt. Reparieren,
  committen und pushen (Schritt 7). Die Prüfung läuft dann von selbst neu. Kommst du nicht weiter, schreib
  in den Pull Request, was du siehst.
- **Grüner Haken:** mrvulo schaut drüber, gibt frei und merged. Erst dann ist deine Änderung in `main`.
  Ohne seine Freigabe geht das nicht, auch nicht aus Versehen.

### 10. Danach

In GitHub Desktop auf **main** wechseln und **Fetch origin** / **Pull origin** klicken. Für die nächste
Änderung wieder bei Schritt 1 anfangen.

---

## Teil 3: Releases

Releases macht **mrvulo**. Dabei passiert mehr als bei kleinen Addons: Das Fenster „Neu in Amisia“ wird
erzeugt, die Version in allen `.toc`-Dateien gesetzt, auf CurseForge hochgeladen und der Release-Ordner verteilt.
Wenn deine Änderung raus soll, sag ihm einfach Bescheid.

Eine Website gibt es nicht mehr (seit 2026-12-21 entfernt); die Release-Zip entsteht beim Release im Ordner `dist/` und
wird nicht eingecheckt.

---

## Wenn etwas komisch ist

- **Amisia fehlt in der AddOn-Liste:** WoW komplett neu gestartet? Liegen in `Interface\AddOns` noch alte
  echte Ordner von CurseForge? Dann die löschen und das Skript aus Teil 1, Schritt 4, noch einmal laufen lassen.
- **Im Spiel ist ein anderer Stand als erwartet:** Oben in GitHub Desktop nachsehen, welcher Branch gerade
  gewählt ist. WoW lädt immer genau diesen.
- **GitHub Desktop meldet einen „Conflict“:** Nichts wegklicken, kurz bei mrvulo melden.
- **Du weißt nicht weiter:** Lieber kurz fragen als raten.
