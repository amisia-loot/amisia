# Spec: Ausrüstung eines Gildenmitglieds im Ausrüstungsplaner ansehen

Stand: 2026-12-06 · Status: freigegeben ·
Feature: F-277

## Ziel

Aus der Mitgliederliste (Gilde > Mitglieder) heraus die angelegte Ausrüstung eines Gildenmitglieds sehen: am
Modell im Ausrüstungsplaner, mit Item-Tooltips und Wertung. Gelöst ist es, wenn ein Offizier vor dem Raid prüfen
kann, was ein Raider trägt, ohne neben ihm zu stehen.

## Was es tut

- **Mitgliederliste:** Im Menü einer Zeile steht oben neu "Ausrüstung ansehen". Es fehlt bei Mitgliedern ohne Amisia,
  die auch nicht in der Gruppe sind, und wenn das Modul Ausrüstung aus ist.
- **Ansicht im Ausrüstungsplaner:**
  - Der Klick öffnet Ausrüstung > Ausrüstungsplaner mit dem Mitglied.
  - Über dem Modell steht "<Name> Stufe 60 · Schatten" in der Klassenfarbe, darunter "Stand: vor 3 Std." oder "jetzt".
  - Die Plätze am Modell zeigen seine Teile, mit dem Tooltip des echten Links samt Verzauberung und Zufallswert.
    Das Modell trägt sie.
  - Die Wertung rechnet mit seiner Spec, wie bei den eigenen Teilen.
- **Nur zum Ansehen:**
  - Rechts steht statt der Vorschläge die Liste seiner Teile je Platz: Name, Stufe und der Anteil an der Wertung.
  - Ziele, Wunschliste und Vorlagen sind grau mit "Nur für deinen Charakter." (wie bei F-257).
  - "Meine (Name)" kehrt zum eigenen Charakter zurück.
- **Woher die Daten kommen:**
  1. Ein Mitglied mit Amisia schickt seine Teile auf Anfrage (Flüstern, nur innerhalb der Gilde).
  2. Ist er offline, zeigt Amisia den zuletzt gesehenen Stand, falls es einen gibt. Sonst steht da: "Noch keine
     Ausrüstung von <Name>. Sie kommt, sobald <Name> online ist."
  3. Hat er kein Amisia, steht aber in deiner Gruppe und in Reichweite, fragt Amisia das Spiel (Betrachten, F-169),
     außerhalb von Kämpfen.
- **Neue Einstellung** "Meine Ausrüstung mit der Gilde teilen" (Abschnitt Gilde, an). Ist sie aus, antwortet der
  Client "teilt nicht", und der Fragende liest "<Name> teilt die Ausrüstung nicht."

## Was es ausdrücklich nicht tut

- Keine Vorschläge oder Upgrades für das Mitglied (das wäre F-257 mit fremdem Besitz). Das kann ein späterer
  Schritt werden.
- Keine Taschen, keine Bank, keine Talente, keine Berufe. Nur die 19 angelegten Plätze (Kopf bis Wappenrock, ohne
  Hemd).
- Kein ständiges Senden an die ganze Gilde: Ausrüstung geht nur auf Anfrage und nur an den Fragenden.
- Keine Fremden außerhalb der Gilde, außer per Betrachten in der eigenen Gruppe.
- Die Seite Ausrüstung (Puppe, Simulation) bleibt beim eigenen Charakter.

## Abläufe

1. **Offizier fragt:** Er öffnet Gilde > Mitglieder, klickt auf "Kim Eisherz" und wählt "Ausrüstung ansehen".
2. **Anfrage:** Der Planer öffnet sofort mit dem zuletzt gesehenen Stand, falls es einen gibt, sonst mit "Wird
   geladen ...". Ist Kim online, geht eine Anfrage an ihn.
3. **Antwort:** Sein Client prüft, ob der Fragende in der Gilde ist und ob er heute noch nicht zu oft gefragt hat.
   Dann schickt er seine 19 Plätze, Stufe, Klasse und Spec. Beim Fragenden füllt sich die Ansicht, "Stand: jetzt".
4. **Ohne Amisia:** Fraktur steht in der Gruppe neben dem Offizier, hat aber kein Amisia. Amisia betrachtet ihn
   (außerhalb von Kämpfen), liest die Teile und zeigt sie. Sie werden nicht gespeichert.
5. **Später:** Nach `/reload` oder am nächsten Tag zeigt "Ausrüstung ansehen" bei Kim (offline) den Stand von
   gestern, mit Datum.

## Abnahmekriterien

- Wenn du in Gilde > Mitglieder auf einen Online-Spieler mit Amisia klickst und "Ausrüstung ansehen" wählst, dann
  zeigt der Ausrüstungsplaner sein Modell mit seinen Teilen, seinem Namen, seiner Stufe, seiner Spec und "Stand:
  jetzt" (braucht: Gilde).
- Wenn du mit der Maus auf einen seiner Plätze gehst, dann zeigt der Tooltip sein Item mit Verzauberung (braucht:
  Gilde).
- Wenn derselbe Spieler offline ist, dann zeigt "Ausrüstung ansehen" den letzten Stand mit "Stand: vor …"
  (braucht: Gilde).
- Wenn das Mitglied "Meine Ausrüstung mit der Gilde teilen" ausgeschaltet hat, dann liest du "<Name> teilt die Ausrüstung
  nicht." (braucht: Gilde).
- Wenn du "Meine (Name)" wählst, dann ist wieder dein eigener Charakter mit Zielen und Wunschliste da.

## Sonderfälle

- **Kampf und Kampfsperre:** Es wird nichts gesendet und nichts betrachtet, die Anfrage wartet bis danach. Eine
  Antwort aus dem Kampf geht erst danach heraus.
