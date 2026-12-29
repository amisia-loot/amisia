# Spec: Modul Charaktere: alle eigenen Charaktere auf einer Seite

Stand: 2026-12-12 · Status: gebaut, im Spiel ungeprüft (Auftrag des Nutzers 2026-12-12, "mach 2" auf die Liste neuer Module) ·
Feature: F-292 (Modul, Seiten, Sammeln), F-293 (Item-Suche und Tooltip über alle Charaktere) · Entscheidung: D-219

## Ziel

Wer mehrere Charaktere spielt, muss heute umloggen oder mehrere Reiter öffnen, um zu wissen, wer wie viel Gold hat,
wer ausgeruht ist, wessen Raid-ID frei ist, wo eine Abklingzeit bereit ist und auf welchem Twink ein Item liegt.
Gelöst ist es, wenn ein Reiter das alles zeigt und der Tooltip eines Items sagt, welcher Charakter es hat.

## Was es tut

- **Neues Modul** `Amisia_Characters` ("Amisia: Charaktere"), nur WoW Forever, ab Werk aus (bis 2.178.0 an, D-307), braucht nur den Kern. Reiter
  "Charaktere" im Hauptfenster, drei Seiten in der Leiste:
  - **Übersicht:** eine Zeile je Charakter: Klassensymbol und Name in Klassenfarbe, Stufe (unter 60 mit EP in
    Prozent), Ruhe ("ausgeruht 120 %", hochgerechnet mit "etwa"), Itemstufe, Gold, freie Taschenplätze, Haltbarkeit (rot unter 30 %),
    Berufe mit Skill als Symbole, Marken (Raid-ID, Abklingzeit bereit, Post läuft ab), zuletzt gesehen. Spalten
    sortierbar, oben "Gold gesamt". Klick auf eine Zeile klappt die Einzelheiten auf oder öffnet die Detailansicht: Ort beim Ausloggen,
    Gasthaus ja/nein, Berufe, IDs mit Reset, Abklingzeiten, Post mit Ablauf, getragene Ausrüstung als Symbole. Rechtsklick: "Hauptcharakter
    oben anheften", "Ausblenden", "Vergessen ..." (mit Rückfrage).
  - **Gegenstände:** Suchfeld (ab 2 Zeichen, Umlaute wie `Search.Norm`) über Taschen, Bank, Post und Getragenes aller Charaktere und die
    gezählte Gildenbank; je Item Symbol, Name in Qualitätsfarbe, Summe und "Vulo Lager 40 (Bank), Vulo Vultrox 3
    (Taschen)". Ohne Suchtext: Auswahl eines Charakters zeigt dessen Bestand. Filter: Alle, Taschen, Bank, Post, Getragen.
    Alt- bzw. Shift-Klick wie überall in Amisia (Link in den Chat, Anprobe).
  - **IDs & Abklingzeiten:** Tabelle Instanz x Charakter (frei/gesperrt mit "4/10" und Reset) und darunter die
    Berufs-Abklingzeiten je Charakter (bereit, oder Restzeit), aus den Daten, die es schon gibt.
- **Item-Tooltip:** darunter "Deine Charaktere: 63" und je Charakter eine Zeile "Vulo Lager 40 (Bank 40)", höchstens 6
  Zeilen, dann "und 2 weitere"; nur, wenn mehr als der gespielte Charakter es hat oder es auf dessen Bank oder in dessen Post liegt. Einstellung, an.
- **Karte auf der Übersicht** "Charaktere": Gold gesamt, bereite Abklingzeiten, ausgeruhte Charaktere, Post, die bald abläuft.
- **Hinweis beim Login:** eine Chatzeile, wenn bei einem Charakter Post mit Inhalt in höchstens 3 Tagen abläuft. Einstellung, an.
- **Suche** im Hauptfenster: Gruppe "Deine Charaktere" (Name öffnet die Einzelheiten; ein Item zeigt die Seite Gegenstände).
- **Befehl** `/amisia charaktere` (en `characters`), dazu `/amisia charaktere <Text>` für die Item-Suche.

## Was es ausdrücklich nicht tut

- Nichts senden: keine Nachricht an Gilde oder Gruppe, nichts auf die Website, nicht im Export. Gold und Taschen gehen niemanden etwas an.
- Keine Auktionspreise und kein Vermögenswert (Nutzer 2026-11-06), keine Spielzeit (`/played` schreibt in den Chat).
- Keine Post verschicken oder öffnen, keine Items bewegen.
- Keine zweite Speicherung von Raid-IDs, Abklingzeiten, Berufen und Itemstufe: gelesen werden die vorhandenen Daten des Kerns.
- Keine Charaktere anderer Spieler (dafür gibt es die Seite Mitglieder).

## Abläufe

Jeder Charakter wird erfasst, sobald man ihn einmal spielt: beim Login, bei Änderungen (Gold, EP, Taschen, Ausrüstung) gesammelt
nach 5 s und beim Ausloggen; Bank beim Öffnen und Schließen der Bank, Post beim Öffnen und Schließen des Briefkastens. Charaktere,
die Amisia schon kennt (Itemstufe, IDs, Berufe), stehen sofort in der Liste, unbekannte Werte als "-" mit dem Tooltip
"Einmal einloggen, dann kennt Amisia es.". Gleiches gilt für Bank und Post ("Bank noch nie geöffnet").

## Abnahmekriterien

- Wenn du den Reiter "Charaktere" öffnest, dann stehen dort alle deine Charaktere; die noch nicht neu eingeloggten mit "-" bei Gold.
- Wenn du dich mit einem Twink einloggst, die Bank öffnest und zurück wechselst, dann zeigt seine Zeile Gold, freie Plätze,
  Haltbarkeit und Ruhe, und "Gold gesamt" zählt ihn mit.
