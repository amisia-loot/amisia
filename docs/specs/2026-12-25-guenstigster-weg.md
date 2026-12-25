# Spec: Günstigster Weg mit echten Preisen, Reserve und Einkaufstour

Stand: 2026-12-25 · Status: freigegeben ·
Feature: F-377

## Ziel

Der Weg zum Höchstrang soll wirklich der billigste sein: mit den Preisen, die heute im Auktionshaus stehen, mit Händlerpreisen, und auch mit Rezepten, die man erst kaufen muss.
Danach führt Amisia den Spieler zum Einkaufen: wohin, was, wie viel, mit etwas Reserve, damit der Rang sicher erreicht wird. Gelöst ist es, wenn man nach einem Klick im Auktionshaus
nur noch dem Pfeil folgt und am Ende genug Material für den nächsten Abschnitt hat.

**Was heute fehlt** (nachgemessen am 2026-12-25 mit den ausgelieferten Daten):
- Preise holt Amisia nur für das, was im nächsten Schritt fehlt. Alle anderen Rezepte vergleicht der Weg mit Schätzungen. Mit anderen Preisen tauscht er bei fast allen Berufen zwei bis
  fünf seiner 7 bis 21 Rezepte.
- Rezepte, die es nur im Auktionshaus gibt, plant er nie ein. Im Versuch mit erfundenen Preisen (Rezept im Mittel 1 Gold) sank der ganze Weg in Schmiedekunst und Schneiderei
  um rund 40 bis 60 Prozent, in Lederverarbeitung um 26, in Erster Hilfe um 8, in Kochkunst, Alchimie, Verzauberkunst
  und Ingenieurskunst praktisch nicht. Wie viel es wirklich ist, zeigen erst echte Preise.
- Ohne Reserve reicht das Material nur in etwa 70 bis 86 Prozent der Schritte, in denen ein Punkt ausbleiben kann. Mit 5 Prozent mehr sind es 91 bis 99, mit 10 Prozent 96 bis 100
  (je 2000 Mal gewürfelt; ohne Schneiderei, die der Versuch nicht richtig abbildet).

## Was es tut

**1. Preise für den ganzen Beruf.** Am Auktionshaus steht "Preise für Schneiderei holen". Ein Klick fragt alles, was der Weg gebrauchen könnte: Materialien ohne Händler (29 bis 165 je Beruf)
und handelbare Rezepte (11 bis 191). Das sind ein bis vier Suchen zu je 100 Items, kein Scan des ganzen Auktionshauses. Ein Balken zeigt den Fortschritt, danach steht da, von wann die Preise sind.

**2. Preis für die Menge, nicht für das erste Stück.** 140 Stoffballen kosten nicht 140 Mal das billigste Angebot. Für die Materialien des gewählten Wegs (meist 12 bis 25) fragt Amisia darum
die Angebotsstufen ab und rechnet mit dem, was die gebrauchte Menge kostet. Ist zu wenig im Angebot, steht das da. Danach rechnet der Weg einmal nach.

**3. Der Weg rechnet mit allem.** Je Rezept: Material zum günstigeren von Händler und Auktionshaus, eigener Vorrat, Lehrerkosten und der Kaufpreis des Rezepts, beim Händler oder im
Auktionshaus. Ein Rezept wird nur gekauft, wenn der ganze Weg damit billiger wird. Unter "Leveln" stehen dafür drei Schalter: Lehrer (immer an), Händler, Auktionshaus.
Neue Preise ändern den Plan nicht von selbst (D-277): steht ein billigerer bereit, sagt es eine Zeile, "Mit den neuen Preisen etwa 3 Gold billiger: neu rechnen".

**4. Reserve.** Vorgabe 10 Prozent, wählbar 0, 5, 10 oder 15. Sie gilt nur für Schritte, in denen ein Punkt ausbleiben kann, dort mindestens eine Herstellung mehr. Bei orangen Rezepten ist jeder
Punkt sicher, da wäre sie verschenkt. Was übrig bleibt, zählt beim nächsten Schritt als Vorrat.