- **Schlachtfeld und Arena:** Es gibt kein Senden.
- **Twinks:** Jeder Charakter hat seinen eigenen Stand. Die Zeile eines Twinks unter seinem Main (F-210) fragt
  den Twink.
- **Nachnamen:** Die Anfrage geht an den Namen aus der Gildenliste. Die Antwort zählt nur, wenn der Server
  denselben Absender setzt.
- **Englischer Client:** Die Itemnamen liefert der Client des Fragenden, Specs und Klassen kommen aus der Locale.
- **Unbekannte Items:** Ein Item, das der Client noch nicht kennt, lädt nach. Der Platz zeigt so lange das Fragezeichen
  des Spiels.
- **Mehrere Fragende:** Fragen drei oder mehr innerhalb von 2 Sekunden, antwortet der Client trotzdem einzeln per
  Flüstern. Die Antwort ist klein (eine bis zwei Nachrichten).
- **Alte Versionen:** Ein Mitglied ohne diese Version antwortet nicht. Nach 10 Sekunden steht da "<Name> hat eine
  ältere Amisia-Version."

## Missbrauch/Vertrauen

- Gefragt und geantwortet wird nur zwischen Gildenmitgliedern, laut Gildenliste und dem Absender, den der Server
  setzt. Fremde bekommen nichts.
- Die Antwort geht nur an den Fragenden. Eine Antwort, um die niemand gebeten hat, wird verworfen, ebenso eine von
  einem anderen Absender.
- **Drossel:** Der Antwortende gibt einem Fragenden höchstens alle 30 Sekunden eine Antwort und allen zusammen
  höchstens 20 in 10 Minuten. Der Fragende fragt denselben Spieler höchstens alle 30 Sekunden.
- **Inhalt Feld für Feld geprüft:**
  - höchstens 19 Plätze, nur bekannte Platznummern;
  - je Platz eine Itemnummer mit höchstens 3 Zusatzzahlen (Verzauberung, Zufallswert, Seed);
  - Stufe 1 bis 60, Klasse aus der Liste der Klassen, Spec aus der Liste der Specs dieser Klasse.
  - Alles andere wird verworfen. Der Fragende baut den Itemlink selbst, es kommt kein fremder Text ins Fenster.
- **Privatsphäre:** Teilen ist abschaltbar. Was einmal gekommen ist, bleibt beim Fragenden, bis 30 Tage vergehen.

## Daten

- **Nachricht `AR`** (Ausrüstung erfragen), Fragender an das Mitglied, Flüstern:
  - Felder: 4 hex Anfrage-ID, Zeit des zuletzt gesehenen Stands oder `-`.
  - Abstand 30 s je Ziel, nur Gildenmitglieder.
- **Nachricht `AT`**, Mitglied an den Fragenden, Flüstern: Anfrage-ID, `N` (nichts neu) oder `X` (teilt nicht).
- **Blob `AG`** (beim Bau 2026-12-06 statt eines `AT G` mit zweitem Teil: der Blob-Weg der anderen Austausche ist
  schon gedrosselt und geprüft), Mitglied an den Fragenden, Flüstern, Schlüssel `0000-00-02:<Anfrage-ID>`:
  `{v = 1, at, l = Stufe, c = Klasse, s = Spec, i = {[Platz] = "id[:enchant[:suffix[:unique]]]"}}`.
- **Neuer Schlüssel** `AmisiaDB.memberGear`:
  - Form: `{v = 1, chars = {[voller Name] = {at, lvl, class, spec, items = {[slot] = itemString}}}}`.
  - Höchstens 150 Charaktere, 30 Tage nach dem letzten Sehen weg. (Beim Bau: Die Gildenliste ist beim Laden noch
    nicht da, darum fällt ein Ehemaliger erst nach 30 Tagen heraus.)
- **Neue Einstellung** `members.shareGear` (an), im neuen Abschnitt "Mitglieder" der Gilde.
- Die Ansicht im Planer ist Seitenzustand (`planMember`, nil = eigener Charakter) und bleibt nach `/reload` nicht
  gewählt.
- ARCHITECTURE (Nachrichten, Schlüssel, Module), eine neue Entscheidung D-207.

## Offene Fragen

1. Wie öffnet man es? Vorschlag: ein Menüpunkt "Ausrüstung ansehen" oben im Menü der Zeile, der Linksklick öffnet wie
   bisher das Menü. Alternative: Der Linksklick öffnet direkt die Ausrüstung, das Menü kommt mit Rechtsklick.
2. Nur auf Anfrage, oder schickt jeder seine Ausrüstung beim Login an die ganze Gilde, damit auch Offline-Mitglieder
   immer einen Stand haben? Vorschlag: nur auf Anfrage. Das spart Verkehr, und ein Offline-Mitglied zeigt den Stand,
   den man zuletzt gesehen hat.
3. Soll "Meine Ausrüstung mit der Gilde teilen" standardmäßig an sein? Vorschlag: ja, es ist ohnehin nur die Gilde,
   und das Spiel zeigt dasselbe beim Betrachten.
4. Soll die Ansicht auch Vorschläge für das Mitglied zeigen (was ihm am meisten bringt)? Vorschlag: nicht jetzt, erst
   Ansehen und Wertung. Vorschläge können ein zweiter Schritt sein.

## Entscheidungen

- 2026-12-06: Der Nutzer sagte zur Spec "Passt". Damit gelten die vier Vorschläge:
  1. Ein Menüpunkt "Ausrüstung ansehen" kommt ins Menü der Zeile.
  2. Ausrüstung wird nur auf Anfrage geschickt.
  3. Das Teilen ist standardmäßig an.
  4. Es gibt erst einmal nur das Ansehen mit Wertung, ohne Vorschläge.
