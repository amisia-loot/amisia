# Spec: Effekte zählen mit (Procs, "Benutzen", Setboni, Verzauberungen)

Stand: 2026-12-23 · Status: freigegeben ·
Feature: F-358

## Ziel

Amisia zählt bei einem Item nur die Werte. Was es bei einem Treffer oder beim Benutzen tut, zählt nicht: ein Schmuckstück
mit starkem Effekt steht hinter einem schwachen mit ein paar Werten. Gelöst ist es, wenn auf Stufe 60 ein Effekt mit
einem gemessenen Wert in Vorschläge, Ziele und "Upgrade für dich" eingeht und Amisia bei jedem anderen Effekt sagt, dass
er nicht gewertet ist.

Heute (Daten vom 2026-12-23): 819 Items des Planers haben in der Datenbank der Simulation einen Effekt, 436 davon ab Stufe
50. 280 von 536 Setboni haben keinen Wert. Bei bis zu 584 Items mit Effekt fehlt sogar der Hinweis "Effekt nicht gewertet".

## Was es tut

**A. Der Hinweis stimmt überall (Fehlerbehebung).** `build_bis.py` liest Effekte nur für Items, die in der Client-Tabelle
`ItemSparse` stehen; über die Hälfte der Planer-Items kennt nur der Scan. Künftig liest es sie für jedes Item des Planers.
Die Feurige Kriegsaxt nennt dann ihren Feuerball. Teil A geht ohne B bis D und kann vorher heraus.

**B. Gemessene Werte.** Ein neues Werkzeug lässt die freie Simulation WoWSims (MIT) auf dem N100 laufen. Es vergleicht je
Spezialisierung zwei gleiche Charaktere: einer trägt das Item, der andere eine Kopie mit denselben Werten ohne Effekt. Der
Unterschied im Schaden wird in Angriffskraft oder Zaubermacht umgerechnet. Probelauf vom 2026-12-23 (Verstärker-Schamane,
Voreinstellung der Simulation, je vier unabhängige Läufe):

| Item | mehr Schaden je Sek. | so viel wert wie |
|---|---|---|
| Hand der Gerechtigkeit | 10,3 (± 0,7) | rund 48 Angriffskraft |
| Feurige Kriegsaxt | 18,2 (± 0,3) | rund 84 Angriffskraft |
| Talisman of Ephemeral Power (nur zur Probe, nicht im Planer) | 9,8 (± unter 0,1) | rund 46 Angriffskraft |

**C. Wo der Wert zählt:** Vorschläge und Ziele des Planers, Ausrüstungstabelle, "Upgrade für dich", "Warum?" und
`/amisia bis vergleich`. Der Tooltip im Planer sagt statt "Effekt nicht gewertet: ...": "Effekt: wie 48 Angriffskraft
(Simulation, Stufe 60)".

**D. Setboni und Verzauberungen** bekommen ihren Wert auf demselben Weg. Verzauberungen mit Effekt (z. B. Feurige Waffe)
stehen dann nach ihrem Gewinn in der Liste statt ohne Zahl am Ende.

**Reihenfolge:** erst A, dann B und C für Items, dann D. Jeder Schritt ist für sich fertig.

## Was es ausdrücklich nicht tut

- Nichts aus einem anderen Addon, weder Code noch Zahlen. Gemessen wird selbst.
- Amisias Gewichte (Speedrun, Hardcore, Raid) bleiben, wie sie sind (D-150, D-161). Aus der Simulation kommen nur Effekte.
- Keine Werte für Heiler und Tanks in der ersten Fassung: gemessen wird Schaden, ihr Nutzen ist Heilung und Überleben.
- Keine Werte unter Stufe 60: die Simulation rechnet nur Charaktere der Stufe 60.
- Kein Ändern der Trefferkappe und keine Suche nach dem besten ganzen Set. Beides ist eine eigene Spec wert.
- Keine Simulation im Spiel und kein Export dorthin. Nicht auf TBC Anniversary und Classic Era.

## Abläufe

1. Vor einem Release, von Hand auf dem N100: `python3 tools/build.py effects` lädt die Simulation in einer festen Version, prüft
   die Prüfsumme und misst, was neu oder geändert ist. Das Ergebnis kommt nach `tools/effect_values.json` und wird committet.
