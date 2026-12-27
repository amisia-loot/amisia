# Spec: Levelfenster neben dem Berufsfenster

Stand: 2026-12-25 · Status: freigegeben ·
Feature: F-376

## Ziel

Wer einen Beruf hochlevelt, sieht neben dem Berufsfenster des Spiels immer genau die eine Sache, die jetzt dran ist: was
er wie oft herstellt, was ihm dafür fehlt, oder dass er zum Lehrer muss. Gelöst ist es, wenn man einen Beruf von 1 bis 300
bringen kann, ohne die Amisia-Seite noch einmal zu öffnen.

## Was es tut

- **Kleines Fenster "<Beruf> leveln"** (etwa 300 breit, so hoch wie nötig), rechts neben dem Berufsfenster. Von oben nach unten:
  1. Balken "Rang 47 / 75".
  2. **Jetzt:** groß, mit Symbol, immer nur eine Sache (Tabelle unten).
  3. Materialien dafür, höchstens fünf Zeilen: Symbol, Name, "12 / 15", rot was fehlt, grün was reicht. Liegt ein Teil nur in der
     Bank oder bei einem Twink, steht das dabei ("10 in der Bank"). Klick: das vorhandene Menü "Woher?".
  4. **Danach:** eine graue Zeile, z. B. "Danach: 5x Leinengürtel" oder "Danach: zum Lehrer (Geselle)".
  5. Ein Knopf, der zur Lage passt, und zwei kleine Links: "Anderes Rezept" und "Ganzer Weg".
- **Was unter "Jetzt" steht**, der erste zutreffende Fall gewinnt:

  | Lage | Text | Knopf |
  |---|---|---|
  | Höchstrang erreicht | "Geschafft: Höchstrang 300." | keiner |
  | Rang am Limit des Lehrers | "Zum Lehrer: Geselle lernen (bis 150)", mit Name und Ort | Wegpunkt |
  | Limit kommt von der eigenen Stufe | "Mehr geht erst mit höherer Stufe." | keiner |
  | Rezept noch nicht gelernt, Lehrer | "Beim Lehrer lernen: <Rezept>", Kosten wenn bekannt, Name und Ort | Wegpunkt |
  | Rezept noch nicht gelernt, Händler | "Rezept kaufen: <Rezept>", Preis, Name und Ort | Wegpunkt |
  | Zwischenprodukt fehlt | "Zuerst: 12x Leinenstoffballen", darunter "dann 5x Leinentasche" | Im Berufsfenster zeigen |
  | Alles da | "Jetzt: noch etwa 5x Leinentasche, bis Rang 50" und "sicher / oft / selten ein Skillpunkt" | Im Berufsfenster zeigen |
  | Material reicht nur für einen Teil | "Jetzt: 3 von etwa 5x Leinentasche", die fehlenden Zeilen rot | Im Berufsfenster zeigen |
  | Material fehlt ganz | "Es fehlt Material für 5x Leinentasche" | Einkaufsliste |
  | Kein Rezept gibt Punkte | "Von 255 bis 300 gibt kein Lehrerrezept Punkte." | Auch Händlerrezepte (wenn aus) |
  | Rezept braucht eine Station | wie "Jetzt", dazu orange "braucht Spinnrad" | Im Berufsfenster zeigen |

- **"Im Berufsfenster zeigen"** wählt das Rezept in der Liste des Spiels aus. Herstellen klickt der Spieler dort selbst.
- **"Anderes Rezept"** nimmt das Rezept aus dem Weg (wie das rote X auf der Seite) und rechnet neu; zurückholen geht auf der Seite.
- **"Ganzer Weg"** öffnet Berufe > Leveln bei diesem Beruf.
- **Minimieren und Verschieben** wie bei den anderen Fenstern: der Platz bleibt gemerkt, minimiert bleibt eine kleine Leiste "Schneiderei 47/75".
- **Einstellung** im Abschnitt Berufe: "Levelfenster neben dem Berufsfenster", an.

## Was es ausdrücklich nicht tut