**5. Einkaufstour.** Der Knopf "Einkaufen gehen" (im Levelfenster und unter Leveln) macht aus der Liste Haltestellen: Auktionshaus, Briefkasten, Händler, Rezepthändler, Lehrer.
Eingekauft wird für den Abschnitt bis zum nächsten Lehrer; wählbar auch nur der nächste Schritt oder der ganze Weg. Das Levelfenster bleibt dabei ohne Berufsfenster offen und zeigt die
aktuelle Haltestelle: Ort, was dort zu holen ist und wie viel, mit Haken für Erledigtes. Der Pfeil zeigt hin und springt weiter, sobald alles da ist. "Überspringen" geht jederzeit.

**6. Beim Händler.** Auf der Tour kauft Amisia beim Ansprechen die richtige Menge von selbst, denn "Einkaufen gehen" war der Klick dafür. Der Chat sagt, was es gekostet hat. Ab 1 Gold je
Händler fragt es vorher. Außerhalb der Tour bleibt es beim Knopf wie heute.

**7. Im Auktionshaus.** Das Fenster daneben nennt je Zeile die Menge samt Reserve und den Preis; das Levelfenster sagt, mit welchem Stückpreis gerechnet wurde; "Suchen" zeigt das Item. Gekauft wird im Fenster des Spiels.
Amisia hört mit, was gekauft wurde, hakt es ab und schickt zum Briefkasten, bis es in den Taschen ist.

## Was es ausdrücklich nicht tut

- Kein Kauf im Auktionshaus durch Amisia. Der Preis kann sich zwischen Suche und Kauf ändern, das bestätigt der Spieler (D-280). Das Spiel verlangt dafür ohnehin einen echten Klick.
- Kein Scan des ganzen Auktionshauses: den gibt es je Account nur alle paar Minuten, und andere Addons brauchen ihn. Die gezielte Suche ist schneller und liefert, was der Weg braucht.
- Keine fremden Preise aus dem Netz, von anderen Addons oder der Gilde. Kein Verkaufen, keine Gewinnrechnung, kein "Gold verdienen".
- Kein automatisches Herstellen (D-285). Kein Kauf gegen Marken, Ruf oder Items.

## Abläufe

1. Im Auktionshaus "Preise für Schneiderei holen", einige Sekunden warten. Unter Leveln steht der neue Weg mit Kosten.
2. "Einkaufen gehen". Das Fenster zeigt: "Auktionshaus: 5 Materialien, 1 Rezept". Je Zeile "Suchen", im Fenster des Spiels kaufen, der Haken kommt von selbst.
3. "Briefkasten: 6 Sachen abholen". Der Pfeil zeigt zum nächsten.
4. "Händler: Grober Faden, 33 Stück". Beim Ansprechen gekauft: "33x Grober Faden für 3s 30c".
5. "Lehrer: 2 Rezepte lernen". Danach ist die Tour fertig, und das Fenster ist wieder das Levelfenster neben dem Berufsfenster.

## Abnahmekriterien

- Wenn du im Auktionshaus "Preise für <Beruf> holen" anklickst, dann läuft der Balken durch, und stichprobenweise stimmen Preise mit der Suche des Spiels überein.
- Wenn ein Rezept im Auktionshaus den Weg billiger macht, dann steht "Rezept kaufen (Auktionshaus)" mit Preis als Schritt da; mit ausgeschaltetem Schalter fehlt es, und der Weg kostet mehr.
- Wenn du "Einkaufen gehen" anklickst, dann zeigt der Pfeil zur ersten Haltestelle und springt weiter, sobald dort alles gekauft ist.
- Wenn du auf der Tour den richtigen Händler ansprichst, dann hast du danach die angezeigte Menge samt Reserve, und der Chat nennt den Preis; über 1 Gold fragt Amisia vorher.
- Wenn du etwas im Auktionshaus kaufst, dann bekommt die Zeile einen Haken und wird nicht noch einmal verlangt, auch nicht nach `/reload`, bis es aus dem Briefkasten geholt ist.