2. `build.py data` liest nur diese Datei und schreibt die Werte ins Addon. Es startet nie eine Simulation.
3. Der Spieler öffnet auf Stufe 60 den Planer und sieht Effekt-Items an ihrem neuen Platz, mit dem Grund im Tooltip.
4. Schaltet er "Effekte mitzählen" aus (Frage 5), steht alles wie vorher.
5. Bei anderen Spielern passiert nichts.

**Regeln der Messung:**
- Mehrere unabhängige Läufe je Item, mit weit auseinanderliegenden Startwerten (dicht nebeneinander überschneiden sie sich
  und täuschen Genauigkeit vor). Gemessen wird weiter, bis die Streuung klein genug ist, höchstens bis zu einem Deckel.
- Liegt der Unterschied innerhalb der Streuung, gibt es keinen Wert: "nicht gewertet" bleibt stehen. Die Simulation meldet
  nämlich auch dann 0, wenn sie einen Effekt nicht kennt oder die Rotation das Item nicht benutzt.
- Dauer: ein Lauf mit 12.500 Kämpfen braucht 4 Sekunden auf allen vier Kernen. Geschätzt ein bis vier Stunden für alle Items
  beim ersten Mal, danach nur Änderungen. Der Lauf arbeitet mit niedriger Priorität und setzt nach einem Abbruch fort.

## Abnahmekriterien

- Wenn du im Planer mit der Maus über die Feurige Kriegsaxt fährst, dann nennt der Tooltip ihren Effekt (Teil A).
- Wenn du als Verstärker auf Stufe 60 die Hand der Gerechtigkeit ansiehst, dann steht dort "Effekt: wie ... Angriffskraft
  (Simulation, Stufe 60)", und sie steht unter Schmuck höher als vorher.
- Wenn du dasselbe Item mit einem Charakter unter 60 ansiehst, dann steht dort weiter "Effekt nicht gewertet".
- Wenn du als Heiler oder Tank ein Effekt-Item ansiehst, dann ist seine Wertung wie vorher und der Hinweis steht da.
- Wenn du auf Stufe 60 eine Waffe trägst und den Platz im Planer wählst, dann steht Feurige Waffe mit einem Gewinn in der
  Liste der Verzauberungen (Teil D).

## Sonderfälle

- **Benutzen-Effekte:** gemessen mit der Rotation der Simulation, also bei jeder Abklingzeit benutzt. Wer es vergisst, hat weniger.
- **Zwei Schmuckstücke mit gemeinsamer Abklingzeit:** jedes ist einzeln gemessen; zusammen sind sie weniger wert. Nicht gerechnet.
- **Waffe in Haupt- und Nebenhand:** getrennt gemessen, wo die Spezialisierung zwei Waffen trägt.
- **Effekt gegen eine Gegnerart oder in einem Gebiet:** kein Wert, der Hinweis bleibt.
- **Eigene Gewichte:** der Wert zählt mit dem Gewicht, das der Spieler für Angriffskraft oder Zaubermacht gesetzt hat.
- **Werte, die schon zählen** (Anlegen-Effekte wie "+20 Angriffskraft" und Setboni aus Werten): nie doppelt.
- **Neuer Client-Build oder neue Version der Simulation:** geänderte Items verlieren ihren Wert, bis neu gemessen ist.
- **Fehlende oder leere Datei:** Amisia rechnet wie heute. **Kampf:** nichts wird gelesen, die Werte sind fest.
- **Client auf Englisch:** neue Sätze in `Amisia_Gear/Locales/enUS_gear.lua`.

## Missbrauch/Vertrauen

Im Spiel nichts: lokal, keine Nachricht. "Wer braucht das?" (F-026) schickt wie bisher nur Prozente; mit einer älteren
Version rechnet ein Mitspieler Effekte noch nicht mit.

Die Simulation ist ein fremdes Programm: nur das offizielle Release von `github.com/wowsims/forever`, feste Version,
Prüfsumme geprüft, außerhalb des Repos (`~/addons/_cache/wowsims-cli`). Fehlerberichte an den Hersteller sind aus
(`DO_NOT_TRACK=1`). Es bekommt nur Voreinstellungen und Item-Werte, keine Daten der Gilde.