- Es stellt nichts von selbst her und kauft nichts (Nutzer 2026-11-06, D-277, D-280). Seit dem 2026-12-27 stellt ein Klick her, siehe Nachtrag.
- Kein eigener Weg: es zeigt, was Berufe > Leveln rechnet. Beide sagen immer dasselbe.
- Kein Fenster für Berufe ohne Weg: Bergbau, Kräuterkunde, Kürschnerei, Angeln.
- Keine Herstellliste und keine Gildenaufträge darin; dafür gibt es die Seite. Sonst ist es kein kleines Fenster mehr.
- Kein Ton, keine Chatzeile, kein Banner. Es sendet nichts an die Gilde.

## Abläufe

1. Der Spieler öffnet Schneiderei. Das Levelfenster geht rechts daneben auf und zeigt beim ersten Mal kurz "Amisia rechnet ...", dann den Schritt.
2. Er klickt "Im Berufsfenster zeigen", trägt 5 ein und klickt "Herstellen". Mit jedem Stück zählen Material und Rest herunter, mit jedem Punkt der Balken.
3. Bei Rang 50 springt das Fenster von selbst auf den nächsten Schritt.
4. Fehlt Material, klickt er auf die rote Zeile und sieht, woher es kommt. Beim Händler zeigt "Fehlt dir noch" (F-368) dieselben Mengen.
5. Bei Rang 75 steht "Zum Lehrer". Der Wegpunkt führt hin; nach dem Lernen geht es beim nächsten Öffnen des Berufs weiter.
6. Er schließt das Berufsfenster: das Levelfenster geht mit zu. Schließt er nur das Levelfenster, bleibt es zu, bis er das Berufsfenster neu öffnet.

## Abnahmekriterien

- Wenn du Schneiderei öffnest und unter dem Höchstrang bist, dann steht rechts daneben das Levelfenster mit demselben Schritt wie unter Berufe > Leveln.
- Wenn du ein Stück herstellst, dann ändern sich Material und Rest sofort, und bei einem Skillpunkt der Balken.
- Wenn du "Im Berufsfenster zeigen" klickst, dann ist das Rezept im Berufsfenster gewählt, und Herstellen geht danach ohne Fehlermeldung.
- Wenn du im Berufsfenster rechts auf einen anderen Beruf wechselst, dann wechselt das Levelfenster mit; bei der Berufsübersicht und bei Bergbau ist es weg.
- Wenn du es mit dem X schließt, dann bleibt es zu, bis du das Berufsfenster neu öffnest; verschoben oder minimiert ist es auch nach `/reload` noch so.

## Sonderfälle

**Berufsfenster des Spiels** (nachgesehen im Quellcode der Oberfläche von 1.60.1.71619)
- **Reiter am rechten Rand:** die Berufe hängen außen am Fenster. Das Levelfenster setzt sich rechts neben den äußersten sichtbaren Reiter, nicht an den Rahmen.
- **Berufsübersicht:** sie ist dasselbe Fenster. Dort ist kein Beruf offen: das Levelfenster geht weg, obwohl das Spielfenster offen bleibt.
- **Berufswechsel** schließt und öffnet kurz hintereinander. Amisia wartet einen Moment, bevor es ausblendet, sonst flackert es.
- **Fremde Fenster:** ein verlinkter Beruf aus dem Chat, die Gildenansicht und ein herstellender NPC zeigen nicht den eigenen Beruf: kein Levelfenster.
- **Ein weiteres Spielfenster** (Charakter, Karte) kann an dieselbe Stelle rücken: verschieben, der Platz bleibt gemerkt. Es bleibt immer ganz im Bild.
- **Fehlt das Berufsfenster unter diesem Namen** (Patch, anderes Addon): das Levelfenster steht in der Bildschirmmitte rechts und funktioniert sonst gleich.

**Rechnen**
- **Erstes Öffnen:** Amisia muss erst lesen, welche Rezepte man kennt (etwa eine halbe Sekunde). Vorher wird nicht geplant: der Weg bleibt sonst bei einem Rezept, das
  zum falschen Stand passt. Die erste Rechnung dauerte im Testlauf je Beruf 17 bis 190 ms und läuft darum in Stücken (D-247); jeder weitere Punkt 2 bis 6 ms.