## Sonderfälle

**Preise**
- **Lockangebote und Ausreißer:** gerechnet wird mit dem Mengenpreis; ein einzelnes Billigangebot ändert ihn kaum. Unter dem, was ein Händler zahlt, zählt kein Preis (D-280).
- **Rezept nicht im Angebot:** es wird nicht eingeplant. Ist es beim Kaufen weg oder viel teurer als gerechnet, sagt das Fenster es und bietet den Weg ohne dieses Rezept an.
- **Alte Preise:** Materialien zählen 14 Tage wie bisher, Rezepte nur 2, weil oft nur ein einziges Angebot da ist. Das Alter steht immer dabei.
- **Das Spiel bremst** (höchstens 100 Einzelsuchen je Minute) oder ein anderes Addon sucht gerade: Amisia wartet und macht weiter. Geht das Fenster zu, bleibt behalten, was schon da ist.
- **Nie im Auktionshaus gewesen:** der Weg rechnet mit Schätzungen wie heute und sagt das deutlich.

**Weg**
- **Rechenzeit:** mit Rezepten aus dem Auktionshaus dauerte die Rechnung im Testlauf bis zu dreimal so lange (höchstens 0,54 statt 0,18 Sekunden). Sie läuft in Stücken zu 8 ms (D-247), nie im
  Kampf, und nur auf Anlass. Ein Skillpunkt rechnet weiter nur Mengen nach.
- **Rezept gekauft, aber noch nicht gelernt, zu niedriger Rang, gehört der anderen Fraktion oder braucht Ruf:** wie heute, "Rezept benutzen" oder nicht eingeplant.
- **Gebundene Rezepte** stehen nie im Auktionshaus: die Daten bekommen dafür ein Kennzeichen (rund 1000 von 1959 Rezepten sind handelbar).

**Einkaufen**
- **Reihenfolge:** erst das Auktionshaus (es entscheidet, ob ein Rezept zu haben ist), dann Briefkasten, dann nach Nähe. Verkauft ein Händler mehreres, wird es ein Halt.
- **Anderer Kontinent, Schiff, fremde Hauptstadt:** Haltestellen auf dem eigenen Kontinent zuerst; für die anderen sagt eine Zeile, wo sie sind.
- **Händler hat zu wenig, Taschen voll, Gold reicht nicht:** gekauft wird, was geht; der Rest bleibt stehen und sagt, warum.
- **Packungen:** aufgerundet auf volle Packungen (F-368). **Bank und Twinks:** was dort liegt, wird zuerst genannt ("40 in der Bank holen"), bevor gekauft wird.
- **Doppelt kaufen:** Gekauftes zählt als unterwegs, bis es in den Taschen liegt; wird die Post nicht geholt, noch nach drei Tagen.
- **Herstellliste und Gildenaufträge** laufen mit, wenn sie dasselbe Material brauchen; die Tour kauft aber nur für den Weg.
- **Tour unterbrochen** (Login, `/reload`, Dungeon, Kampf): sie bleibt stehen und geht weiter. Im Kampf ändert sich nichts. Mit dem X endet sie.
- **Ohne das Modul Dungeons & Raids** gibt es keinen Pfeil: Ort und Mengen stehen trotzdem da. Der Pfeil geht zurück auf das alte Ziel, wenn vorher eins gesetzt war.
- **Client auf Englisch, TBC und Era:** Texte übersetzt; Berufe gibt es nur in Forever.

## Missbrauch/Vertrauen