## Daten

- **`tools/effect_values.json`** (neu, committet): je Item, Setbonus und Verzauberung und je Spezialisierung Wert, Streuung, Zahl
  der Kämpfe, Version der Simulation und ein Prüfwert der Item-Daten.
- **`Data/BisData.lua`:** neuer Teil `FV` (Item oder Setbonus, Spezialisierung, Wert in Angriffskraft oder Zaubermacht);
  `Amisia_Gear/Data/EnchantData.lua` ebenso. `FX` (der Text) bleibt und wird durch Teil A größer.
- **`tools/effect_values.py`** (neu) und `build.py effects`: der einzige Weg zur Simulation; Download wie in `wowsims_weights.py`.
- **Formel:** der Wert kommt als Angriffskraft oder Zaubermacht zu den Werten des Items. Lua und Python rechnen gleich
  (`test_score_parity.py`, `test_upgrade_model.py`).
- **Einstellung** "Effekte mitzählen" (`bis.effects`, an) im bestehenden Abschnitt "bis". Sonst kein gespeicherter Schlüssel,
  keine Nachricht, keine Exportzeile.
- **Lizenz:** WoWSims steht schon in `LICENSES/THIRD-PARTY.md`; der Eintrag nennt die Effektwerte dazu. Neue Regel in
  `docs/DECISIONS.md`, weil D-150 und D-161 Zahlen aus der Simulation bisher von Amisias Wertung trennen.

## Offene Fragen

1. **Zahlen aus der Simulation in Amisias Wertung?** Bisher ist beides getrennt (D-150, D-161). Vorschlag: ja, nur für Effekte,
   im Tooltip immer als "Simulation" erkennbar.
2. **Welche Spezialisierungen zuerst?** Fertige Charaktere, die das Programm direkt lädt, gibt es für Verstärker, Elementar,
   Schatten, Gleichgewicht, Jäger, Vergeltung und Schutz-Paladin. Krieger, Schurke, Magier, Hexenmeister und Katze muss das
   Werkzeug aus mehreren Dateien zusammensetzen. Vorschlag: alle Schadensklassen, die direkt ladbaren zuerst.
3. **Amisia hat für Krieger, Schurke und Jäger je eine Schadens-Spezialisierung,** die Simulation mehrere. Vorschlag: mit den
   verbreiteten Spielweisen messen und den kleinsten Wert nehmen, damit kein Item zu gut aussieht.
4. **Items unter Stufe 50:** Vorschlag: nicht messen; auf 60 trägt sie kaum jemand, und es halbiert den Lauf.
5. **Ein Schalter "Effekte mitzählen"?** Vorschlag: ja, an, damit man vergleichen kann.
6. **Teil A vorab?** Vorschlag: ja, gleich nach deinem "passt" als eigener Commit.

## Entscheidungen

- 2026-12-23: "Plan schreiben" nach dem Vergleich der Planer.
- 2026-12-23: "Passt, bauen" -> jede der sechs Fragen wie vorgeschlagen: Zahlen der Simulation nur für Effekte und im Tooltip
  gekennzeichnet; alle Schadensklassen; bei mehreren Spielweisen der kleinste Wert; nichts unter Stufe 50; Schalter "Effekte
  mitzählen", an; Teil A vorab.
- 2026-12-23, beim Bauen:
  - Die Werte der Verzauberungen stehen mit den anderen in `Data/BisData.lua` (`FV`), nicht in `EnchantData.lua`.
  - Disziplin hat keinen Wert: die Simulation bringt für Schmettern keine fertige Rotation mit. Jäger sind mit Treffsicherheit und
    Tierherrschaft gemessen, Krieger mit Waffen und Furor, Schurken mit Kampf und Meucheln.
  - Effekte, die nur in einem Gebiet wirken, werden nicht gemessen. Ein Setbonus, den die Simulation nur für eine andere Klasse kennt,
    zählt als unbekannt.
  - Der volle Lauf (5.393 Messungen) dauerte dreieinhalb Stunden. Setboni auf Basis von Prozentwerten (Krit, weniger Ausweichen beim Ziel) haben so
    auch einen Wert bekommen.