- **Massenherstellung:** jedes Stück ändert die Taschen. Aufgefrischt wird höchstens dreimal je Sekunde.
- **Pech bei den Punkten:** "etwa" bleibt stehen, der Tooltip nennt die Zahl mit Pech. Ist der Rang erreicht, geht es weiter, egal wie viele es waren.
- **Er stellt etwas anderes her:** der Rang steigt trotzdem, der Plan bleibt, die Mengen passen sich an.
- **Material nur in der Bank oder beim Twink:** der Weg zählt die Bank mit, herstellen kann man damit womöglich nicht. Darum trennt das Fenster Taschen und Bank;
  "Jetzt" richtet sich nach den Taschen.
- **Zwischenprodukte** plant der Weg in Schneiderei (alle 18 Schritte) und Ingenieurskunst (8 von 18): sie stehen einzeln und zuerst da, mit den eigenen Vorräten verrechnet.
  "Zuerst herstellen" gilt nur für solche, die der Weg selbst eingeplant hat. Viele andere Materialien ließen sich auch herstellen (Leder aus Lederresten, Barren beim Bergbauer);
  in Lederverarbeitung wäre das fast jeder Schritt. Die stehen nur als fehlendes Material da, "Woher?" nennt alle Wege.
- **Lücken am Ende:** nur mit Lehrerrezepten endet der Weg in sechs von acht Berufen vor 300 (Lederverarbeitung und Schneiderei bei rund 250, Schmiedekunst 260, Kochkunst 280,
  Ingenieurskunst 290, Erste Hilfe 210 bis 240). Mit "auch Händler" ist keine Lücke übrig. Darum bietet das Fenster genau dort diesen Schalter an, statt leer zu sein, und sagt es
  schon einen Schritt vorher unter "Danach". Der Schalter ist derselbe wie auf der Seite.
- **Lehrerkosten** der Rangstufen fehlen in den Daten: es steht keine Zahl da, nie "0".
- **Verzauberkunst** braucht ein Item als Ziel; der Text bleibt gleich. Runenruten nennt der Weg noch nicht (Frage 5).
- **Item- und Rezeptnamen**, die das Spiel noch nicht geladen hat: nachladen und auffrischen, nie "Item 2996".

**Spielzustand**
- **Kampf und Bosskampf:** die Rechnung wartet (wie die Seite). Das Fenster bleibt mit dem letzten Stand stehen, grau "rechnet nach dem Kampf weiter". Es ist ein einfaches Fenster ohne geschützte Teile, also keine Sperre.
- **Händlerfenster F-368:** es zählt den nächsten Schritt jedes Wegs, den man in der Sitzung geöffnet hat. Mit dem Levelfenster wäre das jeder Beruf, den man nur kurz ansieht. Darum zählt ein Weg
  erst, wenn das Levelfenster ihn gezeigt hat und nicht mit dem X geschlossen wurde (Frage 4).
- **`/reload` mit offenem Fenster, Login, Twinks:** der Rang kommt immer vom gespielten Charakter; Platz und Minimieren gelten für den Account.
- **Beruf verlernt oder neu gelernt:** F-375 vergisst den alten Stand, das Fenster zeigt den neuen oder verschwindet.
- **Schlachtfeld, Instanz, ohne Gilde:** nichts Besonderes, es wird nichts gesendet.
- **Client auf Englisch:** alle Texte über `L`; Rezepte und Items aus dem Client.
- **TBC und Era, Modul Berufe aus:** das Fenster gibt es nicht.
- **Andere Oberflächen-Addons:** Amisia fasst das Berufsfenster nicht an (keine Hooks, keine Knöpfe darin), es liest nur dessen Kante.

## Missbrauch/Vertrauen

Nichts. Es kommt nichts von anderen Spielern hinein, und es geht nichts hinaus.

## Daten

- Neue Dateien im Modul Berufe: `Gear/LevelStep.lua` (nur Logik: aus Weg, Rang und Taschen wird "was ist jetzt dran", ohne Fenster prüfbar) und `UI/LevelWindow.lua`
  (Fenster und Ereignisse). Weil Dateien dazukommen, muss WoW nach dem Update einmal ganz neu starten.