- Wenn du unter "Gegenstände" einen Stoff suchst, den ein Twink auf der Bank hat, dann steht dort sein Name mit Anzahl und "Bank".
- Wenn du mit der Maus auf so ein Item gehst, dann nennt der Tooltip "Deine Charaktere" mit Summe und Namen.
- Wenn ein Twink eine Raid-ID oder eine Berufs-Abklingzeit hat, dann steht sie auf "IDs & Abklingzeiten" mit Reset bzw. Restzeit.
- Wenn du einen Charakter per Rechtsklick vergisst, dann ist er weg und kommt erst mit seinem nächsten Login zurück.

## Sonderfälle

- **Kampf, Kampfsperre, geheime Werte:** gelesen wird nur außerhalb des Kampfs, jeder Wert durch `ns.Plain`; ein unlesbarer Wert lässt den alten stehen.
- **Ausgeruht** rechnet Amisia hoch: je 8 Stunden 5 % einer Stufe im Gasthaus oder der Hauptstadt, draußen ein Viertel, höchstens
  150 %; Stufe 60 zeigt "-". Ob Forever so rechnet, ist nicht belegt: darum "etwa", und der nächste Login misst es nach.
- **Neuer Charakter mit altem Namen:** andere GUID, der Eintrag beginnt neu. **Nachnamen:** Schlüssel ist der volle Name wie in `AmisiaDB.account`.
- **Andere Realms oder Fraktion:** im Tooltip und in der Übersicht mit Fraktionszeichen bzw. Realm; die Summen zählen alle, der Tooltip des Goldes nennt sie je Realm.
- **Post:** nur, was der Briefkasten zeigt (höchstens 50 je Öffnen, mehr: "und weitere im Briefkasten"); Nachnahme zählt nicht als Besitz;
  eigenes Versandtes an einen Twink zählt erst, wenn der Twink den Briefkasten öffnet. Abgelaufene Post fällt weg.
- **Nach dem Kampf** liest Amisia Taschen, Ausrüstung und, solange ihr Fenster offen ist, Bank und Post nach; ein Ladebildschirm schließt beide.
- **Nichts angelegt** gilt erst, wenn seit dem letzten Ladebildschirm Ausrüstung gelesen wurde, nie beim Ausloggen. **Währungen** in der Post sind keine Items.
- **Behälter:** leere oder noch nicht geladene Taschen beim Login (0 Plätze), ein Bankfach mit Tasche, aber ohne Plätze, und Briefe, deren Items fehlen, überschreiben nichts. Schlüsselring und Reagenzientasche zählen mit, falls es sie gibt.
- **Leere Daten:** eine kurze Erklärung statt einer leeren Tabelle. **Englisch:** über `Locales/enUS_characters.lua`. **TBC, Era:** das Modul lädt nicht.
- **Modul aus:** es wird nichts mehr gesammelt; die gespeicherten Daten bleiben.

## Missbrauch/Vertrauen

Nichts Fremdes kommt herein, nichts geht hinaus. Die Feedback-Meldung und der Fehlerbericht nehmen diese Daten nicht mit, der Selbsttest nennt keinen Goldbetrag; ebenso nicht der Datenlauf des N100.

## Daten

- `AmisiaDB.chars = { v = 1, list = { [voller Name] = e } }`, höchstens 50 Charaktere (die ältesten fallen heraus); `e = { at, guid, realm, faction, race, class, level,
  money, xp, xpMax, rested, resting, zone, dur, free, slots, bags, bank, bankAt, mail, mailAt, mailMore, worn, hidden }`. `bags`, `bank`, `worn`:
  Text `"item:anzahl,..."` (nach Item summiert); `mail` Liste `{ bis, gold, "item:anzahl,..." }`, höchstens 50.
- Einstellungen, Abschnitt `chars` "Charaktere": `chars.tooltip` (an), `chars.mailHint` (an), `chars.card` über die bestehende Kartenwahl. Angeheftet und Sortierung: Seitenzustand, keine Einstellung.
- Keine Nachricht, keine Blob-Art, keine Exportzeile, nichts auf der Website.
- Neuer Ordner `Amisia_Characters/` (TOC, `LICENSE`, `Characters/Module.lua`, `Locales/`, `Gear/` bzw. `Core/` der Sammler, `UI/Pages/`), `tools/modules.py`, Release, Seite Module, Reiter-Symbol, CurseForge-Paket. Auf dem PC einmal die Verknüpfung des Ordners.

## Offene Fragen

Nichts.

## Entscheidungen

- 2026-12-12: Nutzer wählt aus fünf Vorschlägen "Charaktere" ("mach 2"); der Vorschlag nannte Gold, Ruhe-EP, Raid-IDs,
  Abklingzeiten, Haltbarkeit und die Suche "wer hat dieses Item" -> D-219. Eigenes Modul, an ab Werk, rein lokal.
- 2026-12-12, beim Bau: `dur` ist die niedrigste Haltbarkeit, dazu `durAvg` der Schnitt. "Vergessen" merkt sich den Namen in
  `AmisiaDB.chars.gone`, weil der Kern den Charakter weiter kennt. Die Berufe der Twinks (auch Sammelberufe, die nie ein
  Berufsfenster haben) schreibt der Kern in `AmisiaDB.account.chars[name].profs`. Ohne Suchtext zeigt "Gegenstände" den
  Bestand aller Charaktere, nicht nur den eines gewählten. Einstellung `chars.card` als eigener Schalter.
  Ausgeblendete Charaktere zählen auch in Summen, Tooltip und Suche nicht.