Nichts kommt von anderen Spielern, und nichts geht hinaus. Gefahr ist nur falsch ausgegebenes Gold: gekauft wird allein beim Händler, allein auf der Tour, zum gezeigten Preis, höchstens die
gezeigte Menge, ab 1 Gold nach Rückfrage (D-279). Teurer als gezeigt heißt nicht kaufen.

## Daten

- `AmisiaDB.prices` wie bisher, dazu die Preise handelbarer Rezepte und je Tagespreis, was ein Stück im Durchschnitt der gebrauchten Menge kostet.
- `AmisiaDB.prof.lists[<Charakter>].tour`: Beruf, Abschnitt, übersprungene Halte, was gekauft und noch in der Post ist, mit Zeit.
- Einstellungen: `prof.reserve` (10), `prof.tourBuy` (an), `prof.tourSpan` ("bis zum nächsten Lehrer"). Der Schalter "Auktionshaus" steht wie "auch Händler" in `settings.professions`.
- Erzeugte Daten: Kennzeichen "handelbar" je Rezept aus der Clienttabelle; Auktionatoren und Briefkästen mit Ort aus QuestieDB (schon genutzt, GPL-3.0).
- Ereignisse neu: `COMMODITY_PURCHASED`, `AUCTION_HOUSE_PURCHASE_COMPLETED`, `MAIL_INBOX_UPDATE`. Keine Nachrichtenart, keine Exportzeile.

**Bauschritte.** Jeder bringt für sich schon etwas und wird einzeln geprüft und committet:
1. Reserve. Klein, hilft sofort, auch ohne Auktionshaus.
2. Preise für den ganzen Beruf und Mengenpreis.
3. Rezepte aus dem Auktionshaus im Weg, mit Schalter und dem Hinweis "neu rechnen". Beweis: an vielen erfundenen Preislisten ist der Weg nie schlechter als ohne den Schalter (nach seinem Maß, das neben Gold auch die Zahl der Herstellungen wertet).
4. Einkaufstour mit Haltestellen, Pfeil und Kaufen beim Händler.
5. Mithören der Käufe, Briefkasten.
Nach jedem Schritt spielt ein Testlauf nach, was Amisia sagt (wie bei F-376): er muss mit dem gekauften Material ankommen und darf nichts doppelt kaufen. Am Ende ein zweiter Prüfer.

**Was nur das Spiel zeigen kann:** wie schnell das Auktionshaus antwortet, ob es Angebotsstufen für alle Materialien nennt und ob Gekauftes in der Post landet oder direkt in der Tasche.
Kommt es direkt an, entfällt der Halt am Briefkasten von selbst, denn gezählt werden die Taschen.

## Offene Fragen

1. **Beim Händler von selbst kaufen?** Vorschlag: ja, aber nur auf der gestarteten Einkaufstour, ab 1 Gold mit Rückfrage.
2. **Wie viel Reserve?** Vorschlag: 10 Prozent, nur wo ein Punkt ausbleiben kann.
3. **Wie weit im Voraus einkaufen?** Vorschlag: bis zum nächsten Lehrer.
4. **Rezepte aus dem Auktionshaus einplanen?** Vorschlag: ja, sobald Preise da sind; abschaltbar.

## Entscheidungen

2026-12-25, Nutzer: "Passt, bauen" zu allen vier Vorschlägen:
1. Beim Händler kauft Amisia von selbst, aber nur auf der gestarteten Tour, ab 1 Gold nach Rückfrage.
2. Reserve 10 Prozent, nur wo ein Punkt ausbleiben kann.
3. Eingekauft wird bis zum nächsten Lehrer.
4. Rezepte aus dem Auktionshaus werden eingeplant, sobald Preise da sind; abschaltbar.

Beim Bauen vereinfacht: statt einer Preisgrenze je Zeile steht der Stückpreis da, mit dem gerechnet wurde; gespeichert wird ein Durchschnitt statt der einzelnen Angebotsstufen.