- Einstellung `prof.levelWindow` (an). Fensterplatz `settings.levelWindow = { point, x, y, folded }`, wie `runTimerWindow`.
- `ProfRoute.lua`: `R.Get` bekommt einen Vermerk, ob der Weg am Händler zählt (F-368). Sonst bleibt die Rechnung unverändert.
- Ereignisse: `TRADE_SKILL_SHOW`, `TRADE_SKILL_CLOSE`, `TRADE_SKILL_DATA_SOURCE_CHANGED`, `BAG_UPDATE_DELAYED`, dazu Amisias `PROF_CHANGED`, `PROF_LISTS_CHANGED`, `AH_PRICES`, `SETTING`.
  Neu benutzt: `C_TradeSkillUI.OpenRecipe` (nur nach einem Klick). Beides kommt in den Selbsttest.
- Keine Nachrichtenart, keine Blob-Art, keine Exportzeile.

**Bauschritte**, jeder für sich prüfbar:
1. Logik "was ist jetzt dran" mit einem Test je Zeile der Tabelle oben und je Sonderfall unter "Rechnen", auch mit den echten Daten aller neun Berufe von Rang 1 bis 300.
2. Fenster mit Bildern aller Lagen, deutsch und englisch, in den Layoutregeln.
3. Öffnen, Schließen, Berufswechsel, Platz, Minimieren, Rechnen in Stücken.
4. Händlerfenster-Vermerk, Einstellung, Selbsttest, Dokumente.
5. Gegenprüfung durch einen zweiten Blick, volle Prüfung, dann in die Sammlung für 2.171.0.

**Was nur das Spiel zeigen kann:** ob das Auswählen eines Rezepts durch Amisia das Herstellen danach stört. Der Quellcode spricht nicht dagegen, beweisen kann es nur der Test. Stört es,
entfällt der Knopf; das Rezept steht dann nur mit Symbol und Namen da, alles andere bleibt.

## Offene Fragen

1. **Geht es von selbst auf?** Vorschlag: ja, bei jedem Beruf unter dem Höchstrang; abschaltbar.
2. **Wo steht es?** Vorschlag: rechts neben dem Berufsfenster, verschiebbar.
3. **Knopf "Im Berufsfenster zeigen"?** Vorschlag: ja, er wählt das Rezept nur aus.
4. **Zählt das Material des Levelfensters auch beim Händler** ("Fehlt dir noch")? Vorschlag: ja, solange du das Fenster nicht mit dem X schließt.
5. **Braucht Verzauberkunst in Forever die Runenruten?** Nur im Spiel zu sehen. Vorschlag: ohne Antwort bauen und später ergänzen.

## Entscheidungen

2026-12-25, Nutzer: "Passt, bauen" zu allen fünf Vorschlägen:
1. Es geht von selbst auf, bei jedem Beruf unter dem Höchstrang; abschaltbar.
2. Rechts neben dem Berufsfenster, verschiebbar.
3. Knopf "Im Berufsfenster zeigen": ja, er wählt das Rezept nur aus.
4. Das Material zählt beim Händler, solange das Fenster nicht mit dem X geschlossen wurde.
5. Runenruten: ohne Antwort gebaut, wird ergänzt, wenn Verzauberkunst sie in Forever braucht.

Beim Bauen dazugekommen (kein neuer Umfang): ein gekauftes, noch nicht benutztes Rezept steht als "Rezept benutzen" da; lehrt ein Lehrer Zwischenprodukt und Rezept,
stehen beide in einem Besuch; am Ende des Wegs holt "Herausgenommene zurück" weggelassene Rezepte wieder.

## Nachtrag 2026-12-27: Herstellen per Klick (F-379, D-289)

Der Nutzer will, dass ein Klick "automatisch bis zum perfekten Punkt" herstellt und das Fenster danach den nächsten Schritt anbietet und weitermacht. Statt "Im Berufsfenster zeigen" steht bei "Jetzt" und "Zuerst" der Knopf
"12 herstellen": ein Klick, eine Reihe, bis zum Rang. Danach macht ein Linksklick irgendwo in die Spielwelt mit dem nächsten Schritt weiter, bis man sich bewegt; ganz ohne Klick lässt das Spiel keine neue Reihe zu.
Neue Einstellung `prof.levelGo` "Levelfenster: weiter mit Klick in die Spielwelt", an. Keine Nachricht, nichts sonst gespeichert.
