# Features

Was Amisia kann (Addon und Seite), seit welcher Version, wie weit es geprüft ist und wie der Nutzer es
im Spiel prüft. Eine Zeile pro Feature, keine Fehlerbehebungen: ein Fix gehört zu seinem Feature.
`tools/features.py` liest diese Datei, `python3 tools/build.py testlist` macht daraus die Testliste,
`python3 tools/build.py tested F-xxx` trägt ein Ergebnis ein, `build.py release` zeigt am Ende die
Prüfungen der neuen Version. `tools/tests/test_features.py` prüft das Format.

## Format

```
### F-012 Kurzer deutscher Titel
- Version: 2.13.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du ..., dann ...
- Notiz: ...
```

- **Kennung:** `F-` und drei Ziffern, fortlaufend und für immer fest (auch wenn das Feature entfällt:
  dann Notiz "entfernt in X.Y.Z" statt löschen). Ein neues Feature bekommt die nächste freie Nummer,
  auch wenn es in einem anderen Abschnitt steht.
- **Version:** das Release, das das Feature (in seiner heutigen Form) brachte. Ändert ein Release ein
  Feature so, dass es neu geprüft werden muss, bekommt es die neue Version und wieder `gebaut`.
  Seitenfeatures tragen die Addon-Version, mit der sie live gingen (die Seite hat keine eigene).
  `-` nur bei `geplant`.
- **Status**, genau eines von:
  - `geplant`: beschlossen, noch nicht gebaut (meist mit Spec unter `docs/specs`);
  - `gebaut`: in einem Release, noch niemand hat es im Spiel geprüft;
  - `im Spiel geprüft (JJJJ-MM-TT)`: der Nutzer hat bestätigt, dass es im Spiel klappt;
  - `im Raid bewährt (JJJJ-MM-TT)`: in einem echten Raid oder einer echten Gruppe benutzt.
- **Braucht** (nur wenn nötig): `Gruppe`, `Gilde` und/oder `Raid`, mit Komma getrennt. Solche Features
  lassen sich allein nicht prüfen: Gruppen ab dem Start von WoW Forever am 2026-11-04, Raids ab
  2026-12-09 (DECISIONS D-32). Die Testliste zeigt sie erst mit `--all`.
- **Prüfung:** 1 bis 5 Zeilen "Wenn ..., dann ...", konkret und im Spiel (oder auf der Seite) prüfbar,
  mit den echten Befehlen, Knöpfen und Seitennamen.
- **Notiz** (beliebig oft): Belege für einen Status, Grenzen, Verweise.
- Andere Zeilen innerhalb eines Eintrags sind ein Fehler (der Test nennt die Zeile).

## Addon: Grundlagen
### F-305 Charaktere mehrerer Accounts in einer Übersicht
- Version: 2.144.0
- Status: gebaut
- Prüfung: Wenn du auf Account 1 unter Charaktere > Accounts "Code kopieren" drückst und den Text auf Account 2 dort unter "Code einfügen" übernimmst, dann stehen die Charaktere von Account 1 in der Übersicht, mit "Account 2" in der zweiten Zeile, und zählen bei "Gold gesamt" mit.
- Prüfung: Wenn danach ein Charakter von Account 1 ein Item auf der Bank hat, dann nennt ihn auf Account 2 der Tooltip dieses Items mit Anzahl und Account.
- Prüfung: Wenn beide Accounts online und in derselben Gilde sind und du auf einem "Account koppeln" drückst und den Namen des anderen eingibst, dann stehen dort eine Chatzeile und auf der Seite Accounts die Anfrage mit derselben Zahl (zwei Clients).
- Prüfung: Wenn du die Anfrage anklickst und "Koppeln" drückst, dann stehen nach spätestens einer Minute auf beiden Accounts die Charaktere des anderen.
- Prüfung: Wenn sich danach auf einem Account das Gold ändert, dann steht der neue Betrag nach höchstens drei Minuten auch auf dem anderen, solange beide außerhalb von Kampf und Instanzen sind.
- Notiz: Spec `docs/specs/2026-12-14-charaktere-mehrere-accounts.md`, DECISIONS D-229. Nur an selbst gekoppelte Accounts, nie an die Gilde; ohne gemeinsame Gilde bleibt der Code. Neue Dateien: WoW einmal ganz neu starten.

### F-292 Modul Charaktere: alle eigenen Charaktere auf einer Seite
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du den Reiter "Charaktere" öffnest, dann stehen dort alle deine Charaktere, die Amisia schon kennt; die noch nicht neu eingeloggten haben "-" bei Gold.
- Prüfung: Wenn du dich mit einem Twink einloggst, seine Bank und den Briefkasten öffnest, dich ausloggst und zurück wechselst, dann zeigt seine Zeile Gold, freie Plätze, Haltbarkeit und Ruhe (mit "etwa"), und "Gold gesamt" zählt ihn mit.
- Prüfung: Wenn du auf seine Zeile klickst, dann siehst du Ort, Gasthaus, Berufe, Raid-IDs, Abklingzeiten, Post mit Ablauf und die angelegte Ausrüstung; ein Rechtsklick auf die Zeile heftet ihn oben an, blendet ihn aus oder vergisst ihn nach einer Rückfrage.
- Prüfung: Wenn ein Charakter eine Raid-ID oder eine Berufs-Abklingzeit hat, dann steht sie auf der Seite "IDs & Abklingzeiten" mit Reset oder Restzeit.
- Prüfung: Wenn ein Twink ausgeruht ist und du dich nach einigen Stunden mit ihm einloggst, dann liegt der neue Wert bei "Ruhe" nahe an dem, der vorher mit "etwa" dort stand.
- Notiz: Spec `docs/specs/2026-12-12-charaktere.md`, DECISIONS D-219. Eigenes Addon `Amisia_Characters`, seit 2.182.0 ab Werk aus (D-307): an unter Einstellungen > Module, dann `/reload`; auch `/amisia charaktere`. Auf der Übersicht im Reiter Raid steht die Karte "Charaktere", nach dem Login eine Chatzeile, wenn Post mit Inhalt in höchstens 3 Tagen abläuft.
- Notiz: Einmal auf dem PC die Verknüpfung des neuen Ordners anlegen und WoW ganz neu starten; `/reload` reicht nicht.
- Notiz: `/amisia selbsttest` zeigt in der Zeile "Charaktere", was das Spiel zu Gold, Ruhe, Taschen, Bank und Post antwortet.

### F-293 Wer von deinen Charakteren hat das Item: Seite Gegenstände und Tooltip
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite "Gegenstände" einen Stoff suchst, den ein Twink auf der Bank hat, dann steht dort sein Name mit Anzahl und "Bank".
- Prüfung: Wenn du mit der Maus auf so ein Item gehst, dann nennt der Tooltip "Deine Charaktere" mit der Summe und je Charakter eine Zeile, höchstens sechs.
- Prüfung: Wenn du ein Item nur in den eigenen Taschen hast, dann kommt keine solche Zeile dazu.
- Prüfung: Wenn du im Suchfeld des Hauptfensters den Namen eines Twinks oder eines seiner Items tippst, dann steht unter "Deine Charaktere" ein Treffer, und ein Klick öffnet ihn.
- Notiz: Spec `docs/specs/2026-12-12-charaktere.md`, DECISIONS D-219. Bank und Post kennt Amisia erst, wenn der Charakter sie einmal geöffnet hat; Nachnahme zählt nicht. Die Gildenbank steht daneben, zählt aber nicht zur Summe.

### F-296 Bossbilder für Council of Thorns und erneutes Fragen nach fehlenden Bildern
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids Hyjal Summit öffnest, dann hat Council of Thorns ein rundes Bild (Ältester Sendariel) statt des Totenkopfs.
- Prüfung: Wenn du dort einige Sekunden wartest oder die Seite neu öffnest, dann hat auch Valdrus Schwarzdorn ein Bild, falls das Spiel eins kennt; sonst steht unter `/amisia selbsttest` > Bossbilder `250079=-/…`.
- Notiz: 2026-12-11, Nutzer mit Bild der Hyjal-Bossliste: "hier fehlen noch protaits suche sie wo auch immer du willst". Council of Thorns ist im Spiel Basaltus (250080), den der Client nicht kennt; sein Rat hat Ältester Sendariel (250082), den er kennt. Valdrus kennt der Client mit Namen, eine einzige abgelaufene Nachfrage setzte ihn aber für die ganze Sitzung auf "kein Bild". Anzeige-IDs der Hyjal-Bosse hat keine offene Quelle (EG Link, ForeverDB, Drop Tables, AllTheThings). D-222.

### F-295 Beute nach Dropchance oder Qualität, Set-Marken zeigen ihre Set-Teile
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids > Onyxias Hort rechts im Kopf des Bosses auf "Qualität" klickst, dann stehen die epischen Items oben; ein Klick auf "Dropchance" stellt die alte Reihenfolge her, und die Wahl bleibt nach `/reload`.
- Prüfung: Wenn du dort auf "Verderbter Helm der Schildwache" klickst, dann klappen darunter sechs Helme auf, je mit Klasse und Spec (Paladin dreimal, Schurke, Priester zweimal), deine Klasse zuerst; ein zweiter Klick klappt sie zu.
- Prüfung: Wenn du auf so einem Helm mit der Maus stehst, dann zeigt der Tooltip das Set-Teil mit seinen Werten; der Stern setzt es auf die Wunschliste, Strg-Klick zeigt die Anprobe.
- Prüfung: Wenn du im Kopf deine Spec wählst, dann steht nur noch die Marke deiner Klasse da und darunter nur das Teil deiner Spec; bringt es dir etwas, steht der Zuwachs schon an der Marke.
- Notiz: DECISIONS D-221. 2026-12-12, Nutzer mit Bild von Onyxia: "können wir auch einstellen das wir nach quali oder drop rate sortieren können und wenn man auf tier kopf token klick das richtige items für die specs sieht". Gilt für alle 18 Marken (auch Hyjal Summit).

### F-294 Bosse auf der Dungeonkarte markieren, die du töten willst
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du auf der kleinen oder großen Dungeonkarte einen Boss rechts anklickst, dann trägt er einen Totenkopf an der Ecke, bekommt den goldenen Rand als nächster Boss und unter der Karte steht "Markierte Bosse: 0/1 · als Nächstes ..."; ein zweiter Rechtsklick nimmt die Markierung weg.
- Prüfung: Wenn du in der Dungeon-Leiste "Bosse" öffnest und einen Boss rechts anklickst, dann steht dort derselbe Totenkopf davor wie auf der Karte; "Markierungen löschen" am Ende der Liste nimmt alle weg.
- Prüfung: Wenn du alle markierten Bosse getötet hast, dann steht unter der Karte "Alle markierten Bosse besiegt", und keiner ist mehr der nächste.
- Prüfung: Wenn du `/reload` machst oder den Dungeon neu betrittst, dann sind die Markierungen noch da; auf einem anderen Charakter nicht.
- Notiz: DECISIONS D-220. Baut auf F-291 auf. Mit eingeschalteter "Position" steht unter der Karte statt der Zahl der Weg zum nächsten markierten Boss.

### F-290 Eigene Position auf der Dungeonkarte
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du in Orgrimmar oder Stormwind `/amisia selbsttest position` eingibst (oder in den Einstellungen unter "Dungeonkarte" auf "Position testen" klickst) und tust, was der Chat sagt, dann steht nach gut 20 Sekunden im Chat "Position: auf etwa ... m genau" mit höchstens 3 m und "Dein verfolgtes Ziel ist zurück.", wenn du vorher eine Quest verfolgt hast.
- Prüfung: Wenn du in Ragefireabgrund unter Dungeons & Raids den Reiter Karte öffnest, "Position" einschaltest und zu Oggleflint läufst, dann steht nach kurzer Zeit ein Punkt am Eingang, läuft mit und erreicht Oggleflints Bild, wenn du bei ihm stehst.
- Prüfung: Wenn du dabei die Kamera steil nach unten stellst, dann bleibt der Punkt an der richtigen Stelle oder wird blass; er springt nie an einen falschen Ort.
- Prüfung: Wenn ein Kampf beginnt, dann wird der Punkt blass und unter der Karte steht "Im Kampf pausiert"; nach dem Kampf läuft er weiter, ohne Fehlermeldung und ohne "blockiert".
- Prüfung: Wenn du vorher eine Quest verfolgt hast und die Karte schließt, dann zeigt das Spiel wieder seinen Pfeil zu dieser Quest.
- Notiz: Wenn du in Burg Schattenfang oder Scholomance an einer Stelle stehst, an der zwei Ebenen übereinander liegen, dann steht unter der Karte "Ebene 1? Wähle deine mit den Pfeilen.", und nach einem Klick auf deine Ebene bleibt der Punkt dort.
- Notiz: Spec `docs/specs/2026-12-12-live-position-dungeons.md`, DECISIONS D-218 (Ausnahme zu D-62), ergänzt D-210. Standard aus ("Eigene Position in Dungeons zeigen"). Bisher nur gegen eine simulierte Kamera geprüft, nicht im Spiel.
- Notiz: Nach dem Update WoW einmal ganz schließen und neu starten; `/reload` reicht nicht (neue Dateien, neue Tastenbelegung).
- Notiz: Bitte auch einmal `/amisia selbsttest position kampf` vor einem Kampf im Dungeon eingeben: Amisia liest dann 15 Sekunden mit und schaltet nichts um. Danach den Spielstand wie gewohnt (`/reload` oder Ausloggen); auf dem N100 liest `tools/pos_replay.py` die Messungen, `build.py errors` zeigt blockierte Aktionen.

### F-321 Gezeichnete Karten der alten Dungeons
- Version: 2.157.0
- Status: gebaut
- Prüfung: Wenn du die Karte der Todesminen öffnest, dann siehst du die gezeichnete Karte des Spiels mit Bossbildern, Eingang und Weg; ein Klick auf die Tür in der Gießerei öffnet die Eiserne Bucht.
- Prüfung: Wenn du Schwarzfelstiefen, Düsterbruch oder die Schwarzfelsspitze öffnest und mit den Pfeilen durch die Ebenen blätterst, dann stehen die Bosse in ihren Räumen und der Weg läuft in den Gängen.
- Prüfung: Wenn du unter "Stil der Karten" auf "Spielgrafik" stellst, dann kommen die alten Karten mit ihren Ebenen sofort zurück.
- Prüfung: Wenn du mit "Position" und "Folgen" in einem Dungeon mit mehreren Karten in den nächsten Teil läufst, dann wechselt die Karte mit.
- Notiz: DECISIONS D-241. 18 Instanzen, 51 Karten. Höhlen des Wehklagens und Forevers neue Dungeons behalten die Spielgrafik; Burg Schattenfang hat keinen Weg.

### F-402 Ruf und Währungen aller Charaktere
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn du unter Charaktere die Seite "Ruf & Währungen" öffnest, dann steht je Fraktion eine Zeile und je Charakter sein Rang in Farbe; die Maus auf dem Rang zeigt den genauen Stand, und er stimmt mit dem Ruffenster des Spiels überein.
- Prüfung: Wenn du oben auf die Münze klickst, dann stehen dort deine Währungen mit der Summe aller Charaktere.
- Prüfung: Wenn du bei einem Charakter das Symbol "Ruf & Währungen" wählst, dann steht dort nur seine Liste.
- Notiz: Spec `docs/specs/2026-12-29-charaktere-auktionen-ruf.md`, DECISIONS D-308. Jeder Charakter erscheint, sobald du ihn einmal mit eingeschaltetem Modul gespielt hast. Neue Dateien: WoW einmal ganz neu starten.

### F-401 Eigene Auktionen je Charakter
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn du etwas ins Auktionshaus stellst, ein paar Sekunden wartest und dann Charaktere > Übersicht > Taschen & Post öffnest, dann steht in der Spalte "AH" die Zahl deiner laufenden Auktionen.
- Prüfung: Wenn du den Charakter anklickst und "Post & Auktionen" wählst, dann stehen dort Item, Anzahl, Sofortkaufpreis und wann die Auktion endet.
- Prüfung: Wenn du mit einem anderen Charakter auf der Seite Gegenstände das Symbol "Auktionshaus" wählst, dann stehen dort die Items, die gerade verkauft werden, mit dem Namen des Verkäufers.
- Prüfung: Wenn eine Auktion abgelaufen oder verkauft ist, dann ist die Zahl orange, bis du mit dem Charakter den Briefkasten geöffnet hast.
- Notiz: DECISIONS D-308. Amisia stellt nichts ein, kauft nichts und bricht nichts ab. Wird etwas verkauft, während du nicht am Auktionshaus bist, zählt es bis zum angegebenen Ende oder deinem nächsten Besuch dort weiter.

### F-420 Auktionshaus: Kaufmenge einstellen, Levelfenster auch ohne Tour und ohne Berufsfenster
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn im Levelfenster am Auktionshaus "64x Gromsblut für ... kaufen" steht, dann steht darüber "Menge" mit einem Feld; tippst du 30 ein oder klickst auf die Pfeile, dann nennt der Knopf gleich "30x Gromsblut" mit dem neuen Preis.
- Prüfung: Wenn du dann auf den Knopf klickst, dann kauft Amisia genau 30, der Knopf nennt danach das nächste Material, und Gromsblut steht mit 34 Stück weiter auf der Liste und kommt zuletzt wieder dran.
- Prüfung: Wenn du unter Einstellungen > Berufe "Levelfenster auch am Auktionshaus" einschaltest und das Auktionshaus öffnest, ohne Berufsfenster und ohne Tour, dann kommt das Levelfenster mit "Das fehlt dir noch", den Materialien und "Preise holen"; schließt du das Auktionshaus, geht es wieder weg.
- Prüfung: Wenn du zwei Berufe unter dem Höchstrang hast, denen etwas aus dem Auktionshaus fehlt, dann wechselt "Anderer Beruf" zwischen ihnen.
- Prüfung: Wenn du das Fenster dort mit dem X schließt, dann bleibt es bis zum nächsten Öffnen des Auktionshauses weg.
- Notiz: DECISIONS D-318 (ergänzt D-312). Mehr als fehlt, lässt sich nicht einstellen. Bisher nur gegen den nachgebauten Client geprüft.

### F-421 Statistik: eine Raid-ID zählt als ein Raid, Zufallsraids bleiben draußen
- Version: 2.182.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du als Offizier die Seite Statistik mit "Alle Raids" öffnest, dann steht Vulo Vultrox bei der Teilnahme auf 100 % (9/9) und bei der Serie auf 9, und oben steht "9 Raids · 12 mit allen Gruppen".
- Prüfung: Wenn eine Gruppe ihren Raid an einem zweiten Abend vor dem ID-Reset fortsetzt, dann sinkt die Teilnahme der anderen Gruppe dadurch nicht.
- Prüfung: Wenn du bei Spielern der anderen Gruppe auf "Bosse" schaust, dann zählen auch die Bosse ihrer Raids vom 14.12. und 21.12. mit.
- Prüfung: Wenn ein Raider mit Amisia in einen Zufallsraid mit weniger als 5 aus der Gilde geht, dann taucht dieser Raid danach bei den Offizieren weder unter Vergaben noch in der Statistik auf.
- Notiz: DECISIONS D-319, ändert D-317. Nachgerechnet am Spielstand vom 2026-12-30: 9 Raids, 47 Spieler, Teilnahme und Serie stimmen mit einer unabhängigen Rechnung aus den Rohdaten überein. Im Spiel noch nicht geprüft.

### F-419 Statistik: die Raids aller Gruppen zählen, mehrere Raids eines Abends heißen Raid 1, 2, 3
- Version: 2.182.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn an einem Abend zwei Zehnergruppen raiden und du als Offizier die Seite Statistik öffnest, dann stehen dort auch die Spieler der anderen Gruppe mit Items, MS, OS und SR, und oben steht zum Beispiel "1 Raid · 2 mit allen Gruppen".
- Prüfung: Wenn ein Spieler nur in einer der beiden Gruppen war, dann steht seine Teilnahme für den Abend bei 100 %, nicht bei 50 %.
- Prüfung: Wenn du auf der Seite Vergaben den Raid wählst, dann heißen die Raids eines Abends "Raid 1", "Raid 2", nicht mehr "Gruppe 1", "Gruppe 2".
- Prüfung: Wenn der Offizier einer Gruppe vor dem Ende geht und ein Raider mit Amisia bleibt, dann stehen die Vergaben danach trotzdem beim Raid, und der Tooltip rechts nennt den Raider, von dem sie stammen.
- Prüfung: Wenn du einen Spieler der anderen Gruppe würfeln lässt, dann ist sein Plus-Eins nicht höher als vorher: fremde Raids zählen dafür weiter nicht.
- Notiz: DECISIONS D-317, ändert D-260 und D-315. Bosskills fremder Raids reisen erst mit dieser Version mit, bei älteren gelten die Bosse der Vergaben (F-421). Ein Raider sieht weiter nur, was er selbst aufgenommen hat.

### F-418 Levelfenster: Umschalt-Klick auf ein Material sucht und kauft es im Auktionshaus
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn du im Levelfenster mit der Maus auf ein fehlendes Material gehst, dann zeigt der Tooltip das Item und den Hinweis auf den Umschalt-Klick am Auktionshaus.
- Prüfung: Wenn du bei offenem Auktionshaus mit Umschalt auf das Material klickst, dann steht es in der Trefferliste des Spiels, und unter dem Material steht kurz darauf "zusammen ..." mit dem Preis für die fehlende Menge.
- Prüfung: Wenn du danach noch einmal mit Umschalt klickst, dann kauft Amisia genau diese Menge zum genannten Preis, und im Chat steht "Gekauft: ...".
- Prüfung: Wenn du ohne Umschalt klickst, dann kommt wie bisher "Woher?", und es wird nichts gekauft.
- Notiz: DECISIONS D-312 (ergänzt). Geht mit und ohne Einkaufstour, solange das Levelfenster offen ist. Gekauftes zählt als unterwegs, bis es aus der Post genommen ist. Bisher nur gegen den nachgebauten Client geprüft.

### F-417 Loot-Tabelle: Charaktere und Plätze mit Itemstufe
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du unter Raid die Seite "Loot-Tabelle" öffnest (oder auf der Seite Beute auf "Loot-Tabelle" klickst), dann hat jeder Charakter eine Zeile mit der Zahl seiner Items und ihrer mittleren Itemstufe, und je Platz steht das Symbol des besten Items mit seiner Itemstufe; bei mehreren steht oben rechts die Zahl.
- Prüfung: Wenn du mit der Maus auf eine Zelle gehst, dann zählt der Tooltip alle Items dieses Platzes auf, mit Itemstufe, Boss und Datum; ein Klick auf die Zeile listet alle Items des Charakters darunter.
- Prüfung: Wenn du auf ein Platzsymbol im Kopf klickst, dann stehen die Charaktere mit den meisten Items dort oben.
- Prüfung: Wenn du oben einen Raid, eine Klasse oder "4 Wochen" wählst oder einen Namen suchst, dann zeigt die Tabelle nur das.
- Prüfung: Wenn jemand eine Set-Marke bekam, etwa "Verderbter Helm des Wächters", dann steht sie beim Kopf.
- Notiz: DECISIONS D-316. Nur auf Forever. Nur Offiziere sehen die Seite und den Link auf der Seite Beute, mit allen Charakteren aus allen Raidgruppen; in der Raider-Ansicht ist beides weg. Das neue Symbol in der Leiste erscheint erst nach einem Neustart des Spiels. Bisher nur gegen den nachgebauten Client und den Spielstand vom 2026-12-29 geprüft.

### F-416 Vergaben: jeder Raider mit Amisia liefert seinen Raid an die Offiziere
- Version: 2.181.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn in einer Raidgruppe kein Offizier mit Amisia war, aber ein Raider, dann steht sie spätestens eine Viertelstunde, nachdem ihr beide online und außerhalb der Instanz seid, auf der Seite Vergaben, und der Tooltip rechts sagt "Aufgenommen von einem Raider".
- Prüfung: Wenn du kurz nach dem Login `/reload` machst, dann kommt ein fehlender Raid trotzdem nach, spätestens nach etwa einer halben Stunde mit einem Offizier, der ihn hat.
- Notiz: DECISIONS D-315, ergänzt F-357. Beide Seiten brauchen diese Version, damit Raids von Raidern ankommen.

### F-414 Charaktere: Taschen, Bank und Post als Symbole nach Art des Items
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du unter Charaktere > Gegenstände "Alle Orte", "Taschen", "Bank" oder "Post" wählst und das Suchfeld leer ist, dann stehen die Items als Symbole da, in Gruppen mit Überschrift ("Handwerkswaren (37)", "Rüstung (12)" ...), in jeder Gruppe die beste Qualität zuerst, mit der Anzahl unten rechts.
- Prüfung: Wenn du mit der Maus auf ein Symbol gehst, dann nennt der Tooltip das Item und welcher Charakter wie viele davon wo hat; ein Klick öffnet das Menü, Umschalt-Klick verlinkt es.
- Prüfung: Wenn du oben einen Charakter, "ab blau" oder einen Platz wählst, dann bleiben nur die passenden Symbole stehen.
- Prüfung: Wenn du etwas ins Suchfeld tippst, dann steht wieder die Liste mit Namen, Anzahl und Besitzern da; leerst du es, kommen die Symbole zurück.
- Notiz: Nutzer im Sprachanruf 2026-12-29 ("auch irgendwie so 'ne Raster", "besser sortieren und besser anzeigen"). Die Gruppen heißen so, wie das Spiel die Art des Items nennt; ein Item, das nur die Gildenbank hat, ist blasser. Bisher nur gegen den nachgebauten Client geprüft.

### F-413 Eigene Notiz als eigenes Fenster, beide Notizfenster nur als Text
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du unter Raid- und Gruppen-Notiz rechts neben "Eigene Notiz" auf "Fenster zeigen" klickst (oder `/amisia notiz eigene` eingibst), dann öffnet sich ein eigenes Fenster nur mit deiner Notiz, und es ändert sich mit, während du schreibst.
- Prüfung: Wenn die Maus nicht über einem Notizfenster ist, dann steht nur der Text da, ohne Rahmen, Titel und Hintergrund; gehst du mit der Maus darüber, dann erscheinen Rahmen und Knöpfe, und du kannst es verschieben und die Größe ändern.
- Prüfung: Wenn du ein Fenster mit dem Schloss sperrst, dann bringt die Maus nur noch Schloss und Schließen, und Klicks auf den Text gehen in die Spielwelt.
- Prüfung: Wenn du beide Fenster verschiebst und `/reload` machst und sie wieder öffnest, dann steht jedes an seiner Stelle.
- Prüfung: Wenn du in den Einstellungen "Notizfenster: nur der Text" ausschaltest, dann haben beide Fenster wieder Rahmen und Hintergrund.
- Notiz: DECISIONS D-314 (ändert D-126). Bisher nur gegen den nachgebauten Client geprüft.

### F-412 Berufe: der Schritt "Zum Lehrer" nennt nur einen Lehrer, der die Stufe wirklich beibringt
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du mit einem Hordecharakter Alchimie auf 225 hast und das Levelfenster "Fachmann lernen (bis 300)" zeigt, dann steht dort Rogvar in den Sümpfen des Elends (Allianz: Kylanna Windwhisper in Feralas), nicht mehr ein Lehrer in der Hauptstadt.
- Prüfung: Wenn du bei dem genannten Lehrer stehst, dann bietet er die Stufe auch an. Tut er es nicht, melde Beruf, Stufe und Lehrer.
- Prüfung: Wenn du Kochen, Erste Hilfe oder Angeln auf 150 hast, dann heißt der Schritt "Buch kaufen" mit dem Händler als Wegpunkt; auf 225 heißt er "Quest machen" mit dem Questgeber.
- Prüfung: Wenn du unter Berufe > Übersicht bei "Nächste Lehrer" mit der Maus auf den Kartenknopf gehst, dann steht dort "Er lehrt bis Rang ...", und bei einem eigenen Beruf ist es der Lehrer für deine nächste Stufe.
- Notiz: DECISIONS D-313. Die Stufen von 296 Lehrern stammen aus den Forever-Daten von AllTheThings; im Spiel gelesen ist bisher keine Stufe. Verzauberkunst bis 300 lehrt nur Annora in Uldaman, der Wegpunkt zeigt auf den Seiteneingang im Ödland. Bisher nur gegen den nachgebauten Client geprüft.

### F-411 Einkaufstour: im Auktionshaus Preise holen und mit einem Klick je Material kaufen
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du auf einer Einkaufstour am Halt "Auktionshaus" das Auktionshaus öffnest, dann heißt der Knopf im Levelfenster "Preise holen"; nach dem Klick zählt er die Suchen mit, und danach steht unter jedem Material "zusammen ..." mit dem Preis für die ganze Menge.
- Prüfung: Wenn du dann auf "106x Gromsblut für ... kaufen" klickst, dann kauft Amisia genau dieses Material zum genannten Preis, der Chat sagt "Einkaufstour: ... gekauft", und der Knopf nennt das nächste Material; nach dem letzten zeigt der Pfeil zum Briefkasten.
- Prüfung: Wenn von einem Material zu wenig im Angebot ist, dann steht dort "nur N im Angebot", der Knopf kauft diese N, und mit "Überspringen" geht die Tour ohne den Rest weiter.
- Prüfung: Wenn du auf den Knopf nicht klickst, dann wird nichts gekauft, und ohne gestartete Tour gibt es den Knopf nicht.
- Notiz: DECISIONS D-312 (ändert D-280 und D-286). Der erste Klick eines Besuchs fragt den ganzen Beruf ab; ist der Weg mit den neuen Preisen woanders billiger, steht das im Fenster. Wird ein Material zwischen Preis und Kauf teurer, kauft Amisia nicht und sagt es. Neue Datei: nach dem Update WoW einmal ganz neu starten. Bisher nur gegen den nachgebauten Client geprüft.

### F-410 Charaktere: angelegte Ausrüstung aller Charaktere als Raster
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du unter Charaktere > Gegenstände das Symbol "Getragen" wählst, dann siehst du ein Raster: links die Plätze von Kopf bis Wappenrock, je Charakter eine Spalte mit seinem Klassensymbol, in jeder Zelle das Symbol des Items im Rahmen seiner Qualität mit der Itemstufe; ein leerer Platz ist dunkel.
- Prüfung: Wenn du mit der Maus auf eine Zelle gehst, dann zeigt der Tooltip das Item und den Namen des Charakters; auf dem Klassensymbol stehen Name, Stufe und die durchschnittliche Itemstufe, ein Klick öffnet den Charakter.
- Prüfung: Wenn du mehr Charaktere hast, als nebeneinander passen, dann blättern die Pfeile rechts neben dem Suchfeld weiter, und oben rechts steht "1 bis 14 von N Charakteren"; ein breiteres Fenster zeigt mehr Spalten.
- Prüfung: Wenn du dort etwas ins Suchfeld tippst, dann kommt die Liste der getragenen Items zurück; leerst du es, steht wieder das Raster.
- Notiz: Nutzer im Sprachanruf 2026-12-29 mit einem Bild als Vorbild. Keine neuen gespeicherten Daten: Amisia kennt die angelegten Items jedes Charakters schon und ordnet sie nach ihrer Art den Plätzen zu (trägt jemand nur einen Ring, steht er bei "Finger 1"). Bisher nur gegen den nachgebauten Client geprüft.

### F-409 Ausrüstungsplaner: Itemstufe in jeder Zeile, Vorschläge nach benötigter Stufe ordnen
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner einen Platz wählst, dann steht in jeder Zeile hinter "Stufe N" die Itemstufe, zum Beispiel "Stufe 39 · iLvl 44 · Das Scharlachrote Kloster".
- Prüfung: Wenn du links neben "Alle Plätze" auf "Nach Stufe" klickst, dann stehen die Items mit der höchsten benötigten Stufe oben und der Knopf heißt "Stufe absteigend"; der zweite Klick dreht es um ("Stufe aufsteigend"), der dritte ordnet wieder nach Zuwachs.
- Prüfung: Wenn du die Ordnung gewählt hast und `/reload` machst, dann gilt sie noch.
- Notiz: Nutzer im Sprachanruf 2026-12-29. Gespeichert in `settings.bis.planSort`. In "Alle Plätze" ordnet der Knopf die besten Items jedes Platzes unter sich. Bisher nur gegen den nachgebauten Client geprüft.

### F-408 Ausrüstungsplaner: eigene Wahl nur noch mit Alt-Klick oder über das Menü
- Version: 2.181.0
- Status: gebaut
- Prüfung: Wenn du in den Vorschlägen eine Zeile anklickst, dann ändert sich deine Wahl nicht, und im Chat steht einmal der Hinweis auf den Alt-Klick.
- Prüfung: Wenn du eine Zeile mit gedrückter Alt-Taste anklickst, dann steht sie oben als "Deine Wahl"; ein zweiter Alt-Klick hebt sie auf.
- Prüfung: Wenn du eine Zeile mit rechts anklickst, dann steht im Menü oben "Als deine Wahl nehmen" und bei deiner Wahl "Wahl entfernen".
- Notiz: DECISIONS D-310 (ändert D-55 und D-77). Strg-Klick bleibt die Anprobe, Umschalt-Klick der Link, der Stern die Wunschliste. Die Verzauberungsliste wählt weiter mit einem Klick. Bisher nur gegen den nachgebauten Client geprüft.

### F-407 Auras: mehr Ladebedingungen, Bezugspunkte, Einrasten, Rückgängig
- Version: 2.180.0
- Status: gebaut
- Prüfung: Wenn du unter "Anzeige" bei "Bezugspunkt" "Namensschild des Ziels" wählst, dann steht die Aura am Namensschild und wechselt mit dem Ziel; mit "Rahmen wählen ..." hängt sie an dem Rahmen, den du anklickst.
- Prüfung: Wenn du unter "Laden" eine Zone einträgst, dann ist die Aura nur dort geladen; mit "Beritten: nein" verschwindet sie auf dem Reittier.
- Prüfung: Wenn du "Rückgängig" anklickst, dann ist die letzte Änderung weg, und "Einrasten" setzt eine gezogene Aura bündig neben eine andere.
- Notiz: Spec `docs/specs/2026-12-29-auras-voll.md`, DECISIONS D-309. Bisher nur gegen den nachgebauten Client geprüft.

### F-406 Auras: viel mehr Einstellungen für Symbol, Balken, Text und Ton
- Version: 2.180.0
- Status: gebaut
- Prüfung: Wenn du bei einer Abklingzeit unter "Anzeige" "Rot, wenn zu weit" einschaltest und dich vom Ziel entfernst, dann wird das Symbol rot.
- Prüfung: Wenn du unter "Text" bei "Schreibweise" "1:31" wählst und bei "Zehntel unter s" 3, dann steht die Restzeit so da, auch im Kampf.
- Prüfung: Wenn du unter "Anzeige" "Rund", einen Rahmen und bei "Leuchten" "wie die Aktionsleiste" einstellst, dann sieht das Symbol im Kampf genauso aus wie sein Muster.
- Notiz: Spec `docs/specs/2026-12-29-auras-voll.md`, DECISIONS D-309. Bisher nur gegen den nachgebauten Client geprüft.

### F-405 Auras: neue Auslöser, Aurenreihen, fertige Anzeigen
- Version: 2.180.0
- Status: gebaut
- Prüfung: Wenn du unter Auras "Neue Aura" > "Fertige Anzeigen ..." > "Mein Leben als Balken" anklickst und Schaden bekommst, dann läuft der Balken mit, auch im Kampf und ohne Fehlermeldung.
- Prüfung: Wenn du dort "Hinrichten: Ziel unter 20 %" anlegst, dann erscheint der Text im Kampf erst, wenn dein Ziel unter 20 % Leben fällt, und vorher nie.
- Prüfung: Wenn du "Meine Schwächungszauber auf dem Ziel" anlegst und mehrere wirkst, dann stehen sie nebeneinander und rücken im Kampf auf, wenn einer endet.
- Prüfung: Wenn du "Schwungtimer" anlegst und zuschlägst, dann läuft der Balken bis zum nächsten Schlag. Mit Schurke oder Katze füllt "Combopunkte" je Punkt ein Feld.
- Notiz: Spec `docs/specs/2026-12-29-auras-voll.md`, DECISIONS D-309. Neue Dateien: WoW einmal ganz neu starten. Bisher nur gegen den nachgebauten Client geprüft.

### F-404 Zielfenster als runder Kompass
- Version: 2.179.0
- Status: gebaut
- Prüfung: Wenn du mit Strg auf die Weltkarte klickst, dann erscheint ein runder Kompass mit Skala, N in Rot, O, S und W, darüber deine Blickrichtung ("107° O"), darunter Name, groß die Entfernung, Koordinaten und Ort; läufst du hin, steht neben der Entfernung die Zeit.
- Prüfung: Wenn du dich drehst, dann dreht sich der Kompass flüssig mit, die Buchstaben bleiben aufrecht, und oben steht immer, wohin du schaust.
- Prüfung: Wenn du mit der Maus darauf gehst, dann erscheint das rote X und der Tooltip nennt die Koordinaten des Ziels und deine eigenen; ohne Maus ist das X weg.
- Prüfung: Wenn du rechtsklickst und "Kompakt" wählst, dann bleiben ein kleinerer Kompass und die Entfernung; "Ausführlich" holt alles zurück.
- Notiz: Ergänzt F-203, DECISIONS D-129 (Nachtrag 2026-12-29). Neue Bilder: nach dem Update WoW einmal ganz neu starten.

### F-403 Verzauberungs-Tooltip: wer aus der Gilde sie kann
- Version: 2.179.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner mit der Maus auf "Deine Wahl" oder eine andere Verzauberung gehst, die jemand kann, dann steht über dem Rezept "Wer es in der Gilde kann:" mit einer Zeile je Mitglied, Skill und "online" oder "abwesend".
- Prüfung: Wenn sie niemand kann, dann steht dort "Niemand aus der Gilde kann es, soweit bekannt."
- Notiz: Ergänzt F-363. Bekannt sind nur Mitglieder mit Amisia und die von ihnen weitergegebenen; höchstens acht Zeilen.

### F-400 Rezept-Tooltip: welcher deiner Charaktere es kennt oder lernen kann
- Version: 2.178.0
- Status: gebaut
- Prüfung: Wenn du mit der Maus auf ein Rezept gehst, dessen Beruf einer deiner Charaktere hat, dann steht dort "Kennt schon", "Kann es lernen" oder "Später, ab ..." mit den Namen und ihrem Skill.
- Prüfung: Wenn du bei einem Charakter das Berufsfenster noch nie mit Amisia geöffnet hast, dann steht er unter "Skill reicht, Rezepte noch nicht gelesen", und nach dem Öffnen an der richtigen Stelle.
- Notiz: DECISIONS D-306. Schalter "Deine Charaktere im Rezept-Tooltip" unter Einstellungen > Berufe, an. Nennt nur den Skill, nicht Ruf oder Spezialisierung.

### F-399 Post an eigene Charaktere zählt sofort
- Version: 2.178.0
- Status: gebaut
- Prüfung: Wenn du einem Twink ein Item schickst, dann nennt der Tooltip dieses Items ihn sofort mit "Post", und unter Charaktere steht der Brief bei ihm, ohne dass du umloggst.
- Prüfung: Wenn du einen Brief per Nachnahme oder an jemand anderen schickst, dann kommt nichts dazu.
- Prüfung: Wenn der Twink danach seinen Briefkasten öffnet und den Brief leert, dann ist er auch bei Amisia weg.
- Notiz: Spec `docs/specs/2026-12-29-charaktere-uebersichtlicher.md`, DECISIONS D-306. Nicht für Charaktere anderer Accounts.

### F-398 Charaktere übersichtlicher: Symbole wählen den Bereich
- Version: 2.178.0
- Status: gebaut
- Prüfung: Wenn du den Reiter "Charaktere" öffnest und oben die vier Symbole anklickst, dann wechselt die Liste zwischen Überblick, Taschen & Post, Berufe und Ort, und der Name des Bereichs steht daneben.
- Prüfung: Wenn du auf einen Charakter klickst, dann siehst du Kacheln mit Symbolen und seine Ausrüstung, und die Symbole darüber zeigen Taschen & Bank als Bilder, Berufe, Post und Raid-IDs.
- Prüfung: Wenn du dich ausloggst und mit einem anderen Charakter einloggst, dann steht beim ersten sein Gold, nicht 0, und seine richtige Stufe.
- Prüfung: Wenn du auf der Seite "Gegenstände" "ab blau" und "Kopf" wählst, dann stehen dort nur deine blauen und besseren Helme.
- Prüfung: Wenn ein Charakter einmal eingeloggt war und seine Bank geöffnet hat, dann stehen bei ihm Ruhestein und freie Bankplätze, und bei "Ausgeruht" im Tooltip, wann er voll ausgeruht ist.
- Notiz: Spec `docs/specs/2026-12-29-charaktere-uebersichtlicher.md`, DECISIONS D-306. Nach dem Update WoW einmal ganz schließen und neu starten; Gold steht bei jedem Charakter erst wieder, wenn du ihn einmal gespielt hast.

### F-397 Boss-Fähigkeiten erkennen in Auras
- Version: 2.177.0
- Status: gebaut
- Prüfung: Wenn BigWigs oder DBM im Raid einen Timer für die gewählte Fähigkeit zeigt, dann läuft dein Boss-Timer auf dieselbe Sekunde ab (bei Umbrinoth: BigWigs).
- Prüfung: Wenn du "Zeiten" auf "nur eigene" und "Erkennen an" auf "mit Ziel" stellst und Umbrinoth im Ziel hast, dann beginnt die Uhr bei jedem Infernal Slash neu.
- Prüfung: Wenn der Kampf vorbei ist, dann steht im Reiter "Auslöser" des Boss-Timers unter "Im letzten Kampf gewirkt", was der Boss gewirkt hat, mit Name, Dauer und Ziel.
- Prüfung: Wenn du "Neue Aura" > "Boss wirkt gerade" anlegst und ein Boss etwas wirkt, dann siehst du Name, Symbol und Restzeit, und die Anzeige ist am Ende des Zaubers weg.
- Prüfung: Wenn du bei dieser Anzeige "Auf wem" auf "Ziel" stellst und einen zaubernden Gegner anwählst, dann erscheint sein Zauber auch außerhalb von Bosskämpfen.
- Notiz: Spec `docs/specs/2026-12-29-boss-erkennen.md`, DECISIONS D-305. Sofortzauber sieht kein Addon. Bisher nur gegen den nachgebauten Client geprüft.

### F-396 Auras ausgebaut: Gruppen, Laden, mehr Auslöser, freie Texte, Teilen
- Version: 2.177.0
- Status: gebaut
- Prüfung: Wenn du unter Auras "Neue Aura" > "Gruppe" anlegst, zwei Auren hineinlegst und die Anordnung auf "Reihe nach rechts" stellst, dann stehen sie nebeneinander, und Ziehen an einer bewegt beide. Im Reiter "Text" lässt sich bei "Verschieben" auch die Restzeit im Muster ziehen und bleibt dort.
- Prüfung: Wenn du unter "Laden" bei "Wo" den Schlachtzug wählst, dann steht die Aura draußen unter "Nicht geladen" und erscheint im Raid von selbst.
- Prüfung: Wenn du bei einem Stärkungszauber unter "Aktionen" einen "Ton am Ende" wählst, dann hörst du ihn, wenn der Zauber endet, auch im Kampf.
- Prüfung: Wenn du eine Aura für ein Schmuckstück anlegst und es benutzt, dann verschwindet sie und kommt wieder, wenn es bereit ist. Eine Waffenverzauberung auf "wenn sie fehlt" verschwindet mit dem Auftragen des Gifts oder Öls.
- Prüfung: Wenn du eine Gruppe über "Teilen" kopierst und auf einem anderen Charakter mit "Neue Aura" > "Einfügen ..." einfügst, dann hast du dort dieselben Auren in einer neuen Gruppe.
- Notiz: Spec `docs/specs/2026-12-29-auras-ausbau.md`, DECISIONS D-304. Bisher nur gegen den nachgebauten Client geprüft.

### F-395 Boss-Timer im Modul Auras
- Version: 2.177.0
- Status: gebaut
- Prüfung: Wenn du unter Auras "Neue Aura" > "Boss-Timer" > Umbrinoth > Infernal Slash wählst, unter "Aktionen" einen Ton einstellst und "Testen" anklickst, dann erscheint nach einer Sekunde die Anzeige mit Countdown, der Ton kommt, und nach fünf Sekunden ist sie weg.
- Prüfung: Wenn du unter "Anzeige" die Form auf "Text" stellst und unter "Text" bei "Eigener Text" etwas eintippst, dann steht dieser Text mit der Restzeit da und lässt sich mit "Verschieben" platzieren.
- Prüfung: Wenn der Kampf gegen einen Boss beginnt, für den du einen Timer hast, dann erscheint die Anzeige so viele Sekunden vorher, wie du als Vorwarnung eingestellt hast, und verschwindet mit dem Kampfende, auch nach einem Wipe.
- Notiz: Spec `docs/specs/2026-12-29-boss-timer.md`, DECISIONS D-303. Die Zeiten trägst du ein; wie sich die Uhr nach dem Boss oder einem Bossmod richtet, steht bei F-397.

### F-394 Gegenstandsstufe in der Beute der Bosse
- Version: 2.176.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids einen Boss wählst, dann steht unter jedem Ausrüstungsteil "iLvl" mit derselben Zahl wie im Tooltip des Items, danach Platz und Art.
- Prüfung: Wenn du bei einem Raidboss eine Set-Marke aufklappst, dann haben die Set-Teile ihr iLvl, die Marke selbst nicht.
- Notiz: Aus den Item-Daten, sonst vom Client. Rezepte und Material haben keins.

### F-393 Modul Auras: eigene Anzeigen für Zauber
- Version: 2.176.0
- Status: gebaut
- Prüfung: Wenn du unter Einstellungen > Module "Auras" anschaltest und neu lädst, dann gibt es den Reiter Auras; "Neue Aura" > "Stärkungszauber" und ein Zauber aus der Liste legen ein Symbol an.
- Prüfung: Wenn du diesen Zauber vor und in einem Kampf wirkst, dann erscheint das Symbol mit Restzeit und verschwindet am Ende, ohne Fehlermeldung.
- Prüfung: Wenn du bei der Aura "Zu sehen" auf "wenn er fehlt" stellst, dann siehst du das Symbol nur, solange der Zauber nicht auf dir ist, auch im Kampf.
- Prüfung: Wenn du einen Schwächungszauber als Balken anlegst und im Kampf das Ziel wechselst, dann zeigt der Balken den Stand des neuen Ziels.
- Prüfung: Wenn du "Verschieben" anklickst, ein Muster an eine andere Stelle ziehst und neu lädst, dann steht die Aura dort. Unter "Anzeige" und "Text" ändern Rahmen, Leuchten, Farbe, Schriftart und Schatten sie sofort; eine Abklingzeit auf "wenn bereit" verschwindet beim Wirken und kommt wieder.
- Notiz: Spec `docs/specs/2026-12-28-modul-auras.md`, DECISIONS D-300. Ab Werk aus. Neuer Ordner `Amisia_Auras`: auf dem PC einmal die Verknüpfung anlegen und WoW ganz neu starten. Bisher nur gegen einen nachgebauten Spielbaustein geprüft.

### F-392 Fähigkeiten der letzten vier Bosse in den Tiefengrabhügeln
- Version: 2.176.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids in den Tiefengrabhügeln Sonya Darkhallow aufklappst, dann stehen dort drei Fähigkeiten mit Symbol und einem Satz.
- Prüfung: Wenn du dort Del'lynar Songwood, Umbrinoth und die Qual der Sayaad aufklappst, dann stehen bei jedem Fähigkeiten statt "Noch keine Fähigkeiten bekannt.", und kein Satz enthält Platzhalter wie "$s1".
- Notiz: DECISIONS D-299. Nur, was die Texte des Clients dem Boss zuordnen: Del'lynar 5, Umbrinoth 4, Sonya 3, Qual der Sayaad 1. Weitere kann der Nutzer aus dem Spiel nennen.

### F-391 Quest-Positionen auf den neuen Karten, Quests der Himmelsgeborenen
- Version: 2.175.3
- Status: gebaut
- Prüfung: Wenn du unter Quests in Mulgore "Dangers of the Windfury" oder "Poison Water" auswählst und den Wegpunkt setzt, dann führt er dich genau zum Questgeber im Dorf der Bluthufe.
- Prüfung: Wenn du als Orc, Troll, Tauren oder Untoter nach "The Gift of Skysight" suchst, dann steht dort "nur Himmelsgeborener", und die Quest zählt nicht zu deinen möglichen.
- Prüfung: Wenn du mit einem Himmelsgeborenen die Quests öffnest, dann stehen die Quests für Himmelsgeborene da, und die Druidenquests nur für Tauren oder Nachtelfen nicht.
- Notiz: DECISIONS D-298. 41 NPCs und 63 Quests mit neuem Platz, 84 Quests mit Völkerliste. Die Völker-IDs 95 und 96 stehen in QuestieDBs Daten, im Spiel noch nicht nachgesehen.

### F-390 Raid-Beute am richtigen Boss, vier fehlende Teile ergänzt
- Version: 2.175.2
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids bei Hyjal Summit das Time-Lost Battalion öffnest, dann stehen dort "Umhang des Phantomkommandanten" und "Basaltus' Siegel", und bei Council of Thorns nicht mehr.
- Prüfung: Wenn du dort Nythus the Dreambound öffnest, dann stehen dort "Traumlose Schulterklappen des Himmels", und bei Gharalis nicht mehr.
- Prüfung: Wenn du bei Barrow Deeps Umbrinoth öffnest, dann stehen drei Teile mehr da (Kapuze, Plattenstiefel, Plattengürtel), bei Sonya Darkhallow Lederschultern; das SR-Fenster zeigt sie auch.
- Prüfung: Wenn du bei Umbrinoth mit der Maus auf "Weltenbrechergürtel" zeigst, dann stehen seine Werte da, und der Planer bietet ihn als Gürtel an.
- Notiz: DECISIONS D-297. Werte der vier neuen Teile und der beiden Questwaffen seit dem Scan vom 2026-12-28 (ab 2.175.2).

### F-423 Gründliche Prüfung des ganzen Addons
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn du mit zwei Einhandwaffen spielst und mit der Maus auf eine Einhandwaffe gehst, die besser ist als deine Nebenhand, dann sagt der Tooltip "Upgrade", und der Planer sagt dasselbe.
- Prüfung: Wenn du ein Fenster von Amisia offen hast (Vergabe, Würfeln, Schlangen der Gilde) und zweimal Alt+Z drückst, dann ist es danach unverändert wieder da.
- Prüfung: Wenn du auf der Einkaufstour am offenen Auktionshaus beim Halt "Briefkasten" stehst, dann bietet ein Shift-Klick auf ein Material keinen Kauf mehr an.
- Prüfung: Wenn du auf der Karte eine Markierung setzt, das Verfolgen mit einem Klick darauf beendest und dann kämpfst, dann kommt die Lichtsäule nach dem Kampf nicht von selbst wieder.
- Prüfung: Wenn an einem Abend zwei Gildentermine stehen und du im Kalender den zweiten wählst und "Anmelden ..." klickst, dann meldet dich Amisia beim zweiten an.
- Notiz: DECISIONS D-321, D-322. Alle Dateien gelesen, rund 150 Funde, jeder behobene Fehler hat einen Test (`tests/test_audit_*.lua`). Die Fehler der Dungeonläufe stehen bei F-254.

### F-427 SR-Fenster: Anprobe
- Version: 2.184.0
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster auf das Symbol einer Rüstung oder Waffe klickst, dann geht die Anprobe des Spiels mit dem Teil an deinem Charakter auf, neben dem SR-Fenster und nicht darunter.
- Prüfung: Wenn du mit Strg auf die Zeile klickst, dann passiert dasselbe; reserviert wird dabei nichts.
- Prüfung: Wenn du die Anprobe schließt, dann steht das SR-Fenster wieder an seinem Platz.
- Prüfung: Wenn du bei einer Set-Marke auf das Plus und dann auf das Symbol eines Teils klickst, dann wird dieses Teil anprobiert; bei einem Ring oder Schmuckstück fehlt der Hinweis im Tooltip, und es geht nichts auf.
- Notiz: Wunsch aus der Gilde, vom Nutzer 2026-12-30 mit einem Bild der Nachricht ("Im SR-Fenster die "Anprobe" Funktion bitte einbauen"). `ns.ItemKit.tryOn`, `W.MoveAside` (auch das Würfel-Fenster, F-425).

### F-422 SR-Fenster: die besten Upgrades für dich
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn im SR-Fenster eine Runde mit 2 SRs läuft und du neben der Klasse auf "Beste Upgrades" klickst, dann stehen oben mit "1." und "2." die beiden Items des Raids, die deiner Spezialisierung am meisten bringen, darunter etwas dunkler die weiteren Upgrades.
- Prüfung: Wenn du mit der Maus auf eine Zeile gehst, dann nennt der Tooltip den Gewinn, das eigene Item, das es ersetzt, und ob es in der BiS-Liste von WoWSims steht.
- Prüfung: Wenn du ein besseres Item in den Taschen oder auf der Bank hast als angelegt, dann wird mit diesem verglichen.
- Prüfung: Wenn du in der Liste "Reservieren" klickst, dann bleibt die Zeile an ihrem Platz und zeigt "Zurücknehmen".
- Prüfung: Wenn du das Fenster mit dieser Ansicht schließt und nach `/reload` wieder öffnest, dann zeigt es sie gleich wieder.
- Notiz: DECISIONS D-320. Braucht das Modul Ausrüstung. Neue Datei: WoW einmal ganz neu starten. Mit dem Spielstand vom 2026-12-30 (Schattenpriester) nachgerechnet, im Spiel noch nicht geprüft.

### F-389 SR-Fenster: eigene Klasse mit einem Klick
- Version: 2.175.0
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster auf das Klassensymbol über der Liste klickst, dann steht oben, was für deine Klasse ist, und der Rest abgedunkelt darunter; ein weiterer Klick hebt das auf.
- Prüfung: Wenn du danach `/reload` machst, dann ist der Filter für deine Klasse noch an (auch auf einem anderen Charakter für dessen Klasse).
- Prüfung: Wenn du mit der Maus über ein abgedunkeltes Item fährst, dann steht es normal hell da, und "Reservieren" geht auch dort.
- Notiz: DECISIONS D-296.

### F-388 SR-Fenster: Items sortiert und benannt
- Version: 2.175.0
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster einen Boss wählst, dann stehen zuerst Set-Marken, dann Waffen, Rüstung von Kopf bis Fuß, Umhänge und Schmuck, und unter dem Namen steht z. B. "Kopf, Platte".
- Prüfung: Wenn du als Klasse Krieger wählst, dann steht Platte vor Kette und Leder; bei Magier sind Heilerteile abgedunkelt, bei Schurke Tankteile.
- Notiz: Wunsch des Nutzers im Sprachanruf 2026-12-27 ("richtig ordentlich und sauber"). DECISIONS D-296.

### F-387 Set-Marken im SR-Fenster aufklappen
- Version: 2.175.0
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster "Torment of the Sayaad" wählst, dann stehen dort die drei Marken, aber keine einzelnen Set-Teile.
- Prüfung: Wenn du auf das Plus einer Marke klickst, dann steht darunter je Klasse und Spezialisierung, welches Teil es dafür gibt (z. B. "Krieger · Schutz"); ein weiterer Klick klappt sie zu.
- Prüfung: Wenn du den Namen eines Set-Teils suchst, dann kommt seine Marke.
- Notiz: Wunsch des Nutzers im Sprachanruf 2026-12-27. Braucht das Modul Dungeons & Raids; reserviert wird die Marke.

### F-386 SRs: Klassenfilter im Fenster, Suche auf der Seite
- Version: 2.175.0
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster einen Boss wählst und auf "Klasse: alle" klickst, dann kannst du deine Klasse wählen, und oben stehen die Items, die sie tragen und brauchen kann, und ihre Set-Marken.
- Prüfung: Wenn du auf der Seite Soft-Reserves oben rechts ein Item, einen Namen oder eine Klasse eintippst, dann bleiben nur die passenden Zeilen, unter "Items" wie unter "Raider".
- Notiz: Wunsch aus der Gilde (Rückmeldung 2026-12-27). Die Suche nach einem Item gab es im SR-Fenster schon.

### F-385 Schnell reservieren und zurücknehmen, auch zu 40
- Version: 2.175.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du im SR-Fenster "Reservieren" klickst, dann steht dein Name sofort beim Item, und du kannst gleich weiterklicken oder zurücknehmen.
- Prüfung: Wenn viele gleichzeitig reservieren, dann sieht die Lootleitung jede Reservierung nach wenigen Sekunden, und nach dem Schließen haben alle dieselbe Liste.
- Prüfung: Wenn die Lootleitung länger als drei Sekunden nicht antwortet, dann steht "wartet ..." beim Item.
- Notiz: DECISIONS D-295. Es zählt vor allem die Version der Lootleitung.

### F-383 Rezepte aus dem Raid-Trash nennen ihren Raid
- Version: 2.175.0
- Status: gebaut
- Prüfung: Wenn du unter Berufe > Verzauberkunst "Waffe - Zauberkraft" ansiehst, dann steht dort "Drop: Barrow Deeps (Trash)" und "Drop: Hyjal Summit (Trash)", nicht mehr "unbestätigt".
- Notiz: DECISIONS D-292. 25 Rezepte.

### F-384 Offiziere löschen Gildenaufträge
- Version: 2.175.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du als Offizier unter Berufe > Aufträge bei einem fremden Auftrag "Löschen" klickst, dann fragt ein kleines Fenster nach, und "Abbrechen" ändert nichts.
- Prüfung: Wenn du dort "Löschen" klickst, dann ist der Auftrag bei allen weg, und der Auftraggeber liest im Chat, wer ihn gelöscht hat.
- Prüfung: Wenn der Auftraggeber dabei offline war, dann ist der Auftrag etwa eine Minute nach seinem Einloggen auch bei ihm weg.
- Prüfung: Wenn du kein Offizier bist, dann steht "Löschen" nirgends.
- Notiz: Spec `docs/specs/2026-12-27-gildenauftraege-loeschen.md`, DECISIONS D-294. Alle Beteiligten brauchen diese Version.

### F-382 Gildenaufträge kommen an, auch wenn der Auftraggeber offline ist
- Version: 2.175.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied einen Auftrag stellt und offline geht und du dich danach einloggst, während ein drittes Mitglied mit dieser Version online ist, dann steht der Auftrag nach etwa zwei Minuten unter Berufe > Aufträge, mit "offline, zuletzt gehört ... laut <Name>".
- Prüfung: Wenn du das Rezept kannst, dann zählt die Zeile nach dem Einloggen ihn mit, und in der Liste ist er leicht grün hinterlegt.
- Prüfung: Wenn der Auftraggeber wieder online ist, dann verschwindet "laut <Name>", und "Annehmen" geht.
- Prüfung: Wenn er den Auftrag zurückzieht und offline geht, dann kommt er bei niemandem wieder, der das gehört hat.
- Notiz: Spec `docs/specs/2026-12-27-gildenauftraege-weitergabe.md`, DECISIONS D-293. Alle Beteiligten brauchen diese Version.

### F-381 Gildenaufträge: wer es herstellen kann, und Klick im Chat öffnet den Auftrag
- Version: 2.175.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Berufe > Aufträge mit der Maus über einen Auftrag fährst (auch einen eigenen), dann steht der Tooltip neben dem Mauszeiger und sagt, ob du es herstellen kannst und wer in der Gilde es kann ("In der Gilde kann es: ..." mit Rang, wer online ist zuerst und grün).
- Prüfung: Wenn ein Auftrag eine Notiz hat, dann steht in seiner Zeile "Notiz: "..."", und davor "Material: bringt der Auftraggeber", wenn der andere die Materialien mitbringt.
- Prüfung: Wenn im Chat "Gildenauftrag von <Name>: ..." steht und du darauf klickst, dann öffnet sich Berufe > Aufträge, und dieser Auftrag ist markiert (ein Item in der Zeile zeigt beim Klick weiter das Item).
- Prüfung: Wenn du nach dem Einloggen auf "[Berufe > Aufträge]" hinter "... Gildenaufträge kannst du herstellen." klickst, dann öffnet sich die Seite.
- Notiz: Der Tooltip kennt nur Gildenmitglieder, die ihre Rezepte mit Amisia teilen, und die eigenen Charaktere. Keine neue Nachricht, kein neuer gespeicherter Schlüssel.

### F-380 Berufsweg nimmt den eigenen Stoff zuerst
- Version: 2.174.0
- Status: gebaut
- Prüfung: Wenn du auf Rang 40 in Erster Hilfe etwa 90 Leinenstoff in der Tasche hast und unter Berufe > Leveln "Neu rechnen" klickst, dann kommt zuerst der Schwere Leinenverband, nicht der Schwache Heiltrank.
- Notiz: DECISIONS D-290.

### F-379 Levelfenster stellt per Klick her
- Version: 2.174.0
- Status: gebaut
- Prüfung: Wenn du im Levelfenster auf "12 herstellen" klickst, dann stellt das Spiel die ganze Reihe her, der Knopf zählt herunter, und beim genannten Rang ist Schluss (höchstens ein Stück mehr).
- Prüfung: Wenn die Reihe fertig ist, dann steht "Klick in die Spielwelt: es geht weiter." da, und ein Linksklick irgendwo in die Welt stellt den nächsten Schritt her, ohne Fehlermeldung ("Aktion blockiert" oder ähnlich: melden).
- Prüfung: Wenn du während einer Reihe losläufst, dann bricht sie ab, ein Klick in die Welt macht nichts mehr, und der Knopf nennt die neue Zahl.
- Prüfung: Wenn ein Rezept einen Amboss oder ein Feuer braucht und keins da ist, dann steht "Dir fehlt noch: ..." da; stellst du dich daneben, geht der Knopf nach einem Moment.
- Notiz: DECISIONS D-289, Nachtrag in `docs/specs/2026-12-25-levelfenster.md`. Verzauberungen behalten "Im Berufsfenster zeigen"; bitte einmal schauen, ob das Berufsfenster dabei offen bleibt. Aus: Einstellungen > Berufe > "Levelfenster: weiter mit Klick in die Spielwelt".

### F-378 Richtige Werte je Level, jede Spezialisierung einzeln, Talente und Taschenpfeil
- Version: 2.173.0
- Status: gebaut
- Prüfung: Wenn du auf Level 10 bis 59 im Ausrüstungsplaner die Ziele öffnest, dann passen die vorgeschlagenen Items zu deinem Level (keine Teile der 60er-Sets mehr auf Level 10 bis 40).
- Prüfung: Wenn du als Krieger, Jäger, Schurke oder Hexenmeister umskillst, dann steht im Planer die Spezialisierung deiner Talente mit "(geraten)", z. B. Furor statt Waffen.
- Prüfung: Wenn du als Druide Katze oder Bär geskillt bist, dann erkennt Amisia welche von beiden, und Waffen mit mehr Schaden pro Sekunde zählen auch in Gestalt.
- Prüfung: Wenn ein Item in der Tasche laut Tooltip "Upgrade für dich" ist, dann trägt es im Taschenfenster von VuloUI den Pfeil, sonst nicht; nach dem Anlegen stimmen die Pfeile nach etwa einer Sekunde wieder.
- Prüfung: Wenn du ein Item mit Trefferwertung oder kritischer Trefferwertung unter Level 60 anlegst, dann steigt der Wert im Charakterbogen um die Prozent, die Amisia mit Umschalt im Tooltip nennt (10 Treffer = 1 %, 14 Krit = 1 %).
- Notiz: Spec `docs/specs/2026-12-26-levelbereiche-specs-talente.md`, DECISIONS D-288. Neue Dateien: nach dem Update WoW einmal ganz neu starten. Der Pfeil braucht die Taschen von VuloForeverUI ab dem Stand vom 2026-12-26 mit "Ausrüstung bewerten für: Automatisch". Bitte auch einmal `/amisia selbsttest` unter Level 60 mit einem Item mit Wertung am Körper: das prüft die Umrechnung.

### F-377 Günstigster Weg mit echten Preisen, Reserve und Einkaufstour
- Version: 2.172.0
- Status: gebaut
- Prüfung: Wenn du im Auktionshaus "Preise für <Beruf> holen" anklickst, dann zählt der Knopf die Schritte, danach steht da, was der Weg kostet, und stichprobenweise stimmen Preise mit der Suche des Spiels überein.
- Prüfung: Wenn ein Rezept im Auktionshaus den Weg billiger macht, dann steht unter Leveln nach "Neu rechnen" "Rezept kaufen (Auktionshaus)" mit Preis; ohne Haken bei "Auktionshaus" fehlt es.
- Prüfung: Wenn du "Einkaufen gehen" anklickst, dann zeigt der Pfeil zum ersten Halt und springt weiter, sobald dort alles geholt ist; das kleine Fenster nennt je Halt, was und wie viel.
- Prüfung: Wenn du auf der Tour den richtigen Händler ansprichst, dann hast du danach die angezeigte Menge, und der Chat nennt sie mit dem Preis; ab 1 Gold fragt Amisia vorher; ohne Tour kauft es nichts von selbst.
- Prüfung: Wenn du auf der Tour etwas im Auktionshaus kaufst, dann verlangt Amisia es nicht noch einmal, auch nicht nach `/reload`, und schickt dich zum Briefkasten, bis es in den Taschen ist.
- Notiz: Spec `docs/specs/2026-12-25-guenstigster-weg.md`, DECISIONS D-286. Zum Holen der Preise zuerst Einstellungen > Berufe > "Fenster am Auktionshaus" einschalten (D-287). Neue Datei: nach dem Update WoW einmal ganz neu starten. Vor dem ersten Preisabruf rechnet der Weg wie bisher mit Schätzungen.

### F-376 Levelfenster neben dem Berufsfenster
- Version: 2.171.0
- Status: gebaut
- Prüfung: Wenn du einen Beruf unter dem Höchstrang öffnest, dann steht rechts neben dem Berufsfenster und seinen Reitern "<Beruf> leveln" mit demselben Schritt wie unter Berufe > Leveln.
- Prüfung: Wenn du ein Stück herstellst, dann ändern sich Material und Rest, und bei einem Skillpunkt der Balken.
- Prüfung: Wenn du "Im Berufsfenster zeigen" klickst, dann ist das Rezept im Berufsfenster gewählt, und Herstellen geht danach ohne Fehlermeldung. Kommt eine Meldung ("Aktion blockiert" oder ähnlich), melde das.
- Prüfung: Wenn du rechts am Berufsfenster den Beruf wechselst, dann wechselt das Levelfenster mit; bei der Berufsübersicht und bei Bergbau ist es weg.
- Prüfung: Wenn du es mit dem X schließt, dann bleibt es zu, bis du das Berufsfenster neu öffnest; verschoben oder minimiert ist es auch nach `/reload` noch so.
- Notiz: Spec `docs/specs/2026-12-25-levelfenster.md`, DECISIONS D-285. Neue Dateien: nach dem Update WoW einmal ganz neu starten.

### F-373 Gildenaufträge: Skillpunkte zeigen, mehrere auf einmal stellen
- Version: 2.171.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn unter Berufe > Aufträge ein Auftrag steht, den du herstellen kannst und der dir noch Punkte gibt, dann steht farbig dabei "sicher ein Skillpunkt", "oft ..." oder "selten ...", und solche Aufträge stehen oben.
- Prüfung: Wenn du ein Rezept, das keiner deiner Charaktere kann, auf die Herstellliste setzt, dann erscheint dort "Bei der Gilde bestellen"; ein Klick zeigt die Liste, "Auftrag stellen" stellt alle auf einmal, höchstens fünf offene.
- Prüfung: Wenn für ein eigenes Rezept auf der Herstellliste ein Material fehlt, das jemand herstellen muss (etwa Stoffballen ohne Schneiderei), dann steht auch dieses in der Bestellung.
- Notiz: DECISIONS D-284. Keine neue Nachricht, kein neuer gespeicherter Schlüssel, darum ohne Spec. Rohstoffe (Erz, Kräuter) lassen sich nicht bestellen, wie in der Spec zu F-231.

### F-374 Berufe einfacher: weniger Reiter, eigene Berufe zuerst, Knopf "Leveln"
- Version: 2.171.0
- Status: gebaut
- Prüfung: Wenn du Berufe öffnest, dann stehen deine Berufe oben auf der Seite und oben links in der Leiste, mit "3 jetzt lernbar" und dem Knopf "Leveln"; ein Klick darauf zeigt den Weg zum nächsten Rang.
- Prüfung: Wenn du einen Beruf öffnest, dann stehen oben nur "Rezepte", "Leveln", "Herstellliste" und "Favoriten"; bei Aufträgen, Abklingzeiten, Händlergunst und Lager stehen nur diese vier.
- Prüfung: Wenn du ein Rezept ansiehst, dann steht dort in Worten, bis zu welchem Rang es sicher, oft und selten Punkte gibt.
- Prüfung: Wenn du unter "Leveln" einen Schritt ansiehst, dann nennt die Zeile, wie oft du herstellst ("45-50: etwa 5x ..."), in der Farbe des Rezepts; alles Weitere steht im Tooltip.
- Notiz: DECISIONS D-284.

### F-375 Berufe: Fehler aus der Durchsicht vom 2026-12-25
- Version: 2.171.0
- Status: gebaut
- Prüfung: Wenn du einen Hauptberuf verlernt hast, dann steht er etwa zehn Sekunden nach dem Einloggen nicht mehr unter "Deine Berufe" (der Charakter hat noch einen anderen Beruf).
- Prüfung: Wenn du zum ersten Mal ein Berufsfenster mit einer bereiten Transmutation öffnest, dann kommt kein "ist bereit" mit Banner und Ton.
- Prüfung: Wenn du "Annehmen" bei einem Auftrag klickst, den es beim Auftraggeber nicht mehr gibt, dann verschwindet er aus deiner Liste (braucht: Gilde, beide mit dieser Version).
- Prüfung: Wenn du unter Händlergunst auf "Rezepte" bist, dann ist nur dieser eine Unterreiter markiert.
- Notiz: Offen: braucht Verzauberkunst in Forever die Runenruten? Die Route nennt sie nicht.

### F-370 Berufe als eigenes Modul
- Version: 2.170.0
- Status: gebaut
- Prüfung: Wenn du nach dem Update den Reiter Berufe öffnest, dann ist alles da wie vorher: Rezepte, Route, Hersteller der Gilde, Aufträge, Abklingzeiten und Schriftrollen.
- Prüfung: Wenn du unter Einstellungen > Allgemein > Module "Berufe" ausschaltest und neu lädst, dann fehlt der Reiter Berufe, und es kommt keine Fehlermeldung.
- Prüfung: Wenn das Modul aus ist und du Gilde > Mitglieder oder den Reiter Charaktere öffnest, dann stehen die Berufe mit ihren Symbolen weiter da.
- Prüfung: Wenn du das Modul wieder einschaltest und neu lädst, dann sind Einkaufsliste, bekannte Rezepte und Hersteller der Gilde wieder da.
- Notiz: Spec `docs/specs/2026-12-25-modul-berufe.md`, DECISIONS D-281. An ab Werk. Neuer Ordner `Amisia_Professions`: am PC einmal die Verknüpfung anlegen und WoW ganz neu starten.

### F-372 DKP und EPGP von mehreren Offizieren
- Version: 2.170.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Punkte einem Spieler +10 mit Grund buchst und ein zweiter Offizier online ist, dann steht die Korrektur nach ein bis zwei Sekunden auch bei ihm, mit deinem Namen; oben steht "gleich mit <Name>".
- Prüfung: Wenn beide Offiziere denselben Raid aufgenommen haben, dann zählt er bei beiden einmal, und beide sehen denselben Stand.
- Prüfung: Wenn ein Offizier das Lootsystem oder "Punkte pro Raid" ändert, dann sagt der Chat des anderen "Punkte-Einstellungen von <Name> übernommen".
- Prüfung: Wenn du "Punkte entfernen" bestätigst, dann stehen alle bei beiden Offizieren auf 0; `/amisia punkte zurück` holt den alten Stand bei beiden wieder.
- Prüfung: Wenn ein Offizier offline war und sich einloggt, dann hat er nach ein bis zwei Minuten alles, was die anderen gebucht haben.
- Notiz: Spec `docs/specs/2026-12-25-punkte-abgleich.md`, DECISIONS D-283. Alle Offiziere brauchen 2.170.0.

### F-371 Ohne Website: Export und Einfügen entfernt, Punkte und Twinks im Spiel
- Version: 2.170.0
- Status: gebaut
- Prüfung: Wenn du als Offizier den Reiter Raid öffnest, dann gibt es keine Seite Export mehr; unter Ausrüstung, Ausrüstungsplaner fehlen "Gilde" und "Für die Website", unter Punkte fehlt "Einfügen".
- Prüfung: Wenn vorher Raids, Vergaben, Loot-Prio oder Punkte gespeichert waren, dann sind sie nach dem Update alle noch da.
- Prüfung: Wenn du nach einem Raid die Aufnahme beendest, dann kommt keine Erinnerung an die Website mehr.
- Prüfung: Wenn mit DKP oder EPGP mehr Raids da sind, als "Raids aufbewahren" erlaubt, dann verschwindet der älteste aus dem Raid-Archiv, und kein Punktestand ändert sich; die Geschichte des Spielers nennt ihn weiter.
- Notiz: DECISIONS D-282.

### F-369 Auktionshaus: fehlende Materialien mit Preisen
- Version: 2.169.0
- Status: gebaut
- Prüfung: Wenn du "Fenster am Auktionshaus" nicht eingeschaltet hast, dann bleibt es am Auktionshaus weg; eingeschaltet steht mit einer Herstellliste rechts daneben "Fehlt dir noch" mit den fehlenden Mengen.
- Prüfung: Wenn du "Preise holen" anklickst, dann stehen nach wenigen Sekunden Preise an den Zeilen, und sie stimmen mit der Suche des Spiels überein. Dauert es länger und die Zeilen füllen sich einzeln, melde das.
- Prüfung: Wenn du in einer Zeile "Suchen" anklickst, dann zeigt die Liste des Spiels genau dieses Item; Amisia kauft nichts.
- Prüfung: Wenn du danach unter Berufe die Route öffnest und "Neu rechnen" anklickst, dann steht unten "Mit Preisen des Auktionshauses ...", und Stoff, Kräuter oder Erz haben in der Einkaufsliste einen Preis mit "~".
- Prüfung: Wenn du in den Einstellungen "Preise des Auktionshauses merken" ausschaltest, dann bleibt das Fenster weg, und die Route schätzt wie vorher.
- Notiz: DECISIONS D-280; seit 2.172.1 standardmäßig aus (D-287): Einstellungen > Berufe > "Fenster am Auktionshaus". Ob das Spiel die Suche nach vielen Items auf einmal beantwortet, zeigt erst der Test; sonst fragt Amisia bis zu 30 Items einzeln.

### F-368 Fehlende Materialien am Händler, "Gebraucht für" im Tooltip
- Version: 2.169.0
- Status: gebaut
- Prüfung: Wenn du ein Rezept mit Faden, Phiole oder Flussmittel auf die Herstellliste setzt und den passenden Händler ansprichst, dann steht rechts neben ihm "Fehlt dir noch" mit der Menge, die dir fehlt.
- Prüfung: Wenn du in einer Zeile "... kaufen" anklickst, dann liegt genau diese Menge in der Tasche (bei Ware im Fünferpack auf volle Packungen aufgerundet), und die Zeile verschwindet.
- Prüfung: Wenn ein Kauf mehr als 1 Gold kostet, dann fragt Amisia erst nach; gehst du vom Händler weg, geht die Frage zu.
- Prüfung: Wenn du mit der Maus auf ein Material deiner Herstellliste gehst, dann steht im Tooltip "Du brauchst ..., hast ..." und darunter, wofür. Stellst du etwas davon her, zählt die Herstellliste herunter.
- Prüfung: Wenn du in den Einstellungen unter Berufe "Fehlende Materialien am Händler" ausschaltest, dann bleibt das Fenster weg.
- Notiz: DECISIONS D-279. Die Route zählt mit, sobald du sie in dieser Sitzung geöffnet hast.

### F-367 Rezeptkarte sagt, was dir noch fehlt
- Version: 2.169.0
- Status: gebaut
- Prüfung: Wenn du unter Berufe ein Rezept anklickst, das du nicht kannst, dann steht oben in den Details entweder grün "Jetzt lernbar" mit dem Weg oder orange, was dir fehlt (Rang, Ruf, Spezialisierung).
- Prüfung: Wenn du ein Rezept der Holzschlundfeste oder des Zirkels des Cenarius ansiehst, dann stimmen nötige und eigene Rufstufe mit dem Ruf-Fenster überein.
- Prüfung: Wenn du den Filter "Lernbar" einschaltest, dann fehlen Rezepte, für die dein Ruf oder deine Spezialisierung nicht reicht.
- Prüfung: Wenn du ein Rezept der Dunkeleisenrüstung ansiehst, dann steht in der Liste "später" und in den Details "Noch nicht im Spiel"; bei einem Rezept für Händlergunst nennt die Karte Preis und nötigen Ruf.
- Prüfung: Wenn du in der Übersicht mit der Maus auf einen deiner Berufe zeigst, dann nennt der Tooltip, wie viele Rezepte du kennst und wie viele jetzt lernbar sind; unten an der Kachel zeigt ein gelber Balken den Anteil.
- Notiz: DECISIONS D-278. Der eigene Stand ist erst bekannt, wenn das Berufsfenster einmal offen war.

### F-366 Berufsroute: Stationen, ein billigster Weg, eigene Vorräte, Lehrer auf der Karte
- Version: 2.169.0
- Status: gebaut
- Prüfung: Wenn du bei Lederverarbeitung, Kochkunst oder Schneiderei die Route öffnest, dann steht kein Rezept mit Gerbrahmen, Eisenofen oder Spinnrad drin, solange ein anderes Punkte gibt; sonst steht orange "braucht Spinnrad" dabei. Das Rezept selbst nennt "Braucht eine Station: ...".
- Prüfung: Wenn du auf einen Lehrerschritt klickst, dann zeigt die Karte den Weg zum nächsten Lehrer.
- Prüfung: Wenn du mit der Maus auf einen Schritt gehst und das rote X anklickst, dann rechnet die Route ohne dieses Rezept; oben steht "1 herausgenommen: ...", ein Klick darauf holt es zurück, auch nach `/reload`.
- Prüfung: Wenn du Material für ein Rezept in der Tasche oder Bank hast und "Neu rechnen" anklickst, dann bevorzugt die Route es, und die Kosten oben zählen nur, was dir fehlt. Während du herstellst, bleiben die geplanten Rezepte dieselben.
- Prüfung: Wenn du "Einkaufsliste" öffnest, dann reicht das Material für alle genannten Herstellungen ("etwa 15x" mit je 7 Stück: 105).
- Notiz: Nachtrag in `docs/specs/2026-11-06-berufsroute.md`; DECISIONS D-277. Acht Lernstufen berichtigt (z. B. Goblin-Raketenstiefel 225 statt 130).

### F-365 BiS-Sets jeder Klasse aus der WoWSims-Simulation
- Version: 2.168.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner links "BiS-Sets" anklickst, dann stehen rechts die Sets deiner Klasse, die deiner Spezialisierung zuerst; als Schattenpriester "Schatten BiS" und "Schatten Pre-BiS".
- Prüfung: Wenn du ein Set anklickst, dann stehen darunter seine Teile mit Platz, Quelle und Zuwachs; bei "Schatten BiS" ist kein Platz leer.
- Prüfung: Wenn du "Übernehmen" anklickst und schon eigene Wahlen hast, dann fragt Amisia erst; danach trägt das Modell das Set. Bei einem Set einer anderen Spezialisierung fragt sie, ob der Planer dorthin wechseln soll; unter Stufe 60 ist der Knopf grau.
- Prüfung: Wenn du oben eine andere Klasse wählst, dann zeigt "BiS-Sets" deren Sets.
- Notiz: DECISIONS D-275. Für Heiler hat die Simulation wenig: Priester und Paladin je ein Pre-BiS-Set, Schamane und Druide Wiederherstellung keins.

### F-364 Eine Verzauberung als Ziel wählen, mit Materialliste
- Version: 2.168.0
- Status: gebaut
- Prüfung: Wenn du in der Verzauberungsliste eines Platzes eine Zeile anklickst, dann steht sie oben als "Deine Wahl" und bleibt es nach `/reload`; ein zweiter Klick oder das rote X hebt sie auf.
- Prüfung: Wenn die gewählte Verzauberung noch fehlt, dann ist der Rand des kleinen Quadrats am Modell gelb; ist sie auf dem Item, grün.
- Prüfung: Wenn du "Materialien" anklickst, dann stehen dort die Reagenzien aller gewählten, noch fehlenden Verzauberungen zusammengezählt mit "hast/brauchst", darunter die gewählten mit den Gildenmitgliedern, die sie können.
- Prüfung: Wenn du das Symbol rechts in einer Zeile anklickst, dann zeigt Amisia die Quelle auf der Karte.
- Notiz: Spec `docs/specs/2026-12-24-verzauberung-waehlen.md`, freigegeben 2026-12-24; DECISIONS D-274.

### F-363 Verzauberungen als Liste im Ausrüstungsplaner
- Version: 2.168.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner das kleine Quadrat über deiner Waffe (oder neben einem Platz) anklickst, dann stehen rechts statt der Items alle Verzauberungen für dieses Item: oben dein Item mit seiner Verzauberung, dann "Empfohlen", dann "Weitere für dieses Item". Ein zweiter Klick oder "Zurück zu den Items" zeigt wieder die Items.
- Prüfung: Wenn du als Zauberer eine Einhandwaffe trägst, dann steht unter "Empfohlen" Zauberkraft mit "+30 Zaubermacht"; ist sie schon drauf, steht sie auch da, mit grünem "angelegt".
- Prüfung: Wenn du mit der Maus über eine Zeile fährst, dann nennt der Tooltip Werte, Wirkung, Gewinn, Rezept, Reagenzien mit Symbol und "hast/brauchst" und wer in der Gilde sie kann.
- Prüfung: Wenn du eine Zeile mit Shift anklickst, dann steht ihr Link im Chat.
- Notiz: DECISIONS D-273. Eine Verzauberung als eigenes Ziel wählen: F-364.

### F-362 Raid-Check: Icons der Fläschchen, Elixiere und des Essens
- Version: 2.167.1
- Status: gebaut
- Prüfung: Wenn du im Raid die Seite "Raid-Check", "Buffs & Verbrauch" öffnest, dann stehen bei jedem Raider in Sichtweite statt "ja" und der Zahl die Icons seines Fläschchens, seiner Elixiere und seines Essens; wer nichts hat, steht weiter rot da.
- Prüfung: Wenn ein Raider mehr als sechs Elixiere hat, dann stehen fünf Icons und "+2" (oder mehr) da; die Maus auf der Zeile nennt alle mit Restzeit.
- Prüfung: Wenn ein Raider außer Sicht ist ("*") und diese Version hat, dann stehen nach "Prüfen" auch bei ihm die Icons; mit einer älteren Version steht "ja" und die Zahl.
- Notiz: DECISIONS D-272. Fläschchen und Elixiere zeigen das Icon des Tranks, Essen das Icon des Buffs "Satt".

### F-361 Pause mit wählbarer Dauer, sichtbar für alle Raider
- Version: 2.167.1
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Leiter oder Assistent unten links auf die Statuszeile klickst und "Pause ansagen ..." wählst, dann stehen dort 1, 2, 3, 5, 10, 15, 20 und 30 Minuten und "Andere Dauer ..." (1 bis 60).
- Prüfung: Wenn du "3 Minuten" wählst, dann steht die Pause mit Uhrzeit im Raidchat, und bei jedem Raider mit dieser Version läuft oben eine Leiste mit der Restzeit, "bis HH:MM, angesagt von ...".
- Prüfung: Wenn ein Raider während der Pause `/reload` macht, dann ist die Leiste nach höchstens 30 Sekunden wieder da.
- Prüfung: Wenn du "Pause abbrechen" wählst oder einen Pull-Timer startest, dann verschwindet die Leiste bei allen.
- Notiz: Spec docs/specs/2026-11-10-pull-timer.md (Nachtrag 2026-12-23); DECISIONS D-271. Wer eine ältere Version oder kein Amisia hat, sieht die Pause nur im Chat. Macht der Ansager selbst `/reload`, läuft die Leiste bei den anderen weiter, bei ihm nicht. Braucht nach dem Update einen Neustart des Spiels (neue Datei).

### F-360 SR-Runde wieder geöffnet: Tausche fallen auf
- Version: 2.167.1
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Lootleitung die SR-Runde schließt und auf "SRs wieder öffnen" klickst, dann fragt ein Menü "Nur Nachzügler" oder "Alle"; erst die Auswahl öffnet die Runde.
- Prüfung: Wenn du mit "Alle" öffnest und ein Raider, der schon reserviert hatte, ein anderes Item nimmt, dann geht bei dir "SRs nach dem Schließen geändert" auf, mit vorher -> jetzt; "Zurücksetzen" gibt ihm das alte zurück und er bekommt es geflüstert.
- Prüfung: Wenn der Raidleiter jemand anders ist und Amisia hat, dann sieht er dasselbe Fenster ohne Knöpfe; andere Raider sehen es nicht.
- Prüfung: Wenn du mit "Nur Nachzügler" öffnest, dann kann ein neuer Raider reservieren, und wer schon reserviert hatte, liest "nur noch für Nachzügler offen".
- Notiz: Spec `docs/specs/2026-12-23-sr-aenderung-nach-schluss.md`, DECISIONS D-270. Braucht nach dem Update einen Neustart des Spiels (neue Dateien).

### F-359 Item-Werte täglich nachprüfen
- Version: 2.167.0
- Status: gebaut
- Prüfung: Wenn du dich einloggst und gut fünf Minuten außerhalb einer Instanz spielst, dann zeigt `/amisia scan status` in der zweiten Zeile "zuletzt am" mit der Uhrzeit von heute; haben sich Werte geändert, steht einmal im Chat "Item-Werte geprüft: ... Items sind neu oder geändert."
- Prüfung: Wenn du `/amisia scan prüfen` eingibst, dann beginnt die Nachprüfung sofort, und das Spiel ruckelt dabei nicht; direkt nach einem früheren Lauf sagt sie "Erst /reload", das ist richtig.
- Prüfung: Wenn du unter Einstellungen, Werkzeuge "Item-Werte täglich nachprüfen" ausschaltest, dann startet nach dem nächsten Login nichts mehr von selbst.
- Notiz: DECISIONS D-266. Nur im Expertenmodus und im deutschen Client. Neue Werte kommen erst nach dem Ausloggen, dem Datenbau des N100 und dem nächsten Release in den Planer.

### F-358 Effekte zählen mit: Procs, Benutzen, Setboni, Verzauberungen
- Version: 2.167.0
- Status: gebaut
- Prüfung: Wenn du im Planer oder in der Ausrüstungstabelle mit der Maus über die Feurige Kriegsaxt fährst, dann nennt der Tooltip ihren Effekt (Feuerball).
- Prüfung: Wenn du auf Stufe 60 mit einer Schadens-Spezialisierung die Hand der Gerechtigkeit in der Ausrüstungstabelle ansiehst, dann steht dort "Effekt: wie ... Angriffskraft (Simulation, Stufe 60)", und "Warum?" führt "Effekt, wie Angriffskraft" als eigenen Posten.
- Prüfung: Wenn du unter Einstellungen, Ausrüstung und Wünsche "Effekte mitzählen" ausschaltest, dann stehen die Vorschläge wie vorher und dieselben Items sagen "Effekt nicht gewertet".
- Prüfung: Wenn du auf Stufe 60 als Krieger, Schurke, Vergelter oder Verstärker eine Waffe trägst und ihren Platz im Planer wählst, dann steht Kreuzfahrer mit einem Gewinn in der Liste der Verzauberungen.
- Prüfung: Wenn du als Heiler oder Tank oder unter Stufe 60 ein Effekt-Item ansiehst, dann ist seine Wertung wie vorher und der Hinweis "Effekt nicht gewertet" steht da.
- Notiz: Spec `docs/specs/2026-12-23-effektwerte-simulation.md` (freigegeben 2026-12-23), DECISIONS D-265. Gemessen mit WoWSims v1.0.130: 141 Items, 54 Setboni und 11 Verzauberungen haben für mindestens eine Spezialisierung einen Wert. Disziplin ohne Werte (keine fertige Rotation in der Simulation). Die Werte sind im Spiel nicht nachgemessen.

### F-357 Vergaben aller Raidgruppen für alle Offiziere
- Version: 2.166.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn beide Zehnergruppen am selben Abend raiden und in jeder ein Offizier mit Amisia aufnimmt, dann stehen einige Minuten nach dem Raid bei jedem Offizier beide auf der Seite Vergaben als "Raid 1" und "Raid 2" (bis 2.181.0 "Gruppe"), mit Item, Gewinner und Boss.
- Prüfung: Wenn ein Offizier an dem Abend offline war, dann hat er beide Gruppen einige Minuten nach seinem nächsten Login.
- Prüfung: Wenn du den Raid der anderen Gruppe wählst, dann steht rechts "von <Offizier>, nur ansehen", "Hinzufügen" ist aus, und die Spalte "+1" bleibt leer.
- Prüfung: Wenn du unter "Alle Raids" ein Item suchst, das nur in der anderen Gruppe fiel, dann findet es die Suche.
- Prüfung: Wenn ein Mitglied ohne Offiziersrang die Seite Vergaben öffnet, dann sieht es keinen Raid, in dem es nicht war.
- Notiz: DECISIONS D-260. Alle Offiziere brauchen 2.166.0 oder neuer.

### F-356 Funde an den Autor
- Version: 2.166.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn ein Spieler außerhalb deiner Gilde (gleicher Server, Horde) nach dem Update einloggt, dann fragt Amisia einmal "Hilfst du mit, Amisia aktuell zu halten?"; nach "Nein", "Ja, gern" oder Schließen kommt die Frage nicht wieder.
- Prüfung: Wenn er "Ja, gern" klickt und ihr beide 10 bis 15 Minuten außerhalb von Instanzen online seid, dann nennt `/amisia quellen` bei dir "Funde: ... Sätze von 1 Spielern", und bei ihm steigt die Zahl der angekommenen.
- Prüfung: Wenn er den Schalter "Funde an den Autor schicken" (Einstellungen, Quellen-Sammler) ausschaltet, dann kommt nichts mehr von ihm.
- Prüfung: Wenn seine Funde bei dir sind, dann steht er weder unter Berufe als Hersteller noch in deinen Soft-Reserves.
- Notiz: DECISIONS D-259. Du selbst und deine Gilde werden nicht gefragt.

### F-355 Gildendaten je Gilde
- Version: 2.165.1
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du nach dem Update mit deinem Hauptcharakter einloggst, dann stehen Gildenbank, Bedarf, Lootregeln, Loot-Prio und Punkte da wie vorher.
- Prüfung: Wenn du mit einem Twink in einer anderen Gilde einloggst, dann sind die Seiten Bank und Lootregeln leer, und zurück auf dem Hauptcharakter ist alles wieder da.
- Prüfung: Wenn ein Twink ohne Gilde einloggt, dann zeigt er weiter die Daten der letzten Gilde.
- Notiz: DECISIONS D-258. Raid-IDs gehen nur noch für Charaktere an die Gilde, die in ihr sind.

### F-354 Haken "Zählt als +1" bei der Vergabe
- Version: 2.165.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Lootleitung eine Runde startest und unten rechts im Roll-Fenster den Haken "Zählt als +1" wegnimmst, dann steigt beim Vergeben das Plus-Eins des Gewinners nicht, und der Chat sagt "Zählt nicht als +1.".
- Prüfung: Wenn du den Vergabe-Dialog öffnest (Alt+Shift-Klick auf ein Item), dann steht unter der Notiz der Haken "Zählt als +1": bei MS und OS gesetzt, bei SR nicht; ein Klick ändert ihn für diese Vergabe.
- Prüfung: Wenn du auf der Seite Vergaben eine Zeile anklickst und unten den Haken "Zählt als +1" wegnimmst, dann verschwindet die Zahl in ihrer Spalte "+1", und die anderen Zeilen des Spielers zählen eins weniger; "Rückgängig" holt es zurück.
- Notiz: DECISIONS D-257 (Nutzer 2026-12-22). In einem Raid mit DKP oder EPGP steht dort weiter der Preis statt des Hakens.

### F-353 Seite Quests für Einsteiger: "Was jetzt?", Gruppen, Filter
- Version: 2.164.0
- Status: gebaut
- Prüfung: Wenn du die Seite Quests öffnest, dann steht oben "Was jetzt?" mit Abgabebereit, Im Log und den annehmbaren in deiner Nähe, und die Filter sind hinter "Filter".
- Prüfung: Wenn du dort auf eine der annehmbaren Quests klickst, dann öffnet sich ihr Questweg mit "Hinführen".
- Notiz: Spec `docs/specs/2026-12-21-dungeon-journal-quests-bosse.md` (freigegeben 2026-12-21, "Passt, so bauen"). Die Filter sind ein Menü hinter "Filter" (statt Chips); die Liste beginnt mit "Im Log", dann "Verfügbar in <Zone>".

### F-352 Boss-Fähigkeiten im Dungeon-Journal
- Version: 2.164.0
- Status: gebaut
- Prüfung: Wenn du in Blackfathom > Bosse Lady Sarevess aufklappst, dann stehen über ihrer Beute "Fähigkeiten": Frostnova, Gabelblitzschlag, Verlangsamen, jede mit Symbol und einem Satz auf Deutsch.
- Prüfung: Wenn du einen Boss eines neuen Forever-Dungeons aufklappst, dann steht dort grau "Noch keine Fähigkeiten bekannt."
- Notiz: Spec `docs/specs/2026-12-21-dungeon-journal-quests-bosse.md` (freigegeben 2026-12-21, "Passt, so bauen"). DECISIONS D-256. 200 von 268 Bossen haben Fähigkeiten (CMaNGOS classic-db, mangos-classic, MyBossSuite); die neuen Forever-Dungeons noch keine, Barrow Deeps 5 von 9. Ein Boss ohne Daten zeigt "Noch keine Fähigkeiten bekannt."

### F-351 Karte: Nummer, Stufe und Haken am Bossbild
- Version: 2.164.0
- Status: gebaut
- Prüfung: Wenn du auf der Karte eines Dungeons einen Boss ansiehst, dann trägt sein Bild unten rechts seine Nummer und darüber "St. 25" in der Farbe der Stufe; ist er in diesem Lauf tot, hat er einen grünen Haken.
- Prüfung: Wenn du auf ein Bossbild klickst, dann öffnet sich der Boss unter Bosse.
- Notiz: Spec `docs/specs/2026-12-21-dungeon-journal-quests-bosse.md` (freigegeben 2026-12-21, "Passt, so bauen"). Stufen aus QuestieDB (188 Bosse); die Forever-eigenen Instanzen haben keine, dort steht keine Stufe. Bosse mit Totenkopf (UBRS, Onyxia) zeigen "St. ??".

### F-350 Dungeon-Quests wie ein Journal: EP-Kopf, Gruppen, Aufklappen, Quests abholen
- Version: 2.164.0
- Status: gebaut
- Prüfung: Wenn du Blackfathom > Quests öffnest, dann steht oben die EP aller offenen Quests mit "Nach diesen Quests: Stufe X > Y" und dem Balken, darunter die Gruppen "Im Log" und "Verfügbar" mit Zahl, jede Quest mit EP, Belohnungssymbolen, Pfeil und Raute.
- Prüfung: Wenn du dort eine Quest anklickst, dann klappt sie auf mit Ort, "Was zu tun ist", den Schritten samt Vorquests und "Sammeln"; der Pfeil eines Schritts setzt den Wegpunkt.
- Prüfung: Wenn du "Quests abholen" mehrmals klickst, dann zeigt der Wegpunkt nacheinander zu den Gebern der noch nicht angenommenen Quests, der nächste zuerst.
- Notiz: Spec `docs/specs/2026-12-21-dungeon-journal-quests-bosse.md` (freigegeben 2026-12-21, "Passt, so bauen"). Ersetzt das Quest-Journal F-138 (Antwort 4). "Lauf planen" ist jetzt ein Link: der eine rote Knopf der Ansicht ist "Quests abholen" (D-67).

### F-349 Questweg für jede Quest, Schritt für Schritt
- Version: 2.163.0
- Status: gebaut
- Prüfung: Wenn du im Planer beim Geistjägerkopfputz auf das Quest-Symbol klickst, dann öffnet sich unter Quests "Frostmaw" mit "< Alle Quests", dem Status, "Nächster Schritt: ..." und "Hinführen", darunter die offenen Vorquests mit ihren Schritten und unter "BELOHNUNG" der Kopfputz mit "« aus dem Planer".
- Prüfung: Wenn du bei einem Schritt "Töte ..." oder "Besorge ..." auf den Pfeil klickst, dann zeigen Amisias Pfeil und der Wegpunkt des Spiels zum nächsten Ort; die Raute öffnet die Weltkarte dort (nicht im Kampf, nicht in Instanzen).
- Prüfung: Wenn du eine Quest im Log hast, dann stehen ihre Ziele wie im Questlog mit Stand ("3/8"), ein fertiges mit Haken; ist alles fertig, steht "Abgabebereit" und "Gib die Quest bei ... ab" ist "« Jetzt".
- Prüfung: Wenn du eine Vorquest abgibst, dann steht sie oben in "1 Vorquest erledigt" (Klick klappt sie auf), und "Nächster Schritt" springt weiter.
- Prüfung: Wenn du unter Dungeons & Raids eine Dungeon-Quest öffnest, dann steht in ihrer Karte "Zu tun:" mit den Zielen und ihren Orten.
- Notiz: Spec `docs/specs/2026-12-21-questweg-alle-quests.md` (freigegeben 2026-12-21, "Passt."), DECISIONS D-255. Ziele, Abgeber und Orte aus QuestieDB (3071 Quests); bei den anderen "Das Ziel siehst du im Questlog". Für Frostmaw selbst kennt keine erlaubte Quelle einen Ort ("Ort unbekannt").

### F-348 Quest-Item im Planer öffnet seine Quest
- Version: 2.163.0
- Status: gebaut
- Prüfung: Wenn das Modul Quests an ist und du im Planer bei einem Quest-Item (Zeile "Quest: ...") auf das Quest-Symbol rechts klickst, dann öffnet sich die Seite Quests mit der Ansicht dieser Quest (F-349), das Item unter "BELOHNUNG" mit "« aus dem Planer".
- Prüfung: Wenn du mit der Maus auf dieses Symbol gehst, dann sagt der Tooltip "Klick: die Quest unter Quests öffnen, mit jedem Schritt bis zum Item."
- Prüfung: Wenn das Modul Quests aus ist und du dort klickst, dann sagt eine Chatzeile, wie man es einschaltet, und es kommt kein Fehler.
- Notiz: 2026-12-21, Nutzer mit Bild vom Planer (Geistjägerkopfputz, Quest Frostrachen): "wenn ich aufs Quest-Item drücke, dass ich dann zu der Quest bekomme". Keine Spec (kleine Erweiterung von F-157). Die Ansicht mit allen Schritten folgt als F-349 nach der Spec `docs/specs/2026-12-21-questweg-alle-quests.md`.

### F-347 Umbrinoth hat seine NPC-Nummer
- Version: 2.163.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids die Barrow Deeps öffnest, nachdem du Umbrinoth im Raid gesehen hast, dann hat er ein rundes Bild statt des Totenkopfs.
- Prüfung: Wenn du `/amisia selbsttest` machst, dann steht unter "Bossbilder" `259913=` mit einer Zahl dahinter; steht dort `259913=-`, kennt das Spiel ihn noch nicht (bitte melden).
- Notiz: 2026-12-21, Nutzer: "'n Porträt für Umbrinoth finden und das dann einbauen", dann "such alles, was geht". NPC 259913 aus AllTheThings 0350e3ff92 (MIT, `n(259913)` in "1.0 - barrow deeps.lua"); dieselbe Nummer nennen NaowhForever und ein weiteres Addon ohne Lizenz (nicht übernommen, D-04). Der Spiel-Scan bekam für 259913 keine Antwort (`npc_empty`): der Server nennt den geheimen Boss vermutlich erst, wenn man ihn gesehen hat. Eine Anzeige-ID hat keine erlaubte Quelle (Forever hat keine Tabelle JournalEncounterCreature). Mit dem Abruf kam der ganze neue Stand von AllTheThings. Dieser nennt die Beute von "Torment of the Sayaad" unter Darlissa (NPC 259906), die als zehnter Boss erschien: `boss_alias` in `tools/forever_dungeons.json` macht sie zu diesem Kampf (2026-12-21); neu sind auch die Seltenen Umbra und Gill der Drowned City.

### F-346 Item-Quellen aus WoWSims
- Version: 2.162.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner ein Teil des Dungeon-Sets 2 (z. B. von "Battlegear of Heroism") ansiehst, dann steht als Quelle der Händler Deliana (Eisenschmiede) bzw. Mokvar (Orgrimmar).
- Prüfung: Wenn du im Planer ein Set-Teil der Forever-Raids (z. B. "Krone der Überzeugung") ansiehst, dann steht als Quelle der Boss, der seine Marke droppt (hier Onyxia).
- Prüfung: Wenn du im Planer "ohne bekannte Quelle" einschaltest, dann sind es rund 180 Items weniger als vorher.
- Prüfung: Wenn du als Krieger unter "Bekannte Sets" schaust, dann gibt es neben den Pre-BiS-Sets auch "Furor BiS", "Waffen BiS" und "Schutz offensiv BiS".
- Notiz: DECISIONS D-252. Nur für Items, die keine andere Quelle erklärt, nur Phase 1.

### F-344 Neue Daten jeden Morgen auf dem eigenen PC
- Version: -
- Status: geplant
- Prüfung: Wenn du abends ausloggst und am nächsten Morgen nach 6 Uhr WoW startest, dann sind die Items und Quellen dieses Abends im Planer und im Journal.
- Prüfung: Wenn die Prüfung des Datenbaus rot ist, dann bleibt der PC beim alten Stand, und `~/addons/_auto/amisia-data.txt` nennt im Block "Auf dem PC" den Grund.
- Prüfung: Wenn eine Sitzung gerade ungepushten Code auf den PC kopiert hat, dann überschreibt die Automatik ihn nicht und sagt es im Bericht.
- Notiz: DECISIONS D-253. Nur der eigene PC: kein Push, kein Release, nichts für die Gilde.

### F-343 Bonus-Boss: Umbrinoth zählt nicht zum Durchgang
- Version: 2.161.2
- Status: gebaut
- Prüfung: Wenn du unter Raids die Barrow Deeps öffnest, dann steht bei Umbrinoth (Boss 9) "Bonus-Boss" unter dem Namen und im Kopf über seiner Beute.
- Prüfung: Wenn du in den Barrow Deeps die acht anderen Bosse tötest, dann endet die Laufzeit mit Sonya Darkhallow, die Leiste sagt "Bosse 8/8", und Umbrinoth ist nicht "als Nächstes".
- Prüfung: Wenn du im Ausrüstungsplaner die Quelle eines Umbrinoth-Items ansiehst, dann steht "Umbrinoth (Bonus-Boss)".
- Notiz: DECISIONS D-250. Erkannt am Flag 0x40 der Client-Tabelle DungeonEncounter, das im ganzen Client nur Umbrinoth trägt; der Erfolg "Conqueror of the Deeps" verlangt die acht anderen. Die Zeile "Umbrinoth - Tiefengrabhügel" im Tooltip kommt von Vulscan, nicht von Amisia.

### F-342 Weitergegebene Gruppenbeute zählt nur einmal
- Version: 2.161.2
- Status: gebaut
- Prüfung: Wenn die Lootleitung ohne Plündermeister ein Item per Bedarf gewinnt und es danach an einen Raider vergibt, dann steht bei den alten Raids hinter "bekam" nur der Raider.
- Prüfung: Wenn sie danach "Rückgängig" klickt, dann steht wieder ihr Gruppenbeute-Gewinn da.
- Prüfung: Wenn du nach dem Update einloggst, dann steht beim Onyxia-Raid vom 20.12. unter "Alte Raids" hinter "bekam" nicht mehr Flori Jr neben dem Raider.
- Notiz: DECISIONS D-231 Nachtrag. Am echten Spielstand: 7 Gruppenbeute-Vergaben an Flori Jr ersetzt, 3 nie weitergegebene bleiben.

### F-341 SR-Zeilen ganz lesen
- Version: 2.161.1
- Status: gebaut
- Prüfung: Wenn du auf der SR-Seite (Items oder Alte Raids) eine Zeile anklickst, deren Namen abgeschnitten sind, dann zeigt der Tooltip alle Namen und wer es bekam.
- Prüfung: Wenn du dieselbe Zeile noch einmal anklickst, dann kommt wieder der Item-Tooltip.
- Notiz: Wunsch des Nutzers 2026-12-20 mit Bild der alten Raids. Shift-Klick fügt weiter den Link ein.

### F-340 Gelöschte SR-Liste und „Immer ich“ erreichen alle
- Version: 2.161.1
- Status: gebaut
- Prüfung: Wenn du eine SR-Liste löschst, während ein Raider kurz offline ist, und er innerhalb von drei Minuten wiederkommt, dann ist die Liste auch bei ihm weg.
- Prüfung: Wenn ein Assistent mit „Lootleitung: Immer ich“ ohne laufende Aufzeichnung eine Würfelrunde startet, dann bekommen auch Raider, die später in den Raid kamen, das Würfel-Fenster.
- Notiz: DECISIONS D-237 und D-249 Nachtrag, aus der Prüfung vom 2026-12-20.

### F-339 SR-Übergabe, Laden und Entfernen ohne Fehler
- Version: 2.161.1
- Status: gebaut
- Prüfung: Wenn du auf der SR-Seite unter "Alte Raids" mit der Maus über "Entfernen" fährst, dann kommt kein Lua-Fehler.
- Prüfung: Wenn du die SR-Runde übergibst und der andere erst nach über einer Minute "Übernehmen" klickt, dann führst du sie weiter und er bekommt "Das Angebot ist abgelaufen".
- Prüfung: Wenn du bei laufender SR-Runde einen alten Raid "Laden" klickst, dann schließt sich das SR-Fenster bei den Raidern.
- Notiz: Aus der Prüfung vom 2026-12-20 (DECISIONS D-237 Nachtrag); der Lua-Fehler kam vom Nutzer.

### F-338 Würfel-Fenster kommt auch direkt nach dem Boss an
- Version: 2.161.1
- Status: gebaut
- Prüfung: Wenn die Lootleitung direkt nach einem Boss ein Item mit Alt-Klick aus der Tasche verrollt, dann bekommen die Raider mit Amisia das Würfel-Fenster.
- Prüfung: Wenn die Runde trotzdem nicht rausgeht, dann steht bei der Lootleitung im Chat „Würfel-Fenster: Die Runde für … ging nicht rechtzeitig raus“.
- Prüfung: Wenn jemand ohne Lootleitung im Raid eine Runde startet, dann steht bei ihm einmal „Würfel-Fenster: Die Raider bekommen keins.“ mit dem Grund.
- Notiz: DECISIONS D-249. Ursache im Spiel nicht bewiesen; die Simulation des Falls ging erst mit voller Sendeschlange schief.

### F-337 Im SR-Fenster nur der Kopf der eigenen Fraktion
- Version: 2.161.1
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster einer Runde für Onyxias Hort links "Onyxia" anklickst, dann steht "Onyxias Kopf" nur noch einmal da, der deiner Fraktion.
- Prüfung: Wenn ein Raider den Kopf reserviert hat und Onyxias Kopf fällt, dann zählt die Reservierung wie bisher.
- Notiz: DECISIONS D-223 Nachtrag. Ebenso Nefarians Kopf (19002 Horde, 19003 Allianz). "Alle SRs" zeigt weiter, was Raider reserviert haben.

### F-336 Gebundene Handwerks-Items nur mit dem Beruf
- Version: 2.161.1
- Status: gebaut
- Prüfung: Wenn du keine Lederverarbeitung hast und im Ausrüstungsplaner mit einem Druiden um Stufe 27 den Kopfplatz anklickst, dann fehlen "Lederhelm des Verteidigers" und die anderen Lederhelme, die beim Aufheben binden; Hergestelltes, das du kaufen kannst, steht weiter da.
- Prüfung: Wenn du Lederer mit genug Skill bist, dann stehen sie wieder in der Liste.
- Prüfung: Wenn du in der Ausrüstung den Chip "Berufe: meine" anklickst, dann steht dort "Berufe: alle" und die gebundenen Items sind wieder Vorschläge.
- Notiz: DECISIONS D-248. Ohne Spec (der Filter besteht seit langem, neu ist der Standard). Die Suche nach Namen findet weiter alles.

### F-335 Weniger kurze Ruckler
- Version: 2.161.0
- Status: gebaut
- Prüfung: Wenn du lootest, verkaufst oder die Bank öffnest und schließt, dann hakt das Spiel weder dabei noch ein paar Sekunden danach.
- Prüfung: Wenn du nach einigem Spielen Übersicht, Ausrüstung, Dungeons, Raids, Karte, Quests oder Berufe öffnest, dann wechselt die Seite sofort und ohne Standbild; beim allerersten Mal steht kurz "Amisia rechnet ..." da, sonst der letzte Stand, und kurz danach stimmen die Werte.
- Prüfung: Wenn du die Weltkarte offen hast und ihr Fenster verschiebst, dann folgt die Routen-Leiste wie vorher.
- Prüfung: Wenn du `/amisia leistung an` tippst, alle Seiten zweimal öffnest, mit `/amisia leistung aus` beendest und dich ausloggst, dann liest `python3 tools/build.py perf` auf dem N100 die neue Messung; bei "Refresh dungeons", "planner", "overview", "raidjournal", "map" und "quests" steht beim zweiten Öffnen kein Aufruf mehr über etwa 20 ms (das erste baut die Rahmen), neu sind die Zeilen "Slices ...".
- Prüfung: Wenn du nach dem Login zum ersten Mal auf einen Questgegenstand zeigst, dann erscheint der Tooltip ohne Haker.
- Notiz: DECISIONS D-246, D-247. Ohne Spec (nur Leistung, keine Anzeige ändert sich außer "Amisia rechnet ...").

### F-334 Tooltip auch für noch nicht geladene Items
- Version: 2.161.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner mit der Maus auf "Band von Accuria" zeigst, dann erscheint ein Tooltip mit Werten und Quellen, auch wenn das Spiel das Item noch nicht kennt.
- Prüfung: Wenn das Spiel das Item danach lädt, dann wechselt der Tooltip von selbst zu dem des Spiels, die Zeilen von Amisia bleiben darunter.
- Notiz: DECISIONS D-245, Nachtrag.

### F-333 Quellenangabe im Ausrüstungsplaner
- Version: 2.161.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner den Ringplatz anklickst, dann steht bei "Band von Accuria" "Drop: 5 Gegner (Durotar, Tirisfal)" statt nur eines Gegners.
- Prüfung: Wenn du mit der Maus darauf zeigst, dann nennt der Tooltip unter "Quellen" die Gegner je Gebiet; bei einem Questitem die Quest mit Stufe und Ort.
- Prüfung: Wenn in der Übersicht der Ausrüstung eine Quelle nicht in die Zeile passt, dann steht sie ohne Gebiet da und ist nicht abgeschnitten.
- Notiz: DECISIONS D-245.

### F-332 Das richtige Symbol statt eines Fragezeichens
- Version: 2.161.0
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner den Ringplatz anklickst, dann zeigt "Band von Accuria" sofort sein Ringsymbol und kein Fragezeichen.
- Notiz: DECISIONS D-244. Das Spiel gibt für ein noch nicht geladenes Item sein Fragezeichen; Amisia nimmt dann das Symbol aus dem Item-Scan. Kennt auch der Scan keins, bleibt das Fragezeichen.

### F-331 Questbelohnungen nur von der eigenen Fraktion
- Version: 2.161.0
- Status: gebaut
- Prüfung: Wenn du als Hordler im Ausrüstungsplaner einen Platz anklickst, dann steht dort kein Item aus einer Allianzquest (z. B. "Important Heirlooms" aus Eisenschmiede); bei der Allianz umgekehrt.
- Notiz: DECISIONS D-244. Der Filter gilt schon länger, aber bei 31 Quests kannten die Daten die Fraktion nicht. Suchst du ein Item mit Namen, findest du es weiter, mit [A] oder [H] hinter der Quest.

### F-330 Der Flügel des Scharlachroten Klosters steht schon beim Betreten fest
- Version: 2.159.0
- Status: gebaut
- Prüfung: Wenn du zu Fuß in die Bibliothek gehst, dann nennt die Dungeon-Leiste gleich "Scharlachrotes Kloster: Bibliothek".
- Prüfung: Wenn du in Friedhof, Waffenkammer oder Kathedrale einmal zu Fuß hineingehst und den ersten Boss besiegst, dann steht der Flügel beim nächsten Betreten sofort fest.
- Notiz: DECISIONS D-243, Nachtrag F-330. Die Türen merkt sich Amisia accountweit.

### F-329 Der Teil von Düsterbruch steht schon beim Betreten fest
- Version: 2.159.0
- Status: gebaut
- Prüfung: Wenn du zu Fuß durch das Portal von West gehst, dann nennt die Dungeon-Leiste gleich "Düsterbruch: West" mit dessen Bossen, vor dem ersten Kill; bei Ost und Nord genauso.
- Prüfung: Wenn du hineinbeschworen wirst, dann gelten bis zum ersten Kill alle drei als möglich.
- Notiz: DECISIONS D-243, Nachtrag.

### F-328 Düsterbruch in drei Teilen: Ost, West und Nord
- Version: 2.159.0
- Status: gebaut
- Prüfung: Wenn du Dungeons & Raids > Dungeons öffnest, dann stehen dort Düsterbruch Ost (54-60), West (56-60) und Nord (56-60) statt einem Düsterbruch.
- Prüfung: Wenn du einen Teil öffnest, dann zeigt er nur seine Bosse, seine Beute, seine Quests und seine Karten.
- Prüfung: Wenn du in Ost Alzzin besiegst, dann endet die Lauf-Zeit mit einer Bestzeit; deine alten Läufe in Ost stehen dort auch.
- Prüfung: Wenn du West oder Nord öffnest, dann zeigt der Reiter Zugang den Mondsichelschlüssel und dass er von Pusillin in Ost kommt.
- Prüfung: Wenn du bei einem Teil den Wegpunkt setzt, dann führt er zu dessen eigenem Portal in Feralas.
- Notiz: DECISIONS D-243, nach der Regel des Scharlachroten Klosters (D-106).

### F-327 Charaktere im Item-Tooltip nur, wenn es kein anderes Addon zeigt
- Version: 2.159.0
- Status: gebaut
- Prüfung: Wenn ein anderes Addon im Item-Tooltip zeigt, welcher Charakter ein Item hat, dann steht "Deine Charaktere" von Amisia höchstens beim ersten Item noch dabei und danach nicht mehr, auch nach einem `/reload`.
- Prüfung: Wenn du dieses Addon ausschaltest, dann kommen Amisias Zeilen nach fünf verschiedenen solchen Items von selbst zurück.
- Prüfung: Wenn Amisia die Zeilen zeigt, dann stehen "Deine Charaktere" und die Zahlen hellblau da, die Namen in ihrer Klassenfarbe.
- Notiz: DECISIONS D-219. Erkannt an den Zeilen des Tooltips, nicht am Namen des Addons.

### F-326 Würfel-Fenster in der Gruppe für jeden, der den Loot verteilt
- Version: 2.158.2
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du in einer Gruppe (kein Raid) als Gruppenleiter oder Plündermeister ein Item verrollst, dann geht das Würfel-Fenster bei dir und bei jedem in der Gruppe mit dieser Version auf.
- Prüfung: Wenn ein Mitspieler darin "Mainspec" klickt, dann steht sein Wurf in deinem Fenster "Amisia Rolls".
- Notiz: DECISIONS D-38, Nachtrag 2026-12-18.

### F-325 SR-Liste löschen und abbrechen bei allen, "(nicht im Raid)" nur mit Raid oder Gruppe
- Version: 2.158.1
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Leiter in einer Gruppe eine SR-Runde beendest und auf der Seite Soft-Reserves "Löschen" klickst, dann ist die Liste nach wenigen Sekunden auch beim Raider weg (beide mit 2.158.1).
- Prüfung: Wenn du eine laufende SR-Runde mit "Abbrechen" abbrichst, dann sind ihre Reservierungen beim Raider weg.
- Prüfung: Wenn du eine SR-Runde nur beendest, dann steht die Liste beim Raider weiter da.
- Prüfung: Wenn du in einer Gruppe (kein Raid) die Seite Soft-Reserves öffnest, dann stehen die Namen der Gruppe ohne "(nicht im Raid)" da, und nur wer fehlt, ist grau markiert.
- Notiz: DECISIONS D-236, Nachtrag 2026-12-18.

### F-324 Lauf-Zeiten minimieren
- Version: 2.158.0
- Status: gebaut
- Prüfung: Wenn du im Fenster "Lauf-Zeiten" auf das rote Minus neben dem X klickst, dann bleibt eine kleine Leiste mit Dungeon, laufender Zeit und "3/8 Bosse"; ein Klick darauf öffnet das Fenster dort wieder.
- Prüfung: Wenn du den Dungeon zurücksetzt und neu anfängst, während es minimiert ist, dann kommt beim ersten Kampf nur die Leiste, nicht das große Fenster.
- Prüfung: Wenn der Lauf ohne Ende aufhört (zurückgesetzt, "Lauf abbrechen"), dann verschwindet die Leiste; `/amisia zeiten` öffnet das ganze Fenster.
- Prüfung: Wenn ein Kampf oder Bosskampf beginnt oder endet, du stirbst oder ein anderer den Dungeon zurückgesetzt hat, dann bleibt das Fenster oder die Leiste offen und die Uhr läuft.
- Prüfung: Wenn du Fenster oder Leiste mit dem X schließt, dann bleibt es für diesen Lauf zu, auch nach einem Ladebildschirm.
- Notiz: Nutzer 2026-12-18 mit einem Bild des Fensters: "Können wir hier auch 'n Minimierbutton reinmachen?" `W.MinButton`, `W.MiniBar` wie F-323; "minimiert" steht in `settings.runTimerWindow.folded`.

### F-323 SR-Fenster minimieren
- Version: 2.158.0
- Status: gebaut
- Prüfung: Wenn du im SR-Fenster auf das rote Minus links neben dem X klickst, dann klappt es zu einer kleinen Leiste zusammen; ein Klick auf die Leiste öffnet es dort wieder, Ziehen verschiebt sie.
- Prüfung: Wenn die Leiste zu sehen ist und jemand reserviert oder die Runde geschlossen wird, dann ändert sich ihre zweite Zeile ("Raider (3/25)", "Geschlossen", bei Raidern "Noch 1 von 2 frei").
- Prüfung: Wenn die Runde beendet wird, dann verschwindet die Leiste.
- Notiz: Nutzer 2026-12-18: "beim SR-Fenster auch so 'n Minimier-Button machen wie im Hauptfenster". Gemeinsame Teile `W.MinButton`, `W.MiniBar` (D-71).

### F-322 Alle Fenster ziehbar, Rahmen wie im Spiel
- Version: 2.157.0
- Status: gebaut
- Prüfung: Wenn du in einem Fenster von Amisia (z. B. Soft-Reserves, Gewichte, Plündermeister) unten rechts am Griff ziehst, dann wird es größer oder kleiner, Listen und Textfelder nutzen den Platz, und die Ecke oben links bleibt stehen.
- Prüfung: Wenn du den Griff eines kleinen Fensters (z. B. Vergabe oder eine Frage) ziehst, dann wird das ganze Fenster größer oder kleiner.
- Prüfung: Wenn du danach `/reload` machst und das Fenster wieder öffnest, dann hat es noch deine Größe; ein Rechtsklick auf den Griff gibt ihm die ursprüngliche zurück.
- Prüfung: Wenn du ein Fenster ansiehst, dann ist am linken Rand unter der Titelleiste kein heller Streifen mehr, der Abstand zum Rahmen ist links und rechts gleich, und nichts vom Hintergrund steht über den Rahmen hinaus.
- Notiz: Spec docs/specs/2026-12-18-fenster-groesse-rahmen.md; DECISIONS D-242.

### F-320 Gezeichnete Karten der drei Raids
- Version: 2.157.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Raids die Karte der Tiefengrabhügel öffnest, dann siehst du eine Pergamentkarte mit farbigen Räumen, dem Titel im Spruchband und den deutschen Raumnamen; Bosse und Weg liegen in den Räumen und Gängen.
- Prüfung: Wenn du auf der Karte des Hyjalgipfels durch die vier Ebenen blätterst, dann hat jede ihre eigene gezeichnete Karte, auch Unterholz, Wurzelspitze und Traumgebundene Spitze.
- Prüfung: Wenn du die Karte von Onyxias Hort öffnest, dann zeigt sie die gezeichnete Karte des Spiels, und Onyxia steht in ihrer Höhle.
- Prüfung: Wenn du in den Einstellungen unter Dungeonkarte "Stil der Karten" auf "Spielgrafik" stellst, dann kommen die alten Bilder zurück.
- Prüfung: Wenn du mit "Position" durch einen der Raids läufst, dann läuft dein Punkt in den Gängen der Karte mit.
- Notiz: DECISIONS D-240. Nach dem Update WoW einmal ganz schließen und neu starten (neue Bilder).

### F-308 Weg, Bosse und Durchgänge auf den Dungeon- und Raidkarten
- Version: 2.145.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Raids die Karte der Tiefengrabhügel öffnest, dann stehen dort der Eingang, acht Bosse und eine Linie, deren goldenes Stück mit Pfeilen zum ersten Boss führt.
- Prüfung: Wenn in einem Dungeon der nächste Boss stirbt, dann rückt das goldene Stück auf der Karte zum übernächsten weiter.
- Prüfung: Wenn du auf der Karte des Hyjalgipfels auf eine Tür klickst, dann öffnet sich die andere Ebene mit Bossen und Weg.
- Prüfung: Wenn du in den Einstellungen unter Dungeonkarte "Weg auf der Karte" auf "aus" stellst, dann verschwindet die Linie sofort.
- Prüfung: Wenn du die Karte der Schwarzfelstiefen öffnest, dann steht Lord Incendius am Schwarzen Amboss und nicht mehr am Platz seines Nachbarn.
- Notiz: Spec `docs/specs/2026-12-14-dungeonwege.md`, DECISIONS D-232. Ohne Weg: Burg Schattenfang und Teile von Gnomeregan, Scholomance, Stratholme, Schwarzfelsspitze und dem Tempel von Atal'Hakkar.

### F-291 Kleine Dungeonkarte, Bossbilder auf der Karte, zwölf neue Karten
- Version: 2.138.0
- Status: gebaut
- Prüfung: Wenn du in einem Dungeon in der Dungeon-Leiste auf "Karte", im Minimap-Menü auf "Dungeonkarte zeigen" oder die Taste drückst, die du in der Tastenbelegung des Spiels unter "Amisia: Dungeonkarte" gewählt hast, dann öffnet sich die kleine Karte neben dem Spiel; "Karte" und die Taste schließen sie wieder, und Platz und Größe bleiben nach `/reload`.
- Prüfung: Wenn du die Karte eines Dungeons ansiehst, dann stehen die Bosse mit ihrem runden Bild darauf; ein in diesem Lauf getöteter ist grau, der nächste hat einen goldenen Rand, und ein Klick öffnet den Boss.
- Prüfung: Wenn du Burg Schattenfang, den Kral der Klingenhauer, Zul'Farrak, Blackmaw Hold, Dalaran, Drowned City, Alcaz Prison, Excavation Site, Shaper's Terrace, Krol'dok Stronghold, Hyjal Summit oder Barrow Deeps öffnest und "Karte" wählst, dann steht dort eine Karte ohne leere, verdrehte oder versetzte Stücke.
- Prüfung: Wenn du bei Burg Schattenfang, Drowned City, Blackmaw Hold oder Alcaz Prison auf die Ebenenpfeile klickst, dann zeigt jede Ebene ihren Namen und ihr eigenes Bild.
- Prüfung: Wenn "Position" und "Folgen" an sind und du in Gnomeregan auf eine andere Ebene läufst, dann wechselt die Karte einmal auf diese Ebene und flackert nicht hin und her.
- Notiz: Spec `docs/specs/2026-12-12-live-position-dungeons.md`, DECISIONS D-218. Die kleine Karte öffnet auch mit `/amisia karte klein` und mit "Kleine Karte" auf der Seite; von selbst beim Betreten nur mit der Einstellung dafür (aus).
- Notiz: Nach dem Update WoW einmal ganz schließen und neu starten; `/reload` reicht nicht (neue Dateien, neue Tastenbelegung).
- Notiz: Auf manchen Ebenen kennt keine Quelle die Höhe (z. B. Burg Schattenfang); liegen dort zwei Ebenen übereinander, kann der Punkt auf der falschen stehen, bis du die richtige mit den Pfeilen wählst.

### F-275 Fehlerbericht mit Umfeld: Build, Gruppe, Instanz, Fehlerzahl
- Version: 2.130.0
- Status: gebaut
- Prüfung: Wenn du über die Feedback-Seite einen Bug-Bericht schickst, dann steht in der Zeile "Geht mit:" Build, Gruppe (oder "allein"), in einer Instanz ihr Name mit Schwierigkeit und die Zahl der Fehler seit dem Login.
- Notiz: Spec `docs/specs/2026-12-06-loot-werkzeug.md` Teil E.

### F-257 Ausrüstungsplaner für eine andere Klasse
- Version: 2.123.1
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner über der Liste auf das Wappen des Kriegers klickst (deine Klasse steht vorne, das gewählte Wappen hat einen Goldrand; dieselbe Wahl auch über deinen Namen oben links) und daneben "Schutz" wählst, dann steht über der Liste "Plan für: Krieger · Schutz" in Kriegerfarbe.
- Prüfung: Wenn du "Magier" wählst, dann steht kein Plattenteil in der Liste, und das Modell trägt nur die Ziele des Magiers, nichts von deiner Ausrüstung.
- Prüfung: Wenn du dort einen Vorschlag mit gedrückter Alt-Taste anklickst (seit F-408), dann steht er oben als "Deine Wahl" und in seiner Zeile "gewählt", das Modell trägt ihn, und nach `/reload` (auch auf einem Twink) mit derselben Klasse steht die Wahl wieder da.
- Prüfung: Wenn du "Meine (Name)" wählst, dann zeigt der Planer wieder deinen Charakter mit "angelegt", Wertung und deinen Wahlen, unverändert.
- Prüfung: Wenn eine andere Klasse gewählt ist, dann sind Ziele und Wunschliste grau mit dem Tooltip "Nur für deinen Charakter.", und ein Item-Tooltip in den Taschen zeigt weiter deine eigenen Upgrades.
- Notiz: Spec `docs/specs/2026-12-02-planer-andere-klasse.md`, DECISIONS D-188. Gespeichert in `AmisiaDB.bis.plans` (für alle Charaktere); die gewählte Klasse nur bis `/reload`.

### F-256 Eigene Gewichte: Skalen-Zeilen einfügen
- Version: 2.121.0
- Status: gebaut
- Prüfung: Wenn du im Fenster "Gewichte" auf "Einfügen" klickst und eine Skalen-Zeile wie `( Skala: v1: "Schatten": Class=Priest, Intellect=0.24, SpellDamage=1, SpellHitRating=1.14, IsCloth=1, RedSocket=5 )` einfügst, dann nennt die Vorschau drei erkannte Werte (Intelligenz, Zaubermacht, Trefferwertung) und "unbekannt: IsCloth, RedSocket", und "Übernehmen" legt den Satz "Schatten" an.
- Prüfung: Wenn du dieselbe Zeile mit einem anderen Wort am Anfang (statt `Skala`) einfügst, dann liest Amisia sie genauso.
- Prüfung: Wenn eine eingefügte Zeile mehr als 12 unbekannte Namen hat, dann nennt die Vorschau die ersten 12 und "und N weitere".
- Notiz: DECISIONS D-183. Nur Einfügen; "Kopieren" gibt weiter nur Amisias eigene Zeile `( Amisia: v1: ...`. Das Wort am Anfang der Klammer zählt nicht. Bei zwei Namen für einen Wert (`HitRating` und `SpellHitRating`) zählt der größere; dazu `OneHandDps` und `TwoHandDps` als Waffen-DPS.

### F-255 Selbsttest: Anzahl eines Gegenstands in den Taschen
- Version: 2.121.0
- Status: gebaut
- Prüfung: Wenn du mit Gegenständen in den Taschen `/amisia selbsttest` eingibst, dann steht unter "Item-Konstanten" die Zeile "Anzahl in den Taschen: Gegenstand N: M, gleich gezählt" (OK) oder "... Client M, Taschen K (Abweichung)" (FEHLER); bitte die Zeile schicken.
- Prüfung: Wenn deine Taschen leer sind, dann steht dort "keine Gegenstände in den Taschen".
- Notiz: Keine Spec (eine Prüfzeile). Verglichen wird `C_Item.GetItemCount` (sonst `GetItemCount`, ohne Bank) mit der Summe der Stapel aus `C_Container.GetContainerItemInfo` in den Taschen 0 bis 4, für den ersten Gegenstand, der nicht angelegt ist. Davon hängen die Zahlen der Berufe, der Magier-Schriftrollen und der Hinweis "in der Bank oder den Taschen" ab.

### F-254 Neuer Lauf nach einem Zurücksetzen durch andere
- Version: 2.182.0
- Status: gebaut
- Prüfung: Wenn du einen 5er-Dungeon mit mehreren Bossen machst, dann bleiben alle Haken bis zum Ende stehen, und unter "Zeiten" steht danach ein einziger Lauf mit allen Bossen.
- Prüfung: Wenn ein anderes Gruppenmitglied den Dungeon zurücksetzt (du bekommst keine Chatzeile), ihr wieder hineingeht und der erste Boss noch einmal stirbt, dann zählt die Dungeon-Leiste ab ihm wieder "Bosse 1/N", und die Uhr läuft seit dem ersten Kampf.
- Prüfung: Wenn du die Seite "Zeiten" der Todesminen öffnest, dann ist die falsche Bestzeit von 0:19 weg.
- Notiz: DECISIONS D-321 (ersetzt D-182). Die erste Fassung las die zoneUID der Kreaturen; die Spieldaten zeigten, dass sie auf Forever je Kopie nicht gleich bleibt, und Läufe zerfielen in Stücke.

### F-253 Quests als eigenes Modul "Amisia: Quests"
- Version: 2.122.0
- Status: gebaut
- Prüfung: Wenn du nach dem Release am PC `tools/install_junctions.ps1` als Administrator ausgeführt und WoW ganz neu gestartet hast, dann steht in der AddOn-Liste "Amisia: Quests" mit Schriftrollen-Symbol, und es ist aus.
- Prüfung: Wenn "Amisia: Quests" aus ist, dann fehlt die Seite Quests, Dungeons & Raids zeigt die Dungeon-Quests je Dungeon weiter (mit "erledigt / alle" in der Tabelle), und es kommt kein Lua-Fehler.
- Prüfung: Wenn du in Einstellungen > Module "Quests" anhakst und neu lädst, dann steht die Seite Quests in Dungeons & Raids wie vorher, und Questgegenstände und Quest-Start-Fenster gehen wieder.
- Prüfung: Wenn du dort "Dungeons & Raids" abhakst, dann steht neben "Quests" "braucht Dungeons & Raids", und nach dem Neuladen fehlen beide Seiten ohne Fehler.
- Prüfung: Wenn du in Dungeons & Raids das Zahnrad öffnest, dann stehen "Meinen Dungeon-Queststand mit der Gruppe teilen" und "Erledigte Dungeon-Quests ausblenden" im Abschnitt "Dungeon-Quests" und haben ihren alten Stand.
- Notiz: Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` Teil 4, DECISIONS D-187: die Seite Quests, die Quest-Items mit ihrem Fenster, der Quest-Start und die Questdaten in `Amisia_Quests/`, beim ersten Start in der AddOn-Liste aus; die Dungeon-Quests bleiben bei Dungeons & Raids (`Gear/QuestFacts.lua`). Das Modul braucht Dungeons & Raids.

### F-252 Ausrüstung übersichtlicher: alle Plätze nach Platz, "BiS"
- Version: 2.123.1
- Status: gebaut
- Prüfung: Wenn du am Modell den Kopf anklickst, dann zeigt die Liste nur Kopfteile, das beste trägt in seiner Zeile "BiS · Stufe N · <Quelle>", jede Zeile rechts den Zuwachs in Prozent (oder "angelegt", "neu"), das Symbol der Quellart und den Stern.
- Prüfung: Wenn du rechts über der Liste "Alle Plätze" anklickst, dann steht über der Liste "Alle Plätze" und darunter je Platz ein Kopf mit seinem Symbol und Namen und die drei besten Items; ein Klick auf ein Item macht es zu deiner Wahl für diesen Platz.
- Prüfung: Wenn du dort auf einen Kopf wie "Hände", auf einen Platz am Modell oder noch einmal auf "Alle Plätze" klickst, dann zeigt die Liste wieder nur einen Platz mit "Deine Wahl" oben, und das bleibt nach `/reload` so.
- Notiz: Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` Teil 3, DECISIONS D-186. Der Kopf des Modells mit Name, Stufe und der Spezialisierung als Auswahl, die Plätze mit Qualitätsrand und das "+" neben einem Platz ohne Verzauberung gab es schon (F-149, D-80); neu sind die Liste aller Plätze und "BiS". Gemerkt in `settings.bis.slotFilter`.
- Notiz: Die Reihe mit einem Symbol je Platz über der Liste (2.122.0) ist seit D-190 weg; dort stehen die Klassen-Wappen (F-257), "Alle Plätze" am rechten Ende.

### F-272 Quellenlücken: PvP-Rang, Quests, Dungeon- und Mob-Drops aus ForeverDB
- Version: 2.129.1
- Status: gebaut
- Prüfung: Wenn du im Ausrüstungsplaner "ohne bekannte Quelle" ansiehst, dann stehen dort deutlich weniger Items als vorher (rund 630 statt rund 1060 für alle Klassen).
- Prüfung: Wenn du mit der Maus auf ein Premier-PvP-Teil (z. B. Premier Warlord's Magus Cowl) gehst, dann nennt die Quelle "Rang-Quartiermeister" mit der Seite.
- Prüfung: Wenn du die Quelle der Gutcutter-Axt (Gutcutter Hatchet) ansiehst, dann nennt sie Zul'Farrak mit Nekrum Gutchewer und Shadowpriest Sezz'ziz.
- Notiz: DECISIONS D-205. Nur Zeilen "in Forever gesehen" oder "Forever-Client", nie Classic; PvP-Hinweise, weil der Rang im Namen steht.

### F-271 Beute nach Spec im Spec-Menü, sortiert nach Dropchance, der gewählte Boss im Kopf
- Version: 2.130.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids einen Boss wählst und oben im Spec-Menü "Alle" steht, dann steht rechts seine ganze Beute, die höchste Dropchance oben.
- Prüfung: Wenn du im Spec-Menü eine Spezialisierung wählst, dann stehen nur noch Items, die sie tragen und brauchen kann (kein Stoff, keine Platte für einen Priester), und deine Wünsche.
- Prüfung: Wenn du wieder "Alle" wählst, dann ist die ganze Beute zurück, und der Ausrüstungsplaner behält die zuletzt gewählte Spec.
- Prüfung: Wenn du in der Übersicht einen Boss anklickst, dann zeigt das Porträt oben rechts im Kopf diesen Boss, auch nachdem die Maus über andere Bosse gefahren ist.
- Prüfung: Wenn du unter Dungeons & Raids einen Boss mit grauer Beute ansiehst (z. B. Kanonenmeister Willey), dann steht kein graues Item mehr in seiner Liste.
- Notiz: DECISIONS D-204, ändert D-203: der Haken "Nur für dich" entfällt.
- Notiz: Seit 2026-12-06 ohne graue Items (D-204, Ergänzung).

### F-270 Dungeonkarten ohne Besuch: Kacheln des Spiels, Bosse und Eingang
- Version: 2.129.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids die Todesminen öffnest und "Karte" wählst, ohne je drin gewesen zu sein, dann steht dort eine Karte der Instanz statt "Amisia kennt die Karte dieser Instanz noch nicht", ohne verdrehte, gespiegelte oder versetzte Kacheln.
- Prüfung: Wenn du mit der Maus auf das Bild eines Bosses auf der Karte gehst, dann nennt der Tooltip den Boss und "Ort nach Classic-Daten, in Forever kann er abweichen."; der grüne Dungeon-Punkt heißt "Eingang".
- Prüfung: Wenn du das Scharlachrote Kloster: Bibliothek öffnest und "Karte" wählst, dann öffnet sie auf der Ebene der Bibliothek, und die Pfeile wechseln durch "Ebene n von 7".
- Prüfung: Wenn du in einem Lauf einen Boss getötet hast, dann ist sein Bild auf der Karte grau.
- Notiz: Spec `docs/specs/2026-12-06-dungeonkarten-kacheln.md`, DECISIONS D-202. Kacheln und Orte aus den ForeverDB-Daten (D-201), die Bossorte sind Classic-Daten (CMaNGOS). 19 Instanzen mit Karte; ohne: sfk, rfk, zf, dalaran, excavation, drowned, blackmaw, hyjal, alcaz, shaper, kroldok, barrow.
- Notiz: Seit F-291 haben auch diese zwölf eine Karte, und die Bosse stehen mit ihrem Bild statt des Totenkopfs (D-218).

### F-269 Ganze Beute der Bosse, echte Namen und Porträts
- Version: 2.129.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids einen Boss wählst, dann steht rechts seine ganze Beute (auch Stoff, graue Items, Ausrüstung anderer Klassen) mit Chance, deine Upgrades zuerst.
- Prüfung: Wenn du in Ragefire Chasm die Mobs ansiehst (Übersicht und Quests > Laufplan), dann steht nirgends "NPC 11323", sondern der Name (z. B. Searingblade-Vollstrecker) mit seinem Porträt.
- Prüfung: Wenn du im Ausrüstungsplaner die Quelle eines Dungeon-Items ansiehst, dann nennt sie den Boss auf Deutsch, wo dein NPC-Scan ihn kennt.
- Notiz: DECISIONS D-203. Dropchancen der Dungeon-NPCs ganz (352 NPCs, 4019 Items); D-Quellen mit NPC-Nummer; Namen aus QuestieDB und dem NPC-Scan.

### F-268 Offene Datenquellen: Dropchancen, Händlerpreise, Orte und Fahrpläne der Community
- Version: 2.128.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Dungeons einen Boss ohne Gilden-Kill öffnest, den andere Spieler in Forever gesehen haben, dann steht bei seiner Beute die Chance mit "n von K Kills" und die Herkunft im Tooltip.
- Prüfung: Wenn du ein Rufhändler-Item (z. B. der Barkskin Burrow) oder ein Item der Händlerin aus Undermine im Ausrüstungsplaner ansiehst, dann nennt seine Quelle den Preis (Gold oder Tarnished Undermine Real) und die Rufstufe.
- Prüfung: Wenn du am Turm einer Route, die niemand eingemessen hat, eine Abfahrt siehst (oder ein Gildenmitglied eine teilt), dann zeigt "Abfahrten" danach eine Zeit mit "~" und in der grauen Zeile "Runde berechnet" statt "?".
- Notiz: Spec `docs/specs/2026-12-05-offene-datenquellen.md`, DECISIONS D-201. Quellen ForeverDB, Forever Drop Tables, EG Link output, Shortest Path Forever ("Ja, alle vier", 2026-12-05). Phase 1 (Laden mit `build.py sources`, Cache, Lizenzen) gebaut, ohne sichtbare Änderung im Spiel; Phase 2 in drei Teilen (Dropchancen; Händler, Kosten, Ruf, Zugang; Fahrpläne und Kartenorte).

### F-278 Abfahrtszeiten beim Mitfahren messen, auch wenn man an Deck herumläuft
- Version: 2.132.0
- Status: gebaut
- Prüfung: Wenn du an einem Turm ohne Zeit ("?") auf den Zeppelin steigst und an Deck herumläufst, dann sagt der Chat etwa 30 s nach dem Ablegen "Abfahrtszeiten nach X beim Mitfahren gemessen.", und das Fenster zeigt "Ankunft" mit einer Zeit.
- Prüfung: Wenn du danach am Ziel aussteigst und am Turm wartest, dann stimmen die Zeiten im Fenster auf etwa 5 s.
- Prüfung: Wenn du nur am Anleger stehst oder mit dem Reittier am Ufer entlangreitest, dann bleibt "?" stehen.
- Notiz: DECISIONS D-208. Der Weg jeder Route kommt aus Shortest Path Forever (`RT` in `Data/MapData.lua`, berechnet, GPL); gemessen wird nur, wo der Spieler über Grund schneller als ein Reittier ist und am Weg liegt.

### F-267 Abfahrtszeiten der Zeppeline und Schiffe
- Version: 2.127.0
- Status: gebaut
- Prüfung: Wenn du in Grom'gol auf den anliegenden Zeppelin nach Orgrimmar steigst und stehen bleibst, bis er zweimal in Grom'gol abgelegt hat, dann sagt der Chat "Abfahrtszeiten nach Orgrimmar eingemessen.", und das Fenster am Turm zählt bis zur nächsten Ankunft (± 5 s).
- Prüfung: Wenn du am Turm in Orgrimmar stehst, dann steht im Fenster "Zeppelin zum Basislager von Grom'gol" ganz, ohne "…", die Maus darauf erklärt Weiß, Grün, "~" und "?"; liegt der Zeppelin an, steht grün "legt ab 0:xx", und er legt bei 0:00 ab (± 5 s).
- Prüfung: Wenn du "Zeppeline und Schiffe auf der Karte" einschaltest und mit der Maus auf einen Turm gehst, dann nennt der Tooltip je Ziel eine Zeit oder "?" und zählt jede Sekunde nach.
- Prüfung: Wenn ein anderes Gildenmitglied ohne eigene Messung am Turm steht, dann zeigt sein Fenster nach höchstens 20 s die Zeiten mit "Von <Name> gemessen", auch auf einem anderen Layer (braucht: Gilde).
- Prüfung: Wenn du `/amisia abfahrten` eingibst, dann stehen die Routen deiner Fraktion mit nächster Abfahrt und Quelle im Chat.
- Notiz: Spec `docs/specs/2026-12-05-abfahrtszeiten.md`, DECISIONS D-200. Keine Lage der Schiffe lesbar; Periode aus eigenen Messungen (Archiv `tools/transport_archive.json`), Phase je Realm.

### F-266 Zugang mit Schritten: Questgeber, Orte, Wegpunkt und Weltkarte
- Version: 2.127.0
- Status: gebaut
- Prüfung: Wenn du Scholomance > Zugang öffnest, dann steht der Skelettschlüssel mit "NÖTIG", "Öffnet das Tor der Scholomance.", "Einer der Gruppe reicht." und rot "Kein Schlüssel", darunter "SO BEKOMMST DU IHN" mit 10 Schritten deiner Fraktion.
- Prüfung: Wenn du dort einen Schritt ansiehst, dann stehen Titel, Questgeber · Zone · Koordinaten und eine Zeile, was zu tun ist; erledigte tragen den grünen Haken und "Erledigt".
- Prüfung: Wenn du den Pfeil eines Schritts klickst, dann zeigen Amisias Pfeil und der Wegpunkt dorthin; die Raute öffnet die Weltkarte mit dem Pin dort (am Lavasee in Un'Goro eine Raute).
- Prüfung: Wenn du Düsterbruch, Stratholme, Gnomeregan, Zul'Farrak, Kloster (Waffenkammer) oder Obere Schwarzfelsspitze > Zugang öffnest, dann hat jeder Schlüssel mindestens einen Schritt.
- Prüfung: Wenn du Onyxia's Lair > Zugang öffnest, dann steht "Jeder braucht sie selbst." und die Kette deiner Fraktion mit Orten.
- Notiz: Spec `docs/specs/2026-12-05-zugang-schritte.md`, DECISIONS D-199. Quellen: QuestieDB (Ketten, NPCs, Objekte), Dungeon-Questdaten; von Hand nur im Spiel Gemessenes.

### F-265 Dungeon-Karten, Dungeon-Auswahl und Währungen der Dungeons
- Version: 2.126.0
- Status: gebaut
- Prüfung: Wenn du Dungeons & Raids > Dungeons öffnest, dann siehst du Bildkarten mit Name, Stufe, offenen Quests ("! N" unten rechts) und, wo einer nötig ist, dem Schlüsselsymbol oben rechts; "Tabelle" oben rechts bringt die Tabelle zurück, "Karten" die Karten.
- Prüfung: Wenn du mit der Maus auf das Schlüsselsymbol von Dire Maul gehst, dann nennt der Tooltip den Schlüssel, was er öffnet, "Einer der Gruppe reicht." und grün "Du hast ihn." oder rot "Du hast ihn nicht." mit dem nächsten Schritt; ein Klick öffnet den Reiter Zugang.
- Prüfung: Wenn du in der Dungeon-Ansicht das Auswahlfeld neben "< Alle Dungeons" klickst, dann öffnet sich eine Tafel mit den Spalten "Stufe 10 bis 30", "Stufe 31 bis 50", "Stufe 51 bis 60"; deine ist orange mit "deine Stufe", der offene Dungeon hervorgehoben, ein Klick wechselt den Dungeon.
- Prüfung: Wenn du in einem Dungeon einen Angelaufenen Lorenhallreal (oder eine andere Währung) bekommst, dann trägt seine Karte oben links das Symbol, seine Zeile im Auswahlfeld ebenso, und die Tafel nennt ihn unten, auch nach `/reload`.
- Prüfung: Wenn du in einem Dungeon eine Quest abgibst, die eine Währung gibt, dann kommt diese Währung nicht dazu.
- Notiz: Spec `docs/specs/2026-12-04-dungeon-karten.md`, DECISIONS D-196. Die Tabelle bleibt (`settings.bis.dview` "table"). Gelernt wird nur, was Charaktere des Accounts selbst bekommen (`AmisiaDB.coins`), `build.py data` übernimmt es nach `tools/coin_obs.json` und in die Daten. Kein Hinweis auf Schlossknacken: die Daten sagen nicht sicher, welche Tür ein Schurke öffnet.

### F-251 Dungeons und Raids als ruhigere Tabelle: Zugang, Quests, "NEU", Größe in Farbe
- Version: 2.122.0
- Status: gebaut
- Prüfung: Wenn du Dungeons & Raids > Raids öffnest, dann stehen die Spalten Stufe, Größe, Zone, Zugang, Quests, Aktionen; Hyjal Summit und Barrow Deeps tragen hinter dem Namen die Plaketten "NEU" (grün) und "ab 09.12." (gold), Onyxia's Lair nur "ab 09.12.", und in der Stufenspalte steht "60" statt "ab 09.…".
- Prüfung: Wenn du dort schaust, dann sind die Größe und der Gruppenkopf bei 10 grün, bei 20 blau, bei 40 lila, und rechts im Gruppenkopf steht "1 Raid".
- Prüfung: Wenn du unter Dungeons Hall of Thanes und The Deadmines vergleichst, dann trägt Hall of Thanes "NEU" und unter Zugang ein Fragezeichen, The Deadmines keine Plakette und einen grünen Haken; unter Quests steht "erledigt / alle" wie "1 / 6" (grün, wenn alle erledigt sind).
- Prüfung: Wenn du Onyxia's Lair ohne Drachenfeueramulett mit der Maus berührst, dann steht unter Zugang ein rotes X und im Tooltip "Zugang: es fehlt" mit dem Amulett, dazu die Upgrades, je Lauf und der Wert, die nicht mehr in der Zeile unter dem Namen stehen.
- Prüfung: Wenn du auf den Spaltenkopf "Zugang" oder "Quests" klickst, dann sortiert die Tabelle danach (Pfeil hinter dem Kopf), ein zweiter Klick dreht die Richtung um.
- Notiz: Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` Teil 2, DECISIONS D-185. Die Zone kommt weiter nur vom Eingang in den Kartendaten: Hyjal Summit und Barrow Deeps haben im Client (1.60.1.71139) weder eine Zeile in `Map` noch einen Eingang, daher "-" (die Spec hatte "Mount Hyjal" angenommen). "NEU" heißt: Instanz-ID des Clients ab 2000 (Forevers eigene beginnen bei 2959, die alten enden unter 1000).

### F-250 Boss-Beute übersichtlicher: Stufe, Platz und Typ, Chance, Rezepte
- Version: 2.121.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Dungeons The Deadmines öffnest, dann steht links unter jedem Boss "Stufe ~19" (statt "N Items · M Upgrades"; das steht jetzt im Tooltip der Zeile), und rechts oben das große Porträt mit der Stufe auf einem Schild, der Name groß in Gold, darunter "Stufe ~19 | Humanoid | Elite" (Typ und Rang nur, wo der NPC-Scan sie kennt), "Boss n von 13 · je Lauf +N" und eine goldene Linie.
- Prüfung: Wenn du dort Cookie anklickst, dann zeigt jede Beutezeile das Symbol, den Namen in Qualitätsfarbe, darunter Platz und Typ wie "Waffenhand, Streitkolben", rechts die Chance wie "55 %" (leer, wo Amisia sie nur schätzt; der Tooltip nennt sie ganz), bei einem Upgrade grün "+3" davor und den Stern; nichts ist abgeschnitten.
- Prüfung: Wenn du darunter "Rezepte (1)" anklickst, dann klappt die Gruppe mit Cookies Rezept ("Kochkunst (140)") zu und wieder auf; ein Boss, dessen Rezepte die Daten nicht nennen, hat keine Gruppe.
- Prüfung: Wenn du unter Raids Onyxia's Lair öffnest, dann steht bei Onyxia "Stufe 63" (drei über der Stufe des Raids, D-216).
- Notiz: Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` Teil 1, DECISIONS D-184. Typ und Rang kommen aus dem NPC-Scan (`SCAN_NAMES` R, nur deutsch gescannt: im englischen Client fehlen sie), die Rezepte aus den Berufsdaten (`ns.PROF_DROPS`, 167 NPCs).

### F-236 Neuigkeiten nach einem Update
- Version: 2.110.0
- Status: gebaut
- Prüfung: Wenn du nach dem Update auf 2.110.0 einloggst, dann zeigt sich nach wenigen Sekunden einmal "Neu in Amisia 2.110.0" mit den Neuerungen; nach `/reload` nicht noch einmal.
- Prüfung: Wenn du im Kampf einloggst oder neu lädst, dann wartet das Fenster bis nach dem Kampf.
- Prüfung: Wenn du auf der Seite "Über und Befehle" auf "Neuigkeiten" klickst (oder `/amisia neu` tippst), dann zeigt das Fenster die Neuerungen der letzten Versionen.
- Prüfung: Wenn du "Neuigkeiten nach einem Update zeigen" unter Einstellungen > Oberfläche ausschaltest, dann kommt beim nächsten Update kein Fenster.
- Prüfung: Wenn das Spiel auf Englisch läuft (oder Sprache English unter Oberfläche), dann stehen die Neuerungen auf Englisch da.
- Notiz: DECISIONS D-168, Spec `docs/specs/2026-11-25-was-ist-neu.md`. Inhalt aus FEATURES.md (deutsche Titel) und CHANGELOG.md (englische `feat`-Notizen), `tools/build_whatsnew.py`, beim Release geschrieben. Die erste Version mit dem Schlüssel zeigt bei bestehender Installation nur die Neuerungen von 2.110.0.
- Notiz: Jede Zeile nennt ihren Teil (Scope der Notiz, `build_whatsnew.WHERE`): TBC und Era zeigen nur, was dort läuft (Raid-Teil, Oberfläche), Forever ohne ein Modul nicht dessen Zeilen (D-168 Nachtrag).

### F-234 Alles mit Klicks erreichbar: Befehle sind nur Abkürzungen
- Version: 2.109.0
- Status: gebaut
- Prüfung: Wenn ein vergebenes Item noch in deinen Taschen liegt und du auf Vergaben "Zu den Vergaben" klickst, dann steht oben "1 zu übergeben" als Link, und ein Klick darauf zeigt wieder "Noch zu übergeben" (auch der zweite Link der Karte "Vergaben" auf der Übersicht).
- Prüfung: Wenn du in einer Gilde bist und unter Gilde "Gilden-Warteschlange" anklickst (oder im Minimap-Menü), dann öffnet sich das Fenster auch ohne eigene Warteschlange; der Tooltip im Minimap-Menü nennt, wie viele aus der Gilde warten. Wenn du als Raider in einer Raidgruppe die Übersicht öffnest, dann zeigt die Karte "Mein Raid-Check" Fläschchen, Essen, Haltbarkeit und leere oder unverzauberte Plätze; die Maus darauf zeigt die ganze Zeile mit deinen Raid-IDs.
- Prüfung: Wenn du in einem Dungeon die Dungeon-Leiste mit dem Kreis schließt, dann holt sie "Dungeon-Leiste zeigen" im Minimap-Menü oder "Leiste zeigen" auf der Seite des Dungeons zurück; "Lauf abbrechen" im Fenster "Lauf-Zeiten" hält die Uhr nach einer Rückfrage an.
- Prüfung: Wenn du in der Suche oben links ein Item anklickst, dann öffnet sich ein Menü mit "Als Ziel auf der Karte", "Auf die Wunschliste" und "Link in den Chat"; auf der Wunschliste setzt "Notiz ..." im Rechtsklick-Menü eine Notiz; Einstellungen > Würfel-Fenster "Probe-Runde zeigen" öffnet eine Proberunde.
- Prüfung: Wenn du als Offizier im Raid eine Leiche plünderst, dann sagt "Erneut ansagen" (Roll-Fenster, Kopf der Seite Rolls) den Loot noch einmal an; während einer Runde trägt "Wurf eintragen" auf Rolls mit "Name 87" (oder "Name 87 os") einen Wurf ein; ein Item der Suche bietet "Roll-Runde starten"; auf Punkte schaltet "Zählt für Punkte" den laufenden Raid, unter Einfügen löscht "Twinks löschen" nach einer Rückfrage; auf Vergaben steht hinter der Sync-Zeile "Jetzt abgleichen"; die Einstellungen haben "Probe" (Lootregeln), "Prioliste löschen" (Loot-Prio, mit Rückfrage) und "Einrichtung starten" (Oberfläche, auch nach "Nicht mehr fragen").
- Notiz: DECISIONS D-167. Gebaut 2026-11-24 nach einer Prüfung aller Befehle ("will nicht für alles einen Befehl eingeben, will alles einfach und schnell finden"): Pull- und Pause-Timer im Minimap-Menü als Leiter oder Assistent, Karte "Schriftrollen" unter Berufe > Weiteres (Forever, jede Klasse), "Gemerkte Namen vergessen" unter Einstellungen > Soft-Reserves; Chatzeilen nennen den Klickweg statt des Befehls. Die Befehle bleiben. Am selben Tag die Befehle der Offiziere (ansage, wurf, roll, punkteraid, regeln probe, einrichten, prio löschen, twinks löschen, sync jetzt; ersatz hatte schon die Ersatzbank im Raid-Log).

### F-230 Eigene Gewichte, Einfügen und Vorlagen aus der Simulation
- Version: 2.106.0
- Status: gebaut
- Prüfung: Wenn du im Planer unter Optionen > "Gewichte ..." im Fenster "Gewichte" "Vorlage" > "Schatten (Sim)" wählst, dann steht die Gewichtung auf "Eigene: Schatten (Sim)", die Felder zeigen Zaubermacht 1, Schaden (Schatten) 1, Intelligenz 0,24, Trefferwertung 1,14, und die Reihenfolge der Vorschläge ändert sich.
- Prüfung: Wenn du dort Intelligenz auf 2 setzt, dann rücken Teile mit viel Intelligenz in den Vorschlägen nach oben, ohne `/reload`.
- Prüfung: Wenn du `Intellect=0.5, SpellDamage=1, HitRating=1.2, Foo=3` einfügst, dann nennt die Vorschau drei erkannte Werte und "unbekannt: Foo", und nach "Übernehmen" steht der neue Satz in der Auswahl.
- Prüfung: Wenn du "Kopieren" klickst und die Zeile in ein neues "Einfügen" gibst, dann zeigt die Vorschau dieselben Zahlen und "Ersetzt den Satz ..." (nach "Umbenennen" des alten Satzes entsteht ein neuer mit denselben Zahlen).
- Prüfung: Wenn du auf "Raid" zurückschaltest, dann stehen die Vorschläge wie vorher, und mit einem anderen Charakter derselben Klasse findest du deine Sätze wieder.
- Notiz: Spec `docs/specs/2026-11-22-eigene-gewichte.md` (freigegeben 2026-11-22); DECISIONS D-161. Gebaut 2026-11-22: das Fenster "Gewichte" neben dem Planer (Optionen > "Gewichte ..."), 26 Vorlagen aus WoWSims 3289d8314f für 12 Spezialisierungen; mit "Eigene" kein Upgrade-Modell, die Prozente sind der Zuwachs gegen das angelegte Teil ("nach deinen Gewichten").

### F-229 Layer nach Spiel-Build 71037: eigene Nummern, Stunden-Limit, keine Wechsel im Kampf
- Version: 2.105.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du "Layer wechseln" klickst und ein Helfer dich bewegt, dann steht im Fenster sofort "Gewechselt" und Amisia verlässt die Gruppe 4 Sekunden nach dem Beitritt.
- Prüfung: Wenn dich ein Helfer auf deinem eigenen Layer einlädt, dann verlässt Amisia die Gruppe nach etwa 3 Sekunden mit "stand auf deinem Layer: kein Wechsel verbraucht"; die nächste Frage lädt er nicht wieder ein.
- Prüfung: Wenn du im Kampf, tot oder im Flug "Layer wechseln" drückst, dann geht keine Bitte raus und der Knopf zeigt "Im Kampf", "Kampf 0:06", "Tot" oder "Im Flug".
- Prüfung: Wenn du zehn Wechsel in einer Stunde gemacht hast, dann zeigt der Knopf "Warten m:ss" bis die Stunde um ist, auch nach `/reload` und neuem Einloggen.
- Prüfung: Wenn du `/amisia selbsttest layer` tippst, dann zeigt der Bericht "Build 71037, eigene Nummern: ja", die Wechsel der Stunde und in einer Gruppe das Phasen-Zeichen jedes Mitglieds.
- Notiz: Spec docs/specs/2026-11-21-layer-build-71037.md. Nutzer 2026-11-21 mit dem eingefügten Quelltext der neuesten Version des verbreiteten Layer-Addons: "schau dir die neuste version von <ihm> an und verbessere unsere", dann "Passt, bauen".
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-228 Module je Reiter: Ausrüstung, Dungeons & Raids, Talente; Raid, Berufe, Gilde im Kern
- Version: 2.104.0
- Status: gebaut
- Prüfung: Wenn du "Amisia: Ausrüstung" abhakst und einloggst, dann kommt kein Lua-Fehler, der Reiter Ausrüstung fehlt und Dungeons & Raids zeigt Bosse, Beute und Quests ohne Upgrade-Angaben.
- Prüfung: Wenn du "Amisia: Dungeons & Raids" abhakst, dann laufen Ausrüstungsplaner, Berufe, Talente, Raid und Gilde ohne Lua-Fehler.
- Prüfung: Wenn du "Amisia: Talente" abhakst, dann fehlt nur der Reiter Talente.
- Prüfung: Wenn du alle drei Module abhakst, dann sind Berufe, Raid und Gilde (mit Layer, Duellen, Werkzeugen) da, und im Raid zeichnet Amisia auf.
- Prüfung: Wenn du auf TBC Anniversary einloggst, dann laden Kern und Raid wie bisher; Berufe und die drei Module fehlen ohne Fehler, und es gibt keinen "Amisia: Raid"-Eintrag mehr.
- Notiz: Spec `docs/specs/2026-11-20-module-reiter.md`, DECISIONS D-158. Ändert D-130: `Amisia_Raid` geht im Kern auf, neu `Amisia_Dungeons` und `Amisia_Talents`; Item-Bibliothek, Item-Zeilen (`UI/ItemKit.lua`), Sammeln, Berufe, Layer, Duelle, Werkzeuge und die gemeinsamen Daten im Kern (nur Forever).
- Notiz: Gebaut 2026-11-20, noch nicht released. Nach dem Release einmal `tools/install_junctions.ps1` als Administrator am PC (entfernt die Verknüpfung `Amisia_Raid`, legt `Amisia_Dungeons` und `Amisia_Talents` an) und WoW ganz neu starten.

### F-226 Bosse ohne Encounter abhaken: Leiche gesehen oder geplündert
- Version: 2.101.1
- Status: gebaut
- Prüfung: Wenn du in Zul'Farrak Ruuzlu tötest und seine Leiche anzielst oder mit der Maus berührst, dann hat er auf der Seite Dungeons > Zul'Farrak > Übersicht den Haken "getötet"; die Dungeon-Leiste zählt weiter nur die 8 Bosse des Spiels.
- Prüfung: Wenn in Scholomance jemand Todesritter Darkreaver tötet und du seine Leiche plünderst, dann hat er den Haken.
- Prüfung: Wenn du auf der Übersicht mit Rechtsklick auf Ruuzlu "nicht getötet" wählst, dann ist der Haken weg; noch einmal setzt ihn wieder.
- Notiz: DECISIONS D-152. Die Bosse ohne Encounter stehen direkt hinter denen des Spiels, vor Rare-Mobs und Trash (F-154). Ob Forever die Kennung einer Kreatur in Instanzen nach dem Kampf lesbar gibt, ist offen: dann fehlt der Haken.


### F-221 Layer verhält sich genau wie das verbreitete Layer-Addon
- Version: 2.99.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du mit Helfen aus "Layer wechseln" klickst und der Wechsel gelingt, dann zeigt der Knopf "Helfen: AN" mit einer Uhr ab 4:00, ein Klick darauf schaltet nicht aus, und nach Ablauf ist Helfen wieder aus.
- Prüfung: Wenn du Helfen ausschaltest und `/reload` machst, dann bleibt es aus; nach neuem Einloggen ist es an.
- Prüfung: Wenn du "Layer wechseln" klickst, dann wird der Knopf zu "Suche stoppen"; in der Gruppe des Helfers zu "Gruppe verlassen".
- Prüfung: Wenn du nach einem Wechsel 10 Minuten still stehst und ein Nutzer des anderen Layer-Addons fragt, dann lädt Amisia ihn ein (der Layer ist noch bekannt).
- Prüfung: Wenn du "Im Gildenchat fragen" klickst, dann steht `inv layer <LS ...>` in der Chatzeile, und ein Helfer des anderen Layer-Addons aus der Gilde lädt ein.
- Notiz: Spec docs/specs/2026-11-16-layer-genau-so.md; DECISIONS D-146. Nutzer 2026-11-16 mit dem eingefügten Quelltext jenes Addons: "mach das layer genau so", dann "Passt, bauen". 2.117.5: die Plündermethode kommt bei einem Fremden im Kampf erst nach dem Kampf zurück (das Spiel lehnt sie im Kampf ab; `tests/test_layer_zone.lua`).
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-220 Layer-Wechsel mit den Nutzern des verbreiteten Layer-Addons
- Version: 2.98.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du in einer belebten Zone "Layer wechseln" klickst, dann steht im Fenster "gehört: n" mit n > 0, auch ohne andere Amisia-Nutzer, und ein Helfer auf einem anderen Layer lädt dich ein; nach einem angezielten NPC steht "Gewechselt: Layer B".
- Prüfung: Wenn ein Nutzer des anderen Layer-Addons in deiner Zone wechseln will und du hilfst, dann lädt Amisia ihn ein und er verlässt die Gruppe nach dem Wechsel von selbst; stehst du auf seinem Layer, lädt Amisia ihn nicht ein.
- Prüfung: Wenn das Spiel einen Neustart der Welt ankündigt, dann zeigt die Leiste "Neustart in m:ss".
- Prüfung: Wenn du `/amisia selbsttest layer` tippst, dann zeigt der Bericht Server-Teil und Zonen-Kennung des Ziels und unter "Anderes Layer-Addon", ob Bitten in seinem Format rausgehen.
- Notiz: Spec docs/specs/2026-11-16-layer-verbreitetes-addon.md; DECISIONS D-145. Nutzer 2026-11-16: "will es genauso wie <das verbreitete Layer-Addon> und es soll damit auch gehen", "Ja, Ausnahme erlauben", "Passt, bauen".
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-216 Layer-Wechsel mit allen Amisia-Nutzern der Zone
- Version: 2.94.0
- Status: gebaut
- Prüfung: Wenn du ohne Gilde (oder ohne Gildenmitglied in der Zone) im Fenster Layer "Layer wechseln" klickst und ein anderer Amisia-Nutzer in der Zone auf einem anderen Layer hilft, dann lädt er dich ohne weiteren Klick ein, nach einem angezielten NPC steht "Gewechselt: Layer B", und nach 5 Sekunden bist du aus der Gruppe.
- Prüfung: Wenn du "Layer wechseln" klickst, dann öffnet sich das Fenster "Wer" nicht, nichts steht im Chat, und im Fenster steht "Erreicht: n · gehört: m".
- Prüfung: Wenn niemand antwortet und du noch einmal klickst, dann fragt Amisia eine Klasse der Zone ("Weiter fragen: ...").
- Prüfung: Wenn ein Fremder mit Amisia dich über "Layer wechseln" fragt und du hilfst, dann lädt Amisia ihn ohne Frage ein und die Beute steht auf "Jeder gegen jeden".
- Prüfung: Wenn du `/amisia selbsttest layer` tippst, dann steht im Bericht unter "Layer: Zone fragen", ob `/who` und leise Nachrichten an Fremde gehen.
- Notiz: Spec `docs/specs/2026-11-15-layer-zone.md`. Nutzer 2026-11-15: "layer soll genau so gehen wie das addon <ein anderes Layer-Addon> oder besser". Dessen Nutzer erreicht Amisia nur über die Chat-Zeile "inv layer" (D-04).
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-215 Aufrufe: ein Spieler reicht, Stufe und Rollen eintippen
- Version: 2.93.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Gilde > Aufrufe einen Aufruf der Art "Hilfe" mit 0 Tank, 0 Heiler, 1 Schaden erstellst, dann geht er ohne Fehlermeldung an die Gilde, und Gildenmitglieder mit Amisia ab dieser Version sehen ihn auf ihrer Seite und als Chatzeile mit [Anmelden].
- Prüfung: Wenn du in das Feld "Stufe ab" klickst, "45" tippst und Enter drückst, dann steht dort 45; die Pfeile zählen davon weiter, Escape stellt die alte Zahl wieder her.
- Prüfung: Wenn du in ein Rollenfeld (Tank, Heiler, Schaden) eine Zahl tippst, dann gilt sie wie mit den Pfeilen; die Zeile darunter nennt die neue Summe.
- Notiz: Nutzer 2026-11-15: "können wir das posten das es andere gmitglieder sehen und können wir bei lvl einstellung auch einfach eine zahl reintippen". Mit 0/0/1 lehnte Amisia den Aufruf ab ("Rollen: zusammen 2 bis 40."), darum sah ihn niemand. DECISIONS D-140. Ältere Amisia-Versionen verwerfen einen Aufruf mit nur einem gesuchten Spieler.

### F-214 Fenster Layer: ein Knopf zum Wechseln, Helfen an und aus
- Version: 2.93.0
- Status: gebaut
- Prüfung: Wenn du allein in einer Gilde im Fenster Layer (`/amisia layer`) "Layer wechseln" klickst und ein Gildenmitglied in derselben Zone auf einem anderen Layer ist, dann bittet Amisia es ohne weiteren Klick um die Einladung, nimmt sie an, und nach einem angezielten NPC steht "Gewechselt: Layer C".
- Prüfung: Wenn binnen 10 Sekunden keine Antwort kommt, dann heißt der Knopf "Im Kanal fragen", und ein Klick öffnet die Chatzeile mit "/1 inv layer".
- Prüfung: Wenn du "Helfen: AN" klickst und ein Gildenmitglied dich danach um einen Wechsel bittet, dann passiert bei dir nichts und der Knopf zeigt "Helfen: AUS"; nach `/reload` ist er wieder AN.
- Prüfung: Wenn du als Helfer jemanden einlädst und er beitritt, dann steht grün "Geholfen: 1 haben gefragt, 1 eingeladen, 1 gekommen."
- Prüfung: Wenn du einen Layer kennst, dann steht unter "Layer A" grau "Kennung <Zahl> · <Zone>"; ein Klick auf eine Zeile eines anderen Layers unter "Gesehen in dieser Zone" fragt nur nach diesem.
- Notiz: Spec `docs/specs/2026-11-15-layer-fenster.md`. Nutzer 2026-11-15 zu einem Bild eines anderen Layer-Addons: "können wir das genauso machen ... oder besser", gewählt: nur das Fenster, keine neuen Nachrichten.
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-204 Fenster Layer zu einer kleinen Leiste einklappen
- Version: 2.86.0
- Status: im Spiel geprüft (2026-11-14)
- Prüfung: Wenn du im Fenster Layer (`/amisia layer`) oben rechts neben dem x auf das rote "-" klickst, dann wird es zu einer kleinen Leiste mit dem Layer-Symbol, groß "Layer B" (oder "Layer ?") und grau darunter der Zone (ohne bekannten Layer "Ziele einen NPC an."); ein Klick auf die Leiste öffnet das Fenster wieder an derselben Stelle.
- Prüfung: Wenn die Leiste steht und du `/reload` machst, dann ist sie danach wieder da; in einem Dungeon verschwindet sie und draußen kommt sie wieder; ihr x schließt sie, bis du das Fenster wieder öffnest und einklappst.
- Notiz: Nutzer 2026-11-14: "können wir das große Fenster einklappen lassen und dann so aussehen wie das zweite Bild". Wartende Antworten auf "Gilde fragen" stehen grün als "Antworten: 2" in der grauen Zeile.
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-202 Module: Kern, Raid und Ausrüstung & Dungeons als eigene Addons
- Version: 2.85.0
- Status: gebaut
- Prüfung: Wenn du in der AddOn-Liste "Amisia: Ausrüstung & Dungeons" abhakst und einloggst, dann gibt es keine Lua-Fehler, die Seitenleiste zeigt nur Kern- und Raid-Seiten, und Rolls, Vergaben und Aufstellung gehen.
- Prüfung: Wenn du es danach wieder anhakst und einloggst, dann sind Planer-Ziele, Routen, Bestzeiten und deren Einstellungen unverändert da.
- Prüfung: Wenn du "Amisia: Raid" abhakst, dann laufen Planer, Dungeons und Karte ohne Lua-Fehler, und im Raid zeichnet Amisia nichts auf.
- Prüfung: Wenn du in den Einstellungen (Allgemein, Module) ein Modul ausschaltest und "Neu laden" klickst, dann ist es danach in der AddOn-Liste abgehakt, und `/amisia module` zeigt es als "aus".
- Prüfung: Wenn du auf TBC Anniversary einloggst, dann lädt der Raid-Teil wie bisher, "Ausrüstung & Dungeons" fehlt ohne Fehler.
- Notiz: Spec `docs/specs/2026-11-14-module.md`; erst nach F-199. Am PC einmal neue Verknüpfungen (Skript kommt mit).
- Notiz: Schritt 1 von 3 (D-130): noch ein Ordner; die Aufnahme liegt in `Raid/Record.lua`, Kern und Module rufen sich nur geprüft auf (`tools/modules.py`, `tools/tests/test_module_deps.py`, `tests/test_without_raid.lua`, `tests/test_without_gear.lua`).
- Notiz: Schritt 2 von 3 (D-130): drei Ordner und Addons `Amisia/`, `Amisia_Raid/`, `Amisia_Gear/` mit eigenen TOCs, ein Namensraum über `Module.lua`, die Inhalte laufen erst, wenn alle Module geladen sind (D-128); Release-Ordner mit drei Unterordnern. Noch nicht released.
- Notiz: Schritt 3 von 3 (D-130): Abschnitt "Module" (Allgemein; Haken aus der AddOn-Liste des Clients, nicht aus `AmisiaDB`), `/amisia module` (`modules`), Hinweis einmal pro Login bei abweichender Modul-Version oder fehlendem Modul-Ordner, Feld `m` im Versionsruf (Raid-Check und Versionsliste: "ohne Raid"), eigene Symbole der Module, `tools/install_junctions.ps1` für den PC. Noch nicht released; nach dem ersten Release mit drei Ordnern einmal das Skript als Administrator am PC und WoW ganz neu starten.

### F-199 Sprache wählen: Deutsch oder Englisch, Standard die Clientsprache
- Version: 2.85.0
- Status: gebaut
- Prüfung: Wenn du auf einem deutschen Client in den Einstellungen (Allgemein, Oberfläche) bei "Sprache" "English" wählst und "Neu laden" klickst, dann ist Amisia ganz auf Englisch: Seitenleiste, Seiten, Einstellungen, Tooltips, Chatmeldungen, Datumsangaben.
- Prüfung: Wenn du danach `/amisia language auto` eingibst und `/reload` machst, dann ist alles wieder Deutsch; `/amisia sprache en` stellt es wieder auf Englisch.
- Prüfung: Wenn du die Sprache nie gewählt hast, dann ist Amisia wie bisher in der Sprache des Clients.
- Prüfung: Wenn du nach dem Wechsel einloggst, `/reload` machst oder in einen Raid kommst, dann gibt es keine Lua-Fehler, und Minimap-Symbol, Addon-Menü und Tastenbelegungen funktionieren wie vorher.
- Notiz: Spec `docs/specs/2026-11-14-sprache-waehlen.md`; DECISIONS D-08, D-128. Namen aus dem Spiel (Gegenstände, Zonen) bleiben in der Sprache des Clients.

### F-197 [Einladen] hinter "ist jetzt online"
- Version: 2.89.0
- Status: gebaut
- Prüfung: Wenn ein Gildenmitglied oder Freund online kommt, dann steht hinter "<Name> ist jetzt online." ein blaues [Einladen]; ein Klick darauf lädt ihn ein und der Chat sagt "Eingeladen: <Name>".
- Prüfung: Wenn du in einer Gruppe bist, aber nicht Gruppenleiter (im Raid auch nicht Assistent), dann steht kein [Einladen] da; für jemanden, der schon in deiner Gruppe ist, auch nicht.
- Prüfung: Wenn du "[Einladen] bei "ist jetzt online"" (Einstellungen, Gilde, Einladungen und Online-Meldung) ausschaltest, dann steht die Zeile wieder wie vom Spiel.
- Prüfung: Wenn ein Gildenmitglied oder Freund online kommt, dann steht sein Name in "<Name> ist jetzt online." in seiner Klassenfarbe (Nachtrag 2026-11-14, Schalter "Name bei "ist jetzt online" in Klassenfarbe").
- Prüfung: Wenn du Amisia auf Englisch stellst (`/amisia sprache en`, dann /reload) und jemand aus der Gilde online oder offline geht, dann steht "<Name> has come online. [Invite]" und "<Name> has gone offline." da; auf Deutsch "ist jetzt online. [Einladen]" und "ist jetzt offline." (Nachtrag 2026-11-15).
- Notiz: DECISIONS D-127. Kein gespeicherter Schlüssel außer der Einstellung, keine Nachricht; ohne Spec (kleine Erweiterung). Der Link ist ein Addon-Link des Clients (`|Haddon:...|h`), Blizzards SetItemRef wird nicht überschrieben.

### F-195 Minimap-Symbol mit Alt frei verschieben
- Version: 2.84.0
- Status: gebaut
- Prüfung: Wenn du die Alt-Taste hältst und das Amisia-Symbol an der Minimap mit der linken Maustaste ziehst, dann folgt es der Maus über den ganzen Bildschirm und bleibt dort stehen, wo du loslässt, auch nach `/reload`; der Tooltip nennt "Alt + Ziehen: Frei verschieben".
- Prüfung: Wenn du es danach ohne Alt ziehst, dann sitzt es wieder am Rand der Minimap und wandert an ihm entlang; "Fensterposition zurücksetzen" (Einstellungen, Allgemein, Oberfläche) setzt es ebenfalls an den Rand.
- Notiz: DECISIONS D-125; erweitert F-004. Gespeichert in `settings.minimap.x`/`y`; ohne Spec (kleine Erweiterung).

### F-192 Layer-Selbsttest: Kennung, Einladen, Annehmen und Verlassen prüfen
- Version: 2.83.0
- Status: gebaut
- Prüfung: Wenn du in einer belebten Zone mit Namensplaketten (Taste V) `/amisia selbsttest layer` tippst, dann steht nach etwa 5 Sekunden im Selbsttest-Fenster der Bericht "Amisia-Layer-Prüfung"; unter "Layer: Namensplaketten" stehen die Kreaturen in Sicht und ihre Zonen-Kennungen, unter "Layer: Ergebnis" in der Zeile "Kennung je Zonenkopie" ein OK ("alle n Kreaturen ... dieselbe Zonen-Kennung") oder der Grund, warum nicht.
- Prüfung: Wenn du dabei allein und nicht im Kampf bist, dann steht unter "Layer: Aufrufe ohne Tastendruck" für Einladen "erlaubt: der Server antwortet ..." und für Annehmen und Verlassen "nicht gesperrt", oder "vom Spiel gesperrt: ..." mit dem Namen der Funktion; die Chatzeile nennt alle drei kurz. Bitte den Bericht kopieren und schicken.
- Prüfung: Wenn du nach einem Layer-Wechsel in einer Gruppe (F-185, F-191) einen NPC anzielst und den Test noch einmal startest, dann steht unter "Layer: diese Sitzung" "Layer-Wechsel ohne Zonenwechsel: 1, davon 1 in einer Gruppe" und im Ergebnis "Kennung folgt dem Layer: ja".
- Notiz: Spec `docs/specs/2026-11-13-layer-fuer-alle.md`; DECISIONS D-124. Der Test lädt nur einen Namen ein, den niemand hat; in einer Gruppe ruft er Annehmen und Verlassen nicht auf. Nichts geht in den Chat, nichts wird gespeichert (Statistik und Verlauf leben in der Sitzung).
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-191 Layer-Wechsel auch mit Spielern außerhalb der Gilde
- Version: 2.83.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du allein im Fenster "Layer" (`/amisia layer`) "Im Kanal fragen" klickst, dann öffnet sich die Chatzeile mit "/1 inv layer" (Kanal und Text aus den Einstellungen, Layer); nach dem Abschicken steht im Fenster "Im Kanal gefragt: eine Minute lang nimmt Amisia die nächste Einladung an.", und die Einladung irgendeines Spielers nimmt Amisia von selbst an ("Einladung von ... angenommen (Layer-Wechsel).").
- Prüfung: Wenn du "Auch Spielern außerhalb der Gilde helfen" einschaltest (Einstellungen, Gilde, Layer: Helfen) und dir ein fremder Spieler "inv layer" flüstert oder es in einen Kanal schreibt, in dem du bist, dann fragt Amisia "<Name> (nicht in der Gilde) bittet im Chat um einen Layer-Wechsel. Einladen?"; nach "Einladen" ist er eingeladen. Ohne die Einstellung passiert nichts.
- Prüfung: Wenn zusätzlich "Fremde ohne Frage einladen" an ist und ein Fremder im Kanal Allgemein deiner Zone "inv layer" schreibt, dann lädt Amisia ihn ohne Frage ein ("... eingeladen (Layer-Wechsel)."); dieselbe Bitte per Flüstern fragt weiter.
- Prüfung: Wenn du in keiner Gilde bist, dann steht im Fenster "Layer" statt "Du bist in keiner Gilde." der Satz "Frag im Kanal: wer dich einlädt, bringt dich auf seinen Layer."
- Notiz: Spec `docs/specs/2026-11-13-layer-fuer-alle.md`; DECISIONS D-124 (ändert D-117: nicht mehr nur in der Gilde). Der Weg ist allein die Chat-Zeile, die Spieler mit und ohne Layer-Addon schreiben; Addons, die auf Chat-Bitten hören, laden dich damit ein und ihre Nutzer kannst du einladen. Die versteckten Nachrichten eines anderen Layer-Addons spricht Amisia nicht. Ungeprüft: ob der Forever-Client Kanalzeilen an Addons gibt und ob Kanal 1 dort Allgemein ist (`/amisia selbsttest layer` listet die Kanäle).
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-189 Drop-Austausch sichtbar: wer teilt, Jetzt abgleichen
- Version: 2.82.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du Gilde > Werkzeuge öffnest (Expertenmodus), dann steht unter "Drop-Daten" nach den Kills "Angekündigt vor ... Min." (oder "Noch nicht angekündigt") und "zuletzt Kills empfangen ..." statt "letzter Austausch".
- Prüfung: Wenn ein zweites Gildenmitglied mit Amisia nach dir einloggt oder "Jetzt abgleichen" klickt, dann steht es nach wenigen Minuten unter "Wer teilt (1)" mit seinem Namen in Klassenfarbe, "vor ... gehört, n Kills" und dem Vergleich ("gleich", "hat mehr: wartet", "n Kills geholt" ...); "Zur Liste" zeigt wieder die Bosse.
- Prüfung: Wenn du "Jetzt abgleichen" klickst (oder `/amisia drops sync`), dann steht "Abgleich läuft ..." und nach etwa einer Minute "Abgleich: ... geantwortet, ... neue Kills." oder "Abgleich: niemand hat geantwortet ..."; gleich danach ist der Link grau mit dem Tooltip "Wieder in ... s.".
- Prüfung: Wenn du in einem Dungeon bist oder "Mit der Gilde teilen" aus ist, dann ist "Jetzt abgleichen" grau und sein Tooltip nennt den Grund; "Wer teilt" ohne Mitglieder sagt "Noch kein Gildenmitglied mit Drop-Daten gehört (seit dem Einloggen)." mit dem Grund.
- Notiz: Spec `docs/specs/2026-11-13-drop-austausch.md`; DECISIONS D-121. Die Liste lebt nur in der Sitzung und wird nie gespeichert oder gesendet; das Protokoll ist unverändert (2.81.0-Clients tauschen weiter). Wer vor dir online war und nichts Neues hat, kündigt erst nach einem neuen eigenen Kill wieder an und fehlt bis dahin in der Liste.

### F-188 Alles Fehlende scannen: die Scans nacheinander, nach Instanz und Kampf von selbst weiter
- Version: 2.82.0
- Status: gebaut
- Prüfung: Wenn du Gilde > Werkzeuge öffnest (Expertenmodus) und Scans offen sind, dann steht ganz oben "Noch offen: Ausrüstung, Quests, NPCs." (oder was offen ist) mit dem Link "Alles Fehlende scannen"; ist nichts offen, steht dort "Nichts offen." ohne Link.
- Prüfung: Wenn du "Alles Fehlende scannen" klickst (oder `/amisia scan all`), dann steht oben "Alles Fehlende: Ausrüstung läuft, danach Quests, NPCs." mit "Anhalten", und nach der Ausrüstung startet der Quest-Scan von selbst, danach Phase A der NPCs (nie die Suche nach neuen NPCs).
- Prüfung: Wenn du während der Reihe in einen Dungeon gehst, dann steht "Nächster Schritt: Alles Fehlende geht außerhalb der Instanz von selbst weiter.", und etwa 5 Sekunden nach dem Rausgehen läuft der Scan von selbst weiter; nach einem Kampf ebenso.
- Prüfung: Wenn du in einer Zeile oder oben "Anhalten" klickst (oder `/amisia scan stop`), dann ist die Reihe aus und auch nach einer Instanz startet nichts von selbst.
- Prüfung: Wenn der Client nach einem Patch einen neueren Build hat als die Daten des Addons, dann steht beim Login einmal im Chat "Neuer Spiel-Build: es gibt Neues zu scannen (Gilde > Werkzeuge, "Alles Fehlende scannen")."; mit "Neuen Spiel-Build melden" aus (Einstellungen, Werkzeuge) nicht mehr.
- Notiz: Spec `docs/specs/2026-11-13-alles-scannen.md`; DECISIONS D-120. Die Reihe lebt nur in der Sitzung: nach `/reload` oder Login bietet die Seite den Link wieder an. Die Scans fragen so schnell wie bisher (Einstellungen), nie in Instanzen; die Daten kommen erst nach dem Ausloggen und dem Datenbau des N100 ins Addon.
- Notiz: Nachtrag 2026-11-22 (D-120): die Ausrüstungsliste fragt auch Forevers eigene Set-Teile, die weder `ItemSparse` noch ein Scan beschreibt (1.60.1.71037: die 18 Tier-0.5-Sets 2098-2115 mit 108 Teilen und 11 weitere); ein Scan am 2026-11-22 über 280450-281003 bekam für keins eine Antwort. Prüfung, sobald Forever sie verrät: `/amisia scan gear`, ausloggen, Datenbau, dann stehen die Sets im Katalog.

### F-186 Werkzeuge: eine Zeile je Scan, Klartext und nächster Schritt
- Version: 2.81.0
- Status: gebaut
- Prüfung: Wenn du Gilde > Werkzeuge öffnest (Expertenmodus), dann stehen oben vier Zeilen Ausrüstung, Quests, NPCs und Sammler mit ihrem Stand in Worten (z. B. "Fertig: alles übernommen.", "Angehalten: 0 %, noch etwa 7 h 48 min"), ohne Nummern von IDs und ohne Dateinamen.
- Prüfung: Wenn du in der Zeile Quests "Starten" klickst, dann zeigt sie "Läuft: x %, etwa ... übrig" mit einem Balken, der jede Sekunde weiterläuft, und rechts nur "Anhalten"; die "Starten" der anderen Zeilen sind grau (Tooltip "Es läuft schon ein Scan"), bis du "Anhalten" klickst.
- Prüfung: Wenn ein Scan in dieser Sitzung etwas gefunden hat und nichts mehr läuft, dann steht darunter "Nächster Schritt: n neue Einträge seit dem Einloggen: ausloggen oder /reload, damit sie gespeichert werden."; gehst du während eines Scans in einen Dungeon, sagt die Zeile stattdessen, dass er draußen in seiner Zeile fortgesetzt wird.
- Prüfung: Wenn du in der Zeile Sammler "Ausschalten" klickst, dann steht dort "Aus" und in den Einstellungen (Werkzeuge) ist "Item-Sammler" aus; "Einschalten" stellt beides zurück.
- Notiz: Spec `docs/specs/2026-11-13-werkzeuge-scans.md`; DECISIONS D-118. "NPC-Scan fertig: 0 Namen gespeichert" war kein Fehler: der Datenbau hatte die Namen übernommen und das Addon sie beim Login weggeräumt (D-34); jetzt "Fertig: alles übernommen.". "3111111" war das Ende eines von Hand getippten Bereichs (`/amisia scan 300000 3111111`), der Prozentwert bezieht sich auf diesen Bereich.

### F-185 Layer erkennen und in der Gilde wechseln
- Version: 2.80.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du in einer Zone zwei verschiedene NPCs ins Ziel nimmst und im Schnellmenü der Minimap (Rechtsklick, direkt vor "Einstellungen") "Layer" klickst (ebenso: im Amisia-Fenster im Reiter Gilde die unterste Zeile "Layer", oder `/amisia layer`), dann zeigt das Fenster "Layer" groß "Layer A" (oder einen anderen Buchstaben) und darunter "Layer A · hier · gerade eben"; mit "Layer-Chip zeigen" (Einstellungen, Gilde, Layer) steht zusätzlich ein kleiner Kasten "Layer A" auf dem Bildschirm.
- Prüfung: Wenn ein zweites Gildenmitglied mit Amisia in derselben Zone auf einem anderen Layer ist (es hat auch zwei NPCs im Ziel gehabt) und du allein "Gilde fragen" klickst, dann steht nach ein paar Sekunden "<Name> · Layer B" mit "Einladung erbitten"; ein Mitglied auf deinem Layer antwortet nicht.
- Prüfung: Wenn du "Einladung erbitten" klickst, dann fragt das Mitglied "<Name> möchte auf deinen Layer wechseln (Layer B). Einladen?"; nach "Einladen" nimmt dein Amisia die Einladung von selbst an (Chatzeile "Einladung von ... angenommen (Layer-Wechsel).").
- Prüfung: Wenn du danach in der Gruppe einen NPC ins Ziel nimmst, dann steht "Gewechselt: Layer B" im Chat und im Fenster; "Gruppe verlassen" verlässt die Gruppe, mit "Gruppe nach dem Wechsel verlassen" geht Amisia nach 30 Sekunden selbst (bitte melden, wenn der Layer gleich bleibt: dann steht nach einer Minute "Kein Wechsel").
- Prüfung: Wenn ein Gildenmitglied in deiner Zone 'inv layer' in den Gildenchat schreibt, dann fragt Amisia "<Name> bittet im Chat um einen Layer-Wechsel. Einladen?"; "Im Gildenchat fragen" im Fenster öffnet die Chatzeile mit "/g inv layer", und nach dem Abschicken nimmt Amisia eine Minute lang die Einladung eines Gildenmitglieds an.
- Notiz: Spec `docs/specs/2026-11-12-layer.md`; DECISIONS D-117. Ungeprüft: ob die Zonen-Kennung in den Kreatur-GUIDs auf dem Forever-Client die Layer trennt wie auf den anderen Classic-Clients, ob ein Addon dort einladen, annehmen und verlassen darf (`/amisia selbsttest gruppe`: "Layer: Wechsel in der Gilde", "Layer: Kreatur-GUID") und wie lange die Kennungen leben (Amisia vergisst sie nach 6 Stunden und bei `/reload`). Seit 2026-11-27 (D-172) standardmäßig aus: ohne geänderte Schalter keine Leiste und "Helfen: AUS" nach dem Login; ein Klick auf "Helfen" schaltet es an, auch für die nächsten Logins.
- Notiz: Läuft neben anderen Layer-Addons: eigenes Präfix und eigene Nachrichten (YQ, YA, YI) zwischen Amisia-Clients; die Chat-Bitten anderer Layer-Addons ("inv layer") versteht Amisia nur im Gildenchat und im Flüstern von Gildenmitgliedern, Zahlen darin zählen nicht.
- Notiz: entfernt mit dem nächsten Release (D-195): Amisia hat keinen Layer-Teil mehr; das meistgenutzte Layer-Addon macht das.

### F-184 Leistung messen: wo Amisia Rechenzeit braucht
- Version: 2.79.0
- Status: gebaut
- Prüfung: Wenn du `/amisia leistung` tippst, ein paar Minuten spielst (Taschen, Karte, Tooltips, Hauptfenster) und es wieder tippst, dann steht im Chat der Bericht: Dauer, Frames, Amisias ms je Sekunde, Speicher, Laden, gebaute Daten und zehn Zeilen mit den teuersten Stellen.
- Prüfung: Wenn du danach `/amisia leistung bericht` tippst, dann kommt derselbe Bericht noch einmal; nach dem Ausloggen liest `python3 tools/build.py perf` ihn auf dem N100.
- Prüfung: Wenn du `/amisia leistung login` tippst und `/reload` machst, dann steht gleich "Der Login wird 60 s lang gemessen" im Chat und nach etwa einer Minute der Bericht des Logins.
- Prüfung: Wenn du `/amisia leistung 2` tippst, dann endet die Messung nach zwei Minuten von selbst mit dem Bericht.
- Prüfung: Wenn du `/amisia selbsttest` öffnest, dann sagt die Zeile "Zeitmessung", welche Uhr der Client hat ("debugprofilestop, mit debugstack").
- Notiz: DECISIONS D-116, Spec `docs/specs/2026-11-12-leistung-messen.md`. Optimiert nichts, misst nur.

### F-183 Der Versunkene Tempel als Dungeon
- Version: 2.78.0
- Status: gebaut
- Prüfung: Wenn du die Seite Dungeons öffnest, dann steht "The Temple of Atal'Hakkar" mit "~45" zwischen Maraudon und dem Gefängnis von Alcaz; im Teil Übersicht stehen acht Bosse mit Porträt in der Reihenfolge des Spiels, von Atal'alarion bis Jammal'an, jeder mit "keine Beute bekannt" (die Itemtabellen des Spiels haben seine Beute noch nicht).
- Prüfung: Wenn du dort den Teil Quests öffnest, dann stehen die Quests des Tempels da (als Horde zum Beispiel "Der versunkene Tempel", für beide Seiten die Quests von Jammal'an und Morphaz), jede mit Questgeber und Ort.
- Prüfung: Wenn du die Weltkarte der Sümpfe des Elends öffnest, dann zeigt sie den Eingang "The Temple of Atal'Hakkar (Eingang)"; "Wegpunkt" beim Tempel auf der Seite Dungeons setzt das Kartenziel dorthin.
- Prüfung: Wenn du den Versunkenen Tempel betrittst, dann zeigt die Dungeon-Leiste seine Bosse und Quests, und das Lauf-Fenster zeigt die acht Bosse als Porträts in Farbe; die Uhr startet mit dem ersten Kampf.
- Prüfung: Wenn du einen Boss tötest, dann wird sein Porträt blasser und bekommt ein rotes Kreuz, und die Zwischenzeit steht im Tooltip; mit Jammal'an (dem letzten Boss der Reihenfolge des Spiels) endet die Uhr als beendet. Sag Bescheid, wenn das zu früh ist.
- Notiz: DECISIONS D-115. Ohne Spec (README: neue Daten aus den bekannten Quellen). Bosse, Stufe, Instanz, Ladebild und Eingang aus den Tabellen des Spiels, die NPCs der Bosse und die Quests aus AllTheThings.

### F-182 Rezepte eines Gildenmitglieds per Klick auf seinen Beruf
- Version: 2.77.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du auf Gilde > Mitglieder bei einem Mitglied mit Amisia auf einen Beruf klickst (die Maus darauf zeigt grau "Klick: Rezepte ansehen"), dann öffnet sich Berufe mit "<Beruf> - Rezepte von <Name>", darunter "Skill: 165/225 · 65 Rezepte · Stand heute", und die Liste zeigt nur seine Rezepte ("N von M Rezepten").
- Prüfung: Wenn du dort etwas suchst oder im Filter "Bekannt: Unbekannt" wählst, dann bleiben nur seine Rezepte, die passen; ein Klick auf ein Rezept zeigt rechts Details, Reagenzien und die Gildenmitglieder wie sonst.
- Prüfung: Wenn du auf den Chip "Von: <Name>" klickst, "Alle Rezepte" wählst oder in der Leiste einen anderen Beruf, dann siehst du wieder alle Rezepte; "< Gildenmitglieder" vorn in der Reiterzeile führt zur Mitgliederliste zurück.
- Prüfung: Wenn du auf einen Beruf klickst, den nur die Gildennotiz nennt ("laut Gildennotiz"), oder mit der rechten Maustaste auf einen Beruf, dann öffnet sich wie bisher das Menü mit Flüstern und Einladen.
- Prüfung: Wenn du auf einen Beruf deines eigenen Charakters oder Twinks klickst, dann zeigt Berufe die Rezepte dieses Charakters.
- Notiz: DECISIONS D-114. Keine neue Nachricht, kein neuer gespeicherter Schlüssel: die Ansicht liest, was der Rezept-Austausch schon speichert (`Crafters.KnownOf`). Ohne Spec (README: kleine Erweiterung ohne neue Daten oder Nachrichten).

### F-181 Fenster bei Gegenständen, die eine Quest starten
- Version: 2.76.0
- Status: gebaut
- Prüfung: Wenn du einen Gegenstand plünderst, der eine Quest startet, die du weder im Log noch abgeschlossen hast (z. B. eine Zeichnung oder einen Brief), dann öffnet sich nach einem Augenblick oberhalb der Bildmitte ein kleines Fenster mit seinem Namen, seinem Symbol mit gelbem "!" und "Klick auf das Symbol startet die Quest."
- Prüfung: Wenn du auf das Symbol klickst, dann öffnet sich das Questfenster des Spiels; nimmst du die Quest an, schließt Amisias Fenster (bitte melden, wenn der Klick nichts tut oder "Aktion blockiert" erscheint).
- Prüfung: Wenn du das Fenster mit dem x schließt und danach plünderst oder Taschen umräumst, dann kommt es für diesen Gegenstand nicht wieder; nach `/reload` erscheint es einmal wieder, solange die Quest offen ist.
- Prüfung: Wenn du so einen Gegenstand im Kampf bekommst, dann erscheint das Fenster erst nach dem Kampf; beginnt ein Kampf bei offenem Fenster, dann bleibt es stehen, das x schreibt "Schließt nach dem Kampf." und es kommt keine Fehlermeldung.
- Prüfung: Wenn du "Fenster bei Gegenständen, die eine Quest starten" (Einstellungen, Questgegenstände) ausschaltest, dann erscheint nichts mehr.
- Notiz: Spec `docs/specs/2026-11-11-quest-start-item.md`; DECISIONS D-113. Ob der Client für Startgegenstände den Quest-Vermerk liefert und Addons den Gegenstand per sicherem Knopf benutzen lässt, sagt `/amisia selbsttest gruppe` ("Quest-Startgegenstände"); lehnt er ab, informiert das Fenster nur ("Rechtsklick auf den Gegenstand in der Tasche ...").

### F-235 Lauf-Fenster: Beutewert, Ruf, gelernte Rare
- Version: 2.110.0
- Status: gebaut
- Prüfung: Wenn du in einem Dungeon vor dem ersten Mob eine Ratte (ein Kleintier) angreifst, dann öffnet sich kein Fenster "Lauf-Zeiten" und es läuft keine Uhr; erst beim ersten Kampf mit einem Mob geht es auf (bitte melden, wenn es doch bei der Ratte startet).
- Prüfung: Wenn du Mobs plünderst, dann heißt der dritte Wert "Beute" und wächst mit dem Gold und dem Händlerwert der Gegenstände; die Maus darauf zeigt "Geplündertes Gold" und "Verkaufswert der Gegenstände" getrennt. Mit "Verkaufswert der Beute mitzählen" aus (Einstellungen, Lauf-Zeiten) steht dort wieder "Gold" allein.
- Prüfung: Wenn du mit Stufe 60 einen Dungeon läufst, dann steht an der Stelle von "Mob-XP" "Ruf" und wächst mit dem Ruf aus den Kills (eine abgegebene Quest zählt nicht); bitte melden, ob nach einem Bosskill sein Ruf mitzählt.
- Prüfung: Wenn du in einem der neuen Forever-Dungeons einen Rare (silberner Drache am Porträt) anzielst oder mit der Maus berührst, dann steht er im Fenster unter "Rare" und auf der Seite Dungeons in der Liste der Bosse; tot gesehen wird er durchgekreuzt; nach `/reload` und im nächsten Lauf ist er noch da.
- Prüfung: Wenn du unter Dungeons, Reiter "Zeiten", die Maus auf einen neuen Lauf unter "Letzte Läufe" hältst, dann nennt der Tooltip Mob-XP, Gold, Gegenstände und Ruf dieses Laufs.
- Notiz: DECISIONS D-169; erweitert F-180 und F-166. Die Uhr wartet auch bei Kreaturen der Stufe 1. Gelernte Rare bleiben im eigenen Account und kommen mit `build.py data` (tools/rare_obs.json) in die Daten für alle. Ob Forever Kreaturtyp, Klassifizierung und Kennung in Instanzen lesbar gibt, ist ungeprüft.
- Notiz: Nach dem Review (D-169 Nachtrag): ein abgewähltes Ziel oder eine Leiche startet im Kleintier-Kampf nichts; ein Mob, der im selben Kampf kämpft (Namensplakette, Bedrohungsliste) oder neu angezielt wird, startet die Uhr ab dem Kampfbeginn. Rare werden nur in 5er-Dungeons gelernt, in Schwarzfelsspitze und Kloster erst nach dem ersten Bosskill des Flügels, nie mit dem Namen "Unbekannt".

### F-180 Lauf-Fenster: Zeit, Mob-XP, Gold, Bosse und Rare
- Version: 2.76.2
- Status: gebaut
- Prüfung: Wenn du in den Todesminen den ersten Kampf beginnst, dann öffnet sich "Lauf-Zeiten" mit "Zeit", "Mob-XP" und "Gold" nebeneinander, darunter acht runde Bossporträts in Farbe und unter "Rare" drei zurückgenommene Porträts; "Gold" zeigt Zahlen mit Münzsymbolen (z. B. 36 Silber, 76 Kupfer), und der Griff unten rechts zieht das Fenster kleiner oder größer (bleibt nach `/reload` so).
- Prüfung: Wenn du Mobs tötest und Geld plünderst, dann wachsen "Mob-XP" und "Gold"; gibst du eine Quest ab oder verkaufst und reparierst beim Händler, dann ändern sich beide nicht (bitte melden, wenn ein Wert springt oder nach einem Boss fehlt).
- Prüfung: Wenn du einen Boss tötest, dann wird sein Porträt blasser und rot durchgekreuzt, und die Maus darauf zeigt seinen Namen und "Zwischenzeit m:ss" (im zweiten Lauf grün oder rot "... zum besten Lauf").
- Prüfung: Wenn du einen Rare (z. B. Marisa du'Paige) tot im Ziel hast oder seine Leiche plünderst, dann wird sein Porträt unter "Rare" rot durchgekreuzt; nach `/reload` stehen Zeit, Mob-XP, Gold und die Kreuze noch da.
- Prüfung: Wenn du in Schwarzfelstiefen kämpfst, dann stehen die 21 Bosse in drei Reihen im Fenster, nichts ragt heraus; in der Halle der Thane gibt es keine Reihe "Rare".
- Notiz: Spec `docs/specs/2026-11-11-lauf-fenster.md`; DECISIONS D-112. Rare-Daten (AllTheThings) für 12 Dungeons; die neuen Forever-Dungeons und Raids haben keine (seit F-235 lernt Amisia sie im Spiel; "Gold" heißt seitdem "Beute", auf Stufe 60 steht "Ruf" statt "Mob-XP"). Seit 2.76.2 (D-112 Nachtrag, nach Bildern des Nutzers): lebende Bosse in Farbe, getötete durchgekreuzt; Münzsymbole selbst gesetzt; Größengriff. Vorher blieben die Kreise im Fenster schwarz (Schleier und Entsättigung der Modelle).

### F-179 Dungeonquest-Geber auf der Weltkarte
- Version: 2.76.0
- Status: gebaut
- Prüfung: Wenn du (Allianz, Stufe 20) die Weltkarte auf Sturmwind öffnest, dann steht bei Shoni ein kleines gelbes "!" mit Dungeon-Zeichen rechts oberhalb ihres Punktes; die Maus darauf zeigt eine Zeile "[D20] ..." mit den Todesminen und eine "[D30] ..." mit Gnomeregan.
- Prüfung: Wenn du auf diesen Pin klickst, dann öffnet Amisia unter der Weltkarte die Todesminen im Teil Quests mit dem Questweg der Quest; Shift-Klick setzt stattdessen das Ziel auf den Geber.
- Prüfung: Wenn du eine der Quests annimmst oder eine Stufe aufsteigst, dann ändern sich Zeilen und Pins nach einer halben Sekunde; eine Quest bis zwei Stufen über dir steht mit "ab N" da, ihr "!" grau, solange keine andere Quest des Gebers schon geht.
- Prüfung: Wenn du die Karte auf den Kontinent stellst, dann stehen dort keine dieser Pins; die Zonenkarte zeigt sie wieder.
- Prüfung: Wenn du "Dungeonquest-Geber auf der Karte" (Einstellungen, Karte und Wegpunkt) oder im Rechtsklick-Menü "Dungeonquest-Geber ausblenden" wählst, dann sind diese Pins weg und die übrigen bleiben.
- Notiz: Seit 2026-12-19 von Haus aus aus (DECISIONS D-111, Nachtrag), ebenso "Orte auf der Weltkarte zeigen" (Upgrades, Wünsche, Quest-Schritte). Vor den Prüfungen "Dungeonquest-Geber auf der Karte" einschalten.
- Notiz: Spec `docs/specs/2026-11-11-dungeonquest-geber-karte.md`; DECISIONS D-111. Ob der Client das Questlog-Abzeichen `questlog-questtypeicon-dungeon` hat, sagt `/amisia selbsttest` (sonst das Dungeon-Zeichen der Karte). Graue Quests, Starts im Dungeon oder durch einen Gegenstand und Geber ohne bekannten Ort bekommen keinen Pin.

### F-178 Gruppen-Queststatus im Dungeon
- Version: 2.76.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du mit einem zweiten Amisia in einer Gruppe die Todesminen (oder einen anderen Dungeon) betrittst und auf der Seite Dungeons den Teil Quests öffnest, dann steht rechts in jeder Zeile sein Anfangsbuchstabe in Klassenfarbe mit dem Questzeichen seines Stands; die Maus auf der Zeile nennt unter "Gruppe:", wer sie im Log hat, abgeben kann, erledigt hat oder braucht.
- Prüfung: Wenn ein Mitglied kein Amisia hat (oder "Meinen Dungeon-Queststand mit der Gruppe teilen" aus hat), dann steht es grau mit "?" da und im Tooltip unter "Unbekannt (kein Amisia oder Teilen aus)", nie unter "Fehlt".
- Prüfung: Wenn du eine Quest im Log hast, die dem anderen fehlt, dann zeigt die Dungeon-Leiste bei Quests "· 1 teilen", ihre Liste "fehlt 1", der Tooltip "Kannst du teilen: <Name>", und ein Klick auf "Teilen" in der Zeile (außerhalb des Kampfes) teilt sie.
- Prüfung: Wenn der andere die Quest annimmt oder fertig macht, dann ändert sich sein Zeichen nach wenigen Sekunden (graues "?" im Log, gelbes "?" fertig).
- Prüfung: Wenn ihr draußen steht und du den Teil Quests eines Dungeons öffnest, dann kommen die Zeichen der anderen auch ohne Betreten.
- Notiz: Spec docs/specs/2026-11-11-gruppen-queststatus.md; DECISIONS D-110. Nur in einer eigenen Gruppe (PARTY), nicht im Raid. Ob der Client Quests teilen kann ("Teilen" erscheint nur dann), sagt `/amisia selbsttest gruppe` ("Gruppen-Queststand, Quest teilen").

### F-177 Dungeonquests aus dem eigenen Quest-Scan
- Version: 2.76.0
- Status: gebaut
- Prüfung: Wenn du (Allianz) auf der Seite Dungeons "Gefängnis von Alcaz" öffnest, Teil Quests, dann stehen dort Quests wie "Das geheime Gefängnis" und "Das Tagebuch des Drachen", ohne Ort in der Zeile; die Maus darauf zeigt "Nur aus dem Quest-Scan: Questgeber und Ort noch unbekannt" und keine leere Zeile "Start:".
- Prüfung: Wenn du "Schwarzschlundfeste" öffnest, dann steht "Die Wurzel des Problems" genau einmal da (Allianz: die Quest für Darnassus, Horde: die für Thunder Bluff), und "Terrasse des Formers" zeigt fünf Quests, "Feste Krol'dok" als Allianz sechs, als Horde fünf (vorher zwei für die Allianz).
- Prüfung: Wenn du eine dieser Quests anklickst, dann sagt der Questweg "Annehmen: Ort unbekannt; Amisia lernt ihn, sobald du die Quest siehst" und "Abgeben: noch unbekannt", ohne Knopf "Karte", und trägt unten die Marke "nur aus dem Quest-Scan".
- Prüfung: Wenn du einen der drei neuen Dungeons betrittst, dann zeigt die Dungeon-Leiste bei "Quests" diese Quests; ein Klick auf eine öffnet ihren Questweg.
- Prüfung: Wenn du eine solche Quest beim Questgeber siehst und danach `build.py data` läuft, dann nennt der Questweg den Geber und seinen Ort.
- Notiz: DECISIONS D-109, Spec `docs/specs/2026-11-11-dungeonquests-aus-scan.md`. Die Liste der nicht gesetzten Quests mit Grund schreibt der Datenbau nach `~/addons/_cache/dungeonquest_scan_report.txt`. Ein englischer Client zeigt "Quest <Nummer>", bis er die Quest geladen hat.

### F-176 Twitch und Discord in der Fußzeile
- Version: 2.75.0
- Status: gebaut
- Prüfung: Wenn du das Amisia-Fenster öffnest, dann stehen unten rechts neben "Offiziersansicht · Version ..." zwei kleine Symbole, Twitch und Discord; die Maus darauf nennt den Namen und "Klick: zeigt den Link zum Kopieren.".
- Prüfung: Wenn du auf das Discord-Symbol klickst, dann öffnet sich ein kleines Fenster "Discord" mit dem Link https://discord.gg/mxhvFBSXSf, schon markiert; Strg+C kopiert ihn, Tippen ändert ihn nicht, Escape schließt das Fenster. Das Twitch-Symbol zeigt https://www.twitch.tv/mrvulo.
- Notiz: DECISIONS D-108. Neue Texturen: nach dem Release WoW ganz neu starten.

### F-175 Ausrüstungsplaner: Items ohne bekannte Quelle zuschaltbar
- Version: 2.75.0
- Status: gebaut
- Prüfung: Wenn du mit einem Priester der Stufe 42 im Ausrüstungsplaner auf den Platz Waffenhand klickst (Meine Stufe), dann steht am Ende der Vorschläge grau "+ N weitere ohne bekannte Quelle"; ein Klick darauf zeigt sie in der Liste nach Zuwachs einsortiert, darunter "Schattenlichtathame" mit "Stufe 40 · Quelle unbekannt", ihrem Zuwachs in Prozent und einem grauen "?" statt des Quellsymbols; die Zeile am Ende heißt dann "ohne bekannte Quelle ausblenden".
- Prüfung: Wenn du die Maus auf "Schattenlichtathame" hältst, dann steht im Tooltip "Amisia kennt die Werte aus dem Item-Scan, aber nicht, woher es kommt. Tötet jemand mit Amisia den Boss oder gibt eine Quest es als Belohnung, lernt Amisia die Quelle."; ein Klick auf das "?" öffnet nichts.
- Prüfung: Wenn du "Optionen" anklickst, dann steht dort "Items ohne bekannte Quelle" mit Haken, solange sie gezeigt werden; ein Klick schaltet um, und nach `/reload` ist die Wahl noch da (auch unter Einstellungen > Ausrüstung und Wünsche > "Items ohne bekannte Quelle vorschlagen", aus von Haus aus).
- Prüfung: Wenn du bei "Schattenlichtathame" auf den grauen Stern klickst, dann wird er gold und das Item steht unter "Wunschliste" mit "Waffenhand · Stufe 40 · Quelle unbekannt"; ein zweiter Klick nimmt es wieder weg.
- Prüfung: Wenn du einen Spielstil wie "Solo machbar" einschaltest, dann verschwindet die Zeile "+ N weitere ..." (eine unbekannte Quelle besteht keinen Schalter außer "Jetzt holbar").
- Notiz: DECISIONS D-107, erweitert D-59 (F-132). Keine Spec (kein neuer gespeicherter Schlüssel, kein neuer Abschnitt: die Einstellung `bis.noSource` steht im Abschnitt "bis"). Die Daten: `Data/GearNoSource.lua` (lazy `GEAR_NOSRC`, 1670 Items, 189 KB Text) aus dem Item-Scan, nur die Ausrüstung, die keine Quelle nennt; Test- und Platzhalter-Items (215), Qualität unter Ungewöhnlich, Items ohne gewerteten Wert und alte Raid-Ausrüstung fallen weg. Bekommt ein Item später eine Quelle (ein Kill, eine Questbelohnung des Quest-Scans, AllTheThings), steht es nach dem nächsten Datenbau normal in den Vorschlägen. Nur die Vorschläge zeigen sie; Ziele, Sets und die Suche nach Namen nicht (ein Item-Link oder eine ID in der Suche geht wie bisher).

### F-174 Scharlachrotes Kloster als vier Dungeons
- Version: 2.75.0
- Status: gebaut
- Prüfung: Wenn du die Seite Dungeons öffnest, dann stehen dort statt eines Klosters vier Karten "Scharlachrotes Kloster: Friedhof" (Stufe 30-38), "...: Bibliothek" (33-41), "...: Waffenkammer" (36-44) und "...: Kathedrale" (38-46); Waffenkammer und Kathedrale tragen in der Spalte Schlüssel das Symbol von "The Scarlet Key" (grau, solange du ihn nicht hast), Friedhof und Bibliothek keins.
- Prüfung: Wenn du einen Flügel öffnest (Teil Übersicht), dann stehen links nur seine Bosse in der Reihenfolge des Spiels, jeder mit Porträt: Friedhof Interrogator Vishas und Bloodmage Thalnos (dazu die Seltenen Ironspine, Azshir the Sleepless, Fallen Champion und Scorn mit Beute), Bibliothek Houndmaster Loksey und Arcanist Doan, Waffenkammer Herod, Kathedrale High Inquisitor Fairbanks, High Inquisitor Whitemane und Scarlet Commander Mograine.
- Prüfung: Wenn du in der Waffenkammer auf Herod klickst, dann stehen rechts seine drei Items (eine Zweihandaxt, Schultern und ein Helm, Stufe 37), und im Friedhof, in der Bibliothek und der Kathedrale kommt Herod nicht vor.
- Prüfung: Wenn du (Allianz) in der Bibliothek den Teil Quests öffnest, dann steht dort "Mythology of the Titans", im Friedhof nicht; "In the Name of the Light" steht in Bibliothek, Waffenkammer und Kathedrale (ihre Bosse stehen in diesen drei Flügeln).
- Prüfung: Wenn du im Spiel einen Flügel betrittst, dann heißt die Dungeon-Leiste zuerst "Scharlachrotes Kloster" mit "Bosse 7" (die Liste zeigt alle vier Flügel), und nach dem ersten Boss heißt sie wie der Flügel (z. B. "Scharlachrotes Kloster: Bibliothek") mit "Bosse 1/2"; die Lauf-Zeiten stehen danach unter diesem Flügel.
- Notiz: DECISIONS D-106. Keine Spec (kein neuer gespeicherter Schlüssel; die alten Daten unter "sm" verschiebt Schritt 6 von `Core/Migrate.lua`). Die Stufen der Flügel sind die des Bildschirmfotos des Nutzers (keine Tabelle kennt sie); der Name des Klosters kommt aus dem Client (Gebiet 796), die Flügel aus der Übersetzung. Der Client sagt nicht, durch welche Tür man kam (eine Karte 189, ein Gebiet): bis zum ersten Kill rät Amisia den ersten Flügel ohne Kill. Ein gemeinsamer Eingangs-Pin für alle vier (AllTheThings kennt nur einen Eingang).
- Notiz: Dieselbe Regel gilt jetzt für die beiden Hälften von Blackrock Spire: jede hat nur noch ihre eigenen Bosse in der Reihenfolge (die Karte zeigt "n/9" bzw. "n/5" statt "n/14"), Lower endet mit Overlord Wyrmthalak, und Beute der oberen Bosse, die bisher auch unter Lower stand, steht nur noch unter Upper; "General Drakkisath's Demise" steht jetzt unter Upper.

### F-173 Questgegenstände aufräumen: sicher, wahrscheinlich, unklar
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du `/amisia questitems` eingibst (oder auf der Seite Quests oben rechts "Aufräumen" klickst), dann öffnet sich "Questgegenstände aufräumen" mit deinen Questgegenständen unter "Sicher überflüssig", "Wahrscheinlich überflüssig" und "Unklar", jeder mit Symbol, Anzahl und Grund ("startet die Quest ... (abgeschlossen)", "laut Daten für ...", "Quest ... nicht im Log"); keine Rüstung, kein Schlüssel, nichts aus der Bank.
- Prüfung: Wenn du die Maus auf einen Questgegenstand hältst (Tasche oder Liste), dann steht im Tooltip "Quest: Name (abgeschlossen)" bzw. "(im Log)" oder "(nicht im Log)", bei einem überflüssigen grün "wird nicht mehr gebraucht" oder gelb "wahrscheinlich nicht mehr gebraucht"; Einstellungen > Questgegenstände > "Questgegenstände im Tooltip" aus nimmt die Zeile weg.
- Prüfung: Wenn du bei einem sicheren Gegenstand auf "Löschen" klickst, dann fragt ein Fenster mit Name, Anzahl, Grund und "Gelöschte Questgegenstände lassen sich nicht zurückholen."; "Abbrechen" löscht nichts, "Löschen" einen Stapel, danach steht im Chat "Gelöscht: Name xN." (oder, wenn das Spiel es Addons verbietet, einmal "Das Spiel lässt Addons keine Gegenstände löschen: ..." und die Knöpfe verschwinden: bitte melden, welches von beiden kam).
- Prüfung: Wenn du von einem Questgegenstand mehr gesammelt hast als nötig und die Quest abgibst, dann steht der Rest nach etwa einer Sekunde unter "Sicher überflüssig" mit "war Ziel der Quest ... (abgeschlossen), von Amisia gesehen".
- Prüfung: Wenn du auf eine Zeile rechtsklickst und "Behalten" wählst, dann steht sie unter "Behalten" und "Nächsten sicheren löschen (N)" zählt sie nicht mehr; "Nicht mehr behalten" holt sie zurück.
- Notiz: Spec docs/specs/2026-11-10-questgegenstaende.md; DECISIONS D-105. Gelöscht wird nur aus "sicher", nur im Klick, ein Stapel je Klick, nie im Kampf, nie bei offener Bank, Post oder Handel. Ob Forever Addons `DeleteCursorItem` erlaubt, ist offen: `/amisia selbsttest` nennt unter "Wahlweise vorhanden" `DeleteCursorItem`, `GetCursorInfo` und `C_Container.GetContainerItemQuestInfo`. Nichts wird gesendet.

### F-172 Daten per Nummer: Datenprüfung, Quest-Scan, NPC-Scan
- Version: 2.75.1
- Status: gebaut
- Prüfung: Wenn du `/amisia selbsttest daten` eingibst (nicht im Kampf), dann steht nach etwa 5 Sekunden im Selbsttest-Fenster ein Bericht mit "NPC-Namen per Nummer", "Quests per Nummer", "Modell per Nummer", "Weitere Quellen" und am Ende "Urteil" (z. B. "NPC per Nummer: geht (sofort)" oder "geht nicht"); bitte den ganzen Bericht (Strg+A, Strg+C) an uns schicken.
- Prüfung: Wenn du `/amisia scan quests` eingibst (oder in den Werkzeugen, Expertenmodus, auf "Quest-Scan" klickst), dann steht im Chat "Quest-Scan gestartet: 6626 von 6626 Quests offen, 20 pro Sekunde, etwa 6 min" und auf der Seite Werkzeuge "Quest-Scan läuft: ..." mit der Restzeit; `/amisia scan stop` hält an, ein zweiter Aufruf macht weiter; zum Schluss "Quest-Scan fertig: N Quests gespeichert.", dann `/reload`.
- Prüfung: Wenn du `/amisia scan npcs` eingibst, dann läuft Phase A (2133 NPCs, etwa 8 Minuten) mit "NPC-Scan Phase A gestartet ..." im Chat, oder, wenn der Client keine Namen nennt, steht nur "Der Client nennt keine NPC-Namen per Nummer: NPC-Scan beendet." da; nach Phase A fragt ein zweiter `/amisia scan npcs` mit einem Fenster ("Phase B fragt 34814 Nummern in 11 Bereichen ab ... bis zu ...") und startet erst mit "Starten"; in Phase B kommt die Zeile "NPC-Scan Phase B läuft: ..." nur etwa alle 13 Minuten (alle 2000 abgefragten Nummern), nicht bei jeder Nummer (ab 2.75.1).
- Prüfung: Wenn nach den Scans ein `/reload` gemacht ist, der N100 die Daten gebaut hat (`python3 tools/build.py data`) und die neue Version veröffentlicht ist, dann zeigen die Seiten Dungeons und Quests bei Quests, die der Client noch nicht geladen hat, den deutschen Titel und die Stufe, und beim nächsten Login meldet "Scan aufgeräumt ..." auch "Dazu N Quests und M NPC-Namen der Scans per Nummer.".
- Notiz: Spec `docs/specs/2026-11-10-quest-und-npc-scan.md`, DECISIONS D-104. Die SavedVariables kommen von selbst über Syncthing zum N100; besser werden die Daten erst nach dem nächsten Datenbau und Release. Ob NPC-Namen per Nummer auf Forever gehen, hat öffentlich niemand bestätigt: die Datenprüfung zeigt es, und der NPC-Scan schaltet sich still ab, wenn der Client nicht antwortet.
- Prüfung: Wenn du (nach dem nächsten Release) `/amisia selbsttest daten` eingibst, dann steht im Bericht ein Abschnitt "Questbelohnungen per Nummer" mit jeder Belohnungsfunktion und wo es sie gibt ("global", "C_QuestLog"), je Quest den Werten ("Belohnungen 1; Auswahl ... Geld ...; EP ..."), jeder Zeile des Quest-Tooltips und den Zeilendaten, und im Urteil "Questbelohnungen per Nummer: geht (Funktion ...)" oder "geht nicht" und "Quest-EP per Nummer: ..."; bitte den ganzen Bericht schicken.
- Notiz: Nicht veröffentlicht (nach 2.74.0): die Datenprüfung fragt auch die Belohnungen einer Quest per Nummer (Urteile `questReward`, `questXP`); mit "geht" speichert der Quest-Scan Belohnungen, Auswahl, Geld und EP (Layout 2: ein Scan von 2.74.0 läuft einmal neu), und der Datenbau macht die Questbelohnungen zur Quelle der Items, die noch keine Questquelle haben. Nachtrag der Spec vom 2026-11-10, D-104, D-107. Heute: 5496 der 6626 Quests von QuestV2 haben in unseren Quellen keine Belohnung (Belohnungsitems nennt AllTheThings für 1126 von ihnen, der Sammler für 97; viele Quests geben aber gar kein Item); 1462 der 6591 Items der Ausrüstungsdaten haben eine Questquelle.
- Notiz: Heute fehlt die Stufe bei 482 von 527 Dungeonquests und 745 von 748 Questquellen der Ausrüstung; 2133 NPCs unserer Daten haben nur englische Namen. Boss-Nummern aus dem Scan (Overseer Wrex, King Op, Lady Illucia Barov) braucht bei einem deutschen Client einmal `python3 tools/build.py tables --tables DungeonEncounter --locale deDE` auf dem N100; die drei Rares der Drowned City (Gill, Umbra, Zin'aka) haben keine Begegnung und keinen deutschen Namen in einer Tabelle: dafür braucht es einen englischen Client oder eine Sichtung.

### F-171 Flugpunkte aus den Daten des Spiels
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du unter Einstellungen > Karte und Wegpunkt "Flugmeister auf der Karte" einschaltest und als Horde die Weltkarte von Riverglades öffnest, dann steht dort ein Flugpunkt-Symbol bei Rog'mar (etwa 59.6, 45.1) mit dem Tooltip "Rog'mar, Riverglades" und "Flugmeister · Horde" (vorher fehlte er); als Allianz steht dort stattdessen nur Farholde Keep (Gretchen Mayberry).
- Prüfung: Wenn du die Karte der Östlichen Pestländer öffnest, dann steht der Flugpunkt von Light's Hope Chapel deiner Fraktion (Allianz Khaelyn Steelwing etwa 71.7, 49.6; Horde Georgia etwa 70.5, 47.6) im Tooltip mit dem Namen des Flugmeisters und darunter "Light's Hope Chapel, Eastern Plaguelands"; bitte melden, ob das Symbol beim echten Flugmeister steht (vorher stand es bei 81.6, 59.2 und 80.2, 57.0, wo der Flugmeister in Classic steht).
- Prüfung: Wenn du die Karte von Mount Hyjal öffnest, dann stehen dort für beide Fraktionen die Flugpunkte Summit of Eternity und Tainted Foothills; die Karte von Moonglade zeigt nur noch die normalen Flugmeister (Sindrayl für die Allianz, Faustron für die Horde), nicht mehr die der Druiden.
- Prüfung: Wenn du die Maus auf die Flugpunkte von Freewind Post, Thalanaar, Feathermoon oder Camp Mojache hältst, dann steht oben der Ortsname ("Freewind Post, Thousand Needles") statt eines Flugmeisters; die Zeppeline und Schiffe (Einstellung "Zeppeline und Schiffe auf der Karte") sind unverändert.
- Notiz: DECISIONS D-102. Keine Spec (neue Daten aus einer Client-Tabelle, die Form von `F` bleibt, ein sechstes Feld kommt dazu). Für 1.60.1.70888: 65 Flugpunkte statt 64, von den 101 Zeilen der Tabelle 36 weggelassen (Questflüge, Transporte, Testorte, die zzOLD-Kopien, Alterac Valley, die Druiden-Flüge von Nighthaven, die Türme der Pestländer; Powderfuse Port und Tidegear Coast zeigt der Client keiner Seite: bitte melden, wenn es dort einen Flugmeister gibt). Die sechs Flugmeister von Hand fallen weg, die Tabelle hat sie alle.
- Notiz: DECISIONS D-103, nur auf dem N100 (nichts davon im Spiel): `tools/auto_data.py` schaut zusätzlich höchstens einmal am Tag bei wago.tools nach einem neuen `wowf`-Build, lädt dessen Tabellen und baut ihn wie einen Export des PCs auf `auto/data-<build>`; aus mit `~/addons/_auto/amisia-wago.off`. Wenn ein neuer Build gebaut wurde, dann stehen am Ende von `~/addons/_auto/amisia-data.txt` die ersten Zeilen von "Neu in diesem Build" (Items, Quests, Dungeons, Bosse, Flugpunkte, Zauber) und der ganze Bericht in `~/addons/_auto/amisia-data-diff.txt`; wenn der Blick nichts Neues fand oder scheiterte, dann steht dort eine Zeile "wago.tools (täglich, ...)". Von Hand: `python3 tools/build.py diff [ALT NEU]`.

### F-170 Boss-Porträts für alle Dungeons, Drowned City
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Dungeons das Scharlachrote Kloster (Scarlet Monastery) öffnest (Teil Übersicht), dann stehen links alle sieben Bosse in der Reihenfolge des Spiels (Interrogator Vishas bis High Inquisitor Whitemane), jeder mit dem runden Porträt seines Modells statt des Totenkopfs; ein Boss ohne Beute für dich steht grau mit "N Items · nichts für dich" oder "keine Beute bekannt" da.
- Prüfung: Wenn du Lower und Upper Blackrock Spire öffnest, dann hat jede nur ihre eigenen Bosse (unten Highlord Omokk bis Overlord Wyrmthalak, oben Pyroguard Emberseer bis Lord Valthalak), alle mit Porträt.
- Prüfung: Wenn du die Drowned City öffnest, dann steht dort Stufe 35-40, oben ihr eigener Ladebildschirm statt des allgemeinen Bildes, und links stehen Zul'Alai, Var'Taka, Captain Dreadrise, Deathless Guardians, Primeval Elemental und Min'loth the Serpent (die Reihenfolge des Spiels) mit Porträt; Teil Quests zeigt ihre Quests (auch "The Saltseer Captain" und "The Web of Magic"); in der Drowned City zeigt sich die Dungeon-Leiste mit "Bosse 0/6".
- Prüfung: Wenn du Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold oder Shaper's Terrace öffnest, dann zeigt jeder oben seinen eigenen Ladebildschirm und links seine Bosse in der Reihenfolge des Spiels mit Porträt; in Alcaz Prison steht Overseer Wrex als erster Boss neu dabei, in Shaper's Terrace King Op nach Cinder, beide noch mit dem Totenkopf (keine Quelle nennt ihr NPC; bitte melden, ob die Reihenfolge stimmt).
- Prüfung: Wenn ein Boss trotz Namen noch den Totenkopf zeigt, dann kennt das Spiel sein Modell vielleicht noch nicht (es zeigt nur Kreaturen, die der Client schon gesehen hat): bitte melden, welcher Boss in welchem Dungeon, auch nach einem Lauf dort.
- Notiz: DECISIONS D-100. Keine Spec (neue Daten aus den bekannten Quellen). Vorher hatten 164 von 214 Bossen der Reihenfolgen ein NPC, jetzt 231 von 232; ohne bleibt Lady Illucia Barov (Scholomance: keine Quelle nennt ihr NPC). Die Seltenen der Drowned City aus dem Bildschirmfoto (Gill, Umbra, Zin'aka) fehlen, weil keine erlaubte Quelle sie kennt. Barrow Deeps und Hyjal Summit haben noch keine Bosse in den Quellen.
- Notiz: DECISIONS D-101 (2026-11-10, "nimm alle Quellen die du bekommen kannst"): die Client-Tabellen jetzt auch als CSV-Export von wago.tools (Build 1.60.1.70888, `build.py tables`), je Tabelle die neueste und vollste Kopie (`tools/client_tables.py`). Damit haben die fünf neuen Forever-Dungeons die Reihenfolge und Begegnungen des Spiels (die Handreihenfolge der Drowned City und die Reihenfolge aus AllTheThings sind weg), ihre Stufe aus dem Client und ihren Ladebildschirm; 231 von 234 Bossen haben ein NPC (neu ohne: Overseer Wrex, King Op). Items und Werte unverändert. Etagenkarten der Dungeons hat auch der neue Build nicht.

### F-249 Bosse von Hyjal Summit und Barrow Deeps vor dem Raidstart
- Version: 2.133.6
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids Hyjal Summit öffnest, dann stehen bei den Bossen 13 Namen von Bandalar bis The Wild King (Reihenfolge des Erfolgs "Conqueror of the Wilds").
- Prüfung: Wenn du dort Barrow Deeps öffnest, dann stehen 8 Bosse von Chillhowl bis Sonya Darkhallow.
- Prüfung: Wenn du in der Suche oben "Gloomlurker" eingibst, dann steht Old Gloomlurker als Treffer, und ein Klick darauf öffnet Hyjal Summit.
- Prüfung: Wenn du unter Dungeons & Raids Stratholme öffnest, dann stehen die beschworenen Bosse Jarien und Sothos unter den Bossen; in Düsterbruch steht Isalien, in der Schwarzfelstiefe Theldren.
- Prüfung: Wenn du unter Dungeons & Raids > Raids > Hyjal Summit Bandalar wählst, dann stehen in seiner Beute Items wie "Bandalar's Grasp" und "Dreampiercer"; bei Chillhowl in Barrow Deeps steht seine Beute ebenso (Raid-Beute aus AllTheThings, D-212).
- Notiz: DECISIONS D-181. Keine Spec (neue Daten aus dem Client). Quelle sind die Erfolge der Raids (Achievement, CriteriaTree, Criteria); die Kampfreihenfolge kennt der Client noch nicht. Porträts zeigt das Spiel erst, wenn es das Modell kennt (vorher Totenkopf). Hyjal ohne Kampfnummern, bis ein Build die Begegnungen bringt; Time-Lost Battalion ohne NPC.

### F-169 Spieler-Tooltip: Gearscore, Itemstufe und Berufe
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du die Maus auf deinen eigenen Charakter hältst (oder ihn als Ziel nimmst und die Maus auf das Zielfenster hältst), dann steht im Tooltip unter den Zeilen des Spiels grau "Gearscore N · Itemstufe N", die Gearscore-Zahl in der Farbe deiner Ausrüstung (grün, blau, lila), die Itemstufe weiß und gleich der Zahl im Charakterfenster (bitte melden, wenn sie abweicht oder eine Fehlermeldung kommt).
- Prüfung: Wenn du einen Beruf im Berufsfenster einmal geöffnet hast und dich wieder mit der Maus ansiehst, dann steht über der Gearscore-Zeile eine Reihe kleiner Berufssymbole, die Hauptberufe vor Kochen, Erste Hilfe und Angeln; bei einem Gildenmitglied mit Berufen in der Gildennotiz (oder im Rezeptaustausch) ebenso.
- Prüfung: Wenn du die Maus auf einen anderen Spieler in deiner Nähe hältst (braucht: einen anderen Spieler in der Nähe), dann erscheint die Gearscore-Zeile nach einem kurzen Moment von selbst, ohne dass sich das Betrachten-Fenster öffnet; ein zweites Mal sofort; ist das Betrachten-Fenster offen oder bist du im Kampf, bleibt sie weg.
- Prüfung: Wenn du unter Einstellungen > Allgemein > Oberfläche "Dafür Spieler unter der Maus ansehen" ausschaltest, dann kommt die Zeile nur noch bei dir und bei Spielern, die Amisia in den letzten zehn Minuten schon angesehen hat; "Gearscore und Itemstufe im Spieler-Tooltip" aus nimmt die Zeile ganz weg, "Berufe im Spieler-Tooltip" aus die Symbole.
- Notiz: DECISIONS D-99. Keine Spec (keine neue Nachricht, kein gespeicherter Schlüssel, keine Seite, kein neuer Abschnitt). Gearscore ist Amisias eigene Rechnung (Summe aus Itemstufe mal Gewicht des Platzes), nicht die Zahl eines anderen Addons. Gearscore-Zeile auch auf TBC und Era, die Berufe nur auf Forever. Ob Forever `GetInventoryItemID`, `CheckInteractDistance` und `C_Item.GetDetailedItemLevelInfo` hat, sagt `/amisia selbsttest`.

### F-205 Bosse und Zeit im Dungeon anderen Addons überlassen
- Version: 2.87.0
- Status: gebaut
- Prüfung: Wenn eines der Dungeon-Addons mit eigener Boss- und Zeitanzeige geladen ist und du einen Dungeon betrittst, dann zeigt die Dungeon-Leiste keine "Bosse" und beim ersten Kampf keine "Zeit"; "Quests" stehen weiter da, und das Fenster "Lauf-Zeiten" öffnet sich nicht von selbst.
- Prüfung: Wenn du danach in den Einstellungen (Dungeon-Leiste) "Bosse und Zeit anderen Addons überlassen" ausschaltest, dann sind "Bosse" und "Zeit" sofort wieder in der Leiste; ein Klick auf "Zeit" öffnet "Lauf-Zeiten".
- Prüfung: Wenn du das andere Addon in der AddOn-Liste abhakst und neu lädst, dann zeigt Amisia Bosse, Zeit und das Fenster wie vorher.
- Notiz: DECISIONS D-131, Ausnahme in D-05 (die Ordnernamen stehen nur in einer Codezeile). Gemessen wird weiter; Bestzeiten und die Zeiten der Seite bleiben.

### F-168 Dungeon-Leiste: Bosse, Quests, Zeit und Route
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du allein einen Dungeon betrittst, dann steht oben in der Mitte eine kleine Leiste mit seinem Namen, "Bosse 0/n" und (wenn du dort Quests hast oder bekommen kannst) "Quests n"; läufst du hinaus, ist sie weg (bitte melden, wenn sie etwas verdeckt oder eine Fehlermeldung kommt).
- Prüfung: Wenn du den ersten Boss tötest, dann steht "Bosse 1/n"; ein Klick auf "Bosse" zeigt darunter die Liste mit Haken beim ersten und dem nächsten gold "als Nächstes"; ein Klick auf einen Boss öffnet die Seite Dungeons auf ihm; ein zweiter Klick auf "Bosse" oder Escape schließt die Liste, die Leiste bleibt.
- Prüfung: Wenn du eine Quest dieses Dungeons im Log hast und sie fertig ist, dann steht grün "(1 fertig)" hinter "Quests n", in der Liste steht sie oben mit dem gelben "?", und ein Klick öffnet ihren Weg im Quest-Journal der Seite Dungeons.
- Prüfung: Wenn im Dungeon der erste Kampf beginnt, dann steht "Zeit 0:00" in der Leiste und läuft; ein Klick darauf verbirgt das Fenster "Lauf-Zeiten", ein zweiter zeigt es wieder.
- Prüfung: Wenn du die Leiste am Namen verschiebst, `/reload` machst und wieder einen Dungeon betrittst, dann steht sie am neuen Platz; das rote x verbirgt sie, `/amisia leiste` zeigt sie wieder, "Fensterposition zurücksetzen" stellt sie oben in die Mitte.
- Notiz: Spec docs/specs/2026-11-10-dungeon-leiste.md; DECISIONS D-98. "Route 2/5" erscheint, solange du einer eigenen Route folgst (F-167, Rechtsklick: nächster Stopp); in Raids nur mit "Auch in Raids" (Einstellungen, Dungeon-Leiste). Nichts wird gesendet.

### F-167 Eigene Routen auf der Karte: Stopps, Zeichnen, Teilen
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du die Weltkarte öffnest, dann steht unten links eine kleine Leiste "Route"; nach einem Klick darauf, "Stopp" und drei Klicks auf die Karte stehen die Stopps 1, 2, 3, mit einer goldenen Linie verbunden; ist "Route" wieder aus, lässt sich die Karte ziehen und klicken wie immer (bitte melden, wenn die Leiste falsch sitzt, Stopps an der falschen Stelle landen oder eine Fehlermeldung "blockiert"/"tainted" kommt).
- Prüfung: Wenn du "Zeichnen" wählst und mit gedrückter linker Maustaste ziehst, dann folgt eine blaue Linie der Maus; "Rückgängig" nimmt erst die Linie, dann den letzten Stopp; ein Klick auf einen Stopp bietet "Beschriften", "Früher", "Später", "Löschen", "Punkt teilen" (steht statt Linien nur eine Punktreihe, bitte melden).
- Prüfung: Wenn du einen Namen ins Feld tippst, "Speichern" klickst, `/reload` machst und auf der Karte "Route", dann "Laden" öffnest, dann steht die Route unter der Zone und lädt mit einem Klick; "Mehr" > "Gespeicherte Route löschen" fragt erst.
- Prüfung: Wenn du "Mehr" > "Route folgen" klickst, dann ist "Stopp 1/3" dein Ziel (Wegpunkt oder Pfeil); läufst du hin, wird Stopp 2 das Ziel, nach dem letzten steht "Route ... zu Ende: alle 3 Stopps erreicht."; in einem Dungeon geht es mit `/amisia route weiter`.
- Prüfung: Wenn du in einer Gruppe (Braucht: Gruppe) mit einem zweiten Amisia "Teilen" klickst, dann steht bei ihm "<Dein Name> teilt die Route ..." und erst nach `/amisia route annehmen` steht sie auf seiner Karte; "Punkt teilen" an einem Stopp schreibt "Amisia-Punkt: <Zone> 45.2, 63.1 (...)" in den Gruppenchat und er kann ihn mit `/amisia route punkt` als Ziel nehmen.
- Notiz: Spec docs/specs/2026-11-10-eigene-routen.md; DECISIONS D-97. Die ersten vier Prüfungen gehen allein; die fünfte (Teilen) braucht eine Gruppe mit einem zweiten Amisia (Braucht: Gruppe), darum steht keine Zeile "Braucht", die die anderen in der Testliste verstecken würde. Neu: der Kanal PARTY für diese Nachrichten (ändert D-19). Ob Forever Linien (CreateLine) und den Kartenlink hat, sagt `/amisia selbsttest gruppe` ("Routen: Kartenlink, Position").

### F-166 Lauf-Zeiten: Zwischenzeit je Boss, Bestzeit, Verlauf
- Version: 2.74.0
- Status: gebaut
- Prüfung: Wenn du allein einen Dungeon betrittst und eine Minute am Eingang wartest, dann ist kein Fenster offen; beim ersten Kampf geht das Fenster "Lauf-Zeiten" mit dem Namen des Dungeons auf und die Zeit läuft (bitte melden, wenn es sich im Kampf nicht öffnet oder eine Fehlermeldung kommt).
- Prüfung: Wenn du den ersten Boss tötest, dann wird sein Porträt farbig und die Maus darauf zeigt "Zwischenzeit m:ss" (seit F-180); tötest du den letzten Boss, dann steht im Chat "<Dungeon> in m:ss (erste gemessene Zeit)." und im Fenster grün "Erste gemessene Zeit"; beim Rauslaufen schließt es sich.
- Prüfung: Wenn du den Dungeon zurücksetzt und noch einmal läufst, dann zeigt die Maus auf dem nächsten Boss grau "Ziel: m:ss (bester Lauf)", nach jedem Kill sein Tooltip grün "-m:ss" oder rot "+m:ss zum besten Lauf", am Ende "Neue Bestzeit!" oder rot "+m:ss zur Bestzeit" und im Chat "(Bestzeit m:ss, ...)".
- Prüfung: Wenn du während eines Laufs `/amisia zeiten stop` tippst, dann steht "Uhr angehalten: der Lauf zählt als nicht beendet.", das Fenster geht zu, und unter Dungeons, Reiter "Zeiten" steht der Lauf als "nicht beendet · n/m Bosse"; "Bester Lauf" bleibt.
- Prüfung: Wenn du das Fenster verschiebst und `/reload` machst, dann steht es nach dem nächsten Kampfbeginn bzw. `/amisia zeiten` am selben Platz; draußen öffnet `/amisia zeiten` den Reiter "Zeiten" der zuletzt gemessenen Instanz, "Zeiten löschen" fragt erst.
- Notiz: Spec docs/specs/2026-11-10-lauf-zeiten.md; DECISIONS D-96. Seit F-235 (D-169) startet ein Kampf mit einem Kleintier keine Uhr. In Raids dasselbe (Einstellung "Zeitfenster auch in Raids"); eine Gruppe ändert nur die Spalte "Gruppe". Nichts wird gesendet.

### F-165 Raid-Rollen: Haupttanks, Assistenten, Plündermeister
- Version: 2.74.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier unter Aufstellung oben "Rollen" klickst, bei "Assistenten" zwei Namen aus dem Raid mit Komma einträgst, Enter drückst und als Raidleiter "Rollen jetzt setzen" klickst, dann sind beide Assistent, und im Chat steht "Rollen: Assistenten: 2 befördert." (bzw. "... schon Assistent", "... nicht im Raid").
- Prüfung: Wenn du bei "Haupttanks, in Reihenfolge" "Aus dem Planer" klickst und dann "Rollen jetzt setzen", dann sind die Tanks im Raidfenster Haupttank, und im Chat steht "Haupttanks: N gesetzt"; lässt das Spiel es nicht zu, steht stattdessen "Haupttanks: Das Spiel lässt Addons das nicht setzen. Setze sie im Raidfenster von Hand." (bitte genau diese Zeile und die Meldung des Spiels über ein blockiertes Addon melden).
- Prüfung: Wenn bei "Plündermeister" zuerst ein Name steht, der nicht im Raid ist, dann einer im Raid, und die Plündergrenze "Rar (blau)" ist, dann ist nach "Rollen jetzt setzen" der zweite Plündermeister ab Rar, und im Chat steht "Plündermeister: <Name>, ab Rar (blau)"; ein zweiter Klick setzt nichts neu ("ist es schon"). Kommt "Plündermeister: Das Spiel lässt Addons das nicht setzen ...", die Zeile melden.
- Prüfung: Wenn du nur Assistent bist, dann steht auf dem grauen Knopf "Nur als Raidleiter"; im Kampf "Nicht im Kampf".
- Prüfung: Wenn "Automatisch setzen, wenn jemand beitritt" an ist und ein Genannter dem Raid beitritt, dann hat er etwa 2 Sekunden später seine Rolle und im Chat steht eine Zeile "Rollen: ..."; tritt jemand Ungenanntes bei, steht nichts. Vorher `/amisia selbsttest gruppe`: die Zeile "Rollen: Haupttank, Plündermeister" sagt, welche Funktionen das Spiel hat.
- Notiz: Spec docs/specs/2026-11-10-raid-rollen.md; DECISIONS D-95. Nimmt nichts weg: niemand wird herabgestuft, kein Haupttank entfernt. Ob Forever Addons Haupttanks und Plündermeister setzen lässt, ist ungeprüft; ein verweigerter Teil wird bis /reload nicht mehr versucht.

### F-164 Pull- und Pausen-Timer
- Version: 2.74.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du allein `/amisia pull` tippst, dann steht im Chat "Pull in 10 Sekunden (nur bei dir: du bist in keiner Gruppe)", unten links in Amisia zählt "Pull in 9 s" herunter, und nach 10 Sekunden steht "Pull!" im Chat.
- Prüfung: Wenn du als Gruppenleiter `/amisia pull 15` tippst, dann sieht jeder der Gruppe die großen Zahlen des Spiels (falls der Client sie hat, `/amisia selbsttest gruppe` sagt es unter "Pull-Countdown") und im Gruppenchat "Pull in 15 Sekunden"; ohne die Zahlen des Spiels zählt der Chat 5 4 3 2 1 und "Pull!".
- Prüfung: Wenn du als Gruppenleiter unten links auf die Statuszeile klickst und unter "Pause ansagen ..." "5 Minuten" wählst, dann steht im Gruppenchat "Pause: 5 Minuten (bis HH:MM)", eine Minute vor Ende "Pause: noch 1 Minute" und am Ende "Pause vorbei"; im Menü heißt der Eintrag solange "Pause abbrechen".
- Prüfung: Wenn du im Kampf `/amisia pull` tippst, dann steht "Nicht im Kampf" und nichts geht an die Gruppe; `/amisia pull stop` bricht einen laufenden ab ("Pull abgebrochen!").
- Notiz: Spec docs/specs/2026-11-10-pull-timer.md; DECISIONS D-94. Der Befehl der Pause heißt `/amisia raidpause` (en `break`), weil `/amisia pause` schon die Aufnahme pausiert; `/amisia pause 5` (mit Zahl) ist die Pause.

### F-163 Einladen: Gilde nach Rang, eigene Stichwörter, Einladungen annehmen
- Version: 2.74.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du als Offizier unter Aufstellung (auch ohne Liste) "Einladen" klickst, "bis Veteran" wählst und "Gilde einladen" klickst, dann fragt Amisia "N Gildenmitglieder bis Rang Veteran einladen?" und lädt nach "Einladen" einen nach dem anderen ein; die Liste zeigt sie mit "eingeladen" und "über Gilde einladen".
- Prüfung: Wenn du unter Einstellungen, Raid-Aufstellung "Stichwörter zum Einladen" auf "raid, komm" setzt, "Einladen auf Flüstern" anschaltest und dir ein Gildenmitglied "komm" flüstert, dann wird es eingeladen; "inv" lädt dann nicht mehr ein.
- Prüfung: Wenn du unter Einstellungen, Gilde, Einladungen und Online-Meldung "Einladungen von Gilde und Freunden annehmen" anschaltest und dich ein Gildenmitglied einlädt, dann bist du ohne Klick in der Gruppe, das Fenster des Spiels ist zu, und im Chat steht "Einladung von <Name> angenommen (Gilde)."; die Einladung eines Fremden fragt das Spiel wie immer.
- Notiz: Spec docs/specs/2026-11-10-einladen-gilde.md; DECISIONS D-93. "Gilde einladen" nutzt dieselben Grenzen wie "Alle einladen": einer alle 0,5 Sekunden, Raid nach dem ersten Beitritt, 3 Einladungen pro Name und Abend, nur heute, nie im Kampf, nur als Leiter oder Assistent.

### F-213 Gruppen-Notiz im Dungeon
- Version: 2.92.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn der Gruppenleiter unter Raid > Raid- und Gruppen-Notiz Text schreibt und "An Gruppe senden" klickt, dann sehen die anderen mit Amisia binnen Sekunden die Chatzeile und das Fenster "Gruppen-Notiz" mit dem Text.
- Prüfung: Wenn ein Mitglied, das nicht Leiter ist, die Seite öffnet, dann kann es nicht senden; nach "Leitung übergeben" an es kann es.
- Prüfung: Wenn jemand der Gruppe später beitritt oder `/reload` macht, dann hat er nach wenigen Sekunden die aktuelle Notiz.
- Prüfung: Wenn du einen Dungeon mit eigener Notiz betrittst, dann öffnet sich das Fenster und zeigt "Deine Notiz zu <Dungeon>" mit Text und Boss-Notizen, unter einer Gruppen-Notiz, wenn es eine gibt.
- Prüfung: Wenn du im Bosskampf `/amisia notiz` eingibst, dann öffnet und schließt sich das Fenster ohne Fehlermeldung.
- Notiz: Spec docs/specs/2026-11-15-gruppen-notiz.md; DECISIONS D-138. Die Seite heißt jetzt "Raid- und Gruppen-Notiz". Annehmen abschaltbar (Einstellungen, Raid- und Gruppen-Notiz).

### F-212 Eigene Notiz je Dungeon
- Version: 2.91.0
- Status: gebaut
- Prüfung: Wenn du auf der Detailseite eines Dungeons im Reiter "Notiz" etwas schreibst, woanders hinklickst und `/reload` machst, dann steht die Notiz noch da, auch auf einem anderen Charakter des Accounts.
- Prüfung: Wenn du einen Dungeon mit Notiz betrittst, dann steht einmal eine Chatzeile mit ihrer ersten Zeile und [Notiz], und die Dungeon-Leiste hat "Notiz"; ein Klick darauf zeigt die Notiz und die Boss-Notizen.
- Prüfung: Wenn ein Dungeon eine Notiz hat, dann zeigt die Tabelle der Startseite bei ihm das Notizzeichen, und der Tooltip zeigt ihren Anfang.
- Prüfung: Wenn du eine Boss-Notiz geschrieben hast, dann steht sie in der Bossliste der Leiste grau unter dem Boss.
- Prüfung: Wenn du unter Einstellungen > Dungeon-Leiste "Notiz beim Betreten im Chat" ausschaltest, dann kommt beim Betreten keine Chatzeile mehr; das Segment bleibt.
- Notiz: Spec docs/specs/2026-11-15-dungeon-notiz.md; DECISIONS D-137. Auch für Raids (Seite Raids, Reiter Notiz). Nichts wird gesendet.

### F-211 Aufrufe der Gilde: Gruppe suchen mit Anmeldung
- Version: 2.90.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Gilde > Aufrufe einen Aufruf für einen Dungeon mit 1 Tank, 1 Heiler, 3 Schaden erstellst, dann sehen Gildenmitglieder mit Amisia ihn auf ihrer Seite und als Chatzeile mit [Anmelden].
- Prüfung: Wenn sich ein Gildenmitglied als Heiler anmeldet, dann steht es bei dir unter den Anmeldungen und bei allen steht "Heiler 1/1" bzw. "angemeldet".
- Prüfung: Wenn du "Alle einladen" klickst, dann lädt Amisia die Angemeldeten ein; mehr als 5: die Gruppe wird ein Schlachtzug.
- Prüfung: Wenn du "Beenden" klickst oder ausloggst, dann ist der Aufruf bei allen weg (beim Ausloggen nach spätestens 10 Minuten).
- Prüfung: Wenn du dich einloggst, während ein Aufruf läuft, dann steht er nach kurzer Zeit auf deiner Seite.
- Notiz: Spec docs/specs/2026-11-15-gilde-aufrufe.md.

### F-210 Gildenfenster-Knopf, Twinks und Itemlevel bei Mitglieder
- Version: 2.90.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du das Gildenfenster des Spiels öffnest, dann steht unten rechts ein roter Knopf "Amisia"; ein Klick öffnet Amisia auf der Seite Mitglieder.
- Prüfung: Wenn ein Gildenmitglied mit dieser Version mit einem Twink online war, dann steht der Twink unter Mitglieder eingerückt unter seinem Main, beide mit Itemlevel, auch nachdem er offline ist.
- Prüfung: Wenn in der Notiz eines Mitglieds "Twink von <Name>" oder nur der Name eines anderen Mitglieds steht, dann steht es unter diesem eingerückt.
- Prüfung: Wenn du mit einem deiner Charaktere einloggst, dann stehen deine eigenen Charaktere der Gilde unter deinem Main, ihr Itemlevel in der Spalte "iLvl" zwischen Stufe und Ort; ein Klick auf den Kopf "iLvl" sortiert danach, das höchste zuerst.
- Prüfung: Wenn du einen Spieler mit der Maus betrachtet hast, dann steht sein Itemlevel auch unter Mitglieder.
- Notiz: Spec docs/specs/2026-11-15-gilde-twinks.md.
- Notiz: Itemlevel seit 2026-11-15 als eigene, sortierbare Spalte "iLvl" zwischen Stufe und Ort statt klein rechts neben dem Namen (Wunsch des Nutzers mit Bild); Name, Ort und Berufe dafür etwas schmaler.

### F-209 Spielsprache im Spieler-Tooltip
- Version: 2.89.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied mit dieser Amisia-Version eingeloggt ist (ab etwa einer Minute nach seinem Login) und du mit der Maus auf es zeigst, dann steht im Tooltip "Spielsprache: Deutsch" (oder Englisch, Französisch ...).
- Prüfung: Wenn du auf einen Spieler ohne Amisia oder auf dich selbst zeigst, dann steht keine Spielsprache da; unter Einstellungen > Oberfläche schaltet "Spielsprache im Spieler-Tooltip" die Zeile ab.
- Notiz: DECISIONS D-134. Das Land verrät das Spiel nicht; die Sprache nur von Spielern mit Amisia (6. Feld des Hallo).

### F-208 Fenster über dem Hauptfenster, Deckkraft-Regler
- Version: 2.89.2
- Status: gebaut
- Prüfung: Wenn du unter Einstellungen > Oberfläche "Deckkraft des Hauptfensters (%)" auf 50 ziehst, dann scheint die Spielwelt durch das Amisia-Fenster; nach /reload bleibt es so, 100 macht es wieder ganz deckend.
- Prüfung: Wenn das Hauptfenster offen ist und du ein anderes Amisia-Fenster öffnest (z. B. Talentrechner, Raid-Kalender, Lauf-Zeiten, Questgegenstände aufräumen, Layer), dann liegt es vor dem Hauptfenster; ein Klick auf das Hauptfenster holt dieses wieder nach vorn.
- Prüfung: Wenn du danach das Hauptfenster schließt, dann liegen Lauf-Zeiten, Raid-Notiz und Co. wieder unter den Fenstern des Spiels (z. B. Taschen, Karte), wie vorher.
- Prüfung: Wenn du im Hauptfenster oben rechts neben dem Minimieren-Knopf den Regler "Deckkraft" nach links ziehst, dann wird das Fenster durchsichtiger; der Regler unter Einstellungen > Oberfläche zeigt denselben Wert.
- Notiz: DECISIONS D-133. Wunsch 2026-11-15 mit Bild eines Reglers "Opacity"; Nachtrag 2026-11-15: der Regler auch in der Titelleiste neben dem Minimieren-Knopf.

### F-224 Buffs der Aufstellung im Planer
- Version: 2.100.0
- Status: gebaut
- Prüfung: Wenn du unter Raid > Aufstellung im Planer "Buffs" klickst, dann stehen unter den Gruppen die Blöcke "Buffs", "Auf dem Boss" und "Nützliches" mit Symbol und Namen in deiner Spielsprache; ein zweiter Klick zeigt wieder die Listen.
- Prüfung: Wenn kein Magier in einer Gruppe steht, dann ist "Arkane Intelligenz" rot mit "fehlt" und steht in der Zeile "Es fehlt"; ziehst du einen Magier in eine Gruppe, dann wird sie sofort weiß mit "1" und verschwindet aus "Es fehlt".
- Prüfung: Wenn ein Jäger eingeteilt ist, dann steht bei "Aura des Volltreffers" gelb "Talent" und seine Gruppe; steht ein Schamane in Gruppe 2, dann steht bei "Totem des Windzorns" "Gr. 2".
- Prüfung: Wenn du mit der Maus auf eine Zeile gehst, dann nennt der Tooltip die Klasse und die eingeteilten Spieler, die ihn bringen.
- Prüfung: Wenn noch niemand in einer Gruppe steht, aber Anmeldungen da sind, dann rechnet die Zeile "Es fehlt" mit allen und sagt "(alle Anmeldungen)".
- Notiz: Spec docs/specs/2026-11-17-raid-buffs-im-planer.md. Nur Forever; zählt, was die Klassen bringen können, liest keine echten Buffs (das tut der Raid-Check, F-098).

### F-207 Raid-Aufstellung: Ziel beim Ziehen sichtbar
- Version: 2.89.0
- Status: gebaut
- Prüfung: Wenn du unter Aufstellung im Planer einen Namen mit gedrückter Maustaste ziehst, dann hängt neben dem Mauszeiger ein Kästchen mit dem Namen, und der Platz unter dem Zeiger hat einen goldenen Rahmen; darunter steht, was beim Loslassen passiert ("Gruppe 3", "Tauschen mit <Name>", "Ersatz", "Nicht eingeteilt").
- Prüfung: Wenn du den Namen über eine Stelle ziehst, wo er nicht hin kann (oder auf sich selbst), dann ist kein Rahmen da und im Kästchen steht "Hier ablegen geht nicht"; nach dem Loslassen sind Rahmen und Kästchen weg.
- Prüfung: Wenn du mit der Spielerliste ("Spieler") einen Namen auf einen Platz ziehst, dann zeigt das Kästchen ihn genauso und er steht nach dem Loslassen dort.
- Notiz: Wunsch 2026-11-15 mit Bild ("das ich sehen wenn ich bei raidplaner wo hinziehe"). Beim Ziehen hält der gezogene Knopf die Maus, die Plätze leuchten darum nicht von selbst auf. Keine Nachricht, kein gespeicherter Schlüssel, keine Entscheidung nötig.

### F-162 Autor-Charakter: Aufstellung und Raid-Check ohne Offiziersrang
- Version: 2.73.1
- Status: gebaut
- Prüfung: Wenn du mit Vulo Vultrox einloggst (auch ohne Offiziersrang), dann stehen im Reiter Raid links "Aufstellung" und "Raid-Check", und unter Einstellungen gibt es "Raid-Aufstellung".
- Prüfung: Wenn du mit Vulo Vultrox unten links "Zur Raider-Ansicht" wählst, dann fehlen beide Seiten wieder.
- Notiz: DECISIONS D-92. Nur die eigenen Seiten: was andere Clients annehmen (Abgleich, Vergaben, Punkte), hängt weiter am Offiziersrang in der Gilde.

### F-194 Raid-Aufstellung: Spielerliste nach Klasse sortieren
- Version: 2.84.0
- Status: gebaut
- Prüfung: Wenn du unter Aufstellung im Planer mit der Spielerliste (Quelle "Gilde" oder "Raid") "nach Klasse" anhakst, dann stehen die Spieler nach Klasse zusammen (Klassen nach ihrem Namen, wie in "Alle Klassen"), innerhalb einer Klasse nach Namen, Spieler ohne bekannte Klasse am Ende; ohne Haken wieder nur nach Namen.
- Prüfung: Wenn "nach Klasse" an ist und du zusätzlich eine Klasse wählst, "nur online" umschaltest oder suchst, dann bleibt die Reihenfolge nach Klasse; nach /reload ist der Haken wieder aus.
- Notiz: Erweitert F-161 (dessen fünf Prüfungen voll sind). Kein gespeicherter Schlüssel, keine Nachricht, keine Entscheidung nötig: der Haken gilt wie "nur online" bis zum /reload.

### F-161 Raid-Aufstellung: Vorlagen, aus dem Raid, Spielerliste, Leeren, Export
- Version: 2.73.0
- Status: gebaut
- Prüfung: Wenn du als Offizier unter Aufstellung in einer Nacht ohne Liste "Planer" klickst, dann siehst du die leeren Gruppen und darunter die Spieler der Gilde; klickst du einen Namen an und dann einen freien Platz, steht der Spieler dort und im Raster grau mit der Gruppennummer.
- Prüfung: Wenn du "Vorlagen" klickst, oben links "Stamm" eintippst und "Speichern" klickst, dann steht "Stamm" mit Größe und Spielerzahl in der Liste, auch nach /reload; wählst du eine andere Nacht, die Zeile "Stamm" und "Laden", dann zeigt der Planer dieselben Gruppen.
- Prüfung: Wenn du "Mehr" > "Als Text exportieren" klickst, dann steht ein Block, der mit "#AMISIA-RAID 1 forever" beginnt; kopierst du ihn, wählst eine leere Nacht (oder leerst die Gruppen) und fügst ihn unter "Einfügen" ein, dann stehen alle wieder in ihren Gruppen.
- Prüfung: Wenn du "Mehr" > "Gruppen leeren" klickst und "Leeren" bestätigst, dann sind alle Gruppen frei, und im Planer (ohne "Spieler") stehen alle unter "Nicht eingeteilt"; mit "Mehr" > "Liste leeren" und "Leeren" ist danach die ganze Liste der Nacht leer, und der Chat sagt "Liste geleert: ... Namen entfernt.".
- Prüfung: Wenn du allein bist und "Mehr" klickst, dann ist "Aus dem Raid übernehmen" grau; im Planer mit "Spieler" und der Quelle "Raid" steht "Du bist in keinem Raid.".
- Notiz: Braucht: Raid: Wenn du in einem Raid "Mehr" > "Aus dem Raid übernehmen" klickst, dann steht jeder Raider im Planer in seiner Raidgruppe, und der Chat sagt "Aus dem Raid: N eingeteilt, ...".
- Notiz: Spec docs/specs/2026-11-10-aufstellung-vorlagen.md; DECISIONS D-91. Höchstens 12 Vorlagen. Nichts davon lädt ein oder verschiebt im Spiel; das tun weiter "Alle einladen" und "Gruppen sortieren" (F-084).

### F-160 Berufe: woher ein Reagenz kommt
- Version: 2.72.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Berufe in einem Rezept auf ein Reagenz klickst (z. B. Kupfererz), dann öffnet sich "Woher kommt Kupfererz?" mit den Sammelzonen ("Sammeln (Bergbau): Dun Morogh" …), und ein Klick auf eine Zone öffnet ihre Weltkarte.
- Prüfung: Wenn du auf ein Händler-Reagenz klickst (z. B. Grobes Garn) und im Menü auf "Händler: …", dann steht der Wegpunkt beim Händler; Händler mit Ort und Preis, der nächste zuerst.
- Prüfung: Wenn du auf ein hergestelltes Reagenz klickst (z. B. Leinenstoffballen) und auf "Herstellen: …", dann öffnet sich dieses Rezept.
- Prüfung: Wenn du in der Herstellliste oder in der Einkaufsliste der Route auf ein Material klickst, dann öffnet sich dasselbe Menü; die Quelle darunter sagt jetzt auch "sammeln: Kräuterkunde", "Drop" oder "Weltdrop".
- Notiz: D-90; Daten `PROFESSIONS.RS` aus AllTheThings. Etwa 120 Reagenzien (meist Raid-Drops) bleiben "Quelle unbekannt".

### F-159 Herstellliste mit Bank und Twinks, Herstellbar-Zahl
- Version: 2.72.0
- Status: gebaut
- Prüfung: Wenn du ein bekanntes Rezept ansiehst, für das die Taschen reichen, dann steht in der Rezeptliste "(n)" in Grün hinter dem Namen und im Kopf der Reagenzien "herstellbar: n" (mit "(m mit Bank)", wenn die Bank mehr hergibt).
- Prüfung: Wenn ein Twink (gleicher Realm, gleiche Fraktion, einmal eingeloggt) ein Reagenz hat und dir selbst etwas fehlt, dann steht bei dem Reagenz "4+6 / 10" in Orange, und der Tooltip nennt "Bei deinen Twinks:" mit Name und Anzahl (Bankanteil in Klammern).
- Prüfung: Wenn du die Herstellliste öffnest, dann steht unter jedem Material "Twinks: n", sofern ein Twink etwas davon hat, und hinter jedem bekannten Rezept "(n)", grün, wenn es für die gewünschte Anzahl reicht.
- Notiz: D-90. Twinks zählen ab ihrem nächsten Login alle Reagenzien, nicht nur die ihrer eigenen Berufe.

### F-158 Item-Anzeige verschieben und gestalten
- Version: 2.71.0
- Status: im Spiel geprüft (2026-11-09)
- Prüfung: Wenn du unter Einstellungen den Abschnitt "Item-Anzeige" öffnest und "Anzeige verschieben" klickst, dann erscheint die Anzeige mit dunklem Rahmen und Beispielzeilen; du ziehst sie mit der Maus woanders hin, klickst "Fertig", und neue Beute erscheint dort, auch nach /reload.
- Prüfung: Wenn du Schriftart (z. B. Morpheus), Umriss "Dick", Ausrichtung "Rechts" oder die Größe änderst und "Anzeige ausprobieren" klickst, dann sieht das Beispiel so aus.
- Prüfung: Wenn du Anzeigedauer 6 s und Bewegung "Sinkt nach unten" wählst, dann bleiben die Zeilen länger und sinken beim Ausblenden.
- Prüfung: Wenn du "Position zurücksetzen" klickst, dann steht die Anzeige wieder links über der Bildschirmmitte.
- Notiz: Wunsch des Nutzers 2026-11-09; D-89. Deine bisherigen Einstellungen (an/aus, Gold, Größe, Qualität) werden übernommen.

### F-157 Quellensymbol im Ausrüstungsplaner öffnet Boss oder Rezept
- Version: 2.70.0
- Status: im Spiel geprüft (2026-11-09)
- Prüfung: Wenn du im Ausrüstungsplaner bei einem Vorschlag aus einem Dungeon auf das Dungeon-Symbol rechts klickst, dann öffnet sich Dungeons mit diesem Dungeon (Teil Übersicht), links ist der Boss gewählt, der das Item fallen lässt, und rechts ist die Zeile des Items markiert.
- Prüfung: Wenn du bei einem Vorschlag aus einem Raid auf das Raid-Symbol klickst, dann öffnet sich die Seite Raids genauso beim Boss.
- Prüfung: Wenn du bei einem hergestellten Item auf das Berufssymbol klickst, dann öffnet sich Berufe mit dem Rezept, das das Item herstellt.
- Prüfung: Wenn du die Maus auf das Symbol hältst, dann nennt der Tooltip die Quelle und was ein Klick öffnet.
- Notiz: Wunsch des Nutzers 2026-11-08 mit einem Bildschirmfoto eines anderen Addons; D-88.

### F-156 Offiziersansicht nur für Offiziere
- Version: 2.69.0
- Status: im Spiel geprüft (2026-11-09)
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied ohne Offiziersrang /amisia öffnet, dann steht unten "Raider-Ansicht", im Menü der Statuszeile fehlt "Zur Offiziersansicht", unter Einstellungen, Oberfläche fehlt "Ansicht", und `/amisia ansicht offizier` meldet "Die Offiziersansicht haben nur Offiziere der Gilde."
- Prüfung: Wenn ein Offizier (Rang Offizier oder höher) /amisia öffnet, dann steht unten "Offiziersansicht", und das Menü wechselt zur Raider-Ansicht und zurück.
- Prüfung: Wenn du mit Vulo Vultrox einloggst, dann hast du die Offiziersansicht, auch ohne Offiziersrang.
- Notiz: Wunsch des Nutzers 2026-11-08; D-87. Die Rechte prüfte Amisia schon vorher am Rang, nur die Ansicht war frei wählbar.

### F-155 Berufslehrer lesen: echte Lernstufen
- Version: 2.68.0
- Status: gebaut
- Prüfung: Wenn du einen Bergbaulehrer ansprichst und danach auf der Seite Berufe, Bergbau "Zinn verhütten" öffnest, dann steht in Details "lernbar ab <Wert des Lehrers> (vom Lehrer)" und "Gelernt bei" nennt den Lehrer mit Ort und Wegpunkt.
- Prüfung: Wenn du einen Beruf öffnest, dessen Lehrer du noch nicht angesprochen hast, dann steht im Kopf "N Lernstufen geschätzt (?)" und in Details hinter der Lernstufe ein "?".
- Prüfung: Wenn du im Lehrerfenster Filter (z. B. nur verfügbare) eingestellt hast und den Lehrer erneut ansprichst, dann sind die Filter danach wie vorher.
- Prüfung: Wenn du `/amisia lehrer` eingibst, dann meldet der Chat "Lehrer: N gelesen, M Angebote (noch nicht in den Daten)".
- Notiz: Spec docs/specs/2026-11-08-lehrer-lesen.md, D-86. Nach dem Besuch: `build.py data` übernimmt die Lesungen in tools/trainer_archive.json.

### F-154 Dungeons und Raids: Bosse mit Porträt, Beute mit Symbolen
- Version: 2.76.1
- Status: gebaut
- Prüfung: Wenn du auf der Seite Dungeons einen Dungeon öffnest (Teil Übersicht), dann stehen links die Bosse untereinander, jeder mit rundem Porträt im Goldring (das Modell des Bosses, ohne Modell der Totenkopf des Spiels), "1. Name" und darunter grau "4 Items · 1 Upgrade"; rechts steht der gewählte Boss groß mit Porträt, Name und "Boss 1 von 6", darunter seine Beute: Symbol im Rahmen der Qualität, Name, Slot und Zuwachs, Dropchance und der Stern.
- Prüfung: Wenn du links auf einen anderen Boss klickst, dann zeigt die rechte Seite seine Beute; die Maus auf einem Boss zeigt ihn im Bild oben, Rechtsklick markiert ihn als getötet oder nicht.
- Prüfung: Wenn du auf den Stern einer Beutezeile klickst, dann kommt das Item auf die Wunschliste (der Stern leuchtet), ein zweiter Klick nimmt es wieder herunter; Strg-Klick auf die Zeile zeigt die Anprobe, Rechtsklick das Menü.
- Prüfung: Wenn du einen Raid auf der Seite Raids öffnest, dann sieht die Übersicht genauso aus.
- Prüfung: Wenn du (ab 2.76.1) Onyxia auf der Seite Raids oder einen Dungeon öffnest, dann zeigt der runde Rahmen jeder Bosszeile das Modell des Bosses und bleibt nicht schwarz, auch nach Schließen und erneutem Öffnen des Fensters; dasselbe gilt für die Porträts im Fenster "Lauf-Zeiten".
- Notiz: Wunsch des Nutzers 2026-11-08 mit einem Bildschirmfoto eines anderen Addons ("die inis sollen auch da die bosse mit ihren icons anzeigen und die items die sie dropen auch mit den icons"); D-85, ersetzt die aufklappbare Bossliste von F-144. Neue Textur `ui/boss_ring.tga`: nach dem Release WoW ganz neu starten.

### F-153 Berufe: Favoriten und Herstellliste
- Version: 2.66.0
- Status: gebaut
- Prüfung: Wenn du im Rezept oben rechts auf den Stern klickst und dann den Reiter "Favoriten" öffnest, dann steht das Rezept dort (auch aus anderen Berufen); ein zweiter Klick auf den Stern nimmt es wieder heraus.
- Prüfung: Wenn du im Rezept die Anzahl wählst und "+ Liste" klickst, dann zeigt der Reiter "Herstellliste" das Rezept mit der Anzahl und daneben alle Reagenzien mit hast/brauchst und dem nächsten Händler; "Entfernen" und "Liste leeren" nehmen sie wieder heraus.
- Notiz: D-82. Je Charakter gespeichert; Herstellen selbst geht nur im Berufsfenster des Spiels.

### F-152 Anzeige erhaltener Items beim Looten und bei Questbelohnungen
- Version: 2.86.0
- Status: gebaut
- Prüfung: Wenn du Amisia neu hast oder "Erhaltene Items anzeigen" nie umgestellt hast, dann erscheint beim Looten kein "+Name" und kein "+92" mit Münzen mehr: die Anzeige ist ab Werk aus (Einstellungen, Item-Anzeige).
- Prüfung: Wenn du dort "Erhaltene Items anzeigen" einschaltest und etwas lootest oder eine Quest mit Belohnung abgibst, dann steht kurz "+Name" mit dem Symbol des Items in seiner Qualitätsfarbe links über der Bildschirmmitte und blendet aus.
- Prüfung: Wenn du unter Einstellungen, Oberfläche "Erhaltene Items anzeigen" ausschaltest, dann erscheint nichts mehr; "Ab Qualität" blendet schlechtere Items aus; "Anzeige ausprobieren" zeigt ein Beispiel.
- Prüfung: Wenn du Gold lootest oder für eine Quest bekommst, dann steht kurz "+1g 2s 3c" mit Münzen in Gold-, Silber- und Kupferfarbe da; unter Einstellungen, Oberfläche schaltet "Erhaltenes Gold anzeigen" das ab und "Schriftgröße der Anzeige" macht Text und Symbol größer oder kleiner.
- Notiz: D-79. Ohne Spec: eine kleine Anzeige ohne Daten und Nachrichten (docs/specs/README).
- Prüfung: Wenn du beim Händler etwas kaufst oder verkaufst, Post abholst oder handelst, dann erscheint nichts.

### F-151 Berufe mit Übersicht und Berufsliste in der Leiste
- Version: 2.68.0
- Status: gebaut
- Prüfung: Wenn du im Reiter Berufe links auf "Übersicht" klickst (oder `/amisia berufe übersicht` eingibst), dann zeigt die Seite "Deine Berufe" mit Rang und bekannten Rezepten, "Alle Berufe" mit ihrer Rezeptzahl und "Weiteres" mit Lager und Händlergunst als Kacheln.
- Prüfung: Wenn du links unter "Übersicht" schaust, dann stehen dort die Berufe mit ihrem Symbol, darunter Lager und Händlergunst mit deiner Gunst als Zahl; die gezeigte Ansicht ist hervorgehoben.
- Prüfung: Wenn du auf eine Berufskachel oder links auf einen Beruf klickst, dann öffnet sich "Alle Rezepte": oben das Berufssymbol und "Schneiderei – Alle Rezepte", links die Rezepte mit Symbol, Farbbalken und Punkten, rechts die Kästen Details, Reagenzien und Gildenmitglieder; der Trichter neben der Suche öffnet die Filter.
- Prüfung: Wenn du den Reiter Berufe zum ersten Mal nach einem /reload öffnest, dann steht die Übersicht da, mit vier Kacheln je Zeile und unten "Nächste Lehrer" (je Beruf ein Lehrer deiner Fraktion mit Zone und Kartenknopf, der den Wegpunkt setzt).
- Notiz: Spec docs/specs/2026-11-08-hub-reiter.md; D-78 mit Nachtrag (Start, vier Spalten, Lehrer aus AllTheThings).
- Prüfung: Wenn du links "Lager" oder oben "Händlergunst" wählst und ein Eintrag anklickst, dann steht er rechts in denselben Kästen wie ein Rezept (Details, Reagenzien mit hast/brauchst, Gildenmitglieder, Stern und "+ Liste"); ein Lagerobjekt nennt in Details zuerst Plätze, was es ersetzt und seine Beschreibung.

### F-150 Talente mit Klassen und Plänen in der Leiste
- Version: 2.64.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Talente öffnest, dann stehen links die neun Klassen mit Wappen (deine gewählt), darunter "Plan 1: Primär"/"Plan 2: Sekundär" und "Eigene laden", "Plan leeren", "Build importieren", "Build exportieren" mit Symbol.
- Prüfung: Wenn du rechts schaust, dann steht oben "Stufe: 60 · Verfügbar: 51 · Verteilt: 0 · Übrig: 51" über die Breite verteilt, darunter die drei Bäume in goldbraunem Rahmen auf dem Bild der Klasse, unten rechts "Linksklick + · Rechtsklick -".
- Prüfung: Wenn du links eine andere Klasse oder Plan 2 klickst, dann zeigt die Seite deren Plan und die Leiste wählt sie.
- Prüfung: Wenn du "Build exportieren" klickst, dann ist der Code im Feld markiert und Strg+C kopiert ihn; "Build importieren" leert das Feld, ein eingefügter Code oder Link mit Enter wird übernommen.
- Prüfung: Wenn du das Hauptfenster breiter oder höher ziehst, dann werden die Bäume breiter bzw. höher; der Talentrechner (Leistenzeile) hat weiter Klasse, Plan-Reiter und Knöpfe.
- Notiz: Spec docs/specs/2026-11-08-hub-reiter.md; D-76.

### F-149 Ausrüstungsplaner: Modell mit Plätzen, Vorschläge je Platz, Sets in der Leiste
- Version: 2.66.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Ausrüstung öffnest, dann siehst du zuerst den Ausrüstungsplaner: links dein Modell auf dem Bild der Anprobe (beim breiteren Fenster breiter) mit acht Plätzen links (mit Hemd und Wappenrock), acht rechts und den Waffen darunter, oben dein Name, deine Stufe und die Spezialisierung zum Wählen.
- Prüfung: Wenn du einen Platz anklickst, dann zeigt die Liste rechts seine Vorschläge mit Symbol, Name in Qualitätsfarbe (Questbelohnung mit gelbem "!"), "Stufe 25 · Dungeon - Boss", "Stufe 32 · Schneiderei 150" oder "Quest: Titel", Zuwachs in Prozent ("neu" ohne angelegtes Item), Quellsymbol (Beruf: sein Symbol) und grauem Stern; "Quellen" schaltet Quellen ab; "Alle" oder andere Stufen zeigen die Items dieses Bereichs, "Alle Items suchen ..." findet Items nach Namen. Ein epischer Weltdrop (als Schattenpriester ab Stufe 57 in der Haupthand "Hand von Edgar dem Seltsamen") steht dort mit orangem "Weltdrop" hinter dem Namen und im Tooltip "Epischer Weltdrop: ..."; dein Ziel am Modell bleibt ein gezielt erreichbares Item; "Optionen" > "Epische Weltdrops vorschlagen" schaltet das aus.
- Prüfung: Wenn du eine Zeile mit gedrückter Alt-Taste anklickst (seit F-408), dann wird sie deine Wahl für den Platz und steht am Modell; ein zweiter Alt-Klick hebt sie auf, "Zurücksetzen" fragt erst und nimmt dann alle deine Wahlen weg; der Stern wird beim Klick gold und das Item steht unter "Wunschliste".
- Prüfung: Wenn du "Ziele" wählst, dann stehen "N/17 Ziele", der Balken, die Filter und deine Plätze nach Abschnitt; ein Klick auf einen Platz zeigt seine Vorschläge, oben "Deine Wahl" mit X und "Übernehmen". Unter dem Modell wechseln "Ziele | Angelegt | Wunsch" (Wunsch: je Platz dein wichtigster Wunsch, angelegt grün umrandet, in der Tasche mit gelbem Punkt; ohne Wunsch das Angelegte; rechts öffnet sich die Wunschliste nach Quelle, z. B. "Stratholme · 2 Wünsche" vor "Lederverarbeitung · 1 Wunsch", Erhaltene unter "Schon da"), die Wertung zeigt im Tooltip das Beste und die Wertänderungen; das Quadrat neben einem Platz listet die Verzauberungen.
- Prüfung: Wenn du links unter den Seiten auf "Dungeon-Sets" (oder Raid-, PvP-, Handwerks-, Welt-Sets, Ruf) klickst, dann stehen rechts die Sets dieser Art; ein Klick öffnet ein Set, der Reiter "Vorschläge" führt zurück.
- Notiz: Spec docs/specs/2026-11-08-hub-reiter.md; D-77. Im Spiel prüfen: der Hintergrund der Anprobe deiner Rasse und das Warnzeichen. Seit 2026-11-20 epische Weltdrops in den Vorschlägen (`bis.epicWorld`, D-59 Nachtrag).

### F-148 Dungeons & Raids als Tabelle mit Stufenbereichen
- Version: 2.63.0
- Status: gebaut
- Prüfung: Wenn du "Dungeons" öffnest, dann siehst du eine Tabelle mit Dungeon, Stufe, Gebiet, Zone, Schlüssel, Quests und Aktionen, gruppiert nach Stufenbereichen; ein Klick auf einen Spaltenkopf sortiert.
- Prüfung: Wenn du links auf einen Stufenbereich klickst, dann springt die Tabelle dorthin.
- Prüfung: Wenn du auf das Kartensymbol einer Zeile klickst, dann wird ein Wegpunkt zum Eingang gesetzt; das Wappen zeigt Allianz, Horde oder umkämpft.
- Notiz: Spec docs/specs/2026-11-08-hub-reiter.md, Schritt 2; D-74. Ersetzt die Kacheln von F-143.

### F-147 Hub: Bildkopf, Reiter oben, Leiste je Reiter, Fußzeile
- Version: 2.68.0
- Status: gebaut
- Prüfung: Wenn du /amisia öffnest, dann hat das Fenster den Rahmen der Spielfenster mit Titel "Amisia", rotem X und rotem Minimieren-Knopf; darunter stehen das Logo, "Amisia" und ein Streifen eines Ladebilds, rechts Suchfeld und Feedback, darunter die Reiter Ausrüstung, Dungeons & Raids, Berufe, Talente, Raid, Gilde und das Zahnrad.
- Prüfung: Wenn du einen Reiter klickst, dann zeigt die linke Leiste oben dessen Symbol und Namen und nur seine Seiten, und seine zuletzt gewählte Seite öffnet sich.
- Prüfung: Wenn du unten links auf den Aufnahmezustand klickst, dann öffnet sich das Menü mit Aufnahme und Ansicht; rechts unten stehen Ansicht und Version.
- Notiz: Spec docs/specs/2026-11-08-hub-reiter.md, Schritt 1; D-73. Ersetzt die Leiste mit allen Gruppen von F-145.

### F-146 Dungeon- und Raid-Journal nach dem Vorbild: Filter, Reiter, Lauf, Karte
- Version: 2.133.4
- Status: gebaut
- Prüfung: Wenn du eine Instanz betrittst, dann öffnet die Seite Dungeons bzw. Raids deren Detailseite, und ein Boss-Kill setzt den Haken und zählt "x/y Bosse" hoch.
- Prüfung: Wenn du auf der Startseite suchst oder Passend/Quests wählst, dann bleiben nur passende Zeilen.
- Prüfung: Wenn ein Teil aus deiner Wunschliste fällt, dann kommt eine Meldung mit Ton.
- Prüfung: Wenn der Client eine Karte für die Instanz hat, dann zeigt der Reiter Karte sie mit Ebenen und Zoom.
- Prüfung: Wenn du in Ragefireabgrund stehst und dort unter Dungeons & Raids den Reiter Karte öffnest, dann steht, solange "Position" aus ist (F-290), unter der Karte "Das Spiel zeigt deine Position hier nicht." statt des Mausrad-Hinweises (die Kartensperre des Spiels seit dem 2026-12-05, D-210); die Karte eines anderen Dungeons zeigt den Mausrad-Hinweis.
- Notiz: Spec docs/specs/2026-11-07-hauptfenster-journal.md, Schritte 3 bis 5.

### F-145 Hauptfenster nach dem Vorbild: Kopf mit Logo, Symbolzeilen, Breite, Minimieren
- Version: 2.63.0
- Status: gebaut
- Prüfung: Wenn du am Griff unten rechts ziehst, dann ändern sich Breite und Höhe; nach einem /reload bleibt die Größe, und Listenseiten nutzen die Breite.
- Prüfung: Wenn du auf Minimieren klickst, dann bleibt nur eine kleine Leiste; ein Klick darauf öffnet das Fenster an derselben Stelle wieder.
- Notiz: Spec docs/specs/2026-11-07-hauptfenster-journal.md, Schritte 1 und 2. Die Leiste mit allen Gruppen (Schritt 1) ersetzt F-147 schon in derselben Version.

### F-144 Aufklappbare Bosszeilen mit Beutesymbolen
- Version: 2.62.0
- Status: gebaut
- Prüfung: Wenn du auf der Detailseite eines Dungeons (Teil Bosse) oder eines Raids bist, dann ist jeder Boss eine Zeile mit dem Plus oder Minus des Questlogs vor dem Namen; Bosse mit einem Upgrade für dich sind aufgeklappt (ihre Items darunter wie bisher), die anderen zugeklappt mit bis zu sechs kleinen Itemsymbolen im Rahmen ihrer Qualität rechts in der Zeile und "+N", wenn es mehr sind.
- Prüfung: Wenn du auf einen Boss oder eines seiner Symbole klickst, dann klappt er auf oder zu; die Maus auf einem Symbol zeigt den Tooltip des Items, Strg-Klick darauf die Anprobe, Shift-Klick den Link im Chat und Rechtsklick das Menü wie in der Itemzeile; das Bild oben zeigt dabei den Boss.
- Prüfung: Wenn du rechts neben Bosse/Quests (Raids: links von Wegpunkt) auf "Alle aufklappen" klickst, dann klappen alle Bosse auf und der Link heißt "Alle zuklappen"; im Teil Quests und im Questjournal fehlt der Link.
- Prüfung: Wenn du einen anderen Dungeon öffnest und zurückkommst oder das Fenster höher ziehst, dann bleibt jeder Boss so auf- oder zugeklappt, wie du ihn gelassen hast; nach einem /reload gilt wieder die Vorgabe.
- Notiz: Schritt 4 von 4 der UI-Überholung (Nutzer 2026-11-07: "mach die nächsten schritte"); D-69. Ohne Spec: nur Aussehen und Ablauf der Bossliste (docs/specs/README). Der Zustand liegt nur im Speicher, je Seite und Dungeon (Raid).
- Notiz: Die Übersicht hat seit F-154 (D-85) zwei Spalten statt der aufklappbaren Liste; die Prüfungen hier gelten nicht mehr.

### F-143 Startseite mit Kacheln und Detailseite: Dungeons und Raids
- Version: 2.62.0
- Status: gebaut
- Prüfung: Wenn du zum ersten Mal in der Sitzung die Seite Dungeons öffnest, dann siehst du unter dem nächsten Dungeon alle Dungeons als Kacheln, drei nebeneinander: oben ihr Bild mit dem Namen in Gold, darunter Level und Passung und "N Upgrades · +X je Lauf · Wert V"; der empfohlene trägt rechts oben ein grünes "Empfohlen", zu hohe oder zu leichte sind grau.
- Prüfung: Wenn du auf eine Kachel klickst, dann steht oben links "< Alle Dungeons" vor der Spezialisierung, direkt darunter das Bild des Dungeons mit "Lauf planen" und "Alle auf Karte", darunter Bosse/Quests mit Wegpunkt und die Liste bis zum unteren Rand; "< Alle Dungeons" bringt dich zu den Kacheln zurück.
- Prüfung: Wenn du einen Dungeon über die Suche oder seinen Eingang auf der Weltkarte öffnest, dann landest du direkt auf seiner Detailseite; ein Raid ebenso auf der Seite Raids, deren Kacheln Größe, Passung und deine Raid-ID zeigen.
- Prüfung: Wenn du das Fenster am Griff höher ziehst, dann zeigt die Startseite mehr Reihen Kacheln.
- Notiz: Schritt 3 von 4 der UI-Überholung (Nutzer 2026-11-07: "mach die nächsten schritte"); D-69. Ohne Spec: nur Aussehen und Ablauf der zwei Seiten (docs/specs/README). Die Ansicht (Start oder Detail) merkt sich Amisia nur bis zum /reload.
- Notiz: Die Kacheln ersetzt in 2.63.0 die Tabelle von F-148 (D-74); die Detailseite bleibt.

### F-142 Seitenkopf: Name, eine Zeile und goldene Linie über jeder Seite
- Version: 2.62.0
- Status: gebaut
- Prüfung: Wenn du eine Seite öffnest, dann steht über ihr groß und gold ihr Name, darunter grau eine Zeile, wozu sie da ist, und darunter eine dünne goldene Linie, die zu den Rändern hin ausläuft.
- Prüfung: Wenn du auf Karte oder Quests bist, dann sitzen das "i" und das Zahnrad rechts in diesem Seitenkopf, nicht mehr oben im Fensterkopf.
- Notiz: Schritt 2 von 4 der UI-Überholung (Nutzer 2026-11-07: "mach die nächsten schritte"); D-69. Ohne Spec: nur Aussehen und Layout (docs/specs/README). Das Fenster ist dafür 38 px höher (598), die Seite bleibt 602 x 478.

### F-141 Eine Seitenleiste: Gruppen wie im Auktionshaus, Seitenfenster darin, Höhe ziehbar
- Version: 2.62.0
- Status: gebaut
- Prüfung: Wenn du das Fenster öffnest, dann hängen keine Reiter mehr unter dem Fenster und keine Seitenreiter rechts daneben, und links stehen die Gruppen Raid, Charakter, Welt, Gilde und Amisia als Balken mit Plus oder Minus.
- Prüfung: Wenn du auf eine zugeklappte Gruppe klickst, dann klappt die vorher offene zu und die zuletzt gewählte Seite der neuen Gruppe öffnet sich; ein Klick auf die offene Gruppe klappt sie zu und die Seite bleibt.
- Prüfung: Wenn du unter Charakter auf "Ausrüstungstabelle" klickst, dann öffnet sich das Fenster, die Zeile ist weiß, solange es offen ist, und ein zweiter Klick schließt es.
- Prüfung: Wenn du das Fenster am Griff unten rechts höher ziehst und `/reload` machst, dann hat es dieselbe Höhe und lange Listen (Dungeons, Quests, Mitglieder) reichen bis zum unteren Rand.
- Prüfung: Wenn du in die Suche "dead" tippst und einen Treffer anklickst, dann klappt dessen Gruppe auf und die Seite ist darin gewählt.
- Notiz: Spec `docs/specs/2026-11-07-seitenleiste.md`, Schritt 1 von 4 der UI-Überholung; Wunsch des Nutzers 2026-11-07 ("ich brauche eine ui overhall ... im WoW Forever classic style", dann "Passt").

### F-140 Aufgeräumte Oberfläche: Fensterkopf, Hilfe, Textreiter, ein roter Knopf je Ansicht
- Version: 2.61.0
- Status: gebaut
- Prüfung: Wenn du das Fenster öffnest, dann stehen oben keine roten Knöpfe mehr: in der Mitte der Raid-Status mit einem kleinen Pfeil (ein Klick: Menü mit "Aufnahme pausieren" und "Zur Offiziersansicht"), rechts das Zahnrad (nur auf Seiten mit Einstellungen) und das "i" der Hilfe.
- Prüfung: Wenn du auf Karte, Quests, Berufe oder Dungeons mit der Maus über das "i" oben rechts fährst, dann stehen dort die Erklärungen, die vorher grau unten standen, und die Liste reicht bis an den unteren Rand.
- Prüfung: Wenn du auf Ausrüstung, Dungeons, Berufe oder Aufstellung die Ansichten wechselst (Ziele/Hier/Wunschliste, Bosse/Quests, Rezepte/Route, Abgleich/Planer/Einladen), dann sind das goldene Wörter, das gewählte weiß und unterstrichen, und Filter wie "Quests" oder "Lernbar" haben ein kleines Häkchenfeld.
- Prüfung: Wenn du über eine Zeile auf Karte, Quests, Ausrüstung (Hier), im Lauf-Planer oder in "Einladen" fährst, dann erscheint ihr Knopf ("Karte", "Wegpunkt", "Wunsch", "Einladen"); ohne Maus ist die Liste reiner Text.
- Prüfung: Wenn du die Übersicht ansiehst, dann hat keine Karte einen roten Knopf; ein Klick irgendwo auf eine Karte öffnet ihre Seite, und unter Einstellungen sind Auswahlen wie "Ansagekanal" Dropdowns.
- Notiz: Schritt 3 räumte auch die Seitenfenster auf (Ausrüstungstabelle, Ziele, Anmeldung, Raid-Kalender, Soft-Reserve-Import, Einrichtung, Offiziers-Würfelfenster, Vergabe-Dialog); prüfen beim nächsten Raid: "Vergeben" steht beim Gewinner immer, bei den anderen unter der Maus.
- Notiz: Wunsch des Nutzers 2026-11-06 ("finde das ganze ui zu unübersichtlich keine klare linie und so ist so voll nicht aufgeräumt", dann "Ja, Schritt 1", dann "Erst Schritt 2"); D-67. Schritt 3 auf "Erst Schritt 3". Rote Knöpfe und Chips auf den Seitenbildern: 1471 vorher, 280 nach Schritt 2, 147 nach Schritt 3 (`ui_layout.py red`, seit Schritt 3 mit den Seitenfenstern: 200 auf 273 Bildern).

### F-126 Raid-Teil auf TBC Anniversary und Classic Era
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du dich auf TBC Anniversary oder Classic Era einloggst, dann lädt Amisia ohne "veraltet", und unten stehen nur Raid, Gilde, Kalender, Amisia, alle innerhalb der Fensterbreite.
- Prüfung: Wenn du dort Einstellungen, Raid, Aufnahme öffnest, dann stehen "20:00" und das Feld "60" mit sichtbaren Pfeilen bündig untereinander, und das rote X steht direkt rechts neben dem Häkchen.
- Prüfung: Wenn du auf TBC/Era mit der Maus über ein soft-reserviertes Item fährst, dann steht die SR-Zeile im Tooltip.
- Prüfung: Wenn du auf Forever das Fenster öffnest, dann sieht alles aus wie vorher, nur das rote X steht neben seinem Feld.
- Prüfung: Wenn du auf TBC Anniversary oder Classic Era als Lootleitung eine Würfelrunde ansagst, dann steht die Ansage im Raidchat.
- Notiz: Spec `docs/specs/2026-10-25-raid-auf-tbc-und-era.md` (freigegeben 2026-10-25). Auf TBC/Era aus: Export, Handel-Helfer, Raid-Check-Buffs.

### F-001 Hauptfenster im Forever-Stil
- Version: 2.27.0
- Status: gebaut
- Prüfung: Wenn du `/amisia` eingibst, dann öffnet sich das Amisia-Fenster mit Porträt oben links, goldenem Titel und rotem Schließen-X, links oben das Suchfeld und darunter die Seiten des gewählten Reiters, unten am Fenster die Reiter Raid, Ausrüstung, Gilde, Kalender und Amisia.
- Prüfung: Wenn du eine Seite in der Liste anklickst, dann wechselt das Fenster auf sie; Escape schließt das Fenster.
- Prüfung: Wenn du unter Einstellungen, Oberfläche die Fenstergröße (%) verschiebst, dann ändert sich die Größe sofort, und "Fensterposition zurücksetzen" holt es in die Mitte.
- Prüfung: Wenn du die Reiter rechts am Fenster ansiehst (Ausrüstungstabelle, in der Offiziersansicht auch Rolls und Soft-Reserve-Import), dann sitzen die Symbole mit etwas Rand im Reiter, und die Würfel der Rolls sind scharf.
- Notiz: 2026-10-08 im Spiel: Symbole füllten den Reiter ganz aus, die Würfel (UI-GroupLoot-Dice-Up, 32 px) waren verpixelt; 2.13.3 zieht die Symbole 4 px ein und nimmt INV_Misc_Dice_01.
- Notiz: 2.27.0: die aufklappbaren Abschnitte der Seitenliste sind durch die Reiter unten ersetzt (F-094, D-45); das Suchfeld ist F-095, die Kalender-Seite F-096.
- Notiz: 2.29.0: die Seitenliste sieht aus wie die Kategorienliste des Auktionshauses (D-06): dunkle Balken mit Bronzerand, goldene Namen, die gewählte Seite mit hellem Goldrand, keine Symbole. Prüfung: Wenn du `/amisia` öffnest, dann ist jede Seite links ein solcher Balken; unter der Maus leuchtet er und der Name wird weiß; in der Offiziersansicht mit Expertenmodus passen alle Seiten von "Raid" ohne kleinere Zeilen.

### F-094 Reiter unten am Hauptfenster
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du `/amisia` öffnest, dann hängen unten am Fenster die Reiter "Raid", "Ausrüstung", "Gilde", "Kalender" und "Amisia" im Stil der Reiter unter dem Charakterfenster; der gewählte ist hell, und links stehen nur seine Seiten (bei "Raid" Übersicht, Raid-Log, Vergaben, Statistik, Soft-Reserves; in der Offiziersansicht auch Rolls, Punkte, Raid-Archiv und Export).
- Prüfung: Wenn du auf "Ausrüstung" klickst, dort "Karte" wählst, auf "Raid" und wieder auf "Ausrüstung" klickst, dann öffnet sich wieder "Karte"; nach `/reload` öffnet `/amisia` den Reiter "Ausrüstung" mit "Karte". Fällt eine Seite durch einen Wechsel der Ansicht auf die Übersicht zurück, bleibt die gemerkte Seite des Reiters.
- Prüfung: Wenn du `/amisia einstellungen` eingibst, dann ist der Reiter "Amisia" gewählt und links stehen Einstellungen und "Über und Befehle"; `/amisia statistik` wählt "Raid".
- Prüfung: Wenn du die Ansicht auf "Raider" stellst, dann fehlen unter "Raid" die Seiten Raid-Archiv und Export; die Reiter passen auch auf einem englischen Client nebeneinander ("Raid", "Gear", "Guild", "Calendar", "Amisia").
- Prüfung: Wenn du als Offizier den Reiter Raid öffnest, dann stehen die Seiten in der Reihenfolge eines Raidabends: Übersicht, Aufstellung, Soft-Reserves, Raid-Check, Rolls, Vergaben, Raid-Log, Punkte, Statistik, Raid-Archiv, Export.
- Notiz: Spec docs/specs/2026-10-11-fenster-reiter-kalender.md; DECISIONS D-45. Die Reiter sind die Vorlage des Spiels (`PanelTabButtonTemplate`); ein Reiter ohne sichtbare Seite fehlt. Gemerkt in `settings.window.tab` und `pages`.
- Notiz: 2.29.0: die Seiten links unter den Reitern stehen als Balken der Kategorienliste des Auktionshauses (21 px, ohne Symbole); in der Suche ist eine Gruppe ein Balken, ihre Treffer eingerückte Unterbalken (D-06, Nachtrag D-45).
- Notiz: 2.57.0: Reiter Raid in der Reihenfolge einer Raidnacht (davor, währenddessen, danach); die Offiziersseite "Raids" heißt "Raid-Archiv", Export steht daneben im Reiter Raid (Nachtrag D-45).

### F-095 Suchfeld oben links im Hauptfenster
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du oben links ins Suchfeld "experten" tippst, dann wird die Seitenliste zur Ergebnisliste mit der Leiste "Einstellungen 1" und dem Eintrag "Expertenmodus"; ein Klick öffnet die Einstellungen mit "Expertenmodus" im Suchfeld der Seite, und das Suchfeld oben links ist wieder leer.
- Prüfung: Wenn du "ra" tippst, dann stehen unter "Seiten" die passenden Seiten (in der Offiziersansicht "Raid-Archiv" und "Raid-Log"), unter "Einstellungen" höchstens 8 Einträge und in der Offiziersansicht unter "Spieler" Namen aus deinen Raids; ein Klick auf einen Spieler öffnet die Statistik mit ihm unter der Liste.
- Prüfung: Wenn du den Namen eines Items tippst, das in deinen Raids fiel (mindestens drei Buchstaben), dann steht es unter "Items"; die Maus darauf zeigt seinen Tooltip, ein Klick setzt den Link in die Chatzeile.
- Prüfung: Wenn du nur einen Buchstaben tippst, dann bleibt die Seitenliste; bei "qqqxx" steht "Nichts gefunden."; Escape oder das X im Feld leeren es und die Seitenliste kommt zurück. Ein Klick auf einen Reiter (auch den gewählten) leert es ebenso und zeigt die Seiten dieses Reiters.
- Prüfung: Wenn du im Suchfeld "dkp" tippst, dann findet die Suche die Seite Punkte; bei "version" steht auch die Gruppe "Befehle", und ein Klick schreibt den Befehl in die Chatzeile. Seit 2.114.0: "vancleef" zeigt unter "Bosse" Edwin VanCleef (ein Klick öffnet die Todesminen bei ihm), "ausrustung" (ohne ü) findet die Seite Ausrüstung, "schmied" unter "Berufe" die Schmiedekunst, und Enter öffnet den ersten Treffer.
- Notiz: DECISIONS D-45. Items nur mit Namen, die der Client schon kennt (keine Frage an den Server); die Spielersuche gibt es nur in der Offiziersansicht (D-36).
- Notiz: 2.57.0: Stichwörter auf Deutsch und Englisch ("dkp" findet Punkte, "wegpunkt" die Karte), Gruppe "Befehle" (ab 3 Zeichen, ein Klick schreibt den Befehl in die Chatzeile), Tooltip am Suchfeld, Treffer behalten beim Auffrischen ihre Scrollstelle.
- Notiz: 2026-11-28 geprüft und erweitert: Umlaute und Groß-/Kleinschreibung egal ("ausrustung" findet "Ausrüstung"), neue Gruppen Berufe, Bosse und Quests, deutsche Itemnamen der Ausrüstungsdaten auch für Items, die der Client noch nicht kennt, Stichwörter für Ausrüstungsplaner, Aufrufe, Werkzeuge und Amisia-Versionen, Enter öffnet den ersten Treffer.

### F-002 Einheitliches Seitengerüst
- Version: 2.12.0
- Status: gebaut
- Prüfung: Wenn du jede Seite der Seitenliste einmal öffnest, dann haben alle denselben Aufbau (Kopfzeile, Filter, Liste, Fußzeile), und kein Text oder Knopf ragt über den Rand oder ist abgeschnitten.
- Prüfung: Wenn eine Seite nichts zu zeigen hat (z. B. Statistik ohne Raid: "Noch kein Raid aufgezeichnet"), dann steht ein Leerzustand mit Erklärung in der Mitte statt einer leeren Liste.
- Notiz: Seit 2.27.0 stehen die Seiten unter ihren Reitern (F-094); "jede Seite der Seitenliste" heißt: jeden Reiter durchklicken. Die Kalender-Seite (F-096) ist mit demselben Gerüst gebaut.

### F-003 Übersicht mit Karten
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du die Seite Übersicht öffnest, dann stehen dort Karten (Raid, Soft-Reserves, Ausrüstung, Vergaben) mit dem Knopf "Öffnen", oder "Noch nichts zu zeigen", solange es nichts gibt.
- Prüfung: Wenn du bei der Karte Ausrüstung auf "Öffnen" klickst, dann öffnet sich die Seite Ausrüstung bei Ziele.
- Prüfung: Wenn du im Hauptfenster oben links auf das Porträt klickst, dann öffnet sich die Übersicht.

### F-004 Minimap-Button und Schnellmenü
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du mit der Maus über den runden Amisia-Button an der Minimap fährst, dann zeigt der Tooltip "Linksklick: Amisia-Fenster" und "Rechtsklick: Schnellmenü".
- Prüfung: Wenn du ihn rechts anklickst, dann öffnet sich das Schnellmenü mit den Reitern des Hauptfensters ("Raid ...", "Ausrüstung ..." usw.), "Einstellungen" und dem Schalter für die Aufnahme; ein Klick auf einen Reiter zeigt seine Seiten im selben Menü, mit "Zurück", und jede Seite öffnet sich.
- Prüfung: Wenn du `/amisia minimap` eingibst, dann verschwindet der Button; noch einmal holt ihn zurück.
- Notiz: 2.57.0: das Schnellmenü folgt den Reitern des Fensters; ein Reiter zeigt seine Seiten im selben Menü, mit "Zurück".

### F-005 Einstellungen und Ansichten
- Version: 2.13.3
- Status: gebaut
- Prüfung: Wenn du `/amisia einstellungen` eingibst, dann öffnet sich die Seite Einstellungen mit ihren Abschnitten (Aufnahme, Oberfläche und weitere), jede Einstellung mit Tooltip und "Zurücksetzen".
- Prüfung: Wenn du unter Oberfläche die Ansicht auf "Offizier" stellst, dann erscheinen die Offiziersseiten (Raids, Rolls, Export); auf "Raider" verschwinden sie wieder.
- Prüfung: Wenn du "Expertenmodus" einschaltest, dann erscheint die Seite Werkzeuge mit dem Abschnitt Werkzeuge in den Einstellungen.
- Prüfung: Wenn du ganz unten bei Ansicht oder Expertenmodus klickst und dadurch Abschnitte dazukommen oder wegfallen, dann bleibt die angeklickte Zeile an derselben Stelle im Fenster (die Liste springt nicht).
- Notiz: 2026-10-08 im Spiel: die Ansicht war schwer zu finden (Oberfläche ganz unten), und ein Klick auf "Offizier" ließ die Liste springen; behoben in 2.13.2. Danach sprang sie noch beim Klick auf "Automatisch" (Abschnitte kamen dazu; die Bildlaufleiste des Clients behielt den alten Anteil); 2.13.3 setzt die Zeile auch beim Wechsel des Bildlaufbereichs zurück.

### F-006 Befehle und Seite "Über und Befehle"
- Version: 2.1.0
- Status: gebaut
- Prüfung: Wenn du `/amisia hilfe` eingibst, dann listet der Chat alle Befehle mit kurzer Beschreibung; ein unbekanntes Wort meldet "Unbekannter Befehl" und zeigt die Liste.
- Prüfung: Wenn du die Seite "Über und Befehle" öffnest, dann stehen dort Version, Befehle und die Knöpfe "Selbsttest", "Raid fragen" und "Gilde fragen".

### F-007 Englisch für nicht-deutsche Clients
- Version: 2.9.0
- Status: gebaut
- Prüfung: Wenn du den Client auf Englisch stellst und Amisia öffnest, dann sind alle Seiten, Tooltips und Chatmeldungen englisch, ohne Lücken oder deutsche Reste.
- Prüfung: Wenn du im englischen Client `/amisia help` eingibst, dann zeigt die Liste die englischen Befehle (`/amisia settings`, `/amisia selftest` ...), und die deutschen funktionieren weiter.

### F-008 Selbsttest
- Version: 2.3.1
- Status: im Spiel geprüft (2026-10-07)
- Prüfung: Wenn du `/amisia selbsttest` eingibst, dann öffnet sich das Fenster "Amisia-Selbsttest" mit einem Bericht zum Kopieren, der mit "Amisia-Selbsttest <Version> | Client ..." und "Ergebnis: N OK, N FEHLT, N FEHLER, N WERT" beginnt.
- Prüfung: Wenn du `/amisia selbsttest kurz` eingibst, dann meldet der Chat nur "Selbsttest: keine Probleme ..." oder die Zahl der Probleme.
- Notiz: Berichte des Nutzers 2026-10-06 (2.4.0 und 2.4.6, mehrere Klassen) und 2026-10-07 (2.9.1, 37 OK, 0 FEHLER; Berufe, Talente 50/50 Knoten, Dungeon-Bilder 24/24).

### F-009 Werte messen (AMISIA-WERTE)
- Version: 2.4.6
- Status: im Spiel geprüft (2026-10-06)
- Prüfung: Wenn du `/amisia selbsttest` eingibst, dann steht oben im Bericht eine Zeile "AMISIA-WERTE 1 <KLASSE> <Stufe> ..." mit Stärke, Beweglichkeit, Krit und Angriffskraft deines Charakters.
- Prüfung: Wenn du ein Teil ausziehst und den Selbsttest wiederholst, dann ändern sich die Werte der Zeile entsprechend.
- Notiz: 2026-10-06 sieben Berichte mit AMISIA-WERTE (Schamane, Paladin, Jäger, Priester, Krieger) geschickt; daraus `tools/bis_measured.json`.

### F-010 Namen mit Forever-Nachnamen
- Version: 1.4.0
- Status: gebaut
- Prüfung: Wenn du `/amisia namen` eingibst, dann zeigt der Chat "Du: UnitName = ..." mit dem Namen, wie Amisia ihn liest, und in einer Gruppe dieselbe Zeile für jedes Mitglied.
- Prüfung: Wenn ein Charakter einen Nachnamen trägt, dann steht er in Listen und im Export mit vollem Namen, nicht abgeschnitten.

### F-011 Fenster bleibt bei offener Weltkarte
- Version: 2.9.4
- Status: im Spiel geprüft (2026-10-07)
- Prüfung: Wenn du auf der Seite Karte "Weltkarte öffnen" klickst, dann bleibt das Amisia-Fenster offen und liegt unter der Karte.
- Prüfung: Wenn du die Weltkarte wieder schließt, dann ist das Amisia-Fenster wieder ganz vorn.
- Notiz: Nutzer 2026-10-07 auf die Frage "Bleibt das Fenster beim Öffnen der Weltkarte offen?" (Punkt 2): "2. ist ok".

### F-012 Versionsprüfung in Raid und Gilde
- Version: 2.1.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du `/amisia version` eingibst, dann listet der Chat "Amisia-Versionen:" mit jedem Amisia-Nutzer in Raid und Gilde und seiner Version.
- Prüfung: Wenn ein Gildenmitglied eine neuere Version hat, dann meldet Amisia einmal "Es gibt eine neuere Version (...)".
- Prüfung: Wenn du auf "Über und Befehle" "Gilde fragen" klickst, dann füllt sich die Liste mit den Gildenmitgliedern, die Amisia haben.

### F-071 Speicher messen
- Version: 2.13.1
- Status: im Spiel geprüft (2026-10-08)
- Prüfung: Wenn du `/amisia speicher` eingibst, dann nennt der Chat "Speicher: X MB, davon Müll Y MB, echte Daten Z MB." und die geladenen Datenteile mit ihrer Größe.
- Prüfung: Wenn du vorher die Seite Ausrüstung öffnest, dann steht danach GEAR unter "Geladene Daten" statt unter "Noch nicht geladen".
- Prüfung: Wenn du im Kampf bist, dann misst der Befehl nicht und sagt das.
- Notiz: 2026-10-08 im Spiel: "Speicher: 7.2 MB, davon Müll 1.1 MB, echte Daten 6.1 MB", GEAR und GEAR_WEIGHTS geladen, der Rest wartet. Die Größen der Datenteile messen den Aufbau samt Müll (GEAR 5.1 MB), daher seit 2.13.2 so beschriftet. Im Kampf nicht geprüft.

### F-072 Ansicht umschalten und Einstellungen suchen
- Version: 2.31.0
- Status: gebaut
- Prüfung: Wenn du oben im Fenster links neben "Pausieren" auf "Raider-Ansicht" klickst, dann steht dort "Offiziersansicht", und links erscheinen die Offiziersseiten (Raids, Rolls, Punkte, Export); ein zweiter Klick schaltet zurück.
- Prüfung: Wenn du `/amisia ansicht offizier`, `raider` oder `auto` eingibst, dann wechselt die Ansicht und der Chat nennt sie; ohne Wort nennt er nur die aktuelle.
- Prüfung: Wenn du auf der Seite Einstellungen oben ins Suchfeld "ansicht" tippst, dann stehen nur noch passende Einstellungen da, mit "N Einstellungen gefunden"; ein Abschnittsname wie "Oberfläche" zeigt den ganzen Abschnitt, etwas, das es nicht gibt, "Nichts gefunden ...", und das X zeigt wieder alles; "ÜBERGABE" findet dasselbe wie "übergabe".
- Prüfung: Wenn du `/amisia einstellungen karte` eingibst, dann öffnen sich die Einstellungen mit dem ganzen Abschnitt "Karte und Wegpunkt"; `/amisia einstellungen wegpunkt` sucht nach "wegpunkt".
- Prüfung: Wenn du mit der Maus über eine beliebige Einstellung fährst, dann erklärt ihr Tooltip, was sie tut (keine Einstellung ohne Text).
- Notiz: 2026-10-08: der Nutzer fand die Ansicht unten in den Einstellungen schwer.

### F-101 Einstellungen in logischen Abschnitten
- Version: 2.32.0
- Status: gebaut
- Prüfung: Wenn du vor dem Update eine der umgezogenen Einstellungen geändert hattest (z. B. "Plus-Eins in der Roll-Reihenfolge" an oder "Gewichtung" auf Hardcore), dann steht sie nach dem Update am neuen Ort unverändert.
- Prüfung: Wenn du in der Offiziersansicht die Einstellungen öffnest, dann gibt es die Abschnitte "Wer braucht das?", "Ersatzbank" und "Discord-Text", aber keinen Abschnitt "Ausrüstung" mehr; "Gewichtung" und "Upgrade-Punkt in der Tabelle" stehen unter "Ausrüstung und Wünsche".
- Prüfung: Wenn du `/amisia einstellungen ersatzbank` eingibst, dann öffnet sich der Abschnitt "Ersatzbank".
- Prüfung: Wenn du unter "Sync und Version" nachsiehst, dann stehen dort nur noch Sync- und Versionsschalter; "Roll-Runden" hat die Plus-Eins-Einstellungen.
- Notiz: Spec `docs/specs/2026-10-13-einstellungen-abschnitte.md`, Migrationsschritt 2 (D-48).

### F-130 Feedback-Seite: Bugs und Wünsche an den Autor
- Version: 2.52.0
- Status: gebaut
- Prüfung: Wenn du "Feedback" im Reiter Amisia öffnest, dann stehen dort "Bug"/"Wunsch", ein Textfeld mit Zähler "0/500", "Abschicken" (ausgegraut ohne Text) und darunter, was automatisch mitgeht.
- Prüfung: Wenn ein anderer Spieler (gleicher Server, gleiche Fraktion) eine Meldung abschickt, während Vulo online ist, dann steht sie innerhalb weniger Sekunden in Vulos "Eingang", und beim Absender steht "angekommen" und im Chat "Deine Meldung ist beim Autor angekommen." (braucht: zweiter Spieler)
- Prüfung: Wenn Vulo offline ist, dann bleibt sie beim Absender "wartet" und kommt an, sobald beide gleichzeitig online sind (auch nach `/reload` oder neuem Login des Absenders). (braucht: zweiter Spieler)
- Prüfung: Wenn Vulo eine Meldung "Erledigt" klickt, dann ist sie grau und unter "Offen" nicht mehr da; nach `/reload` bleibt das so.
- Prüfung: Wenn ein Spieler mehr als 3 Meldungen an einem Tag schicken will, dann sagt Amisia "Höchstens 3 Meldungen am Tag." und schickt nichts.
- Notiz: Spec `docs/specs/2026-11-05-feedback.md`, freigegeben 2026-11-05 ("Passt, bauen"); Empfänger Vulo Vultrox.

### F-103 Einstellungen nach Reitern, Knopf "Einstellungen", Zurücksetzen
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du die Einstellungen öffnest, dann stehen in der Seitenliste links unter "Einstellungen" die Gruppen Raid, Ausrüstung, Gilde, Kalender und Allgemein, unter der gewählten ihre Abschnitte; ein Klick auf einen Abschnitt zeigt rechts nur dessen Zeilen; ein Klick auf die offene Gruppe (z. B. "Raid") klappt sie zu und wieder auf, ein Klick auf "Einstellungen" alle Gruppen, der Abschnitt rechts bleibt.
- Prüfung: Wenn du auf der Seite Karte oben links neben der Ansicht "Einstellungen" klickst, dann zeigen die Einstellungen nur "Karte und Wegpunkt", oben "Zurück zu Karte"; der Knopf bringt dich zur Karte zurück.
- Prüfung: Wenn du in einem Abschnitt etwas änderst und oben "Zurücksetzen" klickst, dann fragt Amisia nach und setzt nur diesen Abschnitt auf den Standard; der Abschnitt trägt vorher in der Liste den goldenen Punkt.
- Prüfung: Wenn du unter Allgemein, Oberfläche "Alle Einstellungen zurücksetzen" klickst und bestätigst, dann meldet der Chat "N Einstellungen auf den Standard gesetzt.", und deine Raids und Listen sind noch da.
- Prüfung: Wenn du als Raider (Ansicht "Raider") die Einstellungen öffnest, dann fehlen die Offiziersabschnitte, und auf einer Seite ohne eigene Einstellungen (z. B. Mitglieder) fehlt der Knopf; die Einstellungen der Seite Rolls zeigen auch Raidern "Wer braucht das?" und "Loot-Prio".
- Notiz: Spec `docs/specs/2026-10-13-dungeons-einstellungen.md`, Teil B, D-49.

### F-200 Einstellungen: Reiter in der Seitenleiste von A bis Z
- Version: 2.123.1
- Status: gebaut
- Prüfung: Wenn du Einstellungen öffnest, dann stehen darunter Allgemein, Ausrüstung, Berufe, Dungeons & Raids, Gilde, Raid, Talente in dieser Reihenfolge, von A bis Z (ohne ein Modul fehlt sein Reiter); Gildenaufträge stehen unter Berufe, Werkzeuge, Einladungen und Online-Meldung, Layer: Helfen und Layer: Anzeige unter Gilde, Gilden-Warteschlange und Duelle am Ende von Gilde, Drop-Daten und Quellen-Sammler unter Allgemein.
- Prüfung: Wenn du auf den Seiten Talente, Ausrüstungsplaner, Werkzeuge oder Übersicht auf das Zahnrad oben rechts klickst, dann zeigen die Einstellungen "Talente" (Größe des Talentfensters), "Ausrüstung und Wünsche", "Drop-Daten" und "Werkzeuge" bzw. "Raid-Anmeldung" mit den anderen Abschnitten der Seite.
- Prüfung: Wenn du in den Fenstern Layer, Gilden-Warteschlange, Würfeln, Raid-Notiz (entsperrt) oder Lauf-Zeiten auf den Link "Einstellungen" klickst oder auf der Dungeon-Leiste den Namen mit der rechten Maustaste, dann öffnet das Amisia-Fenster den Abschnitt dieses Fensters.
- Prüfung: Wenn du im Amisia-Fenster oben "Ton" suchst, dann stehen die Treffer als "Abschnitt: Einstellung", z. B. "Gilden-Warteschlange: Ton, wenn jemand aus der Gilde in meine Warteschlange kommt".
- Notiz: 2.85.0 sortierte die Reiter alphabetisch; seit 2.108.0 (D-166) in der Reihenfolge des Hauptfensters, Allgemein zuletzt, mit neu geordneten Abschnitten. Ohne Spec (Auswahl des Nutzers aus einem Paket "besser zu finden").
- Notiz: D-189 (2026-12-02): wieder von A bis Z nach dem Namen; von D-166 bis 2.123.0 in der Reihenfolge des Hauptfensters.

## Addon: Raid und Loot
### F-307 Gewinner der Gruppenbeute stehen bei den Vergaben
- Version: 2.145.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn in einem Raid ohne Plündermeister ein blaues oder episches Item ausgewürfelt ist, dann steht es wenige Sekunden später auf der Seite Vergaben beim Gewinner, mit dem Boss als Quelle.
- Prüfung: Wenn der Gewinner Bedarf gewürfelt hat, dann steht in der Spalte Art ein graues "MS", bei Gier ein graues "OS", und sein Plus-Eins bleibt, wie es war.
- Prüfung: Wenn du so eine Vergabe löschst und `/reload` machst, dann bleibt sie weg.
- Prüfung: Wenn du nach einem Raid mit Gruppenbeute, den 2.144.0 aufgenommen hat, mit der neuen Version einloggst, dann stehen seine Gewinner nach etwa 20 Sekunden unter Vergaben.
- Notiz: Spec `docs/specs/2026-12-14-gruppenbeute-vergaben.md`, DECISIONS D-231. Die Würfe selbst stehen wie bisher unter Raid-Log > Würfe (F-031).

### F-279 Probe-Verteilung: eine Runde zum Ausprobieren für die Lootleitung
- Version: 2.133.1
- Status: gebaut
- Prüfung: Wenn du allein auf der Seite Rolls "Probe" klickst, dann öffnen sich Roll-Fenster und Würfel-Fenster, sechs Probe-Raider würfeln nacheinander, nach der Zeit steht "[Probe] Stopp! …" nur in deinem Chat, und "Vergeben" sagt "Probe: [Item] wäre an X gegangen. Nichts vergeben, nichts eingetragen.".
- Prüfung: Wenn du "Probe" ein zweites Mal klickst, dann endet die Runde im Gleichstand, und "Nochmal" startet ein Stechen, das die Probe-Raider auswürfeln; beim dritten Mal gewinnt die Reservierung.
- Prüfung: Wenn du im Würfel-Fenster der Probe "Mainspec" klickst, dann steht dein Wurf im Roll-Fenster, ohne dass im Chat "würfelt" steht.
- Prüfung: Wenn die Runde endet, dann steht oben rechts im Roll-Fenster der ganze Gewinnername; ist das Amisia-Hauptfenster offen, wenn eine Runde startet, dann steht das Würfel-Fenster davor.
- Notiz: Spec docs/specs/2026-12-08-probe-und-fremde-loot-addons.md, Teil A; DECISIONS D-209. Auch `/amisia roll probe [Item]`. Die Seite Vergaben bleibt unverändert.

### F-280 Gargul-Runden über Gargul's Addon-Nachrichten, in beide Richtungen
- Version: 2.133.0
- Status: gebaut
- Prüfung: Wenn eine Gargul-Leitung (Plündermeister oder Leiter) eine Runde startet, auch im Bosskampf, dann öffnet sich dein Würfel-Fenster mit "Runde von X (Gargul)" und ihren Knöpfen, und ein Klick auf "MS" würfelt 1-100. (braucht: Gruppe mit Gargul-Leitung)
- Prüfung: Wenn du mit Amisia eine Runde startest, dann öffnet sich bei einem Raider, der nur Gargul hat, Gargul's Würfel-Fenster; sein Wurf steht in deinem Roll-Fenster, und nach dem Vergeben steht das Item in seiner Gargul-Vergabeliste. (braucht: Gruppe)
- Prüfung: Wenn die Gargul-Leitung das Item vergibt, dann zeigt dein Würfel-Fenster "Gewinner: X". (braucht: Gruppe mit Gargul-Leitung)
- Notiz: Spec Teil B und C; DECISIONS D-209. Schalter: Roll-Runden, "Runden mit Gargul-Raidern teilen" (an). Nachtrag 2026-12-15: Hinweis im Chat, wenn Gargul dieselben Tasten wie Amisia belegt (Alt-Klick, Alt+Shift-Klick, Strg+Shift-Klick), mit dem Weg zum Abschalten dort. Das Format ist aus Gargul 8.1.5 abgelesen und im Spiel noch nicht gegen Gargul geprüft.

### F-281 RCLootCouncil: als Raider antworten, als Leitung deren Raider erreichen
- Version: 2.133.0
- Status: gebaut
- Prüfung: Wenn eine RCLootCouncil-Leitung eine Sitzung startet, dann zeigt dein Würfel-Fenster je Item "Runde von X (RCLootCouncil)" mit Bedarf, Gier, Kleines Upgrade und Passen, und deine Antwort steht im Ratsfenster der Leitung. (braucht: Gruppe mit RCLootCouncil-Leitung)
- Prüfung: Wenn du als Leiter oder Plündermeister mit Amisia eine Runde startest, dann öffnet sich bei einem Raider, der nur RCLootCouncil hat, dessen Fenster mit "Würfeln"; sein Wurf steht in deinem Roll-Fenster. (braucht: Gruppe)
- Prüfung: Wenn du ohne Leiter- oder Plündermeisterrolle eine Runde startest, dann sagt dein Chat einmal "RCLootCouncil-Raider bekommen die Runde nicht: nur Leiter oder Plündermeister.". (braucht: Gruppe)
- Notiz: Spec Teil D und E; DECISIONS D-209. Schalter: Roll-Runden, "Runden mit RCLootCouncil-Raidern teilen" (an). Das Format ist aus RCLootCouncil 3.26.1 (Forever) abgelesen und im Spiel noch nicht geprüft.

### F-276 Lootregeln: Ziel "Zufall" und eine Regel für Rezepte
- Version: 2.130.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du in Einstellungen > Lootregeln "Rezepte" wählst, dann bietet das Ziel Bank, Zufall und Spieler an, und "Spieler" zeigt das Namensfeld.
- Prüfung: Wenn eine Regel "Rezepte -> Zufall" steht und ein Rezept unter Episch fällt, dann geht es an einen Raider, und die Raidzeile nennt ihn ("per Zufall an").
- Prüfung: Wenn du "Probe" mit einem Rezept im Lootfenster drückst, dann sagt sie "an einen zufälligen Kandidaten" und gibt nichts.
- Notiz: Spec `docs/specs/2026-12-06-loot-werkzeug.md` Teil F.

### F-274 Roll-Runde für mehrere Kopien eines Items
- Version: 2.130.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn zwei gleiche Items im Lootfenster liegen und du per Alt-Klick eine Runde startest, dann sagt die Ansage "(2x)", und das Ergebnis nennt zwei Gewinner mit ihren Würfen.
- Prüfung: Wenn zwei Raider gleich hoch um den letzten Platz würfeln, dann bleibt der erste Gewinner, und "Stechen" würfelt nur zwischen den beiden um den einen Platz.
- Prüfung: Wenn du nach der Runde das erste Item vergeben hast, dann schlägt der Vergabe-Dialog für das zweite den zweiten Gewinner vor.
- Notiz: Spec `docs/specs/2026-12-06-loot-werkzeug.md` Teil D.

### F-273 Roll-Runde übersteht /reload, Taschen-Warnung beim Vergeben, Rest im Lootfenster
- Version: 2.130.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Lootleitung während einer Runde `/reload` machst, dann ist die Runde danach im Roll-Fenster mit den Würfen von vorher, eine Chatzeile sagt "nach dem Neuladen wiederhergestellt", sie läuft zu Ende, und die Raider sehen den Gewinner.
- Prüfung: Wenn ein Raider mit vollen Taschen in der Runde ist, dann steht in seiner Zeile im Roll-Fenster rot "voll", und "Vergeben" fragt "… Volle Taschen bei Rundenbeginn.".
- Prüfung: Wenn das Lootfenster offen ist, dann beginnt der Hinweis im Roll-Fenster mit "Im Lootfenster: noch N Items".
- Notiz: Spec `docs/specs/2026-12-06-loot-werkzeug.md` Teile A bis C.

### F-264 Anwesenheit als CSV exportieren
- Version: 2.126.0
- Status: gebaut
- Prüfung: Wenn du als Offizier auf der Seite Statistik (Ansicht Spieler) rechts neben der Raidzahl "CSV" klickst, dann steht statt der Liste ein Feld, das mit "Spieler,Klasse,Rolle,Raids da,Raids gesamt,Teilnahme %,..." beginnt, mit einer Zeile je Spieler in der Reihenfolge der Liste; der Knopf heißt dann "Liste" und bringt die Liste zurück.
- Prüfung: Wenn du vorher "4 Wochen" oder eine Klasse wählst, dann enthält das CSV nur diese Raids und Spieler.
- Prüfung: Wenn du den Text mit Strg+A, Strg+C kopierst und in Excel oder Google Tabellen einfügst, dann steht jede Angabe in einer eigenen Spalte.
- Prüfung: Wenn du als Raider (Ansicht "Raider") die Seite öffnest, dann gibt es keinen Knopf "CSV".
- Notiz: Keine Spec (neue Ansicht einer Seite ohne neue Daten, Nachrichten oder Schlüssel). Ein Addon schreibt keine Datei: das CSV steht in einem Feld zum Kopieren. Nur Offiziere (D-36).

### F-198 Raid-Notiz: Zielmarkierungen per Klick einfügen
- Version: 2.85.0
- Status: gebaut
- Prüfung: Wenn du unter Raid-Notiz in die Notiz klickst und dann in der Zeile "Markierung einfügen:" auf den Totenkopf klickst, dann steht `{totenkopf}` (englischer Client: `{skull}`) an der Schreibmarke, der Zähler geht mit, und nach "An Raid senden" zeigt das Fenster an der Stelle das Totenkopf-Symbol.
- Prüfung: Wenn du zuletzt in "Eigene Notiz" geschrieben hast oder die Raid-Notiz nicht senden darfst, dann landet die Markierung in deiner eigenen Notiz; der Tooltip jeder Markierung nennt ihren Namen.
- Notiz: Erweitert F-196; keine neue Nachricht, kein neuer gespeicherter Schlüssel. Ohne Spec (kleine Ergänzung der Seite).

### F-196 Raid-Notiz für Cooldowns und Einteilungen
- Version: 2.86.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn ein Offizier im Raid unter Raid-Notiz Text mit `{totenkopf} Tank: Name` schreibt und "An Raid senden" klickt, dann sehen die anderen mit Amisia binnen Sekunden die Chatzeile und im Fenster den Totenkopf und den Namen in Klassenfarbe; ihre eigenen Zeilen sind gelb.
- Prüfung: Wenn du das Fenster verschiebst, die Größe änderst, das Schloss schließt und `/reload` machst, dann steht es an derselben Stelle in derselben Größe, gesperrt, mit derselben Notiz (die eigene Notiz hat seit F-413 ihr eigenes Fenster).
- Prüfung: Wenn du im Bosskampf `/amisia notiz` eingibst oder im Minimap-Menü "Raid-Notiz" klickst, dann öffnet und schließt sich das Fenster ohne Fehlermeldung und ohne "Aktion blockiert".
- Prüfung: Wenn du mitten im Abend in den Raid kommst oder `/reload` machst, dann hast du nach spätestens etwa einer Minute die aktuelle Notiz.
- Prüfung: Wenn ein Raider ohne Offiziersrang, der weder Raidleiter noch Assistent ist, die Seite öffnet, dann kann er die Raid-Notiz nicht senden; ein Assistent kann es.
- Notiz: Spec `docs/specs/2026-11-13-raid-notiz.md`.

### F-261 Beute-Liste: Loot in Raids, Dungeons oder überall aufzeichnen
- Version: 2.126.0
- Status: gebaut
- Prüfung: Wenn du in einem Raid ein blaues oder besseres Item plünderst (oder ein anderer im Raid), dann steht es auf der Seite Raid, Beute mit Uhrzeit, Spieler, Item und, kurz nach einem Bosskill, dem Boss.
- Prüfung: Wenn "Beute aufzeichnen" (Einstellungen, Aufnahme) auf "In Raids" steht und du in einem Dungeon ein blaues Item plünderst, dann kommt nichts dazu; auf "In Raids und Dungeons" steht es danach in der Liste, auf "Immer" auch draußen.
- Prüfung: Wenn du in das Suchfeld einen Spielernamen tippst oder "Episch und besser" wählst, dann zeigt die Liste nur die passenden Items, und die Zeile darüber nennt "N von M Items".
- Prüfung: Wenn du "CSV" klickst, dann steht statt der Liste ein Feld mit der Kopfzeile "Wann,Spieler,Item,ItemID,Anzahl,Qualität,Boss,Instanz" und den gezeigten Zeilen, das sich mit Strg+A, Strg+C kopieren lässt; "Liste" bringt die Liste zurück.
- Prüfung: Wenn du "Leeren" klickst und bestätigst, dann ist die Liste leer ("Noch keine Beute").
- Notiz: Spec `docs/specs/2026-12-04-beute-liste.md`; DECISIONS D-194. Lokal, nichts wird gesendet; die letzten 200 Items ab Selten.

### F-013 Raid-Aufnahme (Anwesenheit, Bosse, Loot)
- Version: 2.57.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du mit einer Raidgruppe eine Raidinstanz betrittst, dann meldet der Chat "Aufnahme gestartet: <Zone>. /amisia zeigt die Liste.", und `/amisia status` nennt Zone und Zahl der Raider.
- Prüfung: Wenn du `/amisia pause` eingibst, dann meldet der Chat "Aufnahme pausiert."; noch einmal: "Aufnahme aktiv.".
- Prüfung: Wenn der Raid vorbei ist, dann steht er auf der Seite Raid-Archiv mit Datum, Raidern, Bossen und dem blauen und epischen Loot.
- Prüfung: Wenn du als Offizier auf der Seite Raid-Archiv nichts angekreuzt hast, dann ist "Löschen (0)" ausgegraut; "Alle wählen" kreuzt alle Raids an und heißt danach "Keine wählen".

### F-014 Zu-spät-Markierung
- Version: 1.2.3
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du `/amisia spaet 20:00` eingibst, dann meldet der Chat "Raidbeginn 20:00 ...", und unter Einstellungen, Aufnahme steht "Raidbeginn (zu spät ab)" auf 20:00.
- Prüfung: Wenn jemand nach 20:00 zum ersten Mal in den Raid kommt, dann zeigt die Seite Raid-Archiv "1 zu spät"; wer von der Ersatzbank kommt, ist nie zu spät.
- Prüfung: Wenn an einem Abend zwei Raids laufen, dann zählt die Verspätung nur im ersten.

### F-015 Vergaben, Vergabe-Dialog und Rückgängig
- Version: 2.135.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier im Raid `/amisia award` ohne Angaben eingibst, dann öffnet sich der Vergabe-Dialog; eine Vergabe an einen Spieler, die Bank oder Entzaubern steht danach auf der Seite Vergaben.
- Prüfung: Wenn du `/amisia rueckgaengig` eingibst, dann meldet der Chat "Rückgängig: ..." und die letzte Änderung ist zurückgenommen.
- Prüfung: Wenn du die Seite Vergaben nach dem Einloggen öffnest, dann steht in jeder Zeile das Symbol und der Name des Items in seiner Qualitätsfarbe; ein "Item 14867" wird nach spätestens einer Sekunde von selbst zum Namen. Wenn das Fenster höher gezogen ist, dann füllt die Liste es bis unten; klickst du eine Vergabe an, dann macht sie der Bearbeitung Platz und die Zeile bleibt sichtbar. Als Quelle steht der deutsche Bossname.
- Prüfung: Wenn du als Raider die Seite Vergaben öffnest, dann siehst du "Deine Items" und dein Plus-Eins.
- Prüfung: Wenn du auf der Seite Vergaben eine Zeile anklickst und unten bei "Gewinner" einen anderen Spieler wählst, dann fragt ein Fenster "<Name> bekommt <Item> statt <Name>?"; "Abbrechen" lässt den alten Gewinner stehen, "Ja, ändern" trägt den neuen ein (Notiz 2026-12-10: Nutzer "bekommt man beim spieler ändern ... eine warnung ... ob man sich sicher ist?").

### F-016 Plus-Eins
- Version: 2.135.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn ein Spieler ein Item mit MS und eins mit OS gewinnt, dann zählt `/amisia plus <Name>` "Plus-Eins von <Name> (...): 2." und auf der Seite Vergaben steht in beiden Zeilen 2; SR-, Bank- und Entzaubern-Vergaben zählen nicht. Mit "Plus-Eins zählt auch Offspec" aus (Einstellungen, Roll-Runden) zählt nur das MS-Item (Notiz 2026-12-10: Nutzer "bei OS auch hoch zählen", D-214).
- Prüfung: Wenn unter Einstellungen, Vergaben "Plus-Eins in der Roll-Reihenfolge" an ist, dann steht im Roll-Fenster der MS-Wurf mit weniger Plus-Eins vor dem höheren.

### F-017 Export für die Website
- Version: 2.57.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier nach dem Raid die Seite Export öffnest, dann steht dort "1 Raid(s) neu oder geändert" und ein Text, der mit `#AMISIA 2` beginnt.
- Prüfung: Wenn du den Text (Strg+A, Strg+C) auf der Website im Reiter Import einfügst, dann zeigt die Vorschau Raider, Bosse und Vergaben des Abends.
- Prüfung: Wenn du danach noch einmal exportierst, dann steht "Nichts Neues seit dem letzten Export ...".
- Prüfung: Wenn als Offizier eine Aufnahme endet und ein Raid noch nicht exportiert ist, dann meldet der Chat "1 Raid ist noch nicht auf der Website. Seite Export oder /amisia export." (abschaltbar unter Aufnahme, "An nicht exportierte Raids erinnern").
- Prüfung: Wenn du die Seite Export (Reiter Raid, neben Raid-Archiv) öffnest, bevor du exportiert hast, dann steht im Feld "Noch kein Exporttext" mit einer Erklärung, und der Knopf zeigt "Angekreuzte (N)" mit der Zahl der im Raid-Archiv angekreuzten Raids.
- Notiz: entfernt in 2.170.0 (D-282).

### F-018 Loot-Ansage durch die Lootleitung
- Version: 1.6.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Plündermeister eine Boss-Leiche öffnest, dann sagt Amisia die Items einmal im Raidchat an; Materialien werden nie angesagt.
- Prüfung: Wenn zwei Offiziere Amisia haben, dann sagt nur die Lootleitung an, nicht beide.
- Prüfung: Wenn du `/amisia ansage` eingibst, dann wird das offene Lootfenster noch einmal angesagt.

### F-019 Soft-Reserves
- Version: 2.62.1
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du auf der Seite Soft-Reserves eine softres.it-CSV einfügst und "Importieren" klickst, dann steht dort "N Reservierungen, vom <Datum>", und "Prüfen" zeigt, wer nicht im Raid oder ohne Reserve ist.
- Prüfung: Wenn ein Raider `!sr` flüstert, dann antwortet die Lootleitung per Flüstern mit seinen Reservierungen.
- Prüfung: Wenn du "Erinnern" klickst, dann bekommt jeder im Raid ohne Reservierung nach einer Rückfrage einmal ein Flüstern.
- Prüfung: Wenn ein Raider von einem verbundenen Realm `!sr <Item>` flüstert, dann steht seine Reservierung auf der Seite Soft-Reserves (vorher verworfen, wenn das Spiel den Namen mit "-Realm" schrieb).
- Prüfung: Wenn du auf TBC Anniversary oder Classic Era im Raid ein Lootfenster mit einem reservierten Item öffnest, dann trägt dessen Knopf die SR- oder HR-Markierung wie auf Forever.
- Notiz: 2.25.2 (2026-10-11): die heutige softres.it-CSV hat den Namen in "Raider Name"; vorher kamen 0 Reservierungen an.
- Notiz: Den Code von softres.it (Knopf "Gargul") liest F-091 (2.26.0).
- Notiz: 2.62.1 (2026-11-07, Code-Audit): SR/HR-Markierungen auch an den klassischen Lootknöpfen (TBC, Era).

### F-020 Roll-Runden und Roll-Fenster
- Version: 2.30.1
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Offizier mit Alt-Klick ein Item im Lootfenster anklickst (oder `/amisia roll <Item-Link>`), dann öffnet sich das Roll-Fenster mit der Runde, und `/roll` (MS) und `/roll 99` (OS) erscheinen darin.
- Prüfung: Wenn du in der Raider-Ansicht mit Alt-Klick ein Item im Lootfenster anklickst, dann startet keine Runde und es kommt keine Ansage.
- Prüfung: Wenn ein Raider würfelt und der Chat nur seinen Vornamen zeigt, dann steht bei seiner Vergabe "MS" (bzw. "OS"), nicht "-".
- Prüfung: Wenn die Zeit um ist, dann ordnet das Fenster SR vor MS vor OS und steht der Gewinner oben; ein anderer Bereich als 1-100 oder 1-99 wird gezeigt, zählt aber nicht.
- Prüfung: Wenn im Bosskampf Würfe nicht lesbar sind, dann trägst du sie mit `/amisia wurf <Name> <Zahl>` von Hand ein.

### F-021 Upgrade-Spalte und Aussehen-Hinweis im Roll-Fenster
- Version: 2.4.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn eine Runde läuft, dann zeigt das Roll-Fenster pro Wurf, wie viel Prozent Upgrade das Item für diesen Spieler ist.
- Prüfung: Wenn um ein grünes oder blaues Item im Dungeon gewürfelt wird, dann steht der Hinweis "Aussehen: bekommen laut Blizzard alle Berechtigten schon beim Plündern ...".

### F-022 Raid-Log mit Bosskills und Wipes
- Version: 1.7.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn im Raid ein Boss stirbt oder die Gruppe wiped, dann steht er auf der Seite Raid-Log mit Uhrzeit, Dauer und "Dabei:" (die Namen werden nach dem Kampf gelesen).
- Prüfung: Wenn ein Kill fehlt, dann trägt "Boss eintragen" (oder `/amisia boss <Name>`) ihn von Hand nach.
- Prüfung: Wenn du `/amisia log ereignisse` eingibst, dann zeigt der Chat die letzten Kampfereignisse.

### F-023 Ersatzbank und !bench
- Version: 2.57.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn ein Gildenmitglied der Lootleitung `!bench` flüstert, dann antwortet sie "Amisia: Du stehst auf der Ersatzbank (...)", und es steht auf dem Raid-Log unter Ersatzbank.
- Prüfung: Wenn du als Offizier `/amisia ersatz <Name>` eingibst, dann steht der Spieler auf der Ersatzbank; `/amisia ersatz weg <Name>` trägt ihn aus.
- Prüfung: Wenn ein Raider von einem verbundenen Realm `!bench` flüstert, dann steht er auf der Ersatzbank.

### F-024 Discord-Text des Raids
- Version: 1.7.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier nach dem Raid `/amisia discord` eingibst (oder "Discord-Text" im Raid-Log), dann öffnet sich ein Text mit Bossen, Raidern, Ersatzbank, Verspätungen und Vergaben zum Kopieren.
- Prüfung: Wenn du ihn in Discord einfügst, dann pingt er niemanden (keine @-Erwähnung wird ausgelöst).

### F-025 Raid-Abgleich zwischen Offizieren (Hüter)
- Version: 2.62.1
- Status: gebaut
- Braucht: Gilde, Raid
- Prüfung: Wenn zwei Offiziere mit Amisia im selben Raid sind und die Lootleitung etwas vergibt, dann steht die Vergabe nach wenigen Sekunden auch beim anderen auf der Seite Vergaben.
- Prüfung: Wenn der andere Offizier eine Vergabe ändert, dann geht die Änderung an den Hüter und kommt bei beiden gleich an; `/amisia sync` zeigt den gleichen Stand.
- Prüfung: Wenn jemand außerhalb der Gilde Amisia-Nachrichten schickt, dann ändert das nichts.
- Prüfung: Wenn ein Offizier in der Raider-Ansicht ist, während die Lootleitung eine Notiz an eine Vergabe schreibt, und danach zur Offiziersansicht wechselt, dann sieht er die Notiz nach wenigen Sekunden; übernimmt er später die Lootleitung, bleiben die Notizen bei allen erhalten.
- Notiz: 2.62.1 (2026-11-07, Code-Audit): ein Offizier in der Raider-Ansicht löschte über den Abgleich Notizen, Erstgewinner und "von Hand" für den ganzen Raid (D-18 Nachtrag).

### F-026 Wer braucht das?
- Version: 2.1.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier `/amisia wer <Item-Link>` eingibst, dann antworten die Amisia-Nutzer im Raid aus ihrer Ausrüstung, und die Liste zeigt, für wen das Item ein Upgrade ist.
- Prüfung: Wenn die Antworten kommen, dann steht nichts davon im Raidchat.

### F-027 Raidmaterialien (gelernt)
- Version: 2.1.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn im Raid eine Handelsware droppt, dann lernt Amisia sie als Raidmaterial, und `/amisia mats` zeigt sie.
- Prüfung: Wenn du `/amisia mats weg <Link>` eingibst, dann ist das Material aus der Liste und wird nicht wieder gelernt; `/amisia mats add <Link>` holt es zurück.

### F-028 Twinks zählen für ihren Main
- Version: 2.170.0
- Status: gebaut
- Prüfung: Wenn du als Offizier `/amisia twinks <Twink> = <Main>` eingibst, dann sagt der Chat "<Twink> ist ein Twink von <Main>."; `/amisia twinks löschen <Twink>` nimmt ihn wieder heraus.
- Prüfung: Wenn du danach `/amisia twinks <Twinkname>` eingibst, dann nennt der Chat seinen Main.
- Prüfung: Wenn ein Twink im Raid ist, dann steht er auf der Seite Raid-Archiv als "(Twink von <Main>)", und Plus-Eins und Statistik zählen für den Main.

### F-029 Loot-Rat und Loot-Prio
- Version: 2.27.4
- Status: gebaut
- Prüfung: Wenn du als Offizier `/amisia prio <Item-Link>` eingibst, dann öffnet sich der Dialog "Loot-Prio", in dem du Spieler in eine Reihenfolge bringst und eine Notiz schreibst.
- Prüfung: Wenn ein Item eine Prio hat, dann zeigt sein Tooltip "Prio: ...".
- Prüfung: Wenn du im Dialog "Loot-Prio" eines Items mit Prio "Leeren" klickst, dann schließt sich der Dialog sofort, der Chat sagt "Loot-Prio von <Item> geleert." und der Tooltip zeigt keine Prio mehr; `/amisia prio <Item-Link> löschen` tut dasselbe ohne Dialog.

### F-030 Statistik und Ruhmeshalle
- Version: 2.10.0
- Status: gebaut
- Prüfung: Wenn du `/amisia statistik` eingibst, dann öffnet sich die Seite Statistik; ohne Raid steht "Noch kein Raid aufgezeichnet".
- Prüfung: Wenn Raids aufgezeichnet sind, dann zeigt sie Items, Raids, Teilnahme, Serie und Bosse pro Spieler (Twinks beim Main); ein Klick auf eine Zeile zeigt die Wochen des Spielers.
- Prüfung: Wenn du "Ruhmeshalle" wählst, dann stehen dort die Bestwerte der Gilde, sichtbar für alle.

### F-031 Würfe bei Gruppenloot aufzeichnen
- Version: 2.10.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn in einer Gruppe um ein Item gewürfelt wird (Bedarf, Gier, Entzaubern, Passen), dann zeigt `/amisia log würfe` jeden Spieler mit seiner Wahl, Zahl und dem Gewinner.
- Prüfung: Wenn du im Raid-Log die Würfe öffnest und "Dungeons" wählst, dann stehen dort die Würfe der Dungeon-Läufe.

### F-032 DKP und EPGP
- Version: 2.170.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier unter Einstellungen, Punkte (DKP/EPGP) "DKP" wählst und einen Raid aufnimmst, dann zeigt die Seite Punkte den Stand jedes Spielers; ein Klick auf einen Namen zeigt, woraus er besteht.
- Prüfung: Wenn du `/amisia punkte` eingibst, dann öffnet sich die Seite Punkte, `/amisia punkte <Name>` nennt den Stand im Chat; flüstert dir ein Raider von einem verbundenen Realm `!dkp`, dann antwortet Amisia ihm mit seinen Punkten.
- Prüfung: Wenn du als Offizier auf der Seite Punkte oben rechts "Punkte entfernen" klickst, dann fragt ein Fenster "Punkte neu beginnen?"; "Abbrechen" ändert nichts, "Neu beginnen" setzt alle auf 0, bei allen Offizieren.
- Prüfung: Wenn du als Offizier `/amisia korrektur <Name> +10 <Grund>` eingibst, dann steht die Korrektur auf der Seite Punkte.
- Prüfung: Wenn ein Raid mit Punkten läuft und ein Item verteilt wird, dann bieten die Raider (offen oder verdeckt) bzw. würfeln nach PR, und ein laufender Raid behält sein System, auch wenn du das Lootsystem umstellst.

### F-073 Vergabe-Verlauf im Tooltip und im Roll-Fenster
- Version: 2.15.0
- Status: gebaut
- Prüfung: Wenn du mit der Maus über ein Item gehst, das in einem aufgezeichneten Raid vergeben wurde (Taschen, Lootfenster, Link im Chat), dann steht im Tooltip z. B. "Vergeben: Fraktur (MS), 09.09."; höchstens drei Zeilen, neueste zuerst, darunter "+N weitere".
- Prüfung: Wenn du `/amisia rueckgaengig` nach einer Vergabe eingibst und das Item wieder ansiehst, dann ist die zurückgenommene Vergabe aus dem Tooltip verschwunden; eine Vergabe an Bank oder Entzauberer steht als "Vergeben: Bank, ..." bzw. "Vergeben: Entzaubern, ...".
- Prüfung: Wenn du unter Einstellungen, Vergaben "Vergabe-Verlauf im Item-Tooltip" ausschaltest, dann steht die Zeile nicht mehr im Tooltip; als Raider findest du den Schalter auch.
- Prüfung: Wenn du als Offizier im Roll-Fenster mit der Maus über einen Wurf gehst, dann zeigt der Tooltip den Namen, "Letzte 4 Wochen: 2 Items (1 MS, 1 OS)" (oder "Letzte 4 Wochen: nichts bekommen") und "Zuletzt: <Item>, <Tag>".
- Notiz: Twinks zählen im Roll-Fenster für ihren Main; im Item-Tooltip steht ein Twink als "Kleinfrak (Twink von Fraktur, MS)". DECISIONS D-36.

### F-074 Lootregeln anlegen, proben und pausieren
- Version: 2.16.0
- Status: gebaut
- Prüfung: Wenn du als Offizier `/amisia regeln` eingibst, dann öffnen sich die Einstellungen beim Abschnitt Lootregeln mit "Pause", "Modus" (Automatisch / Ein Klick), "Eine Zeile im Raidchat" und "Noch keine Regeln. Ohne Regeln verteilt Amisia nichts von selbst."
- Prüfung: Wenn du dort "Qualität", "bis Selten", "Entzaubern" wählst und "Hinzufügen" klickst, dann steht "1. Qualität bis Selten -> Entzaubern" in der Liste, rechts der Entzauberer-Name oder rot "Name fehlt" (der Tooltip sagt "Entzauberer fehlt (Einstellungen, Vergaben)"); "Hoch" verschiebt eine Regel, das rote X entfernt sie.
- Prüfung: Wenn du "Itemliste" wählst, ins Feld klickst und mit Shift-Klick zwei Items aus der Tasche einfügst, dann legt "Hinzufügen" eine Regel "2 Items -> Bank" an; "Item an Spieler" nimmt genau ein Item und einen Namen.
- Prüfung: Wenn du allein eine Leiche oder Truhe öffnest und `/amisia regeln probe` eingibst, dann nennt dein Chat für jedes Item die Regel oder den Grund ("keine Regel", "reserviert", "Loot-Prio") und am Ende den Grund, warum jetzt nichts verteilt würde (allein: "Jetzt würde nichts verteilt: Lootregeln nur im Raid."); nichts wird verteilt. `/amisia regeln probe` mit einem Item-Link prüft dieses Item.
- Prüfung: Wenn du `/amisia regeln pause` eingibst, dann ist "Pause" in den Einstellungen an und der Chat sagt "Lootregeln pausiert"; `/amisia regeln weiter` schaltet zurück.
- Notiz: Spec docs/specs/2026-10-08-loot-abend.md, Teil 2; DECISIONS D-37. Die Spec nannte F-074 bis F-076; F-075 und F-076 bleiben für Würfel-Fenster und Handel-Helfer, die Teile der Lootregeln, die eine Gruppe oder Gilde brauchen, stehen unter F-077 und F-078.

### F-077 Lootregeln im Raid: automatisch oder mit einem Klick verteilen
- Version: 2.16.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Plündermeister (Master Loot, Offiziersansicht) mit Regel "Qualität bis Selten -> Entzaubern" die erste Leiche des Raids öffnest, dann sagt dein Chat einmal "Lootregeln aktiv: 1 (Pause: /amisia regeln pause)", eine Sekunde später bekommt der Entzauberer das grüne Item, die Seite Vergaben zeigt "zum Entzaubern" mit Notiz "Regel: Qualität bis Selten -> Entzaubern", und im Raidchat steht "Amisia-Regeln: [Item] zum Entzaubern (Name)."
- Prüfung: Wenn ein Item reserviert ist (oder eine Loot-Prio oder eine Upgrade-Antwort hat), dann fasst keine Regel es an, und es steht in der normalen Ansage. Gilt im Modus Automatisch eine Regel "[Episches Item] -> Spieler", dann nennt die Ansage dieses Item nicht, und die Zeile "Amisia-Regeln: ..." sagt, wer es bekam.
- Prüfung: Wenn der Entzauberer zu weit weg ist, dann bleibt das Item liegen und dein Chat sagt "Name ist kein Kandidat für [Item]. Das Item bleibt liegen." (oder, wenn das Item nicht ankommt, "[Item] an Name ist nicht bestätigt ..."); im Raidchat steht nur, was angekommen ist.
- Prüfung: Wenn du unter Lootregeln den Modus "Ein Klick" wählst und eine Leiche öffnest, dann steht neben dem Lootfenster die Leiste "Lootregeln: 2 Items nach Regeln verteilen" mit dem Knopf "Verteilen"; erst der Klick gibt die Items aus. Im Modus Automatisch zeigt die Leiste nur, was verteilt wurde ("Verteilt: ...").
- Prüfung: Wenn du eine Leiche direkt nach einem Bosskill noch in der Kampfsperre öffnest, dann sagt der Chat "Lootregeln warten bis nach dem Kampf (Kampfsperre)." und verteilt, sobald die Sperre endet, solange das Lootfenster offen ist.
- Notiz: Spec-Frage 12 (Master Loot in Forever, GiveMasterLoot ohne Klick) ist erst mit der Gruppe ab 2026-11-04 prüfbar (D-32).

### F-078 Lootregeln an Offiziere senden
- Version: 2.62.1
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Lootregeln "An Offiziere senden" klickst, dann sieht ein anderer Offizier mit Amisia "Neue Lootregeln von <Name> (N Regeln): ..." und unter Einstellungen, Lootregeln "Neue Lootregeln von <Name>: N neu, M geändert, K entfernt" mit "Übernehmen" und "Ablehnen"; seine eigenen Regeln bleiben, bis er "Übernehmen" klickt.
- Prüfung: Wenn ein Offizier sich nach dem Senden erst einloggt, dann bekommt er den Vorschlag etwa eine Minute nach dem Login.
- Prüfung: Wenn ein Raider ohne Offiziersrang Regeln sendet (z. B. mit einem veränderten Addon), dann erscheint bei niemandem ein Vorschlag.
- Prüfung: Wenn du so viele Regeln anlegst, dass der Satz nicht mehr in die Nachricht an die Offiziere passt, dann lehnt Amisia die neue Regel gleich beim Anlegen mit einer Meldung ab, statt erst beim Senden zu scheitern.
- Notiz: 2.62.1 (2026-11-07, Code-Audit): Regelsätze über 4 Nachrichtenteile werden beim Anlegen abgelehnt.

### F-075 Würfel-Fenster für Raider
- Version: 2.17.0
- Status: gebaut
- Braucht: Gruppe, Gilde
- Prüfung: Wenn die Lootleitung (Offizier, Plündermeister, beide mit Amisia im Schlachtzug) mit Alt-Klick im Lootfenster eine Runde startet, dann sieht der andere Spieler das Fenster "Würfeln" mit Item, Zeitbalken und "Mainspec", "Offspec", "Passen"; die Ansage im Raidchat bleibt (Raider ohne Amisia sehen nur sie).
- Prüfung: Wenn der Raider "Mainspec" klickt, dann steht sein Wurf (1-100) im Roll-Fenster der Lootleitung wie bei `/roll`, und sein Fenster zeigt "Gewürfelt: Mainspec" mit der Zahl; die Würfelknöpfe sind danach aus.
- Prüfung: Wenn der Raider "Passen" klickt, dann steht nichts im Chat, und das Roll-Fenster der Lootleitung zeigt unten "passt: 1 · ohne Antwort: 0".
- Prüfung: Wenn die Runde endet (Zeit oder "Stopp"), dann zeigt das Fenster 5 Sekunden "Gewinner: <Name> (95, MS)" und schließt; bei Gleichstand bekommen nur die Beteiligten mit "Nochmal" ein Fenster mit "Stechen: <Namen>".
- Prüfung: Wenn in einem DKP-Raid der Raider im Fenster eine Zahl über seinem Stand eingibt und "Bieten" klickt, dann flüstert die Lootleitung "Amisia: Gebot abgelehnt: Mehr als der eigene Stand (...)." wie bei `!bid`; ein Spieler ohne Offiziersrang oder ein Offizier, der nicht die Lootleitung ist, öffnet mit einer Runde bei niemandem ein Fenster.
- Notiz: Spec docs/specs/2026-10-08-loot-abend.md, Teil 3; DECISIONS D-38. Im Bosskampf (Kampfsperre) sind die Knöpfe aus ("Würfeln erst nach dem Kampf."); ob eine fremde Würfelzeile im Bosskampf lesbar ist, prüft Spec-Frage 13 erst mit Gruppe ab 2026-11-04.

### F-247 Roll-Runde: Taschen voll
- Version: 2.118.0
- Status: gebaut
- Braucht: Gruppe, Gilde
- Prüfung: Wenn die Lootleitung eine Runde startet und ein Raider mit Amisia keinen freien Platz in Rucksack und Taschen hat, dann zeigt das Roll-Fenster der Lootleitung unten "passt: 0 · ohne Antwort: 1 · Taschen voll: <Name>"; ein Raider mit Platz steht dort nicht.
- Prüfung: Wenn genau dieser Raider die Runde gewinnt, dann steht im Chat der Lootleitung "<Name> hatte bei Rundenbeginn volle Taschen: erst Platz schaffen lassen, dann das Item geben."
- Notiz: DECISIONS D-179; Idee aus der Beobachtung anderer Loot-Addons (2026-11-30). Neue Nachricht `WF` (ARCHITECTURE); ältere Versionen der Lootleitung verwerfen sie still. Nur der Stand bei Rundenbeginn; Berufstaschen zählen nicht als Platz.

### F-079 Würfel-Fenster: Probe und Einstellungen
- Version: 2.17.1
- Status: gebaut
- Prüfung: Wenn du `/amisia wuerfeln test` eingibst, dann erscheint das Fenster "Würfeln" mit dem Ruhestein, "Reserviert von dir", dem Zeitbalken und "Mainspec", "Offspec", "Passen", und der Chat sagt "Probe-Runde nur bei dir: nichts wird gesendet. ..."
- Prüfung: Wenn du dort "Offspec" klickst, dann zeigt dein Chat die Würfelzeile des Spiels mit "(1-99)", das Fenster "Gewürfelt: Offspec" und die Zahl, und beide Würfelknöpfe sind aus; "Passen" zeigt "Gepasst. Probe: nichts gesendet."
- Prüfung: Wenn du `/amisia wuerfeln test dkp` (oder `bedarf`) eingibst, dann zeigt das Fenster ein Zahlenfeld mit "Bieten" und "Mindestgebot: 10" (bzw. "Bedarf (Preis 50)" und "Gier (Preis 25)"); das Fenster lässt sich ziehen, das X schließt es, nach der Roll-Dauer (Einstellungen, Rolls und Vergabe, "Roll-Dauer (Sekunden)", oder `/amisia rollzeit <5-120>`) und 3 Sekunden Nachlauf schließt es von selbst.
- Prüfung: Wenn du `/amisia wuerfeln` eingibst, dann öffnen sich die Einstellungen beim Abschnitt Würfel-Fenster mit "Würfel-Fenster zeigen, wenn die Lootleitung eine Runde startet", "Nur zeigen, wenn reserviert, Upgrade oder Wunsch", "Ton, wenn das Fenster aufgeht", "Größe des Würfel-Fensters (%)" und "Position zurücksetzen".
- Prüfung: Wenn du `/amisia wuerfeln aus` eingibst, dann sagt der Chat "Würfel-Fenster aus. ..."; `/amisia wuerfeln an` sagt "Würfel-Fenster an."
- Notiz: Was allein prüfbar ist (F-075 braucht Gruppe und Gilde). Spec-Frage 13 (allein): `/run RandomRoll(1,99)` zeigt dieselbe Zeile wie der Knopf.

### F-076 Handel-Helfer: vergebene Items aus den Taschen übergeben
- Version: 2.18.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Plündermeister ein Item dir selbst gibst und es danach im Vergabe-Dialog an Anna vergibst, dann öffnet die Seite Vergaben oben "Noch zu übergeben" mit dem Item, "Anna", der Restzeit (z. B. "noch 1:58 h") und "Vergabe von", und `/amisia uebergabe` nennt es im Chat ("[Item] an Anna, noch 1:58 h"); "Zu den Vergaben" zeigt die Vergaben mit "1 zu übergeben" in der Kopfzeile.
- Prüfung: Wenn Anna den Handel mit dir öffnet, dann steht rechts am Handelsfenster das Fenster "Handel-Helfer" mit "Für Anna: [Item]", "laut Vergabe von <Name>" und dem Knopf "Amisia: 1 Item einlegen"; ein Klick legt das Item in den ersten freien Platz, der Knopf zeigt dann "Amisia: alles eingelegt". Mit einem anderen Spieler erscheint das Fenster nicht.
- Prüfung: Wenn du im Kampf auf den Knopf klickst, dann legt Amisia nichts ein und der Chat sagt "Im Kampf legt Amisia nichts ein. Nach dem Kampf noch einmal klicken."
- Prüfung: Wenn beide "Handeln" gedrückt haben, dann meldet der Chat "Übergeben: [Item] an Anna.", der Eintrag ist aus der Liste, und die Vergabe zeigt "· übergeben"; bricht einer den Handel ab, bleibt der Eintrag stehen.
- Prüfung: Wenn nur noch 30 bzw. 10 Minuten bleiben, dann warnt dein Chat mit Ton "Noch 30 Minuten: [Item] an Anna übergeben." (je einmal); läuft die Zeit ab, sagt er "Nicht mehr handelbar: [Item] (vergeben an Anna)." und der Eintrag verschwindet.
- Notiz: Spec docs/specs/2026-10-08-loot-abend.md, Teil 1; DECISIONS D-39 (Ausnahme zu D-27). Offen bis zur Gruppe ab 2026-11-04: Spec-Frage 10 (gibt es die Tooltipzeile mit der Handelszeit; ohne sie steht "Handelszeit unbekannt" und es gibt keine Warnung) und Frage 11 (Partnername, "Handel abgeschlossen").

### F-080 Handel-Helfer: Befehl, Einstellungen und Selbsttest
- Version: 2.18.0
- Status: gebaut
- Prüfung: Wenn du `/amisia uebergabe` eingibst und nichts offen ist, dann meldet der Chat "Nichts zu übergeben." (`/amisia handover` ebenso).
- Prüfung: Wenn du die Einstellungen öffnest, dann gibt es den Abschnitt "Handel-Helfer" mit "Vergebene Items in deinen Taschen verfolgen", "Warnungen" (bei 30 und 10 Minuten / nur bei 10 Minuten / aus) und "Ton bei einer Warnung"; ist der Helfer aus, sagt `/amisia uebergabe` "Der Handel-Helfer ist aus (Einstellungen, Handel-Helfer)."
- Prüfung: Wenn du mit einem Item in Tasche 0, Platz 1 (dem ersten Platz des Rucksacks) `/amisia selbsttest` ausführst, dann steht unter "Item-Konstanten" "Enum.TooltipDataLineType.TradeTimeRemaining: 36", "Item-GUID (Tasche 0, Platz 1)" mit einer GUID (beginnt mit "Item-") und "Handelszeit in den Taschen".
- Notiz: Was allein prüfbar ist (F-076 braucht Gruppe). Die Zeile Item-GUID ist der offene Teil von Spec-Frage 9.

### F-082 Einrichtungshilfe für den Gildenstart
- Version: 2.21.0
- Status: gebaut
- Prüfung: Wenn du als Offizier nach dem Login zum ersten Mal `/amisia` öffnest, dann erscheint "Amisia einrichten? Ein paar Schritte vor dem ersten Raid." mit "Los", "Später" und "Nicht mehr fragen"; nach "Später" kommt die Frage erst beim nächsten Login (oder `/reload`) wieder, nach "Nicht mehr fragen" nie mehr.
- Prüfung: Wenn du `/amisia einrichten` eingibst, dann öffnet sich "Amisia einrichten" mit "Schritt 1 von 6", "Bank und Entzauberer"; "Mich eintragen" setzt deinen Namen als Entzauberer, und unter Einstellungen, Vergaben steht er sofort bei "Entzauberer".
- Prüfung: Wenn du mit "Weiter" bis "Erste Lootregeln" gehst und "Grünes zum Entzaubern" klickst, dann steht darunter "1. Qualität bis Ungewöhnlich -> Entzaubern" mit dem Namen des Entzauberers; ein zweiter Klick sagt "Diese Regel gibt es schon." und legt keine zweite an.
- Prüfung: Wenn du in der "Zusammenfassung" bei "Roll-Dauer (Sekunden): ..." auf "Ändern" klickst, dann springt das Fenster zu Schritt 4; "Fertig" schließt es mit "Einrichtung fertig. ..." im Chat, und nach dem nächsten Login fragt Amisia nicht mehr.
- Prüfung: Wenn ein Raider ohne Offiziersrang `/amisia einrichten` eingibt, dann sagt der Chat nur "Die Einrichtung ist für Offiziere. Für dich: Einstellungen, Würfel-Fenster."
- Notiz: DECISIONS D-40; schreibt nur bestehende Einstellungen über ns.Set, "Weiter" und "Überspringen" ändern nichts. `/amisia setup` auf englischen Clients.

### F-083 Raid-Aufstellung planen
- Version: 2.22.0
- Status: gebaut
- Prüfung: Wenn du als Offizier `/amisia aufstellung` eingibst, dann öffnet sich unter Raid die Seite "Aufstellung" mit "Noch keine Anmeldungen", "Einfügen" und "Automatisch einteilen"; nach `/amisia ansicht raider` fehlt sie in der Seitenliste, und `/amisia aufstellung` sagt "Die Aufstellung ist nur für Offiziere." (`/amisia lineup` auf englischen Clients).
- Prüfung: Wenn du "Einfügen" klickst, diesen Text einfügst und "Übernehmen" klickst: "Tanks", "Anna Tankfrau", "Healers", "Bert Heilmann", "Bench", "Carl Bankmann" (je eine Zeile), dann meldet der Chat "Aufstellung: 3 Anmeldungen, ...", unter "Abgleich" stehen Anna mit T und Bert mit H, und unter "Planer" steht Carl rechts bei "Ersatz (1)".
- Prüfung: Wenn du 40 Zeilen "Vorname Nachname Rolle" mit 3 Tanks, 8 Heilern (Rolle "Heiler"), Nahkampf und Fernkampf einfügst (ausgedachte Namen stehen rot "unbekannt", werden aber eingeteilt) und "Automatisch einteilen" klickst, dann zeigt der Planer acht Gruppen mit je 5/5 und einem H, keine ist rot umrandet, die Tanks stehen in Gruppe 1 bis 3, und die Zeile oben sagt "Tanks 3 · Heiler 8 · ...".
- Prüfung: Wenn du im Planer einen Namen anklickst und dann einen anderen (oder einen Namen auf einen anderen ziehst), dann tauschen die beiden ihren Platz; Rechtsklick "Festhalten" zeigt ein Schloss, und nach erneutem "Automatisch einteilen" und `/reload` steht er noch in derselben Gruppe.
- Prüfung: Wenn du deinen eigenen Namen per Rechtsklick auf "Ersatz" setzt und "Ersatz auf die Ersatzbank" klickst (außerhalb eines Raids), dann meldet der Chat "Ersatzbank: <dein Name> (Notiz "Aufstellung").", und `/amisia ersatz` zeigt dich mit der Notiz "Aufstellung".
- Notiz: Spec docs/specs/2026-10-10-raid-aufstellung.md, Teile A, B und E; DECISIONS D-41. Mit der Gilde online (ab 2026-11-04, D-32): "Vulo Hunt Tank" und "vulo pala heiler" stehen grün "gefunden", "Niemand Nirgends Nahkampf" rot "unbekannt"; ein eindeutiger Vorname gelb "vermutlich" ("Bestätigen"), zwei Gleichnamige orange "nicht eindeutig" (Auswahl); ein offline angemeldeter Spieler mit genau einem Twink online zeigt "Twink online: <Name>" mit "tauschen".
- Notiz: Einstellungen, "Raid-Aufstellung": Raidgröße (10/20/40), "Gäste einladen" (aus: Gäste stehen grau "Gast" und werden nicht eingeteilt), "Ersatz automatisch eintragen, sobald die Aufnahme läuft" (aus). Einladen und Sortieren (Teile C und D) sind F-084.

### F-084 Raid-Aufstellung: einladen und Gruppen sortieren
- Version: 2.30.0
- Status: gebaut
- Braucht: Gruppe, Gilde, Raid
- Prüfung: Wenn du auf der Seite Aufstellung in der Ansicht "Einladen" "Alle einladen (N)" klickst, dann sagt der Chat "Einladen: N Spieler, einer alle 0,5 Sekunden.", die eingeteilten Online-Spieler bekommen nacheinander eine Einladung (allein erst vier; sobald der Erste angenommen hat, wird die Gruppe ein Raid, dann folgt der Rest), die Spalte "Einladung" wechselt von "geplant" auf "eingeladen" und "im Raid", und am Ende sagt der Chat "Einladen: N eingeladen.".
- Prüfung: Wenn jemand die Einladung ablehnt, dann steht er rot "abgelehnt" mit "1/3" unter "Versuche", und "Nochmal einladen (1)" lädt ihn erneut ein; wer schon in einer Gruppe ist, steht orange "schon in Gruppe", wer 90 Sekunden nicht antwortet orange "keine Antwort", ein falsch geschriebener Name rot "unbekannt"; nach der dritten Einladung eines Namens gibt es an diesem Abend keine vierte.
- Prüfung: Wenn alle im Raid sind und du in der Ansicht "Planer" "Gruppen sortieren" klickst, dann steht jeder in seiner Gruppe aus dem Planer, wer nicht auf der Liste steht, bleibt, und der Chat sagt "Gruppen sortiert: N Schritte."; beginnt dabei ein Kampf, hört es mit "Sortieren nach dem Kampf fortsetzen." auf, und der Knopf heißt nach dem Kampf "Sortieren fortsetzen".
- Prüfung: Wenn in den Einstellungen `Einladen auf Flüstern "inv"` an ist, heute eine Aufstellung steht und dir ein Gildenmitglied "inv" flüstert, dann wird es eingeladen, und dein Chat sagt "Einladen auf Flüstern: <Name> wird eingeladen."; flüstert dir jemand außerhalb der Gilde "inv", bekommt er nichts, und dein Chat sagt "Einladen auf Flüstern: <Name> ist nicht in der Gilde, nicht eingeladen.".
- Prüfung: Wenn "Offiziere automatisch zum Assistenten" an ist und ein Offizier deiner Gilde deinem Raid beitritt, während du Leiter bist, dann ist er nach etwa 2 Sekunden Assistent, und dein Chat sagt "Assistent: <Name> (Offiziersrang)."; ein Raider ohne Offiziersrang wird es nicht.
- Notiz: Spec docs/specs/2026-10-10-raid-aufstellung.md, Teile C und D; DECISIONS D-41, D-47. Die Prüfungen 12 und 13 der Spec (Umwandeln ohne Nachfrage, Sortieren als Leiter und als Assistent) beantwortet der erste Raid: bitte melden, wenn der Chat "Einladen angehalten: Umwandeln in einen Raid ging nicht." oder "Sortieren angehalten: das Spiel hat <Name> nicht verschoben." sagt. Mit "Einladung flüstern" bekommt jeder Eingeladene einmal am Abend "Amisia: Einladung zum Raid (Gruppe N). Bitte annehmen."; "Automatisch sortieren, wenn jemand beitritt" sortiert nur auf dem Client, der "Alle einladen" geklickt hat. `/amisia aufstellung einladen` und `/amisia aufstellung sortieren` (en `lineup invite`, `lineup sort`).

### F-100 Raid-Aufstellung: Ansicht "Einladen" und ihre Einstellungen
- Version: 2.30.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Aufstellung mit einer eingeteilten Liste die Ansicht "Einladen" wählst, dann steht jede eingeteilte Zeile mit Gruppe, Rolle, Name und "geplant" (offline grau "offline", ein unklarer Name rot "unbekannt", du selbst grün "im Raid"), daneben ein Knopf "Einladen", darüber "Im Raid ... · noch einzuladen N" und rechts "Nochmal einladen (0)" (grau) und "Alle einladen (N)".
- Prüfung: Wenn du an einer Übungspuppe im Kampf bist, dann heißt der Knopf "Nicht im Kampf", ist grau, die Zeile darüber sagt rot "Nicht im Kampf", und niemand wird eingeladen; nach dem Kampf heißt er wieder "Alle einladen (N)".
- Prüfung: Wenn du allein in der Ansicht "Planer" bist, dann ist "Gruppen sortieren" grau, und die Zeile darüber sagt rot "Sortieren: Nur im Raid"; `/amisia aufstellung sortieren` sagt im Chat "Nur im Raid".
- Prüfung: Wenn du in den Einstellungen "Raid-Aufstellung" öffnest, dann stehen dort "Einladung flüstern" (aus), "Automatisch sortieren, wenn jemand beitritt" (an), `Einladen auf Flüstern "inv"` (aus) und "Offiziere automatisch zum Assistenten" (aus), jede mit ihrer Erklärung unter der Maus.
- Notiz: Der allein prüfbare Teil von F-084 (DECISIONS D-47).

### F-085 Kalender-Prüfung
- Version: 2.23.0
- Status: gebaut
- Prüfung: Wenn du als Vulo Hunt ein Gildenereignis "Schlachtzug" für morgen anlegst, das Kalenderfenster schließt und `/amisia selbsttest kalender` eingibst, dann meldet der Chat nach einigen Sekunden "Kalender-Prüfung: N Gildenereignisse, Teilnehmerliste gelesen (N), ohne Tastendruck geht ..." und das Fenster zeigt den Bericht "Amisia-Kalender-Prüfung ..." mit den Abschnitten 17 bis 20 (Termine mit Datum, Art und deinem Status, "Am weitesten voraus", die Teilnehmer mit Klasse und Status, "Blockiert", "Namen mit Nachname", "EventGetInviteResponseTime(1)") zum Kopieren (`/amisia selftest calendar` auf englischen Clients).
- Prüfung: Wenn du das Kalenderfenster offen lässt und `/amisia selbsttest kalender` eingibst, dann steht unter 18 "Kalenderfenster: offen: 18 und 19 übersprungen ...", und im Kalender hat sich nichts geändert (keine Anmeldung, kein Status).
- Notiz: Prüfungen 17 bis 20 der Spec 2026-10-10 (Teil G); nur lesend: die Schreibfunktionen für 23 bis 25 stehen nur als "da"/"fehlen" im Bericht. Den Bericht bitte an uns, danach wird Teil G gebaut.

### F-086 Raid-Aufstellung: Anmeldungen aus dem Spielkalender
- Version: 2.24.0
- Status: gebaut
- Prüfung: Wenn du als Vulo Hunt im Spielkalender ein Gildenereignis für morgen 20:00 anlegst, das Kalenderfenster schließt und auf der Seite Aufstellung "Kalender" klickst, dann steht dein Ereignis in der Liste (Wann, Gildenereignis, Art, "du: bestätigt") und ist gewählt; nach "Übernehmen" meldet der Chat "Aufstellung: Kalender <Titel>, <Tag> 20:00: 1 Einträge, 1 angemeldet, 0 vorläufig, 0 abgesagt.", die Seite zeigt die Nacht von morgen mit Vulo Hunt (Quelle "K", "bestätigt"), und darüber steht "Kalender: <Titel> · <Tag> 20:00 · gelesen <Uhrzeit>".
- Prüfung: Wenn sich Vulo Pala im Kalenderfenster des Spiels für dieses Ereignis anmeldet und du danach als Vulo Hunt "Kalender" und "Übernehmen" klickst, dann steht Vulo Pala grün "angemeldet" als Paladin, mit grauem "H?" (oder der Rolle aus der letzten Aufstellung).
- Prüfung: Wenn du danach "Einfügen" klickst und die zwei Zeilen "Heiler" und "Vulo Pala" übernimmst, dann bleiben die Kalender-Zeilen stehen, Vulo Pala steht einmal da mit den Quellen "L K" und der Rolle H, und die Zeile oben sagt "... · Liste 1 · Kalender 2 · Amisia 0".
- Prüfung: Wenn im Kalenderfenster des Spiels ein anderes Ereignis offen ist und du "Übernehmen" klickst, dann sagt der Chat "Kalenderfenster schließen, dann Übernehmen."; nach einem "Übernehmen" ist im Kalender nichts verändert (keine neue Einladung, kein anderer Status).
- Prüfung: Wenn du das Ereignis im Spielkalender löschst, während die Seite Aufstellung offen ist, dann steht oben nach höchstens einer halben Minute "Ereignis nicht mehr im Kalender", das "K" der Zeilen wird grau, und die Zeilen bleiben.
- Notiz: Braucht: Gilde (ab 2026-11-04, D-32): Wenn sich ein anderes Gildenmitglied im Kalender anmeldet oder absagt, während deine Seite Aufstellung offen ist, dann ändert sich seine Zeile nach wenigen Sekunden ohne Klick ("abgemeldet" nimmt einen Eingeteilten aus der Gruppe, mit der Chatzeile "Aufstellung: <Name> hat sich abgemeldet (war Gruppe N).").
- Notiz: Spec docs/specs/2026-10-10-raid-aufstellung.md, Teil G (G1 und G2); DECISIONS D-42. Jedes Gildenereignis zählt, die Art Schlachtzug ist vorgewählt (Prüfung 17). Der Lesecode ist Raid/Calendar.lua, derselbe wie in `/amisia selbsttest kalender` (F-085).

### F-087 Raid-Anmeldung in Amisia
- Version: 2.25.0
- Status: gebaut
- Prüfung: Wenn du als Vulo Hunt (Gildenereignis für morgen angelegt) etwa eine Minute nach dem Login die Übersicht öffnest, dann zeigt die Karte "Raid-Anmeldung" "<Tag> 20:00 <Titel> · noch offen" und den Knopf "Anmelden"; nach dem Anmelden heißt der Knopf "Ändern", und das Fenster "Raid-Anmeldung" hat unter "Für die Gilde lesbar." keine leere Lücke mehr (die Knöpfe folgen direkt).
- Prüfung: Wenn du "Anmelden" klickst, im Fenster "Raid-Anmeldung" die Rolle "T" wählst, unter "Notiz" "komme 20:15" schreibst und "Anmelden" klickst, dann sagt der Chat "Raid-Anmeldung: <Tag> 20:00 <Titel> · angemeldet als Tank. Gesendet.", die Karte zeigt "angemeldet (T)", und auf der Seite Aufstellung von morgen steht Vulo Hunt mit Quelle "A", Rolle T und einem goldenen "*" am Namen; der Tooltip zeigt "Notiz: komme 20:15".
- Prüfung: Wenn du dich als Vulo Pala mit `/amisia anmelden` (Rolle "H", Knopf "Vorläufig") vorläufig anmeldest und danach als Vulo Hunt einloggst, dann steht Vulo Pala auf der Seite Aufstellung von morgen orange "vorläufig" mit H und Quelle "A" (derselbe Account, ohne Nachricht); im Fenster von Vulo Hunt steht "Deine anderen Charaktere: Vulo Pala: vorläufig (H)".
- Prüfung: Wenn du Vulo Pala als Vulo Hunt im Planer in eine Gruppe setzt, dich als Vulo Pala mit `/amisia abmelden` abmeldest (Chat: "... · abgemeldet. ...") und als Vulo Hunt die Seite Aufstellung öffnest, dann liest der Chat "Aufstellung: Vulo Pala hat sich abgemeldet (war Gruppe N)." und Vulo Pala steht grau "abgemeldet" unten, nicht mehr in der Gruppe; `/amisia hilfe` zeigt `/amisia anmelden [T/H/N/F [Notiz]]` und `/amisia abmelden`, `/amisia anmelden ab` nur "Aufruf: /amisia anmelden [T/H/N/F [Notiz]]".
- Prüfung: Wenn du einen Discord-Text mit "Heiler" und "Vulo Pala" einfügst und Vulo Pala sich danach in Amisia abmeldet, dann steht er "abgemeldet" mit dem Hinweis "Discord: angemeldet".
- Notiz: Braucht: Gilde (ab 2026-11-04, D-32): Wenn sich ein Raider anmeldet, während kein Offizier online ist ("Kein Offizier online: Amisia schickt es, sobald einer kommt."), und sich später ein Offizier einloggt, während der Raider online ist, dann steht die Anmeldung nach höchstens 2 Minuten in der Aufstellung des Offiziers (Frage AQ, Antwort per Flüstern). Wenn ein Raider eine Notiz mit Farbcode und 100 Zeichen sendet, dann zeigt der Offizier höchstens 40 Zeichen ohne Farbe, und kein Chat zeigt die Notiz.
- Notiz: Teil H3 (derselbe Klick trägt auch im Spielkalender ein) ist F-090 (2.25.0). Einstellungen: "Raid-Anmeldung", "Karte auf der Übersicht" (an); "Raid-Aufstellung", "Anmeldungen aus Amisia annehmen" (an). `/amisia signup` und `/amisia signoff` auf englischen Clients. Spec Teil H (H1 und H2), DECISIONS D-42; Raider sehen keine Liste anderer.

### F-088 Raid-Kalender: wer kommt (für die ganze Gilde)
- Version: 2.27.4
- Status: gebaut
- Prüfung: Wenn du als Vulo Pala (kein Offizier) `/amisia kalender` eingibst, dann öffnet sich das Fenster "Raid-Kalender" im Stil des Berufsfensters: links in einem Rahmen die Gildenereignisse der nächsten 14 Tage (je Zeile groß "Mo 12.10.", daneben "20:00", darunter der Titel, rechts dein Stand als farbiges Abzeichen, z. B. grün "angemeldet (H)"; der gewählte Termin leuchtet wie ein gewähltes Rezept), rechts in einem Rahmen für Vulo Hunts Ereignis oben das Symbol der Ereignisart, der Titel groß in Gold, darunter "Mo 12.10. · 20:00 · Schlachtzug", eine Reihe Abzeichen "Tank 0", "Heiler 0", "Nahkampf 0", "Fernkampf 1" mit den Rollen-Symbolen der Gruppensuche und die Summen "angemeldet 1 · vorläufig 0 · abgemeldet 0 · ohne Antwort 0"; darunter die Spaltenköpfe "Rolle, Name, Stufe, Quelle, Notiz" und die Leiste "Angemeldet / Bestätigt 1" mit Vulo Hunt (Rollen-Symbol grau mit "F?" oder farbig wie seine Amisia-Anmeldung, Klassensymbol, Name in Klassenfarbe, Stufe rechtsbündig, Quelle "K", mit Amisia-Anmeldung "K A"); unten links "Kalender gelesen <Uhrzeit>" (nach wenigen Sekunden, nie dauerhaft "Kalender wird gelesen ..."); einen Knopf "Zur Aufstellung" gibt es nicht.
- Prüfung: Wenn du als Vulo Pala im Fenster "Anmelden ..." klickst, im Fenster "Raid-Anmeldung" Rolle "H" und die Notiz "komme 20:15" wählst und "Vorläufig" klickst, dann steht Vulo Pala im Raid-Kalender unter der Leiste "Vorläufig 1" mit dem Heiler-Symbol und "H", Quelle "A" (nach dem nächsten Lesen "K A") und der Notiz; links steht dein Stand orange "vorläufig (H)"; die Maus auf der Zeile zeigt "Notiz: komme 20:15" und die Quellen; die Maus auf dem Abzeichen "Heiler" zeigt die Namen; der Knopf heißt jetzt "Ändern ...".
- Prüfung: Wenn du auf der Übersicht bei der Karte "Raid-Anmeldung" "Kalender" klickst (oder im Fenster "Raid-Anmeldung" "Kalender" neben dem Datum), dann öffnet sich derselbe Raid-Kalender über dem Amisia-Hauptfenster (ein Klick ins Hauptfenster holt dieses nach vorn, ein Klick in den Raid-Kalender ihn wieder; "Anmelden ..." öffnet "Raid-Anmeldung" darüber); du kannst ihn verschieben, Escape schließt ihn, und nach `/reload` öffnet er sich an derselben Stelle. Klickst du unten "Im Kalender zeigen", dann schließt er sich, und das Hauptfenster zeigt den Reiter Kalender mit dem Monat und dem Tag dieses Termins gewählt.
- Prüfung: Wenn du danach als Vulo Hunt `/amisia kalender` öffnest, dann siehst du Vulo Pala mit Heiler-Symbol, "H", "K A" und der Notiz (dieselbe Liste wie in der Aufstellung) und unten zusätzlich "Zur Aufstellung", das die Seite Aufstellung mit dieser Nacht öffnet. Sind mehr Namen da, als Zeilen passen, rollt die Liste mit dem Mausrad und der dünnen Leiste.
- Prüfung: Wenn das Kalenderfenster des Spiels ein anderes Ereignis zeigt, während der Raid-Kalender offen ist, dann steht unten "Kalenderfenster des Spiels schließen, dann liest Amisia die Liste." und im Kalender ändert sich nichts. Liest gerade die Aufstellung oder eine Kalender-Prüfung, steht nach 8 Sekunden "Kalender belegt (Aufstellung, Anmeldung oder Prüfung liest), Amisia versucht es weiter ..." und danach wieder "Kalender gelesen <Uhrzeit>".
- Notiz: Braucht: Gilde (ab 2026-11-04, D-32): Wenn sich ein anderes Gildenmitglied mit Amisia anmeldet, während du online bist, dann steht es nach wenigen Sekunden in deinem Raid-Kalender mit Rolle und Notiz (auch als Raider).
- Notiz: Spec docs/specs/2026-10-10-raid-aufstellung.md, Teil I; DECISIONS D-43 (alle in der Gilde sehen die Liste, Nutzer 2026-10-11; Ebene und Aussehen 2.25.1). Die Daten: Teilnehmerliste des Kalenders (K) und Anmeldungen aus Amisia (A: empfangene AN und die eigenen Charaktere), dieselbe Regel "Welche Angabe gilt" wie die Aufstellung. `/amisia calendar` auf englischen Clients. Fehlen die Rollen- oder Klassensymbole im Spiel, zeigt `/amisia selbsttest` sie unter den Atlanten als fehlend; die Buchstaben T/H/N/F bleiben dann.

### F-096 Kalender-Seite: Monatsblatt im Hauptfenster
- Version: 2.27.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du als Vulo Pala im Hauptfenster unten auf "Kalender" klickst, dann zeigt die Seite oben golden den Monat ("Oktober 2026") zwischen zwei Pfeilen, darunter auf der braunroten Leiste "Mo" bis "So" und 6 Reihen Tage auf Pergament; Tage anderer Monate sind dunkler, heute hat einen goldenen Rahmen, und der Tag von Vulo Hunts Raid zeigt "20:00", den Titel und einen Punkt (grau ohne Anmeldung, grün angemeldet, orange vorläufig).
- Prüfung: Wenn du auf den Tag des Raids klickst, dann stehen rechts der Tag ("Mo 12.10."), "20:00 <Titel>", die Summen "angemeldet N · vorläufig N" und die Teilnehmer wie im Fenster "Raid-Kalender" (Leisten "Angemeldet / Bestätigt", "Vorläufig" ..., Rollen- und Klassensymbol, Name, "K A"); unten "Kalender gelesen <Uhrzeit>" und "Anmelden ..." (nach der Anmeldung "Ändern ..."), das das Fenster "Raid-Anmeldung" öffnet.
- Prüfung: Wenn du auf einen Tag ohne Termin klickst, dann steht rechts "Kein Termin an diesem Tag." und es gibt keinen Knopf; ein Tag mit aufgezeichnetem Raid zeigt die Zone, rechts "Aufgezeichnet: <Zone>", und ein Klick darauf öffnet den Raid-Log dieses Raids.
- Prüfung: Wenn du die Pfeile klickst, dann geht es vorwärts nur bis zum Monat, in dem die gelesenen 14 Tage enden, und zurück bis zum Monat deines ersten aufgezeichneten Raids; "Heute" springt zum heutigen Monat.
- Prüfung: Wenn du als Vulo Hunt (Offizier) dieselbe Seite öffnest, dann steht unten zusätzlich "Zur Aufstellung", das die Aufstellung mit dieser Nacht öffnet; ist das Kalenderfenster des Spiels offen, liest die Seite nicht und sagt "Kalenderfenster des Spiels schließen, dann liest Amisia die Liste.".
- Notiz: Spec docs/specs/2026-10-11-fenster-reiter-kalender.md; DECISIONS D-45. Dieselben Daten, dieselbe Zeile und derselbe Leser wie der Raid-Kalender (F-088), das Fenster bleibt. Woche ab Montag auf einem deutschen Client, ab Sonntag auf einem englischen (wie der Spielkalender). Die Bilder sind die des Spielkalenders (`Interface\Calendar\CalendarBackground`, `Highlights`); fehlen sie im Spiel, bitte melden.

### F-089 Kalender-Schreibprüfung
- Version: 2.25.0
- Status: im Spiel geprüft (2026-10-11)
- Prüfung: Wenn du als Vulo Hunt ein Gildenereignis mit Anmeldung für morgen anlegst, dich als Vulo Pala einloggst (dort noch nicht angemeldet), das Kalenderfenster schließt und `/amisia selbsttest kalender schreiben` eingibst, dann steht im Chat "Kalender-Schreibprüfung: schreibt in den Kalender: meldet dich beim gewählten Ereignis an, vorläufig, entfernt dich und stellt danach deinen alten Stand wieder her. Ereignis: <Titel>, ..." und ein Fenster fragt mit "Ausführen" und "Abbrechen"; bis zum Klick ändert sich im Kalender nichts.
- Prüfung: Wenn du dort "Abbrechen" klickst, dann sagt der Chat "Kalender-Schreibprüfung abgebrochen: nichts geschrieben." und im Kalender ist nichts verändert.
- Prüfung: Wenn du "Ausführen" klickst und etwa eine Minute wartest (nicht kämpfen, Kalenderfenster zu lassen), dann meldet der Chat "Kalender-Schreibprüfung: Anmelden (Menü) ..., Anmelden (EventSignUp) ..., Vorläufig ..., Entfernen ..., Absagen ...; aus einem Timer ...; alter Stand wiederhergestellt. Bericht im Fenster." und das Selbsttest-Fenster zeigt je Versuch "vorher ..., nachher ..." mit OK/WERT/FEHLER; danach steht Vulo Pala im Kalender wieder so wie vorher (nicht angemeldet).
- Prüfung: Wenn du `/amisia selbsttest kalender schreiben` als Vulo Hunt eingibst und es nur seine eigenen Ereignisse gibt, dann sagt der Chat "... braucht ein Gildenereignis mit Anmeldung der nächsten 14 Tage, das ein anderer Charakter angelegt hat ..." und es kommt keine Frage.
- Prüfung: Wenn Vulo Pala bei dem Ereignis schon "Bestätigt", "Ersatz", "Raus" oder "Eingeladen" ist, dann sagt der Chat "Kalender-Schreibprüfung: dein Stand bei ... ist ..., von einem Offizier gesetzt; ... Bitte ein Ereignis nehmen, bei dem du noch nicht angemeldet bist (7 NotSignedup)." und es kommt keine Frage.
- Notiz: Prüfungen 23 bis 25 der Spec 2026-10-10 (Teil H3). Den Bericht bitte an uns: er zeigt, welche Aufrufe gehen; die Anmeldung aus Amisia (F-090) nutzt die Aufrufe, die das Spiel selbst nimmt, und meldet jeden Fehlschlag. `/amisia selftest calendar write` auf englischen Clients.
- Notiz: 2026-10-11 im Spiel (Vulo Pala auf Vulo Hunts Ereignis): alle Schreibwege gehen aus einem Timer, EventTentative aus "angemeldet" und EventDecline ohne Wirkung, alter Stand wiederhergestellt.

### F-090 Raid-Anmeldung trägt auch im Spielkalender ein
- Version: 2.58.0
- Status: gebaut
- Prüfung: Wenn du als Vulo Pala (Kalenderfenster zu, nicht im Kampf) im Fenster "Raid-Anmeldung" bei Vulo Hunts Ereignis mit Anmeldung "Anmelden" klickst, dann sagt der Chat "Raid-Anmeldung: ... angemeldet als ... Gesendet." und wenige Sekunden später "Spielkalender: angemeldet.", und im Kalenderfenster des Spiels steht Vulo Pala bei diesem Ereignis "Angemeldet"; im Fenster steht kein Hinweis "Bitte auch im Kalender eintragen.".
- Prüfung: Wenn du danach "Vorläufig" klickst, dann sagt der Chat "Spielkalender: vorläufig." und das Kalenderfenster zeigt "Vorläufig"; nach "Abmelden" sagt er "Spielkalender: entfernt." und Vulo Pala steht im Kalender nicht mehr angemeldet.
- Prüfung: Wenn du `/amisia anmelden h` eingibst, dann trägt derselbe Befehl dich auch im Kalender ein ("Spielkalender: angemeldet."); bei Vulo Hunts eigenem Ereignis sagt der Chat stattdessen "Spielkalender: du hast das Ereignis angelegt, dort bleibt dein Stand.".
- Prüfung: Wenn das Kalenderfenster des Spiels offen ist (oder du im Kampf bist) und du "Anmelden" klickst, dann sagt der Chat "Spielkalender: nicht eingetragen (Das Kalenderfenster des Spiels ist offen.) Bitte auch im Kalender eintragen.", und das Fenster zeigt "Bitte auch im Kalender eintragen." mit "Warum?" (Tooltip und Klick: der Grund und der Kalenderknopf an der Minimap). Ebenso ohne Kalender-Eintrag, aber mit dem Hinweis: mit "Auch im Spielkalender eintragen" (Einstellungen, "Raid-Anmeldung") aus.
- Prüfung: Wenn Vulo Hunt Vulo Pala im Kalender auf "Bestätigt" (oder "Ersatz", "Raus") gesetzt hat und Vulo Pala in Amisia "Anmelden" oder "Vorläufig" klickt, dann ändert sich im Kalender nichts und der Chat sagt einmal "Spielkalender: ein Offizier hat deinen Stand gesetzt (bestätigt), dort bleibt er." ("Abmelden" entfernt ihn dort wie "Entfernen"); nach Mitternacht (vor 06:00) beim Raid von gestern Abend sagt er stattdessen "Spielkalender: der Termin liegt an einem vergangenen Tag, dort ändert sich nichts mehr.".
- Notiz: Spec docs/specs/2026-10-10-raid-aufstellung.md, Teil H3; DECISIONS D-42. Erst `/amisia selbsttest kalender schreiben` (F-089) laufen lassen: zeigt der Bericht, dass ein Aufruf nicht geht, passen wir `CW.PLAN` in Raid/CalendarWrite.lua an. Die Wiederholung nach dem Login und die Antwort auf `AQ` schreiben nie in den Kalender.

### F-091 Soft-Reserves: softres.it-Code (Gargul-Export) einlesen
- Version: 2.26.0
- Status: gebaut
- Prüfung: Wenn du auf softres.it bei deinem Raid "Gargul" öffnest, "Copy to Clipboard" klickst, in Amisia auf der Seite Soft-Reserves "Importieren" klickst und den Text einfügst, dann beginnt die Zeile unter dem Textfeld nach einem Moment mit "Gargul-Code erkannt: N Reservierungen, M Hard-Reserves", und "Übernehmen" meldet "N Reservierungen übernommen, Hard-Reserves: M." mit denselben Zahlen wie auf softres.it.
- Prüfung: Wenn du stattdessen den Beispielcode `eNpljzFPxDAMhf+L5wxNVdoj27EwggSIAXVwa1dEpMnJSVmq/ncSDkErMsXv6X1+XmHmhIQJwaxgCQzgoOuRQMEojInpnMDo7la3N1V+CpYLHWX9LQtaekooKf46bd0U590SsQczoYusgGwcg9CLuLwMNgUxTEk4snxyBPO2gseZs3f2HksNhzHr8CiWY8qCD6nY+XdxS3zwJZXX2MTzNV/O0KeTbja1H/oy/rDvwrBDv6KIDfLHfkb/ceDrf/yu6tqM7PN9KHTof/XrqlEwZaqBe+uId81Lagh+iRKcK5l++wJJR3km` einfügst und "Übernehmen" klickst, dann zeigt die Vorschau "Gargul-Code erkannt: 3 Reservierungen, 1 Hard-Reserve", die Seite Soft-Reserves Anna mit [Choker of the Fire Lord] x2 und Bob mit [Bonereaver's Edge], und der Tooltip von [Bonereaver's Edge] auf der Seite "Reserviert: Bob (Tank, softres +1: 1)"; `/amisia plus Bob` bleibt bei 0.
- Prüfung: Wenn du aus dem Code ein Zeichen in der Mitte löschst, dann sagt die Vorschau "Der Code ist unvollständig oder verändert. Auf softres.it 'Gargul' öffnen, ..." und "Übernehmen" sagt dasselbe und lässt die geladene Liste, wie sie ist.
- Prüfung: Wenn du nach dem Beispielcode in der Offiziersansicht `/amisia roll item:17204 20` eingibst, dann fragt ein Fenster "Hard-Reserve für Gilde. Trotzdem würfeln?"; erst "Würfeln" startet die Runde (das Roll-Fenster öffnet sich), "Abbrechen" startet keine.
- Notiz: Spec docs/specs/2026-10-11-softres-gargul.md, Teil A2; DECISIONS D-44 und die Ausnahme von D-05. Entpackt mit `C_EncodingUtil` des Spiels (im Spiel geprüft: `DeserializeJSON` da, Zlib = 1). Bonus-Würfe werden nicht übernommen ("N Bonus-Würfe nicht übernommen"); das softres +1 ist nur ein Hinweis (D-22). Hard-Reserves stehen als "HR: <für>" im Tooltip und als "HR" im Lootfenster, Lootregeln fassen sie nicht an. `/amisia sr <Code>` geht auch, aber eine Chatzeile fasst nur 255 Zeichen: echte Codes gehören ins Fenster.

### F-304 Vergaben zeigen immer die richtige Quelle
- Version: 2.143.1
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du auf der Seite Vergaben "Onyxias Hort, 13.12." wählst, dann steht in jeder Zeile "Onyxia" als Quelle, auch bei den grünen Items und statt "General Drakkisath" bei den Meisterarmschienen.
- Prüfung: Wenn du dort den Hyjalgipfel vom 10.12. wählst, dann steht in jeder Zeile der Boss mit deutschem Namen und nirgends "?".
- Prüfung: Wenn du im nächsten Raid eine Leiche öffnest, ohne sie im Ziel zu haben, und ein Item vergibst, dann steht der Boss als Quelle in der Vergabe.
- Prüfung: Wenn zu einem Item weder Leiche noch Boss bekannt ist, dann steht als Quelle der Raid (z. B. "Hyjalgipfel") statt "?".
- Notiz: 2026-12-14, Nutzer mit Bild der Vergaben: "immer die richtige quelle anzeigen und kein ? hier ist alles von ony"; DECISIONS D-228. Erweitert F-283.

### F-426 Würfel-Fenster: "Minor Upgrade" und "Diss"
- Version: 2.183.0
- Status: gebaut
- Prüfung: Wenn du `/amisia wuerfeln test` eingibst, dann steht unter Mainspec der Knopf "Minor Upgrade" und unter Offspec "Diss" mit dem Entzauber-Symbol.
- Braucht: Gruppe
- Prüfung: Wenn in einer Runde einer "Offspec" und einer "Minor Upgrade" klickt, dann gewinnt "Minor Upgrade", auch mit der kleineren Zahl; "Diss" gewinnt nur, wenn sonst keiner würfelt.
- Prüfung: Wenn du als Lootleitung das Item an den Gewinner mit "Diss" vergibst, dann steht "Diss" als Notiz in der Vergabe, und sein Plus-Eins steigt nicht.
- Notiz: DECISIONS D-325. Die Knöpfe erscheinen nur, wenn die Lootleitung mindestens diese Version hat.

### F-425 Würfel-Fenster minimieren, mehrere Items nacheinander
- Version: 2.183.0
- Status: gebaut
- Prüfung: Wenn du `/amisia wuerfeln test` eingibst und auf das rote Minus links neben dem X klickst, dann bleibt eine kleine Leiste mit Item, Restzeit und "Vorn: ..."; ein Klick darauf öffnet das Fenster wieder, Ziehen verschiebt sie.
- Prüfung: Wenn das Fenster minimiert ist und das nächste Item verrollt wird, dann geht das große Fenster von selbst wieder auf.
- Braucht: Gruppe
- Prüfung: Wenn das Ergebnis des letzten Items noch dasteht und das nächste verrollt wird, dann steht das neue oben, darunter nach einer goldenen Linie das Ergebnis, und die Knöpfe sind eine halbe Sekunde grau.
- Prüfung: Wenn du als Lootleitung eine Runde startest, dann stehen "Würfeln" und "Amisia Rolls" nebeneinander und nicht übereinander.
- Notiz: DECISIONS D-324. Nutzer 2026-12-30 mit einem Bild des Fensters: "Können wir bei dem Fenster einen Minimier-Button hinzufügen?"

### F-303 Würfel-Fenster: wer vorn liegt, Tasten gleich groß
- Version: 2.143.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du in einer Runde eine 10 würfelst, dann steht über den Tasten "Vorn: <dein Name> 10 (Mainspec)" mit deinem Namen in Klassenfarbe; würfelt danach jemand eine 18, dann steht sein Name mit der 18 da, und unten bleibt "Gewürfelt: Mainspec 10".
- Prüfung: Wenn jemand das Item reserviert hat und würfelt, dann steht er vorn mit "(Reserviert)", auch mit einer kleineren Zahl; Offspec steht nie vor Mainspec.
- Prüfung: Wenn du allein auf der Seite Rolls "Probe" klickst, dann wechselt die Zeile "Vorn: ..." im Würfel-Fenster mit den Würfen der Probe-Raider.
- Prüfung: Wenn das Würfel-Fenster offen ist, dann sind Mainspec, Offspec und Passen gleich breit, gleich weit auseinander und stehen in der Mitte.
- Notiz: DECISIONS D-227. Bei mehreren Items einer RCLootCouncil-Sitzung nebeneinander zählt nur dein eigener Wurf, weil der Chat nicht sagt, für welches Item die anderen würfeln.

### F-301 Plündermeister über Gruppenbeute
- Version: 2.142.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du im Raid als Leiter oder Assistent mit Rechtsklick auf dein Porträt "Amisia: Plündermeister starten" wählst, dann sehen Raider mit Amisia die Frage mit "Ja" und "Nein", und im Fenster "Plündermeister" stehen ihre Antworten.
- Prüfung: Wenn danach ein blaues oder episches Item fällt, dann schließt sich das Würfelfenster bei jedem, der "Ja" gesagt hat, von selbst, und das Item liegt in deinen Taschen; Alt-Klick darauf startet die Runde.
- Prüfung: Wenn jemand "Nein" gesagt hat oder kein Amisia hat und würfelt, dann nennt dein Chat "nicht gepasst haben ..." mit dem Namen.
- Prüfung: Wenn ein Raider seinen Knopf "Automatisch passen: an" anklickt, dann würfelt er wieder selbst, und dein Fenster zeigt "ausgeschaltet".
- Prüfung: Wenn du "Amisia: Plündermeister beenden" wählst, dann passt bei niemandem mehr etwas von selbst.
- Notiz: Spec `docs/specs/2026-12-13-pluendermeister-gruppenbeute.md`, DECISIONS D-226. Auch `/amisia beute start`, `stopp`, `an`, `aus` und der Link "Plündermeister" auf der Seite Rolls. Legendäre Items, Rezepte, Questitems und Begleiter würfelt immer jeder selbst.
- Notiz: Alle Raider brauchen diese Version; ältere stehen im Fenster als "keine Antwort (Amisia zu alt?)".

### F-302 Test: automatisch passen bei Gruppenwürfen
- Version: 2.141.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du im Raid mit Rechtsklick auf dein eigenes Porträt gehst, dann steht dort kein "Automatisches Passen testen" mehr.
- Notiz: entfernt mit dem nächsten Release: Der Nutzer wollte statt des Tests gleich den Plündermeister (F-301, Nachtrag zu D-226).

### F-298 Soft-Reserves: Plus-Eins je Raider und Link zur Liste
- Version: 2.140.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du auf der Seite Soft-Reserves den Reiter "Raider" öffnest, dann steht vor der Zahl "SR" je Raider sein "+1".
- Prüfung: Wenn du die Liste mit dem Gargul-Code importiert hast und im Raid "SR-Link posten" klickst, dann steht im Raidchat der Link zu genau dieser Liste auf softres.it; nach einem CSV-Import ist der Knopf grau.
- Notiz: DECISIONS D-224.

### F-299 Klicks an Items: Würfeln aus den Taschen, Entzaubern, Tasten im Tooltip
- Version: 2.140.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Lootleitung mit Alt-Klick ein noch handelbares Item in deinen Taschen anklickst, dann startet die Runde wie im Lootfenster; ein an dich gebundenes Item startet keine.
- Prüfung: Wenn diese Runde vorbei ist und du "Vergeben" klickst, dann öffnet sich der Vergabe-Dialog mit dem Gewinner, und nach "Eintragen" steht das Item unter "Noch zu übergeben".
- Prüfung: Wenn du mit Strg+Shift-Klick ein Item im Lootfenster oder in den Taschen anklickst, dann fragt Amisia "... zum Entzaubern geben?"; ohne eingetragenen Entzauberer nennt der Chat die Einstellung.
- Prüfung: Wenn du als Lootleitung mit der Maus auf so ein Item gehst, dann stehen unten im Tooltip "Alt-Klick: Würfeln", "Alt+Shift-Klick: Beute vergeben" und "Strg+Shift-Klick: Entzaubern".
- Notiz: DECISIONS D-224. Strg+Klick öffnet im Spiel die Anprobe; ob sie bei Strg+Shift mit aufgeht, zeigt erst der Test.

### F-300 Handel im Gruppenchat ansagen
- Version: 2.140.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Lootleitung einem Raider ein grünes oder besseres Item gibst und der Handel abgeschlossen ist, dann steht im Raidchat "Handel mit <Name>, gegeben: [Item]".
- Prüfung: Wenn er dir Gold gibt oder ihr im Handelsfenster verzaubert, dann nennt die Ansage den Betrag und die Verzauberung auf der richtigen Seite.
- Prüfung: Wenn du den Handel abbrichst oder mit jemandem außerhalb der Gruppe handelst, dann kommt keine Ansage.
- Notiz: DECISIONS D-225. Einstellungen > Handel-Helfer: "Handel im Gruppenchat ansagen" (nur als Lootleitung, immer, aus), ein Schalter je Art, "Mindestqualität der angesagten Items".

### F-297 Am Item sehen, wer es reserviert hat
- Version: 2.139.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du auf softres.it bei deinem Raid "Gargul", "CSV", "LootReserve" oder "Weakaura" kopierst und in Amisia unter Soft-Reserves > "Importieren" einfügst, dann zeigt die Vorschau bei allen vieren dieselben Raider und Items.
- Prüfung: Wenn der Boss ein reserviertes Item fallen lässt und du das Lootfenster öffnest, dann stehen unter dem Itemnamen die Namen der Reservierenden in Klassenfarbe, deiner als "du", wer nicht im Raid ist grau.
- Prüfung: Wenn das Spiel das Würfelfenster eines reservierten Items zeigt, dann steht darunter "Reserviert: ..." mit denselben Namen.
- Prüfung: Wenn die Lootleitung mit Amisia eine Runde auf das Item startet, dann nennt dein Würfel-Fenster die Namen ("Reserviert von dir, Anna").
- Prüfung: Wenn du mit der Maus über ein reserviertes Item fährst, dann stehen die Namen hinter "Reserviert:" in Klassenfarbe, "du" grün, und wer nicht in der Gruppe ist grau hinter "außerhalb:".
- Notiz: DECISIONS D-223. Einstellung Soft-Reserves "Namen der Reservierenden im Lootfenster und an den Würfelfenstern" (an). Auf TBC Anniversary und Era zeigt das Lootfenster weiter nur "SR"; die Namen stehen dort im Tooltip und am Würfelfenster.
- Notiz: Eine auf softres.it verdeckte Liste ("hide reserves") bleibt bei dem, der sie einfügt, und `!sr <Item>` nennt dann niemanden.

### F-092 Gargul-Runden: Würfel-Fenster und stilles Mitschreiben
- Version: 2.57.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn ein Gildenmitglied mit Offiziersrang als Plündermeister (ohne Master Loot: als Leiter) mit Gargul eine Runde startet ("You have 20 seconds to roll on [Item]" oder "Du hast 20 Sekunden um auf [Item] zu würfeln"), dann öffnet sich bei dir das Würfel-Fenster mit dem Item und oben "Runde von <Name> (Gargul)"; "Mainspec" würfelt 1-100, "Offspec" 1-99, "Passen" schließt nur.
- Prüfung: Wenn du selbst als Plündermeister in der Offiziersansicht mit Gargul eine Runde startest, dann öffnet sich Amisias Roll-Fenster mit dem Hinweis "Gargul-Runde: Gargul sagt den Gewinner an.", zeigt die Würfe der anderen, und Amisia schreibt nichts in den Chat; bei Gargul's "Stop your rolls!" endet die Runde, und "Ergebnis ansagen" bleibt aus.
- Prüfung: Wenn ein Raider ohne Leiter- oder Plündermeister-Rolle (oder ohne Offiziersrang) eine Gargul-Runde startet, dann öffnet sich bei dir kein Fenster.
- Prüfung: Wenn eine Amisia-Runde läuft und die Lootleitung dazu mit Gargul ein anderes Item startet, dann bleibt die Amisia-Runde, und der Chat der Lootleitung sagt "Gargul-Runde von <Name> auf [Item] erkannt, während eine Amisia-Runde läuft."
- Prüfung: Wenn in einer 5er-Gruppe (nicht im Raid) der Gruppenleiter mit einem anderen Loot-Addon eine Würfelrunde startet, dann öffnet sich das Würfel-Fenster.
- Notiz: Spec Teil B1 ("wer startet, entscheidet"); DECISIONS D-44. Du hast Gargul selbst installiert: in einer Gruppe mit einem Gildenmitglied, das Amisia hat, kannst du mit Gargul starten und beide Seiten prüfen. Einstellungen: Rolls und Vergabe, "Runden anderer Loot-Addons erkennen" (an); Würfel-Fenster, "Fenster auch bei Runden anderer Loot-Addons" (an). Amisia liest nur Gargul's Chatzeilen (Englisch und Deutsch) und sendet nichts an Gargul; im Bosskampf sind die Zeilen geheim, dann gibt es kein Fenster.

### F-093 Rundenansage auch auf Englisch
- Version: 2.26.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du unter Einstellungen, Rolls und Vergabe "Rundenansage auch auf Englisch" einschaltest und in einer Gruppe als Lootleitung eine Runde startest, dann steht nach "Roll auf [Item]: /roll für Mainspec, /roll 99 für Offspec. 20 Sekunden." die Zeile "Roll on [Item]: /roll for main spec, /roll 99 for off spec. 20 seconds." (mit "Reserved by ..." bei reservierten Items).
- Prüfung: Wenn die Einstellung aus ist (Standard), dann kommt nur die deutsche Ansage.
- Notiz: Spec Teil B4; DECISIONS D-44. Für Raider mit Gargul oder englischem Client: sie würfeln mit `/roll` (MS) und `/roll 99` (OS), genau Gargul's Standardbereiche. Ein englischer Client sagt ohnehin Englisch an und schreibt keine zweite Zeile.

### F-107 Soft-Reserves mit der Gruppe teilen
- Version: 2.41.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du als Offizier (Vulo Hunt) im Raid mit einem Gildenmitglied, das Amisia hat, eine Liste übernimmst, dann sagt die Ergebniszeile "… übernommen, … Mit der Gruppe geteilt.", und bei ihm zeigt nach höchstens 30 s die Seite Soft-Reserves "Liste vom … von Vulo Hunt" und der Tooltip eines reservierten Items "Reserviert: …".
- Prüfung: Wenn das Gildenmitglied erst danach in den Raid kommt (oder `/reload` macht), dann hat es die Liste nach höchstens 60 s.
- Prüfung: Wenn du danach "Löschen" klickst, dann ist die Liste beim Gildenmitglied nach höchstens 20 s weg.
- Prüfung: Wenn das Gildenmitglied ein Offizier mit eigener, älterer Liste ist, dann behält es seine Liste, bekommt die Chatzeile "Soft-Reserves: Vulo Hunt hat eine neuere Liste geteilt …" und auf der Seite "Neuere Liste von Vulo Hunt (…)" mit dem Knopf "Liste übernehmen".
- Notiz: Spec docs/specs/2026-10-17-softres-teilen-vorschau.md, Teil A; DECISIONS D-53. Nachrichten SV/SQ und Blob SR; geteilt wird nur im Raid, angenommen nur von Offizieren der eigenen Gilde. Einstellung Soft-Reserves "Liste mit dem Raid teilen" (an). Neue Dateien: nach dem Release WoW ganz neu starten.

### F-108 Soft-Reserves: Vorschau im Import-Fenster und Hard-Reserve-Ansage
- Version: 2.41.0
- Status: gebaut
- Prüfung: Wenn du in der Offiziersansicht auf der Seite Soft-Reserves "Importieren" klickst und den Beispielcode `eNpljzFPxDAMhf+L5wxNVdoj27EwggSIAXVwa1dEpMnJSVmq/ncSDkErMsXv6X1+XmHmhIQJwaxgCQzgoOuRQMEojInpnMDo7la3N1V+CpYLHWX9LQtaekooKf46bd0U590SsQczoYusgGwcg9CLuLwMNgUxTEk4snxyBPO2gseZs3f2HksNhzHr8CiWY8qCD6nY+XdxS3zwJZXX2MTzNV/O0KeTbja1H/oy/rDvwrBDv6KIDfLHfkb/ceDrf/yu6tqM7PN9KHTof/XrqlEwZaqBe+uId81Lagh+iRKcK5l++wJJR3km` einfügst, dann steht nach einem Moment unter dem Textfeld "Gargul-Code erkannt: 3 Reservierungen, 1 Hard-Reserve …", darunter der Kasten "Im Raid ohne Reserve" (ohne Raid und ohne aufgezeichneten Raid: "Kein Raid zum Abgleichen.") und die Liste "Vorschau" mit "2 Raider": oben rot umrandet "Hard-Reserves" mit einem Item-Symbol und "für Gilde", darunter Anna mit einem Symbol mit "2x" und Bob mit einem Symbol.
- Prüfung: Wenn du mit der Maus auf ein Item-Symbol gehst, dann zeigt der Tooltip das Item (beim Hard-Reserve dazu "Hard-Reserve für Gilde"), und Shift-Klick setzt den Link in die Chatzeile.
- Prüfung: Wenn du das Textfeld leerst und "Übernehmen" klickst, dann steht unten "Nichts eingefügt. Die geladene Liste bleibt; "Leeren" löscht sie.", und die geladene Liste bleibt.
- Prüfung: Wenn keine Liste geladen ist und du "Importieren" klickst, dann steht der Hilfetext ganz da (zwei Zeilen) und das Textfeld füllt das Fenster; nach dem Einfügen einer Liste wird es klein und die Vorschau steht darunter.
- Notiz: Braucht: Raid (ab 2026-11-04, D-32): Wenn du im Raid eine Liste einfügst, dann stehen im Kasten "Im Raid ohne Reserve · N" die Raidmitglieder ohne Reserve in Klassenfarbe, und "Erinnern (N)"/"Im Raid posten" gehen erst nach "Übernehmen". Wenn du im Raid übernimmst, dann stehen im Raidchat "Soft-Reserves geladen: N Reservierungen von M Raidern. '!sr' an … flüstern zeigt deine." und, mit Hard-Reserves, "Hard-Reserves: [Item] für …"; der Chip "Ansagen" in der Hard-Reserve-Zeile sagt es noch einmal.
- Notiz: Spec docs/specs/2026-10-17-softres-teilen-vorschau.md, Teil B; DECISIONS D-53. Fenster jetzt UI/SoftResImport.lua (560 × 614). Einstellung Soft-Reserves "Beim Übernehmen im Raid ansagen" (an); Englisch dazu mit "Rundenansage auch auf Englisch".

### F-319 Raid-Beute: alle Items der Forever-Raids
- Version: 2.156.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du in der Boss-Ansicht von Barrow Deeps Torment of the Sayaad, Del'lynar Songwood, Sonya Darkhallow oder Umbrinoth öffnest, dann steht dort ihre Beute (vorher leer).
- Prüfung: Wenn du eine SR-Runde für Barrow Deeps oder Hyjal startest, dann hat jeder Boss Items, und unter Trash stehen die Raid-Rezepte.
- Notiz: DECISIONS D-239; Quelle LootReserve (MIT) als fünfte offene Quelle. Items ohne Werte holt der Gear-Scan nach (/amisia scan gear).

### F-318 Soft-Reserves: Alte Raids
- Version: 2.155.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn eine SR-Runde beendet ist und ein Raider die Gruppe verlässt, dann sind nach 2 Minuten unter "Items" und "Raider" keine SRs mehr, und im Tooltip steht kein SR.
- Prüfung: Wenn du danach auf der Seite Soft-Reserves "Alte Raids" öffnest, dann steht dort der Raid mit Datum, Anzahl und Leiter, darunter wer welches Item reserviert hatte; ein Klick klappt ihn zu.
- Prüfung: Wenn ein Offizier bei einem alten Raid "Laden" klickt, dann ist er wieder die aktuelle Liste.
- Prüfung: Wenn ein Offizier allein eine Liste importiert, dann bleibt sie unter "Items", bis sie im Raid war.
- Prüfung: Wenn unter "Alte Raids" ein reserviertes Item vergeben wurde, dann steht daneben "bekam: <Name>"; "Entfernen" löscht einen alten Raid nach einer Rückfrage; wer sich mit einer noch laufenden eigenen Runde ausserhalb einer Gruppe einloggt, wird gefragt, ob sie endet.
- Notiz: Spec docs/specs/2026-12-17-alte-raids.md, DECISIONS D-238 (mit Nachtrag: bekam, Entfernen, Link, Login-Frage). Die letzten 10 Raids.

### F-428 SR-Runde übernehmen, wenn die Lootleitung weg ist
- Version: 2.185.0
- Status: im Spiel geprüft (2027-01-01)
- Braucht: Raid
- Prüfung: Wenn der Leiter einer offenen SR-Runde offline geht, dann steht bei dir als Offizier im SR-Fenster "Runde übernehmen", und nach etwa 20 s sagt eine Chatzeile, dass du übernehmen kannst.
- Prüfung: Wenn du klickst und "Übernehmen" bestätigst, dann führst du nach etwa 3 s die Runde, "Alle SRs" zeigt alle Reservierungen, und im Raidchat steht "SR-Runde jetzt bei <du>".
- Prüfung: Wenn der alte Leiter zurückkommt, dann sagt sein Chat "<du> hat sie übernommen, während du weg warst", und er reserviert wie jeder Raider.
- Prüfung: Wenn der Leiter da ist, dann gibt es "Runde übernehmen" nirgends, und "Übergeben..." geht wie bisher.
- Notiz: Spec docs/specs/2027-01-01-sr-uebernahme.md, DECISIONS D-327. Verdeckte Runden lassen sich nicht übernehmen; offline sperrt ihr Leiter keine neue Runde mehr. Der alte Leiter gibt nur mit dieser Version von selbst auf.

### F-317 SR-Runde übergeben
- Version: 2.154.2
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn der Leiter einer offenen SR-Runde im SR-Fenster "Übergeben..." klickt, dann stehen im Menü in Klassenfarbe nur Offiziere, der Raidleiter und der Plündermeister mit aktuellem Amisia (mit dieser Rolle dahinter), kein Anführer einer Fünfergruppe, der nur Raider ist; darunter grau, wer dürfte, aber kein oder ein zu altes Amisia hat, und wenn es niemand kann, "gerade niemand"; von selbst fragt Amisia nur, wenn der Gruppen- oder Raidanführer wechselt und der Neue auch Plündermeister ist (oder es keinen gibt), nicht wenn jemand beitritt.
- Prüfung: Wenn der Neue "Übernehmen" klickt, dann hat er im SR-Fenster "SRs schließen" und "Beenden", "Alle SRs" zeigt dieselben Reservierungen, und im Raidchat steht "SR-Runde jetzt bei <Neu>".
- Prüfung: Wenn ein Raider danach im SR-Fenster reserviert, dann landet es beim Neuen, der Alte hat keine Leiter-Knöpfe mehr, und wer danach in den Raid kommt, sieht die Runde mit allen SRs (auch wenn der Neue nur Plündermeister ist).
- Prüfung: Wenn ein Raider ohne Amisia danach dem Alten `!sr [Item]` flüstert, dann antwortet der Alte mit dem Hinweis auf den Neuen.
- Prüfung: Wenn der Neue "Ablehnen" klickt, dann führt der Alte die Runde weiter und sieht "<Name> hat die SR-Runde nicht übernommen".
- Notiz: Spec docs/specs/2026-12-16-sr-uebergabe.md, DECISIONS D-237 (Nachtrag 2026-12-17: nur noch über den Knopf, nur an Offizier, Raidleiter oder Plündermeister). Gebaut in 2.154.0, so geändert in 2.154.1; die Frage beim Wechsel des Anführers in 2.154.2.

### F-316 Soft-Reserves: frische Liste je Raidtag, nur der Raid, live bei allen
- Version: 2.153.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn deine Soft-Reserve-Liste älter als 14 Stunden ist, dann steht auf der Seite Soft-Reserves "Die Liste vom ... ist abgelaufen", im Tooltip der Items steht kein SR mehr, und "Wieder laden" holt sie zurück.
- Prüfung: Wenn ein Raider mit SRs den Raid verlässt, dann steht er im SR-Fenster grau mit "(nicht im Raid)", und "SRs schließen" fragt, ob seine Reservierungen entfernt werden.
- Prüfung: Wenn ein anderer Offizier eine SR-Runde laufen hat und du Plündermeister wirst, dann zeigt dein Roll-Fenster die SRs dieser Runde schon, bevor sie geschlossen ist.
- Notiz: DECISIONS D-236. Die Übergabe der Runde selbst an einen anderen Leiter folgt als eigener Schritt.

### F-315 SR-Runde unter Last
- Version: 2.152.1
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn viele Raider im SR-Fenster gleichzeitig reservieren, dann steht bei jedem nach wenigen Sekunden "Reserviert" (kein langes "wartet ...") und unter "Alle SRs" die Reservierungen aller.
- Notiz: DECISIONS D-233 Nachtrag 2026-12-16 (Last). Raider mit älterer Version sehen bei Erfolg bis zu 30 s "wartet".

### F-314 SR-Runde: gelber SR-Fenster-Knopf, keine zweite Runde
- Version: 2.152.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn eine SR-Runde läuft, dann steht auf der Seite Soft-Reserves "SR-Fenster" als gelber Knopf neben dem grünen "SR-Runde starten".
- Prüfung: Wenn ein anderer Offizier eine SR-Runde gestartet hat, dann ist bei dir "SR-Runde starten" ausgegraut und der Tooltip sagt "Die SR-Runde von <Name> läuft noch"; nach ihrem "Beenden" geht er wieder.
- Prüfung: Wenn du in einen Raid mit laufender SR-Runde kommst, dann siehst du nach spätestens einer Minute im SR-Fenster unter "Alle SRs" die Reservierungen der anderen.
- Notiz: DECISIONS D-233 Nachtrag 2026-12-16.

### F-313 Würfel-Fenster auch in der 5er-Gruppe
- Version: 2.151.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du als Gruppenleiter (Offizier, Offiziersansicht) in einer 5er-Gruppe eine Runde startest (Alt-Klick oder ins Roll-Fenster ziehen), dann geht bei allen Mitgliedern mit Amisia das Würfel-Fenster mit Mainspec/Offspec/Passen auf, und bei dir auch.
- Prüfung: Wenn ein Mitglied im Würfel-Fenster "Mainspec" klickt, dann steht sein Wurf in deinem Roll-Fenster.
- Notiz: DECISIONS D-38 Nachtrag 2026-12-16. Vorher ging das Fenster nur im Raid auf.

### F-312 Soft-Reserves: SR-Fenster als grüner Knopf
- Version: 2.150.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn eine SR-Runde läuft, dann steht auf der Seite Soft-Reserves "SR-Fenster" als grüner Knopf wie "SR-Runde starten", und ein Klick öffnet und schließt das SR-Fenster.
- Notiz: Nachtrag zu F-309 (Nutzer 2026-12-16).

### F-311 SR-Runde: eigene Items und gerahmte Knöpfe
- Version: 2.149.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du im Startfenster der SR-Runde bei Hyjal Summit "Eigene Items" klickst und ein Rezept aus den Taschen hineinziehst, dann steht es in der Liste, und nach "Fertig" steht dort "1 Items · ändern".
- Prüfung: Wenn die Runde läuft, dann sehen alle Raider mit Amisia links "Eigene Items" mit dem Rezept und können es reservieren.
- Prüfung: Wenn du während der Runde unten "Eigene Items" klickst und ein Item entfernst, dann fehlt es nach "Fertig" auch bei den Raidern.
- Prüfung: Wenn du das SR-Fenster und das Roll-Fenster öffnest, dann stehen "Raider", "Abbrechen", "Nochmal", "Ergebnis ansagen" und "Noch zu verrollen" in einem dunklen Feld mit goldenem Rahmen, der unter der Maus hell wird.
- Notiz: DECISIONS D-235. Für Items, die Amisia beim Raid nicht kennt (die neuen Rezepte von Hyjal Summit und Barrow Deeps); je Raid gemerkt.

### F-310 Roll-Fenster: Noch zu verrollen und Items hineinziehen
- Version: 2.148.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn als Lootleitung das Lootfenster offen ist und keine Runde läuft, dann steht im Roll-Fenster "Noch zu verrollen (N)" mit den Items, gleiche mit "x2", und ein Klick auf eins startet seine Runde.
- Prüfung: Wenn eine Runde beendet ist und noch Items übrig sind, dann bringt der Link "Noch zu verrollen (N)" oben rechts die Liste zurück, "Zur Runde" wieder die Würfe.
- Prüfung: Wenn du ein Raid-Item aus deinen Taschen (noch handelbar) auf das Roll-Fenster ziehst, dann startet seine Runde, und das Item hängt nicht mehr am Mauszeiger.
- Prüfung: Wenn das Lootfenster zu ist und ein Raid-Drop mit Handelszeit in deinen Taschen liegt, der noch niemandem vergeben ist, dann steht er in der Liste mit "Taschen · noch 1:12 h".
- Notiz: DECISIONS D-234. Items, die beim Anlegen binden, zeigen keine Handelszeit und fehlen in der Liste.

### F-309 SR-Fenster: Raider reservieren selbst im Spiel
- Version: 2.147.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn die Lootleitung im Raid auf der Seite Soft-Reserves "SR-Runde starten" klickt und Barrow Deeps mit 2 SRs startet, dann steht die Ansage im Raidchat und bei jedem Raider mit Amisia öffnet sich das SR-Fenster mit den Bossen links.
- Prüfung: Wenn ein Raider im SR-Fenster ein Item reserviert, dann steht es bei ihm nach höchstens 3 s als "Reserviert", oben "Noch 1 von 2 frei", und bei der Lootleitung auf der Seite Soft-Reserves.
- Prüfung: Wenn ein Raider ein drittes Item reservieren will, dann sagt das Fenster "Du hast schon 2 von 2" und nichts ändert sich.
- Prüfung: Wenn ein Raider ohne Amisia `!sr [Item]` flüstert, während die Runde offen ist, dann bekommt er die Antwort "Reserviert: [Item] (1 von 2)" und steht in der Liste.
- Prüfung: Wenn die Runde geschlossen ist und das Item droppt, dann steht der Raider im Roll-Fenster als SR vorn.
- Notiz: Spec docs/specs/2026-12-15-sr-fenster.md. Nachtrag (nach 2.146.0): auch in einer Gruppe startbar (läuft beim Umwandeln im Raid weiter), je Raid "Trash" und "Rezepte" nach Beruf, "Abbrechen" bei falschem Raid, Hard-Reserves je Raid im Startfenster (niemand kann sie reservieren), Knopf "Raider" (wer fertig ist), Fenstergröße am Griff; D-233 Nachträge. Lootleitung startet eine SR-Runde, Raider reservieren im Fenster oder mit `!sr [Item]`; die Liste ist danach die normale Soft-Reserve-Liste.

### F-109 Soft-Reserves: Klassen-Abgleich
- Version: 2.41.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn auf softres.it bei einem Raider eine andere Klasse steht als im Raid, dann steht in der Vorschau des Import-Fensters orange "Klasse: softres <Klasse>, im Raid <Klasse>", in der Ansicht "Abgleich" der Seite die Zeile "Klasse: <Name>" mit "Klasse passt nicht: …" und in der Zeile darüber "1 Klasse falsch".
- Prüfung: Wenn ein Name auf softres.it einen Tippfehler hat, dann steht bei ihm "Name unklar, gemeint:" mit einem Vorschlag; ein Raidmitglied der Klasse von softres.it steht dabei vorne.
- Notiz: Spec docs/specs/2026-10-17-softres-teilen-vorschau.md, Teil C. Die Klasse kommt aus dem Gargul-Code oder der CSV-Spalte "Raider Class"; ein Hinweis, nichts wird gesperrt.

### F-097 Gruppen-Prüfung
- Version: 2.28.0
- Status: gebaut
- Prüfung: Wenn du außerhalb des Kampfes `/amisia selbsttest gruppe` eingibst, dann steht im Chat sofort "Spieler 'Niemand Nirgends' nicht gefunden." (oder die Meldung deines Clients), nach etwa 2 Sekunden noch einmal, und nach etwa 6 Sekunden "Gruppen-Prüfung: Einladen aus dem Tastendruck Spieler nicht gefunden, aus einem Timer ...; N Raid-IDs; Buffs ...; Haltbarkeit ... %; Itemstufe ...; Verzauberungen ...; freie Talentpunkte ...; N Problem(e). Bericht im Fenster." (`/amisia selftest group` auf englischen Clients).
- Prüfung: Wenn du vorher ein Fläschchen oder Essen nimmst, dann listet der Bericht unter "Auren" die Buffs mit Zauber-ID und Dauer und unter "Lange Buffs (Fläschchen, Elixier, Essen?)" diesen Buff; unter "Haltbarkeit" steht jedes angelegte Item mit "aktuell/maximal (Prozent)", unter "Ausrüstung" je Item "Verzauberung im Link ..., Zeile Typ 15: ..." und "Zeilenarten gesehen: ...".
- Prüfung: Wenn du diese Woche in einem Dungeon oder Raid gespeichert bist, dann stehen unter "Raid-IDs" "UPDATE_INSTANCE_INFO: 1-mal nach RequestRaidInfo" und je Raid-ID Name, ID, Schwierigkeit, gesperrt und Reset mit Datum.
- Prüfung: Wenn du im Kampf (an einer Übungspuppe) `/amisia selbsttest gruppe` eingibst, dann wird niemand eingeladen ("übersprungen (im Kampf)"), und unter "Auren" steht, wie viele Buffs jetzt geheim sind.
- Notiz: Prüfungen 10 und 11 der Spec 2026-10-10 (Teil C) und die Datenquellen der Spec 2026-10-12 (Raid-Check, Raid-IDs), allein; Prüfung 13 (Sortieren) und Umwandeln brauchen einen Raid, der Befehl schlägt dafür nur die Funktionen nach. Den Bericht bitte an uns, danach werden Einladen/Sortieren (F-084) und der Raid-Check gebaut. Lädt nur den Namen ein, den es nicht gibt; wandelt nie um, sortiert, befördert und startet keinen Bereitschaftscheck.

### F-098 Raid-Check: Buffs & Verbrauch, Ausrüstung
- Version: 2.29.0
- Status: gebaut
- Prüfung: Wenn du als Vulo Hunt (Offiziersansicht) mit einem Fläschchen und Essen ("Satt") im Reiter Raid die Seite "Raid-Check" öffnest (oder `/amisia raidcheck` eingibst), dann steht in "Buffs & Verbrauch" deine Zeile mit den Icons bei Fläschchen und Essen (F-362), deiner Amisia-Version und oben "Es fehlt nichts." (ohne Essen ist "Essen" rot "fehlt" und oben "Es fehlt: 1 Essen"); die Maus auf der Zeile zeigt das Fläschchen und das Essen mit Restzeit.
- Prüfung: Wenn du "Ausrüstung" wählst, dann zeigt deine Zeile Itemstufe, niedrigste Haltbarkeit (rot unter 30 %, orange unter 50 %, dahinter in Klammern die Zahl der Items unter 30 %), die Zahl leerer und unverzauberter Plätze (die Maus auf der Zeile nennt sie: Rücken, Brust, Handgelenke, Hände, Füße, Waffenhand, Schild) und freie Talentpunkte wie dein Charakter- und Talentfenster (unter Stufe 60 grau).
- Prüfung: Wenn du an einer Übungspuppe im Kampf "Prüfen" klickst, dann sagt der Chat "Nicht im Kampf.", oben steht orange "Im Kampf: Werte von HH:MM", "Prüfen" ist grau und nichts wird gesendet.
- Prüfung: Wenn du als Vulo Pala (kein Offizier) `/amisia raidcheck` eingibst, dann gibt es keine Seite "Raid-Check", aber der Chat zeigt deine eigene Zeile "Raid-Check: Fläschchen ... · Elixiere ... · Essen ... · Haltbarkeit ... · Itemstufe ... · leer: ... · unverzaubert: ... · freie Talentpunkte ..." und deine Raid-IDs; in den Einstellungen "Raid-Check" stehen nur "Auf Raid-Check antworten" und "Raid-IDs der Gilde mitteilen".
- Prüfung: Wenn du als Vulo Hunt in den Einstellungen "Raid-Check" "Chatzeile \"Es fehlt\" anbieten" einschaltest, dann steht auf der Seite neben "Prüfen" der Knopf "Im Raid-Chat sagen" (ohne Raid grau); ausgeschaltet fehlt er.
- Notiz: Braucht: Gruppe/Raid (ab 2026-11-04, D-32): Wenn ein Raider mit Amisia im Raid ist und du "Prüfen" klickst (oder einen Bereitschaftscheck startest), dann steht nach höchstens 5 Sekunden seine Haltbarkeit und Itemstufe unter "Ausrüstung"; ein Raider ohne Amisia hat "-" und "Ohne Amisia: nur Buffs." im Tooltip; ein Raider außer Sicht zeigt seine eigenen Angaben mit "*". Wenn die Chatzeile an ist und du "Im Raid-Chat sagen" klickst, dann steht im Raid-Chat "Amisia Raid-Check: Es fehlt: Fläschchen: ... · Essen: ... · Haltbarkeit unter 30 %: ..."; im Bosskampf ist der Knopf grau.
- Notiz: Spec docs/specs/2026-10-12-raid-check.md, Teile A und B; DECISIONS D-46. Nachrichten XQ/XA; die Listen (Fläschchen, Elixiere, Essen, Klassen-Buffs) kommen aus den Client-Tabellen (tools/build_raidcheck.py, Data/RaidCheckData.lua); die verzauberbaren Plätze aus der festen Liste, bis `tools/export_db2.ps1` die Tabelle SpellEquippedItems geliefert hat. Klassen-Buffs zählen nur, wenn die Klasse im Raid ist (Willenskraft nur, wenn jemand sie trägt).

### F-099 Raid-IDs von Mains und Twinks
- Version: 2.29.0
- Status: gebaut
- Prüfung: Wenn Vulo Pala eine Raid- oder Dungeon-ID hat (einen Boss getötet) und du danach als Vulo Hunt einloggst und auf der Seite "Raid-Check" "Raid-IDs" wählst, dann steht oben die Instanz (z. B. "Geschmolzener Kern: 1 frei · 1 gesperrt · N unbekannt"), Vulo Pala rot "gesperrt (4/10, Reset Mi 05:00)" und Vulo Hunt grün "frei"; steht Vulo Pala in der Twink-Liste, dann steht Vulo Pala eingerückt unter Vulo Hunt, und die Maus auf Vulo Pala nennt "Freie Twinks: Vulo Hunt".
- Prüfung: Wenn der Reset der ID vorbei ist, dann steht Vulo Pala wieder grün "frei" (spätestens nach dem nächsten Login).
- Prüfung: Wenn du "nur frei" oder "nur Stufe 60" anklickst, dann verschwinden die gesperrten Namen bzw. Vulo Pala (Stufe unter 60); "Raid-IDs abfragen" sagt im Chat "Raid-IDs: die Gilde ist gefragt, ..." und ist danach 5 Minuten grau.
- Prüfung: Wenn du auf der Seite Aufstellung eine Liste mit Vulo Pala und Vulo Hunt hast, dann steht neben "Abgleich"/"Planer" die Auswahl "ID: <Instanz>" und in der Spalte "ID" bei Vulo Pala ein rotes, bei Vulo Hunt ein grünes "ID"; "Raid-ID: aus" nimmt die Zeichen weg.
- Prüfung: Wenn du als Vulo Pala `/amisia raidcheck` eingibst, dann stehen im Chat "Raid-IDs Vulo Hunt: keine" und "Raid-IDs Vulo Pala: <Instanz> 4/10, Reset ..." (die Charaktere dieses Kontos).
- Notiz: Braucht: Gilde (ab 2026-11-04, D-32): Wenn ein Gildenmitglied mit Amisia eine ID hat und du "Raid-IDs abfragen" klickst, dann steht es nach höchstens 30 Sekunden mit seinen Twinks in der Liste (von einem anderen Charakter seines Kontos gemeldet: grau "laut <Name>"); auf der Seite Aufstellung trägt jeder Name ein grünes oder rotes "ID", und der Tooltip nennt die freien Twinks seines Mains.
- Notiz: Spec docs/specs/2026-10-12-raid-check.md, Teil C; DECISIONS D-46. Nachrichten IV/IQ, gespeichert in AmisiaDB.raidcheck. Einstellung "Raid-IDs der Gilde mitteilen" (an); nur Offiziere sehen die Raid-IDs anderer, jeder seine eigenen (`/amisia raidcheck`). Die Reset-Zeit ist die, die das Spiel pro ID nennt (Forevers Regeln sind vor 2026-12-09 unbekannt, Prüfung 17 der Spec).

## Addon: Gilde
### F-262 Gilde abfragen: Rezepte der Gilde per Knopf, alle 30 Minuten
- Version: 2.126.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du auf der Seite Berufe in der Übersicht "Gilde abfragen" klickst, während Gildenmitglieder mit Amisia online sind, dann sagt der Chat "Gilde nach Rezepten gefragt: die Antworten kommen in der nächsten Minute.", und nach etwa einer Minute stehen ihre Berufe auf der Seite Berufe (Gilde).
- Prüfung: Wenn du danach wieder auf die Übersicht schaust, dann heißt der Knopf "Gilde abfragen (30 Min.)", ist grau und zählt die Minuten herunter; nach 30 Minuten geht er wieder.
- Prüfung: Wenn du in einem Dungeon "Gilde abfragen" klickst, dann sagt der Chat, dass die Frage wartet, der Knopf heißt "Frage wartet", und die Frage geht, sobald du draußen bist.
- Prüfung: Wenn du `/amisia hersteller fragen` eingibst, dann passiert dasselbe wie beim Knopf.
- Notiz: DECISIONS D-174 (Nachtrag 2026-12-04). Keine neue Nachricht, kein neuer gespeicherter Schlüssel: der Knopf stellt die Frage des Logins (`PH`) sofort; ein Mitglied antwortet demselben Fragenden jetzt einmal in 30 Minuten statt einmal in der Stunde (ältere Versionen weiter stündlich). Ohne Spec (README: kleine Erweiterung ohne neue Daten oder Nachrichten).

### F-240 Rezepte der Gilde schneller und vollständiger
- Version: 2.113.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du Amisia neu installierst und dich einloggst, während Gildenmitglieder mit Amisia online sind, dann siehst du nach höchstens 5 Minuten deren Berufe auf der Seite Berufe (Gilde).
- Prüfung: Wenn ein Mitglied gerade offline ist, das ein anderes Online-Mitglied in den letzten 14 Tagen gehört hat, dann siehst du nach höchstens 5 Minuten auch dessen Berufe, mit "laut <Name>".
- Prüfung: Wenn dieses Mitglied später selbst online kommt, dann verschwindet "laut <Name>" und es steht sein eigener Stand da.
- Prüfung: Wenn du dich zweimal am selben Tag einloggst, dann fragt Amisia beim zweiten Mal nicht noch einmal.
- Notiz: Spec docs/specs/2026-11-27-rezepte-abgleich.md (freigegeben 2026-11-27).

### F-239 Vorlagen im Ausrüstungsplaner
- Version: 2.113.0
- Status: gebaut
- Prüfung: Wenn du im Planer "Vorlagen" > "Stufe 40" wählst, dann steht an jedem Platz mit einem Item bis Stufe 40 dieses Item als deine Wahl, und das Modell trägt sie.
- Prüfung: Wenn du schon eigene Wahlen hast und "Pre-Raid (BiS)" wählst, dann fragt Amisia erst; mit "Nein" bleibt alles.
- Prüfung: Wenn du "Leere Plätze füllen" wählst, dann bleiben deine Wahlen, und nur die Plätze ohne eigene Wahl bekommen eine.
- Prüfung: Wenn du als Magier "WoWSims Forever: Arkan Pre-BiS" wählst, dann stehen die Items dieses Sets an ihren Plätzen; was dein Client nicht kennt, nennt die Chatzeile als "passen nicht".
- Prüfung: Wenn du unter "Liste einfügen ..." eine Liste mit Item-Links und einer Zeile Unsinn einfügst, dann erkennt die Vorschau die Links, nennt die Unsinnszeile als unbekannt, und "Übernehmen" setzt nur die erkannten.
- Notiz: Spec docs/specs/2026-11-27-vorlagen.md (freigegeben 2026-11-27).

### F-238 Gildenbank-Protokoll und Zählung mit der Gilde abgleichen
- Version: 2.112.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Offizier die Gildenbank öffnet und neue Einträge liest, dann stehen sie beim zweiten Spieler unter Gildenbank > Protokoll, mit "Gemeldet von <Offizier>" im Tooltip und "Abgeglichen mit der Gilde · zuletzt von <Offizier>" unter den Filtern.
- Prüfung: Wenn danach ein zweiter Offizier die Bank öffnet, dann steht beim dritten Spieler jeder Eintrag nur einmal.
- Prüfung: Wenn ein Spieler einloggt, der offline war, während ein Offizier an der Bank war, dann hat er nach etwa einer Minute dessen Einträge; ein Klick auf "Jetzt abgleichen" unter Gildenbank > Protokoll fragt sofort ("Offiziere gefragt" im Chat, ein zweiter Klick gleich danach sagt, wann es wieder geht).
- Prüfung: Wenn ein Offizier die Gildenbank zählt, dann zeigt Gildenbank > Bestand beim zweiten Spieler "Gezählt am ... von <Offizier> ... · erhalten von <Offizier>".
- Prüfung: Wenn du unter Einstellungen > Gildenbank "Gildenbank-Protokoll mit der Gilde abgleichen" ausschaltest, dann zeigt das Protokoll "Abgleich mit der Gilde ist aus" und es kommt nichts mehr an.
- Notiz: DECISIONS D-171, Spec `docs/specs/2026-11-26-gildenbank-abgleich.md` (Nutzer 2026-11-26: "ja bau"). Senden nur Offiziere (die Tab-Rechte fremder Ränge sind nicht prüfbar); TBC und Forever (Era hat keine Gildenbank). Nachrichten BE, BQ, BH, BC. Nachtrag 2026-11-26 nach einer Prüfung der Logik: Abholung nach Tagen und Horizont des Fragenden, Budget je Fragendem, Halten bei unlesbarem Roster, Link "Jetzt abgleichen". Nachtrag 2 2026-11-27 nach der zweiten Prüfung: Zeiger in der Abholung (große Tage, kein Eintrag doppelt), eine Prüfung je Absender, Plätze frei bei abgelehnten Sätzen, Nachfrage nach einer langen Sperre, Budget nach Teilen und nur nach einem Angebot. Nachtrag 3 2026-11-27 nach der dritten Prüfung: keine leeren Runden in einem bekannten Tag, Sperre nur ohne Rest und nicht für "Jetzt abgleichen", eingefrorene Liste je Abgleich, Frage nach der Sperre verteilt, eigene Runden je Offizier, frische Frage vor dem Wechsel, Rand zu Comms Byte-Grenze.

### F-237 Seite Amisia-Versionen: wer Amisia hat und welche Version
- Version: 2.111.0
- Status: gebaut
- Prüfung: Wenn du Gilde > Amisia-Versionen öffnest, dann stehen dort du und alle, deren Amisia sich gemeldet hat, mit Version, Modulen, Sprache und Ansicht, und oben "N mit Amisia · ...".
- Prüfung: Wenn du "Gilde fragen" klickst und 20 Sekunden wartest, dann stehen Mitglieder, die online sind und nicht antworteten, unter "Ohne Amisia" mit "kein Amisia?"; die übrigen ohne Hallo mit "nichts gehört".
- Prüfung: Wenn du auf "Veraltet" klickst, dann stehen nur die älteren Versionen da, orange; ein Klick auf den Kopf "Version" sortiert nach Version, ein zweiter dreht um.
- Prüfung: Wenn du auf "Über und Befehle" auf "Alle Versionen" klickst, dann öffnet sich die Seite Amisia-Versionen.
- Prüfung: Wenn du im Raid "Raid fragen" klickst, dann stehen nach 10 Sekunden die Raidmitglieder ohne Amisia grau mit "kein Amisia?".
- Notiz: DECISIONS D-170, Spec `docs/specs/2026-11-25-amisia-versionen.md` (Nutzer 2026-11-25: "Eigene Seite"). Alle Clients (Reiter Gilde, auch TBC/Era); die Liste auf "Über und Befehle" ist jetzt eine Zeile mit Link.

### F-424 Update-Hinweis an Spieler mit alter Version (nur Ersteller)
- Version: 2.183.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du mit Vulo Vultrox Gilde > Amisia-Versionen öffnest, dann steht rechts oben vor "Raid fragen" der Link "Update-Hinweis"; auf einem anderen Charakter fehlt er.
- Prüfung: Wenn du ihn klickst und "Hinweis senden" bestätigst, dann steht nach etwa 17 Sekunden bei jedem, der online ist und noch eine alte Version hat, eine Zeile von Amisia im Chatfenster (kein Flüstern): vor 2.183.0 "Deine Version ist zu alt ... Bitte aktualisieren.", danach der Hinweis auf CurseForge.
- Prüfung: Wenn du gleich danach mit der Maus auf den Link gehst, dann ist er grau und nennt, wie viele schon benachrichtigt wurden.
- Prüfung: Wenn du den Hinweis ein zweites Mal schickst, während schon Benachrichtigte online sind, dann nennt der Chat beide Zahlen ("geht an 2 Spieler. Schon in den letzten 12 Stunden benachrichtigt: 16."), und der Tooltip einer Zeile sagt "Update-Hinweis bekommen: ..." mit der Uhrzeit.
- Notiz: DECISIONS D-323. Jeder Spieler höchstens einmal in 12 Stunden. Die zweite Zahl und der Tooltip kamen nach 2.183.0 (Nutzer 2026-12-30: "wir haben jetzt nur 2, bekommen die Nachricht").

### F-345 Händlergunst: Kisten, Handwerksaufträge und Berufs-Spezialisierungen
- Version: 2.162.0
- Status: gebaut
- Prüfung: Wenn du unter Berufe > Händlergunst "Kisten" wählst, dann stehen 30 Kisten nach Stufe, jede mit ihren Bündeln, Mengen und der Gunst, und eine Kiste aus deinen Taschen steht oben.
- Prüfung: Wenn du von einem Bündel genug in Taschen oder Bank hast, dann ist seine Zeile grün.
- Prüfung: Wenn du "Handwerksaufträge" wählst, dann steht jeder Auftrag mit Item, Rang, Kunde und Zone; ein Klick auf die Zeile setzt den Wegpunkt zum Kunden.
- Prüfung: Wenn ein Gildenmitglied das verlangte Item herstellen kann, dann steht sein Name beim Auftrag.
- Prüfung: Wenn du unter Ingenieurskunst oben rechts "Spezialisierung" klickst, dann siehst du Gnomen- und Goblin-Ingenieur mit den Quests deiner Fraktion; hast du eines gelernt, ist es markiert und das andere ausgegraut.
- Notiz: Spec `docs/specs/2026-12-21-kisten-auftraege-spezialisierungen.md` (freigegeben 2026-12-21); DECISIONS D-254. Ruf je Auftrag misst Amisia beim Abgeben; die Fraktion eines Auftrags nennt keine Quelle (alle für beide). Auch `/amisia berufe kisten` und `/amisia berufe handwerk`.

### F-233 Berufe der Gilde: Übersicht, Material-Suche, Rezept-Wunsch
- Version: 2.107.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du Berufe öffnest und kein Beruf gewählt ist, dann zeigt jede Kachel unter "Alle Berufe" die Zeile der Gilde mit Mitgliedern, Höchstrang und "Rezepte in der Gilde: N von M".
- Prüfung: Wenn du einen Beruf mit "Gilde: Kann niemand" filterst, dann bleiben nur Rezepte, die kein Gildenmitglied mit Amisia kann, und "N von M Rezepten" stimmt mit der Kachel überein.
- Prüfung: Wenn du auf "Aus Material" schaltest und "Thorium" suchst, dann stehen alle Rezepte, die einen Thoriumbarren brauchen, mit Beruf und Menge.
- Prüfung: Wenn du bei einem Rezept die Glocke klickst und ein Gildenmitglied mit Amisia es später lernt, dann meldet der Chat "<Name> kann jetzt [Rezept]." einmal, und der Block "Gesucht" nennt den Namen.
- Prüfung: Wenn du mit der Maus auf ein Material gehst und die Tooltip-Zeile an ist, dann steht dort "Material für N Rezepte".
- Notiz: Spec docs/specs/2026-11-23-gilde-berufe-uebersicht.md (freigegeben 2026-11-23).

### F-242 Gebundene Materialien der Gilde
- Version: 2.116.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied mit Amisia eine Dämonische Rune in Tasche oder Bank hat, dann steht sie binnen etwa 4 Minuten nach seinem Login in den Rezept-Details eines Rezepts, das sie braucht, unter "Gebunden in der Gilde".
- Prüfung: Wenn du mit der Maus auf eine Dämonische Rune gehst und jemand in der Gilde welche hat, dann nennt der Tooltip "Gebunden in der Gilde: <Name> <Menge>".
- Prüfung: Wenn das Mitglied seine Runen verbraucht (und danach die Bank öffnet, falls sie dort lagen), dann ist es binnen 5 Minuten aus der Zeile verschwunden.
- Prüfung: Wenn deine Route ein gebundenes Material braucht und jemand in der Gilde es hat, dann steht in der Einkaufsliste "gebunden, in der Gilde: <Name> <Menge>".
- Prüfung: Wenn du "Gebundene Materialien mit der Gilde teilen" ausschaltest, dann geht von dir keine Meldung mehr an die Gilde.
- Notiz: Spec docs/specs/2026-11-28-gebundene-materialien.md (freigegeben 2026-11-28); DECISIONS D-177. Neue Datei: nach dem Release WoW ganz neu starten.

### F-244 Hersteller: abwesend
- Version: 2.116.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied, das ein Rezept kann, im Spiel auf abwesend (/afk) oder beschäftigt (/dnd) steht, dann steht es binnen etwa 10 Sekunden in den Rezept-Details orange mit "abwesend" hinter den anderen, die online sind.
- Prüfung: Wenn du bei so einem Rezept "Fragen" klickst und jemand anderes online und nicht abwesend ist, dann geht das Flüstern an ihn.
- Notiz: DECISIONS D-176.

### F-243 Berufsroute: Verkaufswert je Schritt
- Version: 2.116.0
- Status: gebaut
- Prüfung: Wenn du auf Berufe die Route öffnest, dann steht in der zweiten Zeile eines Schritts "Verkauf <Betrag>", was die Produkte beim Händler bringen, und oben neben den Kosten "Verkauf etwa <Betrag>" für die ganze Route.
- Prüfung: Wenn du mit der Maus auf einen Schritt gehst, dessen Materialien alle einen Händlerpreis haben, dann nennt der Tooltip "Verkauf beim Händler" mit der Stückzahl und "Gewinn" oder "Verlust".
- Notiz: DECISIONS D-176. Nur Händlerpreise, kein Auktionshaus.

### F-258 Berufs-Abklingzeiten: Dedicated Study und fehlende Materialien
- Version: 2.124.0
- Status: gebaut
- Prüfung: Wenn ein Charakter das Berufs-Vermächtnistalent "Dedicated Study" hat (auf Deutsch heißt die Zeile so, wie der Client den Zauber nennt), dann steht es auf Berufe > Abklingzeiten unter "Deine Charaktere" als eigene Zeile mit Restzeit und Glocke, und wenn es während des Spiels bereit wird, steht "<Name> ist bereit (<Charakter>)." im Chat, mit Banner und Ton.
- Prüfung: Wenn dir für eine Transmutation oder Mondstoff Material fehlt (Taschen und Bank zusammen), dann steht in ihrer Zeile rot "Es fehlt: 1× Arkanitkristall" (was fehlt, mit Anzahl), der Tooltip der Zeile nennt je Material "hast / brauchst", und mit dem Material in der Tasche steht dort wieder das zuletzt hergestellte Rezept.
- Prüfung: Wenn du dich frisch einloggst (kein `/reload`) und eine solche Abklingzeit bereit ist, dann steht in der Zeile "Amisia: bereit: ..." hinter ihr, was fehlt, z. B. "Transmutation (Name; Es fehlt: 1× Arkanitkristall)"; dasselbe hängt an der Meldung, wenn sie im Spiel bereit wird.
- Notiz: DECISIONS D-191. Das Studium geht nicht an die Gilde (niemand kann es für dich nutzen). Material eines Twinks zählt so, wie er es zuletzt gesehen hat; hat er es nie gezählt, steht nichts.

### F-248 Berufs-Abklingzeiten: auch kurze ab einer Stunde
- Version: 2.119.0
- Status: gebaut
- Prüfung: Wenn ein Alchemist Eisen zu Gold (oder Mithril zu Echtsilber) transmutiert, dann steht auf Berufe > Abklingzeiten bei ihm eine eigene Zeile mit dem Namen des Rezepts und der Restzeit von etwa einer Stunde, mit Glocke.
- Prüfung: Wenn diese Abklingzeit während des Spiels abläuft, dann steht "<Rezept> ist bereit (<Name>)." im Chat wie bei Mondstoff.
- Notiz: DECISIONS D-180 (ändert D-163). Kurze Zeilen gehen nicht an die Gilde (ältere Versionen würden die ganze Nachricht verwerfen); eine kurze Transmutation zählt als Zeile "Transmutation".

### F-241 Hinweis, wenn eine Berufs-Abklingzeit bereit wird
- Version: 2.115.0
- Status: gebaut
- Prüfung: Wenn eine Abklingzeit des gespielten Charakters während des Spiels bereit wird, dann steht binnen 5 Sekunden "<Abklingzeit> ist bereit (<Name>)." im Chat, ein Banner in der Mitte, und ein Ton spielt.
- Prüfung: Wenn das im Kampf geschieht, dann kommt der Hinweis erst, wenn der Kampf vorbei ist, und nur einmal.
- Prüfung: Wenn du auf Berufe > Abklingzeiten die Glocke einer eigenen Zeile ausschaltest, dann kommt für sie kein Hinweis, und die Login-Zeile nennt sie nicht.
- Prüfung: Wenn eine eigene Abklingzeit läuft, dann steht über "Deine Charaktere" "Als Nächstes: <Abklingzeit> (<Name>) in ..." mit der kürzesten Restzeit.
- Prüfung: Wenn du unter Einstellungen > Berufe "Abklingzeit bereit: mit Ton" ausschaltest, dann kommen Chatzeile und Banner ohne Ton.
- Notiz: seit 2.185.0 steht in der Chatzeile und der Login-Zeile das Symbol vor der Abklingzeit, und nur ihr Name ist grün; sind mehrere bereit, steht nach dem Login jede auf einer eigenen Zeile (Nutzer mit Bildern, 2027-01-01).
- Notiz: Spec docs/specs/2026-11-28-abklingzeit-hinweise.md (freigegeben 2026-11-28); DECISIONS D-175. Ein Twink bekommt nur die Chatzeile; was offline bereit wurde, sagt weiter nur die Login-Zeile.

### F-232 Berufs-Abklingzeiten (eigene Charaktere und Gilde)
- Version: 2.107.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du ein Rezept mit Abklingzeit herstellst (z. B. eine Transmutation), dann zeigt Berufe > Abklingzeiten bei deinem Charakter "Transmutation" mit der Restzeit des Spiels (auf eine Minute genau).
- Prüfung: Wenn du dich mit einem Twink einloggst, dann steht unter "Deine Charaktere" auch dein anderer Charakter mit seinem gespeicherten Stand, und ist er bereit, nennt ihn die Login-Zeile.
- Prüfung: Wenn ein Gildenmitglied mit Amisia ein Rezept mit Abklingzeit kann, dann steht es binnen etwa 4 Minuten nach seinem Login unter "Gilde" mit "bereit" oder der Restzeit.
- Prüfung: Wenn du mit der Maus auf einen Arkanitbarren gehst und jemand in der Gilde bereit ist, dann nennt der Tooltip "Bereit in der Gilde: <Namen>".
- Prüfung: Wenn du `/amisia selbsttest` öffnest, dann sagt die Zeile "Abklingzeit eines Rezepts", ob das Spiel die Restzeit auch bei geschlossenem Berufsfenster liefert.
- Notiz: Spec docs/specs/2026-11-23-berufs-abklingzeiten.md (freigegeben 2026-11-23).
- Notiz: seit 2.170.0 mit Symbolen (Nutzer mit einem Bild der Seite, 2026-12-25): Mondstoff, die Transmutationen (Stein der Weisen), das zuletzt hergestellte und das fehlende Item, auch bei Charaktere > IDs und Abklingzeiten.

### F-231 Gildenaufträge
- Version: 2.107.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du auf Berufe bei einem Rezept "Auftrag stellen" klickst und den Auftrag stellst, dann steht er im Reiter "Aufträge" unter "Meine Aufträge" als "offen".
- Prüfung: Wenn ein Gildenmitglied mit Amisia einen Auftrag für ein Rezept stellt, das du kannst, dann steht im Chat "Gildenauftrag von <Name>: ..." und der Auftrag unter "Für mich herstellbar".
- Prüfung: Wenn du "Annehmen" klickst, dann steht beim Auftraggeber "angenommen von <dir>", und ein zweiter Hersteller kann ihn nicht mehr annehmen.
- Prüfung: Wenn du "Fertig" klickst und der Auftraggeber "Erhalten", dann ist der Auftrag bei allen weg.
- Prüfung: Wenn du dich einloggst, während ein Gildenmitglied einen offenen Auftrag hat, dann steht er binnen etwa einer Minute in "Alle offenen".
- Notiz: Spec docs/specs/2026-11-23-gildenauftraege.md (freigegeben 2026-11-23).

### F-227 Gilden-Warteschlange für Schlachtfelder
- Version: 2.133.2
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du dich für ein Schlachtfeld anmeldest, dann geht das schmale Fenster "Gilden-Warteschlange" auf und zeigt das Schlachtfeld mit dem Symbol seines Ehrenabzeichens, links goldenem Rand und deiner Wartezeit wie "0:12 / 5:30" (die Schätzung grau), die jede Sekunde weiterzählt; das Zahnrad oben links vom "-" öffnet seine Einstellungen; auch ohne wartendes Gildenmitglied ist der Rahmen ganz (keine Seitenkante über der Titelleiste, die Ecke hinter "-" und x ist da).
- Prüfung: Wenn ein Gildenmitglied mit Amisia für dasselbe Schlachtfeld wartet, dann steht es binnen 75 Sekunden unter dem Balken mit seiner Wartezeit.
- Prüfung: Wenn bei ihm die Warteschlange aufgeht und es "Betreten" klickt, dann steht bei dir erst grün "Aufgegangen", dann 10 Sekunden "Beigetreten".
- Prüfung: Wenn du die Warteschlange verlässt oder das Schlachtfeld betrittst, dann geht das Fenster zu; Escape lässt es offen, das X schließt es.
- Prüfung: Wenn du unter Einstellungen > Gilde "Eigene Warteschlange mit der Gilde teilen" ausschaltest, dann sehen die anderen dich spätestens nach 180 Sekunden nicht mehr, und du siehst sie weiter.
- Notiz: Spec docs/specs/2026-11-19-gilden-warteschlange.md (freigegeben 2026-11-19).
- Notiz: Nachtrag 2026-12-05 (Wunsch mit Bild, D-166 Nachtrag): Symbol je Schlachtfeld (Ehrenabzeichen des Clients, sonst das PvP-Banner), Schätzung als Uhrzeit, 232 statt 250 breit, das Zahnrad in der Titelleiste statt der Zeile "Einstellungen" darunter.
- Notiz: Nachtrag 2026-11-19 (D-155): der Kampf hält den eigenen Stand nicht mehr auf (wer sich im Kampf anmeldet, steht binnen Sekunden unter dem Balken); es warten nur Kampfsperre, Bosskampf und Schlachtfeld.


### F-282 Raidplan des Anmelde-Bots in die Aufstellung einfügen
- Version: 2.134.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du die Adresse des Raidplans mit `/api/raidplan/` statt `/raidplan/` öffnest, "Rohdaten" > "Kopieren" klickst und das unter Aufstellung > "Einfügen" einfügst, dann steht jeder Spieler im Planer in seiner Gruppe 1 bis 4, und die Spieler der Gruppen "Bench" stehen auf der Ersatzbank.
- Prüfung: Wenn du dort "Planer" öffnest, dann haben die Spieler ihre Rolle (Tank, Heiler, Nahkampf, Fernkampf) und, wo die Spec nur zu einer Klasse passt (Shadow, Combat, Balance ...), ihre Klasse; "Valerian/Corruptix" steht als "Valerian".
- Prüfung: Wenn ein Name im Raidplan ein Discord-Name ist (z. B. "villain.within"), dann steht er trotzdem in seiner Gruppe und ist in der Liste als unbekannt markiert, bis du ihn einem Charakter zuordnest.
- Notiz: DECISIONS D-213; erweitert F-223 (D-148) und den Planer von F-161. Kein Name und kein Link des Bots in Amisias Texten.

### F-283 Boss als Quelle einer Vergabe
- Version: 2.136.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du auf der Seite Vergaben den Hyjalgipfel vom 10.12. wählst, dann steht bei "Quelle" statt "?" der Boss, der das Item fallen lässt: Tuch des Schwarzdorns und Wildhüterkordel von Bandalar, Ring des Finsterläufers und Helm der Trübwache von Old Gloomlurker (deutsch, wo der NPC-Scan den Namen kennt).
- Prüfung: Wenn du ein Item vergibst, ohne dass Amisia das Lootfenster des Bosses gesehen hat, dann steht der Boss trotzdem als Quelle in der Vergabe; ein Item vom Trash oder von mehreren Bossen behält "?".
- Notiz: 2026-12-10, Nutzer "können wir bei quelle den boss adden?"; DECISIONS D-215.

### F-284 Eigener Wurf bleibt nach dem Rundenende im Würfel-Fenster
- Version: 2.136.0
- Status: gebaut
- Braucht: Raid
- Prüfung: Wenn du im Würfel-Fenster "Mainspec" klickst und die Runde danach endet, dann steht neben dem Gewinner noch " · Du: Mainspec 57" (deine Zahl), auch in einer Gargul-Runde.
- Notiz: 2026-12-10, Nutzer "können wir bei würfeln auch anzeigen was man selbst gewürfelt"; die Zahl stand bisher nur bis zum Ende der Runde da. Erweitert F-075.

### F-285 Raidbosse mit Stufe 63, Bild und der ganzen Beute von Hyjal Summit und Barrow Deeps
- Version: 2.137.0
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids Hyjal Summit öffnest, dann steht unter jedem Boss "Stufe 63" und auf der Plakette unter dem Bild "63".
- Prüfung: Wenn du dort Time-Lost Battalion ansiehst, dann hat er ein rundes Bild (Vaelorian) statt eines schwarzen Kreises.
- Prüfung: Wenn du dort Council of Thorns, Time-Lost Battalion oder The Wild King anklickst, dann steht rechts ihre Beute (z. B. Basaltus' Siegel beim Council); Items, die das Spiel noch nicht kennt, kommen nach `/amisia scan gear` und dem nächsten Spielstand dazu.
- Prüfung: Wenn du unter Raid > Vergaben Hyjalgipfel 10.12. wählst, dann steht beim Totem des Unterholzes als Quelle "Gharalis der Abgründige".
- Notiz: 2026-12-11, Nutzer mit Bild der Bossliste: "warum fehlen hier noch portrais und stufe ?? die sind boss lvl also 63 oder so ... und warum sehe ich den loot nicht von allen bossen". Die Beute kommt aus dem neuen Stand der drei Raid-Dateien von AllTheThings (D-212, Nachtrag 2026-12-11), nicht aus AtlasLoot (GPLv2 ohne "or later", geprüft gegen Wowhead). Die Ladebilder der beiden neuen Raids fehlen noch in den Client-Tabellen (Map nennt LoadingScreen 646 und 649, LoadingScreens hat die Zeilen nicht); bis dahin bleibt das Ersatzbild (D-192), der Build nimmt das eigene von selbst, sobald die Tabellen es zeigen. D-216.

### F-286 Raidbosse zeigen wieder ihre ganze Beute
- Version: 2.137.1
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids Hyjal Summit öffnest und Sylvestris Dusksong, Kathris oder Anara Chillwind anklickst, dann steht rechts ihre Beute statt "Für diesen Boss kennt Amisia keine Beute.".
- Prüfung: Wenn du dort Bandalar anklickst, dann stehen rechts rund 19 Items (nicht nur die zwei, die die Gilde selbst gesehen hat), und Bandalar steht nur einmal in der Liste.
- Prüfung: Wenn du dort Council of Thorns oder The Wild King anklickst, dann steht rechts ihre Beute (5 und 2 Items).
- Prüfung: Wenn du Barrow Deeps öffnest und Frostheuler oder Ältester Tangleclaw anklickst, dann steht rechts ihre Beute; Del'lynar Sangholz, Ravus und Sonya Darkhallow bleiben ohne Beute, bis eine Quelle sie kennt.
- Notiz: 2026-12-11, Nutzer mit Bildern von Hyjal und Barrow Deeps: "loot fehtl auch bei bossen". Seit 2.136.0 schreibt der Build die Raid-Beute als Raid-Quelle (X, D-212), der Boss-Index von Dungeons & Raids las nur Dungeon-Quellen (D): sichtbar blieb nur, was die Gilde selbst gesehen hatte. Dazu nennen die bossNames des Builds manche NPC anders als die Reihenfolge des Spiels ("Basaltus" für Council of Thorns, "Valdrus Blackthorne" für The Wild King, "Bandalar, Summit Guardian"), so stand die Beute bei einem leeren Doppelgänger. D-212, Nachtrag 2026-12-11 (F-286).

### F-306 Barrow Deeps mit seinem eigenen Bild
- Version: 2.144.0
- Status: gebaut
- Prüfung: Wenn du nach einem ganzen Neustart von WoW Dungeons & Raids > Raids öffnest, dann zeigt Barrow Deeps den violetten Tempel mit Säulen, Laternen und Eulenstatue, ohne Mauszeiger und nicht verzerrt.
- Prüfung: Wenn du Barrow Deeps anklickst, dann steht dasselbe Bild oben hinter dem Namen des Raids.
- Notiz: 2026-12-14, Nutzer mit dem Ladebild: "nimm das bild für den raid barrow deeps". DECISIONS D-230: liegt als Datei im Addon, bis die Client-Tabellen die eigene nennen.

### F-287 Hyjal Summit mit seinem eigenen Ladebild
- Version: 2.137.1
- Status: gebaut
- Prüfung: Wenn du Dungeons & Raids > Raids öffnest, dann zeigt Hyjal Summit links den Weltenbaum (gelblich) statt des rötlichen Kalimdor-Bildes; Barrow Deeps behält das Ersatzbild.
- Notiz: 2026-12-11, Nutzer: "mach hier die richtigen bilder für die raids". Die Datei hat der Nutzer im Spiel geprüft; Barrow Deeps folgt, sobald seine Datei bekannt ist. D-217.

### F-288 Bossbeute ohne die Questgegenstände der anderen Fraktion
- Version: 2.137.2
- Status: gebaut
- Prüfung: Wenn du als Horde unter Dungeons & Raids > Raids Onyxias Hort öffnest, dann steht "Onyxias Kopf" in ihrer Beute nur noch einmal, und der Tooltip nennt "Sieg für die Horde".
- Notiz: 2026-12-12, Nutzer mit Bild: "kannst du doppelten loot raus machen". Es sind zwei Items mit einem Namen (18422 Horde, 18423 Allianz); über alle 389 Bosse war das der einzige doppelte Name. D-203, Nachtrag 2026-12-12.

### F-289 Onyxias ganze Beute und die Set-Marken der Raidbosse
- Version: 2.137.3
- Status: gebaut
- Prüfung: Wenn du unter Dungeons & Raids > Raids Onyxias Hort öffnest, dann stehen in ihrer Beute auch die drei Verderbten Helme, Bindungen des schwarzen Hofes, Schärpe der Brutmutter, Handschutz des Einflusses, Prestors Schreiter, Armschienen der königlichen Autorität, Schleier des Regenten und Ruf der Matrone.
- Prüfung: Wenn du dort Hyjal Summit öffnest und Kathris anklickst, dann stehen in ihrer Beute die drei Verderbten Schulterstücke.
- Notiz: 2026-12-12, Nutzer mit einem Bild der 16 Items: "bei ony fehlt loot". Der Bau führte Onyxia noch als geschlossenen Classic-Raid, und Marken fielen als "keine Ausrüstung" weg. D-212, Nachtrag 2026-12-12.

### F-223 Termin des Anmelde-Bots aus Discord in den Kalender einfügen
- Version: 2.100.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du das JSON eines Bot-Termins unter Gilde > Kalender, "Termin anlegen ...", "Aus Discord ..." einfügst, dann zeigt das Blatt den Tag des Termins, und das Formular hat Titel, Uhrzeit und Beschreibung.
- Prüfung: Wenn du danach "Anlegen" klickst, dann steht der Termin im Spielkalender und auf Amisias Blatt.
- Prüfung: Wenn du etwas anderes einfügst (z. B. den Text des Discord-Beitrags) und "Übernehmen" klickst, dann steht dort "Das ist kein Termin des Anmelde-Bots (JSON).", und das Formular bleibt, wie es war.
- Prüfung: Wenn du dasselbe JSON auf der Seite Aufstellung unter "Einfügen" einfügst, dann stehen die Anmeldungen des Bots mit Rolle und Klasse in der Liste.
- Prüfung: Wenn der Termin des Bots schon vorbei ist, dann füllt Amisia das Formular nicht und sagt "Der Termin liegt in der Vergangenheit."
- Notiz: Spec docs/specs/2026-11-16-kalender-termin-aus-discord.md; DECISIONS D-148. Nutzer 2026-11-16: "können wir auch von hier termine (discord bot) in den kalender einfügen", dann "Passt, beide bauen".

### F-222 Termine im Kalender bearbeiten und löschen
- Version: 2.100.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Gilde > Kalender deinen Termin wählst, "Bearbeiten" klickst, Titel und Uhrzeit änderst und "Speichern" klickst, dann steht im Chat "Termin geändert: ...", und Blatt und Spielkalender zeigen die neuen Werte.
- Prüfung: Wenn du deinen Termin wählst, "Löschen" klickst und die Frage bestätigst, dann steht im Chat "Termin gelöscht: ...", und der Termin fehlt auf dem Blatt und im Spielkalender; mit "Abbrechen" bleibt er.
- Prüfung: Wenn ein Gildenmitglied ohne Recht deinen Termin wählt, dann sieht es weder "Bearbeiten" noch "Löschen".
- Prüfung: Wenn ein anderer sich angemeldet hat und du danach die Uhrzeit änderst, dann steht er weiter als angemeldet in der Liste.
- Prüfung: Wenn das Kalenderfenster des Spiels offen ist, dann sind "Bearbeiten" und "Löschen" grau ("Erst den Spielkalender schließen.").
- Notiz: Spec docs/specs/2026-11-16-kalender-bearbeiten-loeschen.md; DECISIONS D-147. Nutzer 2026-11-16: "können wir die sachen im Kalender auch bearbeiten und löschen", dann "Passt, beide bauen".
- Notiz: Im Spiel 2026-11-17 (2.100.1): bei eigenen Terminen (gestern und morgen) erschienen weder "Bearbeiten" noch "Löschen", obwohl der Spielkalender Löschen anbietet; Ursache noch offen. Seit 2.100.2 steht dann "Löschen" grau mit dem Grund im Tooltip (Funktion fehlt, Termin nicht gefunden, Antwort des Spiels); der Termin wird über jede Form der Kennung oder über Beginn und Titel wiedergefunden.
- Notiz: Im Spiel 2026-11-17 (2.100.2): der graue Link nannte den Grund "das Spiel sagt ändern nein, löschen nein" beim eigenen Termin. Seit 2.100.3 stehen beide Links bei eigenen Terminen ohne diese Vorab-Frage (D-147 Nachtrag); vor dem Löschen öffnet Amisia den Termin im Spiel; ob das Spiel das Ändern und Löschen aus Amisia dann ausführt, ist noch nicht im Spiel geprüft (bei einem Fehlschlag nennt die Meldung die Antworten des Spiels).

### F-219 Eigenen Aufruf ändern, Aufrufe für jetzt im Kalender
- Version: 2.97.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Gilde > Aufrufe bei deinem Aufruf "Ändern" klickst, Titel oder Rollen änderst und "Speichern" klickst, dann sehen die anderen Gildenmitglieder mit Amisia nach spätestens 15 Sekunden die Änderung, und deine Anmeldungen sind noch da.
- Prüfung: Wenn ein Aufruf für "jetzt" läuft, dann steht er unter Gilde > Kalender heute mit "jetzt"; "Zum Aufruf" öffnet bei deinem eigenen dessen Ansicht.
- Notiz: DECISIONS D-144 (ändert D-143). Nutzer 2026-11-16: "wird mir nicht im kalender angezeigt und ich will es bearbeiten können nachdem ich es erstellt hab".

### F-218 Aufrufe mit Uhrzeit im Kalender
- Version: 2.96.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied einen Aufruf für morgen 20:30 erstellt, dann steht er unter Gilde > Kalender an diesem Tag in Lila; ein Klick darauf zeigt rechts Art, Ersteller, Stufe und Rollen, und "Zum Aufruf" öffnet die Seite Aufrufe bei diesem Aufruf.
- Prüfung: Wenn ein Aufruf läuft, dann erscheint er nicht im Spielkalender (seit F-219 steht einer für "jetzt" heute auf Amisias Blatt).
- Notiz: DECISIONS D-143. Nutzer 2026-11-16: "können wir aufrufe im kalender anzeigen oder ist das eine schlechte idee?", dann "Ja, so bauen".

### F-217 Kalender in beide Richtungen: Termin anlegen, alle Spieltermine, Text für Discord
- Version: 2.95.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du unter Gilde > Kalender auf einen Tag klickst, "Termin anlegen ..." wählst, Gildenereignis, Schlachtzug (eine Instanz, falls das Spiel welche nennt; Forever nennt keine) und eine Zeit einstellst und "Anlegen" klickst, dann steht der Termin im Spielkalender und auf Amisias Blatt, und im Chat steht "Termin im Spielkalender angelegt: ...".
- Prüfung: Wenn ein anderes Gildenmitglied den Spielkalender öffnet, dann sieht es deinen Termin und kann sich anmelden.
- Prüfung: Wenn du im Spielkalender einen eigenen Termin oder eine Gildenankündigung in 3 Wochen anlegst, dann steht er nach dem Blättern auf Amisias Blatt am richtigen Tag.
- Prüfung: Wenn das Kalenderfenster des Spiels offen ist, dann ist "Anlegen" grau ("Erst den Spielkalender schließen."), und Amisia blättert keinen anderen Monat.
- Prüfung: Wenn du bei einem Termin "Für Discord" klickst und den Text in Discord postest, dann zeigt Discord Datum und Uhrzeit in deiner Zeitzone.
- Notiz: Spec docs/specs/2026-11-15-kalender-termin-anlegen.md; DECISIONS D-142. Nutzer 2026-11-15: "können wir es auch machen das man in addon kalender einen termin erstellen kann und aus den ingame blizzards Kalender also das beide wege gehen", "vllt auch mit discord / bot".

### F-033 Gildenbank: Bestand, Bedarf, Zusagen und Protokoll
- Version: 2.10.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du die Gildenbank öffnest, dann zeigt die Seite Gildenbank unter Bestand "Gezählt am <Datum>" mit den Raidmaterialien, die in den sichtbaren Tabs liegen.
- Prüfung: Wenn ein Offizier unter Bedarf ein Material wählt, Minimum einstellt und "Setzen" klickt, dann sehen alle Amisia-Nutzer der Gilde den Bedarf und können "Spenden zusagen".
- Prüfung: Wenn du unter Protokoll schaust, dann stehen Einzahlungen und Abhebungen jedes Tabs, das du sehen darfst, und das Goldprotokoll.

### F-034 Gildenwünsche
- Version: 1.8.0
- Status: gebaut
- Prüfung: Wenn du als Offizier `/amisia wuensche` eingibst, dann öffnet sich die Seite Ausrüstung bei Gilde mit dem Feld zum Einfügen; der Text aus dem Reiter Wishlist ("Copy for the addon") meldet "N Wünsche übernommen".
- Prüfung: Wenn ein Item gewünscht ist, dann zeigt sein Tooltip, wer es sich wünscht; die Würfelordnung ändert sich nicht.
- Notiz: entfernt in 2.170.0 (D-282): die Liste kam nur von der Website; "Wer braucht das?" zeigt die Wünsche der Raider weiter.

### F-035 Wer kann was herstellen (Rezept-Austausch)
- Version: 2.10.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn Gildenmitglieder mit Amisia ihr Berufsfenster einmal geöffnet haben, dann zeigt die Seite Berufe bei einem Rezept "Hergestellt von: <Namen>", und der Filter Gilde zeigt nur Rezepte, die jemand aus der Gilde kennt.
- Prüfung: Wenn du bei einem Rezept "Fragen" klickst, dann öffnet sich ein Flüstern an jemanden, der es kennt (wer online ist, zuerst).
- Prüfung: Wenn du `/amisia hersteller` eingibst, dann meldet der Chat den Stand des Rezept-Austauschs.
- Notiz: 2.57.0: Chip "Gilde (N)" mit Anzahl, ausgegraut und erklärt, solange niemand aus der Gilde teilt.
- Prüfung: Wenn du auf der Seite Berufe ein Rezept suchst, das ein Gildenmitglied kann, das gerade online ist und dessen Liste älter als 3 Tage ist, dann steht im Kasten "Gildenmitglieder, die es können" kurz "fragt nach neuer Liste: <Name>", und gleich danach ist seine Liste von heute.
- Prüfung: Wenn du nach einem Dungeon die Instanz verlässt, dann kommt der Rezept-Austausch binnen etwa 20 Sekunden wieder in Gang (auch im Kampf).
- Notiz: Nachtrag 2026-11-19 (D-12): auch im Kampf; was in einer Instanz hinaus wollte, geht nach dem Verlassen; die Suche fragt alte Hersteller gleich (dieselbe `PQ`, keine neue Nachricht).

### F-036 Drop-Daten der Gilde
- Version: 2.3.0
- Status: gebaut
- Braucht: Gruppe
- Prüfung: Wenn du in einem Dungeon die Leiche eines Bosses plünderst, dann zählt `/amisia drops` einen Kill mehr ("N Kills (N eigene, N gehörte) ...").
- Prüfung: Wenn ein anderes Gildenmitglied mit Amisia Kills hat, dann kommen sie außerhalb von Instanzen als "gehörte" Kills an, ohne Spielernamen.

### F-037 Quellen-Austausch in der Gilde
- Version: 2.9.2
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein anderes Gildenmitglied mit Amisia Quests, Händler und Weltdrops gesammelt hat, dann steigt bei dir nach einiger Zeit außerhalb von Instanzen "Gelernt" in `/amisia quellen`.
- Prüfung: Wenn ein Ort nur von einem anderen Spieler gemeldet ist, dann setzt Amisia keinen Wegpunkt dorthin; der Ort steht als Text mit "(von der Gilde)".

### F-104 Seite Mitglieder (Gildenliste mit Ort und Berufen)
- Version: 2.38.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du im Reiter Gilde "Mitglieder" öffnest, dann steht dort jedes Gildenmitglied mit Name in Klassenfarbe, Stufe, Klasse, Rang und Ort; wer online ist, zuerst und grün.
- Prüfung: Wenn ein Mitglied offline ist, dann steht unter dem Ort "zuletzt vor …" wie im Gildenfenster des Spiels.
- Prüfung: Wenn ein Gildenmitglied mit Amisia Berufe hat, dann zeigt seine Zeile sie mit Skill (z. B. "Alchemie 225"); deine eigenen immer.
- Prüfung: Wenn du Klasse oder Beruf im Dropdown wählst oder "nur online" anhakst, dann bleiben nur passende Zeilen, unten steht die Zahl.
- Prüfung: Wenn du eine Zeile anklickst und "Flüstern" wählst, dann steht "/w Name " in der Chatzeile.
- Notiz: Spec `docs/specs/2026-10-16-gilde-mitglieder.md`.

### F-133 Berufe aus Gildennotizen
- Version: 2.53.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn ein Gildenmitglied ohne Amisia "Alchi 300 / Kräuter" in der Gildennotiz (oder der Offiziersnotiz) stehen hat, dann zeigt seine Zeile unter Gilde, Mitglieder die Kästchen Alchimie mit 300 und Kräuterkunde ohne Zahl.
- Prüfung: Wenn du mit der Maus auf so ein Kästchen gehst, dann steht dort "Alchimie 300, laut Gildennotiz" und "Aus der Gildennotiz; Amisia weiß nur, was dort steht."
- Prüfung: Wenn du im Dropdown Beruf "Alchimie" wählst, dann bleibt dieses Mitglied stehen; die Zahl "mit Amisia" unten zählt es nicht mit.
- Notiz: Wunsch des Nutzers 2026-11-05 ("Ja, Notizen lesen"), nachdem `/amisia hersteller` "0 aus der Gilde" meldete: niemand sonst in der Gilde hat Amisia. Liest deutsche und englische Namen und Kürzel (BS, VZ, LW, Ingi, EH, BB ...); der Rezept-Austausch geht vor, die Notiz ergänzt nur fehlende Berufe; keine Rezepte, keine neue Nachricht, kein neuer Schlüssel.

### F-106 Duelle: Verlauf, Rangliste, Klassen
- Version: 2.58.0
- Status: gebaut
- Prüfung: Wenn du ein Duell gewinnst oder verlierst, dann steht es im Reiter PvP auf der Seite Duelle im Verlauf mit Zeit, beiden Namen in Klassenfarbe mit Klasse, "Sieg" und dem Ort.
- Prüfung: Wenn zwei andere in deiner Nähe ein Duell beenden, dann steht auch ihr Duell im Verlauf.
- Prüfung: Wenn jemand aus einem Duell flieht (Abstand), dann steht es als "Flucht" mit ihm als Verlierer.
- Prüfung: Wenn ein Spieler "unbekannt" ist und du "Klassen suchen" klickst, dann sagt der Chat "Duelle: /who ... brachte N Klassen", seine Klasse steht danach in allen seinen Duellen (sofern /who ihn findet) und die Zahl auf dem Knopf sinkt. Öffnet das Spiel mit der Antwort seine /who-Liste, bleibt sie offen (Amisia schließt keine Fenster des Spiels), und auch danach kommt im Kampf kein "BLOCKIERT: Amisia".
- Prüfung: Wenn du die Ansicht Klassen öffnest, dann siehst du je Klasse Spiele, Spieler, S-N und Siegrate und unten, wie viel Prozent der Klassen bekannt sind; ein Klick auf eine Klasse zeigt sie gegen jede andere.
- Notiz: Spec `docs/specs/2026-10-16-duelle.md`; DECISIONS D-52. Nichts wird gesendet; Duelle der Gilde teilen wäre ein eigenes Feature.

### F-131 Duelle löschen
- Version: 2.50.1
- Status: im Spiel geprüft (2026-11-05)
- Prüfung: Wenn du `/amisia duelle leeren` eingibst (oder in den Einstellungen, Duelle "Alle Duelle löschen" klickst), dann fragt Amisia nach; nach "Löschen" meldet der Chat "N Duelle gelöscht.", Verlauf und Rangliste sind leer, und neue Duelle zählen wieder von vorn.
- Prüfung: Wenn du danach die Ansicht Klassen öffnest oder einem früheren Gegner neu begegnest, dann kennt Amisia seine Klasse noch (die bekannten Klassen bleiben).
- Notiz: Wunsch des Nutzers 2026-11-05 ("können wir die liste resetten", Bildschirmfoto der Rangliste mit 396 Spielern); Knopf in den Einstellungen, Duelle, und `/amisia duelle leeren`.

### F-114 Duelle: Klassensymbol und Spezialisierung
- Version: 2.42.0
- Status: gebaut
- Prüfung: Wenn du die Seite Duelle öffnest, dann steht vor jedem Namen mit bekannter Klasse das runde Klassensymbol und darunter "Klasse · Spezialisierung" (z. B. "Jäger · Treffsicherheit"), sobald die Spezialisierung bekannt ist; deine eigene sofort.
- Prüfung: Wenn ein Duell in deiner Nähe endet und ein Duellant dein Ziel ist oder seine Namensplakette zu sehen ist, dann steht nach ein paar Sekunden seine Spezialisierung in allen seinen Duellen, ohne dass ein Fenster aufgeht.
- Prüfung: Wenn dein Betrachten-Fenster offen ist oder du im Kampf bist, dann betrachtet Amisia niemanden; danach schon.
- Prüfung: Wenn du mit der Maus über einen Namen fährst, dann zeigt der Tooltip Klasse, Spezialisierung, seine Bilanz und "Gegen dich: S - N".
- Prüfung: Wenn du in der Ansicht Klassen über eine Klasse fährst, dann zeigt der Tooltip je Spezialisierung Duelle, S - N und Siegrate.
- Notiz: Spec `docs/specs/2026-10-16-duelle.md` (Entscheidungen, 2026-10-17); DECISIONS D-52 Nachtrag. Im Spiel offen: ob Forever das Betrachten der Talente (Inspect-Konfiguration) liefert.

### F-116 Duelle: Karte bei einer Duell-Anfrage
- Version: 2.42.0
- Status: gebaut
- Prüfung: Wenn dich jemand zum Duell fordert, dann steht unter dem Anfrage-Fenster eine Karte "Amisia · Duell-Anfrage" mit seinem Namen in Klassenfarbe, Klasse und Spezialisierung, seiner Bilanz, "Du gegen ihn: S - N" und seiner Serie (oder "Noch kein Duell von ihm aufgezeichnet.").
- Prüfung: Wenn du die Anfrage annimmst oder ablehnst, dann verschwindet die Karte mit dem Fenster.
- Notiz: Einstellung Duelle "Bilanz bei Duell-Anfragen zeigen" (an). Neue Datei UI/DuelInfo.lua: nach dem Release WoW ganz neu starten.
- Notiz: Nachtrag 2026-12-02 (nach 2.123.0): die Farben der Karte und der Duell-Tooltips aus deiner Sicht: "Du gegen ihn" grün in Führung, rot im Rückstand, gold bei Gleichstand; "Seine Serie" grün, wenn er verliert, rot, wenn er gewinnt; "du" statt des eigenen Namens bei Erzfeind und Lieblingsgegner.

### F-117 Duelle: Bilanz im Spieler-Tooltip
- Version: 2.42.0
- Status: gebaut
- Prüfung: Wenn du mit der Maus über einen Spieler fährst, gegen den Duelle aufgezeichnet sind, dann steht im Tooltip "Duelle: S - N (Prozent)", bei eigenen Duellen gegen ihn "du S - N", ab zwei Siegen oder Niederlagen in Folge die Serie.
- Notiz: Einstellung Duelle "Duell-Bilanz im Spieler-Tooltip" (an).

### F-118 Duelle: Serien, Erzfeind, Lieblingsgegner
- Version: 2.42.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Duelle mit der Maus über einen Namen fährst, dann zeigt der Tooltip seine Bilanz, "Du gegen ihn", die Serie ("3 Siege in Folge"), die beste Serie sowie Erzfeind und Lieblingsgegner mit S - N.
- Prüfung: Wenn du auf einen Namen klickst, dann steht unten neben seiner Bilanz seine aktuelle Serie.

### F-119 Duelle: Zeitraum
- Version: 2.42.0
- Status: gebaut
- Prüfung: Wenn du im Auswahlfeld neben der Klasse "Heute" wählst, dann zeigen Verlauf, Rangliste und Klassen nur die Duelle seit Mitternacht; "Letzte 7 Tage" und "Letzte 30 Tage" entsprechend, "Alle Zeiten" wieder alle.

### F-120 Duelle: Klassen nach Spezialisierung
- Version: 2.42.0
- Status: gebaut
- Prüfung: Wenn du in der Ansicht Klassen "Nach Spezialisierung" einschaltest, dann steht jede Klasse je Spezialisierung in einer eigenen Zeile (z. B. "1. Jäger · Treffsicherheit") und unten "… Spezialisierungen bekannt".

## Addon: Ausrüstung und Welt
### F-277 Ausrüstung eines Gildenmitglieds im Ausrüstungsplaner ansehen
- Version: 2.131.0
- Status: gebaut
- Braucht: Gilde
- Prüfung: Wenn du in Gilde > Mitglieder auf einen Online-Spieler mit Amisia klickst und "Ausrüstung ansehen" wählst, dann zeigt der Ausrüstungsplaner sein Modell mit seinen Teilen, Name, Stufe, Spec und "Stand: jetzt".
- Prüfung: Wenn du dort mit der Maus auf einen seiner Plätze gehst, dann zeigt der Tooltip sein Item mit Verzauberung.
- Prüfung: Wenn derselbe Spieler später offline ist, dann zeigt "Ausrüstung ansehen" seinen letzten Stand mit "Stand: vor ...".
- Prüfung: Wenn er "Meine Ausrüstung mit der Gilde teilen" (Einstellungen > Mitglieder) ausschaltet, dann liest du "<Name> teilt die Ausrüstung nicht.".
- Prüfung: Wenn du "Meine (Name)" wählst, dann ist wieder dein eigener Charakter mit Zielen und Wunschliste da.
- Notiz: Spec `docs/specs/2026-12-06-ausruestung-von-mitgliedern.md`.


### F-263 Suchfeld auf der Seite Ausrüstung
- Version: 2.126.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Ausrüstung oben rechts in "Alle Items suchen ..." einen Teil eines Itemnamens tippst (z. B. "helm"), dann zeigt die Liste statt der Ansicht alle passenden Items mit Platz, Quelle, Zuwachs und dem Knopf "Wunsch", die besten Upgrades zuerst; darunter steht "Suche: N Treffer".
- Prüfung: Wenn du bei einem Treffer "Wunsch" klickst, dann steht er auf deiner Wunschliste und der Knopf heißt "Wunsch weg"; ein Rechtsklick öffnet das Menü mit Ausschließen, Karte und Link.
- Prüfung: Wenn du bei Fokus im Feld ein Item mit Shift-Klick verlinkst oder eine Item-ID tippst, dann steht genau dieses Item in der Liste.
- Prüfung: Wenn du Escape drückst oder auf Ziele, Hier oder Wunschliste klickst, dann ist das Feld leer und die Ansicht wieder da.
- Notiz: Keine Spec (neue Ansicht einer Seite ohne neue Daten, Nachrichten oder Schlüssel); dieselbe Suche wie im Ausrüstungsplaner (`ns.Catalog.Search`, höchstens 200 Treffer, Stufe 1 bis zur Höchststufe). Die Suche wird nicht gespeichert.

### F-260 Bossporträts: rund und sauber
- Version: 2.125.4
- Status: gebaut
- Prüfung: Wenn du erst einen Dungeon mit Ork-Bossen öffnest (z. B. den Flammenschlund) und danach auf Dungeons & Raids Onyxias Hort, dann zeigen die Bossliste links und das Bild des gewählten Bosses Onyxias eigenes Bild (einen schwarzen Drachen) rund im goldenen Ring, nichts ragt über Ring oder Stufenplakette hinaus, und nie das Gesicht eines anderen Bosses.
- Prüfung: Wenn du einen Dungeon mit mehreren Bossen öffnest (z. B. Blackrocktiefen), dann hat jeder Boss sein rundes Bild, auch rechts im Kopfbild des Dungeons; ein Boss ohne Bild zeigt den Totenkopf. Beim zweiten Öffnen kommen die Bilder sofort.
- Prüfung: Wenn im Fenster "Lauf-Zeiten" ein Boss getötet ist, dann ist sein rundes Bild grau und blass, die lebenden in Farbe.
- Prüfung: Wenn du danach `/amisia selbsttest` machst, dann steht unter "Dungeonbilder" die Zeile "Bossbilder" mit "N gelernt: 10184=..." (Onyxia vorne, wenn sie zuletzt kam); bitte diese Zeile melden, falls ein Bild noch falsch ist.
- Prüfung: Wenn du Scholomance öffnest, dann hat Lady Illucia Barov ihr eigenes rundes Bild statt des Totenkopfs.
- Notiz: DECISIONS D-193. 2.125.2 zeigte bei Onyxia einen Ork: das Hilfsmodell behielt nach `ClearModel` die ID des vorigen Bosses; seit 2.125.3 wird es dann nicht wieder benutzt.

### F-259 Raidbilder: eigenes Bild je Raid
- Version: 2.125.0
- Status: gebaut
- Prüfung: Wenn du auf Dungeons & Raids die Raidliste öffnest, dann zeigen Onyxias Hort, Hyjal Summit und Barrow Deeps nicht mehr alle dasselbe Drachenbild: Onyxia ihr Bild aus dem Dungeonkompendium des Spiels (falls der Client es hat), Hyjal und Barrow Deeps ihr Kompendiumbild oder bis zum Raidstart das Ladebild von Kalimdor.
- Prüfung: Wenn du `/amisia selbsttest` machst, dann steht unter den Bildern die Zeile "Raidbilder" mit je Raid, woher sein Bild kommt (Dateiname des Kompendiumbilds, "eigenes Ladebild", "Ersatzbild" oder "allgemeines Bild"); bitte diese Zeile melden.
- Notiz: DECISIONS D-192. Barrow Deeps und Hyjal Summit stehen vor dem 09.12. verschlüsselt in den Client-Tabellen; ihre eigenen Ladebilder kommen mit dem nächsten Datenbau danach von selbst.

### F-246 Dungeon-Quests: Ziele außerhalb der Instanz
- Version: 2.117.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Dungeons bei den Blackrockschründen "Quests" öffnest, dann steht bei "Die schwelenden Ruinen von Thaurissan" (oder wie sie im Spiel heißt) vorne in der Startspalte orange "nur draußen", und der Tooltip nennt "Draußen: Thaurissan-Relikt (Brennende Steppe)".
- Prüfung: Wenn du beim Kral von Razorfen "Quests" öffnest, dann steht bei "Blaublattknollen" "auch draußen", und der Tooltip nennt die Kiste mit Löchern im Brachland.
- Prüfung: Wenn eine Dungeon-Quest Ziele außerhalb hat, dann steht in der Kopfzeile "Quests  N brauchen etwas außerhalb"; nach dem Erledigen einer davon zählt sie eine weniger.
- Prüfung: Wenn du eine Dungeon-Quest im Log hast und draußen ein Ziel davon erledigst (etwas aufhebst, einen Gegner tötest), dann steht nach dem Ausloggen in `AmisiaDB.questPlaces` die Zone mit dem Text des Ziels; nach dem nächsten Datenbau und Release zeigt die Quest "auch draußen" mit diesem Ziel im Tooltip.
- Notiz: DECISIONS D-178; Daten aus QuestieDBs Questzielen (etwa die Hälfte der Dungeon-Quests hat dort Ziele, Uldaman fast keine), dazu die eigenen Beobachtungen (`Collect/QuestPlaces.lua`, zweiter Schritt).
- Notiz: entfernt nach 2.117.0 (2026-11-29, Nutzer: "wieder rückgängig machen"); D-178 zurückgenommen, `Core/Migrate.lua` Schritt 10 löscht `AmisiaDB.questPlaces`.

### F-245 Anprobe: Ausziehen
- Version: 2.116.0
- Status: gebaut
- Prüfung: Wenn du ein Item mit Strg-Klick anprobierst, dann steht in der Anprobe über "Zurücksetzen" ein Knopf "Ausziehen", und ein Klick zieht das Modell ganz aus; "Zurücksetzen" zieht es wieder an.
- Notiz: DECISIONS D-176.

### F-193 Questgegenstände: eigener Abschnitt in den Einstellungen
- Version: 2.83.0
- Status: gebaut
- Prüfung: Wenn du die Einstellungen öffnest (Reiter Dungeons & Raids) oder im Hauptfenster "aufräumen" suchst, dann gibt es den Abschnitt "Questgegenstände" mit dem Knopf "Fenster "Questgegenstände aufräumen" öffnen" (öffnet das Fenster) und den drei Schaltern; im Abschnitt Quests stehen sie nicht mehr, und was du dort eingestellt hattest, gilt weiter.
- Prüfung: Wenn du im Fenster "Questgegenstände aufräumen" unten rechts auf "Einstellungen" klickst, dann öffnet das Hauptfenster den Abschnitt "Questgegenstände".
- Notiz: DECISIONS D-123; erweitert F-173 und F-181. Kein neuer gespeicherter Schlüssel: die Schalter behalten `quests.itemTooltip`, `quests.itemNoAsk`, `quests.startPopup`. Ohne Spec (kleine Umstellung der Einstellungen).

### F-038 Ausrüstungstabelle
- Version: 2.30.1
- Status: gebaut
- Prüfung: Wenn du unter Einstellungen "Upgrade erst ab (Prozent mehr Leistung)" auf 2 stellst, dann verschwinden in deiner Spalte der Tabelle die Upgrade-Punkte der kleinen Verbesserungen, genau wie ihr "Upgrade für dich" im Tooltip.
- Prüfung: Wenn du `/amisia gear` eingibst (oder auf der Seite Ausrüstung "Tabelle"), dann öffnet sich die Ausrüstungstabelle mit den besten Items aller Levelbereiche für jede Spezialisierung.
- Prüfung: Wenn du deine eigene Spalte ansiehst, dann plant sie für deine Stufe, nicht für das obere Ende des Levelbereichs.

### F-039 Ziele: beste Ausrüstung mit eigener Wertung
- Version: 2.57.0
- Status: gebaut
- Prüfung: Wenn du `/amisia bis` eingibst, dann öffnet sich die Seite Ausrüstung bei Ziele mit dem besten Item je Slot für deine Spezialisierung und Stufe, mit Quelle und Zuwachs gegen das Angelegte.
- Prüfung: Wenn du "Warum?" bei einem Item klickst, dann erklärt Amisia die Wertung; "Warum diese Gewichte" zeigt die Gewichte deiner Spezialisierung.
- Prüfung: Wenn du bei einem Item "Ausschließen" klickst, dann rückt die nächste Option auf; "zurücksetzen" hebt alle Ausschlüsse auf.
- Prüfung: Wenn du `/amisia bis plan 2h` (oder `dw`, `schild`) eingibst, dann plant die Seite die Waffen entsprechend.
- Prüfung: Wenn du über ein Item fährst, das der Client noch nicht geladen hat, dann steht im Tooltip nicht "der Server beschreibt dieses Item nicht", sondern nach kurzem Laden der normale Text.

### F-040 Hier: was es an diesem Ort für dich gibt
- Version: 2.5.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Ausrüstung "Hier" wählst, dann zeigt sie, was du in deiner Zone oder Instanz noch holen kannst (Upgrades und Wünsche, Besitz unten).
- Prüfung: Wenn du `/amisia bis hier` in einem Dungeon eingibst, dann zeigt die Liste die Upgrades dieses Dungeons.

### F-041 Upgrade-Prozent im Tooltip
- Version: 2.4.0
- Status: gebaut
- Prüfung: Wenn du mit der Maus über ein Item fährst, das für dich besser ist, dann steht im Tooltip "Upgrade für dich (Spezialisierung): +x,x % Schaden (Slot)" (seit 2.43 Prozent der ganzen Leistung, F-115).
- Prüfung: Wenn unter Einstellungen, Ausrüstung und Wünsche "Auch \"Kein Upgrade\" im Tooltip zeigen" an ist, dann steht bei schlechteren Items "Kein Upgrade für dich (Spezialisierung): -x,x % ...".
- Prüfung: Wenn eine Questbelohnung ein Upgrade ist, dann ist sie im Questfenster markiert.

### F-115 Genaues Upgrade für deine Spezialisierung
- Version: 2.43.0
- Status: gebaut
- Prüfung: Wenn du als Verstärkungs-Schamane über einen Umhang mit +5 Stärke, +5 Intelligenz, +5 Willenskraft fährst und einen Umhang ohne Werte trägst, dann steht "Upgrade für dich (Verstärkung): +x,x % Schaden (Rücken)" mit einer kleinen Zahl, nicht über 100 %.
- Prüfung: Wenn du Shift hältst, dann zeigt der Tooltip die Zerlegung, "Slot: +N %" und eine Zeile mit den anderen Spezialisierungen deiner Klasse.
- Prüfung: Wenn deine Trefferchance schon an der Grenze ist, dann bringt ein Item mit nur Trefferwertung 0 % und steht nicht als Upgrade da.
- Prüfung: Wenn du im Kampf über ein Item fährst, dann rechnet Amisia mit dem Stand von vor dem Kampf und zeigt keinen Fehler.
- Prüfung: Wenn du auf der Seite Ausrüstung, Ziele mit der Maus über die Erklärzeile unter der Slot-Liste fährst (oder `/amisia bis warum <Item-Link>` eingibst), dann stehen dort "Gesamt: +x,x % ..." mit deinen Ausgangswerten (z. B. Angriffskraft, Krit, Treffer) und was sich durch den Tausch ändert.
- Notiz: Spec `docs/specs/2026-10-17-upgrade-genau.md`; DECISIONS D-54. Im Spiel offen: ob `UnitStat`s posBuff auf Forever die Ausrüstung enthält (sonst bleibt der Prozent-Faktor für Talente bei 1) und ob Forever-Tooltips die Verzauberung als "Verzaubert: ..." schreiben (sonst fehlt die Shift-Zeile dazu).

### F-042 Wunschliste mit Drop-Hinweis
- Version: 1.8.0
- Status: gebaut
- Prüfung: Wenn du `/amisia wunsch <Item-Link> hoch` eingibst, dann meldet der Chat "<Item> auf deiner Wunschliste (hoch ...)", und die Seite Ausrüstung, Wunschliste zeigt es.
- Prüfung: Wenn ein Item von deiner Wunschliste droppt, dann erscheint ein Hinweis mit Ton (abschaltbar unter Einstellungen, Ausrüstung und Wünsche).
- Prüfung: Wenn du das Item bekommst, dann meldet der Chat "<Item> von deiner Wunschliste genommen, du hast das Item."

### F-043 BiS-Empfehlungen (von Hand gesetzte Picks)
- Version: 2.5.3
- Status: gebaut
- Prüfung: Wenn du als Verstärkungs-Schamane der Stufen 30 bis 34 die Seite Ausrüstung, Ziele öffnest, dann steht in der Haupthand Wut des Sturms (280604) mit dem Abzeichen "BiS-Empfehlung".
- Prüfung: Wenn du den Tooltip oder "Warum?" ansiehst, dann nennt die Quelle die Schamanen-Quest nach dem Luft-Totem (Kral der Klingenhauer, letzter Boss und 20 Totems).
- Notiz: Der Nutzer hat den Pick am 2026-10-06 bestellt und am 2026-10-07 nach dem Blick auf Stufe und Questreihe bestätigt: bleibt 30 bis 34 (DECISIONS D-10). Ein ausdrückliches "klappt im Spiel" gibt es nicht; ein schwacher Beleg.

### F-044 Wertung vergleichen und Simulation
- Version: 2.5.0
- Status: gebaut
- Prüfung: Wenn du `/amisia bis vergleich <Link> <Link>` eingibst, dann zeigt Amisia beide Items mit ihrer Wertung und dem Unterschied.
- Prüfung: Wenn du auf der Seite Ausrüstung "Simulation" wählst, dann zeigt sie die besten Items für eine andere Klasse, Spezialisierung oder Stufe, ohne deinen Besitz.
- Prüfung: Wenn ein Item einen Anlegen-Effekt hat, den die Wertung nicht zählt, dann steht "Effekt nicht gewertet" dabei.

### F-110 Fenster "Ausrüstungsziele" mit Puppe
- Version: 2.49.2
- Status: gebaut
- Prüfung: Wenn du auf der Seite Ausrüstung, Ziele "Ausrüstungsziele" klickst (oder `/amisia bis gross` eingibst), dann öffnet sich das Fenster "Ausrüstungsziele" mit deinem Charaktermodell, den 17 Slots links, rechts und darunter, der Liste in der Mitte und rechts der Leiste des ersten Slots mit Upgrade.
- Prüfung: Wenn du "Angelegt" wählst, dann tragen Modell und Slots deine jetzige Ausrüstung; mit "Ziele" die Ziele. Ziehen dreht, Mausrad zoomt, Rechtsklick setzt zurück.
- Prüfung: Wenn du `/amisia selbsttest` eingibst, dann steht dort eine Zeile "Charaktermodell" (DressUpModel, SetUnit, Undress, TryOn: vorhanden oder was fehlt).
- Prüfung: Wenn das Fenster offen ist und Items nachgeladen werden (Namen erscheinen nach und nach, ein Scan läuft oder du fährst über Items in den Taschen), dann bleibt das Charaktermodell ruhig stehen und flackert nicht; nur wenn ein Item der Puppe seinen Namen bekommt, zieht es sich einmal neu an.
- Prüfung: Wenn deine angelegten Items fast nichts wert sind (niedrige Stufe, Startausrüstung), dann steht bei einem viel besseren Ziel ">999 %" statt einer abgeschnittenen Zahl wie "+9070...".
- Notiz: Spec docs/specs/2026-10-17-ziele-fenster.md, Teil A. Offen im Spiel: ob Forevers DressUpModel SetUnit/Undress/TryOn hat (Selbsttest-Zeile "Charaktermodell"), ob TryOn die Hand (MAINHANDSLOT/SECONDARYHANDSLOT/RANGEDSLOT) annimmt, die leeren Slot-Bilder und der Stern-Atlas.
- Notiz: 2.49.2: Bildschirmfoto des Nutzers 2026-11-05 ("warum flakert der Charmodel"): jede Item-Antwort (GET_ITEM_INFO_RECEIVED) zog das Modell neu an (SetUnit, Undress, TryOn), und eine fehlgeschlagene Antwort fragte beim nächsten Refresh wieder; jetzt nur neu, wenn sich ein Link der Puppe ändert. Prozent über 999 gekürzt.
- Notiz: seit 2.65.0 im Ausrüstungsplaner (D-80): das Fenster gibt es nicht mehr.

### F-225 Wertung "Raid" ab Stufe 60
- Version: 2.101.0
- Status: gebaut
- Prüfung: Wenn du auf Stufe 60 die Gewichtung auf "Raid" stellst, dann ändert sich die Reihenfolge der Vorschläge im Planer, und "Warum diese Gewichte" nennt Ziel Stufe 63 und die Trefferkappe deiner Klasse.
- Prüfung: Wenn du als Schatten-Priester auf "Raid" ein Stoffteil mit Treffer und eines mit gleich viel Intelligenz vergleichst, dann steht das mit Treffer höher; auf "Speedrun" ist es umgekehrt oder knapper.
- Prüfung: Wenn du als Zauberer mit 6 % Zaubertreffer ein Teil mit weiterem Treffer ansiehst, dann zeigt "Upgrade für dich" auf "Raid" einen Gewinn dafür, auf "Speedrun" keinen.
- Prüfung: Wenn du mit einem Charakter unter 60 "Raid" wählst, dann sind die Vorschläge dieselben wie auf "Speedrun", und "Warum diese Gewichte" sagt "Raid gilt ab Stufe 60, bis dahin Speedrun".
- Prüfung: Wenn du im Ausrüstungsfenster dreimal auf "Gewichtung: ..." klickst, dann steht wieder die erste Gewichtung da; mit Stufe 60 und "Speedrun" steht dort rechts einmal je Sitzung der Link "Für Raids: Gewichtung Raid".
- Notiz: Spec docs/specs/2026-11-18-wertung-raid.md (freigegeben 2026-11-18); DECISIONS D-150. Alle Zahlen sind Classic-Werte gegen Stufe 63, in Forever nicht gemessen; Heiler rechnen auf "Raid" wie auf "Speedrun".

### F-111 Ausrüstungsziele: Wertungs-Kopf
- Version: 2.44.0
- Status: gebaut
- Prüfung: Wenn du im Fenster eine eigene Wahl triffst, dann ändern sich "Wertung", "+N" und die Wertänderungen unter der Puppe; der Balken endet bei "Bestes auf Stufe N", das sich durch deine Wahl nicht ändert.
- Notiz: Spec docs/specs/2026-10-17-ziele-fenster.md, Teil B.
- Notiz: seit 2.65.0 im Ausrüstungsplaner (D-80): das Fenster gibt es nicht mehr.

### F-112 Ausrüstungsziele: Slot-Leiste und eigene Wahl
- Version: 2.44.0
- Status: gebaut
- Prüfung: Wenn du ein Item der Rangliste anklickst, dann trägt es den Stern, ist in der Liste, auf der Seite Ziele und als Pin auf der Weltkarte das Ziel dieses Slots, und nach `/reload` noch immer; ein zweiter Klick (oder das rote X unter "Deine Wahl") nimmt die Wahl weg.
- Prüfung: Wenn du einen Item-Link in das Feld der Leiste ziehst, der nicht in den Slot passt, dann sagt die Zeile darunter "Passt nicht in Kopf." und nichts ändert sich.
- Notiz: Spec docs/specs/2026-10-17-ziele-fenster.md, Teil C.
- Notiz: seit 2.65.0 im Ausrüstungsplaner (D-80): das Fenster gibt es nicht mehr.

### F-113 Ausrüstungsziele: Fortschritt und Filter
- Version: 2.44.0
- Status: gebaut
- Prüfung: Wenn du "Zu holen" wählst, dann zeigt die Liste nur Slots mit Ziel, das du nicht hast, der Chip sagt die Zahl; "Ohne Verzauberung" zeigt die angelegten Items in verzauberbaren Slots ohne Verzauberung.
- Notiz: Spec docs/specs/2026-10-17-ziele-fenster.md, Teil D.
- Notiz: seit 2.65.0 im Ausrüstungsplaner (D-80): das Fenster gibt es nicht mehr.

### F-124 Spielstil-Filter für die Ziele
- Version: 2.46.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Ausrüstung, Ziele "Spielstil" und dann "Keine Dungeons" anhakst, dann steht keine Quelle aus einem Dungeon oder Raid (auch kein "Trash (...)" und keine Quest aus einem Dungeon) mehr da, und der Knopf heißt "Spielstil (1)".
- Prüfung: Wenn du "Kaufbar" anhakst, dann bleiben nur Händlerware und Items, die beim Anlegen binden; bei einem solchen Drop steht als Quelle "Auktionshaus (bindet beim Anlegen)".
- Prüfung: Wenn ein Spielstil an ist und du mit der Maus über den Knopf "Spielstil (N)" fährst, dann listet der Tooltip unter "Spielstil blendet N Ziele aus:" die ausgeblendeten Items mit Grund (z. B. "Keine Dungeons" oder "Ruf: <Fraktion>, <Stufe> (du: <Stufe>)").
- Prüfung: Wenn "Fokus-Zone" an ist und du die Zone wechselst, dann zeigt die Liste nach einigen Sekunden nur Quellen der neuen Zone, Dungeons mit Eingang dort eingeschlossen; die Karten-Pins folgen.
- Prüfung: Wenn du `/amisia spielstil kaufbar` eingibst, dann meldet der Chat "Spielstil: Kaufbar."; `/amisia spielstil aus` schaltet alles ab.
- Notiz: Spec `docs/specs/2026-10-24-spielstil-slotklick.md` (freigegeben 2026-10-24); DECISIONS D-56. Ruf aus ItemSparse deckt erst 19 Items der Ausrüstungsdaten ab; Gruppenquests lernt Amisia aus dem eigenen Questlog (`AmisiaDB.questtags`) und übernimmt sie beim nächsten `build.py data`. Im Spiel offen: ob Forever `C_QuestLog.GetQuestTagInfo` und `C_Reputation.GetFactionDataByID` wie dokumentiert beantwortet.

### F-125 Rechtsklick auf den Charakter-Slot
- Version: 2.46.0
- Status: gebaut
- Prüfung: Wenn du im Charakterfenster mit rechts auf einen Slot (z. B. Hände) klickst, dann öffnet sich daneben die Karte "Upgrades: Hände" mit bis zu fünf Items; ein Klick auf eine Zeile meldet "Ziel ..." und setzt den Pfeil; ein zweiter Rechtsklick auf denselben Slot schließt sie.
- Prüfung: Wenn du mit rechts auf ein Schmuckstück mit Benutzen-Effekt klickst, dann benutzt das Spiel es wie immer und die Karte öffnet sich nicht; mit Alt+Rechtsklick öffnet sie sich.
- Prüfung: Wenn du mit der Maus über einen Slot fährst, dann steht unten im Tooltip "Rechtsklick: Upgrades (Amisia)" (bei Benutzen-Effekt "Alt+Rechtsklick: ..."), auch noch nachdem du Alt drückst.
- Prüfung: Wenn du `/amisia selbsttest` eingibst, dann steht dort "Charakterfenster-Slots: 17 Slot-Knöpfe, Rechtsklick an".
- Notiz: Spec `docs/specs/2026-10-24-spielstil-slotklick.md`; Einstellung "Rechtsklick auf Slots im Charakterfenster" (Ausrüstung und Wünsche). Shift- und Strg-Rechtsklick bleiben dem Spiel.

### F-045 Karte: Ziel, Pfeil und Pins
- Version: 2.58.0
- Status: gebaut
- Prüfung: Wenn du `/amisia karte <Item-Link>` eingibst, dann setzt Amisia das Ziel zur Quelle des Items ("Ziel ...") mit Wegpunkt und Pfeil; "Ziel erreicht" kommt am Ort.
- Prüfung: Wenn du die Weltkarte öffnest, dann stehen Pins mit Item-Symbol für deine Upgrades und Wünsche (abschaltbar unter Einstellungen, Karte und Wegpunkt).
- Prüfung: Wenn du auf der Seite Karte eine Zeile anklickst, dann wird sie das Ziel; Shift-Klick zeigt sie auf der Weltkarte.
- Prüfung: Wenn du auf der Seite Karte bei einer Zeile "Karte" klickst und die Weltkarte danach mit dem X schließt, dann öffnet sie sich in der Zone des Ziels, und beim Schließen kommt keine Fehlermeldung "hat versucht die geschützte Funktion ... aufzurufen" (auch nicht später in der Sitzung).
- Notiz: seit 2.55.0 auf eigener Pin-Ebene statt als Datenlieferant der Weltkarte (Taint-Fehler, DECISIONS D-64); seit 2.57.1 öffnet der Client die Karte selbst (`C_Map.OpenWorldMap`).
- Notiz: 2.57.0: Seite Karte öffnet auf "Alle Zonen" (nach Zonen, nächste zuerst), Chip "Quests" (nächster Questweg-Schritt, auch als "!" auf der Weltkarte, Einstellung `map.pinsQuests`), Ansicht "Ohne Ort", Zielkarte mit Richtung und Pfeil, Knopf "Karte" je Zeile, deutsche Namen aus eigener Beobachtung.

### F-206 Lichtsäule über der Kartenmarkierung
- Version: 2.90.0
- Status: gebaut
- Prüfung: Wenn du mit Strg + Klick auf die Weltkarte eine Markierung setzt und die Karte schließt, dann steht über dem Ort eine goldene Lichtsäule mit leuchtendem Ring am Boden und darüber ein Kästchen "Kartenmarkierung" mit der Entfernung, die beim Laufen kleiner wird (nach dem Update einmal das Spiel ganz neu starten, sonst fehlt die Textur).
- Prüfung: Wenn du dich so drehst, dass der Ort hinter dir liegt, dann ist die Säule weg und kommt wieder, sobald er im Bild ist; mit einem Ziel von Amisia (z. B. "Ziel setzen" im Planer) steht dessen Name im Kästchen.
- Prüfung: Wenn du unter Einstellungen > Karte und Wegpunkt "Lichtsäule an der Kartenmarkierung" ausschaltest, dann ist die Säule sofort weg; Markierung und Zielfenster bleiben.
- Notiz: DECISIONS D-132. Ein flaches Bild auf dem Bildschirm am Navigationspunkt des Spiels, gleich groß in jeder Entfernung. Liest nur, setzt nichts.
- Prüfung: Wenn du auf die Markierung zu läufst, dann wird die Säule größer und breiter, aus der Ferne ist sie klein und schmal; ihr unteres Stück blendet zum Boden hin weich aus.
- Prüfung: Wenn du unter Einstellungen > Karte und Wegpunkt "Fuß der Lichtsäule tiefer (m)" hochschiebst, dann rutscht der Fuß sofort nach unten; stell ihn so ein, dass der Ring auf dem Boden liegt, und nenne den Wert (er wird dann der Standard).
- Notiz: Nachtrag 2026-11-15 (2): seit dann nach Entfernung bemessen, weicher Fuß, Regler für den Fuß (D-132).
- Notiz: Nachtrag 2026-11-15 (Nutzer: "wieso wird mir das nicht angezeigt wenn ich kartenmarkierung mache?"): Strg + Klick setzt auf Forever die Markierung unverfolgt, und das Spiel beendet das Verfolgen am Bildschirmrand; seitdem verfolgt Amisia die Markierung selbst, solange die Säule an ist. Prüfen wie oben, ohne vorher auf die Markierung zu klicken.

### F-203 Zielfenster mit Kompass für Kartenmarkierung und Ziel
- Version: 2.86.0
- Status: gebaut
- Prüfung: Wenn du mit Strg auf die Weltkarte klickst, dann erscheint das Fenster "Ziel" mit "Kartenmarkierung", einem Pfeil im Kompass, der beim Drehen der Figur mitdreht, der Entfernung und den Koordinaten mit Zone; beim Hinlaufen steht neben der Entfernung eine Zeit in Sekunden, die kleiner wird.
- Prüfung: Wenn du rechtsklickst und "Kompakt" wählst, dann bleiben nur Kompass und Entfernung; nach `/reload` ist es weiter kompakt und an derselben Stelle.
- Prüfung: Wenn du auf das X klickst, dann sind Fenster und Markierung weg (auch die gelbe Markierung des Clients auf der Karte).
- Prüfung: Wenn du auf der Seite Karte eine Zeile anklickst, dann zeigt das Fenster ihren Namen statt "Kartenmarkierung".
- Prüfung: Wenn du einen Dungeon betrittst oder in den Kampf kommst, dann gibt es keine Lua-Fehler und keine Meldung "Aktion blockiert"; draußen ist das Fenster wieder da.
- Notiz: Spec `docs/specs/2026-11-14-zielfenster.md`; ersetzt den Pfeil von F-045. Eigene Umsetzung, nichts aus anderen Addons (D-03, D-04).
- Notiz: Nachtrag 2026-11-14 (Nutzer: "das mit dem ziel muss leichter zu finden sein und geht iwie nicht"): ein gespeichertes altes "auto" hielt das Fenster bei der Kartenmarkierung zu; Schritt 7 von `Core/Migrate.lua` nimmt es weg. Neu: "Zielfenster" im Minimap-Menü und `/amisia ziel` (ohne Ziel sagt eine Zeile, wie man eins setzt). Prüfen: nach dem Update Strg + Klick auf die Weltkarte, das Fenster erscheint ohne Einstellung.

### F-105 Orte auf der Weltkarte (Eingänge, Flugmeister, Zeppeline, Schiffe)
- Version: 2.67.0
- Status: gebaut
- Prüfung: Wenn du die Weltkarte im Brachland öffnest, dann siehst du die Eingänge der Höhlen des Wehklagens und des Kral der Klingenhauer, aber keine Flugmeister, Zeppeline oder Schiffe (seit 2.67.0 aus). Schaltest du unter Karte und Wegpunkt "Flugmeister auf der Karte" und "Zeppeline und Schiffe auf der Karte" ein, dann kommen die Flugmeister deiner Fraktion und das Schiff in Ratschet dazu; der Tooltip des Schiffs sagt "Schiff nach Beutebucht"; in Durotar, im Sumpfland und in der Dunkelküste stehen Zeppelinturm und Anleger auf den Stegen.
- Prüfung: Wenn du auf den Eingang der Höhlen des Wehklagens klickst, dann öffnet sich Amisia auf der Seite Dungeons mit diesem Dungeon gewählt, die Weltkarte bleibt vorn; mit Shift setzt der Klick das Ziel zum Eingang (Chat "Ziel ...", Pfeil).
- Prüfung: Wenn du sie eingeschaltet hast und in den Einstellungen (Karte und Wegpunkt) "Flugmeister auf der Karte" wieder ausschaltest oder im Rechtsklick eines Pins "Flugmeister ausblenden" wählst, dann verschwinden die Flugmeister-Pins sofort, die Eingänge bleiben.
- Prüfung: Wenn du als Horde in Durotar und im Schlingendorntal schaust, dann siehst du keine Allianz-Flugmeister; in Beutebucht nur den deiner Fraktion.
- Prüfung: Wenn du `/amisia selbsttest` eingibst, dann stehen dort Zeilen zu C_TaxiMap und C_EncounterJournal und zu den Symbolen Dungeon/Raid; nach dem Betreten eines Dungeons ohne bekannten Eingang (z. B. Hall of Thanes) hat er nach dem nächsten Daten-Build einen Pin.
- Notiz: Spec `docs/specs/2026-10-16-karte-orte.md`; DECISIONS D-50 (gemerkte Eingänge), D-04 (seit 2026-11-04 Anleger und fehlende Flugmeister von Hand, eigene Symbole). Namen der Dungeons wie auf der Seite Dungeons (auf deutschen Clients teils englisch). Symbole: Flügelstiefel, Schiff in Fraktionsfarbe, Zeppelin (Media/Icons/place_*.tga), in 2.39.5/2.39.6 neu gezeichnet (glatter Rand, weicher Schatten).
- Notiz: seit 2.55.0 auf eigener Pin-Ebene statt als Datenlieferant der Weltkarte (Taint-Fehler, DECISIONS D-64).
- Notiz: Seit 2.67.0 sind Flugmeister, Zeppeline und Schiffe standardmäßig aus (D-83); die Eingänge bleiben.

### F-046 Dungeon-Planer: Rangliste, Kette, Quests
- Version: 2.4.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Ausrüstung "Dungeons" wählst und "Rangliste" sortierst, dann stehen die lohnendsten Dungeons für dich oben (offene Quests plus zwei Läufe).
- Prüfung: Wenn du "Kette" wählst, dann zeigt sie bis zu fünf Dungeons hintereinander, jeweils mit den Upgrades des vorigen als angelegt.
- Prüfung: Wenn du `/amisia dungeon quests <Dungeon>` eingibst, dann listet der Chat "Quests in <Dungeon>:" mit Vorquests und Start.
- Prüfung: Wenn du "Wegpunkt zum Eingang" klickst, dann zeigt der Pfeil zum nächsten Eingang.

### F-134 Dungeon-Quests: Status-Symbole und Karte
- Version: 2.54.2
- Status: gebaut
- Prüfung: Wenn du auf der Seite Dungeons "Quests" wählst, dann steht vor jeder Quest und Vorquest das Symbol wie im Spiel: gelbes "!" annehmbar, graues "!" noch zu niedrig oder Vorquest offen, graues "?" im Log, gelbes "?" im Log und fertig, grüner Haken erledigt, rotes Kreuz nicht mehr möglich.
- Prüfung: Wenn du auf eine Quest klickst, die du noch nicht hast, dann öffnet sich die Weltkarte in der Zone des Questgebers, dort steht nur ein gelbes "!" (ohne Raute, ohne Rahmen), Pfeil und Wegpunkt zeigen hin; Amisia bleibt offen.
- Prüfung: Wenn die Quest schon im Log und noch nicht fertig ist, dann öffnet der Klick die Karte am Dungeon-Eingang (Dungeon-Symbol ohne Rahmen, Chat "Ziel <Dungeon> (Eingang)"); ist sie fertig, wieder beim Questgeber.
- Prüfung: Wenn du in einem Dungeon auf eine Quest klickst, dann bleibt die Karte zu ("In Instanzen öffnet Amisia die Weltkarte nicht."), es kommt kein Lua-Fehler "tainted by 'Amisia'", und Amisias Ziel ist trotzdem gesetzt.
- Prüfung: Wenn du bei "Quests" eines Dungeons "Erledigte ausblenden" anhakst, dann verschwinden die erledigten Quests (nicht die "nicht mehr möglichen"), nach `/reload` ist der Haken noch gesetzt, und sind alle erledigt, steht dort "Alle Quests erledigt (ausgeblendet).".
- Notiz: Wunsch des Nutzers 2026-11-05 ("können wir die quest besser markieren und die map direkt öffen wo man hin muss für die dungoen quest"; Antworten: Klick öffnet die Karte, Status mit Spiel-Symbolen). Vorbild war der Knopf "Karte" je Quest und Questschritt einer anderen Forever-Erweiterung (nur die Idee). Das graue "!" und "?" sind die gelben Symbole abgedunkelt.
- Notiz: 2.54.2: in einer Instanz, im Kampf und in der Kampfsperre öffnet der Klick die Karte nicht und setzt keinen Spiel-Wegpunkt (Fehler "tainted by 'Amisia'" im Objective Tracker, DECISIONS D-62).
- Notiz: 2.54.1: Questgeber-Pins nur noch als gelbes "!" ohne grünen Rahmen und Ring (Bildschirmfoto des Nutzers: das Karten-Symbol "QuestNormal" ist auf Forever eine Raute).
- Notiz: 2.107.1: "Erledigte ausblenden" (Einstellung `quests.hideDone`, aus) lässt erledigte Quests aus der Liste und aus `/amisia dungeon quests` weg; gezählt wird weiter über alle (Zustimmung des Nutzers 2026-11-24 zu einer Idee aus dem wöchentlichen Blick auf eine andere Erweiterung, nur die Idee). Die Dungeon-Leiste zeigt ohnehin nur offene Quests.

### F-135 Questweg für Dungeon-Quests
- Version: 2.55.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Dungeons bei "Quests" eine Quest mit Vorquests anklickst, dann zeigt Amisia ihre Schritte nummeriert von der ersten Vorquest bis zur Dungeon-Quest, jede mit Annehmen (wer, wo, Knopf "Karte"), Abgeben (oder "noch unbekannt") und Voraussetzung, und oben "Nächster Schritt: ...".
- Prüfung: Wenn du "Nächsten Schritt auf der Karte" klickst (draußen, nicht im Kampf), dann öffnet sich die Weltkarte beim Questgeber des nächsten offenen Schritts mit gelbem "!" und Wegpunkt.
- Prüfung: Wenn eine Quest oder ein Schritt im Dungeon startet, dann steht davor das Dungeon-Symbol und "im Dungeon".
- Prüfung: Wenn eine Vorquest durch ein Item startet, dann nennt ihr Schritt das Item und wo es fällt.
- Prüfung: Wenn du eine Quest annimmst, dann steht ihr Zieltext beim nächsten Öffnen des Questwegs unter dem Schritt, und nach dem Abgeben steht dort "Abgeben: bei <NPC>, <Zone> x, y".
- Notiz: Spec `docs/specs/2026-11-05-questweg.md` (freigegeben 2026-11-05).

### F-139 Lauf-Planer im Dungeon-Journal
- Version: 2.60.0
- Status: gebaut
- Prüfung: Wenn du das Journal eines Dungeons mit offenen Quests öffnest, dann steht im Bild "Lauf: +... EP" mit einem Balken, und sein Tooltip nennt deine Stufe nach dem Lauf.
- Prüfung: Wenn du links "Dein Lauf" (oder im Planer "Lauf planen") anklickst, dann stehen rechts die Halte vor dem Lauf nach Zonen, die Bosse in ihrer Reihenfolge mit den Quests daran und die Abgaben nach dem Lauf.
- Prüfung: Wenn du "Route: Halt 1/n auf der Karte" mehrmals klickst, dann springt der Wegpunkt von Halt zu Halt.
- Prüfung: Wenn du die Questliste ansiehst, dann steht bei jeder offenen Quest "Muss", "Lohnt", "Kann weg", "Später" oder "?" mit einem Balken, und der Tooltip erklärt den Wert.
- Prüfung: Wenn eine Belohnung ein Upgrade ist, dann steht in ihrer Kachel "statt <dein Item>" (oder "Platz leer"), und bei mehreren Belohnungen trägt die beste "beste Wahl".
- Notiz: Spec `docs/specs/2026-11-06-dungeon-run-planner.md` (Wunsch des Nutzers 2026-11-06: "du musst deutlich kreativer werden", dann "Ja, alles bauen"); Lohn und Graustufe D-66. Ohne Twinks (Amisia kennt ihre Ausrüstung nicht) und ohne Gruppen-Abstimmung (eigene Spec nötig).

### F-138 Quest-Journal eines Dungeons
- Version: 2.59.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Dungeons bei "Quests" eine Quest anklickst, dann stehen links alle Quests des Dungeons (die angeklickte hervorgehoben) und rechts ihr Titel, "Nächster Schritt", die Belohnungen als Kacheln mit Symbol, die EP und ihr Questweg.
- Prüfung: Wenn du links eine andere Quest anklickst, dann wechselt nur die rechte Seite.
- Prüfung: Wenn eine Belohnung ein Upgrade ist, dann steht in ihrer Kachel und in der Zeile der Quest links der Zuwachs in Grün.
- Prüfung: Wenn ein Schritt des Questwegs erledigt ist, dann zeigt seine Karte nur noch die Kopfzeile mit Haken.
- Prüfung: Wenn du "< Zurück zu den Dungeons" klickst, dann siehst du wieder die Dungeon-Liste mit den Quests.
- Notiz: Spec `docs/specs/2026-11-06-dungeon-quest-journal.md` (Wunsch des Nutzers 2026-11-06 mit Bild eines anderen Dungeon-Journals). Ersetzt die Ansicht des Questwegs von F-135 (dessen Schrittkarten stehen jetzt rechts im Journal).

### F-136 Questweg: Fundorte von Start-Gegenständen im Dungeon
- Version: 2.56.0
- Status: gebaut
- Prüfung: Wenn du als Horde auf der Seite Dungeons bei Ruins of Lordaeron unter "Quests" auf "Wappen von Lordaeron" klickst, dann steht unter "Annehmen: Gegenstand Wappen von Lordaeron aufheben oder benutzen, zu finden in Ruins of Lordaeron" die Zeile "Fundorte:" mit dem Aussehen des Wappens und fünf Stellen (Gruft nahe The Baron, zwei bei Bjork, zwei Türme) und darunter grau "nach Berichten von Spielern, von Amisia nicht selbst gesehen".
- Prüfung: Wenn du dort bei "Annehmen" auf "Karte" klickst (draußen, nicht im Kampf), dann öffnet sich die Weltkarte am Eingang von Ruins of Lordaeron.
- Prüfung: Wenn du dort auf die Zeile "Abgeben" schaust, dann steht "bei Oran Snakewrithe, Unterstadt 73, 32" mit Knopf "Karte".
- Notiz: Wunsch des Nutzers 2026-11-06 nach einer Websuche zu dieser Quest; Hinweise von Hand in `tools/quest_hints.json` (DECISIONS D-65).

### F-047 Dungeon-Journal: Bilder, Bossmodell, Quest-EP, Anprobe
- Version: 2.7.0
- Status: gebaut
- Prüfung: Wenn du einen Dungeon im Planer öffnest, dann zeigt er das Bild des Dungeons und das 3D-Modell des Bosses.
- Prüfung: Wenn du die Quests eines Dungeons ansiehst, dann steht bei jeder "EP: ..." (oder "EP: noch nicht gesehen").
- Prüfung: Wenn du "Alle Questgeber auf der Karte" klickst, dann meldet der Chat "N Questgeber auf der Weltkarte markiert." und die Weltkarte zeigt sie; noch einmal entfernt die Markierung.
- Prüfung: Wenn du mit Strg-Klick ein Item der Beuteliste anklickst, dann öffnet sich die Anprobe.

### F-102 Seite Dungeons (Dungeon-Journal)
- Version: 2.37.2
- Status: gebaut
- Prüfung: Wenn du den Reiter Ausrüstung öffnest, dann steht links "Dungeons" direkt unter "Ausrüstung", und die Seite zeigt Rangliste, Bild, Bossmodell und Quests wie bisher; auf der Seite Ausrüstung gibt es den Chip "Dungeons" nicht mehr.
- Prüfung: Wenn du `/amisia journal` oder `/amisia dungeon` eingibst, dann öffnet sich die Seite Dungeons.
- Prüfung: Wenn du auf der Seite Dungeons die Spezialisierung wechselst, dann ist sie auch auf der Seite Ausrüstung gewählt.
- Prüfung: Wenn du mit einer Lederträger-Spezialisierung um Stufe 25 auf der Seite Dungeons Razorfen Kraul ansiehst, dann zählen "Thornweaver Drape" (Roogug) und die Forever-Lederhelme (z. B. "Brawler's Leather Helm") zur Beute, soweit sie Upgrades für dich sind.
- Notiz: Spec `docs/specs/2026-10-13-dungeons-einstellungen.md`, Teil A; vorher der Chip "Dungeons" der Seite Ausrüstung (F-046, F-047).
- Notiz: 2.37.2: Boss-, Trash- und Questbeute der Dungeons zusätzlich aus OneForAll 5.6.0 (nur Items mit Forever-ID oder die der Client kennt; DECISIONS D-04); seit 2026-11-04 entfernt, die Beute lernt der Sammler.

### F-048 Quest-Tracker
- Version: 2.7.0
- Status: gebaut
- Prüfung: Wenn du `/amisia quests` eingibst, dann öffnet sich die Seite Quests mit "N im Log · N annehmbar · N gesperrt · N erledigt".
- Prüfung: Wenn du "Nur Upgrades" setzt, dann bleiben nur Quests, deren Belohnung für dich ein Upgrade ist.
- Prüfung: Wenn du bei einer Quest "Weg" klickst, dann setzt Amisia einen Wegpunkt zum Questgeber; ein Klick auf die Quest klappt Reihe und Belohnungen auf.

### F-049 Talentrechner
- Version: 2.19.0
- Status: gebaut
- Prüfung: Wenn du `/amisia talente` eingibst, dann öffnet sich die Seite Talente mit den drei Bäumen deiner Klasse wie im klassischen Talentfenster: jeder Baum ein dunkles Feld, oben mittig der Baumname groß in Gold und darunter klein "N Punkte", keine Stufenzahlen links; fährst du mit der Maus über den Kopf, erscheint oben rechts ein rotes X, und ein Klick darauf oder ein Rechtsklick auf den Kopf setzt nur diesen Baum zurück.
- Prüfung: Wenn du die Knöpfe ansiehst, dann sind es eckige 34-px-Symbole mit dünnem eckigem Rahmen und dem Rang ("0/5") auf einem dunklen Schild unten rechts: noch nicht erreichbar grau und abgedunkelt, erreichbar farbig mit weißem Rang, angefangen mit grünem Rang und grünem Rahmen, voll mit hellgoldenem Rahmen, goldenem Leuchten und goldenem Rang.
- Prüfung: Wenn ein Talent ein anderes voraussetzt, dann verbindet eine gerade Linie mit Pfeilspitze die beiden Knöpfe, golden sobald die Voraussetzung voll ist, sonst dunkelgrau; der Tooltip eines gesperrten Talents nennt "Benötigt N Punkte in <Baum>".
- Prüfung: Wenn du einen Knoten links anklickst, dann steigt sein Rang (rechts: sinkt, Shift: alle Ränge), und die Punktezahl oben stimmt.
- Prüfung: Wenn du "Eigene laden" klickst, dann meldet der Chat "Talente aus dem Spiel geladen (N Punkte)" und die Bäume zeigen deine echten Talente.
- Notiz: 2.9.5 im Spiel geprüft (2026-10-07, runder Rahmen). 2.19.0: Aussehen wie das klassische Talentfenster nach dem Bildschirmfoto des Nutzers 2026-10-10 ("können wir talente auch so machen"); Baum und Knoten laut Selbsttest 2026-10-07 gleich dem Client.
- Notiz: 2.20.0: auf der Seite 34 px statt 36 px und 10 px statt 14 px zwischen den Knöpfen, damit die äußeren Knöpfe (mit Leuchten und Rangschild) mindestens 8 px vom Rand ihres Baums bleiben (Bildschirmfoto des Nutzers 2026-10-10: links und rechts klebten sie am Rand); größer im Talentrechner-Fenster, F-081.

### F-050 Talent-Code teilen und übernehmen
- Version: 2.7.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Talente den Build-Code kopierst (Strg+C), dann beginnt er mit "AT1." und deiner Klasse.
- Prüfung: Wenn du `/amisia talente <Code>` eingibst (oder den Code in das Feld einfügst und Enter drückst), dann meldet der Chat "Code übernommen: <Klasse>, N Punkte." und die Bäume zeigen den Build.
- Prüfung: Wenn der Code kaputt ist, dann meldet der Chat, was nicht stimmt (z. B. "Kein Amisia-Talentcode ..."), und nichts ändert sich.

### F-123 Ausrüstungsziele: Katalog mit Sets und Itemsuche
- Version: 2.45.0
- Status: gebaut
- Prüfung: Wenn du im Fenster Ausrüstungsziele "Katalog" klickst, dann stehen links Raid-Sets, Dungeon-Sets, PvP-Sets, Handwerks-Sets und Welt-Sets mit der Zahl ihrer Sets; leere grau.
- Prüfung: Wenn du Handwerks-Sets und dann "Devilsaur Armor" anklickst, dann stehen beide Teile mit Slot, Stufe, Zuwachs und Quelle darunter, und "Set anprobieren" zieht sie dem Modell an; "Anprobe leeren" wieder aus.
- Prüfung: Wenn du "Wolfs" in die Suche tippst und "Alle" klickst, dann listet Amisia jedes bekannte Item mit "Wolfs" im Namen, das beste für dich oben.
- Prüfung: Wenn du "Meine Stufe" klickst, dann steht im Bereich 1 bis deine Stufe und die Liste folgt.
- Prüfung: Wenn du ein Teil per Rechtsklick "Als meine Wahl" setzt, dann zeigt "Ziele" es in seinem Slot mit Stern.
- Notiz: Spec `docs/specs/2026-10-17-ziele-katalog.md` (freigegeben 2026-10-17); Wunsch mit zwei Bildschirmfotos eines anderen Addons.
- Notiz: 2.46.0: Kategorie "Ruf" (je Fraktion eine Gruppe der Items mit Rufbedingung aus ItemSparse, F-124).
- Notiz: seit 2.65.0 im Ausrüstungsplaner (D-80): das Fenster gibt es nicht mehr.

### F-129 Ausrüstungsziele: Stufen-Sets im Katalog
- Version: 2.50.0
- Status: gebaut
- Prüfung: Wenn du im Fenster Ausrüstungsziele "Katalog" klickst, dann steht links ganz oben "Stufen-Sets"; mit "Alle" (Stufe 1 bis 60) zeigt sie die Zahl 6, mit "Meine Stufe" nur die Bereiche bis zu deiner Stufe.
- Prüfung: Wenn du "Stufen-Sets" und "Alle" wählst, dann stehen dort "Stufe 1 bis 19", "Stufe 20 bis 29", "Stufe 30 bis 39", "Stufe 40 bis 49", "Stufe 50 bis 59" und "Auf Stufe 60", jedes mit "N/M" Teilen, die du schon hast.
- Prüfung: Wenn du ein Stufen-Set anklickst, dann stehen darunter je Slot das beste Item für deine Spezialisierung am oberen Ende des Bereichs, mit Slot, Stufe, Zuwachs und Quelle; der Tooltip des Sets sagt "Das Beste je Slot für deine Spezialisierung auf Stufe N."
- Prüfung: Wenn du eine andere Spezialisierung oder den Spielstil wechselst, dann ändern sich die Stufen-Sets mit; "Set anprobieren" zieht ein Stufen-Set dem Modell an, Rechtsklick auf ein Teil "Als meine Wahl" setzt es als deine Wahl.
- Notiz: Wunsch des Nutzers 2026-11-05 ("kannst du dich nach items set für gewisse lvl bereiche erstellen und unsere bis liste dafür aktualisieren"); Auswahl: im Katalog, berechnet, 10er-Schritte. Rechnet wie die Simulation (`ns.BisFor`) mit deiner Klasse, Spezialisierung, Fraktion, Quellen, Waffenplan und Ausschlüssen; die BiS-Empfehlungen (bis_picks.json) gehen vor. Neue Items aus `/amisia scan` kommen mit dem nächsten `build.py data` hinein.
- Notiz: seit 2.65.0 im Ausrüstungsplaner (D-80): das Fenster gibt es nicht mehr.

### F-132 Realistische Quellen und eigener Tooltip
- Version: 2.51.0
- Status: gebaut
- Prüfung: Wenn du die Ausrüstungstabelle (`/amisia gear`) oder die Ziele öffnest, dann ist der Chip "Weltdrops" aus und von Stufe 1 bis 50 stehen keine epischen Items mehr mit "?" und Stufe 1, sondern Quest-, Dungeon-, Handwerks- und Händler-Items.
- Prüfung: Wenn du "Weltdrops" einschaltest, dann kommen grüne und blaue Welt-Drops dazu, aber nie epische.
- Prüfung: Wenn du mit "AH" an ein Item kommst, dann hat es eine feste Quelle (z. B. hergestellt oder Dungeon-Drop, bindet beim Anlegen); ein Item, das nur im Auktionshaus gesehen wurde, kommt nicht.
- Prüfung: Wenn du im Katalog nach "Prophezeiung" suchst, dann zeigen die Items der Stufe 30 Namen und Symbol, und der Tooltip nennt Slot, Gegenstandsstufe, Werte, Quellen und "Aus Amisias Scan: der Server beschreibt dieses Item nicht (mehr)."
- Notiz: Wunsch des Nutzers 2026-11-05 ("können wir bei den set nur realistischge sachen rein machen die man würklich bekommt", Bildschirmfoto der Tabelle voller 288xxx-Epics). DECISIONS D-59.
- Prüfung: Wenn du im Katalog die ID 19572 suchst, dann nennt das Item als Quelle "Händler: Illiyana Moonblaze" statt "Quelle unbekannt".
- Notiz: Nachtrag 2026-11-20: Items, die keine eigene Quelle kennt, bekommen ihre Quellen aus QuestieDB (DECISIONS D-157, "Alles wie die anderen"); im ersten Bau 465 Items mehr mit Quelle.
- Notiz: Nachtrag 2026-11-20 (Schritt 2): Items ohne Quelle nach QuestieDB bekommen sie von den Item-Seiten von foreverchanges.pro (`build.py web`, DECISIONS D-157 Nachtrag); 229 neue Forever-Items mit Quelle, 935 noch ohne. MetaForge nicht (Bedingungen verbieten Skripte). Im Spiel zu sehen: ID 271934 (Insurgent's Manifesto) nennt "Händler: Bryanna Embreeze" im Brachland statt "Quelle unbekannt".

### F-122 Seite Raids
- Version: 2.45.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Ausrüstung öffnest, dann steht links "Raids" direkt unter "Dungeons", und die Seite listet Barrow Deeps (10), Hyjal Summit (20) und Onyxia's Lair (40), vor dem 09.12. mit "ab 09.12.".
- Prüfung: Wenn du auf der Seite Dungeons bist, dann steht dort kein Raid mehr, auch nicht mit Stufe 60.
- Prüfung: Wenn du Onyxia's Lair wählst, dann zeigt das Bild den Raid mit Onyxias Modell und darunter die bekannte Beute; "Wegpunkt" setzt das Kartenziel auf den Eingang in den Düstermarschen. In den Tiefengrabhügeln steht kein "Boss <Nummer>", höchstens zuletzt ein Eintrag "Trash".
- Prüfung: Wenn du `/amisia raids` eingibst oder in der Suche einen Raid anklickst, dann öffnet sich die Seite Raids.
- Prüfung: Wenn du eine Raid-ID hast (braucht: Raid), dann steht in der Spalte ID "bis <Tag Uhrzeit>".
- Notiz: Spec `docs/specs/2026-10-17-raids-seite.md` (freigegeben 2026-10-17). Trash im Raid: D-261.

### F-128 Verzauberungs-Vorschläge je Slot
- Version: 2.48.0
- Status: gebaut
- Prüfung: Wenn du als Zauberer oder Heiler das Quadrat neben deiner Einhandwaffe anklickst, dann steht Zauberkraft bzw. Heilkraft oben unter "Empfohlen", "Oberster Zauberer" steht nirgends, und Feurige Waffe oder Stahlwaffenkette stehen nur unter "Weitere für dieses Item".
- Prüfung: Wenn das getragene Item verzaubert ist, dann steht der Name der Verzauberung oben, und jede Zeile darunter zeigt den Gewinn gegen diese; ist nichts besser, steht dort "Du hast schon die beste".
- Prüfung: Wenn du mit der Maus über eine Zeile fährst, dann nennt der Tooltip Quelle, Mindeststufe, Reagenzien mit der Zahl in deinen Taschen und die Gildenmitglieder, die das Rezept kennen.
- Prüfung: Wenn du einen Slot ohne mögliche Verzauberung wählst (Ring, Schmuck, Hals), dann gibt es keinen Abschnitt "Verzauberung".
- Prüfung: Wenn du mit Alt + Rechtsklick die Karte eines Slots am Charakterfenster öffnest, dann steht oben die Zeile "Verzauberung: ..."; ein Klick darauf öffnet das Fenster Ausrüstungsziele auf diesem Slot.
- Notiz: Spec `docs/specs/2026-10-31-verzauberungen.md`, freigegeben 2026-10-31 ("Passt").
- Notiz: seit 2.167.1 nur noch Verzauberungen, die man haben kann und die der Spezialisierung helfen (DECISIONS D-269). "Mächtige Intelligenz" und "Mächtiger Geist" fehlen, bis jemand sie im Spiel sieht.

### F-127 Talentrechner: Builds aus Links der Talentrechner-Seiten
- Version: 2.48.0
- Status: gebaut
- Prüfung: Wenn du einen Link von talentsforever.com in das Feld "Code" der Seite Talente einfügst und Enter drückst, dann zeigen die Bäume genau den Build der Seite (gleiche Talente, Ränge und Punkte je Baum), der Chat meldet "Code übernommen: <Klasse>, <Punkte> Punkte." und im Feld steht ein `AT1.`-Code.
- Prüfung: Wenn du dasselbe mit einem Link von wowforevertalents.com machst, dann gilt dasselbe.
- Prüfung: Wenn du `/amisia talente <Link>` eingibst, dann öffnet sich die Seite Talente mit diesem Build.
- Prüfung: Wenn du im Plan Sekundär einen Link übernimmst, dann bleibt Primär unverändert (auch nach `/reload`).
- Prüfung: Wenn du einen Link mit einem Fehler einfügst (z. B. eine Ziffer zu viel im ersten Baum), dann steht im Chat, warum es nicht geht, und der Plan bleibt, wie er war.
- Notiz: Spec `docs/specs/2026-10-31-talent-links.md`, freigegeben 2026-10-31 ("Passt"). Gebaut ohne Beispiel-Links nach den bekannten Formaten; ob die Bäume der Seiten in derselben Reihenfolge stehen wie im Spiel, zeigt erst die Prüfung im Spiel.

### F-121 Talentrechner: zwei Pläne je Klasse
- Version: 2.45.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Talente (oder im Fenster Talentrechner) unten den Knopf "Primär" klickst, dann steht dort "Sekundär", die Bäume zeigen den zweiten Plan der Klasse (beim ersten Mal leer) und unten steht "Plan Sekundär".
- Prüfung: Wenn du im Plan Sekundär Talente verteilst, zurück auf "Primär" und wieder auf "Sekundär" wechselst (auch nach `/reload`), dann sind beide Pläne noch so, wie du sie verlassen hast; Seite und Fenster zeigen denselben Plan.
- Notiz: Wunsch des Nutzers 2026-10-17 ("können wir bei Talentrechner 2 preset speichern", Bildschirmfoto der Reiter Primär/Sekundär). Gespeichert in `AmisiaDB.talents.plans2`; der erste Plan bleibt in `plans`, alte Pläne sind also Primär.

### F-081 Großes Talentfenster
- Version: 2.20.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Talente unten rechts "Talentrechner" klickst (oder `/amisia talente gross` eingibst, oder den Reiter mit dem Bogenschützen-Symbol rechts am Amisia-Fenster), dann öffnet sich das Fenster "Talentrechner" mit denselben drei Bäumen, größer (44-px-Symbole), mit Klasse, Stufe, Talentiert, Punkten, "Eigene laden", "Alles zurücksetzen", Code und dem Hinweis "Linksklick: +1 · Rechtsklick: -1 · Shift: alle Ränge"; kein Knopf und kein Rangschild berührt den Rand seines Baums.
- Prüfung: Wenn du im Fenster ein Talent anklickst, dann zeigt die Seite Talente denselben Rang und dieselben Punkte (und umgekehrt); der Reiter am Amisia-Fenster ist markiert, solange das Fenster offen ist.
- Prüfung: Wenn du Strg gedrückt hältst und über dem Fenster das Mausrad drehst, dann wird es in 5-%-Schritten größer oder kleiner (zwischen 70 und 150 %), und unter Einstellungen, Talente steht derselbe Wert bei "Größe des Talentfensters (%)"; der Schieber dort ändert die Größe sofort.
- Prüfung: Wenn du das Fenster verschiebst und `/reload` machst, dann öffnet es sich an derselben Stelle; "Fensterposition zurücksetzen" (Einstellungen, Oberfläche) setzt es in die Bildschirmmitte, Escape schließt es.
- Notiz: Wunsch des Nutzers 2026-10-10 ("können wir das fenster wo die talente sind größer machen oder besser skalieren") mit Bildschirmfoto von 2.19.0.

### F-051 Berufe: Rezepte, Lager, Händlergunst
- Version: 2.9.1
- Status: gebaut
- Prüfung: Wenn du `/amisia berufe` eingibst, dann öffnet sich die Seite Berufe mit den Rezepten deines Berufs, deinem Rang und den Reagenzien jedes Rezepts.
- Prüfung: Wenn du das Berufsfenster einmal öffnest, dann zeigt der Filter "Bekannt" genau die Rezepte, die du kennst.
- Prüfung: Wenn du `/amisia berufe lager` eingibst, dann siehst du die Lagerobjekte (Camping) mit Beschreibung ("Beschreibung lädt ..." nur kurz).
- Prüfung: Wenn du `/amisia berufe gunst` eingibst, dann zeigt die Seite die Händlergunst und welche Items einen Handwerksauftrag haben.
- Notiz: seit 2026-10-11 ist die Rezeptliste nach der Lernstufe sortiert (dann nach Gelb, dann Name); vorher die Reihenfolge der Daten.
- Notiz: 2.57.0: Filter "Bekannt: …" und "Quelle: …" als Auswahllisten, "N von M Rezepten", leere Liste nennt, welcher Filter Rezepte zurückbringt, mit "Filter zurücksetzen" (Bildschirmfoto des Nutzers mit 0 Rezepten bei Bekannt + Händlergunst + Gilde).

### F-137 Berufsroute mit Einkaufsliste
- Version: 2.58.0
- Status: gebaut
- Prüfung: Wenn du auf der Seite Berufe Schneiderei wählst und auf "Route" schaltest, dann zeigt die Route Schritte von deinem Rang bis zum Höchstrang mit Lehrerschritten an den Limits, jeder Rang in genau einem Schritt (wo kein Rezept mehr Punkte gibt, sagt der Schritt das); bei Alchimie kommt keine Transmutation in die Route.
- Prüfung: Wenn du einen Schritt herstellst und dabei einen Punkt bekommst, dann steht die Route danach auf dem neuen Rang, ohne `/reload`.
- Prüfung: Wenn du ein Material der Einkaufsliste in die Tasche legst, dann steigt "hast" und "fehlt" sinkt; bei genug wird die Zeile grün.
- Prüfung: Wenn du "auch Händler" wählst, dann kann ein Schritt "Rezept kaufen: ... bei <Händler>" in die Route kommen; ein Klick setzt den Wegpunkt zum Händler.
- Prüfung: Wenn ein Twink auf demselben Realm und derselben Fraktion Stoff in Taschen oder Bank hat und du dich mit ihm einloggst und einmal die Seite Berufe öffnest, dann steht die Menge danach bei deinem Hauptcharakter in der Einkaufsliste unter "Twinks"; ein Twink der anderen Fraktion zählt nicht.
- Notiz: Spec `docs/specs/2026-11-06-berufsroute.md`, freigegeben 2026-11-06.

### F-052 Magier-Schriftrollen
- Version: 2.10.0
- Status: gebaut
- Prüfung: Wenn du als Magier `/amisia schriftrollen` eingibst, dann öffnet sich die Seite Schriftrollen mit "Arkanes Verständnis: N / N" und den Schriftrollen nach Stufe, gefärbt wie im Berufsfenster.
- Prüfung: Wenn du `/amisia schriftrollen ergebnisse` eingibst, dann zeigt sie die möglichen Ergebnisse; mit `bibliothek` die Bücher für die Bibliothek mit "N von N Büchern abgegeben".
- Prüfung: Wenn du bei einem Eintrag "Weg" klickst, dann setzt Amisia den Wegpunkt auf seinen Ort.

## Addon: Sammeln und Daten

### F-190 Der N100 übernimmt den Spielstand von selbst
- Version: 2.82.0
- Status: gebaut
- Prüfung: Wenn du ausloggst und danach 5 Minuten Ruhe, bis zu 15 Minuten Takt und (außer beim ersten Mal) 6 Stunden seit dem letzten Lauf vergangen sind, dann steht in `~/addons/_auto/amisia-data.txt` ein Block "Spielstand vom <Zeit>: übernommen auf Branch auto/sv-<Tag> (...), Prüfung grün." mit "Neu gegenüber main: ... Items, ... Kills ..." und den geänderten Dateien.
- Prüfung: Wenn der Spielstand die Prüfung rot macht, dann sagt der Block "Prüfung ROT:" mit den ersten fehlschlagenden Zeilen, und der Branch `auto/sv-<Tag>` bleibt.
- Prüfung: Wenn der Spielstand nichts Neues bringt, dann steht dort nur "Spielstand vom ...: nichts Neues gegenüber main." und es entsteht kein Branch.
- Prüfung: Wenn C gelaufen ist, dann zeigen `git status` und `git log -1` auf main dasselbe wie vorher; veröffentlicht wird erst mit `build.py data` auf main und `build.py release`.
- Notiz: Spec `docs/specs/2026-11-13-spielstand-uebernehmen.md`; DECISIONS D-122. Nur auf dem N100 (`tools/auto_data.py`, derselbe Timer), nichts davon im Spiel. Sofort: `python3 tools/auto_data.py --force-sv`; nachsehen: `--dry-run`; aus: `~/addons/_auto/amisia-sv.off`. Ein Bericht über einen Client-Build, dessen Daten main schon hat, wird durch eine Zeile "main hat diese Daten inzwischen" ersetzt.

### F-053 Item-Scan
- Version: 1.2.1
- Status: im Spiel geprüft (2026-10-06)
- Prüfung: Wenn du außerhalb einer Instanz `/amisia scan 1 5000` eingibst, dann meldet der Chat "Scan gestartet: ID 1 bis 5000, N Anfragen pro Sekunde ..." und später "Scan fertig: N Items gespeichert ...".
- Prüfung: Wenn du `/amisia scan status` eingibst, dann nennt der Chat den Stand; `/amisia scan stop` hält an, in einer Instanz pausiert der Scan von selbst.
- Prüfung: Wenn du nach dem Scan ausloggst, dann steht der Scan in der Datei Amisia.lua, die der PC an den N100 schickt.
- Notiz: Scan des Nutzers 2026-10-06 kam als Amisia.lua an (20.934 Items); 2.5.4 wurde damit gebaut.

### F-054 Scan-Daten aufräumen
- Version: 2.13.0
- Status: im Spiel geprüft (2026-10-08)
- Prüfung: Wenn du `/amisia scan aufräumen` eingibst, dann meldet der Chat "Scan aufgeräumt (Stand ...): N Items, N Quellen und N offene IDs entfernt, etwa N KB ...".
- Prüfung: Wenn du danach `/reload` machst und ausloggst, dann ist Amisia.lua auf wenige KB geschrumpft (vorher rund 2,4 MB).
- Prüfung: Wenn "Ausgewertete Scan-Daten beim Login entfernen" (Einstellungen, Werkzeuge) an ist, dann räumt Amisia das einige Sekunden nach dem Login von selbst auf, ohne Ruckler.
- Notiz: 2026-10-08: die Amisia.lua des Nutzers kam nach dem ersten Login mit 2.13.0 mit 15 KB statt 2,3 MB an, die Marke `scan.trim` trägt den Stand 2026-10-08; das automatische Aufräumen lief.

### F-055 Quellen-Sammler: Quests, Händler, Weltdrops
- Version: 2.6.0
- Status: im Spiel geprüft (2026-10-07)
- Prüfung: Wenn du eine Quest annimmst und abgibst, dann zählt `/amisia quellen` sie ("Quellen: N Quests, N Händler, N Weltdrop-NPCs ...").
- Prüfung: Wenn du einen Händler mit Ausrüstung oder Rezepten ansprichst, dann zählt er als Händler, mit seinen Waren, Preisen und Ort.
- Prüfung: Wenn du einen Gegner mit einem Weltdrop plünderst, dann zählt er unter Weltdrop-NPCs.
- Notiz: Amisia.lua vom 2026-10-07 hatte 4 Quests mit Geber, Ort und EP, 3 Händler (Handor mit 41 Waren) und 2 Weltdrop-Gegner; der Nutzer bestätigte Quests angenommen und abgegeben zu haben. Die Händlerpreise (2.9.6, 0 gilt als unbekannt) sind danach nicht mehr eigens geprüft.

### F-056 Item-Sammler aus Taschen, Händlern, Loot und Tooltips
- Version: 1.2.1
- Status: gebaut
- Prüfung: Wenn du `/amisia sammeln` eingibst, dann schaltet der Item-Sammler aus oder an; die Seite Werkzeuge (Expertenmodus) zeigt "Item-Sammler: an, N Items mit Quelle.".
- Prüfung: Wenn du ein neues Item looten oder beim Händler siehst, dann steigt die Zahl der Items mit Quelle.

## Seite

### F-187 Drops ohne Kopieren auf die Website
- Version: 2.82.0
- Status: gebaut
- Prüfung: Wenn nach einem Datenbau (`python3 tools/build.py data`) und dem Push der Reiter Loot Tables geöffnet wird, dann zeigt er die Kills, deren Beute du selbst geöffnet hast, ohne dass du "Drops für die Website" kopiert und eingefügt hast; in der Gilde gehörte Kills zeigt nur das Addon (D-153).
- Prüfung: Wenn du danach denselben Text "Drops für die Website" im Reiter Import einfügst, dann sagt das Feld "(0 new, n already on the site from the data build)", und nach "Add the kills" bleiben die Zahlen in Loot Tables gleich.
- Notiz: Spec `docs/specs/2026-11-13-drops-website.md`; DECISIONS D-119. Live mit dem Push eines Datenbaus, nicht mit einem Addon-Release. Die Datei `Amisia-Website/data/drops-forever.js` ist öffentlich und trägt keine Namen von Spielern, Gilde oder Realm.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-057 Loot Log und Vergaben auf der Website
- Version: 1.1.0
- Status: gebaut
- Prüfung: Wenn du auf der Website den Reiter Loot Log öffnest, dann stehen dort alle Vergaben mit Raider, Item, Boss und Datum, Items mit Wowhead-Link.
- Prüfung: Wenn du als Editor angemeldet "Add award" nutzt und "Save changes" klickst, dann steht die Vergabe nach einem Neuladen noch da.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-058 Anmeldung, Editoren und Versionen
- Version: 1.1.0
- Status: gebaut
- Prüfung: Wenn du auf der Website "Sign in with Discord" klickst, dann bist du angemeldet, und als Editor erscheinen die Reiter Import und Settings.
- Prüfung: Wenn du in Settings eine frühere Version wiederherstellst ("Restore"), dann zeigt die Seite den alten Stand, und "Discard" verwirft ungespeicherte Änderungen.
- Prüfung: Wenn du nicht angemeldet bist, dann siehst du alles, kannst aber nichts ändern, und nirgends steht eine E-Mail-Adresse.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-059 Import der Addon-Exporte
- Version: 1.5.0
- Status: gebaut
- Prüfung: Wenn du im Reiter Import den Export des Addons einfügst und "Preview import" klickst, dann zeigt die Vorschau Raider, Kills, Vergaben, Ersatzbank und Verspätungen.
- Prüfung: Wenn du denselben Export zweimal einfügst, dann kommt nichts doppelt hinein.
- Prüfung: Wenn du einen Loot-Export eines anderen Addons einfügst, dann liest die Seite ihn ebenfalls.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-060 Nights und Attendance
- Version: 1.1.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Nights öffnest, dann steht jede Raidnacht mit Raidern und Loot; ein Start vor 06:00 zählt zur Nacht davor.
- Prüfung: Wenn du den Reiter Attendance öffnest, dann zeigt er, wer an welcher Nacht da war, mit Quote; die Ersatzbank zählt nach Settings "Bench counts as".
- Prüfung: Wenn eine Nacht nicht zählen soll (nur Trash), dann steht sie unter Nights mit "(not counted for attendance)" und zählt nicht in die Quoten.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-061 Armory und Slot Coverage
- Version: 1.1.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Armory öffnest, dann siehst du die Raider mit ihrem Loot; ein Klick auf einen Raider zeigt seine Items.
- Prüfung: Wenn du den Reiter Slot Coverage öffnest, dann zeigt eine Tabelle, welcher Raider in welchem Slot schon Raid-Loot hat.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-062 Wishlist
- Version: 1.8.0
- Status: gebaut
- Prüfung: Wenn du angemeldet im Reiter Wishlist ein Item mit "Add to wishlist" wünschst, dann steht es mit Priorität 1 bis 3 und Notiz in der Liste, und der Loot Log zeigt beim Boss den Bedarf.
- Prüfung: Wenn du die Wunschliste des Addons (Seite Ausrüstung, Wunschliste, "Für die Website") bei "Paste from the addon" einfügst, dann kommen die Wünsche dazu.
- Prüfung: Wenn der Raider das Item bekommen hat, dann gilt der Wunsch als erfüllt.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-063 Loot Tables aus beobachteten Drops
- Version: 2.3.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Loot Tables öffnest, dann zeigt er je Dungeon und Boss die Items mit Dropchance aus den Kills der Gilde ("N Kills").
- Prüfung: Wenn du einen Drop-Export des Addons importierst, dann steigen die Zahlen der Kills.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-064 Roster mit Twinks
- Version: 2.4.0
- Status: gebaut
- Prüfung: Wenn du im Reiter Roster einen Twink mit seinem Main verknüpfst, dann zählen Loot, Attendance und Stats für den Main; "Unlink" löst es wieder.
- Prüfung: Wenn du "Copy for the addon" klickst, dann kopiert die Seite die Twink-Liste für das Addon (siehe F-028).
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-065 Loot Council
- Version: 2.10.0
- Status: gebaut
- Prüfung: Wenn du als Editor im Reiter Loot Council einem Item eine Reihenfolge von Spielern und eine Notiz gibst und speicherst, dann steht die Prio dort für alle.
- Prüfung: Wenn du "Copy for the addon" klickst und im Addon importierst, dann zeigt der Item-Tooltip im Spiel dieselbe Prio (siehe F-029).
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-066 Stats und Hall of Fame
- Version: 2.10.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Stats öffnest, dann zeigt er pro Spieler Items, Raids und Teilnahme (Twinks beim Main) und die Hall of Fame.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-067 Points (DKP/EPGP) auf der Website
- Version: 2.11.0
- Status: gebaut
- Prüfung: Wenn du als Editor im Reiter Points DKP oder EPGP einstellst, dann zeigt er den Stand jedes Spielers; "Apply correction" bucht eine Korrektur mit Grund, "Apply the decay" den Verfall.
- Prüfung: Wenn du einen Addon-Export mit Punkten importierst, dann kommen die neuen Buchungen dazu, ohne alte doppelt.
- Prüfung: Wenn du "Copy for the addon" klickst und es im Addon auf der Seite Punkte einfügst, dann zeigt das Addon denselben Stand (siehe F-032).
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-068 Crafting
- Version: 1.1.0
- Status: gebaut
- Prüfung: Wenn du den Reiter Crafting öffnest, dann stehen die raidwürdigen Rezepte mit den Raidern, die sie herstellen können.
- Prüfung: Wenn du angemeldet "I can craft this" klickst und "Save professions", dann stehst du als Hersteller beim Rezept.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-069 Mats: Materialanfragen und Bestand
- Version: 1.1.0
- Status: gebaut
- Prüfung: Wenn du angemeldet im Reiter Mats eine Anfrage stellst ("Send request"), dann sehen die Editoren sie und können "Handed out" oder "Decline" wählen.
- Prüfung: Wenn das Addon eine Gildenbank-Zählung exportiert hat und du sie importierst, dann zeigt Mats den Bestand vom Zähltag.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).

### F-070 TBC-Archiv
- Version: 2.0.0
- Status: gebaut
- Prüfung: Wenn du auf der Website "TBC archive" klickst, dann zeigt sie den TBC-Ledger mit dem Hinweis "You are looking at the TBC Anniversary archive. It is read-only." und nichts lässt sich ändern.
- Prüfung: Wenn du "Back to Forever" klickst, dann bist du wieder beim Forever-Ledger.
- Notiz: entfernt am 2026-12-21 mit der Website (D-251).
