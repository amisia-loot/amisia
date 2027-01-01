# Entscheidungen

Die Entscheidungen des Nutzers (und die Regeln, die aus seinen Antworten folgen), gesammelt aus den
Erinnerungen und den Entwürfen unter `docs/superpowers/specs`. Jede steht mit Datum, Grund, Folge
und wie sie gehalten wird. Wer eine Entscheidung ändert, ändert diesen Eintrag im selben Commit
(neues Datum, alter Stand in einem Satz unter "Folge"). Technische Verträge (Nachrichten, Zeilen,
gespeicherte Schlüssel) stehen in [ARCHITECTURE.md](ARCHITECTURE.md).

`tools/tests/test_contracts.py` prüft, dass jeder Eintrag Datum, Entscheidung, Grund, Folge und
"Durchgesetzt durch" (oder "Nicht maschinell geprüft") hat und dass jeder hier genannte Test
existiert.

## D-01 WoW Forever mit allem, TBC Anniversary und Classic Era nur mit dem Raid-Teil; TBC lebt auf der Seite nur als Archiv

**Datum:** 2026-10-25 (zuerst 2026-10-05)
**Entscheidung:** Das Addon zielt auf WoW Forever (TOC-Interface 16001) mit allen Teilen. Seit F-126 lädt es
auch auf TBC Anniversary (20506) und Classic Era mit SoD und Hardcore (11509), dort aber nur mit dem Raid-Teil
(D-57). Mists, Retail und andere Clients bleiben weg. Die Seite zeigt nur Forever im Spielwähler; der TBC-Ledger
der Gilde bleibt als schreibgeschütztes Archiv lesbar. Für TBC/Era gibt es keine Seite, keinen Ledger und keine Daten.
**Grund:** Die Gilde zieht nach Forever (Start 2026-11-04); zwei vollständige Clients verdoppelten Arbeit und
Review-Funde. Nutzer 2026-10-25 mit einem Screenshot von 2.46.1 auf TBC/Classic: "Nur Raid-Teil + sauberes UI".
**Folge:** Kein TBC-Code des alten 1.9-Clients und keine Daten oder Seiten für TBC/Era; die Forever-Teile laden nur
mit `[AllowLoadGameType camelot]` (D-57). Generierte Daten tragen `[AllowLoadGameType camelot]`.
Amisia-Website/data/tbc.js und Co. waren nur noch Archiv (kein Neubau; mit der Website entfernt, D-251). Bis 2026-10-25 galt: nur Forever
(`## Interface: 16001` allein), nie wieder TBC- oder Fremdversions-Code.
**Durchgesetzt durch:** `tests/test_forever_only.lua`, `tests/test_tbc_raid.lua`, `tests/test_era_raid.lua`,
`tools/tests/test_contracts.py::test_the_toc_loads_the_forever_parts_on_forever_only`,
`tools/tests/test_contracts.py::test_no_tbc_client_left_in_the_addon`.

## D-02 Keine Links auf Fan- und Datenseiten; Wowhead-Itemlinks sind in Ordnung

**Datum:** 2026-10-05
**Entscheidung:** Keine Links auf foreverchanges.pro oder ähnliche Daten-/BiS-Fanseiten, weder im
Addon (auch nicht als kopierbarer Text) noch auf der Website. Wowhead-Itemlinks auf der Seite sind
erlaubt ("auf wowhead führen ist ok").
**Grund:** "ich will keine links"; die Bedingungen dieser Seiten verbieten das Kopieren ihrer
Sammlungen. Amisia baut eigene Daten und Ansichten.
**Folge:** Nie "Mehr Infos"-Links oder Link-outs als Feature vorschlagen. Einzelne Nachschläge von
Hand zur Prüfung sind erlaubt, Übernahme von Daten oder BiS-Listen nicht.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_no_links_to_fan_sites` (erlaubte Hosts:
Wowhead/zamimg und die eigenen Dienste der Seite; in `Amisia/LICENSES/` dazu fsf.org und gnu.org, weil
der GPL-Text unverändert mitgeht). Seit D-251 prüft der Test nur noch das Addon; die Website und ihr Test der
Wowhead-Links sind entfernt.
**Nachtrag 2026-10-31 (F-127):** Der Talentrechner liest eingefügte Build-Links von talentsforever.com und
wowforevertalents.com. Beide Namen dürfen im Code und im Tooltip des Code-Felds stehen, nie als `http`-Link;
Amisia exportiert keinen Link dorthin und fragt die Seiten nie ab.

## D-03 Nie per Skript von wago.tools, Wowhead oder foreverchanges laden

**Datum:** 2026-10-07
**Entscheidung:** Client-Tabellen kommen nur aus dem eigenen Export des Nutzers
(`tools/export_db2.ps1` auf dem PC, über Syncthing nach `~/addons/_wago`). Kein Skript und kein
Agent lädt von wago.tools, Wowhead oder foreverchanges. Fehlt eine Tabelle: in die Listen von
`tools/export_db2.ps1` eintragen und den Nutzer bitten, es laufen zu lassen.
**Grund:** robots.txt von wago.tools verbietet Bots, Wowhead sperrt Agenten; dem Nutzer wurde
zugesagt, das einzuhalten. Subagenten haben es zweimal (2026-10-06/07) trotzdem getan.
**Folge:** Jeder Subagenten-Auftrag sagt es ausdrücklich. Bekannte Altlasten, die noch Wowhead
abfragen: die Icon-Suche in
`tools/build_scan.py` (seit 2026-10-08 auf Wunsch des Nutzers standardmäßig aus, nur noch mit `--wowhead`); sie ist im Test als Ausnahme benannt und
wird nicht erweitert. wowsrc.com ist eine vom Nutzer akzeptierte Eingabe (D-04), keine dieser Ausnahmen. Das frühere Skript fill_quality (Qualitäten des TBC-Archivs per Wowhead) ist seit 2026-10-08 gelöscht: Forever hat die Qualität aus Scan und `ItemSparse`, das Archiv ist fertig.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites`.
**Nachtrag 2026-11-10 (D-101):** Für wago.tools gilt seit 2026-11-10 D-101: `tools/fetch_tables.py` (nur dieses
Skript) lädt dort die CSV-Exporte der Client-Tabellen über die beiden Wege, die robots.txt und llms.txt der Seite
Programmen jetzt erlauben. Wowhead und foreverchanges bleiben verboten wie oben.
**Nachtrag 2026-11-20 (D-157):** Der Nutzer auf die Frage, ob Item-Quellen wie bei den bekannten Addons
(OneForAll, FojjiCore, Questie, AtlasLoot) übernommen werden sollen, mit allen Folgen genannt: "Alles wie die
anderen". Seitdem lädt `tools/questie_data.py` (nur dieses Skript, `python3 tools/build.py questie`) die
Forever-Daten von QuestieDB über die GitHub-API, eine Anfrage nach der anderen. foreverchanges.pro und
metaforge.app erlauben Item-Seiten in ihrer robots.txt; sie kommen erst in einem zweiten Schritt und nur in dem
Rahmen, den ihre robots.txt erlaubt. Seit Schritt 2 (Nachtrag zu D-157) fragt `tools/web_sources.py` die Item-Seiten
von foreverchanges.pro; MetaForge bleibt draußen, weil seine Bedingungen Skripte ohne Erlaubnis verbieten. Wowhead bleibt verboten:
seine robots.txt sperrt KI-Agenten ausdrücklich (anthropic-ai, ClaudeBot, Claude-Web), Amisia hält das ein.
**Nachtrag 2026-12-05 (D-201):** Vier offene Quellen der Forever-Community kommen per Skript dazu, nur über
`tools/open_sources.py` (`build.py sources`): die Addon-Daten von foreverdb.net (Manifest, Zip, Datendateien; deren
robots.txt lädt Werkzeuge ausdrücklich ein und wird bei jedem Lauf gelesen), Forever Drop Tables, EG Link output und
Shortest Path Forever über die GitHub-API. Wowhead bleibt verboten.

## D-04 Lizenzen der Datenquellen

**Datum:** 2026-11-04 (zuerst 2026-10-06, dann 2026-10-15)
**Entscheidung:** AllTheThings (MIT) ist freigegeben, mit dem Lizenztext in
`Amisia/LICENSES/AllTheThings-MIT.txt` (in einer Lizenzdatei, nicht in der UI). QuestieDB hat
keine Lizenz und ist entfernt. wowsrc.com bleibt eine Eingabe der Builds ("Ja können wir alles
nutzen"; die Lizenz hat der Nutzer entschieden, nicht geprüft). Seit 2026-11-04 keine Daten und keine
Grafik unter einer Copyleft-Lizenz: OneForAll (GPL-3.0) und AtlasLoot (GPL-2.0) sind aus den Builds
entfernt, damit Amisia seine eigene Lizenz frei wählen kann. Ersatz: die Berufsstufe der Rezepte aus
den Client-Tabellen (`build_gear.client_crafts`: das höhere von `SkillLineAbility.MinSkillLineRank`
und der `RequiredSkillRank` des Rezept-Items; gegen die alten Werte 1535 von 1540 gleich), Anleger und
die Flugmeister, die AllTheThings fehlen, von Hand in `tools/forever_transports.json` (die bekannten
Classic-Orte, im Spiel zu prüfen), die Karten-Symbole eigene (`tools/make_place_icons.py`); die
Dungeon-Beute, Dungeon-Quests und Eingänge, die nur OneForAll kannte (23 Beute-Quellen, 6 Quests,
3 Eingänge der neuen Forever-Dungeons), lernt Amisia im Spiel (Sammler, D-50).
Daten, die andere Repos von Wowhead/foreverchanges kopiert haben, sind nicht nutzbar, auch wenn das
Repo MIT ist.
**Grund:** Lizenztreue. Nutzer 2026-11-04 beim CurseForge-Upload: "kommen wir die sachen die unter
license sind selber neu erstellen", nach der Aufstellung "ok mach das". Bis dahin war OneForAll 5.x
seit 2026-10-15 freigegeben ("Nutz OneForAll 5.6.0 als Quelle", für die Orte der Karte "OneForAll als
Quelle passt") und machte Amisia GPL-pflichtig.
**Folge:** Neue Daten nur aus diesen Quellen; jede generierte Datei nennt im Kopf Generator und
Quellen, jede mit AllTheThings-Daten steht in dessen Lizenzdatei. Eine neue Lizenzdatei unter
`Amisia/LICENSES/` oder eine Quelle mit Copyleft entscheidet der Nutzer vorher. Fremde Addons sonst
nie nennen (D-05).
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_every_generated_file_names_its_generator_and_sources`,
`tools/tests/test_contracts.py::test_questie_data_only_through_its_reader`, `tools/tests/test_build_quests.py::test_the_licence_names_every_file_from_allthethings`,
`tools/tests/test_build_gear.py::test_recipes_and_their_skill_come_from_the_client_tables`.
**Nachtrag 2026-11-20 (D-157):** Der Nutzer: "Alles wie die anderen" (Item-Quellen wie die bekannten Addons
nehmen, D-03/D-04 dafür lockern, Amisia wird GPL-3.0; die Lizenz des CurseForge-Projekts hat er schon auf GPL-3.0
gestellt). Damit gilt: Amisia steht unter der GPL-3.0 (`LICENSE` im Repo und in jedem der drei Addon-Ordner,
`## X-License: GPL-3.0` in jeder TOC). Das Verbot von Copyleft-Daten oben entfällt. QuestieDB (GPL-3.0 für Beiträge
seit 21.10.2026, ältere aus Questie übernommene Inhalte mit unklarer Lizenz, "when in doubt all rights reserved")
ist erlaubt und kommt per Skript von GitHub (`tools/questie_data.py`); `Amisia/LICENSES/THIRD-PARTY.md` nennt es mit
diesem Vorbehalt, neben AllTheThings (MIT). Daten anderer Addons nur unter einer verträglichen Lizenz und mit
Hinweis in `Amisia/LICENSES/`; Code anderer Addons nie, außer GPL-verträglich und dort vermerkt. Der Satz "QuestieDB
hat keine Lizenz und ist entfernt" oben gilt seitdem nicht mehr. OneForAll und AtlasLoot sind noch nicht wieder
in den Builds (der Test verbietet sie im Kopf der Daten weiter, bis sie jemand mit Lizenzhinweis einbaut).
**Nachtrag 2026-11-22 (D-161, F-230):** Die Gewichte der WoWSims-Simulation für Forever (github.com/wowsims/forever,
MIT, Copyright (c) 2022 wowsims team) sind als Datenquelle erlaubt, nur für die Vorlagen der eigenen Gewichte (`SIM`
in `Amisia/Data/GearWeights.lua`, "<Name> (Sim)"). Lizenztext in `Amisia/LICENSES/WoWSims-MIT.txt`, die Quelle in
`THIRD-PARTY.md` und im Kopf von `GearWeights.lua`. Geladen nur von `tools/wowsims_weights.py` (`build.py wowsims`)
über die GitHub-API, als Text gelesen, nie ausgeführt. Amisias eigene Gewichte nehmen keine Zahl daraus.
**Nachtrag 2026-12-05 (D-201):** Erlaubt sind außerdem ForeverDB (GPL-3.0 mit Pflicht-Quellenangabe nach §7(b),
Lizenztext in `Amisia/LICENSES/ForeverDB-LICENSE.txt`), Forever Drop Tables (nur die Daten, CC BY-SA 4.0; der Code
ist "All rights reserved" und bleibt draußen), EG Link output (CC BY 4.0) und Shortest Path Forever
(GPL-3.0-or-later); die Quellenangaben, die ihre Lizenzen verlangen, stehen in `THIRD-PARTY.md` und im Kopf jeder
Datei, die ihre Daten nutzt. Classic-Daten (CMaNGOS, ForeverDB-Zeilen mit Classic-Marke) nur als Rückfall mit Marke.

## D-05 Keine anderen Addons nennen

**Datum:** 2026-10-04
**Entscheidung:** Andere Addons werden in ausgelieferten Texten, Chat, Kommentaren, erzeugten
Dateien und Commits nicht genannt (in Entwürfen heißen sie "andere Loot-/Raid-Addons"). Ausnahme:
eine Datenquelle, deren Lizenz die Nennung verlangt (D-04). Die Notizen zur Konkurrenz liegen außerhalb
des Repos (`~/addons/_research`).
**Grund:** Wunsch des Nutzers seit der Konkurrenzrecherche.
**Folge:** Gargul-Importe der Seite heißen dort weiter so (die Seite liest deren Export); im Addon
nirgends, mit einer Ausnahme:
**Ausnahme (2026-10-11, Spec `docs/specs/2026-10-11-softres-gargul.md`, Frage 1, Vorschlag übernommen):**
"Gargul" und "softres.it" dürfen genau dort stehen, wo der Nutzer sie zum Verstehen braucht: in der
Vorschau und den Meldungen des Soft-Reserve-Imports ("Gargul-Code erkannt: ...", der Fehlertext mit
softres.it's Knopf "Gargul"), in der Markierung des Würfel-Fensters ("Runde von X (Gargul)"), im Hinweis
des Roll-Fensters der Lootleitung ("Gargul-Runde: Gargul sagt den Gewinner an.") und in Kommentaren.
Die Chatmuster (`Raid/RollWatch.lua`) nennen kein Addon. Einstellungen heißen weiter "andere
Loot-Addons". Kein anderes Addon wird genannt.
**Ausnahme (2026-11-14, F-205, D-131):** Die Ordnernamen `ForeverDungeonJournal` und `FojjiCore` stehen klein
geschrieben in genau einer Codezeile, der Liste `OTHER_DUNGEON_ADDONS` in `Gear/DungeonBar.lua`, nach der die
Dungeon-Leiste sucht. Kein Text, kein Kommentar, kein Commit, keine Chatzeile nennt sie; das Spiel sagt "ein anderes
Addon". Nutzer 2026-11-14 auf die Frage, ob dafür ihre Namen in den Code dürfen: "Automatisch erkennen".
**Ausnahme (2026-11-16, F-220, D-145):** Der Name des meistgenutzten Layer-Addons steht genau in einer Codezeile, der
Präfix-Konstante `OTHER_PREFIX` in `Gear/LayerForeign.lua` (dieselbe Zeichenkette ist sein Ordnername für
`C_AddOns.IsAddOnLoaded`). Kein Text, kein Kommentar, kein Test, kein Dokument, kein Commit nennt ihn; überall sonst
heißt es "das andere Layer-Addon".
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_other_addons_are_not_named_in_the_addon`
(Liste bekannter Addon-Namen; die Ausnahme `NAMED_HERE` erlaubt "gargul" nur in acht Dateien und dort
nur in Kommentaren und Texten von `L[...]`),
`tools/tests/test_contracts.py::test_the_named_exception_stays_narrow` (Commits nicht maschinell geprüft).

## D-06 Aussehen: klassischer Forever-Stil

**Datum:** 2026-10-06
**Entscheidung:** Fenster wie Forevers Berufsfenster (PortraitFrameTemplate, Porträt oben links,
goldener Titel, rotes Schließen-X), rote Knöpfe (`SharedButtonSmallTemplate`), auch jeder Chip (an:
wie er ist + Goldtext, aus: abgedunkelt + grauer Text). Dropdown- und Pfeilknöpfe aus dem Atlas
`common-dropdown-a-button`. Keine Chips mit dem Filterknopf-Atlas `common-dropdown-b-button` (der
eingebrannte Pfeil sah falsch aus; graue Flachboxen waren "graue kacke"). Zurücksetzen mit
`auctionhouse-ui-filter-redx`. Kein dunkler Balken im Kopf. Talentrechner seit 2026-10-10 (2.19.0)
wie das klassische Talentfenster des Spiels: Baumkopf mittig (Name groß in Gold, "N Punkte" klein,
kein Symbol, keine Stufenspalte), eckige Symbole mit dünnem gezeichnetem eckigem Rahmen
(grau-braun gesperrt, gold-braun erreichbar, grün angefangen, hellgold voll mit weichem Leuchten),
Rang auf dunklem Schild unten rechts, gerade Linien mit den Pfeilspitzen `talents-arrow-head-*`; Maße
und Farben in `ns.Theme.TALENT`. Das ersetzt den runden Rand der Aktionsleiste
(`UI-HUD-ActionBar-IconFrame` mit Maske, 2026-10-07) und die dicken `talents-node-square-*`-Atlanten.
Seit 2026-10-10 (2.20.0) zeichnet ein Baukasten die Talente in zwei Größen: auf der Seite 34-px-Symbole
mit mindestens 8 px zum Rand des Baums (`TALENT.PAGE`), im eigenen Fenster "Talentrechner" 44-px-Symbole
mit mindestens 14 px (`TALENT.BIG`); beide zeigen denselben Plan. Das Fenster skaliert für sich
(Einstellung "Größe des Talentfensters (%)", 70 bis 150, Strg + Mausrad) statt die Seite zu vergrößern.
Seit 2026-10-12 (2.29.0) sieht die Seitenliste links im Hauptfenster aus wie die Kategorienliste des
Auktionshauses: jede Seite ein dunkler Balken mit dünnem Bronzerand (`auctionhouse-nav-button`), der
Name golden (`GameFontNormal`, unter der Maus weiß), die gewählte Seite mit dem hellen Goldrand
(`-select`, additiv), Leuchten unter der Maus (`-highlight`), 21 px hoch ohne Abstand wie im Spiel,
keine Symbole (die Seiten behalten ihre Symbole für andere Stellen). In den Suchergebnissen ist eine
Gruppe ein solcher Balken, ein Treffer der eingerückte Unterbalken (`auctionhouse-nav-button-secondary*`),
ebenfalls ohne Symbol. Die Vorlage `AuctionCategoryButtonTemplate` selbst wird nicht geerbt (sie liegt
im Auktionshaus-Addon, das erst am Auktionshaus lädt); `W.NavBar` baut ihre Atlanten und Maße nach
(`ns.Theme.NAVBAR`). Fehlt ein Atlas, bleibt das Aussehen von vorher (Leuchten der Rezeptliste).
Seit 2026-11-06 (D-67) sind Ansichten und Filter keine roten Chips mehr, sondern Textreiter (`W.Tab`, `W.TabCheck`);
rot bleiben die eine Hauptaktion je Ansicht und Knöpfe in Zeilen.
**Grund:** Bildschirmfotos und Wünsche des Nutzers 2026-10-05/06/07; für die Talente das Foto des
klassischen Talentfensters 2026-10-10 ("können wir talente auch so machen") und das Foto von 2.19.0
("können wir das fenster wo die talente sind größer machen oder besser skalieren").
Für die Seitenliste zwei Bildschirmfotos des Nutzers am 2026-10-12 (die Liste und die Kategorienliste
des Auktionshauses: "so soll es aussehen").
**Folge:** Client-Vorlagen und -Atlanten vor eigenen flachen Frames; ein neuer Atlas kommt nur in
`ns.Theme.ATLASES`, wenn er zum Stil passt. Kein `UIDropDownMenu`/`EasyMenu`/`MenuUtil`, keine
Blizzard-Einstellungskategorie, keine fremden Bibliotheken.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_the_forever_look`,
`tools/tests/test_contracts.py::test_no_foreign_libraries_menus_or_combat_log`, die Layoutregeln
(`tools/ui_layout.py`, Atlasliste), `tests/test_style.lua` und für die Talente
`tests/test_talents_page.lua` und `tests/test_talent_window.lua` (Abstände beider Größen), für die
Seitenliste `tests/test_style.lua`, `tests/test_search.lua` und `tests/test_nav_bars_noatlas.lua`.

## D-07 Nur Zeichen, die die Spielschrift hat

**Datum:** 2026-09-14
**Entscheidung:** UI- und Chattexte nutzen nur Zeichen der Spielschrift: Latin-1 mit ä ö ü ß und
"·"; kein Gedankenstrich, keine Auslassungspunkte, keine Pfeile oder Punkte (U+2013, U+2014,
U+2026, Pfeile, U+2022, U+25CF). Symbole sind Texturen.
**Grund:** Die Schrift hat diese Glyphen nicht, sie erscheinen als Kästchen.
**Folge:** Pfeile und Punkte als TGA (`tools/make_icons.py`).
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_no_characters_the_game_font_lacks`.

## D-08 Deutsch und Englisch, die Client-Sprache entscheidet

**Datum:** 2026-10-06 (ergänzt 2026-11-14, D-128)
**Entscheidung:** deDE-Clients sehen Deutsch, alle anderen Englisch. Seit F-199 (D-128) kann der Spieler
Deutsch oder Englisch selbst wählen (`ui.language`); ohne Wahl gilt weiter die Client-Sprache. Deutsch ist Quelltext und
Schlüssel (`L["..."]`), Englisch steht in `Amisia/Locales/enUS_*.lua`.
Maschinenformate (Export, Nachrichten, gespeicherte Schlüssel) übersetzt man nie.
**Grund:** Wahl des Nutzers aus dem Dungeon-Journal-Vergleich; umgesetzt in 2.9.0.
**Folge:** Neuer Text deutsch in `L[...]` plus englischer Eintrag im passenden Teil; Code-Kommentare
englisch; Texte der Website englisch.
**Durchgesetzt durch:** `tools/l10n.py` (in `build.py check`), `tools/tests/test_l10n.py::test_the_addon_is_translated`,
`tests/test_locale_en.lua`, die englischen Addon-Tests (`run.py --locale enUS`).

## D-09 BiS-Picks heißen "BiS-Empfehlung", nicht Gildenempfehlung

**Datum:** 2026-10-06
**Entscheidung:** Von Hand gesetzte BiS-Picks (`tools/bis_picks.json` -> `ns.BIS.PICK`) tragen das
Abzeichen "BiS-Empfehlung" (Schalter `bis.picks`). Sie sind keine Sache der Gilde und heißen nie
"Gilden-Empfehlung".
**Grund:** Ausdrücklicher Einwand des Nutzers.
**Folge:** Neue Picks aus dem Chat: Eintrag in `tools/bis_picks.json`, `tools/build_bis.py`, Tests,
Release.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_bis_picks_are_a_bis_recommendation_not_a_guild_one`,
`tools/tests/test_build_bis.py::test_the_committed_picks_are_valid`.

## D-10 Rage of the Storm bleibt Pick für 30-34

**Datum:** 2026-10-07
**Entscheidung:** Der Pick 280604 Rage of the Storm (Schamane, Verstärkung, Haupthand) gilt für
Stufe 30 bis 34 und wird nicht auf 36-40 verschoben.
**Grund:** Antwort des Nutzers auf die Frage nach der Questreihe (Luft-Totem-Quest, RFK).
**Folge:** Nur der Nutzer verschiebt ihn.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_rage_of_the_storm_stays_at_30_to_34`.

## D-11 Eigene BiS-Wertung, keine fremden Listen

**Datum:** 2026-10-05
**Entscheidung:** "BiS" ist das Ergebnis von Amisias eigener Wertung über eigene Tabellen. Keine
BiS-Listen oder Loot-Tabellen von Websites; die CC-BY-NC-SA-Gewichte eines Leveling-Guides sind durch
eigene, aus Spielmechanik und Client-Tabellen hergeleitete Gewichte ersetzt. Gewertet wird nur, was
jeder Tooltip zeigt; keine Kampfdaten, nichts im Bosskampf. Dropraten sind gezählte Beobachtungen
der Gilde mit Anzahl der Kills.
**Grund:** Bedingungen der Seiten, Erklärbarkeit, Forevers Linie "anzeigen ja, Verstecktes errechnen
nein".
**Folge:** Python (`tools/build_bis.py`) und Lua (`Gear.lua`) rechnen dieselbe Formel.
**Durchgesetzt durch:** `tools/tests/test_score_parity.py`, `tools/tests/test_build_bis.py`,
`tools/tests/test_contracts.py::test_no_foreign_libraries_menus_or_combat_log` (kein Kampflog).

## D-12 Eigene Daten vor gehörten

**Datum:** 2026-10-06
**Entscheidung:** Im Sammler schlägt ein eigener Wert je Feld immer einen von der Gilde gehörten;
gehörte Daten füllen nur Lücken. Die Builds nehmen eigene Werte oder gehörte, auf die sich mindestens
zwei Konten einigen. Drop-, Quellen- und Rezeptaustausch: nur Gildenmitglieder, leise, gedeckelt,
beide Seiten ziehen, niemand ist maßgeblich; Daten werden vereinigt, nie überschrieben.
**Grund:** Ein gehörter, falscher Satz verdrängte sonst echte Beobachtungen.
**Folge:** Jeder empfangene Satz wird geprüft wie ein gespeicherter.
**Nachtrag 2026-11-19 (F-035, Rezeptaustausch):** Der Rezeptaustausch (`Gear/Crafters.lua`) läuft auch im Kampf;
es halten ihn nur die Kampfsperre (`ns.CommHeld`), ein laufender Raid-Abgleich und "Rezepte teilen" aus auf. In einer
Instanz oder einem Schlachtfeld geht weiter nichts hinaus, aber was hinaus wollte, wartet: die Ankündigung `PV`,
die Anfragen `PQ` und die Antwort auf eine Anfrage, die dort ankam (ohne `PW` von drinnen, höchstens `serveMax`,
genommen nur bis `askKeep`); alles geht 5 bis 15 s nach dem Verlassen (`PLAYER_ENTERING_WORLD`,
`ZONE_CHANGED_NEW_AREA`), mit allen bisherigen Deckeln. Neu: eine Suche auf der Seite Berufe fragt 1 s nach der
Eingabe die Hersteller ihrer Treffer, deren Liste älter als 3 Tage ist und die laut Roster online sind, gleich nach
einer neuen Liste (`Cr.AskOld`): dieselbe `PQ` an den Hersteller selbst, keine neue Nachrichtenart; höchstens 6 in
der Minute, einer je Hersteller in 60 s (der Abstand, den der Empfänger für `PQ` hält; der Nutzer nannte 30 s als
Obergrenze), innerhalb der 20 Anfragen der Stunde, nie in einer Instanz, der Sperre oder mit Teilen aus. Grund:
Nutzer 2026-11-19 nach dem Vergleich mit dem Änderungsprotokoll eines anderen Addons; wer im Kampf oder im Dungeon
war, kam sonst erst eine Stunde später dran, und eine Suche zeigte veraltete Hersteller. Bis dahin: nie im Kampf,
in einer Instanz kam eine Anfrage nie an (verworfen). Durchgesetzt durch `tests/test_crafters_sync.lua` (Kampf,
Instanz und der Weg hinaus, die späte Antwort, die Suche mit ihren Grenzen) und `tests/test_crafters_page.lua`
(die Zeile "fragt nach neuer Liste").
**Durchgesetzt durch:** `tests/test_collector.lua`, `tests/test_collect_trust.lua`,
`tools/tests/test_collect_records.py::test_the_build_trusts_own_values_and_heard_ones_two_accounts_agree_on`.

## D-13 Wegpunkte und Pins nur aus eigenen (oder bestätigten) Daten

**Datum:** 2026-10-07
**Entscheidung:** Questgeber-Wegpunkte und -Pins kommen aus den Daten oder aus dem, was dieser
Client selbst gesehen hat; nur Gehörtes setzt keinen Wegpunkt.
**Grund:** Wunsch des Nutzers.
**Folge:** Gilt für Quests, Dungeons und Berufe.
**Durchgesetzt durch:** `tests/test_quests.lua`, `tests/test_dungeon_guide.lua`, `tests/test_professions.lua`.

## D-14 Ein laufender Raid behält sein Punktesystem

**Datum:** 2026-10-08
**Entscheidung:** Wird das Lootsystem (Würfeln, DKP, EPGP) umgestellt, behält der laufende Raid das
System, mit dem er begann; erst der nächste Raid nimmt das neue. Würfel-Raids bekommen keine Punkte
nachträglich.
**Grund:** Vom Nutzer bestätigt.
**Folge:** Die Seite ist die Wahrheit der Stände; das Addon liefert nur Neues (PS/PE/PA/PX).
**Durchgesetzt durch:** `tests/test_points_rounds.lua`, `tests/test_points.lua`
(die Seite als Wahrheit der Stände ist mit D-251 entfernt; das Addon schreibt PS/PE/PA/PX weiter).

## D-15 Nur fertige Versionen erreichen das Spiel

**Datum:** 2026-10-04
**Entscheidung:** Syncthing sendet `~/addons/_release/Amisia`, nicht die Arbeitskopie. Nur ein
committeter Stand kommt mit `tools/release_addon.sh` (über `python3 tools/build.py release`) dorthin.
**Grund:** Halbfertiges soll nie im Spiel landen; der Nutzer arbeitet weiter, während der PC aus ist.
**Folge:** Im Spiel `/reload` nach einem Release; neue Dateien oder Texturen brauchen einen
Neustart. Ingame-Tests macht der Nutzer.
**Durchgesetzt durch:** `tools/release_addon.sh` (verweigert ungesicherte Änderungen),
`tools/tests/test_build_tool.py::test_release_refuses`, `tools/tests/test_build_tool.py::test_release_never_bumps_on_a_failed_check`.

## D-16 Die Version steht nur in der TOC

**Datum:** 2026-10-07
**Entscheidung:** `## Version:` in `Amisia/Amisia.toc` ist die einzige Stelle; Core liest sie
beim Laden. Releases nur über `python3 tools/build.py release X.Y.Z`.
**Grund:** Zwei Stellen liefen auseinander.
**Folge:** Keine Versions-Literale im Lua.
**Nachtrag 2026-11-14 (F-202, D-130):** Die Quelle bleibt `## Version:` in `Amisia/Amisia.toc`. Die Module
(Amisia_Raid.toc bis F-228, `Amisia_Gear/Amisia_Gear.toc`, seit F-228 auch `Amisia_Dungeons/Amisia_Dungeons.toc`, `Amisia_Talents/Amisia_Talents.toc`) tragen dieselbe Version als Kopie: `build.py tocs` und
`release` schreiben sie hinein, `check` (TOC gegen den Ordner) schlägt fehl, solange eine abweicht.

**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_the_version_stands_only_in_the_toc`,
`tools/tests/test_build_tool.py::test_the_repo_toc_has_the_version_and_matches_the_folder`, `tests/test_version_toc.lua`, `tools/tests/test_build_tool.py::test_check_toc_wants_the_core_version_in_the_modules`.

## D-17 Exportregel: Bestehendes bleibt Byte für Byte

**Datum:** 2026-10-05
**Entscheidung:** Bestehende Exportzeilen und Felder ändern sich nie; Neues kommt als neue
Zeilenart mit zwei Buchstaben; der Kopf bleibt `#AMISIA 2`. Freitext steht immer als letztes Feld.
Neue Texte (Drops, Wunschliste) sind eigene Texte, nicht Teil des Raid-Exports, damit
`ns.SessionHash` alter Raids gleich bleibt.
**Grund:** Ältere Seiten überspringen unbekannte Zeilen; Exportmarken bleiben gültig.
**Folge:** Addon-Schreiber und Site-Parser ändern sich im selben Commit; jede Zeile hat ihre Zeile in
ARCHITECTURE.md.
**Nachtrag 2026-12-21 (D-251):** Die Website mit ihrem Parser ist entfernt. Die Regel gilt weiter für den Schreiber des
Addons und seine Zeile in ARCHITECTURE.md.
**Durchgesetzt durch:** nicht mehr nötig; seit 2026-12-25 sind die Exporttexte entfernt (D-282).

## D-18 Sync: ein Hüter, ganze Abbilder, Vertrauen nur über die Gildenliste

**Datum:** 2026-10-05
**Entscheidung:** Den laufenden Raid hält ein Client, der Hüter (Lootleitung mit Offiziersrang); er
sendet nach jeder Änderung das ganze Abbild mit Stand und Prüfsumme. Andere Offiziere schicken
Änderungswünsche. Vertraut wird nur dem Absender, den der Server setzt, und seinem Rang laut
Gildenliste (Rangrecht "Offiziersrang", Flag 22); Daten von Gildenfremden werden ignoriert, auch
Versionsmeldungen. Offiziersnotizen gehen nur per Flüstern an geprüfte Offiziere. Nur der laufende
Raid wird abgeglichen, Schlüssel `Datum:Instanz`.
**Grund:** Schrittweiser Abgleich zwischen Offizieren ist in anderen Addons auseinandergelaufen.
**Folge:** Was eine Nachricht über ihren Absender sagt, dient nur der Anzeige.
**Nachtrag 2026-11-07 (Audit):** Ein Offizier, der in der Raider-Ansicht nur den öffentlichen Teil übernimmt,
behält Notiz, Erstgewinner und "von Hand" seiner Vergaben (`sync.pub`); in der Offiziersansicht fragt er den Offiziersteil
nach, und als neuer Hüter sammelt er eine Revision tiefer, damit ein Offizier mit dem ganzen Stand derselben Revision
antwortet. Angenommenes Restrisiko: Antwortet beim Sammeln niemand mit dem ganzen Stand, kann ein solcher Hüter eine
Notiz (oder Erstgewinner, "von Hand") zurückbringen, die ein Offizier in einer späteren Revision geändert hat; vorher
gingen diese Felder dabei für den ganzen Raid verloren. Treffen sich zwei solche Offiziere derselben Revision, nimmt der
neue Hüter den Teil des anderen und verliert nur die Felder, die er selbst mitgenommen hatte.
**Durchgesetzt durch:** `tests/test_sync_raid.lua`, `tests/test_sync_terms.lua`, `tests/test_sync_ops.lua`,
`tests/test_trust.lua`, `tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`.

## D-19 Nachrichten: zwei Präfixe, nichts in Sperre und Schlachtfeld, kein Dauerfunk

**Datum:** 2026-10-05
**Entscheidung:** Genau zwei Präfixe (`Amisia`, `AmisiaD`), Drosselung pro Präfix selbst
eingehalten, kein Präfixwechsel zum Umgehen. Kanäle nur RAID (eigene Raidgruppe), GUILD, WHISPER;
nie INSTANCE_CHAT. In der Kampfsperre, in Schlachtfeldern und Arenen wird nichts gesendet. In die
Gilde geht eine Versionsmeldung pro Sitzung; Fragen nur auf Knopfdruck (5 Minuten Abstand).
Packen nur mit `C_EncodingUtil` des Clients.
**Grund:** Forevers Sperren und Drosselung; keine fremden Bibliotheken.
**Folge:** Jede neue Nachricht läuft durch `Core/Comm.lua` und bekommt eine Zeile in ARCHITECTURE.md.
Nachtrag 2026-11-10 (D-97): dazu `PARTY`, nur in einer eigenen Gruppe und nur für die geteilten Routen und Punkte
(`RO`, `RD`, `RX`); die Soft-Reserves (D-53) bleiben beim Raid.
**Durchgesetzt durch:** `tests/test_comm.lua`, `tests/test_comm_bus.lua`,
`tools/tests/test_contracts.py::test_two_prefixes_and_one_sender`, `tools/tests/test_contracts.py::test_the_gap_of_every_kind_is_the_documented_one`.

## D-20 Kein Kampflog, keine Kampfdaten

**Datum:** 2026-10-05
**Entscheidung:** Amisia nutzt kein `COMBAT_LOG_EVENT_UNFILTERED`, keine Monster-Rufe, kein
`UNIT_DIED`; Kills kommen aus `ENCOUNTER_START/END`, `BOSS_KILL` und als Rückfall aus dem Lootfenster.
Geheime Werte (Forever) werden über `ns.Plain` erkannt und übersprungen, nie verglichen.
**Grund:** Forever gibt Addons kein Kampflog; Blizzards Linie.
**Folge:** Namen beim Kill werden nach der Sperre gelesen.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_no_foreign_libraries_menus_or_combat_log`, `tests/test_raidlog.lua`.

## D-21 Würfelbereiche und Rangfolge

**Datum:** 2026-09-19
**Entscheidung:** Mainspec `/roll` 1-100, Offspec `/roll 99` 1-99; andere Bereiche gelten nicht,
werden aber gezeigt. Reihenfolge: Reservierung (SR), dann MS, dann OS, dann der Wurf; mit Plus-Eins
weniger MS-Gewinne zuerst unter den MS-Würfen.
**Grund:** Wahl des Nutzers; der Bereich in der Systemmeldung macht jeden Wurf eindeutig.
**Folge:** Gildenwünsche und Loot-Prio ändern die Würfelordnung nicht.
**Durchgesetzt durch:** `tests/test_rolls.lua`, `tests/test_plusone.lua`.

## D-22 Plus-Eins zählt nur Mainspec-Gewinne

*Geändert durch D-214 (2026-12-10): OS-Gewinne zählen mit, abschaltbar; durch D-257 (2026-12-22): ein Haken je Vergabe geht vor.*

**Datum:** 2026-10-05
**Entscheidung:** Plus-Eins zählt nur lebende MS-Vergaben an Spieler; SR, OS, Bank und Entzaubern
zählen nicht (SR-Gewinne als +1: bewusst nein). Twinks zählen für ihren Main.
**Grund:** Entscheidung im Vergabe-Baustein (Assistent, vom Nutzer nicht widersprochen).
**Folge:** Das "+1" eines softres.it-Codes (2026-10-11, D-44) ist nur ein Hinweis im Tooltip und
ändert Amisias Zählung nie.
**Durchgesetzt durch:** `tests/test_plusone.lua`, `tests/test_alts.lua`, `tests/test_softres_code.lua`.

## D-23 Zu spät: nur der erste Raid der Nacht zählt; Raidnacht beginnt um 06:00

**Datum:** 2026-09-24
**Entscheidung:** Ein Start vor 06:00 zählt zur Nacht davor. Verspätungen zählen nur im ersten Raid
einer Nacht (Hyjal zuerst, BT danach). Nur die erste Sichtung zählt; wer von der Ersatzbank kommt
(Offizierseintrag oder `!bench` vor der Grenze), ist nie zu spät.
**Grund:** Regel des Nutzers.
**Folge:** Addon und Seite setzen dieselbe Regel um.
**Durchgesetzt durch:** `tests/test_late.lua`, `tests/test_bench.lua` (die Seite ist mit D-251 entfernt).

## D-24 Materialien: gelernt, Maximum statt Summe

**Datum:** 2026-10-05
**Entscheidung:** Die Liste der Gildenmaterialien wird gelernt (alle Handelswaren der Qualitätsstufe,
die in Raids droppen), nicht im Code benannt; Offiziere nehmen Einträge heraus oder fügen hinzu.
Auf der Seite zählt pro Nacht, Raider und Item das Größere aus Vergabe und Addon-Loot, nie die Summe.
Eine Bankzählung schreibt nie Bestandskorrekturen.
**Grund:** Wunsch des Nutzers ("alle Materialien, die in Raids droppen"); Doppelzählung vermeiden.
**Folge:** Materialien gehen nach Hausregel an die Gildenbank und werden nie angesagt.
**Durchgesetzt durch:** `tests/test_mats_learn.lua`, `tests/test_mats_migrate.lua` (die Seite
ist mit D-251 entfernt).

## D-25 Keine Spielernamen in Drop-Daten

**Datum:** 2026-10-05
**Entscheidung:** Ein Drop-Satz trägt eine Kennung aus der Leichen-GUID und eine zufällige
Client-Kennung, keinen Spielernamen; Exportzeilen und Seitendaten ebenso.
**Grund:** Datensparsamkeit beim Gildenaustausch.
**Folge:** Der gleiche Kill zählt einmal, egal wie viele ihn sehen.
**Durchgesetzt durch:** `tests/test_drops.lua`.

## D-26 Gewünschtes ändert keine Vergaberegel; Loot-Prio und Wünsche kommen von der Seite

**Datum:** 2026-10-05
**Entscheidung:** Gildenwünsche, Loot-Prio und "Wer braucht das?" zeigen Hinweise (Tooltip, "W",
"P1", Reihenfolge im Vergabe-Dialog), ändern aber nie die Würfelordnung. Die Website ist die Quelle
für Wünsche, Twinks, Loot-Prio und Punkte; das Addon bekommt sie als Einfügeblock und schickt eigene
Änderungen als Exportzeilen zurück. "Wer braucht das?" geht nie in den Raidchat.
**Grund:** Offiziere entscheiden; die Seite ist der gemeinsame Ort.
**Folge:** Eingefügter Text ist unvertraut und wird Feld für Feld geprüft.
**Durchgesetzt durch:** `tests/test_loot_prio.lua`, `tests/test_need.lua`,
`tools/tests/test_contracts.py::test_paste_in_blocks`.

## D-27 Eine Lootleitung pro Raid, Antworten per Flüstern

**Datum:** 2026-10-05
**Entscheidung:** Genau ein Client sagt Loot an und beantwortet `!sr`/`!bench`: der Plündermeister,
sonst der Schlachtzugsleiter, in Offiziersansicht (`loot.lead = "me"` übernimmt, wenn der Leiter
Amisia nicht hat). Antworten immer per Flüstern an den rohen Absender. Ansagen nur im Schlachtzug,
einmal pro Leiche; Chat nur über `ns.Say`, in der Sperre wird gewartet.
**Grund:** Zwei Offiziere mit Amisia sollen nicht doppelt posten.
**Folge:** Der Nutzer erwartet Master Loot (eine Tausch-Warteschlange ist nicht gewünscht). Ausnahme (2026-10-09, Spec `docs/specs/2026-10-08-loot-abend.md`): ein Handel-Helfer für vergebene Items, die doch in einer Tasche liegen, als Liste mit Knopf, keine Warteschlange für jeden Loot (gebaut als D-39).
**Durchgesetzt durch:** `tests/test_lootannounce.lua`, `tests/test_srchat.lua`, `tests/test_chat.lua`.

## D-28 Daten werden erst bei Bedarf gebaut

**Datum:** 2026-10-07
**Entscheidung:** Große generierte Tabellen liegen beim Login nur als Text vor (`ns.LazyData`) und
werden beim ersten `ns.Data(...)` gebaut; Verfügbarkeitsprüfungen nur über `ns.HasData`/`ns.DataSize`.
**Grund:** Kurzer Login, wenig Speicher für Spieler, die die Seiten nie öffnen.
**Folge:** Neue große Daten über `tools/lua_data.py` `lazy()`; seit 2026-10-08 ohne überflüssige
Leerzeichen (`lua_data.compact`, Zeilen bleiben) und auch die Gewichte (`GEAR_WEIGHTS`). Ereignisse
(Login, Taschen, Bank, Logout) bauen keine Tabelle; was sie aus einer brauchen, merken sie sich, wenn
eine Seite sie ohnehin gebaut hat (`ns.DataLoaded`; seit 2026-11-06 die Liste der Berufsreagenzien in
`prof.bags`, F-137).
**Durchgesetzt durch:** `tests/test_lazy_data.lua`, `tests/test_prof_route_lazy.lua`, `tools/tests/test_lua_data.py`.

## D-29 Wertung der Ersatzbank und Discord-Text

**Datum:** 2026-10-05
**Entscheidung:** Das Addon exportiert, wer auf der Ersatzbank stand; wie das zählt, entscheidet die
Website (`state.benchMode`, Standard: anwesend). Der Discord-Text entsteht nur im Addon und nur für
Offiziere.
**Grund:** Nur der Plündermeister hat alle Vergaben; die Seite bekommt keinen deutschen Text.
**Folge:** -
**Nicht maschinell geprüft**

## D-30 Der Twin wird nicht mehr gepflegt

**Datum:** 2026-10-06
**Entscheidung:** Die claude.ai-Artefaktkopie der Seite ("Twin") wird nicht mehr gepflegt; die Seite
auf GitHub Pages ist die einzige. Das Artefakt bleibt unangetastet stehen.
**Grund:** "mach was du für richtig hältst".
**Folge:** Keine Twin-Schritte bei Releases; Build-Skript, Stempel und Hook sind entfernt.
**Nicht maschinell geprüft**

## D-31 Arbeitsweise der Agenten

**Datum:** 2026-10-07
**Entscheidung:** Subagenten nur als `opus-medium` (Entwürfe, Umsetzung über mehrere Dateien,
Reviews, Korrekturen) oder `sonnet-medium` (einfache Aufgaben); nie Fable. Lange Aufträge sagen:
"alles selbst, keine Sub-Agenten/Helfer/Workflows". Jeder Auftrag nennt D-03.
**Grund:** Wunsch des Nutzers; verschachtelte Agenten starben mit ihrem Auftraggeber (verlorene
Arbeit, halbe Worktrees).
**Folge:** Commits, Pull Requests und Release-Texte tragen keine Zeile über Claude als Mitautor und keinen Hinweis
auf ein Werkzeug (Nutzer am 2026-12-30: "will ich nie iwo sehen"; vorher endeten Commits mit so einer Zeile).
**Durchgesetzt durch:** `tools/tests/test_build_tool.py` (der Release-Commit); der Rest nicht maschinell.

## D-32 Gruppen- und Gildentests erst nach dem Start

**Datum:** 2026-10-07
**Entscheidung:** Sync, Master Loot, Würfe, Drop-Austausch, Sammler-Austausch und die Kampfsperre im
Bosskampf werden mit der Gruppe/Gilde erst nach dem Start von WoW Forever (2026-11-04) geprüft; bis
dahin nur Solo-Prüfungen (`/amisia selbsttest`).
**Grund:** Vorher keine Gruppe.
**Folge:** Alles Gruppenbezogene bleibt bis dahin nur im Test-Stub belegt (`tests/run.py`
Mehr-Client-Tests).
**Nicht maschinell geprüft**

## D-33 Die Seite: Sicherheit und Datenschutz

**Datum:** 2026-09-16
**Entscheidung:** E-Mail-Adressen sieht nur der Besitzer, nie ein E-Mail-Rückfall für Anzeigenamen.
Im `onAuthStateChange`-Callback nie auf Supabase warten. `refreshRole` setzt die Rolle erst nach der
Antwort zurück. Wer online ist, läuft über die Tabelle `presence` (Herzschlag), nicht über
Realtime-Presence. Mitgliederdaten stehen nicht im Ledger-JSON.
**Grund:** Datenschutz; Deadlocks und verlorene Speicherungen in der Praxis.
**Folge:** Nach jeder Änderung an Amisia-Website/data/*.js BUILD_ID in Amisia-Website/index.html erhöhen (bis D-251).
**Nachtrag 2026-10-17 (Sicherheitsprüfung):** Wer Besitzer oder Editor ist, entscheidet nur, was ein Konto
nicht selbst ändern kann: die bestätigte E-Mail und die Discord-Identität (Benutzername, Kennung), nie
`user_metadata` (jeder kann sie mit `auth.updateUser` umschreiben) und nie der Discord-Anzeigename
(Migration `20261017_identities_from_providers.sql`). Jeder Wert aus dem Ledger, der in ein HTML-Attribut
kommt, geht durch `esc()`.
**Nachtrag 2026-12-21:** Aufgehoben durch D-251: die Website ist entfernt, damit auch BUILD_ID und die Regel der
Attribute. Bis dahin prüften sie tools/tests/test_data_files.py (BUILD_ID) und tools/tests/test_site_escape.py
(Attribute); beide sind mit der Seite gegangen.
**Nicht maschinell geprüft**

## D-34 Scan-Daten leben auf dem N100, das Addon räumt Ausgewertetes weg

**Datum:** 2026-10-08
**Entscheidung:** Was `/amisia scan` und der Item-Sammler liefern (`AmisiaDB.scan`: Itemzeilen,
Quellennotizen, Suffixe), wird auf dem N100 für immer in `tools/scan_archive.json` (im Repo)
gesammelt; jeder Build liest Archiv und SavedVariables zusammen. Das Addon bekommt mit
`Data/ScanDone.lua` eine Markierung dessen, was das Archiv beim Build hatte, und entfernt genau das
einige Sekunden nach dem Login in kleinen Schritten aus `scan.items`, `scan.sources` und
`scan.retry` (dazu IDs, die die Client-Tabelle ItemSparse nicht kennt). Schalter
`tools.scanAutotrim` (Standard an; im Abschnitt Werkzeuge, wo die Scan-Rate steht),
`/amisia scan aufräumen` (en `cleanup`) sofort. Nie wird entfernt, was die Markierung nicht abdeckt:
eine seit dem Build geänderte Zeile (anderer Hash) bleibt; Fortschritt (`next`, `from`, `to`) und
Suffixe (liest Gear.lua im Spiel) bleiben.
**Grund:** Die SavedVariables waren am 2026-10-07 2,3 MB groß und kosteten bei jedem Login etwa
7 MB Lua-Speicher, fast alles Scan-Daten, die das Addon im Spiel nicht braucht.
**Folge:** Das Archiv ist die einzige Kopie getrimmter Daten: committen und pushen. Ein Build ohne
Archiv (`--scan-archive ""`) sieht nach dem Trimmen weniger. Builds geben Items in ID-Reihenfolge
aus, damit getrimmte und volle Datei dieselben Daten bauen.
**Durchgesetzt durch:** `tools/tests/test_scan_archive.py::test_a_build_after_the_trim_gives_the_same_data`,
`tools/tests/test_scan_archive.py::test_absorb_loses_nothing_and_the_file_wins`,
`tools/tests/test_scan_archive.py::test_the_committed_marker_is_current`, `tests/test_scan_trim.lua`.

**Nachtrag 2026-12-30:** Bis 2.181 schrieb das Addon beim Öffnen einer Truhe oder eines Erzvorkommens den Namen des Ziels als Quelle auf, auch wenn das
Ziel ein Spieler war. Das ist behoben; 35 solche Notizen sind aus dem Archiv entfernt. `build_scan_archive.py` übernimmt
keine Notiz ohne NPC-Nummer mehr, deren einzelnes Wort kein NPC trägt (`player_note`, D-25). Durchgesetzt durch `tests/test_audit_collect_records.lua`,
`tools/tests/test_scan_archive.py::test_a_note_that_may_name_a_player_is_not_taken_over`.

## D-35 Features mit Status und Prüfungen, Specs vor größeren Features, Fehler aus dem Spiel

**Datum:** 2026-10-08
**Entscheidung:** `docs/FEATURES.md` führt jedes sichtbare Feature von Addon und Seite mit fester
Kennung (F-001 ...), Version, Status (`geplant`, `gebaut`, `im Spiel geprüft (Datum)`, `im Raid bewährt
(Datum)`), Bedarf an Gruppe/Gilde/Raid und ein bis fünf Prüfungen "Wenn ..., dann ...".
`python3 tools/build.py testlist` macht daraus die Testliste für den Nutzer, `build.py release`
zeigt am Ende die Prüfungen der neuen Version (und warnt, wenn kein Eintrag sie trägt),
`build.py tested F-xxx [--raid]` trägt ein Ergebnis mit dem heutigen Datum ein. Größere Features
(neue Nachricht, neuer gespeicherter Schlüssel, neue Exportzeile oder Seite, alles, was andere
Spieler betrifft) bekommen vorher eine kurze Spec in `docs/specs` nach `docs/specs/TEMPLATE.md`;
gebaut wird erst nach "passt". Die Lua-Fehler, die der Fehlerfänger im Spiel sammelt
(`~/addons/_SavedVariables/!BugGrabber.lua`), liest `build.py errors`; `check` und `release`
nennen Amisias Fehler, ohne zu scheitern.
**Grund:** Vom Nutzer gewünscht (2026-10-08, angelehnt an einen spezifikationsgetriebenen
Arbeitsablauf): sich Konzepte und Ideen besser merken, damit beim Ändern nichts kaputt geht; klar
sehen, was gebaut, was im Spiel geprüft und was erst nach dem Start prüfbar ist.
**Folge:** Ein Release ohne FEATURES-Eintrag seiner Version ist erlaubt, aber `release` sagt es.
Nach jedem Release die Testliste an den Nutzer weitergeben. Nur als geprüft eintragen, was der Nutzer
im Spiel bestätigt hat (mit Notiz als Beleg). Eine fehlende Fehlerdatei ist kein Fehler.
**Durchgesetzt durch:** `tools/tests/test_features.py::test_the_real_file_parses_and_every_entry_is_complete`,
`tools/tests/test_features.py::test_versions_are_real_versions`, `tools/tests/test_features.py::test_tested_rewrites_only_the_status_of_the_named_entry`,
`tools/tests/test_contracts.py::test_every_spec_has_the_template_headings`, `tools/tests/test_game_errors.py::test_a_malformed_file_never_crashes`.

## D-36 Vergabe-Verlauf: wer ein Item bekam, sehen alle; Zahlen pro Spieler nur Offiziere

**Datum:** 2026-10-08
**Entscheidung:** Der Tooltip eines Items nennt, wer es in aufgezeichneten Raids bekommen hat
("Vergeben: Fraktur (MS), 09.09.", höchstens drei, neueste zuerst, dann "+N weitere"; Bank und
Entzaubern als solche, ein Twink mit seinem Main, gelöschte und zurückgenommene Vergaben nie), für
jeden, der die Vergaben in seinen Raids hat; Schalter `awards.tooltip` (Standard an) im Abschnitt
Vergaben, der dafür auch Raidern gezeigt wird. Was ein Spieler insgesamt bekam (letzte 4 Wochen wie
die Statistik, MS/OS/SR, letztes Item), zeigt das Roll-Fenster im Tooltip der Zeile, nur in der
Offiziersansicht. Notizen der Vergaben stehen nie im Tooltip.
**Grund:** Wer ein Item bekam, sagt die Lootleitung im Raidchat an, und Raider sehen auf der Seite
Vergaben ohnehin alle Vergaben ihres Raids ("Alle Vergaben"). Die Regel der Statistik ("Die Zahlen
anderer Spieler sehen nur Offiziere") gilt für Zahlen pro Spieler, also für das Roll-Fenster.
Vom Nutzer gewünscht (2026-10-08); die Sichtbarkeit hat der umsetzende Agent nach diesen beiden
Regeln entschieden.
**Folge:** Ein Raider sieht nur, was seine Raids enthalten (über den Abgleich der Lootleitung); ein
Offizier alle Raids, die er aufgezeichnet hat.
**Durchgesetzt durch:** `tests/test_award_history.lua`.

## D-37 Lootregeln: nur der Plündermeister, nie Reserviertes, Priorisiertes oder Gewünschtes; fremde Regeln erst nach Übernehmen

**Datum:** 2026-10-09
**Entscheidung:** Offiziere legen in Einstellungen, Lootregeln eine geordnete Liste von Regeln an
(Qualität bis Ungewöhnlich/Selten, Raidmaterialien oder eine Itemliste an Bank oder Entzauberer; ein
einzelnes, benanntes Item an einen Spieler); die erste passende gilt. Ohne Regeln (frische
Installation) passiert nichts. Modus "Automatisch" (Standard, eine Sekunde nach dem Öffnen der Leiche)
oder "Ein Klick" (Leiste am Lootfenster mit "Verteilen"), Schalter "Pause", `/amisia regeln probe`
sagt nur im eigenen Chat, was passieren würde, und gibt nichts aus. Regeln wirken nur auf dem Client
des Plündermeisters, nur unter Master Loot, im Raid, mit Offiziersrang, Offiziersansicht und
laufender Aufnahme, nie in Kampf oder Kampfsperre (der Lauf wartet auf
`ADDON_RESTRICTION_STATE_CHANGED`). Keine Regel fasst ein Item an, das jemand im Raid reserviert hat,
das eine Loot-Prio hat, auf der Gildenwunschliste eines Raiders steht, eine Upgrade- oder
Wunsch-Antwort bekam, eine Roll- oder Punkterunde hat oder legendär ist; Spieler-Regeln ruhen in
einem DKP-/EPGP-Raid. Reserviert oder wünscht ein Name, den mehrere Raider tragen könnten (nur
Vorname), oder ist ein Name im Raid verborgen, gilt das Item als reserviert bzw. gewünscht. Ist das
Ziel kein Kandidat oder passt es auf mehrere Kandidaten, bleibt das Item liegen und der Chat sagt es
(dieselbe Regel, `ns.LootCandidate` in Awards.lua, gilt seit 2026-10-09 auch für den Vergabe-Dialog
und den Knopf "Vergeben" des Roll-Fensters; der Vergabe-Dialog trägt bei mehrdeutigem Namen auch
nichts von Hand ein, der Plündermeister gibt über das Menü des Spiels, dessen Vergabe Amisia
aufzeichnet: sonst entstünden zwei Vergaben).
Die Loot-Ansage lässt im Modus Automatisch die Items weg, die eine Item- oder Spieler-Regel selbst
verteilt (keine Ansage, keine "Wer braucht das?"-Frage für ein Item, das eine Sekunde später weg
ist); eine Qualitätsregel fasst kein Item an, das die Ansage nennt ("angesagt"). Jede Ausgabe wird
eine normale Vergabe mit der Notiz "Regel: ...", die Lootleitung schreibt eine Zeile in den Raidchat
(abschaltbar), und zwar erst, wenn der Platz im Lootfenster frei wird (LOOT_SLOT_CLEARED); eine
Ausgabe ohne diese Bestätigung binnen 3 Sekunden (Taschen voll, außer Reichweite) steht nicht in der
Zeile, und der Chat des Plündermeisters sagt es. Regeln anderer Offiziere (MR/MQ) sind nur ein Vorschlag, bis jemand
"Übernehmen" klickt; Nachrichten von Nicht-Offizieren oder Gildenfremden werden verworfen.
**Grund:** Spec `docs/specs/2026-10-08-loot-abend.md` (Teil 2), vom Nutzer am 2026-10-09 freigegeben:
automatisch als Standard, beide Modi wählbar; Kleinkram soll ohne Klicks verteilt werden, ohne dass
eine Regel je über ein umkämpftes Item entscheidet.
**Folge:** Keine Regeln nach Klasse, Spec, Plus-Eins oder Würfen, keine ganze Qualitätsstufe an einen
Spieler, keine Regeln von der Website und keine bei Gruppenplündern. Höchstens 30 Regeln, 50 Items pro
Liste, MR in höchstens 4 Teilen, ein Vorschlag pro Offizier alle 30 Sekunden. Seit 2026-10-11 fasst keine
Regel eine Hard-Reserve des softres.it-Codes an (D-44).
**Durchgesetzt durch:** `tests/test_loot_rules.lua`, `tests/test_loot_rules_share.lua`,
`tests/test_loot_rules_review.lua`, `tests/test_award_candidate.lua`,
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`.
**Ergänzt durch:** D-206 (2026-12-06): das Ziel "Zufall" (`rnd`) und die Regelart "Rezepte" (`r`).

## D-38 Würfel-Fenster: die Zahl nur vom Server, Runden nur von der geprüften Lootleitung

**Datum:** 2026-10-09
**Entscheidung:** Startet die Lootleitung eine Roll- oder Punkterunde, schickt ihr Client `WS` in den
Raid; jeder Raider mit Amisia sieht ein kleines Fenster (Item mit Symbol und Tooltip, die Hinweise
"Reserviert von dir", "Dein Plus-Eins", "Upgrade für dich", "Auf deiner Wunschliste", Zeitbalken) mit
"Mainspec" (`RandomRoll(1, 100)`), "Offspec" (`RandomRoll(1, 99)`) und "Passen", in Punkterunden
einem Zahlenfeld mit "Bieten" bzw. "Bedarf (Preis N)" und "Gier (Preis N)". Die Würfelzahl kommt nur
aus der Systemzeile des Servers, nie aus einer Addon-Nachricht. "Passen", Bedarf, Gier und Gebote
gehen nur als Flüstern (`WA`) an die Lootleitung und zählen dort durch dieselben Funktionen wie
geflüstertes `!pass`, `!need`, `!greed`, `!bid` (gleiche Prüfungen, gleiche Antworten); "Passen"
schreibt nichts in den Chat, wer gepasst hat, darf bis zum Ende noch würfeln; ein Gebot steht (danach
ist "Passen" aus, wie `!pass` in einer Gebotsrunde nichts zurücknimmt). Eine Runde zählt nur
von der Lootleitung mit Offiziersrang in der eigenen Gruppe (dieselbe Prüfung wie bei "Wer braucht
das?"), höchstens eine pro Sekunde und Absender; eine neue Runde ersetzt die laufende, nie zwei
laufende Runden. Mehrere Items stehen untereinander nur so: das Ergebnis der vorigen Runde bleibt
5 Sekunden unter der neuen stehen (höchstens drei Zeilen). Ein Stechen sehen nur die Beteiligten.
Am Ende (`WE`) zeigt das Fenster 5 Sekunden "Gewinner: Anna (95, MS)"; ohne `WE` schließt es
3 Sekunden nach der eigenen Uhr. In der Kampfsperre sind die Knöpfe aus ("Würfeln erst nach dem
Kampf.") bis `ADDON_RESTRICTION_STATE_CHANGED`; ein `WS`, das in der Sperre (oder Drosselung) wartet,
verfällt nach 5 Sekunden (die Uhr der Raider beginnt bei seiner Ankunft und zeigte sonst mehr Zeit, als
die Runde der Lootleitung noch hat).
Das Roll-Fenster der Lootleitung zeigt "passt: N · ohne Antwort: M" (Raider mit Amisia ab dieser
Version). Abschnitt "Würfel-Fenster" (`rollwin`, für alle): an/aus, nur bei Reservierung, Upgrade
oder Wunsch, Ton, auch bei eigenen Runden (Lootleitung), Größe, Position zurücksetzen.
`/amisia wuerfeln test` (en `rolltest`) zeigt eine Proberunde nur bei dir, sendet nichts; die
Würfelknöpfe würfeln wirklich.
**Grund:** Spec `docs/specs/2026-10-08-loot-abend.md` (Teil 3), vom Nutzer am 2026-10-09
freigegeben ("Passen" als Addon-Nachricht, Gebote und Bedarf als Addon-Nachricht, die wie geflüstert
zählt). Raider sollen mit einem Klick im richtigen Bereich würfeln, ohne dass ein verändertes Addon
eine Zahl fälschen oder eine Runde vortäuschen kann.
**Folge:** Kein "immer automatisch Mainspec", keine parallelen Runden, kein Fenster für Gäste
außerhalb der Gilde, in Schlachtfeldern und Arenen; Raider ohne Amisia würfeln weiter mit `/roll`, die
Ansage im Raidchat bleibt. Gespeichert wird nur die Position (`settings.rollWindow`). Seit 2026-10-11
öffnet auch eine Runde, die die Lootleitung mit Gargul startet, das Fenster (D-44, aus dem Chat, kein
`WS`); eine Amisia-Runde geht vor.
**Durchgesetzt durch:** `tests/test_roll_window.lua`, `tests/test_roll_window_raid.lua`,
`tests/test_roll_window_names.lua`, `tests/test_roll_window_review.lua`,
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`.


**Nachtrag 2026-12-16 (F-313):** Auch in einer 5er-Gruppe (Nutzer: "Ja, auch in Gruppe"). Dort schickt die Leitung der Gruppe
(Gruppenleiter, Plündermeister oder "Immer ich", `ns.IsLootLeadName` wie bei den Empfängern) mit Offiziersrang in der Offiziersansicht
`WS`/`WE` an PARTY (`ns.RollRoundChannel`); die Empfänger nehmen PARTY nur außerhalb eines Raids an, sonst dieselben Prüfungen. Die
Lootleitung sieht ihr eigenes Fenster wie im Raid (`rollwin.self`).

**Nachtrag 2026-12-18 (F-326):** (Nutzer: "wenn ich ein item verrollen will als er der den loot verteilt ... bekomm ich kein roll fenster in
nur einer gruppe und die anderen auch nicht") Starten konnte dort jeder in der Offiziersansicht, das Fenster ging aber nur vom Gruppenleiter
mit Offiziersrang hinaus, und der Plündermeister einer 5er-Gruppe wurde nicht erkannt. Jetzt reicht in der 5er-Gruppe eines davon:
Gruppenleiter, Plündermeister (`ns.IsPartyLootName`, beide ohne Offiziersrang und auch außerhalb der Gilde) oder Offiziersrang. Die
Empfänger prüfen dasselbe an ihrer eigenen Gruppe; Antworten zählen dort von jedem Mitglied der Gruppe. Es geht nur ein Fenster auf, wie bei
den Runden anderer Loot-Addons (D-209); die Zahl kommt weiter nur vom Server. Wer nichts davon ist, sieht sein eigenes Fenster und einmal je
Sitzung, warum die anderen keins bekommen. Im Raid bleibt alles, wie es war.
## D-39 Handel-Helfer: nur Ausnahmen, Einlegen nur per Klick, der Vermerk bleibt beim Spieler

**Datum:** 2026-10-09
**Entscheidung:** Liegt in den eigenen Taschen eine noch handelbare Kopie eines Items, das in einem
Raid der letzten zwei Stunden (eigenes Buch oder vom Hüter abgeglichen) an jemand anderen vergeben ist
(Spieler, Bank oder Entzauberer), steht es unter "Noch zu übergeben" (oben auf der Seite Vergaben,
`/amisia uebergabe`, en `handover`), kürzeste Restzeit zuerst. Nicht dazu zählen: Vergaben an einen
selbst (so viele Kopien bleiben außen vor), Vergaben, deren Empfänger das Item laut Lootzeile schon
per Master Loot bekam, und Items ohne Vergabe. Die Restzeit kommt aus der Tooltipzeile
TradeTimeRemaining (Typ 36), gelesen über die Textvorlage `BIND_TRADE_TIME_REMAINING` (deutsche und
englische Einheiten); ohne Zeile steht "Handelszeit unbekannt" und es gibt keine Warnung (keine
Schätzung "Erhalt plus 2 Stunden", anders als der Entwurf der Spec). Warnungen nur im eigenen Chat,
mit Ton, bei 30 und 10 Minuten, je einmal (Abschnitt `trade`: an/aus, 30 und 10 / nur 10 / aus,
Ton). Eine Kopie, deren Zeit abläuft, meldet der Chat einmal ("Nicht mehr handelbar") und sie
verschwindet aus der Liste (statt rot stehen zu bleiben). Kopien werden über ihre Item-GUID verfolgt
(ein Umzug zwischen Taschen behält den Eintrag), ohne GUID über Tasche und Platz. Handelt der
Empfänger (Name vom Spiel, `UnitName("NPC")`; ein Vorname allein nur, wenn ihn im Raid nur einer
trägt) mit einem, steht neben dem Handelsfenster "Amisia: N Items einlegen"; erst ein Klick legt die
Items in freie Plätze (höchstens 6), nie im Kampf und nie, solange die Maus etwas hält; "Handeln"
drückt der Spieler. Nach dem Handel gilt als übergeben, was die Taschen verlassen hat (die Meldung
"Handel abgeschlossen" bzw. ihr Nachrichtentyp beschleunigt nur, ein abgebrochener Handel ändert
nichts, eine geheime Meldung stört nicht); ging es an jemand anderen, sagt der Chat es und die Vergabe
bleibt. Gespeichert wird nur der Vermerk (`AmisiaDB.handover`, 3 Tage, höchstens 200); er geht an
niemanden.
**Grund:** Spec `docs/specs/2026-10-08-loot-abend.md` (Teil 1), vom Nutzer am 2026-10-09 freigegeben:
nur für Ausnahmen unter Master Loot (Ausnahme zu D-27), Einlegen per Knopf, im Kampf nichts. Ob Forever
die 2 Stunden Handelszeit kennt und ob Einlegen ohne Klick ginge (Spec-Fragen 10 und 11), ist erst mit
einer Gruppe prüfbar (D-32); deshalb gibt es "automatisch" nicht.
**Folge:** Keine Warteschlange, kein Tausch für persönliches Plündern, keine Nachricht an andere
Spieler, kein Vermerk auf der Website. Zwei gleiche Items in den Taschen kann Amisia nicht
unterscheiden: es ordnet sie den Vergaben in Zeitfolge zu; nach dem Handel zählt deshalb die Anzahl
(Review 2026-10-09): die Kopien eines Items, die gingen, erfüllen zuerst die Vergaben an den
Handelspartner, und eine Vergabe, deren Kopie stattdessen ging, behält die gebliebene. Von einem
Stapel legt der Knopf nur eines ein (geteilt); übergeben ist es, wenn der Stapel kleiner wurde. Ein
Klick merkt sich die Handelsplätze, die er schon belegt hat (das Spiel meldet sie erst nach dem
Server), und zählt nur, was die Maus wirklich aufgenommen hat.
**Durchgesetzt durch:** `tests/test_handover.lua`,
`tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.

## D-40 Einrichtungshilfe: nur bestehende Einstellungen, jede Änderung sofort, nichts ohne Klick

**Datum:** 2026-10-10
**Entscheidung:** `/amisia einrichten` (en `setup`) öffnet für Offiziere (Offiziersrang oder
Offiziersansicht) das Fenster "Amisia einrichten" mit sechs Schritten: Bank-Charakter und Entzauberer
(`awards.bankName`, `awards.deName`; Gruppe und Gilde online zur Auswahl, "Anderer Name", "Mich
eintragen"), Lootleitung (`loot.lead`, D-27), Lootart (`points.system`; bei DKP `points.dkpMode`,
`points.minBid`, `points.price`, bei EPGP `points.gpBase`, `points.gpScale`, `points.minEp`),
Roll-Dauer (`rolls.seconds`, `rolls.countdown`), erste Lootregeln (die Vorlagen "Grünes zum
Entzaubern", "Grünes und Blaues zum Entzaubern", "Raidmaterialien an die Bank" über `ns.AddLootRule`,
dazu `lootrules.mode`) und eine Zusammenfassung mit "Ändern" je Zeile. Die Hilfe schreibt nur
bestehende Einstellungen, jede sofort über `ns.Set` (Prüfung und onChange wie auf der Seite
Einstellungen); "Weiter", "Überspringen" und "Zurück" schreiben nichts, jeder Schritt lässt sich
überspringen, beim erneuten Öffnen stehen die aktuellen Werte da. Eine Vorlage legt ihre Regel nur
einmal an (ein zweiter Klick sagt "Diese Regel gibt es schon."); die Raidmaterialien-Regel rückt vor
die Qualitätsregeln, damit kein grünes oder blaues Material beim Entzauberer landet. Einem Offizier
ohne Erledigt- und Nie-Vermerk bietet Amisia die Hilfe einmal pro Login beim ersten Öffnen des
Hauptfensters an ("Amisia einrichten? Ein paar Schritte vor dem ersten Raid." mit "Los", "Später",
"Nicht mehr fragen"); "Später" fragt beim nächsten Login wieder, "Nicht mehr fragen" und "Fertig"
nie mehr. Raider ohne Offiziersrang bekommen nur die Zeile "Die Einrichtung ist für Offiziere. Für
dich: Einstellungen, Würfel-Fenster."
**Grund:** Vom Nutzer am 2026-10-10 freigegeben (Einrichtungshilfe für den Gildenstart): neue
Offiziere sollen vor dem ersten Raid die wichtigen Einstellungen finden, ohne dass es zwei Stellen
für eine Einstellung gibt.
**Folge:** Keine eigenen Einstellungen der Hilfe, keine Vorgaben, die ohne Klick etwas anlegen.
Gespeichert wird nur `AmisiaDB.setup = { done, never }` (Zeitpunkte). Neue wichtige Einstellungen
kommen als weiterer Schritt oder Zeile dazu, nicht als Kopie.
**Durchgesetzt durch:** `tests/test_setup.lua`,
`tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.

## D-41 Raid-Aufstellung: nur Offiziere, eingefügter Text unvertraut, einladen per Klick (oder auf Flüstern mit Einstellung), nie Kicks

**Datum:** 2026-10-10
**Entscheidung:** Die Seite "Aufstellung" (Gruppe Raid, `/amisia aufstellung`, en `lineup`) und ihr
Einstellungsabschnitt "Raid-Aufstellung" gibt es nur in der Offiziersansicht und nur mit Offiziersrang
laut Gildenliste (Rangrecht 22, D-18). Ein Offizier fügt die Anmeldeliste einer Raidnacht ein: den
Block `#AMISIA-RAID` (von Hand, die Website schreibt ihn nicht), Zeilen "Name Rolle" oder den Text
eines Anmelde-Bots aus Discord (Überschriften, Emoji-Codes, Nummern, Zeiten; deutsche und englische
Rollen- und Klassenwörter). Amisia gleicht jeden Namen ab (gemerkte Korrektur, genau, ohne Groß/klein
und Umlaute, eindeutiger Vorname "vermutlich", ein Buchstabe anders "vermutlich", zwei Gleichnamige
"nicht eindeutig", "unbekannt", "Gast" außerhalb der Gilde) und rät fehlende Rollen aus der letzten
Aufstellung, sonst aus der Klasse (grau mit "?"). "Automatisch einteilen" folgt einfachen Regeln: Tanks
ab Gruppe 1, ein Heiler pro Gruppe (Schamanen und Paladine zu Nahkampf-, Priester und Druiden zu
Fernkampf-Gruppen, übrige Heiler zu den Tanks), Nahkampf zusammen mit je einem Krieger oder Schamanen,
Fernkampf zusammen; bei mehr Anmeldungen als Plätzen erst Tanks und Heiler (bis jede Gruppe einen hat),
dann die Reihenfolge der Liste, der Rest "überzählig" auf Ersatz. Festgehaltene bleiben stehen; "Ersatz"
aus der Liste oder vom Offizier bleibt Ersatz. Eingeteilt wird jede Anmeldung außer Abgemeldeten;
Gäste nur mit der Einstellung "Gäste einladen" (Standard aus). Unklare und unbekannte Namen werden mit
eingeteilt (der Planer geht so auch ohne Gildenliste) und stehen orange bzw. rot da, bis der Offizier
sie klärt; auf die Ersatzbank kommen sie nicht. "Ersatz auf die Ersatzbank" trägt "Ersatz" und Überzählige, die online sind, über
`ns.BenchAdd` mit der Notiz "Aufstellung" auf die Ersatzbank des Abends (nur für heute; nicht
Abgemeldete, Offline, Unklare); automatisch beim Start der Aufnahme nur mit der Einstellung (Standard
aus). Gespeichert pro Raidnacht (ab 06:00, D-23) in `AmisiaDB.lineup`, 8 Nächte, 80 Namen pro Nacht.
Namenskorrekturen teilen sich die Liste `srAliases` mit den Soft-Reserves (eine Wahl zwischen zwei
Gleichnamigen wird nicht gemerkt).
**Grund:** Spec `docs/specs/2026-10-10-raid-aufstellung.md`, vom Nutzer am 2026-10-10 freigegeben ("ja
passt so"): Flüstern beim Einladen Standard aus mit festem Text, Gäste nur mit Einstellung, die
Einteilungsregeln wie beschrieben, zuerst die allein prüfbaren Teile A, B und E. Kein eigener Bot und
kein Anmelde-Reiter auf der Website (Teil F entfällt).
**Folge:** Gebaut sind die Teile A, B und E (2.22.0) und seit 2.30.0 die Teile C und D (Einladen,
Sortieren) mit ihren Einstellungen `lineup.whisper` und `lineup.autoSort`; die Regeln dafür stehen in
D-47. Geändert am 2026-10-12 (Nutzer): Einladen auf Flüstern "inv" (`lineup.inv`, Standard aus) und
der automatische Assistent für Offiziere (`lineup.autoAssist`, Standard aus) kommen dazu; vorher galt
"kein Einladen auf Flüstern, keine Beförderung zum Assistenten". Nie Kicks, kein Leiterwechsel. Die Teile A bis E senden und empfangen keine Addon-Nachrichten
(die Anmeldungen aus Amisia und der Kalender kamen 2026-10-10 als Teile G und H dazu, D-42), keine neue
Exportzeile; eingefügter Text ist unvertraut (D-26: Codes und Striche entfernt, 200 Bytes pro Zeile,
2000 Zeilen, Namen ohne Ziffern und Steuerzeichen, 48 Zeichen). Die Website schreibt `#AMISIA-RAID`
nicht; der Vertragstest kennt dafür die Ausnahme "liest nur das Addon".
**Durchgesetzt durch:** `tests/test_lineup.lua`, `tests/test_lineup_page.lua`, `tests/test_lineup_invite.lua`,
`tools/tests/test_contracts.py::test_paste_in_blocks`,
`tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.

## D-42 Anmelden in Amisia und Kalender: nur für sich selbst, nur Gildenmitglieder, der Offizier-Teil liest nur

**Datum:** 2026-10-10 (geändert 2026-10-11: die Teilnehmerliste sieht die ganze Gilde, D-43; Teil H3 gebaut)
**Entscheidung:** Teil G und H der Spec `docs/specs/2026-10-10-raid-aufstellung.md`. **Kalender (Teil G):**
Auf der Seite Aufstellung zeigt "Kalender" die Gildenereignisse (`GUILD_EVENT`) der Raidnacht von heute
bis 14 Tage voraus, jede Art (die Art "Schlachtzug" verlangt in Forever eine Raid-Instanz; Prüfung 17 im
Spiel), das nächste der Art Schlachtzug gewählt, sonst das nächste. "Übernehmen" liest die Teilnehmerliste
in die Aufstellung der Nacht des Ereignisses (vor 06:00 die Nacht davor, D-23): das Ereignis wird geöffnet
(`OpenEvent` mit `offsetMonths`), gelesen nach `CALENDAR_OPEN_EVENT` (`CALENDAR_UPDATE_INVITE_LIST`
zählt auch) und danach immer geschlossen; nie, solange das Kalenderfenster des Spiels ein anderes
Ereignis zeigt (zeigt es genau dieses, liest Amisia es und lässt es offen), nie im Kampf; ohne Antwort
nach 10 Sekunden "Kalender antwortet nicht, gleich nochmal". Status: angemeldet/verfügbar
"angemeldet", bestätigt "bestätigt", vorläufig "vorläufig", Ersatz auf die Ersatzbank, abgesagt/raus
"abgemeldet", eingeladen und ohne Antwort grau unten, nicht eingeteilt. Solange die Seite offen ist,
liest Amisia das Ereignis der Nacht bei jeder Änderung im Kalender neu (höchstens alle 5 Sekunden, eine
Änderung bis 3 Sekunden nach dem eigenen Lesen gilt als dessen Echo) und fragt alle 30 Sekunden den
Kalender neu an; gelöscht oder verschoben: "Ereignis nicht mehr im Kalender", die Zeilen bleiben.
**Anmelden (Teil H):** Raider sehen auf der Karte "Raid-Anmeldung" (Übersicht, für alle) die nächsten
drei Termine mit der eigenen Anmeldung ("noch offen"), das Fenster "Raid-Anmeldung" hat Anmelden,
Vorläufig, Abmelden, die Rolle T/H/N/F (vorgewählt die letzte eigene, sonst aus der Klasse) und eine
Notiz (40 Bytes, ohne Farbcodes, Links, Striche, Tabulator, Steuerzeichen; "Für alle Offiziere
sichtbar."); `/amisia anmelden` (en `signup`; ein Rollenbuchstabe mit Notiz), `/amisia abmelden` (en `signoff`). Gespeichert
pro Charakter (`AmisiaDB.signup`, 4 Nächte, 12 Charaktere), gesendet als `AN` an die Gilde, beim Klick
und einmal nach dem Login (nicht innerhalb von 30 Minuten, auch nicht nach `/reload`); ein Offizier
fragt einmal nach dem Login (`AQ`), Raider antworten per Flüstern, nur einem geprüften Offizier, einmal
in 10 Minuten, höchstens 4 Nachrichten. Der Offizier nimmt `AN` nur von Gildenmitgliedern (der Name
ist der Absender des Servers, nie ein Feld), nur für heute bis 14 Tage, 4 Nächte pro Absender, 80 Namen
pro Nacht, nur in der Offiziersansicht mit Offiziersrang und `lineup.signups` (an). Eigene Charaktere
desselben Kontos übernimmt er ohne Nachricht aus `AmisiaDB.signup`. Meldet sich ein Eingeteilter ab,
kommt er aus der Gruppe (ein Festgehaltener bleibt, rot) und der Offizier bekommt eine Chatzeile.
**Welche Angabe gilt:** eine Zeile pro Name mit allen Quellen (L Liste, K Kalender, A Amisia); was der
Offizier von Hand macht (Gruppe, Festhalten, Ersatz, Rolle), bleibt; der Status ist die neueste Angabe
des Spielers: Amisia mit der Zeit des Klicks, der Kalender mit der Zeit, zu der Amisia einen
Statuswechsel sah (`EventGetInviteResponseTime` gibt in Forever nil, Prüfung 20); ein zum ersten Mal
gesehener Kalender-Status ist älter als jeder Amisia-Klick, eine eingefügte Liste älter als beide;
liegen Amisia und Kalender unter 2 Minuten auseinander, gilt Amisia. Rolle: Offizier vor Amisia vor
Liste vor letzter Aufstellung vor Klasse (geraten). Ein vom Offizier entfernter Name kommt nur mit einer
neuen Angabe zurück (neuer Klick, anderer Kalender-Status). Nachtrag 2026-10-10 (Prüfung nach dem Bau): die
Klicks eines Absenders ordnet seine eigene Uhr (eine Wiederholung trägt die Zeit des ersten Klicks und
ist kein neuer Klick, auch bei einer vorgehenden Uhr); eine Anmeldung legt keine neunte Nacht an, wenn
dafür heute oder eine kommende Nacht aus den 8 gespeicherten fiele; zwei `AN` für dieselbe Nacht gehen
mindestens 11 Sekunden auseinander (der Offizier verwirft eine zweite innerhalb von 10 Sekunden);
ein in der Wartezeit geöffnetes anderes Ereignis (Kalenderfenster, Prüfung) wird nicht gelesen, und die
Kalender-Prüfung startet nicht, während die Aufstellung ein Ereignis liest. Abmelden per Befehl
nur noch `/amisia abmelden` (en `signoff`); die Unterwörter `anmelden ab`/`off` entfallen (Nutzer).
**Grund:** Spec-Teile G und H, vom Nutzer am 2026-10-10 freigegeben ("ja": Kalender einzige
Terminquelle, `AT` nur falls nötig, Raider sehen keine Teilnehmerliste, keine Chat-Erinnerung beim
Login, die übrigen Fragen nach den Vorschlägen); Prüfungen 17 bis 20 im Spiel am 2026-10-10 21:37
(Gildenereignisse lesbar, `offsetMonths`, `OpenEvent` aus einem Timer ohne Sperre, nur
`CALENDAR_OPEN_EVENT`, Namen mit Nachnamen, keine Antwortzeit).
**Folge:** Amisia schreibt nie in den Kalender des Offiziers (kein Einladen, kein Status, kein Ereignis
anlegen, ändern oder löschen; seit 2026-11-15 legt der Spieler mit eigenem Klick auf der Kalender-Seite einen
Gildentermin an, D-142). Das Eintragen des Spielers selbst in den Spielkalender (Teil H3) ist seit 2026-10-11 gebaut
(siehe oben). Kein `AT` (Raidtermin in Amisia), keine Erinnerung im Chat, die Notiz nie in einem Chat oder im Export. Die Einstellung "Alle Arten
von Gildenereignissen zeigen" (`lineup.calendarAll`) der Spec entfällt: es zählt ohnehin jede Art. Der
Kalender-Lesecode ist einer (`Raid/Calendar.lua`) für Aufstellung, Anmeldung und die Kalender-Prüfung.
Alter Stand bis 2026-10-11: "keine Teilnehmerliste für Raider" (Frage 30); seitdem sieht jeder in der
Gilde die Liste im Fenster "Raid-Kalender" (D-43), und jeder Client behält die empfangenen `AN`.
Die Schreibprüfung `/amisia selbsttest kalender schreiben` (Prüfungen 23 bis 25, 2026-10-11) schreibt
nur nach Warnung im Chat und "Ausführen" im Fragefenster, nur für den eigenen Charakter, nur bei einem
Gildenereignis mit Anmeldung (nie bei einer normalen Einladung: Entfernen nähme sie weg), nie bei einem
selbst angelegten Ereignis, und stellt danach den alten Stand wieder her (die letzten 3 der 24 Schreibvorgänge
bleiben dafür frei).
**Teil H3 (2026-10-11):** Der Klick auf Anmelden / Vorläufig / Abmelden (und `/amisia anmelden`,
`/amisia abmelden`) trägt den Spieler bei einem Gildenereignis mit Anmeldung auch im Spielkalender ein,
mit den Aufrufen des Spiels selbst (Anmelden: Kontextmenü-Anmeldung im Klick, aus "vorläufig" erst
Entfernen; Vorläufig: `EventTentative`, aus "angemeldet" erst `RemoveEvent`; Abmelden: `RemoveEvent`),
Einstellung `signup.calendar` (an). Danach liest Amisia den eigenen Status neu; blockiert,
Kalenderfehler oder kein neuer Stand: "Bitte auch im Kalender eintragen." mit "Kalender öffnen" (seit 2.57.1
"Warum?": Amisia öffnet den Spielkalender nicht selbst, D-64) und einmal der Grund im Chat. Nie für andere, nie im Kampf, nie bei offenem Kalenderfenster, nie beim
eigenen Ereignis (Ersteller), nie aus einer Wiederholung (`AN` nach dem Login, Antwort auf `AQ`), nie
erneut aus einem Timer. Nachtrag 2026-10-11 (Prüfung nach dem Bau): nie, solange eine Kalender-Prüfung läuft;
nie, wenn der Kalender nicht sagt, wer das Ereignis angelegt hat, oder den eigenen Stand nicht nennt; das
Tagesereignis muss die Kennung des Ereignisses tragen, und vor jedem Aufruf am geöffneten Ereignis prüft
Amisia Titel, Beginn und Anmeldung und dass das Kalenderfenster zu ist (sonst wird nichts aufgerufen).
Anmelden und Vorläufig schreiben nur aus "nicht angemeldet" (7) und zwischen angemeldet (6) und vorläufig (8),
wie die Knöpfe des Spiels; hat ein Offizier den Stand gesetzt (eingeladen, abgesagt, bestätigt, raus, Ersatz),
bleibt er ("Spielkalender: ein Offizier hat deinen Stand gesetzt (...), dort bleibt er."); Abmelden aus
bestätigt/Ersatz ist Entfernen (das Spiel bietet es dort an). Nie bei einem Ereignis eines vergangenen
Kalendertags (auch nicht in der Raidnacht nach 00:00). Die Schreibprüfung startet nicht aus einem vom Offizier
gesetzten Stand (eingeladen, bestätigt, raus, Ersatz). Alter Stand bis 2026-10-11: H3 wartete, das Fenster zeigte den Hinweis immer.
**Durchgesetzt durch:** `tests/test_calendar_lineup.lua`, `tests/test_signup.lua`,
`tests/test_signup_comm.lua`, `tests/test_selftest_calendar.lua`, `tests/test_selftest_calendar_write.lua`, `tests/test_signup_calendar.lua`,
`tests/test_calendar_write_review.lua`, `tests/test_calendar_write_officer.lua`,
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`,
`tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.

## D-43 Raid-Kalender: alle in der Gilde sehen, wer kommt

**Datum:** 2026-10-11 (Nachtrag 2.25.1, 2026-10-11: Ebene und Aussehen)
**Entscheidung:** Teil I der Spec `docs/specs/2026-10-10-raid-aufstellung.md`. Das Fenster "Raid-Kalender"
(`/amisia kalender`, en `calendar`; Knopf "Kalender" auf der Karte "Raid-Anmeldung" und im Fenster
"Raid-Anmeldung") zeigt **jedem in der Gilde** links die Termine der nächsten 14 Tage (Gildenereignisse
aus dem Spielkalender) und rechts die Teilnehmer des gewählten Termins in den Gruppen "Angemeldet /
Bestätigt", "Vorläufig", "Ersatz", "Abgemeldet", "Ohne Antwort" (Zahl im Kopf), je Zeile Rolle (grau "?"
wenn geraten), Name in Klassenfarbe, Stufe, Quellen (K Kalender, A Amisia) und Notiz (ganz im Tooltip),
darüber die Zahl der Angemeldeten je Rolle (seit 2.25.1 als Abzeichen mit den Rollen-Symbolen der
Gruppensuche, dazu die Summen je Status). Die Daten: die Teilnehmerliste des
Ereignisses (gelesen wie in Teil G: nie, solange das Kalenderfenster ein anderes Ereignis zeigt, immer
`CloseEvent`, nicht im Kampf; neu bei Änderungen höchstens alle 5 Sekunden und alle 30 Sekunden, solange
das Fenster offen ist) und die Anmeldungen aus Amisia, die **jeder Client** jetzt behält: empfangene
`AN` von Gildenmitgliedern (`AmisiaDB.signup.seen`: heute bis 14 Tage, 4 Nächte pro Absender, 80 Namen
pro Nacht, beim Laden gekürzt) und die eigenen Charaktere des Kontos. Welche Angabe gilt, entscheidet
dieselbe Funktion wie in der Aufstellung (`ns.LineupResolve`). Offiziere haben zusätzlich "Zur
Aufstellung". `AQ` bleibt bei den Offizieren, keine neue Nachrichtenart.
**Grund:** Nutzer am 2026-10-11 nach dem Test im Spiel: "Teil I", alle in der Gilde sehen die Liste mit
Rolle und Notiz (der Spielkalender zeigt die Teilnehmer ohnehin, die Notizen gehen schon an die ganze
Gilde, "Für die Gilde lesbar.").
**Folge:** Frage 30 der Spec ist geändert (D-42 nennt den alten Stand). Ein Raider sieht nur, was sein
Client empfangen hat: wer sich anmeldete, während er offline war, fehlt ihm bis zur Wiederholung beim
nächsten Login des anderen (keine neue Nachricht, kein `AQ` für Raider). Das Fenster schreibt nichts in
den Kalender. Seine Position steht in `settings.calendarWindow`; "Fensterposition zurücksetzen" setzt
sie zurück.
**Nachtrag 2.25.1 (Nutzer 2026-10-11: "1 ebene höher", "hübscher übersichtlicher professioneller"):**
Der Raid-Kalender und das Fenster "Raid-Anmeldung" stehen in der Ebene des Hauptfensters (`FULLSCREEN`,
über der Weltkarte wie das Hauptfenster), sind oberste Fenster ihrer Ebene und kommen beim Öffnen, beim
erneuten Öffnen und beim Klick nach vorn; die Frage (`W.Confirm`) steht eine Ebene höher
(`FULLSCREEN_DIALOG`) über allem, was Amisia zeigt. Aussehen wie das Berufsfenster: Termine links in
einem Einsatz mit dem Grund der Rezeptliste (Tag groß, Uhrzeit, Titel, eigener Stand als farbiges
Abzeichen, Auswahl mit dem Leuchten der Rezeptliste), rechts ein Einsatz mit Kopf (Symbol der
Ereignisart, Titel groß in Gold, Datumszeile, Rollen-Abzeichen, Summen je Status), Spaltenköpfen und den
Gruppen als Abschnittsleisten; Rollen- und Klassensymbole sind Atlanten der Gruppensuche des Spiels
(`groupfinder-icon-role-large-*`, `groupfinder-icon-class-*`, in der Erlaubnisliste von `UI/Theme.lua`).
Die Zeile unten sagt "Kalender wird gelesen ..." nur, solange gelesen wird; ein Termin ohne Kennung
wird auch gelesen (nach Zeit und Titel), ein belegter Kalender sagt es nach 8 Sekunden, und ein Öffnen
ohne Antwort hält den Kalender höchstens `Cal.WAIT` + 5 Sekunden belegt.
**Durchgesetzt durch:** `tests/test_raid_calendar.lua`, `tests/test_raid_calendar_read.lua`, `tests/test_signup_comm.lua`,
`tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.

## D-44 softres.it-Code und Gargul-Runden: lesen, nie senden; wer startet, entscheidet

**Datum:** 2026-10-11
**Entscheidung:** Spec `docs/specs/2026-10-11-softres-gargul.md`, Teile A2, B1 und B4 (B2 erst bei
Bedarf, B3 nicht).
**A2:** Der Soft-Reserve-Import (Fenster "Soft-Reserves" und `/amisia sr <Code>`) liest den Code von
softres.it (Knopf "Gargul"): Base64, `C_EncodingUtil.DecompressString` (zlib) und
`C_EncodingUtil.DeserializeJSON` des Clients, jeder Schritt unter `pcall`, keine fremde Bibliothek. Er
übernimmt die Soft-Reserves (Name, Klasse, Notiz auf 60 Zeichen, Items; doppelt = "2x"), die
Hard-Reserves (`hard`, "HR: <für>" im Tooltip, "HR" im Lootfenster, beim Start einer Runde die Rückfrage
"Hard-Reserve für X. Trotzdem würfeln?", keine Lootregel fasst sie an, D-37) und das softres +1 nur als
Hinweis (D-22 bleibt); Bonus-Würfe nicht ("N Bonus-Würfe nicht übernommen"). Die Vorschau sagt
"Gargul-Code erkannt: N Reservierungen, M Hard-Reserves"; ein kaputter Code, ein fehlender Client-Aufruf
oder ein leerer Code ergeben eine deutliche Meldung, und nichts wird übernommen. Höchstens 24 KB Code,
256 KB entpackt, 2000 Reservierungen; Namen ohne Codes und "-Realm". Nachtrag 2026-10-11 (Prüfung nach dem
Bau): `DecompressString` kennt keine Obergrenze und zlib packt bis 1032:1, darum begrenzt erst die Länge
des Codes, was der Client entpackt (24 KB statt 64 KB: höchstens etwa 19 MB, ein Raid mit 40 und Notizen
braucht unter 7 KB); JSON, das tiefer als 20 Ebenen verschachtelt ist, bekommt der Leser des Clients nie
(ein Stapelüberlauf dort wäre kein Lua-Fehler, den `pcall` fängt); Leerzeichen um Felder werden in
linearer Zeit entfernt (eine lange Leerzeichenkette in einer Notiz hielt den Client sonst minutenlang an).
Eine Hand-Eingabe in eine beobachtete Gargul-Runde macht sie nicht "noch nicht angesagt"; die englische
Ansage (B4) setzt Reservierende, die nicht in eine Zeile passen, in die nächste, statt sie abzuschneiden;
Start- und Endzeilen von jemandem, der nicht Plündermeister oder Leiter ist, warten nie auf die
Gildenliste.
**B1:** Startet die Lootleitung eine Runde mit Gargul, liest Amisia dessen Zeile im Raidchat oder als
Schlachtzugswarnung ("You have N seconds to roll on [Item]", deutsch "Du hast N Sekunden um auf [Item]
zu würfeln", dahinter vielleicht " - Notiz"), nur vom Plündermeister oder, ohne Master Loot, vom
Leiter, in der eigenen Gruppe und mit Offiziersrang, höchstens eine pro Sekunde und Absender. Jeder
Raider mit Amisia bekommt sein Würfel-Fenster mit "Runde von X (Gargul)" (Mainspec 1-100, Offspec 1-99
wie Gargul's Standard; "Passen" schließt nur, wie bei Gargul; `rollwin.foreign`, an). Die Amisia der
Lootleitung schreibt die Würfe still mit (`rolls.foreignWatch`, an): keine Ansage, kein `WS`, kein
Ergebnis, "Ergebnis ansagen" und "Nochmal" gehen nicht; das Roll-Fenster sagt "Gargul-Runde: Gargul
sagt den Gewinner an." Es endet bei "Stop your rolls!" / "Stopp deine Würfe!" des Starters oder nach
Ablauf der Zeit. Eine laufende Amisia-Runde geht vor (nie zwei Runden, D-38); dasselbe Item binnen
3 Sekunden mit beiden Addons gestartet ist eine Runde; sonst sagt der Chat der Lootleitung "Gargul-Runde
von X auf [Item] erkannt, während eine Amisia-Runde läuft." Eine geheime Zeile im Bosskampf wird nicht
gelesen; läuft die Runde schon, warten die Knöpfe wie im Würfel-Fenster.
**B4:** `rolls.announceEnglish` ("Rundenansage auch auf Englisch", aus): ein deutscher Client sagt eine
Amisia-Runde zusätzlich auf Englisch an ("Roll on [Item]: /roll for main spec, /roll 99 for off spec. N
seconds.", mit "Reserved by ..."), damit Raider mit Gargul sie verstehen.
**Grund:** Spec vom 2026-10-11, Entscheidungen "Gebaut wird nach der Empfehlung" und die übernommenen
Vorschläge der offenen Fragen; der Nutzer hat Gargul selbst installiert, die Client-Aufrufe sind im
Spiel geprüft (`DeserializeJSON` da, `Enum.CompressionMethod.Zlib` = 1).
**Folge:** Amisia sendet nie etwas an Gargul, meldet kein fremdes Präfix an (D-19 bleibt) und übernimmt
keinen Gargul-Code (Gargul ist "All Rights Reserved"); Gargul-Raider bekommen bei Amisia-Runden kein
Gargul-Fenster (B3 nicht gebaut), sie würfeln mit `/roll` und `/roll 99`. Stellt der Starter Gargul auf
eine andere Sprache um oder schaltet die Ansage ab, sieht Amisia nichts. Die Bereiche stehen nicht im
Chat: Amisia nimmt 100/99 an. `AmisiaDB.softres` hat Datenmodell 3.
**Durchgesetzt durch:** `tests/test_softres_code.lua`, `tests/test_roll_watch.lua`,
`tests/test_softres_code_review.lua`, `tests/test_roll_watch_review.lua`,
`tools/tests/test_softres_samples.py`, `tools/tests/test_contracts.py::test_the_named_exception_stays_narrow`.

## D-45 Hauptfenster: Reiter unten statt Abschnittsleisten, Suche oben links, Kalender als Reiter

**Datum:** 2026-10-11
**Entscheidung:** Spec `docs/specs/2026-10-11-fenster-reiter-kalender.md`. Unter dem Hauptfenster
stehen die Reiter des Spiels für Fenster (`PanelTabButtonTemplate`, wie unter dem Charakterfenster),
einer je Seitengruppe aus `ns.PANEL_GROUPS`: Raid, Ausrüstung, Gilde, Kalender, Amisia. Ein Reiter ohne
sichtbare Seite fehlt. Links stehen nur die Seiten des gewählten Reiters, ohne Abschnittsleisten und
ohne Titelleiste (die aufklappbaren Abschnitte von 2.13 entfallen, `settings.window.collapsed` wird
gelöscht). Der letzte Reiter und je Reiter die letzte Seite bleiben gemerkt (`settings.window.tab`,
`pages`); jede Seite, die sich öffnet (Klick, Befehl, Karte), wählt ihren Reiter. Gemerkt wird nur eine
Seite, die der Spieler oder ein Befehl gewählt hat: fällt die offene Seite auf die Übersicht zurück (Wechsel
der Ansicht, Seite nicht mehr sichtbar), bleibt die gemerkte Seite des Reiters. Die Seitenreiter
rechts bleiben. Oben links über der Seitenliste steht ein Suchfeld: ab 2 Zeichen ersetzt die
Ergebnisliste die Seitenliste, Gruppen "Seiten" (nur sichtbare), "Einstellungen" (Name, Hilfetext,
Auswahlwerte), "Items" (nur Namen, die der Client schon hat: Amisias Itemnamen und zwischengespeicherte
Items der Ausrüstungsdaten; keine Frage an den Server; die Ausrüstungsdaten werden erst ab 3 Zeichen
gebaut), "Spieler" (nur in der Offiziersansicht, aus Raids, Vergaben und Aufstellung), je höchstens 8.
Escape, das X und ein Klick auf einen Reiter (auch den offenen) leeren das Feld. Der Reiter "Kalender" hat die Seite "Kalender": ein Monatsblatt im
Aussehen des Spielkalenders (seine Bilder `Interface\Calendar\CalendarBackground` und `Highlights`,
Woche ab dem Wochentag des Spielkalenders), die Termine, die Amisia ohnehin liest (heute bis 14 Tage),
und die aufgezeichneten Raids; Klick auf einen Tag zeigt dessen Termine und die Teilnehmer wie das
Fenster "Raid-Kalender" (dieselben Daten, dieselbe Zeile, derselbe Leser nach den Regeln von D-42).
**Grund:** Nutzer am 2026-10-11 mit Bildschirmfotos eines anderen Addons: gewählt "Reiter unten am
Fenster", "Monatskalender", "Suchfeld oben links", der Kalender als eigener Reiter im Hauptfenster; das
Fenster "Raid-Kalender" bleibt. Nicht gewählt: eine Symbolleiste. Die Seitenliste war mit 19 Seiten
und vier Abschnitten zu lang geworden (Zeilen auf 16 px geschrumpft).
**Folge:** Eine neue Seite braucht `group` (ihr Reiter); eine neue Gruppe ist ein neuer Reiter und
passt in die Breite des Fensters (auch englisch). Die Spielersuche zeigt Raidern nichts (D-36). Die
Item-Suche öffnet keine Item-Seite: die Seite Ausrüstung kennt nur Ansicht und Platz
(`ns.ShowGear(view, slot)`), darum kommt der Link in die Chatzeile, der Tooltip zeigt das Item. Die
Kalender-Seite schreibt nie in den Kalender und liest nicht im Kampf und nicht, solange das
Kalenderfenster des Spiels ein anderes Ereignis zeigt.
**Nachtrag 2026-10-12 (2.29.0):** Die Seitenliste und die Suchergebnisse tragen die Balken der
Kategorienliste des Auktionshauses, ohne Symbole (D-06).
**Nachtrag 2026-10-17:** Kein blaues Leuchten mehr beim Überfahren der Balken (Nutzer: "dieses blaue
weglassen"); der Name wird weiß. Die Suche findet auch Einstellungsabschnitte nach ihrem Namen oder dem
ihres Reiters ("Allgemein"), Rezepte (ab 3 Zeichen, Namen aus dem Client) und Dungeons (Nutzer: "die
Suche für allgemein und z. B. Rezepte checken, dass alles gefunden werden kann").
**Nachtrag 2026-11-06:** Der Reiter Raid ordnet seine Seiten wie eine Raidnacht: davor Übersicht, Aufstellung,
Soft-Reserves, Raid-Check; währenddessen Rolls, Vergaben, Raid-Log; danach Punkte, Statistik, Raid-Archiv,
Export. Die Offiziersseite "Raids" (aufgezeichnete Raids, Schlüssel `raids`) heißt jetzt "Raid-Archiv", damit
"Raids" nur noch die Seite in Ausrüstung ist (Spec 2026-10-17). Export zieht vom Reiter Gilde in den Reiter Raid
neben das Raid-Archiv: er exportiert vor allem Raids (neue, geänderte, angekreuzte); Gildenbank, Bedarf und
Loot-Prio gehen im selben Text mit. Beide bleiben Offiziersseiten.
**Nachtrag 2026-11-06:** Zurechtfinden: Seiten und Einstellungsabschnitte haben Stichwörter (deutsch und
englisch, nie angezeigt: "dkp" findet die Punkte, "waypoint" die Karte), die Gruppe "Befehle" (ab 3 Zeichen,
ein Klick schreibt den Befehl nur in die Chatzeile), das Suchfeld sagt im Tooltip, was es ab wie vielen Zeichen
findet, und unter 2 Zeichen "Noch 1 Zeichen für die Suche"; ein Auffrischen lässt die Treffer an ihrer
Scrollstelle. Das Porträt öffnet die Übersicht. Das Schnellmenü der Minimap folgt den Reitern: je Reiter ein
Eintrag, der dessen sichtbare Seiten im selben Menü zeigt (kein Untermenü-Fenster, kein fremdes Menü, D-06).
**Nachtrag 2026-11-07:** Die Reiter unter dem Fenster und die Seitenreiter rechts ersetzt D-68 (eine Seitenleiste
mit Gruppen); Suche, Gedächtnis der Seiten (`settings.window.tab`, `pages`) und Kalender-Seite bleiben.
**Durchgesetzt durch:** `tests/test_main_sidebar.lua`, `tests/test_search.lua`, `tests/test_nav_find.lua`,
`tests/test_calendar_page.lua`, `tests/test_calendar_page_review.lua`, `tests/test_main_sidebar_review.lua`, `tests/test_style.lua`, `tests/test_search_more.lua`, die Layoutregeln (`tools/ui_layout.py`,
Regel "nav": jede sichtbare Seite der offenen Gruppe hat ihre Zeile).

## D-46 Raid-Check und Raid-IDs: nur Offiziere sehen andere, Selbstauskunft, nichts im Kampf

**Datum:** 2026-10-12
**Entscheidung:** Spec `docs/specs/2026-10-12-raid-check.md`, Teile A, B und C. Eine Seite "Raid-Check"
im Reiter Raid (`/amisia raidcheck`), nur in der Offiziersansicht mit Offiziersrang (wie die
Aufstellung, D-41), mit den Ansichten "Buffs & Verbrauch", "Ausrüstung" und "Raid-IDs"; dazu auf der
Seite Aufstellung je Name ein "ID" (grün frei, rot gesperrt, grau unbekannt) für die dort gewählte
Instanz. **Buffs** liest Amisia selbst aus den Auren der Raider in Sichtweite, nur außerhalb des Kampfes
und der Sperre, geheime Werte übersprungen (D-20); Fläschchen, Elixiere (Aura ab 10 Minuten, keine reinen Nutz-Elixiere wie Wasseratmung, Wasserwandeln, Entdecken), Essen
("Satt") und Klassen-Buffs (Intelligenz, Ausdauer, Mal der Wildnis, Willenskraft, Segen) sind Listen
von Zauber-IDs aus den Client-Tabellen (`tools/build_raidcheck.py`, D-03); versorgt = ein Fläschchen
oder mindestens ein Elixier, dazu Essen; ein Klassen-Buff zählt nur, wenn seine Klasse im Raid ist
(Willenskraft, ein Talent, nur wenn jemand sie trägt). **Ausrüstung** nur als Selbstauskunft der
Amisia jedes Raiders (`XA`, kein Betrachten): niedrigste Haltbarkeit (rot unter `raidcheck.durability`,
30 %, orange unter 50 %), Itemstufe, leere Plätze (nicht die Schildhand neben einer Zweihandwaffe, nicht
der Distanzplatz von Paladin, Schamane, Druide), unverzauberte Plätze (Link, sonst Tooltip-Zeile Typ 15;
feste Liste Rücken, Brust, Handgelenke, Hände, Füße, Waffenhand, Schild, bis `SpellEquippedItems`
exportiert ist; Kopf, Schultern, Beine nie), freie Talentpunkte. "Prüfen" fragt den Raid (`XQ`, nur ein
geprüfter Offizier im eigenen Raid), jede Amisia antwortet nach 0-3 Sekunden, beim Bereitschaftscheck
einmal von selbst (nur wenn ein Mitglied der eigenen Gilde ihn startet); nichts im Kampf, in der Sperre oder bei einem geheimen Bereitschaftscheck, eine
Antwort, die nicht in 10 Sekunden rausgeht, verfällt, eine zweite Frage in 10 Sekunden wird nicht
erneut beantwortet. Antworten leben nur im Speicher (30 Minuten, bis der Raid endet). Die Chatzeile
"Amisia Raid-Check: Es fehlt: ..." gibt es nur mit `raidcheck.chat` (Standard aus), nur auf Klick
eines Offiziers, nie in der Sperre, höchstens zwei Zeilen, nur Namen der Raidliste und feste Wörter.
**Raid-IDs:** jede Amisia merkt sich die gesperrten IDs (Instanz, Schwierigkeit, Reset, Bosse) aller
Charaktere des Kontos und meldet sie der Gilde (`IV`: 60-180 s nach dem Login jeden Charakter, nach
einer neuen ID höchstens alle 5 Minuten, per Flüstern auf `IQ` eines geprüften Offiziers, höchstens
einmal in 10 Minuten); abschaltbar mit `raidcheck.lockouts`. Behalten wird `IV` nur in der
Offiziersansicht mit Offiziersrang, nur für Charaktere der Gildenliste; die eigene Angabe eines
Charakters gilt vor jeder anderen (D-12, 7 Tage), einen Charakter, den die Twink-Liste einem anderen
Main als dem des Absenders zuordnet, verwirft Amisia, sonst steht er grau "laut <Absender>"; höchstens
12 Charaktere pro Absender, 300 insgesamt, ein Reset mehr als 31 Tage voraus verwirft die Nachricht.
Raider sehen nur sich selbst: `/amisia raidcheck` schreibt ihre Zeile und die Raid-IDs der eigenen
Charaktere in den Chat.
**Grund:** Spec vom 2026-10-12, vom Nutzer freigegeben ("ja mach deine Vorschläge"): eigene Seite im
Reiter Raid, versorgt = Fläschchen oder Elixier plus Essen, Haltbarkeit 30/50, Antwort beim
Bereitschaftscheck, Chatzeile aus und nur per Klick, alle Charaktere des Kontos melden; "Raid-IDs für
wen" ohne Vorschlag, angenommen nur Offiziere (wie die Zahlen anderer Spieler, D-36), jeder sieht seine
eigenen.
**Folge:** Neue Nachrichtenarten `XQ`, `XA`, `IV`, `IQ` (keine neue Protokollnummer), neuer Schlüssel
`AmisiaDB.raidcheck`, Einstellungsabschnitt `raidcheck`, Daten `Data/RaidCheckData.lua`; keine
Exportzeile, nichts auf der Website. Abweichend vom Wortlaut der Spec meldet Amisia auch Charaktere ohne
ID (`-`), damit "frei" von "unbekannt" (ohne Amisia) unterscheidbar ist. Die Leser von Auren, Haltbarkeit,
Itemstufe, Verzauberung, Talentpunkten und Raid-IDs teilen sich Raid-Check und `/amisia selbsttest
gruppe` (`Raid/RaidCheckRead.lua`). Gruppen- und Gildenprüfungen erst nach dem Start (D-32).
**Durchgesetzt durch:** `tests/test_raidcheck.lua`, `tests/test_raidcheck_comm.lua`, `tests/test_raid_ids.lua`,
`tests/test_raidcheck_page.lua`, `tests/test_raid_ids_abuse.lua`, `tests/test_raidcheck_abuse.lua`, `tests/test_selftest_group.lua`, `tools/tests/test_build_raidcheck.py`,
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`,
`tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.
**Nachtrag 2026-12-22 (F-355, D-258):** `IV` meldet nur noch die Charaktere des Kontos, die in der Gildenliste der eigenen Gilde stehen.

## D-47 Einladen und Sortieren der Aufstellung: gedrosselt, nie im Kampf, nur mit Führung; "inv" und Assistent nur mit Einstellung

**Datum:** 2026-10-13
**Entscheidung:** Spec `docs/specs/2026-10-10-raid-aufstellung.md`, Teile C und D, mit den Wünschen des
Nutzers vom 2026-10-12. Alles nur in der Offiziersansicht mit Offiziersrang (D-41), nie im Kampf, in
der Kampfsperre eines Bosses oder im Schlachtfeld, in einer Gruppe nur als Leiter oder Assistent eines
Raids (in einer Fünfergruppe nur als Leiter). **Einladen:** "Alle einladen", "Nochmal einladen" und
der Knopf einer Zeile nur für die Nacht von heute (andere Nächte: aus, "Nur für heute Abend"; Review
2026-10-13). "Alle einladen" lädt die eingeteilten
Spieler ein, die online und noch nicht in der Gruppe sind, aus einem Timer, eine Einladung alle
0,5 Sekunden; allein oder in einer Gruppe erst bis fünf in der Gruppe, nach dem ersten Beitritt wandelt
Amisia (als Leiter) in einen Raid um und lädt den Rest ein. Unklare Namen (vermutlich, nicht eindeutig,
unbekannt) und Offline-Spieler werden nicht eingeladen, Gäste nur mit `lineup.guests`. Der Status pro
Name kommt aus den Systemmeldungen über die Textvorlagen des Spiels (`ERR_*_S`, nie deutscher Text) und
aus der Raidliste: geplant, eingeladen, im Raid, abgelehnt, keine Antwort (nach 90 Sekunden), schon in
Gruppe, offline, unbekannt; eine geheime Meldung (Sperre) wird übersprungen; "Gruppe ist voll"
(`ERR_GROUP_FULL`, ohne Namen) gilt nur innerhalb von 3 Sekunden nach Amisias letzter Einladung
(Review 2026-10-13). "Nochmal einladen" nimmt
abgelehnt, keine Antwort und schon in Gruppe, einmal pro Klick; nie automatisch wiederholt; höchstens
drei Einladungen pro Name und Abend (Klick und Flüstern zusammen). Die Status leben nur im Speicher
(nach `/reload` neu aus der Raidliste, der Zähler beginnt neu). Flüstern beim Einladen
(`lineup.whisper`, aus): fester Text, nur die Gruppe wechselt, einmal pro Name und Abend.
**Sortieren:** "Gruppen sortieren" schiebt jeden Raider der Liste in seine Gruppe aus dem Planer
(`SetRaidSubgroup` auf einen freien Platz, sonst `SwapRaidSubgroup` mit einem Raider der Liste, der dort
nicht hingehört); wer nicht auf der Liste steht, bleibt, wo er ist. Ein Schritt pro Meldung der
Raidliste, höchstens 60 pro Klick; ein Kampf hält an ("Sortieren fortsetzen" per Klick). Automatisch
(`lineup.autoSort`, an) 2 Sekunden nach einem Beitritt, aber nur auf dem Client, der heute "Alle
einladen" geklickt hat. **Einladen auf Flüstern** (`lineup.inv`, aus): ein Flüstern, das genau "inv"
oder "invite" ist (Groß/klein egal), von einem Gildenmitglied laut Gildenliste (unter genau dem Namen
der Gildenliste, eingeladen in deren Schreibweise; ein unklarer Vorname reicht nicht; ein Gast nur, wenn er
auf der heutigen Aufstellung steht und `lineup.guests` an ist), nur solange eine Aufnahme läuft oder
heute eine Aufstellung steht, als Leiter, Assistent oder allein; einmal in 30 Sekunden pro Absender,
10 pro Minute; Meldungen nur im eigenen Chat. Seit dem Review 2026-10-13: die Grenzen zählen erst nach
der Prüfung der Gildenliste (Fremde verbrauchen sie nie, ein Fremder bekommt höchstens eine Zeile "nicht
in der Gilde" pro 5 Minuten); ein Flüstern wandelt nie in einen Raid um (volle Fünfergruppe: nichts
geht raus, eine Zeile "Gruppe voll, erst in einen Raid umwandeln."), und in einer Instanz für fünf
Spieler lädt es nicht ein. **Assistent** (`lineup.autoAssist`, aus): als
Schlachtzugsleiter wird jedes Gildenmitglied mit Offiziersrang laut Gildenliste (Rangrecht 22, D-18),
das im Raid ist, einmal pro Raid Assistent; nicht im Kampf und nicht in der Sperre. Der Name in der
Raidliste muss genau der Name der Gildenliste sein (Groß/klein egal); ein Vorname allein reicht für
die Beförderung nicht (Review 2026-10-13).
**Grund:** Nutzer am 2026-10-12: Teile C und D jetzt bauen, dazu "inv" per Flüstern (ändert Frage 8 der
Spec auf ja) und automatischer Assist für Offiziere. Prüfung 11 im Spiel (2026-10-12 17:46): InviteUnit
geht aus dem Tastendruck und aus einem C_Timer ohne Sperre; die deutschen Vorlagen stehen im Bericht.
**Folge:** Neue Dateien `Raid/LineupInvite.lua` und `Raid/LineupSort.lua`, die Ansicht "Einladen" auf
der Seite Aufstellung, `/amisia aufstellung einladen` und `sortieren` (en `invite`, `sort`), vier
Einstellungen im Abschnitt `lineup`. Keine Nachricht, keine Exportzeile, kein gespeicherter Schlüssel.
Beim Bau entschieden: allein zählt beim Flüstern wie Leiter (der erste Beitritt macht die Gruppe);
Umwandeln nur mit mehr Namen als fünf Plätzen; wer sortiert, entscheidet die Absprache (nur der
einladende Client sortiert automatisch). Prüfungen 12 und 13 (Umwandeln, Sortieren, auch als
Assistent) und alle Gruppenprüfungen erst ab 2026-11-04 (D-32).
**Durchgesetzt durch:** `tests/test_lineup_invite.lua`, `tests/test_lineup_sort.lua`,
`tests/test_lineup_inv_whisper.lua`, `tests/test_lineup_invite_en.lua`.

## D-48 Speicherstand mit Versionsnummer, Migrationen in einer Liste

**Datum:** 2026-10-13
**Entscheidung:** `AmisiaDB.schema` zählt die Schritte von `ns.MIGRATIONS` (`Core/Migrate.lua`). Ändert ein
Release die Form gespeicherter Daten über Teile hinweg, vor allem wenn eine Einstellung in einen anderen
Abschnitt zieht, kommt ein neuer Schritt ans Ende der Liste (nie umsortieren, nie löschen; ein
überflüssiger Schritt wird eine leere Funktion). Die Schritte laufen beim Laden vor der Prüfung der
Einstellungen, jeder genau einmal; ein Fehler hält die Kette an und sie läuft beim nächsten Laden weiter.
Eine Datei einer neueren Amisia bleibt unverändert (eine Chatzeile beim Login). Die eigenen Marken der
Teile (`settings.version`, `awardsVersion`, `softres.version`, die `v`-Felder) bleiben. Fensterzustand darf
neben den Einstellungen eines Abschnitts stehen, aber nie unter dem Namen einer Einstellung.
**Grund:** Auftrag des Nutzers vom 2026-10-13 ("Bestehende Einstellungen der Nutzer dürfen NICHT verloren
gehen ... eine Migration mit Versionsnummer"); Grundlage für das Neuordnen der Einstellungen.
**Folge:** Ohne Schritt in der Liste darf keine Einstellung umziehen.
**Durchgesetzt durch:** `tests/test_migrate.lua`, `tests/test_settings_state.lua`.

## D-49 Einstellungen nach Reitern, ein Knopf "Einstellungen" je Seite, keine Einstellungen in Seiten

**Datum:** 2026-10-13
**Entscheidung:** Spec `docs/specs/2026-10-13-dungeons-einstellungen.md` (Teil B). Jeder Einstellungsabschnitt
gehört zu genau einem Reiter (`group`) und nennt die Seiten, deren Knopf "Einstellungen" ihn öffnet (`pages`).
Steht man auf der Seite Einstellungen, zeigt die Seitenliste darunter die Reiter und unter dem gewählten
seine Abschnitte (Leisten des Auktionshauses); die Seite zeigt nur den gewählten Abschnitt, die Abschnitte
einer Seite (über ihren Knopf in der Kopfzeile, mit "Zurück zu <Seite>") oder die Suchtreffer aller
Abschnitte. "Zurücksetzen" setzt die gezeigten Abschnitte nach einer Rückfrage auf den Standard, "Alle
Einstellungen zurücksetzen" (Oberfläche) alle; Daten und Fensterplätze bleiben. Einstellungen stehen nie in
den Seiten selbst. Statt eines Zahnrads auf jeder Seite ein Knopf in der Kopfzeile (Auftrag "mach deine
reihenfolge"): eine Stelle für alle Seiten. Die Abschnittsliste steht in der Seitenliste statt in der Seite,
damit Zeilen und der Editor der Lootregeln ihre volle Breite behalten. Seit 2026-11-06 (D-67) ist der Knopf das
Zahnrad des Questlogs rechts im Fensterkopf statt eines roten Knopfs "Einstellungen"; die Stelle bleibt eine für alle Seiten.
**Grund:** Auswahl des Nutzers 2026-10-13 ("Zahnrad + nach Reitern"), Ziel "alles besser und einfach finden /
einstellen".
**Folge:** Ein neuer Abschnitt braucht `group` und, wenn er zu einer Seite gehört, `pages`.
Nachtrag 2026-10-14 (Nutzer: "einstellungen usw ein/ausklappen"): ein Klick auf die offene Gruppe klappt ihre
Abschnitte zu, ein Klick auf "Einstellungen" alle Gruppen, wie die Kategorien des Auktionshauses; der gezeigte
Abschnitt bleibt. Das Zuklappen gilt nur für die Sitzung und nur, solange dieselbe Auswahl gezeigt wird (kein
gespeicherter Zustand), damit ein Abschnitt aus der Suche oder einem Seitenknopf nie zugeklappt erscheint.
**Durchgesetzt durch:** `tests/test_settings_pages.lua`.

## D-50 Orte auf der Karte: Eingänge lernt Amisia beim Betreten, sie leben im Archiv auf dem N100

**Datum:** 2026-10-16
**Entscheidung:** Spec `docs/specs/2026-10-16-karte-orte.md` (Fragen 1-5). Flugmeister nur der eigenen
Fraktion plus neutrale, alle gleich (nichts pro Charakter). Klick auf einen Eingang öffnet ihn in Amisia,
Shift-Klick setzt das Ziel. Eingänge, die keine Quelle kennt, merkt sich Amisia beim Betreten
(`AmisiaDB.entrances`): der letzte Ort im Freien, höchstens 20 s vor dem Ladebildschirm in eine Gruppen- oder
Raid-Instanz, nach der Instanz-ID; nicht nach einer Beschwörung oder einem Teleport der Gruppensuche, höchstens 60. `build.py data` (Schritt map)
nimmt sie in `tools/entrance_archive.json` auf (eine neuere Sichtung ersetzt die ältere, nichts fällt weg) und
in `Data/MapData.lua`, als letzte Quelle nach Client-Tabelle Map und AllTheThings. Anders als bei den
Scan-Daten (D-34) räumt das Addon nichts weg: der Schlüssel ist klein. Klassische Anleger stehen von Hand in
`tools/forever_transports.json`, neue Forever-Routen kommen dazu, wenn der Nutzer sie meldet. Stehen auf der Karte
des Spiels selbst Pins für Eingänge oder Flugpunkte (`DungeonEntrancePinTemplate`/`FlightPointPinTemplate`), lässt
Amisia diese Art weg; Client-Funktion und Daten-Provider allein zählen nicht (Forever hat beide, zeigt aber keine
Flugpunkte, 2.39.2).
**Grund:** Antwort des Nutzers 2026-10-16: "mach deine vorschläge"; die neuen Forever-Dungeons und -Raids hat
noch keine Quelle.
**Folge:** Das Archiv committen; es ist die einzige Kopie der gelernten Orte außerhalb der SavedVariables. Ein
falscher gelernter Ort wird erst durch eine neuere Sichtung oder eine bessere Quelle ersetzt.
**Durchgesetzt durch:** `tests/test_map_places.lua`, `tools/tests/test_build_map.py::test_learned_entrances_join_the_archive`,
`tools/tests/test_build_map.py::test_the_first_source_wins_and_only_real_second_entrances_join`.

## D-51 Neue Client-Tabellen: der PC exportiert, der N100 baut und prüft, veröffentlicht wird nur auf Zuruf

**Datum:** 2026-10-16
**Entscheidung:** Die Windows-Aufgabe "Amisia Client-Tabellen" (`tools/install_export_task.ps1`, einmal als
Administrator eingerichtet) startet 2 Minuten nach der Anmeldung und alle 2 Stunden im Hintergrund die neueste
`tools/export_db2.ps1` von GitHub; ohne neuen Build endet sie sofort, läuft WoW, versucht es der nächste Lauf.
Auf dem N100 schaut der systemd-Timer `amisia-auto-data.timer` (`tools/systemd/`, `tools/auto_data.py`) alle
15 Minuten nach einem vollständigen Export eines neueren Builds als dem der Daten auf main; dann baut er in einem
eigenen Worktree auf dem Branch `auto/data-<build>` (`build.py data`, `build.py check`), committet dort und
schreibt das Ergebnis nach `~/addons/_auto/amisia-data.txt`. Er pusht nicht, mergt nicht nach main und
veröffentlicht nicht.
**Grund:** Nutzer 2026-10-16: "können wir das besser machen und automatisieren?", dann "der N100 soll nur bauen
und prüfen, veröffentlichen will ich selbst anstoßen."
**Folge:** Zu Beginn einer Sitzung liest Claude `~/addons/_auto/amisia-data.txt` und meldet einen bereiten oder
roten Branch. Zum Veröffentlichen den Branch nach main mergen (oder `build.py data` auf main), dann
`build.py release`. Jeder Build wird einmal versucht (`--force` erneut).
**Durchgesetzt durch:** `tools/tests/test_auto_data.py`.

**Nachtrag 2026-12-21 (D-253):** Grüne Daten eines `auto/*`-Branches kopiert Schritt E jeden Morgen auf den eigenen PC; gepusht, gemergt und veröffentlicht wird weiter nur auf Zuruf.

## D-52 Duelle: nur die Meldung des Spiels, Klassen ohne Nachfrage oder per Klick, nichts wird gesendet

**Datum:** 2026-10-16
**Entscheidung:** Spec `docs/specs/2026-10-16-duelle.md` (F-106). Amisia schreibt Duelle nur aus der
Systemmeldung mit (`CHAT_MSG_SYSTEM` über die Vorlagen `DUEL_WINNER_KNOCKOUT` und `DUEL_WINNER_RETREAT`
des Clients; eine geheime Meldung wird übersprungen), eigene und, mit `duels.nearby`, fremde in der Nähe;
kein Kampflog (D-20). Klassen kommen aus dem, was der Client ohnehin kennt (eigener Charakter, Gruppe,
Ziel, Maus, Namensplaketten mit `duels.plates`, Gildenliste, Freundesliste), sonst per `/who` nur auf
den Klick "Klassen suchen" (eine Frage pro Klick, höchstens alle 5 s, zuerst die eigene Zone, dann ein
Name). Nichts wird gesendet: keine Addon-Nachricht, keine Chatzeile, keine Exportzeile. Gespeichert werden
höchstens 5000 Duelle und keines älter als 90 Tage (`AmisiaDB.duels`). Ein einfacher Turnier-Modus
markiert die Duelle zwischen "Turnier starten" und "Turnier beenden". Die Seite "Duelle" steht im
sechsten Reiter "PvP" und ist für alle.
**Grund:** Nutzer 2026-10-16 mit Bildschirmfotos eines anderen Addons; zu allen sieben Fragen der Spec:
"passt, alle Vorschläge so übernehmen und bauen". `C_FriendList.SendWho` ist im Client eingeschränkt
(nur auf Tastendruck oder Klick), der Server drosselt `/who`.
**Folge:** Ein Austausch der Duelle mit der Gilde wäre ein eigenes Feature mit neuer Nachricht (Spec
nötig). D-45 bekommt den Reiter "PvP" zwischen Kalender und Amisia; der Einstellungsabschnitt `duels`
hat die Ordnung 70.
**Nachtrag 2026-10-17 (F-114, Nutzer: "können wir klasse und spec hinzufügen"):** Die Spezialisierung ist der
Talentbaum mit den meisten Punkten, je Name gespeichert (`AmisiaDB.duels.spec`). Die eigene kommt aus den
Talenten; die anderen liest Amisia mit `duels.inspect` durch Betrachten (`NotifyInspect`, kein Fenster) eines
Duellanten, der als Ziel, unter der Maus oder auf einer Namensplakette in der Nähe steht: jeder Name einmal pro
Sitzung, eine Anfrage alle 2 s, nie im Kampf, in der Sperre oder bei offenem Betrachten-Fenster; eine fremde
Anfrage dazwischen verwirft Amisias Antwort. Auch das sendet nichts an andere Spieler. Fremde Duellanten, die
nie in der Nähe standen, bleiben ohne Spezialisierung (kein `/who`-Weg dafür).
**Nachtrag 2026-10-17 (F-116..F-120, Nutzer: "bau zuerst die Ideen mit ein"):** Die Duell-Daten erscheinen auch
außerhalb der Seite, nur lesend: eine Karte unter der Duell-Anfrage des Spiels (`duels.request`) und eine Zeile
im Spieler-Tooltip (`duels.tooltip`); dazu Serien, Erzfeind/Lieblingsgegner, Zeitraum und Klassen nach
Spezialisierung. Nicht gebaut (bräuchten eine eigene Spec): Turnierbaum, Elo-Wertung, Dauer und Restleben
eigener Duelle, Stufenunterschiede.
**Durchgesetzt durch:** `tests/test_duels.lua`.

## D-53 Soft-Reserves teilen: nur Offiziere mit eigener Liste, ganze Liste, neueste gewinnt

**Datum:** 2026-10-17
**Entscheidung:** Spec `docs/specs/2026-10-17-softres-teilen-vorschau.md` (F-107, F-108, F-109). Ein
Offizier in der Offiziersansicht, der eine Liste selbst übernommen hat, teilt sie mit dem Raid
(`softres.share`, an): `SV` kündigt sie an, wer einen anderen Stand hat, fragt mit `SQ`, die ganze Liste
kommt als Blob `SR`. Angenommen wird nur von einem verifizierten Offizier der eigenen Gilde in der
eigenen Gruppe, nur gefragt, Feld für Feld geprüft, mit dem angekündigten Hash. Raider und Offiziere
ohne eigene Liste übernehmen sie still (`softres.from`); ein Offizier mit eigener Liste bekommt sie nur
als Angebot ("Liste übernehmen", nur bis `/reload`). Es gilt die neueste Übernahme (gleich: der kleinere
Name); zwei Listen werden nie gemischt. Löschen geht als `SV <Zeit> -` hinaus und löscht die Kopien.
Geteilt wird nur im Raid (Amisias Addon-Nachrichten kennen keinen PARTY-Kanal), nicht in
Schlachtfeldern. Der Klassen-Abgleich (F-109) ist ein Hinweis und sperrt nichts; Namensvorschläge
bleiben ein Klick (kein automatisches Zuordnen), die Klasse ordnet sie nur. Die Ansage nach dem
Übernehmen (`softres.announce`, an) nennt Zahl und `!sr` und die Hard-Reserves; Englisch nach
`rolls.announceEnglish` wie die Rundenansage (D-44).
**Grund:** Nutzer 2026-10-17 nach dem Import-Fenster eines anderen Addons: "Passt, alle 5 Vorschläge so
übernehmen und bauen (Reihenfolge C, B, A)." Dort darf jeder senden und überschreibt die Liste der
anderen; das soll hier nicht gehen.
**Folge:** Raider sehen die Liste der Lootleitung in Tooltip, Lootfenster und auf der Seite, ohne
selbst zu importieren. Das Import-Fenster liegt jetzt in `UI/SoftResImport.lua`.
**Durchgesetzt durch:** `tests/test_softres_share.lua`, `tests/test_softres_preview.lua`,
`tests/test_softres_class.lua`.

## D-54 Upgrade in Prozent der ganzen Leistung, gerechnet mit dem Charakterbogen

**Datum:** 2026-10-17
**Entscheidung:** Spec `docs/specs/2026-10-17-upgrade-genau.md` (F-115). "Upgrade für dich" ist die
Änderung der ganzen Leistung der Spezialisierung (Schaden, Heilung, beim Tank Überleben mit Bedrohung zu
15 %) in Prozent, nicht mehr der Zuwachs der Wertung eines Slots. Gerechnet wird mit den vier Modellen,
aus denen `tools/build_bis.py` die Gewichte herleitet (Gewichte = ihre Steigung am Referenz-Charakter),
jetzt mit den eigenen Werten: der Charakterbogen, gelesen außerhalb des Kampfs nach Ausrüstungs-, Stufen-
und Talentwechsel (nicht nach Buffs), im Kampf der letzte Stand; ohne Bogen Grundwerte plus Ausrüstung,
"(ungefähr)". Vorher/Nachher statt Gewicht mal Wert: Trefferobergrenze, Krit mal Angriffskraft und Mana
gegen Zauberschaden ergeben sich aus den Formeln. Prozent-Talente auf Attribute zählen als Verhältnis
Bogen zu Basis plus Ausrüstung (1 bis 1,2). Setboni, die ein Tausch bricht oder schließt, zählen mit;
Verzauberungen nicht (beide Items ohne). Die Zeile nennt die Spezialisierung; Shift zeigt die Teile,
die Slot-Prozent, die anderen Spezialisierungen (`bis.otherSpecs`) und die Werte, die sich bewegen. Die
Schwelle `bis.minTotal` (0,3 %) ersetzt `bis.minGain` und gilt über die Größe der Leistung auch für
Tabelle, Ziele und Dungeons. "Wer braucht das?" schickt die Gesamt-Prozent in Zehnteln am Slot
(`HEAD-17`); Antworten älterer Versionen zeigen ihre Slot-Prozent mit "(alt)" und stehen hinten.
Ausrüstungstabelle, Simulation und Planung behalten die Referenzgewichte.
**Grund:** Nutzer 2026-10-17 nach "+141 %" für einen Umhang in einem anderen Addon: "ich will auch das es
für den spek angezeigt und ich will die bestmögliche und genau berechnung"; Spec-Fragen 1-5: "passt, alle
Vorschläge übernehmen und bauen".
**Folge:** Die Zahlen im Tooltip sind klein (ein Umhang selten über 3 %), aber zwischen Slots und Spielern
vergleichbar. Python (`m_*` in `build_bis.py`) und Lua (`Gear/Model.lua`) rechnen dieselben Formeln.
**Durchgesetzt durch:** `tools/tests/test_upgrade_model.py` (Lua gleich Python, Steigung gleich Gewicht),
`tests/test_upgrade_model.lua`, `tests/test_need.lua`.

## D-55 Eigene Wahl je Slot: schlägt BiS-Empfehlung und Wertung, gilt je Spezialisierung, nie automatisch, nie gesendet

**Datum:** 2026-10-17
**Entscheidung:** Spec `docs/specs/2026-10-17-ziele-fenster.md` (F-110 bis F-113). Der Spieler kann im
Fenster "Ausrüstungsziele" je Slot und Spezialisierung ein Item zum Ziel machen (`AmisiaDB.bis.chars[<Name>].pick`,
`ns.BisSetPick`): aus der Rangliste per Klick oder über das Feld "Item-Link oder ID" (nur ein Item-Link
oder eine Zahl; das Item muss in den Slot passen und für die Klasse tragbar sein; ein Item außerhalb der
Daten zählt mit den Werten des Clients, Quelle "unbekannt", ohne Pin). Die eigene Wahl ist Option 1 ihres
Slots überall, wo Amisia ein Ziel nutzt (`ns.BisTargets`: Seite Ziele, Fenster, Karten-Pins; "Hier" und
die Dungeon-Rangliste zählen sie als Upgrade, bis sie angelegt ist, und dann in ihrem Slot nichts
anderes) und schlägt eine BiS-Empfehlung (D-09). Der Tooltip "Upgrade für dich" rechnet weiter nur nach
der Wertung gegen das Angelegte. Eine Wahl, die zum Waffenplan nicht passt (oder die die Klasse nicht mehr
tragen kann), bleibt gespeichert, wird aber nicht genutzt ("Passt nicht zum Waffenplan"). Amisia ändert
eine Wahl nie selbst: ist sie angelegt und das beste Item der Rangliste um mindestens `bis.minGain`
besser, steht nur "Überholt: ... Übernehmen" da. Die Wahl wird nie gesendet (auch nicht an "Wer braucht
das?"). Die Wertung des Fensters ist Amisias eigene (D-11): dieselbe Formel, kein fremder Name.
**Grund:** Nutzer 2026-10-17 zur Spec nach der BiS-Liste eines anderen Addons: "passt, alle sechs Vorschläge
so übernehmen".
**Folge:** `ns.BisOpts` trägt die genutzten Wahlen (`own`) und die nicht genutzten (`ownUnused`), der
Schlüssel der Ergebnisse auch; `ns.BisMigrate` prüft Spezialisierung, Slot und Zahl (höchstens 17 Zahlen je
Spezialisierung, keine neue Migration nach D-48 nötig). Ein Teilen von Listen (Teil F) braucht einen
eigenen Nachtrag zur Spec.
**Durchgesetzt durch:** `tests/test_goals_picks.lua`.

**Nachtrag 2026-11-08 (D-80):** Das Fenster "Ausrüstungsziele" gibt es nicht mehr. Die eigene Wahl trifft man auf der Seite
Ausrüstungsplaner: ein Klick auf eine Zeile der Vorschläge, eines Sets oder der Suche; "Deine Wahl" steht als erste Zeile
der Vorschläge mit rotem X, "Überholt ... Übernehmen" und "Passt nicht zum Waffenplan"; das Feld "Item-Link oder ID" ist
das Suchfeld (ein Link oder eine Zahl wird die Wahl des gewählten Platzes, sonst sagt Amisia warum nicht).

## D-56 Spielstil filtert Quellen der eigenen Ziele, nie die Wertung; Rechtsklick auf Slots nur nach dem Spiel

**Datum:** 2026-10-24
**Entscheidung:** Spec `docs/specs/2026-10-24-spielstil-slotklick.md` (F-124, F-125). Fünf Schalter über den
Quellen-Chips (Keine Dungeons, Solo machbar, Kaufbar, Jetzt holbar, Fokus-Zone), beliebig viele zugleich: eine
Quelle muss alle erfüllen. Sie gelten nur für die eigenen Optionen (`ns.BisOpts`: Seite Ziele, Fenster
Ausrüstungsziele, Karten-Pins, "Hier", der Upgrade-Punkt der eigenen Spalte der Tabelle, die Slot-Karte, die
BiS-Empfehlungen: eine ohne bekannte Quelle fällt bei jedem Schalter weg), nicht für
den Tooltip "Upgrade für dich", die anderen Spalten der Tabelle, die Simulation, die Seiten Dungeons und Raids und
"Wer braucht das?" (nichts davon wird gesendet). Sie ändern keine Wertung. "Kaufbar" lässt jedes Item herein, das nicht
beim Aufheben bindet (Quelle "Auktionshaus (bindet beim Anlegen)"), auch wenn sein Chip aus ist; das Auktionshaus hat
keine Zone. "Jetzt holbar": Ruf aus der Client-Tabelle ItemSparse; ein Ruf, den der Client nicht nennt, zählt als
erreicht; nennt der Client gar keine Berufe, zählt Hergestelltes. Gruppenquests lernt Amisia aus dem eigenen Questlog
(`AmisiaDB.questtags`, nie gesendet, Archiv `tools/quest_tag_archive.json`). Die eigene Wahl (D-55) bleibt Option 1
ihres Slots, mit "außerhalb deines Spielstils" (nur wenn die Schalter, nicht die Chips, sie ausschließen). Trash-Drops
eines Dungeons ("Trash (...)") zählen als Dungeon. Die Schalter sind Fensterzustand (`settings.bis.style`, je Account),
keine Einstellung (D-49). Der Rechtsklick auf einen Slot des Charakterfensters hängt sich nur nach dem Klick des
Spiels an (`HookScript`); auf einem Item mit Benutzen-Effekt benutzt das Spiel es und nur Alt+Rechtsklick öffnet die
Karte; Amisia legt nie etwas an.
**Grund:** Nutzer 2026-10-24 nach dem Vergleich mit einem anderen Leveling-Addon: "Schreib eine Spec für die
Spielstil-Filter ... plus Rechtsklick auf den Slot im Charakterfenster"; zur Spec: "Passt, alle sechs Vorschläge so
übernehmen und bauen."
**Folge:** Der Schlüssel der Optionen trägt Schalter, Ort und einen Zähler (Ruf, Zone, gelernte Questtypen), sonst
stimmt kein Cache. Elitequests ohne Questlog-Eintrag erkennt "Solo machbar" erst nach dem nächsten Daten-Build.
**Durchgesetzt durch:** `tests/test_play_style.lua`, `tools/tests/test_build_gear.py`.

## D-57 Raid-Teil auf TBC und Era: die Forever-Teile laden nur auf Forever, ein Schalter `ns.GAME`

**Datum:** 2026-10-25
**Entscheidung:** Spec `docs/specs/2026-10-25-raid-auf-tbc-und-era.md` (F-126). Eine `Amisia.toc` mit
`## Interface: 16001, 20506, 11509`. Nur auf Forever laden (`[AllowLoadGameType camelot]`): `Data/*`, `Collect/*`,
`Gear/*`, `Core/Duels.lua`, `Raid/Handover.lua` (Handel-Helfer), `UI/GearDoll.lua` (bis 2.64.0 `UI/GoalsWindow.lua`),
`UI/SlotCard.lua`, `UI/DuelInfo.lua` und die Seiten Ausrüstung, Dungeons, Raids (Ausrüstung), Karte, Berufe, Quests,
Talente, Magierrollen, Duelle, Werkzeuge und Export. Alles andere ist der Raid-Teil und lädt auf allen drei Clients;
er greift auf die Forever-Teile nur zur Laufzeit und nur geprüft zu (`if ns.Gear and ...`). Der Schalter heißt
`ns.GAME` ("forever", "tbc", "era"; `WOW_PROJECT_ID`, `WOW_PROJECT_CAMELOT` zuerst, sonst die Interface-Nummer des
Builds) mit `ns.FOREVER`; `ns.Visible` blendet alles mit `forever = true` außerhalb von Forever aus (Talent- und
Zielfenstergröße, Export-Erinnerung `record.exportWarn`, Befehl `/amisia export`). Außerhalb von Forever fehlen
außerdem die Ansicht "Buffs & Verbrauch" des Raid-Checks (die Buffliste ist Forever-Datenbestand; Ausrüstung und
Raid-IDs bleiben) und das Aufheben nicht exportierter Raids über "Raids aufbewahren". Die Einfügeblöcke der Seite
gelten nur für ihr Spiel (`OWN_GAME = ns.GAME`). Der Reiter Gilde (Bank, Mitglieder) bleibt. Item-Tooltips hängen sich
auf TBC/Era an `OnTooltipSetItem`, die Reiter unter dem Fenster bekommen ihre Breite auf allen Clients von Amisia, die
Pfeile der Zahlenfelder ohne Forevers Atlas die Seiten- und Scrollpfeile des Clients.
**Nachtrag 2026-10-30:** TBC Anniversary hält sich nicht an `[AllowLoadGameType camelot]` (2.47.0 lud dort `Gear/*`,
Fehler in `Gear.lua` bei jedem Taschen-Tooltip). TBC und Era bekommen deshalb eigene TOCs, die sie vor `Amisia.toc`
laden: `Amisia_TBC.toc` (20506) und `Amisia_Vanilla.toc` (11509), beide `Amisia.toc` ohne die camelot-Zeilen.
`Amisia.toc` bleibt die Quelle (Forever); `build.py tocs` schreibt die beiden, `release` mit der neuen Version,
`check` schlägt fehl, solange sie abweichen. Die Lua-Tests für TBC/Era laden die Dateien dieser TOCs.
**Grund:** Nutzer 2026-10-25: "Nur Raid-Teil + sauberes UI"; zu den vier offenen Fragen der Spec "passt" (Export
und Export-Erinnerung aus, Gilde bleibt, Handel-Helfer aus, Raid-Check-Buffs aus).
**Folge:** Eine neue Datei gehört entweder zum Raid-Teil (lädt überall, kein Forever-Global beim Laden) oder trägt den
camelot-Tag und steht in den Listen der beiden Tests. Ein Export von TBC/Era kann nicht im Forever-Ledger landen.
SavedVariables von TBC/Era kommen nicht auf den N100 zurück; Spiel-Tests dort macht der Nutzer.
**Nachtrag 2026-11-14 (F-202, D-130):** Der Forever-Teil ist jetzt ein Ordner, das Modul `Amisia_Gear`, statt einer
Markierung je Datei: `Amisia_Gear.toc` hat `## Interface: 16001`, seine Dateien tragen keine camelot-Markierung mehr,
und seine `Amisia_Gear_TBC.toc`/`Amisia_Gear_Vanilla.toc` listen keine Datei (lädt jemand das Modul auf TBC oder Era,
etwa aus der CurseForge-Zip, kommt nichts davon in den Speicher; mit "Veraltete AddOns laden" sonst doch). Kern
(`Amisia`) und Raid-Modul (`Amisia_Raid`) laden auf allen drei Clients, jeder Ordner hat seine `<Ordner>_TBC.toc` und
`<Ordner>_Vanilla.toc` (die TOC des Ordners ohne die camelot-Zeilen, `build.py tocs`). Nur das Raid-Modul behält zwei
Forever-Dateien mit Markierung: `Raid/Handover.lua` und `UI/Pages/Export.lua`. Die Tests für TBC/Era laden Kern und
Raid-Modul aus deren TBC- bzw. Vanilla-TOC.

**Durchgesetzt durch:** `tests/test_forever_only.lua`, `tests/test_tbc_raid.lua`, `tests/test_era_raid.lua`,
`tests/test_game_switch.lua`, `tools/tests/test_contracts.py::test_the_toc_loads_the_forever_parts_on_forever_only`,
`tools/tests/test_contracts.py::test_the_classic_clients_have_their_own_toc_without_the_forever_parts`, `build.py check`
(TOC against the folder), `tools/tests/test_load_order.py::test_each_part_starts_with_its_first_file`.

## D-58 Releases auch auf CurseForge: Upload aus dem Release, Token nur auf dem N100

**Datum:** 2026-11-04
**Entscheidung:** `build.py release` lädt nach dem Push die Release-Zip (seit D-251 `dist/Amisia.zip`) über die Upload-API von
CurseForge hoch (`tools/curseforge.py`). Das Projekt steht in `## X-Curse-Project-ID` von `Amisia.toc`, der Token in
`~/.config/amisia/curseforge.token` (nie im Repository, nie im Chat). Die Spielversionen sind die Interface-Nummern
der TOC, wie CurseForge sie nennt (16001 -> 1.60.1, 20506 -> 2.5.6, 11509 -> 1.15.9), der Changelog ist der Abschnitt
der Version in `CHANGELOG.md` (seit D-160 in Kurzform), der Dateityp "release". Ohne Projekt oder Token wird übersprungen; kennt CurseForge
eine Spielversion nicht, wird nichts hochgeladen. Ein fehlgeschlagener Upload lässt den Release stehen (Exit 1,
nochmal mit `python3 tools/curseforge.py upload`); `--no-upload` lässt ihn aus. Die Website bot dieselbe Zip an, bis sie
mit D-251 ging; seitdem liegt die Zip unversioniert in `dist/`.
**Grund:** Nutzer 2026-11-04: "können wir Amisia auch bei curseforge hochladen", dann "Ja, vorbereiten". Updates
kommen so über die CurseForge-App, ohne Zip von der Website.
**Folge:** Die Projektseite auf CurseForge hat wie das Addon keine Links zu Fan-Seiten und nennt keine anderen
Addons. Vor dem ersten Upload entscheidet der Nutzer die Lizenz von Amisia; die OneForAll-Daten gehen nicht mit (D-04,
2026-11-04).
**Durchgesetzt durch:** `tools/tests/test_curseforge.py`,
`tools/tests/test_build_tool.py::test_release_uploads_only_what_was_pushed`.

## D-59 Realistische Quellen: geplant wird nur, was man gezielt bekommt

**Datum:** 2026-11-05
**Entscheidung:** Ziele, Ausrüstungstabelle, Stufen-Sets und Simulation planen mit festen Quellen: Quests,
Dungeon- und Raid-Bosse, Handwerk, Händler, PvP-Ränge und benannte seltene Mobs (`R`, ohne Schalter).
Zufällige Welt-Drops (`W`) zählen nur mit dem Chip "Weltdrops" (seit 2.51 aus, einmal für alle Spieler
ausgeschaltet: `srcRule` 2) und nie als Epics. Das Auktionshaus (Chip "AH" und Spielstil "Kaufbar") zählt nur
für ein Item mit fester Quelle oder einen nicht epischen Welt-Drop bei eingeschalteten Welt-Drops
(`Gear.BuyRealistic`). Items, die nur der Server beschreibt (nicht in der Client-Tabelle), zeigt Amisia mit
Name (nur deutscher Client) und Symbol aus dem Scan (`N`, `IC` in GearData) und einem eigenen Tooltip.
**Grund:** Wunsch des Nutzers 2026-11-05 ("nur realistische Sachen rein machen, die man wirklich bekommt"):
Epics der Stufe 30 ab Stufe 1 (288xxx), die die Gilde nur am 23.10.2026 bei normalen Mobs in Durotar und
Tirisfal fallen sah und die der Server danach nicht mehr beschrieb, füllten die Tabelle von 1 bis 50.
Leveling-Listen anderer planen zufällige BoE-Drops nicht ein: man findet zufällige Items, aber nie gezielt
ein bestimmtes.
**Folge:** Wer zufällige Welt-Drops will, schaltet "Weltdrops" ein; Epics aus Welt-Drops bleiben draußen.
**Durchgesetzt durch:** `tests/test_bis_score.lua` (Regeln, eigener Tooltip), `tests/test_bis_targets.lua`,
`tests/test_play_style.lua`, `tools/tests/test_build_gear.py::test_names_and_icons_only_for_items_the_client_lacks`.

**Nachtrag 2026-11-20 (F-149, epische Weltdrops in den Vorschlägen):** Wunsch des Nutzers zu "Hand von Edgar dem
Seltsamen" (2243, nur Weltdrop und Auktionshaus): "wäre gut wenn mir das auch vorgeschlagen wird nur gekennzeichnet dass
es Worlddrop ist und deswegen vielleicht etwas kleiner Prio hat". Die Einstellung `bis.epicWorld` ("Epische Weltdrops
vorschlagen", an; auch im Menü "Optionen" des Planers) nimmt epische Items ohne feste Quelle, deren Weltdrop die übrigen
Filter besteht (Spielstil, Fraktion, Orte; der Chip "Weltdrops" spielt keine Rolle), in die Vorschläge je Platz
(`ns.BisRanking`, die Planer-Liste auch über der eigenen Stufe, die Karte am Charakterfenster): markiert "Weltdrop",
eingereiht mit 90 % ihrer Wertung (`Gear.WORLD_EPIC_FACTOR`), also vor einem gezielt erreichbaren Item nur, wenn sie
mehr als gut 11 % besser sind; Wertung und Zuwachs bleiben die echten; nie vor einer BiS-Empfehlung oder der eigenen
Wahl. Unverändert: Ziele, Puppe, "Ziele", Upgrade-Prozente, Sets, Simulation, der Hinweis "Überholt" sowie
`tools/build_bis.py` und die abgeleiteten Gewichte planen weiter ohne epische Weltdrops; von Hand gewählt (eigene Wahl)
geht ein solches Item wie bisher. Durchgesetzt durch `tests/test_gear_planner.lua` (Abschnitt "epic world drops").

## D-60 Changelog auf Englisch, mit Links, aus eigenen Notizen

**Datum:** 2026-11-05
**Entscheidung:** `CHANGELOG.md` ist englisch. Jede Änderung, die ein Spieler merkt, schreibt im selben Commit eine
Notiz unter `## Unreleased`: `- type(scope): summary (F-xxx)` (feat, fix, perf, data, docs, chore), eine Leerzeile, ein
eingerückter kurzer Absatz. `build.py release` macht daraus den Abschnitt der Version mit der Überschrift
`## [vX.Y.Z](<repo>/releases/tag/vX.Y.Z) (Datum)` und der Zeile `[Full Changelog]` (Vergleich mit der Version davor)
`[Previous Releases]`, setzt den Tag `vX.Y.Z`, schiebt ihn mit und macht daraus ein GitHub-Release; CurseForge bekommt
denselben Abschnitt in Kurzform (D-160). Ohne Notiz bricht der Release ab, bevor sich etwas ändert. Andere Addons und Fan-Seiten werden
auch hier nicht genannt (D-02, D-05).
**Grund:** Wunsch des Nutzers 2026-11-05 ("changelog sollen so aussehen und auf englisch sein", Bildschirmfoto eines
Changelogs mit Versions-Link, Full Changelog, Previous Releases und Einträgen `fix(scope): ...` mit Absatz); die
Commit-Betreffe sind deutsch. Die 76 älteren Abschnitte wurden übersetzt, alle Release-Commits bekamen ihren Tag.
**Folge:** Die Notiz gehört zur Änderung, nicht zum Release; Daten-Releases bekommen eine `data(...)`-Notiz.
**Durchgesetzt durch:** `tools/tests/test_build_tool.py::test_release`,
`tools/tests/test_build_tool.py::test_release_uploads_only_what_was_pushed`,
`tools/tests/test_curseforge.py::test_the_changelog_is_the_release_section`.

## D-61 Feedback nur an den Autor: Fremde dürfen senden, der Empfänger deckelt alles

**Datum:** 2026-11-05
**Entscheidung:** Die Seite "Feedback" (F-130) schickt einen Bug oder Wunsch (höchstens 500 Zeichen) nur an die
Charaktere des Autors, die fest in `Core/Feedback.lua` stehen (`Fb.AUTHORS`: "Vulo Vultrox", WoW Forever, Horde),
als unsichtbare Addon-Nachricht `FB` per WHISPER; der Autor-Client antwortet `FA` ("angekommen"). Es ist die
einzige Nachricht an einen Namen außerhalb von Gruppe und Gilde (`opts.anyone` in `Core/Comm.lua`) und die einzige,
die Gildenfremde senden dürfen (Ausnahme von D-18). Dafür deckelt der Empfänger: nur ein Autor-Client nimmt `FB`,
Absender ist der Name des Servers, eine offene Meldung je Absender, alle Teile (höchstens 4) binnen 60 s, 3 Meldungen
je Absender und Tag, Text höchstens 500 Zeichen, Farbcodes, Links und Striche entfernt, blockierte Absender und alles
über 300 Meldungen im Eingang (die ältesten erledigten zuerst) still verworfen. `FA` gilt nur vom Autor und nur für
eine eigene Meldung. Der Absender schickt höchstens 3 am Tag; ist der Autor offline (Systemzeile "nicht online",
verschluckt, oder 30 s ohne Antwort), wartet die Meldung und geht nach einem Login in 2-5 Minuten, danach höchstens
alle 30 Minuten wieder, nie im Kampf, in der Kampfsperre, in Schlachtfeld oder Arena (D-19), eine Wiederholung nie in
einer Instanz; nach 10 Versuchen "nicht zugestellt" mit "Nochmal". Erreichbar ist der Autor nur vom gleichen Client
(`ns.GAME`) und der gleichen Fraktion; sonst steht auf der Seite "Auf diesem Server kann Amisia den Autor nicht
erreichen." und "Abschicken" ist aus. Den Server prüft Amisia nicht (der Server des Autors steht nirgends): ein
Spieler eines anderen Servers wartet bis "nicht zugestellt".
**Grund:** Wunsch des Nutzers 2026-11-05 (Spec `docs/specs/2026-11-05-feedback.md`, "Passt, bauen"): Rückmeldungen
ohne Discord, Website oder Forum; Addons können nicht ins Internet. Weil jeder senden darf, schützen nur die Deckel
beim Empfänger.
**Folge:** Ein neuer Autor-Charakter ist eine Zeile in `Fb.AUTHORS`. Keine Weitergabe an Offiziere oder die Gilde,
keine Antwort außer "angekommen", keine Daten anderer Spieler im Anhang; der letzte Amisia-Fehler geht nur bei einem
Bug und nur mit "Fehler anhängen" mit.
**Durchgesetzt durch:** `tests/test_feedback.lua`,
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`,
`tools/tests/test_contracts.py::test_the_gap_of_every_kind_is_the_documented_one`.
**Nachtrag 2026-12-22 (F-356, D-259):** Außer `FB` und `FA` gehen jetzt auch die Funde (`UH`, `UW`, `UK`) an den Autor und zurück; für sie prüft Amisia
den Server (`Fb.AUTHORS`, `realm`).

## D-62 Wegpunkt, Verfolgung und Weltkarte des Clients nur außerhalb von Instanzen und Kampf

**Datum:** 2026-11-05
**Entscheidung:** Amisia setzt oder löscht den Wegpunkt des Clients (`C_Map.SetUserWaypoint`, `ClearUserWaypoint`),
die Verfolgung (`C_SuperTrack`) und öffnet die Weltkarte nur, wenn `Map.ClientSafe()` gilt: nicht in einer Instanz,
nicht im Kampf, nicht in der Kampfsperre. Sonst ändert sich nur Amisias eigenes Ziel (mit eigenem Pfeil im Modus
"Automatisch"), die Karte bleibt zu ("In Instanzen öffnet Amisia die Weltkarte nicht."), und ein Wegpunkt, den Amisia
löschen wollte, geht erst beim Verlassen der Instanz, nach dem Kampf oder nach der Kampfsperre, außer ein neues Ziel
von Amisia steht dort.
**Grund:** Fehler aus dem Spiel 2026-11-05 nach 2.54.x: "GetAuraDataByIndex(): Auras cannot be accessed when secret
while tainted by 'Amisia'" in `ShouldShowMawBuffs` aus dem Szenario-Teil des Objective Trackers. Diese Aufrufe lassen
den Tracker sich im nächsten Frame mit Amisias Taint neu aufbauen; in einer Instanz liest sein Szenario-Teil Auren,
die dort geheim sind. F-134 öffnete die Karte per Klick und setzte Ziele an Dungeon-Eingängen, die beim Betreten
gelöscht wurden.
**Folge:** In Instanzen kein Spiel-Wegpunkt und keine Karte aus Amisia; neue Aufrufe von Client-Funktionen, die den
Tracker, die Karte oder die Verfolgung anstoßen, gehen durch `Map.ClientSafe()`.
**Ausnahme (2026-12-12, F-290, D-218):** Nur `Gear/PosTrack.lua` darf in einer Instanz die Verfolgung ändern, und nur so:
einen Flugmeister-Kartenpunkt verfolgen und das vorige Ziel zurückgeben, nie im Kampf und nie in der Kampfsperre. Wegpunkt
und Weltkarte bleiben verboten.
**Durchgesetzt durch:** `tests/test_map_client_safe.lua`.

## D-63 Questweg: Quelle der Questangaben, Zieltext nur selbst gesehen

**Datum:** 2026-11-05
**Entscheidung:** Der Questweg der Dungeon-Quests (F-135) zeigt nur, was die Daten (AllTheThings, MIT, D-04) oder
eigene Beobachtungen dieses Clients sagen; eigene Beobachtungen gehen vor (Questgeber und Ort, Abgabe-NPC und Ort,
Zieltext). Den Zieltext liest der Sammler nur im Annahmefenster und nur für Dungeon-Quests und ihre Vorquests
(Sammler-Version 3: `...;giverName;enderName;objective;title`); Abgabe-NPC-Name und Zieltext gehen nicht in den
Quellen-Austausch der Gilde (gesendet wird das Format 2), gehörte werden geleert und nie gezeigt. Über die
SavedVariables kommen die eigenen Beobachtungen beim nächsten `build.py data` in `tools/quest_obs.json` und in die
Daten für alle. Keine englischen ATT-Hinweise, keine Texte anderer Quest-Datenbanken (D-03). Brotkrumen-Quests
sind optional und zählen nicht im Fortschritt; höchstens 15 Schritte werden gezeigt.
**Grund:** Spec `docs/specs/2026-11-05-questweg.md` ("Passt, bauen"): der Spieler soll genau sehen, wo und wie er
die Dungeon-Quests bekommt; ein einzelnes Gildenmitglied soll keine falschen Texte oder Orte verbreiten können.
**Folge:** Fehlt ein Ort oder eine Abgabe, steht "Ort unbekannt" bzw. "noch unbekannt", bis jemand mit Amisia die
Quest sieht und die Daten neu gebaut werden.
**Durchgesetzt durch:** `tests/test_quest_path.lua`, `tests/test_collect_sync.lua`,
`tools/tests/test_collect_records.py`, `tools/tests/test_build_dungeonquests.py`.

## D-64 Keine Datenlieferanten der Weltkarte: Amisias Pins auf eigener Ebene

**Datum:** 2026-11-05
**Entscheidung:** Amisias Weltkarten-Pins (Ziele, Wünsche, Questgeber, Eingänge, Flugmeister, Zeppeline, Schiffe)
liegen auf einer eigenen Ebene unter der Leinwand der Karte (`WorldMapFrame.ScrollContainer.Child`), als Amisias
eigene Knöpfe in eigenen Pools. Kein `AddDataProvider`, kein `AcquirePin`, keine Pin-Pools oder Mixins der Leinwand,
keine Schreibzugriffe auf `WorldMapFrame` und seine Kinder, keine ersetzten Skripte, keine Aufrufe von
Karten-Aktualisierungen. Die Ebene liest nur, in ihrem eigenen OnUpdate, solange die Karte offen ist; ihr OnShow setzt
nur eine Marke.
**Grund:** Fehler aus dem Spiel 2026-11-05: `[ADDON_ACTION_BLOCKED] ... 'Frame:SetPropagateMouseClicks()'` aus dem
AreaPOI-Datenlieferanten und "tainted by 'Amisia'" im Objective Tracker und Edit Mode. Ruft die Karte alle
Datenlieferanten nacheinander auf und kommt Amisias Lieferant vor einem des Clients dran, läuft der Rest der Kette
verunreinigt weiter; im Kampf werden geschützte Aufrufe blockiert. Bewährte Pin-Bibliotheken zeichnen deshalb auf
eigenen Frames.
**Folge:** `Gear/MapPin.xml` entfällt (TOC geändert: einmal WoW neu starten). Amisia öffnet die Karte weiter selbst
(`ns.MapShowOnWorldMap`, außerhalb von Instanzen und Kampf, D-62; der Nutzer wählte 2026-11-06 "Weiter selbst
öffnen"), aber seit 2.57.1 nur über `C_Map.OpenWorldMap(mapID)`: der Client feuert `WORLD_MAP_OPEN`, und der eigene
Ereignis-Handler der Karte öffnet sie auf dieser Karte, ohne Taint. Amisias eigener Aufruf von `OpenWorldMap`
(Lua des Clients) und `WorldMapFrame:SetMapID` lief verunreinigt durch den Panel-Manager und die Datenlieferanten; der
Taint blieb, bis der Spieler die Karte schloss, und dann wurde `SetPassThroughButtons` im Questlieferanten blockiert
(Fehler aus dem Spiel 2026-11-06, mit 2.57.0, Stack: Schließen-Knopf, `HideUIPanel`, `QuestDataProvider:AddQuest`).
Ohne `C_Map.OpenWorldMap` öffnet Amisia nichts und sagt "Öffne die Weltkarte mit M.". Kein Addon-Code ruft
`OpenWorldMap(`, `ToggleWorldMap(` oder `:SetMapID(`.
Nachtrag 2026-11-06 (Spiel, Dungeon): Der Taint sitzt im Panel-Manager des Clients (`FramePositionDelegate`): ruft ein
Addon `ShowUIPanel`/`HideUIPanel` (auch über `OpenWorldMap`, `ToggleCalendar`) für ein Fenster mit Bereich, schreibt
dessen Lauf die Felder des Managers verunreinigt, und jeder spätere Wechsel eines Fensters liest sie, bis `/reload`
("BLOCKIERT: Amisia -> Frame/Button:SetPassThroughButtons" mitten im Kampf). Darum ruft Amisia keine dieser
Funktionen: "Klassen suchen" (Duelle) lässt die /who-Liste offen, die die Antwort öffnet (SetWhoToUi zurück, sobald
sie schließt), und das Anmeldefenster zeigt statt "Kalender öffnen" den Knopf "Warum?" mit dem Kalenderknopf an der
Minimap. Offen bleibt der Klick mit Strg/Shift auf ein Item (`HandleModifiedItemClick`, Anprobe), wie in jedem Addon.
**Durchgesetzt durch:** `tests/test_map_layer_safe.lua` (statische Suche, auch `ShowUIPanel(`, `HideUIPanel(`,
`ToggleUIPanel(`, `ToggleCalendar(`, und Schutz im Stub), `tests/test_duels_who.lua`, `tests/test_map_pins.lua`,
`tests/test_map_places.lua`.


## D-65 Eigene Fundort-Hinweise für Dungeon-Quests, die keine Quelle kennt

**Datum:** 2026-11-06
**Entscheidung:** Für Dungeon-Quests, deren Start oder Abgabe weder AllTheThings noch der Sammler kennt, gibt es
von Hand gepflegte Hinweise in `tools/quest_hints.json`: der Dungeon, in dem ein Start-Gegenstand liegt (der Knopf
"Karte" führt zum Eingang), der Abgabe-NPC (eine NPC-Kennung der Daten mit deren Name und Ort, oder nur ein Name)
und die Fundorte im Dungeon als eigene Sätze auf Deutsch und Englisch (Feld 22 der Questdaten). Sie füllen nur
Lücken: Werte der Daten bleiben, eigene Beobachtungen des Sammlers gehen weiter vor (D-63). Die Schrittkarte des
Questwegs zeigt die Fundorte unter "Annehmen" mit dem grauen Satz "nach Berichten von Spielern, von Amisia nicht
selbst gesehen". Erste Quest: "Wappen von Lordaeron" (95204 Horde, 95189 Allianz) in Ruins of Lordaeron.
**Grund:** Wunsch des Nutzers 2026-11-06 nach einer Websuche zu dieser Quest ("bau es ins addon damit man es genau
sieht und leicht versteht wo man es bekommt findet"). AllTheThings vermerkt das Objekt als fehlend, der Sammler
lernt Fundorte im Dungeon nicht. Ausnahme von D-02/D-63 nur für solche Lücken: Einzelne Quests werden von Hand
nachgeschlagen und in eigenen Worten beschrieben; keine kopierten Texte, keine Sammlungen, keine Quelle wird
genannt oder verlinkt, nichts wird per Skript geladen (D-03).
**Folge:** Ein neuer Hinweis ist ein Eintrag in `tools/quest_hints.json` und ein `build.py data`. Orte ohne
bestätigte Koordinaten bekommen keinen Wegpunkt (D-13); Lady Dena Kennedy (95189) steht ohne Ort, bis der Sammler
die Abgabe sieht.
**Durchgesetzt durch:** `tools/tests/test_build_dungeonquests.py::test_hints_fill_gaps_only_and_render_as_field_22`,
`tools/tests/test_build_dungeonquests.py::test_the_shipped_hints_name_quests_of_the_data`, `tests/test_quest_path.lua`,
`tests/test_quest_path_en.lua`.

## D-66 Lauf-Planer: Lohn einer Quest und Graustufe nach eigenen, offenen Regeln

**Datum:** 2026-11-06
**Entscheidung:** Spec `docs/specs/2026-11-06-dungeon-run-planner.md` (F-139). Der Lohn einer Dungeon-Quest ist
(EP der offenen Pflichtschritte in Prozent einer Stufe + 25 für ein Upgrade) / (1 + 0,5 je Zone draußen, in die
ihre offenen Schritte führen); "Muss" ab 20, "Lohnt" ab 8, sonst "Kann weg"; "Später", wenn die eigene Stufe unter
der Mindeststufe liegt; "?", wenn weder EP noch ein Upgrade bekannt sind (auf der Höchststufe zählen nur Upgrades).
Schritte selbst kosten nichts, weil jeder Schritt eigene EP bringt. Nur selbst gesehene EP zählen (QuestXP, keine
geschätzten Werte fremder Quellen); Quests, die die eigene Stufe noch nicht erreicht, zählen nicht in der Laufbilanz.
Die Graustufe: grau, sobald die eigene Stufe um mehr als die "green range" über der Queststufe liegt; für die eigene
Stufe die Antwort des Clients (`GetQuestGreenRange`), für spätere Stufen die Graustufe der Kreaturen, die das
Questlog teilt (`GetRelativeDifficultyColor`): 4 + floor(Stufe / 10) bis 39, floor(Stufe / 5) bis 59, 8 darüber, bis
Stufe 5 nie grau. Die Bosse stehen in der Reihenfolge der Client-Tabelle `DungeonEncounter` (`OrderIndex`, nur die
Schwierigkeit 0 und 1 des normalen Dungeons); gezeigt werden die Bosse der Item-Daten (ohne "Trash"), nach dieser
Reihenfolge sortiert. Ein Boss gilt als Ziel einer Quest, wenn ihr Zieltext seinen Namen als ganze Wörter enthält
oder einen langen Namen (ab 8 Buchstaben) ohne Leerzeichen; ein Halt, den mehrere Quests teilen, steht einmal da.
**Grund:** Wunsch des Nutzers 2026-11-06 ("du musst deutlich kreativer werden", dann "Ja, alles bauen"). Die
erste Fassung bestrafte jeden Schritt einer Questreihe und nannte große Upgrades am Ende langer Reihen "Kann weg";
das Review fand die Tabelle der Erfahrung ("zero difference") statt der Graustufe (Quests wurden Stufen zu spät
grau), gemischte Schwierigkeiten in der Bossreihenfolge und doppelte Halte. Ob der Client auf Forever genau diese
Graustufe nutzt, prüft `/dump GetQuestGreenRange()` im Spiel (Stufe 30: 7).
**Folge:** Die Werte stehen in `D.WORTH` (Gear/Dungeons.lua); der Tooltip jeder Quest zeigt die Teile. Keine
Gruppen-Abstimmung und keine Twinks (keine Daten); beides bräuchte eine eigene Spec.
**Durchgesetzt durch:** `tests/test_dungeon_run_plan.lua`, `tools/tests/test_build_dungeons.py::test_reading_the_client_tables`.

## D-67 Klare Linie: höchstens ein roter Knopf je Ansicht, Erklärungen hinter dem "i", Zeilenknöpfe erst unter der Maus

**Datum:** 2026-11-06
**Entscheidung:** Die Oberfläche wird in drei Schritten ruhiger (F-140). Regeln: (1) Der Fensterkopf hat keine roten
Knöpfe: der Raid-Status steht mittig mit einem Pfeil (`W.ArrowButton`), der ein Menü öffnet ("Aufnahme
pausieren/fortsetzen", "Zur Offiziersansicht/Raider-Ansicht"); rechts das Zahnrad des Questlogs (`questlog-icon-setting`,
`W.IconButton`) für die Einstellungen der Seite (D-49) und das "i" der Hilfe des Spiels (`Interface\common\help-i`).
(2) Erklärungen ("Klick auf ...", Legenden, Datenstand) stehen nicht mehr unten auf der Seite: eine Fußzeile
`{ "hint", help = true }` wird nicht gezeichnet, das "i" zeigt ihren Text (`W.HelpLines`); ohne Erklärung fehlt das "i".
Zustände (Zähler, "Noch keine Wünsche", Zeichenzahl des Discord-Texts) bleiben sichtbar. Seiten mit eigener Breite
(Seitenfenster) behalten ihre Fußzeile. (3) Knöpfe einer Listenzeile ("Karte", "Wegpunkt", "Wunsch", "Aus",
"Entfernen") erscheinen erst, wenn die Maus auf der Zeile steht (`W.RowAction`: nur die Deckkraft folgt der Maus,
gezeigt und versteckt wird wie vorher; `W.PinRowActions` hält sie sichtbar, wie auf der Karte des nächsten
Questschritts). (4) Ziel je Ansicht: höchstens ein roter Knopf; die Zahl je Seite steht in
`tools/ui_red_budget.json` und darf nur sinken. (5, Schritt 2) Ansichten und Auswahlen sind Textreiter (`W.Tab`: goldenes
Wort, das gewählte weiß über einer dünnen goldenen Linie), An/Aus-Filter Textreiter mit dem kleinen Häkchenfeld des
Spiels (`W.TabCheck`), Werte zum Wählen das Dropdown-Feld des Spiels (`W.Choice` auf `W.Picker`, statt bei jedem Klick
zum nächsten Wert zu springen); jede Aktion außer der einen wichtigsten einer Ansicht ist ein ruhiger Link (`W.Link`:
"Warum?", "Alle auf Karte", "Zurück", "Filter zurücksetzen"); die Karten der Übersicht haben Links statt roter Knöpfe,
ein Klick auf die Karte öffnet. Rot blieben bis Schritt 3: die eine Hauptaktion je Ansicht, Knöpfe in Zeilen (unter der Maus), das
Würfel-Fenster, der Vergabe-Dialog, die Einrichtung. Listen nehmen den Platz der weggefallenen Fußzeilen (`fill`).
(6, Schritt 3) Die übrigen Seiten und die Seitenfenster folgen derselben Regel: Ausrüstungstabelle (Specs und Ansichten
als Textreiter, Quellen mit Häkchen, Gewichtung und Fraktion als Links), Ziele-Fenster, Anmeldung, Raid-Kalender,
Soft-Reserve-Import, Einrichtung, Selbsttest, Offiziers-Würfelfenster (MS/OS als Textreiter, "Vergeben" beim Gewinner
und bei einem Gleichstand immer, sonst unter der Maus) und Vergabe-Dialog ("Vergeben" rot, Bank/Entzaubern/Abbrechen Links); "Hoch" und das
rote x der Lootregeln und "Nochmal" im Feedback-Ausgang unter der Maus (eine verlorene Meldung zeigt es immer),
"Bestätigen" im Abgleich als Link. Mit
Absicht mehr als ein roter Knopf: das Würfel-Fenster der Raider (Mainspec, Offspec, Passen: eine schnelle Antwort im
Kampf), der Bestätigen-Dialog, die Einrichtung, wo zwei Gruppen je ihre Aktion haben (Gildenbank-Bedarf: Setzen und
Spenden zusagen), der Lootregel-Editor (Hinzufügen und Übernehmen eines Vorschlags) und die Karte des nächsten
Questschritts. Die Regel "red" zählt seit Schritt 3 auch die Seitenfenster.
**Grund:** Nutzer 2026-11-06: "finde das ganze ui zu unübersichtlich keine klare linie und so ist so voll nicht
aufgeräumt"; nach einem Entwurf mit acht Regeln "Ja, Schritt 1". Die Schnappschüsse zeigten bis zu 19 rote Knöpfe und
Chips auf einer Seite (1471 auf 240 Seitenbildern), drei rote Knöpfe im Kopf jeder Seite und auf 13 Seiten graue
Erklärzeilen unten.
**Folge:** Seit D-06 (2.4.5) war jeder Chip ein roter Knopf; seit Schritt 2 sind Ansichten und Filter Textreiter (D-06
geändert). Die Zahl roter Knöpfe und Chips auf den Seitenbildern fiel von 1471 auf 1354 (Schritt 1), 280 (Schritt 2)
und 147 (Schritt 3); mit den Seitenfenstern sind es 200 auf 273 Bildern.
Die Knöpfe "Pausieren", "Raider-Ansicht"/"Offiziersansicht" und "Einstellungen" im Kopf entfallen (Menü und Zahnrad
statt dessen); `/amisia pause` und `/amisia ansicht` bleiben.
**Durchgesetzt durch:** `tools/tests/test_ui_layout.py::test_rule_red_budget` (Regel "red" in `build.py check`),
`tests/test_widgets.lua`, `tests/test_style.lua`, `tests/test_nav_find.lua`.

## D-68 Eine Seitenleiste: Gruppen wie im Auktionshaus statt Reiter unten und Seitenreiter rechts

**Datum:** 2026-11-07
**Entscheidung:** Spec `docs/specs/2026-11-07-seitenleiste.md` (F-141), Schritt 1 von 4 der UI-Überholung. Das
Hauptfenster hat nur noch einen Weg zu den Seiten: links die Seitenleiste unter dem Suchfeld. Jede Gruppe aus
`ns.PANEL_GROUPS` (Raid, Charakter, Welt, Gilde, Amisia) ist ein Balken der obersten Ebene der Kategorienliste des
Auktionshauses mit dem Plus oder Minus des Questlogs rechts; immer nur eine ist aufgeklappt (wie im Auktionshaus),
darunter ihre Seiten als Balken der Unterkategorie, unter der offenen Seite "Einstellungen" deren Reiter und Abschnitte
(D-49, dritte und vierte Ebene), und die Seitenfenster der Gruppe als eigene Zeile direkt unter ihrer Seite, mit dem
Maximieren-Zeichen des Chatfensters (Ausrüstungstabelle, Ausrüstungsziele, Talentrechner unter Charakter;
Würfelfenster und Soft-Reserve-Import unter Raid, nur Offiziersansicht); ein Klick öffnet oder schließt das Fenster,
die Zeile ist weiß, solange es offen ist. Ein Klick auf eine zugeklappte Gruppe öffnet ihre zuletzt gewählte Seite,
ein Klick auf die offene klappt sie zu (die Seite bleibt, die Gruppe leuchtet). Die Leiste rollt, statt Zeilen zu
schrumpfen, und rollt die geöffnete Seite ins Bild. Die Reiter unter dem Fenster (`PanelTabButtonTemplate`) und die
Seitenreiter rechts (`LargeSideTabButtonTemplate`) entfallen. Die Höhe lässt sich am Größengriff des Chatfensters
unten rechts ziehen, `T.MAIN.H_MIN` bis `H_MAX` (560 bis 860), nie höher als der Bildschirm; `T.PAGE_H` folgt, Listen
mit `fill` und die Bossliste der Dungeons wachsen mit (`W.FillTo`, `W.FitLists`, `list:Fit`); gemerkt in
`settings.window.h`, "Fensterposition zurücksetzen" setzt sie zurück. Die Breite bleibt 806 (alle Seiten sind 602 breit).
Kalender und Duelle ziehen in Gilde; die Gruppen "gear", "calendar" und "pvp" gibt es nicht mehr. Gespeicherte Werte
ziehen einmal je Sitzung um: jede Seite in `settings.window.pages` unter ihre heutige Gruppe (bei zwei alten Gruppen in
einer gewinnt die erste nach Namen), ein unbekannter `tab` wird die Gruppe seiner letzten Seite.
**Grund:** Nutzer 2026-11-07: "ich brauche eine ui overhall ... aber ich will es im WoW Forever classic style", nach
einem Vergleich mit einem anderen Addon (eine gruppierte Seitenleiste, Start- und Detailseiten, aufklappbare Zeilen) und
einem Entwurf in vier Schritten; zur Spec "Passt" mit allen drei Vorschlägen (Gruppen, Seitenfenster als Zeilen, nur die
Höhe ziehbar). Drei Wege gleichzeitig (Reiter unten, Liste links, Reiter rechts) waren der Hauptgrund für "keine klare
Linie" (D-67).
**Folge:** D-45 verliert die Reiter unten und die Seitenreiter, D-52 den Reiter PvP (Duelle in Gilde). Eine neue Seite
braucht `group` aus `ns.PANEL_GROUPS`; eine neue Gruppe ist ein Balken mehr in der Leiste. Ein neues Seitenfenster
kommt in `SIDE_WINDOWS` (MainFrame) mit Gruppe und Seite, und sein Fenster ruft bei Zeigen und Verstecken
`ns.UpdateSideTabs`. Seiten, die Höhen aus `T.PAGE_H` rechnen, tun das nur über `fill`/`W.FillTo`. Ohne die Balken des
Auktionshauses (TBC, Era) bleibt der Fallback der Rezeptliste (Leuchten und Hover).
**Durchgesetzt durch:** `tests/test_main_sidebar.lua`, `tests/test_main_sidebar_review.lua`, `tests/test_nav_find.lua`,

**Nachtrag 2026-11-08:** Die Gruppen Charakter und Welt und die Leiste mit allen Gruppen ersetzt D-73 (Reiter oben, je
Reiter eine Leiste). Die Seitenfenster als Zeilen unter ihrer Seite und die ziehbare Höhe bleiben.
`tests/test_style.lua`, die Layoutregel "nav" (`tools/ui_layout.py`).

## D-69 Seitenkopf, Startseiten mit Kacheln, aufklappbare Zeilen (Schritte 2 bis 4 der UI-Überholung)

**Datum:** 2026-11-07
**Entscheidung:** Schritt 2 (F-142): Über jeder Seite steht im Hauptfenster ein Seitenkopf (`T.MAIN.PAGE_HEAD`, 38
hoch): der Name der Seite (`T.FONT.big`, gold), darunter ihre eine Zeile (`sub` der Seite, `T.FONT.hint`; ein Text), darunter eine goldene Linie, die zu beiden Rändern ausläuft (`W.GoldRule`, die Verläufe des
Clients; ohne `SetGradient` eine gleichmäßige Linie). Das "i" und das Zahnrad (D-49, D-67) sitzen rechts in diesem
Kopf statt im Fensterkopf; der Fensterkopf hat nur noch den Raid-Status mit seinem Menü. Das Fenster wird um den
Seitenkopf höher (598, ziehbar 598 bis 898, D-68), die Seite bleibt 602 x 478: keine Seite ändert ihr Layout.
**Grund:** Nutzer 2026-11-07: "mach die nächsten schritte" nach Schritt 1 (D-68); der Entwurf der UI-Überholung
hatte als Schritt 2 "Titel, Unterzeile und eine goldene Linie" (wie die Hub-Seiten eines anderen Addons, im Look des
Clients). Ohne Kopf war der Name der offenen Seite nur in der Seitenleiste zu sehen.
**Folge:** Eine neue Seite bringt `sub` mit (deutsch in `L[]`, englisch in `Locales/enUS_core.lua`). Wer Höhen der
Seite rechnet, nimmt weiter `T.PAGE_H` (478 bei 598).
**Nachtrag 2026-11-07 (Schritt 3, F-143):** Die Seiten Dungeons und Raids haben zwei Ansichten statt "kleine
Tabelle oben, Bild, Bosse unten". Die Startseite ("Alle Dungeons"/"Alle Raids"): Kopfzeile wie bisher (Spezialisierung,
auf Dungeons die Reiter Level/Wert/Kette), der nächste Dungeon und warum, darunter jeder Dungeon (Raid) als Kachel
(`T.DCARD`: 192 x 84, 7 px Abstand, drei je Zeile einer `W.List` mit `fill`, die mit der Fensterhöhe wächst): oben
sein Bild, zum unteren Rand mit dem Verlauf des Clients abgedunkelt (ohne `SetGradient` gleichmäßig), der Name in Gold
darauf, darunter Level und Passung (Raids: Größe, Passung, die eigene Raid-ID) und "N Upgrades · +X je Lauf · Wert V";
der empfohlene mit einem grünen "Empfohlen" rechts oben, der gewählte mit hellerem Goldrahmen, unpassende entsättigt
mit grauem Namen; die Maus zeigt den Tooltip der früheren Zeile. Ein Klick wählt und öffnet die Detailseite: links in
der Kopfzeile der ruhige Link "< Alle Dungeons" ("< Alle Raids") vor der Spezialisierung, die Reiter und die Texte des
nächsten Dungeons fehlen, direkt unter der Kopfzeile das Bild, darunter Bosse/Quests mit Wegpunkt und die Liste bis
zum unteren Rand. Das Questjournal und der Laufplaner öffnen von dort wie bisher, ihr "Zurück" führt zur Detailseite.
Die Ansicht liegt nur im Speicher (kein neuer Schlüssel in `AmisiaDB`): die erste Öffnung je Sitzung zeigt die
Startseite, das Verlassen der Seite behält die Ansicht; `ns.ShowDungeon`, `ns.ShowDungeonQuest`, `ns.ShowRaid`, die
Suche und die Eingänge auf der Karte öffnen die Detailseite. Die Spaltenköpfe und die Tabelle entfallen. Grund: der
Entwurf der Überholung (Startseiten mit Kacheln wie die Hub-Seiten eines anderen Addons, im Look des Clients); die
Bossliste beginnt auf Dungeons rund 200 px, auf Raids rund 150 px höher. Das Zeichen "<" statt "‹": wie das
"< Zurück zu den Dungeons" des Journals, und die Schrift des Clients hat das "‹" nicht sicher.
**Nachtrag 2026-11-07 (Schritt 4, F-144):** Auf den Detailseiten von Dungeons (Teil Bosse) und Raids ist die
Bossliste aufklappbar. Jeder Boss ist eine Kopfzeile (`T.DBOSS`): links das Plus oder Minus des Questlogs
(`UI-PlusButton-Up`/`UI-MinusButton-Up`, wie die Seitenleiste, 14 px), der Name in Gold ab 22 px, "je Lauf +X" ab
228 px; zugeklappt fehlen seine Itemzeilen, statt dessen steht rechts in der Zeile eine Leiste von höchstens sechs
Itemsymbolen (18 px, 2 px Abstand, 1 px Rahmen in der Farbe der Qualität, in der Reihenfolge der Itemzeilen) und
"+N" für den Rest. Ein Symbol zeigt den Tooltip seines Items; ein einfacher Klick darauf klappt den Boss auf, Strg-,
Shift- und Rechtsklick tun, was sie auf seiner Zeile tun (Anprobe, Link, Menü); die Maus darauf zeigt den Boss im Bild. Ein Klick auf die Kopfzeile klappt
auf oder zu; ein Boss ohne Items hat weder Zeichen noch Leiste. Vorgabe beim ersten Zeigen eines Dungeons (Raids):
aufgeklappt sind die Bosse mit einem Upgrade (ein Item, das seine Zeile als "Upgrade" markiert: Schwelle der Ausrüstungsdaten, eigene Wahl nach D-55), die anderen
zugeklappt. In der Zeile der Überschrift steht der ruhige Link "Alle aufklappen" ("Alle zuklappen", wenn alle offen
sind), auf Dungeons rechts von Bosse/Quests, auf Raids links von Wegpunkt, nur im Teil Bosse und nur, wenn ein Boss
Items hat; die Überschrift endet vor Reitern und Links (`placeParts`). Der Zustand liegt nur im Speicher (kein
Schlüssel in `AmisiaDB`): je Seite und Dungeon (Raid) die Menge der aufgeklappten Bosse; ein anderer Dungeon hat seine
eigene Vorgabe, Höhe des Fensters (`W.FitLists`) und Neuzeichnen behalten ihn, beim Zuklappen rückt die Liste nach
oben, soweit sie kürzer wird. Grund: der Entwurf der Überholung (aufklappbare Zeilen wie in einem anderen Addon, im
Look des Clients); eine Bossliste mit allen Items war auf großen Dungeons und Raids eine lange Rolle.
**Durchgesetzt durch:** `tests/test_style.lua` (Lage von Kopf, Linie, "i" und Zahnrad, Seite 602 x 478),

**Nachtrag 2026-11-08:** Die Kacheln der Startseiten von Dungeons und Raids ersetzt D-74 (eine Tabelle mit Stufenbereichen).
`tests/test_mainframe.lua`, `tests/test_settings_pages.lua`, `tests/test_dungeon_table.lua` (Schritt 3),
`tests/test_boss_view.lua` (Schritt 4, seit D-85).

**Nachtrag 2026-11-08:** Die aufklappbare Bossliste (Schritt 4, `T.DBOSS` der Faltung) ersetzt D-85: Bosse links mit Porträt, Beute des gewählten rechts.

## D-70 Hauptfenster nach dem Hub eines anderen Addons: Kopf mit Logo, Überschriften, Symbolzeilen

**Datum:** 2026-11-08
**Entscheidung:** Schritt 1 der Spec `docs/specs/2026-11-07-hauptfenster-journal.md` (F-145):
- Die Seitenleiste hat oben einen Kopf (`T.MAIN.NAV_HEAD`, 40 hoch):
  - das Amisia-Logo rund auf einer schwarzen Scheibe;
  - "Amisia" in Gold;
  - darunter grau die Version und die Ansicht;
  - darunter die goldene Linie (`W.GoldRule`).
- Darunter stehen das Suchfeld und die Liste.
- Jede Gruppe mit einer sichtbaren Seite ist eine goldene Überschrift in Großbuchstaben, ohne Balken. Ab der zweiten steht die goldene Linie darüber.
- Die Gruppen stehen immer offen: Unter jeder Überschrift kommen alle ihre Seiten und Seitenfenster als Unterkategorie-Balken des Auktionshauses. Jede Zeile trägt ihr Symbol (`T.NAV_ICONS`, 14 px) vor dem Namen.
- Das Auf- und Zuklappen der Gruppen von D-68 entfällt (kein `openGroup` mehr); ein Klick auf eine Überschrift tut nichts.
- Was nicht passt, wird gescrollt. Die offene Seite wird wie bisher in Sicht gescrollt.
- Die Version steht nicht mehr im Fenstertitel.

**Grund:** Nutzer 2026-11-07: "genauso wie" das Hub-Fenster des Vorbilds, im Forever-Classic-Rahmen; freigegeben 2026-11-08 ("Passt, Schritt 1").

**Folge:**
- **Symbole:** Sie sind nur Marken aus dem Client: die Verfolgungssymbole der Minimap, Gossip-Symbole, Kartenmarken, Geld- und Würfelgrafik. Zauber- oder Gegenstandssymbole kommen nicht in Frage. Eine neue Seite trägt ihr Symbol in `T.NAV_ICONS` ein; ohne Eintrag bleibt die Zeile ohne Symbol.
- **Zeilen:** Bei 598 Höhe passen 21 Zeilen (vorher 23), höhere Fenster zeigen mehr.
- **`ns.ShowTab(group)`** öffnet weiter die letzte Seite der Gruppe. `settings.window.tab` und `pages` bleiben.
- **Symbole nur, wo der Client sie hat:** Ein Atlas wird nur gesetzt, wenn ihn der Client kennt, eine Datei nur, wenn `GetFileIDFromPath` sie findet; sonst bleibt die Zeile ohne Symbol. Der Selbsttest (Abschnitt Atlanten) nennt fehlende Symbole.

**Durchgesetzt durch:** `tests/test_main_sidebar.lua` (Kopf, Überschriften, Symbole, kein Aufklappen), `tests/test_style.lua` (jede Seite hat ein Symbol, keines aus `Interface\Icons`, Abstände und Zeilen), die Layoutregel `nav` (`tools/ui_layout.py`).

**Nachtrag 2026-11-08:** Kopf mit Logo, Überschriften und die eine Leiste mit allen Gruppen ersetzt D-73: Logo und Name
stehen im Kopf des Fensters, die Gruppen sind Reiter oben, die Leiste zeigt nur die Seiten des offenen Reiters.

**Nachtrag 2026-11-09:** Das Logo im Kopf steht ohne schwarze Scheibe: nur ein dünner Goldring (`T.DBOSS.RING`) um das durchsichtige Logo, dahinter der Grund des Kopfes. Nutzer: "können wir beim A logo das schwarze hintergrund wegmachen". Der Grund des Kopfes ist an der Stelle sehr dunkel (`T.HUB.HEAD_BG`, das Bild beginnt erst bei `BANNER_X`); das Bild bis zum Logo ziehen oder den Grund aufhellen bleibt vorerst aus (Nutzer 2026-11-09: "lass das logo erstmal so").

## D-71 Hauptfenster in der Breite ziehbar und zu einer Leiste minimierbar

**Datum:** 2026-11-08
**Entscheidung:** Schritt 2 der Spec `docs/specs/2026-11-07-hauptfenster-journal.md` (F-145):
- **Breite:**
  - Der Griff unten rechts zieht Breite und Höhe. Die Breite reicht von `T.MAIN.W_MIN` 806 bis `W_MAX` 1440 und nie über den Bildschirm hinaus. Sie steht in `settings.window.w`, nil bei 806. "Positionen zurücksetzen" setzt sie zurück.
  - `T.PAGE_W` bleibt 602, die Breite, für die jede Seite gebaut ist; `T.PAGE_W_NOW` ist die Breite, die die Seite jetzt hat.
  - Was an den rechten Rand der Seite geankert ist, rückt mit: Bänder, Listen ohne feste Breite, die Detailfläche. Das füllende Element eines Bands nimmt den Platz (`W.FitWidths` platziert die Bänder am Ende des Ziehens neu).
  - Feste Breiten aus `T.PAGE_W` bleiben. Was mehr will, meldet sich mit `W.FollowWidth(owner, fn)` an. Die Kacheln der Dungeons und Raids tun das: 3 bis 6 je Reihe (`T.DCARD.MAX_COLS`).
  - Die Statuszeile ist so breit wie das Fenster.
  - Die Layoutregeln laufen zusätzlich in der Ansicht `wide` (Experte, Fenster 1440 breit).
- **Minimieren:**
  - Links vom roten X sitzt der rote Knopf des Clients zum Verkleinern (`UIPanelHideButtonNoScripts`; ohne die Vorlage die alte Grafik `UI-Panel-SmallerButton`).
  - Der Rahmen bekommt dazu die Ecke für zwei Knöpfe, wie die minimierbaren Fenster des Clients (`SetBorder("PortraitFrameTemplateMinimizable")`).
  - Im flachen Fenster von TBC und Era ist der Knopf 20 px groß und mittig neben dem alten X.
  - Ein Klick versteckt das Fenster und zeigt an seiner oberen rechten Ecke die Leiste `AmisiaMiniBar`: 214×36 im Tooltip-Rahmen, mit Logo, "Amisia", dem Namen der offenen Seite und einem kleinen X.
  - Die Leiste lässt sich ziehen. Ein Klick auf sie öffnet das Fenster mit seiner oberen rechten Ecke dort, wo die Leiste ist, und merkt die Stelle. `/amisia` und das Minimap-Symbol öffnen das Fenster ebenso, die Leiste geht dabei weg. Das X der Leiste schließt sie.
  - Die Leiste wird nicht gespeichert: Nach `/reload` ist sie zu.

**Grund:** Nutzer 2026-11-07: Breite frei ziehbar und Minimieren zur Leiste wie beim Vorbild (Auswahl in der Rückfrage), Spec freigegeben 2026-11-08; "Committen, dann Schritt 2".

**Folge:**
- Eine neue Seite legt sich weiter auf 602 aus, ankert aber, was rechts sitzt, an den rechten Rand (Scaffold-Bänder tun das von selbst).
- Wer die Breite für mehr nutzen will (Spalten, Kacheln), meldet sich mit `W.FollowWidth` an und liest `T.PAGE_W_NOW`.

**Durchgesetzt durch:** `tests/test_main_size.lua` (Ziehen, Grenzen, Merken, Zurücksetzen, Bänder, Leiste), `tests/test_dungeon_table.lua` (Kacheln je Breite), die Layoutregeln in der Ansicht `wide` (`tools/ui_layout.py`).

## D-72 Journal für Dungeons und Raids: Filter, Lauf, Reiter, Instanzkarte, Zugang

**Datum:** 2026-11-08
**Entscheidung:** Schritte 3 bis 5 der Spec `docs/specs/2026-11-07-hauptfenster-journal.md` (F-146).
- **Start:**
  - Unter der Kopfzeile kommt eine Filterzeile: das Suchfeld (Instanz, Bosse, Beutenamen, die der Client kennt, Questtitel; ab 2 Zeichen), die Reiter Alle/Passend/Quests (Raids ohne Quests) und "Wo bin ich". Der Filter liegt nur im Speicher.
  - Jede Kachel hat oben links ein Abzeichen: Totenkopf mit "1/4" des Laufs, Questzeichen mit der Zahl offener Quests, bis zu zwei Schlüssel (grau, solange sie fehlen).
  - Die Instanz, in der man steht, trägt "Hier bist du" und den vollen Goldrand.
- **Öffnen:** In einer Instanz öffnet die Seite deren Detail, einmal je Betreten (`ns.Runs.entry`). Das gilt auch, wenn man bei offener Seite hineingeht.
- **Lauf** (`Gear/Runs.lua`):
  - Die Kills zählen nach Encounter-ID (ENCOUNTER_END mit Erfolg, BOSS_KILL) in der Instanz, in der man steht.
  - Ein neuer Lauf beginnt in einer anderen Instanz. Im Dungeon beginnt er auch nach 30 Minuten draußen; das Ausloggen zählt als Verlassen. Im Raid hält er, solange die Raid-ID gilt.
  - Die Meldung des Clients über das Zurücksetzen beendet den Lauf ihrer Instanz; steht man darin, beginnt ein frischer.
  - Ein gezielt geöffneter Dungeon (Suche, Karte, Ziele) hat Vorrang vor dem Sprung in die Instanz, in der man steht.
  - Ein Boss lässt sich von Hand markieren, aber nur in der Instanz oder für ihren laufenden Lauf.
  - Gespeichert wird je Charakter in `bis.chars[name].run`.
  - Die Encounter-IDs stehen in den Fakten (`enc`, aus DungeonEncounter, in der Reihenfolge von `order`).
- **Detail:**
  - Unter dem Bild stehen Reiter: Übersicht, Karte, Quests (nur Dungeons), Wunschliste, Zugang (nur mit Schlüssel). Der Reiter wird in `settings.bis.dpart` bzw. `rpart` gemerkt. Der Wegpunkt steht am rechten Ende.
  - **Übersicht:** "1/4" mit Balken und "Lauf zurücksetzen". Ein getöteter Boss bekommt einen Haken und wird grau; Rechtsklick markiert.
  - **Wunschliste:** Bosse mit gewünschten oder empfohlenen Items, nur diese. Die Meldung beim Drop ist der bestehende Hinweis "Wunsch droppt!" mit Ton.
  - **Karte:** die Kartengrafik des Clients für die Ebenen der Instanz, Mausrad zoomt (1 bis 6), Ziehen verschiebt, Pfeile wechseln die Ebene, dazu der Pfeil des Spielers, wo der Client ihn verrät.
    - Die Ebenen kommen aus den Fakten (`maps`, aus UiMapAssignment). Die Forever-Tabellen haben dort aber keine Dungeon-Ebenen, darum lernt Amisia sie in der Instanz selbst (`AmisiaDB.floors`: die Karte, auf der man steht, und ihre Kartengruppe).
    - Ohne gelernte Ebenen steht dort, dass man die Instanz einmal betreten muss; ohne Grafik "Für diese Instanz hat das Spiel keine Karte."
  - **Zugang:** je Schlüssel der Fakten (`keys`, aus `tools/forever_dungeon_keys.json`, Item-IDs gegen ItemSparse geprüft) Name, nötig/optional, wofür, vorhanden/fehlt und die Quests dahin. Ein Klick setzt den Wegpunkt.

**Grund:** Nutzer 2026-11-07: Raid und Dungeons wie das Journal des Vorbilds nachbauen (Rückfrage), mit eigenem Code und eigenen Daten, denn dessen Lizenz verbietet die Übernahme. Spec freigegeben 2026-11-08; "mach alle schritte fertig".

**Folge:**
- Die Kartengrafiken und gezeichneten Karten des Vorbilds kommen nicht in Frage, nur die Grafik des Clients.
- Bosspins und Eingangspins auf der Instanzkarte gibt es nicht. Dafür fehlen Koordinaten, und Amisia lernt sie noch nicht (Spec, Frage 3).
- Bossfähigkeiten fehlen, weil Forever keine Encounter-Journal-Tabellen hat.

**Durchgesetzt durch:** `tests/test_journal_start.lua` (Lauf, Abzeichen, Filter, Öffnen), `tests/test_journal_parts.lua` (Reiter, Lauf, Wunschliste, Karte, Zugang), die Layoutregeln.

**Nachtrag 2026-11-08:** Das Abzeichen der Kacheln (Kills, Quests, Schlüssel) steht seit D-74 in der Zeile der Tabelle: die Kills in der grauen Zeile, Quests und Schlüssel in ihren Spalten.

**Nachtrag 2026-12-05 (D-199):** Der Reiter Zugang zeigt je Schlüssel einen Kopf (Item, "NÖTIG"/"OPTIONAL", was er öffnet, wer ihn braucht, "Schlüssel da"/"Kein Schlüssel" bzw. "Eingestimmt"/"Nicht eingestimmt") und darunter seine Schritte mit Questgeber oder Ort, einer Zeile, was zu tun ist, und den Knöpfen Wegpunkt und Weltkarte; die Quests der Fakten (`quests*`) sind Schritte (`steps*`) geworden.

## D-73 Hub mit Reitern oben, Bildkopf und Fußzeile

**Datum:** 2026-11-08
**Entscheidung:** Schritt 1 der Spec `docs/specs/2026-11-08-hub-reiter.md` (F-147):
- **Rahmen:** Das Hauptfenster ist ein flaches Fenster (`W.Window` mit `flat`), dunkel braunschwarz mit dünnem Goldrand (`T.HUB`). Der Porträt-Rahmen des Clients entfällt hier; die Seitenfenster behalten ihn.
- **Kopf** (`T.MAIN.HEAD_H` 60):
  - links das Logo rund im Goldring (ein Klick öffnet die Übersicht), "Amisia" groß in Gold und darunter "LOOT · RAID · GEAR";
  - hinter dem rechten Teil ein Streifen des Ladebilds des Clients (`T.HUB.BANNER`), von links eingeblendet, nur wenn der Client die Datei hat;
  - rechts das Suchfeld (die Treffer ersetzen die Leiste wie bisher) und drei quadratische Knöpfe: Feedback, Minimieren (D-71), Schließen.
- **Reiter** unter dem Kopf: Ausrüstung, Dungeons & Raids, Berufe, Talente, Raid, Gilde und am rechten Ende das Zahnrad (Amisia: Einstellungen, Über, Feedback). Jeder mit seinem Symbol (`T.TAB_ICONS`, nur Marken des Clients) und Namen; der offene heller mit goldener Linie. Ein Reiter ohne sichtbare Seite oder Seitenfenster fehlt.
- **Leiste:** nur die Seiten des offenen Reiters, oben dessen Symbol und Name mit der goldenen Linie; Zeilen 24 hoch mit Symbol, die gewählte heller mit goldenem Balken links. Seitenfenster bleiben Zeilen unter ihrer Seite (D-68). Unter "Einstellungen" deren Reiter und Abschnitte (D-49).
- **Seiten:** Quests und Karte stehen unter Dungeons & Raids, Schriftrollen unter Berufe. Die Einstellungsabschnitte ziehen mit (`bis`, `wishes` → Ausrüstung; `map`, `drops`, `quests`, `collect` → Dungeons & Raids; `crafters` → Berufe).
- **Seitenkopf:** dazu das Symbol der Seite (30 px) vor dem Namen.
- **Fußzeile** (22 hoch): links der Aufnahmezustand mit dem Menü (D-67), rechts Ansicht und Version.
- **Maße:** 806 × 642 (ziehbar 642 bis 942 hoch, D-71 sonst unverändert); die Seite bleibt 602 × 478.
- `settings.window.tab` wird einmal auf den Reiter der zuletzt offenen Seite gesetzt; alte Gruppen (char, world) fallen so weg.

**Grund:** Nutzer 2026-11-08 mit einem Foto des Hubs eines anderen Addons: "mach das addon/ui genau so", ohne dessen QoL-, Jägertier- und Bücher-Reiter, mit den Funktionen von Amisia; Spec freigegeben ("Passt, los"). Übernommen sind nur Aufbau und Verhalten; Grafiken kommen aus dem Client (D-04).

**Folge:**
- Eine neue Seite nennt ihren Reiter in `group` (ein Schlüssel von `ns.PANEL_GROUPS`) und ihr Symbol in `T.NAV_ICONS`.
- Ob Forever das Ladebild `LoadScreenKalimdor` hat, ist im Spiel zu prüfen; ohne bleibt der Kopf schlicht.
- Dungeons & Raids als Tabelle (F-148), Ausrüstung (F-149) und Talente (F-150) sind eigene Schritte der Spec.

**Durchgesetzt durch:** `tests/test_main_sidebar.lua` (Kopf, Reiter, Leiste, Umzug, Knöpfe), `tests/test_style.lua` (Maße, Reiter in der Reihe und im Fenster, Leiste, Fußzeile, nur Marken des Clients), `tests/test_main_size.lua`, die Layoutregel `nav` (`tools/ui_layout.py`).

**Nachtrag 2026-11-08:** Den eigenen Rahmen mit Goldrand und die eckigen Knöpfe für Schließen und Minimieren ersetzt D-84 durch den Fensterrahmen des Spiels.

## D-74 Dungeons und Raids als Tabelle mit Stufenbereichen, Sprungmarken in der Leiste

**Datum:** 2026-11-08
**Entscheidung:** Schritt 2 der Spec `docs/specs/2026-11-08-hub-reiter.md` (F-148). Die Kacheln von F-143 entfallen.
- **Tabelle:** Unter Kopf-, Filter- und Empfehlungszeile stehen sortierbare Spaltenköpfe und eine Liste (`T.DTABLE`, Zeilen 38 hoch).
  - Dungeons: Dungeon, Stufe, Gebiet, Zone, Schlüssel, Quests, Aktionen.
  - Raids: Raid, Größe, Stufe, Zone, Schlüssel, Aktionen.
- **Zeile:** das Bild der Instanz aus dem Client mit dünnem Goldrand (heller für die gewählte, voll für die, in der man steht), der Name in Gold und darunter grau: "Hier bist du", die Kills des Laufs, "Empfohlen", die eigene Raid-ID, Upgrades, Zuwachs und Wert. Zu hohe, zu leichte und spätere Instanzen sind blass.
- **Stufe** in den Farben des Questlogs (rot zu hoch, orange bald, gelb passt, grün leicht, grau später).
- **Gebiet:** das Wappen von Allianz oder Horde, wenn der Eingang in einer ihrer Zonen liegt (eine Liste von Hand: Startgebiete und Hauptstädte), sonst die gekreuzten Schwerter. Der Client nennt das Gebiet nur für die Zone, in der man steht.
- **Zone:** die Zone des Eingangs aus den Kartendaten. **Aktionen:** der Kartenknopf setzt den Wegpunkt zum Eingang.
- **Gruppen:** In der Reihenfolge Level sind die Dungeons nach Stufenbereichen von zehn gruppiert ("Stufe 20 - 29", aufklappbar, nur im Speicher), die Raids nach Größe ("Raids für 20"). Wert und Kette bleiben flache Ranglisten.
- **Sortieren:** Ein Klick auf einen Spaltenkopf sortiert innerhalb der Gruppen und stellt die Reihenfolge auf Level, ein zweiter dreht sie um. Gemerkt in `settings.bis.dcol`/`dcolDesc` (Raids `rcol`/`rcolDesc`).
- **Sprungmarken:** Eine Seite kann der Leiste Marken geben (`jumps`, `jump` in `ns.RegisterPanel`). Sie stehen unter den Seiten des Reiters mit der goldenen Linie darüber und ihrer Zahl rechts. Dungeons und Raids geben ihre Gruppen, solange die Tabelle zu sehen ist; ein Klick zeigt die Gruppe oben. Die Leiste wird darum nach der Seite neu gezeichnet.

**Grund:** Nutzer 2026-11-08: Dungeons und Raids "genau wie" im Foto des Vorbilds; Spec freigegeben, "Schritt 2 bauen".

**Folge:**
- Das Wappen braucht den Eingang in den Kartendaten; ohne ihn bleiben Gebiet und Zone leer ("-").
- Ob Forever die Bilder `UI-PVP-Alliance`/`-Horde`, `CombatSwords` und `UI-World-Icon` hat, ist im Spiel zu prüfen; ohne sie bleibt die Zelle leer bzw. der Knopf zeigt "»".

**Durchgesetzt durch:** `tests/test_dungeon_table.lua` (Spalten, Gruppen, Zeilen, Breite, Höhe, Raids), `tests/test_dungeons_page.lua` (Farben, Aufklappen, Sprungmarken, Sortieren), `tests/test_raid_journal.lua` (Größen), die Layoutregeln.

## D-75 Marken der Leiste mit Symbol, Auswahl und Blöcken

**Datum:** 2026-11-08
**Entscheidung:** Die Marken einer Seite (`jumps`, D-74) können mehr:
- `icon` (`{ file, coords }` oder `{ atlas }`, auch eine Datei-ID des Clients): das Symbol steht wie das einer Seite, der Name dahinter;
- `on`: die Marke ist gewählt (heller mit goldenem Balken, wie eine offene Seite);
- `rule`: die Marke beginnt einen neuen Block mit der goldenen Linie darüber;
- `tip`: ein Tooltip; `count`: die Zahl rechts.
Symbole von Marken dürfen die eigenen Symbole des Spiels für Klassen (Klassenwappen) und Berufe (das Berufssymbol des Clients) sein, weil sie genau das zeigen; Ersatzsymbole bleiben verboten (D-70).

**Grund:** Die Fotos der Reiter Talent Trees, Professions und Armory (Spec `docs/specs/2026-11-08-hub-reiter.md`): Klassen, Berufe und Sets stehen links mit Symbol.

**Folge:** Talente (D-76), Ausrüstung (D-77) und Berufe (D-78) legen ihre Listen so in die Leiste.

**Durchgesetzt durch:** `tests/test_main_sidebar.lua` (Marken mit Symbol, Auswahl, Blöcken, Klick).

## D-76 Talente: Klassen, Pläne und Aktionen in der Leiste, Bäume mit Klassenbild

**Datum:** 2026-11-08
**Entscheidung:** Der Reiter Talente nach dem Foto des Reiters Talent Trees (Spec `docs/specs/2026-11-08-hub-reiter.md`, F-150):
- **Leiste:** Unter der Seite Talente und dem Fenster Talentrechner stehen als Marken (D-75):
  - die Klassen mit ihrem Wappen (`UI-Classes-Circles`, `CLASS_ICON_TCOORDS`, sonst `T.CLASS_ICON.COORDS`), die gezeigte gewählt;
  - ein Block "Plan 1: Primär" / "Plan 2: Sekundär", der gezeigte gewählt;
  - ein Block mit den Aktionen "Eigene laden" (nur bei der eigenen Klasse), "Plan leeren", "Build importieren", "Build exportieren" mit Marken des Clients (`T.TALENT.MARKS`: Gossip-Symbole Lehrer und Verlernen, die Notizsymbole der Gilde).
- **Importieren** leert das Feld Code und gibt ihm den Fokus (einfügen, Enter); leer verlassen bringt den Code des Plans ohne Fehler zurück. **Exportieren** setzt den Code des Plans ins Feld, gibt ihm den Fokus und markiert ihn für Strg+C (das Spiel gibt einem Addon keine Zwischenablage).
- **Seite:** oben die Zeile "Stufe: 60 · Verfügbar: 51 · Verteilt: 0 · Übrig: 51", vier Teile über die Breite verteilt (Namen gold, Zahlen weiß; zu viele Punkte rot, dazu "(ab 16)" hinter der Stufe). Die Zeile ersetzt "N / M Punkte".
- **Bäume:** jeder in einem dünnen goldbraunen Rahmen (`TREE_EDGE`) auf dunklem Grund mit seinem Drittel von `talent-background-<klasse>`, auf die Form des Baums zugeschnitten (`BG_ALPHA`); Name, Punkte, Raster, Ränge und Linien wie bisher.
- **Unten:** Stufe und Talentiert, das Feld Code, rechts "Linksklick + · Rechtsklick -" (Shift steht im Tooltip). Klassenauswahl, Plan-Reiter, "Eigene laden", "Alles zurücksetzen" und der Knopf "Talentrechner" entfallen auf der Seite (die Leiste hat sie, das Fenster hat seine Zeile).
- **Größe:** Die Seite wächst mit dem Hauptfenster (`T.PAGE_W_NOW`, `T.PAGE_H`, `W.FollowWidth`): die Bäume teilen die Breite, werden höher; das Raster bleibt mittig.
- **Fenster Talentrechner:** Es hat keine Leiste und behält seine Bedienung: Kopfzeile mit Klasse, Stufe, Talentiert und den Plan-Reitern, darunter die Zeile der Punkte; unten "Eigene laden", "Alles zurücksetzen", Code; der lange Hinweis als Fußzeile.

**Grund:** Nutzer 2026-11-08: "Talente auch" (wie im Foto des Vorbilds); D-75 hat die Marken dafür.

**Folge:**
- Ob Forever `UnlearnGossipIcon`, `UI-GuildButton-OfficerNote-Up` und `talent-background-<klasse>` hat, ist im Spiel zu prüfen; ohne sie bleibt die Marke ohne Symbol bzw. der Baum dunkel.
- Ein neuer Weg zum Plan geht über `jump` der Seite (`class:<TOKEN>`, `slot:1`/`slot:2`, `live`, `reset`, `import`, `export`).

**Durchgesetzt durch:** `tests/test_talents_page.lua` (Marken, Zeile der Punkte, Bäume mit Rahmen und Klassenbild, Import, Export, Wachsen, Layout), `tests/test_talent_window.lua` (Bedienung des Fensters, ein Plan in beiden), `tests/test_style.lua` (die Leiste des Reiters).

## D-77 Ausrüstungsplaner: Modell mit Plätzen, Vorschläge je Platz, Sets in der Leiste

**Datum:** 2026-11-08
**Entscheidung:** Teil Ausrüstung der Spec `docs/specs/2026-11-08-hub-reiter.md` (F-149). Der Reiter Ausrüstung bekommt
eine neue erste Seite "Ausrüstungsplaner" (`UI/Pages/Planner.lua`, Schlüssel `planner`, Tokens `T.PLANNER`); die Seite
"Ausrüstung" mit ihren Ansichten und die Fenster Tabelle und Ziele bleiben darunter.
- **Links** eine dunkle Fläche (`LEFT_W` 284) auf dem Hintergrund der Anprobe des Clients für die eigene Rasse, abgedunkelt
  (ohne die Datei nur der dunkle Grund):
  - oben in der Kopfzeile "Name Stufe N ·" und der Spec-Wähler der Ausrüstung (`ns.BisSetSpec`), mittig;
  - das Modell des Fensters "Ausrüstungsziele": ein Bauer für beide (`ns.GoalsKit.buildDoll`, Größen je Profil wie die
    Talentansicht mit `TALENT.PAGE` und `TALENT.BIG`): `T.GOALS` im Fenster, `T.PLANNER.DOLL` auf der Seite. Auf der Seite links acht Plätze wie im
    Charakterfenster (Hemd und Wappenrock zeigen nur, was angelegt ist), rechts acht, die Waffen unter dem Modell;
  - je Platz das Ziel (die eigene Wahl zuerst, D-55) im Rahmen seiner Qualität, grün, wenn das Ziel angelegt ist, gold
    der gewählte;
  - daneben ein kleines Quadrat: das Symbol der Verzauberung auf dem angelegten Item oder "+", wenn eine passt
    (`Gear/Enchants.lua`, `E.Icon`); ein Klick listet die passenden Verzauberungen als Menü (ein Klick darin setzt das
    Kartenziel wie im Fenster). Ohne Item oder ohne passende Verzauberung kein Quadrat. Geplante Verzauberungen
    speichert Amisia nicht;
  - unten rechts "Zurücksetzen": nach einer Frage (`W.Confirm`) alle eigenen Wahlen der Spezialisierung weg. Seit
    F-239 (D-173) steht dort der rote Knopf "Vorlagen"; "Zurücksetzen" ist der letzte Punkt seines Menüs.
- **Rechts** in der Kopfzeile die Reiter "Vorschläge | Wunschliste", das Warnzeichen des Clients nur, solange eine
  eigene Wahl nicht genutzt wird (Waffenplan, tragbar; Tooltip nennt die Plätze, ein Klick wählt den ersten) und das
  Suchfeld über alle Items (`ns.Catalog.Search`). Darunter der Name des gewählten Platzes, die Stufen "[von] - [bis]" und
  "Meine Stufe | Alle".
- **Liste** (44 hoch): Symbol im Qualitätsrahmen, Name in Qualitätsfarbe, grau "Stufe N · Quelle" (die Quelltexte der
  Ausrüstung), rechts der Zuwachs in Prozent, das Symbol der Quellart (Marken des Clients: Raid, Dungeon, Quest, Beruf,
  Händler, Auktionshaus, PvP, Ruf, Welt) und der Stern der Wunschliste (grau, gold gewünscht; ein Klick schaltet).
  - Vorschläge: bis zur eigenen Stufe die Rangliste des Platzes (`ns.BisRanking`, 40), sonst dieselbe Rechnung auf
    der oberen Stufe (`ns.BisFor`), beides nur Items mit der Mindeststufe im Bereich;
  - Wunschliste: alle Wünsche mit ihrem Platz;
  - ein Klick macht die Zeile zur eigenen Wahl ihres Platzes (`ns.BisSetPick`, ein Ring oder Schmuck in den gewählten
    der beiden), ein zweiter hebt sie auf; Rechtsklick das Menü der Ausrüstung.
- **Leiste:** die Kategorien des Katalogs als Marken (D-75): Raid-, Dungeon-, PvP-, Handwerks- und Welt-Sets, Ruf in
  einem eigenen Block, je mit ihrer Zahl im Stufenbereich und einer Marke des Clients. Eine Marke zeigt rechts die Sets
  der Kategorie (`ns.Catalog.Sets`), ein Set klappt seine Teile auf, der Reiter "Vorschläge" führt zurück. Reittiere und
  Legendäres entfallen (keine Daten).
- **Gespeichert** in `settings.bis`: `planSlot`, `planTab`, `planLo`/`planHi` (fehlen: 1 bis zur eigenen Stufe). Kategorie,
  offenes Set und Suche nur im Speicher.

**Grund:** Nutzer 2026-11-08 mit dem Foto des Reiters Armory des Vorbilds: "mach gear so wie bei [dem Vorbild]"
(Spec, Entscheidungen). Übernommen sind Aufbau und Verhalten; Bilder und Symbole kommen aus dem Client (D-04, D-70).

**Folge:**
- Das Fenster "Ausrüstungsziele" bleibt; es baut sein Modell mit demselben Bauer.
- Die Seite reicht für 602 × 478 und wächst mit der Breite und Höhe des Fensters (die rechte Hälfte, die Liste, D-71).
- Ob Forever die Hintergründe `Interface\DressUpFrame\DressUpBackground-<Rasse>1` bis `4` und das Warnzeichen
  `UI-Dialog-Icon-AlertNew` hat, ist im Spiel zu prüfen; ohne sie bleibt die Fläche dunkel, das Zeichen fehlt.

**Durchgesetzt durch:** `tests/test_gear_planner.lua` (Modell, Plätze, Quadrate, Liste, Wahl, Stern, Wunschliste,
Suche, Stufenbereich, Set-Marken, Zurücksetzen, Warnzeichen), bis D-80 der Test des Fensters (das Fenster mit dem
gemeinsamen Bauer), `tests/test_main_sidebar.lua`, `tests/test_style.lua` (Reiter Ausrüstung), die Layoutregeln.

**Nachtrag 2026-11-08** (Nutzer schickt das Foto noch einmal: "mach ausrüstung wie hier"):
- **Teilung folgt der Breite:** die linke Fläche ist 42 % der Seite (`LEFT_RATIO`, 240 bis 520), bei 602 also 252; Modell, Kopf und Liste ziehen beim breiteren Fenster mit (`W.FollowWidth`, D-71; das Modell über `SetDollWidth` des gemeinsamen Bauers). Fehlt der Hintergrund der eigenen Rasse, nimmt die Fläche den einer anderen (`BG.RACES`).
- **Modell:** Plätze 40 px, das Quadrat einer Waffe steht über ihr.
- **Zeilen 52 hoch** wie im Foto: unter dem Namen "Stufe 25 · <Dungeon> - <Boss>" (Raid ebenso), "Stufe 32 · <Beruf> <Rang>", bei einer Questbelohnung "Quest: <Titel>" ohne Stufe und ein gelbes "!" hinter dem Namen; der Zuwachs in Prozent, ohne angelegtes Item "neu"; ein hergestelltes Item zeigt das Symbol seines Berufs (`ns.Prof.ICONS`, D-75).
- **Kopf rechts:** dazu "Quellen" (statt des Trichters, den der Client nicht hat): ein Menü mit den Quellen-Schaltern der Seite Ausrüstung (dieselben gespeicherten Schalter, ein Klick gilt für alle Ziele). In der zweiten Zeile steht "Stufe" wieder vor den Feldern.
- Die Reiter "Vorschläge | Wunschliste" bleiben Textreiter: rote Chips gingen über das Budget eines roten Knopfes je Ansicht (D-67).
- Durchgesetzt durch `tests/test_gear_planner.lua` (Teilung bei 602 und breiter, 40-px-Plätze, Quadrat über der Waffe, Zeilentexte, Berufssymbol, "!", "neu", Menü "Quellen").

**Nachtrag 2026-11-08 (D-80):** Die Seite nimmt das Fenster "Ausrüstungsziele" auf: Reiter "Vorschläge | Ziele |
Wunschliste", "Deine Wahl" über den Vorschlägen, unter dem Modell "Ziele | Angelegt" und die Wertung, "Optionen" (Waffenplan,
Quellen, Spielstil; der Tooltip sagt warum) statt "Quellen", das Suchfeld nimmt auch Item-Link oder ID. Dafür: links 40 %
(bei 602 also 240), Plätze 38 px. Das Modell baut `UI/GearDoll.lua` (vorher das Fenster).

## D-78 Berufe mit Übersicht und Berufsliste in der Leiste

**Datum:** 2026-11-08
**Entscheidung:** Teil Berufe der Spec `docs/specs/2026-11-08-hub-reiter.md` (F-151):
- **Leiste:** Die Seite Berufe gibt Marken (D-75): "Übersicht", dann jeder Beruf der Berufsdaten mit seinem Symbol aus dem Client (ab der goldenen Linie), dann ein Block mit "Lager" und "Händlergunst" (die eigene Gunst als Zahl rechts). Die gezeigte Ansicht ist gewählt. Die Seite Schriftrollen bleibt eine Seite des Reiters.
- **Übersicht** (neue Ansicht `settings.professions.view` = "overview"; ohne gewählte Ansicht die Vorgabe): eine Zeile Erklärung, darunter scrollbar die Abschnitte mit goldenem Kopf und auslaufender Goldlinie:
  - "Deine Berufe": je eigener Beruf eine Kachel (Symbol, Name in Gold, "Rang 45/150 · 2 bekannt"; ohne gelesenes Berufsfenster nur der Rang);
  - "Alle Berufe": jeder Beruf der Daten ("182 Rezepte · 2 bekannt");
  - "Weiteres": zwei breite Kacheln Lager ("Lagerobjekte aller Berufe") und Händlergunst ("Du hast 25 Gunst · wie du sie bekommst").
- **Kacheln** (`T.PROFPAGE`, 48 hoch): so viele Spalten zu mindestens 180 px, wie die Breite gibt, 3 bis 4 (bei 602 px drei, vier passen nicht); "Weiteres" zwei. Sie folgen der Fensterbreite (`W.FollowWidth`, D-71).
- **Klicks:** Eine Berufskachel öffnet die Rezeptliste des Berufs (auch aus der Route heraus), Lager und Händlergunst ihre Ansichten; eine Marke zeigt ihre Ansicht und lässt "Rezepte | Route" wie es ist. `/amisia berufe übersicht` öffnet die Übersicht.
- Der Berufswähler der Seite bleibt für die Ansichten der Berufe; in der Übersicht fehlen Kopfzeile, Filter, Liste und Route.
- **"Nächste Lehrer" entfällt:** Die Berufsdaten kennen Lehrer nur als Stufe eines Rezepts (T1 bis T4), keine Lehrer mit Namen und Ort; die Kartendaten auch nicht.

**Grund:** Nutzer 2026-11-08 mit dem Foto des Reiters Professions des Vorbilds: "berufe auch" (Spec, Frage 4).

**Folge:**
- Lehrer mit Ort bräuchten eine eigene Quelle (Tabelle des Clients über `tools/export_db2.ps1` oder AllTheThings); erst dann kommt die Tabelle "Nächste Lehrer" dazu.
- Ob Forever die Symbole `TrainerGossipIcon` und `BinderGossipIcon` hat, ist im Spiel zu prüfen; ohne bleibt die Marke ohne Symbol.

**Durchgesetzt durch:** `tests/test_professions_page.lua` (Übersicht, Abschnitte, Kacheln, Spalten, Marken, Klicks, Zahl der bekannten Rezepte), die Layoutregeln (`tools/ui_layout.py`).

**Nachtrag 2026-11-08** (Nutzer schickt das Foto noch einmal: "so wie" dort):
- **Start:** Das erste Öffnen einer Sitzung über den Reiter oder die Zeile der Seite zeigt die Übersicht, auch wenn eine Ansicht gespeichert ist (nur im Speicher). Eine Marke, eine Kachel, der Berufswähler, `/amisia berufe <Ansicht>` und `ns.ShowRecipe` wählen eine Ansicht; die gespeicherte Ansicht bleibt dafür.
- **Vier Kacheln je Zeile** bei 602 px (140 breit, 6 Abstand, Symbol 26, Name in `GameFontNormalSmall`), breiter bis sechs. Passt die zweite Zeile nicht, steht die Kurzform ("45/150 · 2 bekannt", "2/190 bekannt"), die ganze im Tooltip.
- **"Nächste Lehrer"** kommt doch: AllTheThings listet die Lehrer in seinen Zonendateien unter `n(PROFESSIONS, { prof(ALCHEMY, { n(4611, …) }) })`. `tools/att_data.py` gibt solchen NPCs `profs`, `build_professions.py` schreibt sie als `TR = { [skill line] = { npc, … } }` (jeder in `N` mit Ort und Fraktion). Die Übersicht zeigt am Ende eine gerahmte Tabelle in drei Spalten: je Beruf mit einem Lehrer der eigenen Fraktion oder einem neutralen der nächste (`ns.MapNearest`, ohne eigene Position der erste in den eigenen Hauptstädten): Symbol, Name, "Name, Zone", Kartenknopf für den Wegpunkt (`ns.MapSetPoint`, D-62). Ohne passenden Lehrer fehlt die Zelle.
- ATT kennt nicht für jeden Beruf Lehrer jeder Fraktion (Stand 2026-11-08: Kochkunst, Bergbau, Angeln nur je zwei); die Liste wächst mit den Daten.
- Durchgesetzt durch `tests/test_professions_page.lua` (Start, vier Spalten, Kurzform, Lehrer, Wegpunkt) und `tools/tests/test_build_professions.py` (`TR`).

## D-79 Anzeige erhaltener Items ("+Item")

**Datum:** 2026-11-08
**Entscheidung:** Was der Charakter bekommt, zeigt Amisia kurz in der Mitte des Bildschirms (F-152, `UI/LootToast.lua`):
- **Quelle:** die eigene Loot-Zeile des Chats (`CHAT_MSG_LOOT`: gelootet oder in die Taschen gelegt, also auch Questbelohnungen und Käufe). Fremder Loot zählt nicht. Eine geheime Zeile (Kampfsperre in Bossbegegnungen) zeigt nichts.
- **Anzeige:** "+Name xN" mit dem Symbol des Items in der Farbe seiner Qualität, links über der Bildschirmmitte. Sie steigt 30 px und blendet in 3 s aus. Höchstens 6 Zeilen stehen untereinander, die älteste geht zuerst. Sie fängt keine Maus.
- **Einstellungen** unter Oberfläche: `ui.lootToast` (an, Standard), `ui.lootToastQuality` (ab welcher Qualität, Standard alle) und der Knopf "Anzeige ausprobieren".
- Auf allen Clients (Forever, TBC, Era).

**Grund:** Nutzer 2026-11-08 mit einem Bildschirmfoto eines "+Item"-Texts neben dem Charakter: "eine Option an/aus, wo ich sehe, was ich bekommen hab, wenn ich loote oder Quests abgebe".

**Folge:** Nichts wird gesendet oder gespeichert. Gold zeigt die Anzeige nicht.

**Durchgesetzt durch:** `tests/test_loot_toast.lua` (eigener Loot, Questbelohnung mit Anzahl, fremder Loot, Qualität, aus, höchstens 6, Ablauf, Beispiel).

**Nachtrag 2026-11-08 (Nutzer: "die Items und Gold, was ich bekomme, in der Qualitätsfarbe und die Schriftgröße einstellen"):**
- Die Farbe eines Items ist die Farbe seiner Qualität aus dem Client (`ITEM_QUALITY_COLORS`). Kennt der Client die Qualität nicht, gilt die Farbe des Links, auch in Forevers benannter Form `|cnIQ2:`. Diese Form las 2.64.0 nicht, darum standen die Namen weiß.
- Gold: Wächst die Geldbörse (`PLAYER_MONEY` gegen den letzten Stand, der erste Stand nach dem Einloggen wird nur gemerkt), steht "+1g 2s 3c" da. Die Zahlen stehen in der Farbe ihres Metalls, dazu die Münzsymbole des Clients. Abschaltbar mit `ui.lootToastMoney` (an). Ausgeben zeigt nichts.
- Schriftgröße: `ui.lootToastSize` (10 bis 32, Standard 16). Symbol und Zeilenhöhe wachsen mit, auch für gerade gezeigte Zeilen.

**Nachtrag 2026-11-08 (Nutzer: "nur wenn ich es von Quests oder Mobs bekomme oder loote"):** Die Anzeige zeigt nur noch Beute und Questbelohnungen:
- Items: "Du erhaltet Beute" immer; "Ihr erhaltet Gegenstand" (in die Taschen gelegt, so kommen Questbelohnungen) nur, solange kein Händler-, Handels-, Post-, Bank-, Gildenbank- oder Auktionshausfenster offen ist. Dort sind es Käufe und Übergaben.
- Gold: nur die Loot-Zeile `CHAT_MSG_MONEY` (auch der Anteil der Gruppe), gelesen mit den Wörtern des Clients (`GOLD_AMOUNT`, `SILVER_AMOUNT`, `COPPER_AMOUNT`), und das Gold einer Quest (`QUEST_TURNED_IN`). Verkauf, Post und Handel zeigen nichts. Das Wachsen der Geldbörse (`PLAYER_MONEY`) zählt nicht mehr.

**Nachtrag 2026-11-14 (Nutzer mit einem Bildschirmfoto von "+92" mit Kupfermünzen: "können wir das loot scrolling text standardmäßig auslassen"):** `toast.show` steht ab Werk auf aus. Wer die Anzeige nie umgestellt hat, sieht sie nach dem Update nicht mehr; wer sie eingeschaltet hatte, behält sie. Alle anderen Einstellungen der Item-Anzeige (D-89) bleiben, auch `toast.money` an: es wirkt erst, wenn die Anzeige an ist.

## D-80 Kein Extrafenster für Ausrüstung: die Ziele im Ausrüstungsplaner

**Datum:** 2026-11-08
**Entscheidung:** Das Fenster "Ausrüstungsziele" (`AmisiaGoalsFrame`, `UI/GoalsWindow.lua`, F-110 bis F-113, F-123, F-129)
entfällt; alles davon steht auf der Seite Ausrüstungsplaner (D-77) im Hauptfenster:
- **Liste und Fortschritt:** Reiter "Ziele" neben "Vorschläge" und "Wunschliste": "N/17 Ziele" über dem Balken aus 17 Teilen,
  die Filter Alle / Zu holen N / Tasche N / Ohne Verz. N (Tooltips mit den langen Namen), die Plätze nach Abschnitt (Rüstung,
  Schmuck, Waffen, je "N von M hast du") mit Ziel, Platz und Quelle, Zuwachs, Quellsymbol und Stern; ein Klick zeigt die
  Vorschläge des Platzes.
- **Leiste eines Platzes:** "Deine Wahl" als erste Zeile der Vorschläge (Wahl mit Quelle, rotes X, "Überholt: ...
  Übernehmen", "Passt nicht zum Waffenplan"); die Rangliste sind die Vorschläge; die Verzauberungen stehen im Menü des
  Quadrats neben dem Platz mit ihrem Zuwachs; "Dungeon-Drops nahe deiner Stufe" entfallen als eigener Block (Dungeon-Items
  tragen in den Vorschlägen das Dungeon-Symbol und "Dungeon - Boss"); das Feld "Item-Link oder ID" ist das Suchfeld (auch
  Shift-Klick auf einen Link).
- **Unter dem Modell:** "Ziele | Angelegt | Wunsch" (`settings.bis.planDoll`, bis 2.112.0 `planWorn`; "Wunsch" seit 2026-11-27: je Platz der erste Wunsch nach Priorität, dann der neueste, sonst das Angelegte; der Klick öffnet rechts die Wunschliste, nach Ort gruppiert (Raid/Dungeon, Beruf, Zone), der Ort mit den meisten offenen Wünschen zuerst, jeder Wunsch unter dem ersten seiner Orte, damit man sieht, wo sich ein Lauf lohnt) und die Wertung "Wertung N · +N" über ihrem Balken; der
  Tooltip nennt jetzt, "Bestes auf Stufe N" und die sechs größten Wertänderungen.
- **Kopf:** Waffenplan, Spielstil und "Warum?" stecken in "Optionen" (Menü und Tooltip), weil die Breite neben den drei Reitern
  und dem Suchfeld nicht reicht.
- **Katalog:** die Set-Marken der Leiste und die Suche (D-77); das Anprobieren am Modell entfällt (Strg+Klick öffnet die
  Anprobe des Spiels).
- **Wege:** `/amisia bis gross`, der Knopf der Seite Ausrüstung (jetzt "Ausrüstungsplaner"), die Slot-Karte ("Im
  Ausrüstungsplaner") öffnen die Seite; `ns.ShowGoalsFrame`, `ns.ToggleGoalsFrame` und das Fenster gibt es nicht mehr.
- **Leiste des Reiters Ausrüstung:** ohne Fensterzeilen. Die Ausrüstungstabelle (`AmisiaGearFrame`) bleibt ein Fenster (sie in
  eine Seite umzubauen wäre ein eigener Schritt: 820 × 640 mit eigener Spaltenansicht); sie öffnet über "Tabelle" auf der Seite
  Ausrüstung und `/amisia gear`, ihre Zeile in der Leiste fällt weg.
- **Gespeichert:** `settings.goalWindow` und `ui.goalScale` fallen weg (Schritt 3 von `Core/Migrate.lua`); neu
  `settings.bis.planFilter` und `planWorn` (seit 2026-11-27 `planDoll`, ein altes `planWorn` gilt als "worn").

**Grund:** Nutzer 2026-11-08 nach dem Öffnen des Fensters, mit dem Foto des Reiters Armory: "ich will kein extra Fenster, will
es so wie hier in dem 1 Fenster".

**Folge:** Der Talentrechner (D-76) und die Raid-Fenster bleiben Fenster. `UI/GearDoll.lua` ersetzt `UI/GoalsWindow.lua`
(nur Modell und Hilfen, kein Fenster); `T.GOALS` fällt weg, seine Farben und Slot-Bilder stehen in `T.PLANNER`.

**Durchgesetzt durch:** `tests/test_gear_planner.lua` (Reiter Ziele, Filter, Deine Wahl, Link im Suchfeld, Optionen, Wertung,
Angelegt, die Wege, keine Fensterzeilen, Umzug), `tests/test_goals_picks.lua`, `tests/test_goals_progress.lua`,
`tests/test_goals_summary.lua`, `tests/test_goals_catalog.lua`, `tests/test_gear_planner_nomodel.lua`, `tests/test_style.lua`,
`tests/test_main_sidebar.lua`.

## D-81 Eigene goldene Symbole für Reiter und Leiste

**Datum:** 2026-11-08
**Entscheidung:** Die Reiter und die Seiten (und Seitenfenster) der Leiste tragen Amisias eigene Symbole statt der Marken des Clients (D-70):
- Linienbilder von Lucide (lucide.dev, ISC, lucide-static 0.460.0), etwas dicker gezeichnet, mit einem Goldverlauf (oben hell, unten tief) über einem weichen dunklen Rand, 64 × 64 als echte TGA in `Amisia/Media/Icons/ui/<key>.tga`.
- Gezeichnet von `tools/make_ui_icons.py`; die SVGs liegen in `tools/art/lucide`, der Lizenzhinweis in `Amisia/Media/Icons/LICENSE.txt`.
- `T.NAV_ICONS` und `T.TAB_ICONS` nennen sie mit `own = true`; ein eigenes Bild wird nicht in den Dateien des Clients gesucht (`GetFileIDFromPath` kennt Addon-Dateien nicht).
- Zauber- und Itemsymbole bleiben verboten. Die Marken der Seiten (Klassen, Berufe, D-75) bleiben die Symbole des Spiels.

**Grund:** Nutzer 2026-11-08 mit einem Bild der grauen Brust-Platz-Marke im Reiter Ausrüstung: "kannst hier auch paar coole Icons erstellen".

**Folge:**
- Neue Texturen: Nach dem Release braucht es einen vollständigen Neustart des Clients.
- Eine neue Seite bekommt ihr Symbol mit einem Eintrag in `ICONS` von `tools/make_ui_icons.py` und in `T.NAV_ICONS`.

**Durchgesetzt durch:** `tests/test_style.lua` (jede Seite hat ein Symbol, keines aus `Interface\Icons`), `tests/test_main_sidebar.lua` (Symbole der Zeilen und Reiter).

**Nachtrag 2026-11-08 (Nutzer zum Planer: "die Rahmen der Items nicht so dick und abgerundet"):** Die Plätze am Modell und die Item-Symbole der Planer-Listen haben statt des 2 px breiten eckigen Rahmens einen dünnen abgerundeten Ring in der Farbe der Qualität (gold für den gewählten Platz, grün, wenn das Ziel angelegt ist). Das Symbol darunter hat runde Ecken. Beides ist Amisias eigene Zeichnung: `ui/slot_ring.tga` (weiß, im Addon eingefärbt) und `ui/slot_mask.tga` (die Maske des Clients mit dieser Form), von `tools/make_ui_icons.py`. Helfer `ns.GoalsKit.roundIcon`/`setRing`.

## D-82 Rezeptansicht der Berufe nach dem Foto

**Datum:** 2026-11-08
**Entscheidung:** Die Rezepte eines Berufs (F-151, F-153) nach dem Foto des Reiters Professions → Tailoring des Vorbilds, mit den Symbolen aus WoW:
- **Kopfzeile:** die Reiter "Alle Rezepte | Favoriten | Händlergunst | Herstellliste | Route" als Textreiter (D-67, kein roter Knopf). Der Berufswähler der Seite entfällt; die Leiste wählt den Beruf (D-78). Händlergunst bleibt die Ansicht von vorher, der Beruf steht dabei in `settings.professions.skill`.
- **Kopf:** das Berufssymbol des Clients (40 px) im runden Ring (D-81), "Schneiderei - Alle Rezepte" groß in Gold, darunter "Dein Skill: 115/150 · 413 Rezepte, 0 bekannt"; rechts die Legende "Kann ich" (gelber Punkt) und "Gilde" (grüner Punkt); solange das Berufsfenster nie gelesen wurde, der goldene Hinweis "Öffne einmal dein Schneiderei-Fenster, …".
- **Suche und Filter:** das Suchfeld und Amisias eigener Trichter (Lucide "filter", D-81); er öffnet die Filter Bekannt, Quelle, Lernbar und Gilde in einem kleinen Feld unter der Suche, ein Punkt zeigt, dass einer an ist. Ein eigener "!"-Knopf für Lernbar entfällt (Lernbar steht im Feld).
- **Liste** (318 breit, Zeilen 34): je Rezept ein dunkler Rahmen (gold, wenn gewählt), links ein Balken in der Farbe der Schwierigkeit, das Symbol des hergestellten Items aus dem Client (sonst das des Zaubers) im runden Ring seiner Qualität, der Name, das Quellwort (Lehrer, Gunst, Händler, Quest, Drop) oder die Upgrade-Marke, der gelbe Punkt "kann ich", der grüne Punkt, wenn jemand anderes aus der Gilde es kann, rechts der nötige Skill.
- **Detail:** Symbol, Name, Stern (Favorit, je Charakter), eine leise Zeile (Beruf, grün "In der Gilde bekannt"); die Kästen "Details" (Farbstufen, eigener Rang, bekannt, "Gelernt bei", Rezeptitem, Handwerksauftrag; Anzahl mit "+ Liste" und "Wegpunkt"), "Reagenzien" (Symbol, Name, hast/brauchst aus Taschen und Bank, grün, wenn genug) und "Gildenmitglieder, die es können" (grün getönt; "Offline zeigen", sonst nur die Zahl der Offline; "Fragen").
- **Favoriten:** die gemerkten Rezepte aller Berufe, gleiche Liste und gleiches Detail. **Herstellliste:** die gemerkten Herstellungen (Anzahl, Entfernen, Klick öffnet das Rezept) und daneben alle Reagenzien zusammen (hast/brauchst, nächster Händler mit Preis oder die Quelle wie in der Route). Beides je Charakter in `AmisiaDB.prof.lists` (höchstens 500 Favoriten, 50 Einträge).
- **Kein "Herstellen":** Herstellen aus einem Addon braucht das Berufsfenster und einen Tastendruck des Spielers (geschützte Funktion). Auch "Im Berufsfenster" (das eigene Fenster öffnen) fehlt: ob der Client das einem Addon außerhalb des Kampfes erlaubt, ist hier nicht prüfbar; ein Fehlversuch hinterließe "Aktion blockiert".
- Lager und Händlergunst behalten das Textdetail von vorher (bis zum Nachtrag unten).

**Grund:** Nutzer 2026-11-08 mit dem Foto des Rezeptreiters: "Berufe genau so, auch mit den Icons aus WoW".

**Folge:**
- Neue Texturen `ui/prof_filter.tga` und `ui/prof_star.tga`: nach dem Release einmal den Client ganz neu starten.
- Ob `Interface\COMMON\Indicator-Yellow`/`-Green` in Forever da sind, ist im Spiel zu prüfen; ohne bleiben die Punkte leer.

**Durchgesetzt durch:** `tests/test_professions_page.lua` (Reiter, Kopf, Trichter, Zeilen, Detail, Stern, Favoriten, Herstellliste), `tests/test_crafters_page.lua` (Gildenkasten, Offline zeigen, grüner Punkt), `tests/prof_filters_body.lua`, die Layoutregeln (Zustände `professions-fav`, `professions-queue`).

**Nachtrag 2026-11-08:** Auch Lager und Händlergunst zeigen ihr Rezept in den Kästen; das Textdetail entfällt (Nutzer mit einem zweiten Foto: "alle Berufe so"). Ein Lagerobjekt hat oben in "Details" seine Zeilen (Beruf und Rang, Plätze, was es ersetzt, die Beschreibung des Clients), darunter die seines Rezepts; Stern, "+ Liste", Reagenzien und Gildenkasten nur, wenn die Daten sein Rezept kennen.

## D-83 Flugmeister, Zeppeline und Schiffe nicht mehr auf der Weltkarte

**Datum:** 2026-11-08
**Entscheidung:** Die Pins der Flugmeister (`map.flights`) und der Zeppeline und Schiffe (`map.transports`, F-105) sind standardmäßig aus. Schritt 4 von `Core/Migrate.lua` nimmt eine gespeicherte Wahl einmal weg, damit der neue Standard auch für bestehende Charaktere gilt. Die Eingänge der Dungeons und Raids bleiben an. Wer die anderen Pins will, schaltet sie unter Einstellungen, Karte und Wegpunkt wieder ein.

**Grund:** Nutzer 2026-11-08: "mach die Zeppeline, Schiffe und Flugpunkt-Icons weg".

**Folge:** Die Daten (Flugmeister, Anleger) und die Bilder `place_*.tga` bleiben im Addon, damit das Einschalten weiter geht.

**Durchgesetzt durch:** `tests/test_map_places.lua` (Standard aus, Schritt 4), `tests/test_map_layer_safe.lua`.

## D-84 Das Hauptfenster im Fensterrahmen des Spiels

**Datum:** 2026-11-08
**Entscheidung:** Das Hauptfenster trägt wieder den Rahmen der Fenster des Clients (Forever und Era): den Rand von `ButtonFrameTemplateNoPortrait` (mit der Ecke für zwei Knöpfe, wo der Client sie hat), die Titelleiste mit "Amisia", das rote X des Clients und links daneben dessen roten Knopf zum Minimieren (D-71). Der eigene Goldrand und die eckigen Knöpfe für Schließen und Minimieren (D-73) entfallen. Im Kopf bleibt der Feedback-Knopf.
- Innen liegt der dunkle Grund des Hubs unter der Titelleiste (`T.MAIN.FRAME_TOP` 22, `FRAME_X` 3, `FRAME_BOTTOM` 3). Kopf, Reiter, Leiste, Seite und Fußzeile rücken darum 22 px tiefer.
- Das Fenster ist 806 × 667 (ziehbar 667 bis 967 hoch). Die Seite bleibt 602 × 478.
- Ohne die Vorlage (ältere Clients) gilt das flache Fenster von `W.Window` mit seinem eigenen X.

**Grund:** Nutzer 2026-11-08 mit einem Bild des Hubs: "kannst du den Schließen-Knopf und den Rahmen der UI wie Standard-WoW-Forever/Era-Rahmen machen".

**Folge:** D-73 (eigener Rahmen) gilt für den Rahmen nicht mehr; Kopf mit Bild, Reiter, Leiste und Fußzeile bleiben.

**Durchgesetzt durch:** `tests/test_style.lua` (Rahmen, Titel, X, Lagen), `tests/test_main_size.lua` (Minimieren), `tests/test_mainframe.lua` (Maße).

## D-85 Übersicht der Dungeons und Raids: Bosse mit Porträt links, Beute mit Symbolen rechts

**Datum:** 2026-11-08
**Entscheidung:** Der Teil Übersicht der Detailseiten von Dungeons und Raids (F-154) hat zwei Spalten statt der aufklappbaren Liste von D-69 (Schritt 4). Maße in `T.DBOSS`.
- **Links die Bosse** (`LIST_W` 212 mit Leiste, Zeilen 44 hoch) in der Reihenfolge des Spiels: ein rundes Porträt (36 px) aus einer schwarzen Scheibe (`W.DISC`), dem Modell des Bosses (`PlayerModel:SetCreature(npc)`, Porträt-Zoom 0,9) und dem Goldring `ui/boss_ring.tga` darüber (eigene Textur, `tools/make_ui_icons.py`; ein Modell lässt sich nicht maskieren, darum ein Ring auf einem Rahmen über dem Modell). Ohne NPC oder Modell: der Totenkopf des Clients (`UI-TargetingFrame-Skull`). Daneben "n. Name" und grau "4 Items · 1 Upgrade" ("keine Beute bekannt"; ein nur aus Aufzeichnungen bekannter NPC seine Kills). Ein getöteter Boss: Haken, grauer Name, Porträt halb durchsichtig.
- **Ein Klick** wählt den Boss, Rechtsklick ist das Menü "Als getötet markieren" (D-72), die Maus zeigt ihn im Bild. Gewählt ist je Seite und Instanz der zuletzt geklickte, beim ersten Zeigen der erste mit einem Upgrade, sonst der erste mit Beute, sonst der erste; nur im Speicher, gehalten über Refresh und Fensterhöhe.
- **Rechts der gewählte Boss:** ein Kopf (52 hoch, dunkler Grund, Goldrand) mit Porträt (44 px), Name groß in Gold und "Boss n von m · je Lauf +X · getötet"; darunter seine Beute (Zeilen 36 hoch): das Symbol des Items (28 px) im runden Rahmen seiner Qualität wie im Ausrüstungsplaner (D-81 Nachtrag), der Name (mit dem Haken, wenn man es hat), grau Slot und farbig der Zuwachs, die Dropchance und der Stern der Wunschliste (Klick: auf die Liste oder herunter). Klicks und Menü wie die Itemzeilen. Ohne Beute: "Für diesen Boss kennt Amisia keine Beute."
- Beide Listen reichen bis zum Ende der Seite (`W.FillTo`) und wachsen mit dem Fenster.
- Quests und Wunschliste bleiben Listen; die Bosse dort sind Überschriften ohne Plus und Minus. "Alle aufklappen"/"Alle zuklappen" entfallen.

**Grund:** Nutzer 2026-11-08 mit einem Bildschirmfoto der Bosse und Beute eines anderen Addons: "die inis sollen auch da die bosse mit ihren icons anzeigen und die items die sie dropen auch mit den icons".

**Folge:**
- Neue Textur `ui/boss_ring.tga`: nach dem Release WoW ganz neu starten.
- Ob Forever für jeden Boss ein Modell zeigt (`SetCreature` braucht den NPC im Cache des Clients), ist im Spiel zu prüfen; sonst bleibt der Totenkopf. Eine Stufe der Bosse kennt Amisia nicht, darum steht sie nicht da.

**Durchgesetzt durch:** `tests/test_boss_view.lua` (Reihenfolge, Vorgabe, Porträt, Modell, Beute, Stern, Klicks, Lage, je Dungeon, Teile, leer, Raids), `tests/test_dungeons_page.lua`, `tests/test_journal_parts.lua`, die Layoutregeln (Aufnahmen `dungeons-bosses`, `dungeons-bosses-last`).

## D-86 Berufslehrer lesen: echte Lernstufen aus dem Spiel, für immer im Archiv auf dem N100

**Datum:** 2026-11-08
**Entscheidung:** Spec `docs/specs/2026-11-08-lehrer-lesen.md` (F-155). Öffnet der Spieler einen Lehrer (Beruf oder Klasse), liest Amisia still jedes Angebot, das ein Rezept der Berufsdaten ist (über das hergestellte Item, sonst einen eindeutigen Zaubernamen): nötige Fertigkeit, Preis, Stufe, den Lehrer mit Name und Ort (`AmisiaDB.trainers`). Dafür stellt es die Filter des Lehrerfensters (verfügbar, nicht verfügbar, gelernt) kurz an und sofort zurück. Nicht im Kampf; nichts wird gelernt, gekauft oder gesendet.
- Die Seite nutzt eine Lesung sofort (Lernstufe, "(vom Lehrer)", der Lehrer als Quelle mit Wegpunkt, die Lernkosten der Route). Eine geschätzte Lernstufe trägt "?", der Kopf nennt ihre Zahl.
- `build.py data` übernimmt die Lesungen in `tools/trainer_archive.json` (neuere Lesung eines Lehrers ersetzt die ältere) und von dort in die Berufsdaten (`N<npc>`, `learn`, `L`, `TD`). Das Addon löscht eine Lesung, sobald die Daten sie halten (`TD`), erst wenn die Berufsdaten ohnehin geladen sind (D-28).

**Grund:** Nutzer 2026-11-08: "hol dir so viel infos und datensätze wie möglich, damit es so genau wie möglich ist"; die Lernstufe der Lehrer-Rezepte und die Quelle von 84 Rezepten (Verhütten, Gifte, Kochen) stehen in keiner erlaubten Quelle (D-03), nur im Lehrerfenster. Spec freigegeben mit "Passt, bauen" (alle drei Fragen: ja).

**Folge:** `tools/trainer_archive.json` committen und pushen (die einzige Kopie, wie das Scan-Archiv, D-34). Ob Forever die Filterfunktionen des Lehrerfensters hat und die Angebote gleich beim Öffnen kennt, ist im Spiel zu prüfen (ohne Filterfunktionen liest Amisia nur die sichtbaren).

**Durchgesetzt durch:** `tests/test_prof_trainers.lua` (Lesen, Filter zurück, Zuordnung, Prüfung beim Laden, Lernstufe, Quelle, Kürzen, Kampf, Befehl), `tools/tests/test_build_professions.py` (Prüfung wie im Addon, Archiv, `N`, `L`, `TD`).

**Nachtrag 2026-11-20 (Rezepte, die eine Quest selbst lehrt; Phantom-Rezeptitems):** Eine Datenprüfung fand Rezepte, die eine
Quest direkt lehrt, ohne diese Quelle (Orkische Kriegsgamaschen, Zauber 9957: "Quelle unbekannt", "Rezept: Item 7994", Lernstufe 1).
- `tools/att_data.py` liest je Quest die Rezepte, die sie selbst lehrt (`recipe(spell)` oder `r(spell)` in ihren Gruppen), und ihr
  `learnedAt` (`quests[id]['recipes']`, `['learnedAt']`).
- `build_professions.py` gibt einem solchen Rezept die Quelle `Q<quest>` in `R` (höchstens 12, nach Quest-ID; Camping 101 hat eine
  je Startgebiet). Hat das Rezept sonst nur die Lernstufe 1 als Rückfall (kein Rezeptitem mit Rang, kein gelesener Lehrer, nicht
  mit dem Beruf gelernt), ist seine Lernstufe das kleinste `learnedAt` dieser Quests. `Q` hält jetzt
  `"name|level|faction|giver|point"` (der Questgeber in `N` mit Ort); dieselbe Form gilt für die Quests der Rezeptitems (`I`) und
  der Reagenzien (`RS`). `build_gear.py` nimmt für die Herstellungsquelle (`C`, Fertigkeit) dieselbe Lernstufe (7929: 210).
- **Phantom-Rezeptitems:** Ein Rezeptitem, das der Client in `ItemXItemEffect` mit einem Rezept verbindet, das aber kein
  `ItemSparse` eines Builds auf der Platte (`~/addons/_wago`, `~/addons/_cache/wago`) und nicht AllTheThings' `ItemDB` kennt, gibt es
  nicht; seine Verbindung fällt weg (310 solcher Verbindungen, im Stand 1.60.1.70959 183 Einträge weniger in `I`, alle ohne Quelle).
  Ausnahme: Hätte das Rezept dann gar keine Quelle in einem Beruf ohne Lehrerliste (Kochen, Gifte, Verhütten), bleibt die Verbindung,
  sonst hielte das Addon es für ein Lehrer-Rezept (Säuberungseintopf, Kritterkeks, Obsidiandurchtränkter Thoriumbarren).
- Das Addon zeigt eine solche Quest in "Gelernt bei" wie andere Quests: Name in der Sprache des Clients (Client, Quest-Scan, sonst
  Englisch), Stufe, Fraktion, Questgeber mit Ort und Wegpunkt; nur die Quests der eigenen Fraktion (und beider), die anderen nur,
  wenn keine bleibt; höchstens drei Zeilen. Der Filter "Quest" findet sie; die Route plant sie nicht.

**Grund:** Auftrag 2026-11-20 nach der Datenprüfung (Orcish War Leggings: Quest 2756 "The Old Ways", Aturk the Anvil, `learnedAt`
210, Horde).

**Durchgesetzt durch:** `tools/tests/test_att_data.py` (Rezepte und `learnedAt` einer Quest), `tools/tests/test_build_professions.py`
(`Q<quest>`, Lernstufe aus `learnedAt` nur beim Rückfall, Phantom weg, Phantom behalten ohne Lehrerliste, `Q`-Form),
`tools/tests/test_build_gear.py` (Fertigkeit aus `learnedAt`), `tests/test_professions_quest.lua` (Quelle, Rang 210, Name, Fraktion,
Questgeber, Wegpunkt, Filter).

## D-87 Offiziersansicht nur für Offiziere der Gilde und den Autor

**Datum:** 2026-11-08
**Entscheidung:** Die Offiziersansicht (F-156) bekommt nur, wer sie haben darf (`ns.MayOfficerView`): ein Offiziersrang der Gilde nach der Rangregel der Rechte (`ns.SelfIsOfficer`: Rangrechte, Einstellung "Offiziersränge" oder Rückfall), wem der Client Offiziersnotizen erlaubt (`CanEditOfficerNote`, wie bisher "Automatisch"), und der Charakter des Autors Vulo Vultrox (`ns.Feedback.IsAuthor`, unabhängig vom Rang). Alle anderen haben nur die Raider-Ansicht.
- Ein gespeichertes `ui.view = "officer"` zählt bei ihnen nicht mehr; für Erlaubte gilt "officer" wie "auto".
- Der Umschalter im Menü der Statuszeile und die Einstellung "Ansicht" (Oberfläche) erscheinen nur bei Erlaubten; `/amisia ansicht offizier` antwortet sonst "Die Offiziersansicht haben nur Offiziere der Gilde." Die Raider-Ansicht kann jeder wählen, Offiziere wechseln wie bisher hin und zurück.
- Vor dem ersten Lesen der Gildenliste gilt die Raider-Ansicht; ändert sich der eigene Rang beim Neuaufbau der Liste, zeichnet sich das Fenster neu (kein /reload).

**Grund:** Nutzer 2026-11-08: "alle in der gilde die den rang Offizier oder höher und ich Vulo Vultrox die offiansicht haben alle anderen nur die raideransicht". Bisher konnte jeder die Offiziersansicht per Klick erzwingen.

**Folge:** Die Rechte prüft Amisia weiter am Rang des Absenders (D-41); die Sperre ist nur die Oberfläche, ein veränderter Client bekommt weiterhin DENIED. Annahme (nicht gefragt): das Offiziersnotiz-Recht des Clients zählt wie ein Offiziersrang, weil es sofort bekannt ist und bisher "Automatisch" bestimmte.

**Durchgesetzt durch:** `tests/test_officer_view.lua` (Raider, gespeichertes "officer", Umschalter, Befehl, Einstellung, Seite, Rang später gelesen, Raider-Ansicht hin und zurück, Rang verloren, Notizrecht, Autor ohne Gilde, anderer Vulo), `tests/test_registry.lua`, `tests/test_setup.lua`, `tests/test_trust.lua`, `tests/test_sync_ops.lua` (ein veränderter Client bekommt DENIED).

## D-88 Das Quellensymbol im Ausrüstungsplaner öffnet den Boss oder das Rezept

**Datum:** 2026-11-08
**Entscheidung:** Ein Klick auf das Quellensymbol einer Zeile im Ausrüstungsplaner (F-157) öffnet die Quelle des Items:
- **Dungeon oder Raid** (Quelle D/X): die Seite Dungeons bzw. Raids mit dieser Instanz, Teil Übersicht (F-154), gewählt ist der Boss, der das Item fallen lässt; seine Beutezeile ist markiert (Auswahlbalken) und in Sicht gerollt. Die Markierung endet, sobald ein anderer Boss oder eine andere Instanz gewählt wird. Den Schlüssel findet `D.SourceKey` (die eine Instanz, sonst der Name der Quelle). Lässt kein Boss der Seite das Item fallen, öffnet sich die Instanz mit ihrem üblichen Boss.
- **Hergestellt** (Quelle C, das Berufssymbol): die Seite Berufe beim Rezept, das das Item herstellt (`Pr.RecipeForItem`, `ns.ShowRecipe`: Filter aus, Rezept gewählt).
- Die anderen Quellen (Quest, Händler, Weltdrop, Auktionshaus) bleiben ohne Klick; ihr Symbol zeigt den Tooltip der Zeile.
- Der Tooltip des Symbols nennt die Quelle und "Klick: <Ort> öffnen, beim Boss mit diesem Item." bzw. "Klick: das Rezept unter Berufe öffnen."

**Grund:** Nutzer 2026-11-08 mit einem Bildschirmfoto eines anderen Addons: "wenn man auf das instanz oder berufe symbol klick ... direkt in das fenster für das item kommt also ins berufe oder ini fenster mit boss usw".

**Folge:** `ns.ShowRaid` nimmt einen Teil an (`part`). Annahme (nicht gefragt): Quest-Symbole öffnen nichts, weil der Nutzer nur Instanz und Beruf nannte.

**Durchgesetzt durch:** `tests/test_source_jump.lua` (Schlüssel, Boss gewählt, Zeile markiert, Refresh, anderer Boss, anderer Dungeon, unbekanntes Item, Raid, Rezept), `tests/test_gear_planner.lua` (Tooltip und Klick des Symbols).

## D-89 Item-Anzeige: eigener Abschnitt, verschiebbar, Schrift und Ablauf einstellbar

**Datum:** 2026-11-09
**Entscheidung:** Die Anzeige erhaltener Items und Gold (D-79, F-158) hat einen eigenen Einstellungsabschnitt "Item-Anzeige" (`toast`, Reiter Allgemein, vor Oberfläche). Schritt 5 von `Core/Migrate.lua` zieht die vier alten Einstellungen `ui.lootToast*` dorthin um.
- **Verschieben:** "Anzeige verschieben" zeigt die Anzeige mit dunklem Grund, Goldrand, Hinweis und "Fertig" und mit Beispielzeilen, die stehen bleiben. Man zieht sie mit der Maus; der Platz steht in `settings.toast.point`. "Fertig" macht sie wieder fest. "Position zurücksetzen" und "Fensterposition zurücksetzen" (Oberfläche) stellen sie zurück.
- **Schrift:** Schriftart (Standard = die große Schrift des Spiels, Friz Quadrata, Arial Narrow, Skurri, Morpheus: die Schriften des Clients), Größe (wie bisher), Umriss (Standard, keiner, dünn, dick), Schatten.
- **Aussehen:** Symbol an/aus, Ausrichtung (links, Mitte, rechts), Deckkraft (20 bis 100 %).
- **Ablauf:** Anzeigedauer (1 bis 10 s, Standard 3), Bewegung (steigt, sinkt, steht), neue Zeilen unten oder oben, Zeilen gleichzeitig (1 bis 12, Standard 6).
- Was sich auf das Aussehen auswirkt, gilt sofort, auch für gerade gezeigte Zeilen.

**Grund:** Nutzer 2026-11-09: "wo finde ich die einstellungen zu den loot scrolling sachen" und dann "ja ich möchte es verschieben und auch die schriftart usw und große und was es noch so alles zum einstellen gibt".

**Folge:** Annahme (nicht gefragt): nur die Schriften des Clients, keine aus anderen Addons; die Vorgaben bleiben wie bisher, sodass ohne Änderung alles aussieht wie vorher.

**Durchgesetzt durch:** `tests/test_loot_toast.lua` (Abschnitt, Schrift, Umriss, Schatten, Symbol, Deckkraft, Zeilen, Dauer, Bewegung, Reihenfolge, Ausrichtung, Verschieben, Fertig, zurücksetzen), `tests/test_migrate.lua` (Schritt 5).

## D-90 Berufe: woher ein Reagenz kommt, und was deine Twinks davon haben

**Datum:** 2026-11-09
**Entscheidung:** Zwei Erweiterungen der Seite Berufe (F-159, F-160), beide nur lokal, ohne Nachricht und ohne neuen Schlüssel:
- **Woher? (F-160):** Ein Klick auf ein Reagenz (Rezeptdetails, Herstellliste, Einkaufsliste der Route) öffnet das Menü "Woher kommt <Item>?". Darin stehen bis zu 3 Händler, die nächsten zuerst, mit Ort und Preis; bis zu 3 Rezepte, die es herstellen (die eigenen zuerst); bis zu 4 Sammelzonen (Kräuterkunde, Bergbau, Kürschnerei, Angeln; die eigene Zone zuerst); bis zu 3 Mobs, die nächsten zuerst; außerdem Zonendrops, Questbelohnungen, Weltdrop und Entzaubern. Ein Klick auf eine Zeile setzt bei Händlern und Mobs mit Ort den Wegpunkt (D-62: nur ein selbst gesehener Ort des Sammlers), öffnet bei Zonen die Weltkarte (D-64) und bei Rezepten das Rezept. Zeilen ohne Ziel sind grau und tun nichts. Kennt nichts eine Quelle: "Quelle unbekannt: Auktionshaus, Handel oder ein Drop".
- **Daten:** `PROFESSIONS.RS` aus AllTheThings (MIT), nie aus dem Netz (D-03). Neu gelesen wird der Sammelteil von `crafted items`: die Zonen eines Items, seiner Vorkommen und des Knotens, unter dem es liegt. Dazu kommen Drops, Zonendrops, Weltdrops und Quests wie bei den Rezept-Items. Mit `appendAllGroups` gehen die Sammelknoten nicht mehr verloren. Die Händler bleiben `V`, die Hersteller `R`.
- **Twinks (F-159):** `prof.bags` zählt jetzt alle Reagenzien der Daten, nicht nur die der eigenen Berufe, damit ein Twink mitzählt, was der Hauptcharakter verarbeitet. Fehlt die Liste, nimmt ein Charakter die längste Liste eines anderen eigenen Charakters. Bei Rezeptdetails und Herstellliste steht "hast / brauchst", mit "+Twinks", wenn es sonst nicht reicht. Die Farbe ist grün, wenn Taschen und Bank reichen, orange, wenn es mit den Twinks reicht, und sonst rot. Der Tooltip nennt die Twinks mit Anzahl und Bankanteil. Gezählt werden wie bisher nur Charaktere desselben Realms und derselben Fraktion.
- **Herstellbar:** Bei einem bekannten Rezept steht "(n)" hinter dem Namen in der Rezeptliste und in der Herstellliste, wenn die Taschen es n-mal hergeben (wie im Berufsfenster des Spiels). Der Kopf der Reagenzien zeigt "herstellbar: n" und "(m mit Bank)", wenn die Bank mehr hergibt.

**Grund:** Nutzer 2026-11-09 wählte aus dem Vergleich mit einem anderen Addon "3 + 4": Woher ein Reagenz kommt (mit Kartenpin) und Herstellliste mit Bank und Twinks plus "(n)".

**Folge:** Keine Spec nach `docs/specs/README` (kein Schlüssel, keine Nachricht, keine Seite; Daten aus einer bekannten Quelle). `W.Menu` nimmt eine Breite und Zeilen ohne Aktion (Kopf, grau). Annahme (nicht gefragt): ein Menü statt eines eigenen Kastens, damit es in Rezeptdetails und beiden Listen gleich aussieht. "(n)" zählt nur die Taschen, weil das Spiel nur aus den Taschen herstellt. Etwa 120 Reagenzien bleiben ohne Quelle (vor allem Raid-Drops wie Götzen und Kerne): AllTheThings nennt ihre Mobs nicht.

**Durchgesetzt durch:** `tests/test_prof_where.lua` (Quellen je Art, Reihenfolge, Herstellbar, Twinks, Menü, Wegpunkt, Kopf, "(n)", Orange), `tests/test_prof_route.lua` (alle Reagenzien gezählt, Einkaufsliste öffnet das Menü), `tools/tests/test_att_data.py` (Sammelteil, `appendAllGroups`), `tools/tests/test_build_professions.py` (`RS` gebaut und ausgeliefert).

## D-91 Raid-Aufstellung ohne Anmeldeliste: Vorlagen, aus dem Raid, Spielerliste, Leeren, Export

**Datum:** 2026-11-10
**Entscheidung:** Fünf Erweiterungen der Seite "Aufstellung" (F-161, Spec `docs/specs/2026-11-10-aufstellung-vorlagen.md`), alle nur lokal und nur für Offiziere wie bisher (D-41), ohne neue Nachricht und ohne neue Einstellung:
- **Vorlagen:** `AmisiaDB.lineup.sets`, höchstens 12, je höchstens 80 Namen. Eine Vorlage merkt sich, wer in welcher Gruppe oder auf Ersatz steht, mit Rolle, Klasse und Festhalten, aber nichts vom Abend (kein Status, keine Quelle, keine Notiz, keine Abgemeldeten). Die Ansicht "Vorlagen" (Knopf in der Kopfzeile) lädt, speichert unter einem Namen (derselbe Name ersetzt) und löscht mit Nachfrage.
- **Laden und "Aus dem Raid"** gehen denselben Weg: Wer genannt ist, bekommt den Platz; wer in der Liste fehlt, kommt dazu; wer in der Nacht steht, aber nicht genannt ist, verliert seine Gruppe (Ersatz bleibt Ersatz). Anmeldestatus, Quellen und Notizen der Nacht bleiben. Ein Abgemeldeter bleibt beim Laden einer Vorlage draußen, außer die Vorlage hält ihn fest. "Aus dem Raid" setzt jeden Raider in seine Gruppe, auch Gäste und Abgemeldete (die sind ja da; sie werden festgehalten), und die Raidgröße wächst bis zur höchsten Gruppe. Hat die Nacht schon Gruppen, fragt Amisia vorher.
- **Spielerliste:** Im Planer schaltet "Spieler" die beiden Listen unter den Gruppen gegen ein Raster der Spieler aus Raid oder Gilde um (nur online, Klasse, Suche). Ein Klick wählt einen Namen, der nächste Klick auf einen Platz setzt ihn; erst dann kommt er in die Liste. Der Planer geht auch in einer Nacht ohne Liste auf, dann mit der Spielerliste. Von Hand geht ein Gast weiter nur mit "Gäste einladen" in eine Gruppe.
- **Leeren:** "Mehr" > "Gruppen leeren" nimmt alle aus Gruppen und Ersatz, mit Nachfrage; die Liste bleibt.
  Nachtrag 2026-11-29 (Nutzer nach einer falsch eingefügten Liste: "können wir hier alle markieren und dann entfernen"):
  "Mehr" > "Liste leeren" nimmt mit Nachfrage alle Namen der Nacht und die gemerkten Entfernten (`gone`) weg;
  Anmeldungen aus Kalender und Amisia kommen beim nächsten Abgleich wieder (`ns.LineupEmpty`).
- **Export:** "Mehr" > "Als Text exportieren" zeigt die Nacht als Block `#AMISIA-RAID`; die Zeile `S` hat ein fünftes Feld, die Gruppe. "Einfügen" liest die Gruppen wieder; mehr als fünf in einer Gruppe oder eine Gruppe über der Raidgröße werden nicht eingeteilt. Blöcke ohne das Feld gelten weiter.
- Nichts davon lädt ein oder verschiebt jemanden im Spiel: das tun weiter nur "Alle einladen" und "Gruppen sortieren" (D-47).

**Grund:** Nutzer 2026-11-10 mit Bildschirmfotos der Raidverwaltung eines anderen Addons: "können wir das Raid Managment wie bei ... bei uns auch machen". Der Vergleich ergab fünf fehlende Punkte; auf "Soll ich die fünf fehlenden Punkte bauen?" kam "Ja, alle fünf".

**Folge:** Annahmen (nicht gefragt): die Vorlagen als eigene Ansicht statt eines Menüs; die Spielerliste unten im Planer statt rechts daneben, weil die Seite 602 breit ist; "Leeren" leert die Gruppen, nicht die Liste; der Export ist Text zum Kopieren, keine Addon-Nachricht; nur die Funktionen des Vorbilds, nicht sein Aussehen. Offen und nicht gebaut: Rollen (Haupttanks, Assistenten nach Namensliste, Plündermeister mit Schwelle) und Einladen nach Gildenrang, eigene Stichwörter, Einladungen annehmen (Spec, "Offene Fragen").

**Durchgesetzt durch:** `tests/test_lineup_sets.lua` (von Hand, Vorlagen mit Grenze und Aufräumen beim Laden, Leeren, Block mit Gruppen hin und zurück, zu volle Gruppe, aus dem Raid mit Gast und Abgemeldetem, die Seite: Planer ohne Liste, Raster mit Filtern, Klick und Platz, Tausch, Ansicht "Vorlagen", Menü "Mehr", Nachfragen), `tests/ui_scene.lua` (`lineup-players`, `lineup-sets`, `lineup-export`).

## D-92 Der Charakter des Autors öffnet die Offiziersseiten auch ohne Rang

**Datum:** 2026-11-10
**Entscheidung:** Die beiden Seiten, die Amisia auf dem eigenen Client nur mit Offiziersrang zeigt, gehen für den Charakter des Autors Vulo Vultrox (`ns.Feedback.IsAuthor`) auch ohne Rang und ohne Gilde auf: "Aufstellung" mit ihrem Einstellungsabschnitt (`ns.LineupAllowed`) und "Raid-Check" (`ns.RaidCheckAllowed`). Beide fragen `ns.SelfMayOfficer` (Offiziersrang oder Autor). Die Offiziersansicht selbst hatte er schon (D-87).
- Nachtrag 2026-11-14 ("gib mir Vulo Vultrox immer auch alle Offi rechte"): `ns.SelfMayOfficer` gilt auch beim
  Schreiben der Raid-Notiz und ihrer Vorlagen außerhalb eines Raids (D-126), bei den Lootregeln unter eigenem Master Loot
  (`whyNot` in `Raid/LootRules.lua`, alles auf dem eigenen Client) und bei der Zahl in den Vergaben (der Autor folgt
  nicht der Zahl des Halters, `keeperPlus` in `Raid/Awards.lua`). Senden der Raid-Notiz bleibt beim Rang: Empfänger
  prüfen den Absender (Offizier, Raidleiter oder Assistent).
- Das gilt nur für die Oberfläche des eigenen Clients. Was ein anderer Client von einem Absender annimmt (Abgleich, Vergaben, Punkte, Lootregeln, Raid-Check-Fragen, Bankbedarf), entscheidet dort weiter der Rang des Absenders in der Gilde (D-18, D-41). Der Autor ohne Offiziersrang bekommt also weiter DENIED, und Raider antworten nicht auf sein "Prüfen".
- Kein fester Name bekommt Rechte auf fremden Clients: das Addon ist öffentlich, und ein gleichnamiger Charakter in einer anderen Gilde oder auf einem anderen Realm hätte sie sonst auch.

**Grund:** Nutzer 2026-11-10: "Vulo Vultrox soll alle rechte haben", nachdem er die neue Seite Aufstellung mit diesem Charakter nicht fand.

**Folge:** Ändert D-41 und D-87 für diesen einen Charakter. Annahme (nicht gefragt): "alle Rechte" heißt hier die eigenen Seiten; Rechte bei anderen Spielern bekommt der Charakter wie jeder über einen Offiziersrang der Gilde. Dem Nutzer als Frage gestellt.

**Durchgesetzt durch:** `tests/test_officer_view.lua` (Autor ohne Gilde: beide Seiten da, in der Raider-Ansicht weg, ein anderer Vulo bekommt nichts), `tests/test_sync_ops.lua` (ein Absender ohne Rang bekommt DENIED).

## D-93 Einladen: Gilde bis zu einem Rang, eigene Stichwörter, Einladungen von Gilde und Freunden annehmen

**Datum:** 2026-11-10
**Entscheidung:** Drei Erweiterungen des Einladens (F-163, Spec `docs/specs/2026-11-10-einladen-gilde.md`):
- **Gilde einladen:** In der Ansicht "Einladen" der Aufstellung (nur Offiziere, D-41) wählt ein Feld "bis <Rang>" einen Rang der Gilde (gemerkt als `lineup.inviteRank`, 1 bis 10, Standard 10 = alle Ränge), der Link "Gilde einladen" fragt mit der Zahl nach und lädt jedes Gildenmitglied dieses Rangs oder eines höheren ein, das online, nicht in der Gruppe, nicht man selbst ist und heute weniger als drei Einladungen hatte. Es läuft durch denselben Ablauf wie "Alle einladen" (D-47): eine Einladung alle 0,5 Sekunden, nach dem ersten Beitritt ein Raid, nie im Kampf, in der Sperre oder im Schlachtfeld, nur als Leiter oder Assistent, nur für heute Abend. Es geht auch in einer Nacht ohne Aufstellung; die Ansicht "Einladen" ist dann erreichbar und zeigt nur diese Einladungen. Wer so (oder auf Flüstern) eingeladen wird und nicht eingeteilt ist, steht mit Status und Versuchen in der Liste ("über Gilde einladen", "auf Flüstern"); im Raid steht er bei den Raidern ohne Liste mit "im Raid". Nichts davon wird gespeichert.
- **Eigene Stichwörter:** Die festen Wörter "inv"/"invite" des Einladens auf Flüstern werden die Einstellung `lineup.invWords` (Text, Standard "inv, invite"): höchstens 5 Wörter mit Komma, je 2 bis 12 Buchstaben oder Ziffern (nur ASCII), ohne Groß/klein, gespeichert klein; das Flüstern muss ganz eines der Wörter sein. Schalter `lineup.inv`, Gildenprüfung, Gäste und Drosseln bleiben wie in D-47. Für Textfelder gab es den Einstellungstyp `text` schon.
- **Einladungen annehmen:** Ein eigener Abschnitt "Gruppeneinladungen" (`invites`, Reiter Raid, für alle) mit `invites.accept` (Standard aus). An: auf `PARTY_INVITE_REQUEST` nimmt Amisia an (`AcceptGroup`), wenn der Absender laut Gildenliste in der eigenen Gilde ist (genau dieser Name, die Endung des eigenen Realms weg; ist die Liste noch nicht gelesen, wartet die Antwort darauf) oder auf der Freundesliste steht, schließt das Fenster des Spiels (`StaticPopup_Hide("PARTY_INVITE")`) und sagt eine Zeile im eigenen Chat. Niemand sonst; ein geheimer oder leerer Absender tut nichts.

**Grund:** Nutzer 2026-11-10 auf die Liste der neun Punkte aus dem Vergleich mit einem anderen Addon: "1,2,3,5,8,9"; Punkt 2 war "Einladen: Gilde bis zu einem Rang, eigene Stichwörter, Einladungen von Gilde und Freunden annehmen".

**Folge:** Annahmen (nicht gefragt): "bis Rang" heißt dieser Rang und alle höheren; Standard alle Ränge, damit die Nachfrage mit der Zahl die einzige Sicherung ist, die man sieht; Stichwörter nur ASCII; der Rang wird als Zahl gespeichert und auf der Seite mit dem Namen gezeigt; Freunde nur die Charakter-Freundesliste, keine Battle.net-Freunde; die Annahme braucht keine Gruppe und keinen Offizier. Nicht gebaut: ein eigener Schalter "in einen Raid umwandeln, wenn voll" (der Ablauf wandelt schon um), Einladen von Nicht-Gildenmitgliedern nach Rang, Änderungen daran, wer die Seite Aufstellung sieht.

**Durchgesetzt durch:** `tests/test_lineup_guild_invite.lua` (Rang, online, Gruppe, Nachfrage, Takt, Raid nach dem ersten Beitritt, drei Versuche, Kampf, Leitung, andere Nacht, Zeilen ohne Aufstellung und mit, Flüstern-Zeile), `tests/test_lineup_inv_whisper.lua` (eigene Stichwörter, abgelehnte Listen, kaputter gespeicherter Wert), `tests/test_group_accept.lua` (Gilde, Freund, Fremde, Vorname, anderer Realm, geheim, doppelt, in Gruppe, ohne Funktion, Liste noch nicht gelesen), `tests/ui_scene.lua` (`lineup-invite-guild`, `lineup-invite-empty`).

## D-94 Pull- und Pausen-Timer: Countdown des Spiels, eine Zeile im Chat, nur mit Führung

**Datum:** 2026-11-10
**Entscheidung:** Ein Pull- und ein Pausen-Timer (F-164, Spec `docs/specs/2026-11-10-pull-timer.md`), Modul `Raid/PullTimer.lua`:
- `/amisia pull [Sekunden | stop]` (3 bis 60, Standard `pull.seconds` = 10; `stop` oder 0 bricht ab) und `/amisia raidpause [Minuten | stop]` (en `break`; 1 bis 30, Standard `pull.minutes` = 5). `/amisia pause` allein pausiert weiter die Aufnahme; mit einer Zahl oder `stop` ist es die Pause.
- Wer: im Raid Leiter oder Assistent, in einer Gruppe der Leiter; allein läuft der Timer nur bei einem selbst (Chatzeile, Statuszeile). Ein Pull-Timer startet nie im Kampf; beginnt ein Kampf, endet er hier.
- Wie die Gruppe es sieht: hat der Client `C_PartyInfo.DoCountdown`, ruft Amisia ihn mit den Sekunden (0 bricht ab) und sagt nur "Pull in 10 Sekunden" (Schlachtzugswarnung wenn erlaubt, sonst Raid- oder Gruppenchat, über `ns.Say`); ohne ihn zählt der Chat zusätzlich 5 4 3 2 1 und "Pull!". Die Pause sagt "Pause: 5 Minuten (bis HH:MM)", eine Minute vor Ende "Pause: noch 1 Minute" (nur wenn sie länger war) und "Pause vorbei". Die Zeilen gehen in der Sprache des eigenen Clients.
- Die Chatsperre eines Bosskampfs (Forever) oder eine Zeile, die nicht hinausgeht, beendet den Timer still mit einer eigenen Zeile; er startet in der Sperre nicht.
- (Die Pause sehen seit D-271 alle Raider mit Amisia, 1 bis 60 Minuten.)
- Sichtbar: die Statuszeile unten links ("Pull in 7 s", "Pause: noch 4:50"), ihr Menü hat "Pull-Timer (10 s)" und "Pause (5 min)", solange einer läuft "... abbrechen"; ohne Führung grau mit dem Grund. Ein neuer Timer ersetzt den laufenden. Nichts wird gespeichert und nichts per Addon-Nachricht gesendet.

**Grund:** Nutzer 2026-11-10 auf die Liste der neun Punkte aus dem Vergleich mit einem anderen Addon: "1,2,3,5,8,9"; Punkt 3 war "Pull- und Pausen-Timer".

**Folge:** Annahmen (nicht gefragt): der Befehl der Pause heißt `raidpause`, weil `/amisia pause` seit langem die Aufnahme pausiert und ein umgedeuteter Befehl sonst 40 Spielern eine Pause ansagen könnte; `/amisia pause 5` geht trotzdem. Kein eigener Balken auf dem Bildschirm (der Countdown des Spiels zeigt die Zahlen); ob Forever `C_PartyInfo.DoCountdown` hat, sagt `/amisia selbsttest gruppe` ("Pull-Countdown, Einladung annehmen"). Eine Pause ist auch im Kampf erlaubt, nur der Pull nicht.

**Durchgesetzt durch:** `tests/test_pull_timer.lua` (allein, Raid mit und ohne Countdown des Spiels, Abbrechen, Grenzen, Assistent, Raider, Gruppe, Kampf, Kampfbeginn, Chatsperre vor und während, Pause mit ihren drei Zeilen, `/amisia pause 2`, Menü und Statuszeile), `tests/test_selftest_group.lua` (die drei Funktionen in der Gruppenprüfung).

## D-95 Raid-Rollen: Haupttanks, Assistenten und Plündermeister nach Namenslisten, nur hinzufügen

**Datum:** 2026-11-10
**Entscheidung:** Die Seite Aufstellung (nur Offiziere, D-41) bekommt die Ansicht "Rollen" (Link in der Kopfzeile wie "Vorlagen"; F-165, Spec `docs/specs/2026-11-10-raid-rollen.md`, Modul `Raid/LineupRoles.lua`):
- Drei Namenslisten mit Schalter, je höchstens 10 Namen, aufgeräumt wie die Namen der Aufstellung: "Haupttanks, in Reihenfolge" (Link "Aus dem Planer": die Tanks der gezeigten Nacht in einer Gruppe, nach Gruppe), "Assistenten", "Plündermeister" (der Erste der Liste im Raid) mit der Plündergrenze Selten, Rar oder Episch (Standard Episch). Gespeichert unter `AmisiaDB.lineup.roles` mit dem Schalter "Automatisch setzen, wenn jemand beitritt" (aus), geprüft in `ns.LineupLoaded`; keine Einstellung.
- "Rollen jetzt setzen" (`ns.LineupRolesSet`) nur als Raidleiter, im eigenen Raid (`ns.HomeRaid`), außerhalb von Kampf und Sperre: Assistenten über den Aufruf der automatischen Beförderung (`LineupSort`, `SO.Promote`), Haupttanks mit `SetPartyAssignment("MAINTANK", "raidN")` (schon einer laut `GetPartyAssignment` oder der Rolle in der Raidliste: übersprungen), Plündermeister mit `C_PartyInfo.SetLootMethod(Masterlooter, Name)`, sonst `SetLootMethod("master", Name)`, nur wenn er es noch nicht ist (die Methode als Zahl oder "master"), dann `SetLootThreshold`, wenn die Grenze abweicht. Nur hinzufügen: nichts wird herabgestuft, entfernt oder zurückgestellt. Eine Chatzeile je Lauf mit den Zählungen je Liste.
- Automatisch: 2 Sekunden nach einer Änderung der Gruppe (auch nach dem Kampf oder der Sperre) dasselbe für die neu Beigetretenen, einmal pro Name und Raid; eine Zeile nur, wenn es etwas gesetzt hat. Den Plündermeister gibt es dabei nur einem, der gerade beitritt (oder beim ersten Lauf in einem Raid).
- Verweigert der Client einen Aufruf, kommt kein Fehler, sondern `ADDON_ACTION_FORBIDDEN` oder `ADDON_ACTION_BLOCKED` mit dem Addon und der Funktion. Ein solches Ereignis für Amisia, das eine Funktion einer Liste nennt (oder ohne Namen während ihres Aufrufs bzw. bis 2 Sekunden nach dem Haupttank-Aufruf kommt), sperrt diese Liste bis zum /reload: einmal eine Zeile im Chat ("Haupttanks: Das Spiel lässt Addons das nicht setzen. Setze sie im Raidfenster von Hand."), grau in der Ansicht, kein weiterer Versuch.
- Alle benutzten Funktionen stehen in `GT.FUNCTIONS` der Gruppenprüfung ("Rollen: Haupttank, Plündermeister"); die Prüfung schlägt sie nur nach.
- Keine Nachricht an andere Clients, keine Raidsymbole, die Lootregeln (D-37, `Raid/LootRules.lua`) unverändert.

**Grund:** Nutzer 2026-11-10 auf die Liste der neun Punkte aus dem Vergleich mit einem anderen Addon: "1,2,3,5,8,9"; Punkt 1 war "Rollen im Raid setzen: Haupttanks in Reihenfolge, Assistenten nach Namensliste, Plündermeister mit Schwelle". Vorher gab es nur "Offiziere automatisch zum Assistenten".

**Folge:** Ob der Forever-Client Addons `SetPartyAssignment` und die Plündermethode setzen lässt, ist ungeprüft (Selbsttest im Raid nötig); der Weg über die Ereignisse sagt es dem Nutzer statt still zu scheitern. Annahmen (nicht gefragt): ein Link in der Kopfzeile statt eines vierten Reiters, weil die Zeile der Reiter in der Ansicht "Einladen" (mit "bis <Rang>" und "Gilde einladen", D-93) bei 602 Breite keinen Platz mehr hat; Listen als gespeicherter Schlüssel statt Einstellungen (die Ansicht ist der einzige Ort, sie zu bearbeiten); die Schalter der Listen anfangs an; "Aus dem Planer" nimmt die gezeigte Nacht; Haupttanks über die Raid-Einheit statt den Namen; die Reihenfolge der Haupttanks ist die Reihenfolge der Aufrufe, wie das Spiel sie anzeigt, bestimmt es selbst.

**Durchgesetzt durch:** `tests/test_lineup_roles.lua` (Listen beim Eintippen und Laden, wer darf, nur hinzufügen, erster Plündermeister im Raid, Grenze, Methode als Zahl und "master", fehlende Funktion, Verweigerung sofort und verspätet, fremdes Addon, Automatik einmal pro Name und Raid, im Kampf, aus, neuer Raid; die Ansicht mit Feldern, Schaltern, "Aus dem Planer", Gründen auf dem Knopf), `tests/test_selftest_group.lua` (die acht Funktionen nur nachgeschlagen), `tests/ui_scene.lua` (`lineup-roles`).

## D-96 Lauf-Zeiten: Uhr ab dem ersten Kampf, Ende beim letzten Boss, Bestzeit nur aus beendeten Läufen

**Datum:** 2026-11-10
**Entscheidung:** Ein Speedrun-Timer für Dungeons und Raids (F-166, Spec `docs/specs/2026-11-10-lauf-zeiten.md`), Module `Gear/RunTimes.lua` (Uhr, Daten) und `Gear/RunTimer.lua` (Fenster):
- Die Uhr startet mit dem ersten `PLAYER_REGEN_DISABLED` in der Instanz, solange der eigene Lauf von `Gear/Runs.lua` keinen toten Boss hat, einmal je Lauf (`last`: Lauf und Instanz, deren Uhr lief). Betreten allein startet nichts.
- Jeder Kill eines Bosses der Fakten (`ENCOUNTER_END` mit Erfolg, `BOSS_KILL`, Werte durch `ns.Plain`) speichert die Sekunden seit dem Start (`time()`, Wanduhr: draußen und ausgeloggt zählt). Der Kill des letzten Bosses in der Reihenfolge des Spiels beendet den Lauf; übersprungene Bosse haben keine Zeit.
- Nicht beendet (nie Bestzeit, im Verlauf mit der Zeit bis zum letzten Kill): der Lauf von `Runs.lua` endet oder wechselt (Zurücksetzen, andere Instanz), 30 Minuten draußen, 12 Stunden, `/amisia zeiten stop`.
- Gespeichert für den Account unter `AmisiaDB.runTimes`, je Dungeon- oder Raid-Schlüssel ohne Größe und Schwierigkeit: der beste beendete Lauf, die schnellste Strecke je Boss (vom Boss davor bis zu ihm, nur beendete Läufe), die letzten 20 Läufe; 60 Instanzen. Jeder Lauf nennt Charakter und Gruppengröße.
- Das Fenster "Lauf-Zeiten" öffnet sich beim Start der Uhr (Einstellungen `runtimes.window`, in Raids `runtimes.raids`, beide an), schließt bei einem nicht beendeten Ende und beim Verlassen nach dem Ende; ein einfacher Rahmen ohne geschützte Aufrufe, gebaut beim Betreten; Platz in `settings.runTimerWindow`.
- Die Seiten Dungeons und Raids bekommen den Reiter "Zeiten" (nur mit Encounter-IDs) mit "Zeiten löschen"; die Einstellungen "Alle Bestzeiten löschen"; eine Chatzeile nur bei einem selbst am Ende eines beendeten Laufs. Nichts wird gesendet.

**Grund:** Nutzer 2026-11-10 auf die Liste der neun Punkte aus dem Vergleich mit einem anderen Addon: "1,2,3,5,8,9"; Punkt 5 war "Speedrun-Timer: Zwischenzeit je Boss, Bestzeit, Verlauf". Vorher gab es nur die Kills des Laufs (D-72) und die Bossversuche der Raid-Aufnahme, ohne Vergleich.

**Folge:** Annahmen (nicht gefragt): kein Größen- oder Schwierigkeitsteil im Schlüssel, weil die Fakten dieses Clients je Instanz eine Schwierigkeit kennen und Raids eine feste Größe haben; das Ende beim letzten Boss statt bei allen (seltene Bosse); das Fenster standardmäßig an, weil es nur beim ersten Kampf in einer Instanz erscheint; die Zeiten als Reiter der Seiten statt als Verlauf im Fenster. Ein Lauf, den `Runs.lua` in derselben Sekunde neu beginnt wie den vorigen, bekommt keine eigene Uhr (praktisch ausgeschlossen). Die Raid-Aufnahme und ihr Export bleiben unverändert.

**Durchgesetzt durch:** `tests/test_run_times.lua` (Start erst beim Kampf, ein Lauf mit Kill oder Uhr startet keine, Splits, fremde Encounter, Ende beim letzten Boss, Chatzeilen, Bestzeit und Strecken, Zurücksetzen und 30 Minuten draußen als nicht beendet, `/amisia zeiten stop`, Wanduhr draußen, Einstellungen und Raid, Verlauf mit 20, Reiter Zeiten mit Löschen, Bereinigung beim Laden), `tests/test_journal_parts.lua` (der Reiter), `tests/ui_scene.lua` (`dungeons-times`, Fenster `runtimer`).


## D-97 Eigene Routen auf der Weltkarte: eigene Ebene, Teilen nur mit der Gruppe und nur als Angebot, PARTY-Kanal

**Datum:** 2026-11-10
**Entscheidung:** Eigene Routen (F-167, Spec `docs/specs/2026-11-10-eigene-routen.md`), Module `Gear/Routes.lua` (Daten, Folgen, Teilen) und `Gear/RouteMap.lua` (Karte, Leiste):
- **Auf der Weltkarte** wie die Pins (D-64): eine eigene Ebene als Kind der Leinwand ohne Maus, Linien mit `CreateLine` dieser Ebene (ohne sie Punkte), Amisias eigene Knöpfe als nummerierte Stopps. Eine zweite eigene Ebene nimmt die Klicks, aber nur, solange ein Werkzeug ("Stopp", "Zeichnen") an ist; sie wird im Kampf weder gebaut noch gezeigt, ein Kampf schaltet das Werkzeug aus. Ist der Routen-Modus aus, nimmt nichts von Amisia der Karte einen Klick. Die Leiste `AmisiaRouteBar` hängt an UIParent und liest den Platz der Karte jedes Bild; kein Anker an einem Rahmen der Karte, kein Schreibzugriff, kein Skript, kein Hook der Karte.
- **Eine Route gehört zu einer Karte** (der gezeigten beim Anlegen; Dungeonkarten wie Weltkarten). Grenzen: 30 Stopps, 20 Linien zu je höchstens 60 Punkten (beim Zeichnen nur ein Punkt je 0,6 % der Karte), Namen 30 Bytes, Beschriftungen 24 Bytes. Gespeichert für den Account unter `AmisiaDB.routes`, höchstens 40, beim Laden Feld für Feld geprüft.
- **Folgen** setzt das eine Ziel (`ns.MapSetPoint`, D-62) auf Stopp 1; näher als 15 Meter (oder das Ziel verschwindet dort) geht es zum nächsten, der letzte endet mit einer Chatzeile. Wo das Spiel keine Position nennt (Instanzen), weiter mit "Weiter" oder `/amisia route weiter`. Nur Stopps, keine Linien.
- **Teilen** nur mit der eigenen Gruppe: im Raid `RAID`, in einer Gruppe neu `PARTY` (`Core/Comm.lua`, nur in einer eigenen Gruppe, `ns.HomeGroup`). Das ändert D-19 für genau diese Nachrichten: die Route geht als `RO` (Kopf) und ihre Stücke `RD` (eigene Teile statt Blob, weil Blobs nur von Gildenmitgliedern angenommen werden und Gruppen auch Fremde haben), ein Punkt als `RX` mit einer Chatzeile "Amisia-Punkt: Zone 45.2, 63.1 (Label)" (dazu der Link des Spiels nur, wenn dessen eigener Wegpunkt dort steht). Eine Route je 30 Sekunden, ein Punkt je 10 Sekunden, nie im Kampf, in der Sperre oder im Schlachtfeld; nie an die Gilde oder per Flüstern.
- **Empfangen:** nur von einem Mitglied der eigenen Gruppe (der Absender, den der Server setzt, gegen die Gruppenliste), nur auf `RAID`/`PARTY`, nur mit "Geteilte Routen annehmen dürfen" (an), nicht in der eigenen Sperre; jedes Feld geprüft (Karte, die das Spiel kennt, Koordinaten 0 bis 1, Grenzen wie oben, Beschriftungen bereinigt), eine Route je Absender und 30 Sekunden, höchstens 3 wartende Angebote je Art, 10 Minuten, nicht über `/reload`. Nichts wird von selbst gezeigt oder gespeichert: eine Chatzeile mit `/amisia route annehmen` und das Angebot im Menü "Laden"; erst Annehmen zeigt die Route (und öffnet die Karte auf ihr), Speichern bleibt ein eigener Klick.
- Einstellungen im Abschnitt "Karte und Wegpunkt": `map.routeBar` ("Routen-Leiste auf der Weltkarte zeigen", an) und `map.routeShare` ("Geteilte Routen annehmen dürfen", an). Die Liste der gespeicherten Routen steht im Menü "Laden" der Leiste, nicht auf der Seite Karte.

**Grund:** Nutzer 2026-11-10 auf die Liste der neun Punkte aus dem Vergleich mit einem anderen Addon: "1,2,3,5,8,9"; Punkt 8 war "Routen: auf der Karte zeichnen, nummerierte Stopps, Route oder Kartenpunkt mit der Gruppe teilen". Vorher gab es nur den Laufplaner des Dungeon-Journals und das eine Ziel, nichts zum Teilen.

**Folge:** Annahmen (nicht gefragt): `PARTY` als dritter Gruppenkanal (sonst ginge in einer Fünfergruppe nichts; D-19 hält "nie INSTANCE_CHAT" weiter); eigene Stücke statt Blob; die Leiste unten links in der Karte, eingeklappt auf "Route"; die gespeicherten Routen im Menü statt auf der Seite Karte, deren Kopfzeile bei 602 Breite voll ist; Umbenennen über das Namensfeld und "Speichern"; Linien und Stopps einer Route nur auf ihrer Karte, nicht auf dem Kontinent. Ob der Forever-Client `CreateLine` auf einem Rahmen, `IsMouseButtonDown` und `C_Map.GetUserWaypointHyperlink` hat, zeigt `/amisia selbsttest gruppe` ("Routen: Kartenlink, Position") bzw. die Punkte statt Linien.

**Durchgesetzt durch:** `tests/test_routes.lua` (Modus, Leiste, Stopps per Klick, Zeichnen mit Vereinfachung und Grenzen, Rückgängig, Leeren, andere Karte, Stopp-Menü und Beschriftung, Speichern, Umbenennen, Laden, Löschen mit Nachfrage, 40 Routen, Bereinigung beim Laden, Folgen mit Ankunft, von Hand und in der Instanz, Kampf, Teilen und Punkt mit Grenzen, jede Ablehnung beim Empfang, Angebote, nichts in die Karte geschrieben, Punkte statt Linien), `tests/test_routes_share.lua` (zwei Clients: Route in Stücken über PARTY, Angebot, Annehmen, Speichern, Punkt, RAID im Raid, Fremder bekommt nichts), `tests/test_comm.lua` (PARTY nur in eigener Gruppe), `tests/test_map_layer_safe.lua`, `tools/tests/test_contracts.py::test_two_prefixes_and_one_sender`, `tests/ui_scene.lua` (Fenster `routebar`, `routebar-off`).

Nachtrag 2026-11-10: Den Kanal `PARTY` hat der Nutzer bestätigt. Er hatte die Wahl "Ohne Gruppen-Senden" (Teilen nur im Raid) und wählte beim Release von 2.74.0 "Ja, veröffentlichen".

## D-98 Dungeon-Leiste: eine Sicht auf Bosse, Quests, Uhr und Route, von selbst nur in Dungeons

**Datum:** 2026-11-10
**Entscheidung:** Eine kleine verschiebbare Leiste in Dungeons (F-168, Spec `docs/specs/2026-11-10-dungeon-leiste.md`), Modul `Gear/DungeonBar.lua`:
- Sie zeigt sich von selbst beim Betreten eines Dungeons, den die Fakten kennen (`ns.Runs.Here`), und verschwindet beim Verlassen; in Raids nur mit `dungeonbar.raids` (aus). Das x verbirgt sie bis zum nächsten Betreten, `/amisia leiste` (en `bar`) zeigt oder verbirgt sie für dieses Betreten auch gegen die Einstellungen; draußen sagt der Befehl, dass sie sich in einem Dungeon zeigt.
- Sie ist nur eine Sicht: die Bosse und Kills aus `Gear/Runs.lua`, die Quests aus `ns.DungeonQuests` mit `D.QuestState`/`D.QuestStateIcon` (nicht erledigt, nicht mehr möglich; fertig zuerst und grün gezählt), die Uhr aus `ns.RunTimes.Live`, die gefolgte Route aus `ns.Routes.Following`. Keine eigenen Daten, keine Datendatei, keine Nachricht; gespeichert nur der Platz `settings.dungeonBar`.
- Jeder Abschnitt nur mit Inhalt und eigener Einstellung (`dungeonbar.bosses`, `.quests`, `.time`, `.route`, alle an); die Listen sind ein eigenes Feld unter der Leiste (Zeichen, Haken, Notiz), zu mit einem zweiten Klick, Escape und beim Verlassen. Ein Boss springt über das neue `ns.ShowDungeonBoss(key, i)` auf die Seite (Teil Übersicht, ein Raid auf Raids), eine Quest über `ns.ShowDungeonQuest` in ihren Weg; "Zeit" zeigt oder verbirgt das Fenster "Lauf-Zeiten"; "Route" listet die Stopps mit "Weiter" und "Folgen beenden", Rechtsklick geht weiter. Die Weltkarte öffnet sie nicht (D-62).
- Ein einfacher Rahmen ohne geschützte Aufrufe, gebaut beim ersten Zeigen, auch im Kampf (ein `/reload` im Kampf); oben in der Mitte, am Namen verschiebbar, am Bildschirm gehalten, "Fensterposition zurücksetzen" setzt sie zurück.

**Grund:** Nutzer 2026-11-10 auf die Liste der neun Punkte aus dem Vergleich mit einem anderen Addon: "1,2,3,5,8,9"; Punkt 9 war "Kleine Leiste im Dungeon mit Quests, Bossen und Route, frei verschiebbar". Vorher stand das verteilt auf der Seite Dungeons, im Fenster "Lauf-Zeiten" und auf der Weltkarte.

**Folge:** Annahmen (nicht gefragt): standardmäßig an (erscheint nur in Dungeons), in Raids aus (die Raid-Werkzeuge haben eigene Fenster); "Route" nur für eine gefolgte eigene Route, nicht für den Laufplaner (seine Halte liegen draußen); die Stopps als Liste statt der Weltkarte; oben in der Mitte, weil rechts der Quest-Tracker des Spiels und "Lauf-Zeiten" stehen. Was die Gruppe an Quests hat, zeigt sie nicht (das bräuchte Nachrichten). Ein Raid hat keinen Abschnitt Quests.

**Durchgesetzt durch:** `tests/test_dungeon_bar.lua` (draußen nichts, Bau und Zeigen im Kampf, Verlassen, Bosse mit Kills und Liste, Sprung auf die Seite, zweiter Klick und Escape, Quests mit Zeichen, Fertige grün, Sprung ins Journal, Abgegebene weg, Zeit mit dem Fenster, Route mit Rechtsklick, Weiter und Beenden, Platz gemerkt und zurückgesetzt, x bis zum nächsten Betreten, `/amisia leiste`, Einstellungen, Raids aus und an), `tests/test_source_jump.lua` (`ns.ShowDungeonBoss`), `tests/ui_scene.lua` (Fenster `dungeonbar`, `dungeonbar-bosses`, `dungeonbar-quests`).

## D-99 Spieler-Tooltip: eigener Gearscore, Betrachten nur unter der Maus, Berufe nur aus lokalem Wissen

**Datum:** 2026-11-10
**Entscheidung:** Der Tooltip jedes Spielers (keine NPCs, keine Begleiter) bekommt zwei Zeilen von Amisia (F-169, Modul `UI/UnitInfo.lua`), vor der Duell-Zeile:
- **Gearscore und Itemstufe** (`ui.unitGear`, an): "Gearscore 374 · Itemstufe 33", die Wörter grau wie die anderen Tooltip-Zeilen von Amisia, der Gearscore in der Qualitätsfarbe der durchschnittlichen Qualität der angelegten Items (gerundet; ohne Qualität gold), die Itemstufe weiß.
  - **Formel Gearscore:** Summe über die angelegten Items von Itemstufe mal Gewicht des Platzes, gerundet; ein leerer Platz zählt nichts. Gewichte nach den Budgetanteilen des Spiels je Platz: Kopf, Brust, Beine 1; Schultern, Taille, Füße, Hände 0,75; Hals, Handgelenke, Finger, Rücken 0,5625; Schmuckstücke 0,75 (wie `tools/build_bis.py` sie in `BUDGET_SLOT` zur Spalte der Schultern legt); Distanz/Relikt 0,3164; Waffenhand und Schildhand je 1, eine Zweihandwaffe 2. Eigene Rechnung von Amisia, nicht die eines anderen Addons und nicht mit ihr vergleichbar; das sagt auch der Tooltip der Einstellung.
  - **Itemstufe:** der Schnitt über die 17 Plätze ohne Hemd und Wappenrock (ein leerer Platz zählt 0, eine Zweihandwaffe auch für die leere Schildhand); beim eigenen Charakter die Zahl des Spiels (`GetAverageItemLevel`, angelegt), abgerundet.
  - **Eigener Charakter** sofort; **andere Spieler** aus einem Speicher nur im Arbeitsspeicher (200 Spieler nach GUID, 10 Minuten frisch, ein vorläufiger Wert 30 Sekunden), nie in den SavedVariables.
- **Betrachten unter der Maus** (`ui.unitInspect`, an): ohne frischen Wert bittet Amisia das Spiel, den Spieler unter der Maus zu betrachten, über den gemeinsamen Helfer `Core/Inspect.lua`: nur in Reichweite und wenn das Spiel es erlaubt (`CanInspect`), nicht im Kampf und nicht in der Sperre eines Bosskampfs, nie bei offenem Betrachten-Fenster des Spiels, eine Anfrage zugleich, höchstens eine pro Sekunde, eine Antwort wird 4 Sekunden erwartet, derselbe Spieler höchstens alle 30 Sekunden. Kommt die Antwort, während der Tooltip ihn noch zeigt, baut Amisia den Tooltip neu (keine Zeile doppelt). Solange gewartet wird, fehlt die Zeile (ruhiger als ein "..." das gleich wieder verschwindet). Items, die das Spiel noch nicht kennt, zählt Amisia erst, wenn sie da sind: der Wert ist bis dahin vorläufig, gezählt wird nur mit mindestens einem lesbaren Item, nachgelesen auf die Item-Ereignisse des Spiels (höchstens fünfmal in 10 Sekunden). Aus: nur der eigene Charakter und Spieler im Speicher.
- **Berufe** (`ui.unitProfs`, an, nur Forever): eine Reihe kleiner Berufssymbole (die Symbole der Seite Berufe) über der Gearscore-Zeile, Hauptberufe vor Nebenberufen in fester Reihenfolge, ohne Zahlen, nur für Spieler, deren Berufe Amisia schon kennt: die eigenen Charaktere (`AmisiaDB.prof.chars`, der aktuelle aus dem Zauberbuch), die Gilde aus dem Rezeptaustausch (F-035) und den Gildennotizen (F-133). Keine neue Nachricht, nichts wird gefragt.
- **Ein Helfer fürs Betrachten:** `Core/Inspect.lua` (`ns.Inspect`) übernimmt Anfrage, Sperren, Zeitlimit, das Erkennen fremder Anfragen und `ClearInspectPlayer` für die Duelle (F-114, verhält sich wie vorher) und den Tooltip; der Talentleser der Antwort bleibt `Gear/Talents.lua` (`T.InspectTrees`).

**Grund:** Nutzer 2026-11-10 mit einem Bildschirmfoto des Spieler-Tooltips eines anderen Addons (Berufssymbole und "Gear score 374 · item level 33"): "können wir das auch auch so anzeigen lassen in tooltipp wie bei ...". Die Formel des anderen Addons ist nicht bekannt und wird nicht nachgebaut; Amisia rechnet eine eigene, einfache und erklärbare Zahl.

**Folge:** Annahmen (nicht gefragt): die Gewichte oben (Schmuckstücke 0,75 nach der Gruppierung des Werkzeugs, Waffen als eigene Plätze 1/1/2); die Itemstufe über 17 Plätze (mit Distanz/Relikt), weil diese Clients den Platz haben; die Zeilen vor der Duell-Zeile; während des Wartens keine Zeile; ein vorläufiger Wert sieht aus wie ein fertiger. Die Gearscore-Zeile läuft auch auf TBC und Era (`UI/UnitInfo.lua` und `Core/Inspect.lua` brauchen keinen Forever-Teil), die Berufe nur auf Forever. Was das Spiel verweigert (kein `CanInspect`, keine Antwort), lässt die Zeile still weg. Kein Senden an andere, kein Fragen anderer Amisia, kein Gearscore für NPCs.

**Durchgesetzt durch:** `tests/test_unit_info.lua` (Formel mit Zweihänder und leerem Platz, eigener Charakter mit der Zahl des Spiels, anderer Spieler: eine Anfrage, Antwort, Speicher ohne neue Anfrage, Ablauf, nicht im Kampf, nicht bei offenem Fenster, eine Anfrage zugleich, späte Items vorläufig und dann ganz, Einstellungen aus, Berufssymbole eigener Charakter, Twink, Gildennotiz, Rezeptaustausch, Fremder ohne, NPC nichts, keine doppelte Zeile, Deutsch und Englisch), `tests/test_unit_info_tbc.lua` (TBC ohne Forever-Teile), `tests/test_duels.lua` (das Betrachten der Duelle über den Helfer).

## D-100 Jeder Boss sein NPC: Reihenfolge, Gruppen, Flügel, Kurznamen; die Drowned City aus AllTheThings

**Datum:** 2026-11-10
**Entscheidung:** Jeder Boss der Reihenfolge des Spiels (DungeonData.lua `order`) bekommt sein NPC für das Porträt (F-170), soweit eine erlaubte Quelle es nennt; die Übersicht der Seiten Dungeons und Raids zeigt jeden Boss der Reihenfolge, auch ohne Beute für den Charakter.
- **Woher das NPC kommt** (`tools/build_dungeons.py` `npcs_of`, mit `att_data.find_boss`; nur AllTheThings, MIT): in dieser Reihenfolge (1) die Begegnung von AllTheThings mit der Begegnungs-ID des Clients, nur wenn sie in derselben Instanz liegt und keinen anderen Boss der Reihenfolge meint (in den neuen Forever-Dungeons ist ATTs `e()`-ID die `DungeonEncounter`-ID des Clients, in den Classic-Dungeons eine andere: die Prüfung auf die Instanz verhindert falsche Treffer); (2) eine Begegnung der Instanz mit diesem Namen; (3) ein NPC der Instanz mit diesem Namen (bei mehreren: Boss vor Seltenem vor NPC, dann die kleinere ID; "Fras Siabi / Ezra Grimm" zählt mit jedem Teil); (4) der eine Boss oder Seltene der Instanz, dessen Name mit dem anderen beginnt, beide mindestens 6 Buchstaben ("Kirtonos" = "Kirtonos the Herald", "Ras Frostwhisperer" = "Ras Frostwhisper"); (5) sonst der Name aus `boss_alias` der Fakten, wieder über 2 bis 4. Ein Ergebnis wird `npcs` (eine ID je Name von `order`, 0 unbekannt, `false` ein Boss der anderen Hälfte derselben Instanz).
- **Gruppen-Begegnungen** zeigen die Kreatur, die AllTheThings zuerst nennt (`creatureID`, sonst die erste von `crs`): Ring of Law High Justice Grimstone, The Seven Doom'rel, Deathless Guardians ein Deathless Guardian, Ravasaur Hunters ein Ravasaur Hunter, Min'loth die erste ihrer zwei IDs. Ohne Begegnung bei ATT nennt `boss_alias` den Stellvertreter: The Lost Dwarves Baelog (ATT nennt ihn zuerst, er gibt die Questreihe), The Vault Watchman Doomgrip (ATT: er erscheint, wenn die Kammer offen ist). Weitere `boss_alias`: Geilhast (Schreibweise des Clients) = Gelihast, Ezra Grimm = ATTs NPC 11058. Ein Alias nennt immer nur einen Namen, nie eine ID.
- **Flügel:** ATTs eigene Kopfzeilen einer Instanz (`createHeader`) liest `att_data` als `wing`. Blackrock Spire: `att_wing` der Fakten ("Hordemar City (Lower)", "Dragonspire Hall (Upper)") teilt die gemeinsame Reihenfolge, jede Hälfte zeigt nur ihre Bosse; die Reihenfolge selbst bleibt für beide gleich (die Lauf-Zählung, F-166/F-168, unverändert). Das Scharlachrote Kloster (vier Flügel, ein Dungeon) braucht keine Teilung: seine Bosse standen bei ATT unter den Flügeln und galten darum nicht als Bosse.
- **Reihenfolge ohne Client-Zeilen:** Instanzen, die `DungeonEncounter` des Nutzers nicht hat (Krol'dok, Alcaz, Blackmaw, Shaper's Terrace), nehmen ATTs Begegnungen in der Reihenfolge seiner Datei (`order_src` "att"; nicht sicher die des Spiels: bei Lordaeron und Dalaran weicht sie ab). Ihre Instanz-ID kommt aus ATTs Kopie von `AreaTable` (gleicher Build 70862, aber mit den Zeilen der neuen Dungeons).
- **Die Drowned City:** Instanz 2970 (ATTs AreaTable), Stufe 35-40 (Fakten), die Bosse von Hand in der Reihenfolge des Bildschirmfotos des Nutzers, aber nur die Begegnungen, die AllTheThings bestätigt (mit ihren IDs 3474, 3475, 3478, 3476, 3511, 3479; die Kills des Nutzers bestätigen 3474, 3475, 3476, 3479 mit denselben NPCs). Annahme (nicht gefragt): "Deathless Marrow" des Bildschirmfotos ist die Begegnung Deathless Guardians, die einzige von ATTs Liste, die es nicht beim Namen zeigt; Primeval Elemental und Min'loth folgen in ATTs Reihenfolge. Die Seltenen des Bildschirmfotos (Gill, Umbra, Zin'aka) kennt keine erlaubte Quelle: sie fehlen. Amisia hat kein Merkmal "selten" in der Reihenfolge.
- **Das Bild des Bildschirmfotos** ist eine Tatsache des Nutzers, nur wo eine eigene Quelle den Boss bestätigt; das andere Addon wird nirgends genannt.
- **BisData.lua** (`tools/build_bis.py` `more_boss_npcs`): zusätzlich das NPC jedes Bosses der Reihenfolge (unter ATTs Namen des NPCs) und jedes Bosses der Item-Daten, den ein NPC der ATT-Instanz trägt (unter dem Namen der Item-Daten, in jedem Flügel); nichts, was vorher da war, ändert sich. `EN` (Begegnung -> NPC) nimmt zuerst `enc`/`npcs` der Fakten.
- **Im Addon:** `ns.Dungeons.BossNpc(key, name)` (Reihenfolge, dann `bossNames`, dann "NPC 4442"), `ns.Dungeons.JournalBosses(key, bosses)` (jeder Boss der Reihenfolge in ihrer Ordnung, ein Boss mit Beute an seinem Platz nach Name oder NPC: "Infurnus" des Clients ist "Magmatus" der Item-Daten; danach seit
  2026-11-19 die Bosse ohne Encounter des Clients wie Ruuzlu und Darkreaver, dann die Rare-Mobs von `rares`, dann
  Beute eines NPCs ohne Namen "NPC <id>", der "Trash" zuletzt; die NPCs ohne Namen stehen in Phase A des NPC-Scans),
  `ns.Dungeons.KnownLoot` ("4 Items · nichts für dich" statt "keine Beute bekannt").
- **AllTheThings aufgefrischt** am 2026-11-10 (`att_data.refresh()`): vorher 35d1d5640e (2026-11-08, als `~/addons/_cache/att_2026-11-08` behalten), jetzt 007a0073a4.

**Grund:** Nutzer 2026-11-10 mit zwei Bildschirmfotos der Bossliste eines anderen Addons: "können wir auch alle boss icons machen für alle inis und alle bosse und die ini drowned city fehlt auch hol dir die infos". Vorher hatten 164 von 214 Bossen der Reihenfolgen ein NPC (das ganze Kloster, beide Hälften der Spitze und die Drowned City keines); die Ursachen waren Namen (Flügel bei ATT, Gruppen, umbenannte Bosse wie Infurnus/Magmatus, Schreibweisen des Clients), keine fehlenden Daten.

**Folge:** 231 von 232 Bossen der Reihenfolgen haben ein NPC (ohne: Lady Illucia Barov, Scholomance), 275 statt 210 NPCs in `ns.BIS.DG`. Bosse ohne Reihenfolge-Eintrag aus den Item-Daten ohne NPC bei ATT: Deathsworn Captain (Lordaeron), Scorn (Kloster), Balzaphon (Stratholme); die namenlosen "NPC n" tragen ihre ID im Namen. Barrow Deeps und Hyjal Summit haben bei ATT noch keine Bosse, King Op (Shaper's Terrace, 3504) steht dort nur als Kommentar ohne Kreatur. Manor Mistmantle (ATT 3109, nicht auf Blizzards Liste) bleibt aus den Fakten. Etagenkarten hat keine Tabelle (UiMapAssignment kennt nur Außenzonen). Die Modelle zeigt das Spiel nur für Kreaturen, die der Client kennt (`SetCreature`); Anzeige-IDs (`JournalEncounterCreature`) exportiert `tools/export_db2.ps1` schon, die Tabelle ist in Forever 1.60.1 leer. Die Zeilen der neuen Dungeons fehlen dem Export des Nutzers (`Map`, `AreaTable`, `DungeonEncounter`, wohl verschlüsselte Abschnitte des Builds): ein Export mit `-Hotfixes -Force` nach dem Einloggen bringt sie vielleicht; dann nimmt die Reihenfolge des Spiels die von ATT ab.

**Durchgesetzt durch:** `tools/tests/test_att_data.py` (Begegnungen, Flügel, `find_boss` mit ID, Name, NPC, Kurzname, Teilnamen), `tools/tests/test_build_dungeons.py` (ATTs Reihenfolge ohne Client-Zeilen, `npcs`, Alias, andere Hälfte; jeder Boss der Reihenfolge sein NPC bis auf Lady Illucia Barov; die Drowned City), `tools/tests/test_build_bis.py` (`more_boss_npcs`; kein NPC von vorher verloren: `tools/tests/fixtures/boss_npcs_2026-11-10.json`), `tests/test_boss_portraits.lua`, `tests/test_boss_view.lua` (alle Bosse, Porträt aus der Reihenfolge, "nichts für dich").

Nachtrag 2026-11-10: D-106 ersetzt den Punkt "Flügel": jeder Dungeon einer Instanz mehrerer Dungeons hat nur noch
seine eigenen Bosse in der Reihenfolge (kein `false` mehr), und das Scharlachrote Kloster ist vier Dungeons.

Nachtrag 2026-11-12: D-115 ergänzt die Wege (3) und (4): eine Kreatur, die AllTheThings nur in der Liste `crs`
einer Begegnung nennt (die Drachen der "Wardens of the Dream" im Versunkenen Tempel), zählt als Boss-NPC ihrer
Instanz unter dem Namen dort.

## D-101 Client-Tabellen auch von wago.tools: nur die API und die CSV-Exporte, die neueste und vollste Kopie gewinnt

**Datum:** 2026-11-10
**Entscheidung:** Neben dem eigenen Export des PCs (`tools/export_db2.ps1`, `~/addons/_wago`) und den Kopien, die
AllTheThings mitbringt, lädt `tools/fetch_tables.py` (`python3 tools/build.py tables [--version V]`) die
Client-Tabellen als CSV-Export von wago.tools nach `~/addons/_cache/wago/<Table>.<build>.csv`. Das ändert D-03 für
wago.tools; sonst bleibt D-03.
- **Nur zwei Wege der Seite**, die robots.txt und llms.txt von wago.tools am 2026-11-10 Programmen (auch
  KI-Agenten) erlauben: die API unter `/api/` (hier `/api/builds/wowf/latest`, der neueste Build des
  Forever-Clients, Produkt `wowf`) und der CSV-Export `/db2/<Table>/csv?version=<voller Build>` (wahlweise
  `&locale=`). Alles andere der Seite (Tabellen-Browser, Diffs, jede HTML-Seite) bleibt verboten. `check_url`
  prüft jede Adresse gegen diese Muster, bevor sie gefragt wird; nur `fetch_tables.py` nennt eine Adresse der Seite.
- **Wie das Skript die Regeln der Seite hält:** nur GET, eine Anfrage nach der anderen mit 2 Sekunden Pause, ein
  ehrlicher User-Agent (`Amisia-build-tool/1.0 (tools/fetch_tables.py ...)`), eine Zeitgrenze, ein genauer Build
  aus `/api/builds` (oder `--version`), Produkt und Build im Manifest `_fetch.<product>.<build>.json` (Datum, je
  Tabelle Zeilen und Bytes, die Tabellen, die die Seite nicht hat). Eine Datei, die da und keine Fehlerantwort ist,
  wird nie wieder geladen; "Table not found" steht im Manifest und wird nicht wieder gefragt (`--retry-missing`).
  Eine Fehlerantwort (JSON mit `errors`, HTML, leer, ein anderer Status) wird nie als Tabelle gespeichert.
- **Englisch:** die Builds lesen nur englische Namen aus den Tabellen (auch der Export des PCs ist enUS); deutsche
  Namen kommen aus dem Spiel selbst. Darum nur enUS; `--locale deDE` gibt es, wird aber nicht gebraucht.
- **Welche Kopie die Builds lesen** (`tools/client_tables.py`): je Tabelle die Datei mit dem höchsten Build, bei
  gleichem Build die mit mehr Zeilen, eine Datei ohne Zeilen nur, wenn keine Zeilen hat; ein letzter Gleichstand
  geht an den Export. `chosen_dir()` legt die Wahl als Verknüpfungen in `~/addons/_cache/wago_chosen` ab, jeder
  Build liest sie ohne `--wago`, ein ausdrücklicher Ordner gewinnt; `build.py data` druckt je Tabelle Build, Zeilen
  und Herkunft und warnt, wenn eine ältere Kopie mehr Zeilen hat. `build.py data` fragt das Netz nie: dieselben
  Dateien geben dieselben Daten. Die Liste der Tabellen steht nur in `tools/export_db2.ps1`
  (`client_tables.TABLES` liest sie).
- **Weiter verboten:** kein Skript und kein Agent lädt von wowhead.com oder foreverchanges (ihre Bedingungen
  verbieten es; für foreverchanges seit 2026-11-20 nicht mehr: D-157, Schritt 2; die Icon-Suche in `tools/build_scan.py` bleibt die benannte Ausnahme von D-03); keine Daten und kein
  Code anderer Addons (D-04, D-05); nichts unter Copyleft. AllTheThings (MIT) und wowsrc.com bleiben wie in D-04.

**Grund:** Der Nutzer am 2026-11-10 auf "Die Daten kommen nur aus AllTheThings, deinen exportierten Client-Tabellen
und deinem eigenen Scan": "nimm alle Quellen die du bekommen kannst um es genau und aktuell zumachen". D-03 hatte
wago.tools verboten, weil dessen robots.txt Bots verbot; robots.txt und llms.txt erlauben Programmen am 2026-11-10
genau die API und die CSV-Exporte. Dem Export des PCs (1.60.1.70862) fehlen Zeilen (wohl verschlüsselte Abschnitte):
`Map` und `DungeonEncounter` haben die neuen Dungeons 2970, 2974, 2994, 3001, 3039 nicht, die Exporte der Seite
(1.60.1.70888) haben sie.

**Folge:** Am 2026-11-10 geladen: `wowf` 1.60.1.70888, 56 Tabellen (54 neu, `Map` und `DungeonEncounter` hatte der
Nutzer von Hand geholt), 316890 Zeilen, 21 MB, 59 Anfragen. Die Seite hat nicht: `JournalInstance`,
`JournalEncounter`, `JournalEncounterItem`, `JournalEncounterCreature`, `ItemRandomProperties`, `ItemRandomSuffix`,
`SkillTiers`, `TraitNodeXTraitCond` (diese nimmt der Build weiter aus dem Export 1.60.1.70755). Keine Tabelle der
Seite hat weniger Zeilen als der Export. Mit den Daten neu gebaut: die neuen Forever-Dungeons haben die Reihenfolge
und die Begegnungen des Spiels statt der Handreihenfolge (Drowned City: Captain Dreadrise vor Deathless Guardians)
und statt der von AllTheThings (`order_src` "att" entfällt; Alcaz Prison bekommt Overseer Wrex 3403 an erster
Stelle, Shaper's Terrace King Op 3504, beide noch ohne NPC: keine erlaubte Quelle nennt es), ihre Stufe aus
`LFGDungeons` (Drowned City 35, Krol'dok 40, Alcaz 48, Blackmaw 55, Shaper's Terrace 60 gegen 58 der Fakten: die
Spanne bleibt die der Fakten) und ihr Ladebildschirm (`DungeonArt.lua` 29 statt 24 Dungeons); `BisData.lua` `EN`
250 statt 218 Begegnungen. 231 von 234 Bossen der Reihenfolgen haben ein NPC (vorher 231 von 232). Items und Werte
unverändert (6587 Items); drei Schmuckstücke (272437, 272438, 272439) haben im neuen Build weniger Werte als der
Scan sah, darum rechnet `build_bis.py` für Schmuckstücke keine Werte mehr (vorher auch nur 1 gerechnetes Item).
Etagenkarten gibt es weiter nicht (`UiMapAssignment` 61 Zeilen, nur Außenzonen). Der Export des PCs bleibt möglich
und läuft weiter; `tools/auto_data.py` (D-51) baut mit der Wahl, startet aber nur auf einen neuen Export des PCs und
lädt selbst nichts. Vorher (D-03, 2026-10-07): Client-Tabellen nur aus dem Export des PCs.

**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites` (wago.tools
nur in `tools/fetch_tables.py` und nur API und CSV, wowhead und foreverchanges nirgends bis auf die Icon-Suche),
`tools/tests/test_fetch_tables.py` (die Wege, Fehlerantworten, keine zweite Anfrage, Manifest, Build aus der API,
Pause), `tools/tests/test_client_tables.py` (höchster Build, dann mehr Zeilen, ein ausdrücklicher Ordner gewinnt, die
eine Liste), `tools/tests/test_auto_data.py::test_the_data_build_takes_the_newest_copy_of_each_table`.

## D-102 Flugpunkte aus der Client-Tabelle TaxiNodes, die Namen der Flugmeister aus AllTheThings

**Datum:** 2026-11-10
**Entscheidung:** Die Flugpunkte der Weltkarte (`F` in `Data/MapData.lua`, F-105, F-171) kommen aus der
Client-Tabelle `TaxiNodes` (neu in den Listen von `tools/export_db2.ps1`, also im Export des PCs und in
`build.py tables`); `tools/build_map.py` `table_flights`.
- **Ort:** die Weltposition `Pos_0/1` über die Rechtecke von `UiMapAssignment` auf eine Zone, wie die Eingänge
  aus `Map`; von mehreren Zonen die, auf die der Name endet ("Gadgetzan, Tanaris"), sonst die, die ihn am
  tiefsten enthält; hat AllTheThings den Flugmeister, dessen Zone (die Stadt statt der Zone darum).
- **Seite:** aus `Flags` (0x1 Allianz, 0x2 Horde, beide: neutral). Geprüft an den 60 Flugmeistern von
  AllTheThings: 58 stehen auf einem Knoten mit Bit und Lernnummer und derselben Seite wie dort; die beiden
  Druiden-Knoten von Nighthaven haben keine Lernnummer und bei AllTheThings die vertauschte Seite. Die
  Reittier-Spalten (`MountCreatureID_0/1`) sagen dasselbe, werden aber nicht gebraucht.
- **Weggelassen** (der Bau nennt jeden mit Grund): Kopien mit dem Namen "zzOLD..." des Clients (jede auf dem
  Platz eines echten Knotens), andere Kontinente (Alterac Valley, ein Szenario), Knoten ohne Bit einer Seite
  (Questflüge, Transporte, "Generic", Programmer Isle, Naxxramas; auch Powderfuse Port und Tidegear Coast,
  die eine Lernnummer haben: im Spiel zu prüfen), Knoten ohne Lernnummer (`CharacterBitNumber` 0: die
  Druiden-Flüge von Nighthaven, die Türme der Östlichen Pestländer). 36 von 101 Zeilen.
- **Name:** der Flugmeister von AllTheThings, der auf derselben Seite höchstens 3 % entfernt steht (die
  nächsten Paare zuerst, jeder einmal), sonst einer mit derselben ID und Seite weiter weg (der Platz ist
  umgezogen), sonst der Name des Knotens; das neue sechste Feld ist immer der Name des Knotens (der Tooltip
  zeigt ihn unter dem Flugmeister). Die NPC-ID zeigt die Seite nicht: sie bleibt weg. Ohne `TaxiNodes` baut
  `build_map.py` wie vorher aus AllTheThings.
- **Handliste:** die sechs Flugmeister von Hand in `tools/forever_transports.json` (Gyll, Nyse, Fyldren
  Moonfeather, Shyn, Thyssiana, Yugrek) sind alle Knoten der Tabelle und fallen weg; die Liste nimmt nur
  noch Flugmeister auf, wo kein Knoten steht. Zeppeline und Schiffe bleiben von Hand (keine Taxi-Knoten).

**Grund:** Nutzer 2026-11-10 auf acht Vorschläge, wie andere Werkzeuge ihre Daten sammeln (Empfehlung 1, 2, 3, 6
und 7): "ja mach deine empfehling". Vorschlag 6: die Flugpunkte aus `TaxiNodes` statt der Handliste.

**Folge:** Für 1.60.1.70888: 65 Flugpunkte statt 64 (Östliche Königreiche Allianz 17, Horde 13 statt 12;
Kalimdor Allianz 14 statt 15, Horde 17 statt 18, neutral 4 statt 2). Neu: Rog'mar, Riverglades (Horde),
Summit of Eternity und Tainted Foothills, Mount Hyjal (beide Seiten). Weg: die Druiden-Flugmeister von
Nighthaven (Silva Fil'naveth, Bunthen Plainswind). Versetzt: Light's Hope Chapel, beide Seiten, um gut 13 %
(die Tabelle steht bei 71,7/49,6 und 70,5/47,6, AllTheThings bei 81,6/59,2 und 80,2/57,0), Gadgetzan (Horde)
um 1 %. Nyse, Fyldren Moonfeather, Shyn und Thyssiana heißen jetzt nach ihrem Ort (AllTheThings nennt dort
keinen Flugmeister). Im Spiel zu prüfen: Light's Hope Chapel, Rog'mar, die beiden Hyjal-Punkte.

**Durchgesetzt durch:** `tools/tests/test_build_map.py::test_flight_points_from_taxinodes` (Seite, die
weggelassenen Knoten mit Grund, Zuordnung nach Seite und Abstand, dann nach ID, die Handliste nur ohne Knoten),
`::test_the_shipped_map_data_has_its_places` (jeder Flugpunkt mit Ort, Rog'mar dabei),
`tests/test_map_places.lua` (der Ort im Tooltip).

## D-103 Der N100 holt neue Client-Builds auch selbst, und ein Bericht "Neu in diesem Build"

**Datum:** 2026-11-10
**Entscheidung:** Ändert D-51: `tools/auto_data.py` hat einen zweiten Auslöser neben dem Export des PCs; wer den
neuen Build zuerst sieht, gewinnt (der andere findet den Branch oder den Versuch und baut nichts).
- **Der tägliche Blick:** hat der Export nichts zu bauen, fragt der Lauf höchstens einmal am Tag (Zeit, Antwort
  und Ergebnis in `~/addons/_auto/amisia-wago.json`) mit `tools/fetch_tables.py --latest` die API von
  wago.tools einmal nach dem neuesten `wowf`-Build. Ist er neuer als der Build der Daten auf main, auf keinem
  Branch und nicht versucht, lädt `tools/fetch_tables.py --version <build>` seine Tabellen (mit den Regeln
  von D-101: eine Anfrage nach der anderen, nichts doppelt), dann baut und prüft der Lauf genau wie beim
  Export. `auto_data.py` nennt keine Adresse der Seite und importiert den Lader nicht: er ruft ihn als
  Programm auf, wie `build.py tables`.
- **Nur vollständig:** steht im Manifest ein Fehler, oder fehlt eine Tabelle, die der letzte geladene Build
  hatte, oder gibt es kein Manifest, wird nichts gebaut. Das, ein Fehler im Netz und eine Antwort, die das
  Werkzeug nicht erwartet, enden still mit einer Zeile `wago.tools (täglich, <Zeit>): ...` in
  `~/addons/_auto/amisia-data.txt` (die Zeile bleibt unter dem nächsten Baubericht stehen); nie ein halb
  gebauter Branch. Der nächste Blick am nächsten Tag versucht es wieder; schon geladene Tabellen werden nicht
  wieder gefragt.
- **Ausschalten:** die Datei `~/addons/_auto/amisia-wago.off`, oder `AMISIA_AUTO_WAGO=0` in der Umgebung des
  Dienstes. `--look-now` schaut innerhalb des Tages.
- **Bericht "Neu in diesem Build":** `tools/build_diff.py` (`python3 tools/build.py diff [ALT NEU]`) vergleicht
  die Tabellen zweier Builds auf der Platte (Standard: der Build der Daten auf main gegen den neuesten), Zeilen
  nach ID, Zahlen als Zahlen mit Toleranz (ItemSparse 70862 gegen 70888: 8760 Zeilen anders als Text, 16 als
  Zahl), Spalten nur eines Builds nur genannt: Items (neu nach Qualität und Platz, geändert mit den Feldern),
  Quests (neu in `QuestV2`, jetzt in der Tabellenliste; Namen nur, wo Amisias Questdaten sie kennen),
  Dungeons, Bosse, der Dungeonfinder, Flugpunkte, die Zauber von Berufen und Talenten (Zählung und die ersten
  Einträge), jede Tabelle mit ihren Zahlen. Nach jedem automatischen Bau stehen seine ersten Zeilen am Ende von
  `amisia-data.txt`, der ganze Bericht in `~/addons/_auto/amisia-data-diff.txt`.
- **Nicht ins Repository:** der Bericht entsteht jederzeit neu aus den Tabellen auf der Platte, und der Branch
  wird nach main gemergt, wo sich ein Bericht pro Build nur anhäufen würde.
- Weiter gilt D-51: nichts wird automatisch gepusht, gemergt oder veröffentlicht.

**Grund:** Nutzer 2026-11-10 (wie D-102): "ja mach deine empfehling"; Vorschlag 7: der N100 holt neue Builds
selbst, und ein Bericht, was ein neuer Build bringt.

**Folge:** Der Timer `amisia-auto-data.timer` (systemd-Benutzertimer, alle 15 Minuten, Dienst mit
`/usr/bin/python3 tools/auto_data.py` aus dieser Arbeitskopie) bleibt unverändert. Ein Lauf mit Laden, Bau und
Prüfung dauert geschätzt 15 bis 20 Minuten (Laden gut 2 s je Tabelle, die Prüfung etwa 11 Minuten; Grenze des
Dienstes 45 Minuten). Der Bericht 1.60.1.70862 gegen 1.60.1.70888: 27 neue
Items (6 episch, 14 selten, 1 ungewöhnlich), 16 geändert (drei Schmuckstücke mit anderen Werten, Berdun's
Trusty Rifle Stufe 45), 5 neue Dungeons mit 34 Bossen, 2 geänderte Talentzauber; `QuestV2` und `TaxiNodes`
gab es im Export 70862 noch nicht.

**Durchgesetzt durch:** `tools/tests/test_auto_data.py` (höchstens einmal am Tag, neuer und nicht neuer, schon
gebaut, Fehler im Netz und beim Laden, fehlende Tabelle, kein Manifest, der Schalter, die Zeile im Statusbericht,
der Bericht neben der Statusdatei, nur über `fetch_tables.py`), `tools/tests/test_build_diff.py` (neu, entfernt,
geändert, Zahlen mit Toleranz, eine Tabelle nur in einem Build, Berufe ohne Klassenzauber),
`tools/tests/test_fetch_tables.py::test_latest_only_prints_the_newest_build`,
`tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites`.

## D-104 Daten per Nummer: erst die Datenprüfung, dann Quest-Scan und NPC-Scan, alles über das Scan-Archiv

**Datum:** 2026-11-10
**Entscheidung:** Amisia fragt den eigenen Client per Nummer nach Quests und NPCs (F-172, Spec
`docs/specs/2026-11-10-quest-und-npc-scan.md`); was er sagt, geht wie der Item-Scan über die SavedVariables in
das Scan-Archiv des N100 und mit dem nächsten Datenbau ins Addon.
- **Erst prüfen:** `/amisia selbsttest daten` fragt harmlos (nur lesen, gedrosselt, nicht im Kampf und nicht in
  einer Bosssperre) NPC-Namen über `C_TooltipInfo.GetHyperlink` und einen eigenen versteckten Tooltip (nie
  `GameTooltip`), Quests über `RequestLoadQuestByID`, ein eigenes Modell mit `SetCreature`, Vignetten, Quests
  auf der Karte, das Dungeonjournal und die Flugkarte; die Urteile ("ok", "retry", "none") stehen je
  Client-Build in `AmisiaDB.probe`. Der NPC-Scan richtet sich danach: "none" beendet ihn mit einer Zeile, ohne
  Urteil macht er erst eine Mini-Probe mit drei bekannten NPCs; der Quest-Scan liest den Quest-Tooltip nur bei
  "ok". Ein Urteil eines anderen Builds zählt nicht.
- **Quest-Scan** (`/amisia scan quests`): die Quests der Client-Tabelle `QuestV2` (die Liste baut
  `tools/build_scan_lists.py` nach `Data/ScanLists.lua`), 20 pro Sekunde (`tools.questRate`), halb so schnell
  nach fünf Zeitüberschreitungen in Folge, 4 s Wartezeit, zwei Versuche; Titel mit "<" am Anfang gelten als
  Platzhalter. Antworten die ersten 50 Quests eines Laufs alle nicht, endet er mit einer Zeile und zählt nicht.
- **NPC-Scan** (`/amisia scan npcs`): Phase A die NPCs, die unsere Daten nennen; Phase B die Nummernbereiche
  der neuen Forever-NPCs (aus den Nummern unserer Daten ab 200000: Häufungen mit höchstens 1000 Abstand, je 250
  Rand; Daten, kein Code), nur nach `W.Confirm` mit der Dauer. 5 pro Sekunde (`tools.npcRate`), ein zweiter
  Versuch nach 1 s, halb so schnell und noch einmal gefragt, wenn fünf bekannte NPCs in Folge leer bleiben.
  Nummern ohne Namen als Bereiche, damit nichts doppelt gefragt wird.
  Nachtrag 2026-12-23: Dungeon-Daten und Beutedaten nehmen den Scan über dieselbe Funktion (`build_dungeons.boss_scan`).
  Seit Build 1.60.1.71619 nennt der Raid-Erfolg Sonya Darkhallow nur noch als Begegnung, nicht mehr als NPC; ohne den
  Scan fehlte sie in `BisData.lua`.
- **Gespeichert** wird kompakt in der Sprache des Clients (`loc` einmal je Scan; ein Sprachwechsel, solange
  Zeilen der anderen Sprache warten, wird abgelehnt), nie im Kampf und nie in einer Instanz gefragt, nichts
  gesendet, keine neue Nachricht. Nur ein Scan per Nummer läuft zur Zeit, und nicht neben dem Item-Scan.
- **Archiv und Aufräumen (D-34):** `tools/scan_archive.json` hält `quests`, `quest_none`, `npcs`, `npc_empty`
  je Sprache (ein deutscher Titel ersetzt nie einen englischen); der Marker `Data/ScanDone.lua` bekommt `QL`,
  `QE`, `NL`, `NE`, und `Collect/ScanTrim.lua` nimmt genau das aus der Datei. Ohne Scans bleiben Archiv und
  Marker Byte für Byte wie vorher.
- **Was die Builds daraus nehmen:** die Stufe, wo die Daten keine haben (`build_dungeonquests.py` nach den
  eigenen Beobachtungen, die Questquellen von `build_gear.py`), die Art einer Quest, wo das Questlog keine
  lehrte (`QT` der Ausrüstungsdaten), die Titel und Namen in der Sprache des Scans (`Data/ScanNames.lua`; das
  Addon zeigt sie, wo die Daten nur den englischen Namen haben: Questtitel, Bossnamen der Seite Dungeons,
  Questgeber; die englischen Namen bleiben Schlüssel), und die Nummer eines Bosses, die keine Quelle kennt
  (`build_dungeons.py`): ein gescannter NPC, dessen Name der Name der Begegnung in der Sprache des Scans ist.
  Der Client nennt Tooltips nur in seiner Sprache; bei einem deutschen Scan kommt der deutsche Name der
  Begegnung aus `DungeonEncounter` in deDE (`python3 tools/build.py tables --tables DungeonEncounter --locale
  deDE`, neu `--locale` an `build.py tables`; ändert D-101 "nur enUS" für diese eine Tabelle), bei mehreren
  gleichnamigen der nächste an den anderen Bossen des Dungeons. Rares ohne Begegnung (Gill, Umbra, Zin'aka in
  der Drowned City) haben keinen deutschen Namen in einer Tabelle: dafür braucht es einen englischen Client
  oder eine Sichtung.

**Grund:** Nutzer 2026-11-10 auf acht Vorschläge, wie andere Werkzeuge ihre Daten sammeln (wie D-102, D-103):
"ja mach deine empfehling"; die Vorschläge 1 ("Probe im Selbsttest: zeigt, ob NPC-Namen und Quests per Nummer
auf Forever funktionieren"), 2 ("Quest-Scan per Nummer: deutsche Titel, Stufe und Art aller 6626 Quests. Heute
fehlt bei vielen Quests die Stufe") und 3 ("NPC-Scan per Nummer: deutsche NPC-Namen und die Nummern der Bosse
und Rares, die wir nur vom Namen kennen"). Dass NPC-Namen per Nummer auf Forever gehen, hat öffentlich niemand
bestätigt; darum gehört die Prüfung dazu, und beide Scans schalten sich still ab, wenn der Client nicht antwortet.

**Folge:** Heute ohne Stufe: 482 von 527 Dungeonquests, 745 von 748 Questquellen der Ausrüstung; `QuestData.lua`
hat kein Feld für die Queststufe (nur die Mindeststufe, vollständig) und bekommt keins. 2133 NPCs unserer Daten
haben nur englische Namen (Phase A, etwa 8 Minuten bei 5 pro Sekunde); Phase B 34814 Nummern in 11 Bereichen
(bis zu knapp 4 Stunden bei zwei Abfragen je Nummer); der Quest-Scan 6626 Quests (etwa 6 Minuten). Neue Dateien
`Data/ScanLists.lua` (etwa 12 KB) und `Data/ScanNames.lua` (leer bis zum ersten Scan), beide lazy. Im Spiel nicht
geprüft: ob der Client die Namen nennt, wie schnell, und ob ungesehene NPCs gehen (Offene Fragen der Spec).

**Durchgesetzt durch:** `tests/test_selftest_data.lua` (sofort, spät, nie, geheim, Kampf, ohne Funktionen,
Urteile gespeichert), `tests/test_scan_quests.lua` (Takt, Zeitüberschreitung, Platzhalter, fortsetzen,
anhalten, die 50 ohne Antwort, Kampf, Instanz, Sprache, die Seite Werkzeuge), `tests/test_scan_npcs.lua`
(Phase A, zweiter Versuch, langsamer bei leeren, fortsetzen, die Frage vor Phase B, Bereiche, Mini-Probe,
Kampf, Instanz, eigener Tooltip), `tests/test_scan_trim_ids.lua` (Aufräumen je Sprache, Bereiche),
`tools/tests/test_scan_ids.py` (Archiv je Sprache, Marker, Aufräumen im Addon, Listen und Namen, die Builds
mit Stufen, Arten und Boss-Nummern, ein leerer Teil ändert nichts), `tools/tests/test_scan_archive.py::test_the_committed_marker_is_current`.

Nachtrag 2026-11-10 (Datenprüfung des Nutzers im Spiel, Client 1.60.1.70862, deDE, Berichte vom 2026-11-10 21:03 bis 21:05):
- **NPC per Nummer geht**, auch für neue Forever-NPCs: der Name kommt sofort oder beim zweiten Fragen nach 1 s, über `C_TooltipInfo.GetHyperlink` wie über den eigenen Tooltip; zehn hintereinander: 5 sofort, alle nach 1 s, keiner ohne Namen. Die Zeilen: Name, eine Titelzeile ohne spitze Klammern, wo der NPC eine hat ("Ragefire-Häuptling"), "Stufe ?? (Elite)", die Art ("Humanoid"). Der Scan speichert deshalb seit 2.74.1 je NPC `Name, Titel, Rang, Art` (Rang = das Wort in der Klammer der Stufenzeile, so sind Rares am Rang zu erkennen); Zeilen eines älteren Scans fragt er neu (`scan.npcs.v = 2`).
- **Quest per Nummer geht**: `QUEST_DATA_LOAD_RESULT` nach 0,0 bis 0,2 s, Titel deutsch, `GetQuestDifficultyLevel` ist die Queststufe (33, 11, 18, 40), der Tag nur bei Dungeonquests (81); `C_QuestLog.HaveQuestData` und `GetQuestLevel` gibt es auf diesem Client nicht (beide waren schon wahlweise). Der Quest-Tooltip nennt die Ziele als Text.
- **Modell per Nummer geht**: `SetCreature` setzt ein Modell auch für eine nie gesehene Kreatur; `GetModelFileID` bleibt nil, `GetDisplayInfo` nennt die Anzeige-ID (260042 -> 142144). Das Urteil der Prüfung zählt seit 2.74.1 die Anzeige-ID.
- `C_QuestLog.GetQuestsOnMap` liefert Quests mit Ort (8 auf Karte 2548), `C_TaxiMap.GetTaxiNodesForMap` 36 Knoten ohne offene Flugkarte; das Dungeonjournal ist leer (`EJ_GetNumTiers` 0), Vignetten waren keine da.
- Die Gruppen-Prüfung: `C_PartyInfo.DoCountdown`, `AcceptGroup`, `SetPartyAssignment`, `SetLootThreshold` und die `C_PartyInfo`-Formen von `SetLootMethod`/`GetLootMethod` sind da, die gleichnamigen globalen Funktionen und `PickupContainerItem` (global) nicht. Die Prüfung meldet zwei Schreibweisen einer Funktion seit 2.74.1 als eine.

## D-105 Questgegenstände aufräumen: drei Gruppen, gelöscht wird nur, was sicher ist

**Datum:** 2026-11-10
**Entscheidung:** Amisia sagt je Questgegenstand der Taschen, ob er noch gebraucht wird (F-173, Spec
`docs/specs/2026-11-10-questgegenstaende.md`, Module `Gear/QuestItems.lua` und `Gear/QuestItemsWindow.lua`), in
drei Gruppen, und löscht nur aus der ersten:
- **Sicher überflüssig**: (1) der Gegenstand startet eine Quest (der Quest-Vermerk des Taschenplatzes,
  `C_Container.GetContainerItemQuestInfo`, oder die Client-Tabelle ItemSparse, Art S der Daten), die dieser
  Charakter abgeschlossen hat; oder (2) Amisia sah auf diesem Account, dass er zu Quest Q gehört (am Abgabefenster
  verlangt, oder Gegenstandsziel von Q im Questlog und dem Gegenstand der Tasche nach Namen zugeordnet), und Q ist
  abgeschlossen; jeweils nur, wenn keine andere bekannte, nicht abgeschlossene Quest den Gegenstand nutzt (auch
  keine der anderen Fraktion).
- **Wahrscheinlich überflüssig**: jede Quest, die die Daten nennen (AllTheThings; die Art O der Datei, die vom Konto
  des Autors stammt, zählt hier wie Daten), ist abgeschlossen oder laut Questdaten nichts für diesen Charakter
  (Fraktion, Klasse, Volk).
- **Unklar**: keine Quest bekannt, oder eine genannte Quest ist weder abgeschlossen noch im Log (z. B. abgebrochen:
  sie würde wieder gebraucht).
- Gar nicht angeboten ("noch gebraucht"): eine genannte Quest steht im Log, oder der Gegenstand startet eine Quest,
  die der Charakter nicht gemacht hat. Abgeschlossen heißt nur der Vermerk des Spiels
  (`C_QuestLog.IsQuestFlaggedCompleted`), erst nach dem ersten `QUEST_LOG_UPDATE` der Sitzung; eine wiederholbare
  Quest (Daten-Markierung R) gilt nie als abgeschlossen. "Behalten" (je Account, `AmisiaDB.questItems.keep`) nimmt
  einen Gegenstand aus dem Angebot, bis es zurückgenommen wird.
- Nur Gegenstände der Klasse Quest (12) oder mit dem Quest-Vermerk des Taschenplatzes, nie Waffen, Rüstung,
  Schlüssel oder Angelegtes, nur die Taschen 0 bis 4.
- **Löschen** nur im Klick des Spielers (die Frage `W.Confirm`, ohne sie nur mit `quests.itemNoAsk`), ein Stapel je
  Klick, nie im Kampf oder in der Bosssperre, nie wenn die Maus etwas hält oder Bank, Briefkasten, Händler, Handel
  oder Gildenbank offen sind; direkt davor neu bewertet, dann den Platz aufnehmen, `GetCursorInfo` muss genau
  diesen Gegenstand nennen, dann `DeleteCursorItem`; sonst Maus leeren und eine Zeile. Erst die Taschenmeldung
  bestätigt das Löschen. Eine Ablehnung des Spiels (`ADDON_ACTION_FORBIDDEN`/`_BLOCKED` für Amisia) schaltet das
  Löschen bis zum nächsten Login ab und sagt es einmal. Nichts wird gesendet, keine Nachricht.

**Grund:** Nutzer 2026-11-10: "... wirklich 100 % sicher ist, dass die Items gelöscht werden können ..."; auf den
Vorschlag der drei Gruppen: "Ja, so bauen". Sicher ist nur, was das Spiel selbst sagt oder dieser Account selbst
sah; die Daten können fehlen oder irren (eine zweite Quest am Gegenstand, die keiner kennt), darum löscht Amisia aus
"wahrscheinlich" und "unklar" nie, auch nicht auf Wunsch.

**Folge:** Die Daten (`Data/QuestItemData.lua`, `tools/build_questitems.py`, 40 KB) verbinden für Build
1.60.1.70888 2332 Gegenstände mit Quests: 344 mit S (ItemSparse), 1994 mit D (AllTheThings: Provider der Quest,
`qi`/`qis`, Provider der Ziele), 0 mit O (noch keine eigene Beobachtung); 210 mit mehr als einer Quest. Ob Forever
Addons `DeleteCursorItem` im Klick erlaubt, ist ungeprüft: der Selbsttest nennt die Funktionen, die Ablehnung ist
abgefangen. `tools/att_data.py` liefert je Quest `items`; die eigenen Zuordnungen kommen über die SavedVariables in
`tools/quest_item_archive.json` (bleiben für immer, das Addon kürzt auf 2000).

**Durchgesetzt durch:** `tests/test_quest_items.lua` (jede Gruppe, Startquest aus Taschenplatz und Daten,
Abgabefenster und Questlog, die O-Art der Datei nur wahrscheinlich, andere Fraktion, wiederholbar, vor der Antwort
des Spiels, Rüstung, Schlüssel, Bank, Stapel, Ladungen, Abgabe bei offenem Fenster, Behalten, Frage und Klick,
Kampf, Bosssperre, Maus, Bank und Briefkasten, weg, nicht mehr sicher, falscher Gegenstand, Taschenmeldung ja und
nein, Ablehnung, ohne Nachfrage, nächster sicherer, Tooltip, Zahl der Seite Quests, Befehl, Platz, Aufräumen des
Schlüssels), `tools/tests/test_build_questitems.py` (Client-Tabellen, eigene Zuordnungen, Archiv, Arten, nur
Questklasse, Datei), `tools/tests/test_att_data.py::test_the_items_a_quest_works_with`, `tests/ui_scene.lua`
(Fenster `questitems`).

**Nachtrag 2026-12-30:** Ist die Seite Quests ausgeschaltet (`quests.enabled`), weiß niemand, welche Quest wiederholbar ist. Dann ist nichts "sicher überflüssig",
sondern höchstens "wahrscheinlich" (`tests/test_quest_items.lua`).

## D-106 Ein Dungeon je Flügel: das Scharlachrote Kloster als vier Dungeons, eine Regel für alle Instanzen mehrerer Dungeons

**Datum:** 2026-11-10
**Entscheidung:** Eine Instanz, deren Flügel eigene Dungeons sind (die Fakten nennen `part` und `att_wing`), wird
in allen Daten und im Addon als mehrere Dungeons geführt (F-174); das Scharlachrote Kloster ist vier: `smgy`
"Scarlet Monastery: Graveyard", `smlib` "...: Library", `smarm` "...: Armory", `smcath` "...: Cathedral", Teil
"Scarlet Monastery", die Flügel von AllTheThings ("Graveyard", "Library", "Armory", "Cathedral").
- **Bosse:** jeder Dungeon behält aus der Reihenfolge des Spiels (`DungeonEncounter` der Karte) nur die Bosse,
  deren NPC bei AllTheThings unter seinem Flügel steht (`build_dungeons.client_facts`; vorher `false` für die andere
  Hälfte von Blackrock Spire und eine gemeinsame Reihenfolge). Ein Boss ohne Begegnung (Scarlet Commander Mograine)
  kommt wie in F-170 aus den Item-Daten und `bossNames` dazu, in seinem Flügel (Kathedrale). Die Seltenen des
  Friedhofs (Ironspine, Azshir the Sleepless, Fallen Champion) stehen wie bisher als Bosse mit Beute dort; ein
  Merkmal "selten" gibt es weiter nicht.
- **Beute** (`build_gear.Places.split`): eine Quelle der Instanz geht an den Flügel des NPCs (AllTheThings'
  Kopfzeile), sonst des Bossnamens (NPCs und Begegnungen der Instanz), eine Seite der Dropchancen eines Flügels an
  ihren Namen ("Scarlet Monastery - Armory" ist der Alias), Trash und unbekannte Namen (Scorn) an den ersten Flügel
  der Fakten. Die Zonen-Drops behalten den Namen der Instanz ("Trash (Scarlet Monastery)").
- **Quests** (`Places.quest_wings`, eine Regel für die Item-Daten und `DungeonQuestData.lua`): die Kopfzeile von
  AllTheThings, unter der die Quest steht; sonst jeder Flügel, dessen Boss ein Questziel nennt (`targets`: die NPCs
  der `objective`-Provider), in der Ordnung der Fakten; sonst der erste Flügel. Feld 11 und die Quelle der
  Item-Daten nennen den ersten. Kloster: Friedhof 1051, 1113 (Hearts of Zeal: keine Kopfzeile, kein Bossziel, also
  der erste Flügel); Bibliothek 1048, 1049, 1050, 1053, 1160, 1951; Waffenkammer und Kathedrale 1048, 1053 (beide
  nennen Loksey, Herod, Mograine und Whitemane).
- **Stufen:** die Spannen des Bildschirmfotos des Nutzers (Friedhof 30-38, Bibliothek 33-41, Waffenkammer 36-44,
  Kathedrale 38-46; Quelle `screenshot:sm`); der Client hat eine `LFGDungeons`-Zeile mit Stufe 30 für das Ganze, sie
  gilt als `lvl` für alle vier (kein "differs"). AllTheThings nennt je Kopfzeile nur eine Stufe (25, 28, 35, 37),
  keine Spanne: nicht übernommen.
- **Schlüssel:** The Scarlet Key (7146) für Waffenkammer und Kathedrale, `required`/`door`; laut AllTheThings liegt
  er in Doan's Strongbox in der Bibliothek nach Arcanist Doan.
- **Name:** `wing` (englisch) und `part_area` (796, das Gebiet der Karte 189) in den Fakten; das Addon zeigt
  "<Name des Gebiets im Client>: <Flügel übersetzt>" ("Scharlachrotes Kloster: Friedhof"), ohne Gebietsnamen den Teil.
  Ein Ladebild, ein Eingangs-Pin (I:189) für alle vier; die Raid-IDs nennen die Karte, also den Teil.
- **Im Spiel** (eine Karte 189, ein Gebiet, keine Unterzone in einer Tabelle): bis zum ersten Kill nach dem Betreten
  rät `R.Here()` den ersten Flügel ohne Kill im Lauf und nennt alle als Kandidaten (Seite: alle "Hier bist du";
  Leiste: der Name der Karte, die Bosse aller Flügel unter ihren Namen); der Kill sagt den Flügel (`run.here`, bis
  zum nächsten echten Betreten, über `/reload` und Login hinweg). Der Lauf von `Runs.lua` bleibt einer je Karte, jeder
  Flügel zählt seine eigenen Begegnungen. Die Uhr (`RunTimes.lua`): der erste Kill entscheidet ihren Flügel; sein
  letzter Boss beendet sie; die nächste startet beim ersten Kampf eines neuen Betretens, wenn jeder Flügel mit
  einem Kill fertig ist; ein Kill eines anderen Flügels, während eine Uhr mit Kills läuft, beendet sie
  "nicht beendet" und startet die des anderen ab dem ersten Kampf dieses Betretens.
- **Gespeichert:** Schritt 6 von `Core/Migrate.lua` (`ns.MigrateSplitDungeon(db, "sm", "Scarlet Monastery")`):
  `runTimes.inst.sm` geht an die Flügel (ein Lauf und die Bestzeit an den Flügel ihres letzten Kills mit nur dessen
  Zwischenzeiten, beendet nur, wenn dessen letzter Boss dabei ist; die Bestzeit je Boss an den Flügel des Bosses;
  ein Lauf ohne Kill fällt weg), eine laufende Uhr an den Flügel ihres letzten Kills (sonst den ersten),
  `settings.bis.dungeon` und `map.quests` an den Friedhof. Ohne Fakten (nicht Forever) ändert der Schritt nichts;
  ein nie verschobener Schlüssel "sm" bleibt lesbar und stört nichts. `bis.chars[...].run.here` ist neu (ein Schlüssel,
  beim Laden geprüft).

**Grund:** Nutzer 2026-11-10 mit einem Bildschirmfoto der Dungeonliste eines anderen Addons: "es muss 4 kloster
geben". Im Spiel sind die Flügel eigene Instanzen hinter eigenen Türen mit eigener Stufe; ein Dungeon mit sieben
Bossen passte weder zur Stufe noch zur Lauf-Zählung (der letzte Boss der Kathedrale beendete einen Lauf des
Friedhofs nie). Blackrock Spire hatte dasselbe Problem halb gelöst (eine Reihenfolge für beide Hälften: "n/14",
Lower endete nie, die Beute der oberen Bosse aus AllTheThings stand unter Lower); eine Regel für beide.

**Folge:** Annahmen (nicht gefragt): Schlüssel ohne Unterstrich (`smgy` usw., wie `lbrs`; die Fakten erlauben nur
`[a-z0-9]`); Quests mehrerer Flügel in jedem, unplatzierte im ersten; Trash und Scorn im ersten Flügel; jeder Flügel
eine eigene Instanzkopie derselben Karte (die Tabellen zeigen eine Karte, ein Gebiet, eine LFG-Zeile; ob der Client
beim Betreten eine Unterzone nennt, ist ungeprüft und wird nicht genutzt). Blackrock Spire ändert sich mit: Lower 9,
Upper 5 Bosse, die Beute der oberen Bosse (Drakkisath, Rend, The Beast, Emberseer, Gyth, Solakar) nur noch unter
Upper, "General Drakkisath's Demise" (5102) unter Upper; alte Zeiten von Lower mit Zwischenzeiten oberer Bosse
bleiben, die Zeilen zeigen sie nicht mehr. Das ersetzt in D-100 den Satz "die Reihenfolge selbst bleibt für beide
gleich" und "das Scharlachrote Kloster braucht keine Teilung".

**Durchgesetzt durch:** `tools/tests/test_build_dungeons.py` (vier Flügel mit Stufen, Kopfzeilen, Reihenfolge,
Begegnungen, NPCs und Schlüssel; nichts verloren gegenüber `tools/tests/fixtures/scarlet_monastery_2026-11-10.json`:
Bosse, NPCs, Beute je Boss, Quests; die Hälften von Blackrock Spire ohne gemeinsame Bosse),
`tools/tests/test_build_gear.py` (jede Quelle in ihrem Flügel, die Questregel), `tools/tests/test_build_dungeonquests.py`
(Quests unter einer Kopfzeile und nach Bossziel, die echten Quests des Klosters), `tools/tests/test_att_data.py`
(Kopfzeile und Ziele einer Quest), `tools/tests/test_build_bis.py`, `tests/test_scarlet_wings.lua` (vier Karten, Namen,
Schlüssel, Beute, Quests, Quellen, Kandidaten vor dem Kill, Flügel danach, `/reload`, Uhr je Flügel, Leiste,
Migration, alte Bestzeit), `tests/test_boss_portraits.lua`, `tests/ui_scene.lua` (`dungeonbar-wings`).

## D-107 Ausrüstung ohne bekannte Quelle: zuschaltbar, aus von Haus aus; Questbelohnungen des Quest-Scans als Quelle

**Datum:** 2026-11-10
**Entscheidung:**
- **Questbelohnungen als Quelle:** Der Quest-Scan (D-104) fragt, wo die Datenprüfung es fand (`probe.questReward`
  "ok"), je Quest die Belohnungen und die Auswahl (`GetNumQuestLogRewards`/`GetQuestLogRewardInfo`,
  `GetNumQuestLogChoices(id, false)`/`GetQuestLogChoiceInfo`, die Nummer aus dem sechsten Wert, sonst aus
  `GetQuestLogItemLink`), dazu Geld und EP (`probe.questXP`). `build_gear.py` macht daraus eine Questquelle für
  jedes Item, das noch keine Questquelle hat (AllTheThings oder der Sammler): AllTheThings' Eintrag der Quest,
  wo es sie kennt (Stufe, Fraktion, Klasse), sonst den des Sammlers, sonst Titel und Stufe des Scans ohne
  Fraktion. Hat ein Item schon eine Questquelle, bleibt es bei ihr (kein zweiter Eintrag derselben Quest in
  einer anderen Sprache). Die EP füllen nur Lücken in `AmisiaDB.questxp`; Geld und EP haben in den Daten
  kein Feld und bleiben im Archiv. Nennt der Client für jede Quest dieselben Items, übergeht er die
  Questnummer: die Probe sagt dann "geht nicht", der Scan hört nach fünf gleichen auf, Belohnungen zu speichern.
- **Ausrüstung ohne bekannte Quelle** (F-175): `build_gear.py` schreibt die gescannte Ausrüstung, die keine
  Quelle nennt, nach `Data/GearNoSource.lua` (lazy `GEAR_NOSRC`; die Spalten von `GearData.lua`s `I` ohne
  Quellen, `ST`, `N`, `IC`). Weg fallen: ein Item, das irgendeine Quelle nennt (es steht in `GearData.lua` oder
  fiel dort wegen seiner Quelle weg, etwa ein Raid), keine Ausrüstung (Platz, Klasse), Qualität unter
  Ungewöhnlich, ein Test- oder Platzhaltername (`NOSRC_JUNK`: "test"/"testing" als Wort, "Template",
  "Placeholder", "[DNT]", "DNT", "NYI", "[PH]", "PH" als Wort, "DEPRECATED", "Monster - ", "UNUSED", "QA...",
  "zz...", "(OLD)", "OLD ...", eine Zahl mit "Green"/"Blue"/"Purple"/"Epic"/"White" am Anfang wie "63 Green
  Rogue Belt"; dazu `is_junk` und `TEST_ITEMS` der Gear-Daten), Classic-Ausrüstung über Gegenstandsstufe 65
  (alte Raid-Beute, die der Client behält) und ein Item ohne einen Wert, den der Planer wertet. Eine
  Mindeststufe 0 ist kein Grund: die Stufe des Planers ist dann die Gegenstandsstufe weniger fünf (1 bis 60).
  Für den Build vom 2026-11-10: 1670 Items (1027 neue Forever-Items), 189 KB Text; weg fielen 215 Test- und
  Platzhalternamen, 1277 unter Ungewöhnlich, 396 alte Raid-Ausrüstung, 118 ohne gewerteten Wert, 39 mit einem Platz,
  aber ohne Waffen- oder Rüstungsklasse.
- **Im Planer:** nur die Vorschläge eines Platzes. Am Ende steht "+ N weitere ohne bekannte Quelle", wenn
  solche Items die Filter der Liste bestehen (Stufenbereich, Platz und Waffenplan, Waffen- und Rüstungsart der
  Klasse, Klassenmaske, eigene Ausschlüsse, Spielstil: keine Schalter außer "Jetzt holbar", das nur den Ruf
  prüft; wie `PS.Passes` für ein Item ohne Quellen) und für die Spezialisierung etwas werten. Ein Klick (die
  Einstellung `bis.noSource`, aus von Haus aus; auch unter "Optionen") zeigt sie nach Zuwachs zwischen den
  anderen (jede Liste behält ihre Ordnung), jedes mit "Quelle unbekannt" und einem grauen "?" ohne
  Klickziel; die Zeile heißt dann "ohne bekannte Quelle ausblenden". Die Datei wird gebaut, sobald der Planer
  Vorschläge zeigt (für die Zahl); erst dann finden `Gear.Item`, `Gear.ScannedStats`, `Gear.ScanName` und
  `Gear.ScanIcon` auch ihre Zeilen. Eine Datei eines anderen Builds als `GearData.lua` (anderer Stempel `built`)
  bleibt ungenutzt, eine Nummer beider Dateien zählt als die mit Quelle. Wünsche ohne Quelle zeigen "Quelle
  unbekannt".
**Grund:** Nutzer 2026-11-10: der Dolch "Schattenlichtathame" (274998, Twilight Commander Zarmok in Krol'dok
Stronghold) fehlte in den Vorschlägen der Waffenhand ("gibt bestimmt noch mehr items"); Amisia kannte seine
Werte aus dem Scan, aber keine Quelle, und plant nach D-59 nur mit Quellen. Von etwa 9000 gescannten
Ausrüstungsteilen ab Ungewöhnlich fehlten etwa 2700 in den Daten, etwa 1100 davon neue Forever-Items, die keine
erlaubte Quelle kennt. Auf den Vorschlag "Questbelohnungen per Nummer, sonst zuschaltbar" sagte der Nutzer
"kannst du nicht herausfinden woher die sind ansonsten ja zuschaltbar". Aus von Haus aus, weil D-59 weiter
gilt: geplant wird, was man gezielt bekommt; ein Item ohne Quelle kann eine Testbeute, ein Weltdrop oder
eine Belohnung sein, die es nicht mehr gibt. Wer es sehen will, schaltet es zu und sieht, dass die Quelle
fehlt. Bossbeute lernt Amisia weiter aus eigenen und Gilden-Kills (der Sammler).
**Folge:** Das erweitert D-59 (F-132): Ziele, Tabelle, Sets, Simulation und Tooltip-Ziele planen weiter nur mit
Quellen; nur die Vorschläge zeigen auf Wunsch, was keine Quelle hat. Das kostet bei jedem Login 189 KB
wartenden Text und, sobald der Planer Vorschläge zeigt, etwa 660 KB gebaute Tabellen (gemessen mit lupa, Lua 5.1;
zum Vergleich `GearData.lua`: 878 KB Text, 3,6 MB gebaut). Etwa 640 der 1670 Items heißen wie
PvP-Rangausrüstung ("... des Marschalls", "Erstklassige ..."); ihnen fehlt eine Quelle der Ränge (offen).
Bekommt ein Item später eine Quelle (ein Kill, eine gescannte Questbelohnung, ein neueres AllTheThings), steht
es nach dem nächsten Datenbau normal in `GearData.lua` und nicht mehr in `GearNoSource.lua`. Annahme (nicht
gefragt): Einhänder in der Schildhand zählen nicht mit (ihr Zuwachs wäre der der Waffenhand); die Suche nach
Namen findet sie nicht (eine ID oder ein Link in der Suche geht wie bisher).
**Durchgesetzt durch:** `tests/test_gear_nosource.lua` (Zeile, Klick, Ordnung, Markierung, Tooltip, Filter,
Spielstil, Waffenplan, Einstellung, Optionen, Wunsch, fremder Build, Nummer beider Dateien),
`tests/test_selftest_data.lua` (Abschnitt, beide Formen, alle Zeilen, Urteile, Client ohne Questnummer, ohne
Funktionen), `tests/test_scan_quests.lua` (Layout 2, alte Zeilen neu, ohne Urteil wie bisher, gleiche Items,
EP nur in Lücken), `tools/tests/test_build_gear.py::test_scanned_rewards_become_quest_sources_where_none_is_known`,
`::test_an_empty_scan_part_changes_nothing`, `::test_no_source_rules`,
`::test_an_item_that_gets_a_source_leaves_the_no_source_file`, `tools/tests/test_scan_ids.py`.

Nachtrag 2026-11-10 (Datenprüfung des Nutzers mit 2.75.0, Client 1.60.1.70862, deDE, 23:54):
- **Questbelohnungen per Nummer gehen.** Die globalen `GetNumQuestLogRewards`, `GetQuestLogRewardInfo`, `GetNumQuestLogChoices`, `GetQuestLogChoiceInfo`, `GetQuestLogItemLink`, `GetQuestLogRewardMoney` und `GetQuestLogRewardXP` sind da und nehmen die Quest-Nummer an. Für Quest 153 nannten sie die drei Auswahl-Items 3511, 5944 und 12295, genau wie unsere Daten; das Item steht als sechster Wert von `GetQuestLogChoiceInfo`.
- **Quest-EP per Nummer geht** (65: 1350, 132: 675, 95775: 8450, 153: 1050).
- `GetNumQuestLogRewardSpells`/`GetQuestLogRewardSpell` gibt es nicht; `C_QuestInfoSystem.GetQuestRewardSpells` und die Währungsfunktionen sind da und liefern für die Proben nichts. Der Quest-Tooltip nennt unter "Anforderungen:" nur die Anzahl, keinen Itemnamen und keine Belohnung.
- **Modell per Nummer:** auch für nie gesehene Kreaturen (`GetDisplayInfo` 142144 für 260042).
- Der Quest-Scan im Layout 2 lief danach an: beim Speichern um 23:55 waren 1083 Quests gefragt, 190 mit Belohnung, 1076 mit EP.

## D-108 Twitch und Discord des Autors in der Fußzeile, Link zum Kopieren

**Datum:** 2026-11-10
**Entscheidung:** In der Fußzeile des Hauptfensters stehen rechts zwei kleine Symbole, Twitch und Discord des Autors (`T.LINKS`: `https://www.twitch.tv/mrvulo`, `https://discord.gg/mxhvFBSXSf`), links davon wie bisher Ansicht und Version. Ein Klick öffnet das kleine Fenster `AmisiaLinkFrame` (`W.ShowLink`) mit dem Link in einem Feld, markiert für Strg+C; Tippen stellt den Link wieder her, Enter und Escape schließen. Der Client öffnet keinen Browser, deshalb das Kopieren.
- Die Symbole (`Media/Icons/ui/twitch.tga`, `discord.tga`, 64 x 64, weiß, hier getönt) und die Links stammen aus dem eigenen Addon des Autors; sie sind nicht von `tools/make_ui_icons.py` erzeugt.
- Das ändert nichts an der Regel "keine Links zu Fanseiten oder fremden Datenseiten" (Nutzer 2026-10-05): es sind die eigenen Kanäle des Autors.

**Grund:** Nutzer 2026-11-10 mit einem Bild der beiden Symbole: "können wir discord und twitch symbole und links wie in VuloForeverUI adden".

**Folge:** Eine neue Textur braucht nach dem Release einen ganzen Neustart des Spiels. Annahme (nicht gefragt): die Fußzeile des Hauptfensters als Ort (wie im anderen eigenen Addon), nicht die Seite "Über und Befehle".

**Durchgesetzt durch:** `tests/test_links.lua` (beide Symbole rechts in der Fußzeile, Reihenfolge, Klick zeigt den Link, Tippen stellt ihn wieder her, Enter und Escape schließen), `tests/ui_scene.lua` (`linkwindow`), `tools/tests/test_contracts.py::test_no_links_to_fan_sites` (genau diese zwei Links, nur in `T.LINKS`; sonst weiter nur die erlaubten Hosts).

## D-109 Dungeonquests aus dem eigenen Quest-Scan: der Text nennt genau einen Dungeon

**Datum:** 2026-11-11
**Entscheidung:** `tools/build_dungeonquests.py` setzt eine gescannte Quest (D-104) mit dem Tag Dungeon oder
Schlachtzug ("D", "R"), die keine Quelle in einen Dungeon setzt, in den Dungeon, den ihr Titel oder ihr Ziel
nennt (F-177, Spec `docs/specs/2026-11-11-dungeonquests-aus-scan.md`). Das gilt für alle Dungeons und Raids;
eine Quest, die eine Quelle schon in einen Dungeon setzt, bleibt, wo sie ist.
- **Namen:** je Dungeon sein Name und seine Aliase aus `tools/forever_dungeons.json`, die Namen der Tabellen
  Map (nach Instanz) und LFGDungeons in Englisch und Deutsch, je Boss sein englischer Name, sein Name aus
  DungeonEncounter in deDE und der Name seines NPCs aus dem NPC-Scan; die deutschen Namen der Flügel
  (Friedhof, Bibliothek, Waffenkammer, Kathedrale) zählen nur neben dem Namen ihrer Instanz. Nicht als Name:
  ein Dungeonname, der auch eine Karte außerhalb jeder Instanz benennt ("Dalaran"); ein Bossname mit Artikel
  ("Die Sieben", "Das Gewölbe", "Der Verlassene"); ein Bossname aus einem Wort, den der deutsche Client
  übersetzt ("Zunder", "Plünderung", "Erdrutsch": gewöhnliche Wörter). Ein Ein-Wort-Name zählt nur, wo beide
  Sprachen ihn gleich schreiben (ein Eigenname: "Onyxia", "Noxxion").
- **Vergleich:** Wort für Wort, ganze Wörter, ohne Groß- und Kleinschreibung, nach einem leichten deutschen
  Stamm (bis zu zwei Endungen -ses, -es, -en, -er, -em, -e, -n, -s, der Stamm behält vier Buchstaben):
  "des Gefängnisses von Alcaz", "der Unteren Schwarzfelsspitze", "Varrox Bleakhoofs Kopf". Ein längerer Name
  schlägt einen kürzeren in ihm.
- **Genau einer:** Ein Dungeon genannt: gesetzt. Zwei verschiedene: nicht gesetzt. Nur eine Instanz mehrerer
  Dungeons ("Scharlachrotes Kloster", "Schwarzfelsspitze") ohne Flügel und ohne Boss eines Flügels: nicht
  gesetzt, kein Flügel wird geraten; mit dem Namen eines Flügels oder dem Boss eines Flügels: dieser Flügel.
  Keiner genannt: nicht gesetzt. Die Zahlen stehen im Protokoll des Baus, jede nicht gesetzte Quest mit Grund in
  `~/addons/_cache/dungeonquest_scan_report.txt`.
- **Was die Quest trägt:** Kennt eine Quelle sie (mit Geber, Ort, Fraktion), bekommt sie nur den Dungeon. Sonst:
  die Stufe des Scans, das Ziel ohne die Liste "Anforderungen:", Belohnungen und Auswahl als Feld 12, die EP des
  Scans (Feld 23, auch für alle anderen Quests ohne Wert), Feld 24 `true`; kein Geber, kein Ort, keine
  Mindeststufe; als Name "Quest <Nummer>" oder der Titel eines englischen Scans. Den Titel zeigt das Addon wie
  sonst: den des Clients, sonst den des Scans in der Sprache des Clients (`Data/ScanNames.lua`), sonst den Namen.
- **Fraktion:** Nennt der Text nur Orte einer Fraktion (eine eigene Liste englischer Namen von Hauptstädten,
  Orten und Heimatgebieten einer Fraktion, `FACTION_PLACES`, ihre deutschen Namen aus AreaTable in deDE),
  gilt diese Fraktion. Zwei Quests gleichen Titels im selben Dungeon, die eine mit Fraktion, die andere ohne:
  die andere bekommt die Gegenseite. Sonst bleibt die Fraktion leer und beide sehen die Quest. Der Client sagt
  per Nummer keine Fraktion (D-104, Nachtrag D-107); QuestV2 hat keine Spalte dafür.
- **Hinweise (D-65):** `tools/quest_hints.json` nimmt für Einzelfälle `"dungeon": "<key>"` (von Hand
  gesetzt) oder `"dungeon": ""` (von der Regel ausgenommen); keine Massenzuweisung dort.
- **Tabellen:** Map, LFGDungeons und AreaTable in deDE kamen einmal über `python3 tools/build.py tables
  --version 1.60.1.70888 --tables Map LFGDungeons AreaTable --locale deDE` (wowf, 2026-11-11, drei Anfragen;
  ändert D-101 "nur enUS" wie D-104 für DungeonEncounter). Ohne sie bleiben die englischen Namen.

**Grund:** Nutzer 2026-11-11 auf eine Liste von Vorschlägen, Punkt 1: "Dungeonquests der neuen Dungeons.
Alcaz-Gefängnis, Blackmaw-Feste und Terrasse des Formers haben bei uns gar keine Quests, Krol'dok nur zwei."
AllTheThings kennt diese Quests nicht; der eigene Quest-Scan kennt sie mit Tag und deutschem Ziel, und das
Ziel nennt fast immer den Dungeon. Streng, weil eine Quest im falschen Dungeon schlimmer ist als eine fehlende.

**Folge:** Mit dem Scan vom 2026-11-11: 55 Quests gesetzt (45 nur aus dem Scan, 10 kannte AllTheThings ohne
Dungeon), 69 nicht (67 ohne Dungeonnamen, darunter die Quests des Versunkenen Tempels, der kein Dungeon der
Facts ist, und 2 "nur das Kloster"). Alcaz 0 -> 8, Schwarzschlundfeste 0 -> 8, Terrasse des Formers 0 -> 5,
Krol'dok 2 -> 7. Bei 32 der 45 Quests bleibt die Fraktion offen (10 aus den Orten des Textes, 3 als Gegenstück eines Paars). Ein englischer Client zeigt "Quest <Nummer>",
bis er die Quest geladen hat; das Ziel steht in der Sprache des Scans wie die Ziele des Sammlers. Nach jedem
neuen Scan bringt `build.py data` mehr Belohnungen und EP ohne Handarbeit. Sieht ein Spieler eine solche Quest
beim Geber, lernt der Sammler Geber und Ort (Collector.lua hält Quests der Dungeonquestdaten fest); ab dann
fällt im Addon die Marke "nur aus dem Quest-Scan" weg.

**Durchgesetzt durch:** `tools/tests/test_build_dungeonquests.py::test_german_stems_match_inflected_names`,
`::test_the_names_the_rule_looks_for`, `::test_the_text_names_exactly_one_dungeon`,
`::test_scanned_dungeon_quests_fill_gaps_only`, `::test_the_shipped_scanned_quests_have_their_dungeon_and_no_giver`,
`tests/test_dungeon_scanned_quests.lua` (Liste je Fraktion, Titel deutsch und englisch, kein Start, Stufe,
EP des Scans als Schätzung, Questweg, kein Wegpunkt, kein Kartenschritt, die Marke weg, sobald der Sammler
den Geber sah, Dungeon-Leiste, Tooltip, Karte).

Nachtrag 2026-11-12: Der Versunkene Tempel ist seit D-115 ein Dungeon der Fakten; seine Quests stehen jetzt in
seinem Dungeon (21: 20, die AllTheThings unter der Instanz kennt, und 3380 "Der versunkene Tempel", die AllTheThings
ohne Dungeon kennt und die Regel hier nach ihrem Text setzt); keine Quest des Tempels steht mehr unter den nicht gesetzten.

## D-110 Gruppen-Queststatus: der Stand eines Dungeons an die eigene Gruppe, nur PARTY, nur im Speicher

**Datum:** 2026-11-11
**Entscheidung:** Wer in der eigenen Gruppe welche Quest eines Dungeons hat, abgeben kann, erledigt hat oder
noch braucht (F-178, Spec `docs/specs/2026-11-11-gruppen-queststatus.md`), Modul `Gear/GroupQuests.lua`:
- **Nachrichten** nur an `PARTY` in einer eigenen Gruppe (`ns.HomeGroup`, kein Raid, nie `GUILD`, `WHISPER`,
  `INSTANCE_CHAT`): `QS <Dungeon> <Version 1> <T|-> <Liste>` ist der eigene Stand jeder Quest der Liste des
  Dungeons in den eigenen Questdaten (`DUNGEON_QUESTS.D`): die IDs aufsteigend, je als Abstand zur vorigen in
  Basis 36 und dahinter ein Zeichen (`.` kann sie annehmen, `<` noch nicht: Stufe, Vorquest; `+` im Log, `!`
  fertig zum Abgeben, `*` erledigt, `/` nie: Fraktion, Klasse, Volk oder eine ausschließende Quest erledigt;
  `D.OwnQuestState`), `-` für eine leere Liste, `T` wenn sie gekürzt werden musste (höchstens 100 Quests und
  250 Bytes; Gnomeregan mit 29 Quests braucht 78, die Schwarzfelstiefen mit 63 154 Bytes). `QR <bis zu 4
  Dungeons mit Komma> <Version 1>` fragt die Gruppe nach ihrem `QS` dieser Dungeons. Eine spätere Version hängt
  Felder hinten an; die ersten vier behalten ihre Bedeutung.
- **Wann:** beim Betreten eines Dungeons in einer Gruppe und beim Eintritt in eine Gruppe drinnen (`QS` nach
  3 s, `QR` nach 3-6 s, solange ein Stand fehlt); bei einer eigenen Änderung (Quest angenommen, fertig,
  abgegeben, abgebrochen, Stufe; 2 s gesammelt, höchstens 5) für die Dungeons, auf die jemand schaut (drinnen,
  gefragt in den letzten 30 Minuten), nur wenn sich der Stand geändert hat; als Antwort auf `QR` nach 0,5-3,5 s
  je Name (`ns.Spread`), keine, wenn der eigene Stand nach der letzten Änderung der Gruppe und vor höchstens
  10 s ging; ein Neuer in der Gruppe und die Seite Dungeons (Teil Quests eines Dungeons, höchstens einmal je
  Minute und Dungeon) fragen, solange ein Stand fehlt; eine Frage, die jemand vor höchstens 30 s stellte, stellt
  keiner nach. Eigene Grenzen: ein `QS` je Dungeon alle 6 s, 12 in der Minute, ein `QR` alle 15 s. Nichts im
  Kampf, in der Sperre, im Schlachtfeld oder bevor das Questlog einmal antwortete; es wartet und geht danach.
- **Empfangen:** nur der Absender, den der Server setzt, in der eigenen Gruppe, nur auf `PARTY`, nicht in der
  eigenen Sperre; der Schlüssel muss in den eigenen Questdaten stehen und kein Raid sein; jedes Feld geprüft
  (Comm.lua); ein `QS` je Absender und Dungeon alle 3 s, ein `QR` je Absender alle 10 s; vier Dungeons je
  Mitglied. Gilt nur unter seinem Dungeon (D-106: vor dem ersten Kill schickt ein Client je Flügel einen `QS`).
- **Gespeichert wird nichts:** der Stand lebt im Speicher, weg wenn ein Mitglied geht, die Gruppe endet oder ein
  Raid wird, und nach 30 Minuten. Kein `AmisiaDB`-Schlüssel.
- **Zeigen:** auf der Seite Dungeons (Teil Quests) je Zeile ein Zeichen je Mitglied (Anfangsbuchstabe in
  Klassenfarbe, das Questzeichen des Spiels; "-" nie; grau mit "?" unbekannt), der Tooltip nach Zustand und
  "Kannst du teilen"; in der Dungeon-Leiste "· N teilen" und "fehlt N". Ein Mitglied ohne Nachricht ist
  "unbekannt", nie "fehlt"; nur Klasse (aus der Gruppenliste) und Fraktion der Questdaten sagen dann "nie".
  Eine Quest, die die Liste des Absenders nicht nennt, ist "unbekannt".
- **Teilen:** "Teilen" nur auf Klick, nie im Kampf, nie von selbst: `C_QuestLog.SetSelectedQuest` (sonst
  `SelectQuestLogEntry`), `C_QuestLog.IsPushableQuest` (sonst `GetQuestLogPushable`), `QuestLogPushQuest`, die
  vorige Auswahl zurück. Ohne diese Aufrufe kein Link; der Tooltip sagt es trotzdem.
- **Einstellung** im Abschnitt Quests: `quests.groupShare` ("Meinen Dungeon-Queststand mit der Gruppe teilen",
  an). Aus: kein `QS`; was andere schicken, zeigt Amisia weiter, und es darf fragen (eine Frage verrät keine Quest).

**Grund:** Nutzer 2026-11-11 auf eine Liste von Vorschlägen, Punkt 2: "Gruppen-Queststatus im Dungeon: wer in
der Gruppe welche Dungeonquest hat, fertig hat oder noch braucht." D-98 hatte das ausgelassen ("Was die Gruppe an
Quests hat, zeigt sie nicht (das bräuchte Nachrichten)").

**Folge:** Annahmen (nicht gefragt): kein Raid (die Seite Raids hat keine Quests, 40 Zeichen passen nicht, der
Gruppenkanal eines Raids ist die Untergruppe); eine Liste mit Zustand je Quest statt dreier Listen, weil sie
zugleich sagt, welche Quests der Absender kennt (ein anderer Datenstand wird "unbekannt" statt "fehlt");
Fragen mit verteilten Antworten statt ständigem Wiederholen; Senden standardmäßig an; die Zusammenfassung in
der Dungeon-Leiste statt im Kopf der Seite; Verfall nach 30 Minuten. Eine ältere Amisia kennt `QS`/`QR` nicht,
verwirft sie (Comm.lua) und zählt als "unbekannt". Ob Forever die Questlog-Ereignisse, `C_QuestLog.IsComplete`
und den Teilen-Aufruf hat und `PARTY` in Instanzen trägt, ist ungeprüft; `/amisia selbsttest gruppe` meldet die
Funktionen ("Gruppen-Queststand, Quest teilen"). Die Zeilen bleiben die eigene Questliste: Quests anderer Klassen
stehen dort weiter nicht.

**Durchgesetzt durch:** `tests/test_group_quests.lua` (Drahtform, eigener Stand, allein und im Raid nichts,
Betreten in der Fünfergruppe, unbekannt statt fehlt, Klasse und Fraktion ohne Nachricht, Fremde, falscher Kanal,
zu viele Quests, Abstand 3 s, Flügelregel, Antwort mit Verteilung und Auslassen, Sammeln, Abstand 6 s, Kampf,
Sperre, Senden aus, Zeichen von vier Mitgliedern in ihrer Breite, Tooltip, "Teilen" mit und ohne Aufruf, Leiste,
Frage der Seite draußen, Neuer, Gehen, Verfall, Raid, Ende der Gruppe), `tests/test_group_quests_bus.lua` (drei
Clients und zwei ohne Amisia: Betreten, Senden aus, Annahme kommt an, Neuer fragt, Seite fragt draußen),
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`,
`tests/ui_scene.lua` (`dungeons-quests-group`).

## D-111 Dungeonquest-Geber auf der Weltkarte: eigene Pins auf der Zonenkarte, "bald" heißt zwei Stufen

**Datum:** 2026-11-11
**Entscheidung:** Die Geber der Dungeon- und Raidquests, die der eigene Charakter jetzt oder bald annehmen kann,
stehen auf der Weltkarte (F-179, Spec `docs/specs/2026-11-11-dungeonquest-geber-karte.md`), Modul
`Gear/QuestGiverPins.lua`:
- **Welche Quests:** jede Quest der Dungeon-Listen (`DUNGEON_QUESTS.D`) eines bekannten Dungeons oder Raids, deren
  eigener Stand (`D.OwnQuestState`) "open" ist, oder "locked", wenn sie mit zwei Stufen mehr "open" wäre (allein
  die Stufe fehlt, höchstens `G.SOON` = 2 Stufen, die Grenze "bald" des Planers); nicht grau für die eigene Stufe
  (`D.GreyAt`); nicht im Dungeon, nicht durch einen Gegenstand begonnen; mit einem Ort des Gebers (`D.QuestNode`:
  was der Sammler selbst sah zuerst). Nie erledigt, im Log, "na" (Fraktion, Klasse, Volk, ausschließende Quest)
  oder mit offener Vorquest.
- **Ein Pin je Geber und Ort** (Name und Punkt auf 0,1 %), die Quests nach Stufe; höchstens 40 je Karte, die
  niedrigsten zuerst. **Nur Zonenkarten**: auf dem Kontinent nichts.
- **Pin:** Amisias eigener Knopf auf Amisias Kartenebene (D-64, Pin-Art "giver", `Map.RegisterPinKind`), 16 px,
  das "!" des Gesprächsfensters (`Interface\GossipFrame\AvailableQuestIcon`, grau wenn alle Quests erst "bald"
  sind), unten rechts das Abzeichen `questlog-questtypeicon-dungeon`/`-raid`, sonst `Dungeon`/`Raid`, sonst keins;
  9 px rechts oberhalb des Punktes (`entry.dx`/`dy`), damit ein Zeichen des Spiels oder eines anderen Addons am
  selben Geber lesbar bleibt. Kein Mausrad, kein Ziehen, kein Pin der Karte.
- **Tooltip:** Geber, Zone und Koordinaten, je Quest "[D35] <Titel>" ("[R60]" Raid, "[D?]" unbekannt) in der Farbe
  des Questlogs (`GetQuestDifficultyColor`, sonst `ns.Theme.GIVER_PIN.LEVEL`), rechts der Dungeon und "· ab N"
  für eine erst bald mögliche; höchstens sechs Zeilen, sonst fünf und "... und N weitere"; der Klick-Hinweis nennt
  den Dungeon, den der Klick öffnet.
- **Klick:** links die erste Quest nach Stufe: `ns.ShowDungeonQuest` (Seite Dungeons, Teil Quests, ihr Questweg),
  eine Raidquest `ns.ShowRaid(key, "access")`; das Fenster unter der Karte (F-011, jetzt auch in
  `ns.ShowDungeonQuest`); im Kampf ohne Fenster eine Chatzeile. Shift: das Ziel auf den Geber. Rechts ein Menü:
  "In Amisia öffnen" je Dungeon, "Ziel setzen", "Dungeonquest-Geber ausblenden".
- **Neu gebaut** bei `QUESTS_CHANGED` (Quest angenommen, abgegeben, abgebrochen, Stufe), `COLLECT_CHANGED` (q),
  der Einstellung, der Stufe, der Fraktion oder anderen Daten; gezeichnet eine halbe Sekunde später auf dem
  Bild der Ebene (`Map.RedrawSoon`), nur bei offener Karte, nie je Bild.
- **Einstellung** `map.questGivers` ("Dungeonquest-Geber auf der Karte", an) im Abschnitt "Karte und Wegpunkt"
  nach "Eingänge auf der Karte". Kein gespeicherter Schlüssel, keine Nachricht.

**Grund:** Nutzer 2026-11-11 auf eine Liste von Vorschlägen, Punkt 5: "Dungeonquest-Geber auf der Weltkarte mit
Stufe, Klick öffnet die Dungeonseite."

**Folge:** Annahmen (nicht gefragt): an von Haus aus; zwei Stufen "bald" wie im Planer, eine offene Vorquest nie
früh; graue Quests ohne Pin (auf Stufe 60 stünden sonst in jeder Stadt die Geber längst überholter Dungeons);
nichts auf dem Kontinent (Städte und Lager würden zum Teppich, dort zeigen die Eingänge den Weg); eine Raidquest
öffnet den Teil Zugang (die Seite Raids hat keinen Teil Quests); an einem Objekt begonnene Quests bekommen einen
Pin mit dem Namen des Objekts; Shift und Menü wie bei den Eingängen. Die Pins für Quest-Schritte
(`map.pinsQuests`) bleiben, wie sie sind: am selben Geber steht ihr "!" mittig, dieser Pin klein daneben. Ob
Forever die Questlog-Abzeichen hat, ist ungeprüft (`/amisia selbsttest` nennt fehlende Atlanten); der Ort der
Pins auf der echten Karte und das Zusammenspiel mit den Questzeichen des Spiels sind im Spiel zu prüfen.

**Nachtrag 2026-12-19:** (Nutzer zu den gelben "!" auf der Weltkarte: "Immer standardmäßig machen, dass es aus ist, dass man
das aktiv anmachen muss.") `map.questGivers` und `map.pins` (Upgrades, Wünsche, Quest-Schritte) sind von Haus aus aus. Wer
einen der Schalter selbst gestellt hat, behält seine Wahl; keine Migration. Das eigene Ziel, die im Planer markierten Geber
und die Eingänge (`map.entrances`) bleiben, wie sie sind.

**Durchgesetzt durch:** `tests/test_quest_giver_pins.lua` (zwei Quests zweier Dungeons an einem Geber, andere
Fraktion, erledigt, im Log, grau, zwei und drei Stufen voraus, offene Vorquest, Scan-Quest ohne Geber, Start im
Dungeon und durch einen Gegenstand, nur Zonenkarte, Versatz, Abzeichen und Rückfall, Tooltipzeilen und Deckel,
Farben, Klickziel Dungeon und Raid, Shift, Menü, Einstellung, neu nach Annahme und Stufenaufstieg),
`tests/test_map_layer_safe.lua` (nichts an der Karte geschrieben), `tests/test_selftest.lua` (Atlanten).

## D-112 Das Fenster "Lauf-Zeiten" als kleine Übersicht: Zeit, Mob-XP, Gold, Bosse und Rare als Porträts

**Datum:** 2026-11-11
**Entscheidung:** Das Fenster von F-166 (D-96) bekommt einen neuen Aufbau (F-180, Spec `docs/specs/2026-11-11-lauf-fenster.md`), Module `Gear/RunTimer.lua` (Fenster), `Gear/RunGains.lua` (XP, Gold, Rare) und `Gear/RunTimes.lua` (Daten):
- **Aufbau** (300 breit, `T.RUNTIMER`): Titel der Dungeon (ein Flügel als "Scharlachrotes Kloster: Friedhof", D-106); drei Werte nebeneinander, ein graues Wort über einem großen weißen Wert: "Zeit", "Mob-XP", "Gold"; darunter grau die Bestzeitzeile wie bisher; eine dünne goldene Linie (`W.GoldRule`); die Bosse als runde Porträts in der Reihenfolge des Spiels (das Porträt der Seiten Dungeons und Raids, jetzt `W.Portrait` in `UI/Widgets.lua`), sieben je Reihe, mehr brechen in neue Reihen um, das Fenster wächst; die Überschrift "Rare" mit den Rare des Dungeons; unten links das Ergebnis, rechts der Link "Alle Zeiten". Ein Porträt ist grau (ein dunkler Schleier, das `SetDesaturation` des Modells, wo der Client es hat, ein grauer Ring), solange der Boss lebt oder der Rare nicht tot gesehen wurde, und in Farbe danach.
- **Was vom alten Fenster wohin zog:** die Zwischenzeit je Boss, ihr Unterschied zum besten Lauf (grün schneller, rot langsamer) und das graue Ziel des nächsten Bosses stehen im Tooltip seines Porträts ("Zwischenzeit 3:58", "-0:12 zum besten Lauf", "Ziel: 3:00 (bester Lauf)", "Noch nicht getötet", neu "Übersprungen" für einen Boss ohne Zeit vor einem getöteten); Bestzeitzeile, Ergebnis ("Neue Bestzeit!", "Erste gemessene Zeit", "+m:ss zur Bestzeit", "Nicht beendet") und "Alle Zeiten" bleiben sichtbar. Öffnen, Schließen, Platz, Einstellungen und Raids wie in D-96.
- **Mob-XP** (nur der eigene Charakter): die Schritte der XP-Leiste (`UnitXP`, `UnitXPMax`, `UnitLevel` bei `PLAYER_XP_UPDATE`); ein Stufenaufstieg zählt den Rest der alten Leiste und den neuen Teil, auch wenn die Leiste umbricht, bevor die Stufe es sagt (`PLAYER_LEVEL_UP` wird nicht gelesen). Abgezogen wird die XP einer abgegebenen Quest (`QUEST_TURNED_IN` nennt sie; vor dem Schritt oder bis 3 Sekunden danach). Ein geheimer Wert (Bosskampf) wird übersprungen, die nächste lesbare Leiste (spätestens `PLAYER_REGEN_ENABLED`, `ENCOUNTER_END`) zählt den ganzen Schritt. Kein Chattext, kein Kampflog (D-20). Auf der Höchststufe oder mit abgeschalteter XP "-".
- **Gold:** jeder Anstieg von `GetMoney` (`PLAYER_MONEY`), solange kein Händler-, Post-, Handels-, Bank-, Auktionshaus-, Gildenbank- oder Questbelohnungsfenster offen ist, ohne das Geld einer abgegebenen Quest; ein Rückgang (Reparatur, Kauf, Flug) zählt nie: der Wert wächst nur. Angezeigt mit `GetCoinTextureString` des Clients (geprüft aufgerufen), ab einem Gold ohne Kupfer; ohne die Funktion "1g 46s" mit den Münzzeichen des Clients.
- **Beide zählen nur**, solange eine Uhr läuft und der Charakter in ihrer Instanz steht. Sie stehen in der laufenden Uhr (`runTimes.live[c].x`, `.g`) und kommen mit ihr über `/reload` und Login; eine neue Uhr fängt bei 0 an; am Ende gehen sie in den Lauf (`run.x`, `run.g`, neue Felder des gespeicherten Laufs, beim Laden geprüft; alte Läufe ohne sie bleiben gültig).
- **Rare:** die Liste kommt aus AllTheThings (MIT, `tools/build_dungeons.py` `rares_of`, neues Feld `rares` in `Data/DungeonData.lua`: `{ NPC id, englischer Name }`): jedes NPC der Instanz, das ATT als selten führt (Kopfzeile "Rares" oder "Rare Creature"), nie als Boss; in einem Flügel (`att_wing`) nur die seines Flügels; ein Rarer, der ein Boss der Reihenfolge ist (Miner Johnson, Skul, Stonespine, Tsu'zee), bleibt ein Boss; ATTs " (Rare)" fällt weg. Am 2026-11-11: 12 Dungeons mit 24 Rare. Ein Dungeon ohne Daten hat keine Reihe "Rare"; nichts wird erfunden. Der Name ist der gescannte in der Sprache des Clients (`ns.ScannedNpcName`), sonst der englische.
- **Ein Rarer gilt als getötet**, wenn der Charakter ihn tot sieht: das Ziel oder die Maus tot (`UnitIsDead`) mit seiner NPC-ID in `UnitGUID` (bei `PLAYER_TARGET_CHANGED`, `UNIT_HEALTH` des Ziels, `UPDATE_MOUSEOVER_UNIT`, `PLAYER_REGEN_ENABLED`) oder ein Lootfenster von seiner Leiche (`GetLootSourceInfo`). Gespeichert in `runTimes.live[c].rk` (NPC-IDs, höchstens 40), nicht im Verlauf. Ein Boss wird farbig durch seine Zwischenzeit (`ENCOUNTER_END`, `BOSS_KILL` wie D-96).

**Grund:** Nutzer 2026-11-11 mit einem Bildschirmfoto des kleinen Dungeonfensters eines anderen Addons: "können wir unser fenster so aussehen lassen". Übernommen sind Anordnung und Inhalt (Zeit, Mob-XP, Gold, Bossporträts, Rare grau bis getötet), nicht Bilder, Code oder Pixel; gebaut mit Amisias eigenem Fenster, Schriften, Farben und Porträts.

**Folge:** Annahmen (nicht gefragt): kein Symbol im Titel und kein Größengriff (das Fenster wächst mit den Reihen, feste Breite); die Zwischenzeiten im Tooltip statt in Zeilen; "Übersprungen" neu im Tooltip; Gold nur aus Anstiegen außerhalb der Handelsfenster (Post, Handel und Händler zählen nie, Beute bei offenem Händler auch nicht); XP und Gold außerhalb der Instanz zählen nicht, die Uhr läuft dort weiter; die XP eines Kills während einer geheimen Leiste zählt erst mit der nächsten lesbaren; mehrere Stufen auf einmal oder ein Stufenverlust zählen nichts; ein Rarer zählt nur, wenn man ihn tot sieht (wer weit weg ist, wenn ein anderer ihn tötet, und die Leiche nie anschaut, sieht ihn grau); Rare, die ATT ohne Flügel unter einer Instanz mehrerer Dungeons führt, fehlen; auf einer Karte mehrerer Dungeons zählt ein Rarer jedes ihrer Dungeons (der Flügel der Uhr ist bis zum ersten Kill geraten). Ein Wechsel des Dungeons auf einer gemeinsamen Karte (D-106) beginnt die neue Uhr bei 0. Ob der Forever-Client `GetCoinTextureString`, `GetMaxPlayerLevel`, `IsXPUserDisabled` und eine Entsättigung des Modells hat, zeigt `/amisia selbsttest gruppe` ("Lauf-Fenster: XP, Gold, Rare"); ob `QUEST_TURNED_IN` vor oder nach dem Schritt der Leiste kommt, ist ungeprüft (beides wird abgezogen).

**Durchgesetzt durch:** `tests/test_run_window.lua` (Münztext, XP-Schritte, Stufenaufstieg auch vor der Stufe, Quest-XP vorher und nachher, alte Questmeldung, geheime Leiste, Gold mit Händler, Reparatur, Kauf, Questgeld, Questfenster, Post, Handel, geheimes Gold, draußen nichts, Bosse grau und farbig mit Tooltip, gescannter Name, Rare als Ziel lebend und tot, Boss kein Rarer, Maus, Lootfenster, `/reload`, Ende mit Werten im Lauf, alte Läufe gültig, neuer Lauf bei 0, Höchststufe "-", Dungeon ohne Rare, 21 Bosse in Reihen; Deutsch und Englisch), `tests/test_run_times.lua` (Tooltips statt Zeilen), `tools/tests/test_build_dungeons.py` (`rares_of`: Kopfzeile, Boss bleibt Boss, Flügel, alte, " (Rare)"; Form der Daten), `tests/ui_scene.lua` (Fenster `runtimer`, `runtimer-many`).

**Nachtrag 2026-11-11 (abends), nach den Bildschirmfotos des Nutzers aus dem Spiel (2.76.1):**
- **Porträts:** Die Kreise im Fenster blieben schwarz, während dieselben Porträts auf der Seite Dungeons zu sehen waren (Antwort des Nutzers: "Dort gehen sie jetzt"). Der Unterschied war das Abdunkeln: ein schwarzer Schleier über dem Modell und `SetDesaturation` des Modells. Beides entfällt. `W.DimPortrait` nimmt das Modell nur noch über die Deckkraft des Rahmens zurück (`T.DBOSS.DIM_ALPHA`), dazu grauer Ring und grauer Totenkopf; ein Client, der die Deckkraft übergeht, zeigt das Modell voll, nie schwarz.
- **Zustände, nach dem Bild des Nutzers ("soll soo aussehen"):** ein lebender Boss in Farbe mit Goldring; ein getöteter zurückgenommen und rot durchgekreuzt (`Interface\RaidFrame\ReadyCheck-NotReady`, `T.RUNTIMER.CROSS`); ein Rarer zurückgenommen (er ist nicht in jedem Lauf da), tot gesehen dazu durchgekreuzt. Ersetzt "grau bis getötet, farbig danach".
- **Gold mit Münzsymbolen** ("kannst du die gold silber und kupfer symbole nutzen"): Zahlen mit den drei Münzbildern des Geldfensters (`Interface\MoneyFrame\UI-GoldIcon`, `-SilverIcon`, `-CopperIcon`, `T.RUNTIMER.COINS`), selbst zusammengesetzt. `GetCoinTextureString` wird nicht mehr gefragt: Forever hat es nicht, und der Ersatz mit den Buchstaben des Clients stand als "36S 76K" da.
- **Größengriff** ("können wir das fenster größe kleiner ziehen"): der Griff des Chatfensters unten rechts skaliert das ganze Fenster zwischen `SCALE_MIN` 0,6 und `SCALE_MAX` 1,2; die linke obere Ecke bleibt stehen. Gespeichert in `settings.runTimerWindow.scale` (fehlt bei 1), mit den Fensterplätzen zurückgesetzt. Ersetzt die Annahme "kein Größengriff".
- Durchgesetzt durch `tests/test_run_window.lua` (Münzbilder, nie der Text des Clients; lebend ohne Kreuz, getötet durchgekreuzt; zurückgenommen nur über die Deckkraft, kein Schleier, kein `SetDesaturation`; Griff: Grenzen, Ziehen, Ecke bleibt, gespeichert, zurückgesetzt), `tests/test_run_times.lua`.

## D-113 Fenster bei Gegenständen, die eine Quest starten: der Quest-Vermerk des Clients, ein sicherer Knopf, nichts im Kampf

**Datum:** 2026-11-11
**Entscheidung:** Landet ein Gegenstand in den Taschen, der eine offene Quest startet, zeigt Amisia ihn in einem kleinen Fenster (F-181, Spec `docs/specs/2026-11-11-quest-start-item.md`, Modul `Gear/QuestStart.lua`, `AmisiaQuestStart`, Maße `T.QUESTSTART`):
- **Welcher Gegenstand:** der Quest-Vermerk des Taschenplatzes (`C_Container.GetContainerItemQuestInfo`; die alte globale Form wird nicht gefragt, Forever hat keine globalen Taschenfunktionen, D-104): seine `questID` und `isActive`. Antwortet der Client für einen Platz, gilt nur seine Antwort (keine Quest-ID: kein Startgegenstand). Nur wenn er nichts sagt (Funktion fehlt, Fehler, keine Antwort), entscheiden die eigenen Daten: Art S von `Data/QuestItemData.lua` (ItemSparse) und die Startgegenstände (Feld 15, nur Quests ohne Geber) von `Data/DungeonQuestData.lua`. Nie Name oder Tooltip-Farbe. Gezeigt wird nur, wenn die Quest nach `QI.QuestState` (D-105) "away" ist: nicht im Log, nicht abgeschlossen (der Vermerk des Spiels, erst nach dem ersten `QUEST_LOG_UPDATE`), nicht laut Questdaten für andere; nur Taschen 0 bis 4.
- **Fenster:** Titel der Name (mehrere: "Name (1 von 2)"), das Symbol im abgerundeten Ring der Planer-Plätze in der Farbe der Qualität, das "!" des Gesprächsfensters (`Interface\GossipFrame\AvailableQuestIcon`, wie die Geber-Pins von D-111) unten rechts, darunter grau "Klick auf das Symbol startet die Quest."; Tooltip des Gegenstands und "Startet die Quest: <Titel>". Eine Schlange (höchstens 10), immer der erste.
- **Klick:** ein `SecureActionButtonTemplate`-Knopf über dem Symbol (Kind des Fensters, an das Symbol geankert), `type` "item", `item` "item:<id>" (die Nummer, nie Tasche und Platz: im Kampf könnte dort inzwischen etwas anderes liegen); sein `OnClick` bleibt das des Spiels, Amisia setzt nur `PreClick`, `OnEnter`, `OnLeave`. Er reagiert auf das Drücken oder Loslassen wie die Aktionsleisten (`ActionButtonUseKeyDown`).
- **Kampf und Schutz:** Das Fenster hält einen geschützten Knopf und ist dadurch selbst geschützt: im Kampf darf ein Addon es nicht zeigen, verstecken, verschieben oder in der Größe ändern und am Knopf keine Attribute setzen. Darum tut Amisia im Kampf (`InCombatLockdown`) nichts davon: ein neuer Gegenstand wartet bis `PLAYER_REGEN_ENABLED`; ein offenes Fenster bleibt, wie es ist (der Klick geht weiter); das x, eine angenommene Quest oder ein weggegangener Gegenstand ändern nur die Zeile ("Schließt nach dem Kampf."), danach schließt es oder zeigt den nächsten. Kein Ziehen im Kampf, das Zurücksetzen des Platzes wartet. Escape schließt nicht (`escape = false`): ein Eintrag in `UISpecialFrames` würde den geschützten Rahmen aus einem fremden Weg verstecken und im Kampf blockiert. Ohne die Vorlage oder nach einer Ablehnung des Clients für Amisia (`ADDON_ACTION_FORBIDDEN`/`_BLOCKED` mit `UseItemByName`, `UseContainerItem`, `SecureCmdUseItem` oder bis 1 s nach einem Klick) informiert das Fenster nur: "Rechtsklick auf den Gegenstand in der Tasche startet die Quest (Tasche N, Platz M)." (bis zum nächsten Login, eine Chatzeile).
- **Wann:** nie im Kampf, in der Kampfsperre des Chats (`ns.ChatLocked`) oder einem Bosskampf (`ENCOUNTER_START` bis `ENCOUNTER_END`, Einschränkung 1); dann werden die Taschen auch nicht gelesen (geheime Werte), es wartet. Gelesen wird nach `BAG_UPDATE_DELAYED` höchstens alle 0,5 s, ein Durchgang über die Taschen, nie je Bild. Nach dem ersten `PLAYER_ENTERING_WORLD` der Sitzung (Login, `/reload`) 5 Sekunden und die Antwort des Questlogs abwarten, dann die schon liegenden Startgegenstände offener Quests einmal, höchstens 3; die übrigen gelten als gesehen. Jeder gezeigte oder geschlossene Gegenstand ist für die Sitzung gesehen (nur im Speicher) und kommt nicht wieder, auch nicht nach dem Umräumen; nach Login oder `/reload` einmal wieder, solange die Quest offen ist. Es schließt bei `QUEST_ACCEPTED` seiner Quest (der letzte Wert des Ereignisses), wenn seine Quest im Log steht oder der Gegenstand die Taschen verlässt (liegt er nur auf der Maus, `GetCursorInfo`, bleibt es).
- **Einstellung** `quests.startPopup` ("Fenster bei Gegenständen, die eine Quest starten", an) im Abschnitt Quests nach "Meinen Dungeon-Queststand mit der Gruppe teilen"; aus schließt und leert die Schlange, an liest die Taschen wie nach dem Login. Platz in `settings.questStartWindow`, zurückgesetzt mit den anderen Fenstern. Keine Nachricht.

**Grund:** Nutzer 2026-11-11 mit dem Bildschirmfoto des kleinen Fensters eines anderen Addons: "können wir das auch so machen ... wenn ich ein item loote das ne q startet mir angezeigt wird". Übernommen sind Idee und Anordnung (Titel, Symbol mit "!", eine Zeile), nicht Bilder oder Code. Der Quest-Vermerk des Clients ist die einzige sichere Quelle für "startet eine Quest" (D-105); die Daten nur als Ersatz, wo der Client schweigt. Ein Klick, der einen Gegenstand benutzt, geht nur über einen sicheren Knopf; ein geschütztes Fenster, das im Kampf angefasst wird, löst "Aktion blockiert" aus.

**Folge:** Annahmen (nicht gefragt): einmal je Login oder `/reload`, höchstens drei, 5 Sekunden nach dem Betreten der Welt; kein "nie mehr zeigen" je Gegenstand; kein Escape; an von Haus aus; der Platz mitten im Bild, 160 über der Mitte; der Gegenstand per Nummer. Eine wiederholbare Quest gilt nie als abgeschlossen (D-105), ihr Gegenstand zeigt also jedes Mal. Ob der Forever-Client `GetContainerItemQuestInfo` für Startgegenstände eine `questID` liefert, ob `SecureActionButtonTemplate` mit "item:<id>" dort den Gegenstand benutzt und ob ein Addon das darf, ist ungeprüft: `/amisia selbsttest gruppe` nennt die Funktionen ("Quest-Startgegenstände"), die Ablehnung ist abgefangen.

**Durchgesetzt durch:** `tests/test_quest_start.lua` (Login erst nach Verzögerung und Questlog, höchstens drei; offen, im Log, erledigt, normaler Questgegenstand, zwei auf einmal; der sichere Klick mit "item:<id>"; angenommen; das x und eine spätere Taschenmeldung; auf der Maus und weg; Kampf beim Plündern; Kampf bei offenem Fenster ohne geschützten Aufruf (der Stub wirft dabei); Kampfsperre und Bosskampf; ohne Quest-Vermerk die Daten (S und Dungeondaten, nicht D) die alte globale Form nie gefragt; Einstellung aus und an; Ablehnung; Platz; kein Escape), `tests/test_quest_start_nosecure.lua` (ohne die Vorlage nur informierend), `tests/wow_stub.lua` (`SecureActionButtonTemplate` als geschützter Rahmen), `tests/ui_scene.lua` (Fenster `queststart`).

## D-114 Ein Klick auf den Beruf eines Mitglieds zeigt seine geteilten Rezepte auf der Seite Berufe

**Datum:** 2026-11-12
**Entscheidung:** Auf Gilde > Mitglieder öffnet ein Klick auf ein Berufskästchen, dessen Beruf der Rezept-Austausch mit einer Liste kennt (nicht aus der Gildennotiz, mindestens ein Rezept), die Seite Berufe in einer Mitglieder-Ansicht (F-182, `ns.ShowMemberRecipes(name, skill)`):
- **Daten:** `Crafters.KnownOf(name, skill)` liest, was schon gespeichert ist: für einen eigenen Charakter dieser Gilde (auch einen Twink) seine bekannten Rezepte aus `AmisiaDB.prof`, sonst den Eintrag `AmisiaDB.crafters.c[name].p[skill]` (Bitset oder Liste, derselbe Decoder wie der Index von "Hergestellt von"), Name in beliebiger Schreibung, je `gen` zwischengespeichert. Passt ein Bitset zu einem anderen Rezeptindex, wird sein Absender wie beim Index beim nächsten Mal nach Listen gefragt, und die Seite sagt das in einer Zeile ("... wird beim nächsten Austausch neu geholt") statt einer leeren Liste ohne Grund. Keine neue Nachricht, kein neuer gespeicherter Schlüssel.
- **Ansicht:** die Rezeptliste des Berufs (nicht die Route), die übrigen Filter aus, dann nur die Rezepte des Mitglieds (`Prof.List` mit `of`); Suche, Bekannt, Quelle, Lernbar und Gilde wirken darauf weiter. Kopf "Schmiedekunst - Rezepte von Name", darunter Skill, Rezeptzahl und Stand mit den Worten der Mitgliederseite (`ns.MembersProfParts`), die Notiz, dass Farben, "(bekannt)" und "Kann ich" den eigenen Stand zeigen; der Zähler "N von M Rezepten" zählt die Rezepte des Mitglieds, die Amisias Daten kennen. Der Chip "Von: Name" neben dem Filterknopf, ein Filter wie die anderen (auch im Text der leeren Liste); "Zurück zu Mitglieder" rechts neben den Reitern (das Hauptfenster hat keine eigene Zurück-Navigation). Kein Reiter ist an; die Details rechts bleiben, wie sie sind.
- **Ende:** Die Wahl lebt nur im Speicher der Seite: ein anderer Beruf oder eine andere Ansicht (Leiste, Reiter, Kachel, `/amisia berufe ...`, die Suche des Hauptfensters), der Chip, "Filter zurücksetzen" und `/reload` beenden sie.
- **Klicks:** Linksklick auf ein Kästchen mit geteilter Liste öffnet die Ansicht, auch beim eigenen Charakter und eigenen Twinks; Kästchen aus der Gildennotiz oder mit 0 Rezepten und jeder Rechtsklick öffnen wie bisher das Menü der Zeile (Flüstern, Einladen). Der Tooltip sagt grau, was ein Klick tut.

**Grund:** Nutzer 2026-11-12: Auf Mitglieder einen Beruf anklicken und sehen, was das Gildenmitglied herstellen kann. Was der Austausch gespeichert hat, reicht dafür; eine neue Nachricht oder ein Speicherort brächte nichts. Ein Beruf aus der Gildennotiz hat keine Rezeptliste, darum dort nur das Menü. Die Wahl nicht zu speichern hält die gespeicherte Ansicht der Seite unverändert: nach `/reload` öffnet Berufe wie gewohnt.

**Folge:** Annahmen (nicht gefragt): der Rechtsklick behält das Menü; "Zurück zu Mitglieder" beendet die Ansicht nicht (wer über die Leiste zurückkommt, sieht sie noch, mit Chip); Farben und "(bekannt)" bleiben die des eigenen Charakters. Ein Mitglied, dessen Liste Rezepte nennt, die Amisias Daten nicht haben, zeigt im Kopf seine Zahl, im Zähler nur die bekannten. Keine Spec: kleine Erweiterung ohne neue Daten oder Nachrichten (`docs/specs/README.md`).

**Durchgesetzt durch:** `tests/test_member_recipes.lua` (Bitset, Liste, eigener Charakter und Twink, unbekannter Name, nicht geteilter Beruf, anderer Index mit Neu-Fragen, Cache je gen; `Prof.List` mit `of`; die Ansicht: nur seine Rezepte, Kopf, Zähler, Chip, Suche und Bekannt darauf, der Text der leeren Liste, Ende durch Chip, Zurücksetzen, anderen Beruf und Reiter, folgt `CRAFTERS_CHANGED`, der Grund bei fremdem Index, der Link zurück; Mitglieder: Klick, Rechtsklick, Notiz-Kästchen, eigener Charakter, Tooltipzeilen), `tests/ui_scene.lua` (Ansicht `professions-member`).

## D-115 Der Versunkene Tempel ist ein Dungeon: ein Eintrag für alle Schreibweisen, Daten nur aus den bekannten Quellen

**Datum:** 2026-11-12
**Entscheidung:** Der Versunkene Tempel ist ein Dungeon der Fakten (F-183): `tools/forever_dungeons.json` Schlüssel `st`, Name "The Temple of Atal'Hakkar" (so schreiben ihn die Item-Daten und das Gebiet 1477 der AreaTable), Aliase "The Temple of Atal'hakkar" (AllTheThings) und "Sunken Temple" (Map 109, Gebiet 1417 und LFGDungeons-Zeile 27 des Clients), Quelle `repo`, die Aliase mit der neuen Quelle `client:st`; er steht nach Maraudon, vor dem Gefängnis von Alcaz (Stufe 45 des Clients). Mit dem Eintrag finden ihn alle Bauschritte unter jeder Schreibweise: Stufe und Instanz (LFGDungeons, ContentTuning, AreaTable), die Reihenfolge der Bosse mit ihren Begegnungen (DungeonEncounter, Schwierigkeit 0: 3582 bis 3589), das Ladebild (Map, LoadingScreens), der Eingang (Map, Corpse-Punkt), die Quellen der Item-Daten, die Quests (AllTheThings, Quest-Scan nach D-109) und die NPCs der Bosse (AllTheThings).
- **NPCs der Bosse** (D-100): "Shade of Eranikus" des Clients heißt bei AllTheThings "Shade of Erankikus" (NPC 5709, Begegnung 463): ein `boss_alias` der Fakten (`att:alias`). Hazzas, Morphaz und Weaver nennt AllTheThings nur als Kreaturen seiner Begegnung "Wardens of the Dream" (`crs`, die Namen in den Kommentaren): `att_data.boss_index` führt jede Kreatur einer (nicht alten) Begegnung, die die Daten sonst nirgends unter der Instanz ablegen, als Boss-NPC der Instanz unter ihrem Namen dort (`npc_names`). Das ergänzt in D-100 die Wege (3) und (4); bei keinem anderen Dungeon ändert sich dadurch etwas (DungeonData und BisData sonst gleich).
- **Keine Sonderregel im Addon:** die Seite Dungeons, die Dungeon-Leiste, das Lauf-Fenster und die Karte nehmen den Tempel wie Maraudon und Zul'Farrak aus den Daten; kein Text, keine Zeile Lua. Wie bei den anderen Classic-Dungeons ohne Gebietsnummer zeigt das Addon den englischen Namen.

**Grund:** Nutzer 2026-11-12: "Ja, einbauen", nachdem sein Charakter den Tempel auf WoW Forever betreten hatte. Der Datenbau des Tages war rot: die Kartendaten nannten einen Eingang "The Temple of Atal'hakkar", für den die Fakten keinen Eintrag hatten (`test_every_dungeon_the_data_names_has_an_entry`), und ohne grünen Bau kamen die Scans des Nutzers nicht ins Addon.

**Folge:** Mit den Daten vom 2026-11-12: Stufe 45 (Client, die Spanne "~45", bis Items mit Stufe den oberen Rand geben), Instanz 109, acht Bosse in der Reihenfolge des Clients (Atal'alarion, Avatar of Hakkar, Shade of Eranikus, Hazzas, Morphaz, Weaver, Dreamscythe, Jammal'an the Prophet), jeder mit seinem NPC; kein Seltener (AllTheThings führt in der Instanz keinen); Ladebild 131872; Eingang aus der Tabelle Map (Sümpfe des Elends 77,30/35,92; AllTheThings nennt 69,20/54,80, der Client gewinnt wie bei allen, D-50). Keine Bossbeute: keines der Items der Item-Daten (sieben Bosse) und AllTheThings' für den Tempel steht in den Itemtabellen des Clients (ItemSparse 1.60.1.70888) oder im Scan; drei Items tragen die Trash-Quellen der Instanz. 21 Quests im Tempel (20 mit Geber und Ort, 3373 beginnt mit einem Gegenstand). Annahmen (nicht gefragt): die Reihenfolge des Clients gilt auch für die Uhr (D-96): sie endet mit Jammal'an, dem letzten Boss der Schwierigkeit 0, nicht mit Shade of Eranikus wie in der alten Reihenfolge des Spiels (Schwierigkeit 201); keine Spec (`docs/specs/README.md`: neue Daten aus den bekannten Quellen).

**Durchgesetzt durch:** `tools/tests/test_build_dungeons.py::test_the_sunken_temple_is_a_dungeon` (Eintrag, Aliase, Quelle, Platz, Stufe, Instanz, acht Bosse mit NPC), `::test_every_dungeon_the_data_names_has_an_entry`, `tools/tests/test_att_data.py::test_a_creature_named_only_in_an_encounter_is_a_boss_of_its_instance`, `tools/tests/test_build_dungeonquests.py::test_the_shipped_sunken_temple_quests`, `tools/tests/test_build_map.py::test_the_shipped_map_data_has_its_places` (Eingang I:109 aus dem Client), `tools/tests/test_build_dungeonart.py::test_the_snapshot_covers_the_dungeons_the_client_has`, `tests/test_boss_portraits.lua` (Reihenfolge, Porträts, Alias, Eingang, Quests).

## D-116 Leistung messen: Amisia misst seine eigene Rechenzeit im Spiel und speichert sie für den N100

**Datum:** 2026-11-12
**Entscheidung:** `/amisia leistung` (en `performance`, F-184, Spec `docs/specs/2026-11-12-leistung-messen.md`) misst, wo Amisias Rechenzeit im echten Spiel hingeht; optimiert wird damit nichts.
- **Was gemessen wird:** jeder Handler des Ereignisbusses (`ns.OnEvent`, Name "Event EREIGNIS Datei:Zeile" der Anmeldung, aus `debugstack`; der eigene Teil von Core.lua als "Core EREIGNIS"), jeder Handler von `ns.Fire` ("Fire NAME Datei:Zeile"), jedes OnUpdate-Skript ("OnUpdate ..."), die Tooltip-Erweiterungen ("Tooltip Item" und jeder Teil "Tooltip Item <Schlüssel>", "Tooltip Unit", "Tooltip Unit Duels", "Tooltip PaperDoll slot"), jeder `hooksecurefunc`-Rückruf ("Hook <Funktion> ..."), jeder wiederholende Ticker ("Ticker ..."), die vier Schleifen aus `C_Timer.After`, die sich selbst neu stellen ("Timer Feedback", "Timer ScanTrim", "Timer Sync takeover", "Timer GroupRolls"), das Neuzeichnen ("Refresh window" und "Refresh <Seite>") und der Bau der Daten ("Data <Schlüssel>", D-28). Uhr: `debugprofilestop`, sonst `GetTimePreciseSec`; ohne beide misst nichts und der Befehl sagt es.
- **Eigene Zeit:** jede Zahl einer Zeile ist die Zeit ohne die darin gemessenen Aufrufe (dazu `inc` mit ihnen); so ergeben die Zeilen zusammen Amisias gemessene Zeit ohne Doppelzählung. Eine Spitze ist ein Aufruf mit mehr als 5 ms eigener Zeit. Der Müll eines Aufrufs ist der Zuwachs von `collectgarbage("count")` in ihm (ohne die gemessenen Aufrufe darin, eine Sammlung dazwischen zählt 0); "alle Addons" im Bericht ist der Lua-Speicher des ganzen Clients.
- **Der Umschlag** (`ns.Perf.Wrap`): ohne laufende Messung prüft er eine Upvalue und ruft die Funktion als Endaufruf; keine Tabelle, kein Closure, kein Packen je Aufruf, Rückgaben und Fehler unverändert (kein pcall). Ein Fehler kostet die Zeit dieses Aufrufs; die Zählung der Verschachtelung beginnt mit jedem Frame neu. Ein Skript, das gesetzt und wieder gelöscht wird, ist einmal dort umwickelt, wo seine Funktion entsteht.
- **Immer an:** die Ladezeit der Dateien (Stempel oben in `Locales/Locale.lua`, Ende von `Core/PerfReport.lua`, der letzten Datei) und die Zeit jedes Bus- und `ns.Fire`-Handlers bis zum ersten `PLAYER_ENTERING_WORLD` nach dem Laden (zwei Uhr- und zwei Speicherabfragen je Handler, nur beim Login). Gemessen im Teststub (Lua 5.1 auf dem N100): ein Umschlag kostet ohne Messung etwa 35 ns je Aufruf mehr als der rohe Aufruf, mit Messung etwa 0,8 µs; die Anmeldung eines Handlers mit `debugstack` etwa 15 µs (bei rund 440 Anmeldungen einige Millisekunden beim Laden; im Spiel ist `debugstack` eine C-Funktion, die Zahl kann abweichen). Fehlt `debugstack` oder wirft es, heißt der Ort "?", die Anmeldung geht weiter.
- **Bedienung:** ohne Wort Start und Stopp, `an`/`aus`, `bericht`, eine Zahl Minuten (1 bis 60), `login` (die nächste Anmeldung oder `/reload` 60 s ab `ADDON_LOADED`, einmal). Höchstens 60 Minuten; `PLAYER_LOGOUT` (auch `/reload`) speichert eine laufende Messung ohne Bericht. Im Chat eine Zeile beim Start, der Bericht am Ende, sonst nichts.
- **Gespeichert:** `AmisiaDB.perf = { v = 1, arm, runs }`, die 5 neuesten Läufe mit je höchstens 60 Zeilen (Namen bis 60 Bytes) und 20 gebauten Datentabellen; im schlimmsten Fall rund 53 KB als knapper Lua-Text (`tests/test_perf_command.lua`) und rund 85 KB in der eingerückten Form der SavedVariables-Datei. Keine Spieler-, Charakter- oder Realmnamen: Namen sind feste Wörter, Ereignisse, Seitenschlüssel und "Datei:Zeile". Der Scan-Trim (D-34) lässt den Schlüssel stehen. Auf dem N100 liest `python3 tools/build.py perf` die Läufe.
- **Nicht gemessen:** Sicheres und Geschütztes (der sichere Knopf des Quest-Start-Fensters, D-113, bleibt unberührt), echte Einmal-Timer (`C_Timer.After` ohne Wiederholung), Skripte für Maus und Klicks (`OnEnter`, `OnClick` ...), die Zeit, die der Client zum Zeichnen von Amisias Frames braucht, und die Ladezeit anderer Addons. Wann und in welcher Reihenfolge etwas läuft, ändert sich nicht.

**Grund:** Nutzer 2026-11-12: "Ja, einbauen", auf den Vorschlag, statt zu raten zuerst im echten Spiel zu messen, wohin die Rechenzeit geht (rund 100 000 Zeilen, 25 OnUpdate-Skripte, ein Dutzend Tooltip-Erweiterungen, fast 30 Ticker); der N100 kann nicht im Spiel testen, die SavedVariables kommen aber zurück.

**Folge:** Annahmen (nicht gefragt): eigene Zeit statt der Zeit mit allem darin; 5 ms als Spitze; 5 Läufe zu 60 Zeilen; `Core/Perf.lua` lädt direkt nach `Core/Registry.lua` (die Locale-Dateien und die Registry bleiben vorn, `tools/tests/test_build_tool.py`), der Stempel für die Ladezeit steht darum oben in `Locales/Locale.lua`. Eine Messung, die ein anderes Addon mit `debugprofilestart` stört, zählt den Abschnitt als 0.

**Durchgesetzt durch:** `tests/test_perf_wrap.lua` (aus: Rückgaben, Fehler, keine Speicherbelegung; an: Aufrufe, eigene Zeit, längster Aufruf, Spitzen, Müll; Verschachtelung; Fehler mitten in einer Messung; `PCall`; die Namen des Busses und von `ns.Fire` mit Datei:Zeile; der Login bis zum ersten `PLAYER_ENTERING_WORLD`; ohne `debugstack`), `tests/test_perf_command.lua` (Befehl, Bericht, `bericht`, Minuten, Obergrenze, Logout, Ort, Grenzen und Größe, keine Namen, die Item-Anzeige läuft umwickelt weiter, Selbsttest), `tests/test_perf_login.lua` (`login` über ein `/reload`), `tools/tests/test_perf_report.py`.

## D-117 Layer: aus Kreatur-GUIDs erkennen, nur in der Gilde wechseln, neben anderen Layer-Addons ohne Austausch

**Datum:** 2026-11-12
**Entscheidung:** Amisia erkennt den Layer der Zone und hilft beim Wechsel innerhalb der Gilde (F-185, Spec `docs/specs/2026-11-12-layer.md`, Module `Gear/Layer.lua`, `Gear/LayerChange.lua`, `Gear/LayerWindow.lua`, Fenster `AmisiaLayerFrame`, Chip `AmisiaLayerChip`, Maße `T.LAYER`):
- **Erkennen:** die Zonen-Kennung der GUID von Kreaturen und Fahrzeugen (`Creature-0-<Server>-<Instanz>-<Zonen-Kennung>-<NPC>-<Spawn>`) aus Ziel, Maus (0,25 s Abstand) und Namensplaketten (0,1 s Abstand); nie in Instanzen, im Bosskampf, in der Kampfsperre des Chats, nie von Einheiten, die ein Spieler steuert, nie aus geheimen Werten. Je Zonenkarte (die Karte des Spielers bis zur Zone hochgestuft) wird eine Kennung zum aktuellen Layer nach zwei verschiedenen Kreaturen binnen 2 Minuten oder nach einer, wenn sie für die Karte bekannt ist (selbst gesehen oder von der Gilde gemeldet). Zonenwechsel und Instanzen machen ihn unbekannt. Nur im Speicher; 6 Stunden ohne Sichtung und die Kennung fällt heraus.
- **Namen:** "Layer A", "Layer B" ... nach aufsteigender Kennung je Karte, damit Gildenmitglieder mit denselben Kennungen denselben Buchstaben sagen; ein Buchstabe kann sich verschieben, wenn eine kleinere Kennung bekannt wird.
- **Wechsel in der Gilde:** eigene Nachrichten auf Amisias Präfix: `YQ` (GUILD: Karte, Kennung, Anfrage; 10 s), `YA` (Flüstern, nur von einem anderen frischen Layer derselben Karte, wer einladen kann, `layer.answer`), `YI` (Flüstern an einen, der geantwortet hat; 10 s). Der Gastgeber fragt (`W.Confirm`) oder lädt mit `layer.autoInvite` außerhalb des Kampfes ein; nie in einer Instanz, einmal je Minute und Spieler, sechs in zehn Minuten, nur für eine eigene Antwort der letzten 60 s mit unverändertem Layer. Der Fragende muss allein sein; mit `layer.autoAccept` nimmt Amisia genau die Einladung des Gebetenen binnen 60 s an. Ein erkannter Wechsel sagt "Gewechselt: Layer C"; `layer.autoLeave` verlässt nach `layer.leaveSeconds` nur die Zweiergruppe aus der eigenen Bitte, nie in einer Instanz.
- **Chat-Bitten (Teil 6):** die schlichte Chat-Übereinkunft anderer Layer-Addons ("inv layer", "layer 1,3") versteht Amisia nur im Gildenchat und im Flüstern von Mitgliedern der eigenen Gilde (`layer.chat`, an): Regel `SW.IsRequestLine` (höchstens 40 Zeichen, kein "?", kein "[" am Anfang, "layer" mit einem Einladewort oder "layer" allein mit Zahlen, kein Fragewort; Zahlen zählen nicht, es gibt keine gemeinsame Nummerierung); dieselbe Frage oder Einladung und dieselben Grenzen wie `YI`, ohne Frage nur, wenn die Gildenliste dieselbe Zone nennt; `YI` und Chatzeile desselben Mitglieds binnen 10 s ergeben eine Frage. "Im Gildenchat fragen" öffnet die Chatzeile mit "/g " und `layer.chatText` ("inv layer"); der Spieler sendet selbst. Danach nimmt Amisia 60 s lang die Einladung eines Gildenmitglieds an, sonst keine.
- **Neben anderen Layer-Addons (Regel):** Amisia benutzt nur sein eigenes Präfix und seine eigenen Nachrichtenarten, meldet keinen Slash-Befehl außer `/amisia` an, liest und beantwortet keine verborgenen Nachrichten (Präfixe) anderer Addons und fasst keine fremden Fenster an; es versteht nur ihre schlichten Chatzeilen im Gildenchat und im Flüstern von Gildenmitgliedern, nie öffentliche Kanäle, Sagen oder Schreien. Es nimmt keine Einladung an, um die es nicht selbst gebeten hat, und verlässt keine Gruppe, die nicht aus der eigenen Bitte entstand. Lädt ein anderes Addon zugleich ein, scheitert die zweite Einladung still. **Geändert durch D-145 (2026-11-16):** das Präfix des meistgenutzten Layer-Addons registriert und spricht Amisia (nur dessen Format, Flüstern), und der Layer ist seitdem der Server-Teil der GUID, nicht mehr die Zonen-Kennung.

**Grund:** Nutzer 2026-11-12 über ein anderes Addon, das den Layer zeigt und beim Wechsel hilft: "kannst du dir das addon ganz genau anschauen und das in amisia einbinden und es soll mit dem addon kombatipel sein und mit ähnlichen"; Rückfrage: Umfang "Anzeige + Wechsel in der Gilde", Verträglichkeit "Nebeneinander, eigenes Format". Nachtrag zu einem zweiten Addon dieser Art, das mit Chatzeilen arbeitet: "damit soll es auch kompatibel sein". Kein Code und keine Daten anderer Addons (D-03, D-04); nur öffentlich bekannte Beschreibungen ihrer Chatzeilen.

**Folge:** Annahmen (nicht gefragt): zwei Kreaturen oder eine bekannte Kennung; 6 Stunden; frisch 5 Minuten; Buchstaben nach Kennung; wer auf demselben Layer ist, antwortet nicht; "Kein Wechsel" nach 60 s; nach einer Chat-Bitte zählt jeder andere Layer als Wechsel; "Im Gildenchat fragen" öffnet nur die Chatzeile. Ungeprüft: ob die Zonen-Kennung auf dem Forever-Client die Layer trennt, ob ein Addon dort einladen, annehmen und verlassen darf (`/amisia selbsttest gruppe`: "Layer: Wechsel in der Gilde", "Layer: Kreatur-GUID"), wie lange Kennungen leben. Lehnt der Client einen Aufruf ab, sagt eine Zeile es und das Spiel fragt wie immer.

**Nachtrag 2026-11-13 (leicht zu finden):** Nutzer: "wo finde ich das mit dem layer in amisia", dann "können wir es
einfach zu finden machen". Das Fenster "Layer" hat einen eigenen Eintrag in der ersten Ebene des Minimap-Schnellmenüs
(Tooltip: der Layer jetzt; nicht mehr unter "Dungeons & Raids" nach "Karte") und eine Zeile am Ende des Reiters Gilde
(`SIDE_WINDOWS` "layer", Symbol `win_layer` aus Lucide "layers"), neben seinen Einstellungen. Ein Seitenfenster allein
hält keinen Reiter mehr offen: ein Klick auf einen Reiter ohne Seite öffnete nichts.

**Durchgesetzt durch:** tests/test_layer.lua (GUID, zwei Kreaturen, Gesteuertes, geheim, Instanz, Bosskampf, Sperre, Zonenwechsel, Ablauf, Buchstaben, Drossel, Fenster, Chip, Befehl, Minimap-Menü in der ersten Ebene, Selbsttest-Zeile), `tests/test_main_sidebar.lua` (Zeile "Layer" im Reiter Gilde), `tests/test_nav_find.lua` (Schnellmenü), tests/test_layer_change.lua (zwei Clients: Frage über GUILD, Antwort nur geflüstert von einem anderen Layer, Fremder und fremdes Präfix ohne Antwort, Bitte, Frage und sofortige Einladung, Grenzen, nur die Einladung des Gebetenen, Wechsel, Verlassen nur der eigenen Zweiergruppe, "Kein Wechsel"), tests/test_layer_chat.lua (Regel der Bitte, nur Gilde, Zone, gemeinsame Grenzen, eine Frage für YI und Chatzeile, Chatzeile geöffnet, Annehmen nur von Gildenmitgliedern nach der Chat-Bitte), `tests/ui_scene.lua` (Fenster `layer`, `layer-chip`), `tools/tests/test_contracts.py` (Nachrichtenarten und Abstände).

## D-118 Werkzeuge: eine Zeile je Scan, Stand in Worten, ehrliche Prozente, ein nächster Schritt

**Datum:** 2026-11-13
**Entscheidung:** Der Scan-Teil der Seite Werkzeuge (F-186, Spec `docs/specs/2026-11-13-werkzeuge-scans.md`) hat
vier Zeilen: Ausrüstung (Item-Scan), Quests, NPCs (Scans per Nummer, D-104), Sammler. Jede Zeile: Name, Stand in
Worten, ein Balken (`W.ProgressBar`) und "x %, etwa ... übrig" nur bei bekannter Gesamtzahl, und nur die
Aktionen des Zustands als ruhige Links: "Starten", "Fortsetzen" bei einem angehaltenen Lauf, "Anhalten" nur in
der laufenden Zeile, "Offene wiederholen (n)" nur mit offenen Items, beim Sammler "Ein-/Ausschalten" (schreibt
`tools.collect`). Regeln:
- **Ehrliche Prozente:** bezogen auf das, was der Lauf fragt: der Bereich von seinem Anfang bis zu seinem Ende
  (ein "Fortsetzen" behält den Anfang), die Liste eines Listenlaufs, die Questliste, die Liste der NPC-Phase;
  ohne Gesamtzahl kein Prozent. Restzeit aus der Rate (`SB.Duration`).
- **Kein Text mit Technik:** keine ID-Nummern, keine Datei- und Werkzeugnamen auf der Seite; auch die
  Chatzeilen der Scans nennen keine Dateien mehr. Eine leere Datei nach einem fertigen Scan heißt "Fertig: alles
  übernommen." (das Aufräumen von D-34), eine volle "Fertig: n neue ... warten auf die Übernahme.".
- **Ein Scan zur Zeit:** läuft einer, sind die Starts der anderen Zeilen grau (Tooltip mit dem Grund); auch der
  Item-Scan startet nicht, solange ein Scan per Nummer läuft.
- **Nächster Schritt**, das Erste, was zutrifft, sonst leer; nichts, solange ein Scan läuft: (1) ein Scan hielt
  in dieser Sitzung in einer Instanz an, (2) neue Einträge seit dem Laden (ein Zähler über Item-Scan, Quest-Scan,
  NPC-Scan und Sammler): ausloggen oder `/reload`, damit sie gespeichert werden, (3) Items ohne Antwort.
- **Kein roter Knopf** im Scan-Teil: die eine rote Aktion der Seite bleibt "Drops für die Website" in ihrer
  Ansicht (D-67); die Zahl der Seite in `tools/ui_red_budget.json` sinkt von 2 auf 1.
- **Leistung:** die Zeilen werden einmal gebaut; ein laufender Scan setzt einmal je Sekunde nur Texte und Balken
  (OnUpdate, nur solange die Seite offen ist); ein Band wird nur neu gelegt, wenn Aktionen kommen oder gehen.

**Grund:** Nutzer 2026-11-13 auf der Seite Werkzeuge: "wie können wir die werkzeuge und das scannen und übermittel
der daten verbesserm"; von sieben Vorschlägen "Ja, 1 bis 3" (eine Zeile je Aufgabe, Klartext statt Technik, eine
Zeile "Nächster Schritt"). Die Seite zeigte "nächste ID 302971 von 3111111" und "NPC-Scan fertig: 0 Namen
gespeichert", das wie ein Fehler aussah.

**Folge:** "3111111" war das Ende eines von Hand getippten Bereichs (Standard ist 250000); die Seite zeigt ihn
ehrlich (0 %, etwa 7 h 48 min bei 100 je Sekunde). Neu gespeichert: `scan.done`. Nicht Teil: ein Knopf für alle
Scans, die automatische Übernahme auf dem N100, Drops für die Website ohne Einfügen, die Anzeige des Austauschs in
der Gilde; der Teil "Drop-Daten" bleibt. Annahme (nicht gefragt): die Zahl der ausgelieferten Namen zeigt die
Zeile nicht (die Daten zählen Quests und NPCs nur zusammen); der Zähler neuer Einträge zählt auch den Sammler beim
normalen Spielen.

**Durchgesetzt durch:** `tests/test_tools_page.lua` (Zustände, Prozente und Restzeit, Fortsetzen, Listenlauf,
fertig mit Wartenden und übernommen, Offene, Sammler an/aus, ein Scan zur Zeit, die Reihenfolge des nächsten
Schritts, kein Dateiname und keine ID im Text), `tests/test_pages.lua`, `tests/test_drops_view.lua`,
`tests/test_scan_quests.lua`, `tests/ui_scene.lua` (`tools-idle`, `tools-running`, `tools-finished`),
`tools/tests/test_ui_layout.py::test_rule_red_budget`.

## D-119 Drops ohne Kopieren: der Datenbau schreibt die Kills als öffentliche Datei der Seite

**Datum:** 2026-11-13
**Entscheidung:** `python3 tools/build.py data` hat den Schritt "site drops" (tools/build_site_drops.py, F-187,
Spec `docs/specs/2026-11-13-drops-website.md`), vor dem BiS-Bau:
- **Archiv:** die Drop-Sätze der SavedVariables (`AmisiaDB.drops.k`, eigene und gehörte; Standard
  `~/addons/_SavedVariables/Amisia.lua`, `--sv`) gehen in `tools/drop_obs.json` (committet), mit den Regeln von
  `tools/build_scan.py` (ein Kill je Kennung, je Item die größere Zahl, die kleinere Herkunft, der frühere Tag). Das
  Addon hält Sätze nur 28 Tage und höchstens 4000; das Archiv behält sie für immer (wie D-34 für die Scans). Das
  Addon wird deswegen nie gekürzt: der Austausch in der Gilde braucht seine Sätze.
- **Datei:** jeder Kill des Archivs in Amisia-Website/data/drops-forever.js (`window.__DROPS["forever"]`: `k` als
  `[Kennung, NPC, Instanz, Schwierigkeit, Tag, G|E, [Item, Anzahl, ...]]` nach Tag und Kennung, `names` und `zones`
  nur soweit genutzt). Nur aus dem Archiv gebaut: gleiches Archiv, gleiche Bytes; ohne Kills leer geschrieben.
- **Öffentlich:** die Datei ist auf GitHub Pages lesbar, sobald sie gepusht ist (der Ledger hinter der Anmeldung
  nicht). Sie trägt darum nur Drop-Statistik: keine Spieler-, Charakter-, Gilden-, Realm- oder Kontonamen, nicht die
  Kopfzeile des Textes "Drops für die Website" (Name des Exportierenden), nicht die zufällige Client-Kennung je Kill.
  Kill-Kennungen (Hash der Leichen-GUID, D-25), Tage, Boss- und Instanznamen sind öffentlich.
- **BUILD_ID:** ändert sich der Inhalt der Datei, hebt der Schritt `BUILD_ID` in Amisia-Website/index.html (Unix-Zeit,
  mindestens alt + 1); D-33 gilt für diese Datei damit von selbst.
- **Seite:** Forever lädt die Datei (`GAMES[].drops`, `?v=BUILD_ID`, einmal; eine fehlende Datei ändert nichts).
  Loot Tables zählt Datei und Ledger (`dropObs`) je Kill-Kennung einmal (Items beider, früherer Tag, Namen des
  Ledgers vor denen der Datei); die Regel `obsThrough`/`obsIds` von `data/forever.js` gilt für beide. Einfügen und
  "Add the kills" bleiben; der Plan nennt Kills, die nur die Datei hat, "already on the site from the data build".
- **Kein** Schreiben nach Supabase aus Skripten, keine Schemaänderung, kein Netz, kein Hinweis im Addon.
**Grund:** Nutzer 2026-11-13 zu Vorschlag 6 der Seite Werkzeuge ("mach alle aber nach deinen vorschlag"): der
Spielstand mit den Drop-Daten liegt ohnehin auf dem N100, das Kopieren und Einfügen entfällt. Das Addon ist öffentlich
(CurseForge): ein Satz "deine Kills kommen von selbst" im Spiel stimmte nur für den Seitenbesitzer.
**Folge:** Live geht es mit dem Push eines Datenbaus, nicht mit einem Addon-Release. Weil `tools/build_bis.py` dasselbe
Archiv als Grundbestand der Dropraten liest (`ns.BIS.O`), ändert ein Datenbau mit neuen Kills auch
`Amisia/Data/BisData.lua`. `tools/build_scan.py` (voller Bau, `obsBosses` in `data/forever.js`) bleibt; beide lesen
dasselbe Archiv. Annahmen (nicht gefragt): kein zweites Archiv; einzelne Kills statt Summen; leere Datei statt keiner.
**Nachtrag 2026-12-21 (D-251):** Datei, BUILD_ID und Seite sind mit der Website entfernt, ebenso tools/build_site_drops.py
und seine Tests. Das Archiv bleibt: der Schritt heißt jetzt "drop archive" und ist `tools/build_scan.py` (ohne die Datei
data/forever.js, die es früher auch schrieb); er schreibt nur `tools/drop_obs.json`, das `tools/build_bis.py` und
`tools/build_dungeons.py` lesen.
**Durchgesetzt durch:** `tools/tests/test_build_scan.py::test_the_program_joins_the_drop_records_into_the_archive`,
`tools/tests/test_build_tool.py::test_data_steps_order`.

## D-120 Alles Fehlende scannen: eine Reihe über die Scans, offen nach eigenem Stempel, weiter nach dem Grund

**Datum:** 2026-11-13
**Entscheidung:** "Alles Fehlende scannen" (F-188, Spec `docs/specs/2026-11-13-alles-scannen.md`,
`Collect/ScanAll.lua`) startet nacheinander, was offen ist: die Ausrüstungsliste (`/amisia scan gear`), den
Quest-Scan, Phase A des NPC-Scans und am Ende die Items ohne Antwort. Regeln:
- **Offen sagt der Scan selbst**, mit dem, was er schon führt: nicht ganz gefragt (`scan.quests.done`,
  `scan.npcs.doneA`, bei der Ausrüstungsliste ihr eigener Stempel), oder fertig unter einem anderen Stempel. Der
  Stempel (`SB.Stamp()`, "Client-Build/Build der Listen") kommt beim Fertigwerden in `scan.gear`,
  `scan.quests.stamp`, `scan.npcs.stamp`; ein anderer Stempel fragt die Liste von vorn. Fertige Scans ohne Stempel
  (vor F-188) gelten beim Login als unter dem jetzigen Build fertig. Phase B der NPCs (Suche per Nummer, Stunden)
  ist nie offen; sie bleibt die Wahl in der Zeile NPCs.
- **Weiter nur nach dem Grund:** die Reihe hört auf das interne Ereignis `SCAN_ENDED` der Scans (Lauf, Art "done",
  "instance", "stop", "fail") und auf `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_NEW_AREA`, `PLAYER_REGEN_ENABLED`,
  `ENCOUNTER_END`, `ADDON_RESTRICTION_STATE_CHANGED`; 5 Sekunden danach startet sie den Schritt, wenn weder Kampf,
  Kampfsperre noch Instanz ihn sperren (`SB.Blocked(true)`), sonst wartet sie weiter. Keine Arbeit je Frame.
- **Von Hand angehalten heißt aus:** ein "stop" eines Scans ("Anhalten" einer Zeile oder oben, `/amisia scan
  stop`) beendet die Reihe; nichts startet gegen den Willen des Spielers. Ein Scan von Hand neben der Reihe: sie
  wartet auf sein Ende.
- **Nur die Sitzung:** die Reihe wird nicht gespeichert; nach `/reload` oder Login zeigt die Seite "Noch offen: ..."
  und den Link.
- **Seite:** die Kopfzeile von Gilde > Werkzeuge: der Plan oder was offen ist, der ruhige Link "Alles Fehlende
  scannen" bzw. "Anhalten" (kein roter Knopf, D-67); "Nächster Schritt" sagt bei laufender Reihe, dass es von
  selbst weitergeht. Befehl `/amisia scan all` (`alles`).
- **Neuer Spiel-Build:** ist die Build-Nummer der mitgelieferten Listen (`SCAN_LISTS.client`) kleiner als die des
  Clients und trägt ein Scan den Stempel eines anderen Builds, sagt einmal je Login eine Chatzeile, dass es Neues zu
  scannen gibt; nur im Expertenmodus, Einstellung `tools.scanNotice`. Nichts startet von selbst.

**Grund:** Nutzer 2026-11-13 zu Vorschlag 4 der Seite Werkzeuge ("mach alle aber nach deinen vorschlag"): die drei
Scans einzeln starten und nach jeder Instanz von Hand fortsetzen war mühsam; nach einem Build soll Amisia melden,
dass es Neues zu scannen gibt.

**Folge:** Neu gespeichert: `scan.gear`, `scan.quests.stamp`, `scan.npcs.stamp`; Einstellung `tools.scanNotice`.
Die Ausrüstungsliste beginnt nach einer Instanz neu (sie lebt nur im Lauf). Grenzen: die Scans fragen so schnell
wie bisher, nie in Instanzen; die Daten kommen erst nach dem Ausloggen und dem Datenbau des N100 ins Addon. Annahmen
(nicht gefragt): `SCAN_LISTS.client` statt `SCAN_DONE` (das Aufräumen wirft `SCAN_DONE` aus dem Speicher); die
Chatzeile einmal je Login, solange es gilt.

**Durchgesetzt durch:** `tests/test_scan_all.lua` (Reihenfolge, Fertiges übersprungen, Offene am Ende, Instanz und
Weiter draußen, Kampf, Kampfsperre, Anhalten von Hand, nichts offen, Planzeile und nächster Schritt, neuer Build mit
Stempeln, die Chatzeile einmal, nur im Expertenmodus, abschaltbar, nichts gespeichert), `tests/test_tools_page.lua`
(Kopfzeile, grauer Link, Plan, Anhalten, "Nichts offen."), `tests/ui_scene.lua` (`tools-all`).

**Nachtrag 2026-11-18 (Ausrüstungsliste):** Der Stempel der Ausrüstungsliste ist `SB.GearStamp()`: der Stempel
oben und, wenn `GearData.lua` IDs nennt, die noch kein Scan gesehen hat (`M`), deren Anzahl und Summe
(`SCAN_LISTS.gm`, von `tools/build_scan_lists.py` aus `GearData.lua`). Eine andere Liste solcher IDs öffnet den
Ausrüstungs-Scan wieder, auch ohne neuen Client-Build; ohne solche IDs bleibt der Stempel wie bisher. In `M` kommt
jede ID, die eine Quelle nennt (auch seltene Gegner und Weltdrops, vorher nur Dungeon, Beruf und Quest) und die eine
der Client-Tabellen `ItemSparse` oder `Item` kennt (vorher nur `ItemSparse`). Grund: Nutzer 2026-11-18 mit einem
Bild von 22267 Spruchwirkerturban, "Quelle unbekannt", obwohl AllTheThings General Drakkisath nennt. `ItemSparse`
fehlen Items, die allein der Server beschreibt und erst später verrät (1.60.1.70959: die Beute der Dungeons für
Stufe 55 bis 60); die Annahme vom 2026-10-06, solche IDs gebe es in Forever nicht, war falsch. Unverändert: IDs
ohne Antwort wirft das Aufräumen aus der Wiederholungsliste, wenn `ItemSparse` sie nicht kennt (`SCAN_DONE.C`);
der nächste Ausrüstungs-Scan fragt sie wieder. Durchgesetzt durch `tests/test_scan_all.lua` (eigener Stempel, andere
Liste öffnet wieder), `tools/tests/test_build_gear.py` (`client_known` mit `Item`, jede Quellenart),
`tools/tests/test_scan_ids.py` (die Listen sind aktuell).

**Nachtrag 2026-11-22 (Set-Teile):** In `M` kommen auch Forevers eigene Set-Teile (Item-ID ab 270000,
`build_gear.FOREVER_SET_PIECES`) aus der Client-Tabelle `ItemSet`, die weder `ItemSparse` noch ein Scan beschreibt
(`build_gear.set_items_unseen`). In 1.60.1.71037 sind das die 18 Tier-0.5-Sets je Spezialisierung (2098-2115, 108
Teile 280450-281003), ein Teil von Scale of the Gods und 10 Teile der Forever-Fassungen von Tier 1 (2138-2144), zusammen
119; `M` wuchs von 294 auf 413 IDs. Der Server beschreibt sie noch nicht: ein Scan des Nutzers am 2026-11-22 über
280450-281003 bekam für keins eine Antwort, und keine erlaubte Quelle hat ihre Werte (die Daten eines anderen Addons
nennen Wowhead als Herkunft, D-04). Die Grenze 270000 lässt die Sets von Classic und Season of Discovery weg, die die
Tabelle auch trägt (Teile bis 251771, rund 1900 Items, die es in Forever nicht gibt). Sobald der Server die Teile
verrät, bringen Ausrüstungs-Scan und Datenbau sie ins Archiv; ins Set des Planers (`BisData.SET`) kommen sie wie jedes
Item, sobald eine Quelle sie nennt. Grund: Nutzer 2026-11-22 nach dem Vergleich mit einem anderen Addon ("Ja, Sets
angehen"). Durchgesetzt durch `tools/tests/test_build_gear.py::test_scan_gear_asks_for_set_pieces_no_table_describes`.

## D-121 Drop-Austausch sichtbar: wer teilt nur im Speicher, "Jetzt abgleichen" einmal in der Minute, Protokoll unverändert

**Datum:** 2026-11-13
**Entscheidung:** Der Drop-Austausch (`Collect/DropSync.lua`) zeigt auf Gilde > Werkzeuge, wer teilt und wie weit man
gleich ist, und lässt sich von Hand anstoßen (F-189, Spec `docs/specs/2026-11-13-drop-austausch.md`). Regeln:
- **Nur, was das Protokoll schon sagt:** kein neues Feld, keine neue Art, Drop-Protokoll bleibt 2. Die Liste nimmt
  die Ankündigung (DV: Kills, neuester Tag, Prüfsumme und Zahl je Woche) und den Austausch selbst (wer fragt: DQ,
  DR; wer antwortet: DI, DW, DK; was ankam). Der Vergleich: "gleich" (alle vier Wochen gleich), "du holst gerade",
  "n Kills geholt"/"geholt, nichts Neues dabei" (nach seiner Ankündigung ganz geholt), "hat weniger als du"/"hat n
  Kills von dir geholt" (was er ankündigte, war hier schon), "hat mehr/andere: wartet" (wartet aufs Holen), "hat
  andere: beim nächsten Abgleich", "fragt bei dir an" (fragt ohne gehörte Ankündigung). Merge nimmt nie etwas
  zurück, darum bleibt "geholt" und "war schon hier" bis zur nächsten Ankündigung wahr.
- **Nur im Speicher, nur Gildenmitglieder:** Name ist der Absender des Servers in der Schreibweise der Gildenliste,
  aufgenommen erst nach `ns.TrustWait(name, "member")`; höchstens 40 (das am längsten nicht gesehene geht); nie
  gespeichert, nie gesendet (D-25). Zahlen einer Ankündigung begrenzt (Kills 0-999999, neuester Tag in den
  behaltenen Tagen).
- **"Jetzt abgleichen"** (ruhiger Link, `/amisia drops sync`/`abgleichen`): eine DV an die Gilde wie die
  automatische, dazu sofort holen bei gehörten Mitgliedern, die nur auf ihre Streuung (0-30 s) warten; die Wartezeit
  eines beschäftigten Absenders (DW) bleibt. Höchstens einmal in der Minute nach der letzten Ankündigung (auch der
  automatischen, gezählt ab dem Absenden): jeder Empfänger verwirft eine zweite DV desselben Absenders innerhalb von
  60 Sekunden ohnehin; die 30 Minuten der automatischen Ankündigung bleiben (sie schützen den Gildenkanal vor
  Funk ohne Klick). Grau mit Grund: Teilen aus, keine Gilde, Instanz, Kampf, Kampfsperre, Raid-Abgleich,
  Schlachtfeld, läuft schon, nichts anzukündigen und niemand zu holen, "Wieder in n s.". Alles Weitere über die
  bisherigen Grenzen (Sitzungsbytes, 30 Anfragen je Stunde, eine offene Anfrage).
- **Ergebnis aus dem, was ankam:** ein Lauf endet frühestens 45 s nach dem Klick, sobald nichts geholt wird und
  keine Anfrage auf ihren Blob wartet, spätestens nach 3 Minuten: "n Mitglieder haben geantwortet, m neue Kills"
  (geantwortet: fragte oder antwortete in der Zeit) oder "niemand hat geantwortet"; 5 Minuten sichtbar.
- **Seite:** die Statuszeile sagt, wann dieser Client sich zuletzt ankündigte und zuletzt Kills empfing ("letzter
  Austausch" entfällt); "Wer teilt (n)" zeigt die Mitglieder an der Stelle der Bossliste (10 Zeilen, Scrollbalken).
  Aktualisiert über das interne Ereignis `DROPSYNC_CHANGED` (höchstens einmal je Sekunde) und, solange sich etwas
  von selbst ändert (Lauf, Minute, Alter in der Liste), einmal je Sekunde über den Takt der Seite; nichts je Frame.

**Grund:** Nutzer 2026-11-13 zu Vorschlag 7 der Seite Werkzeuge ("mach alle aber nach deinen vorschlag"): "letzter
Austausch noch keiner" sagte nicht, ob und mit wem getauscht wird.

**Folge:** Kein neuer gespeicherter Schlüssel, keine Einstellung, keine Nachricht. Grenze: ein Mitglied, das vor
diesem Client online war und nichts Neues hat, kündigt erst nach einem neuen eigenen Kill wieder an und fehlt bis
dahin in der Liste; "Jetzt abgleichen" bittet niemanden um seine Ankündigung (das bräuchte eine Protokolländerung).
Annahmen (nicht gefragt): nur Sitzung; die Mitglieder an der Stelle der Bossliste; 60 s Abstand; 45 s/3 min/5 min.

**Durchgesetzt durch:** `tests/test_drop_who.lua` (wer teilt nach einer DV, Zustände über ein Holen, der Lauf mit
Ergebnis, die Minute, die Gründe, ein Fremder erscheint nie, nichts gesendet oder gespeichert, Deckel 40, Zahlen
geprüft, `/amisia drops sync`), `tests/test_drops_view.lua` (Statuszeile, Links, Tooltips, leere Liste mit Grund,
Zeile mit Klassenfarbe, Takt der Seite, Ergebnis, Layout), `tests/ui_scene.lua` (`tools-who`).

## D-122 Der N100 übernimmt den Spielstand von selbst: dritter Auslöser, ein Branch je Tag, nie nach main

**Datum:** 2026-11-13
**Entscheidung:** Erweitert D-51 und D-103: `tools/auto_data.py` hat einen dritten Auslöser C, die SavedVariables
`~/addons/_SavedVariables/Amisia.lua` (F-190, Spec `docs/specs/2026-11-13-spielstand-uebernehmen.md`).
- **Nur wenn A und B nichts bauen** und kein neuer Client-Build wartet (ein Export eines neueren Builds als die
  Daten auf main, nicht versucht, sein Bericht jünger als ein Tag; oder ein unvollständig geladener Build von
  wago.tools): der Datenbau soll den Spielstand mit den Tabellen von main bauen, nicht einen halben Client-Build
  mitnehmen. Ein versuchter, nicht auf main gelandeter Build hält C nicht auf; der Block nennt ihn dann.
- **Wann:** der Inhalt (SHA-256; Größe und Zeit nur als Vorabblick) weicht von der zuletzt übernommenen Datei ab
  (`~/addons/_auto/amisia-sv.json`), die Datei ruht seit `SV_SETTLE` = 5 Minuten, und der letzte Lauf von C ist
  `SV_GAP` = 6 Stunden her. `--force-sv` übernimmt sofort; aus mit `~/addons/_auto/amisia-sv.off` oder
  `AMISIA_AUTO_SV=0`. Ein Lauf zählt für den Abstand, auch wenn er abbricht.
- **Wie:** im Worktree `~/addons/.amisia-auto`, losgelöst auf dem committeten main: `build.py data --sv <Datei>`;
  keine Änderung an Archiven und erzeugten Dateien heißt "nichts Neues" (kein Branch, keine Prüfung); sonst
  `build.py check`, Commit (auch rot), Branch `auto/sv-<JJJJ-MM-TT>` auf den Commit. Ein zweiter Lauf am selben Tag
  fängt wieder bei main an und setzt den Branch des Tages neu. Die neuesten 5 `auto/sv-*` bleiben, ältere werden
  gelöscht; `auto/data-*` bleiben. Der Worktree wird immer entfernt.
- **Festhalten:** ein Block "Spielstand vom <Zeit der Datei>: ..." in `~/addons/_auto/amisia-data.txt` (zwischen dem
  Bericht eines Client-Builds und der Zeile von wago.tools; jeder neue Bericht behält ihn): Branch und Commit,
  Prüfung grün oder ROT mit den ersten fehlschlagenden Zeilen, "Neu gegenüber main" (neue und geänderte Einträge
  je Archiv gegenüber dem committeten main: Items, Item-Quellen, Questnamen, NPC-Namen, beobachtete Quests,
  Quest-Items, Quest-Merkmale, Eingänge, Lehrer, Kills) und die geänderten Dateien.
- **Veralteter Bericht:** hat main die Daten des Client-Builds, über den der Bericht spricht, ersetzt der nächste
  Lauf ihn einmal durch eine Zeile "main hat diese Daten inzwischen".
- **Weiter verboten (D-51):** kein Push, kein Merge, kein Commit auf main, kein Release, keine Änderung an den
  SavedVariables; kein Netz durch C. Der Timer bleibt derselbe; keine neue systemd-Einheit.

**Grund:** Nutzer 2026-11-13 zu Vorschlag 5 der Seite Werkzeuge ("mach alle aber nach deinen vorschlag"): die
Scan-Daten lagen nach dem Ausloggen auf dem N100, kamen aber erst mit einem Datenbau von Hand ins Addon, meist kurz
vor einem Release, wo ein Dungeonname ohne Eintrag aus dem Spielstand die Prüfung rot machte.

**Folge:** Zu Beginn einer Sitzung meldet Claude auch den Block "Spielstand vom ..." (was neu ist, ob rot).
Veröffentlicht wird wie bisher nur auf Wort des Nutzers: `build.py data` auf main, dann `build.py release`.
Ein Abend voller Logouts kostet höchstens einen Bau und eine Prüfung je 6 Stunden. Annahmen (nicht gefragt): 6 h,
5 min, ein Branch je Tag, 5 Branches, was als "neu" zählt; kein CHANGELOG-Eintrag (kein Spieler merkt es, D-60).

**Durchgesetzt durch:** `tools/tests/test_auto_data.py` (Ruhe und Abstand, gleicher Inhalt, `--force-sv`, A und B
vor C, wartender Build, "nichts Neues" ohne Branch, rote Prüfung mit Branch, kaputte Datei, Block neben Bericht und
Blick, veralteter Bericht, Worktree entfernt, main und sein Arbeitsverzeichnis unverändert auch wenn schmutzig,
nur die neuesten 5 Branches, `--dry-run`, Schalter).

**Nachtrag 2026-12-21 (D-253):** Grüne Daten eines `auto/*`-Branches kopiert Schritt E jeden Morgen auf den eigenen PC; gepusht, gemergt und veröffentlicht wird weiter nur auf Zuruf.

## D-123 Questgegenstände: ein eigener Abschnitt in den Einstellungen, ein Weg hin und zurück

**Datum:** 2026-11-13
**Entscheidung:** Die Einstellungen der Questgegenstände (F-173, F-181) stehen in einem eigenen Abschnitt
"Questgegenstände" (`questitems`, Reiter Dungeons & Raids, order 54, Seite Quests, F-193; registriert in
`Gear/QuestItems.lua`), nicht mehr mitten im Abschnitt Quests. Oben steht ein Knopf
"Fenster "Questgegenstände aufräumen" öffnen", darunter "Questgegenstände im Tooltip", "Questgegenstände ohne
Nachfrage löschen" und "Fenster bei Gegenständen, die eine Quest starten". Die gespeicherten Schlüssel bleiben
`quests.itemTooltip`, `quests.itemNoAsk`, `quests.startPopup`: kein Schritt in `Core/Migrate.lua`, nichts geht
verloren. Das Fenster "Questgegenstände aufräumen" hat unten rechts den Link "Einstellungen" zu diesem Abschnitt.
Die Suche im Hauptfenster findet den Abschnitt auch über "aufräumen", "Taschen", "löschen", "überflüssig",
"questitems" (`Search.SECTION_WORDS`).

**Grund:** Nutzer 2026-11-13: "kann man es besser finden wo die einstellung ist mit dem q items die man nicht mehr
brauch". Bisher führten nur der kleine Link "Aufräumen" auf der Seite Quests und `/amisia questgegenstaende` zum
Fenster; die Schalter standen zwischen Quest-Seite und Gruppen-Queststand.

**Folge:** Feature F-193. Der Link "Aufräumen" auf der Seite Quests und der Befehl bleiben. Annahmen (nicht gefragt): eigener
Abschnitt statt Umbenennen von Quests, order 54 (50 hat der Quellen-Sammler), das Start-Fenster (F-181) gehört mit
in den Abschnitt, die Schlüssel ziehen nicht um.

**Durchgesetzt durch:** `tools/tests/test_contracts.py` (Abschnitt in ARCHITECTURE.md), `tests/test_settings_tips.lua`
und `tests/test_settings_pages.lua`.

## D-124 Layer über die Gilde hinaus: nur die Chat-Zeile, Helfen als Einstellung, ein Selbsttest dazu

**Datum:** 2026-11-13
**Entscheidung:** Ändert D-117 in einem Punkt: der Layer-Wechsel endet nicht mehr an der Gildengrenze (F-191, Spec
`docs/specs/2026-11-13-layer-fuer-alle.md`). Regeln:
- **Der Weg ist die Chat-Zeile:** die kurze Bitte ("inv layer", `SW.IsRequestLine`), die Spieler mit und ohne
  Layer-Addon schreiben. Amisias eigene Nachrichten (YQ, YA, YI) bleiben in der Gilde; die versteckten Nachrichten
  eines anderen Addons spricht Amisia weiter nicht (D-04 gilt: Ideen und Anordnung, kein Code, kein Format aus
  fremdem Code).
- **Fragen kann jeder:** "Im Kanal fragen" öffnet die Chatzeile mit `/<layer.channel> <layer.chatText>`, der Spieler
  schickt sie selbst ab (Addons schreiben nicht in den Chat). 60 Sekunden lang ist die nächste Einladung der
  Wechsel, egal von wem; `layer.autoAccept` nimmt sie an.
- **Helfen ist eine Einstellung, aus:** `layer.others` lässt Amisia Bitten von Fremden (Flüstern, Kanäle) mit einer
  Frage beantworten, höchstens eine in 5 Sekunden; `layer.othersAuto` lädt ohne Frage ein, aber nur bei einer Bitte
  in einem Kanal der eigenen Zone. Die Grenzen der Einladungen sind die von D-117. Ohne `layer.others` schaut Amisia
  keine Kanalzeile an; Sagen und Schreien nie.
- **Selbsttest (F-192):** `/amisia selbsttest layer` prüft im Client, was D-117 und diese Entscheidung offen lassen:
  die Zonen-Kennung der Kreaturen in Sicht, die Wechsel der Sitzung, und ob das Spiel Einladen, Annehmen und
  Verlassen ohne Tastendruck sperrt. Er lädt nur einen Namen ein, den niemand hat, und ruft Annehmen und Verlassen
  nur auf, wenn sie nichts tun können (allein, keine Einladung offen). Nichts wird gespeichert.

**Grund:** Nutzer 2026-11-13: "das layer ding soll auch mit anderen spieler und addons gehen nicht nur mit
gildenmitgliedern", davor zu Vorschlag 2 der Verbesserungen (Selbsttest für den Layer): "Erst Punkt 2".
**Folge:** Annahmen (nicht gefragt): Helfen ist aus, damit niemand, der Amisia wegen der Beute installiert hat,
Fragen von Fremden bekommt; ohne Frage nur im Zonenkanal; Kanal 1 als Vorgabe. Offen beim Nutzer: ob Amisia das
versteckte Format eines anderen Layer-Addons sprechen soll (dafür müsste dessen Code gelesen werden, was D-04
verbietet).
**Durchgesetzt durch:** tests/test_layer_others.lua (aus: nichts; Frage, Abstand, Zonenkanal, Grenzen, Kanal-Bitte,
ohne Gilde, Spur), tests/test_selftest_layer.lua (Bericht, Urteile, drei Aufrufe, gesperrt, Gruppe, Kampf, keine
Funktionen, nichts gesendet), tests/test_layer_chat.lua (ohne die Einstellung bleiben Fremde und Kanäle ungelesen).

## D-125 Minimap-Symbol: Ziehen am Rand, Alt + Ziehen frei

**Datum:** 2026-11-13
**Entscheidung:** Das Amisia-Symbol an der Minimap hat zwei Arten zu ziehen (F-195). Ohne Taste wandert es wie
bisher am Rand der Minimap (`settings.minimap.angle`). Hält man beim Beginn des Ziehens Alt, folgt es der Maus
über den ganzen Bildschirm und bleibt beim Loslassen dort (`settings.minimap.x`/`y`: die Mitte, von unten links
gemessen, im Maßstab des Symbols; nur beide Zahlen zusammen, sonst gilt der Rand). Es bleibt ganz auf dem
Bildschirm. Ein Ziehen ohne Alt setzt es zurück an den Rand, ebenso "Fensterposition zurücksetzen"
(`ns.ResetMinimapPosition`). Das Symbol bleibt ein Kind der Minimap (blendet sich mit ihr aus).

**Grund:** Nutzer 2026-11-13: "das minimap button soll mit alt + maustaste freiverschiebbar sein".

**Folge:** Der Tooltip nennt "Ziehen: Am Rand verschieben" und "Alt + Ziehen: Frei verschieben". Annahmen (nicht
gefragt): Alt zählt nur beim Beginn des Ziehens; frei heißt überall auf dem Bildschirm, nicht nur nahe der
Minimap; kein eigener Schalter in den Einstellungen.

**Durchgesetzt durch:** `tests/test_minimap.lua` (freie Stelle unter dem Mauszeiger, auf dem Bildschirm gehalten,
übersteht die Prüfung der Einstellungen, ohne Alt zurück an den Rand, Zurücksetzen).

## D-126 Raid-Notiz: Offiziere und Raidleitung aus der Gilde senden, alle sehen sie, auch im Kampf

**Datum:** 2026-11-13
**Entscheidung:** Spec `docs/specs/2026-11-13-raid-notiz.md` (F-196). Eine Raid-Notiz für Cooldowns und
Einteilungen auf der Seite Raid > Raid-Notiz (alle sehen sie) und im Fenster "Raid-Notiz".
- **Senden** dürfen Offiziere (Rang-Flag 22) sowie Raidleiter und Assistenten des eigenen Raids, solange sie
  Gildenmitglieder sind (Datenblöcke nimmt Amisia nur aus der Gilde, D-12); geprüft beim Empfänger mit seiner
  eigenen Raidliste. Nur im eigenen Raid, nie im Kampf oder in der Kampfsperre, eine Notiz je 10 s.
- **Schreiben** (Feld und Vorlagen, `RN.CanEdit`): wer senden darf, und ein Offizier (oder der Charakter des Autors,
  `ns.SelfMayOfficer`, D-92) auch außerhalb eines Raids, um Notizen und Vorlagen vorzubereiten; "An Raid senden" ist
  dann sichtbar, aber aus, bis er im Raid ist (Nachtrag 2026-11-14). Für alle anderen ist das Feld gesperrt und grau,
  ohne Schreibmarke (`W.EditArea`: `SetLocked`).
- **Weg:** die erste Sendung als Blob `RN` in den Raid; danach kündigt der Absender sie an (`NV`, alle 240 s, bald
  nach einem Beitritt), wer sie nicht hat, fragt (`NQ`) und bekommt sie geflüstert. Ein ungefragter Blob im
  Flüstern wird verworfen; der Text ganz geprüft (4000 Bytes, 120 Zeilen, keine Steuerzeichen); eine Notiz älter als
  12 Stunden (oder mehr als 5 Minuten voraus) wird weder angekündigt noch angenommen. Ein zu langer Text wird nicht
  gekürzt, sondern nicht gesendet.
- **Anzeige:** der fremde Text wird entschärft (jedes `|` verdoppelt), erst danach setzt Amisia Zielmarkierungen
  (`{stern}`, `{star}`, `{rt1}` ...), Klassenfarben für Namen aus dem Raid (ein Vorname nur, wenn ihn genau einer
  trägt; Wortgrenzen zählen Umlaute als Buchstaben) und Gold für die Zeilen mit dem eigenen Namen. Keine Zauber-
  oder Gegenstandssymbole, keine Links; auch auf der Seite steht ein empfangener Text mit seinen Zeichen, nie als Code.
- **Fenster:** kein geschützter Rahmen; öffnen, schließen und scrollen auch im Kampf, verschieben und Größe
  ändern danach. Ein Schloss sperrt Stelle und Größe (gesperrt gehen Klicks durch). Escape schließt es nicht.
  Eine neue Notiz öffnet es (abschaltbar), im Kampf erst danach.
- **Daten:** `AmisiaDB.raidNote` (Vorlagen bis 30, die aktuelle Notiz, der Entwurf, die eigene Notiz) und
  `settings.raidNoteWindow`; Einstellungsabschnitt `raidnote`.

**Grund:** Nutzer 2026-11-13: "eine notiz machen wie bei methodraid cool für cds und einteilungen die man infight
öffnen kann und auf eine bestimmte posi machen kann"; Antworten zur Spec: Offiziere + Raidleiter/Assist,
Vorlagen ja (30), Fenster öffnet sich selbst (abschaltbar), eigene Notiz gleich mit bauen; "Passt, bauen".
Nachtrag 2026-11-14 nach dem ersten Test: "kann in dem fenster nichts eingeben" (außerhalb eines Raids nahm das Feld
die Schreibmarke an und verwarf dann still jede Eingabe); auf den Vorschlag "Offiziere schreiben und speichern
Vorlagen auch außerhalb, senden nur im Raid, gesperrtes Feld grau": "Ja, umbauen".

**Folge:** Keine Timer und keine Ansagen im Kampf (kein Boss-Mod). Ein Gast-Raidleiter außerhalb der Gilde kann
nicht senden; die Seite sagt es. Wer eine Notiz gesendet hat, kündigt sie an; verlässt er den Raid, bekommen
Nachzügler sie nicht mehr (Annahme, nicht gefragt). Fremde Notiz-Formate werden nicht eingelesen (D-03, D-04).

**Durchgesetzt durch:** `tests/test_raidnote.lua` (Anzeige, Entschärfen, Namen, eigene Zeilen, Grenzen, Vorlagen,
eigene Notiz, kaputte Daten, Rechte, Fenster mit Schloss, Kampf und Zurücksetzen, Seite nur lesbar, Minimap-Menü),
`tests/test_raidnote_share.lua` (Offizier, Assistent, Raider ohne Rang, Gast außerhalb der Gilde, Nachzügler über
NV/NQ, keine zweite Frage, neuere Notiz ersetzt, gefälschte, ungefragte und unsaubere Notiz verworfen, Kampf),
`tools/tests/test_contracts.py` (Nachrichtenarten, Blob-Art, Schlüssel, Abschnitt).

## D-127 [Einladen] hinter "ist jetzt online": ein Addon-Link des Clients, kein eigener Chat

**Datum:** 2026-11-13
**Entscheidung:** Hinter der Zeile des Spiels "<Name> ist jetzt online." (`ERR_FRIEND_ONLINE_SS`, Gilde und
Freundesliste) hängt Amisia ein blaues "[Einladen]" an (F-197, `Raid/OnlineInvite.lua`). Es ist ein Addon-Link
des Clients (`|Haddon:Amisia:inv:<Name>|h`); den Klick meldet der Client über `EventRegistry` "SetItemRef" (auf
Forever, TBC Anniversary und Era gleich, Blizzards Quelle `ItemRefHandlersShared.lua`), Amisia lädt dann mit
`C_PartyInfo.InviteUnit` ein. Kein Hook auf `SetItemRef`, kein Ersetzen von Chatzeilen anderer Art. Kein Link
für sich selbst, für jemanden in der eigenen Gruppe oder wenn man in der Gruppe nicht einladen darf (Leiter; im
Raid auch Assistenten); eine geheime Zeile (Kampfsperre) bleibt, wie sie ist. Einstellung `invites.onlineLink`
(an) im Abschnitt Gruppeneinladungen.
Nachtrag 2026-11-14: Der Name in derselben Zeile steht in seiner Klassenfarbe (`invites.onlineClass`, an); die Klasse
aus der Gildenliste, sonst aus der Freundesliste (Klassenname des Clients zum Kürzel); ohne Klasse bleibt die Zeile.
Nur diese Zeile, im selben Filter. Nutzer mit Bildschirmfoto: "können wir den namen die online kommen in der
Klassenfarbe machen".

**Grund:** Nutzer 2026-11-13 mit Bildschirmfoto: "wenn leute online kommen das da so invite text steht und man
drauf drücken kann und sie so einlädt".

**Folge:** Keine fremde Bibliothek nötig (Frage des Nutzers am selben Tag nach LibDataBroker und LibDeflate:
Packen macht `C_EncodingUtil`, das Minimap-Symbol und das Addon-Fach sind eigen; D-03, D-04). Annahmen (nicht
gefragt): an als Standard, auch für Freunde, keine Nachfrage vor dem Einladen.

**Durchgesetzt durch:** `tests/test_online_invite.lua` (deutsche und englische Zeile, Felder nach dem Namen, andere
Zeilen, sich selbst, geheime Zeile, Schalter, ohne Einladerecht, Leiter, schon in der Gruppe, Klick, fremde Links,
Klassenfarbe aus Gilde und Freundesliste, ohne Klasse, Schalter der Farbe).
**Nachtrag 2026-11-15:** Nutzer: "soll in deutsch oder englisch sein je nach spracheinstellung". Ist Amisias Sprache
(`ui.language`, D-128) nicht die des Clients, baut der Filter die Zeilen "ist jetzt online." (`ERR_FRIEND_ONLINE_SS`)
und "ist jetzt offline." (`ERR_FRIEND_OFFLINE_S`) mit Amisias eigenen Worten neu (`OI.InLanguage`, der Spielerlink des
Clients bleibt), damit Zeile und [Einladen] eine Sprache sprechen. Bei gleicher Sprache bleiben sie, wie das Spiel sie
schreibt. Durchgesetzt durch `tests/test_online_invite.lua` (englischer Client, deutsches Amisia, online und offline).

## D-128 Sprache wählen: jede Datei wartet auf ADDON_LOADED (`ns.Load`)

**Datum:** 2026-11-14
**Entscheidung:** Der Spieler wählt die Sprache von Amisia (F-199): Einstellungen, Allgemein, Oberfläche,
"Sprache (Language)" mit "Wie der Client (...)" (Standard), "Deutsch", "English"; dazu `/amisia sprache de|en|auto`
(englisch `language`). Gespeichert als `ui.language` ("auto", "deDE", "enUS"; alles andere zählt als "auto"). Die
Wahl gilt nach dem Neuladen; die Einstellung fragt "Jetzt neu laden?", der Befehl sagt es im Chat. Weil der Client
`AmisiaDB` erst nach allen Dateien lädt und rund 1.700 Texte schon beim Laden übersetzt werden, legt jede Datei
außer `Locales/Locale.lua`, den erzeugten `Data/*` und dem Datenteil von `Core/LazyData.lua` ihren Inhalt in
`ns.Load(function() ... end)`; `Locales/Locale.lua` liest bei `ADDON_LOADED` von Amisia die Wahl, führt die Inhalte
in TOC-Reihenfolge aus (ein Fehler hält nur seine Datei an) und gibt das Ereignis an den Kern weiter
(`ns.CoreLoaded`). `ns.LOCALE` bleibt die Sprache des Clients (Spieldaten, Scans), `ns.LANG`/`ns.GERMAN` die
gewählte.

**Grund:** Nutzer 2026-11-14: "Amisia soll komplett in deutsch und englisch sein je nach auswahl aber als standart
client sprache wählen". Weg A der Spec `docs/specs/2026-11-14-sprache-waehlen.md` ("Dateien warten") statt eines
zweiten Addons oder des Umbaus jeder einzelnen Stelle.

**Folge:** Eine neue Datei beginnt mit `local ADDON, ns = ...`, dann `ns.Load(function()`, und endet mit `end)`.
Die Datenbauer (`tools/build_*.py`) schreiben `Data/*` wie bisher. Tests, die eine Datei mit eigenem `ns` laden,
geben ihm `Load = function(fn) fn() end`. Namen aus dem Spiel übersetzt Amisia nie. Offen, nicht geprüft: Blizzards eigene TOCs
kennen `## LoadSavedVariablesFirst: 1` auf allen drei Clients; ob ein fremdes Addon das darf, ist im Spiel nicht
geprüft. Falls ja, ginge es ohne den Rahmen; bis dahin bleibt er. `/amisia leistung` zählt unter "Dateien" jetzt auch
das Laden von `AmisiaDB` und die Inhalte der Dateien.

**Nachtrag 2026-11-14 (F-202, D-130):** Die Inhalte laufen nicht mehr beim `ADDON_LOADED` des Kerns, sondern erst,
wenn auch jedes Modul, das laden wird, sein `ADDON_LOADED` hatte: zuerst die des Kerns, dann die des Raid-Moduls,
dann die des Ausrüstungs-Moduls, je in TOC-Reihenfolge, danach einmal `ns.CoreLoaded`. Welche Module laden werden,
fragt `Locales/Locale.lua` beim `ADDON_LOADED` des Kerns den Client (`C_AddOns.GetAddOnInfo`, `IsAddOnLoadable`,
`GetAddOnEnableState`, `IsAddOnLoadOnDemand`, ersatzweise die alten globalen Funktionen; das Ausrüstungs-Modul nur
auf Forever). Wartet bei `PLAYER_LOGIN` noch etwas, laufen die Inhalte dann (und `PLAYER_LOGIN` geht einmal an die
Handler, `ns.LoginLoaded`); ein Modul, das der Client danach noch lädt, führt seine Inhalte sofort aus und seine
`ADDON_LOADED`-Handler bekommen das Ereignis des Kerns nachgereicht (`ns.LateLoaded`). Die erste Datei eines Moduls
(`Raid/Module.lua`, `Gear/Module.lua`) läuft sofort, ohne `ns.Load`.

**Durchgesetzt durch:** `tools/tests/test_load_order.py` (jede Datei mit dem Rahmen, `Locales/Locale.lua` zuerst,
was sofort lädt, ohne Texte), `tests/test_language.lua` (deutscher Client, Englisch gewählt: Texte, Zahlen, Daten,
Befehl, Frage zum Neuladen, kaputte Wahl), `tests/test_language_de.lua` (englischer Client, Deutsch gewählt), `tests/test_module_load.lua`.

## D-129 Zielfenster mit Kompass: auch die Kartenmarkierung des Clients, ersetzt den Pfeil

**Datum:** 2026-11-14
**Entscheidung:** Das Fenster "Ziel" (F-203, `AmisiaArrow` in `Gear/Map.lua`) ersetzt Amisias kleinen Pfeil: ein dunkles
Kärtchen mit goldenem Rand, links ein Kompassring (eigene Form `compass_ring`, dreht sich mit der Blickrichtung, das
Dreieck zeigt nach Norden) mit dem Pfeil zum Ziel, rechts Name, Entfernung, die Zeit aus der Geschwindigkeit, mit der man
sich nähert (über etwa eine Sekunde geglättet, unter 1 Yard je Sekunde keine), Koordinaten mit Zone und die eigenen;
kompakt nur Kompass und Entfernung (`map.compact`). Es zeigt Amisias Ziel, sonst die Kartenmarkierung des Clients
(Strg + Klick auf die Weltkarte, `C_Map.GetUserWaypoint`). `map.arrow` hat jetzt den Standard "on" (jedes Ziel);
"auto" heißt "Nur ohne Pfeil des Clients". Das X löscht Amisias Ziel, sonst die Markierung des Clients; im Kampf, in
einer Instanz oder in der Kampfsperre erst danach (D-62). Ankommen an der Markierung: eine Chatzeile, mit
`map.autoClear` geht die Markierung.

**Grund:** Nutzer 2026-11-14 mit Bildschirmfoto eines anderen Addons: "können wir die mappin funktion von ...
übernehmen". Eigene Umsetzung, kein Code, keine Bilder und kein Name des anderen Addons (D-03, D-04). Antworten zur
Spec `docs/specs/2026-11-14-zielfenster.md`: "Ja, beides", "Ersetzen, immer zeigen", "Passt, bauen".

**Nachtrag 2026-12-29** (F-404, Nutzer: "cleaner, ... moderner", dann ein Bild einer Kompass-App: "In diese Richtung will
ich"): Aus dem Kärtchen wird ein runder Kompass (`compass_ring`: Skala alle 5 Grad, Norden rot; `compass_mark`: die feste
Marke oben) mit aufrechten Buchstaben und der Blickrichtung in Grad, darunter eine kleine Karte mit Name, Entfernung,
Zeit, Koordinaten und Ort (Nutzer: groß alles, klein "nur die Meter" und der Kompass), so breit wie ihr Text. Eigene Zeichnung in Amisias Gold, nichts aus der App. Er dreht sich mit jedem Bild, gerechnet
wird die Entfernung weiter zehnmal je Sekunde. Das X (`W.ResetButton`) erscheint nur unter der Maus, die eigenen Koordinaten stehen im
Tooltip, "Kompakt" nur noch im Rechtsklick-Menü und in den Einstellungen.

**Folge:** Nur Forever (die Karte und die Markierung des Clients gibt es nur dort). Keine eigene Art, Markierungen zu
setzen; keine Liste mehrerer Wegpunkte (das sind die Routen, F-167).

**Durchgesetzt durch:** `tests/test_map_arrow.lua` (Ring, Drehen, Zeit, Koordinaten, Kompakt, Menü, X),
`tests/test_map_waypoint.lua` (Markierung des Clients, "auto", Vorrang des Amisia-Ziels, X, Ankommen, Kampf),
`tests/test_map_data.lua` (Standards).

## D-130 Module: Kern, Raid, Ausrüstung & Dungeons; der Kern ruft kein Modul, die Module sich nur geprüft

**Datum:** 2026-11-14
**Entscheidung:** Amisia besteht aus drei Teilen (F-202, Spec `docs/specs/2026-11-14-module.md`): dem Kern
(`Amisia`), dem Raid-Modul (`Amisia_Raid`) und dem Modul "Ausrüstung & Dungeons" (`Amisia_Gear`). Welche Datei zu
welchem Teil gehört, steht an einer Stelle, `tools/modules.py`:
- **Ausrüstung & Dungeons:** jede Datei mit `[AllowLoadGameType camelot]`, außer `Raid/Handover.lua` und
  `UI/Pages/Export.lua` (Raid-Funktionen nur auf Forever, sie gehören zum Raid und behalten ihre Markierung); dazu
  `Gear/Module.lua`, `Core/SelfTestLayer.lua` (jetzt auch camelot) und `Locales/enUS_gear.lua`, `enUS_world.lua`.
- **Raid:** `Raid/*` außer `Raid/Alts.lua` (Twinks sind Kern), die Raid-Seiten und -Fenster (`UI/Pages/Raids`,
  `Lineup`, `RaidCheck`, `RaidLogRolls`, `RaidLog`, `Rolls`, `RaidNote`, `Awards`, `Stats`, `Points`, `SoftRes`, `Bank`,
  `Members`, `Calendar`, `Export`), `UI/SoftResImport.lua`, `UI/Signup.lua`, `UI/RaidCalendar.lua`, `UI/Setup.lua`
  (der Einrichtungsassistent stellt nur Raid-Einstellungen ein), `Core/SelfTestCalendar.lua`,
  `Core/SelfTestCalendarWrite.lua`, `Core/SelfTestGroup.lua` (Selbsttests nur der Raid-Teile) und
  `Locales/enUS_raid.lua`, `enUS_raid2.lua`, `enUS_raidcheck.lua`. Die Aufnahme (Sitzungen, Beute, Gildenbank,
  Export) zieht aus `Core/Core.lua` nach `Raid/Record.lua`.
- **Kern:** alles andere, auch `UI/LootToast.lua` (die Item-Anzeige gilt für jede Beute) und `Core/SelfTestData.lua`.

Richtung: Ein Modul darf den Kern direkt aufrufen. Der Kern ruft ein Modul und die Module rufen sich gegenseitig
nur geprüft auf (`if ns.X then`, `ns.X and ns.X.f()`, `if not ns.X then return end` oder `ns.HasModule("raid")`
bzw. `"gear"`), sonst über die Registry (Seiten, Karten, Einstellungen, Befehle) und `ns.Fire`/`ns.Listen`/
`ns.OnEvent`. Was beim Laden einer Datei läuft, nennt keinen Teil, der später lädt (Reihenfolge Kern, Raid,
Ausrüstung). Hilfen, die mehrere Teile brauchen, liegen im Kern (`ns.CleanNote`, `ns.SoftResAge`,
`ns.UpgradePctText`, `ns.UpgradeSortValue`). Ein Text, den der Kern oder beide Module brauchen, steht in
`enUS_core.lua` (oder `enUS_selftest.lua`). Jedes Modul meldet sich in seiner ersten Datei (`Raid/Module.lua`,
`Gear/Module.lua`: `ns.MODULES`). Einstellungen: `ns.ApplySettings` lässt jeden Schlüssel stehen, den kein geladener
Teil anmeldet; nur die Schritte von `Core/Migrate.lua` entfernen alte Schlüssel.

**Grund:** Spec F-202, Nutzer 2026-11-14: "Passt so" (drei Teile, Schritt für Schritt, jeder grün). Schritt 1
stellt die Richtung her, solange noch alles in `Amisia/` liegt; Schritt 2 verschiebt die Dateien in die Ordner,
Schritt 3 bringt Schalter, `/amisia module` und den Versionsruf.

**Folge:** Ein fehlendes Modul heißt: seine Seiten, Karten, Einstellungen und Befehle gibt es nicht, alles andere läuft
ohne Lua-Fehler weiter; ohne Raid zeichnet Amisia nichts auf. Ein neuer Aufruf über die Grenze braucht eine Prüfung,
eine neue Datei ihren Ordner (seit Schritt 2; vorher einen Eintrag in `tools/modules.py`), ein neues
Seitenfenster in `tests/ui_scene.lua` sein Modul. Schritt 2 hat `name == ADDON` in den Modul-Dateien ersetzt (siehe
Nachtrag); die Pfade `Interface\AddOns\Amisia\` zeigen alle auf `Media/` im Kern.

**Nachtrag 2026-11-14 (Schritt 2):** Die drei Teile sind jetzt drei Ordner und drei Addons: `Amisia/` (Kern),
`Amisia_Raid/` ("Amisia: Raid") und `Amisia_Gear/` ("Amisia: Ausrüstung & Dungeons", englisch "Amisia: Gear &
Dungeons"), jede Datei mit ihrem Pfad im Ordner (damals Amisia_Raid/Raid/Awards.lua, Amisia_Gear/Data/GearData.lua; seit F-228 anders, D-158);
ein Pfad steht nur in einem Ordner. Zu welchem Teil eine Datei gehört, sagt jetzt der Ordner, der sie hält
(`tools/modules.py` liest die drei TOCs). Die Module haben `## Dependencies: Amisia`, das Ausrüstungs-Modul dazu
`## OptionalDeps: Amisia_Raid` (der Client lädt es nach dem Raid-Modul). Ein Namensraum: Der Kern bietet seinen `ns`
als `_G.AmisiaCore` an (`Locales/Locale.lua`); die erste Datei eines Moduls (`Module.lua`) läuft sofort und lenkt den
eigenen `ns` mit einer Metatabelle (`__index`, `__newindex`) auf den des Kerns, ihr `ns.Load` reiht die Inhalte als
Teil des Moduls ein, und sie setzt `ns.MODULES.raid`/`gear`. Ohne Kern tut sie nichts. `rawget(ns, ...)` sieht in einem
Modul nichts (`ns.DataLoaded` statt dessen). Vergleiche mit dem eigenen Addon-Namen: `ADDON_LOADED` mit `ns.ADDON`
(dem Kern, die Handler bekommen sein Ereignis), `ADDON_ACTION_BLOCKED`/`FORBIDDEN` mit `ns.OwnAddon` (Kern oder ein
Modul). `/amisia speicher` und `/amisia leistung` zählen den Speicher von Kern und geladenen Modulen zusammen
(`ns.OwnAddons`). `Media/` und `LICENSES/` bleiben im Kern (die Pfade `Interface\AddOns\Amisia\Media\...` gelten
weiter). Die Datenbauer schreiben nach `Amisia_Gear/Data/`. `tools/release_addon.sh` legt die drei Ordner unter
`~/addons/_release/Amisia/<Ordner>/` ab, `build.py release` packt sie in eine Zip mit drei Ordnern (Website und
CurseForge). Am PC zeigen die Verknüpfungen bis zum Skript aus Schritt 3 noch auf den ganzen Release-Ordner und
müssen dann neu angelegt werden. Die Tests laden jeden Ordner mit eigenem `ns` und feuern `ADDON_LOADED` je Addon wie
der Client; "--[[without raid]]" lässt den ganzen Ordner weg, und der `C_AddOns` des Stubs meldet das Modul als aus.

**Nachtrag 2026-11-14 (Schritt 3):** Ob ein Modul an ist, weiß nur der Client (AddOn-Liste je Charakter), kein
`AmisiaDB`-Schlüssel. Der Abschnitt "Module" (Allgemein, `Core/Modules.lua`) zeigt je Modul den Haken des Clients
(`C_AddOns.GetAddOnEnableState`), ein Klick ruft `C_AddOns.EnableAddOn`/`DisableAddOn(addon, Charakter)` (alte
Globale als Ersatz, geschützt) und fragt "Jetzt neu laden?" wie die Sprache (F-199), außer der Klick stellt wieder
her, was gerade läuft. Ein Modul, das nicht installiert ist oder auf diesem Client nicht lädt (Ausrüstung außerhalb
von Forever), steht grau mit Hinweis da. `/amisia module` (`modules`) listet Kern und Module mit Version und Zustand
(an, aus, fehlt, nur WoW Forever; "nach /reload", solange die Liste anders sagt als läuft). Halbes Update: einmal
pro Login, 8 s danach, eine Chatzeile, wenn ein geladenes Modul eine andere `## Version` hat als der Kern oder ein
Modul, das hier laden kann, gar nicht installiert ist (das verlässliche Zeichen für "nur den Ordner Amisia
ersetzt"); ein abgehaktes Modul ist eine Wahl und bekommt keinen Hinweis. Versionsruf: `HI` hat ein 5. Feld mit den
geladenen Modulen (`r` Raid, `g` Ausrüstung, z. B. `rg`, `g`, leer), je Absender als `m` in `sync.seen`; ohne Feld
(ältere Versionen) zählt "alle", alles außer höchstens 8 Kleinbuchstaben wird verworfen. Wer ohne Raid-Modul läuft,
steht in Raid-Check und Versionsliste als "ohne Raid" (nicht veraltet, nicht zu alt), "Wer braucht das?" erwartet
von ihm keine Antwort, und der Abgleich gibt ihm als Offizier keinen Offiziersteil. Raid-Nachrichten an einen Client
ohne Raid-Modul laufen ins Leere (keine Empfänger registriert), ohne Lua-Fehler. Die Module haben eigene Symbole
(`Media/Icons/Amisia_Raid.tga`, `Amisia_Gear.tga`, `tools/make_icons.py`: das Amisia-Symbol mit einer runden Plakette
unten rechts, Würfel bzw. Schild wie die Reiter). Am PC legt `tools/install_junctions.ps1` die Verknüpfungen je
Ordner an (`Amisia_Gear` nur in `_forever_`) und entfernt dabei nur Verknüpfungen, nie echte Ordner.

**Durchgesetzt durch:** `tools/tests/test_module_deps.py` (Mitgliedschaft, keine ungeprüfte Verwendung, nichts
Späteres beim Laden, Texte im richtigen Locale-File), tests/test_without_raid.lua (entfallen mit F-228) und `tests/test_without_gear.lua`
(jede Seite und jedes Fenster ohne das Modul, `tests/run.py` mit "--[[without raid]]"), `tests/test_registry.lua`
(unbekannte Einstellungen bleiben), `tests/test_module_load.lua` (geteilter Namensraum, Reihenfolge, Warten, PLAYER_LOGIN, spät geladenes Modul), `tools/tests/test_load_order.py::test_a_module_shares_the_core_namespace`, `build.py check` (jede TOC gegen ihren Ordner); Schritt 3: `tests/test_modules.lua`, `tests/test_modules_tbc.lua`, tests/test_modules_without_raid.lua (entfallen mit F-228) (Abschnitt, Befehl, Hinweis), tests/test_without_raid_comm.lua (entfallen mit F-228) (Feld `m`, "ohne Raid", Raid-Nachrichten ohne Raid-Modul), `tests/test_version.lua`, `tools/tests/test_install_junctions.py`.

## D-131 Bosse und Zeit im Dungeon anderen Addons überlassen

**Datum:** 2026-11-14
**Entscheidung:** Ist ein Addon geladen, dessen Ordner mit einem Namen aus `OTHER_DUNGEON_ADDONS`
(`Gear/DungeonBar.lua`, D-05) beginnt, und ist `dungeonbar.others` ("Bosse und Zeit anderen Addons überlassen",
Abschnitt Dungeon-Leiste) an (Standard), dann lässt die Dungeon-Leiste die Abschnitte "Bosse" und "Zeit" weg und
das Fenster "Lauf-Zeiten" öffnet sich nicht von selbst (`DBar.Yield`, `TW.Started`). "Quests" und "Route" bleiben,
die Uhr misst weiter, Bestzeiten und Zeiten der Seite bleiben. Gesucht wird über die AddOn-Liste des Clients
(`GetNumAddOns`, `GetAddOnInfo`, `IsAddOnLoaded`, je `C_AddOns` oder die alte Globale), einmal je Ladebildschirm
(`PLAYER_ENTERING_WORLD`), weil der Kern nach seinem eigenen `ADDON_LOADED` keines mehr hört.
**Grund:** Nutzer 2026-11-14: "können wir die dungeon anzeige für bosse und zeit ausschalten wenn andere addon so
was auch haben"; auf die Rückfragen "Automatisch erkennen" und "Bosse + Zeit + Fenster".
**Folge:** Ein Ordner, der nur mit dem Namen beginnt (ein Teil-Addon), zählt auch. Wer beide Anzeigen will, schaltet
die Einstellung aus. Ein weiteres Addon kommt nur über die Liste und `NAMED_IN_CODE` im Vertragstest dazu.
**Durchgesetzt durch:** `tests/test_dungeon_bar.lua` (installiert, aber nicht geladen: nichts; geladen: Bosse und
Zeit weg, Quests bleiben, die Uhr misst, das Fenster bleibt zu; Einstellung aus und wieder an; Ordner mit dem Namen
am Anfang; Client ohne die Aufrufe), `tools/tests/test_contracts.py::test_the_named_exception_stays_narrow`.

## D-132 Lichtsäule über der Kartenmarkierung: am Navigationspunkt des Spiels, nur lesen

**Datum:** 2026-11-14
**Entscheidung:** Solange das Spiel seine Kartenmarkierung verfolgt (`C_SuperTrack.IsSuperTrackingUserWaypoint`:
Amisias Ziel mit der Markierung des Spiels oder Strg + Klick auf die Weltkarte) und einen Navigationspunkt hat
(`C_Navigation.GetFrame`), steht auf dem Bildschirm eine goldene Lichtsäule über dem Ort (F-206, `Gear/MapBeacon.lua`):
ein heller Kern und ein weicher Schein (eigene Textur `beacon_beam`), am Fuß ein leuchtender Ring (`beacon_ring`, zur
Ellipse gestaucht), darüber ein Kästchen mit Name ("Kartenmarkierung" oder Amisias Ziel) und Entfernung. Sie hängt
mit dem Fuß am Navigationspunkt, den das Spiel über dem Ort in der Welt hält, und ist unsichtbar, solange der Ort nicht
im Bild ist (`HasValidScreenPosition`) oder das Spiel den Punkt am Rand hält (`WasClampedToScreen`); die Richtung
zeigt dann das Zielfenster (D-129). Sie liest nur: keine Markierung, kein Verfolgen, keine Maus, Ebene BACKGROUND.
Schalter `map.beacon` ("Lichtsäule an der Kartenmarkierung", Abschnitt "Karte und Wegpunkt", an).
**Grund:** Nutzer 2026-11-14 mit Bildschirmfoto eines anderen Addons: "können mir das auch mitübernehmen ... wenn wir
eine kartenmarkierung machen". Eigene Umsetzung, eigene Texturen, kein Code und kein Name des anderen Addons (D-03,
D-04, D-05).
**Folge:** Die Säule ist ein flaches Bild auf dem Bildschirm, keine Figur in der Welt: gleich groß in jeder Entfernung,
sie kippt nicht mit der Kamera. Ohne `C_Navigation` (andere Clients) gibt es sie nicht. Neue Texturen brauchen einmal
einen Neustart des Spiels, `/reload` reicht nicht.
**Durchgesetzt durch:** `tests/test_map_beacon.lua` (nicht gebaut ohne Markierung, Fuß am Navigationspunkt, Name
und Entfernung, Rand und kein Bildpunkt, Amisias Ziel, Verfolgen aus, Punkt weg und neu, Einstellung, Markierung
gelöscht, Client ohne Navigation).
**Nachtrag 2026-11-15:** Nutzer: "wieso wird mir das nicht angezeigt wenn ich kartenmarkierung mache?" Forevers Weltkarte
setzt die Markierung mit Strg + Klick unverfolgt (`WaypointLocationDataProvider`: `SetUserWaypoint`, dann
`SetSuperTrackedUserWaypoint(false)`), und der Navigationsrahmen des Spiels (`SuperTrackedFrame`) beendet jedes
Verfolgen (`ClearAllSuperTracked`), sobald der Ort an den Bildschirmrand geht oder von dort kommt (beim ersten Mal
gleich nach dem Erscheinen). Ohne Verfolgen gibt es keinen Navigationspunkt und keine Säule. Darum liest die Säule
nicht mehr nur: solange `map.beacon` an ist und eine Markierung besteht, verfolgt Amisia sie selbst (`B.Follow`): kurz
nach dem Setzen und nach jedem `ClearAllSuperTracked` des Spiels (höchstens alle 0,5 s). Nicht wieder verfolgt wird
sie, wenn der Spieler das Verfolgen mit einem Klick auf die Markierung beendet, und nach "Ziel erreicht" des Spiels
bis zur nächsten Markierung. Eine Markierung setzt Amisia dafür nie.
**Nachtrag 2026-11-15 (2):** Nutzer: "können wir die lichtsäule verbessern ... ich will nicht das sie iwo in der luft ist".
Der Navigationspunkt ist nur ein Punkt auf dem Bildschirm; `C_Navigation` nennt keine Höhe, und Strg + Klick baut die
Markierung ohne z (`UiMapPoint.CreateFromCoordinates(mapID, x, y)` im `WaypointLocationDataProvider` von Forever), die
Höhe des Punkts wählt das Spiel selbst. Eine Figur in der Welt kann ein Addon nicht zeichnen. Darum ist die Säule
seitdem wie ein Ding in der Welt bemessen: `BEAM_YD` Meter hoch nach der Entfernung (`GetDistance`, angenommener
Kamerawinkel `FOV`), zwischen `BEAM_MIN` und `BEAM_MAX`, Breiten und Ring im Verhältnis; ihr unterstes Stück blendet zum
Boden hin aus (dieselbe Textur umgedreht, keine neue Datei); und der Regler `map.beaconDrop` ("Fuß der Lichtsäule
tiefer (m)", 0) setzt den Fuß um so viele Meter tiefer, aus der Nähe auf dem Bildschirm weiter als aus der Ferne. Der
Standard bleibt 0, bis ein Wert im Spiel gefunden ist. Die Folge "gleich groß in jeder Entfernung" gilt nicht mehr.

**Nachtrag 2026-12-30:** Der Klick, mit dem der Spieler das Verfolgen beendet, gilt jetzt auch nach einem Kampf oder Ladebildschirm, bis zur nächsten Markierung.
Verfolgt der Client gerade etwas anderes (eine Quest, einen Flugmeister der Positionssuche), verdrängt nur eine neue Markierung das, und die Säule steht nicht auf
dessen Punkt (`tests/test_audit_dungeonmap_beacon.lua`).

## D-133 Fenster öffnen über dem Hauptfenster; Deckkraft des Hauptfensters

**Datum:** 2026-11-15
**Entscheidung:** Ein Fenster aus `W.Window`, das aufgeht, während das Hauptfenster (`AmisiaFrame`, Ebene FULLSCREEN)
auf dem Bildschirm ist, steht über ihm (F-208, `W.AboveMain`): liegt seine eigene Ebene darunter oder gleich hoch,
nimmt es die Ebene des Hauptfensters und kommt an deren Spitze (`Raise`); ein Fenster mit höherer Ebene (Fragen,
Vergabe, Rolls) bleibt, wo es ist. Geht das Hauptfenster zu, kehren die so gehobenen Fenster auf ihre eigene Ebene
zurück (`W.BackFromMain`), damit HUD-Fenster wie Lauf-Zeiten oder Raid-Notiz wieder unter den Fenstern des Spiels
liegen. Dazu der Regler `ui.alpha` ("Deckkraft des Hauptfensters (%)", Abschnitt Oberfläche, 30-100, 100): die
Deckkraft des ganzen Hauptfensters samt Text; derselbe Wert hat einen schmalen Regler "Deckkraft" in der Titelleiste
links neben dem Minimieren-Knopf (Nachtrag 2026-11-15, Nutzer: "ist das auch drin im hauptfenster in der nähe vom
minimiren button?"), Schritte von 5.
**Grund:** Nutzer 2026-11-15 mit Bild eines Reglers "Opacity": "so ein transparent gleiter machen und jedes fenster was
geöffnet wird 1 layer über dem hauptfenster machen damit man es sofort sieht". Fenster mit MEDIUM, HIGH oder DIALOG
gingen bisher hinter dem Hauptfenster auf.
**Folge:** Ein Klick auf das Hauptfenster holt es wieder nach vorn (beide auf einer Ebene, `SetToplevel`). Fenster, die
vor dem Hauptfenster offen waren, bleiben darunter, bis sie neu aufgehen. Unter 30 % Deckkraft geht es nicht, damit
das Fenster nicht verloren geht. Ein geschütztes Fenster (das der Quest-Startgegenstände, D-113) wird im Kampf weder
gehoben noch zurückgesetzt, noch beginnt oder endet dort sein Ziehen (`W.CombatLocked`); was der Kampf aufhält, holt
`W.AfterCombat` nach (2026-11-15: das Spiel blockierte `AmisiaQuestStart:StopMovingOrSizing()`).
**Durchgesetzt durch:** `tests/test_mainframe.lua`, `tests/test_quest_start.lua` (Deckkraft 60 %, Grenze 30 %, zurück auf 100; ein Fenster mit
MEDIUM geht über dem Hauptfenster auf, eins mit FULLSCREEN_DIALOG bleibt, nach dem Schließen des Hauptfensters wieder
MEDIUM, ohne Hauptfenster nicht gehoben).

## D-134 Spielsprache im Spieler-Tooltip aus dem Hallo von Amisia

**Datum:** 2026-11-15
**Entscheidung:** Das Hallo (`HI`) trägt als 6. Feld die Sprache des eigenen Clients (`GetLocale()`, z. B. `deDE`;
`-` ohne). Wer es sendet, steht mit `lc` in der Liste der gesehenen Versionen (`AmisiaDB.sync.seen`, 30 Tage).
Der Spieler-Tooltip zeigt für einen anderen Spieler mit bekannter Sprache die Zeile "Spielsprache: Französisch"
(F-209, `ui.unitLang`, an); nicht für den eigenen Charakter, nicht für eine Sprache, die Amisia nicht kennt. Das
Land eines Spielers zeigt Amisia nicht.
**Grund:** Nutzer 2026-11-15: "können wir im tooltipp anzeigen woher ein spieler ist also land und oder welche
spreche er spricht?" Das Spiel verrät weder Land noch Sprache eines anderen Spielers, auch nicht die Sprache eines
fremden Realms. Was Amisia selbst weiß, ist die Spielsprache der Amisia-Nutzer, und das Hallo geht ohnehin einmal
pro Sitzung an Gilde und Raid.
**Folge:** Die Zeile gibt es nur für Spieler mit Amisia ab dieser Version, die sich in Gilde oder Raid gemeldet
haben. Es ist die Sprache, auf die ihr Spiel eingestellt ist, nicht sicher ihre Muttersprache. Ältere Versionen
lesen das zusätzliche Feld nicht (sie nehmen nur die ersten fünf). Ein Feld, das nicht aus zwei Klein- und zwei
Großbuchstaben besteht, fällt weg, beim Empfang und beim Laden.
**Durchgesetzt durch:** `tests/test_version.lua` (Hallo mit `deDE` und `frFR`, `ns.VersionLang`, ein altes Hallo
ohne Feld, ein falsches Feld, Laden), `tests/test_unit_info.lua` (Zeile für einen Spieler mit Amisia, keine für
einen Fremden und den eigenen Charakter, unbekannte Sprache, Schalter aus).

## D-135 Twinks und Itemlevel unter Mitglieder: Quellen, Rangfolge, Vertrauen

**Datum:** 2026-11-15
**Entscheidung:** Die Seite Mitglieder zeigt Twinks eingerückt unter ihrem Main und je Charakter das Itemlevel
(F-210, Spec `docs/specs/2026-11-15-gilde-twinks.md`). Quellen: die eigenen Charaktere des Accounts
(`AmisiaDB.account`, beim Einloggen und nach einem Ausrüstungswechsel, höchstens alle 10 s), die neue Nachricht `AC`
(jedes Amisia schickt einmal pro Sitzung direkt nach dem Hallo an die Gilde den Main und bis zu 10 eigene
Charaktere dieser Gilde als `Name:Itemlevel`; nicht nach einem `/reload` in 30 Minuten), das Itemlevel aus dem
Spieler-Tooltip (nur ein vollständiges Lesen eines Gildenmitglieds) und die Gildennotizen (genau der Name eines
anderen Mitglieds, voll oder ein eindeutiger Vorname, oder "Twink von X", "X Twink", "Twink: X", "Main: X",
"alt of X", "X's alt"). Rangfolge für die Anzeige: Twink-Liste der Website vor der eigenen Meldung des Charakters
(bzw. dem eigenen Account) vor der Meldung eines anderen Charakters vor der Notiz. Main des Accounts: höchste Stufe,
dann höheres Itemlevel, dann der Name. Vertrauen: `AC` nur auf GUILD, nur vom Mitglied der eigenen Gilde
(`ns.TrustWait` "member"), nur Namen aus dem Gildenroster, ein Feld außerhalb der Grenzen verwirft die ganze
Nachricht, 300 s Abstand je Absender; gemerkt höchstens 1000 Charaktere, 60 Tage (`AmisiaDB.guildChars`), 50 eigene.
`ns.MainOf`, `ns.AltMain`, `ns.AltsOf` bleiben bei der Website-Liste: Punkte, Loot-Prio, Aufstellung und
Soft-Reserves sehen die neuen Quellen nie. Dazu ein roter Knopf "Amisia" am Gildenfenster des Spiels (Forever:
unter der rechten unteren Ecke von `CommunitiesFrame`; TBC/Era: rechts neben dem letzten Reiter der Freundesliste),
außerhalb der Fensterflächen, nichts gehookt.
**Grund:** Nutzer 2026-11-15 (Spec freigegeben): "Amisia + Notizen", "Amisia meldet es", "Unter dem Main". Das Spiel
sagt nicht, welche Charaktere einem Spieler gehören; die Website-Liste pflegen nur Offiziere, und viele Gilden
schreiben Twinks in die Notiz.
**Folge:** Ein Mitglied könnte fremde Charaktere als seine Twinks melden; das ändert nur die Anzeige, und sobald der
Charakter selbst meldet, zählt sein Wort; die Website-Liste steht über beidem. Twinks in einer anderen Gilde meldet
`AC` nicht. Ein Main, der die Gilde verlassen hat, lässt seine Twinks als eigene Zeilen stehen ("Twink von X").
Ältere Versionen kennen `AC` nicht und verwerfen es.
**Durchgesetzt durch:** `tests/test_guild_chars.lua` (AC mit dem Hallo, kein zweites nach `/reload`, Felder,
schlechtes Feld, Absender außerhalb der Gilde, Namen außerhalb des Rosters, eigenes Wort gewinnt, Abstand 300 s),
`tests/test_guild_chars_page.lua` (Notizen, Rangfolge, `ns.MainOf` unverändert, Bytegrenze, Einrückung, Itemlevel,
Filter, Sortierung, Tooltip, Laden beider Schlüssel, Knopf am Gildenfenster), tests/test_guild_button_noraid.lua (entfallen mit F-228),
`tests/test_unit_info.lua` (Itemlevel eines Mitglieds gemerkt), `tools/tests/test_contracts.py` (Nachricht, Abstand,
Schlüssel).

## D-136 Aufrufe der Gilde: Ablauf, Vertrauen, Drosseln

**Datum:** 2026-11-15
**Entscheidung:** Jedes Gildenmitglied mit Amisia kann einen Aufruf einstellen (F-211, Spec
`docs/specs/2026-11-15-gilde-aufrufe.md`), höchstens einen zur Zeit. Vier neue Nachrichten (Präfix Steuerung):
`EA` (der Aufruf mit Id, Fassung, Art, Dungeon-Schlüssel, Titel, Stufe, Zeit, gesucht/angemeldet/dabei je Rolle,
Zustand, Notiz; GUILD bei jeder Änderung, höchstens alle 10,5 s, Lebenszeichen alle 5 Minuten, nach einem `/reload`
5-10 s später; WHISPER als Antwort auf `EQ`), `EJ` (Anmeldung mit Rolle und Stufe oder Abmeldung, WHISPER an den
Ersteller), `EX` (Ende, GUILD), `EQ` (Frage nach laufenden Aufrufen, GUILD 20-40 s nach dem Login). Vertrauen: nur
Mitglieder der eigenen Gilde (`ns.TrustWait` "member"); ein Aufruf hängt am Absender, den der Server nennt (nie an
einem Feld), also ändert oder beendet ihn nur sein Ersteller; eine Anmeldung gilt immer für ihren Absender und kommt
nur per WHISPER; jedes Feld wird geprüft, ein falsches verwirft die Nachricht. Drosseln: `EA` 10 s je Absender,
`EJ` 5 s je Absender und Aufruf (KEYED_GAP), `EQ` 300 s; höchstens 20 fremde Aufrufe (der am längsten nicht gehörte
fällt), 30 Anmeldungen; ein fremder Aufruf fällt nach 10 Minuten ohne `EA` und 2 Stunden nach seiner Zeit. "Dabei"
zählt der Ersteller aus seiner Gruppe (angemeldet und in der Gruppe, je Rolle); voll heißt jede Rolle besetzt.
"Alle einladen" nimmt die Angemeldeten in Anmeldereihenfolge, online, so viele je Rolle wie noch fehlen, erst bis
fünf, dann (sobald einer da ist) `ConvertToRaid`; nie im Kampf, im Bosskampf oder auf dem Schlachtfeld, in einer
Gruppe nur als Leiter. In der Chat-Sperre geht nichts raus; die Handlung wartet mit einer Chatzeile. Gespeichert
wird nur der eigene Aufruf (`AmisiaDB.guildCall`); die Chatzeile kommt je Aufruf einmal (`guildCalls.chat`).
**Grund:** Nutzer 2026-11-15 (Spec freigegeben): "Jedes Mitglied", "Chatzeile mit Link", "Ersteller wählt". Eine
Gruppe soll ohne Hin und Her im Gildenchat zustande kommen, und keiner darf fremde Aufrufe ändern, fremde Namen
anmelden oder die Gilde fluten.
**Folge:** Nur Mitglieder mit Amisia sehen Aufrufe; ältere Versionen verwerfen die vier Nachrichten. Ein Abgelehnter
bekommt keine Nachricht, er sieht nur die Zahl der Angemeldeten sinken. Die Uhrzeit ist eine Epoche
(`GetServerTime`); eingegeben und gezeigt wird sie in der Uhr des eigenen Rechners. Nach einem `/reload` eines
Empfängers kommt die Chatzeile eines laufenden Aufrufs noch einmal (das Gedächtnis ist weg).
**Durchgesetzt durch:** `tests/test_guild_calls.lua` (Aufruf, eine Chatzeile mit Link, Anmelden und Abmelden per
Flüstern, nur der Absender, nur der Ersteller, Fremder, falsche Felder, Abstände, `EQ` nach dem Login, Lebenszeichen
und Wegfall, `/reload`, Alle einladen mit Reihenfolge, Rollen, Schlachtzug, Kampf und Leiter, Kampfsperre),
`tests/test_guild_calls_page.lua` (Seite, Filter, Rollenmenü, Formular und seine Prüfungen, Ersteller-Ansicht,
250 Bytes, Laden), `tools/tests/test_contracts.py` (Nachrichten, Abstände, Schlüssel, Abschnitt).

## D-137 Eigene Notiz je Dungeon: nur für den Spieler, Chatzeile einmal je Betreten

**Datum:** 2026-11-15
**Entscheidung:** Zu jedem Dungeon und Raid schreibt der Spieler eine eigene Notiz (F-212, Spec
`docs/specs/2026-11-15-dungeon-notiz.md`): im Reiter "Notiz" der Seiten Dungeons und Raids ein Text (1000 Bytes) und je
Boss eine Zeile (120 Bytes). Gespeichert account-weit in `AmisiaDB.dungeonNotes`, nie gesendet, nie exportiert. Eine
Boss-Notiz hängt an der Begegnungsnummer des Bosses (ohne sie am gefalteten Namen), nicht an seinem Platz in der
Liste. Behalten werden nur Text und ganze Item-Links; Farbcodes, Texturen und Steuerzeichen fallen beim Speichern
weg. Beim Betreten einer Instanz mit Notiz steht einmal je Betreten eine Chatzeile mit der ersten Zeile und dem Link
[Notiz] (abschaltbar, `dungeonbar.noteChat`, Standard an); ein `/reload` in der Instanz sagt nichts noch einmal. Die
Dungeon-Leiste zeigt "Notiz" (`dungeonbar.note`) mit Notiz und Boss-Notizen und die Boss-Notiz grau unter dem Boss.
**Grund:** Nutzer 2026-11-15: "können wir auch dungeon notiz machen", dann "Eigene Notiz je Dungeon" und "Passt,
bauen" (Boss-Notizen, Chatzeile beim Betreten, auch Raids). Die Notiz soll beim Betreten ohne Suchen dastehen.
**Folge:** Eine Notiz ist für alle Charaktere des Accounts gleich. Ein Boss, den ein neuer Build umbenennt, behält
seine Notiz, solange die Begegnung bleibt; fällt er aus der Liste, steht seine Notiz als "(Boss nicht mehr in der
Liste)" weiter im Reiter. Weitergabe an Gruppe oder Gilde bräuchte eine eigene Spec.
**Durchgesetzt durch:** `tests/test_dungeon_notes.lua` (Säubern, Links, Deckel, Boss-Notizen, Laden zweimal ohne
Änderung, Chatzeile einmal, nicht nach `/reload`, Schalter, Link, Leiste, Liste, Reiter, Link einfügen, Leeren, Raids),
`tests/test_dungeon_bar.lua` (die Segmente und ihre Schalter), `tools/tests/test_contracts.py` (Schlüssel, Abschnitt).

## D-138 Gruppen-Notiz: der Gruppenleiter sendet, auch von außerhalb der Gilde, ohne Datenblock

**Datum:** 2026-11-15
**Entscheidung:** In einer eigenen Fünfergruppe schickt der Gruppenleiter eine Notiz an die Gruppe (F-213, Spec
`docs/specs/2026-11-15-gruppen-notiz.md`); sie steht im Fenster der Raid-Notiz, das in der Gruppe "Gruppen-Notiz"
heißt, und auf der Seite Raid > "Raid- und Gruppen-Notiz". Senden darf nur, wen die eigene Gruppenliste des Empfängers
als Leiter nennt, auch wenn er nicht in der Gilde ist. Weil Datenblöcke nur aus der Gilde kommen (Comm, D-12), geht
die Gruppen-Notiz nicht als Blob, sondern als 1 bis 6 Steuernachrichten `TN` nur über PARTY (Text mit `%XX` für `%`,
`|`, Zeilenende und Tab; jedes Stück höchstens 200 Bytes); der Empfänger setzt sie zusammen und prüft sie ganz (Hash,
1000 Bytes, 20 Zeilen). Wer neu dazukommt oder neu lädt, fragt mit `TQ`; der Leiter schickt sie erneut (höchstens alle
10 s). Der Text wird beim Anzeigen entschärft wie die Raid-Notiz. Schalter "Gruppen-Notiz annehmen" (an). Unter der
Notiz steht im Fenster die eigene Notiz zum Dungeon (F-212), und beim Betreten eines Dungeons öffnet sich das Fenster,
wenn es eine Gruppen-Notiz oder eine eigene Dungeon-Notiz gibt (einmal je Betreten, nicht nach `/reload`, abschaltbar).
**Grund:** Nutzer 2026-11-15: "will das so wie bei raids nur für dungeons", dann "Fenster + an Gruppe senden" und
"Gruppenleiter, jeder" (Zufallsgruppen), "Passt, bauen".
**Folge:** Erste Ausnahme von "Daten nur aus der Gilde": ein fremder Gruppenleiter kann Text in dieses Fenster
schreiben, mehr nicht (keine Links, keine Codes, gedeckelt, abschaltbar). Mitglieder ohne Leitung senden nichts;
eine Gruppen-Notiz verschwindet beim Verlassen der Gruppe. Im Raid gilt weiter D-126.
**Durchgesetzt durch:** `tests/test_groupnote_share.lua` (Kodierung und Stücke, nur der Leiter, nur PARTY, Leiter
außerhalb der Gilde, Schalter, gefälschte Teile, Nachzügler, `/reload` ohne Neusenden, Verlassen),
`tests/test_dungeon_notes.lua` (Fenster mit der eigenen Dungeon-Notiz beim Betreten, nicht nach `/reload`, Schalter),
`tests/test_raidnote.lua`, `tools/tests/test_contracts.py` (Nachrichten, Abstände, Schlüssel, Abschnitt).

## D-139 Layer: ein Knopf zum Wechseln, Helfen als Schalter der Sitzung

**Datum:** 2026-11-15
**Entscheidung:** Das Fenster Layer (F-214, Spec `docs/specs/2026-11-15-layer-fenster.md`) hat statt "Gilde fragen" und
zwei Links einen Knopf "Layer wechseln": er fragt die Gilde (YQ wie bisher) und bittet 2,5 s nach der ersten passenden
Antwort von selbst um die Einladung (YI), einen Layer, den der eigene Client nicht gesehen hat, zuerst; ein Klick auf
die Zeile eines anderen Layers nimmt nur dessen Antwort. Ohne Antwort in 10 s öffnet erst der nächste Klick die
Chatzeile des Kanals, ohne Gilde schon der erste; Amisia öffnet die Chatzeile nie von selbst. "Helfen: AN/AUS" ist ein
Schalter über alles Helfen (Antwort auf YQ, YI, Chat-Bitten, Fragen, Einladungen): AUS schaltet alles ab und schließt
Amisias offene Frage "... Einladen?", AN schaltet nichts ein, was in den Einstellungen aus ist. Er lebt nur in der
Sitzung (nach jedem Login AN), kein `AmisiaDB`-Schlüssel. Die Zähler "Geholfen: ..." leben ebenso nur in der Sitzung.
Das Fenster hat damit zwei rote Knöpfe nebeneinander (Ausnahme von D-67, `raider/layer` in
`tools/ui_red_budget.json` auf 2): beide sind gleich wichtige Handlungen, wie im Bild, das der Nutzer gewählt hat.
**Grund:** Nutzer 2026-11-15 zu einem Bild eines anderen Layer-Addons: "können wir das genauso machen ... oder
besser", "Nur Fenster (A)", "Passt, bauen" (AUS bis zum Ausloggen, von selbst die erste Antwort, Kanal erst nach Klick,
das Wort "Helfen").
**Folge:** Keine neue Nachricht, keine neue Einstellung; D-117 und D-124 gelten weiter (Grenzen der Einladungen, nur die
Chat-Zeile zu Fremden). Wer helfen nicht will, schaltet es mit einem Klick für die Sitzung ab, ohne seine Einstellungen
zu ändern. Wer selbst fragt (auch während der Wahl), beantwortet keine Frage und bekommt keine Bitte, damit zwei, die
zugleich "Layer wechseln" drücken, sich nicht gegenseitig wählen; eine Bitte im Gildenchat oder Kanal beendet die
Wahl, damit nicht zwei Wege zugleich laufen.
**Durchgesetzt durch:** tests/test_layer_window.lua (zwei Fragende, Chat statt Wahl, Warten, die Wahl nach 2,5 s, nur der Layer der Zeile, kein
Kanal von selbst, der zweite Klick, ohne Gilde, Helfen aus für YQ, YI und Flüstern, die Frage schließt sich, eine
fremde Frage bleibt, Zähler), tests/test_layer.lua (Kennung, Leiste, Menü).
**Geändert durch D-146 (2026-11-16):** Helfen ist kein Schalter der Sitzung mehr: "aus" bleibt über `/reload`
(`AmisiaDB.layerHelp`), nur ein echtes Einloggen schaltet es an; eine eigene Frage hält es an, ein gelungener Wechsel
noch 4 Minuten; der Knopf "Layer wechseln" wird während der Suche zu "Suche stoppen", in der Gruppe zu "Gruppe
verlassen".

## D-140 Aufrufe: ein gesuchter Spieler reicht

**Datum:** 2026-11-15
**Entscheidung:** Ein Aufruf der Gilde (F-211, D-136) sucht zusammen 1 bis 40 Spieler statt 2 bis 40 (F-215): beim
Erstellen (`GC.Create`), beim Laden des eigenen Aufrufs (`GC.Loaded`) und bei der Prüfung von `EA` (`Core/Comm.lua`).
Die Felder "Stufe ab" und die drei Rollen auf der Seite Aufrufe sind `W.NumberStepper`: Pfeile wie bisher, die Zahl
lässt sich eintippen (nur Ziffern, auf den Bereich begrenzt, Escape stellt zurück).
**Grund:** Nutzer 2026-11-15 mit einem Bild eines Aufrufs "Hilfe" mit 0/0/1: "können wir das posten das es andere
gmitglieder sehen und können wir bei lvl einstellung auch einfach eine zahl reintippen". Wer Hilfe bei einer Quest
sucht, braucht oft genau einen.
**Folge:** Amisia-Versionen vor dieser verwerfen ein `EA` mit nur einem gesuchten Spieler; sie sehen solche Aufrufe
erst nach einem Update. Sonst ändert sich an Nachrichten und Drosseln nichts.
**Durchgesetzt durch:** `tests/test_guild_calls.lua` (ein `EA` ohne gesuchten Spieler wird verworfen),
`tests/test_guild_calls_page.lua` (keine Rolle zu wenig, eine reicht beim Laden, Eintippen mit Grenzen, leer und
Escape, die Pfeile danach).

## D-141 Layer: die Zone fragen wie ein Layer-Addon, Helfen ohne Frage

**Datum:** 2026-11-15
**Entscheidung:** "Layer wechseln" fragt neben der Gilde die Amisia-Nutzer der eigenen Zone (F-216, Spec
`docs/specs/2026-11-15-layer-zone.md`; ändert D-117 und D-124 in einem Punkt): je Klick eine `/who`-Abfrage (das Spiel
erlaubt sie nur nach einem Tastendruck), erst die Zone, dann je Klick eine Klasse; das Fenster "Wer" des Spiels hört
diese eine Antwort nicht. An jeden Namen außerhalb der Gilde geht leise `ZQ`, jeder Amisia-Nutzer derselben Zone
antwortet `ZA` (auch ohne zu helfen); eine helfende Antwort von einem anderen Layer geht in die Wahl von D-139, `YI`
auch an diesen Fremden. Fremde dürfen nur `ZQ`, `ZA` und `YI` schicken, jedes Feld geprüft, 20 beantwortete `ZQ` je
Minute, eine je Absender in 30 s; `YI` eines Fremden nur nach der eigenen helfenden `ZA`. Helfen wie dort: "Ohne Frage
einladen" voreingestellt an (Bitten über Amisia, auch von Fremden; Chat-Bitten von Fremden fragen weiter), nur allein
oder als Leiter einer Gruppe aus eigenen Gästen, nicht in der Gruppensuche, wahlweise nicht im Kampf; die Gruppe eines
Wechsels "Jeder gegen jeden" (einmal; sperrt das Spiel es, nicht wieder); Helfen aus nimmt die Gäste aus der Gruppe.
Nach dem Wechsel verlässt Amisia die Gruppe nach 5 s (voreingestellt an); hat der Host nicht bewegt (nach 15 s noch
der alte Layer), sofort. Wer geantwortet hat, steht 7 Tage in `AmisiaDB.layerHosts` und wird zuerst gefragt; wer ohne
Antwort blieb, 6 Stunden nicht wieder. Die Systemzeile "Kein Spieler namens ..." für so einen Namen bleibt aus dem Chat.
**Grund:** Nutzer 2026-11-15: "layer soll genau so gehen wie das addon <ein anderes Layer-Addon> oder besser", dann
"Passt, bauen" (alle vier Vorschläge). Dessen Projektseite beschreibt genau diesen Weg auf Forever.
**Folge:** Amisia erreicht ohne Gilde alle Amisia-Nutzer der Zone; die Nutzer des anderen Addons nur über die
Chat-Zeile "inv layer" (D-04: seine Nachrichten stehen nur in seinem Code). Die gespeicherten Namen bleiben lokal. Was
der Client sperrt (`/who`, Beute), schaltet Amisia für die Sitzung ab; `/amisia selbsttest layer` zeigt es.
**Durchgesetzt durch:** tests/test_layer_zone.lua (Zone ohne Gilde, Fenster "Wer" stumm, `ZQ` an alle außer sich,
`ZA` von allen, Zähler, Wahl eines Fremden, Einladen ohne Frage, Jeder gegen jeden einmal, Verlassen nach 5 s, Liste
der Hosts, nächste Klasse, nicht doppelt gefragt, Stopp, nicht bewegt, Gäste entfernen, nur eigene Gäste, fremde Zone,
kaputte Felder, Flut, `YI` ohne Antwort, Offline-Zeile, Befehle, Liste beim Laden), tests/test_layer_change.lua
(Voreinstellungen), tests/test_layer.lua (Leiste in der Instanz), tests/test_selftest_layer.lua,
`tools/tests/test_contracts.py` (Nachrichten, Schlüssel).

## D-142 Kalender in beide Richtungen: Gildentermine aus Amisia anlegen, alle Spieltermine zeigen, Text für Discord

**Datum:** 2026-11-15
**Entscheidung:** Auf der Seite Gilde > Kalender legt "Termin anlegen ..." mit dem Klick auf "Anlegen" einen Termin im
Spielkalender an (F-217, Spec `docs/specs/2026-11-15-kalender-termin-anlegen.md`; ändert die "Folge" von D-42 in
diesem einen Punkt): ein Gildenereignis mit Anmeldung (jedes Gildenmitglied, wie im Spiel) oder, nur mit dem Recht des
Spiels (`CanEditGuildEvent`), eine Gildenankündigung; Typ, bei Schlachtzug und Dungeon die Instanz des Spiels, Uhrzeit,
Titel (31 Zeichen), Beschreibung (255, ohne Farbcodes und Links). Alle Aufrufe des Spiels im selben Klick, `AddEvent`
zuletzt (es braucht einen Tastendruck); nie im Kampf, bei offenem Kalenderfenster des Spiels, während Amisia ein Ereignis
liest oder schreibt oder eine Antwort aussteht, nie für einen vergangenen Tag, eine Uhrzeit, die heute schon vorbei ist, oder
nach `GetMaxCreateDate`, nie aus einem Timer, einer Nachricht oder als zweiter Versuch. Antwort: `CALENDAR_NEW_EVENT`
(Chatzeile "Termin im Spielkalender angelegt: ..."), ein Kalenderfehler mit dem Text des Spiels, eine Sperre des Spiels
für Amisia (der Knopf bleibt bis /reload aus) oder nach 10 Sekunden keine Antwort; danach wird der Entwurf geschlossen.
Das Monatsblatt zeigt zusätzlich alle Gildenereignisse, Gildenankündigungen und eigenen Termine bzw. Einladungen des
gezeigten Monats (`GetDayEvent`), vorwärts bis zum letzten Tag, den das Spiel zum Anlegen nimmt; einen Monat, den das
Spiel erst setzen muss (`SetAbsMonth`), liest Amisia nur bei geschlossenem Kalenderfenster, nicht im Kampf und nicht
während eines eigenen Lesens, und stellt danach den vorher gesetzten Monat wieder ein. "Für Discord" zeigt den gewählten
Termin als Text zum Kopieren (Discord-Zeitstempel, Titel maskiert). Gespeichert wird nur das letzte Formular ohne Titel
und Beschreibung (`AmisiaDB.calForm`).
**Grund:** Nutzer 2026-11-15: "können wir es auch machen das man in addon kalender einen termin erstellen kann und aus
den ingame blizzards Kalender also das beide wege gehen", "vllt auch mit discord / bot", dann "Passt" (alle sechs
Vorschläge der Spec). `AddEvent` ist laut Spiel ein #hwevent (kein #protected): aus einem Klick geht es.
**Folge:** Keine neue Addon-Nachricht: das Spiel verteilt den Termin an die ganze Gilde, Amisia liest ihn wie jeden
anderen. Weiter nicht in Amisia: Bearbeiten, Löschen (beides seit 2026-11-16 doch: D-147), Kopieren, Einladen, Masseneinladen, Sperren, eigene (nicht
Gilden-)Termine anlegen, Feiertage und Raid-Resets auf dem Blatt, eine Verbindung zu einem Discord-Bot (dafür bräuchte
es dessen Schlüssel und einen Server: eigene Spec, falls gewünscht). Anmeldung, Aufstellung und Raid-Kalender bleiben
bei "heute bis 14 Tage, nur Gildenereignisse".
**Durchgesetzt durch:** `tests/test_calendar_create.lua` (Monat ohne Feiertage, Gildenereignis einmal, Ankündigung und
Einladung mit Art und Ersteller, fremder Monat mit `SetAbsMonth` und zurück, nicht bei offenem Kalenderfenster,
Formular, Aufrufe im Klick mit Datum, Zeit, Typ und Instanz, Codes entfernt, Chatzeile, gemerktes Formular, Pfeile,
Prüfungen, Fehler, Sperre bis /reload, keine Antwort, Discord-Text, `calForm` beim Laden),
`tests/test_calendar_page.lua`, `tools/tests/test_contracts.py` (Schlüssel, Dateien).
**Nachtrag 2026-11-29 (Instanzliste):** Im Spiel stand unter "Instanz" nur "Das Spiel nennt keine Instanzen."
(Screenshot des Nutzers). `C_Calendar.EventGetTextures` fragt Blizzards eigenes Fenster erst, wenn ein Termin offen ist
(nach `CreatePlayerEvent`, Blizzard_Calendar.lua); Amisia fragte vorher. Seitdem öffnet `CC.Textures` bei einer leeren
Antwort einen eigenen Entwurf (`CreatePlayerEvent`), fragt noch einmal und schließt ihn (`CloseEvent`); nur wenn
nichts anderes einen Termin offen hat (kein Anlegen, keine Kalenderlesung oder Bearbeitung, `Cal.Hold` dabei,
Spielfenster zu) und einmal je Typ und Sitzung. **Ergebnis im Spiel (2.117.3, `/run` des Nutzers):** Forever gibt
auch mit offenem Entwurf `{}` zurück ("1 table 0 table 0 nil"), es kennt für Termine keine Instanzen. Seitdem
verlangt Amisia eine Instanz nur, wo das Spiel welche nennt (`CC.NeedsInstance`, auch beim Bearbeiten): sonst fehlt das
Feld, und Schlachtzug oder Dungeon wird ohne `EventSetTextureID` angelegt (vorher ließ sich in Forever kein
Schlachtzug anlegen). Durchgesetzt in `tests/test_calendar_create.lua` (Stub `texturesOpen`, Schlachtzug ohne Instanz).

## D-143 Aufrufe mit Uhrzeit auf Amisias Kalenderblatt, nicht im Spielkalender

**Datum:** 2026-11-16
**Entscheidung:** Das Monatsblatt unter Gilde > Kalender zeigt die Aufrufe der Gilde (F-211, D-136) mit einer Uhrzeit,
die noch kommt, an ihrem Tag (F-218): den eigenen und die der anderen, die Amisia gerade kennt, in eigener Farbe (lila),
der Punkt grün, wenn du angemeldet bist. Rechts stehen Art, Ersteller, Stufe ab, Rollen, Notiz und der eigene Stand;
"Zum Aufruf" öffnet die Seite Aufrufe bei diesem Aufruf. Ein Aufruf für "jetzt" (oder dessen Uhrzeit vorbei ist) steht
nicht auf dem Blatt. Kein Aufruf geht in den Spielkalender, angemeldet wird nur auf der Seite Aufrufe, "Für Discord"
gibt es für Aufrufe nicht.
**Grund:** Nutzer 2026-11-16: "können wir aufrufe im kalender anzeigen oder ist das eine schlechte idee?", dann "Ja, so
bauen" zum Vorschlag: nur mit Uhrzeit, nur auf Amisias Blatt. Aufrufe leben kurz (verworfen nach 10 Minuten ohne
Lebenszeichen, spätestens 2 Stunden nach ihrer Zeit); im Spielkalender blieben sie als tote Termine stehen und
bräuchten je einen eigenen Klick.
**Folge:** Keine neue Addon-Nachricht und kein gespeicherter Schlüssel: das Blatt liest, was `ns.GuildCalls` ohnehin
im Speicher hat. Ein Aufruf erscheint erst, wenn Amisia ihn gehört hat (nach dem Einloggen bis zu 40 Sekunden).
**Durchgesetzt durch:** `tests/test_calendar_calls.lua` (Aufruf mit Uhrzeit an seinem Tag in eigener Farbe, keiner
für "jetzt", der eigene, Angaben rechts, kein Anmelden und kein Discord-Text, Punkt grün nach dem Anmelden,
"Zum Aufruf" öffnet die Seite beim Aufruf, nichts im Spielkalender, ein beendeter Aufruf verschwindet).

## D-144 Den eigenen Aufruf ändern; Aufrufe für "jetzt" auch im Kalender

**Datum:** 2026-11-16
**Entscheidung:** Der Ersteller ändert seinen laufenden Aufruf (F-219): "Ändern" neben "Beenden" öffnet das Formular mit
den Werten des Aufrufs, "Speichern" schickt sie als neue Revision desselben Aufrufs (`GC.Edit`: dieselbe Kennung, die
Anmeldungen und Abgelehnten bleiben, `EA` an die Gilde höchstens alle 10,5 s, in der Kampfsperre danach). Es gelten die
Prüfungen von "Aufruf senden"; eine Uhrzeit, die unverändert bleibt, darf schon vorbei sein, eine neue muss kommen.
Wer sich für eine Rolle angemeldet hat, die nicht mehr gesucht wird, bleibt angemeldet. Ändert D-143 in einem Punkt:
ein Aufruf für "jetzt" (oder dessen Uhrzeit gekommen ist) steht auf dem Kalenderblatt heute mit "jetzt" statt einer
Uhrzeit; "Zum Aufruf" öffnet beim eigenen Aufruf dessen Ansicht.
**Grund:** Nutzer 2026-11-16 mit Bild des eigenen Aufrufs ("Ragefire Chasm · Dungeon · ab Stufe 13 · jetzt"): "wird mir
nicht im kalender angezeigt und ich will es bearbeiten können nachdem ich es erstellt hab".
**Folge:** Keine neue Addon-Nachricht: `EA` trägt schon alle Felder mit Revision, die anderen übernehmen die neue
Revision (auch ältere Amisia-Versionen), ohne zweite Chatzeile. Beenden und neu erstellen ist nicht mehr nötig, um
etwas zu korrigieren.
**Durchgesetzt durch:** `tests/test_guild_calls_edit.lua` (Formular mit den Werten, "Zurück", Speichern mit derselben
Kennung und neuer Revision, Anmeldungen bleiben, `EA` mit den neuen Feldern, vergangene Uhrzeit bleibt, falsche
Uhrzeit abgelehnt, "jetzt", keine Revision ohne Änderung, die anderen übernehmen sie ohne Chatzeile),
`tests/test_calendar_calls.lua` (Aufruf für "jetzt" heute mit "jetzt", "Zum Aufruf" beim eigenen Aufruf).

## D-145 Layer: das Format des meistgenutzten Layer-Addons sprechen, der Layer ist der Server-Teil

**Datum:** 2026-11-16
**Entscheidung:** Amisia arbeitet mit dem meistgenutzten Layer-Addon zusammen (F-220, Spec
`docs/specs/2026-11-16-layer-verbreitetes-addon.md`, Modul `Gear/LayerForeign.lua`). Ausnahme von D-04, D-05 und
D-117: dessen Nachrichtenformat ist aus seinem Code gelesen (nur das Format, kein Code übernommen; die Notiz liegt
außerhalb des Repos), sein Präfix wird registriert und gesprochen, sein Name steht nur in der Präfix-Konstante.
- **Fragen:** "Layer wechseln" schickt an jeden Namen der `/who`-Liste, den `AmisiaDB.layerHosts` nicht als
  Amisia-Nutzer kennt, dessen leise Bitte `inv layer <LS Zone not Layer x,y>` (Flüstern, Klartext; `want` für die
  Zeile eines Layers, mehrere `not` mit "Nur neue Layer"); `ZQ` geht nur noch an bekannte Amisia-Nutzer. Höchstens ein
  Flüstern je Name und Suche (dazu einmal die Bitte ohne Layer an einen Helfer, der keinen Layer nannte), höchstens 8
  je Sekunde. Antworten `heard` und `same` zählen wie `ZA`; wer so antwortet, steht mit negativer Zeit in
  `layerHosts`. Gildenmitglieder der Liste bekommen diese Bitte mit "Gilde zuletzt fragen" erst nach 5 s, wenn kein
  Helfer eines anderen Layers geantwortet hat. Mit "Einladung annehmen" nimmt Amisia die erste Einladung eines
  Antwortenden an (nie eines anderen, nie eines, der den eigenen Layer nannte).
- **Helfen:** jede gültige Bitte aus der eigenen Zone bekommt `heard` (auch mit Helfen aus, dann ohne `h`), wer auf
  dem verlassenen Layer steht, dazu `same`; mit Helfen lädt Amisia ein, mit seinen Grenzen (sechs in zehn Minuten,
  einmal je Spieler und Minute, nie in Instanzen, nicht in der Gruppensuche, `layer.combatPause`, nur allein oder
  mit eigenen Gästen, nicht während des angekündigten Neustarts der Welt, `layer.skipNear`). Gäste werden nie von
  selbst entfernt. Streng geprüft: höchstens 120 Zeichen, Zone zuerst, nur `want`/`not` mit Kennungen, Position
  zuletzt; alles andere wird still verworfen; `heard` höchstens einmal je Fragendem in 10 s, 20 je Minute.
- **Nicht doppelt:** Ist das andere Addon selbst geladen oder `layer.foreign` aus, fragt und antwortet Amisia nicht
  in seinem Format (dann `ZQ` an alle wie zuvor).
- **Der Layer ist der Server-Teil** der Kreatur-GUID (drittes Feld), wie dort seit 1.14; die Zonen-Kennung ändert
  sich bei einem Neustart der Welt. Buchstaben und Anzeige bleiben; auf dem Draht `<Server>-<Zonen-Kennung>`.
  Amisias eigene Nachrichten (`YQ`, `YA`, `ZQ`, `ZA`, `YI`) tragen seitdem den Server-Teil im Feld der Kennung.
- **Neustart der Welt:** `SHARD_TRANSFER_IMMINENT` mit `GetEvictionTimeRemaining` zeigt "Neustart in m:ss", danach
  2 Minuten "Neustart gleich"; währenddessen lädt Helfen nicht ein. `SHARD_TRANSFER` während eines eigenen Wechsels
  ist der Wechsel.
- **Kleines:** "Gilde zuletzt fragen" (an), "Fragende in der Nähe überspringen" (aus, 50-200 Meter, 150), Leiste "in
  einer Zeile" (aus) und "abdunkeln" (90 %), "Mit dem anderen Layer-Addon zusammenarbeiten" (an).
**Grund:** Nutzer 2026-11-16: "und können wir das layer bei uns genau so machen wie bei <dem verbreiteten
Layer-Addon>", "will es genauso wie <es> und es soll damit auch gehen", zum Lesen seines Codes (nur das Format):
"Ja, Ausnahme erlauben"; zu den vier Vorschlägen der Spec: "Passt, bauen". Jenes Addon hat in fast jeder Zone einen
Helfer, Amisia erreichte nur Amisia-Nutzer.
**Folge:** Amisia erreicht dessen Helfer und hilft dessen Nutzern. Ältere Amisia-Versionen (bis 2.97) hören die neue
Bitte nicht und vergleichen die Zonen-Kennung: gemischt kann ein Helfer vom selben Layer einladen, die Regel "nach
15 s kein Wechsel, verlassen" fängt es. Ändert jenes Addon sein Format, werden seine Zeilen still verworfen; der
Selbsttest ("Anderes Layer-Addon") und "gehört: 0" im Fenster zeigen es. Lehnt das Spiel das Flüstern auf dem Präfix
ab (Ergebnis 4), ist es für die Sitzung aus. Zwei Einladungen zugleich: die erste eines Antwortenden zählt.
**Durchgesetzt durch:** tests/test_layer_foreign.lua (Voreinstellungen, Server-Teil, `ZQ` nur an bekannte
Amisia-Nutzer und die Bitte an alle anderen, je Name einmal, `heard`/`same` gezählt, Bitte ohne Layer, Annehmen nur
von Antwortenden, `SHARD_TRANSFER` als Wechsel, Helfer: `heard`, `same`, Einladung, `want`, kaputte Zeilen, Flut,
das andere Addon geladen, Schalter aus, Helfen aus, Nähe, Neustart, Leiste in einer Zeile, Gilde zuletzt,
Selbsttest-Zeile, Offline-Zeile, abgelehntes Flüstern), tests/test_layer.lua (GUID mit beiden Teilen),
tests/test_selftest_layer.lua, tests/test_layer_zone.lua (ohne die Zusammenarbeit wie zuvor),
`tools/tests/test_contracts.py::test_the_named_exception_stays_narrow` (der Name genau in einer Zeile, in keinem
Dokument), `tools/tests/test_contracts.py::test_two_prefixes_and_one_sender` (nur `Core/Comm.lua` sendet, nur
`Gear/LayerForeign.lua` spricht das fremde Format).
**Berichtigt durch D-146 (2026-11-16):** Jenes Addon nutzt Gildenbitten auf Forever weiter (eine Zeile im Gildenchat
mit `<LS ...>`); Amisia schreibt diese Zeile bei "Im Gildenchat fragen" und beantwortet sie mit `heard` über GUILD.
Ein `SHARD_TRANSFER` allein ist kein Wechsel mehr (erst ein anderer Layer), und "h" heißt "hilft und kann einladen".
**Nachtrag 2026-11-19 (Sicherheitsprüfung, Nutzer "Fix 2 und 3"):** Spieler außerhalb der Gilde bekommen auch über
Amisia (`ZQ`/`YI`) und über das andere Layer-Addon nur noch mit `layer.others` Hilfe, ohne Frage nur mit
`layer.othersAuto` (beides aus als Vorgabe). Bis dahin lud ein Helfer jeden Fremden der Zone ohne Frage ein, obwohl
"Auch Spielern außerhalb der Gilde helfen" aus war. Folge: der Wechsel über die ganze Zone (F-216, F-220) findet bei
Fremden nur noch Helfer, die die Einstellung angeschaltet haben; Gildenmitglieder bleiben wie bisher.

## D-146 Layer: sich verhalten wie das verbreitete Layer-Addon (Helfen-Sperre, Lesen, Fragen, Urteil, Leiste)

**Datum:** 2026-11-16
**Entscheidung:** Amisia verhält sich beim Fragen, Helfen und Wechseln wie das meistgenutzte Layer-Addon (F-221,
Spec `docs/specs/2026-11-16-layer-genau-so.md`); eigener Code, Amisias Namen, deutsche Texte, Amisias Fensterstil.
Ändert D-139 und berichtigt D-145.
- **Helfen:** jede eigene Frage schaltet Helfen an, solange sie läuft, und 4 Minuten nach einem gelungenen Wechsel
  (`AmisiaDB.layerHelp.lock`, je Charakter, nach der Uhr, verlängert sich nicht; ein `/reload` oder Ausloggen in der
  Gruppe des Helfers mit offenem Urteil zählt als gelungen). "Aus" wird währenddessen abgelehnt ("Helfen bleibt noch
  3:41 an."); danach geht es wieder aus, wenn Amisia es angeschaltet hatte. Während die eigene Frage auf eine
  Einladung wartet, lädt Amisia niemanden ein. "Aus" bleibt über `/reload`; nur ein echtes Einloggen schaltet an.
  Der Knopf zeigt "Helfen: AN 3:41" und "Helfen: PAUSIERT" mit dem Grund. Einladungen höchstens eine je Sekunde,
  offene zählen 60 s zur vollen Gruppe, "schon in einer Gruppe" gibt den Platz frei, eine späte Annahme nach "aus"
  (5 Minuten) wird entfernt, die Beute geht zurück, wenn ein Nicht-Gast beitritt. Das "h" der Antwort heißt "hilft
  und kann gerade einladen", unabhängig vom Layer der Frage.
- **Lesen:** ein bekannter Layer bleibt bis Zonenwechsel, Neustart oder Einloggen (nicht nur 5 Minuten); 2 der letzten
  5 Kreaturen setzen einen unbekannten, 3 ändern einen bekannten; Kreaturen in Sicht beim `SHARD_TRANSFER` zählen
  10 s nicht; Namensplaketten, Ziel und Maus werden 2, 5 und 12 s nach Einloggen und Wechsel, bei einer Frage mit
  unbekanntem eigenem Layer und (bis zu dreimal) bei einer Frage ohne Layer nachgelesen, nie 15 s nach einer
  Zonengrenze. Die gesehenen Layer bleiben über `/reload` (`AmisiaDB.layerSeen`, 1 Stunde).
- **Fragen:** `/who` mit dem Kartenfilter der Zone, dann je Suche eine Klasse (sonst das Zonen-Kürzel des Clients
  und Stufenbereiche), höchstens 49 Namen, die eigene Zone zuerst; die Wer-Listen des Spiels hören die Antwort nicht,
  außer sie sind offen; Gilde zuletzt (aus: gar nicht auf diese Art); gefragt ohne Antwort 6 h (`AmisiaDB.layerAsked`,
  3000), bekannte Helfer zuerst (`layerHosts` 300, mit "hilft"); "Kein Spieler namens ..." lässt den Namen 10 Minuten
  ruhen; ein Helfer, der von unserem Layer einlud, 20 s nicht; die erste Einladung beendet die Flüsterer; die Frage
  ohne Layer nach 3 und 10 s; eine Frage gilt 120 s; "Im Gildenchat fragen" schreibt die Zeile `inv layer <LS ...>`,
  Amisia-Helfer beantworten sie von Gildenmitgliedern mit `heard` über GUILD (dafür spricht `ns.CommSendPlain` auch
  GUILD; die strenge Prüfung und die 40-Zeichen-Regel für schlichte Zeilen bleiben).
- **Urteil:** nach dem Beitritt Lesen nach 0, 1, 3 s und alle 2 s; "kein Wechsel" frühestens nach 5 s ohne Wechsel
  des Spiels und 3 frisch gelesenen Kreaturen des alten Layers, Verlassen frühestens nach 15 s; nach 5 s zählt der
  echte Gruppenleiter; `SHARD_TRANSFER` allein ist kein Erfolg, ein Neustart auf demselben Layer ist "nicht
  gewechselt", nach dem Ende der Gruppe gilt ein Wechsel noch 30 s; Verlassen nach 4 s, von selbst nur, wenn der
  Helfer auf die Frage antwortete; Warnungen bei Einladungen (hat nicht bewegt, nannte unseren Layer, gesehener Layer).
- **Fenster und Leiste:** "Suche stoppen" (ab der 1. Sekunde), "Gruppe verlassen", "Verlassen und neu fragen"; die
  Zeilen "Gesehen in dieser Zone" für alle klickbar; die Leiste steht für sich ("Leiste zeigen", an, Hintergrund
  55 %) mit dem Stand in Zeile 2; in Instanzen "Keine Layer in <Instanz>"; `/amisia layer an|aus|status`.
- **Bleibt:** Buchstaben je Zone nach Kennung (dort zählt jeder für sich); Amisia nimmt die Einladung eines
  Antwortenden weiter selbst an (abschaltbar); kein Protokoll im Speicher, kein Kanal, kein eigenes Minimap-Symbol.
**Grund:** Nutzer 2026-11-16 mit dem eingefügten Quelltext jenes Addons: "mach das layer genau so"; zur Spec mit
ihren vier Vorschlägen (die 4-Minuten-Sperre auch bei Helfen aus, die Leiste von Anfang an, Einladungen von
Antwortenden weiter selbst annehmen, alles in einem Release): "Passt, bauen".
**Folge:** Wer beide Addons kennt, merkt beim Fragen, Helfen und Wechseln keinen Unterschied im Ablauf. Wer Helfen
aus hat, hilft 4 Minuten nach jedem eigenen Wechsel trotzdem (die Grenzen bleiben: sechs in zehn Minuten, einer je
Minute, nie in Instanzen, nicht in der Gruppensuche, eigene Zone). Drei neue `AmisiaDB`-Schlüssel (`layerHelp`,
`layerAsked`, `layerSeen`), eine neue Einstellung ("Leiste zeigen"), zwei neue Vorgaben (Leiste 55 %, Verlassen nach
4 s); `layerHosts` speichert Einträge statt Zahlen (alte werden beim Laden umgesetzt). Ob `SendWho` den Kartenfilter
nimmt, sagt nur das Spiel; lehnt es ab, fragt Amisia still nach dem Zonennamen.
**Durchgesetzt durch:** tests/test_layer_help.lua (Sperre, `/reload`, Einloggen, Charakter, Pause, späte Annahme,
Urteil, Leiter, nach der Gruppe, Nachlesen, Gildenzeile, Listen), tests/test_layer.lua (Abstimmung, Nachlesen,
`SHARD_TRANSFER`, gespeicherte Layer, Leiste), tests/test_layer_zone.lua (Kartenfilter, Klassen, Stufenbereiche,
gefragt ohne Antwort, offene Liste, Beute zurück, 4 s), tests/test_layer_foreign.lua (Antwort "h", Runden ohne
Layer, Warnung, Wechsel erst nach dem Layer), tests/test_layer_change.lua (offene Einladungen, eine je Sekunde,
120 s), tests/test_layer_window.lua (Knopf "Suche stoppen", "Gruppe verlassen"),
`tools/tests/test_contracts.py::test_two_prefixes_and_one_sender`.

## D-147 Termine des Spielkalenders in Amisia ändern und löschen, soweit das Spiel es dem Spieler erlaubt

**Datum:** 2026-11-16
**Entscheidung:** Auf der Seite Gilde > Kalender stehen bei einem gewählten Termin des Spielkalenders (Gildenereignis,
Gildenankündigung, eigener Termin; kein Aufruf der Gilde) "Bearbeiten" und "Löschen", wenn das Spiel es dem Spieler
für diesen Termin erlaubt (F-222, Spec `docs/specs/2026-11-16-kalender-bearbeiten-loeschen.md`; ändert die "Folge" von
D-142 in diesen zwei Punkten). Amisia fragt dafür das Spiel (`ContextMenuEventCanEdit`, `ContextMenuEventCanRemove`,
die Fragen seines Rechtsklick-Menüs) und gibt niemandem ein eigenes Recht.
- **Bearbeiten:** Amisia findet den Termin über seine `eventID` in der Tagesliste des Spiels, öffnet ihn (`OpenEvent`)
  und zeigt das Formular von "Termin anlegen ..." mit seinen Werten. Der Termin bleibt im Spiel offen, solange das
  Formular steht (`Cal.Hold`: kein eigenes Lesen öffnet währenddessen einen anderen), weil `UpdateEvent` wie `AddEvent`
  einen Tastendruck braucht und das Öffnen erst später antwortet. "Speichern" setzt im selben Klick nur die geänderten
  Felder (Titel, Beschreibung, Uhrzeit, Typ, Instanz nach dem Typ) und ruft `UpdateEvent`; ohne Änderung ist es grau
  (Amisia vergleicht die Felder, das Spiel wird vor dem Aufruf noch mit `EventHaveSettingsChanged` gefragt). Tag und
  Art eines Termins ändert Amisia nie, einen Termin, dessen Beginn vorbei ist, bietet es nicht zum Bearbeiten an.
- **Löschen:** immer erst die Rückfrage mit Titel, Tag und Uhrzeit ("für die ganze Gilde, alle Anmeldungen gehen
  verloren"). Ihr "Löschen" prüft, dass an der Stelle noch derselbe Termin steht und das Spiel es noch erlaubt, und
  ruft im selben Klick `ContextMenuSelectEvent` und `ContextMenuEventRemove`.
- **Nie:** im Kampf, bei offenem Kalenderfenster des Spiels, während eine Antwort aussteht oder Amisia den Kalender
  liest oder schreibt, aus einem Timer oder einer Nachricht, als zweiter Versuch. Ein anderer Tag, eine andere Seite,
  "Abbrechen", ein Kampf, das Kalenderfenster des Spiels oder ein im Spiel geschlossener Termin beenden ein Bearbeiten
  ohne Änderung.
- **Ferner Monat:** die Aufrufe des Spiels zählen vom gesetzten Monat und kennen nur ihn und seine Nachbarn. Für einen
  Termin weiter weg setzt Amisia dessen Monat (`SetAbsMonth`) und danach den vorigen zurück, wie beim Lesen (D-142).
  Bis dahin zeigt es die Links für die eigenen Termine (Ersteller) und fragt das Spiel, sobald der Monat gesetzt ist.
- **Antwort:** die Kalender-Ereignisse des Spiels ohne Fehler (Bearbeiten: die eigene Aktion war offen oder der eigene
  Termin wurde aktualisiert, und nichts ist mehr offen; ein Kalender-Ereignis eines anderen ist keine Antwort. Löschen:
  der Termin ist aus der Liste seines Tages, solange der Monat noch gesetzt ist, von dem aus gezählt wurde), ein
  Kalenderfehler mit dem Text des Spiels (das Formular bleibt für einen weiteren Versuch
  offen), eine Sperre des Spiels für Amisia (beide Links bis /reload aus) oder nach 10 Sekunden keine Antwort. Im Chat
  "Termin geändert: ..." bzw. "Termin gelöscht: ...".
**Grund:** Nutzer 2026-11-16, mit einem Bild seines in Amisia angelegten Termins: "können wir die sachen im Kalender
auch bearbeiten und löschen", dann "Passt, beide bauen" (alle sechs Vorschläge der Spec). Das Anlegen geht in Forever
(F-217); Frage 3 jener Spec hatte Bearbeiten und Löschen bis dahin zurückgestellt.
**Folge:** Keine neue Addon-Nachricht, kein neuer gespeicherter Schlüssel, keine Einstellung. Weiter nicht in Amisia:
einen Termin auf einen anderen Tag verschieben oder seine Art wechseln (das kann auch der Spielkalender nicht: löschen
und neu anlegen), Kopieren, Einladen, einzelne Teilnehmer entfernen, Sperren, Moderator, eine Nachricht an die Gilde
über die Änderung. Aufstellung und Anmeldung finden den Termin über seine `eventID` auch nach neuem Titel oder neuer
Uhrzeit; nach dem Löschen zeigt eine übernommene Aufstellung wie bisher "Ereignis nicht mehr im Kalender".
**Durchgesetzt durch:** `tests/test_calendar_edit.lua` (Links nur mit dem Recht des Spiels, grau bei offenem
Kalenderfenster und im Kampf, Formular mit den Werten, Art fest, nur geänderte Felder im Klick, Instanz nach dem Typ,
Chatzeilen, Abbrechen, anderer Tag, andere Seite, Kampf, Kalenderfenster, Fehler mit zweitem Versuch, Seite während
des Speicherns verlassen, fremdes Kalender-Ereignis ist keine Antwort, Titel und Instanz beim Bearbeiten, Termin ohne
Instanz, ferner Monat beim Bearbeiten, Monatswechsel während des Löschens, Abbrechen während des Öffnens, vergangener
Termin, Rückfrage, Löschen im Klick, inzwischen gelöschter Termin, ferner Monat mit `SetAbsMonth` und zurück, Sperre
bis /reload, keine Antwort), `tools/tests/test_contracts.py` (Dateien).

**Nachtrag 2026-11-17:** Im Spiel (Forever 1.60.1, Amisia 2.100.1 und 2.100.2) fehlten "Bearbeiten" und "Löschen" bei
den eigenen Terminen des Nutzers (gestern und morgen), obwohl der Spielkalender ihm "Löschen" anbietet. Der Grund, den
2.100.2 zeigt: "das Spiel sagt ändern nein, löschen nein". `ContextMenuEventCanEdit` und `ContextMenuEventCanRemove`
antworten einem Addon also "nein", wo Blizzards eigenes Rechtsklick-Menü mit denselben Aufrufen und Angaben "ja"
bekommt (`Blizzard_Calendar.lua` des Forever-Zweigs gelesen: `GenerateDayContextMenu`). **Geändert:** Den eigenen Termin
(`modStatus` `CREATOR` in der Tagesliste des Spiels; zum Ändern auch `MODERATOR`) bietet Amisia an, ohne auf die
Vorab-Frage zu hören, und fragt dann auch `EventCanEdit` nicht; das Spiel entscheidet beim Ausführen (`UpdateEvent`,
`ContextMenuEventRemove`), ein Nein kommt als Fehler oder bleibt ohne Antwort ("... bitte im Spielkalender"). Wer nur
über seinen Gildenrang ändern oder löschen dürfte, bekommt die Links erst, wenn das Spiel einem Addon "ja" sagt. Amisia
gibt weiter niemandem ein eigenes Recht. Fehlen die Links, wo man sie erwartet (Funktion fehlt, Termin nicht in der
Tagesliste, keine klare Antwort), steht "Löschen" grau mit dem Grund im Tooltip (`CE.Explain`). Der Termin wird über
seine Kennung als Text (Zahl oder Zeichenkette) wiedergefunden, sonst über Beginn und Titel. Der Nutzer dazu: Addon- und
Spielkalender "müssen nicht unbedingt zusammen arbeiten", Anlegen, Ansehen und Anmelden sollen in beiden gehen.
Durchgesetzt durch `tests/test_calendar_edit.lua` (eigener Termin trotz "nein", Moderator nur ändern, fremder Termin
nicht, grauer Link mit Grund, Kennung als Text).

**Nachtrag 2026-11-17 (2), nach Recherche (Nutzer: "erst ganz genau informieren ... dann fixen und veröffentlichen"):**
Gelesen: Blizzards `CalendarDocumentation.lua` und `Blizzard_Calendar.lua` des Forever-Zweigs (Forever lädt die
Mainline-Datei; der Ordner des Spiels hält nur die Filterdaten), die Wiki-Seiten der Funktionen, die Liste bekannter
UI-Fehler, die Seite zu den verdeckten Werten von 12.0 und öffentlicher Addon-Code. Befund: Kein Dokument nennt eine
Bedingung für die beiden Vorab-Fragen, keines beschreibt, dass eine Funktion einem Addon "falsch" statt ihres Werts
gibt; `SecretArguments = "AllowedWhenUntainted"` betrifft nur verdeckte Werte als Argumente und gäbe einen Fehler, kein
"nein"; ein bekannter Fehler dazu ist nicht gemeldet. Öffentliche Addons fragen die beiden Funktionen gar nicht: sie
entscheiden nach `calendarType` und `modStatus` (`CREATOR`, `MODERATOR`) und öffnen den Termin (`OpenEvent`), eines
öffnet ihn ein zweites Mal, damit `EventCanEdit` stimmt. Eine fremde Nachbildung des Clients (nicht maßgeblich)
beschreibt, dass die Rechte eines Gildentermins am geöffneten Termin hängen und ohne ihn "nein" herauskommt; das passt
dazu, dass man im Spielkalender einen Termin meist erst anklickt (öffnet) und dann rechts klickt. **Darum:** Amisia
öffnet den Termin jetzt auch vor dem Löschen (wie schon vor dem Bearbeiten) und ruft erst dann, im Klick auf die
Rückfrage, `ContextMenuSelectEvent` und `ContextMenuEventRemove` (genau die Folge des Spiels); öffnet das Spiel ihn
nicht, geht das Löschen trotzdem weiter. Scheitert ein Ändern oder Löschen, nennt die Meldung, was das Spiel bei
offenem Termin geantwortet hat (`CE.Said`: ändern, löschen, bearbeitbar). **Unbewiesen bleibt**, warum die Vorab-Fragen
"nein" sagen und ob Forever `UpdateEvent` und `ContextMenuEventRemove` aus einem Addon ausführt; das zeigt erst der
Test im Spiel. Die Notizen mit den Quellen liegen außerhalb des Repos.

## D-148 Termine des Anmelde-Bots aus Discord: nur als eingefügtes JSON, keine Verbindung, kein Schlüssel

**Datum:** 2026-11-16
**Entscheidung:** Ein Termin, den der Offizier im Anmelde-Bot in Discord angelegt hat, kommt über Kopieren und
Einfügen in den Spielkalender (F-223, Spec `docs/specs/2026-11-16-kalender-termin-aus-discord.md`): im Formular
"Termin anlegen ..." öffnet "Aus Discord ..." ein Einfügefeld für das JSON des Termins (der Bot gibt jeden einzelnen
Termin unter einer öffentlichen Adresse ohne Schlüssel heraus, sein Dashboard hat dafür einen Knopf). Amisia liest
daraus nur `title`, `description`, `startTime` und `signUps` und füllt das Formular: Tag und Uhrzeit in der Zeit des
Spielkalenders (der feste Zeitpunkt plus der Abstand von Realm-Uhr und PC-Uhr, `CC.Skew`, wie "Für Discord"
rückwärts), Titel (31 Zeichen; ein gekürzter steht ganz am Anfang der Beschreibung), Beschreibung (255, ohne
Discord-Zeichen, Emoji, Erwähnungen und Links), Art "Gildenereignis (mit Anmeldung)" und die Instanz aus der Liste
des Spiels, deren Name im Titel steht (sonst wählt der Spieler). Das Blatt springt auf den Tag des Termins. Steht
dort zur selben Uhrzeit schon ein Termin, sagt das Formular es und lässt das Anlegen zu. Angelegt wird erst mit dem
Klick des Spielers auf "Anlegen" (D-142). Dasselbe JSON liest auch "Einfügen" der Aufstellung: die Anmeldungen mit
Rolle (`roleName`, sonst aus Klasse und Spezialisierung), Klasse und Stand (abwesend, vorläufig, Ersatzbank für die
Warteliste des Bots) in die Nacht des Termins, nach den Regeln des Bot-Texts (80 Namen, Abgleich mit der Gilde).
**Grund:** Nutzer 2026-11-16, mit einem Bild der Seite des Bots: "können wir auch von hier termine (discord bot) in
den kalender einfügen", dann "Passt, beide bauen" (alle sechs Vorschläge der Spec). Ein Addon hat kein Netz; die Liste
aller Termine eines Servers gibt der Bot nur mit dem Schlüssel eines Admins heraus, und ein solcher Schlüssel gehört
weder ins Addon noch auf die Website (D-142, Folge).
**Folge:** Keine Verbindung zum Bot, kein Schlüssel, kein eigener Server, kein Umweg über die Website, nichts zurück
in den Bot; kein Abgleich, wenn sich der Termin im Bot später ändert (der Offizier ändert den Spieltermin selbst,
D-147, oder fügt neu ein); je Klick ein Termin. Kein Name und kein Link des Bots in Amisias Texten. Eingefügter Text
ist unvertraut (D-12, D-26): höchstens 262144 Zeichen und 20 Ebenen, gezählt bevor der JSON-Leser des Clients ihn
sieht; jedes Feld geprüft und gekürzt; ein `startTime` außerhalb 2017 bis 2100 ist kein Termin. Ohne den JSON-Leser
des Clients (`C_EncodingUtil.DeserializeJSON`) fehlt der Link. Gebaut ist es nach der Dokumentation des Bots
(2026-11-16); an einem echten Termin wird es vor dem Release geprüft (Frage 1 der Spec).
**Durchgesetzt durch:** `tests/test_calendar_bot.lua` (nur ein Termin des Bots, Größe und Tiefe, Millisekunden,
Discord-Zeichen, Tag und Uhrzeit, Titel und Instanz, langer Titel, kein Instanzname, vergangen und zu weit voraus,
Einfügefeld mit Grund, Formular auf dem Tag des Termins, schon ein Termin zur selben Zeit, nichts angelegt ohne Klick,
die Aufrufe des Klicks, "Zurück", Anmeldungen mit Rolle, Klasse und Stand in der Nacht des Termins, Client ohne
JSON-Leser), `tools/tests/test_contracts.py` (Dateien).

**Nachtrag 2026-11-29 (echter Termin):** Geprüft an einem echten Termin der Gilde (Nutzer: "Ja, prüfen"; abgerufen
unter `https://raid-helper.xyz/api/v4/events/<ID>`, die ID am Ende der Adresse von "Web View"; `api/v2` gibt es dort
nicht). Formular und Anmeldungen kamen richtig an, nur ohne Klasse: Forevers Vorlage `wowforever` führt als "Klasse"
die Rollen (Tank, Melee, Ranged, Healer; dazu Late, Bench, Tentative, Absence), die Klasse steckt nur in der Spec. Seitdem
gibt eine Spec, die es nur bei einer Klasse gibt, die Klasse (Shadow, Smite, Discipline Priester; Balance, Feral,
Guardian Druide; Combat, Assassination, Subtlety Schurke; Arms, Fury Krieger; Retribution Paladin; Beastmastery,
Marksmanship, Survival Jäger; Elemental, Enhancement Schamane; Arcane, Fire, Frost Magier; Affliction, Demonology,
Destruction Hexenmeister). Protection, Holy und Restoration gibt es bei zwei Klassen (der Bot nummeriert die zweite:
"Holy1"): nur die Rolle. Ein Name "Main/Twink" gibt den ersten. Der Termin steht mit erfundenen Namen und IDs in
`tests/test_calendar_bot.lua`.

**Nachtrag 2026-11-29 (Kopie aus der Baumansicht):** Firefox zeigt die Adresse als Baum; "alles markieren, kopieren"
gibt eine Zeile je Feld (Schlüssel, Tab, Wert), kein JSON. Die Aufstellung las daraus jede Zeile als Namen
("className", "name Shenly"; Screenshot des Nutzers). Seitdem liest `CB.Read` auch diese Kopie: Titel, Beschreibung,
startTime aus der jeweils ersten Zeile, eine Anmeldung ist eine Gruppe mit name und entryTime oder userId (Klassen und
Specs der Vorlage haben beides nicht); braucht den JSON-Leser des Clients nicht. Eine Zeile vor dem "{" (was ein
Browser mitkopiert) stört nicht mehr. Lieber bleibt "Rohdaten" > "Kopieren".

## D-149 Buffs der Aufstellung: was die Klassen der Gruppen bringen können, aus den Tabellen von Forever

**Datum:** 2026-11-17
**Entscheidung:** Der Planer der Seite "Aufstellung" zeigt, welche Buffs, Schwächungen auf dem Boss und Hilfen die
eingeteilten Klassen mitbringen können (F-224, Spec `docs/specs/2026-11-17-raid-buffs-im-planer.md`, Rechnen in
`Amisia/Raid/LineupBuffs.lua`, Daten `Amisia/Data/RaidBuffData.lua` von `tools/build_raidbuffs.py`).
- **Wer zählt:** wer in einer Gruppe steht (nicht abgemeldet, nicht Ersatz, nicht überzählig); steht niemand in einer
  Gruppe, alle der Nacht außer Abgemeldeten und Ersatz, und die Zeile sagt "(alle Anmeldungen)". Ein Eintrag ohne
  Klasse zählt nichts ("3 ohne Klasse").
- **Drei Zustände je Eintrag:** weiß mit Zahl (eine gezählte Klasse bringt ihn von Haus aus), gelb "Talent" (nur ein
  Talent einer gezählten Klasse könnte ihn bringen), rot "fehlt". Gruppen-Buffs (Totems, Schlachtruf, Befehlsruf, Aura
  des Volltreffers, Rudelführer, Mondkin-Aura, Blutpakt, Paladin-Auren, Totem der Manaflut) nennen ihre Gruppen
  ("Gr. 1, 3"), ohne eigene Warnung je Gruppe. In jedem Block stehen die fehlenden oben, dann die mit Talent, dann die
  vorhandenen: ein Block zeigt sechs Zeilen und rollt.
- **Rollen:** ein Talent-Buff zählt nur bei passender Rolle: Rudelführer Druide als Tank oder Nahkampf, Mondkin-Aura
  Druide als Fernkampf, Totem der Manaflut Schamane als Heiler.
- **Aus den Tabellen:** Klasse (SkillLineAbility, SkillRaceClassInfo, ChrClasses) und "Talent" (die Talentbäume in
  `Data/TalentData.lua`) liest der Builder aus den Client-Tabellen, nicht aus seiner Liste; die Liste hält nur
  englische Zaubernamen, Block, Reichweite, Rollen und eine feste Klasse (Blutpakt, ein Zauber des Wichtels).
  **Die Reichweite (Raid oder Gruppe) ist von Hand gepflegt**, weil SpellEffect sie nicht verlässlich sagt (Ränge und
  NPC-Kopien mischen sich). Namen und Symbole zeigt der Client (`C_Spell`), in seiner Sprache; ein Zauber, den der
  Client nicht kennt, fällt als Zeile weg.
- **Nur Forever:** die Daten liegen im Ausrüstungs-Modul; auf TBC Anniversary und Classic Era (und ohne das Modul)
  fehlen Link "Buffs" und Zeile "Es fehlt".
- Kein Inspect, keine Nachricht, kein neuer `AmisiaDB`-Schlüssel, keine Einstellung; "Buffs" und "Spieler" schließen
  einander aus und gelten für die Sitzung.
**Grund:** Nutzer 2026-11-17 mit einem Bild des leeren Planers: "können wir hier in raidplaner wenn wir den raid mit den
klassen gefüllt haben anzeigen welche buffs wir haben und welche uns fehlen"; zu den drei offenen Fragen der Spec
"Passt, bauen" (zählen, wer in einer Gruppe steht, sonst alle Anmeldungen; alle drei Blöcke; Gruppen-Buffs mit ihren
Gruppen).
**Folge:** Die Liste ist die von Forever (Build 1.60.1.70938): Segen der Rettung, des Refugiums und des Lichts,
Aura der Heiligkeit, Totem der beruhigenden Winde, Fluch der Schatten sowie Kampfrausch/Heldentum als Klassenzauber
gibt es dort nicht und fehlen. Talent-Buffs bleiben gelb, weil Amisia keine Skillung kennt. Nimmt ein neuer Build einer
Klasse einen Zauber weg, wird der Werkzeugtest rot und die Zeile fällt weg. Neue Dateien in zwei TOCs: nach dem Update
einmal das Spiel ganz neu starten.
**Durchgesetzt durch:** `tests/test_lineup_buffs.lua` (wer zählt, die drei Zustände, Rollen, Gruppen, ohne Klasse,
getauschter Twink, unbekannter Zauber, ohne Daten kein Feature), `tests/test_lineup_buffs_page.lua` (Link neben
"Spieler", beide schließen einander aus, drei Blöcke, Zustände, Tooltip, Zeile "Es fehlt" gekürzt, "(alle
Anmeldungen)", "Alle Buffs da", Klick auf die Zeile, graue Hinweise, ohne Daten weder Link noch Zeile),
`tests/test_tbc_raid.lua` und `tests/test_era_raid.lua` (fehlt außerhalb von Forever),
`tools/tests/test_build_raidbuffs.py` (Klasse und Talent aus kleinen Tabellen,
`tools/tests/test_build_raidbuffs.py::test_every_listed_name_belongs_to_a_class` mit den Tabellen auf der Platte,
`tools/tests/test_build_raidbuffs.py::test_shipped_file_is_current`), `tests/ui_scene.lua` (`lineup-buffs`).

## D-150 Wertung "Raid": ein Bosskampf auf Stufe 60, eigene Gewichte nur dort, Heiler unverändert

**Datum:** 2026-11-18
**Entscheidung:** Die Gewichtung (`bis.kind`) hat einen dritten Wert "Raid" (F-225, Spec
`docs/specs/2026-11-18-wertung-raid.md`). Regeln:
- **Nur auf der Höchststufe:** `Data/GearWeights.lua` trägt je Spezialisierung einen Satz `Raid` allein für den
  letzten Bereich (Stufe 60) mit eigenem Bezugscharakter (`rref`); darunter liest "Raid" die Gewichte von "Speedrun"
  (`Gear.Weights`, `Gear.RaidOn`). Heiler haben keinen Raid-Satz: ihr Mana bleibt knapp, "Raid" ist für sie
  "Speedrun".
- **Was anders gerechnet wird** (`RAID` in `tools/build_bis.py`, `GEAR_WEIGHTS.model.raid` im Addon): das Ziel ist
  drei Stufen höher statt zwei (Rüstungsformel und Blockwert der Tanks, Bedrohung); 9 % der Schläge verfehlen (28 %
  mit zwei Waffen), 6,5 % werden ausgewichen; 16 % der Zauber verfehlen und Treffer nimmt sie weg (das eine Prozent,
  das immer bleibt, ist nicht gerechnet); die Manaknappheit der Schadenszauberer ist 0,1 statt des Werts der
  Spezialisierung (meist 0,5); der Zauberstab zählt nicht. Das Überleben der Schadensklassen bleibt bei 10 % wie auf
  "Speedrun". Tanks: nur das Ziel.
- **Drei Stellen, eine Bedingung:** die Gewichte (`Gear.Weights`), das Upgrade-Modell (`Model.Change`, die
  Konstanten gelten nur für den einen Aufruf) und die Trefferkappe der Listen (`ns.BisHitCap`: 9 % und 16 % statt
  6 %) gelten zusammen, wenn "Raid" gewählt ist, die Stufe die Höchststufe ist und die Spezialisierung einen Raid-Satz
  hat. Die Formeln stehen wie bisher zweimal (Python und Lua).
- **Kein Umschalten von selbst.** Das Ausrüstungsfenster schaltet per Klick reihum (Speedrun, Hardcore, Raid). Wer
  auf der Höchststufe noch "Speedrun" hat, sieht dort einmal je Sitzung den ruhigen Link "Für Raids: Gewichtung Raid"
  (bis das Fenster einmal damit geschlossen wurde).
- **Annahmen, keine Messung:** alle Zahlen sind Classic-Werte gegen Stufe 63; "Warum diese Gewichte" sagt das. Eine
  Messung in Forever ändert sie in `tools/build_bis.py`.

**Grund:** Nutzer 2026-11-18. Anlass war der Vergleich von Amisias Schatten-Gewichten mit einer Raid-Simulation, auf
die der Nutzer verwies: Intelligenz 1,70 je Punkt gegen 0,24 dort. Ursache war kein Fehler, sondern die Annahme
"Mana ist die halbe Zeit knapp", die fürs Leveln und für Dungeons gilt. Auf den Vorschlag einer dritten Wertung:
"Ja, Spec schreiben", dann "passt" (alle fünf Fragen wie vorgeschlagen). Aus der Simulation stammt keine Zahl und
keine Liste (D-03, D-04).

**Folge:** Kein neuer gespeicherter Schlüssel. Schatten auf 60: Intelligenz 1,69 -> 0,50, Willenskraft 0,47 -> 0,10,
Tempo 6,0 -> 11,1 je Prozent, Zauberstab 0. Bei den Nahkämpfern ändern sich die Gewichte kaum; für sie wirkt vor allem
die Trefferkappe von 9 %. Offen (nicht Teil der Spec): der Krit der Zauberer zählt mit halbem Zusatzschaden, die
Simulation kommt etwa auf das Doppelte; eine eigene Raid-Regel für Heiler und die Krit-Immunität der Tanks.

**Durchgesetzt durch:** `tools/tests/test_upgrade_model.py` (die Steigungen des Modells sind die Raid-Gewichte,
Python und Lua gleich mit allen drei Gewichtungen, `test_raid_is_a_boss_fight_at_the_cap_only`),
`tools/tests/test_score_parity.py` (`Gear.Weights` mit "Raid" wie der Build), `tools/tests/test_build_bis.py` (ein Satz
für den letzten Bereich, keiner für Heiler), `tests/test_raid_weights.lua` (Gewichte, Trefferkappen, Modell, "Warum
diese Gewichte", Einstellung, Umschalter, Link einmal je Sitzung), `tests/test_style.lua` (der Link in der dritten Zeile).

## D-151 Die Liste der offenen Scan-IDs hat einen Deckel von 20000

**Datum:** 2026-11-18
**Entscheidung:** `AmisiaDB.scan.retry` (IDs des Item-Scans ohne brauchbare Antwort, "Offene Items") nimmt höchstens
20000 IDs auf (`MAX_RETRY` in `Collect/Scan.lua`, `ns.SCAN_MAX_RETRY`). Ist die Liste voll, merkt sich der Scan weitere
IDs nicht und sagt das einmal je Sitzung im Chat. Eine längere gespeicherte Liste wird beim Login auf die ersten 20000
gekürzt (und bei jedem Zugriff auf die Scan-Daten). Was wegfällt, fragt ein späterer Scan desselben Bereichs wieder.
**Grund:** Im Spielstand des Nutzers vom 2026-11-18 20:35 lief ein Bereichs-Scan von 300000 bis 3111111 und stand bei
939506 mit 155800 offenen IDs: über dem höchsten Item des Clients (`SCAN_DONE.cmax`) kürzt das Aufräumen die Liste nicht
(D-34), und etwa jede vierte ID dort bekam keine Antwort. Die gespeicherte Datei ist Lua, das der Client als ein Stück
lädt, und ein Stück fasst höchstens 2^18 = 262144 verschiedene Konstanten; die Datei hatte schon rund 163000. Über der
Grenze kann der Client die Datei nicht mehr lesen, und alles, was Amisia gespeichert hat, wäre weg. Aufgefallen ist es
am Test, der den Spielstand nach dem Aufräumen noch einmal lädt ("constant table overflow").
**Folge:** Ein Bereich weit über den Items des Clients verliert die IDs ohne Antwort jenseits der 20000; das ist
gewollt. Die übrigen Listen des Scans wachsen nicht so (Zeilen kürzt das Aufräumen, die Scans per ID führen Bereiche
als Text).
**Durchgesetzt durch:** `tests/test_scan.lua` (Kürzen beim Login, volle Liste nimmt nichts auf, eine Chatzeile, mit
Platz wie bisher), `tools/tests/test_scan_archive.py::test_a_build_after_the_trim_gives_the_same_data` (der echte
Spielstand lädt nach dem Aufräumen).

## D-152 Bosse ohne Encounter zählen als getötet, sobald ihre Leiche gesehen oder geplündert wird

**Datum:** 2026-11-19
**Entscheidung:** Ein Boss der Item-Daten (`BisData.lua`: `bossNames`), den die Reihenfolge des Spiels nicht kennt (kein
Encounter in `DungeonEncounter`, etwa Ruuzlu in Zul'Farrak und Todesritter Darkreaver in Scholomance) und der kein
Rare-Mob des Dungeons ist, gilt im eigenen Lauf als getötet, sobald die Figur seine Leiche sieht: das Ziel oder die Maus
auf der toten Kreatur (`UnitIsDead`, die NPC-Nummer aus `UnitGUID`) oder ein Beutefenster von ihr
(`GetLootSourceInfo`). Von Hand geht es per Rechtsklick wie bei den anderen Bossen. Gespeichert in `run.npc` (je
NPC-Nummer, höchstens 40); diese Bosse zählen in kein "n/m" der Leiste und der Karten, damit ein Lauf ohne den
optionalen Boss fertig ist.
**Grund:** Der Nutzer 2026-11-19 nach dem Vergleich mit anderen Addons ("Ja"): das Kampflog ist auf Forever für
Addons gesperrt, ein Boss ohne Encounter meldet seinen Tod also nirgends. Das bekannte Addon, das solche Bosse abhakt,
tut es über das Beutefenster; Amisia nimmt dazu die gesehene Leiche, wie bei den Rare-Mobs des Lauf-Fensters (D-112),
damit der Haken auch kommt, wenn ein anderer plündert.
**Folge:** Wer die Leiche weder anzielt noch berührt noch plündert, sieht den Boss ungetötet. Ob Forever die Kennung
einer Kreatur in Instanzen nach dem Kampf lesbar gibt, ist im Spiel zu prüfen (ein geheimer Wert zählt nicht).
**Durchgesetzt durch:** `tests/test_dungeon_notes.lua` (Ruuzlu als Ziel tot, Darkreaver geplündert, von Hand zurück,
kein Zählen in n/m, kein Rare und kein Encounter-Boss).

## D-153 Ins Archiv, auf die Seite und in die BiS-Daten kommen nur eigene Drops

**Datum:** 2026-11-19
**Entscheidung:** Der Datenbau (`tools/build_scan.py` `obs_from_sv`) nimmt aus den SavedVariables nur Drop-Datensätze,
deren Beutefenster dieser Client selbst geöffnet hat (`mine`), und davon nur die Items, die dieses Fenster zeigte (`oi`,
seit 2026-11-19; ein eigener Datensatz eines älteren Builds ohne `oi` behält seine Items). Namen von NPCs, Instanzen und
Encountern nur für die genommenen Datensätze. Im Spiel zeigt Amisia weiter alle Drops der Gilde: gehörte Datensätze
und gehörte Items bleiben in `drops.k`, nur nicht in `oi`.
**Grund:** Sicherheitsprüfung 2026-11-19: ein Gildenmitglied mit verändertem Client kann über den Drop-Austausch
(D-121) erfundene Kills oder zusätzliche Items an echte Kills verteilen; sie landeten bei allen, in
`tools/drop_obs.json` (für immer), auf der öffentlichen Seite und in `ns.BIS.O`. Prüfen lässt sich ein gehörter
Datensatz nicht: er wandert von Spieler zu Spieler, und Amisia speichert absichtlich keinen Spielernamen (D-119); zwei
ehrliche Weitergeber einer Fälschung sähen aus wie zwei Zeugen. Der Nutzer: "Nur eigene fürs Archiv".
**Folge:** Die Seite zeigt nur noch die Kills, deren Beute der Nutzer selbst geöffnet hat (F-187 geändert); gehörte
Kills, die schon im Archiv stehen, bleiben dort (das Archiv weiß nicht, welche es waren).
**Durchgesetzt durch:** `tools/tests/test_build_scan.py::test_only_own_drop_records_with_their_own_items_reach_the_archive`,
`tests/test_drops.lua` (ein gehörtes Item steht in `it`, nicht in `oi`).

## D-154 Die Export-Aufgabe des PCs nimmt export_db2.ps1 aus Syncthing, nicht von GitHub

**Datum:** 2026-11-19
**Entscheidung:** Die Aufgabe "Amisia Client-Tabellen" lädt nichts mehr aus dem Internet. `tools/auto_data.py`
(`publish_pc_scripts`, bei jedem Lauf des Timers) legt die committete Fassung von `main` von `tools/export_db2.ps1`
und `tools/install_export_task.ps1` nach `~/addons/_pcscripts`; der Syncthing-Ordner `amisia-pc` ("Amisia
PC-Skripte", auf dem N100 nur senden, auf dem PC nur empfangen) bringt sie nach
`C:\Users\aobiw\VuloSync\_pcscripts`, und `run_export.ps1` führt sie dort aus. Neue Fassungen kommen so weiter von
selbst an.
**Grund:** Sicherheitsprüfung 2026-11-19: die Aufgabe lud alle 2 Stunden die neueste `export_db2.ps1` von GitHub und
führte sie ungeprüft aus; wer auf `main` pushen kann (ein gestohlenes Token, ein Leck), hätte Code auf dem PC
ausgeführt. Der Nutzer wollte es "sicher und automatisch"; ganz geht beides nicht (wer automatisch Code liefert, dem
vertraut der PC), aber jetzt reicht ein GitHub-Zugang nicht mehr: es bräuchte den N100 im Heimnetz.
**Folge:** Einmal auf dem PC: in Syncthing den Ordner "Amisia PC-Skripte" annehmen (Pfad
`%USERPROFILE%\VuloSync\_pcscripts`, Ordnertyp "Nur empfangen") und `install_export_task.ps1` von dort neu einrichten.
Nur Committetes von `main` geht hinaus, nie eine Datei, die gerade bearbeitet wird.

## D-155 Gilden-Warteschlange: geteilt als Nummer, nur an die Gilde, nie im Schlachtfeld

**Datum:** 2026-11-19
**Entscheidung:** Wer für ein Schlachtfeld ansteht, sagt es seiner Gilde mit der Nachricht `QW` (F-227,
`Amisia/Raid/GuildQueue.lua`, Spec `docs/specs/2026-11-19-gilden-warteschlange.md`). Teilen ist von Anfang an an
(`bgqueue.share`) und abschaltbar; aus geht einmal eine leere `QW`, danach nichts. Das Schlachtfeld geht als seine
Nummer (`battlegroundID`, die der Client selbst zu seinem Namen nennt: `C_PvP.GetBattlegroundInfo` auf Forever, die
fünfte Rückgabe von `GetBattlegroundInfo` auf TBC und Era), nie als Name; ein Name ohne Nummer wird übergangen, es
gibt keine Datendatei. Im Schlachtfeld geht nichts (die wartende `QW` wird verworfen, `ns.CommCancel`), in der
Kampfsperre und der Sperre eines Bosskampfs (Einschränkung 1) erst danach; der Kampf hält nichts auf; "Beigetreten"
geht aus einem Haken an `AcceptBattlefieldPort` sofort, vor dem Ladebildschirm. Genommen wird eine `QW` nur über GUILD von einem Mitglied nach dem eigenen Roster
(`ns.TrustName`, `ns.TrustWait` member), die Klasse aus dem Roster; nur im Speicher, 60 Absender, 180 s.
Abstand je Absender 10 s, eine `QW` mit Aufgehen, Beitreten oder Ablehnen (`P`, `J`, `L`) aber 1 s (eigener
Abstandsschlüssel `QWP` in Comm).
**Grund:** Der Nutzer 2026-11-19 ("passt" zur Spec): an als Vorgabe, sonst sieht keiner etwas; es geht nur an die
eigene Gilde. Die Nummer statt des Namens, damit ein deutscher und ein englischer Client dasselbe Schlachtfeld meinen.
Forever sperrt Addon-Nachrichten im Schlachtfeld; was dort wartet, käme hinterher veraltet an. Das Roster entscheidet,
weil jedes Feld der Nachricht frei erfunden sein kann. Der Abstand von 1 s für Aufgehen und Beitreten: beides folgt
oft binnen Sekunden aufeinander, und "Beigetreten" kann nicht warten (danach ist man im Schlachtfeld); mit 10 s ginge
es meist verloren. Ein Mitglied kann so nur seinen eigenen Stand öfter neu zeichnen lassen.
**Folge:** Ob Forever schon Schlachtfelder hat, zeigt sich im Spiel; ohne sie bleibt das Fenster zu. Falsche Angaben
eines Mitglieds über sich selbst sind möglich, über andere nicht. Nichts wird gespeichert außer der Fensterstelle
(`settings.bgQueueWindow`). Bis 2.102.1 wartete jede `QW` außer "Beigetreten" auch im Kampf bis nach dem Kampf.
**Nachtrag 2026-11-19 (F-227):** Der eigene Stand geht auch im Kampf hinaus (Nutzer 2026-11-19 nach dem Vergleich mit
dem Änderungsprotokoll eines anderen Addons): wer beim Questen oder in der Welt kämpft, während seine Warteschlange
läuft oder aufgeht, erschien sonst erst nach dem Kampf, oft zu spät. Es warten nur noch die Kampfsperre und die
Sperre eines Bosskampfs (dort sperrt der Client Addon-Nachrichten) und das Schlachtfeld.
**Durchgesetzt durch:** `tests/test_guild_queue.lua` (Fremde, Kanal, Felder, Abstände, Schlachtfeld, Teilen aus,
Kampf geht, Bosskampfsperre wartet, deutsch und englisch), `tests/test_guild_queue_tbc.lua` (TBC: die globale Funktion),
`tools/tests/test_contracts.py::test_the_gap_of_every_kind_is_the_documented_one`.

## D-156 Item-Quellen von Hand: tools/forever_gear_sources.json

**Datum:** 2026-11-20
**Entscheidung:** Woher ein Item kommt, das keine unserer Quellen kennt (AllTheThings, Item-Scan, Sammler,
Quest-Scan, Client-Tabellen, wowsrc), darf von Hand in `tools/forever_gear_sources.json` stehen: je Item eine Liste
von Einträgen mit `kind` (`D` Bossdrop in einem Dungeon oder Raid der Datei `tools/forever_dungeons.json`: `dungeon`
Schlüssel, `boss`, `npc`; `Q` Questbelohnung: `quest`, dazu `name`, `level`, `min`, `faction`; `V` Händler: `npc`,
`name`, `zone`, dazu `faction`; `R` Rarmob: `npc`, `name`, `zone`; `W` Weltdrop, auch eines benannten Gegners: `npc`
und `name`, dazu `zone`) und `src`, woher die Tatsache stammt. Nur was der Nutzer im Spiel gesehen oder gesagt hat;
nie aus einem anderen Addon, von Wowhead, foreverchanges oder einer ähnlichen Seite abgeschrieben (D-03, D-04).
`tools/build_gear.py` (`load_hand_sources`) prüft die Datei streng (unbekannte Art, fehlendes oder fremdes Feld,
falsche Nummer, unbekannter Dungeon, ein Boss mit anderer NPC-Nummer als in den Dungeondaten: der Datenbau bricht mit
der Stelle ab) und hängt jeden Eintrag nach allen automatischen Quellen als Quelle in derselben Form an (D-Datensatz
mit Name, Instanz und Gebiet aus den Dungeondaten; ein Raid als X); sagt eine automatische Quelle dasselbe (derselbe
Boss im selben Dungeon, dieselbe Quest, derselbe NPC), kommt er nicht doppelt. Der Sammler des Addons lernt Quellen aus
Kills weiter wie bisher. Erster Eintrag: 18316 Obsidianschmuckstück von Pusillin (NPC 14354), Düsterbruch,
"Nutzer 2026-11-20 (im Spiel gesehen)".
**Grund:** Der Nutzer 2026-11-20 auf die Frage, wie Quellen ohne Kill eines Amisia-Spielers in die Daten kommen:
"Von Hand + Sammler". Ein Item, das niemand mit Amisia hat fallen sehen und das keine Datenquelle nennt, stand sonst
für immer als "Quelle unbekannt" da, obwohl der Nutzer die Quelle kennt. Die Pflicht zu `src` hält jede Tatsache
nachprüfbar und die Herkunftsregel von D-03/D-04 ein.
**Folge:** Ein Item mit nur einer Quelle von Hand kommt wie jedes andere in `GearData.lua` `I`, sobald seine Werte
bekannt sind (Item-Scan oder Client-Tabelle); bis dahin steht es in `M`, und `/amisia scan gear` fragt den Client
danach. 18316 kennt bisher weder der Scan noch `ItemSparse` (nur die Client-Tabelle `Item`): nach dem nächsten
`/amisia scan gear` und Datenbau steht es mit "Düsterbruch: Pusillin" im Planer. Ein falscher Eintrag von Hand bleibt,
bis ihn jemand entfernt; die Datei ist klein und wird im Commit geprüft.
**Durchgesetzt durch:** `tools/tests/test_build_gear.py::test_bad_hand_entries_stop_the_build`,
`tools/tests/test_build_gear.py::test_hand_sources_come_after_the_automatic_ones_and_never_twice`,
`tools/tests/test_build_gear.py::test_the_real_hand_file_gives_18316_its_boss_pusillin`, `tests/test_gear.lua`.
**Nachtrag 2026-11-20 (D-157):** In die Datei kommen weiter nur Tatsachen, die der Nutzer gesehen oder gesagt hat.
Andere Quellen kommen über ihre eigenen Skripte (QuestieDB über `tools/questie_data.py`), nie von Hand
abgeschrieben. Ein Eintrag von Hand gewinnt gegen QuestieDB: QuestieDB füllt nur Items, die nach allen anderen
Quellen und der Datei hier noch keine Quelle haben.

**Nachtrag 2026-11-20 (Nutzer zu zwei Folgen von QuestieDB: "1. ja 2 ja"):** Festtags-Items bleiben draußen: die
Liste von Hand führt sie unter `"holiday"` (`{"<item id>": "warum"}`), der Datenbau lässt sie weg (die
Winterhauch-Mützen 21524 und 21525, die Bosse nur zum Fest fallen lassen; die Client-Tabelle markiert sie nicht).
Die Versorgungsoffiziere der Schlachtfelder ("... Supply Officer") zählen als PvP-Händler (P, wie die Quartiermeister),
weil ihre Ware Ruf beim Schlachtfeld braucht; P ist im Planer standardmäßig aus.
Ebenso, nach Namen in der Liste von Hand (`"pvp_vendors"`), die Quartiermeister des Schlachtfelds Darkspear
Islands im Brachland (Bryanna Embreeze, Creeg Bothunk), die foreverchanges ohne NPC-Nummer nennt (Nutzer: "ja").

## D-157 Amisia unter GPL-3.0; Item-Quellen auch aus QuestieDB

**Datum:** 2026-11-20
**Entscheidung:** Amisia steht ab jetzt unter der GNU General Public License, Version 3: der Text als `LICENSE` im
Repo und in `Amisia/`, `Amisia_Raid/`, `Amisia_Gear/` (die Release-Zip nimmt die getrackten Dateien der Ordner),
`## X-License: GPL-3.0` in jeder TOC (auch den von `build.py tocs` geschriebenen `_TBC`/`_Vanilla`).
`Amisia/LICENSES/THIRD-PARTY.md` nennt die fremden Daten: AllTheThings (MIT, Text in `AllTheThings-MIT.txt`) und
QuestieDB (GPL-3.0, github.com/Questie/questiedb, mit dem Vorbehalt seiner `LICENSE.md`).
Item-Quellen kommen jetzt auch aus QuestieDB (Ordner `data/Forever`):
- `tools/questie_data.py` (`python3 tools/build.py questie`) lädt nur `data/Forever/*.lua`, `LICENSE.md` und
  `PROVENANCE.md` über die GitHub-API nach `~/addons/_cache/questiedb`, eine Anfrage nach der anderen mit Pause.
  `build.py data` lädt nie; fehlt der Download, gibt es keine QuestieDB-Quellen (mit Hinweis).
- Die Dateien laufen in einer Sandbox wie die SavedVariables (lupa ohne Python-Brücke, leere Umgebung, keine
  String-Methoden, Befehlsgrenze, vorkompilierter Code abgelehnt, auch in den Daten-Strings).
- `tools/build_gear.py` (`questie_sources`) nimmt QuestieDB nur für ein Item, das nach AllTheThings, Scan, Sammlern,
  Quest-Scan, Client-Tabellen, wowsrc, den Raids der Seite und der Datei von Hand (D-156) noch keine Quelle hat:
  ein NPC, den die Dungeondaten als Boss führen, als D (Raid: X) unter dem Bossnamen der Dungeondaten; ein anderer
  NPC im Dungeon als D, wenn AllTheThings ihn Boss nennt, sonst als Trash des Dungeons; draußen ein Rarmob (Rang 2
  oder 4) als R, ein anderer Gegner als W mit Stufen und Gebiet; mehr als sechs Gegner (Bosse ausgenommen) als ein
  Weltdrop mit ihrer Stufenspanne; ein Objekt im Dungeon als dessen Trash, draußen als W mit Name und Gebiet; ein
  Händler als V (PvP-Rangrüstmeister P), eine Quest als Q (der Datensatz von AllTheThings oder des Sammlers, wo es
  ihn gibt). Raids außerhalb der Dungeondaten und unbekannte Instanzen bleiben weg wie bei AllTheThings. Die
  Gebiete von QuestieDB (AreaTable-IDs) werden über `UiMapAssignment`/`AreaTable` zu uiMapIDs; ein Gebiet ohne
  eigene Karte mit dem Namen eines Dungeons (Blackrock Spire, QuestieDBs eigene ID 1585 für Blackrock Depths) gilt
  als dieser Dungeon. Im Addon sehen diese Quellen aus wie alle anderen; der Kopf von `GearData.lua` nennt
  QuestieDB. Die Regel der epischen Weltdrops (D-59) bleibt.
**Grund:** Der Nutzer am 2026-11-20 auf die Frage mit allen Folgen (Lizenz, D-03/D-04, CurseForge): "Alles wie die
anderen" - Item-Quellen so nehmen wie die bekannten Addons (OneForAll, FojjiCore, Questie, AtlasLoot) und dafür
GPL-3.0 werden; die Lizenz des CurseForge-Projekts hat er selbst schon umgestellt. Über 1600 gescannte Items standen
bis dahin als "ohne bekannte Quelle" im Planer. Wowhead bleibt draußen: seine robots.txt sperrt KI-Agenten
(anthropic-ai, ClaudeBot, Claude-Web) ausdrücklich.
**Folge:** Erster Bau am 2026-11-20 (QuestieDB 9cf27d6491), gegen einen Bau derselben Eingaben ohne QuestieDB:
465 Items mehr in `GearData.lua` (7784 -> 8249), davon
441 aus `GearNoSource.lua` (1605 -> 1164 ohne Quelle); nach Art 274 Händler (vor allem die Rüstmeister der
Schlachtfelder), 181 Quests, 5 Bosse, 7 Weltdrops; 107 Item-IDs mehr für `/amisia scan gear` (213 -> 320).
QuestieDB kennt nur Items und NPCs mit Classic-IDs, keine neuen Forever-Items (ab 200000). Der Vorbehalt der
QuestieDB-Lizenz für alte, aus Questie übernommene Inhalte bleibt bestehen und steht in `THIRD-PARTY.md`.
Schritt 2 (foreverchanges, MetaForge im Rahmen ihrer robots.txt): siehe Nachtrag unten. Vorher (D-04, 2026-11-04): keine
Copyleft-Daten, QuestieDB entfernt.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_amisia_ships_the_gpl_in_every_folder`,
`tools/tests/test_contracts.py::test_questie_data_only_through_its_reader`,
`tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites`,
`tools/tests/test_contracts.py::test_every_generated_file_names_its_generator_and_sources`,
`tools/tests/test_questie_data.py` (Format, Sandbox gegen Bytecode, Download Datei für Datei),
`tools/tests/test_build_gear.py::test_questie_gives_sources_only_to_items_no_other_source_names`,
`tools/tests/test_build_gear.py::test_a_hand_source_wins_over_questie`,
`tools/tests/test_build_gear.py::test_questie_sources_become_records_of_our_kinds`.

**Nachtrag 2026-11-20 (Schritt 2: foreverchanges.pro; MetaForge abgelehnt):** Für die Items, die nach allen Quellen
und QuestieDB noch keine Quelle haben, lädt `tools/web_sources.py` (nur dieses Skript, `python3 tools/build.py web`)
die Item-Seiten von foreverchanges.pro; `build.py data` lädt nie, `tools/build_gear.py` liest nur die geparste Datei
`~/addons/_cache/web/<site>.json` (`web_records`, nach QuestieDB, je Seite nur für Items noch ohne Quelle, nie für
Festtags-Items der Liste von Hand).
- **Regeln der Seite, am 2026-11-20 gelesen:** robots.txt von foreverchanges.pro: `Allow: /`, `Disallow: /admin`,
  `/api/`, `/search`, `/spell/`. Die Nutzungsbedingungen (3. November 2026, "Fair use of the site"): "Do not overload
  it with automated requests, try to get into its admin area, or copy its compiled data wholesale to republish it as
  your own." und "the way its data is compiled and written up belong to Waypoint Digital SL". Darum: nur die
  Item-Sitemap `/item/sitemap.xml` und die Item-Seiten, die sie nennt (`check_url` lehnt jeden anderen Pfad, Host,
  jede Query und jeden von robots.txt gesperrten Pfad ab), keine geratene Adresse; nur GET, eine Anfrage nach der
  anderen mit 3 Sekunden Pause, Zeitgrenze, ehrlicher User-Agent `Amisia-build-tool/1.0 (tools/web_sources.py;
  GPL-3.0 WoW addon data build)`; eine Seite im Cache wird nie wieder geladen (`--refresh`), ein 404 steht im Manifest;
  403, 429, jeder andere Status oder ein Netzfehler beendet den Lauf sofort ohne neuen Versuch. Nur die Items von
  `GearNoSource.lua` (nicht die ganze Seite), die Seite genannt in `Amisia/LICENSES/THIRD-PARTY.md` und im Kopf von
  `GearData.lua` (als Name, nie als Link; D-02 bleibt). Laut ihrer Seite "About the data" stammen ihre Daten aus dem
  Client (über wago.tools), Raidbots' Cache, AtlasLootClassic (Classic-Beute) und dem eigenen Addon der Seite (was
  Spieler fallen sehen).
- **MetaForge (metaforge.app) abgelehnt:** robots.txt erlaubt alles außer `/api/wardogs/map/`, aber die Terms of
  Service (gültig ab 7. November 2025, Abschnitt 3) sagen: "You agree not to: ... Use bots, scripts, or automated
  tools without permission". Ohne Erlaubnis der Seite lädt kein Skript von dort (`SITES['metaforge']['refused']`,
  `check_url` lehnt jede Adresse ab); gelesen wurden nur robots.txt, Startseite und Bedingungen (3 Anfragen von Hand).
  Fragt der Nutzer die Seite und sie erlaubt es, wird die Sperre aufgehoben und ein Parser gebaut.
- **Was geladen wurde (2026-11-20):** robots.txt, Startseite, terms, legal, about, die Item-Sitemap (13568 Items) und
  1033 Item-Seiten (20 als Probe, 1012 im Lauf, 18316 von Hand), zusammen 1039 Anfragen, kein 403/429, kein 404;
  132 der 1164 Items ohne Quelle stehen nicht in der Sitemap und wurden nicht gefragt. 235 Seiten nennen eine Quelle.
  Die Seiten nennen NPCs nur mit Namen, nie mit ID: ein Name, der in den Dungeondaten Boss ist, wird D (Raid X); ein
  "Dungeon drop" D unter dem Namen der Seite; ein Drop ohne Gegner in einem Dungeon dessen Trash; draußen R oder W
  mit Gebiet (Name -> uiMapID über die Kartennamen); Händler V (mit NPC, Fraktion und Titel von AllTheThings, wo genau
  ein NPC so heißt), Quests Q (Stufe und Fraktion der Seite, wo AllTheThings und Sammler die Quest nicht kennen).
- **Folge:** 229 Items mehr in `GearData.lua` (8247 -> 8476), alle aus `GearNoSource.lua` (1164 -> 935), alle neue
  Forever-Items (ab 200000); nach Art 81 Händler (die Rüstmeister Bryanna Embreeze und Creeg Bothunk im Brachland;
  AllTheThings führt sie unter den Schlachtfeldern, Darkspear Islands, sein Leser kennt sie aber nicht: sie stehen als
  V ohne NPC-Nummer), 74 Trash- und Weltdrops (vor allem "Trash" von Shaper's Terrace, Krol'dok Stronghold,
  Blackmaw Hold: die Seite kennt dort den Drop, nicht den Gegner), 64 Quests, 6 Rarmobs, 4 Bossdrops. 18316 nennt
  die Seite nur als "Creature drop" ohne Gegner; die Quelle von Hand (Pusillin) bleibt.
**Durchgesetzt durch:** `tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites` (foreverchanges
und metaforge nur in `tools/web_sources.py`, dessen Adressen nur Item-Seiten und Sitemap, ein `urlopen` hinter
`check_url`, nur GET, kein Wowhead), `tools/tests/test_contracts.py::test_no_links_to_fan_sites` (im Addon nur im Kopf
von `Data/GearData.lua`), `tools/tests/test_contracts.py::test_every_generated_file_names_its_generator_and_sources`,
`tools/tests/test_web_sources.py` (URL-Prüfung, Pause, kein zweites Laden, Stopp bei 403/429, Parser),
`tools/tests/test_build_gear.py::test_web_sources_only_fill_what_no_other_source_names_in_their_order`,
`tools/tests/test_build_gear.py::test_web_entries_become_records_of_our_kinds`,
`tools/tests/test_build_gear.py::test_web_sources_never_give_a_holiday_item_a_source`. Wowhead bleibt verboten.

**Nachtrag 2026-11-27 (F-239):** `tools/build_bis.py` liest die englischen Itemnamen aus dem QuestieDB-Cache
(`questie_data.item_names`, nur Text, nichts läuft), um die Namen (Slugs) der WoWSims-Dateien `.gear.siml` in
Item-IDs zu übersetzen; nach GearWeights.lua kommen nur die IDs, nichts von QuestieDB selbst. Geladen wird QuestieDB
weiter nur von `build.py questie`; `test_contracts.py` (`QUESTIE_READERS`) nennt `build_bis.py` als Leser.

## D-158 Ein Modul je Reiter: Ausrüstung, Dungeons & Raids, Talente; Raid, Berufe, Gilde im Kern

**Datum:** 2026-11-20
**Geändert durch D-281 (2026-12-25):** Die Berufe sind ein eigenes Modul; Raid und Gilde bleiben im Kern.
**Entscheidung:** Ändert D-130 (F-228, Spec `docs/specs/2026-11-20-module-reiter.md`). Amisia besteht aus vier Teilen,
jeder ein Ordner mit seiner TOC, in dieser Lade-Reihenfolge (`tools/modules.py`, `PARTS`):
- **Kern** `Amisia/` (alle drei Clients): alles von D-130 und dazu der ganze Raid-Teil (der Ordner `Amisia_Raid`
  entfällt, seine Dateien behalten ihren Pfad); nur auf Forever, mit `[AllowLoadGameType camelot]` in der Kern-TOC
  (D-57): Berufe (`Gear/Professions.lua`, `ProfRoute`, `ProfTrainers`, `Crafters`, `MageScrolls`, ihre Seiten), die
  Forever-Teile der Gilde (`Gear/Layer*.lua`, `Core/Duels.lua`, `UI/DuelInfo.lua`, die Seiten Duelle und Werkzeuge,
  `Core/SelfTestLayer.lua`), das Sammeln (`Collect/*`), die Item-Bibliothek `Gear/Gear.lua` (Items, Quellen, Werte,
  Gewichte) mit `ns.SkillLines`, die Anzeige der Item-Zeilen `UI/ItemKit.lua` (`ns.ItemKit`, `ns.ItemOpts`) und
  die Daten, die mehrere Teile lesen (`tools/modules.py`, `DATA_HOME`): `GearData`, `GearWeights`, `BisData` (`ns.BIS`
  hält auch Dungeon-Bosse `DG`, Encounter `EN` und den Grundstock der Drops `O`), `DungeonData`, `DungeonQuestData`,
  `ProfessionData`, `MageScrollData`, `ScanDone`, `ScanLists`, `ScanNames`, `RaidCheckData`, `RaidBuffData`.
- **Ausrüstung** `Amisia_Gear/` ("Amisia: Ausrüstung", englisch "Amisia: Gear", nur Forever): BiS (`Gear/Bis.lua`),
  Spielstil, Modell, Vergleich, Katalog, Verzauberungen, Wünsche, Items ohne Quelle, die Seiten Ausrüstung und
  Ausrüstungsplaner, Puppe und Slotkarte; Daten `GearNoSource`, `EnchantData`.
- **Dungeons & Raids** `Amisia_Dungeons/` (nur Forever, `## OptionalDeps: Amisia_Gear`): Dungeons, Raids, Quests,
  Karte, Routen, Läufe, Bestzeiten, Speedrun-Timer, Dungeon-Leiste, Dungeon-Notiz, Gruppen-Queststatus,
  Questgegenstände; Daten `QuestData`, `QuestItemData`, `MapData`, `DungeonArt`.
- **Talente** `Amisia_Talents/` (nur Forever, `## OptionalDeps: Amisia_Gear, Amisia_Dungeons`): Talente,
  Talentrechner, Build-Codes; Daten `TalentData`.
Jedes Modul meldet sich in seiner ersten Datei (`Gear/Module.lua`, `Dungeons/Module.lua`, `Talents/Module.lua`,
`modules.FIRST_FILE`); D-130s Richtung gilt weiter: ein Modul ruft den Kern frei, der Kern ein Modul und die Module
einander nur geprüft. Dungeons & Raids läuft ohne Ausrüstung (Nutzer: "Läuft auch allein"): `ns.ItemOpts` gibt dann
Klasse, Stufe und Fraktion mit allen Quellen, `ns.BisGain`/`BisIsUpgrade`/`BisOwned`/Wünsche/Spielstil-Wähler fehlen,
also keine Upgrades, kein Wert je Lauf, kein Stern; Bosse, Beute, Quests, Karte und Läufe bleiben. Was nur mit
Ausrüstung Sinn hat, fragt `ns.HasModule("gear")`, nicht `Gear.Available()` (das ist jetzt Kern): die Antwort auf
"Wer braucht das?" (`Raid/Need.lua`) und die Upgrade-Frage im Würfelfenster (`Raid/RollFrame.lua`); der
Dungeon-Wähler der Gilden-Aufrufe fragt `ns.HasModule("dungeons")`. Die englischen
Texte stehen im Teil, der sie benutzt (`Locales/enUS_forever.lua` im Kern für Kern und mehrere Teile,
`enUS_gear.lua`, `enUS_dungeons.lua`, `enUS_talents.lua`), denn die Inhalte eines Moduls laufen nach denen des Kerns.
Der Versionsruf (Feld `m`) nennt `r` immer (der Raid-Teil ist da) und je Modul `g`, `d`, `t`; vor F-228 hieß `g`
alle drei. Ein liegengebliebener Ordner `Amisia_Raid` (Update von Hand) lädt seine Dateien, ihre Inhalte laufen nie
(`ns.LoadPart` verwirft den Teil "raid"), und der Kern bittet einmal pro Login, ihn zu löschen
(`ns.OLD_MODULES_LOADED`); `tools/install_junctions.ps1` entfernt seine Verknüpfung.
**Grund:** Nutzer 2026-11-20: "können wir amisia ausrüstungs tab 1 modular dungeonsund raids 1 modular", "talente
auch", "berufe Raid und Gilde Tab soll in Amisia Main immer sein", zur Raid-Seite "das soll in amisia main sein";
Spec: "Passt, bauen". Die Item-Bibliothek und die Anzeige der Item-Zeilen in den Kern statt rund 120 Prüfungen in
Dungeons & Raids: beide lesen nur die Item-Datenbank, die der Kern für Sammeln und Suche ohnehin hat.
**Folge:** Ein neuer Aufruf zwischen Ausrüstung und Dungeons & Raids braucht eine Prüfung (`tools/modules.py`); eine
neue Datendatei einen Eintrag in `DATA_HOME`, sonst weiß kein Bauer, wohin; am PC einmal
`tools/install_junctions.ps1` als Administrator, dann WoW neu starten.
**Durchgesetzt durch:** `tools/tests/test_module_deps.py` (Teile, erste Dateien, Richtung, Spätere beim Laden),
`tools/tests/test_load_order.py`, `tools/tests/test_contracts.py::test_the_toc_loads_the_forever_parts_on_forever_only`,
`tests/test_without_gear.lua`, `tests/test_without_dungeons.lua`, `tests/test_without_talents.lua` (jede Seite ohne
das Modul), `tests/test_module_load.lua` (vier Teile, Reihenfolge, alter Raid-Ordner), `tests/test_modules.lua`,
`tests/test_version.lua` (`rgdt`), `tools/tests/test_install_junctions.py`.

**Geändert durch D-219 (2026-12-12):** Ein sechster Teil, das Modul `Amisia_Characters` (Charaktere), an ab Werk.
**Geändert durch D-187 (2026-12-02):** Die Quests sind ein fünfter Teil, das Modul `Amisia_Quests`; Dungeons & Raids
behält die Dungeon-Quests.

**Nachtrag 2026-11-21 (Nutzer: "können wir das als Standard machen, dass nur das an ist, wenn man das Addon neu
herunterlädt"):** Die drei Module tragen `## DefaultState: disabled` in ihren TOCs: bei einer frischen Installation ist
nur der Kern an; wer ein Modul schon angeschaltet hat, behält das (der Client merkt es sich je Charakter).

## D-159 Layer ab Spiel-Build 71037: eigene Nummern, das Stunden-Limit, keine Wechsel im Kampf

**Datum:** 2026-11-21
**Entscheidung:** Ändert D-146 (F-229, Spec `docs/specs/2026-11-21-layer-build-71037.md`), wie das verbreitete
Layer-Addon in seiner Version 1.14.42 (nur Verhalten und Nachrichtenformat gelesen, eigener Code, D-145).
- **Eigene Nummern:** ab Build 71037 trägt auf WoW Forever jede Kreatur ihren eigenen Server-Teil (`LY.Private`).
  Dort setzt die erste ruhige Kreatur die eigene Nummer, keine ersetzt sie; keine Buchstaben und keine Liste
  "Gesehen in dieser Zone" (an ihrer Stelle das Ereignisfeld). Beim Wechsel in der Gruppe eines Helfers wird dessen
  beantwortete Nummer übernommen (auch vor 71037: der neue Layer steht sofort); diese Nummer teilen alle, die er
  bewegt hat, und nur sie hält die Helfer des eigenen Layers draußen. Die Nummer bleibt über `/reload`
  (`AmisiaDB.layerOwn`), nie über ein Einloggen.
- **Das Phasen-Zeichen des Spiels:** 3 s nach dem Beitritt ohne Wechsel entscheidet `UnitPhaseReason` des Helfers
  (nur, wenn die Gruppe ihn in der eigenen Zone zeigt): "anderer Layer" = das Spiel hat abgelehnt (sofort verlassen,
  die Stunde gesperrt); kein Zeichen bei eigenen Nummern = er steht bei uns (sofort verlassen, seine Nummer
  übernommen, außer die eigene stammt schon von einem Helfer; die abgegebene zählt weiter als eigene, 10 Minuten
  nicht gefragt). Ohne Antwort des Spiels: kein Wechsel 15 s nach dem Beitritt = "nicht gewechselt".
- **Das Stunden-Limit:** das Spiel bewegt einen Charakter 10-mal je Stunde in die Gruppe eines Helfers; eine Stunde
  beginnt mit dem ersten Wechsel nach dem Ende der vorigen. `AmisiaDB.layerCap` zählt je Charakter nach der Uhr (über
  `/reload` und Einloggen); voll: keine Frage, der Knopf "Warten m:ss"; eine Ablehnung sperrt bis der erste der
  letzten 10 Wechsel eine Stunde alt ist, mit weniger bekannten 15 Minuten; ein Wechsel trotz Sperre beginnt neu.
- **Keine Frage im Kampf, 6 s danach, tot oder im Flug** (nur Forever, keine Einstellung: eine abschaltbare Regel
  gegen Missbrauch hält niemanden auf); ein Kampfbeginn beendet die Suche. "Helfen im Kampf pausieren" ist Vorgabe an,
  mit 2 s Ruhe.
- **Abläufe:** keine Helfen-Sperre und kein "an, solange du fragst" mehr (dort entfernt nach Beschwerden); die Gruppe
  eines Helfers, der geantwortet hat, wird immer `layer.leaveSeconds` nach dem Beitritt verlassen (Einstellung
  "Gruppe nach dem Wechsel verlassen" entfällt); die Suche endet nach 8 s ohne Einladung; gefragt ohne Antwort ruht
  ein Name 15 Minuten; die Frage ohne Layer geht nach 1 und 4 s; ein Helfer mit unbekanntem Layer lädt die
  geflüsterte Wiederholung einer Frage ohne Layer nicht blind ein (die erste Frage ohne Layer wie dort schon);
  "Nur neue Layer" entfällt. Im Kampf, tot, im Flug oder mit verbrauchter Stunde nimmt Amisia keine Einladung von
  selbst an, und ein Kampfbeginn beendet auch die Chat-Frage; folgt dem Urteil "abgelehnt" binnen 5 s doch der
  Wechsel, zählt er, und die Sperre wird zurückgenommen; die Nummer des Helfers gilt nur, wenn er die Gruppe führt.
- **Format:** die Bitte trägt `r2` zwischen den Layern und der Position; jedes `r<n>` wird gelesen und nicht als Grund
  zum Einladen oder Ablehnen genommen (bis 2.104 verwarf Amisia solche Bitten ganz).
- **Fenster:** das Ereignisfeld (`SW.Event`), die Knopftexte für die Sperren, eine Tastenbelegung "Layer wechseln"
  (Amisia/Bindings.xml).
**Grund:** Nutzer 2026-11-21 mit dem eingefügten Quelltext der neuesten Version jenes Addons: "schau dir die neuste
version von <ihm> an und verbessere unsere"; zur Spec mit fünf Vorschlägen: "Passt, bauen". Seit Build 71037 gab
Amisias Erkennung (2 von 5 Kreaturen) Zufall, und Helfer des eigenen Layers luden umsonst ein.
**Folge:** Zwei neue `AmisiaDB`-Schlüssel (`layerCap`, `layerOwn`), `layerHelp` nur noch `off`; zwei Einstellungen
weniger, eine Vorgabe anders; eine neue Datei Amisia/Bindings.xml (vom Client von selbst geladen, auf den anderen
Clients tut die Taste nichts). Wer zehnmal in einer Stunde wechselt, wartet; im Kampf geht keine Frage.
**Durchgesetzt durch:** tests/test_layer_private.lua (Nummer, Wort des Helfers, Phasen-Zeichen, Stunde, Kampf,
`/reload`, `r2`, kein blindes Einladen, Ereignisfeld, Taste), tests/test_layer_help.lua (keine Sperre, altes
`forced`), tests/test_layer_change.lua (Verlassen nach 4 s ohne Einstellung), tests/test_layer_foreign.lua
(`r2`, Runden 1 und 4 s, Wort des Helfers beim Wechsel).

## D-160 CurseForge bekommt den Changelog in Kurzform

**Datum:** 2026-11-22
**Entscheidung:** Ändert D-58 und D-60 für CurseForge. `tools/curseforge.py` schickt nicht mehr den ganzen Abschnitt
der Version, sondern `# Amisia`, die Überschrift `## [vX.Y.Z](...) (Datum)`, die Zeile `[Full Changelog]`
`[Previous Releases]` und je Notiz eine Zeile: die Zusammenfassung ohne `type(scope):`, ohne F-/D-Nummern, mit großem
Anfangsbuchstaben; die eingerückten Absätze bleiben weg. `CHANGELOG.md` und das GitHub-Release behalten alles, die
Notizen werden weiter wie in D-60 geschrieben. `python3 tools/curseforge.py notes [X.Y.Z]` zeigt die Kurzform,
`upload --dry-run` auch.
**Grund:** Nutzer 2026-11-22 mit einem Bildschirmfoto des Änderungsprotokolls eines anderen Addons auf CurseForge (nur
Name, Version mit Datum, die zwei Links und kurze Punkte): "können wir die änderungsprotokoll ... übersichtlicher und
kürzer und genauer machen so wie im bild", "für curseforge".
**Folge:** Die Zusammenfassung einer Notiz muss allein verständlich sein, denn auf CurseForge steht nur sie. Schon
hochgeladene Versionen behalten ihren langen Text.
**Durchgesetzt durch:** `tools/tests/test_curseforge.py::test_curseforge_gets_the_short_notes`,
`tools/tests/test_curseforge.py::test_upload_sends_the_zip_with_the_versions_and_the_changelog`.

## D-161 Eigene Gewichte: je Punkt, linear ohne Modell; Vorlagen aus WoWSims getrennt von Amisias Gewichten

**Datum:** 2026-11-22
**Entscheidung:** Die Gewichtung (`bis.kind`) hat einen vierten Wert "Eigene" (F-230, Spec
`docs/specs/2026-11-22-eigene-gewichte.md`). Regeln:
- **Je Punkt, je Spezialisierung, für den Account.** `AmisiaDB.weights[class][specKey] = { pick, sets }`, höchstens 20
  Sätze, Namen ohne Farbcodes und Steuerzeichen, höchstens 32 Zeichen, Werte -10 bis 100 je Punkt, so wie der Wert auf
  dem Item steht (`Gear.OWN_KEYS`). Jeder Charakter der Klasse sieht dieselben Sätze; ein Satz gilt für jede Stufe
  gleich (keine Gewichte je Stufe). `Gear.PointWeights` rechnet ihn auf Amisias Gewichte je Prozent der Stufe um
  (`ratings` aus `GearWeights.lua`); Treffer- und Kritwertung zählen auf der Seite der Spezialisierung (Zauberer und
  Heiler: Zauber, sonst Waffen), damit ein Punkt einmal zählt und die passende Trefferkappe greift; Tempo und
  Waffenkunde stehen immer (leer ist 0). `tools/build_bis.py` `point_weights` rechnet gleich.
- **Linear, ohne Modell.** Mit "Eigene" zählt nur die Summe Wert mal Gewicht; das Upgrade-Modell (D-54) rechnet
  nicht (`ownOf` gibt nichts), die Prozente sind der Zuwachs gegen das angelegte Teil des Platzes, der Tooltip sagt
  "nach deinen Gewichten". Die Trefferkappe gilt weiter (6 %, wie Speedrun).
- **Ohne Satz Speedrun.** Hat die Spezialisierung keinen gewählten Satz, rechnet "Eigene" wie "Speedrun"; die
  Umschalter überspringen "Eigene" dann. Wird der gewählte Satz gelöscht, fällt die eigene Gewichtung auf "Speedrun"
  zurück, eine Chatzeile sagt es.
- **Eingefügter Text ist unvertraut (D-26):** höchstens 4000 Zeichen gelesen, höchstens 40 Werte, Zahlen nur als
  Ziffern mit höchstens einem Dezimalzeichen (Komma oder Punkt), nichts wird ausgeführt. Gelesen werden die Liste
  `Name=Zahl` (Namen deutsch oder englisch, unabhängig von der Spielsprache) und die Gewichte-Zeile in Klammern, die
  Simulationen und Guides zum Kopieren anbieten; das andere Addon, von dem dieses Format stammt, wird nicht genannt
  (D-05), die kopierte Zeile beginnt mit `( Amisia: v1: ...`. Kein Senden: geteilt wird per Kopieren und Einfügen.
- **Vorlagen aus WoWSims (D-04 Nachtrag):** `tools/wowsims_weights.py` (`python3 tools/build.py wowsims`, von Hand vor
  einem Release, nicht im automatischen Lauf) lädt über die GitHub-API `ui/specs/*/*/presets.ts`, die gemeinsamen
  `*_ep.ts` einer Klasse und `LICENSE` von `wowsims/forever` nach `~/addons/_cache/wowsims`, eine Anfrage nach der
  anderen, und liest die Aufrufe `makePresetEpWeights` als Text; die Zuordnung der Spezialisierungen und die
  deutschen Namen stehen von Hand im Werkzeug. `build.py data` liest nur den Cache und schreibt `SIM` in
  `GearWeights.lua`; ohne Cache keine Vorlagen.
- **Getrennt von Amisias Zahlen.** Der Satz der Spec F-225 "keine Zahlen aus fremden Simulationen" gilt für Amisias
  eigene Gewichte (Speedrun, Hardcore, Raid) weiter; die Vorlagen stehen getrennt (`SIM`) und heißen "<Name> (Sim)".
  Keine Vorlagen von Wowhead (robots.txt sperrt KI-Agenten, D-03) oder Icy Veins (Abruf abgewiesen); Zahlen von dort
  tippt oder fügt der Spieler selbst ein.

**Grund:** Nutzer 2026-11-22 mit einem Bild des Ausrüstungsplaners: "können wir bei amisia die gewichtung der stats
selbst verändern und danach werden einem die items vorgeschlagen und paar vorgefertigte set von icy veins shadow
forever wowhead und discord shadow server". Auf den Entwurf der Spec: "Passt, bauen" (alle sechs Fragen wie
vorgeschlagen).

**Folge:** Neuer gespeicherter Schlüssel `weights`; ein vierter Wert der Einstellung, kein neuer Abschnitt (der
Editor ist das Fenster "Gewichte" am Planer). Erster Bau 2026-11-22 (WoWSims 3289d8314f): 26 Vorlagen für 12 der 18
Spezialisierungen der Simulation; Magier, Hexenmeister, Heilig- und Schutz-Paladin, Wiederherstellungs-Schamane und
-Druide haben dort noch keine Gewichte.

**Durchgesetzt durch:** `tests/test_own_weights.lua` (beide Einfüge-Formen, Grenzen, Namen, Kopieren und Einfügen,
Punkt und Prozent, "Eigene" ohne Modell mit Trefferkappe, Rückfall auf Speedrun, Vorlagen, Prüfung der Daten, die
Umschalter, das Fenster), `tools/tests/test_score_parity.py::test_an_own_set_scores_alike`,
`tools/tests/test_wowsims_weights.py` (Parser gegen einen Ausschnitt von `presets.ts`, Zuordnung, Download ohne Netz),
`tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites` (WoWSims nur über
`tools/wowsims_weights.py`, kein Icy Veins), `tools/tests/test_contracts.py::test_every_generated_file_names_its_generator_and_sources`
(WoWSims im Kopf nur mit MIT und `LICENSES/WoWSims-MIT.txt`).

**Nachtrag 2026-11-27 (F-239, D-173):** Der WoWSims-Download liefert jetzt auch die Ausrüstungs-Sets (`SETS` in
`GearWeights.lua`, die "Bekannten Sets" der Planer-Vorlagen), nicht nur die Gewichte-Vorlagen; MIT wie dort.

**Nachtrag 2026-12-21 (F-346, D-252):** Auch die Item-Datenbank `assets/database/db.json` gehört zum Download; ihre
Item-Quellen füllen in `GearData.lua` die Items, die keine andere Quelle erklärt. Regeln in D-252.

## D-162 Berufe der Gilde: Zählung wie "Hergestellt von", Rezept-Wunsch privat, Rückwärtsindex erst bei Bedarf

**Datum:** 2026-11-23
**Entscheidung:** Für die Berufe der Gilde (F-233, Spec `docs/specs/2026-11-23-gilde-berufe-uebersicht.md`) gilt:
- **Gezählt wie "Hergestellt von".** Ein Mitglied zählt je Charakter (eigene Twinks dieser Gilde mit, wie im
  Rezept-Austausch); ein gehörter Hersteller nur, solange der Roster ihn nennt (kann der Roster nicht gelesen
  werden, alle). "Rezepte in der Gilde", der Filter "Gilde: Kann jemand / Kann niemand" und die Glocke nehmen
  dieselben Hersteller wie `Cr.ForSpell` (`Cr.Has` lässt seitdem einen Hersteller aus, der die Gilde verlassen hat).
  Ein Beruf aus der Gildennotiz zählt bei Mitgliedern und Rängen, nie bei Rezepten, und nur, wo der Austausch für
  diesen Charakter den Beruf nicht hat. Der Höchstrang ist der höchste Lernrang der Berufsdaten (`Pr.TopRank`).
- **Der Rezept-Wunsch ist privat.** `AmisiaDB.prof.watch` je Account, höchstens 50, wird nie gesendet; keine neue
  Nachricht. Abgeglichen wird gegen den Zustand, nicht gegen ein Ereignis: bei `CRAFTERS_CHANGED` (eine Sekunde
  später) und bei jedem Zeichnen der Seite Berufe, aber nur, wenn die Berufsdaten ohnehin gebaut sind (D-28); was
  dazwischen ankam, findet der nächste Abgleich. Der erste Hersteller in der Reihenfolge von "Hergestellt von", der
  kein eigener Charakter ist, wird der Treffer; die Chatzeile (`prof.watchChat`) höchstens einmal je Rezept und Name
  und höchstens 10 je Stunde, der Treffer bleibt gespeichert, bis man den Wunsch herausnimmt. Kennt ein eigener
  Charakter das Rezept, fällt der Wunsch still heraus; ein Spell, den die Daten nicht (mehr) haben, ebenso.
- **Der Rückwärtsindex Material -> Rezepte** entsteht beim ersten Gebrauch aus den Reagenzien der Berufsdaten (`G`)
  und lebt mit ihnen; kein Datenbau, keine neue Tabelle. Reagenzien, die nur der Client kennt, stehen nicht darin.
  Die Tooltip-Zeile auf Materialien (`prof.reagentTooltip`, aus) baut die Daten nur außerhalb des Kampfes.

**Grund:** Spec F-233, vom Nutzer am 2026-11-23 freigegeben ("Passt, alle drei": Tooltip-Zeile aus, Filter als
Dropdown, Material-Suche als Schalter, Glocke nur bei "kann niemand"). Ein gesonderter Ereignistyp "neuer Hersteller"
wäre nötig gewesen, um Listen zu sehen, die ankamen, während die Daten nicht gebaut waren; der Abgleich gegen den
gespeicherten Wunsch (Treffer leer) findet sie ohne zweiten Weg.

**Folge:** Neuer gespeicherter Schlüssel `prof.watch`, neuer Einstellungsabschnitt `prof` ("Berufe"), Fensterstand
`settings.professions.guildFilter` (Schritt 8 von `Core/Migrate.lua`: der alte Chip `guild = true` wird "has") und
`settings.professions.find`/`matSearch`. Das Glockensymbol ist Amisias eigenes (`tools/make_ui_icons.py`,
`prof_bell`); ein neues Bild braucht einen Neustart des Clients.

**Durchgesetzt durch:** `tests/test_guild_professions.lua` (Zählung je Beruf mit Notizen und ausgetretenem Hersteller,
Kacheln und ihr Klick, Filter has/none, Rückwärtsindex und "Aus Material" mit Text und Link, Tooltip-Zeile, Glocke,
Treffer einmal, 10 je Stunde, eigener Charakter still, Deckel 50, Prüfung beim Laden, Migration),
`tests/test_professions_filters.lua`, `tests/test_crafters_page.lua`.

## D-163 Berufs-Abklingzeiten: Restzeit aus dem Spiel, als Sekunden gesendet, eigener Bericht zuerst

**Datum:** 2026-11-23
**Entscheidung:** Für die Berufs-Abklingzeiten (F-232, Spec `docs/specs/2026-11-23-berufs-abklingzeiten.md`) gilt:
- **Welche Rezepte, sagt der Datenbau; wie lange noch, das Spiel.** `ProfessionData` `CD` trägt je Rezept
  `"<Kategorie>:<Stunden>"` (`SpellCategories.Category`, `max(RecoveryTime, CategoryRecoveryTime)` von
  `SpellCooldowns`; ohne die Tabelle `tools/prof_cooldowns.json` in derselben Form). Dieselbe Liste steht ein
  zweites Mal außerhalb der Lazy-Tabelle (`ns.PROF_COOLDOWNS`), damit Login, Nachricht und Prüfung beim Laden die
  Berufsdaten nicht bauen (D-28). Angezeigt und gesendet wird ab 20 Stunden (seit F-248 angezeigt ab einer Stunde, D-180); Rezepte einer Kategorie (310: alle
  Transmutationen) sind eine Zeile, die das zuletzt hergestellte Rezept nennt (sonst das erste bekannte). Die
  Restzeit liest Amisia beim Login, beim Öffnen des Berufsfensters und nach dem Herstellen (`C_Spell.GetSpellCooldown`,
  dann `GetSpellCooldown`, bei offenem Fenster `C_TradeSkillUI.GetRecipeCooldown`); antwortet nichts, bleibt der
  letzte Stand, nach dem Herstellen gelten die Stunden der Daten. Gespeichert wird ein Zeitpunkt "bereit ab".
- **Gesendet werden Sekunden, nie Uhrzeiten** (`PC`): der Empfänger rechnet mit seiner Uhr. Mitgesendet werden die
  eigenen Charaktere dieser Gilde wie bei `AC` (D-135); wer das nicht will, schaltet `prof.cdShare` aus. Der Weg
  wie beim Rezept-Austausch (F-035): nie in der Sperre oder im Schlachtfeld, aus einer Instanz 5-15 s danach.
- **Vertrauen wie `AC`:** nur GUILD, nur Mitglieder; ein Name außerhalb des Rosters fällt allein heraus, ein Feld
  außerhalb seiner Grenzen (Spell nicht in `CD` oder unter 20 Stunden, 0-400000 s, 4 Zeilen je Charakter, eine Zeile
  zweimal, 10 Charaktere) verwirft die ganze Nachricht; der eigene Bericht eines Charakters gilt vor dem eines
  anderen Absenders, nur eine Zeile, die laut dem anderen später endet, ersetzt die seine (eine Abklingzeit rückt nur
  durch Herstellen nach hinten; Review 2026-11-24); eigene Charaktere nimmt Amisia nie aus einer Nachricht. Höchstens
  300 gehörte Namen, 7 Tage.
- **Verlernt (Review 2026-11-24):** die Lesung eines Berufsfensters zählt nur, solange das Zauberbuch den Beruf noch
  nennt; ein abgelegter Beruf verliert seine Zeilen beim nächsten Lesen.

**Grund:** Spec F-232, vom Nutzer am 2026-11-23 freigegeben ("Passt, alle drei": ab 20 Stunden, Teilen an, Twinks
derselben Gilde mit, Reiter auf Berufe). Uhren der Spieler gehen verschieden; eine Restzeit ist von ihnen unabhängig.
Die Länge allein aus den Tabellen würde Talente und Abweichungen des Servers übersehen.

**Folge:** Neue Nachrichtenart `PC`, neue gespeicherte Schlüssel `prof.cd` und `prof.cdHeard`, drei Einstellungen im
Abschnitt `prof`; `CD` ist kein Satz mehr (`[spell] = 1`), die Route fragt weiter nur "hat eine Abklingzeit".

**Durchgesetzt durch:** `tests/test_prof_cooldowns.lua` (Lesen -> Zeitpunkt, Kategorie als eine Zeile, 20 Stunden,
verlernt, Login-Zeile, `PC` mit allen Grenzen, Roster, eigener Bericht zuerst, Abstand, Instanz, Prüfung beim Laden,
Tooltip), `tests/test_prof_cooldowns_page.lua`, `tools/tests/test_build_professions.py`.

## D-164 Gildenaufträge: der Client des Auftraggebers ist die Quelle, der erste Hersteller gewinnt

**Datum:** 2026-11-23
**Entscheidung:** Für die Gildenaufträge (F-231, Spec `docs/specs/2026-11-23-gildenauftraege.md`; dort als D-162
vorgemerkt, die Nummer war schon vergeben) gilt:
- **Eine Quelle je Auftrag:** der Client des Auftraggebers hält seine Aufträge (`AmisiaDB.orders.own`, höchstens 5
  offen) und sagt jeden Stand der Gilde (`OA`, neue Revision). Ein Hersteller schickt seinen Schritt nur dem
  Auftraggeber (`OT` geflüstert: annehmen, abgeben, fertig); dessen Client nimmt die erste Annahme eines offenen
  Auftrags, der Hersteller ist der Absender. Darum geht ein Schritt nur, solange das Roster den Auftraggeber online
  nennt (der Knopf ist sonst grau); schließen und zurückziehen kann der Auftraggeber allein.
- **Vertrauen:** nur GUILD und WHISPER, nur Mitglieder nach dem Roster; der Auftraggeber ist der Absender des
  Servers, ein `OA` ändert nur dessen Aufträge, ein `OT` nur einen eigenen Auftrag des Empfängers. Ob der Hersteller
  das Rezept wirklich kann, prüft niemand (es geht kein Gold). Ein Feld außerhalb seiner Grenzen (Anzahl 1-20,
  Material B/H/A, Zustand mit oder ohne Hersteller, Notiz 60 Bytes ohne Balken und Steuerzeichen, Alter, Revision)
  verwirft die ganze Nachricht. Deckel: 5 offene je Auftraggeber, 100 gehörte (die ältesten fallen); ohne Änderung
  schließt ein eigener Auftrag nach 14 Tagen, ein gehörter fällt nach 14 Tagen ohne neues `OA`.
- **Die Berufsdaten werden für keine Nachricht gebaut (D-28):** ob ein Rezept in den Daten steht, prüft Amisia beim
  Empfang nur, wenn sie schon gebaut sind, sonst beim Öffnen des Reiters (`GO.Check`). Dafür trägt `OA` hinten
  freiwillig die Item-Nummer (für die Chatzeile ohne Daten); ob eigene Charaktere das Rezept können, kommt aus deren
  Berufsfenster (`prof.chars`).
- **Je Charakter:** `AmisiaDB` gilt für den Account; jeder eigene Auftrag nennt seinen Charakter (`owner`), und
  nur der eingeloggte Charakter sieht, sendet und bearbeitet seine Aufträge (ein Twink in einer anderen Gilde sagt
  dort nie die Aufträge des Hauptcharakters). Review 2026-11-24.
- **Geschlossene Aufträge** (`X`, je Charakter die neuesten 5) bleiben 3 Tage beim Auftraggeber und gehen mit der Antwort auf `OQ` und nach dem
  Login noch einmal hinaus, damit ein Hersteller, der beim "Erhalten" offline war, es erfährt. Ein abgelehnter
  Schritt (`OT`) bekommt nur den Stand dieses einen Auftrags zurück, höchstens alle 30 s je Hersteller und Auftrag.
  Der Empfänger hält `OA` je Auftrag und Revision auseinander (Abstand 2 s), damit ein neuerer Stand nie hinter
  einem älteren hängen bleibt.
- **Wege wie der Rezept-Austausch (D-12):** nichts in der Sperre oder im Schlachtfeld; in einer Instanz wartet es
  bis 5-15 s nach dem Verlassen; Kampf hält nichts auf. Die Zeile im Gildenchat geht nur vom eigenen Klick aus
  (`ns.Say` kennt dafür jetzt "GUILD").

**Grund:** Spec F-231, vom Nutzer am 2026-11-23 freigegeben ("Passt, alle drei": Annahme nur mit dem Auftraggeber
online, Chatzeile nur für Hersteller, Gildenchat als Schalter aus, 14 Tage, Abschnitt im Reiter Gilde). Ein Stand an
einer Stelle vermeidet Streit über zwei Annahmen ohne Server.

**Folge:** Drei neue Nachrichtenarten `OA`, `OT`, `OQ`, ein neuer gespeicherter Schlüssel `orders`, ein neuer
Einstellungsabschnitt `orders` (Reiter Gilde), ein Reiter "Aufträge" auf der Seite Berufe, `/amisia auftraege`.

**Durchgesetzt durch:** `tests/test_guild_orders.lua` (Grenzen beider Seiten, Vertrauen, erster gewinnt, Deckel,
14 Tage, Chatzeile 6 je Stunde, offline, `OQ`, Instanz, Sperre, Prüfung beim Laden),
`tests/test_guild_orders_flow.lua` (der Ablauf zwischen fünf Clients), `tests/test_guild_orders_page.lua`,
`tools/tests/test_contracts.py`.

## D-165 Der Schalter "Sync" hält nur den Raid-Abgleich an

**Datum:** 2026-11-24
**Entscheidung:** `sync.enabled` ("Raid-Stand mit anderen Amisia-Clients abgleichen") hält nur den Raid-Abgleich
von `Raid/Sync.lua` an: Vergaben, Plus-Eins, Ersatzbank und Bosskills des laufenden Raids, mit Hüterwahl,
Ständen und Wünschen. `ns.CommReady()` heißt jetzt nur "die Nachrichtenschicht geht" (wie `ns.CommAvailable()`);
`ns.RaidSyncReady()` ist `CommReady` und `sync.enabled`. Jede andere Funktion fragt `CommReady` und ihren eigenen
Schalter: Anmeldungen (`Raid/Signup.lua`), "Gilde fragen" des Layers (`Gear/LayerChange.lua`), Bedarf und Zusagen
der Gildenbank (`Raid/BankNeeds.lua`), Raid-IDs und Raid-Check (`Raid/RaidIDs.lua`, `Raid/RaidCheck.lua`),
Bedarf (`need.share`), Loot-Prio (`prio.share`), Punkte (`points.share`), Lootregeln. Die Gildenaustausche, die
während eines abgeglichenen Raids schweigen (Sammlung `Collect/CollectSync.lua`, Drops `Collect/DropSync.lua`,
Hersteller `Gear/Crafters.lua`), fragen `RaidSyncReady`: ist der Raid-Abgleich aus, belegt er keine Bandbreite,
und sie dürfen reden. Der Selbsttest nennt bei "Abgleich an" `RaidSyncReady`.
**Grund:** Prüfung aller Schalter am 2026-11-24: aus schaltete der Schalter still Dutzende Funktionen ab, die
weder sein Name noch sein Tipp nennen. Entscheidung des Nutzers ("Fehler beheben"): der Schalter tut, was sein
Tipp sagt.
**Folge:** Eine neue Nachricht, die zum Raid-Stand gehört, fragt `ns.RaidSyncReady()`; jede andere
`ns.CommReady()` und einen eigenen Schalter. Der Tipp des Schalters sagt, dass die übrigen Teile eigene
Schalter haben.
**Durchgesetzt durch:** `tests/test_comm.lua`, `tests/test_signup_comm.lua`, tests/test_layer_change.lua,
`tests/test_bank_needs.lua` (Sync aus, die Nachricht geht), `tests/test_sync_raid.lua`, `tests/test_sync_ops.lua`
(Sync aus, kein Raid-Abgleich), `tests/test_drop_sync.lua`.

## D-166 Einstellungen in der Reihenfolge des Hauptfensters, Abschnitte dort, wo man sie sucht

**Datum:** 2026-11-24
**Entscheidung:** Ändert F-200 (Reiter A bis Z) und ergänzt D-49 und D-123. Die Reiter unter "Einstellungen" stehen
in der Reihenfolge der Reiter oben im Hauptfenster (`ns.PANEL_GROUPS`): Ausrüstung, Dungeons & Raids, Berufe, Talente,
Raid, Gilde, "Allgemein" (der Reiter Amisia) zuletzt. Ganze Abschnitte ziehen in den Reiter, in dem man sie sucht
(nur `group` und `order`; kein Schlüssel ändert sich, kein Schritt in `Core/Migrate.lua`, denn der gespeicherte Pfad
ist der Schlüssel der Einstellung, nicht ihr Abschnitt, D-123):
- Gildenaufträge (`orders`) nach Berufe, neben Hersteller der Gilde und Berufe;
- Werkzeuge (`tools`) nach Gilde, wo die Seite Werkzeuge steht;
- die Gruppeneinladungen (`invites`) als "Einladungen und Online-Meldung" nach Gilde;
- Gilden-Warteschlange (`bgqueue`) und Duelle (`duels`) zusammen am Ende von Gilde (der PvP-Teil);
- Drop-Daten (`drops`) und Quellen-Sammler (`collect`) als Block des Sammelns nach Allgemein (beide gehören dem
  Kern und hingen ohne das Modul Dungeons & Raids in dessen Reiter); ihre Seiten behalten den Knopf.
Der Abschnitt Layer zerfällt in "Layer: Helfen" (`layer`: Antworten, Einladen, Fragen, Verlassen, Grenzen) und
"Layer: Anzeige" (`layerview`: Chip und Leiste). `ui.talentScale` steht im neuen Abschnitt "Talente" (`talents`,
Reiter Talente, Seite Talente), den das Modul Talente selbst registriert; ohne das Modul fehlt er ganz. Neue
Zahnrad-Verweise (`pages`): Ausrüstung und Wünsche auch auf dem Ausrüstungsplaner, Raid-Anmeldung auch auf der Übersicht
(ihre Karte), Drop-Daten auch auf Werkzeuge. In langen Abschnitten steht der Hauptschalter zuerst, seine Unterschalter
gleich danach, dann das Aussehen, Knöpfe zuletzt (Ausrüstung und Wünsche: Gewichtung, Wertung, Tooltip, Drop-Hinweis,
Planer; Item-Anzeige: Verschieben und Position vor "Anzeige ausprobieren" ans Ende). Die schwebenden Fenster haben den
Link "Einstellungen" zu ihrem Abschnitt (`W.SettingsLink`, wie "Questgegenstände aufräumen" seit D-123): Layer,
Gilden-Warteschlange, Würfeln (auch `/amisia wuerfeln` ohne Wort), Raid-Notiz, Lauf-Zeiten; die Dungeon-Leiste
öffnet ihren Abschnitt mit Rechtsklick auf den Namen; die Item-Anzeige bekommt keinen (ihr einziger Rahmen ist das
Verschieben, das aus den Einstellungen kommt). Die Suche im Hauptfenster zeigt einen Treffer einer Einstellung als
"Einstellung · Abschnitt" (die Einstellung vorn: eine schmale Zeile kürzt den Abschnitt, nicht den Schalter).
Die Nummern (`order`, über alle Abschnitte eindeutig): Raid 10-31, Ausrüstung 45-46, Dungeons & Raids 47-54,
Berufe 55-57, Talente 58-59, Gilde 60-69, Allgemein 85-95 (Tabelle in ARCHITECTURE.md, "Settings registry").
**Grund:** Nutzer 2026-11-24: Schalter sollen "besser zu finden" sein; er wählte dieses Paket aus einer Prüfung aller
Schalter. A bis Z passte nicht zu den Reitern oben im Fenster, Abschnitte standen in Reitern, die man nicht öffnet
(Gildenaufträge unter Gilde, Werkzeuge unter Allgemein, Drop-Daten unter einem abschaltbaren Modul), und Seiten mit
eigenen Schaltern hatten kein Zahnrad (Talente, Ausrüstungsplaner).
**Folge:** Ein neuer Abschnitt nimmt eine freie Nummer im Bereich seines Reiters; ein Fenster mit eigenen Schaltern
bekommt `W.SettingsLink`. Annahmen (nicht gefragt): Werkzeuge vor dem PvP-Teil in Gilde, Allgemein: Sync, Module,
Item-Anzeige, Oberfläche, dann das Sammeln; die Laufzeit-Verknüpfung unter "Alle Zeiten" statt daneben (zu schmal).
**Durchgesetzt durch:** `tests/test_settings_pages.lua` (Reihenfolge, Zahnrad auf Talente, Planer, Werkzeuge,
Übersicht), `tests/test_settings_sections.lua` (Nummern eindeutig), `tests/test_talent_window.lua`,
`tests/test_group_accept.lua`, `tests/test_search.lua`, `tools/tests/test_contracts.py` (Abschnitte in
ARCHITECTURE.md).

Nachtrag 2026-12-05 (Nutzer mit Bild: "Symbole adden, Fenster verbessern und etwas kleiner"): Das Fenster "Gilden-Warteschlange" (`AmisiaGuildQueue`) zeigt seinen Weg in die Einstellungen als Zahnrad (`questlog-icon-setting`, wie im Kopf des Hauptfensters, D-67) in der Titelleiste links vom "-", nicht als Zeile "Einstellungen" unter den Zeilen: das spart eine Zeile Höhe. Der Tooltip nennt den Abschnitt wie der Link. Andere schwebende Fenster behalten den Link.

## D-167 Jede Funktion für Spieler hat einen Klickweg; Befehle sind Abkürzungen

**Datum:** 2026-11-24
**Entscheidung:** Ergänzt D-45, D-49, D-67 und D-166 (F-234). Was ein normaler Spieler tun kann, erreicht er mit der
Maus: über eine Seite, eine Karte der Übersicht, eine Zeile der Seitenleiste, das Minimap-Menü, einen Link in einem
Fenster oder einen Knopf in den Einstellungen. `/amisia`-Befehle bleiben als Abkürzung, sind aber nie der einzige Weg.
Eine Chat- oder Seitenzeile nennt den Klickweg ("Seite Berufe > Aufträge", "Einstellungen, Würfel-Fenster") statt
des Befehls; nur die Hilfe eines Befehls selbst und Werkzeuge ohne Seite (Scans, Leistung, Selbsttest) nennen ihn.
Gebaut: "Noch zu übergeben" über den Link "%d zu übergeben" im Kopf der Seite Vergaben und auf ihrer Karte; das
Fenster "Gilden-Warteschlange" als Zeile am Ende des Reiters Gilde und im Minimap-Menü (in einer Gilde, Tooltip mit
der Zahl der Wartenden); die Karte "Mein Raid-Check" für Raider ohne die Seite Raid-Check (in einer Raidgruppe oder
mit Anmeldung für heute; Tooltip und "Im Chat zeigen" mit der ganzen Zeile und den eigenen Raid-IDs); "Dungeon-Leiste
zeigen" im Minimap-Menü und "Leiste zeigen" im Kopf eines Dungeons, solange die Leiste in einem Dungeon geschlossen
ist; Pull- und Pause-Timer im Minimap-Menü als Leiter oder Assistent; "Probe-Runde zeigen" (Würfel-Fenster) und
"Gemerkte Namen vergessen" (Soft-Reserves, mit Rückfrage) als Knöpfe der Einstellungen; ein Item der Suche öffnet ein
Menü ("Als Ziel auf der Karte" mit dem Modul Dungeons & Raids, "Auf die Wunschliste" mit dem Modul Ausrüstung, "Link
in den Chat"; Shift-Klick wie bisher der Link); "Notiz ..." im Menü einer Zeile der Wunschliste; die Karte
"Schriftrollen" unter Berufe > Weiteres für jede Klasse (die Seitenleiste zeigt die Seite weiter nur Magiern und nach
dem ersten Öffnen: entziffern können nur Magier, finden und weitergeben jeder); "Lauf abbrechen" im Fenster
"Lauf-Zeiten", solange die Uhr läuft (mit Rückfrage).
**Grund:** Nutzer 2026-11-24: "will nicht für alles einen Befehl eingeben, will alles einfach und schnell finden".
Eine Prüfung aller Befehle fand zehn Funktionen, die nur ein Befehl erreichte oder zurückholte.
**Folge:** Eine neue Funktion bekommt mit ihrem Befehl einen Klickweg; ein Befehl ohne ihn braucht einen Grund
(Werkzeug, Fehlersuche). Der Kern ruft die Module nur über geprüfte Felder (`ns.DungeonBar`, `ns.MapSetTarget`,
`ns.WishAdd`). Nicht umgesetzt: ein Befehl aus den Suchtreffern läuft nicht direkt (viele schalten etwas um oder
brauchen ein Wort), er kommt weiter in die Chatzeile.
Nachtrag 2026-11-24: D-167 gilt auch für die Befehle der Offiziere; ihre Klickwege prüfen dieselben Rechte wie der Befehl
(Offiziersansicht, die Einrichtung auch der Offiziersrang). Gebaut: "Erneut ansagen" im Roll-Fenster und im Kopf der Seite
Rolls, solange das Lootfenster etwas anzusagen hat (`/amisia ansage`); "Wurf eintragen" im Kopf der Seite Rolls, solange
eine Runde Würfe von Hand nimmt (ein Fenster mit einer Zeile wie `/amisia wurf`); "Roll-Runde starten" im Item-Menü der
Suche für jedes Item, auch außerhalb des Lootfensters (`/amisia roll <Link>`); der Schalter "Zählt für Punkte" auf der
Seite Punkte (`/amisia punkteraid`); "Probe" unter Einstellungen > Lootregeln (`/amisia regeln probe`, ohne Lootfenster
fragt ein Fenster nach dem Item); "Einrichtung starten" unter Einstellungen > Oberfläche, auch nach "Nicht mehr fragen"
(`/amisia einrichten`); "Prioliste löschen" unter Einstellungen > Loot-Prio und "Twinks löschen" auf der Seite Punkte,
Einfügen, beide mit Rückfrage (`/amisia prio löschen`, `twinks löschen`; eine Seite mit der Liste gibt es für keine
der beiden, die Twinks haben keinen Einstellungsabschnitt, sie kommen mit dem Punkteblock unter Einfügen); "Jetzt
abgleichen" hinter der Sync-Zeile der Seite Vergaben (`/amisia sync jetzt`). `/amisia ersatz` hatte seinen Klickweg
schon (Raid-Log > Ersatzbank: Eingabezeile und "Austragen" je Zeile). Chatzeilen, die auf diese Befehle zeigten, nennen
den Klickweg.
**Durchgesetzt durch:** `tests/test_click_paths.lua`, `tests/test_dungeon_bar.lua`, `tests/test_run_times.lua`,
`tests/test_sync_ui.lua`.

## D-168 Neuigkeiten nach einem Update: einmal, aus dem Release, abschaltbar

**Datum:** 2026-11-25
**Entscheidung:** F-236 (Spec `docs/specs/2026-11-25-was-ist-neu.md`). Nach einem Update zeigt ein kleines Fenster
"Neu in Amisia X.Y.Z" einmal die Neuerungen der Versionen seit der zuletzt gesehenen (`AmisiaDB.seenVersion`), 6 s nach
dem Betreten der Welt, nie im Kampf oder Bosskampf (es wartet). Eine erste Installation zeigt nichts und merkt sich die
Version; eine Installation ohne den Schlüssel (2.109.0 und älter) zeigt die Neuerungen der laufenden Version. Der Inhalt
entsteht beim Release: `tools/build_whatsnew.py` schreibt `Amisia/Data/WhatsNew.lua` aus `docs/FEATURES.md` (deutsche
Titel) und `CHANGELOG.md` (englische Zusammenfassungen der `feat`-Notizen; Scope `site` nicht), die letzten fünf
Versionen; `build.py release` schreibt sie nach dem Setzen der Version und vor dem Check (die Notizen unter
"Unreleased" zählen als die der neuen Version). Die Datei lädt auf allen Clients (keine camelot-Markierung, die einzige
Ausnahme unter `Data/*` des Kerns). Abschaltbar mit `ui.whatsNew`; jederzeit über "Neuigkeiten" auf der Seite "Über
und Befehle" (D-167) und `/amisia neu` (en `news`). Die Zeilen springen nicht auf Seiten.
**Grund:** Nutzer 2026-11-25: nach einem Update einmal unaufdringlich die wichtigsten Neuerungen zeigen, auf Deutsch,
ein englischer Client auf Englisch. Titel und Notizen gibt es schon für jedes Release (D-60, FEATURES.md); eine zweite
Liste von Hand würde veralten.
**Folge:** Eine neue Funktion braucht eine `feat`-Notiz mit ihrer F-Nummer (D-60), sonst fehlt sie im Fenster; ein
Titel in FEATURES.md ist zugleich der Text, den deutsche Spieler sehen. Wer FEATURES.md oder einen veröffentlichten
Abschnitt des Changelogs ändert, schreibt die Datei mit `python3 tools/build.py whatsnew` neu (der Check sagt es).
**Durchgesetzt durch:** `tools/tests/test_build_whatsnew.py`, `tests/test_whats_new.lua`,
`tools/tests/test_contracts.py::test_the_toc_loads_the_forever_parts_on_forever_only`.
**Nachtrag 2026-11-25 (Review):** Jede Zeile trägt ihren Teil: der Scope ihrer Notiz (der ersten `feat`-Notiz, sonst
der ersten Notiz, die das Feature nennt), über `build_whatsnew.WHERE` zu `all` (jeder Client: Raid-Teil, Oberfläche),
`forever` (die Forever-Dateien des Kerns: Berufe, Layer, Duelle, Sammeln, Daten) oder einem Modul (`gear`,
`dungeons`, `talents`); ohne bekannten Scope `forever`. `ns.WhatsNewItems` lässt weg, was der Client nicht lädt (TBC
und Era nur `all`, Forever ein Modul nur mit `ns.HasModule`); eine Version ohne Zeilen zeigt nichts und gilt als
gesehen. Die Notizen werden auch ohne Scope (`- feat: ...`) und mit D-Nummern in der Klammer am Ende gelesen;
`build_whatsnew.lint` (im Check) nennt eine `feat`-Notiz der kommenden oder laufenden Version, die nicht lesbar ist,
keine F-Nummer nennt oder einen Scope hat, den `WHERE` nicht kennt.

## D-169 Lauf-Fenster: keine Uhr durch Kleintiere, Beutewert, Ruf auf der Höchststufe, Rare selbst gelernt

**Datum:** 2026-11-25
**Entscheidung:** Vier Erweiterungen der Lauf-Zeiten (F-166, D-96) und des Lauf-Fensters (F-180, D-112), F-235:
- **Kleintiere:** `RT.Fight` startet keine Uhr, wenn das Ziel beim Kampfbeginn harmlos ist (`RT.Harmless`): ein
  Kleintier nach `UnitCreatureType`, verglichen mit dem Wort des Clients je Sprache (`GetLocale`; der Client hat keine
  Konstante dafür, `UnitCreatureType` antwortet in seiner Sprache), oder eine Kreatur der Stufe 1, solange die Figur
  über Stufe 5 ist (jedes Kleintier ist Stufe 1, kein Dungeon-Mob). Ein Spieler, kein Ziel oder eine geheime Antwort
  zählt als echter Kampf. Wechselt die Figur in diesem Kampf auf ein echtes Ziel (`PLAYER_TARGET_CHANGED`,
  `UnitAffectingCombat`), startet die Uhr dann; sonst der nächste Kampf. Neutrale Mobs zählen (sie kämpfen zurück).
- **Beutewert:** der dritte Wert heißt "Beute": geplündertes Gold (wie bisher) plus der Händlerpreis der geplünderten
  Gegenstände (`C_Item.GetItemInfo`, Verkaufspreis mal Anzahl) aus den eigenen Beutezeilen (`CHAT_MSG_LOOT` mit den
  Mustern `LOOT_ITEM_SELF` und `LOOT_ITEM_SELF_MULTIPLE` des Clients, gelesen mit `ns.BuildMatcher`); ein Gegenstand,
  den der Client noch nicht geladen hat, zählt bei `GET_ITEM_INFO_RECEIVED` (in die Uhr, in der er geplündert wurde).
  Zugesteckte Gegenstände (`LOOT_ITEM_PUSHED_SELF`: Questbelohnung, Kauf) und Beute anderer zählen nicht. Die Maus auf
  dem Wert trennt Gold und Gegenstände; die Einstellung "Verkaufswert der Beute mitzählen" (`runtimes.lootValue`, an)
  zeigt aus wieder "Gold" allein. Gespeichert als `live.v` und `run.v` (Kupfer).
- **Ruf:** die Gewinne der Rufzeilen (`CHAT_MSG_COMBAT_FACTION_CHANGE`, gelesen mit `FACTION_STANDING_INCREASED` und
  seinen Bonusformen; eine Dezimalzahl wird als Text gelesen) aller Fraktionen zusammen, `live.f` und `run.f`; ein
  Verlust zählt nie, eine Questbelohnung nicht (Fenster der Questbelohnung offen, oder 3 Sekunden vor oder nach
  `QUEST_TURNED_IN`: was davor zählte, wird zurückgenommen). Auf der Höchststufe oder mit abgeschalteter XP
  (`RG.Capped`) steht "Ruf" an der Stelle von "Mob-XP"; darunter nennt der Tooltip der Mob-XP den Ruf.
- **Rare selbst gelernt:** eine Kreatur, die der Client "rare" oder "rareelite" nennt (`UnitClassification`), als
  Ziel, unter der Maus oder als Namensplakette in einem Dungeon oder Raid gesehen, lebend oder tot, merkt sich Amisia
  für diesen Dungeon (der Dungeon, in dem die Figur steht, sonst der einzige der Karte, sonst der der laufenden Uhr):
  NPC-Nummer und Name des Clients, im Account unter `AmisiaDB.rares` (12 je Dungeon, 80 Dungeons, die ältesten
  gehen), nie gesendet. Kein Boss der Reihenfolge oder der Item-Daten, keiner, den die Daten schon kennen.
  `RT.Rares` hängt sie hinter die Rare der Daten (jede NPC einmal): im Lauf-Fenster unter "Rare", auf der Seite
  Dungeons in der Liste der Bosse (dort stehen jetzt alle Rare, auch ohne Beute, nach den Bossen).
- **Für alle Nutzer:** `build.py data` (`build_dungeons.py` mit `--wago`) nimmt die gelernten Rare aus den
  SavedVariables in `tools/rare_obs.json` (für immer, der erste Name bleibt) und hängt sie in `Data/DungeonData.lua`
  hinter die Rare von AllTheThings (englischer Name aus dem NPC-Scan, sonst der des Clients). Nur eigene Beobachtungen
  (D-153): der Schlüssel wird nie gesendet.
- Im Reiter "Zeiten" nennt der Tooltip eines Laufs Mob-XP, Gold, Gegenstände und Ruf.

**Grund:** Nutzer 2026-11-25 nach dem Vergleich mit anderen Addons: die Uhr startete beim Angriff auf eine Ratte am
Eingang; auf Stufe 60 zeigt Mob-XP immer 0; die neuen Forever-Dungeons haben keine Rare-Daten. Übernommen sind Ideen,
weder Code noch Daten.

**Folge:** Kein Kampflog (D-20): eine Kreatur, die man nie anzielt, berührt oder als Plakette sieht, wird nicht
gelernt. Ein Kampf, den ein Kleintier beginnt, während ein Mob angreift, startet die Uhr erst mit einem Wechsel des
Ziels oder dem nächsten Kampf. Ob Forever `UnitCreatureType`, `UnitClassification` und die Kennung einer Kreatur in
Instanzen lesbar gibt und ob die Ruf- und Beutezeilen nach einem Bosskill geheim sind (dann fehlt dieser Teil), ist im
Spiel zu prüfen. Die Wörter für "Kleintier" außer Deutsch und Englisch sind ungeprüft (die Stufe 1 fängt sie auf).
Alte Läufe ohne `v` und `f` bleiben gültig.

**Durchgesetzt durch:** `tests/test_run_window.lua` (Kleintier und Stufe 1 starten nichts, echtes Ziel im selben Kampf
startet, Beutewert mit Nachladen, fremde und zugesteckte Beute, geheime Zeile, Einstellung, Ruf mit Bonus, Verlust,
Quest davor und danach, Höchststufe "Ruf", gelernte Rare als Ziel und Plakette, kein Boss und kein Daten-Rarer, Deckel,
Werte im Lauf und im Reiter "Zeiten"), `tests/test_boss_portraits.lua` (Rare nach den Bossen, keiner doppelt,
gelernte), `tools/tests/test_build_dungeons.py::test_learned_rares_join_the_archive_and_the_dungeons_rares`.
**Nachtrag 2026-11-25 (Review):**
- **Kleintiere:** "kein Ziel zählt als echter Kampf" gilt nur bei `PLAYER_REGEN_DISABLED`; ein totes Ziel ist nie
  harmlos (eine liegengelassene Leiche hat den nächsten Kampf nicht begonnen). Wartet ein Kampf (nur in einer
  Instanz), startet die Uhr erst durch einen echten Gegner (`RT.Foe`: lebend, kein Spieler, angreifbar, nicht
  harmlos): das neue Ziel, eine kämpfende Namensplakette bei Kampfbeginn oder bei `NAME_PLATE_UNIT_ADDED`, eine
  Einheit von `UNIT_THREAT_LIST_UPDATE`; die Uhr zählt dann ab dem Beginn dieses Kampfs. Ein Abwählen startet nichts.
  Die Handler kehren sofort zurück, solange kein Kampf wartet.
- **Rare:** nur in 5er-Dungeons (Instanztyp `party`; Raids nicht: ihre Elite-Adds und Bosse fluten sonst). Auf einer
  Karte mehrerer Dungeons (D-106) erst, wenn `Runs.Here` sicher ist (ein Kill seit dem Betreten) oder die laufende
  Uhr einen Kill hat; kein Boss und kein Rarer irgendeines Dungeons der Karte; nie der Name `UNKNOWNOBJECT`
  ("Unbekannt"/"Unknown"), auch nicht beim Laden. `build_dungeons.add_learned_rares` nimmt keine NPC, die Boss oder
  Rarer eines Dungeons derselben Karte ist, und `learned_rares` keinen solchen Namen. Ein neu gelernter Rarer lässt
  die Seite Dungeons ihre Bossliste neu bauen (`RUNTIMES` "learned"). `RT.IsRare`/`RG.IsLearned` schlagen nach,
  statt die Liste zu bauen (`Runs.NpcBoss`, tote Einheiten, Beutequellen).
- **Beutewert:** Gegenstände ohne Preis warten höchstens 60 Sekunden und fallen mit dem Ende der Uhr weg.

## D-170 Amisia-Versionen als eigene Seite im Reiter Gilde, ehrlicher Wortlaut ohne Hallo

**Datum:** 2026-11-25
**Entscheidung:** F-237 (Spec `docs/specs/2026-11-25-amisia-versionen.md`). Wer Amisia hat und welche Version, zeigt
die Seite "Amisia-Versionen" (`versions`, Reiter Gilde, Reihenfolge 78) über die ganze Höhe, nicht mehr eine Liste mit
acht Zeilen auf "Über und Befehle" (dort bleibt "N mit Amisia gesehen" mit dem Link "Alle Versionen"; die Links
"Raid fragen" und "Gilde fragen" ziehen mit um). Die Seite lädt auf jedem Client und hat keine Bedingung: der Reiter
Gilde besteht auch auf TBC und Era und ohne Gilde (die Seite Mitglieder ist immer da), so finden Raidspieler ohne
Gilde sie; ohne Gilde zeigt sie die eigene Zeile und den Raid. Zeilen: `ns.VersionRows`, dann jedes Mitglied der
Gildenliste ohne Hallo (30 Tage), grau, die online zuerst. Wortlaut: "nichts gehört", solange niemand gefragt hat
(Amisia meldet sich nur einmal pro Sitzung, ein Mitglied kann es haben und sich noch nicht gemeldet haben); "kein
Amisia?" nur für ein Mitglied, das online ist, nachdem eine Gildenfrage dieser Sitzung 16 s Zeit für die Antworten
hatte (`ns.VersionAnswered`), und wie bisher für Raidmitglieder 10 s nach "Raid fragen". Module aus dem Hallo: kein
Feld oder "g" vor 2.104.0 heißen alle drei. Filter und Sortierung gelten für die Sitzung (kein neuer Schlüssel); die
Zeilen werden nur neu gebaut, wenn sich die gesehenen Versionen, die Gildenliste, die Gruppe, eine Frage, die Ansicht
oder der Hüter ändern. Keine neue Nachricht, kein neues Feld. Das Zahnrad der Seite öffnet "Sync und Version".
**Grund:** Nutzer 2026-11-25: "Können wir die Anzeige verbessern, wer alles das Amisia-Addon hat und welche
Version?", gewählt: "Eigene Seite". Die kleine Liste teilte sich die Seite mit den Befehlen und zeigte Mitglieder ohne
Amisia nur im Raid.
**Folge:** "Raid fragen" und "Gilde fragen" stehen nur noch auf der neuen Seite (`/amisia version` bleibt). Ein Hallo
von vor F-209 hat keine Sprache ("-"). Mitglieder, die seit über 30 Tagen nicht online waren, stehen immer unter
"nichts gehört". Ein Link in der Zählzeile der Seite Mitglieder und Marken in der Seitenleiste gibt es nicht.
**Durchgesetzt durch:** `tests/test_versions_page.lua`, `tests/test_version.lua`, `tests/test_pages.lua`,
`tests/test_settings_pages.lua`.

## D-171 Gildenbank-Abgleich: nur Offiziere senden, alle nehmen an, Realm-Uhr auf der Leitung

**Datum:** 2026-11-26
**Entscheidung:** F-238 (Spec `docs/specs/2026-11-26-gildenbank-abgleich.md`, `Amisia/Raid/BankShare.lua`). Das
Gildenbank-Protokoll und die letzte Zählung gehen an jeden Amisia-Nutzer der Gilde: `BE` (die Einträge, die bei einem
eigenen Lesen neu waren, höchstens die neuesten 120, an GUILD), `BC` (die Zählung, 5 s nach dem letzten Zählen),
nach dem Login `BQ ?` an die Gilde, `BH` als geflüstertes Angebot der Offiziere mit mehr, dann holt der Client bei
einem einzigen Offizier ab (`BQ L`/`C`/`LC` per Flüstern, Antwort höchstens 100 Einträge, bis zu 10 Runden).
Senden darf nur ein Offizier (Offiziersrang wie beim Bedarf `GN`, Trust.lua); jeder Empfänger prüft den Absender im
eigenen Roster (`ns.TrustWait` "officer"). Empfangene Einträge sind ein Lesen des Senders: BankLogs
Eins-zu-eins-Abgleich, Überlappung (120 s Spielraum), Verengung, Deckel und `bank.logDays` gelten; ein neuer
Eintrag trägt den Offizier als `r` ("Gemeldet von"). Zeiten auf der Leitung sind Realm-Uhr (`ns.ServerTime`), jeder
Client speichert weiter seine eigene Uhr. Zählung: die neueste nach ihrer Zeit gewinnt. Nur GUILD und WHISPER;
Kampfsperre wartet (ttl 900 s), Schlachtfeld nie (Comm); es fragt `ns.CommReady` und `bank.share` (D-165), nicht
den Raid-Abgleich. `bank.share` (an) aus: nichts senden, nichts annehmen. `bank.log` aus: kein Protokoll, also auch
nichts angenommen; `bank.count` aus: keine eigene Zählung, eine empfangene kommt an (sie speist den Bedarf). Der
Einstellungsabschnitt Gildenbank ist jetzt für alle sichtbar.
**Grund:** Nutzer 2026-11-26 ("ja bau"): wer sendet: "Mit Leserecht", wenn prüfbar, sonst Offiziere; wer sieht: alle.
Prüfbar ist es nicht: die Tab-Rechte eines anderen Rangs gibt nur `GetGuildBankTabPermissions(tab)`, und zwar für den
Rang, den `GuildControlSetRank` gewählt hat; diese Wahl gehört der Rangverwaltung des Spiels
(Blizzard_GuildControlUI setzt sie selbst und zeigt die Bankrechte nur dem Gildenmeister, Forever und Classic Era
gleich). Ein Umstellen durch Amisia könnte die Klicks eines Gildenmeisters im offenen Fenster auf den falschen Rang
lenken, und ob der Client die Rechte fremder Ränge für Nicht-Gildenmeister überhaupt füllt, ist offen. Die
Realm-Uhr, weil zwei PCs Minuten auseinander liegen können und die Fenster sonst nicht mehr passen; die Uhr des
Senders beim Einreihen wäre falsch, sobald die Nachricht in der Sperre wartet.
**Folge:** Ein Mitglied ohne Offiziersrang, das Tabs sehen darf, liest weiter nur für sich. Ein Eintrag zeigt den
Offizier, von dem er kam, nicht unbedingt den ersten Leser. Die Abholung findet Lücken nach Anzahl je Tab und
Bereich: hat ein Client gleich viele, aber andere Einträge im selben Bereich, bleibt die Lücke bis zum nächsten
eigenen Lesen. Ein Lesen mit mehr als 120 neuen Einträgen schickt nur die neuesten; der Rest kommt bei der Abholung
nach dem nächsten Login.
**Durchgesetzt durch:** `tests/test_bank_share.lua`, `tests/test_bank_log.lua`,
`tools/tests/test_contracts.py::test_the_gap_of_every_kind_is_the_documented_one`.

Nachtrag 2026-11-26 (Prüfung der Logik): Die Abholung fragt nach Tagen statt nach Tabs: `BQ` trägt den Horizont des
Fragenden (ab wann er behält, wie viele er hat, sein ältester Eintrag) und seine Einträge je Tag der Realm-Uhr; der
Offizier schickt nur Tage, an denen er mehr hat (auch über die Nachbartage), und nie, was der Fragende sofort verwirft
(Horizont, die 1000er-Grenze). Ein Mischen zählt nur, was bleibt; eine Runde ohne Neues beendet die Abholung. Die 12 s
für die Angebote zählen ab dem echten Senden des `?`, eine geflüsterte Abholung hat ihren eigenen Abstand (`BQL`).
`?C` fragt nur nach der Zählung (`bank.log` aus). Empfänger mit unlesbarem Roster halten `BE`/`BC` und prüfen den
Absender einmal je Satz; nur ein geflüsterter Satz beantwortet eine Abholung. Budget je Offizier: einem Fragenden ein
ganzer Abgleich (13 Antworten) in 10 Minuten, allen 40; 12 Runden. Klickweg: "Jetzt abgleichen" auf Gildenbank >
Protokoll (D-167). Folge statt der Lücke "gleich viele, andere Einträge im selben Bereich": eine Lücke bleibt nur, wenn
der Fragende am selben Tag einen anderen Eintrag hat, den der Offizier nicht hat (die Tageszählung umfasst alle Tabs),
oder wenn sie jenseits einer Übersicht von etwa 95 Tagen liegt.

Nachtrag 2026-11-27 (zweite Prüfung): Eine Abholung trägt einen Zeiger (`BQ` L/LC, Feld 9): das älteste Ende
(Realm-Uhr, genau wie gesendet), das der Fragende in diesem Abgleich vom Offizier bekam, und wie viele Einträge dieses
Endes; der Offizier schickt nur, was danach kommt (feste Reihenfolge, die Realm-Zeit seiner Einträge ruhig gehalten),
und jede Runde wiederholt die Übersicht der ersten. So kommt kein Eintrag zweimal, und ein Tag mit mehr als 100
Einträgen hält die Abholung nicht mehr an. Ende: der Offizier hat nichts mehr, der Zeiger steht, oder zwei Runden
nacheinander bringen nichts (statt "eine Runde ohne Neues": die erste Runde eines großen Tages kann nur Bekanntes
bringen); 16 Runden, eine Antwort höchstens 100 Einträge in 15 Teilen (Comms 20480 Bytes in 60 s je Absender beim
Empfänger). Ein Offizier, dessen Abgleich nichts brachte, wird bei gleichem Angebot 6 Stunden nicht wieder abgeholt
(alte Einträge mit Fenstern über mehrere Tage, bei zwei Clients unter verschiedenen Tagen gezählt). Budget nach Teilen:
einem Fragenden 260 in 10 Minuten, allen 780; eine Abholung wird nur nach einem eigenen Angebot (`BH`) an diesen
Fragenden beantwortet (5 Minuten, je Antwort verlängert); `BH` mit normalem Vorrang. Empfang: eine Prüfung je rohem
Absender zur Zeit für alles, was er offen hat (Trust.lua's 20 Warteplätze teilen sich Raid-Abgleich, Würfelfenster und
Bedarf); bei unlesbarem Roster nur GUILD-Sätze und das Flüstern des Offiziers, dessen Antwort erwartet wird; ein
Absender ohne Offiziersrang verliert seine Sätze sofort und wird 30 s nicht gehört; ein Platz der 6 bleibt dem
abgeholten Offizier; höchstens 6 gehaltene Zählungen. Fällt ein GUILD-Satz, weil die Prüfung nicht rechtzeitig
entscheiden konnte (Sperre länger als 60 s), fragt der Client nach der Sperre einmal `BQ ?` (mit dessen Abstand).
"Jetzt abgleichen" während eines Abgleichs beendet den alten (seine nächste Runde prüft das Zeichen der Frage). Ein
Lesen schickt nur die neuen Einträge, die nach dem Kürzen bleiben. Kein Abstand je Art für `BC` (die Teile einer
Zählung kommen zusammen; Comms Abstand gilt je Nachricht).

Nachtrag 3 2026-11-27 (dritte Prüfung): Eine Runde ohne Neues zählt nicht als leer, solange der Zeiger in einem Tag
steht, für den die Übersicht des Fragenden mindestens so viele Einträge nennt, wie für ihn bisher kamen (der Offizier
geht durch Bekanntes); die 6-Stunden-Sperre nur, wenn der Offizier nichts mehr hatte, und "Jetzt abgleichen" fragt
auch einen gesperrten. Der Offizier friert bei der ersten Abholung nach seinem Angebot ein, was dem Fragenden fehlt,
und antwortet den späteren Runden daraus nach Position (der Zeiger prüft sie; ein eigenes Lesen während des Abgleichs
überspringt so nichts); die Liste fällt mit einer neuen Frage, der letzten Antwort oder dem Ablauf des Angebots. Jeder
Offizier hat eigene 18 Runden, eine Frage höchstens 36; eine Antwort höchstens 14 Teile, Abholungen mindestens 15 s
auseinander (Comms 20480 Bytes in 60 s je Absender beim Empfänger mit Rand). Vor dem Wechsel zu einem Offizier, dessen
Angebot älter als 4 Minuten ist, fragt der Client die Gilde noch einmal (statt die Annahmefrist beim Offizier zu
verlängern: die Frist bleibt an ein frisches Angebot gebunden). Die Frage nach einer Sperre wartet 5 s und bis zu 30 s
nach dem Namen verteilt, nur in einer Gilde.

Nachtrag 4 2026-11-27 (Namen beim frühen Lesen, BankLog): Liest Amisia das Protokoll, bevor der Client die Namen hat,
kommt der Name als nil oder "" (das Spiel selbst zeigt dafür UNKNOWN; die Einträge gelöschter Charaktere kommen genauso,
unterscheidbar sind sie nicht). Bisher wurde daraus "?", das spätere Lesen mit Namen passte nicht dazu, und beide
blieben (Meldung 2026-11-27: 9 statt 7 Goldeinträge). Jetzt: ein Tab mit einer namenlosen Zeile wird nach 1,5 s noch
einmal abgefragt (einmal); was danach noch keinen Namen hat, wird als "?" gespeichert (das Spiel zeigt dafür
UNKNOWN, etwa bei gelöschten Charakteren); schließt die Bank vor der zweiten Abfrage, fehlen die namenlosen Zeilen in
diesem Lesen (die Namen luden wohl noch). Ein "?"-Eintrag und ein benannter mit gleichem Tab, Art, Gegenstand, Anzahl
und Verschiebe-Tabs passen unabhängig vom Namen zueinander, in beide Richtungen (der benannte gibt dem "?" seinen
Namen), so entsteht kein Zwilling mehr; beim Laden fällt ein "?"-Eintrag mit benanntem Zwilling (eins zu eins,
120 s Spielraum) einmal je gespeichertem Protokoll weg (`bankLog.named`), einer ohne Zwilling bleibt. "?"-Einträge
gehen nie an die Gilde (`BE`), empfangene "?"-Einträge fallen weg (der Rest der Nachricht bleibt) und zählen nicht in
der Tagesübersicht von `BQ`. Folge: Einträge gelöschter Charaktere bleiben als "?" (nur lokal, nicht geteilt).

## D-172 Layer standardmäßig aus

**Datum:** 2026-11-27
**Entscheidung:** `layer.answer` ("Layer-Anfragen der Gilde beantworten") und `layer.bar` ("Leiste zeigen") sind
standardmäßig aus (der Chip war es schon). "Helfen" geht beim Login nur an, solange `layer.answer` an ist; nach einem
`/reload` gilt es nur mit `layer.answer`. Schaltet der Spieler "Helfen" im Fenster an, geht `layer.answer` mit an,
damit es beim nächsten Login wieder hilft. Die übrigen Layer-Schalter (Chat-Anfragen, ohne Frage einladen,
Einladung annehmen) bleiben, wie sie sind: ohne `layer.answer` und "Helfen" beantwortet Amisia keine Bitte und lädt
niemanden ein; die stille Zonenfrage (`ZQ`) bekommt weiter die Antwort mit dem eigenen Layer und "hilft nicht" (D-141),
damit der Fragende weiß, wer schon auf seinem Layer ist. Der Schalter wirkt sofort: an schaltet "Helfen" an (außer es
wurde für diese Sitzung ausgeschaltet), aus schaltet es aus.
Wer die Schalter einmal selbst gesetzt hat, behält seinen Wert.
**Grund:** Nutzer 2026-11-27: "layer standart mäßig aus", auf die Frage was genau: "Alles aus" (Leiste und Anfragen
beantworten).
**Folge:** Ändert D-139 (Helfen nach jedem Login an) und D-146 (Leiste von Anfang an). Wer nie einen Schalter
geändert hat, hilft nach dem Update niemandem mehr, bis er Helfen anschaltet; das Fragen selbst (Layer wechseln)
geht weiter ohne Schalter, nur helfen ihm weniger Spieler.

## D-173 Vorlagen im Planer füllen die eigenen Wahlen; fremde BiS-Listen nur eingefügt

**Datum:** 2026-11-27
**Entscheidung:** F-239 (Spec `docs/specs/2026-11-27-vorlagen.md`, `Amisia_Gear/Gear/Templates.lua`). Das Menü
"Vorlagen" des Planers schreibt die eigenen Wahlen der Spezialisierung in Gebrauch (D-55) über `ns.BisSetPicks`;
es gibt keine gespeicherten Pläne daneben und keinen neuen `AmisiaDB`-Schlüssel. Stufen-Pläne und "Pre-Raid (BiS)"
sind Amisias eigene Rechnung (`ns.BisFor`; Pre-Raid auf der Höchststufe ohne Raid-Drops). "Bekannte Sets" sind die
Pre-Raid-Sets von WoWSims Forever (MIT, wie die Gewichte-Vorlagen von D-161). BiS-Listen von Wowhead, Icy Veins oder
Klassen-Discords kommen nur über "Liste einfügen ...": der Spieler kopiert sie selbst, Amisia liest den Text
(Links, IDs, `item=`, Namen) und lädt nichts. Ersetzen fragt vorher; "Leere Plätze füllen" ersetzt nichts. Eine
eingefügte Liste wird nicht gespeichert. Der Knopf "Vorlagen" sitzt unten rechts im linken Feld an der Stelle von
"Zurücksetzen", das als letzter Punkt in sein Menü wandert: im Kopf rechts ließ er dem Suchfeld 9 px (Layoutprüfung).
**Grund:** Nutzer 2026-11-27 mit dem Bild eines Vorlagen-Menüs: "können wir auch so ein Templates dropdown menü
machen und dort auch die bis listen von wowhead icy veins und class discord adden?"; auf die Frage nach den Quellen
"WoWSims + Einfügen", zur Spec "Passt, bauen". Wowhead sperrt KI-Agenten (D-03, D-157); die Bedingungen von Icy
Veins waren nicht lesbar; Discord ist nicht abrufbar.
**Folge:** Wer eine Liste wieder braucht, fügt sie erneut ein. Itemnamen werden in der Sprache des Clients gesucht;
Namen, die der Client noch nicht kennt, kommen nach und nach (die Vorschau liest dann neu).

## D-174 Rezepte: Frage beim Login und Weitergeben von Gehörtem erster Hand

**Datum:** 2026-11-27
**Entscheidung:** F-240 (Spec `docs/specs/2026-11-27-rezepte-abgleich.md`, `Amisia_Professions/Gear/Crafters.lua`). Ein Client,
der heute noch keinen Sender gehört hat, fragt 60-120 s nach dem Login einmal die Gilde (`PH`); jedes Mitglied, das
teilt, antwortet 5-60 s später mit seinem `PV` per Flüstern und der Zahl der Hersteller, die es weitergeben kann
(höchstens einmal je Fragendem in der Stunde, zehn Fragende in der Stunde). Danach holt der Fragende wie bisher, in
der Stunde danach bis zu 40 Mal, und bei den zwei Antwortenden mit den meisten das Weitergegebene (`PQ` Format `R`).
Weitergegeben wird nur, was ein Hersteller selbst an den Weitergebenden geschickt hat, höchstens 14 Tage alt, nur
Namen aus dessen Roster, nie die eigenen Charaktere und nie Weitergegebenes (keine Ketten). Der Empfänger nimmt es
nur für Mitglieder seines Rosters, nicht für eigene Charaktere und nicht für die Charaktere des Weitergebenden
(die kommen wie bisher), mit dem Tag, an dem der Hersteller selbst gesendet hat, nie über einen Eintrag, den der Hersteller selbst geschickt
hat, und über einen weitergegebenen nur, wenn er neuer ist; der eigene Eintrag des Herstellers ersetzt es immer (sein
nächstes `PV` holt neu, auch bei gleichem Fingerabdruck). Ein Bitset eines anderen Rezept-Index wird beim Weitergeben
verworfen und lässt den Weitergebenden nicht neu fragen. Die Seite Berufe zeigt "laut X, Stand vor
N Tagen". Das ändert die Regel von F-035 "das Wort eines anderen Mitglieds über jemand anderen wird nie übernommen"
für Gehörtes erster Hand. Ein `PQ` an denselben Sender wartet die 60 s, die dessen Client zwischen zwei Anfragen
verlangt; das geflüsterte `PV` hat einen eigenen Takt neben dem der Gilde (`PVW`).
**Grund:** Nutzer 2026-11-27: "kannst du checken wenn ich neue leute das addon runterladen warum sie berufe von
gildenmitgliedern nicht sehen"; Befund: kein Fragen beim Login (bis zu einer Stunde Warten) und nur direkt vom
Hersteller (wer nie gleichzeitig online ist, bleibt unsichtbar). Auf "was ist die beste lösung": beides in zwei
Schritten; zur Spec "Passt, bauen" (jedes Mitglied gibt weiter, 14 Tage, höchstens einmal am Tag fragen).
**Folge:** Ein Mitglied könnte einem anderen falsche Rezepte zuschreiben; es bleibt sichtbar ("laut X"), altert mit
dem echten Tag und weicht dem eigenen Eintrag des Herstellers. Alte Clients verwerfen `PH` und das Format `R`.
**Nachtrag 2026-12-04 (F-262):** Der Knopf "Gilde abfragen" (Seite Berufe, Übersicht; `/amisia hersteller fragen`)
stellt dieselbe Frage (`PH`) sofort, auch wenn heute schon ein Sender gehört wurde, höchstens alle 30 Minuten
(gezählt ab der letzten eigenen Frage, auch der beim Login); in einer Instanz wartet sie wie alles andere, bis der
Charakter draußen ist. Damit ein zweiter Klick Antworten bekommt, antwortet ein Mitglied demselben Fragenden jetzt
einmal in 30 Minuten statt einmal in der Stunde (`LIM.replyGap` 1800); zehn Fragende in der Stunde bleiben die
Grenze, ältere Versionen antworten weiter stündlich. Grund: Nutzer 2026-12-04 "können wir auch so ein scan button
für die berufe aller gildenmitglieder machen alle 30 min kann man den usen". Lesen lassen sich nur Mitglieder mit
Amisia: der Client hat keine Schnittstelle für die Berufe anderer Spieler.

## D-175 Abklingzeit-Hinweise: nur eigene Charaktere, Banner und Ton nur beim gespielten

**Datum:** 2026-11-28
**Entscheidung:** F-241 (Spec `docs/specs/2026-11-28-abklingzeit-hinweise.md`, `Amisia_Professions/Gear/ProfCooldowns.lua`).
Wird eine eigene Abklingzeit (`PC.Own`: dieser Realm, diese Fraktion) während des Spiels bereit, sagt es der Chat;
beim gespielten Charakter kommen ein Banner (`RaidNotice_AddMessage` am `RaidWarningFrame`, nichts geht an den
Schlachtzug) und ein Ton dazu, bei einem Twink nur die Chatzeile. Gemeldet wird nur, was nach dem Laden des Addons
bereit wird (offline Bereitgewordenes sagt die Login-Zeile), je "bereit ab" einmal, nur im Speicher der Sitzung.
Im Kampf, in einem Bosskampf und in der Kampfsperre wartet der Hinweis. Mit dem Hinweis aus wird nichts gemeldet,
und was in der Zeit bereit wird, bleibt auch beim Wiedereinschalten still. Eine Zeile lässt sich je Charakter
ausschalten (`prof.cdMute`); sie fehlt dann auch in der Login-Zeile und bei "Als Nächstes". Kein Hinweis für
Gildenmitglieder, keine neue Nachricht.
**Grund:** Nutzer 2026-11-28 nach dem Vergleich mit einem fremden Änderungsprotokoll: "Abklingzeit-Hinweise als
Nächstes"; zur Spec "Passt, bauen" (Banner und Ton nur beim gespielten Charakter, beides an, kein Gildenhinweis).
**Folge:** Neue Einstellungen `prof.cdAlert`, `prof.cdSound` (beide an), neuer gespeicherter Schlüssel `prof.cdMute`.
**Durchgesetzt durch:** `tests/test_prof_cooldowns_alert.lua`, `tests/test_prof_cooldowns_page.lua`.

## D-176 Kleine Übernahmen: Verkaufswert der Route, "abwesend" bei Herstellern, Ausziehen in der Anprobe

**Datum:** 2026-11-28
**Entscheidung:**
- **Verkaufswert (F-243):** je Schritt der Berufsroute, was die Produkte beim Händler bringen: erwartete
  Herstellungen mal Stück je Herstellung mal `ItemSparse.SellPrice` (`ProfessionData` `SP`, nur Zahlen). Ein
  Zwischenprodukt wird verbraucht, nicht verkauft. Nur Händlerpreise, kein Auktionshaus (Amisia hat keine
  Preisquelle dafür). Gewinn oder Verlust nennt der Tooltip nur, wenn jedes Material einen Händlerpreis hat.
  Die Größengrenze der Berufsdaten steigt dafür von 300 auf 330 KB.
- **Abwesend (F-244):** der Roster liest "abwesend" und "beschäftigt" aus C_Club (Präsenz 4, 5), sonst aus dem
  Status der klassischen Rosterfunktion. In der Herstellerliste stehen solche Hersteller orange mit "abwesend" nach
  den anderen online und vor den offline; "Fragen" nimmt zuerst jemanden, der nicht abwesend ist.
- **Ausziehen (F-245):** ein Knopf "Ausziehen" in der Anprobe des Spiels (`DressUpFrame`, auf Forever die neue mit
  `ModelScene`), über "Zurücksetzen", weil er in der Knopfzeile den Link-Knopf des schmalen Fensters verdecken
  würde. Sonst wird an der Anprobe nichts verändert.
**Grund:** Nutzer 2026-11-28 nach dem Vergleich mit einem fremden Änderungsprotokoll: "mach punkt 1 und dann alle
sachen aus punkt 3".
**Folge:** Neue Datentabelle `SP`, ein neues Feld `away` im Roster, kein neuer Schlüssel, keine Nachricht.
**Durchgesetzt durch:** `tests/test_prof_route.lua`, `tests/test_crafters_away.lua`, `tests/test_dressup_undress.lua`.

## D-177 Gebundene Materialien der Gilde: nur beim Aufheben gebundene Reagenzien, jeder Absender ersetzt sein Wort

**Datum:** 2026-11-28
**Entscheidung:** F-242 (Spec `docs/specs/2026-11-28-gebundene-materialien.md`, `Amisia_Professions/Gear/ProfBound.lua`).
Geteilt werden nur die Reagenzien der Berufsdaten, die das Spiel beim Aufheben bindet (`ItemSparse.Bonding = 1`,
`ProfessionData` `BOP`, außerhalb der Lazy-Tabelle als `ns.PROF_BOP`), mit den Mengen der eigenen Charaktere dieser
Gilde (der gespielte live, die anderen aus `prof.bags`; die Route zählt diese Items immer mit). Die Nachricht `PB`
geht 60-180 s nach dem Login nur, wenn etwas da ist oder die letzte etwas nannte, und nach einer Änderung höchstens
alle 5 Minuten und nur, wenn sie anders lautet; "1" allein heißt "nichts mehr". Jede Nachricht ersetzt, was derselbe
Absender vorher sagte; den eigenen Bericht eines Charakters ersetzt kein anderer Absender. Vertrauen wie `PC`
(D-163): nur GUILD, nur Mitglieder, nur Roster-Namen, nie eigene Charaktere, ein Feld außerhalb seiner Grenzen
verwirft die ganze Nachricht. Angezeigt in den Rezept-Details ("Gebunden in der Gilde, <Item>: ..."), in der
Einkaufsliste der Route (Spalte Quelle) und im Item-Tooltip; die Tooltipzeile hängt nicht an "Materialien im
Item-Tooltip" (aus), sonst sähe sie fast niemand.
**Grund:** Nutzer 2026-11-28 nach dem Vergleich mit einem fremden Änderungsprotokoll; zur Spec "Passt, bauen" (nur
gebundene, Teilen an, eigene Twinks grau zuerst).
**Folge:** Neue Nachrichtenart `PB`, neue Datei `Gear/ProfBound.lua` (TOC: ganz neu starten), neue Schlüssel
`prof.bopHeard`, `prof.bopSent`, Einstellung `prof.bopShare`, Datentabelle `BOP`.
**Durchgesetzt durch:** `tests/test_prof_bound.lua`.

## D-178 Dungeon-Quests mit Zielen außerhalb der Instanz: aus QuestieDBs Zielen, höchstens drei Gebiete

**Datum:** 2026-11-28
**Entscheidung:** F-246 (Spec `docs/specs/2026-11-28-quests-draussen.md`). `tools/build_dungeonquests.py` liest über
`tools/questie_data.quest_objectives()` die Ziele jeder Dungeon-Quest aus QuestieDB (D-157): Kreaturen, Objekte, zu
sammelnde Items (die Spawns der NPCs und Objekte, die sie fallen lassen; ein Item, das ein Händler verkauft, hat keine
Gebiete) und Orte. Ein Ziel liegt draußen, wenn es Gebiete hat, keins davon in der Instanz der Quest liegt (ihre
Instanzkarte, oder ein Gebiet, dessen Name im Namen, Teil oder Alias des Dungeons steckt, wie QuestieDBs eigene
Blackrockschründe 1585) und es höchstens drei sind; mehr Gebiete heißt "fast überall zu bekommen" (Kohle,
Silberbarren) und zählt nicht. Feld 25 nennt diese Ziele (Karte oder die andere Instanz), Feld 26 sagt "nichts
drinnen". Die Quest-Liste markiert noch offene Quests mit "nur draußen" oder "auch draußen", der Tooltip nennt
Ziel und Zone, die Kopfzeile zählt sie.
**Grund:** Nutzer 2026-11-28 nach dem Addon-Vergleich: "Passt, bauen" mit den Vorschlägen der Spec (Material von
überall weglassen, eigene Beobachtung als zweiter Schritt, QuestieDB vorher erneuern).
**Folge:** Felder 25 und 26 in `Data/DungeonQuestData.lua`; `build_dungeonquests.py` darf QuestieDB lesen (nur die
Ziele); QuestieDBs Lücken (etwa die Hälfte der Dungeon-Quests ohne Ziele, Uldaman fast ganz) bleiben, bis die eigene
Beobachtung (zweiter Schritt) sie füllt.
**Durchgesetzt durch:** (zurückgenommen, siehe unten) `tests/test_migrate.lua` (Schritt 10).

**Nachtrag 2026-11-29 (zweiter Schritt):** `Collect/QuestPlaces.lua` (wieder gelöscht) merkte sich, wo ein Ziel einer Dungeon-Quest
weiterzählt: die Zone der offenen Welt oder die Instanzkarte, mit dem Text des Ziels ohne Zähler (so wie der Client ihn
zeigt, auf einem deutschen Client also deutsch). Nur eigene Daten, nichts wird gesendet; der Datensatz der Quests im
Austausch (`collect.q`) bleibt unverändert. `AmisiaDB.questPlaces` hält höchstens 4 Orte je Quest und 400 Quests;
`build_dungeonquests.py` sammelt sie dauerhaft in `tools/quest_obs.json` (`places`) und hängt sie nach QuestieDBs Zielen an
Feld 25: eine Zone, die noch kein Ziel draußen nennt, eine andere Instanz mit deren Dungeon-Schlüssel; die eigene Instanz
heißt "etwas liegt drinnen". "nur draußen" bleibt QuestieDBs Wort vorbehalten: eine nur beobachtete Quest heißt "auch
draußen", weil ihre Ziele drinnen noch nicht gesehen sein können.

**Zurückgenommen 2026-11-29:** Nutzer nach dem Release von 2.117.0: "können wir das mit den quest wieder rückgängig
machen". Felder 25 und 26, die Marken "nur draußen"/"auch draußen", der Tooltip, die Kopfzeile, `quest_objectives()`
und `Collect/QuestPlaces.lua` sind wieder weg; `build_dungeonquests.py` liest QuestieDB nicht mehr. Schritt 10 von
`Core/Migrate.lua` löscht `AmisiaDB.questPlaces`, was 2.117.0 schon gemerkt hat. Was oben steht, gilt nicht mehr.

## D-179 Roll-Runde: volle Taschen sagt der Raider der Lootleitung bei Rundenbeginn

**Datum:** 2026-11-30
**Entscheidung:** F-247 (`Amisia/Raid/RollWindow.lua`). Kommt eine Runde (`WS`) an und haben Rucksack und Taschen 1-4
keinen freien Platz (`C_Container.GetContainerNumFreeSlots`, nur Taschen der Art 0: eine Berufstasche nimmt nur ihre
eigenen Items), flüstert der Client der Lootleitung `WF <Runden-ID>`, auch wenn sein Fenster wegen `rollwin.onlyMine`
zu bleibt (ein getipptes `/roll` zählt ja auch). Nicht in Probe- und fremden Runden; die eigenen vollen Taschen der
Lootleitung merkt sie ohne Nachricht. Die Lootleitung nimmt `WF` nur von Mitgliedern in der Gruppe, nur für die
laufende Runde und deren Stechen-Namen (wie `WA`), zeigt die Namen in der Zeile "passt · ohne Antwort" als
"Taschen voll: ..." und schreibt in ihren Chat, wenn genau so jemand gewinnt. Kein Schalter und kein gespeicherter
Schlüssel: es ist nur ein Hinweis. Nur der Stand bei Rundenbeginn: wer danach Platz schafft, bleibt in der Liste
(eine zweite Nachricht pro Runde wäre mehr Verkehr für wenig).

## D-180 Berufs-Abklingzeiten ab einer Stunde, gesendet weiter erst ab 20 Stunden

**Datum:** 2026-11-30
**Entscheidung:** F-248 ändert D-163: Berufe > Abklingzeiten, die Glocke, der Hinweis "bereit", die Login-Zeile und der
Item-Tooltip zählen Rezepte ab einer Stunde (`LIM.minHours = 1`; in Forever Eisen zu Gold, Mithril zu Echtsilber und
eine Transmutation von 2 Stunden), ein Rezept ohne Abklingzeit (0 Stunden) weiter nicht. Die Nachricht `PC` nennt
weiter nur Zeilen ab 20 Stunden (`LIM.sendHours`): ein Empfänger vor 2.119.0 verwirft die ganze Nachricht, wenn ein
Spell unter 20 Stunden darin steht, und sähe dann auch Mondstoff und Transmutationen nicht mehr. Eine kurze
Transmutation liegt in der Zeile der Kategorie 310 und geht als deren erstes Rezept ab 20 Stunden (dieselbe Zeile
"Transmutation"); eine eigene kurze Zeile (Kategorie 0) bleibt zu Hause. Neue Empfänger nehmen Zeilen ab einer
Stunde an, damit ein späterer Sender sie schicken kann, wenn die alten Versionen weg sind.
**Grund:** Nutzer 2026-11-30 auf die Frage nach allen Abklingzeiten: "Kurze CDs zeigen".
**Durchgesetzt durch:** `tests/test_prof_cooldowns.lua` (eine Stunde gezeigt und gemerkt, nicht gesendet, die kurze
Transmutation als 3321).

## D-181 Bosse eines Raids ohne Begegnungen im Client: aus dem Erfolg des Raids

**Datum:** 2026-12-01
**Entscheidung:** F-249: Hat der Client für einen Raid noch keine Zeilen in `DungeonEncounter` (Build 1.60.1.71139:
Hyjal Summit und Barrow Deeps), nimmt `tools/build_dungeons.py` (`achievement_bosses`, mit `--wago`) die Bosse aus dem
Erfolg des Raids: `Achievement` mit der Beschreibung "Defeat the following encounters in <Raid>." (Conqueror of the
Wilds, Conqueror of the Deeps), die Kinder seines `CriteriaTree` nach `OrderIndex` sind die Bosse (Name des Knotens),
das `Criteria` je Boss ein Kill einer Kreatur (Typ 0: NPC-Nummer) oder einer Begegnung (Typ 165: Kampfnummer). Der
Client hat je Raid zwei solche Erfolge; sie werden nach Bossname zusammengelegt, der mit der kleineren Nummer zuerst.
Die Instanz (`inst`: 2981 Hyjal Summit, 3052 Barrow Deeps) kommt aus den Statistiken "<Boss> kills (<Raid>)", deren
`Instance_ID` und Kriterien einen Boss des Raids nennen. `order_src` ist `"achievement"`. Die Reihenfolge ist die des
Erfolgs, nicht die Kampfreihenfolge (Hyjal hat mehrere Wege); sobald `DungeonEncounter` Zeilen hat, gilt deren
Reihenfolge, und die NPCs des Erfolgs füllen nur noch Bosse ohne NPC. `enc` steht nur, wenn jeder Boss eine Kampfnummer
hat (Barrow Deeps; Hyjal noch nicht): die Lauf-Liste zählt einen Kill über die Kampfnummer, eine 0 würde mehrere Bosse
zusammenlegen. Die drei Tabellen stehen in der Tabellenliste (`tools/export_db2.ps1`, also auch `build.py tables`).
**Grund:** Nutzer 2026-12-01: ein anderes Lootaddon zeigt die Bosse von Hyjal Summit schon. Blizzard nennt nur die
Zahl (13), die Namen stehen im Client; fremde Addon-Daten und Wowhead kommen nicht in Frage (D-03, D-157).
**Durchgesetzt durch:** `tools/tests/test_build_dungeons.py` (`test_a_raid_takes_its_bosses_from_its_achievement`,
`test_the_raids_have_their_bosses_from_the_client`), `tools/tests/test_dungeon_keys.py` (enc nur ganz oder gar nicht).

## D-182 Neuer Lauf, wenn eine Kreatur aus einer anderen Kopie des Dungeons kommt

**Datum:** 2026-12-02
**Entscheidung:** F-254 ergänzt D-72: In einem 5er-Dungeon (Instanztyp `party`), dessen Karte nur einen Dungeon trägt,
merkt sich der Lauf von `Gear/Runs.lua` die Kopie (`run.zuid`): die zoneUID (fünftes Feld) der GUID der ersten Kreatur,
die die Figur dort sieht (Ziel, Maus, Namensplakette, Quelle eines Beutefensters; nur `Creature-` und `Vehicle-`, nur
mit der Karte der Instanz im vierten Feld, Werte durch `ns.Plain`). Eine Kreatur derselben Karte mit einer anderen
zoneUID heißt: eine neue Kopie. Der Lauf endet wie bei der Zeile "<Instanz> has been reset." und ein neuer beginnt mit
dieser Kopie (die Uhr der Lauf-Zeiten endet damit "nicht beendet", D-96). Die Zeile des Clients, ein neuer Lauf und ein
Weltwechsel (`SHARD_TRANSFER`, danach 10 Sekunden keine Lesung, wie die Layer-Erkennung) vergessen die Kopie. Keine
Prüfung in Raids (die Raid-ID hält die Kills, eine neue Kopie nach einem Neustart des Servers würde sie sonst löschen),
auf Karten mehrerer Dungeons (D-106: jeder Flügel des Klosters kann eine eigene Kopie sein, der Lauf hält alle) und in
der offenen Welt (dort ist die zoneUID der Layer). Jede Prüfung kostet außerhalb eines Dungeons nichts (Art und Karte der
letzten Welt stehen bereit), im Dungeon eine GUID je Ereignis. `/amisia selbsttest` zeigt unter "Client" die Zeile
"Dungeon-Kopie (zoneUID)": Kopie des Laufs, die letzte gelesene Kreatur (zoneUID, Karte, Server, NPC, Quelle) und
wie viele neue Kopien seit dem Login einen Lauf beendet haben.
**Grund:** Nutzer 2026-12-02 auf den Punkt 2 der Beobachtung vom 2026-11-30: setzt ein anderer in der Gruppe den Dungeon
zurück, bekommt nur er die Chatzeile, und der nächste Lauf zählte auf den alten.
**Folge:** Ungewiss, bis es im Spiel geprüft ist: ob die zoneUID auf Forever je Kopie gleich bleibt und nach einem
Zurücksetzen wechselt, und ob das vierte Feld die Nummer der Instanz aus `GetInstanceInfo` ist (sonst prüft Amisia nie
und es bleibt wie vorher). Eine Kreatur, die aus einer anderen Kopie mitkommt, würde den Lauf beenden; bekannt ist keine.
**Durchgesetzt durch:** `tests/test_run_copy.lua` (die Teile der GUID, erste Kreatur, gleiche Kopie, Spieler, Begleiter,
Objekte, andere Karte, geheimer Wert, neue Kopie über Plakette und Beute, Zeile des Clients, `/reload`, gespeichertes
Feld, Weltwechsel, Kloster, Raid, offene Welt), `tests/test_selftest.lua` (die Zeile).

**Nachtrag 2026-12-30:** Ersetzt durch D-321: die zoneUID ist auf Forever je Kopie nicht gleich.

## D-183 Skalen-Zeilen anderer Werkzeuge für die eigenen Gewichte einfügen, keine Kopie in deren Format

**Datum:** 2026-12-02
**Entscheidung:** F-256 ergänzt D-161: `OW.Parse` liest die Klammerzeile von D-161 mit beliebigem Wort am Anfang
(`( <Wort>: v1: "Name": Stat=Zahl, ... )`), wie Simulationen, Guides und Gewichte-Addons sie zum Kopieren anbieten, mit
deren englischen Namen der Werte; dazu `OneHandDps` und `TwoHandDps` als Waffen-DPS. Namen ohne Gewicht bei Amisia
(Sockel, Rüstungsarten, `FeralAp`, `OffHandDps` ...) stehen als "unbekannt" in der Vorschau (höchstens 12, der Rest
gezählt), ihre Zahlen werden nicht geprüft. Gelesen werden höchstens 150 Einträge, davon 40 Gewichte (vorher 40
Einträge: eine solche Zeile nennt mehr). Nennt ein Text ein Gewicht zweimal (`HitRating` und `SpellHitRating` sind beide
Trefferwertung), zählt die größere Zahl. "Kopieren" gibt nur Amisias eigene Zeile (`OW.Export`, Kopf `Amisia`).
**Keine Kopie im fremden Format:** Der Nutzer hat am 2026-12-02 entschieden, dass der Name eines verbreiteten
Gewichte-Addons nirgends steht (D-05 gilt ohne Ausnahme): nicht in Texten, Hinweisen, Kommentaren, Bezeichnern, Tests
oder Dokumenten. Eine Zeile in dessen Format trüge den Namen im Kopf; darum gibt es sie nicht. Das Einfügen nennt nur
"eine Skalen-Zeile in Klammern". Das Format und die Namen der Werte sind öffentlich; keine Zahlen und kein Code übernommen.
**Grund:** Nutzer 2026-12-02 auf den Punkt 4 der Beobachtung vom 2026-11-30 (Skalen einfügen) und am selben Tag zum Namen.
**Durchgesetzt durch:** `tests/test_own_weights.lua` (Skalen-Zeile mit unbekannten Namen, ein anderes Wort am Anfang,
die zusätzlichen englischen Namen, der größere von zwei Namen, 150 Einträge, höchstens 12 unbekannte Namen in der
Vorschau).

## D-184 Boss-Beute: Stufe aus der Instanz, Typ und Rang aus dem NPC-Scan, Chance nur wo bekannt, Rezepte aus den Berufsdaten

**Datum:** 2026-12-02
**Entscheidung:** Teil 1 der Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` (F-250) ändert die Übersicht von D-85
(Maße in `T.DBOSS`):
- **Bossliste:** unter "n. Name" steht "Stufe N"; "N Items · M Upgrades" (oder "keine Beute bekannt", "nichts für
  dich") steht im Tooltip der Zeile mit Name und Stufe, Typ, Rang. Ein nur aus Aufzeichnungen bekannter NPC behält
  seine Kills ("1 Kill, zählt ab 3").
- **Stufe** (Entscheidung 4 der Spec): bei einem Dungeon das obere Ende seines Bereichs ("~19", wenn der Bereich aus
  den Items geschätzt ist), bei einem Raid "??" (die Totenkopf-Stufe, die der Client bei Raidbossen zeigt); eine
  Instanz ohne Bereich: keine Stufe.
- **Typ und Rang** ("Humanoid", "Elite") nur, wo der NPC-Scan sie im Tooltip des NPCs las: `Data/ScanNames.lua`
  trägt dafür je Sprache `R = { [npc] = "Rang/Typ" }` für die Bosse und Rare der Daten (`build_scan_lists.py`,
  `BOSS_SOURCES`), sonst die noch nicht gekürzte eigene Scan-Zeile (`ns.ScannedNpcInfo`). Die Wörter sind die des
  Clients; gescannt ist bisher nur deutsch, ein englischer Client zeigt nur die Stufe.
- **Kopf:** großes Porträt (54 px) mit der Stufe auf einem dunklen Schild mit Goldrand (gezeichnet, keine fremde Textur),
  Name groß in Gold, darunter "Stufe N | Typ | Rang", darunter grau "Boss n von m · je Lauf +X · getötet" (ohne
  Stufe rückt diese Zeile hoch), unten eine goldene Linie, die nach rechts ausläuft (statt des Goldrands). Die Maus
  auf dem Kopf zeigt den Tooltip der Bosszeile (der ganze Name, wo er abgeschnitten wäre).
- **Beutezeile:** Symbol 32 px, darunter Platz und Typ aus den Texten des Clients (`INVTYPE_*` und der Unterklasse
  aus `C_Item.GetItemInfoInstant`; Typ nur bei Waffen und Rüstung mit eigener Art, sonst nur der Platz; ohne Text des
  Clients der Platz der Ausrüstungsdaten). Rechts die Chance als "32 %": die Schätzung aus den Aufzeichnungen der
  Gilde oder der Quelle; leer, wo Amisia sie nur aus der Zahl der bekannten Items schätzt oder ein Raid noch keine
  Kills hat (vorher "Chance unbekannt"); der ganze Text steht im Tooltip. Davor ein Upgrade mit seinem Zuwachs grün.
- **Rezepte** (Entscheidung 6): nur, wo die Berufsdaten den NPC als Drop eines Rezepts nennen (`I`, Quelle `D<npc>`),
  außerhalb der faulen Tabelle als `ns.PROF_DROPS = { [npc] = "item:skill line:rank,..." }` (`build_professions.py`,
  `drop_recipes`), damit die Seite die Berufsdaten nicht baut (D-28). Unter den Items eine Gruppe "Rezepte (N)" mit dem
  Plus und Minus des Questlogs (offen zu Beginn, nur im Speicher), je Rezept Symbol, Name und "Beruf (Rang)". Ohne Items
  hält eine leere Zeile den Platz für den leeren Text.
**Grund:** Nutzer 2026-12-01 ("alles ordentlicher, übersichtlicher") mit Bildern; die Entscheidungen der Spec vom 2026-12-02.
**Durchgesetzt durch:** `tests/test_boss_view.lua` (Stufe, Tooltip, Typ und Rang, Platz und Typ, Chance, Zuwachs,
Rezepte auf und zu, leere Zeile, Raid "??"), `tests/test_dungeons_review_ui.lua`, `tests/test_dungeons_page.lua`,
`tools/tests/test_scan_ids.py` (R), `tools/tests/test_build_professions.py` (`PROF_DROPS`), die Layoutregeln (Aufnahme
`dungeons-bosses-loot`).

## D-185 Tabellen von Dungeons und Raids: Zugang, Quests "erledigt / alle", Plaketten, Größe in Farbe

**Datum:** 2026-12-02
**Entscheidung:** Teil 2 der Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` (F-251) ändert die Tabelle von D-74
(Maße in `T.DTABLE`):
- **Spalten:** Dungeons: Dungeon, Stufe, Gebiet, Zone, Zugang, Quests, Aktionen. Raids: Raid, Stufe, Größe, Zone, Zugang,
  Quests, Aktionen. Die Spalte "Schlüssel" (bis zu zwei Item-Symbole) entfällt; ihre Item-Symbole stehen weiter im Teil
  Zugang der Instanz.
- **Zugang:** die Symbole des Bereitschaftschecks: Haken, wenn die Instanz keinen Schlüssel braucht oder jeder nötige
  (nicht "optional") in Taschen, Bank oder Schlüsselbund ist; rotes X, wenn einer fehlt (der Tooltip nennt ihn); ein
  Fragezeichen für Forevers eigene Instanzen, deren Schlüssel die Daten nicht kennen (Amisia weiß es dort nicht).
  Sortiert: Haken, Fragezeichen, X.
- **Quests:** "erledigt / alle" der Quests der Instanz (ohne die nicht mehr möglichen), grün, wenn alle erledigt sind,
  "-" ohne Quests; der Tooltip nennt dazu die offenen. Sortiert nach den noch nicht erledigten.
- **Plaketten** hinter dem Namen: "NEU" (grün) für die Instanzen, die es nur in WoW Forever gibt: Instanz-ID des Clients
  ab 2000 (die alten enden unter 1000, Forevers eigene beginnen bei 2959); das Öffnungsdatum "ab 09.12." (gold) einer
  Instanz, die noch nicht offen ist. Passen Name und Plaketten nicht nebeneinander, beginnen die Plaketten die Zeile
  unter dem Namen (ihr Text dahinter), und der Name behält die ganze Breite der Spalte.
- **Zeile unter dem Namen:** nur noch "Hier bist du", die Kills des Laufs, "Empfohlen" und die eigene Raid-ID; die
  Upgrades, der Zuwachs je Lauf und der Wert (in der Kette ihr Wert) stehen im Tooltip. Ohne Zeile steht der Name mittig.
- **Raids:** die Stufe als Zahl in den Farben des Questlogs (ohne Stufe in den Daten die Höchststufe), nicht mehr
  "ab 09.12." (das steht auf der Plakette); die Größe und der Name ihrer Gruppe in Farbe: 10 grün, 20 blau, 40 lila.
- **Zone:** weiter die Zone des Eingangs aus den Kartendaten. Für Hyjal Summit und Barrow Deeps kennt der Client
  (1.60.1.71139) weder eine Karte noch einen Eingang: "-", bis er sie hat (keine Zone von Hand).
**Grund:** Nutzer 2026-12-01 ("könne wir dungeons und raids auch so machen") mit Bildern; die Entscheidungen der Spec vom
2026-12-02.
**Durchgesetzt durch:** `tests/test_dungeon_table.lua` (Köpfe, Plakette hinter dem Namen, Zugang unter seinem Kopf),
`tests/test_dungeons_page.lua` (Tooltip, "NEU", Quests, Zugang), `tests/test_raid_journal.lua` (Stufe, Farben, Plaketten,
Zugang, Tooltip, ein Punkt am Satzende), `tests/test_journal_parts.lua` (X und Haken mit dem Schlüssel).

## D-186 Ausrüstungsplaner: Platz-Filter über der Liste, alle Plätze nach Platz, "BiS" beim besten

**Datum:** 2026-12-02
**Entscheidung:** Teil 3 der Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` (F-252) ergänzt den Planer von D-77/D-80
(Maße in `T.PLANNER`):
- **Platz-Filter:** Auf dem Reiter Vorschläge (nicht beim Suchen, nicht bei den Sets der Leiste) steht über der Liste eine
  Zeile: "Alle", dann je Platz das leere Platzbild des Charakterfensters (`SLOT_ART`), ein Symbol für beide Ringe und
  eines für beide Schmuckstücke (15). Der gewählte Platz hat einen Goldrand, die anderen sind blasser (`SLOTS_DIM`); in
  einem schmalen Fenster werden die Symbole kleiner (`SLOTS_ICON` bis `SLOTS_MIN`). Die Liste beginnt eine Zeile tiefer.
  Ein Klick auf ein Symbol wählt den Platz wie ein Klick am Modell; beim Ring- oder Schmucksymbol bleibt der zweite Ring
  oder das zweite Schmuckstück gewählt, wenn es das schon war.
- **Alle Plätze:** "Alle" setzt `settings.bis.slotFilter = "all"`: die Liste zeigt je Platz einen Kopf (Platzbild im
  Goldring, Name, "Klick: nur dieser Platz") und darunter die `ALL_N` (3) besten Items der Stufenauswahl; ein Klick
  auf ein Item macht es zur eigenen Wahl dieses Platzes (bei Ringen und Schmuck der erste). Ein Klick auf einen Kopf,
  einen Platz am Modell, ein Symbol oder einen Platz im Reiter Ziele nimmt den Filter wieder weg. Kein "Alle Plätze ▾"
  als Auswahl (wie in der Spec gezeichnet): "Alle" und die Symbole sagen dasselbe in einer Zeile.
- **BiS:** Das beste Item eines Platzes auf der Stufenauswahl (das erste der Rangliste, das kein epischer Weltdrop ist:
  der ist nie ein Ziel, D-59 Nachtrag) trägt "BiS" in Gold vor seiner Zeile ("BiS · Stufe 58 · Stratholme - Baron
  Totenschwur"), in beiden Ansichten.
- **Schon da:** Name, Stufe und die Spezialisierung als Auswahl über dem Modell, der Qualitätsrand der Plätze, das "+"
  eines Platzes ohne Verzauberung, je Zeile Zuwachs in Prozent, Symbol der Quellart und Stern (F-149, D-80); die Spec
  wollte sie, sie bleiben, wie sie sind. Die Reiter bleiben (Entscheidung 5 der Spec).
**Grund:** Nutzer 2026-12-01 ("könnne wir ausrüstung auch mehr so aussehen lass alles ordenlicher übersichtlicher") mit
Bildern; die Entscheidungen der Spec vom 2026-12-02; Nutzer 2026-12-02 "Erst Teil 3 bauen".
**Durchgesetzt durch:** `tests/test_gear_planner.lua` (die Zeile über der Liste, der Goldrand, "Alle" mit 15 Köpfen,
Kopf-Klick, Ring-Symbol, "BiS", die Liste eine Zeile tiefer), die Layoutregeln (Aufnahme `planner`).

## D-187 Quests als eigenes Modul "Amisia: Quests", standardmäßig aus

**Datum:** 2026-12-02
**Entscheidung:** Teil 4 der Spec `docs/specs/2026-12-01-uebersichtlichere-seiten.md` (F-253) ändert D-158: Amisia hat
fünf Teile; der fünfte ist **Quests** `Amisia_Quests/` (nur Forever, `## DefaultState: disabled` wie die anderen
Module, Symbol `Amisia_Quests.tga` mit einer Schriftrolle).
- **Was hinzieht:** die Seite Quests (`UI/Pages/Quests.lua`), der Quest-Tracker `Gear/Quests.lua`, die Quest-Items mit
  ihrem Fenster (`Gear/QuestItems.lua`, `Gear/QuestItemsWindow.lua`), der Quest-Start (`Gear/QuestStart.lua`) und ihre
  Daten (`Data/QuestData.lua`, `Data/QuestItemData.lua`); die Pfade im Ordner bleiben, die englischen Texte nur dieser
  Dateien stehen in `Locales/enUS_quests.lua`.
- **Was bleibt:** Dungeons & Raids zeigt die Dungeon-Quests je Dungeon weiter, mit Fraktion, Klasse, Volk und Beruf:
  diese Fakten stehen in `Amisia_Dungeons/Gear/QuestFacts.lua` (`ns.QuestFacts`, `ns.QuestOpts`); ohne das Modul feuert
  sie `QUESTS_CHANGED` selbst (die Questgeber auf der Karte hören darauf). Die Einstellungen der Dungeon-Quests
  (`quests.groupShare`, `quests.hideDone`) stehen im neuen Abschnitt "Dungeon-Quests" (`dungeonquests`) von
  Dungeons & Raids, die Schlüssel bleiben; der Abschnitt `quests` hat nur noch `quests.enabled`.
- **Braucht Dungeons & Raids:** `## Dependencies: Amisia, Amisia_Dungeons`; der Client lädt Quests nur mit Dungeons & Raids.
  Darum darf Quests den Code von Dungeons & Raids ohne Abfrage nutzen (`tools/modules.py`, `DEPENDS`), sonst gilt die
  Richtung von D-130 weiter. Der Kern wartet nicht auf Quests, wenn Dungeons & Raids nicht lädt; die Zeile "Quests" im
  Abschnitt Module sagt dann "braucht Dungeons & Raids".
- **Versions-Hallo:** Buchstabe `q` (`rgdtq` alle); die Seite Amisia-Versionen zeigt Quests mit dem Symbol seiner Seite
  (es hat keinen eigenen Reiter), vier Symbole passen in die Spalte. Ein Hallo von vor 2.122.0 nennt kein `q`: diese
  Versionen hatten die Quests in Dungeons & Raids.
- **Am PC:** nach dem Release einmal `tools/install_junctions.ps1` als Administrator (Verknüpfung `Amisia_Quests` in
  `_forever_`), dann WoW ganz neu starten (ein neuer Addon-Ordner und ein neues Symbol kommen nicht mit `/reload`).
**Grund:** Nutzer 2026-12-01 ("quest ein eigenes modul und standart mäßig aus"); die Entscheidungen der Spec vom
2026-12-02; Nutzer 2026-12-02 "Erst Teil 4 bauen".
**Durchgesetzt durch:** `tools/tests/test_module_deps.py` (`DEPENDS`, Quests nutzt Dungeons & Raids, Texte der
Abhängigen), `tools/tests/test_contracts.py::test_the_toc_loads_the_forever_parts_on_forever_only` (die Dependencies),
`tests/test_without_quests.lua` (jede Seite ohne das Modul, die Dungeon-Quests bleiben), `tests/test_without_dungeons.lua`
(ohne Dungeons & Raids auch ohne Quests), `tests/test_module_load.lua` (Fall 9), `tests/test_modules.lua` (die Zeile, "braucht"),
`tests/test_version.lua` (`rgdtq`), `tests/test_versions_page.lua` (das vierte Symbol).

## D-188 Ausrüstungsplaner für eine andere Klasse, in einem Plan-Bereich

**Datum:** 2026-12-02
**Entscheidung:** Der Ausrüstungsplaner plant auch für eine andere Klasse (F-257, Spec
`docs/specs/2026-12-02-planer-andere-klasse.md`).
- **Wo:** Ein Klick auf den eigenen Namen oben links (oder seinen Pfeil) zeigt "Meine (Name)" und die acht anderen Klassen in
  ihren Farben; die eigene Klasse steht nicht in der Liste, ihr Plan ist der eigene. Die Spezialisierung daneben zeigt die
  Specs der gewählten Klasse (ohne "aus den Talenten"). Gewählt bleibt die Klasse nur im Speicher: nach `/reload` und wenn
  eine andere Stelle den Planer öffnet (`ns.ShowPlanner`) wieder der eigene Charakter.
- **Rechnung:** `ns.BisWithPlan(class, level, fn)` öffnet einen Bereich, in dem `ns.BisOpts`, `ns.BisSpec`, die Wahlen
  (`ns.BisPick`, `ns.BisSetPick`, `ns.BisSetPicks`, `ns.BisCanPick`), der Waffenplan und die Ziele (`ns.BisTargets`) die
  Klasse auf der Obergrenze des Stufenbereichs meinen: eigene Fraktion und Quellenschalter, alle Berufe, keine
  Ausschlüsse, kein Spielstil, keine Trefferobergrenze, kein Modell (es liest den eigenen Charakterbogen). Die Wahlen
  der Klasse stehen für das, was sie "trägt": gegen sie zählt der Zuwachs, in der Liste heißen sie "gewählt"; Taschen
  und Bank hat ein Plan nicht. Nur der Planer öffnet den Bereich (seine Seite, seine Klicks, Menüs und Vorlagen,
  `ns.BisPlanBound` für Antworten und Fenster, die später kommen); Tooltips, Beute-Hinweis und die Seite Ausrüstung
  laufen außerhalb und sehen den eigenen Charakter. Eine Änderung im Bereich feuert `BIS_PLAN_CHANGED` (nur der
  Planer hört es), nie `BIS_CHANGED`.
- **Gespeichert:** `AmisiaDB.bis.plans[CLASS] = { spec, plan, pick }` für alle Charaktere des Accounts (wie
  `bis.chars[name].pick` gebaut).
- **Was im Plan fehlt:** Ziele und Wunschliste (grau, "Nur für deinen Charakter."), die Wertung unter dem Modell, der
  Schalter Ziele | Angelegt | Wunsch, die Verzauberungs-Quadrate, die Sterne, das Rechtsklick-Menü, Spielstil und Gewichte
  unter "Optionen". Das Modell trägt nur die Ziele des Plans. Die Vorlagen gehen und füllen die Wahlen des Plans.
**Grund:** Nutzer 2026-12-02 ("können wir hier die ganzen klassen auswählen", "Andere Klasse planen"), Spec freigegeben
mit "Passt, so bauen".
**Durchgesetzt durch:** `tests/test_planner_class.lua` (Menü, Plan, Wahl, eigene Wahl unverändert, Vorlage, X, zurück,
Twink, Magier ohne Platte, Migration), `tests/test_gear_planner.lua` (der Kopf mit Pfeil).

## D-189 Einstellungen: die Reiter wieder von A bis Z

**Datum:** 2026-12-02
**Entscheidung:** Ändert D-166 (nur die Reihenfolge der Reiter). Die Reiter unter "Einstellungen" stehen nach ihrem
Namen in der gezeigten Sprache von A bis Z, Umlaute wie ihr Vokal (`ns.Fold`): auf Deutsch Allgemein, Ausrüstung,
Berufe, Dungeons & Raids, Gilde, Raid, Talente. Die Abschnitte in einem Reiter bleiben in ihrer `order`, und welcher
Abschnitt in welchem Reiter steht, bleibt wie in D-166.
**Grund:** Nutzer 2026-12-02 ("können wir das nach dem alphabet sortieren die einstellungenen").
**Durchgesetzt durch:** `tests/test_settings_pages.lua` (die Seitenleiste), `tests/test_style.lua` (die Leisten aller
Reiter).

## D-190 Ausrüstungsplaner: Klassen-Wappen statt der Platz-Leiste

**Datum:** 2026-12-02
**Entscheidung:** Ändert D-186 und ergänzt D-188. Die Reihe über der Liste (Reiter Vorschläge) zeigt keine Symbole je
Platz mehr, sondern die neun Klassen-Wappen (die runden Klassensymbole des Clients, `W.SetClassIcon`): die eigene
Klasse vorne, die übrigen in der Reihenfolge der Seite Talente, das gezeigte Wappen mit Goldrand, die anderen blasser.
Ein Klick plant für diese Klasse (D-188), das eigene Wappen zeigt wieder den eigenen Charakter. "Alle Plätze" steht am
rechten Ende derselben Reihe; ein zweiter Klick zeigt wieder den gewählten Platz. Einen Platz wählt man am Modell (oder
mit dem Kopf einer Gruppe in "Alle Plätze"). Die Wahl über den eigenen Namen bleibt.
**Grund:** Nutzer 2026-12-02 ("warum sind die klassen nicht in roten bereich", "Klassen-Wappen dazu", "ich will die slot
bar nicht").
**Durchgesetzt durch:** `tests/test_gear_planner.lua` (die Reihe, "Alle Plätze", die Plätze am Modell),
`tests/test_planner_class.lua` (das Wappen des Magiers).

## D-191 Berufs-Abklingzeiten: Dedicated Study und fehlende Materialien

**Datum:** 2026-12-04
**Entscheidung:** Ergänzt D-163 und D-175. (1) Neben den Rezepten mit Abklingzeit zeigt der Reiter Abklingzeiten Zauber
mit Abklingzeit, die kein Rezept sind, zuerst Forevers Berufs-Vermächtnistalent "Dedicated Study": `build_professions.py`
nimmt aus den Client-Tabellen den Zauber dieses englischen Namens mit einer Abklingzeit ab einer Stunde
(`SELF_COOLDOWN_NAMES`) und schreibt ihn mit `:s` in `ns.PROF_COOLDOWNS` ("category:hours:s"), nie in `CD` (kein
Schritt der Route). Ein Charakter hat die Zeile, wenn `IsPlayerSpell` ihn kennt; den Namen nennt der Client. Glocke,
Meldung und Login-Zeile wie bei Transmutation; nie in `PC` an die Gilde (niemand kann es für einen anderen nutzen), und
ein gehörtes `PC`, das ihn nennt, wird ganz verworfen. (2) Eine eigene Zeile nennt, was ihrem Rezept fehlt: die Reagenzien
aus `ns.PROF_CD_REAGENTS` (das `G` der Rezepte mit Abklingzeit, außerhalb der faulen Tabelle, D-28) gegen Taschen und
Bank, ein Twink mit dem, was er zuletzt gezählt hat (`prof.bags`); hat er ein Material nie gezählt, steht nichts statt
einer falschen Angabe. Es steht rot in der Zeile statt des letzten Rezepts, mit "hast / brauchst" im Tooltip, in der
Login-Zeile und in der Meldung. Bei Transmutationen zählt das zuletzt hergestellte Rezept. (3) Die Login-Zeile kommt
schon bei jedem frischen Login (nicht nach `/reload`, D-175): nichts Neues.
**Grund:** Nutzer 2026-12-04 ("können wir das machen", "Ja, beides bauen").
**Durchgesetzt durch:** `tests/test_prof_cooldowns_study.lua`, `tests/test_prof_cooldowns_page.lua`,
`tools/tests/test_build_professions.py` (`SELF`, `CDR`, die ausgelieferten Tabellen).

## D-192 Raidbilder: Kompendiumbild, Ersatzbild eines verwandten Orts

**Datum:** 2026-12-04
**Entscheidung:** Ergänzt die Dungeonbilder aus Map und LoadingScreens (`build_dungeonart.py`). Die Raidliste zeigte für
alle drei Raids dasselbe Bild: Onyxias Hort hat im Client nur den allgemeinen Raid-Ladebildschirm, und die Map-Zeilen von
Barrow Deeps (3052) und Hyjal Summit (2981) fehlen in den Tabellen, solange der Client sie vor dem Start am 2026-12-09
verschlüsselt. `ns.Dungeons.Art` wählt jetzt in dieser Reihenfolge: (1) der eigene Ladebildschirm, wenn er nicht der
allgemeine seiner Art ist; (2) das erste Bild des Dungeonkompendiums des Clients aus der Handliste `JOURNAL` des Builders
(`DUNGEON_ART.J`: das Vorschaubild `UI-EJ-DUNGEONBUTTON-*`, Art "b", dann das Lore-Bild `UI-EJ-LoreBg-*`, Art "l"), das
`GetFileIDFromPath` findet, je Sitzung gemerkt; (3) der eigene, auch allgemeine Ladebildschirm; (4) der Ladebildschirm
eines verwandten Orts aus `STAND_IN` (`DUNGEON_ART.S`: Barrow Deeps der der Starfall Barrow Den, Map 2817, Hyjal Summit
der von Kalimdor, Map 1), nur solange die Tabellen keinen eigenen zeigen; (5) der allgemeine. Die Dateinamen des
Kompendiums sind nicht aus einer Tabelle (JournalInstance fehlt dem Forever-Client auf wago.tools); eine Datei, die der
Client nicht hat, wird übersprungen, und `/amisia selbsttest` nennt je Raid, welches Bild er zeigt ("Raidbilder"), damit
falsche Namen auffallen. Keine Bilddatei kommt ins Addon, der Client zeichnet seine eigenen.
**Grund:** Nutzer 2026-12-04 ("für jeden raid das richtige passende bild finden").
**Durchgesetzt durch:** `tests/test_dungeon_journal.lua` (Reihenfolge, Ausschnitt der Arten "b" und "l"),
`tools/tests/test_build_dungeonart.py` (`test_a_stand_in_screen_for_a_dungeon_the_tables_lack`,
`test_the_journal_pictures_are_rendered_per_raid`).

## D-193 Bossporträts: das runde Bild des Clients statt des Modells

**Datum:** 2026-12-04
**Entscheidung:** Ein Bossporträt (`W.Portrait`/`W.SetPortrait`: Bosslisten der Seiten Dungeons und Raids, Teilansichten,
das Fenster "Lauf-Zeiten" und jetzt auch der Boss rechts im Kopfbild eines Dungeons) zeigt das runde Bild, das der Client
wie im Zielfenster aus der Anzeige-ID malt (`SetPortraitTextureFromCreatureDisplayID`), mit runder Maske im goldenen Ring.
Die Anzeige-ID liest ein eigenes, 1 px großes Modell außerhalb des Bildschirms: `SetCreature(npc)`, dann `GetDisplayInfo`
sofort, bei `OnModelLoaded` oder alle `T.DBOSS.PROBE_STEP` s bis `PROBE_TRIES` Mal (für nie gesehene Kreaturen belegt,
D-104). Je NPC wird einmal je Sitzung gefragt; bis dahin und ohne ID zeigt das Porträt den Totenkopf. Ein Client ohne
die Funktion zeigt weiter das Modell, jetzt so eingerückt (`MODEL_INSET`), dass sein Quadrat im Kreis bleibt. Keine Daten
von außen: die IDs kommen aus dem Client.
Nachtrag 2026-12-04 (Nutzer: "check überall ob das icon stimmt"): alle 263 Bosse der Dungeondaten gegen den Namen
geprüft, den der Client zu ihrer NPC-Nummer nennt (Scan-Archiv deDE). Wo der Name abweicht, ist die Nummer trotzdem die
richtige, das bestätigt AllTheThings über die Begegnungs-ID (Encounter "The Butcher" = NPC 250660 "The Baron",
"Mana Elemental" = 246016 "Arcanic Enigma", "Infurnus" = 261316 Magmatus, "Plunder" = 261311). Ohne Nummer war nur
Lady Illucia Barov (Scholomance; bei AllTheThings nur in einer crs-Liste, vom Scan nie gefragt): `build_dungeons.py`
nimmt jetzt die NPC-Namen der beobachteten Kills der Gilde (`tools/drop_obs.json` `npc`, `add_drop_names`) als
Scanzeilen dazu, wo der Scan keine hat, und findet sie so (10502). Barrow Deeps und Hyjal Summit sind vor dem
09.12. im Client verschlüsselt und nicht prüfbar; "Time-Lost Battalion" ist eine Gruppe ohne eigenen NPC.
**Grund:** Nutzer 2026-12-04 mit Bild von Onyxia ("alle bilder von allen bossen perfect und richtig ... sauber also rund",
"alle dungeons bosse auch"): das Modell ist ein Quadrat, das über den Ring ragte, und seine Porträtkamera zeigte bei
großen Kreaturen falsche Teile (Onyxias Klaue über der Plakette).
**Folge:** `W.DimPortrait` macht Bild und Totenkopf grau und blass (ein Modell nur blass, wie bisher). Das Kopfbild hat
kein eigenes `PlayerModel` mehr, sondern `a.port` (`T.DBOSS.ART_PORT_GAP`).
Nachtrag 2026-12-04 (2.125.2 im Spiel, Bild des Nutzers: Onyxia mit dem Gesicht eines Orks): ein Hilfsmodell wurde für
den nächsten Boss wieder benutzt, der Client behält nach `ClearModel` aber die Anzeige-ID des vorigen, und solange die
neue Kreatur noch lädt, nannte `GetDisplayInfo` die alte. Ein Hilfsmodell kommt deshalb nur zurück in den Vorrat, wenn es
nach `ClearModel` keine ID mehr nennt; sonst nimmt der nächste Boss ein neues. `/amisia selbsttest` nennt unter
"Bossbilder" (`W.PortraitLog`) je gelerntem NPC die ID, die Zahl der Nachfragen und "*" für ein wieder benutztes Modell.
**Durchgesetzt durch:** `tests/test_portrait_face.lua` (sofort, spät, bei OnModelLoaded, einmal je NPC, ohne ID, das alte ID behaltende Modell, die Selbsttest-Zeile,
abgelehnt, abgeblendet), `tests/test_portrait_load.lua` (der Weg ohne Bilder), `tests/test_dungeon_journal.lua` (das
Kopfbild), `tools/tests/test_build_dungeons.py` (`test_observed_kill_names_fill_a_boss_npc_no_other_source_names`,
`test_every_boss_of_the_committed_facts_has_its_npc`).

## D-194 Beute-Liste: lokal, nur echte Beute ab Selten, Boss aus dem letzten Kill

**Datum:** 2026-12-04
**Entscheidung:** Die Seite "Beute" (F-261, Spec `docs/specs/2026-12-04-beute-liste.md`) schreibt jede Beutezeile im Chat
mit einem Item ab Qualität Selten mit (ohne `ns.IGNORE`), unabhängig von der Raid-Aufnahme, wo `record.lootLog` es sagt
("raid" ab Werk, "dungeon", "always"). Nur die Zeilen "erhält Beute" des Clients zählen, nie die "bekommt"-Zeilen von
Questbelohnungen, Käufen oder Herstellen; geheime Zeilen (Bosskampf auf Forever) werden übersprungen. Der Boss ist der
letzte Kill (ENCOUNTER_END mit Erfolg, BOSS_KILL) derselben Instanz, höchstens 300 s vorher, sonst keiner. Die Liste
(`AmisiaDB.lootLog`) behält 200 Einträge, bleibt lokal und wird nie gesendet; CSV gibt es als Feld zum Kopieren.
**Grund:** Nutzer 2026-12-04 mit dem Bild eines anderen Addons ("können wir das bei uns auch einbauen", "Ja, Spec +
bauen"). Ohne Grünes und Questbelohnungen füllt auch "Immer" die 200 Plätze nur mit Items, nach denen jemand fragt; ein
Abgleich brächte eine Nachricht und Vertrauensfragen für eine Liste, die jeder selbst sieht. Ein Addon kann keine
Datei schreiben.
**Folge:** Ein Item, das ein Plündermeister mehr als fünf Minuten nach dem Kill vergibt, steht ohne Boss (mit der
Instanz grau). Die Raid-Aufnahme und das Raid-Archiv bleiben, wie sie sind.
**Durchgesetzt durch:** `tests/test_loot_log.lua` (Orte je Einstellung, Boss und Zeitfenster, keine grünen,
geschobenen, Entzauberungs- und geheimen Zeilen, Deckel, Formen der gespeicherten Liste, Suche, Qualität, CSV, Leeren).

## D-195 Kein eigener Layer-Teil mehr: das meistgenutzte Layer-Addon macht das

**Datum:** 2026-12-04
**Entscheidung:** Amisia hat keinen Layer-Teil mehr. Entfernt sind das Erkennen des Layers aus Kreatur-GUIDs, das
Fenster "Layer" mit Chip und Leiste, "Layer wechseln" und "Helfen" in der Gilde und in der Zone, das Sprechen des
Formats des meistgenutzten Layer-Addons, die Layer-Prüfung des Selbsttests, die Tastenbelegung "Layer wechseln"
(`Bindings.xml`) und die Einstellungsabschnitte `layer` und `layerview`. Die Nachrichten `YQ`, `YA`, `YI`, `ZQ` und
`ZA` und der dritte Präfix in Klartext (`ns.CommPlainPrefix`, `ns.CommSendPlain`) gibt es nicht mehr; ältere Clients
schicken sie noch eine Weile, neue verwerfen sie still als unbekannte Art. Der Migrationsschritt 11 löscht beim Laden
`layerAsked`, `layerCap`, `layerHelp`, `layerHosts`, `layerOwn`, `layerSeen` und die gespeicherten Layer-Einstellungen
und Fensterplätze. Wer Layer wechseln will, installiert das Layer-Addon selbst; Amisia nennt es nirgends (D-05) und
übernimmt keinen Code (es steht unter "All Rights Reserved", D-04, D-157). Das beendet D-117, D-124, D-139, D-141,
D-145, D-146, D-159 und D-172; die Features F-185, F-191, F-192, F-204, F-214, F-216, F-220, F-221 und F-229 sind
entfernt.
**Grund:** Nutzer 2026-12-04: "können wir unseren [Layer-Wechsel] entfernen und den original [Layer-Wechsel] miteinbinen einfach" (der Name des anderen Addons ersetzt, D-05);
auf die Antwort, dass Einbinden die Lizenz nicht erlaubt: "Alles entfernen". Zwei Layer-Addons nebeneinander fragen
und helfen doppelt; das Original wird von den meisten Spielern ohnehin genutzt und folgt den Änderungen des Spiels.
**Folge:** Fast 5000 Zeilen und elf Testdateien weniger. Gildenmitglieder ohne das andere Addon können über Amisia
keinen Layer mehr wechseln. Die Specs der Layer-Features unter `docs/specs` bleiben als Geschichte.
**Durchgesetzt durch:** `tools/tests/test_contracts.py` (kein Code spricht mehr Klartext auf einem fremden Präfix,
keine Zeile nennt das andere Addon), `tests/test_migrate.lua` (Schritt 11).

## D-196 Dungeon-Karten als Start, Währungen der Dungeons im Spiel gelernt

**Datum:** 2026-12-04
**Entscheidung:** Die Seite Dungeons zeigt die Dungeons zuerst als Bildkarten (F-265, Spec
`docs/specs/2026-12-04-dungeon-karten.md`); die Tabelle (F-148, F-251) bleibt einen Klick entfernt und gemerkt in
`settings.bis.dview`. Je Karte: die Schlüssel oben rechts (grau, solange einer fehlt), die offenen Quests unten
rechts, die Währungen des Dungeons oben links. Die Dungeon-Ansicht hat ein Auswahlfeld aller Dungeons in drei
Stufenspalten. Welche Währung ein Dungeon gibt, lernt Amisia nur im Spiel: eine Währung, die der eigene Charakter in
einem 5er-Dungeon bekommt (`CURRENCY_DISPLAY_UPDATE` mit einem Plus oder die eigene Zeile `CHAT_MSG_CURRENCY` mit
dem Link), wird nach 3 Sekunden für diesen Dungeon behalten, außer eine Quest wurde 3 Sekunden davor oder danach
abgegeben oder das Belohnungsfenster ist offen; auf einer Karte mehrerer Dungeons nur, wenn der Teil sicher ist (wie
bei den Rare-Mobs, D-169). `AmisiaDB.coins` (8 je Dungeon, 80 Dungeons) wird nie gesendet; `build.py data` trägt es in
`tools/coin_obs.json` (für immer) und als `coins` in `Data/DungeonData.lua`.
**Grund:** Nutzer 2026-12-04 mit Bildern eines anderen Addons ("so ein dropt down bei inis und alle inis wo man die
sachen ... bekommt ... hervorgehoben", "auch so die anzeige machen ... wie viel qs es gibt und auch die key"), auf den
Vorschlag "Ja, alles so". Keine erlaubte Quelle sagt, wo der Lorenhallreal fällt (Wowhead nie, D-03); was der eigene
Charakter erlebt, ist sicher. Ein Raster aus Bildern zeigt Schlüssel und Quests auf einen Blick; wer Zonen und
Wegpunkte vergleicht, nimmt die Tabelle.
**Folge:** Bis ein Charakter einen Dungeon mit Währung läuft, tragen die Karten keine Münze. Ein Hinweis auf
Schlossknacken fehlt, weil die Daten nicht sicher sagen, welche Tür ein Schurke öffnet.
**Durchgesetzt durch:** `tests/test_dungeon_cards.lua` (Form der Liste, Lernen nur drinnen, kein Minus, keine Quest,
Chatzeile, Karten, Flügel, Schlüssel, Auswahlfeld, Ansichten), `tools/tests/test_build_dungeons.py` (`learned_coins`,
`add_learned_coins`).

## D-197 Eigene Abklingzeiten: GUID und letzte Lesung, alte Charaktere altern heraus

**Datum:** 2026-12-05
**Entscheidung:** Ergänzt D-163 und D-175. Ein Eintrag in `prof.cd` merkt sich die GUID des Charakters (`guid`) und
den Zeitpunkt der letzten Lesung (`seen`, bei jedem `PC.ReadOwn`). Nennt der Client unter demselben Namen eine andere
GUID (gelöscht und neu angelegt, ein anderer auf den Namen umbenannt), beginnt der Eintrag neu: Realm und Fraktion
bleiben, die alten Zeilen und die ausgeschalteten Hinweise dieses Namens (`prof.cdMute`) gehen. Die Prüfung beim Laden
löscht einen Eintrag, der seit 30 Tagen nicht gelesen wurde und dessen Zeilen alle bereit sind, nie den gespielten
Charakter; ein Eintrag einer älteren Version ohne `seen` bekommt einmal "jetzt" und altert von da an. Über 50 Einträgen
bleiben die neuesten nach `seen` (der gespielte immer), nicht mehr die ersten nach Name.
**Grund:** Prüfung 2026-12-05: `prof.cd` war nur nach Namen geführt; ein gelöschter, umbenannter, transferierter oder
nie mehr eingeloggter Charakter blieb für immer, zeigte seine abgelaufenen Zeilen als "bereit" unter Berufe >
Abklingzeiten und in der Login-Zeile und verdeckte den Namen in der Gildenliste; die Grenze von 50 schnitt nach dem
Alphabet statt nach dem Alter.
**Folge:** Neue Felder `guid` und `seen` in `prof.cd` (nie gesendet). Ein Twink, der 30 Tage nicht eingeloggt war,
verschwindet aus der Liste, bis er wieder eingeloggt wird; eine noch laufende Abklingzeit hält ihn.
**Durchgesetzt durch:** `tests/test_prof_cooldowns_age.lua` (GUID und `seen` beim Lesen, neue GUID -> neuer Eintrag
ohne Hinweis-Sperren, 30 Tage und alles bereit, Eintrag ohne `seen`, gespielter Charakter, `seen` aus der Zukunft,
Grenze nach `seen`).
Nachtrag 2026-12-05 (Spiel: "Engagiertes Studium ist bereit" mit noch 7 Stunden): Eine Abklingzeit endet nie früher. Sagt
der Client "bereit" (Start 0), obwohl die gespeicherte Bereit-Zeit mehr als `LIM.early` (300 s) entfernt ist, gilt das als
keine Antwort; nur für die Zeile, deren Zauber gerade gewirkt wurde, zählt es. Eine Antwort mit `enabled` 0 / `isEnabled`
false (der Zauber ist aktiv, seine Abklingzeit hat noch nicht begonnen) sagt ebenfalls nichts. Eine längere Antwort gilt
weiter sofort. Durchgesetzt durch `tests/test_prof_cooldowns_study.lua` und `tests/test_prof_cooldowns.lua`.

## D-198 Quest-Stufen: erst das Spiel, dann QuestieDB, dann AllTheThings

**Datum:** 2026-12-05
**Entscheidung:** `tools/build_quests.py` (`Amisia_Quests/Data/QuestData.lua`) und `tools/build_dungeonquests.py`
(`Amisia/Data/DungeonQuestData.lua`) lesen über `tools/questie_data.quest_levels()` die Quest-Stufe (`questLevel`)
und die Mindeststufe (`requiredLevel`) aus QuestieDB (D-157; `--questie DIR`, `""` keine, mit `--json` keine). Für
die Quest-Stufe gilt: was der eigene Sammler oder der Quest-Scan im Spiel gesehen hat, bleibt; sonst QuestieDB; sonst
AllTheThings. Die Mindeststufe (das Spiel liefert keine an die Daten) nimmt QuestieDB vor AllTheThings, eine 0 wird
gefüllt. Beide Builds schreiben die gefüllten und geänderten Stufen ins Log (die Dungeon-Quests auch, wo das Spiel
von QuestieDB abweicht); der Kopf beider Dateien nennt QuestieDB, `Amisia/LICENSES/THIRD-PARTY.md` beide Dateien.
**Grund:** Prüfung 2026-12-05: in `QuestData.lua` wichen 73 Mindeststufen von QuestieDB ab (299 "Uncovering the Past"
22 statt 25), 155 waren 0; in `DungeonQuestData.lua` 47 Mindeststufen, 28 Quest-Stufen 0 (1193, 5063: 60). Die
Stufen von AllTheThings sind oft geschätzt; QuestieDB übernimmt die Stufen des Clients. Das Spiel selbst bleibt die
Wahrheit.
**Folge:** Erster Bau (QuestieDB 0288caa3f1): `QuestData.lua` 155 Mindeststufen gefüllt, 73 geändert;
`DungeonQuestData.lua` 15 Mindeststufen gefüllt, 32 geändert, 28 Quest-Stufen gefüllt, 4 Quest-Stufen des Spiels
behalten (544, 968, 8410, 8417). Ohne QuestieDB-Download bleiben die Stufen wie vorher (mit Hinweis).
**Durchgesetzt durch:** `tools/tests/test_build_quests.py`, `tools/tests/test_build_dungeonquests.py`
(`apply_questie`), `tools/tests/test_questie_data.py` (`quest_levels`),
`tools/tests/test_contracts.py::test_questie_data_only_through_its_reader`.

## D-199 Zugang mit Schritten: Questgeber, Orte, Wegpunkt und Weltkarte

**Datum:** 2026-12-05
**Entscheidung:** Spec `docs/specs/2026-12-05-zugang-schritte.md` (F-266), Antworten des Nutzers vom 2026-12-05.
- **Daten:** `tools/forever_dungeon_keys.json` führt je Schlüssel `opens` (Textschlüssel), `one` (einer der Gruppe
  reicht; ohne Feld bei einer Einstimmung nein, sonst ja) und `steps` oder `stepsA`/`stepsH`; `quests*` entfallen. Ein
  Schritt ist eine Quest (`quest`, eine Liste heißt "eine von") oder eine Handlung ohne Quest (`title`, Boss besiegen,
  Truhe öffnen, am Lavasee schmieden), jeder mit `desc`; `npc`/`object`, `item`, `inside`.
- **Quellen-Regel:** Ketten, Fraktion, Questgeber, NPCs, Objekte und ihre Orte nur aus QuestieDB (D-157), gelesen von
  `tools/questie_data.py places()` aus dem Cache, nie übers Netz; `tools/build_dungeons.py --wago` prüft sie (jede Quest,
  jeder NPC und jedes Objekt in QuestieDB, Fraktion zur Liste, Kette in Vorquest-Reihenfolge; ein Bruch bricht ab) und
  legt die Orte als `access` in `tools/forever_dungeons_client.json` ab. Ein Spawn -1/-1 ist der Dungeon seines Gebiets
  (`inside`). Wo QuestieDB keinen Ort hat: der Ort der Dungeon-Questdaten, sonst `inside`, sonst "Ort unbekannt".
  Koordinaten von Hand nur, was der Nutzer im Spiel misst (`map`, `x`, `y` mit `src` "ingame:JJJJ-MM-TT"), nie aus
  fremden Seiten (D-03, D-04). Die Zeilen "was tun" sind Amisias eigene Texte (`Amisia_Dungeons/Gear/AccessText.lua`).
- **Anzeige:** der Reiter Zugang (D-72) als Liste gleich hoher Zeilen (`T.DPART.ACCESS`): Kopf je Schlüssel,
  "SO BEKOMMST DU IHN" mit "n/m erledigt", die Schritte der eigenen Fraktion. Haken aus dem Client: ein späterer
  Schritt erledigt oder in der Quest-Log hakt die früheren ab, eine Handlung ist erledigt, sobald ihr Item oder der
  Schlüssel in Taschen, Bank oder Schlüsselbund liegt; der Schlüssel da hakt alle ab. "Eine von" nimmt den nächsten
  Geber. Quest-Schritte mit dem "!" des Clients, Handlungen mit der Raute der Kartenlegende.
- **Wegpunkt und Weltkarte:** Der Pfeil setzt Amisias Ziel und, wo `Map.ClientSafe()` es erlaubt, den Wegpunkt des
  Clients (`ns.MapSetPoint`); die Raute dazu die Weltkarte (`ns.MapShowOnWorldMap`, D-64: der Client öffnet sie
  selbst). Ziel-Schlüssel `Q:<quest>` (der selbst gesehene Name gilt) bzw. `Z:<dungeon>:<item>:<n>`; MapPins.lua zeigt
  `Z:` mit der Raute ohne Rahmen und "Zugang: <Schlüssel>" im Tooltip (keine Schicht aller Schritte, kein Data Provider).
- **Antworten:** (1) Molten Core und Pechschwingenhort bleiben weg, bis die Forever-Fakten sie haben; (2) Hyjal Summit
  und Barrow Deeps behalten "?"; (3) der Altar von Zul steht mit "Ort unbekannt", bis der Nutzer ihn misst; (4) das
  Siegel des Aufstiegs ist für die Obere Schwarzfelsspitze nötig, Quelle "classic", im Spiel zu prüfen; (5) "A Call to
  Arms" ist Schritt 1 als "eine von drei"; (6) Einstimmungen sagen "Eingestimmt"/"Nicht eingestimmt"; (7) Quest-Schritte
  "!", Handlungen Raute.
**Grund:** Nutzer 2026-12-05: für jeden Schlüssel sehen, wie man ihn bekommt, und hinfinden, auch zu einem Schritt
ohne Quest (Lavasee des Feuersprung-Grats).
**Folge:** Kein neuer `AmisiaDB`-Schlüssel, keine Einstellung, keine Nachricht. Ohne QuestieDB-Cache gehen die
Schritte ohne Geber und Ort hinaus (Hinweis im Log). Das Siegel des Aufstiegs (12344) fehlt in ItemSparse des Clients
(2026-12), steht aber in seiner Item-Tabelle; die Prüfung nimmt beide.
**Durchgesetzt durch:** `tools/tests/test_dungeon_keys.py` (Form, Texte, QuestieDB-Kette), `tools/tests/test_build_dungeons.py`
(Schritte aus der Fixture `fixtures/questiedb_keys`, `inside`, `alt`, ohne Cache, Kettenbruch), `tests/test_journal_parts.lua`,
`tests/test_journal_review.lua`, `tests/test_dungeon_cards.lua`, `tests/test_map_pins.lua`, `tests/test_raid_journal.lua`,
`tools/tests/test_contracts.py::test_questie_data_only_through_its_reader`.

## D-200 Abfahrtszeiten aus eigenen Messungen: Periode geliefert, Phase je Realm gemessen oder aus der Gilde

**Datum:** 2026-12-05
**Entscheidung:** Spec `docs/specs/2026-12-05-abfahrtszeiten.md` (F-267), Antworten des Nutzers vom 2026-12-05 (alle
Vorschläge der Spec).
- **Keine Lage der Transporte:** Amisia liest keine Spielobjekte, kein Kampflog und ruft `ClosestGameObjectPosition`
  nicht auf (D-20; der Selbsttest sieht nur nach, ob es die Funktion gibt). Jede Route fährt eine feste Runde: Periode,
  Abfahrt in B nach der in A, Liegezeit in A und in B (Zehntelsekunden); je Realm fehlt nur die Phase (Serverzeit einer
  Abfahrt).
- **Messen:** beim Mitfahren (der Spieler steht, `GetUnitSpeed` 0, nicht `UnitOnTaxi`, nicht `IsFalling`, lebt, und seine
  Position wandert: 3 s Ruhe höchstens 80 Meter von einem Anleger, dann Bewegung, ist eine Abfahrt; Bewegung, dann 3 s
  Ruhe am Anleger, eine Ankunft, gestempelt beim Beginn der Ruhe); eine eigene Laufprobe bricht die Kette; ein
  Ladebildschirm hält die Fahrt; ein Sprung, der Tod, 20 s Ruhe fern jedes Anlegers, 10 Minuten am Anleger oder 2 Minuten
  ohne brauchbare Probe beenden sie. Ein Turm mit zwei Plattformen hat in den Daten einen Punkt: welche Route, sagt die
  Ankunft (statt "der nächste Anleger am Ruheort", das bei einem Punkt nicht trennt). Eine volle Runde ergibt die Runde
  der Route und sagt einmal "Abfahrtszeiten nach X eingemessen."; von Hand "Legt jetzt ab"/"Liegt jetzt an" im Fenster,
  zwei Abfahrten derselben Seite 1 bis 30 Minuten auseinander ergeben die Periode, solange keine bekannt ist.
- **Anzeige (Frage 1):** weiß bis zur Ankunft, grün "legt ab" bis zur Abfahrt, solange das Schiff anliegt; ohne bekannte
  Liegezeit weiß "legt ab" bis zur Abfahrt; "?" ohne Phase oder Runde; "~" grau, wenn die Phase vor dem letzten
  Wochenreset gemessen wurde; eine Phase älter als 7 Tage zählt nicht.
- **Daten (Frage 2):** `tools/forever_transports.json` führt die sieben Routen (`routes`: Schlüssel, Anleger A/B über
  ihr `src`, `aTo`/`bTo` das Ziel, das das andere Ende ist, die Zahlen oder null). `build.py data` (Schritt map) nimmt
  `AmisiaDB.transports.obs` in `tools/transport_archive.json` auf (jede Messung einmal, nichts fällt weg; committen wie
  D-50) und rechnet je Route die Periode (kürzester Abstand zweier Abfahrten einer Seite, dann über die längste Kette
  ganzer Perioden innerhalb 3 s verfeinert), die Abfahrt in B und die Liegezeiten (Mediane); eine Zahl der Handliste
  gewinnt. `Data/MapData.lua` bekommt je Ziel eines Anlegers Route und Seite und `R`; `build_map.py --transports-only`
  schreibt nur T und R neu (die übrigen Quellen bleiben, wie sie sind). Bis der Nutzer die Routen eingemessen hat, misst
  jeder Client selbst (`AmisiaDB.transports.routes`, für alle Realms des Accounts; die gelieferten Zahlen gewinnen).
- **Gilde (Fragen 3, 4):** Teilen standardmäßig an (`map.transportShare`); `ZA` nach einer eigenen Messung (10 Minuten
  je Route) und als Antwort auf `ZQ` (nach 3-15 s, entfällt nach einem gehörten `ZA` gleich neu oder neuer); nur eigene
  Messungen, nichts Gehörtes wird weitergegeben; eine gehörte Phase ersetzt nie eine eigene und eine gehörte nur durch
  eine neuere; plausibel: Route bekannt, Phase höchstens 60 s voraus, Messung höchstens 7 Tage alt, eine mitgeschickte
  Periode höchstens 3 % neben der bekannten. Die Kinds `ZA`/`ZQ` gehörten bis D-195 dem Layer-Teil; dessen Nachrichten
  begannen mit einer Hex-ID, die die Routenprüfung verwirft, und umgekehrt. Ob alle Layer und die Zeit nach einem
  Neustart dieselbe Phase haben, prüft der Nutzer im Spiel; zeigen zwei Layer andere Zeiten, wird `map.transportShare`
  standardmäßig aus.
- **Fenster (Frage 5):** "Abfahrten" (`AmisiaTransportTimer`, `Gear/TransportWindow.lua` statt `UI/`, weil ein Modul nur
  Forever-Teile lädt) standardmäßig an, obwohl die Pins aus sind (D-83); Rechtsklick blendet es aus. **Frage 6:** kein
  Hinweis im Chat oder als Ton vor der Abfahrt.
**Grund:** Nutzer 2026-12-05: am Turm weiß man nicht, ob das Schiff gleich kommt; die Spec-Vorschläge übernommen. Keine
erlaubte Quelle nennt die Perioden der Classic-Routen (Wowhead nie, D-03); was der eigene Client misst, ist sicher.
**Folge:** Neuer Schlüssel `AmisiaDB.transports` (Migrationsschritt 12), drei Einstellungen im Abschnitt `map`, die Fensterlage
`settings.map.transportPos`, die Nachrichten `ZA`/`ZQ` (GUILD). Ohne Messung zeigt alles "?"; erst nach `build.py data` mit
eingemessenen Routen und einem Release reicht eine einzige Abfahrt oder Ankunft. Die Probe läuft draußen alle 2 s, nahe
einem Anleger oder an Bord alle 0,25 s.
**Durchgesetzt durch:** `tests/test_transport_times.lua` (Rechnung über die Periodengrenze, liegt an, unbekannt, unsicher
nach dem Wochenreset; Messung aus gestubbten Positionen, volle Runde, Laufen an Deck, Ladebildschirm, Sprung, Turm mit
zwei Routen, von Hand, eigene schlägt gehörte, `ZA`-Prüfungen, Drossel, keine Weiterleitung, `ZQ`-Antwort entfällt,
Prüfung beim Laden, Schritt 12), `tests/test_transport_window.lua`, `tests/test_map_places.lua` (Doppelzeilen, "?",
Nachzählen), `tools/tests/test_build_map.py` (`test_measurements_join_the_archive_and_give_the_round`,
`test_docks_carry_their_route_and_side`), `tools/tests/test_contracts.py` (Kinds, Schlüssel, Module).

**Nachtrag 2026-12-05 (D-201, F-268 Teil C):** Ohne eigene Messung und ohne Zahl der Handliste liefert `R` die berechnete
Runde von Shortest Path Forever (fünftes Feld `"c"`); die eigene Runde und eine von einem Gildenmitglied mit `ZA`
geschickte Periode ersetzen sie sofort (die 3-%-Prüfung gilt nur gegen gemessene Perioden; die gehörte Periode bleibt
als `AmisiaDB.transports.routes[route].how = "g"` und wird nie weitergeschickt). Die Phase bleibt eigene oder gehörte
Messung.

## D-201 Offene Datenquellen der Community: ForeverDB, Drop Tables, EG Link, Shortest Path Forever

**Datum:** 2026-12-05
**Entscheidung:** Spec `docs/specs/2026-12-05-offene-datenquellen.md` (F-268). Vier Quellen sind zugelassen:
- **ForeverDB-Addon-Daten** (foreverdb.net, GPL-3.0 mit Zusatzbedingung nach §7(b)): die Zeile "-- Data: ForeverDB.net
  (https://foreverdb.net)" bleibt im Kopf jeder Datei, die ihre Daten nutzt, und "Data from ForeverDB.net
  (https://foreverdb.net)" steht dort, wo Amisia Lizenzen und Quellen nennt (`Amisia/LICENSES/THIRD-PARTY.md`); der
  Lizenztext liegt verbatim als `Amisia/LICENSES/ForeverDB-LICENSE.txt` bei. Zeilen mit Classic-Marke (CMaNGOS) sind
  keine Forever-Daten.
- **Forever Drop Tables** (nur die Daten, CC BY-SA 4.0; Quellenangabe "Forever Drop Tables contributors, …", die
  MIT-Notiz von Blackthornes Farmer in `THIRD-PARTY.md`; das Ergebnis unter GPL-3.0, das CC als BY-SA-verträglich führt).
- **EG Link output** (CC BY 4.0; "Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0", mit
  dem Hinweis, dass Amisia die Daten ändert).
- **Shortest Path Forever** (GPL-3.0-or-later): Perioden und Halte der Schiffe und Zeppeline.

Geladen nur von `tools/open_sources.py` (`python3 tools/build.py sources [--only NAME]`) nach
`~/addons/_cache/<quelle>/` mit `_manifest.json` (Datum, URL, Größe, SHA-256, Lizenz, Stand): GET, eine Anfrage nach der
anderen mit 2 s Pause, fester User-Agent, `check_url` lässt nur die vier Pfade von foreverdb.net (und keinen, den dessen
robots.txt sperrt) und Commit, Baum und Blobs der drei GitHub-Repos zu; die SHA-256 des ForeverDB-Manifests und der
git-Hash jedes Blobs werden geprüft, eine unveränderte Datei wird nie wieder geladen. `build.py data` fragt das Netz
nie (D-101); die Builder lesen den Cache nur über die Lesehilfen von `open_sources.py`, und nur die Werkzeuge, die die
Spec nennt. Rangfolge jeder Tatsache: das Spiel selbst und Amisias eigene Beobachtungen (Scan, Sammler,
`tools/drop_obs.json`, `tools/quest_obs.json`, eigene Messungen) zuerst; dann in Forever beobachtete Community-Daten
(ForeverDB-Zeilen "in Forever gesehen", Drop Tables, EG Link) mit ihrer Stichprobe (Kills), nie zu den eigenen oder
untereinander addiert; dann AllTheThings und QuestieDB; Classic-Daten nur als Rückfall, als Classic markiert und nie
als Forever-Rate gezählt; nichts wird erfunden. Shortest-Path-Perioden sind berechnet (Client und CMaNGOS), nie gemessen:
sie füllen nur, was keine eigene Messung hat.
**Grund:** Der Nutzer am 2026-12-05 nach der Quellenrecherche ("Ja, alle vier"): Dropchancen mit Stichprobe, Händlerpreise
mit Ruf, Orte und Fahrpläne, die Amisia selbst noch nicht gemessen hat, aus offenen Quellen unter verträglicher Lizenz.
Everloot kommt nur über Drop Tables herein (die Website sperrt Agenten). Wowhead, MetaForge und Daten ohne Lizenz bleiben
draußen (D-03, D-04).
**Folge:** Erster Lauf 2026-12-05: ForeverDB-Daten 2026-12-05.e9167c3f (Addon 0.86.0, Client 1.60.1.71309), 18
Dateien, 10,2 MB; Drop Tables b3ea6f02c1, 3,6 MB; EG Link 0b2a341c4e, 146 Dateien aus 18 Builds, 48 MB; Shortest Path
Forever 828e9d6d0e, 0,12 MB; 180 Anfragen, ein zweiter Lauf 8. Noch liest kein Builder den Cache: Phase 2 der Spec
(drei Teile: Dropchancen; Händler, Kosten, Ruf, Zugang, Quest-Voraussetzungen; Fahrpläne und Kartenorte) bringt die
Daten in die Dateien und trägt jede Datei unter ihrer Quelle in `THIRD-PARTY.md` ein. D-02 gilt weiter: die Adresse von
foreverdb.net steht nur in der Lizenzdatei, in `THIRD-PARTY.md` und in der Kopfzeile erzeugter Dateien, die deren
Lizenz verlangt, nie als Link, den das Addon zeigt.
**Durchgesetzt durch:** `tools/tests/test_open_sources.py` (URL-Prüfung, robots.txt, Hash, kein zweiter Download, Zip-Filter,
Sandbox), `tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites` (nur ein Lader, nur seine
Adressen, nur die genannten Leser), `tools/tests/test_contracts.py::test_every_generated_file_names_its_generator_and_sources`
(Quellenangabe im Kopf, Datei in `THIRD-PARTY.md`), `tools/tests/test_contracts.py::test_amisia_ships_the_gpl_in_every_folder`
(die Angaben in `THIRD-PARTY.md`), `tools/tests/test_contracts.py::test_no_links_to_fan_sites` (die Adressen nur im Kopf).

**Nachtrag 2026-12-05 (Teil C: Fahrpläne):** Nutzer 2026-12-05 zu den offenen Fragen: berechnete Fahrpläne werden
gezeigt, mit "~" und "berechnet", bis eine Messung sie ersetzt (Frage 3); bei mehreren Quellen gilt die mit den meisten
Belegen, nie ein blinder Mittelwert (Frage 1). Shortest Path Forever `Data/Routes.lua` (Commit `828e9d6d0e`) liefert je
Route Periode und Halte (Ankunft, Abfahrt in ms), aber keine Phase: auch dort stellt erst eine Sichtung im Spiel die Uhr
(`ShortestPathForeverDB.anchors`), es gibt keinen Zeitanker, der über Neustarts hielte. Amisia liefert deshalb nur die
Runde (Periode, Abfahrt in B nach A, beide Liegezeiten, in Zehntelsekunden) als `R = { ..., "c" }` in `Data/MapData.lua`,
nur für Routen ohne eigene Messung und ohne Zahl der Handliste und dann ganz (nie mit gemessenen Zahlen gemischt).
Welche Route welcher Taxipfad ist, steht in `tools/forever_transports.json` (`spf`: OU 302, OG 285, UG 301, RB 241, MT
292, MA 295, AR 293: alle sieben Routen haben einen); die Haltestellen werden den Anlegern über ihre Weltlage zugeordnet
(`tools/open_travel.py`, höchstens 3 % der Zone neben dem Anleger der Handliste; alle sieben liegen 0,2-1,2 % daneben).
ForeverDBs `TravelCommunity.lua` (`tcLinks`) stammt laut Kopf selbst aus Shortest Path Forever, ist also kein zweiter
Beleg: nur Abgleich im Log (mehr als 2 s Abweichung). Im Addon: "~0:45" in der Farbe der Zeit, die graue Zeile endet
"; ~ Runde berechnet", `/amisia abfahrten` sagt "Runde berechnet (~)"; zwei Abfahrten von Hand ersetzen eine
berechnete oder gehörte Periode; eine Ankunft in B auf berechneter Runde bleibt eine Phase in B. Shortest Path Forever
kennt am Anleger Menethil-Nord (MA) auch eine zweite Linie über Southshore (Pfad 11167, drei Halte), die Amisia nicht
führt; ob sie in Forever fährt und die Messung der Route MA stört, prüft der Nutzer im Spiel. Die Kartenorte aus EG Link
`positions`/ForeverDB `NPCs.lua` (zweiter Punkt von Teil C) sind noch nicht eingebaut. Quellenangabe nur in
`LICENSES/THIRD-PARTY.md` und im Kopf von `MapData.lua`, kein Link im Spiel (Frage 4).
**Durchgesetzt durch:** `tools/tests/test_open_travel.py`, `tools/tests/test_build_map.py::test_a_calculated_round_fills_only_a_route_without_one`,
`tools/tests/test_build_map.py::test_the_shipped_map_data_has_the_routes`, `tests/test_transport_times.lua` (berechnete
Runde, gehörte Periode ersetzt sie, nicht weitergeschickt, von Hand, Bericht), `tests/test_transport_window.lua`.

**Nachtrag 2026-12-05 (Teil A: Dropchancen):** Nutzer 2026-12-05 zu den offenen Fragen: je NPC gilt die eine
Community-Quelle mit den meisten Kills, nie addiert (Frage 1); ForeverDB-Classic-Chancen (`c`) stehen grau als
"Classic: ~x %", nur wenn keine Forever-Zahl da ist, und zählen nie als Forever-Rate (Frage 2). `tools/open_drops.py`
liest ForeverDB `Loot.lua` (`f`-Zeilen mit Kills: n = pct x Kills / 100; `h` 1 und Zeilen ohne Kills bleiben draußen),
`Rares.lua` (nur die Classic-Beute: seine `s`-Zahlen nennen keine Kills, zu denen sie gehören), Drop Tables
`shared.json` (Buckets erst addiert) und EG Link `loot.json` aller Forever-Builds (`npc:<id>` und `npc:<id>|quest`, nie
`|group`; dazu die Würfe `rolls` ab Schwelle "Ungewöhnlich" als eigene Quelle `r`, der Boss aus `encounters.json`, nur
bei einem Boss je Begegnung). `build_bis.py` schreibt das Ergebnis, auf die NPCs der Dungeon-Fakten, `EN` und des
Grundstocks und auf die Items des Planers gekürzt, als lazy `DROP_CHANCES` (`OC`, `OX`) in `Data/GearWeights.lua` (die
Spec nannte die Datei; eine eigene Tabelle, damit die Gewichte nicht mitgebaut werden), mit der Quellenangabe jeder
genutzten Quelle im Kopf. Im Addon (`ns.DropRate`): die Kills der Gilde zuerst; unter fünf davon die Community-Zahl
"Community: 9 von 41 Kills (22 %)" (unter fünf Kills "Community: gesehen 2-mal in 3 Kills"), die nur ein Item der
Quelle betrifft (ein Item, das sie nicht zählte, behält die Zahl der Gilde); dann die Chance der Item-Quelle; dann
Classic. Der Name der Quelle steht nicht im Spiel (D-05), der Tooltip sagt "Von anderen Spielern in Forever gezählt,
nicht von der Gilde." Erster Bau: 285 NPCs mit Zahlen (167 Drop Tables, 99 ForeverDB, 19 EG-Link-Würfe), 1474 Items;
Dungeonbosse mit einer Zahl 173 -> 268 von 324, 95 davon nur durch die Community; Raidbosse 0 (die Raids öffnen am
09.12.); 124 Classic-Chancen bei 37 NPCs. `GearWeights.lua` wächst um 26 KB Text, gebaut erst beim ersten Blick auf
eine Chance.
**Durchgesetzt durch:** `tools/tests/test_open_drops.py`, `tools/tests/test_build_bis.py::test_the_community_drop_chances_go_lazy_into_the_weights_file`,
`tools/tests/test_build_bis.py::test_the_committed_drop_chances_name_their_sources`, `tests/test_drops.lua` (Community
statt weniger Gilden-Kills, nie addiert, Classic zuletzt), `tests/test_dungeons.lua` (Raid und Schätzung mit Community
und Classic).

**Nachtrag 2026-12-05 (Teil B: Händler, Kosten, Ruf, Orte der Zugangsschritte, Quest-Voraussetzungen):** Nutzer
2026-12-05 zu den offenen Fragen: je Händler und Item die eine Community-Quelle mit den meisten Belegen, nie addiert
(Frage 1); Classic nie als Forever (Frage 2); Quellenangabe nur in `LICENSES/THIRD-PARTY.md` und im Dateikopf (Frage 4).
`tools/open_world.py` liest EG Link `vendors.json` (je Händler und Item der Eintrag des neuesten Builds; der Preis der
niedrigsten gesehenen Rufstufe, so wie das Spiel ihn dort zeigte; `costItems` als Währungs- und Itemkosten; `sources`
als Belegzahl), ForeverDB `GearSources.lua` (`V`-Zeilen "s" und `r`-Zeilen "f"/"s", nie "k"), `Loot.lua` (Händlergruppen
mit `fv`), `Favor.lua` (Merchant's Favor) und `NPCs.lua` (Name, Titel, Ort nur bei "gesehen"; seine `sold`-Listen sagen
nicht, ob eine Zeile aus Classic stammt, und werden nicht gelesen). Eine ForeverDB-Zeile zählt als ein Beleg, bei
Gleichstand gilt EG Link (es nennt seine Zahl). Die Legende jeder ForeverDB-Datei wird geprüft; eine andere lässt die
Datei weg (Hinweis im Log), ebenso eine ohne die Kopfzeile "-- Data: ForeverDB.net".
- **Ausrüstung (`build_gear.py`):** die Händler, die Spieler in Forever gesehen haben, werden V/P-Quellen eines Items, das
  die Daten kennen und für das noch kein Datensatz diesen Händler nennt (nach dem Sammler, vor der Datei von Hand und
  QuestieDB; Name, Gebiet, Fraktion und Titel von AllTheThings, wo es den NPC kennt). Was ein Händler verlangt, steht je
  Item in der neuen Tabelle `VP` von `GearData.lua` (`[item] = { [npc] = { Kupfer, Rufstufe 4..8, Kosten } }`), nicht im
  Datensatz: ein Datensatz je Händler wie bisher (sonst ein Datensatz je Preis, 600 mehr, und die Kartenorte zählten
  doppelt). Reihenfolge: der Preis des Händlerfensters (Sammler), sonst EG Link/ForeverDB; Kosten in Währung und Items
  nur von dort; die Rufstufe aus `RP`, sonst die des Händlerfensters. `RP` nimmt nach `ItemSparse` ForeverDBs Client- und
  gesehene Zeilen, dann AllTheThings. Im Addon (`Gear.Priced` in `Gear.Sources` und im Tooltip der Item-Scans,
  `Gear.PriceText`): "Händler: Pix Xizzix, Tanaris (12 Angelaufener Lorenhallreal)", "PvP-Händler: Lady Palanseer,
  Orgrimmar [H] (10 <Abzeichen> + 7500 <Ehre>)", Geld mit den Münzzeichen des Clients, Namen von Währungen und Items
  vom Client (sonst "#id"), die Rufstufe mit `FACTION_STANDING_LABELn`. Erster Bau (EG Link `0b2a341c4e`, ForeverDB
  `2026-12-05.e9167c3f`; gegen den Stand vor dem Bau): Items 8551 -> 8745, ohne Quelle 1257 -> 1063, mit Händler
  650 -> 846, mit Preis 0 -> 474, mit Währungs-/Itemkosten 0 -> 69, mit Rufstufe am Händler 0 -> 256, `RP` 211 -> 263;
  `GearData.lua` 1246 -> 1303 KB. Die Horde-PvP-Händler (Lady Palanseer, Brave Stonehide, Sergeant Thunderhorn) haben
  jetzt ihre "Premier"-Ware mit Ehre und Abzeichen, Pix Xizzix seine Kosten in Tarnished Undermine Real. 37 Items
  verlieren dabei eine Quelle von QuestieDB oder foreverchanges (die füllen nur Items ohne Quelle, D-157): ein gesehener
  Händler steht vor ihnen. Offen, weil keine Quelle es hat: der Händler der Siegelringe der Watchers (ForeverDB kennt nur
  Rufstufe und Goldpreis, ohne NPC; die Ringe bleiben "ohne bekannte Quelle"); Merchant's Favor kauft nur Rezepte und
  Wappenröcke, keine Ausrüstung (seine Kosten stehen in den Berufsdaten, F-242).
- **Zugangsschritte (`build_dungeons.py --wago`):** der Ort eines NPCs oder Objekts eines Schritts (und eines
  Questgebers) aus EG Link `npcs.json` (Median der Stellen, an denen Spieler standen, auf der Zonenkarte mit den meisten;
  nur eine Kontinentkarte, etwa in der Höhle vor Maraudon, ist zu grob und zählt nicht), sonst ForeverDB `NPCs.lua`
  (gesehen), vor QuestieDB; ein von Hand gemessener Ort bleibt vorn. `access` merkt die Herkunft (`src` "e"/"f"), der
  Kopf von `DungeonData.lua` trägt dann die Quellenangaben. Erster Bau: 15 NPCs mit Forever-Ort, Schritte mit Ort 47 ->
  49 von 68 (Franclorn Forgewright neu); Qiaga the Keeper hat weiter keinen Forever-Ort (QuestieDB bleibt).
- **Quest-Voraussetzungen (`build_quests.py`, `build_dungeonquests.py`):** nur ein Abgleich im Log, die Dateien bleiben
  gleich: eine Vorquest ("alle von", nie "eine von") einer Quest, die Charaktere von mindestens 3 Mitgliedern annahmen,
  ist bestätigt, wenn alle sie vorher erledigt hatten, sonst zweifelhaft; aus `before` allein kommt nie eine dazu.
  Erster Lauf: Quests 418 geprüft, 380 bestätigt, 38 zweifelhaft; Dungeon-Quests 61, 57, 4 (3444 <- 3445, 4024 <- 4022,
  5761 <- 5727, 6564 <- 6563).
Der Vertragstest der Fan-Seiten erlaubt im Kopf von `GearData.lua` jetzt die Links, die die Quellenangaben der offenen
Quellen verlangen (`CREDIT_HOSTS`), weiter keinen zu einer Fan-Seite.
**Durchgesetzt durch:** `tools/tests/test_open_world.py` (Fixture `fixtures/open_world`: neuester Build, niedrigste
Rufstufe, Kosten, nur Gesehenes, meiste Belege, Legende, Kopfzeile, Orte, Voraussetzungen),
`tools/tests/test_build_gear.py::test_open_vendors_name_a_vendor_no_record_has_and_come_before_questie`,
`::test_vendor_price_the_game_first_then_the_community_the_client_standing_always`,
`::test_item_reputation_the_client_then_foreverdb_then_att`, `::test_the_header_carries_the_open_sources_credits`,
`tools/tests/test_build_dungeons.py::test_places_players_saw_in_forever_stand_over_questiedb_and_credit_their_source`,
`tools/tests/test_build_quests.py::test_eg_link_only_checks_the_pre_quests_and_never_changes_the_file`,
`tools/tests/test_build_dungeonquests.py::test_eg_link_checks_the_pre_quests_of_the_dungeon_quests_only_in_the_log`,
`tests/test_gear.lua` (Quellenzeile mit Preis, Kosten, Rufstufe; `Gear.Priced`).

## D-202 Dungeonkarten aus den Minikarten-Kacheln des Clients (ForeverDB), Bossorte aus Classic-Daten

**Datum:** 2026-12-06
**Entscheidung:** Spec `docs/specs/2026-12-06-dungeonkarten-kacheln.md` (F-270). Der Teil "Karte" zeigt eine Instanz
weiter zuerst mit der uiMap-Grafik des Clients (`C_Map.GetMapArtLayers`, Ebenen aus `maps` der Fakten oder drinnen
gelernt). Hat der Client für keine dieser Ebenen Grafik (in Forever fehlen die alten Dungeons in `UiMapAssignment`),
zeichnet er die Kachelkarte aus `Amisia_Dungeons/Data/DungeonMaps.lua` (lazy `DUNGEON_MAPS`): die Minikarten-Texturen des
Clients per Datei-ID (`SetTexture(fdid)`, kein Bild wird kopiert), an Ort und Größe in Ebenen-Pixeln, gedreht um q
Vierteldrehungen im Uhrzeigersinn über `SetTexCoord` (q = wohin die Oberkante der Textur zeigt: 0 rechts, 1 unten, 2
links, 3 oben; so legt es die Legende der Quelle fest), in derselben Fläche mit Zoom und Ziehen. Darauf die Bossorte
mit dem Totenkopf des Clients (Name im Tooltip, grau nach einem Kill im Lauf) und der Eingang mit dem Dungeon-Symbol
der Kartenlegende; der Tooltip sagt "Ort nach Classic-Daten, in Forever kann er abweichen.". Die Karte öffnet auf der
Ebene des ersten Bosses des Schlüssels (Flügel einer geteilten Instanz). Ohne beides bleiben die alten Texte.
`tools/build_dungeonmaps.py` (Schritt von `build.py data`, nur der Cache, D-101) schreibt nur Instanzen, auf die ein
Fakt zeigt und die mindestens eine Ebene mit Kacheln haben; ein Bossort bekommt Schlüssel und Platz in `order` nur,
wenn die Encounter-ID der ForeverDB-Reihenfolge (`Dungeons.lua`) in `enc` eines Fakts dieser Instanz steht, sonst
bleibt er ohne Namen. `DungeonMaps.lua` gehört zu `FOREVERDB_FILES`; die Quellenangabe steht im Kopf und in
`LICENSES/THIRD-PARTY.md`, nie im Spiel. Kein Datenanbieter und kein Schreiben in die Weltkarte (D-64).
**Grund:** Der Nutzer 2026-12-06: fast jeder Dungeon zeigte "Amisia kennt die Karte dieser Instanz noch nicht"; die
Karte soll ohne Besuch da sein, wo offene Daten sie erlauben. Die Kacheln sind die Grafik des Spiels selbst; die Orte
sind Classic-Daten (CMaNGOS classic-db, GPL-3.0) und als solche markiert, bis Forever-Orte bekannt sind (D-201).
**Folge:** Erster Bau: 19 Instanzen, 43 Ebenen (alle mit Kacheln), 133 Bossorte, alle benannt. Ohne Karte bleiben
sfk, rfk, zf, dalaran, excavation (ForeverDB hat für sie keine Kacheln) und drowned, blackmaw, hyjal, alcaz, shaper,
kroldok, barrow (nicht in den ForeverDB-Karten). Ob die Drehung im Spiel stimmt, prüft der Nutzer (F-270); falls nicht,
ist es eine Zeile (`P.TURN` in `JournalParts.lua`).
**Nachtrag 2026-12-12 (F-290, F-291, D-218):** Die Kartenansicht steht jetzt in `UI/DungeonMapView.lua`, die Drehung also in
`V.TURN`. Die zwölf genannten Instanzen haben ihre Karte aus einer zweiten Quelle (zusammen 31 Instanzen, 67 Ebenen),
jede Ebene kennt ihren Ort in der Welt, und die Bosse stehen mit ihrem Bild statt des Totenkopfs. Kacheln von ForeverDB
gehen vor, sobald es sie gibt.
**Durchgesetzt durch:** `tools/tests/test_build_dungeonmaps.py` (Kacheln, Ebenen ohne Kacheln, Namen, Bossorte nur per
Encounter-ID, Eingang, Legende, fehlender Cache), `tests/test_dungeon_tile_map.lua` (Drehungen ohne Spiegel, Kacheln
und Ebenen der Todesminen, Ebenenwechsel, Tooltip, Kill grau, uiMap-Grafik gewinnt, ohne beides der alte Text),
`tests/test_journal_parts.lua`, `tools/tests/test_contracts.py` (Quellenangabe, Leser der offenen Quellen).

## D-203 Ganze Beute eines Bosses, echte Namen und NPC-Nummer in jeder Dungeon-Quelle

**Datum:** 2026-12-06
**Entscheidung:** (F-269, Nutzer 2026-12-06: "ich will den ganzen loot sehen der ein boss oder mob dropen kann und nicht
für klasse oder spec"; "will keine nummer bei keinem boss sehen will den richtig namen und das richtige portrait")
- **Ganze Beute:** Die Übersicht eines Dungeons oder Raids zeigt beim gewählten Boss alles, was er fallen lassen kann
  (`ns.Dungeons.BossLoot`): die Items der Gear-Daten, die nur die Gilde sah, und jedes Item, das die Gilde, die Community
  oder Classic bei seinem NPC gezählt haben (`ns.DropItems`, auch graue und weiße Items, Material, Questgegenstände).
  Upgrades zuerst, dann Wünsche, dann nach Qualität und Chance. Der Schalter "Nur für dich" (nur im Speicher, Seite und
  Sitzung) zeigt wie bisher nur Upgrades und Wünsche. Rezepte stehen weiter nur in ihrer Gruppe.
- **Dropchancen ganz:** `DROP_CHANCES` hält bei jedem NPC eines Dungeons (Bosse, NPCs und Rare der Fakten, jeder NPC
  einer D-Quelle) alle Items der Community-Quelle mit den meisten Kills, nicht nur die des Planers; andere NPCs bleiben
  auf die Planer-Items geschnitten (`open_drops.load(whole=...)`, `build_bis.dungeon_npcs`). Erster Bau: 352 NPCs,
  4019 Items.
- **NPC-Nummer in D-Quellen:** Ein D-Datensatz der Gear-Daten trägt als 7. Feld die NPC-Nummer seines Bosses oder Mobs
  (`{dungeon, boss, chance, instance, area, npc}`); wo eine Quelle keine nennt, füllt `build_gear.fill_boss_npcs` sie
  aus einem anderen Datensatz desselben Bosses, sonst über den Namen (QuestieDB, ATT; Zusätze wie "(Rare)" zählen nicht;
  bei gleichnamigen NPCs die kleinste Nummer, wie `D.BossNpc`). Der Dungeon-Index nimmt sie, wo die Fakten keinen NPC
  nennen: Porträt und Name folgen dem NPC.
- **Namen:** Fehlt ATT ein Name, nimmt der Bau QuestieDB (`questie_data` `npc_names`, alle NPCs) statt "NPC 123", auch
  für Questgeber. Im Spiel zeigt `ns.NpcName(name, npc)` den Namen des NPC-Scans in der Sprache des Clients, sonst den der
  Daten; "NPC 123" steht für NPC 123. Quellenzeilen (D, R, W, V, P), Boss-Liste und Laufplan nutzen ihn. Ein Drop ohne
  NPC-Nummer, dessen Name kein NPC trägt (ein Spieler-Name oder eine Truhe aus dem Sammler), wird keine Boss-Quelle.
  Die NPC-Liste des Scans (Phase A) nimmt jede NPC-Nummer einer D-Quelle auf. Übrig ohne englischen Namen: 21
  Forever-eigene NPCs, die keine offene Quelle kennt; im Spiel nennt sie der NPC-Scan.
**Durchgesetzt durch:** `tests/test_boss_view.lua` (ganze Beute mit Stoff der Community, "Nur für dich", Rezepte),
`tests/test_scan_names.lua` (`ns.NpcName`, Quellenzeilen), `tools/tests/test_build_gear.py` (D-Datensätze mit NPC),
`tools/tests/test_open_drops.py::test_load_from_the_cache` (`whole`), `tools/tests/test_build_bis.py::
test_the_community_drop_chances_go_lazy_into_the_weights_file`, `tools/tests/test_scan_ids.py::
test_phase_a_holds_the_npcs_of_the_data`.

**Nachtrag 2026-12-12:** (F-288, Nutzer mit Bild von Onyxia: "kannst du doppelten loot raus machen") Die ganze Beute lässt
Items weg, die nur eine Quest der anderen Fraktion starten (Start-Items der Dungeon-Quests, Feld 15 und 4): Onyxias Kopf
gibt es zweimal unter einem Namen (18422 Horde, 18423 Allianz). Ist die Fraktion unbekannt oder startet das Item auch eine
Quest der eigenen oder beider Seiten, bleibt es. Nie nach gleichem Namen zusammenlegen: das könnten verschiedene Items sein.
Durchgesetzt durch `tests/test_boss_loot_faction.lua`.

## D-204 Beute nach Spec über das Spec-Menü, sortiert nach Dropchance, der gewählte Boss im Bild

**Datum:** 2026-12-06
**Entscheidung:** (F-271, Nutzer 2026-12-06: "können wir hier in dem dropdown menü alle auswählen dann zeigt er allles
was der boss dropen kann und wenn wir spec oder klasse auswählen zeigt er nur was für die dropen klann"; "können wir hier
auch nach drop rate sortieren?") Ändert D-203.
- **Spec-Menü statt Schalter:** Das Spec-Menü im Kopf der Dungeon- und Raid-Seite hat oben "Alle" (Standard): die ganze
  Beute des Bosses für jede Klasse und Spezialisierung. Eine Spec dort zeigt nur, was sie brauchen kann (`fit` der
  `BossLoot`-Zeile: Ausrüstung, die sie tragen kann und deren Werte sie gewichtet, oder eine Waffe für die andere Hand),
  dazu die Wünsche; sie wird wie bisher die Spec des Planers (`ns.BisSetSpec`). "Alle" lässt die Spec des Planers
  stehen. Die Wahl liegt nur im Speicher der Seite (`B.lootSpec`). Der Haken "Nur für dich" entfällt.
- **Sortierung:** Die Beute steht nach Dropchance, die höchste oben, unbekannte Chancen am Ende; bei gleicher Chance
  Upgrades, Wünsche, Qualität.
- **Bild im Kopf:** Das Porträt rechts im Kopf der Instanz zeigt in der Übersicht den gewählten Boss (Nutzer: "können
  wir oben rechts auch den richtigen boss anzeigen denn wir ausgewählt haben"); beim Darüberfahren den Boss unter der
  Maus, danach wieder den gewählten. In den anderen Teilen bleibt es das Bild der Instanz (`D.ModelNpc`).
**Durchgesetzt durch:** `tests/test_boss_view.lua` ("Alle" oben und gewählt, eine Spec ohne Stoff, Reihenfolge nach Chance,
der gewählte Boss im Bild).
**Ergänzung 2026-12-06:** Graue Items (Qualität "Schlecht") stehen nie in der Beute eines Bosses (Nutzer: "graue items
kannst du ausschließen vom loot bei bossen"). Ein Item, dessen Qualität der Client noch nicht kennt, bleibt, bis er sie kennt.

## D-205 Item-Quellen aus ForeverDB für Items ohne Quelle

**Datum:** 2026-12-06
**Entscheidung:** (F-272, Nutzer 2026-12-06: "Quellenlücken schließen", nach dem Vergleich mit einem anderen Forever-Addon,
dessen Daten wegen eines Wowhead-Anteils ohne Herkunftsmarke nicht übernommen werden) Ändert D-201 im Umfang.
- **Was:** Aus ForeverDBs `GearSources.lua` nimmt der Bau neben Händlern und Ruf jetzt auch PvP-Rang-Ausrüstung (`p`),
  Mob-Drops (`m`), Rare (`R`), Dungeon-Bosse (`d`), Questbelohnungen (`q`) und Objekte (`o`)
  (`open_world.foreverdb_items`, `build_gear.foreverdb_records`).
- **Nur gesehen oder aus dem Client:** Zeilen mit der Marke `s` (in Forever gesehen) oder `f` (Forever-Client).
  Classic (`k`) bleibt draußen. Einen Hinweis (`c`, unbestätigt) nimmt der Bau nur bei PvP-Rang-Ausrüstung: Dort steht
  der Rang im Itemnamen ("Premier Warlord's ..." Rang 13).
- **Rang:** nach QuestieDB, vor den Fan-Seiten, nur für Items, die keine andere Quelle nennt. Die Arten folgen denen der
  anderen Quellen: `P` als Rang-Quartiermeister der Seite; `D` (`X` im Raid der Fakten) für einen Boss der Fakten oder
  einen Mob, den AllTheThings im Dungeon Boss nennt; der Trash des Dungeons für andere Mobs dort; `R`, `W` mit NPC,
  `Q`, `W` für Objekte. Ein Forever-NPC ohne Namen in jeder Quelle steht als "NPC n", das Spiel nennt ihn über den
  NPC-Scan (`ns.NpcName`, D-203).
- **Erster Bau:** 1062 Items ohne Quelle werden 628; 606 Quellen (394 PvP, 102 Quest, 67 Dungeon, 25 Welt, 18 Rare).
  Was übrig bleibt, nennt keine offene Quelle (z. B. die neuen Azshara-Quests): das füllt der eigene Item- und
  Quest-Scan im Spiel.
**Durchgesetzt durch:** `tools/tests/test_open_world.py::test_foreverdb_items_seen_and_client_rows_never_classic`,
`tools/tests/test_build_gear.py::test_foreverdb_item_sources_become_records_after_questie`.

## D-206 Loot-Werkzeug: Runde übersteht /reload, Taschen-Warnung, mehrere Kopien, Fehlerbericht mit Umfeld, Zufall und Rezepte

**Datum:** 2026-12-06
**Entscheidung:** (F-273 bis F-276, Spec `docs/specs/2026-12-06-loot-werkzeug.md`, Nutzer 2026-12-06: "Alle sechs", dann
"Passt") Ergänzt D-37, D-38, D-61 und F-247.
- **Runde nach /reload:** Bei `PLAYER_LOGOUT` schreibt die Lootleitung die laufende Runde und bis zu drei beendete der
  letzten 10 Minuten in `AmisiaDB.rollSave`. Das erste `PLAYER_ENTERING_WORLD` liest sie und löscht den Schlüssel immer.
  - Zurück kommen sie nur nach höchstens 5 Minuten und in einer Gruppe, nur wenn in dieser Sitzung noch keine Runde lief.
  - Eine laufende Runde läuft mit der Restzeit weiter und behält ihre Runden-ID, damit ihr WE die Fenster der Raider
    beendet. War die Zeit beim Laden um, endet sie sofort mit der Ansage.
  - Würfe aus dem Ladebildschirm hat der Client nie gesehen. Die Chatzeile sagt, dass sie von Hand nachzutragen sind.
- **Taschen voll:** Meldet ein Raider zu Rundenbeginn volle Taschen (WF, F-247), zeigt seine Zeile rot "voll". "Vergeben"
  fragt mit Warnung. Das Vergeben bleibt möglich, Amisia hält nichts zurück.
- **Mehrere Kopien:**
  - Die Zahl kommt nur aus dem offenen Lootfenster (2-5), nie von Hand. DKP-, EPGP-, Bedarf/Gier-Runden und beobachtete
    Runden bleiben bei einer Kopie.
  - Die Plätze füllen sich von oben mit ganzen Gruppen gleichen Stands. Eine Gruppe, die nicht mehr passt, sticht um die
    übrigen Plätze.
  - WS Feld 10 und WE Feld 5 sind optional. Ältere Clients lesen sie nicht und zeigen nur den ersten Gewinner.
- **Fehlerbericht:** Ein Bug-Bericht trägt in FB Feld 12 Build, Gruppe, Instanz mit Schwierigkeit und die Zahl der
  Amisia-Fehler seit dem Login, als Codes. Der Empfänger rendert sie in seiner Sprache und behält nur bekannte Codes.
  Der Fehlertext wird dafür nie gekürzt.
- **Lootregeln:**
  - Das Ziel "Zufall" (`rnd`) wählt mit `math.random` beim Plündermeister unter den Kandidaten des Slots. Der
    Plündermeister zählt mit, verborgene Namen nicht. Ohne Kandidat bleibt das Item liegen.
  - Die Art "Rezepte" (`r`) nimmt Items der Klasse Rezept unter Episch. Ihre Ziele sind Bank, Zufall oder ein Spieler,
    nie Entzaubern.
  - Zufall und Rezepte an einen Spieler ruhen im Punkte-Raid wie Spieler-Regeln. Ältere Versionen verwerfen einen
    Regelsatz mit `r` oder `rnd`, das sagt der Tooltip.
**Durchgesetzt durch:** `tests/test_roll_reload.lua`, `tests/test_roll_window_full.lua`, `tests/test_roll_copies.lua`,
`tests/test_feedback.lua` (Abschnitt 13), `tests/test_loot_rules_random.lua`, `tests/test_loot_rules_random_share.lua`.

## D-208 Abfahrt beim Mitfahren aus dem Weg der Route, auch im Laufen

**Datum:** 2026-12-07
**Entscheidung:** (F-278, Nutzer 2026-12-07 nach dem Vergleich mit anderen Addons: "1: measure while walking")
- **Warum:** Die Messung von F-267 (D-200) zählt nur, solange der Spieler an Bord stillsteht. Wer an Deck herumläuft,
  bekommt keine Zeit, das Fenster zeigt weiter "?".
- **Der Weg:** Shortest Path Forever (D-201) liefert je Route die Punkte ihres Wegs mit der Zeit in der Runde.
  `build_map.py` schreibt sie als `RT` nach `Data/MapData.lua` (Zehntelsekunden, ganze Yards der Welt), für alle
  sieben Routen, mit Quellenangabe im Kopf und in `LICENSES/THIRD-PARTY.md`. Berechnet, nicht in Forever gemessen.
- **Die Messung:** Jede Probe ab einer Sekunde Abstand zählt, wenn der Spieler über Grund mindestens 16 Yards in
  der Sekunde schnell ist (schneller als jedes Reittier, also getragen), nicht im Flug, nicht tot, und höchstens
  40 Yards vom Weg liegt. Daraus folgt, wann das Schiff in A abgelegt hat.
  - Mindestens 8 Proben einer Route, die sich auf 5 s einig sind und 30 s überspannen, und 1,25-mal so viele wie
    bei der nächstbesten Route, sind eine Fahrt.
  - Wer nur am Anleger steht oder am Ufer reitet, bekommt keine Zeit: zu langsam, oder die Zeiten wandern.
- **Vorrang:** Eine eigene Messung (an Bord stillstehend oder von Hand), die jünger als 10 Minuten ist, bleibt. Die
  Messung aus dem Weg schreibt eine Route höchstens alle 10 Minuten. Eine gehörte Zeit eines Mitglieds weicht.
- **Gespeichert und geteilt** wie eine Messung an Bord (`how = "r"`, `ZA` an die Gilde). Sie geht nicht nach `obs`:
  das Archiv behält nur gemessene Abfahrten und Ankünfte, damit eine berechnete Runde die Periode nicht verfälscht.
- **Achsen:** Liegt der Halt in A nicht am Anleger der Daten (100 Yards), wird der Weg mit vertauschten x und y
  geprüft; passt keines, wird er nicht benutzt.
- **Chat:** einmal "Abfahrtszeiten nach X beim Mitfahren gemessen.", nur wenn es vorher keine eigene Zeit gab.
**Durchgesetzt durch:** `tests/test_transport_fit.lua`, `tools/tests/test_open_travel.py`, `tools/tests/test_build_map.py`.

## D-207 Ausrüstung eines Gildenmitglieds: nur auf Anfrage, nur in der Gilde, abschaltbar

**Datum:** 2026-12-06
**Entscheidung:** (F-277, Spec `docs/specs/2026-12-06-ausruestung-von-mitgliedern.md`, Nutzer 2026-12-06: "ist es
möglich wenn man in der member lieste auf ein gildenmitglied klickt das man im ausrüstungs tab seinen char mit gear
sehen kann?", dann "Passt")
- **Anfrage statt Rundruf:** Die angelegte Ausrüstung geht nur an den, der fragt (`AR` per Flüstern, Antwort als
  Blob `AG` per Flüstern), nie an die ganze Gilde.
  - Ein Offline-Mitglied zeigt den zuletzt gesehenen Stand mit seiner Zeit.
  - Hat der Fragende den Stand schon, antwortet das Mitglied nur `AT N`.
- **Vertrauen:**
  - Nur Gildenmitglieder laut Liste und Absender des Servers fragen und antworten.
  - Ein Blob, um den niemand gebeten hat, oder einer von einem anderen Absender wird verworfen.
  - Jedes Feld wird geprüft: bekannte Plätze, Itemstrings nur aus Zahlen, Stufe 1-60, bekannte Klasse. Den Link baut
    der Fragende selbst.
  - Drossel: eine Antwort je Fragendem in 30 s, 20 in 10 Minuten, nie im Kampf.
- **Abschaltbar:** `members.shareGear` (an). Aus antwortet `AT X`, der Fragende liest "<Name> teilt die Ausrüstung
  nicht."
- **Ohne Amisia:** Ein Mitglied in der eigenen Gruppe und in Reichweite wird über das Betrachten des Spiels gelesen
  (D-99). Das wird nie gespeichert.
- **Gespeichert:** `memberGear`, höchstens 150 Charaktere, 30 Tage nach dem letzten Sehen.
- **Nur Ansehen:** Der Planer zeigt Modell, Teile und Wertung des Mitglieds. Vorschläge für das Mitglied kommen
  vielleicht später.
**Durchgesetzt durch:** `tests/test_member_gear.lua`, `tests/test_member_gear_view.lua`.

## D-209 Probe-Verteilung; Runden mit Gargul und RCLootCouncil über deren Addon-Nachrichten

**Datum:** 2026-12-08
**Entscheidung:** (F-279, F-280, F-281, Spec `docs/specs/2026-12-08-probe-und-fremde-loot-addons.md`, Nutzer 2026-12-08:
"können wir beim raid so ein test button für das rollen von items machen und für den der die itemsverrollt … und können
wir es mit der aktuellen version von gargul und lootcouncil kompatibel machen", dann "Lesen und senden" und "Beide Seiten")
- **Probe (F-279):** Eine Runde nur auf dem eigenen Client mit sechs erfundenen Raidern (`Raid/RollPractice.lua`).
  - Ihre Zeilen gehen nur in den eigenen Chat ("[Probe] ...").
  - Der eigene Wurf wird gezogen, ohne `/roll`.
  - "Vergeben" sagt nur, wer es bekommen hätte.
  - Keine Vergabe, keine Lootregel, kein Speichern (`rollSave`), kein `ns.RoundsOf` sieht sie.
  - Eine echte Runde geht vor.
- **Ändert D-44 ("lesen, nie senden") und D-19 ("genau zwei Präfixe"):**
  - Amisia meldet die Präfixe `GargulComm2` und `RCLC` an, nur solange `rolls.foreignRoll` bzw.
    `rolls.foreignCouncil` an ist (beide an).
  - Es liest und sendet darauf nur, was die Spec nennt. Alles geht durch die Warteschlange von `Core/Comm.lua`
    (`ns.CommForeign`, `ns.CommSendForeign`): Sperre, Drossel je Präfix, nie GUILD.
  - Die Formate baut `Raid/ForeignWire.lua` selbst nach. D-19's "keine fremden Bibliotheken" bleibt.
- **Gargul (F-280):**
  - **Lesen:** Start (10), Stopp (11) und Vergabe (35) vom Plündermeister, ohne Master Loot vom Leiter, der eigenen
    Gruppe. Ein Offiziersrang ist dafür nicht nötig (anders als die Chatzeilen von D-44), weil nur ein Würfel-Fenster
    aufgeht.
  - **Senden:** Für die eigene Würfelrunde der geprüften Lootleitung gehen Start (MS 1-100, OS 1-99, Notiz "Amisia"),
    Stopp und die Vergabe des Items (op 1, bei Löschen op 3).
  - **Nie:** Version, Absendername, andere Aktionen. Nichts, wenn die Lootleitung Gargul selbst geladen hat.
- **RCLootCouncil (F-281):**
  - **Als Raider:** von dessen Leitung (Plündermeister, sonst Leiter) `mldb`, `lootTable`, `reroll`, `awarded` und
    `session_end`. Zurück gehen `lootAck`, `response` (Knopf, PASS, TIMEOUT) und `roll`.
  - **Als Leitung:** nur als Plündermeister oder Leiter, sonst einmal je Sitzung eine Chatzeile. Es gehen `mldb`,
    `lootTable` mit einem Item (Würfelrunde: isRoll; Bedarf/Gier-Runde: zwei Knöpfe), `session_end` und `history`.
    Zurück kommen `response` und `roll`; ein `roll` zählt als Mainspec, auch im Bosskampf.
  - **Nie:** Versionsprüfung, `StartHandleLoot` (sonst passen dessen Raider im Gruppenplündern), Rat, Stimmen.
    Gebotsrunden gehen nicht hinaus.
- **D-05:** Die Ordner- und Präfixnamen stehen je in einer Codezeile (`local PREFIX, ADDON_NAME = ...` in
  `Raid/ForeignRoll.lua` und `Raid/ForeignCouncil.lua`). "Gargul" und "RCLootCouncil" stehen zusätzlich in
  Kommentaren dieser Dateien, in den Texten der Fenstermarke, der zwei Schalter und der Chatzeile der Lootleitung
  ("RCLootCouncil-Raider bekommen die Runde nicht: ...").
- **Nachtrag nach der Prüfung (2026-12-08):** Ein Stechen geht an keines der beiden Addons (sie würden es allen
  öffnen). Gargul's Stopp geht nur bei einem vorzeitigen Ende hinaus, sein Start wartet höchstens 5 s in der
  Warteschlange. Eine RCLootCouncil-Sitzung zeigt höchstens 3 Items zugleich, die übrigen nach jeder Antwort; eine
  nie gezeigte Zeile sendet kein TIMEOUT. Ein `roll` mit "-" ist ein Passen. Ein Wurf geht an die Zeile, deren
  Knopf ihn verlangt hat. Fremde Nachrichten werden nur aus der eigenen Gruppe zusammengesetzt. Die Probe fragt
  niemanden "Wer braucht das?", weicht einer echten Gargul-Runde und startet nicht, solange die letzte echte Runde
  im laufenden Raid noch nicht vergeben ist. Eine geänderte Vergabe geht nicht an die anderen Addons, eine gelöschte
  nach einem /reload auch nicht (die Prüfsumme lebt nur im Speicher).
- **Nachtrag nach dem ersten Test (2026-12-08):** Die Ecke oben rechts im Roll-Fenster passt den Gewinner in ihren
  Platz (kleinere Schrift, sonst nur der Name). Jedes Amisia-Fenster kommt beim Öffnen nach vorn. Eine neue Runde
  holt das Würfel-Fenster nach vorn und über das offene Hauptfenster (`W.AboveMain`); es bleibt sonst in `DIALOG`,
  damit Fragen des Spiels ("Beim Aufheben gebunden") darüber stehen. Das Roll-Fenster kommt bei jeder Runde nach
  vorn, und die Frage "... vergeben?" steht darüber; die gemeinsame Frage des Spiels geht danach in ihre Ebene
  zurück (Nutzer: "das es auf einer höheren ebene ist damit man es sieht").
**Grund:** Wunsch des Nutzers. Gemischte Raids sollen mit jedem dieser Addons mitmachen können. Die Addon-Nachrichten
sind im Bosskampf nicht geheim, die Chatzeilen schon.
**Folge:** Gargul ist "All Rights Reserved": Amisia baut nur das Format nach, kein Code wird übernommen. Ändert eines
der Addons sein Format, bricht nur dieser Teil; die Chat-Erkennung von D-44 bleibt als Rückfall. Gesendetes ist ohne
Prüfung im Spiel nur aus dem Lesen der Quellen abgeleitet (byte-genau geprüft gegen die eigenen Leser, nicht gegen die
Originale).
**Nachtrag 2026-12-15 (Nutzer: "alt + klick auf item über alle anderen addons"):** Ein Klick lässt sich anderen Addons nicht wegnehmen
(nur durch Ersetzen der Klickfunktion des Spiels, was Taint und blockierte Aktionen im Raid brächte). Stattdessen liest Amisia die Tastenkürzel
des Roll-Addons (Würfeln, Vergeben, Entzaubern) und sagt einmal je Sitzung in der Offiziersansicht, welche Tasten beide nutzen und wo man sie
dort abschaltet; es setzt nichts. Durchgesetzt durch `tests/test_foreign_keys.lua`.
**Durchgesetzt durch:** `tests/test_roll_practice.lua`, `tests/test_foreign_wire.lua`, `tests/test_foreign_roll.lua`,
`tests/test_foreign_council.lua`, `tools/tests/test_contracts.py::test_two_prefixes_and_one_sender`,
`tools/tests/test_contracts.py::test_the_named_exception_stays_narrow`.

## D-210 Position in Instanzen: Hinweis statt stummem Fehlen

**Datum:** 2026-12-09
**Entscheidung:** (F-146, Nutzer 2026-12-09: "Kümmer dich um die Position in Dungeons", nach dem Addon-Vergleich vom
2026-12-07: ein anderes Addon meldet, dass Addons seit dem Spielupdate vom 2026-12-05 die Position in Dungeons nicht
mehr sehen)
- **Belegt ist es nicht:** Der Spielstand hat keinen Beweis, Amisia speichert in Instanzen schon immer keine Koordinaten
  (`Collect/Collector.lua` `here()`: Drops in Instanzen ohne Ort). Ob `C_Map.GetPlayerMapPosition` dort nil, 0/0,
  geheime Werte oder einen Fehler gibt, zeigt erst ein Test im Spiel (`/amisia selbsttest` in einem Dungeon, Zeile
  `C_Map.GetPlayerMapPosition`).
- **Die Karte (F-146):** Der Pfeil des Spielers steht nur bei einem echten Ort (beide Werte über 0 und unter 1, ohne
  Geheimwert, Fehler abgefangen, `GetXY` oder `x`/`y`). Steht der Spieler laut `GetBestMapForUnit` auf der gezeigten
  Ebene und es kommt kein Ort, sagt die Hinweiszeile "Das Spiel zeigt deine Position hier nicht." statt "Mausrad:
  zoomen · Ziehen: verschieben". Auf einer anderen Ebene bleibt der Mausrad-Hinweis.
- **Sonst nichts betroffen:** Weltkarte, Routen und Orte (`Gear/Map.lua`, `Gear/MapPlaces.lua`) lesen in Instanzen
  ohnehin keinen Ort; der Sammler speichert dann nur die Karte.
- **Nicht gemacht:** Den Pfeil entfernen. Gibt das Spiel den Ort wieder her (oder nur in manchen Instanzen), zeigt
  Amisia ihn ohne Änderung.
- **Nachtrag 2026-12-09 (Selbsttest des Nutzers in Ragefireabgrund, 2.133.3):** Belegt. `IsAddOnRestrictionActive(4 Map)`
  ist `true`, `C_Map.GetBestMapForUnit` gibt nil, `GetPlayerFacing` nil, also weder Ort noch Karte noch Blickrichtung.
  Der Hinweis von 2.133.3 erschien darum nie (er wartete auf `GetBestMapForUnit`). Jetzt reicht: die Kartensperre ist an
  und der Spieler steht laut `Runs.Here()` (aus `GetInstanceInfo`) in der gezeigten Instanz; auch auf einer Kachelkarte
  (F-270).
  - **Ebenen lernen** (`Runs.learnFloors`, aus `GetBestMapForUnit`) geht unter der Sperre nicht mehr. Der Text ohne
    Karte verspricht darum nicht mehr "Betritt sie einmal, dann merkt sich Amisia ihre Ebenen.", er sagt nur "Amisia
    kennt die Karte dieser Instanz noch nicht.". Schon gelernte Ebenen bleiben.
  - Die anderen Leser der Karte in Instanzen (Ausrüstung, Quests, Karte, Routen) nehmen dort schon `GetInstanceInfo`.
- **Nachtrag 2026-12-12 (F-290, D-218):** Es gibt doch einen Weg: den Navigationspunkt des Spiels. Wer "Position" an der Karte
  einschaltet, sieht seinen Punkt. Der Satz "Das Spiel zeigt deine Position hier nicht." bleibt, wo das aus ist oder das
  Spiel auch diesen Weg schließt.
**Durchgesetzt durch:** `tests/test_journal_parts.lua` (Abschnitt Karte), `tests/test_journal_review.lua`.

## D-211 Offene Quellen täglich automatisch prüfen und bauen

**Datum:** 2026-12-10
**Entscheidung:** (Nutzer 2026-12-10 auf die Frage, ob die offenen Quellen künftig täglich automatisch mitgeprüft
werden sollen: "Ja, täglich prüfen". Anlass: die ersten Raids (Hyjal Summit, Barrow Deeps, Onyxia's Lair) sind seit
2026-12-09 offen, keine erlaubte Quelle hat ihre Beute schon, ForeverDB hat die Bosse mit leerer Beute angelegt.)
- **Trigger D von `tools/auto_data.py`:** Höchstens einmal am Tag, wenn A und B nichts bauen und kein Client-Build
  wartet, vor C: `build.py sources` (die vier Quellen von D-201, mit allen Regeln von `tools/open_sources.py`; kein
  zweiter Weg ins Netz). Kam keine Datei neu und hat jede Quelle die Revision des letzten Baus, eine Zeile "nichts
  Neues". Sonst `build.py data` im Arbeitsbaum auf main, `build.py check`, ein Commit (auch rot) auf
  `auto/sources-<Datum>`, wie C (D-122). Der erste Lauf baut einmal, auch ohne Download (die Caches können von Hand
  aufgefrischt sein). Bricht `build.py data` ab (kein Branch), gilt die Revision nicht als gebaut, der nächste Tag versucht
  sie wieder (Nachtrag 2026-12-18: am 2026-12-17 hielt der Bau bei den Gewichten an, und der Stand wäre nie wiedergekommen).
- **Nie main, nie Push, nie Release:** wie D-51 und D-122. Der Bericht steht als Block "Offene Quellen (täglich, ...)"
  in `~/addons/_auto/amisia-data.txt`; Claude nennt ihn zu Beginn einer Sitzung (CLAUDE.md).
- **Abschaltbar:** `~/addons/_auto/amisia-sources.off` oder `AMISIA_AUTO_SOURCES=0`; `--sources-now` sofort.
- **Nicht gemacht:** Daten von Addons ohne offene Lizenz. Ein anderes Addon, das am 2026-12-10 schon Raid-Beute
  hatte, steht unter "All Rights Reserved" (CurseForge, eigene Seite); seine Daten kommen nicht in Amisia (D-04, D-05).
**Durchgesetzt durch:** `tools/tests/test_auto_data.py` (Abschnitt "trigger D").

**Nachtrag 2026-12-21 (D-253):** Grüne Daten eines `auto/*`-Branches kopiert Schritt E jeden Morgen auf den eigenen PC; gepusht, gemergt und veröffentlicht wird weiter nur auf Zuruf.

## D-212 Raid-Beute von AllTheThings, auch wo sie von Wowhead stammt

**Datum:** 2026-12-10
**Entscheidung:** (Nutzer 2026-12-10, nachdem ihm erklärt war, dass AllTheThings die Beute von Hyjal Summit, Barrow
Deeps und Onyxia's Lair laut eigenem Commit "with Wowhead drop data" eingetragen hat und D-04 solche Daten bisher
ausschließt: "nimm die beute mit". Ändert D-04 für diese Raid-Beute.)
- **Was:** Die Dateien `dungeons & raids/1.0 - hyjal summit.lua`, `1.0 - barrow deeps.lua` und `1.0 - onyxia's
  lair.lua` von AllTheThings, Commit `bacba62099` (2026-12-10). Der übrige ATT-Cache bleibt auf `007a0073a4`
  (2026-11-10): der ganze neue Stand ändert auch Berufe, das Scharlachrote Kloster und Boss-NPCs, fünf Tests schlugen
  an; das ist eine eigene Prüfung. `~/addons/_cache/att` ist darum gemischt, der ganze neue Stand liegt in
  `~/addons/_cache/att_2026-12-10`, der alte in `att_2026-11-10`.
- **Wie es ankommt:** Der Build ordnet die Items den Bossen zu (`X`, Raid der Fakten). Die Client-Tabellen haben die neuen
  Raid-Items nicht (`ItemSparse` ohne Zeile, nur per Hotfix), ATTs Item-Export auch nicht. Darum stehen 152 von ihnen in
  `GEAR.M`; `/amisia scan gear` fragt das Spiel danach, der nächste Spielstand bringt Platz und Werte, erst dann zeigen
  Planer und Boss-Beute sie. Onyxia bleibt im Planer außen vor wie jeder Classic-Raid (`build_gear.RAIDS`).
- **Bleibt:** Weder ein Skript noch ein Agent ruft Wowhead ab (D-03, D-157). Andere Wowhead-Daten aus zweiter Hand
  bleiben ausgeschlossen, solange der Nutzer nichts anderes sagt; die Raid-Beute der eigenen Aufzeichnung und der
  offenen Quellen (D-211) geht vor, sobald es sie gibt.
- **Nachtrag 2026-12-10:** Nach `/amisia scan gear` des Nutzers (Spielstand 18:28) kennt der Build Platz und Werte von
  150 der 152 Items; 2 stehen weiter in `GEAR.M`. Die Drops der Bosse eines Forever-Raids der Fakten schreibt
  `build_gear.build` als Raid-Quelle (`X`) unter dem Bossnamen der Fakten, nicht als Dungeon (`D`): so findet sie der
  Filter "Raids" der Seite Ausrüstung (`tools/tests/test_build_gear.py`).
- **Nachtrag 2026-12-11 (F-285):** Die drei Raid-Dateien kommen jetzt aus AllTheThings-Commit `8dcdf70556`
  (2026-12-11, "Update raid loot" vom Vorabend eingeschlossen): Hyjal hat damit Beute für alle 13 Bosse, auch Council of
  Thorns, Time-Lost Battalion und The Wild King; Barrow Deeps vier Items mehr. Der übrige Cache bleibt wie oben. AtlasLoot
  ist keine Quelle: GPLv2 ohne "or later" verträgt sich nicht mit Amisias GPL-3.0, und die Forever-Fassungen prüfen
  gegen Wowhead.
- **Nachtrag 2026-12-11 (F-286):** Der Boss-Index von Dungeons & Raids (`buildIndex` in `Amisia_Dungeons/Gear/Dungeons.lua`)
  liest die Raid-Quellen (`X`) wie die Dungeon-Quellen (`D`); er las seit dem Wechsel auf `X` nur `D`, und die Bossansicht
  zeigte nur die selbst gesehenen Drops. Eine NPC ist ein Boss: ein zweiter Name derselben NPC (die bossNames des Builds
  nennen Council of Thorns "Basaltus") stößt zum Boss des ersten, der Name aus der Reihenfolge des Spiels gewinnt; auch
  ein beobachteter Kill findet seinen Boss über die NPC.
- **Nachtrag 2026-12-12 (F-289):** Onyxia bleibt nicht mehr außen vor: ein Raid von `build_gear.RAIDS`, den die Fakten als
  Raid führen, ist offen, seine Beute (`X`) und Questbelohnungen kommen in GearData; die übrigen Classic-Raids bleiben
  draußen. Was ein Raidboss fallen lässt und keine Ausrüstung ist (Set-Marken, Questgegenstände, Taschen), steht in
  `GEAR.BL` ([NPC] = Items) und erscheint nur in der Beute des Bosses (`D.BossLoot`), nie im Planer.
- **Nachtrag 2026-12-25:** dasselbe gilt für die eigenen Funde des Sammlers und für Quellen, die nur die Kreatur nennen ("Sylvestris Dusksong" ist "Sylvestris and Stormwraith"): vorher standen
  zwei Stücke aus Hyjal als Dungeon-Beute da.
**Durchgesetzt durch:** `tools/tests/test_build_gear.py` (Onyxia, Marken), diese Notiz und `tools/tests` (Daten aktuell); `tests/test_raid_boss_loot.lua` (Raid-Quellen in
der Bossbeute, eine NPC ein Boss).

## D-213 Raidplan des Anmelde-Bots in die Aufstellung

**Datum:** 2026-12-10
**Entscheidung:** (F-282, Nutzer 2026-12-10 mit einem Bild des Raidplans der Gilde für Hyjal Summit (20) und dessen
Adresse: "können wir das in amisia in aufstellung planer importieren ohne fehler oder bugs")
- **Was eingefügt wird:** das JSON des Raidplans eines Termins, das der Bot unter `https://raid-helper.xyz/api/raidplan/<ID>`
  herausgibt (geprüft 2026-12-10: `slots` mit `name`, `className` (die Rolle der Vorlage), `specName`, `groupNumber`,
  `slotNumber`, `userId`; `groups` mit `name` und `position`; kein Datum, der Titel ist der des Werkzeugs), oder die
  Kopie aus Firefoxes Baumansicht, wie beim Termin (D-148). Es geht in das bestehende Feld "Einfügen" der Aufstellung.
- **Gelesen:** `ns.CalBot.LooksPlan`/`ReadPlan` (`Raid/CalendarBot.lua`), mit denselben Grenzen wie der Termin (262144
  Zeichen, 20 Ebenen, der JSON-Leser des Clients); ein Termin (er hat `startTime`) ist nie ein Raidplan.
  `parsePlan` (`Raid/Lineup.lua`) liest jeden Platz wie eine Anmeldung des Termins (`botEntry`: Name, Rolle, Klasse aus
  einer Spec nur einer Klasse) und gibt ihm seine Gruppe als die eines eingefügten Blocks (`pg`, F-161); ein Platz einer
  Gruppe, die der Plan "Bench" nennt (ein Wort der Ersatzbank), kommt auf die Ersatzbank; eine Gruppe über 8 bleibt
  ohne Platz. Reihenfolge nach Gruppe und Platz. Die Nacht ist die gezeigte (der Plan nennt keine).
- **Namen:** ein Punkt in einem Namen ("villain.within") trennt zwei Wörter wie "_" schon; das gilt auch für den Termin.
  Ein Discord-Name, der kein Charakter ist, bleibt ein Eintrag zum Zuordnen, er fällt nicht weg.
- Kein Netz, kein Schlüssel, nichts zurück in den Bot (D-148).
**Durchgesetzt durch:** `tests/test_calendar_bot.lua` (Abschnitt Raidplan: Aufbau wie der echte Plan mit erfundenen
Namen, Gruppen und Ersatzbank, Rolle und Klasse, Discord-Namen, Reihenfolge, die Nacht, Baumkopie, leere und kaputte
Pläne).

## D-214 Plus-Eins zählt auch Offspec-Gewinne; Rückfrage vor einem anderen Gewinner

*Ergänzt durch D-257 (2026-12-22): ein Haken je Vergabe geht vor.*

**Datum:** 2026-12-10
**Entscheidung:** (F-016, F-015; Nutzer 2026-12-10: "bei OS auch hoch zählen", danach "bekommt man beim spieler ändern
wer das item bekommt noch eine warnung machen ob man sich sicher ist?"; ändert D-22)
- **Plus-Eins:** lebende MS- und OS-Vergaben an Spieler zählen; SR, Bank und Entzaubern weiter nicht. Die
  Offiziers-Einstellung `rolls.plusOS` ("Plus-Eins zählt auch Offspec", an) schaltet auf nur MS zurück, für Gilden, die
  es wie bisher wollen. Die Regel steht an einer Stelle (`plusAward`, `ns.PlusAward` in `Raid/Awards.lua`); die Seite
  Vergaben zeigt die Zahl auf jeder Zeile, die zählt. Raider folgen weiter der Zahl des Hüters und sehen sie auf ihren
  MS- und OS-Zeilen. Die Roll-Reihenfolge mit Plus-Eins ordnet weiter nur die MS-Würfe (D-21).
- **Rückfrage:** Ein anderer Spieler für die Vergabe an einen Spieler fragt erst ("<Name> bekommt <Item> statt
  <Name>?", `W.Confirm`), denn das Item kann schon gehandelt sein; derselbe Spieler oder ein Empfänger für Bank oder
  Entzaubern ändert ohne Frage. Die Antwort gilt der Vergabe, für die gefragt wurde.
**Durchgesetzt durch:** `tests/test_plusone.lua`, `tests/test_award_page.lua`, `tests/test_alts.lua`.

## D-215 Boss als Quelle aus den Beutedaten, gezeigt und bei neuen Vergaben gespeichert

**Datum:** 2026-12-10
**Entscheidung:** (F-283, Nutzer 2026-12-10 mit einem Bild der Vergaben des Hyjalgipfels, Quelle überall "?": "können wir
bei quelle den boss adden?")
- **Woher:** `ns.ItemBoss(item, inst)` (`Gear/Gear.lua`) nimmt aus den Quellen des Items in GearData die Raid- (X) und
  Dungeon-Bosse (D, ohne Trash); die der Instanz des Raids zuerst, sonst alle. Genau ein Boss: sein Name, deutsch über
  `ns.NpcName` (bei X die NPC-Id aus den Dungeon-Fakten, `order` und `npcs` paarweise); kein Boss oder mehrere: nil.
- **Neue Vergaben:** `ns.AddAwardTo` setzt den Boss ein, wenn die Quelle "?" ist und die Vergabe neu auf diesem Client
  entsteht (ohne `id`). Eine Vergabe des Syncs (mit `id`) behält die Quelle des Hüters, damit die Prüfsummen gleich
  bleiben.
- **Alte Vergaben mit "?":** werden nicht umgeschrieben; die Seite Vergaben zeigt (und sucht) den Boss über
  `ns.AwardSource`. Export und Raid-Log lesen weiter die gespeicherte Quelle.
**Nachtrag 2026-12-14:** Leiche und Bosskill gehen den Beutedaten vor, eine andere Instanz zählt nicht mehr, und Raid-Log und
Discord-Text lesen die gezeigte Quelle (D-228).
**Durchgesetzt durch:** `tests/test_award_boss_source.lua`.

## D-216 Raidboss mit Stufe 63; die Hilfsfigur eines Kampfes ist nie sein Bild

**Datum:** 2026-12-11
**Entscheidung:** (F-285, Nutzer 2026-12-11: "stufe ?? die sind boss lvl also 63 oder so")
- **Stufe:** Ein Raidboss zeigt in der Bossansicht die Stufe des Raids plus drei (`e.lvl` der Fakten, sonst
  `GetMaxPlayerLevel()`, sonst 60), also "Stufe 63", statt "??" wie der Schädel des Clients. Ändert Entscheidung 4
  der Spec von F-250 (D-184) für Raids; Dungeons bleiben beim oberen Ende ihres Bereichs.
- **Bild:** Ein Kampf, den AllTheThings nur mit `crs` nennt, steht für seine erste Figur. Eine Hilfsfigur
  (Name mit Controller, Trigger, Bunny, Dummy oder Stalker, z. B. "Time-Lost Battalion Controller") hat kein Modell
  und gibt einen schwarzen Kreis; `att_data.shown_first` stellt sie hinter die echten Figuren (Time-Lost Battalion
  zeigt Vaelorian). Die Beute, die AllTheThings unter der Hilfsfigur führt, ordnet `build_gear.raid_boss` über deren
  Kampf dem Boss der Fakten zu (nie eine Quelle "Time-Lost Battalion Controller").
**Durchgesetzt durch:** `tests/test_boss_view.lua` (Stufe 63), `tools/tests/test_att_data.py` (Hilfsfigur zuletzt),
`tools/tests/test_build_gear.py::test_the_forever_raids_are_raid_sources_in_the_shipped_data`.

## D-217 Hyjal Summit mit seinem Ladebild, im Spiel geprüft

**Datum:** 2026-12-11
**Ergänzt durch D-230 (2026-12-14):** Barrow Deeps zeigt ein Bild aus dem Addon-Ordner, bis seine Datei bekannt ist.
**Entscheidung:** (F-287, Nutzer 2026-12-11 mit einem Bild der Raidliste: "mach hier die richtigen bilder für die raids")
Die Client-Tabelle Map nennt für Hyjal Summit den Ladebildschirm 649 und für Barrow Deeps 646, LoadingScreens hat beide
Zeilen nicht (verschlüsselt vor dem Release). Eine noch keinem Ort zugeordnete Datei aus Forevers Reihe der Ladebilder
(7963775 bis 7963784) zeigt den Weltenbaum: der Nutzer hat sie im Spiel angesehen ("das müsste hyjal sein", dann die
Datei allein bestätigt). `build_dungeonart.KNOWN_SCREENS` trägt sie als eigenes Bild von Hyjal ein; die Zeile der
Tabellen geht vor, sobald es sie gibt. Barrow Deeps behält das Ersatzbild (D-192), bis eine Datei geprüft ist: keine der
anderen geprüften Dateien (8423397 bis 8423399) passt. Keine Suche im Netz oder in anderen Addons nannte die Dateien.
**Durchgesetzt durch:** `tools/tests/test_build_dungeonart.py::test_a_screen_checked_in_game_for_a_dungeon_whose_row_is_missing`.

## D-218 Eigene Position in Instanzen aus dem Navigationspunkt des Spiels, Karten für zwölf weitere Instanzen

**Datum:** 2026-12-12
**Entscheidung:** (F-290, F-291, Spec `docs/specs/2026-12-12-live-position-dungeons.md`, Auftrag des Nutzers 2026-12-12 mit dem
Bild eines anderen Addons: ansehen, wie andere Instanzkarten und die Position in Dungeons lösen, und es besser machen)
- **Weg:** Das Spiel nennt in Instanzen weder Karte noch Ort noch Blickrichtung (D-210), hält seinen Navigationspunkt aber auch
  dort über dem verfolgten Kartenpunkt. Amisia lässt es nacheinander Flugmeister verfolgen, deren Ort in der Welt aus der
  Client-Tabelle TaxiNodes bekannt ist, liest je Flugmeister die Stelle auf dem Bildschirm und rechnet daraus Kamera und
  Spieler: den ersten Ort aus vielen Marken auf einmal (`Gear/PosSolve.lua`), danach mit einem Kalman-Filter von Marke
  zu Marke (`Gear/PosTrack.lua`). Rein lokal, es wird nichts gesendet.
- **Ausnahme zu D-62, genau diese:** In einer Instanz darf `Gear/PosTrack.lua`, und nur diese Datei, (1) einen
  Flugmeister-Kartenpunkt verfolgen lassen (`SetSuperTrackedMapPin`, `ClearSuperTrackedMapPin`) und (2) zurückgeben, was der
  Spieler vorher verfolgte (Quest, Kartenmarkierung, Kartenpunkt, Inhalt, Vignette). Nie im Kampf, nie in der Kampfsperre, nie
  bei offener Weltkarte (außer der Rückgabe beim Ausloggen und vor `/reload`), nur solange eine Karte von Amisia sichtbar ist (oder der Positionstest läuft). Eine einzige Funktion
  macht diese Aufrufe. Wegpunkt setzen, Wegpunkt löschen und Weltkarte öffnen bleiben in Instanzen verboten.
- **Was der Spieler wählt, gilt:** Nimmt er oder ein anderes Addon inzwischen ein anderes Ziel, hört Amisia auf und gibt
  nichts zurück. Steht er still, schaltet Amisia nicht um.
- **Ebene unklar heißt fragen:** Passen mehrere übereinander liegende Ebenen zum Ort (Höhe unbekannt oder Höhenbänder
  überlappen), sagt die Zeile "Ebene n? Wähle deine mit den Pfeilen.", bis der Spieler wählt; nie eine stille Vermutung.
- **Aus, bis der Spieler es will:** `dungeonmap.live` ist aus. Beim ersten Einschalten sagt ein Fenster, was geliehen wird.
  Über den Standard entscheidet erst die Messung im Spiel; bis dahin zeichnet `dungeonmap.diag` Messdaten auf.
- **Marken am Bildrand zählen von Anfang an mit** (mit strengeren Grenzen): Bei steiler Kamera gibt es keine anderen, und ohne
  sie stünde dort kein Punkt. Passen sie im Spiel nicht zur Rechnung, lässt der Filter sie für diese Messung von selbst weg. Die
  Regel für den Rand ist eine Annahme, bis der Positionstest sie bestätigt.
- **Lieber kein Punkt als ein falscher:** Der Kreis zeigt die Unsicherheit (das Anderthalbfache der Standardabweichung,
  mindestens 1 m); über 12 m kommt kein neuer Ort, nach 3 Sekunden ohne passende Marke wird der Punkt blass.
- **Schließt das Spiel auch diesen Weg, fällt die Position weg:** fehlende Funktion, geheimer Wert außerhalb des Kampfs,
  kein angenommener Flugmeister oder kein Navigationspunkt beenden sie bis zum nächsten Login, mit einer Chatzeile. Bleibt er
  nach einem Spielupdate zu oder verunreinigt er den Client (D-62), gehen F-290 und diese Ausnahme wieder aus
  dem Code; die Karten und das kleine Fenster (F-291) bleiben. Das Spiel hat die Position in Instanzen
  absichtlich gesperrt, und dieser Weg umgeht das (Spec, Frage 2); einen weiteren suchen wir danach nicht.
- **Übernommener Code:** `Gear/PosSolve.lua` (der Löser) und die Reihenfolge einer Sitzung in `Gear/PosTrack.lua` sind
  Bearbeitungen eines Addons unter GPL-3.0-or-later, zulässig, weil Amisia unter GPL-3.0 steht (D-157). Urheber, Version,
  Quelle und "geändert für Amisia" stehen im Dateikopf und in `Amisia/LICENSES/THIRD-PARTY.md`.
- **Ausnahme zu D-05, genau diese:** Der Name dieses Addons steht nur dort, wo die Lizenz ihn verlangt: in `THIRD-PARTY.md`, in
  den Dateiköpfen von `PosSolve.lua` und `PosTrack.lua`, in den Kartendaten (`Data/DungeonMaps.lua`,
  `tools/forever_dungeon_tiles.json`) und in den zwei Werkzeugen, die sie schreiben. Kein Text im Spiel, keine Chatzeile, kein
  anderes Dokument, kein Commit nennt ihn.
- **Karten der zwölf Instanzen ohne Kacheln (D-202):** Burg Schattenfang, Kral der Klingenhauer, Zul'Farrak, Dalaran, Excavation
  Site, Drowned City, Blackmaw Hold, Hyjal Summit, Alcaz Prison, Shaper's Terrace, Krol'dok Stronghold und Barrow Deeps
  bekommen ihre Ebenen aus den Daten desselben Addons: nur Datei-IDs der Minikarten-Texturen, die der Client selbst hat, und
  ihr Ort, keine Bilder. Dessen Ordner mit Kartenbildern (alle Rechte vorbehalten) und mit Kopien der Grafik des Spiels werden
  nicht angefasst. `tools/import_dungeontiles.py` schreibt sie von Hand nach `tools/forever_dungeon_tiles.json`;
  ForeverDBs Kacheln gehen vor. Bossorte dort aus EG Link (CC BY 4.0, wo Spieler den Boss in Forever angegriffen haben), sonst
  Classic-Daten; der Tooltip sagt, welches von beiden.
- **Ort in der Welt:** Jede Ebene trägt Maßstab, Nullpunkt, Höhen und Drehung. Der Bau prüft die Geländekacheln gegen das
  Raster des Spiels (533,33 m) und schreibt sonst keinen Ort; ohne Ort gibt es auf der Karte keinen Punkt.
**Grund:** Seit 2026-12-05 sieht der Spieler in Dungeons auf keiner Karte mehr, wo er steht. Der Weg ist der einzige, den das
Spiel noch lässt, und er rechnet nur mit dem, was es selbst zeigt. Der Fehler aus D-62 kam aus Aufrufen an Wegpunkt und
Verfolgung in einer Instanz; welcher es war, ist nie getrennt worden. Darum die enge Ausnahme, darum aus.
**Folge:** Belegt ist bisher nur die Rechnung (Simulation mit eigener Kamera), nicht das Spiel. Offen und nur im Spiel zu klären:
ob das Verfolgen den Client verunreinigt (`build.py errors` nach einem Lauf mit Kampf), die Regel am Bildrand, ob der
Navigationspunkt im Kampf lesbar ist. Dafür gibt es `/amisia selbsttest position` und `position kampf`;
`tools/pos_replay.py` rechnet die Läufe nach. Wegen neuer Dateien in der TOC und der Tastenbelegung muss WoW einmal ganz neu
gestartet werden.
**Durchgesetzt durch:** `tests/test_map_client_safe.lua` (die Ausnahme: kein Aufruf im Kampf, Wegpunkt und Weltkarte
unberührt), `tests/test_pos_track.lua`, `tests/test_pos_solve.lua`, `tests/test_pos_floor.lua`, `tests/test_pos_diag.lua`,
`tests/test_dungeon_map_view.lua`, `tests/test_dungeon_map_player.lua`, `tests/test_dungeon_map_window.lua`,
`tools/tests/test_build_dungeonmaps.py`, `tools/tests/test_import_dungeontiles.py`, `tools/tests/test_build_navanchors.py`,
`tools/tests/test_pos_replay.py`, `tools/tests/test_contracts.py::test_other_addons_are_not_named_in_the_addon`,
`tools/tests/test_contracts.py::test_the_named_exception_stays_narrow`.

## D-219 Modul Charaktere: die eigenen Charaktere, rein lokal, an ab Werk

**Datum:** 2026-12-12
**Geändert durch D-307 (2026-12-29):** Das Modul ist ab Werk aus.
**Geändert durch D-229 (2026-12-14):** "Rein lokal" gilt weiter gegenüber Gilde, Raid, Website und Export; an einen selbst gekoppelten eigenen Account gehen die Daten.
**Entscheidung:** (F-292, F-293, Spec `docs/specs/2026-12-12-charaktere.md`; der Nutzer wählte aus fünf Vorschlägen für neue
Module "mach 2") Amisia hat sechs Teile; der sechste ist **Charaktere** `Amisia_Characters/` (nur Forever, eigener Reiter nach
Gilde, Symbol aus derselben Linienkunst wie die anderen).
- **An ab Werk, braucht nur den Kern:** anders als die übrigen Module (D-158) ohne `## DefaultState: disabled`, denn es
  nützt erst, wenn es schon beim Spielen jedes Charakters mitschreibt. Ausgeschaltet sammelt es nichts; `AmisiaDB.chars` bleibt.
- **Rein lokal:** Gold, Taschen, Bank und Post gehen niemanden etwas an. Keine Nachricht, keine Blob-Art, keine Exportzeile,
  nichts auf der Website, nicht in der Feedback-Meldung und nicht im Datenlauf des N100. Keine Auktionspreise, kein Vermögenswert
  (Nutzer 2026-11-06), keine Spielzeit.
- **Keine zweite Speicherung:** Raid-IDs, Abklingzeiten, Itemstufe, Stufe und Gilde liest das Modul aus dem Kern
  (`ns.RaidIDsOwn`, `ns.ProfCooldowns.Own(true)`, `ns.AccountChars`). Die Berufe mit ihrer Fertigkeit fehlten dort für Twinks
  (das Berufsfenster nennt Sammelberufe nie): sie stehen jetzt im Kern, `AmisiaDB.account.chars[name].profs`, aus dem Zauberbuch.
  Der Kern behält die Raid-IDs jetzt von 50 statt 12 Charakteren; die Gilde hört weiter nur die 12 zuletzt gespielten (D-46).
- **Lieber der alte Wert als ein falscher:** gelesen wird nur außerhalb des Kampfs, jede Antwort des Clients geschützt. Geheim,
  noch nicht geladen oder leer (Taschen ohne Plätze, weniger Items als belegte Plätze, eine Bank, die beim Schließen schon weg ist)
  überschreibt nichts. Post zählt erst nach der Antwort des Briefkastens; Nachnahme ist kein Besitz.
- **Ruhe ist hochgerechnet:** 5 % einer Stufe je 8 Stunden im Gasthaus oder in der Hauptstadt, draußen ein Viertel, höchstens 150 %:
  die Regel von Classic, für Forever nicht belegt. Darum steht "etwa" davor, und der nächste Login misst nach.
- **Ausblenden und Vergessen:** Ausgeblendete zählen nirgends (Liste, Summen, Tooltip, Suche). "Vergessen" löscht, was das Modul
  gespeichert hat, und merkt sich nur den Namen (`chars.gone`), weil der Kern den Charakter für andere Seiten weiter kennt; der nächste
  Login holt ihn zurück. Der gespielte Charakter lässt sich nicht vergessen.
- **Tooltip:** "Deine Charaktere" nur, wenn ein anderer Charakter das Item hat oder es auf der eigenen Bank oder in der eigenen Post
  liegt. Nennt er die Twinks, lässt die Zeile "Gebunden in der Gilde" (D-176) sie weg. Die gezählte Gildenbank steht nur auf der
  Seite Gegenstände und nie in der Summe.
- **Ein anderes Addon geht vor (F-327, Nutzer 2026-12-19: "wenn 'n anderes Add-on das schon macht ... das ausschalten? Nur wenn es kein
  Add-on macht, dann soll's Amisia machen"):** Nennt ein anderes Addon im selben Tooltip einen eigenen Charakter, der das Item hat, mit einer
  Zahl daneben, dann schweigt Amisia. Erkannt an den Zeilen, nicht am Namen des Addons (D-05, und es gilt für jedes). Die meisten schreiben
  nach Amisia, deshalb stehen beim allerersten Mal beide da; danach merkt es sich `chars.tipOther`, auch über den Login. Sagt der Tooltip bei
  fünf verschiedenen Items hintereinander nichts mehr von anderen, kommen Amisias Zeilen zurück. Auf Amisias eigenen Seiten wird nicht
  geprüft. Seite Gegenstände und Suche bleiben davon unberührt.
- **Blau statt Grau (Nutzer 2026-12-19):** "Deine Charaktere" und die Zahlen stehen hellblau (`T.CHARS.TIP`), die Namen in ihrer Klassenfarbe.
**Grund:** Wer mehrere Charaktere spielt, musste umloggen oder mehrere Reiter öffnen, um Gold, Ruhe, freie IDs, bereite
Abklingzeiten oder ein Item auf einem Twink zu finden.
**Folge:** Neuer Schlüssel `AmisiaDB.chars`, Abschnitt `chars`, Buchstabe `c` im Versions-Hallo (`rgdtqc` alle; fünf Symbole auf
der Seite Amisia-Versionen), Befehl `/amisia charaktere`. `ns.BankTabs` und `ns.IsBanker` stehen jetzt im Kern (`Gear/ProfRoute.lua`).
Auf dem PC einmal die Verknüpfung `Amisia_Characters` in `_forever_` anlegen (`tools/install_junctions.ps1` oder eine Zeile
`New-Item -ItemType Junction`), dann WoW ganz neu starten. Offen und nur im Spiel zu klären: ob Forever Ruhe wie Classic
gutschreibt, ob Briefkasten und Banktaschen wie erwartet antworten (`/amisia selbsttest`, Zeile "Charaktere").
**Durchgesetzt durch:** `tests/test_chars.lua` (Sammler, geheime Werte, Kampf, nicht geladene Taschen, andere GUID, Bank, Post,
Grenzen, Schätzung, nichts in Nachricht und Export), `tests/test_char_items.lua` (Index, Tooltip, Suche, Gildenbank), `tests/test_char_tip_other.lua` (anderes Addon),
`tests/test_chars_page.lua`, `tests/test_chars_page_en.lua`, `tests/test_without_characters.lua` (jede Seite ohne das Modul, die
Daten bleiben), `tests/test_module_load.lua` (Fall 10), `tests/test_modules.lua`, `tests/test_versions_page.lua`,
`tools/tests/test_module_deps.py`, `tools/tests/test_install_junctions.py`, `tools/tests/test_contracts.py::test_every_saved_key_has_its_row`.

## D-220 Bosse markieren: Rechtsklick auf der Karte, der nächste Boss ist dann der nächste markierte

**Datum:** 2026-12-12
**Entscheidung:** (F-294, Auftrag des Nutzers 2026-12-12 mit dem Bild des Knopfs "Karte auf dem Bildschirm minimieren" eines
anderen Addons: "so eine mini map machen und bosse markieren die man killen will und wenn ein anderes addon schon die maps
macht nimm die") Die kleine Karte gibt es mit F-291, ihre Kartenstücke aus freien Quellen mit D-218; neu ist das Markieren.
- **Rechtsklick** auf einen Boss der Karte (groß und klein) oder in der Bossliste der Dungeon-Leiste; der Linksklick öffnet
  weiter den Boss. Zeichen ist der Totenkopf der Schlachtzugssymbole, den jeder als "das töten wir" kennt.
- **Ein "nächster Boss" für alle:** `DBar.Bosses` entscheidet, Leiste, Karte und Zeile unter der Karte folgen. Mit Markierungen
  ist es der erste markierte lebende in der Reihenfolge des Spiels, sind alle markierten tot, keiner.
- **Je Charakter und dauerhaft:** Was man braucht, hängt am Charakter, und wer einen Boss farmt, will nicht jeden Lauf neu
  markieren. Löschen mit einem zweiten Rechtsklick oder "Markierungen löschen".
- **Rein lokal:** nichts geht an die Gruppe, und es wird kein Schlachtzugssymbol auf ein Wesen gesetzt.
**Grund:** Wer nur für zwei Bosse in einen Dungeon geht, dem nennt die feste Reihenfolge den falschen nächsten Boss.
**Folge:** Neuer Schlüssel `AmisiaDB.bossMarks`, neue Datei `Gear/BossMarks.lua`, Ereignis `BOSS_MARKS`.
**Durchgesetzt durch:** `tests/test_boss_marks.lua`.

## D-221 Set-Marken zeigen ihre Set-Teile in der Beute, Beute nach Dropchance oder Qualität

**Datum:** 2026-12-12
**Entscheidung:** (F-295, Nutzer 2026-12-12 mit Bild: "können wir auch einstellen das wir nach quali oder drop rate sortieren
können und wenn man auf tier kopf token klick das richtige items für die specs sieht") Ergänzt D-204 und D-212 (F-289).
- **Marke und Set-Teil** treffen sich über Klasse und Platz: 18 Marken (sechs Plätze, je drei Klassen) und 18 Sets der
  Client-Tabelle `ItemSet` (2098 bis 2115) mit je sechs Teilen gehen genau auf. Keine Quelle nennt die Paare selbst; ein Bild
  des Nutzers aus dem Spiel bestätigt sie am Helm der Schildwache (sechs Helme für Paladin, Priester und Schurke, darunter
  280924). Klasse und Spec je Set stehen von Hand in `tools/build_tiertokens.py`, abgelesen an Werten und Boni. Geht etwas
  nicht auf, bricht der Bau ab.
- **Aufklappen statt Fenster:** Die Teile stehen als eingerückte Zeilen unter der Marke wie die Rezepte eines Bosses, mit Name,
  Klasse, Spec, Zuwachs und Stern. Eigene Klasse zuerst, in ihr die eigene Spec. Offen nur im Speicher der Seite.
- **Die Marke zählt als das eigene Teil:** Zuwachs, Besitz und Wunsch des Teils für Klasse und Spec stehen an der Marke, und mit
  einer Spec im Kopf bleibt nur die eigene. Vorher fielen mit einer Spec alle Marken weg ("keine Ausrüstung").
- **Reihenfolge:** "Dropchance" (Standard, D-204) oder "Qualität" im Kopf des Bosses, gespeichert in `settings.bis.lootSort`. Bei
  gleicher Qualität gilt die Reihenfolge nach Dropchance.
- **Nicht gemacht:** Der Planer kennt für die Set-Teile weiter keine Quelle; die Marke als ihre Quelle ist ein eigener Schritt.
  **Nachtrag 2026-12-21 (F-346, D-252):** Seit den WoWSims-Quellen nennt der Planer für die Set-Teile den Boss, der ihre Marke
  droppt (die Beine bei Sonya Darkhallow, deren Truhe "Cache of the Warden" WoWSims nennt); WoWSims ordnet sie so zu, und es
  passt zu den Marken der Bosse (`BL`).
**Grund:** Eine Marke sagt nicht, was man dafür bekommt, und ihr Tooltip nennt nur drei Klassen.
**Folge:** Neue Dateien `Amisia_Dungeons/Data/TierTokens.lua`, `Gear/TierTokens.lua`.
**Durchgesetzt durch:** `tests/test_tier_tokens.lua`, `tools/tests/test_build_tiertokens.py`.

## D-222 Bossbild: ein anderes Mitglied der Begegnung, und erneut fragen

**Datum:** 2026-12-11
**Entscheidung:** (F-296, Nutzer 2026-12-11 mit Bild der Hyjal-Bossliste: "hier fehlen noch protaits suche sie wo auch
immer du willst")
- **Stellvertreter:** Kennt der Client keine Kreatur zur NPC-Nummer eines Bosses (der NPC-Scan nach Nummer hat sie in jeder
  Sprache gefragt und nichts bekommen, `npc_empty`, und kein Scan nennt einen Namen), zeigt sein Porträt die erste andere
  Kreatur seiner Begegnung bei AllTheThings (`crs`), die der Scan nennt, Hilfsfiguren zuletzt (`att_data.shown_first`).
  `build_dungeons.stand_ins` schreibt das je Boss als `faces` (0: das eigene) in `forever_dungeons_client.json` und
  `Data/DungeonData.lua`. Council of Thorns ist Basaltus (250080, dem Client unbekannt) und zeigt Ältester Sendariel
  (250082) desselben Rates. `npcs` bleibt die Nummer des Bosses (Kills, Beute, Suche), nur das Bild wechselt.
- **Erneut fragen:** Nennt der Client für eine NPC keine Anzeige-ID (`PROBE_TRIES` Nachfragen), fragt `W.SetPortrait`
  nach `T.DBOSS.RETRY_AFTER` s wieder, höchstens `RETRY_MAX` Mal je Sitzung; die Porträts, die dann noch diese NPC
  zeigen (auch die inzwischen dazugekommenen), fragen von selbst. Bisher blieb der Totenkopf die ganze Sitzung.
- **Gesucht und nicht gefunden:** Anzeige-IDs der Hyjal-Bosse hat keine der offenen Quellen (EG Link
  `creature_details` hat Barrow Deeps zum Teil, Hyjal nicht; ForeverDB, Drop Tables, AllTheThings keine), der
  Client keine `Creature`-Zeilen für Bosse. Valdrus Schwarzdorn (250079) kennt der Client mit Namen; ob er beim
  erneuten Fragen ein Bild bekommt, zeigt das Spiel (`/amisia selbsttest`, Zeile "Bossbilder": `250079=-/…` heißt
  weiter keins).
**Grund:** Zwei Totenköpfe in der Hyjal-Liste (2.137.0): Council of Thorns, dessen Kampf-NPC der Client nicht kennt, und
Valdrus, den eine einzige abgelaufene Nachfrage für die Sitzung auf "keins" setzte. Ändert D-193 ("einmal je Sitzung").
**Durchgesetzt durch:** `tests/test_portrait_face.lua` (erneut gefragt, von selbst, höchstens `RETRY_MAX` Mal,
Stellvertreter), `tools/tests/test_build_dungeons.py::test_a_boss_the_client_knows_no_creature_of_shows_another_of_its_encounter`.

## D-223 Soft-Reserves: jeder Export ganz, Namen am Item, Set-Marken und verdeckte Listen

**Datum:** 2026-12-13
**Entscheidung:** (F-297, Nutzer 2026-12-13 mit Bild einer Forever-Liste auf softres.it: "wenn loot dropt das man auch genau auf
den items sieht wer die reserverd hat ... check des ganz genau") Ergänzt D-44 und D-53. Geprüft an den vier Exporten dieses
Raids und am Verhalten von Gargul 8.1.6 (nur gelesen, kein Code übernommen).
- **Alle vier Exporte:** Der LootReserve-Export nennt die Item-ID `Item` und den Namen `Player`; mit einer Namensspalte gilt
  `Item` als ID, wenn darin nur eine Zahl steht. Der Code schreibt seit dem Umbau der Seite `updated_at` statt `updatedAt`. CSV
  bringen Notiz und softres +1 mit, Anführungszeichen gehen über Zeilenenden.
- **Nichts geht still verloren:** Ein Name, den Amisia nicht lesen kann, steht in Vorschau und Ergebnis; eine fehlende Spalte wird
  genannt; ein Text ohne Reservierung ersetzt die geladene Liste nicht. Der Tooltip nennt auch, wer nicht in der Gruppe ist
  (höchstens drei), denn ein Tippfehler sähe sonst aus wie "keiner da".
- **Namen am Item:** im Lootfenster am Fuß des Elements (zweizeiliger Itemname: kleine Schrift), unter dem Würfelfenster des
  Spiels und im Würfel-Fenster. Der Tooltip nimmt dieselben Farben (Klasse, "du" grün, nicht in der Gruppe grau). Ein Vorname, den zwei im Raid tragen, steht so da, wie er auf der Liste steht; geraten wird nicht.
- **Verwandte Items** (`linkedItems`): Der Kopf der anderen Fraktion (Onyxia, Nefarian) und die Set-Teile einer Set-Marke zählen
  für das, was fällt, auch beim Würfeln und bei den Lootregeln. Nicht umgekehrt: Die Marke gehört drei Klassen, am Set-Teil
  stünden sonst Fremde. Die Teile kennt Amisia nur mit dem Modul Dungeons & Raids.
- **Verdeckte Listen** (`hidden`): nicht geteilt, eine vorher geteilte Liste geht bei den Raidern weg, `!sr <Item>` nennt
  niemanden, `!sr` nur die eigenen. Fällt das Item, nennen Loot-Ansage und Runde die Namen trotzdem: Dann muss der Raid wissen,
  wer dran ist. Nur der Gargul-Code sagt, dass eine Liste verdeckt ist; die CSV-Exporte sagen es nicht.
- **Nicht gemacht:** kein Laden von der Seite (ein Addon kommt nicht ins Netz), keine Bonus-Würfe, keine Übernahme der softres +1 in
  Amisias Zählung (D-22), kein automatisches Zuordnen von Tippfehlern (Vorschläge zum Anklicken, F-108).
**Grund:** Ein reserviertes Item, dessen Reservierung niemand sieht, geht an den Falschen.
**Folge:** Neue Einstellung `softres.lootNames`, neues Feld `softres.hidden`.
**Durchgesetzt durch:** `tests/test_softres_exports.lua`, `tools/tests/test_softres_samples.py`.

**Nachtrag 2026-12-20:** (F-337, Nutzer mit Bild des SR-Fensters: "nur den richtigen Kopf für die Fraktion") Die
Beute des SR-Fensters (`SRRound.Loot`) lässt den Kopf der anderen Fraktion weg (`ns.OtherSideHead`: 18422/19002 Horde,
18423/19003 Allianz), wie die ganze Beute eines Bosses (D-203, F-288). Ohne bekannte Fraktion bleiben beide; der Speicher
der Liste merkt sich die Fraktion. Eine Reservierung des anderen Kopfs (Import, Link) bleibt gültig und zählt über TWINS
für den gefallenen. Durchgesetzt durch `tests/test_softres_round_faction.lua`.

## D-224 Klicks der Lootleitung an Items, +1 und Link bei den Soft-Reserves

**Datum:** 2026-12-13
**Entscheidung:** (F-298, F-299; Nutzer 2026-12-13 mit Bildern eines anderen Loot-Addons: "+1, Link und Klicks")
- **+1:** Die Ansicht Raider der Seite Soft-Reserves zeigt neben der Zahl der Reservierungen das Plus-Eins aus Amisias eigener
  Zählung, nicht das von softres.it (D-22).
- **Link:** "SR-Link posten" sagt `https://softres.it/raid/<Kennung>` in den Schlachtzugschat. Das ist die einzige Ausnahme von "kein
  Link dorthin" der Spec `2026-10-11-softres-gargul.md`. Nur mit dem Gargul-Code, denn nur er nennt die Kennung, und nur ein Offizier.
- **Alt-Klick in den Taschen** startet sofort eine Runde wie im Lootfenster, aber enger: nur die Lootleitung, nur ab Grün, nur ein
  Item, das noch handelbar ist. Ein Link im Chat startet nie etwas. Freie doppelte Stücke ergeben mehrere Gewinner; schon vergebene
  zählen nicht mit. "Vergeben" öffnet den Vergabe-Dialog mit dem Gewinner, übergeben wird mit dem Handel-Helfer (D-39).
- **Strg+Shift-Klick** gibt ein Item nach einer Rückfrage an den Entzauberer der Einstellungen, wie "Entzaubern" im Dialog.
- **Tasten im Tooltip** nur für die Lootleitung und nur, wo die Klicks wirken.
- **Nicht gemacht:** keine Gebote um Gold.
**Grund:** Beute wird oft erst eingesammelt und später verteilt.
**Folge:** `rolls.bagClick`, `rolls.clickHints`, `awards.deClick`, jede abschaltbar.
**Durchgesetzt durch:** `tests/test_item_clicks.lua`, `tests/test_softres_page.lua`, `tools/tests/test_contracts.py` (der Link steht genau einmal).

## D-225 Handel im Gruppenchat ansagen, ab Werk nur als Lootleitung

**Datum:** 2026-12-13
**Entscheidung:** (F-300; Nutzer 2026-12-13 mit Bild der Handelsansagen eines anderen Loot-Addons: "das auch noch") Nach einem
abgeschlossenen Handel nennt je eine Zeile, was gegeben und was erhalten wurde: Items, Gold, Verzauberung. Jede Art hat ihren Schalter.
- Ab Werk nur als Lootleitung und Items ab Grün, sonst füllten Wasser und Gesundheitssteine den Raidchat. "Verzauberungen immer" ist aus.
- Nur ein Handel mit jemandem aus der Gruppe: Was du in der Stadt mit Fremden handelst, geht den Raid nichts an.
- Angesagt wird nur, was der Client als abgeschlossen meldet. Ist die Meldung geheim (Bosskampf), sagt Amisia nichts.
**Grund:** Der Raid sieht, dass ein vergebenes Item wirklich übergeben wurde.
**Folge:** Neue Einträge `trade.announce` und `trade.say*` im Abschnitt Handel-Helfer, nur auf Forever. Läuft daneben ein anderes
Loot-Addon mit Handelsansagen, stehen sie doppelt da; dann eine von beiden ausschalten.
**Durchgesetzt durch:** `tests/test_trade_announce.lua`.

## D-226 Plündermeister über Gruppenbeute: erst ein Test auf dem eigenen Client, gepasst wird nur mit Zustimmung

**Datum:** 2026-12-13
**Entscheidung:** (F-301, F-302; Spec `docs/specs/2026-12-13-pluendermeister-gruppenbeute.md`, Nutzer "passt, bauen")
- **Ziel:** Alle mit Amisia passen automatisch, der Plündermeister bekommt die Beute und verteilt sie mit Runde und Vergabe.
- **Amisia drückt bei anderen nur "Passen"**, nie "Bedarf" oder "Gier", und nur nach einem "Ja" des Raiders, einmal pro Raid.
  Legendäre Items sind immer ausgenommen.
- **Stufe 1:** ein Test nur auf dem eigenen Client, für Offiziere, nach einer Rückfrage. Er zeigt, ob das Spiel ein Passen ohne
  Klick annimmt, auch im Bosskampf, und hält jedes Ergebnis fest. Ein Item, das Amisia nicht lesen kann, bleibt dem Spieler.
- **Stufe 2** mit den Nachrichten an den Raid erst nach einem guten Ergebnis.
**Grund:** Verweigert das Spiel das Passen im Bosskampf, wäre der ganze Modus wertlos, und der Raid würde es mitten im Abend merken.
**Folge:** Neuer Schlüssel `groupLoot`, Befehl `/amisia beute`, Eintrag im Menü des eigenen Porträts.
**Durchgesetzt durch:** `tests/test_group_loot.lua`.

**Nachtrag 2026-12-13 (Stufe 2 ohne den Test):** Der Nutzer zum Testeintrag im Porträt-Menü: "ich will nicht", dazu ein Bild des
Eintrags "Plündermeister starten" eines anderen Loot-Addons: "sondern das", "schau wie gargul es macht".
- Der Test (F-302) ist weg, der Plündermeister (F-301) ist gebaut. Das Vorbild passt und würfelt ohne Klick des Spielers, also nimmt
  das Spiel es an. Lehnt der Client einen Klick doch ab, sagt Amisia es, und das Würfelfenster bleibt stehen.
- Vom Vorbild übernommen ist nur Verhalten, kein Code (Lizenz): das Würfelfenster nach dem Klick schließen, die Rückfrage bei
  gebundenen Items für den eigenen Bedarf bestätigen, nicht passen, wenn der Plündermeister offline oder außer Sicht ist.
- Es bleibt bei der Zustimmung: einmal pro Raid gefragt, jederzeit abschaltbar, bei Raidern nur "Passen". "Zufälliger Spieler" und
  "zugewiesener Spieler" gibt es weiter nicht, das machen Runde und Vergabe.
- Rezepte und Begleiter würfelt jeder selbst, weil sie nach dem Aufheben oft nicht handelbar sind.
- Ohne ein einziges "Ja" würfelt Amisia auch beim Plündermeister nicht: Sonst nähme er allein allen die Items weg.
- Lootleitung ist, solange der Modus läuft, der Plündermeister, nicht der Raidleiter (Ausnahme von D-27).
**Folge:** Nachrichten `GL`, `GA`, `GW`, Abschnitt `grouploot`, Fenster `AmisiaGroupLootFrame`.

## D-227 Würfel-Fenster: der beste Wurf steht da, in der Reihenfolge der Lootleitung

**Datum:** 2026-12-14
**Entscheidung:** (F-303; Nutzer 2026-12-14: "alle tasten gleich groß ... gleich abstand und zentriert", "den roll der personen
anzeigen in klassen farbe immer den höchsten") Ergänzt D-38.
- **Vorn** ist, wer die Runde gerade gewinnen würde: Reserviert vor Mainspec vor Offspec, dann die Zahl, mit dem Grund in Klammern.
  Eine Offspec-95 über einer Mainspec-10 wäre der höhere Wurf, aber nicht der Gewinner. Bei gleichem Stand stehen beide Namen da.
- **Gelesen** wird jeder Wurf aus den Systemzeilen des Servers, wie der eigene; es gibt keine neue Nachricht. Es zählt wie bei der
  Lootleitung der erste Wurf, nur in der Gruppe, im Stechen nur die Beteiligten, nur bis die Uhr abläuft. Die eigene Runde der
  Lootleitung nimmt deren Rangliste (Handeinträge, Probe).
- **Nicht gewusst:** Ob die Lootleitung das Plus-Eins einrechnet (`rolls.plusOrder`), weiß das Fenster der Raider nicht; den
  Gewinner sagt weiter nur das Ende der Runde. Laufen mehrere Würfel-Items nebeneinander, zählt fremdes Würfeln für keines.
- **Tasten:** jede ein Drittel der Breite, 8 px auseinander, jede Zeile in der Mitte; vier stehen zwei und zwei, fünf drei und zwei.
  Der Preis einer EPGP-Runde steht kurz da ("Bedarf: 150 GP").
**Grund:** Die Raider sahen nur ihre eigene Zahl und mussten die anderen im Chat suchen.
**Durchgesetzt durch:** `tests/test_roll_window_leader.lua`.

## D-228 Quelle einer Vergabe aus der Leiche und dem Bosskill, nie aus einer anderen Instanz, nie "?"

**Datum:** 2026-12-14
**Entscheidung:** (F-304; Nutzer 2026-12-14 mit einem Bild der Vergaben von Onyxias Hort: "immer die richtige quelle anzeigen und
kein ? hier ist alles von ony") Ergänzt und ändert D-215.
- **Reihenfolge** (`ns.AwardBoss`): die eigene Quelle; das Lootfenster, in dem das Item lag; der eine Boss dieses Raids, der es
  laut Beutedaten fallen lässt; der Boss, der höchstens 10 Minuten vorher starb, solange kein neuer Versuch begann
  (`ns.KillBefore`; für grüne Items, die die Aufnahme im Lootfenster nicht festhält).
- **Name der Leiche** (`ns.DropSource`): Der Client hält den Namen des Ziels im Raid oft geheim, die GUID der Leiche nicht. Die
  NPC-Id darin gibt den Namen aus dem NPC-Scan; eine Truhe oder ein NPC ohne gescannten Namen gehört zum letzten Kill. Die Aufnahme
  schreibt ihn gleich ins Lootfenster, also auch in den Export.
- **Keine andere Instanz:** `ns.ItemBoss(item, inst, true)` fragt nur den Raid selbst. Ein schon gespeicherter Boss einer anderen
  Instanz ("General Drakkisath" in Onyxias Hort) zählt nicht, wenn der Raid ihn weder getötet noch gelootet hat.
- **Nichts bekannt:** Die Seite zeigt den Namen des Raids. Gespeichert bleibt "?", der Discord-Text sagt weiter "Ohne Boss".
- **Alte Vergaben** werden weiter nicht umgeschrieben (Prüfsummen des Syncs); der Export liest die gespeicherte Quelle.
- Ein Spieler im Ziel ist keine Quelle.
**Grund:** Im ersten Onyxia-Kill stand die Leiche mit "?" im Spielstand, obwohl GUID und Kill den Boss nannten.
**Durchgesetzt durch:** `tests/test_award_corpse_source.lua`, `tests/test_award_boss_source.lua`.

## D-229 Charaktere mehrerer Accounts: nur an den selbst gekoppelten Account, oder per Code

**Datum:** 2026-12-14
**Entscheidung:** (F-305, Spec `docs/specs/2026-12-14-charaktere-mehrere-accounts.md`; der Nutzer fragte nach den Charakteren seiner
anderen Accounts und wählte "Automatisch und Code") Ändert D-219.
- **Zwei Wege:** Gekoppelte Accounts gleichen sich per Flüstern ab, wenn beide online und in derselben Gilde sind; sonst trägt ein
  Code zum Kopieren denselben Stand. Ein Addon kann die SavedVariables eines anderen Accounts nicht lesen, einen dritten Weg gibt es nicht.
- **Kopplung nur von Hand auf beiden Seiten:** Die Anfrage öffnet nie ein Fenster, sie steht im Chat und auf der Seite Accounts. Beide
  zeigen dieselbe Zahl, die Rückfrage sagt, was der andere dann sieht. So kommt ein Gildenmitglied nicht an fremdes Gold, indem es hofft,
  dass jemand schnell "Ja" klickt.
- **Schlüssel statt Namen:** 64 Bit, je zur Hälfte von beiden Seiten, nur an den gekoppelten Account geflüstert. Ein Name allein genügt nicht, denn
  ein gelöschter Name kann neu vergeben werden; vor dem ersten Gruß muss die GUID aus der Gildenliste die bekannte sein, sonst geht nichts hinaus.
- **Eigene und fremde Bestände getrennt:** Die Charaktere anderer Accounts stehen nur in `AmisiaDB.charLinks`, nie in `account`,
  `raidcheck` oder `prof.cd`. Darum melden `AC`, `IV`, `PC` und `PB` der Gilde weiter nur den eigenen Account, und niemand gibt weiter, was er von
  einem dritten Account hat.
- **Derselbe Charakter in zwei Beständen** zählt einmal: der neuere Stand, der gespielte Charakter ist immer der eigene.
- **Der Code ist nicht verschlüsselt** und sagt das; er enthält keinen Schlüssel, wer ihn liest, bekommt also keine späteren Daten.
**Grund:** Wer mehrere Accounts spielt, sah im Reiter Charaktere nur einen Teil seiner Charaktere, seines Goldes und seiner Items.
**Folge:** Nachrichten `JA`, `JO`, `JL`, `JW`, `JX`, Blob `JC`, Schlüssel `AmisiaDB.charLinks`, Einstellung `chars.sync`, Seite "Accounts".
Offen und nur im Spiel mit zwei Clients zu klären: wie schnell die Gildenliste den anderen als online meldet.
**Durchgesetzt durch:** `tests/test_char_sync.lua` (Kopplung, Abgleich, Fremde, Kampf, verlorener Schlüssel, gleiche Kennung, nur Flüstern),
`tests/test_char_sync_review.lua` (doppelte und gekreuzte Anfragen, vergebener Name, anderer Charakter, zu groß),
`tests/test_char_links.lua` (Code, Prüfung der Felder, älterer Stand, Grenzen), `tests/test_chars_accounts_page.lua`,
`tools/tests/test_contracts.py::test_every_message_kind_has_its_row_and_no_row_is_left_over`.

## D-230 Barrow Deeps mit dem Bild des Nutzers aus dem Addon-Ordner, bis die Datei des Clients bekannt ist

**Erledigt 2026-12-15:** Build 1.60.1.71427 zeigt die Zeile 646 von LoadingScreens (Datei 7963774). Die Datei des Clients gilt,
`PICTURES` ist leer, die Bilddatei `barrow.blp` (Ordner `Media` des Moduls) und ihr Eintrag in THIRD-PARTY.md sind entfernt. Der Weg für solche Bilder bleibt.

**Datum:** 2026-12-14
**Entscheidung:** (F-306; Nutzer 2026-12-14 mit dem Ladebild: "nimm das bild für den raid barrow deeps", nach der Rückfrage zur Suche
der Datei im Spiel noch einmal "mein bild") Ergänzt D-192 und D-217.
- **Ausnahme von "der Client zeichnet seine eigene Datei":** Für Barrow Deeps lag das Bild als `barrow.blp` im Ordner `Media` des Moduls im
  Addon (342 KB), ohne Rand und ohne den Mauszeiger des Screenshots. Es ist eine Grafik des Spiels und gehört Blizzard, sie steht nicht unter der GPL.
- **Reihenfolge:** das eigene Ladebild des Clients, dann dieses Bild, dann Kompendiumbild, Ersatzbild und allgemeines Bild. Sobald
  LoadingScreens die Zeile 646 zeigt, gewinnt die Datei des Clients von selbst; dann fällt das Bild weg (`PICTURES` in `build_dungeonart.py` und die Datei).
- Weitere solche Bilder nur, wenn der Nutzer sie gibt und die Datei des Clients nicht bekannt ist.
**Grund:** Map nennt für Barrow Deeps den Ladebildschirm 646, aber LoadingScreens hat die Zeile nicht, und der Nutzer will das richtige Bild jetzt.
**Folge:** Neuer Ordner `Media` im Modul Dungeons & Raids; ein neues Bild braucht einen ganzen Neustart von WoW, der Hinweis nach dem Release zählt
jetzt die Bilder aller Addon-Ordner.
**Durchgesetzt durch:** `tools/tests/test_build_dungeonart.py::test_the_pictures_of_the_addon_are_there_and_whole`, `tests/test_dungeon_journal.lua`.

## D-231 Gewinner der Gruppenbeute werden Vergaben, zählen aber nirgends

**Datum:** 2026-12-14
**Entscheidung:** (F-307, Spec `docs/specs/2026-12-14-gruppenbeute-vergaben.md`; Nutzer 2026-12-14: "können wir die items im barrow deeps loot
speichern wer was bekommen hat ohne plündermeister", zum Vorschlag "Ja, eintragen")
- **Von selbst:** Wer im aufgenommenen Raid einen Wurf um ein blaues oder besseres Item gewinnt, bekommt eine Vergabe mit Boss und Notiz
  ("Gruppenbeute: Bedarf 87"). Grüne Items, Dungeons und der Gewinn des Plündermeisters über Gruppenbeute (D-226) bleiben außen vor.
- **Zählt nicht:** Gespeichert ist die Art "-", darum kein Plus-Eins und keine Punkte, auch nicht auf einem Client mit älterer Amisia: niemand hat
  das Item vergeben. Gezeigt und exportiert wird Bedarf als MS, alles andere als OS. Ein Offizier kann die Art ändern, dann zählt sie wie jede andere.
- **Dieselbe Kennung bei allen** (`f007` + Prüfsumme aus Raid, Item, Gewinner, laufender Nummer): Jeder Raider mit Amisia schreibt sie selbst, der Abgleich führt sie
  zusammen, und eine gelöschte kommt nicht wieder. Keine neue Nachricht, kein neues Feld im Abgleich.
- **Nachtrag:** Nach dem Login für Würfe, die ein `/reload` abschnitt, und für Raids bis 14 Tage zurück, die eine ältere Version ohne jede Vergabe aufnahm.
**Grund:** Im 10er-Raid ohne Plündermeister blieb die Seite Vergaben leer, und die Website erfuhr nicht, wer was bekam.
**Folge:** Einstellung `raidlog.groupAwards`. Übergabe-Liste und Würfelrunden lassen diese Vergaben außen vor. Gibt ein Gewinner sein Item weiter, ändert ein Offizier die Vergabe.
**Durchgesetzt durch:** `tests/test_group_awards.lua`, `tests/test_group_awards_sync.lua`.

**Nachtrag 2026-12-20 (F-342):** (Nutzer mit Bild "bekam: Penta Gramm, Flori Jr": "wenn einer das lootet, heißt es nicht,
dass er's bekommt") Ohne Plündermeister gewann die Raidleitung jedes Item per Bedarf und gab es weiter; gezählt wurden beide. Eine
Vergabe, die selbst keine Gruppenbeute ist (von Hand, aus der Tasche verrollt, Bank, Entzaubern, auch vom Abgleich), ersetzt eine
Gruppenbeute-Vergabe desselben Items aus den 2 Stunden davor, wer sie auch einträgt: zuerst die des eigenen Spielers, sonst die
des Gewinners mit den meisten Gruppenbeute-Gewinnen im Raid (wer alles lootet, gibt weiter), dann die jüngste. Sie geht zu den
Grabsteinen mit `carriedBy`; eine eigene Vergabe meldet das dem Abgleich, "Rückgängig" holt sie zurück. Raids der letzten 30 Tage
bereinigt jeder Client einmal je Login still und gleich (`ns.CarryFix`); was schon ersetzt wurde, zählt nicht zweimal. Am echten
Spielstand vom 20.12.: 7 von 10 Gruppenbeute-Vergaben an Flori Jr ersetzt, 3 nie weitergegebene bleiben. Durchgesetzt durch
`tests/test_group_awards_carry.lua`.

**Nachtrag 2026-12-30:** Eine Vergabe nimmt niemandem mehr die Gruppenbeute weg, wenn schon feststeht, wessen Stück sie weitergab: die markierte Vergabe
(`carriedBy`), ein freier Grabstein desselben Items oder ein Gewinn des Plündermeisters über Gruppenbeute (`nb`) aus den 2 Stunden davor. Eine von Hand
zurückgeholte Vergabe bleibt. `ns.CarryFix` lässt Raids in Ruhe, deren Buch von einem anderen Client kam: der Abgleich trägt `carriedBy` nicht, und ein Client ohne
dieses Wissen löschte beim nächsten Login einem zweiten Gewinner sein Item. Im Zweifel bleibt eine Vergabe stehen. Ein Drop zählt einmal, welche Meldung auch
zuerst kommt (`tests/test_audit_loot_group.lua`).

## D-232 Wege, Bossorte und Durchgänge der Karten aus zwei GPL-Addons, über Weltkoordinaten geprüft

**Datum:** 2026-12-14
**Entscheidung:** (F-308, Spec `docs/specs/2026-12-14-dungeonwege.md`; Nutzer 2026-12-14: "such man addon die ini und raid maps am besten machen
lad die runter und schau wie man das am besten für uns verbessern kann", zu den sieben Schritten "Bosse und Weg (1+2)") Ergänzt D-202 und D-218.
- **Zwei Quellen, je eine Hälfte:** die neuen Dungeons und die Raids aus dem Addon, das schon die Kacheln gibt (D-218), die alten Dungeons aus einem
  zweiten GPL-3.0-Addon. Die alten Wege des ersten sind von den Karten einer fremden Seite abgezeichnet und werden nicht gelesen.
- **Nur Text, kein Bild, nichts ausgeführt:** `tools/import_dungeonways.py` liest die Dateien als Text und schreibt `tools/forever_dungeon_ways.json`.
- **Alles geht über die Welt:** Eine Seite der zweiten Quelle ohne eigene Weltmatrix wird nur übernommen, wenn mindestens vier gemeinsame Punkte
  (Questziele, unsere Bossorte) auf 8 Pixel passen, ohne Drehung, und der Weg auf unseren Kacheln liegt. Sonst fehlt der Weg lieber.
- **Reihenfolge der Bossorte:** in Forever gesehen ("f"), dann Wege ("g", unsicher "?"), dann Classic-Daten. Der Tooltip sagt es.
- **Gold bis zum nächsten Boss der Liste** (derselbe wie in Dungeon-Leiste und Goldring), am Stück vom letzten toten Boss davor oder vom Anfang des
  Flügels; der übliche Weg hat oft eine andere Reihenfolge als die Bossliste und darf an lebenden Bossen vorbeiführen.
- **Boss auf einer anderen Ebene als sein Weg:** Am Ende des Weges steht eine Tür zu seiner Ebene. Die Tür zur Ebene des nächsten Bosses leuchtet golden.
- **Eigene Position auf Ebenen ohne Bild:** Sie gelten nur, wo sonst keine Ebene ist oder der Spieler sie mit den Pfeilen wählt.
- **Durchgänge als Tür** ohne "hinauf" oder "hinunter": Die Höhen der neuen Ebenen kennt keine Quelle.
- **Nummern der Bossorte:** ForeverDBs Bossliste zählt die von Forever ergänzten Begegnungen 3758 bis 3761 mit, seine Bossorte nicht.
  `boss_orders` lässt sie aus; vorher standen in den Schwarzfelstiefen und in Düsterbruch Bosse am Platz des Nachbarn.
**Grund:** Den Karten der neuen Raids fehlten Bosse und Eingang, und die Frage im Dungeon ist "wo lang?", nicht nur "wo bin ich?".
**Folge:** Einstellung `dungeonmap.way`; vier Ebenen ohne Kacheln werden gezeigt; der Hyjalgipfel bekommt seine Begegnungen in fester Reihenfolge.
Bekannt: In einigen alten Dungeons endet der Weg ein Stück neben dem Bossbild, weil die zwei Quellen den Boss an verschiedenen Orten führen.
Offen: Der Textteil CREDITS der zweiten Quelle nennt noch GPL v2, ihre TOC und die beiliegende Lizenz GPL-3.0; Amisia hält sich an die Lizenzdatei.
**Durchgesetzt durch:** `tests/test_dungeon_ways.lua`, `tools/tests/test_import_dungeonways.py`,
`tools/tests/test_build_dungeonmaps.py` (Nummern, Wege, Kartenrand).

## D-233 SR-Runde im Spiel: die Liste der Lootleitung, Einträge als Steuer-Nachrichten

**Datum:** 2026-12-15
**Entscheidung:** (F-309, Spec `docs/specs/2026-12-15-sr-fenster.md`; Nutzer 2026-12-15: "können wir die sr so wie bei [dem Reserve-Addon]
machen das wir ein fenster haben und alle raider können darüber ihr srs machen und dann alles wie sonst mit dem verrollen")
- **Eine Liste:** Die Runde schreibt in `AmisiaDB.softres` der Lootleitung (neu mit `src = "round"` oder in die geladene Liste, wenn sie
  behalten wird). Rolls, Markierungen, Tooltip, `!sr`, Erinnern und Teilen (F-107) lesen sie wie nach einem Import; beim Verrollen ändert sich nichts.
- **Wer startet:** Offiziere in der Offiziersansicht oder Raidleiter/Assistent, in einem eigenen Raid, nur auf Forever (die Raiddaten fehlen auf
  TBC und Era). Ein Raider nimmt eine Runde nur von Leiter/Assistent seines Raids oder einem geprüften Offizier der eigenen Gilde.
- **Nur die Lootleitung schreibt:** Raider fragen per `SW`, die Lootleitung prüft (offen, im Raid, frei, Doppel erlaubt) und antwortet per `SA`.
  Eine Anfrage gilt immer für den Absender, den der Server nennt; 30 je Minute und Raider.
- **Keine Blobs:** Die Einträge gehen als `SI` (Steuer-Nachrichten, `<item>=<namen>`), weil Blobs nur von Gildenmitgliedern genommen werden
  und Randoms im Raid sonst nichts sähen. Ein Hash in `SS` zeigt, ob ein Raider alles hat; sonst fragt er (`SW ?`, höchstens alle 10 s).
- **Verdeckt:** keine `SI`, die Liste ist `hidden` (wie D-223) und wird nicht geteilt; jeder erfährt nur seine eigenen per `SA`.
- **`!sr [Item]` reserviert** per Flüstern, solange die eigene Runde offen ist (`!sr weg [Item]` nimmt zurück); ohne offene Runde bleibt es die Frage.
- **Erlaubt** ist jedes Item, das der Client kennt (auch per Link, wenn die Daten es keinem Boss zuordnen); die Bossliste kommt aus den Kerndaten.
- **"Ich will nichts reservieren"** (`round.none`) zählt im Abgleich als reserviert.
- **Eine Liste, eine Runde:** Ein Import, "Leeren" oder eine übernommene Liste beendet die eigene Runde zuerst; solange sie offen ist, wird die
  Liste nicht mit der Gilde geteilt (erst nach dem Schließen), und eine neuere Liste eines Offiziers kommt nur als Angebot. Eine Runde, die
  älter als 12 Stunden ist, endet von selbst. Eine verdeckte softres.it-Liste bleibt in der Runde verdeckt.
- **Last:** Raider lesen ihre eigenen SRs aus den Einträgen und fragen nur, was fehlt, versetzt um 2 bis 12 s; `?` höchstens alle 10 s je Raider;
  eine lange Namensliste geht in Teilen (`a`).
**Nachtrag 2026-12-15 (Nutzer: "können wir die sr runde auch schon in der grp starten", "trash und recipes pro raid", "sr abbrechen
button ... falls man den falschen raid ausgewählt hat"):** Die Runde geht auch in einer eigenen Gruppe, Nachrichten und Ansagen dann in den
Gruppenkanal; wird sie zum Raid, läuft die Runde dort weiter (wie beim verbreiteten Reserve-Addon). Starten dürfen dort der Gruppenleiter und
Offiziere. Das Fenster zeigt je Raid "Trash" und "Rezepte" nach Beruf, aus Amisias eigenen Daten (Trash-Quelle, Drops der Gilde in der Instanz,
Berufsdaten), nie aus den Daten eines fremden Addons. "Abbrechen" beendet die Runde und holt die Liste davor zurück (nur im Speicher bis zum
nächsten Start); eine behaltene Liste bleibt mit dem, was reserviert wurde.
**Nachtrag 2026-12-15 (Nutzer: "items ... Hard Reserven und die kann dann keiner mehr auswählen", "button wo wir alle raider sehen",
"fenster kleiner und größer ziehen"):** Hard-Reserves wählt die Lootleitung im Startfenster aus der Beute des Raids (wie das andere Addon: vor dem
Start, in der Runde nicht änderbar); Amisia merkt sie sich je Raid (`settings.srHard`). Sie stehen in der `hard`-Liste wie die vom softres.it-Code
(ohne Empfänger: "HR"), niemand reserviert sie, alle erfahren sie per `SH`. Der Knopf "Raider" zeigt alle in Gruppe oder Raid mit ihrem Stand
(nicht für Raider einer verdeckten Runde); das SR-Fenster lässt sich am Griff unten rechts in der Größe ziehen.
Der Knopf "SR-Runde starten" ist grün wie "Importieren", nur grün (Nutzer: "so machen wie der Importieren button nur in grün"):
`W.Button` mit `opts.green` (`W.GreenButton`: die roten Teile grau, dann `T.GREEN_BUTTON`); ein grüner Knopf zählt nicht zu den roten
Knöpfen von D-67 (`tools/ui_layout.py` red, `tests/uidump.lua` `green`).
"Beenden" ist ein roter Knopf wie "SRs schließen" (Nutzer 2026-12-15); das SR-Fenster gehört nicht zu den Aufnahmen der Layout-Regel.
**Grund:** Ein Raidabend ohne softres.it-Link und Einfügen; Raider aus anderen Gilden sollen mitmachen können.
**Folge:** Nachrichten `SS`, `SW`, `SA`, `SI`; `softres.round`; Einstellungen `softres.roundOpen`, `softres.roundChat`; neue Dateien
`Raid/SoftResRound.lua`, `UI/SoftResWindow.lua` (Forever): nach dem Release WoW ganz neu starten.
**Durchgesetzt durch:** `tests/test_softres_round.lua`, `tests/test_softres_round_window.lua`.


**Nachtrag 2026-12-16:** (Nutzer: "wenn ein Offi das gestartet hat, dass er das auch nur er das schließen kann, nicht jeder") Solange
ein Client die Runde eines anderen hält, startet er keine eigene (`R.OtherHost`; "SR-Runde starten" ausgegraut, sein Tooltip und der
Versuch zu starten sagen warum); erst ihr Ende (`SS ... x`) oder 480 s ohne Nachricht geben den Start frei. Schließen, Öffnen, Beenden und Abbrechen kann ohnehin nur
der Client, der sie gestartet hat. Ein Raider, der später kommt, nimmt die geflüsterte Antwort des Leiters auch an, wenn das Spiel den
Absender dort anders schreibt (mit Realm); vorher sah er nur seine eigenen SRs.

**Nachtrag 2026-12-16 (Last):** (Nutzer: "checken, ob das Add-on überlastet ist, wenn mehrere gleichzeitig") Das Spiel lässt etwa eine
Addon-Nachricht je Sekunde zu; mit einem `SI` je Änderung und einem `SA` je Anfrage hatten 15 Raider mit je 2 SRs erst nach 55 s alles.
Jetzt gehen die Änderungen einer Sekunde in einem `SI`, und eine Reservierung, die geklappt hat, bekommt kein `SA`: der Raider sieht sie am
eigenen Namen im nächsten `SI` (das löscht sein "wartet"). `SA` nur bei Ablehnung, verdeckter Runde, "nichts" und `?`. Ergebnis: 2 s. Ein
Raider mit älterer Version sieht bei Erfolg bis zu 30 s "wartet", die Liste stimmt trotzdem.
## D-234 Roll-Fenster: was noch zu verrollen ist, und Items hineinziehen

**Datum:** 2026-12-15
**Entscheidung:** (F-310; Nutzer 2026-12-15: "können wir auch items in das rollfenster reinziehen zum verrollen oder dort auflisten was noch
verrollt werden kann und wenn man drauf klickt kann man einen roll starten") Läuft keine Runde, steht im Roll-Fenster an Stelle der Würfe die
Liste "Noch zu verrollen": die Items des offenen Lootfensters ab der Plündergrenze (Kopien gezählt), dann die Items in den Taschen, die noch eine
Handelszeit zeigen und eine Kopie ohne Vergabe haben. Ein Klick startet die Runde mit denselben Prüfungen wie der Alt-Klick; über einer beendeten
Runde holt der Link "Noch zu verrollen (N)" die Liste. Ein auf das Fenster gezogenes Item startet seine Runde.
- **Nur mit Handelszeit:** Ein beim Anlegen gebundenes Item zeigt in den Taschen keine Handelszeit und ist von eigenen Items nicht zu
  unterscheiden; es fehlt in der Liste, Alt-Klick und Hineinziehen gehen weiter.
- **Billig genug:** Die Handelszeit liest ein Tooltip je Taschenplatz; die Liste wird höchstens alle 3 s und nach `BAG_UPDATE_DELAYED` neu gelesen.
**Grund:** Nach einem Bosskill ist auf einen Blick zu sehen, was noch verteilt werden muss, auch nach dem Schließen des Lootfensters.
**Folge:** Keine neuen Daten oder Nachrichten.
**Durchgesetzt durch:** `tests/test_rollframe_pending.lua`.

## D-235 SR-Runde: eigene Items der Lootleitung; gerahmte Links im SR- und Roll-Fenster

**Datum:** 2026-12-16
**Entscheidung:** (F-311; Nutzer 2026-12-16: "von hand hinzufügen und beide fenster richtige buttons, schau wie LootReserve es macht")
- **Eigene Items:** Die neuen Rezepte der Forever-Raids stehen in keiner erlaubten Quelle bei ihrem Raid (ATT nur "new raid", ForeverDB "a
  creature in Forever", foreverchanges teils "Barrow Deeps, Any enemy"); die Liste eines anderen Addons wird nicht übernommen (D-03, D-04). Die
  Lootleitung trägt solche Items selbst ein, wie die "Custom Items" anderer Reservierungs-Addons: im Startfenster oder während der Runde im
  Fenster "Eigene Items" (Item hineinziehen, Link, ID oder bekannter Name; "Entfernen"), je Raid gemerkt (`settings.srExtra`, höchstens 60).
  Die Runde hält sie in `round.extra` und schickt sie als `SX` (wie `SH`), alle sehen sie in der Kategorie "Eigene Items" und reservieren sie
  wie jedes andere Item. Im Hash von `SS` stehen sie nur, wenn es welche gibt: eine Runde ohne eigene Items rechnet wie vorher.
- **Knöpfe:** (Nutzer: "buttons so lassen wie jetzt und besser sichtbar machen damit man gut erkennen kann das es ein button ist")
  Im SR-Fenster, seinem Start- und Auswahlfenster und im Roll-Fenster bleiben die leisen Aktionen goldene Wörter (D-67: ein roter Knopf je
  Ansicht), stehen aber in einem dunklen Feld mit goldenem Rahmen (`W.FramedLink`, `T.FRAMED`): der Rahmen hell unter der Maus, das Wort beim
  Drücken einen Pixel tiefer, gefüllt bei einer gezeigten Ansicht ("Raider"). So sind sie als Knopf zu erkennen, ohne das Rot-Budget zu ändern.
**Grund:** Was der Lootleitung fehlt, soll sie im Spiel ergänzen können, ohne auf Daten zu warten; die goldenen Wörter wurden nicht als Knopf erkannt.
**Folge:** Nachricht `SX`, Schlüssel `settings.srExtra`, Feld `softres.round.extra`.
**Durchgesetzt durch:** `tests/test_softres_round.lua`, `tests/test_softres_round_window.lua`.

## D-236 Soft-Reserves: eine frische Liste je Raidtag, nur der Raid, live bei allen

**Datum:** 2026-12-16
**Entscheidung:** (Nutzer: "dass die SR-Liste dann an dem Tag immer frisch ist ... nur die Leute, die im Raid sind"; und: wer den
Plündermeister übernimmt, soll alles sehen)
- **Frisch:** Eine Liste gilt 14 Stunden ab Import oder Rundenstart (`sr.at`; ohne `at` ihr Tag). Danach kommt sie beiseite
  (`softresOld`, eine Woche), und nichts liest sie mehr: Tooltip, Lootfenster, Würfeln, `!sr`, Teilen. Eine geteilte Liste, die älter ist,
  wird nicht genommen. Die Seite Soft-Reserves sagt "Die Liste vom ... ist abgelaufen" und kann sie mit "Wieder laden" zurückholen (sie
  zählt dann ab jetzt). 14 statt "bis Mitternacht": ein Raid über Mitternacht behält seine Liste. Eine eigene laufende SR-Runde wird nie
  beiseitegelegt (sie endet nach 12 Stunden von selbst).
- **Nur der Raid:** Reservieren konnten schon bisher nur Mitglieder der Gruppe (Fenster und `!sr`). Wer den Raid verlassen hat, steht im
  SR-Fenster grau mit "(nicht im Raid)"; "SRs schließen" fragt, ob seine Reservierungen entfernt werden.
- **Live bei allen:** Solange die Runde eines anderen Leiters offen und nicht verdeckt ist, hält jeder Client ihre Einträge als seine
  Soft-Reserve-Liste (`live`, `from` = der Leiter; eine eigene Liste bleibt), so dass ein neuer Plündermeister sofort mit SRs würfelt. Nur ein
  ganzer Stand wird übernommen (die Einträge stimmen mit dem Hash des Leiters überein; nach einem /reload bleibt bis dahin die alte Kopie).
  Solange sie gilt, nimmt der Client keine andere geteilte Liste (sonst ersetzten sich beide alle paar Minuten, `R.LiveHeld`). Mit dem
  Ende der Runde bleibt die Kopie als normale Liste des Leiters, bis seine geteilte Liste sie ersetzt (in einer Gruppe oder ohne Teilen
  kommt keine); eine leere geht, eine verdeckte Runde löscht eine Kopie der Runde davor. Nach "Abbrechen" bleibt die Kopie der
  abgebrochenen Runde bis zur nächsten Liste oder ihrem Ablauf. Die Runde selbst
  übergeben (ein anderer verwaltet sie weiter) ist ein eigener Schritt.
**Grund:** Alte oder fremde Reservierungen sollen in keinem Raid auftauchen; ein Wechsel des Plündermeisters soll nichts verlieren.
**Folge:** Schlüssel `softresOld`, Feld `softres.live`.
**Durchgesetzt durch:** `tests/test_softres_expiry.lua`, `tests/test_softres_round.lua`, `tests/test_softres_round_window.lua`.
**Nachtrag 2026-12-18:** (Nutzer: "Ich habe SR-Runde beendet, und Löschen gedrückt, aber die Items stehen hier bei ihm noch drin") Löscht der
Leiter seine Liste, gehen die Kopien bei allen sofort mit: `SS` mit `x` und `d`, auch in einer Gruppe, ohne Offiziersrang und gleich
nach dem Beenden. Bisher sagte es nur `SV -`, also nur im Raid und nur nach einer Ankündigung als Offizier. Beenden allein lässt die
Kopien weiter stehen (damit wird danach gewürfelt). Auch "Abbrechen" nimmt die Kopien jetzt bei allen weg (Nutzer am selben Tag: "fix das
auch"; ersetzt den Satz oben), und die Liste von vor der Runde wird gleich wieder geteilt.
Die Seite Soft-Reserves markiert Namen nur noch im Raid oder in der Gruppe mit "(nicht im Raid)"; in einer Gruppe gleicht sie mit der
Gruppe ab (F-325, `ns.SoftResRoster(true)`). Der Import und `/amisia sr pruefen` vergleichen weiter nur mit einem Raid.
**Durchgesetzt durch:** `tests/test_softres_round.lua`, `tests/test_softres_page.lua`.

## D-237 SR-Runde übergeben

**Datum:** 2026-12-16
**Entscheidung:** (F-317, Spec `docs/specs/2026-12-16-sr-uebergabe.md`; Nutzer: "dass er auch alles sieht und alles machen kann, dass es
einfach reibungslos weitergeht") Der Leiter einer SR-Runde kann sie einem anderen geben, der eine Runde führen darf und Amisia hat: von
selbst gefragt, wenn ein solcher Lootleitung wird (`softres.roundHandover`), sonst über "Übergeben..." im SR-Fenster. Der Neue bekommt
den ganzen Stand geflüstert (`SG`, auch bei verdeckter Runde), prüft ihn am Hash, bestätigt mit einem Klick (`SK ok`) und führt die
Runde mit derselben Nummer weiter; der Alte behält die Liste als live Kopie, sagt dem Raid, wer sie führt (`SG t`: Raider außerhalb
der Gilde nehmen ihn dann für diese Runde an), und antwortet auf `!sr` mit dem Hinweis auf den Neuen. Kein "Abbrechen" danach.
Ohne Antwort in 60 s oder mit "Ablehnen" bleibt die Runde, wo sie ist.
**Grund:** Ein Wechsel der Lootleitung mitten in der Reservierung soll nichts verlieren und niemanden neu reservieren lassen.
**Folge:** Nachrichten `SG`, `SK`, Einstellung `softres.roundHandover`.
**Durchgesetzt durch:** `tests/test_softres_handover.lua`.
**Nachtrag 2026-12-17:** (Nutzer, nach dem ersten Test in einer Fünfergruppe: "dass diese Fenster nicht automatisch kommt, sondern nur,
wenn derjenige, der das gestartet hat, das übergeben will, aber es halt auch nur an Offi, Raidleiter oder Plündermeister") Keine
Frage mehr von selbst: übergeben wird nur über "Übergeben..." im SR-Fenster; die Einstellung `softres.roundHandover` und
`ns.LootLeadNow` fallen weg. Übernehmen kann nur, wer ein Amisia ab 2.154.0 hat und Offizier der eigenen Gilde, Raidleiter (im Raid,
nicht der Anführer einer Fünfergruppe) oder Plündermeister ist (`ns.MasterLooterNow`); `R.Handover` lehnt jeden anderen gleich ab,
und der Plündermeister nimmt ein Angebot auch ohne Leitung oder Assistent an; die Raider nehmen ihn als Leiter der Runde an
(`mayHost`), auch wer erst später in den Raid kommt.
Zweiter Nachtrag am selben Tag (Nutzer: "nur wenn der Gruppenanführer oder Raid-Anführer switcht und damit auch automatisch der
Plündermeister, dann soll automatisch gefragt werden. Nicht vorher"): Die Frage kommt wieder, aber nur, wenn der Anführer der Gruppe
oder des Raids wechselt (`ns.GroupLeaderNow`, verglichen mit dem zuletzt gesehenen) und der Neue auch den Loot führt (er ist der
Plündermeister, oder es gibt keinen) und übernehmen darf; nie bei einem Beitritt oder einer anderen Änderung der Gruppe, einmal je
neuem Anführer, ohne Einstellung. Grund: In einer Fünfergruppe ist der Anführer oft ein
Raider; ihm wurde die Runde angeboten, obwohl er sie nicht führen soll, und ein Amisia ohne Übergabe zeigte gar keine Frage.
**Nachtrag 2026-12-18:** (Nutzer: "können wir bei Übergabe zeigen, wem ich es übergeben kann? In der Gruppe oder im Raid?") Das Menü
nennt zu jedem, der kann, warum (Raidleiter, Plündermeister, Offizier), und grau, wer dürfte, aber kein oder ein zu altes Amisia hat
(`R.HandoverList`, `RW.HandoverMenu`). Bis 2.157.0 warf es beim Öffnen einen Lua-Fehler; der Test drückt jetzt den Knopf.

**Nachtrag 2026-12-20:** (Prüfung des SR-Fensters) Das Ja des neuen Leiters macht ihn noch nicht zum Leiter: Er schickt SK "ok" und
wartet auf das SG "t" des alten Leiters (`R.BecomeHost`); bis dahin nimmt er weiter auf, was der alte nachschickt. Ohne Bestätigung
nach 20 s sagt eine Zeile, dass die Übergabe nicht zustande kam. Ja geht nur bis 55 s nach dem Angebot (der alte wartet 60 s).
`R.Finish` und `R.Cancel` verwerfen ein wartendes Angebot. Vorher führte ein spätes Ja zu zwei Leitern derselben Runde, und ein Ja nach
"Beenden" holte die Runde zurück. Ältere alte Leiter senden "t" ebenso; ein älterer neuer Leiter übernimmt wie bisher sofort.
"Laden" eines alten Raids beendet die eigene Runde vorher (wie ein Import) und lädt nie eine laufende Runde mit. Durchgesetzt durch
`tests/test_softres_review_fixes.lua`.

**Nachtrag 2026-12-20 (F-340):** Das "gelöscht" einer Liste (F-325, `R.Deleted`) geht nach 20, 60 und 180 s noch einmal raus. Wer es
verpasste (im Kampf länger als seine 30 s gehalten, kurz weg), behielt die Liste sonst als einfache Liste bis zu ihrem Ablauf. Es nimmt
nur die Liste dieses Leiters von diesem Zeitpunkt weg. Durchgesetzt durch `tests/test_softres_review_fixes.lua`.

**Nachtrag 2027-01-01 (F-428, D-327):** Ist der Leiter offline oder nicht mehr in der Gruppe, kann ein anderer die Runde ohne ihn
übernehmen. Alles hier gilt unverändert, solange er da ist.

## D-238 Alte Raids statt einer abgelaufenen Liste

**Datum:** 2026-12-17
**Entscheidung:** (F-318, Spec `docs/specs/2026-12-17-alte-raids.md`; Nutzer: "wenn ich nicht im Raid bin und der Raid zu Ende ist,
dann will ich nicht mehr, dass diese Liste im Soft-List sind. Dann sollen die irgendwie auf alte Raids stehen") Eine Liste, die im
Raid war (`used`: man war mit ihr in einem Schlachtzug, oder sie gehört zu einer SR-Runde), geht nach "Alte Raids"
(`softresHistory`), sobald keine eigene Runde mehr läuft und man seit 2 Minuten in keiner Gruppe ist; eine vor dem Raid importierte,
die nie im Raid war, bleibt. Nach 14 Stunden geht jede Liste dorthin (D-236). Dort liest sie nichts mehr (Tooltips, Lootfenster,
Rolls); der Reiter "Alte Raids" zeigt die letzten 10 mit Datum, Raid, Anzahl und Leiter, darunter wer welches Item reserviert hatte.
Offiziere laden einen alten Raid mit "Laden" wieder als aktuelle Liste (die aktuelle geht dafür nach "Alte Raids"). Dieselbe Runde
steht nur einmal (nach erneutem Beitritt). "Löschen" bleibt Löschen.
**Grund:** Ein Raider-Char sah nach einem Test-Raid die SRs noch bis zu 14 Stunden unter "Items" und "Raider" und kann sie nicht
löschen; nachsehen, wer was hatte, soll trotzdem gehen.
**Folge:** Schlüssel `softresHistory` statt `softresOld` (beim Laden übernommen), Felder `softres.used`, `softres.raid`; der Link
"Wieder laden" fällt weg.
**Durchgesetzt durch:** `tests/test_softres_history.lua`, `tests/test_softres_expiry.lua`.
**Nachtrag 2026-12-17 (nach dem Vergleich mit anderen Loot-Addons, Nutzer: "Baue alle 4"):** Unter "Alte Raids" steht bei jedem
Item, wer es bekam (die lebenden Vergaben des Items zwischen Listenstart minus 1 Stunde und dem Beiseitelegen plus 10 Minuten,
`ns.SoftResHistoryGot`), in der Kopfzeile wie viele vergeben wurden; nur was bekannt ist, kein "nicht vergeben" (ein Raider ohne
Abgleich kennt nicht jede Vergabe). Jeder alte Raid lässt sich nach einer Rückfrage einzeln entfernen (`ns.SoftResHistoryRemove`,
für Tests und Fehl-Importe). Ohne aktuelle Liste führt "Zu den alten Raids" oben auf der Seite direkt dorthin. Wer sich ausserhalb
einer Gruppe einloggt (kein /reload) und noch eine eigene laufende Runde hat, wird gefragt, ob sie endet; dann geht ihre Liste
sofort zu den alten Raids.

**Nachtrag 2026-12-30:** Auch eine Liste, die im Raid war und von der Liste einer anderen Runde ersetzt wird, während die Gruppe zusammenbleibt (zwei Raids an
einem Abend), geht nach "Alte Raids". Nicht beim Import, nicht bei derselben Runde und nicht, wenn die neue Liste alles aus der alten enthält
(`ns.SoftResReplaced`, `tests/test_audit_softres_lists.lua`).

## D-239 Raid-Beute der Forever-Raids aus den Loot-Tabellen von LootReserve

**Datum:** 2026-12-18
**Entscheidung:** (F-319; Nutzer: "dass alle Sachen geaddet sind, alle Items? Dass der Loot bei allen Bossen korrekt ist") Die
Loot-Tabelle `Data.lua` des Addons LootReserve (MIT, github.com/Anonomit/LootReserve) ist eine fünfte offene Quelle (D-201): `build.py
sources` lädt nur sie und die Lizenz über die GitHub-API, `tools/open_raidloot.py` liest ihre Forever-Blöcke als Text (nie ausgeführt),
`build_gear.py` setzt ein Item an den Boss, den sie nennt, nur wo keine andere Quelle es in diesem Raid schon führt (nach QuestieDB und
ForeverDB, vor den Fan-Seiten); Trash und Raid-Rezepte als Trash des Raids. Was noch keine Item-Tabelle beschreibt (bis der Gear-Scan es
tut) und nicht in `BL` steht, kommt nach `GEAR.RB` (Raid, Bossname; `""` Trash), das die SR-Runde und die Boss-Ansicht lesen. Ihre
Bossnamen werden auf die des Spiels abgebildet (`BOSS_NAMES`); als "unconfirmed" markierte Items werden mitgenommen. Set-Teile und
Questbelohnungen nicht (Amisia hat sie über die Marken und Quests).
**Grund:** Bei Barrow Deeps fehlte Amisia die Beute der letzten vier Bosse ganz, bei Hyjal je Boss einiges; die Tabelle des anderen
Addons wird laufend gepflegt und steht unter einer mit GPL-3.0 verträglichen Lizenz.
**Folge:** Ausnahme von D-05 wie bei jeder Datenquelle, deren Lizenz die Nennung verlangt: LootReserve steht in
`Amisia/LICENSES/THIRD-PARTY.md`, `LICENSES/LootReserve-MIT.txt` und im Kopf von `Data/GearData.lua`, sonst nirgends im Addon. Wo eine
andere Quelle ein Item einem anderen Boss desselben Raids gibt, bleibt es dort (am 2026-12-18 drei Items von Hyjal). Geändert durch D-297.
**Durchgesetzt durch:** `tools/tests/test_open_raidloot.py`, `tools/tests/test_contracts.py` (Quelle, Leser, Kopfzeile),
`tests/test_raid_boss_loot.lua`, `tests/test_softres_round.lua`.

## D-240 Gezeichnete Karten der Raids: eigene Fassung über GPL-Zeichnungen, Onyxia aus dem Client

**Datum:** 2026-12-18
**Entscheidung:** (F-320; Nutzer mit den Kartenbildern eines anderen Addons: "kannst du dir die maps anschauen und unsere genauso machen
oder besser vor allem für die 3 raids") Die Ebenen der drei Raids zeigen eine gezeichnete Karte statt der Minikarten-Kacheln.
- **Barrow Deeps und Hyjal Summit (vier Ebenen):** `tools/make_raid_maps.py` zeichnet sie nach `Amisia_Dungeons/Media/Maps`: Pergament,
  Fels, Raumfarben, Wasser, Windrose und ein leeres Spruchband sind eigene Zeichnung, die Form der Räume und ihre Linien kommen aus den
  fünf eigenen Raidkarten des Addons, das schon die Kacheln gibt (GPL-3.0-or-later; dessen `maps/CREDITS.txt` nennt genau diese fünf "this
  addon's own drawings").
- **Nie die anderen Bilder:** Die übrigen Karten dieses Ordners und die Vorlagen des Nutzers für Hyjal und Barrow sind Werke eines Künstlers,
  alle Rechte vorbehalten: nur angesehen, weder kopiert noch abgezeichnet. Von D-218 ausgenommen sind nur die fünf GPL-Bilder.
- **Onyxias Hort:** die Karte, die das Spiel selbst gezeichnet hat, über ihre zwölf Datei-IDs; nichts wird mitgeliefert. Clients auf Russisch,
  Italienisch und Spanisch (Mexiko) haben sie nicht und behalten die Kacheln.
- **Namen als Text:** Titel und Raumnamen schreibt das Addon in der Sprache des Spielers darüber, sie stehen nicht im Bild.
- **Alles behält seinen Ort in der Welt:** `build_dungeonmaps.py` (`dress`) legt die Ebene so, wie das Bild liegt, und rechnet Kacheln, Bosse,
  Eingang, Wege und Türen über die Weltkoordinaten um; die eigene Position gilt unverändert.
- **Einstellung** `dungeonmap.style`: "gezeichnet" (Standard) oder "Spielgrafik" (die Kacheln, wo es sie gibt).
**Grund:** Die Kacheln sind dunkel und ohne Namen, und drei der vier Ebenen des Hyjalgipfels hatten gar kein Bild.
**Folge:** Fünf neue Dateien (zusammen knapp 5 MB, gepackt rund 2 MB): nach dem Update WoW ganz neu starten. Die alten Dungeons folgten
mit D-241.
**Durchgesetzt durch:** `tests/test_dungeon_drawn_map.lua`, `tools/tests/test_build_dungeonmaps.py` (Umrechnung, Dateien da).

## D-241 Die alten Dungeons mit den gezeichneten Karten des Clients

**Datum:** 2026-12-18
**Entscheidung:** (F-321; Nutzer zu "Soll ich die alten Dungeons auch auf gezeichnete Karten umstellen?": "Ja, auch Dungeons") 18 Instanzen mit 51
Karten zeigen die Karten, die das Spiel selbst gezeichnet hat.
- **Nur Datei-IDs:** Je Karte zwölf Datei-IDs, ihr Rechteck in der Welt und ihr Name aus den Daten des GPL-Addons der Kacheln (D-218, `Data/Floors.lua`).
  Kein Bild wird kopiert oder mitgeliefert.
- **Ein zweiter Satz Ebenen** (`d` in `Data/DungeonMaps.lua`): Die Karten des Spiels teilen die Dungeons anders auf als die Kacheln. Bosse, Eingang und
  Wege kommen über die Weltkoordinaten; `dungeonmap.style` "game" zeigt weiter die Kacheln mit ihren Ebenen.
- **Von Hand zugeordnet, gemessen geprüft:** Welcher Boss und welches Wegstück auf welche Karte gehört, steht in `MAPS` von
  `tools/import_dungeondrawn.py`. Geprüft am 2026-12-18, indem unsere Orte über jede der 51 Karten gelegt wurden. Ändert sich die Zahl der Wegstücke, bricht
  das Werkzeug ab. Türen entstehen, wo der Weg die Karte wechselt.
- **Nicht dabei:** die Höhlen des Wehklagens (die Zeichnung des Spiels stammt aus einer späteren Fassung, der Ostteil fehlt) und Forevers neue Dungeons (das Spiel hat
  keine, die vorhandenen Bilder sind geschützt, D-240). Burg Schattenfang ohne Weg (unserer läuft durch Wände), vom Versunkenen Tempel nur das Hauptgeschoss.
- **Eigene Position:** Die Zeichnungen haben weder Kacheln noch Höhen. Auf welcher Karte der Spieler steht, sagen ihre Bosse und Wege im Umkreis von 25 m; sonst
  bleibt die gezeigte (`PosFloor`, `trail`).
**Grund:** Die Kacheln sind dunkel und zeigen keine Namen; die Zeichnungen des Spiels sind das, was der Nutzer als Vorbild gezeigt hat.
**Folge:** Clients auf Russisch, Italienisch und Spanisch (Mexiko) haben diese Zeichnungen nicht und behalten die Kacheln. Die Schrift auf ihnen ist englisch, sie gehört zum Bild.
**Durchgesetzt durch:** `tests/test_dungeon_drawn_map.lua`, `tests/test_dungeon_map_view.lua` (beide Stile), `tests/test_dungeon_map_live.lua`,
`tools/tests/test_build_dungeonmaps.py`.

## D-242 Jedes Fenster hat einen Griff; Rahmen und Grund nach den Maßen des Clients

**Datum:** 2026-12-18
**Entscheidung:** (F-322; Nutzer: "alle Fenster, die wir öffnen, so unten rechts kleiner größer ziehen wie im Hauptfenster", "der linke Rand ...
irgendwie eingefügt", "soll alles original sein, aussehen wie Standardfenster aus WoW Forever")
- **Griff:** `W.Window` gibt jedem Fenster den Griff unten rechts (`T.GRIP`, das Bild von `PanelResizeButtonTemplate`, innerhalb des Metalls).
  Mit `opts.resize = { minW, minH, maxW, maxH, fit }` ändert er die Größe, und `fit` ordnet den Inhalt neu (Listen: `list:Fit`); ohne Angabe
  skaliert er das ganze Fenster (0,6 bis 1,6), weil ein fester Aufbau nur so ganz bleibt. `resize = false`: das Fenster hat einen eigenen Griff
  (Hauptfenster, SR-Fenster, Raid-Notiz, Dungeonkarte, Lauf-Zeiten), auch er über `W.GripButton`. Ein Rechtsklick stellt die eigene Größe wieder her.
- **Ein Wert, nicht zwei:** Würfel-Fenster und Talentrechner hatten schon einen Regler; ihr Griff setzt dieselbe Einstellung (`W.ScaleSetting`).
- **Rahmen:** Das linke Metall sitzt, wo das Porträtfenster des Clients es hat (`W.SeatMetal`, `T.METAL_LEFT`), gelesen aus der Ecke des Rahmens,
  denn jede Vorlage ohne Porträt rückt sie anders ein. Grund und Schattierung unter der Titelleiste beginnen beide bei `T.GROUND_LEFT`. Nach
  jedem `SetBorder` noch einmal (`W.TwoButtonBorder`). Der Grund eines Kastens endet unter seiner Goldlinie (`T.INSET_GROUND`).
**Grund:** Bis 2.156.0 war nur das Metall um feste 11 px verschoben: links saß es 6 px weiter außen als rechts, und die Schattierung begann 7 px
zu spät (heller Streifen, gemessen am Bild des Nutzers).
**Folge:** `T.METAL_REACH` und `F.metalReach` entfallen. Inhalt hält `T.WINDOW_PAD` vom Rand, sonst liegt er rechts unten unter dem Griff.
**Durchgesetzt durch:** `tests/test_window_grip.lua`, `tests/test_style.lua` (Metall, Grund, Schattierung), `tools/ui_layout.py rules` (Griff und
Knöpfe überlappen nicht; neue Aufnahmen des leeren Import-Fensters und der SR-Fenster).

## D-243 Düsterbruch als drei Dungeons

**Datum:** 2026-12-19
**Entscheidung:** (F-328; Nutzer mit einem Bildschirmfoto der Dungeonliste eines anderen Addons: "Können wir Düsterbruch auch in 3 Teile aufteilen?") Nach der
Regel von D-106 wird aus `dire`: `dmeast` "Dire Maul: East" (54-60), `dmwest` "... West" (56-60), `dmnorth` "... North" (56-60), Teil "Dire Maul", eine Karte (429).
Die Spannen sind die des Bildes (Quelle `screenshot:dm`); der Client nennt für alle drei 54.
- **Flügel:** AllTheThings schreibt sie hier als Karte mit eigener Kopfzeile (Warpwood Quarter, Capital Gardens, Gordok Commons); der Einleser kennt diese Form jetzt.
  Eine Seite der ganzen Instanz nennt den Flügel hinter dem Boss ("Hydrospawn (East)"): der Zusatz entscheidet und fällt aus dem Namen weg (`Places.boss_in`).
- **Quests:** zuerst die Kopfzeile, dann die Karten, die AllTheThings der Quest gibt (`wing_maps` der Fakten), dann die Bossziele. Eine Quest mehrerer Flügel steht in
  jedem. Beute ohne Flügel steht wie beim Kloster im ersten (Ost). Die Herkunft eines Items nennt den Flügel ("Düsterbruch Ost: Pusillin"), auch beim Kloster:
  bisher stand dort nur der Name der Instanz.
- **Letzter Boss (`final` in den Fakten):** Alzzin, Prinz Tortheldrin und König Gordok beenden den Lauf. In der Reihenfolge des Spiels stehen hinter ihnen Isalien (wird
  beschworen) und Tsu'zee (selten), und bei einem Tribut-Lauf leben die Wachen noch. Wo die Fakten keinen nennen, gilt weiter der letzte der Reihenfolge.
- **Schlüssel:** Mondsichelschlüssel bei West und Nord (aus Ost), Hof- und Innenschlüssel nur bei Nord.
- **Gespeichert:** Schritt 13 von `Core/Migrate.lua`. Zeiten wie in D-106; weil `dire` nie enden konnte, gilt ein alter Lauf mit dem letzten Boss des Flügels jetzt als beendet
  und kann die Bestzeit sein. Der Notiztext geht in jeden Flügel (niemand weiß, welcher gemeint war), Bosszeilen und Markierungen an den Flügel des Bosses, Währungen an Ost.
- **Eingänge:** Jeder Flügel hat seinen eigenen (AllTheThings, `entrance` der Fakten, in den Kartendaten `N:<Name>`); Wegpunkt und Pins nehmen ihn vor dem der Instanz.
**Grund:** Im Spiel sind es drei getrennte Läufe mit eigenen Eingängen, Bossen und Beute.
**Folge:** Alle drei teilen das Ladebild, der Client hat nur eins. Welcher Flügel es ist, weiß Amisia beim ersten Kill (D-106), seit F-329 schon am Eingang:
**Nachtrag 2026-12-19 (F-329):** (Nutzer: "Kann man das nicht schon beim Instanzbeitritt durch die Koordinaten oder Live-Posi irgendwie rausfinden?") Der letzte Ort
im Freien vor dem Ladebildschirm (höchstens 20 s alt, derselbe wie bei den gelernten Eingängen) gehört zum nächsten der drei Portale: höchstens 1000 m entfernt und
mindestens 60 m näher als das zweite (`Map.WingDoor`, `run.door`). Dann gilt der Flügel als sicher, für Uhr, Leiste, Karte und Seite. Ein Kill in einem anderen Flügel
geht vor. Nach Beschwörung, Teleport oder Gruppensuche bleibt es beim Raten. Im Dungeon nennt der Client keine brauchbare Karte, und die Live-Position (D-218) ist aus
und ungeprüft, darum der Eingang.
**Nachtrag 2026-12-19 (F-330):** (Nutzer: "mach das beim Scharlachroten Kloster auch") Keine Quelle nennt die vier Türen im Kloster, und die Tabelle `AreaTrigger` des
Clients hat nur die Ausgänge innen. Fest bekannt ist die Bibliothek (eigener Eintritt des Nutzers vom 2026-11-11, `seen:smlib`). Die anderen lernt Amisia selbst: Der
erste Kill nach dem Betreten sagt, zu welchem Flügel der letzte Ort im Freien gehört (`entrances.doors`, `Map.LearnDoor`; nicht nach Beschwörung oder Teleport). Weil die Türen
nah beieinander liegen, zählt dort nur, wer höchstens 10 m vor einer bekannten Tür stand, und die nächste bekannte muss 8 m weiter weg sein; zwei Türen am selben Ort sagen
nichts. Friedhof und Kathedrale liegen in den alten Aufzeichnungen 3 m auseinander, deshalb stehen sie nicht fest in den Daten.
**Durchgesetzt durch:** `tests/test_dire_maul_wings.lua`, `tests/test_wing_door.lua`, `tools/tests/test_build_dungeons.py`, `tools/tests/test_build_gear.py`, `tools/tests/test_build_bis.py`.

## D-244 Fraktion der Quests aus mehreren Quellen, Symbol aus dem Scan

**Datum:** 2026-12-19
**Entscheidung:** (F-331; Nutzer zum Ausrüstungsplaner: "bei den item quest nur die items für die fraktion auf der ich gerade bin") Der Planer ließ
Quests der anderen Fraktion schon weg (`Gear.SourceOk`), aber nur, wo die Daten die Fraktion nennen. Eine Questquelle ohne Fraktion bekommt sie jetzt beim Bauen:
- **AllTheThings:** Der Einleser versteht auch `races = SKYBORNE_ALLIANCE` (ein Volk ohne Liste) und `exclude(TAUREN, HORDE_ONLY)`.
- **QuestieDB** (`questie_data.quest_sides`): die Völker der Quest, sonst ihre Geber, wenn alle nur einer Fraktion freundlich sind. Bei den rund 750 Quests, deren
  Fraktion AllTheThings nennt, widerspricht sie kein einziges Mal. Ausgenommen ist ein Geber mit einer gleichnamigen Quest je Seite ("The Treasure of the Shen'dralar"
  7462 und 7877, "Armaments of War"): AllTheThings kennt oft nur eine davon, und in Forever gibt es Paladine und Schamanen auf beiden Seiten.
- **Von Hand** (`QUEST_SIDE` in `build_gear.py`): drei Quests, deren Geber in der Stadt oder im Startgebiet einer Fraktion steht und die nur diese abgab.
Nennt keine Quelle eine Seite, sehen beide die Quest. Nur von einer Seite gesehene Abgaben allein zählen nicht: die Sammler spielen fast alle Horde.
(F-332; Nutzer: "und was sind diese fragezeichen?") `Gear.Icon` ist die eine Stelle für das Symbol eines Items: das des Clients, außer es ist sein Fragezeichen (134400),
dann das des Scans. Vorher galt das Fragezeichen als Antwort.
**Folge:** 31 Quests haben jetzt eine Fraktion; 14 Items fallen für die Horde weg, 18 für die Allianz. Quests, die Sammler nur mit Titel meldeten, bleiben ohne Fraktion.
**Durchgesetzt durch:** `tools/tests/test_att_data.py`, `tools/tests/test_questie_data.py`, `tools/tests/test_build_gear.py`, `tests/test_bis_score.lua`.

## D-245 Quellenangabe: alle Gegner zusammen, im Tooltip alle Quellen

**Datum:** 2026-12-19
**Entscheidung:** (F-333; Nutzer zu "Drop: Rasselnder Skorpid" beim "Band von Accuria": "kannst du die quellen angabe verbessern") Die Zeile nannte den ersten von
fünf Gegnern, als fiele das Item nur dort. `Gear.SourceShort` fasst mehrere Gegner im Freien zusammen: "Drop: 5 Gegner (Durotar, Tirisfal)", höchstens zwei Gebiete, das mit
den meisten zuerst; ein einzelner Gegner und ein Rarmob stehen mit ihrem Gebiet. Jeder NPC zählt einmal (der Scan nennt ihn je nach Geschlecht "Matrose" und "Matrosin").
Der Tooltip im Planer (`Gear.AddSources`) zeigt alle Quellen, die die Filter lassen, sonst alle: höchstens fünf, mit Gebiet, Stufe und Preis, danach die Gegner je Gebiet.
**Grund:** Ein Name allein liest sich wie ein Ziel zum Farmen.
**Folge:** "Gegner" sind die, bei denen es jemand mit Amisia gesehen hat, nicht alle, die es fallen lassen können.
**Durchgesetzt durch:** `tests/test_gear.lua`.
**Nachtrag 2026-12-19 (F-334):** (Nutzer zum "Band von Accuria": "wieso wird mir dafür kein tooltipp angezeigt") Für ein nicht geladenes Item füllt der Client den Tooltip
nicht und nimmt ihm vermutlich den Besitzer; was Amisia danach anfügt, erscheint nie. `Gear.ScanTooltip` setzt den Besitzer dann neu und schreibt die Werte aus dem Scan,
bisher nur, wenn das Item ganz in der Tabelle des Clients fehlt. Kommt das Item an, baut das `OnEnter` der Zeile den Tooltip neu. Durchgesetzt durch `tests/test_bis_score.lua`.

## D-246 Ruckler: große Arbeit auf Bilder verteilen, nichts zweimal rechnen

**Datum:** 2026-12-20
**Entscheidung:** (F-335; Nutzer: Amisia auf Leistung prüfen, wenig CPU-Last, alles flüssig) Im Leerlauf braucht Amisia fast nichts; gesucht wurden die einzelnen
langen Aufrufe, mit der Messung aus dem Spiel (2026-11-13, D-116) und einem Testlauf mit dem echten Spielstand, der auch die Einmal-Timer misst.
- **Reagenzien zählen** (`ProfRoute.lua`, im Spiel 14 ms am Stück): 40 Items je Bild; die Bank je Besuch einmal, beim Schließen nur nach einer Änderung und dann sofort,
  weil der Client ihren Teil danach vielleicht nicht mehr nennt. Das Ausloggen zählt weiter am Stück.
- **Items laden** (`Gear.OnData`): die Meldung, die alle Ergebnisse verwirft, kommt höchstens einmal je Sekunde und einmal am Ende.
- **Dungeon-Seiten:** ein gesehener Quest-Satz wird einmal geprüft, solange er gleich bleibt; Taschen und Bank werden nur für Upgrades und Wünsche gefragt; die
  Bankzählung des Clients gilt bis zur nächsten Änderung, höchstens 10 s.
- **Gruppe:** nach einer Welle von Änderungen fragt die SR-Runde einmal nach der Leitung, eine Sekunde nach der letzten.
- **Weltkarte:** die Routen-Leiste sieht zehnmal je Sekunde nach, jedes Bild nur, solange sich das Fenster bewegt.
- **Sammler-Abgleich:** die Prüfsummen entstehen ab 10 s nach dem Login, 25 je Bild, statt alle vor der ersten Ansage.
**Grund:** Einen Ruckler macht der längste einzelne Aufruf, nicht die Summe.
**Folge:** Anzeigen ändern sich nicht; während Items laden, kann ein Wert bis zu eine Sekunde später kommen. Das erste Öffnen von Übersicht und Dungeons rechnet weiter
am Stück.
**Durchgesetzt durch:** `tests/test_perf_hitches.lua`.
**Nachtrag 2026-12-20:** Die erste Messung im Spiel mit dieser Fassung (28 min, 0,94 ms/s) zeigte das Zählen bei höchstens 2,2 ms, dazu drei neue einmalige Hänger:
- **Tooltip eines Questgegenstands** (45 ms): `Quests.Record` las für eine Quest alle 4580 ein; ohne fertiges Verzeichnis liest es jetzt nur die eine.
- **Drop-Abgleich** (41 ms vor der ersten Ansage, 31 ms bei einer Antwort der Gilde, mit 4000 Kills): Das Verzeichnis entsteht ab 14 s nach dem Login, 40 Kills je Bild
  (ändert sich dabei etwas, fängt es 5 s später neu an). Eine Prüfsumme wird mit ihrem Text gemerkt, nach einer Änderung also nur für die Tage und Instanzen neu gerechnet,
  die sich unterscheiden. Die Reihenfolge der ältesten Kills wird je Tag sortiert statt über alle mit einem Lua-Vergleich. Ergebnis und Protokoll sind gleich geblieben,
  geprüft am echten Spielstand.
- Dieselbe Änderung am Sammler-Abgleich brachte nichts Messbares und blieb draußen.
**Durchgesetzt durch:** `tests/test_perf_hitches.lua`, `tests/test_perf_drop_index.lua`.

## D-247 Lange Seiten in Stücken vorbereiten statt am Stück rechnen

**Datum:** 2026-12-20
**Entscheidung:** (F-335; Messung im Spiel vom 2026-12-20, 13:08 bis 13:25, Auftrag des Nutzers) Außerhalb des Fensters blieb ein einziger Aufruf über 5 ms; die
Hänger kamen vom Öffnen der Seiten (Dungeons 220 ms, Übersicht 127, Planer 124, Raids 104, Quests 79, Berufe 35). Sie behalten ihre Ergebnisse, aber jeder Drop, jede
Quest und jedes geladene Item macht alle ungültig, und die nächste Anzeige rechnete sie am Stück neu.
- **In Stücken** (`Core/Slices.lua`): Eine Seite mit `prepare` macht ihre Ergebnisse in einer Coroutine, höchstens 8 ms je Bild, und wird aufgefrischt, sobald alles
  behalten ist. Ist schon alles da, passiert das sofort wie bisher. Bis dahin bleibt stehen, was sie zeigte; beim allerersten Mal steht "Amisia rechnet ..." da.
- **Derselbe Code:** Die Schleifen rufen `ns.Pause()`, das außerhalb eines Auftrags nichts tut. Es gibt keine zweite Fassung der Rechnung, und wer direkt fragt
  (Tooltip, Leiste, Befehl), bekommt die Antwort weiter sofort.
- **Zustand ändert sich zwischendurch:** Ein Ergebnis liegt unter dem Schlüssel, mit dem es begonnen wurde; danach läuft die Arbeit noch einmal, bis sie in ein Stück
  passt, höchstens fünfmal.
- **Weniger Arbeit:** Die Wertung eines Items bleibt behalten, solange Werte und Gewichtung dieselben sind (`Gear.ScoreKept`); die eigenen Questbeobachtungen werden ohne
  zweite Vollprüfung gelesen; die bekannten Rezepte zählen schlägt den Charakter einmal nach statt je Rezept; die Karten der Dungeons entstehen nach und nach.
**Grund:** Die Arbeit ist auf viele kleine Schritte verteilt, einzelne Abkürzungen hätten sie höchstens halbiert. Vorausrechnen nach jedem Drop kostete dauernd Rechenzeit für Seiten,
die niemand ansieht.
**Folge:** Im Testlauf mit dem echten Spielstand dauert das längste Stück beim erneuten Öffnen 8 bis 9 ms statt 40 bis 65. Eine Seite kann nach einer Änderung einige Bilder lang
den alten Stand zeigen. Der Plan einer anderen Klasse rechnet weiter am Stück (`ns.BisWithPlan` ist ein `pcall`). Das Bauen der Rahmen beim ersten Öffnen bleibt am Stück.
**Nachtrag 2026-12-20, 16:44** (Messung im Spiel nach der Änderung): Dungeons 220 -> 49 ms, Raids 104 -> 32, Planer 124 -> 19, die Stücke höchstens 9 bis 15 ms. Die Karte war nicht
umgestellt (99 ms, fast alles `ns.DungeonQuestSteps`); sie hat jetzt auch ein `prepare`.
**Durchgesetzt durch:** `tests/test_slices.lua`; Ergebnisse alt gegen neu am echten Spielstand gleich.

## D-248 Was an den Hersteller bindet, ist nur mit dem Beruf ein Vorschlag

**Datum:** 2026-12-20
**Entscheidung:** (F-336, Auftrag des Nutzers) `bis.prof` steht ab Werk auf "nur meine Berufe" statt "alle": Ein hergestelltes Item, das beim Aufheben bindet, zählt nur, wenn der
eigene Charakter den Beruf und den Skill hat. Was beim Anlegen bindet, bleibt, denn das kann man kaufen. Wer "alle" gespeichert hat, behält es.
- **Über der eigenen Stufe** (Planer, Vorlagen, Stufensets) steigt der Skill noch: Dort reicht der Beruf (`ns.BisSkillsAt`).
- **Unbekannt heißt zeigen:** Nennt das Spiel noch keine Fertigkeit, fällt nichts weg. Ist ein Abschnitt des Fertigkeitenfensters zugeklappt, fehlen seine Zeilen; dann zählt,
  was die Berufsfenster des Charakters zeigten. Sonst nicht, denn das merkt sich auch verlernte Berufe.
- **Ausgenommen:** der Plan einer anderen Klasse und "Bestes auf Stufe N" rechnen weiter mit allen Berufen.
**Grund:** Niemand kann so ein Item verkaufen; der Planer nannte einem Druiden ohne Lederverarbeitung einen Lederhelm als BiS.
**Durchgesetzt durch:** `tests/test_bis_targets.lua`, `tests/test_bis_page.lua`.

## D-249 Der Start einer Würfelrunde geht vor, und die Lootleitung hört, wenn er nicht ankommt

**Datum:** 2026-12-20
**Entscheidung:** (F-338, Nutzer nach Onyxia: der Raidleiter startete Runden per Alt-Klick aus der Tasche, niemand bekam das
Würfel-Fenster) `WS` und `WE` gehen mit `opts.first` vor jeder anderen wartenden Nachricht raus (`Core/Comm.lua`). Fällt ein
Start trotzdem (5 s gewartet, Sperre, verworfen), sagt `opts.lost` es der Lootleitung im Chat. Kann eine Runde im Raid gar nicht
raus (keine Addon-Nachrichten, Offiziersansicht aus, nicht die Lootleitung, kein Offiziersrang), nennt eine Zeile den Grund,
einmal je Grund und Sitzung; in der Fünfergruppe gab es diese Zeile schon (F-326).
**Grund:** Nachrichten gingen der Reihe nach, eine je Sekunde nach dem Schub von 10. Nach einem Boss (Drops, Abgleich, SR-Runde
mit vielen Raidern) wartete der Start länger als seine 5 s und fiel ohne ein Wort. Die Simulation genau des Falls (Plündern als
Gruppe, kein Plündermeister, Raidleiter mit Offiziersrang) öffnete das Fenster bei allen; nur mit voller Schlange blieb es aus.
Bewiesen ist die Ursache im Spiel nicht.
**Folge:** Andere Nachrichten warten die paar Zehntelsekunden länger. Die Raider brauchen nichts Neues; die Lootleitung braucht
die neue Version.
**Durchgesetzt durch:** `tests/test_roll_window_queue.lua`, `tests/test_roll_window_raid.lua` (die Sperre).

**Nachtrag 2026-12-20:** (Prüfung) Läuft die Schlange über 200, fällt nie ein Eintrag mit `opts.first`: zuerst `low`, dann Datenteile,
dann der älteste ohne `first`. `opts.lost` wird erst gerufen, wenn die Schlange neu steht. Durchgesetzt durch `tests/test_roll_window_queue.lua`.

**Nachtrag 2026-12-20 (F-340):** Eine Lootleitung nur durch "Immer ich" (`loot.lead` "me", nicht Raidleiter, Plündermeister oder
Hüter einer Aufzeichnung) trauen die Raider nur über ihr Hallo mit "L". Wer nach diesem Hallo kam, lehnte ihre Runden still ab.
Vor jeder Runde geht jetzt ihr Hallo in den Raid, vor dem `WS` und höchstens einmal je Minute (`ns.RaidHelloForRound`); stellt sie im
Raid auf "Immer ich" um, geht es sofort. Durchgesetzt durch `tests/test_roll_window_lead_me.lua`.

## D-250 Bonus-Bosse aus dem Client-Flag: sichtbar markiert, nie das Ende eines Durchgangs

**Datum:** 2026-12-20
**Entscheidung:** (F-343, Nutzer 2026-12-20 mit dem Bild eines Tooltips, der Umbrinoth "Bonus Boss" nennt: "Ja, aber informier
dich ganz genau und mach das ganz präzise. Und sauber.") Ein Boss mit dem Bit 0x40 (`BONUS_FLAG`) in `Flags` der Client-Tabelle
`DungeonEncounter` ist ein Bonus-Boss. `tools/build_dungeons.py` schreibt seine Encounter-ID in `bonus` des Eintrags in
`Data/DungeonData.lua`. Die Fakten von Hand können `bonus` mit Bossnamen setzen, das schlägt dann den Client. Ein Name außerhalb der
Reihenfolge oder ein `final`, der zugleich Bonus-Boss ist, bricht den Bau ab.
- **Zählen:** `Runs.Of` (n/m), `Runs.Done`, `DungeonBar.Bosses` (n/m) lassen Bonus-Bosse aus. `Runs.Final` ist ohne `final` der
  letzte Boss der Reihenfolge, der kein Bonus-Boss ist. Er beendet die Laufzeit (`RunTimes.Kill`); ein Bonus-Boss danach ändert
  nichts mehr. "Als Nächstes" (`RunTimes.Lines`, `DungeonBar.Bosses`) zeigt nie auf einen Bonus-Boss, außer er ist markiert (F-294).
- **Zeigen:** Das Raid- und Dungeon-Journal (Liste, Kopf, Tooltip), die Bossliste der Dungeon-Leiste, die Quellzeilen
  (`Gear.IsBonusBoss`: `Gear.SourceText`, die Zeile des Planers) und die Bossliste des SR-Fensters sagen "Bonus-Boss".
**Grund:** Die Bedeutung von 0x40 ist nirgends beschrieben. Im Build 1.60.1.71542 trägt es aber im ganzen Client nur Umbrinoth
(Barrow Deeps, 3488, `Flags` 1092 statt 1028 wie die acht anderen), und der Erfolg "Conqueror of the Deeps" (62035 und 64020)
verlangt genau diese acht. Den Erfolg als Regel zu nehmen taugt nicht: der von Hyjal ("Conqueror of the Wilds") verlangt 6 von 13
Bossen, ohne den Endboss The Wild King. Ohne die Markierung endete ein Lauf ohne Umbrinoth nie, ohne Bestzeit und mit "8/9".
**Folge:** Ein neuer Bonus-Boss in einem späteren Build kommt von selbst. Benutzt Blizzard das Bit für etwas anderes, zeigt
`tools/tests/test_build_dungeons.py` es an (es erwartet genau einen Bonus-Boss, Umbrinoth). Ältere Läufe in den Barrow Deeps
ohne Umbrinoth bleiben "Nicht beendet".
**Durchgesetzt durch:** `tests/test_bonus_boss.lua`, `tools/tests/test_build_dungeons.py`.

## D-251 Die Website ist entfernt

**Datum:** 2026-12-21
**Entscheidung:** Die Website (der Gilden-Ledger auf GitHub Pages) ist aus dem Repository entfernt: der Ordner
`Amisia-Website/` (Seite, `data/*.js`, Bilder, die Download-Zip und `supabase/` mit Funktionen und Migrationen), der
Workflow `pages.yml`, tools/build_site_drops.py, die Ausgabe `data/forever.js` von `tools/build_scan.py` mit allem, was
nur sie fütterte (Zonen- und Bosslisten, Icons, Sprite, die Datei "Download observations"), die Leseprobe der
Raid-Tabellen von `tools/build_gear.py` und die Tests, die nur die Seite prüften (`tools/tests/site_*.cjs` und ihre
Python-Hüllen). `BUILD_ID` gibt es nicht mehr. Das Archiv der Kills bleibt: der Schritt "drop archive" von
`build.py data` (`tools/build_scan.py`) schreibt nur `tools/drop_obs.json`. Die Release-Zip entsteht in `dist/Amisia.zip`,
steht in `.gitignore`, wird nicht mehr committet und von `tools/curseforge.py` von dort hochgeladen; ein fehlgeschlagener
Release löscht sie wieder. Die User-Agents der Abrufer nennen das GitHub-Repository statt der Seite. Das Addon bleibt
unverändert.
**Grund:** Nutzer 2026-12-21 (Sprachanruf): "Die Webseite können wir komplett löschen. Entfernen, die brauchen wir
nicht." Auf die Frage nach dem Umfang: "Nur die Webseite."
**Folge:** GitHub Pages muss getrennt in den Einstellungen des Repositorys abgeschaltet werden (dieser Commit schaltet
nichts ab; die zuletzt veröffentlichte Seite bleibt bis dahin online). Das Supabase-Projekt bleibt, bis der Nutzer es
löscht. Die Export-Knöpfe und -Texte des Addons ("Drops für die Website", der Raid-Export, die Wunschliste) und das
Einfügen der Blöcke `#AMISIA-WL/ALTS/LC/PTS` bleiben und führen nun ins Leere; nur der Drop-Text hat mit
`build_scan.py --drops` noch einen Leser. Ihr Format halten die Tests des Addons und die Python-Tests unten weiter fest.
Ältere Entscheidungen zur Seite (D-17, D-33, D-58, D-119 u. a.) tragen einen Nachtrag; alte Specs bleiben als Geschichte.
**Nachtrag 2026-12-21:** GitHub erlaubt bei einem Repository namens `<Organisation>.github.io` nicht, Pages
abzuschalten (HTTP 422). Darum heißt das Repository jetzt `amisia-loot/amisia`; danach ist Pages abgeschaltet, und
`amisia-loot.github.io` antwortet mit 404. GitHub leitet alte Adressen und Git-Klone auf den neuen Namen um; Code,
Werkzeuge, ANLEITUNG.md und die Changelog-Links nennen den neuen Namen. Ein neues Repository mit dem alten Namen würde
die Seite zurückbringen und die Umleitung brechen: nie anlegen. Nutzer (Sprachanruf): "Ich möchte es nicht mehr haben.
Können wir das nicht irgendwie entfernen, sauber wegmachen".
**Durchgesetzt durch:** `tools/tests/test_build_tool.py::test_release` (Zip in `dist/`, nicht committet, derselbe Pfad
wie `tools/curseforge.py`), `tools/tests/test_build_tool.py::test_release_never_bumps_on_a_failed_check` (keine Zip
nach einem fehlgeschlagenen Release), `tools/tests/test_build_tool.py::test_data_steps_order` (Schritt "drop archive"),
`tools/tests/test_build_scan.py::test_the_program_joins_the_drop_records_into_the_archive` (nur das Archiv wird
geschrieben), `tools/tests/test_curseforge.py`.
**Nachtrag 2026-12-25:** Die übrig gebliebenen Export-Knöpfe und Einfüge-Blöcke des Addons sind jetzt auch entfernt (D-282).

## D-252 Item-Quellen aus der WoWSims-Item-Datenbank: nur wo keine andere Quelle etwas sagt

**Datum:** 2026-12-21
**Entscheidung:** (F-346, Nutzer 2026-12-21 nach dem Vergleich mit einem anderen Forever-Addon, dessen Dungeon-Extras aus derselben
Datenbank stammen: "WoWSims-Quellen einbauen") Die Item-Datenbank von WoWSims für Forever (`assets/database/db.json` von
`github.com/wowsims/forever`, MIT wie D-161) ist eine Quelle für `Data/GearData.lua`.
- **Laden:** nur `tools/wowsims_weights.py` (`build.py wowsims`, von Hand) lädt sie mit den Vorlagen in `~/addons/_cache/wowsims`;
  `build.py data` liest nur den Cache, ohne ihn keine Quellen von dort.
- **Nur Lücken:** `build_gear.wowsims_records` gibt nur Items eine Quelle, die keine Quelle davor nennt; Reihenfolge nach
  LootReserve, vor den Fan-Seiten (D-157 Schritt 2). Nur Items der Phase 1 (eine spätere Phase ist noch nicht im Spiel), nur
  Drops, Quests und Händler; Herstellung, Ruf und PvP sagen die Client-Tabellen und die anderen Quellen.
- **Abbildung:** ein NPC wie ForeverDBs Mob-Zeilen (Boss der Fakten, Boss oder Trash bei AllTheThings, Rare, Mob der Zone); ein
  Mob, den niemand kennt, in einem Dungeon und WoWSims' "Trash" als Trash des Dungeons; eine Truhe als D, in einem Forever-Raid
  als X beim Boss ihres Namens, sonst beim Endboss (dem letzten Boss, der kein Bonus-Boss ist), nie als eigene Zeile des
  Journals; "World Drop" als Weltdrop; Quest und Händler mit dem Eintrag von AllTheThings, wo es einen hat. Eine Instanz, die
  Amisia nicht kennt, und ein klassischer Raid, den Forever nicht geöffnet hat, bleiben draußen.
- **Nichts vom anderen Addon:** Dessen Dateien stehen unter "All Rights Reserved" und nennen Wowhead als Quelle für Händler und
  Weltbosse. Sie dienten nur als Hinweis, welche offene Quelle Lücken füllt; übernommen ist nichts daraus.
- **Stand des Downloads:** zuerst WoWSims-Commit 3b9c125a9b, derselbe wie für Vorlagen und Sets.
**Grund:** 484 Items standen ohne Quelle im Planer, darunter das ganze Dungeon-Set-Angebot von Deliana und Mokvar.
**Folge:** Erster Bau: 143 Quellen (142 Händler, ein Dungeon-Drop), 71 Items verlassen "ohne bekannte Quelle". Der Kopf von
`GearData.lua` nennt WoWSims mit `LICENSES/WoWSims-MIT.txt`.

**Nachtrag 2026-12-21 (F-346, Nutzer: "Ja, neue WoWSims-Version anbinden"):** Der Download folgt wieder `master` (d500f7ebbf).
Dort heißen Vorlagen und Sets anders und liegen anders; damit nichts wegfällt:
- **Zuordnung:** `SPECS` und `SET_NAMES` kennen die neuen Namen ("Pre-Raid BiS", "Pre-raid"/"BiS" mit Gruppe, "Pre-BiS" mit
  Gruppe bei Vergeltung, "Cat", "Bear") und behalten die alten deutschen Namen, wo es dasselbe ist. Neu sind die BiS- und
  Raid-Vorlagen und -Sets (Furor/Waffen/Schutz BiS, Vergeltung BiS, Jäger BiS, Schurke BiS und Blutsturz BiS, Elementar
  Pre-BiS, Gleichgewicht/Verstärkung/Bär Pre-BiS, Arkan/Feuer/Frost Raid).
- **Dateien:** geladen werden auch die `ep.ts` einer Spezialisierung (der Bär: `BearEp`) und Sets in Unterordnern von
  `gear_sets` (Schurke). Auskommentierte Zeilen zählen nicht (ein `//export const ... makePresetGear` ist keine Vorlage).
- **Namen der Set-Items:** Die Item-Datenbank desselben Downloads nennt jedes Item mit Namen und Stufe; sie ergänzt QuestieDB
  und ItemSparse, damit die neuen Forever-Items der BiS-Sets aufgehen.
- **Ergebnis:** 30 Vorlagen (vorher 25) und 51 Sets (vorher 29). 255 Item-Quellen, 180 Items verlassen "ohne bekannte Quelle";
  dazu die Set-Teile der Forever-Raids am Boss, der ihre Marke droppt (107 Quellen; die Beine nennt WoWSims an der Truhe "Cache
  of the Warden", die als Truhe des Endbosses zu Sonya Darkhallow gehört, wo `BL` die Bein-Marken hat). Das schließt die Lücke,
  die D-221 offen ließ.
**Durchgesetzt durch:** `tools/tests/test_build_gear.py::test_wowsims_item_sources_only_fill_what_no_other_source_names`,
`tools/tests/test_wowsims_weights.py::test_the_item_sources_are_read_from_the_database` und `::test_the_newer_layout_reads`,
`tests/test_bonus_boss.lua` (das Journal der Barrow Deeps hat weiter neun Bosse),
`tools/tests/test_contracts.py::test_every_generated_file_names_its_generator_and_sources`.

## D-253 Grüne Daten gehen jeden Morgen auf den eigenen PC, nie öffentlich

**Datum:** 2026-12-21
**Entscheidung:** (F-344, Spec `docs/specs/2026-12-20-daten-release-automatisch.md`) `tools/auto_data.py` hat einen Schritt E:
ab 6 Uhr, höchstens einmal am Tag, kommt der neueste `auto/*`-Branch mit "Prüfung grün" in den Release-Ordner
`~/addons/_release/Amisia`, den Syncthing zum PC schickt. Der Ordner trägt die Commit-ID in `.amisia-commit`
(`tools/release_addon.sh` schreibt sie auch).
- **Nie öffentlich:** kein Push nach `main`, kein Merge, keine Version, kein Tag, kein GitHub-Release, kein CurseForge.
  Veröffentlicht wird weiter nur auf Zuruf (D-51).
- **Nur Daten:** Weichen die Addon-Dateien außerhalb von `Data/` vom Stand auf dem PC ab (dem Commit des Merkzettels,
  ohne ihn dem letzten Tag `v*`), kopiert E nicht. So kommt kein ungetesteter Code mit den Daten ins Spiel, und eine
  Kopie, die eine Sitzung zum Testen gemacht hat, bleibt.
- **Nie älter als ein Release:** Ein Branch ohne den neuesten Tag `v*` bleibt draußen.
- **Bericht:** Block "Auf dem PC (...)" in `~/addons/_auto/amisia-data.txt`, mit den Fehlern aus dem Spiel. Aus mit
  `~/addons/_auto/amisia-pc.off` oder `AMISIA_AUTO_PC=0`.
- **Sitzungsbeginn:** Mit sauberem Arbeitsbaum holt Claude zuerst `git pull --rebase` (CLAUDE.md).
**Grund:** Nutzer 2026-12-20 auf die Frage, wie weit die Automatik gehen soll: "Das erste." (bis zum Daten-Release);
2026-12-21 nach dem Einwand, dass ungeprüfte Daten sonst ohne seinen Blick öffentlich würden, zum Vorschlag "Daten jeden
Morgen auf deinen PC, öffentlich veröffentlichst du weiter selbst; 6 Uhr und automatisches Pullen ja": "Genau das, was
du gesagt hast." Zur Spec: "Ja, passt so. Soll gebaut werden." Am 2026-12-20 lagen die Tiefbrandmantelung und
Umbrinoths zwölfte Beute seit 16:35 grün auf `auto/sv-2026-12-20` und kamen nicht ins Spiel.
**Folge:** Das eigene Spiel kann neuere Daten haben als der letzte Release. `main` und die Gilde bekommen sie mit dem
nächsten Release (`build.py data` auf main, dann `build.py release`). Ein Release setzt den Merkzettel neu.
**Durchgesetzt durch:** `tools/tests/test_auto_data.py` (Schritt E, Merkzettel von `release_addon.sh`).

## D-254 Kisten, Handwerksaufträge und Spezialisierungen aus Client und AllTheThings, Ruf aus dem Spiel

**Datum:** 2026-12-21
**Entscheidung:** (F-345, Spec `docs/specs/2026-12-21-kisten-auftraege-spezialisierungen.md`, Nutzer 2026-12-21: "Passt, alle
Vorschläge") Die Händlergunst zeigt neben den Rezepten die Kisten und die Handwerksaufträge, jeder Beruf mit Spezialisierungen
hat im Kopf den Link "Spezialisierung".
- **Quellen:** Die Bündel einer Kiste und ihre Mengen kommen aus dem Client (Beschreibung und Effekte ihres Zaubers). Gunst,
  versiegelte Kiste, Abgabe, die einmaligen Quests, die Aufträge (Item, Kunde, Ort, Rang) und die Spezialisierungs-Quests
  (Geber, Ort, Stufe, Rang, was mitzubringen ist) kommen aus AllTheThings (MIT, D-157). Die Spec nannte QuestieDB für die
  Spezialisierungen; QuestieDB kennt aber keine Mengen der mitzubringenden Items, AllTheThings schon. `tools/prof_specs.json`
  hält nur IDs. Hochgeladene Dateien eines anderen Addons ohne Lizenz dienten nur als Hinweis, was es gibt; übernommen ist
  nichts daraus (D-03, D-04).
- **Ruf je Auftrag:** Keine erlaubte Quelle nennt ihn. Amisia misst ihn beim Abgeben (Antwort 1) und merkt ihn je Account in
  `AmisiaDB.prof.writRep`; `build.py data` trägt ihn in die Daten. Je Auftrag zählt die kleinste Messung (ein Bonus auf Ruf
  erhöht nur); ein Gewinn kurz nach einer anderen Quest (versiegelte Kiste, Einführungsquests) zählt nicht. Das Abgeben baut die
  Daten nicht (D-28): `ns.PROF_WRIT_QUESTS` steht außerhalb der Tabelle. Ein Auftrag ohne eigenen Wert zeigt "etwa" den Wert eines
  anderen Auftrags seines Rangs.
- **Fraktion eines Auftrags:** Keine Quelle nennt sie; alle Aufträge stehen für beide Fraktionen da, bis eine Quelle sie nennt
  (`WRIT` hat das Feld).
- **Anzeige:** Unter Berufe > Händlergunst die Umschalter "Rezepte | Kisten | Handwerksaufträge" ("Aufträge" heißen schon die
  Gildenaufträge, F-231). Die Spezialisierungen als eigene Ansicht über den Link im Kopf des Berufs (Antwort 3: "auf der Seite
  des Berufs"; die Kopfzeile hat für eine Karte keinen Platz). Tooltip an Kiste, versiegelter Kiste und Auftrag (Antwort 2, an);
  er baut die Daten nur außerhalb des Kampfs und nur für die Items aus `ns.PROF_FAVOR_ITEMS`. Der eigene Stand bei der
  Handelsfraktion steht über den Aufträgen (Antwort 4).
**Grund:** Die Händlergunst sagte nur "Gunst gibt es für volle Kisten und Handwerksaufträge"; wer eine Kiste oder einen Auftrag
fand, musste auf fremden Seiten nachsehen.
**Folge:** Erster Bau: 30 Kisten (alle mit Bündeln), 150 Aufträge (13 ohne Kunden: dort der Ort aus AllTheThings oder "Ort
unbekannt"), 6 einmalige Quests, 10 Spezialisierungen. Neue Kisten oder Aufträge kommen mit `build.py data`.
**Durchgesetzt durch:** `tools/tests/test_build_professions.py` (test_crates, test_writs, test_specialisations, ...),
`tests/test_prof_favor.lua`.

## D-255 Questweg jeder Quest aus QuestieDB: Abgeber, Ziele, Orte; der Questlog geht vor

**Datum:** 2026-12-21
**Entscheidung:** (F-349, Spec `docs/specs/2026-12-21-questweg-alle-quests.md`, Nutzer 2026-12-21: "Passt.") Ein Klick auf
eine Quest der Seite Quests (und auf das Quest-Symbol im Planer, F-348) öffnet ihre Ansicht mit allen Schritten: Annehmen, was
sie verlangt (Töten, Besorgen mit "fällt von", Benutzen, Erkunden, Mitnehmen), Abgeben; davor die offenen Vorquests, erledigte
in einer Zeile.
- **Quelle:** Abgeber und Ziele kommen aus QuestieDB (`finishedBy`, `objectives`, `triggerEnd`, `requiredSourceItems`, GPL-3.0,
  D-157), die Orte aus den Spawns der Gegner und Objekte (zu höchstens vier Ortsmitten je Gegner gruppiert, der Spawn nächst der
  Mitte, kein Punkt zwischen zwei Lagern), ohne Spawn aus ihren Wegpunkten, sonst wo Spieler sie in Forever sahen (EG Link,
  ForeverDB, D-201). Die Droppers eines Items: die in der Zone der Quest zuerst, dann die mit den meisten Spawns, höchstens vier.
  Keine Dropchancen (keine erlaubte Quelle hat sie), nie Wowhead.
- **Der Questlog geht vor:** Ist die Quest im Log, stehen die Zieltexte des Spiels (Sprache des Clients, mit Stand) mit den Orten
  der Daten (je Art in ihrer Reihenfolge); fertig ist, was das Spiel fertig nennt. Ohne Daten steht "Das Ziel siehst du im
  Questlog, sobald du die Quest hast."
- **Abgabe ohne Daten:** "Gib die Quest ab" ohne Ort; nicht geraten, dass es der Geber ist.
- **Der Weg:** Jede Quest steht einmal, auch wenn zwei Vorquests sie brauchen. Eine Gruppe "eine von n" verlangt nur so viele,
  wie nötig: die im Log zuerst, dann die annehmbaren, dann die übrigen; ist genug erledigt, keine. Eine Hinweis-Quest und was nur
  sie braucht sind "Optional" ohne Nummer und zählen nicht. Nummern und "Reihe x/y" zählen nur, was nötig ist (Weggelassene
  einer langen Reihe mit). Kennen die Daten die Quest ohne Ziele, gibt es keinen Platzhalter; im Log ohne Ziele ist nur noch das
  Abgeben offen. "Abgabebereit" sagt `C_QuestLog.IsComplete`, wo der Client es hat, sonst das "fertig" des Questlogs.
- **Die Liste klappt nicht mehr auf:** Reihe und Belohnungen stehen in der Ansicht; `settings.questsPage.expanded` fällt weg.
- **Dungeon-Quests:** ihre Karten (F-138) bekommen eine Zeile "Zu tun:" mit denselben Zielen, wenn das Modul Quests an ist.
**Grund:** Die Seite Quests sagte nur, wo eine Quest beginnt; was zu tun ist und wo, musste man woanders suchen (Wunsch des
Nutzers 2026-12-21 mit Bild vom Planer).
**Folge:** `Data/QuestData.lua` wächst um die Tabellen S, M, O, I (von 379 auf 647 KB, geladen nur mit der Seite). Erster Bau:
3071 Quests mit Abgeber oder Zielen, 1986 Gegner, 588 Objekte, 1524 Items; 345 Gegner ohne Ort ("Ort unbekannt", etwa
Frostmaw). Neue Ziele kommen mit `build.py data`.
**Durchgesetzt durch:** `tools/tests/test_build_quests.py` (test_questie_goals, test_spots_..., test_goals_go_into_...),
`tests/test_quests_page.lua`, `tests/test_quest_steps.lua`, `tests/test_quest_path_page.lua`.

## D-256 Fähigkeiten der Bosse: Zaubernummern aus offenen Emulator- und Log-Daten, Texte vom Spiel

**Datum:** 2026-12-21
**Entscheidung:** (F-352, Spec `docs/specs/2026-12-21-dungeon-journal-quests-bosse.md`, Nutzer 2026-12-21: "Passt, so
bauen", Fragen 1-3) Das Dungeon-Journal zeigt je Boss die vier bis fünf wichtigsten Fähigkeiten.
- **Nur Nummern im Addon:** `Data/BossSpellData.lua` hält je Boss-NPC die Zaubernummern mit dem Symbol; Name und Satz liefert
  das Spiel (`C_Spell.GetSpellName`, `GetSpellDescription`) in seiner Sprache, mit ausgefüllten Zahlen.
- **Quellen (neu, D-04):** CMaNGOS classic-db (GPL-3.0: EventAI-Zauber im Kampf, Zauberlisten, Vorlagen-Zauber), die
  ScriptDevAI-Skripte von cmangos/mangos-classic (GPL-2.0-or-later, unter GPL-3.0 genutzt: nur die Nummern der `SPELL_*`, die
  die KI eines Bosses benutzt, kein Code) und MyBossSuite (GPL-3.0, nur seine Dateien aus Warcraft-Logs-Auswertungen; seine
  aus Bossmods anderer Lizenz gemachten bleiben draußen). Geholt mit `build.py bossdb` (GitHub-API, ein Abruf nach dem
  anderen, Cache `~/addons/_cache/bossdb`); `build.py data` liest nur den Cache. Dazu `tools/boss_spells_hand.json`: nur, was
  der Nutzer aus dem Spiel meldet, mit Vermerk, und es geht vor.
- **Nicht:** DBM, BigWigs, LittleWigs (keine passende Lizenz), das Addon der Vorlage ("All Rights Reserved"), Wowhead. Kein
  Mitschreiben im Spiel: Forever hält die Zauber fremder Einheiten geheim.
- **Auswahl:** Nur Kampfzauber, die der Forever-Client kennt; weg mit passiven, "Schießen"/"Werfen", reinen Effekten
  (Dummy, Auslöser, Skript) und zweiten Zaubern gleichen Namens. Rangfolge: Kontrolle 3; Verlangsamen, Beschwören,
  Rückstoß, Fläche, Lebensschwelle 2; Schaden über Zeit, direkter Schaden (auch Waffenschaden), Heilung, Wut, andere
  Aura, in Logs gesehen 1; Gleichstand in der Reihenfolge der Quellen.
**Grund:** Der Nutzer will im Journal jedes Dungeons und Raids die wichtigsten Fähigkeiten sehen, "aus allen Quellen, die
möglich sind". Der Client verbindet keine Kreatur mit ihren Zaubern (keine Journal-Tabellen auf Forever).
**Folge:** Erster Bau: 200 von 268 Bossen mit Zaubern; die klassischen Dungeons fast ganz (ohne Kresh, Old Serra'kis,
Viscous Fallout, Grubbis, Ambassador Flamelash, Theldren), Hyjal 13/13, Tiefengrabhügel 5/9; die neuen Forever-Dungeons
keine ("Noch keine Fähigkeiten bekannt"). Forever-Änderungen an alten Bossen kennen die Quellen nicht.
**Durchgesetzt durch:** `tools/tests/test_build_boss_spells.py`, `tests/test_boss_spells.lua`.

## D-257 Haken "Zählt als +1" je Vergabe; er geht vor der Regel der Art

**Datum:** 2026-12-22
**Entscheidung:** (F-354; Nutzer 2026-12-22: "kann man da ne option einbauen bei der verteilung auszuwählen ob es zu +1 zählen
soll oder nicht? quasi einfach ein haken setzten") Die Lootleitung bestimmt je Vergabe, ob sie das Plus-Eins erhöht. Ergänzt
D-22 und D-214.
- **Ohne Klick bleibt alles:** MS zählt, OS nach `rolls.plusOS`, SR und "ohne Art" nicht. Der Haken zeigt diese Regel an.
  Gespeichert wird nur eine Abweichung (`award.plus` = "yes" oder "no", sonst nichts), `ns.PlusChoice`. Eine angehakte
  Reservierung zählt; Bank und Entzaubern nie.
- **Drei Stellen:** im Roll-Fenster für das Item der Runde (`r.noPlus`, nur wegnehmen; ein Stechen und die nächste Runde
  desselben Items binnen zehn Minuten behalten es; gilt auch für die Übergabe über das Menü des Spiels), im Vergabe-Dialog
  (geht vor der Runde) und auf der Seite Vergaben, auch nachträglich und für alte Raids. In Raids mit DKP oder EPGP steht
  dort der Preis statt des Hakens.
- **Abgleich:** ein Feld mehr am Ende einer Vergabe in `SP` und `OP` (1 zählt, 2 zählt nicht), nur wo die Lootleitung
  gewählt hat, dazu `pc = 1` im Stand ("kennt den Haken"); nicht in der Prüfsumme, damit ältere Versionen den Stand weiter lesen. Ein Hüter vor 2.165.0 kennt den Haken nicht: er zählt nach der
  Art und lehnt eine Änderung nur am Haken ab; der eigene Haken bleibt beim Offizier stehen.
- **Nicht:** keine Regel nach Qualität oder Itemart (blau, Questitem zählt von sich aus weiter), kein Feld im Export (kein Leser
  mehr, D-251), nichts in der Gargul-Meldung.
**Grund:** Jede MS- und OS-Vergabe zählte, auch blaue Items und Questitems.
**Folge:** Plus-Eins ist nicht mehr allein aus der Art abzulesen; die Zahl in der Spalte "+1" steht nur in Zeilen, die zählen.
**Durchgesetzt durch:** `tests/test_award_plus_choice.lua`, `tests/test_sync_plus_choice.lua`, `tests/test_award_page.lua`.

## D-258 Daten einer Gilde bleiben in ihr; ein Name ohne Nachnamen ist kein Gildenmitglied mit Nachnamen

**Datum:** 2026-12-22
**Entscheidung:** (F-355; Nutzer 2026-12-22 nach der Prüfung auf Datenlecks: "ich will, dass du alles schließt und alles fixt")
- **Je Gilde:** Bankbestand, Bankprotokoll, Bankbedarf, Zusagen, Lootregeln, Loot-Prio, Punkte und der eigene Aufruf gehören der Gilde des
  Charakters. In `AmisiaDB` stehen die der Gilde, die gerade gilt (`guildData.cur`); loggt ein Charakter einer anderen Gilde ein, werden sie
  beiseitegelegt (`guildData.parked`) und seine geholt. Ein Charakter ohne Gilde sieht die letzten Daten und sendet nichts. Bis der Client den
  Gildennamen nennt, hält `Core/Comm.lua` ihre Nachrichten an und nimmt keine. Alte Dateien gehören der Gilde des höchsten Charakters.
- **Raid-IDs:** `IV` meldet nur Charaktere, die in der Gildenliste dieser Gilde stehen (ändert D-46: nicht mehr alle des Kontos).
- **Raids:** Ein neuer Raid merkt sich die Gilde; Plus-Eins der ID-Woche und Punkte zählen keine Raids einer anderen Gilde.
- **Namen:** Kommt ein Absender mit Nachnamen an, gibt der Client sie; dann passt ein Absender ohne Nachnamen zu keinem Mitglied mit einem.
- **Kleinigkeiten:** kein Strich und kein Steuerzeichen in den Namen einer SR-Runde (`SI`, `SG`); packt jemand Daten, die über 65536 Bytes
  groß werden, liest Amisia zehn Minuten nichts Gepacktes mehr von ihm.
- **Nicht getrennt:** Quellen, Drops und Quests (Spieldaten ohne Namen) und die Twink-Liste (nie gesendet).
**Grund:** `AmisiaDB` gilt für das ganze Konto: ein Offiziers-Twink in einer anderen Gilde gab ihr Bankdaten, Bedarf und Lootregeln der
Hauptgilde, jeder Twink die Raid-IDs aller Charaktere, und der Bedarf der anderen Gilde überschrieb den eigenen.
**Folge:** Neuer Schlüssel `guildData`, Feld `sessions[].guild`; ein neuer Schlüssel mit Gildendaten gehört in `KEYS` von `Core/GuildData.lua`,
seine Nachrichten in `KINDS`. Benennt sich eine Gilde um, beginnt sie neu.
**Durchgesetzt durch:** `tests/test_guild_data.lua`, `tests/test_guild_safety.lua`.

## D-259 Funde von Spielern außerhalb der Gilde: nur nach einem Ja, getrennt gehalten, zwei Zeugen

**Datum:** 2026-12-22
**Entscheidung:** (F-356, Spec `docs/specs/2026-12-22-funde-an-den-autor.md`; Nutzer: "Von denen will ich ja zum Beispiel Items, Quests und so was
... Aber ich will nicht von denen irgendwelche Rezepte oder Soft Reserved") Spieler außerhalb der Gilde können dem Autor schicken, was sie im
Spiel selbst sehen. Ergänzt D-12, D-61 und D-153.
- **Nur nach einem Ja:** eine Frage nach dem Login, einmal; Nein, Schließen und keine Antwort lassen `collect.author` aus. Kein Versand ohne
  Wissen des Spielers, auch nicht bei reinen Spieldaten: der Client des Autors sieht, welcher Charakter sendet.
- **Nur Spieldaten:** Quests, Händler, Weltdrops, Bossbeute aus dem eigenen Fenster. Nie Name, Gilde, Berufe, Soft-Reserves, Raids, die Stufe
  des Spielers oder etwas aus seiner Gilde Gehörtes.
- **Eine Tür für Fremde:** `Core/Comm.lua` nimmt gepackte Daten eines Gildenfremden nur als Blob `UK`, nur auf dem Client des Autors auf seinem
  Server, nur als Antwort auf seine offene Frage (`ns.Finds.Expects`).
- **Getrennt:** Funde liegen in `finds.box`, werden nie mit eigenen oder Gildendaten vereinigt und nie weitergegeben. Der Absender steht dort
  als gesalzene Prüfsumme des Namens vom Server; das Salz kommt nicht ins Repo.
- **Zwei Zeugen:** die Builds nehmen einen Wert nur, wenn zwei Accounts ihn melden; dafür geht eine zufällige Kennung des Accounts mit, beim
  Autor auch nur gesalzen gespeichert. Gehörtes aus der Gilde ist kein Zeuge für Fremde. Werte gelten als gleich, wenn ihre Orte bis 1 % der Karte
  auseinanderliegen, und gehen nie gegen einen eigenen; Beute nur für Items, die keine andere Quelle erklärt. Keine Raten aus fremden Kills (D-153 bleibt).
- **Deckel:** 30 KB am Tag je Spieler, beim Autor 40 KB je Absender und 300 KB am Tag, 500 Sätze je Absender und 3000 insgesamt, vier Spieler
  zugleich; sagen drei dasselbe, fragt er keinen vierten. In Instanz und Raid antwortet er nicht, einem Gesperrten nie.
- **Nichts geht verloren:** der Spieler hakt erst ab, wenn der Autor alles genommen hat; `tools/build_finds.py` holt auch die Funde der
  `auto/*`-Branches, denn der Autor-PC bekommt deren Marker schon vor dem Merge (D-253).
- **Name im Questtext:** steht der Name eines eigenen Charakters im Text einer Quest, gehen ihre Texte nicht mit.
**Grund:** Die Daten sollen aktuell bleiben, auch wo der Autor und seine Gilde nicht spielen. Ein fremder Satz lässt sich nicht prüfen; zwei
Zeugen und der Tagesbericht halten Erfundenes draußen.
**Folge:** Mit verändertem Client kann eine Person mit zwei Charakteren zwei Zeugen spielen; darum nennt der Bericht Widersprüche mit Kennung, `/amisia quellen sperren` wirft
einen Absender hinaus, und veröffentlicht wird nur auf Zuruf (D-51). Wer nie mit dem Autor zugleich online ist, erreicht ihn nicht.
**Durchgesetzt durch:** `tests/test_finds.lua`, `tools/tests/test_build_finds.py`.

## D-260 Vergaben aller Raidgruppen für alle Offiziere: Kopien nur zum Ansehen, sie zählen nirgends

**Datum:** 2026-12-22
**Entscheidung:** (F-357, Spec `docs/specs/2026-12-22-vergaben-aller-gruppen.md`; Nutzer: "alle Offis alle Items sehen. In allen Gruppen, in allen
Raids", dann "Passt, bauen") Ergänzt D-18, das weiter nur den laufenden Raid abgleicht.
- **Wer:** nur Offiziere schicken, bekommen und sehen. In die Gilde geht nur "Kennung, Prüfsumme, Zeit"; Namen und Items nur per Flüstern an einen
  geprüften Offizier, der danach gefragt hat. Jeder Offizier gibt auch weiter, was er nur als Kopie hat.
- **Wann:** 1 bis 3 Minuten nach dem Raid oder einer Änderung und nach dem Login, nie in Instanz, Raid oder Sperre. Beim ersten Mal die Raids der
  letzten 60 Tage; aufgehoben werden 180 Tage und 200 Kopien.
- **Gruppen:** Gleicher Abend, gleiche Instanz und mindestens die Hälfte der Teilnehmer der kleineren gleich ist eine Gruppe, sonst sind es zwei;
  nummeriert nach dem Beginn. Auch die Aufnahme beginnt für eine andere Gruppe desselben Abends einen neuen Raid.
- **Nur zum Ansehen:** Kopien liegen in `guildRaids`, nie in `sessions`; so zählen sie nicht für Plus-Eins, Punkte, Statistik, Übergabe und Export.
  Ändern kann einen Raid nur, wer ihn aufgenommen hat; die Änderung kommt bei allen an.
- **Mehrere Aufnahmen einer Gruppe:** Was einer gelöscht hat, bleibt weg; von zwei Fassungen einer Vergabe gilt die zuletzt geänderte.
- **Gezählt** werden nur beendete Raids der Gilde mit mindestens einer Vergabe, damit alle Offiziere dieselben Nummern sehen.
- **Weggelassen bleibt weggelassen:** Was die Grenze verdrängt oder der eigene Client löscht, holt er nicht wieder.
**Grund:** Die Gilde geht mit zwei Zehnergruppen; `Datum:Instanz` hielt sie für einen Raid, und wer nicht dabei war, sah nichts.
**Folge:** Nimmt in einer Gruppe kein Offizier mit Amisia auf, fehlt sie. Ein Offizier könnte einen erfundenen Raid schicken; er steht mit
Namen da und zählt nirgends.
**Durchgesetzt durch:** `tests/test_guild_raids.lua`, `tests/test_guild_raids_record.lua`, `tests/test_guild_raids_review.lua`.

## D-261 Im Raid ist nur Boss, wen das Spiel nennt; der Rest ist ein Eintrag "Trash"

**Datum:** 2026-12-22
**Entscheidung:** (F-122; Nutzer mit einem Bildschirmfoto der Tiefengrabhügel: "10. Boss 267969", "11. Boss 268252") Ein NPC, den die Beute-Meldungen der
Gilde in einem Raid zeigen und den weder die Reihenfolge des Spiels (`DungeonData.lua` `order`, `npcs`) noch die Item-Daten als Boss nennen, steht mit
allen anderen in einem Eintrag "Trash" am Ende der Bossliste, ohne NPC, Stufe und Chance. Seine Items und Upgrades bleiben sichtbar.
**Grund:** `Collect/Drops.lua` hält jede Leiche mit seltener Beute für einen Boss; im Raid lässt auch Trash Episches fallen, ab drei Kills zählte er
als Boss. Eine Chance wäre falsch: gemeldet werden nur Leichen mit seltener Beute, 10 von 10 hieße 100 %.
**Folge:** Nur für Raids. In Dungeons gibt es Rare, die der Reihenfolge fehlen; dort bleibt ein unbekannter NPC ein eigener Eintrag. "Boss n von m" zählt den Trash nirgends mit.
**Durchgesetzt durch:** `tests/test_raid_trash.lua`.

## D-262 AllTheThings und QuestieDB im täglichen Lauf; AtlasLoot und FojjiCore bleiben draußen

**Datum:** 2026-12-23
**Entscheidung:** (Nutzer im Sprachanruf: ins tägliche Update auch "Atlas Loot Classic Forever", "Foji" und "Questie", "die wichtigsten Addons, die
Daten liefern", damit Amisia so aktuell und genau wie möglich ist.)
- **Neu im Trigger D (D-211):** `build.py sources` holt nach den offenen Quellen auch AllTheThings (`tools/att_data.py`, MIT) und QuestieDB
  (`tools/questie_data.py`, D-157), nur geänderte Dateien (git-Hash). Ändert sich dort keine unserer Dateien, bleibt `COMMIT` und damit der Datenbau
  gleich. Bis dahin kamen beide nur von Hand (AllTheThings war 109 Commits zurück).
- **Rückweg:** AllTheThings ändert sich mehrmals am Tag und hat schon Tests gebrochen (D-212). Schlägt der Bau oder die Prüfung fehl und kam eine der
  beiden neu, holt `build.py sources --back` die Kopie davor (`<cache>_prev`) zurück; der nächste Lauf des Timers baut die übrigen Quellen ohne sie,
  einen Tag später wird sie wieder versucht. So hält ein roter Stand Spielstand und andere Quellen nicht auf.
- **AtlasLoot Classic Forever nicht:** GPL Version 2 ohne "or later" (CurseForge-Seite und `LICENSE` von 1.7.8, kein Vermerk in den Dateien), das
  passt nicht zu GPL-3.0 (D-157); eine Datei nennt außerdem Wowhead als Herkunft (`Advanced/SkillData_Tailoring.lua`).
- **FojjiCore nicht:** "All Rights Reserved" (CurseForge, 2026-12-23), wie D-211.
- Beide liest nur die wöchentliche Beobachtung (Ideen, nie Daten). Mit einer schriftlichen Erlaubnis der Autoren wird neu entschieden.
**Durchgesetzt durch:** `tools/tests/test_auto_data.py::test_a_new_copy_that_fails_the_check_is_held_back`,
`tools/tests/test_att_data.py::test_a_refresh_asks_only_for_changed_files_and_keeps_the_commit_without_a_change`.

## D-263 Die Beute aller Figuren eines Kampfes gehört dem Boss; Setteile stehen beim Boss ihrer Marke

**Datum:** 2026-12-23
**Entscheidung:** (erster täglicher Lauf mit AllTheThings, D-262: Prüfung rot, weil "Ravus" als eigener Boss der Tiefengrabhügel kam)
- **Mitkämpfer:** `DungeonData.lua` `also` nennt je Boss die weiteren NPCs seines Kampfes, `{ NPC, NPC des Bosses }`: aus den Begegnungen von
  AllTheThings (Council of Thorns, Deathless Guardians), und mit `boss_with` in `tools/forever_dungeons.json` von Hand, wo AllTheThings ein Paar als zwei
  NPCs führt (Ravus im Kampf Torment of the Sayaad). `build_gear.raid_boss` und die Bossliste im Spiel (`Gear/Dungeons.lua` `observations`) rechnen ihre
  Beute dem Boss zu; vorher stand die von Ravus im Spiel unter "Trash".
- **Setteile:** Droppt ein Raidboss eine Set-Marke (`TierTokens.lua`), ist er eine Quelle jedes Teils, für das sie steht, auch wenn eine Quest das Teil
  nennt. Vorher kam der Boss nur über WoWSims, und nur solange keine andere Quelle da war: mit den Abgabe-Quests aus AllTheThings wären 27 Teile
  ohne ihren Raidboss geblieben.
**Folge:** Die 18 Handschuhe der Raid-Sets stehen bei Torment of the Sayaad statt unter Trash; ein eigener Kill der Gilde (Marke 279034 bei NPC 259905)
bestätigt es.
**Durchgesetzt durch:** `tools/tests/test_build_gear.py::test_the_set_pieces_stand_at_the_boss_that_drops_their_token`,
`tools/tests/test_build_dungeons.py`, `tests/test_raid_trash.lua`.

## D-264 Zwei Quellen mehr aus Forever selbst: wer eine Quest gibt und abnimmt (ForeverDB), Dropzahlen aus dem WowAddons-Datenpaket

**Datum:** 2026-12-23
**Entscheidung:** (Nutzer im Sprachanruf: überall nach Daten suchen, die wir ohne Erlaubnis nutzen dürfen, "aktuelle, genaue, korrekte Daten", nur für WoW Forever.
Vier Recherchen, jeder Fund an den Dateien nachgemessen.)
- **ForeverDB `QuestForever.lua`** (GPL-3.0 mit Quellenzeile, schon eine Quelle): die Aufzeichnungen der Spieler nennen je Quest Geber, Abnehmer und wie viele
  sie sahen. `build_quests.apply_seen` füllt nur, was AllTheThings und QuestieDB offen lassen, ab drei Spielern (`open_world.SEEN_MIN`). Gemessen: Abnehmer
  2386 von 2391 gleich, Geber 3313 von 3338; Quests ohne Abnehmer 1551 -> 340. Die 496 dort gesehenen Quests, die AllTheThings nicht hat, kommen nicht dazu: ob
  sie wiederholbar sind oder zu einem Fest gehören, steht dort nicht.
- **WoW Forever Community Data Pack** (wowaddons.gg, jede Nacht neu, CC BY 4.0 für die Aufzeichnungen der Spieler; die Tabellen des Spiels darin sind
  ausgenommen und werden nicht gelesen): Dropzahlen je NPC (`open_drops.pack`, Marke `w`), nur wo das Paket mehr Leichen sah als jede andere offene Quelle. Gemessen:
  44 von 46 vergleichbaren Raten innerhalb von zwei Standardabweichungen, 1544 von 1546 Quest-Abnehmern gleich. Heute erst bei drei
  Bossen die größte Stichprobe; das Paket ist jung und wächst jede Nacht. Nennt `LICENSE.txt` die Lizenz nicht mehr, wird nichts genommen.
- **Spyglass nicht** (MIT, github.com/Karl-HeinzSchneider/WoW-Spyglass): die vollsten Raid-Listen, auch Umbrinoths fünf Teile ohne Quelle; am selben Tag eingebaut
  und vor jedem Release wieder entfernt. Die Listen nennen keine Herkunft, und ihre Änderungen sprechen von "newly listed drops" und Items "with no listed
  encounter", nie im Spiel geprüft: wohl von einer Webseite, die dort nicht steht (D-03, D-04). Eine freie Lizenz auf der Abschrift macht die Quelle nicht frei.
- **Geprüft und nicht genommen:** EG Links `quests.enUS` (Stufen zu 98 % gleich, fast keine neue Quelle), Tylesser Data (MIT, je Boss ein Kill, keine Raids), Danpiels
  foreverdata (mischt AtlasLoot-Listen ohne Kennzeichen), QuestieDBs `traces` (die Plätze haben wir), Blizzards Web-API (Daten höchstens 30 Tage, keine Weitergabe).
**Durchgesetzt durch:** `tools/tests/test_build_quests.py::test_the_players_recordings_fill_only_what_is_missing`,
`tools/tests/test_open_world.py::test_quests_seen_by_players`,
`tools/tests/test_open_sources.py::test_the_data_pack_keeps_the_recordings_and_only_under_its_licence`,
`tools/tests/test_open_drops.py::test_the_data_pack_counts_only_where_it_saw_the_most`.

## D-265 Effekte zählen mit gemessenem Wert aus der Simulation, nur Stufe 60 und Schadensklassen

**Datum:** 2026-12-23
**Entscheidung:** (F-358, Spec `docs/specs/2026-12-23-effektwerte-simulation.md`, Nutzer: "Passt, bauen") Procs, Benutzen-Effekte, Setboni ohne reine
Werte und Verzauberungen mit Effekt zählen in Amisias Wertung mit dem Wert, den `tools/effect_values.py` mit WoWSims Forever (MIT) misst.
- **Ausnahme zu D-150 und D-161:** Zahlen der Simulation in Amisias eigener Wertung, aber nur für Effekte. Die Gewichte bleiben Amisias eigene; der Tooltip
  nennt den Wert immer als "Simulation, Stufe 60", die Aufschlüsselung als eigenen Posten ("Effekt, wie Angriffskraft").
- **Messung:** zwei gleiche Charaktere, einer mit dem Item, einer mit einer Kopie ohne Effekt; der Unterschied geteilt durch den Schaden eines Punkts
  Angriffskraft bzw. Zauberschaden. Nur ein Wert, dessen ganzer 99-%-Bereich über null liegt und der mindestens drei Punkte ausmacht. Kein Unterschied
  heißt "unbekannt", nie 0: der Hinweis "Effekt nicht gewertet" bleibt.
- **Grenzen:** Stufe 60 (die Simulation kennt keine andere), Items ab Stufe 50, Schadensklassen; Heiler, Tanks und Disziplin (dafür hat sie keine fertige
  Rotation) ohne Wert. Mehrere Spielweisen einer Spezialisierung: der kleinste Wert.
- **Programm:** nur das offizielle Release in einer festen Version mit geprüfter Prüfsumme, außerhalb des Repos, ohne Fehlerberichte (`DO_NOT_TRACK=1`), von Hand
  (`build.py effects`), nie im täglichen Lauf. `build.py data` liest nur `tools/effect_values.json`.
- **Nichts vom anderen Addon:** Der Anstoß kam aus dem Vergleich mit einem Addon unter "All Rights Reserved"; übernommen ist nichts daraus, weder Zahlen noch Code.
**Nebenbei behoben:** Hinweise auf Effekte auch für Items, die `ItemSparse` nicht kennt (979 statt 414); ein Setbonus aus Werten und einem Effekt auf derselben
Stufe verlor seine Werte.
**Durchgesetzt durch:** `tools/tests/test_effect_values.py`, `tests/test_effect_values.lua`, `tools/tests/test_upgrade_model.py` und
`tools/tests/test_score_parity.py` (`FXAP`, `FXSP` in Lua und Python gleich), `tools/tests/test_contracts.py::test_no_tool_fetches_from_the_forbidden_sites`.

## D-266 Die Item-Werte prüft Amisia einmal am Tag von selbst nach

**Datum:** 2026-12-23
**Ändert D-120** ("Nichts startet von selbst") für diesen einen Lauf.
**Entscheidung:** (F-359; Nutzer auf den Vorschlag, dass Amisia einmal am Tag von selbst nachprüft, abschaltbar: "Ja, einbauen") `Collect/ScanDaily.lua` fragt
90 Sekunden nach dem Login im Hintergrund die Ausrüstungsliste ab (50 Anfragen je Sekunde, bei rund 10.000 Items gut drei Minuten), höchstens einmal in 20 Stunden
oder nach einem neuen Client-Build.
- **Nur Geändertes:** eine Zeile wird nur behalten, wenn ihr Hash nicht der von `ScanDone.lua` ist. Die gespeicherte Datei wächst so um die paar geänderten Items statt
  um rund 1,4 MB. Das Aufräumen beim Login wirft den Marker weg und reicht seine Hashes vorher weiter (`SD.Keep`). Eine Zeile ohne Werte zählt nicht als geändert.
- **Es stört nichts:** wartet im Kampf, in der Kampfsperre, in Instanzen und neben jedem anderen Scan (der sofort startet); sagt nur etwas, wenn sich etwas geändert hat.
  `/amisia scan stop` beendet es bis zum nächsten Login. Ein Lauf, der nicht durchkam, zählt nicht und beginnt neu.
- **Nur, wo es hilft:** im Expertenmodus und im deutschen Client; das Archiv des N100 hält die Zeilen mit deutschen Namen, in einer anderen Sprache wäre jede "geändert".
**Grund:** Blizzard ändert Items per Hotfix ohne neuen Build (im Dezember 2026 die Itemstufen der Raid-Beute, 65 auf 70 und 72). Die Client-Tabellen zeigen das nicht, `scan.gear`
gilt je Build als fertig, und die letzten 84 Teile kamen erst mit einem Scan von Hand am 2026-12-22 an.
**Durchgesetzt durch:** `tests/test_scan_daily.lua`.

## D-267 Klassenbindung eines Items: die Tabelle des Clients, wo sie das Item nicht kennt die Item-Datenbank von WoWSims

**Datum:** 2026-12-23
**Entscheidung:** (Nutzer: "Ja, beheben", nach dem Fund beim Prüfen von F-358: der Planer schlug einem Magier das Raid-Set der Priester vor.) `ItemSparse.AllowableClass`
sagt, welche Klassen ein Item tragen dürfen. Über die Hälfte der Planer-Items steht dort nicht, der Client bekommt sie erst vom Server, also fehlte die Bindung.
- **Nur Lücken:** `build_gear.add_class_limits` nimmt `classAllowlist` aus der Item-Datenbank von WoWSims (MIT, derselbe Download wie D-252) nur für Items, die
  `ItemSparse` nicht hat. Was die Tabelle sagt, gilt, auch "jede Klasse": bei 99 Items nennt WoWSims trotzdem eine Klasse, wohl wegen der Klassenquest;
  den Weg dorthin filtert schon die Quest.
- **Gemessen:** 1079 von 1079 Items, die beide begrenzen, haben dieselben Klassen; kein Item begrenzt der Client, das WoWSims offen lässt.
**Folge:** 176 Items im Planer und 3 ohne bekannte Quelle haben jetzt ihre Klassen, darunter alle Raid-Sets. Die Bezugscharaktere der Gewichte tragen nur noch
Sets ihrer Klasse; die Gewichte verschieben sich um höchstens wenige Prozent.
**Durchgesetzt durch:** `tools/tests/test_build_gear.py::test_class_limits_from_the_simulation_only_where_the_clients_table_lacks_the_item`,
`tools/tests/test_build_gear.py::test_the_raid_set_pieces_carry_their_class_in_the_shipped_data`,
`tools/tests/test_wowsims_weights.py::test_the_class_limits_are_masks_as_the_clients`.

## D-268 Ein Händler oder Gegner ist an einem Item ein Eintrag, wer ihn auch gesehen hat

**Datum:** 2026-12-23
**Entscheidung:** (Nutzer: "Kannst du das fixen", zum Händler Joshua Kien, der doppelt und ohne Fraktion dastand, seit der eigene Sammler ihn gesehen hat.)
- **Ein Satz Angaben je Händler** (`build_gear` `vendor_rec`): Name, Zone, Fraktion und Titel aus AllTheThings, dann aus den Aufzeichnungen der Spieler (EG Link,
  ForeverDB), dann vom eigenen Sammler. Vorher bekam ein Händler, den AllTheThings nicht hat, je Sammler einen eigenen, ärmeren Eintrag.
- **Zonennamen:** Ältere Notizen nennen die Zone nur beim Namen ("@Tirisfal"). `learn_zone_names` lernt die Karte dazu aus NPCs, die auch mit Position gesehen
  wurden, wenn die Mehrheit auf derselben Karte steht.
- **Zum Schluss je Item** (`one_record_per_npc`): ein NPC mit Nummer nur einmal, der vollste Eintrag bleibt; ein Eintrag nur mit Namen fällt neben demselben Namen mit
  Nummer weg, ebenso einer ohne Namen neben einer echten Quelle. Ein Gegner in zwei Zonen behält beide.
**Folge:** 9 Händler und 8 Gegner standen doppelt, 10 Händler zusätzlich nur mit Namen: jetzt keiner. Einträge mit einer Zone nur als Name: 76 -> 0. 77 von 249 Händlern haben
weiter keine Fraktion, weil keine Quelle sie nennt.
**Durchgesetzt durch:** `tools/tests/test_build_gear.py::test_a_vendor_is_one_record_whoever_saw_it`,
`tools/tests/test_build_gear.py::test_zone_names_are_learned_from_npcs_with_a_position`, `tools/tests/test_build_gear.py::test_one_record_per_npc`.

## D-269 Verzauberungen: nur vorschlagen, was man haben kann und was der Spezialisierung hilft

**Datum:** 2026-12-23
**Entscheidung:** (F-128; Nutzer mit einem Bild des Menüs, dann: "Ja, aber mach das korrekt, dass es wirklich richtig ist") Die Client-Tabellen enthalten auch
Verzauberungen aus Raids, die Forever noch nicht geöffnet hat; "Oberster Zauberer" stand über Zauberkraft +30.
- **Je Quelle, nicht je Verzauberung** (`build_enchants.availability`): Beweglichkeit +15 gibt es für Waffen, für Handschuhe noch nicht. Rangfolge: was jemand in
  Forever gesehen hat (eigener Sammler, Händler und Drops der offenen Quellen), dann `HAND` mit Grund, dann die Phase der WoWSims-Item-Datenbank (MIT). Das Ergebnis
  steht in `tools/enchant_status.json`, im Addon als neuntes Feld der Quelle.
- **Warum nicht nur eine Liste:** WoWSims führt Wintermacht als spätere Phase, der eigene Sammler sah die Formel im Auktionshaus. AllTheThings führt Zauberkraft und
  Heilkraft als unveröffentlicht, sie fallen in den Forever-Raids. Mächtiger Geist und Mächtige Intelligenz widersprechen sich (WoWSims ja, AllTheThings nein,
  niemand sah sie beim Händler): bis zu einer Sichtung nicht vorgeschlagen.
- **Kommt von selbst zurück:** kennt ein Handwerker der Gilde das Rezept oder liegt das Item in der Tasche, zählt die Quelle sofort. Die getragene Verzauberung wird
  immer benannt.
- **Nur bei Waffentreffern** (`strikes_only`, fx 2): Chance bei Treffer, Schaden gegen eine Kreaturenart, Angriffstempo, keine Entwaffnung. Aus den Tabellen des Clients,
  nicht aus der Simulation: deren "unbekannt" hieße auch "nicht eingebaut". Für Zauberer und Heiler fallen sie weg, Kämpfer behalten sie, auch ohne Wert (gegen
  Untote oder Dämonen nützen sie). Ein Gewinn unter 0,05 % ist kein Vorschlag.
**Folge:** 66 von 430 Quellen gelten als noch nicht zu haben. Einhandwaffe des Schattenpriesters: 23 -> höchstens 5 Einträge, Zauberkraft +30 zuerst.
**Durchgesetzt durch:** `tools/tests/test_build_enchants.py::test_each_source_is_judged_on_its_own`,
`tools/tests/test_build_enchants.py::test_what_only_a_strike_does`, `tools/tests/test_build_enchants.py::test_the_shipped_status`,
`tests/test_enchant_available.lua`.

## D-270 SR-Runde wieder geöffnet: Tausche fallen auf, statt verboten zu sein
**Datum:** 2026-12-23 (Nutzer: "dass dann Raidlead gezeigt wird, falls jemand schummeln will und sein SR ändern will"; F-360, Spec
`docs/specs/2026-12-23-sr-aenderung-nach-schluss.md`, "Passt, bauen")
- **Zwei Wege beim Wiederöffnen:** "Nur Nachzügler" (wer schon reserviert hatte, kann nichts mehr ändern) oder "Alle". Bei "Alle" merkt sich die Lootleitung den Stand
  und zeigt jeden Tausch in einem Fenster; nur sie kann ihn erlauben oder zurücksetzen. Von selbst wird nichts zurückgesetzt.
- **Wer es sieht:** die Lootleitung und der Raidleiter (ohne Knöpfe), sonst niemand, nichts im Raidchat. Jeder Client rechnet selbst aus den Einträgen, die er ohnehin
  hört: es gibt keine Nachricht "X hat getauscht", die jemand fälschen könnte. In einer verdeckten Runde sieht es nur die Lootleitung.
- **Nur mehr ist kein Tausch:** wer noch eine freie Reservierung nutzt, steht in der Übersicht als "ergänzt", ohne Fenster.
- **Eigene Nachricht `SO`:** ältere Versionen verwerfen ein `SS` mit einem unbekannten neunten Feld und ein `SA` mit einem neuen Ergebnis. Eine unbekannte Nachricht
  überhören sie, für sie ist die Runde einfach offen; die Regel setzt die Lootleitung durch.
**Durchgesetzt durch:** `tests/test_softres_reopen.lua`, `tests/test_softres_reopen_review.lua`, `tests/test_softres_round_window.lua`.

## D-271 Die Pause läuft bei allen Raidern mit, ihre Dauer wählt man im Menü
**Datum:** 2026-12-23 (Nutzer: "können auch die Pause einstellen, zum Beispiel 'ne Minute, 2, 3, so viel Pause, wie wir wollen, das dann angezeigt wird. Für alle
Raider"; F-361, Nachtrag in `docs/specs/2026-11-10-pull-timer.md`). Ändert D-94: dort gab es keinen Balken und keine Nachricht an andere Clients.
- **Dauer:** "Pause ansagen ..." öffnet die Minuten (1, 2, 3, 5, 10, 15, 20, 30, dazu die eingestellte) und "Andere Dauer ..."; 1 bis 60 statt 1 bis 30.
- **Anzeige:** eine kleine Leiste mit der Restzeit bei jedem mit Amisia, auch ohne Gilde. Die Zeilen im Chat schreibt weiter nur, wer die Pause ansagt: sie erreichen
  auch alle ohne Amisia oder mit einer älteren Version.
- **Eigene Nachricht `BR`:** gesendet wird die Restzeit, keine Uhrzeit (die Uhren der Rechner gehen verschieden). Alle 30 Sekunden noch einmal, damit sie nach einem
  `/reload` und bei Nachzüglern wiederkommt.
- **Wem geglaubt wird:** im Raid Leiter und Assistenten, in der Gruppe dem Leiter. Jeder von ihnen kann die Pause für alle beenden oder durch eine neue ersetzen; eine
  Wiederholung ersetzt nie die Pause eines anderen.
- **Ende:** abgelaufen, abgebrochen, ein Pull-Timer, ein Bosskampf (jeder Client für sich), die Gruppe verlassen.
**Durchgesetzt durch:** `tests/test_break_share.lua`, `tests/test_pull_timer.lua`.

## D-272 Raid-Check zeigt Icons statt "ja" und einer Zahl
**Datum:** 2026-12-23 (Nutzer: "bei Buffs und Verbrauch auch die Icons anzeigen von den Flasks und den Elixieren, damit man 'ne Übersicht hat, wer was alles drin hat";
F-362, ergänzt D-46)
- **Welches Bild:** bei Fläschchen und Elixieren das des Tranks (`Data/RaidCheckData.lua` kennt zu jedem Buff das Item), beim Essen das des Buffs, weil ein "Satt" für viele
  Gerichte steht. Ohne Bild steht der Text wie vorher; es wird keins erfunden.
- **Platz:** bis zu sechs Elixiere nebeneinander, darüber fünf und "+n". Namen und Restzeit nennt die Maus auf der Zeile.
- **Außer Sicht:** `XA` bekommt ein neuntes Feld mit den Zauber-IDs. Ältere Versionen lesen acht Felder und überhören es; ihre eigenen Meldungen zeigen weiter "ja" und die Zahl.
  Gezählt wird nach dem achten Feld, das neunte gibt nur die Bilder.
**Durchgesetzt durch:** `tests/test_raidcheck.lua`, `tests/test_raidcheck_page.lua`, `tests/test_raidcheck_comm.lua`.

## D-273 Verzauberungen stehen als Liste im Planer, alle, und die angelegte auch
**Datum:** 2026-12-24 (Nutzer: "für Cast fehlt immer noch 30 Spellpower", "ich will den Tooltip sehen", "soll richtig hochwertig sein", "alles, was es momentan gibt, soll er
mir anzeigen"; F-363, ergänzt D-80 und D-269)
- **Warum die +30 fehlte:** sie war da. Das Menü ließ die angelegte Verzauberung weg und nannte sonst nur "Zauberkraft" ohne die Zahl. Jetzt steht die angelegte mit in der
  Liste ("angelegt"), und die Werte stehen unter jedem Namen.
- **Liste statt Menü:** ein Klick auf das Quadrat zeigt die Verzauberungen rechts, wo sonst die Items stehen, mit denselben Zeilen. Kein eigenes Fenster.
- **Alles, was es gibt:** "Empfohlen" bringt der Spezialisierung etwas, "Weitere für dieses Item" ist der Rest, auch was nur beim Zuschlagen wirkt. Was man noch nicht haben kann
  (D-269), bleibt draußen. Karte und Ziele-Fenster schlagen weiter nur Empfohlenes vor.
- **Kleine Menüs** sind überall so breit wie ihre längste Zeile (`T.MENU.MAX_W`), damit nichts abgeschnitten wird.
**Durchgesetzt durch:** `tests/test_enchants.lua`, `tests/test_gear_planner.lua`, `tests/test_enchant_available.lua`.

## D-274 Eine Verzauberung ist ein Ziel je Platz, zählt aber nicht in der Wertung
**Datum:** 2026-12-24 (Nutzer: "alles, was es momentan gibt, soll ich auch auswählen können", "Können wir das auch machen?"; F-364, Spec
`docs/specs/2026-12-24-verzauberung-waehlen.md`)
- **Bedienung wie bei Items:** Klick wählt, noch ein Klick oder das X hebt auf. Die Karte öffnet das Symbol rechts, Shift-Klick den Link.
- **Gespeichert je Charakter und Spezialisierung** (`bis.chars[<Name>].ench`), nur die Nummer. Passt sie nicht zum angelegten Item, bleibt sie gespeichert und wird nicht gezeigt.
- **Nicht in der Wertung:** der Planer vergleicht Items ohne Verzauberung; eine Wahl auf nur einem Item würde den Vergleich verfälschen.
- **Materialien:** Reagenzien aller fehlenden zusammen, mit Tasche und Bank; liegt die fertige Rolle in der Tasche, zählt die. Nichts wird gesendet, niemand gefragt.
**Durchgesetzt durch:** `tests/test_enchant_goals.lua`.

## D-275 BiS-Sets jeder Klasse aus WoWSims, als eigene Rubrik im Planer
**Datum:** 2026-12-24 (Nutzer: "dann kannst du bei jeder Klasse aus WoWSims das BiS-Gear rausholen und rein adden"; F-365, ergänzt D-173)
- **Was fehlte:** der Schattenpriester ganz, "Phase 1 BiS" von Elementar, Verstärkung und Gleichgewicht (steht in `defaults.siml`), die Sets des Hexenmeisters in ihrer
  neuen Form, dazu einzelne Plätze in 16 Sets, weil ein Name zwei Items meinte. 51 -> 62 Sets, kein Platz mehr leer außer der Schildhand neben einem Zweihänder.
- **Namen:** zuerst die Datenbank der Simulation, die die Namen geschrieben hat. Eine Itemstufe, die es nicht mehr gibt, geht zur nächsthöheren: der Client hat
  die Raid-Items angehoben (65 auf 70 und 72), keins gesenkt. Zwei vom Client umbenannte Items stehen von Hand in `RENAMED`, mit Beleg.
- **Sichtbar:** links "BiS-Sets", zum Aufklappen mit Quelle und Zuwachs; "Übernehmen" macht sie zu den eigenen Wahlen, erst ab Stufe 60 (darunter könnte
  man nur einen Teil tragen); ein Set einer anderen Spezialisierung fragt und wechselt dorthin. Im Menü "Vorlagen" stehen sie weiter.
- **Nichts erfunden:** wo die Simulation kein Set hat (Heiler), steht das da. Amisias eigene Vorschläge gibt es dort trotzdem.
**Durchgesetzt durch:** `tools/tests/test_wowsims_weights.py::test_every_class_has_whole_sets`,
`tools/tests/test_wowsims_weights.py::test_names_go_to_the_simulations_own_database_first`, `tests/test_goals_catalog.lua`.

## D-276 Ein Item steht überall mit Symbol, Namen und Qualitätsfarbe
**Datum:** 2026-12-24 (Nutzer mit einem Bild der Vergaben: "dass immer der Itemname da steht und nicht die Itemnummer, und vielleicht auch noch ein Icon, damit man immer sieht,
was das für ein Item ist und welche Qualität")
- **Name:** der des Clients, sonst der mit der Beute gespeicherte, sonst der aus dem Item-Scan (deutscher Client). "Item 123" nur, solange niemand ihn kennt. `ns.ItemName` merkt
  sich, wonach es vergeblich gefragt hat; kommt die Antwort des Clients, füllt sich die offene Seite einmal neu, jedes Item höchstens einmal je Sitzung.
- **Symbol:** `W.ItemLabel(id)` in Listen und Texten ohne eigenes Bild; Zeilen mit einem eigenen Symbol bleiben, wie sie sind. Chat, Export und Discord-Text behalten den reinen Namen.
- **Bossnamen:** der Client nennt viele Begegnungen von Forever auf jedem Client englisch. Gezeigt wird der Name aus dem NPC-Scan (`ns.BossShown`), gespeichert und gesendet der des Clients.
**Durchgesetzt durch:** `tests/test_award_names.lua`, `tests/test_award_page.lua`.

## D-277 Berufsroute: ein Weg über alle Ränge, Stationen nur als letzter Ausweg
**Datum:** 2026-12-24 (Nutzer nach dem Vergleich der Berufe: "Ja" zu Paket 1; F-366, Nachtrag in `docs/specs/2026-11-06-berufsroute.md`)
- **Kürzester Weg statt Rang für Rang** (`path` in `Gear/ProfRoute.lua`): jeder Rang kostet, was sein Rezept je Punkt kostet, ein neues Rezept dazu seine einmaligen Kosten und
  `R.SWITCH` (1 Silber). Vorher galten einmalige Kosten als über alle Ränge verteilt, und das Rezept wurde drei Ränge später doch abgelöst. Ingenieurskunst: 25 -> 18 Schritte.
- **Stationen** stehen in den Client-Tabellen `SpellCastingRequirements` und `SpellFocusObject` (`PROFESSIONS.ST`, `STN`). Amboss, Schmiede und Kochstelle hat jede Stadt, alles
  andere zählt als Station. Ganz weglassen wäre schlechter: Schneiderei hätte ab 288 eine Lücke.
- **Eigene Stücke sind nicht umsonst** (`R.OWN`, ein Viertel, das zahlt ein Händler), sonst verbraucht die Route Teures für einen Punkt.
- **Der Plan bleibt stehen** (`R.Get`): Rang und Taschen ändern Mengen und Kosten, das Rezept je Rang nicht, bis Höchstwert, Schalter, bekannte Rezepte oder die
  herausgenommenen sich ändern oder der Spieler "Neu rechnen" wählt. Ein Vorrat zählt nur mit dem Anteil, den ein Rezept davon wirklich braucht.
- **Einmalkosten zählen einmal** (`cheapest`): der kürzeste Weg kennt nur das Rezept davor und zahlte sonst für ein Zwischenprodukt noch einmal, das ein früherer Schritt schon
  gelernt hat. Ein zweiter Blick ab diesen Rängen nimmt den Rest neu, wenn der ganze Weg billiger wird. Gerechnet wird in Scheiben (D-247), damit nichts stockt.
  Lohnt sich ein Zwischenprodukt nur über mehrere Rezepte zusammen, kann das übersehen werden. Eine gründlichere Suche (jedes Zwischenprodukt probeweise als gelernt) fand mit den
  echten Daten nur bei Ingenieurskunst etwas, höchstens 5 Silber von rund 57 Gold, und brauchte zwei- bis viermal so lange: nicht gebaut.
- **Im Kampf** hält die Rechnung an, auch zwischen zwei Scheiben; danach wird neu geplant. Die Taschen zählt die Route in Portionen (`R.CountBags`).
- **Zwischenprodukte**, die nicht hergestellt werden (herausgenommen, nicht erreichbar), kosten ihren Schätzpreis, nicht ihre Rohstoffe: sonst sah der Weg ohne sie billiger aus.
- **Haken:** ein Rezept, an dem man vorbeigelevelt ist, ohne es zu kaufen, bekommt keinen; fällt der Rang (Beruf neu gelernt), fallen die Haken davor weg.
- **Lernstufe:** die beim Lehrer gelesene gilt für die Route; "lernbar" auf der Seite nimmt die kleinere, wenn ein Rezept-Item weniger verlangt (`Pr.EarliestRank`). Vorher stand die kleinere von Lehrer und Rezept-Item da, und die Route schickte zu früh hin.
- **Rezept-Items ohne Händler** haben keinen Preis für die Route: der Kaufpreis des Clients steht auch an Beute und Festtagsrezepten (16 Stück).
**Durchgesetzt durch:** `tests/test_prof_route_path.lua`, `tests/test_prof_route_keep.lua`, `tests/test_prof_route_sim.lua`, `tools/tests/test_build_professions.py::test_the_place_a_recipe_needs`,
`tools/tests/test_build_professions.py::test_a_trainers_rank_stands_beside_a_recipe_items`, `tools/tests/test_build_professions.py::test_the_shipped_stations_and_ranks`.

## D-278 Rezeptkarte: "lernbar" heißt alles erfüllt, und was es noch nicht gibt, steht da
**Datum:** 2026-12-24 (Nutzer: "Ja" zu Paket 2 des Vergleichs der Berufe; F-367)
- **"Lernbar"** prüfte nur den Rang. Jetzt zählen Rang, Ruf (auch der des Handelslagers bei Händlergunst), Spezialisierung und Seite des leichtesten Weges (`Gear/ProfStatus.lua`).
  Einen Ruf, den der Client nicht nennt, hat man nicht. Ein Drop, ein Festtagshändler und ein Rezept ohne bekannte Quelle bleiben im Filter: nichts Bekanntes steht im Weg, die Karte
  sagt es dazu. Kopfzeile und Kachel nennen beides getrennt ("jetzt lernbar", "zu finden"), zusammen so viele, wie der Filter zeigt.
- **Vermuteter Lehrer** (`Pr.PresumedTrainer`) heißt auch so, auf der Karte und in der Route ("Lehrer unbestätigt").
- **Preis eines Händlers:** kostet das Rezept Items oder eine andere Währung (`PROFESSIONS.VC`, rund 100 Stück), steht das da. Händlergunst aus den offenen Daten wird zu `F`.
- **Noch nicht im Spiel** (`PROFESSIONS.LATER`, `tools/prof_status.json`) nur, wenn alles zusammenkommt: keine Quelle nennt es, niemand hat Rezept oder Ergebnis gesehen, und WoWSims führt es
  in einer späteren Phase (Verzauberungen nach D-269). Dazu der Rest eines Rufs, von dem noch niemand ein Rezept gesehen hat (Zandalar). Ein Ergebnis, das ein gewöhnliches
  Material ist, beweist dabei nichts. **Unbestätigt** (2 in `LATER`): keine Quelle, nie gesehen, keine Phase, meist Reste einer anderen Version (244); bei den Rezepten des Mondfests von Classic (3) steht das dabei. Die Route nimmt sie nur, wo sonst
  nichts geht. Beide zählen nicht zum Fortschritt. Rezept in der Tasche, ein selbst gesehener Händler oder ein Hersteller der Gilde hebt die Markierung sofort auf (`S.Later`).
- **Ohne die offenen Quellen** bricht `build_professions.py` ab: sonst verlören Rezepte ihre Händler und gälten als unbestätigt.
- **Ruf-Stufe:** die Client-Tabelle zählt ab 0 (Freundlich 4), die Händlergunst-Listen und der Client im Spiel ab 1. `Pr.RecipeItem` gibt immer 1 bis 8; vorher stand eine Stufe zu wenig da.
- **Quellen:** ein Rezept-Item ohne Quelle bei AllTheThings nimmt Händler und Drops der offenen Weltdaten (D-201, 36 Stück). Hat es dort eine Quelle, bleibt es dabei.
**Durchgesetzt durch:** `tests/test_prof_status.lua`, `tools/tests/test_build_professions.py::test_the_recipes_one_cannot_have_yet`,
`tools/tests/test_build_professions.py::test_the_open_sources_only_fill_gaps`, `tools/tests/test_build_professions.py::test_the_shipped_later_recipes`.

## D-279 Materialbedarf: am Händler nur auf Klick und nur für Gold
**Datum:** 2026-12-24 (Nutzer: "Mach erst Punkt 3"; F-368, `docs/specs/2026-12-24-materialbedarf.md`)
- **Was zählt:** die Herstellliste, der nächste Schritt der Route, angenommene Gildenaufträge mit Material "vom Hersteller" und eigene mit "bringe ich mit". Ein offener Auftrag
  eines anderen löst keinen Einkauf aus. Die Route zählt nur den Schritt, in dem man ist, und nur, wenn sie in dieser Sitzung offen war: dafür wird kein neuer Weg gesucht.
- **Gekauft** wird nur auf Klick, nie gegen Marken oder Items, ab 1 Gold erst nach einer Frage. Knopf, Frage und Kauf rechnen mit demselben Plan (`N.Plan`); vor dem Kauf wird der
  Händler neu gelesen, und wird es teurer als gezeigt, kauft er nichts. Die Frage gilt nur bei ihrem Händler (Gegenprüfung: die Antwort beim nächsten hätte 270 Gold ausgegeben).
- **Unterwegs** (`N.Coming`): Gekauftes zählt sofort als vorhanden, auch über den nächsten Händler hinweg, bis es da ist, das Spiel den Kauf ablehnt oder 20 s nichts
  geschieht. Eine feste Wartezeit reichte nicht. Ein laufender Kauf hört auf mit dem Händler, dem Fenster, dem Schalter und dem Bedarf.
- **Herstellen zählt herunter** (`Pr.QueueMade`): sonst wollte der nächste Händler alles noch einmal verkaufen. Zuerst zählt es für einen angenommenen Auftrag
  (`prof.lists[...].made`, gespeichert), auch mit dem Material des Kunden. Eigene Aufträge zählen nur offen.
- **Packungen** einzeln und ohne Mengenangabe: der Client hat eine Menge schon als Stück und als Packungen gezählt.
- **Kein Datenaufbau** ohne Bedarf und nie im Kampf (D-28); Kisten und Handwerksaufträge werden an den Taschen erkannt.
**Durchgesetzt durch:** `tests/test_prof_needs.lua`, `tests/test_prof_route_keep.lua`.

## D-280 Auktionshaus: Preise ja, Kaufen nein
**Datum:** 2026-12-24 (Nutzer: "Passt, bau das", nach einem ersten Nein; F-369, `docs/specs/2026-12-24-auktionshaus.md`). Ändert den Beschluss vom 2026-11-06 zur
Berufsroute (keine Auktionshauspreise, kein Abfragen).
- **Gefragt** wird nur auf Klick, mit einer Suche für alle fehlenden Materialien (`SearchForItemKeys`); dazu hört Amisia mit, was der Spieler selbst sucht. Nie das ganze
  Auktionshaus (`ReplicateItems`): eine Anfrage je Account alle paar Minuten, die anderen Addons fehlen würde.
- **Gekauft, geboten und verkauft** wird nichts, auch nicht auf Klick: der Preis kann sich zwischen Suche und Kauf ändern, das bestätigt der Spieler im Fenster des Spiels. Das
  Fenster des Spiels wird nicht angefasst, die Treffer kommen über seine eigenen Ereignisse in seine Liste.
- **Preis des Tages** ist der zuletzt gesehene (so stimmt er mit der Suche des Spiels überein), gerechnet wird mit dem mittleren von fünf Tagen (von zweien
  mit dem höheren, gegen Lockangebote), nie älter als 14 und nie unter dem, was ein Händler zahlt.
- **Antwort:** der Client sagt nicht, zu welcher Suche ein Ergebnis gehört. Eine Antwort ohne fremde Items gilt; fehlt darin etwas, wartet Amisia 2 s auf eine bessere, bevor es
  "nicht im Angebot" merkt.
- **Zwischenprodukte gehören zum Plan** (`route.plan.pre`): sonst hätte ein neuer Preis den Weg geändert, ohne dass jemand "Neu rechnen" anklickt (Gegenprüfung).
- **Route:** Händlerpreis vor Auktionshaus vor Schätzung. Neue Preise ändern die Kosten sofort, den Weg erst mit "Neu rechnen" (D-277). Alter des ältesten Preises steht dabei.
- **Keine fremden Preise** (Netz, andere Addons, Gilde).
**Durchgesetzt durch:** `tests/test_ah_prices.lua`.

## D-281 Berufe als eigenes Modul "Amisia: Berufe", an ab Werk; ihre Namen und Ränge bleiben im Kern

**Datum:** 2026-12-25
**Entscheidung:** (F-370, Spec `docs/specs/2026-12-25-modul-berufe.md`; Nutzer im Sprachanruf: "Können wir bei Amisia Professions auch noch mal als extra Modul machen wie
die anderen. Dass es modular ist.") Ändert D-158 und seinen Satz vom 2026-11-20, dass die Berufe immer im Kern sein sollen. Der siebte Teil ist **Berufe** `Amisia_Professions/`.
- **Was hinzieht:** alles unter dem Reiter Berufe mit Daten und Texten: Rezepte, Route, Rezeptstand, Lehrer, Hersteller, Gildenaufträge, Abklingzeiten, gebundene Materialien,
  Händlergunst, Materialbedarf, Auktionspreise, Schriftrollen und die Fenster an Händler und Auktionshaus.
- **Was im Kern bleibt:** `Gear/ProfBase.lua` mit Namen, Symbolen, Fertigkeitslinien und eigenen Rängen. Mitgliederliste, Spieler-Tooltip, Charaktere, Quest-Bedingungen und
  Verzauberungen lesen sie auch ohne das Modul. Weil `ns.Prof` damit immer da ist, prüft ein Aufrufer die Funktion oder `ns.HasModule("professions")`, nie `ns.Prof` allein
  (`tools/modules.py` kennt den Besitzer jeder Funktion).
- **An ab Werk,** wie Charaktere (D-219) und anders als die übrigen: die Berufe waren bei jedem da. Mit `DefaultState: disabled` wäre der Reiter mit dem Update überall
  verschwunden, und der Gilde fehlten die Hersteller und Abklingzeiten all derer, die es nicht merken.
- **Ohne das Modul** sendet und empfängt der Client nichts vom Rezept-Austausch, von Aufträgen und Abklingzeiten; die Seite Charaktere sagt, dass die Abklingzeiten das Modul
  brauchen. `AmisiaDB.prof`, `crafters`, `orders` und `trainers` bleiben unverändert liegen.
- **Versionsruf:** Buchstabe `p`. Ein Ruf von vor 2.170.0 nennt ihn nicht, hatte die Berufe aber im Kern: die Seite Amisia-Versionen zählt sie dort als vorhanden.
- **Am PC:** nach dem Release einmal die Verknüpfung `Amisia_Professions` anlegen, dann WoW ganz neu starten.
**Durchgesetzt durch:** `tools/tests/test_module_deps.py`, `tests/test_without_professions.lua`, `tests/test_module_load.lua`, `tests/test_modules.lua`, `tests/test_version.lua`.

## D-282 Alles, was nur für die Website da war, ist aus dem Addon entfernt; Punkte, Loot-Prio und Twinks stehen auf eigenen Füßen

**Datum:** 2026-12-25
**Entscheidung:** (F-371; Nutzer im Sprachanruf: "Können wir alles, was mit der Webseite zu tun hat, entfernen.") Führt D-251 zu Ende, das am 2026-12-21 nur die Seite selbst entfernt
hatte ("Nur die Webseite").
- **Entfernt:** die Seite Export mit `/amisia export` und der Erinnerung nach dem Raid, der Text "Drops für die Website" (samt `build_scan.py --drops`), der Wunschlisten-Text, das
  Einfügen der Blöcke `#AMISIA-WL/ALTS/LC/PTS` und die Gildenwünsche (Ansicht Gilde, `/amisia wuensche`, "W" an Lootfenstern, "Begehrtestes Item" der Ruhmeshalle): ihre Liste kam nur
  von der Seite. Wer im Raid etwas wünscht, zeigt weiter "Wer braucht das?" (F-026) aus der eigenen Wunschliste jedes Raiders.
- **Bleibt, ohne Seite:** Loot-Prio (im Spiel bearbeitet und geteilt), DKP/EPGP (Einstellungen, Raids, Vergaben, Korrekturen) und die Twink-Liste. Diese setzt jetzt ein Offizier mit
  `/amisia twinks <Twink> = <Main>`. Gildennotizen und fremde Meldungen zählen weiter nicht für Punkte und Loot (D-135): sonst verschöbe eine Notiz Punkte.
- **Alte Raids:** bisher summierte die Seite sie. Was das Addon an ihrer Stelle tut, steht in D-283 (Punktebuch).
- **Nichts geht verloren** (Migration 14): ein eingefügter Punktestand wird zum Startstand, eine eingefügte Loot-Prio zu eigenen Einträgen, die Twink-Liste bleibt, auch in den geparkten Daten
  anderer Gilden. "Raids aufbewahren" wächst auf die Zahl der Raids, die Offiziere bisher über die Grenze hinaus behielten.
  Geparkte Daten einer Gilde verfallen wie bisher nach 180 Tagen (D-258).
- **"Raider sehen alle Stände"** (`points.pub`) ist eine Einstellung der Offiziere, das sagte vorher die Seite. Der Verfall (Decay) lag ganz auf der Seite und entfällt.
- **Unverändert:** softres.it, der Discord-Text, die Anwesenheits-CSV und der Aufstellungsblock `#AMISIA-RAID`, den Amisia selbst schreibt und liest.
**Durchgesetzt durch:** `tests/test_migrate_site.lua`, `tests/test_points.lua`, `tests/test_alts.lua`, `tools/tests/test_contracts.py::test_paste_in_blocks`.

## D-283 Ein Punktebuch für alle Offiziere statt eines Standes je Rechner

**Datum:** 2026-12-25
**Entscheidung:** (F-372, Spec `docs/specs/2026-12-25-punkte-abgleich.md`; Nutzer im Sprachanruf: "Können auch mehrere Offis die Punkte vergeben. Ohne Probleme" und auf den Hinweis,
dass Korrekturen nur ihr Urheber sieht: "Sollen aber alle kennen. Alle Offis.") Ohne die Website (D-282) führte nichts mehr die Stände der Offiziere zusammen.
- **Einträge statt Summen:** das Buch hält jede Korrektur und je Raid einen kurzen Eintrag je Aufnahme. Jeder Client rechnet daraus selbst. Summen ließen sich nicht zusammenführen, ohne
  etwas doppelt zu zählen; Einträge mit fester Kennung kann man beliebig oft und in jeder Reihenfolge austauschen. Ein Raid, der aus dem Archiv fällt, bleibt als Eintrag.
- **Ein Raid, mehrere Aufnahmen:** gleiche Nacht, gleiche Instanz, mindestens halb gleiche Spieler (wie D-260). Je Spieler zählt der Aufnehmende mit den meisten Punkten (mehrere Aufnahmen desselben sind
  Teile: die Punkte fürs Dabeisein einmal, jeder Boss), je Vergabe der
  zuletzt gesetzte Preis, über "Zählt für Punkte" das letzte Wort. Gelöschte Vergaben kosten nichts.
- **Neuanfang statt Löschen:** gelöschte Einträge kämen von den anderen zurück. "Punkte entfernen" setzt darum einen Zeitpunkt, vor dem nichts zählt. Die Einträge davor bleiben 30 Tage
  liegen, und `/amisia punkte zurück` nimmt den Zeitpunkt zurück, einmal, bei allen. Ein Raid, den ein anderer Offizier gerade aufnimmt, zählt ganz.
- **Einstellungen und Twinks gehören dazu:** mit verschiedenen Werten oder Twinks käme trotz gleicher Einträge ein anderer Stand heraus. Es gilt je
  Einstellung die letzte Änderung; der Chat sagt, von wem. Nur was jemand gesetzt hat, wird verschickt, nie ein Vorgabewert, und "Alle zurücksetzen" lässt sie in Ruhe. Beim Wechsel in eine
  andere Gilde gelten deren Werte und Twinks, nichts geht hinüber.
- **Sofort** (Nutzer am selben Tag: "schneller ... nicht erst nach 'ner halben Minute"): eine eigene Änderung geht nach 0,3 s selbst an jeden Offizier, der online ist und dessen Amisia
  das Buch kennt; im Test war sie nach einer Sekunde da. Die Prüfsummen holen nur noch, was verloren ging oder verpasst wurde.
- **Weg:** eine Prüfsumme an die Gilde (ohne Namen), alles andere nur per Flüstern an geprüfte Offiziere (`ns.TrustWait`). Verglichen wird je Woche, geschickt nur, was dem anderen fehlt:
  im Zufallstest ging ein ganzer Block vieler Raids mit einem verlorenen Teil jedes Mal ganz verloren.
- **Grenzen:** Offiziere mit einer Version vor 2.170.0 nehmen nicht teil. Wer nie zugleich mit einem anderen Offizier online ist, bekommt nichts. Ein Offizier kann Punkte fälschen, jede
  Korrektur nennt ihren Urheber.
- **Absturz:** kennen die anderen einen eigenen Raid weiter als die eigene Datei, bleibt ihr Eintrag der erste Teil der Aufnahme, und was hier danach kommt, wird der nächste (`points.cut`, `points.from` = bis
  wohin die anderen es wissen, im Eintrag `p` = der erste Teil): der Bonus einmal, jeder Boss. Das gilt auch, während der Raid noch läuft. Sonst ersetzte eine halbe Aufnahme bei allen die
  ganze (Gegenprüfung). Grenze: ist nach dem Absturz bis zum Ende des Raids kein anderer Offizier online, gilt die eigene kürzere Aufnahme. Von zwei Ständen eines Eintrags gilt der, der weiter reicht, dann der spätere; gelöscht
  bleibt gelöscht.
- **Welche Gilde:** Einstellungen und Twinks der Zeit davor gehen an die Gilden, die Punkte haben, nicht an die zuletzt gespielte. Die Twinks bleiben auch dort: +1 und die Statistik
  zählen nach ihnen, und die Liste galt bisher für alle Gilden. Ein Raid ohne Gildennamen zählt für die Gilde, von der
  mindestens die Hälfte seiner Spieler ist, sonst nirgends. Alte Raids bekommen beim Update die Gilde des höchsten Charakters, wie die übrigen Daten aus der Zeit vor F-355.
- **Tempo:** zusammengeführte Nächte und Stände werden gehalten, bis sich etwas ändert; im Test mit 60 doppelt aufgenommenen Raids fiel die Geschichte eines Spielers von 12 s auf 0,3 s.
- **Grenze:** wer seine gespeicherte Datei auf einen zweiten Account kopiert, hat dort dieselbe Kennung; Änderungen an demselben Raid können dann verschieden bleiben.
- **Zwei eingefügte Stände der alten Website:** der neuere gilt; was nur der andere Offizier noch nicht dorthin exportiert hatte, muss er noch einmal buchen.
**Durchgesetzt durch:** `tests/test_points_book.lua`, `tests/test_points_book_cases.lua` (die Fälle der Gegenprüfung), `tests/test_points.lua`, `tests/test_migrate_site.lua`.

## D-284 Berufe: ein Beruf und das, was die Gilde betrifft, stehen nie in derselben Reiterzeile; Aufträge helfen beim Leveln

**Datum:** 2026-12-25
**Entscheidung:** (F-373, F-374; Nutzer im Sprachanruf: "Das Berufe leveln und so verbessert, vereinfacht für die Guildmitglieder" und "fix alles, was noch buggy ist und versuche das
irgendwie optisch simpler, einfacher, verständlicher zu machen für alle".) Ändert D-78 (Leiste, Übersicht) und D-82 (Reiter).
- **Reiterzeile:** ein Beruf hat "Rezepte", "Leveln" (vorher "Route"), "Herstellliste", "Favoriten". Aufträge, Abklingzeiten, Händlergunst und Lager haben ihre eigene Zeile. Vorher standen
  sieben Reiter beider Arten nebeneinander, und drei davon noch einmal in der Leiste.
- **Leiste:** Übersicht, die eigenen Berufe, Aufträge bis Lager, dann die übrigen Berufe; vor jedem Block die goldene Linie.
- **Übersicht:** "Deine Berufe" breit und zuerst, je Kachel was jetzt lernbar ist und "Leveln", solange der Rang unter dem Höchstrang steht. Dann "Gilde und mehr" (vorher "Weiteres"), dann "Alle Berufe".
  Eine Kachel nennt von der Gilde nur noch Zahl und höchsten Rang, der Rest steht im Tooltip.
- **Worte statt Zahlenreihe:** die Rezeptkarte sagt "sicher bis 65, oft bis 75, selten bis 85" statt vier farbiger Zahlen. Ein Schritt der Route nennt die Zahl der Herstellungen, nicht die der Punkte
  (beides stand da und sah gleich aus); der Verkaufswert steht in der Hilfezeile und im Tooltip.
- **Aufträge und Skillpunkte:** die Farbe des Rezepts beim Rang des Charakters, der es kann, steht als Wort am Auftrag. Reihenfolge: was bei einem selbst liegt, dann sicher, oft, selten, dann das Alter.
- **Bestellen von der Herstellliste:** ein Auftrag je Rezept, wie D-164 ihn kennt, höchstens die freien Plätze; das Fenster zeigt vorher, was bestellt wird. Bestellt wird, was kein eigener Charakter
  dieser Gilde kann: Rezepte der Liste und fehlende Materialien, die man herstellen muss. Rohstoffe nicht: dafür bräuchte es eine neue Nachricht, und die Spec zu F-231 schließt sie aus.
- **Vergessene Aufträge** (F-375, ergänzt D-164): auf einen Schritt an einem Auftrag, den der Auftraggeber nicht mehr hat, antwortet er mit einem `OA` im Zustand `X`; sonst stand der Auftrag
  beim Hersteller bis zu 14 Tage als offen. Ist die Liste eines Auftraggebers voll, geht der am längsten nicht gehörte Auftrag statt des neuen.
- **Verlernte Berufe** (F-375): nennt das Berufsbuch andere Berufe, aber einen gespeicherten Hauptberuf nicht, oder liegt der Rang irgendeines Berufs mehr als 20 unter dem gespeicherten, vergisst Amisia dessen Rezepte
  (im Spielstand vom 2026-12-25 war beides da: Kräuterkunde verlernt, Kürschnerei neu begonnen).
  Ein leeres Buch sagt nichts (es ist nach dem Einloggen erst einen Moment später da).

**Durchgesetzt durch:** `tests/test_professions_page.lua`, `tests/test_guild_orders_help.lua`, `tests/test_guild_orders_page.lua`, `tests/test_prof_review_1225.lua`, `tests/test_prof_review_1225_route.lua`.

## D-285 Levelfenster: eine Sache zur Zeit, dieselbe Rechnung wie die Seite, das Berufsfenster bleibt unberührt

**Datum:** 2026-12-25
**Entscheidung:** (F-376, Spec `docs/specs/2026-12-25-levelfenster.md`; Nutzer: "baue 'n genauen Plan und durchdenke das genau mit allen eventlichen Möglichkeiten", dann "Passt, bauen".)
- **Eine Rechnung:** das Fenster hat keinen eigenen Weg. `Gear/LevelStep.lua` liest aus dem Weg von `ProfRoute.lua` nur, was jetzt dran ist; Seite und Fenster können sich nicht widersprechen.
- **Taschen entscheiden, nicht die Bank:** der Weg zählt die Bank mit, das Fenster sagt "Jetzt" nur für das, was in den Taschen liegt, und nennt den Rest "in der Bank".
- **"Zuerst" nur für geplante Zwischenprodukte.** Viele Materialien ließen sich auch herstellen (Leder aus Resten); sonst stünde in Lederverarbeitung fast immer "Zuerst".
- **Kein Eingriff ins Berufsfenster:** keine Hooks, keine Knöpfe darin, nur die rechte Kante samt Reitern wird gelesen. Der eine Knopf ruft `C_TradeSkillUI.OpenRecipe` nach einem Klick;
  hergestellt wird nie von Amisia (wie D-277).
- **Besuch statt Ereignis:** das Spiel schließt beim Berufswechsel kurz und zeigt die Übersicht im selben Fenster. Das X gilt darum, bis das Fenster des Spiels wirklich zu war.
- **Händler (ändert F-368):** ein Weg zählt dort nur, wenn die Seite oder das Levelfenster ihn zeigt (`R.Mark`), nicht schon, weil ein Berufsfenster offen war.
- **Ganze Herstellungen (ändert D-277):** der Weg rechnet mit Durchschnitten und rundet auf. Die paar Stücke mehr kommen jetzt auch aus dem eigenen Vorrat, die früheren Schritte zuerst;
  vorher blieb "1x Zwischenprodukt" stehen, egal wie viele man hatte (Gegenprüfung 2026-12-25: 426 statt 50 Herstellungen, hätte man dem Fenster gehorcht).
- **Kein Hin und Her:** wer aus dem Zwischenprodukt schon herstellt, bleibt dabei, solange die Taschen für ein weiteres Stück reichen, auch wenn ein Punkt ausbleibt.
**Durchgesetzt durch:** `tests/test_level_step.lua`, `tests/test_level_step_data.lua`, `tests/test_level_step_play.lua` (spielt nach, was das Fenster sagt), `tests/test_level_window.lua`, die Layoutregeln (vier Lagen).

## D-286 Günstigster Weg: gezielt fragen, mit der Menge rechnen, einkaufen nur auf einer gestarteten Tour

**Datum:** 2026-12-25
**Entscheidung:** (F-377, Spec `docs/specs/2026-12-25-guenstigster-weg.md`; Nutzer im Sprachanruf: "Man muss halt erst mal scannen, [...] und dann zusammenrechnen, welche Rezepte am besten sind", mit Pfeil,
richtiger Menge beim Händler und "5 bis 10% mehr"; dann "Passt, bauen" zu allen vier Vorschlägen.) Ändert D-277, D-279 und D-280 in den genannten Punkten.
- **Kein Scan des ganzen Auktionshauses** (bleibt wie D-280): was ein Beruf gebrauchen kann, sind 29 bis 165 Materialien und 11 bis 191 handelbare Rezepte, also ein bis vier Suchen.
- **Preis für die Menge:** für die Materialien des gewählten Wegs liest Amisia die Angebote und rechnet mit dem Durchschnitt der gebrauchten Stücke. Der gilt zwei Tage vor dem mittleren Tagespreis.
  Gelesen werden die Angebote für den neuen und den behaltenen Weg, bis kein neues Material mehr dazukommt (höchstens 60 Suchen); sonst vergliche die Ersparnis zwei Arten von Preisen.
  Fehlende Stücke zählen zum teuersten Angebot und werden genannt. Was niemand anbietet, zählt im Plan dreifach.
- **Rezepte aus dem Auktionshaus** plant der Weg ein, wenn er damit nach seinem eigenen Maß billiger wird. Ihr Preis zählt zwei Tage und nur, solange das Rezept zuletzt im Angebot war. Mit 138
  erfundenen Preislisten war der Weg nie schlechter und 58 Mal besser als ohne. Ein Rezept in der eigenen Tasche oder Bank wird immer eingeplant, es kostet nichts.
- **Der Plan ändert sich nicht von selbst** (D-277): Amisia rechnet daneben neu und nennt, was "Neu rechnen" spart oder welche Lücke es schließt. Ein eingeplantes Rezept bleibt eingeplant, auch wenn es ausverkauft oder in der Post ist.
  Auf der Tour gilt der Plan auch nach dem Lehrer weiter.
- **Reserve** 10 Prozent, nur in Schritten, in denen ein Punkt ausbleiben kann, dort mindestens eine Herstellung. Ohne sie reichte das Material in 70 bis 86 von 100 solchen Schritten, mit ihr in 96 bis 100.
  Eine feste Reserve auf alles kostete etwa doppelt so viel und brächte bei orangen Rezepten nichts.
- **Von selbst gekauft** (ändert D-279) wird nur beim Händler, nur auf einer Tour, die der Spieler gestartet hat, nur was sie dort nennt, einmal je Besuch, für Gold und ab 1 Gold nach Rückfrage.
  Herstellliste und Gildenaufträge kauft weiter nur sein Klick. Der Chat sagt, was gekauft wurde. Was beim Händler mehr kostet als gerechnet, kauft Amisia nicht, sondern sagt es.
  Mit "Tour beenden", dem Schalter oder einem Kampf hört auch ein laufender Einkauf auf.
- **Im Auktionshaus** kauft weiter der Spieler (D-280). Amisia hört die Käufe mit: Gekauftes zählt als unterwegs, bis es in den Taschen ist, höchstens drei Tage. Nur bei offenem Briefkasten oder Auktionshaus zählen neue Stücke als angekommene Post,
  sonst kaufte ein Händler dasselbe zweimal. Was ein Twink weniger hat als beim letzten Blick, gilt ebenso als verschickt.
- **Ein Abschnitt zur Zeit:** eingekauft wird bis zum nächsten Lehrer (einstellbar). Weiter voraus bindet Gold, und neue Preise können den Weg noch ändern.
- **Orte** der Auktionatoren, Bankiers und Briefkästen aus QuestieDB (GPL-3.0, D-157), `tools/service_places.json`; Auktionatoren nach dem Namen, denn drei andere tragen dasselbe Merkmal, Briefkästen nach ihrer Fraktion.
**Durchgesetzt durch:** `tools/tests/test_service_places.py`, `tests/test_prof_reserve.lua`, `tests/test_ah_way.lua`, `tests/test_ah_prices.lua`, `tests/test_prof_tour.lua` (die ganze Tour gespielt), die Layoutregeln.

## D-287 Das Fenster am Auktionshaus kommt nur, wenn man es einschaltet

**Datum:** 2026-12-25
**Entscheidung:** (F-369, F-377; Nutzer im Sprachanruf: die Fenster am Auktionshaus "sollen standardmäßig aus sein, dass man die aktiv anmachen muss. Damit es die Leute nicht nervt, die's nicht haben wollen".)
Ändert D-280. Neue Einstellung `prof.ahWindow` "Fenster am Auktionshaus", aus, auch für alle, die Amisia schon haben. Der Tipp am Haken "Auktionshaus" unter Leveln sagt, wo man es einschaltet.
Die Preise, die der Spieler beim Suchen selbst sieht, merkt sich Amisia weiter still (`prof.ahPrices`): das zeigt nichts und stört niemanden.
**Durchgesetzt durch:** `tests/test_ah_way.lua`, `tests/test_ah_prices.lua`.

## D-288 Umrechnungen vom Client, Talente zählen mit, jede Spezialisierung einzeln, der Taschenpfeil fragt Amisia

**Datum:** 2026-12-26
**Entscheidung:** (F-378; Nutzer im Sprachanruf: "die ganzen Level, Level 10, 20, 30, 40, 50 noch mal verbessern ... errechne da den besten Wert, was man da jeden Spec, jede Klasse an Gear in diesen Levelbereichen haben sollte", dazu Pfeil in den Taschen und Spezialisierung aus den Talenten.)

- **Krit je Beweglichkeit und Intelligenz** kommt je Klasse und Level aus der Clienttabelle `PlayerExpectedStat` (`tools/class_curve.json`). Die Messungen im Spiel (Schamane 18, Priester 23) treffen sie auf die vierte Stelle; sie prüfen seitdem nur noch.
- **Wertungen kosten auf jedem Level gleich viel** (Treffer und Zaubertreffer 10, Krit 14, Verteidigung 1 ...). Die alte Kurve (Level - 8) / 52 stammte aus TBC und zählte sie auf Level 20 gut viermal zu hoch. Belege: eine Zeile je Level mit denselben Werten in der Clienttabelle CombatRatings; Items ab Level 30 tragen genau 10 Treffer oder 14 Krit, wo Classic 1 % hatte.
- **15 Leben je Ausdauer** (die ersten 20 Punkte je 1), seit dem Serverstand vom 2026-12-01; **Willenskraft** 1,25 Mana je 5 Sek. bis 50 Punkte, 0,625 darüber, für jede Klasse mit Mana (eigene Messungen und die der Simulation).
- **Druiden schlagen in Gestalt mit dem Schaden der angelegten Waffe** zu, Forever kennt keine Angriffskraft für Gestalten; Rüstung als Bär 2,8-fach, ab 40 4,6-fach.
- **Talente:** `tools/talent_model.py` hält von Hand, was ein Rang ändert, jeder Eintrag mit dem Namen des Clients geprüft. Die Gewichte eines Levelbereichs rechnen mit den dort üblichen (Hauptbaum zuerst), der eigene Charakter mit seinen echten. Treffer aus üblichen Talenten zählt für den eigenen Charakter nicht, solange der Client die echten nicht nennt.
- **Level 60 misst die Simulation, darunter rechnet das Modell:** WoWSims rechnet fest auf Level 60. Der Anteil des Waffenschadens (`wd`) folgt ihr dort und läuft zu Level 10 hin auf voll.
- **Spezialisierungen:** `dps` bleibt bei Krieger, Jäger und Schurke der Schlüssel der ersten (Waffen, Treffsicherheit, Kampf), damit ältere Versionen, Nachrichten und gespeicherte Daten passen; `base` nennt, von wem eine neue Spezialisierung Effektwerte und BiS-Empfehlungen erbt. Einmalig (`bis.specs = 2`) fällt eine alte Wahl "dps" weg, Wahl je Slot, Verzauberungen und eigene Gewichte gehen an alle, die daraus wurden.
- **Benötigtes Level:** erst rechnen, wenn alle Quest-Level bekannt sind; ein Quest-Eintrag ohne Level zählt nicht; ein Item ganz ohne Level nimmt Itemlevel - 5, ab Itemlevel 55 die 60 (vorher standen rund 190 Items der 60er-Sets in den Listen ab Level 10).
- **Taschenpfeil:** das Taschenfenster fragt `VuloGear.Judge(link)`; die Antwort ist die des Tooltips (`ns.UpgradeOf(...).up`), entsteht in Scheiben und nie beim Zeichnen. Kein Addon nennt darin das andere.
- Andere Addons mit "alle Rechte vorbehalten" wurden nur angesehen: keine Zahlen, kein Code (D-03).

Ändert D-54 (Modell), D-150 (Raid rechnet mit denselben Umrechnungen), D-265 (Effektwerte je Charakter der Simulation statt des kleinsten).
**Durchgesetzt durch:** `tools/tests/test_talent_model.py`, `tools/tests/test_build_bis.py`, `tools/tests/test_build_gear.py`, `tools/tests/test_upgrade_model.py`, `tests/test_own_talents.lua`, `tests/test_bag_judge.lua`.

## D-289 Das Levelfenster stellt her: ein Klick, eine Reihe, und der nächste Klick darf irgendwo in die Spielwelt gehen

**Datum:** 2026-12-27
**Entscheidung:** (F-379; Nutzer im Sprachanruf zum Levelfenster: "wenn ich drauf drücke, dass er automatisch bis zum perfekten Punkt" skillt "und dann den nächsten vorschlägt und dann wieder selber skillt"; "Es gibt 'n Weg. Finde ihn.")
Ändert D-277 und D-285 ("hergestellt wird nie von Amisia"): der Knopf im Levelfenster ruft nach einem Klick `C_TradeSkillUI.CraftRecipe(rezept, anzahl)`. Ohne Klick stellt Amisia weiter nichts her.
- **Ganz ohne Klick geht es nicht:** das Spiel nimmt eine neue Reihe nur aus einem echten Klick. Aus einem Ereignis oder Timer meldet Forever ADDON_ACTION_BLOCKED (im Spiel gesehen von mehreren anderen Addons, 2026-10-01 und später).
- **Der Weg:** der Klick muss nicht auf dem Knopf landen. Hat der Spieler einmal auf Herstellen geklickt, macht nach jeder Reihe ein Linksklick in die Spielwelt (`WorldFrame`) mit dem nächsten Schritt weiter; das Fenster sagt es.
  Bewegen, ein abgebrochener Zauber, ein Kampf, ein Schritt ohne Herstellen und das Schließen beenden das. Abschaltbar: `prof.levelGo`, an, denn ohne den Klick auf den Knopf passiert nie etwas.
- **Bis zum Rang:** kann der Client eine Reihe beenden (`StopRecipeRepeat`, nicht in seiner Dokumentation, aber in 1.60.1 vorhanden), ist sie so lang, dass sie in 95 Prozent der Fälle reicht (`LS.SURE`), und endet beim Rang,
  höchstens ein Stück zu spät. Lehnt er das einmal ab, fragt Amisia bis zum nächsten Laden nicht wieder, und die Reihe ist nur so lang, dass das letzte Stück mit höchstens 10 Prozent zu viel ist (`LS.WASTE`).
  Orange Rezepte enden immer genau auf dem Rang, Zwischenprodukte entstehen in voller Zahl. Gezählt wird beim Klick.
- **Kein `OpenRecipe` vor dem Herstellen:** es kann das Berufsfenster schließen (Bericht eines anderen Addons aus dem Spiel), und ohne offenes Fenster entsteht nichts.
- **Während einer Reihe** zählt der Knopf herunter und nimmt keinen Klick an. Ob sie läuft, sagen `UnitCastingInfo` und `GetRemainingRecasts`, nicht nur ein Ereignis: bleibt eines aus, ist der Knopf nach einer Sekunde wieder frei.
- **Amboss, Feuer, Werkzeug:** was laut Client fehlt (`GetRecipeRequirements`), steht da, und der Knopf wartet, wie der des Spiels.
- **Verzauberungen** brauchen ein gewähltes Item: dort bleibt "Im Berufsfenster zeigen". Im Kampf stellt der Knopf nichts her.
**Durchgesetzt durch:** `tests/test_level_step.lua` (Anzahl), `tests/test_level_step_play.lua` (spielt nur mit Klicks), `tests/test_level_window.lua` (nichts ohne Klick, Klick in die Welt, Ende beim Rang, abgelehntes Ende, Amboss, Kampf).

## D-290 Berufsweg: was bis zum nächsten Lehrer reicht, reicht; Material von drüben zählt doppelt

**Datum:** 2026-12-27
**Entscheidung:** (F-380; Nutzer: "Ja," auf die Frage, ob der Weg vorhandenen Leinenstoff stärker bevorzugen soll. Anlass: Erste Hilfe riet auf Rang 40 zum Heiltrank, mit 80 Leinenstoff in der Tasche.)
Ergänzt D-277.
- **Eigener Vorrat** wurde an dem gemessen, was ein Rezept über alle Ränge verbrauchen könnte, auch weit hinter dem nächsten Lehrer. Jetzt gilt bis zum nächsten Lehrer nur der Bedarf bis dorthin (`near` in `R.Compute`), dahinter wie bisher.
  Im Beispiel kommen die Verbände ab rund 70 statt 130 Leinenstoff zuerst (bis Rang 75 braucht es etwa 90).
- **Ferne Händler:** gibt es ein Material nur bei Händlern des anderen Kontinents, zählt es bei der Wahl das Doppelte (`R.FAR`); die angezeigten Kosten bleiben die echten. Nennen die Daten sechs Händler (mehr stehen nie darin), oder ist der eigene Ort unbekannt, gilt es nicht.
- Ein bestehender Plan bleibt wie immer stehen (D-277): bis "Neu rechnen" oder dem nächsten Laden.
**Durchgesetzt durch:** `tests/test_prof_route_path.lua`.

## D-291 Der Scan-Bestand sammelt auch ein, was nur ein automatischer Branch hält

**Datum:** 2026-12-27
**Entscheidung:** (Nutzer: "Ja, untersuchen" zur roten Prüfung des Spielstands vom 2026-12-27.) Ergänzt D-34 und D-253.
- **Der Fehler:** Schritt E kopiert morgens den neuesten grünen Branch auf den PC. Das Addon kürzt seinen Spielstand nach dessen `ScanDone.lua`, der nächste Bau startete aber von `main`, ohne die Zeilen dieses Branchs. Was nur er hielt,
  stand danach nirgends mehr: 46 Einträge der Branches vom 2026-12-25 und 2026-12-26, darunter Fundorte aus Zul'Farrak. Nur fünf Branches bleiben, danach wäre es endgültig weg gewesen.
- **Jetzt** nimmt `build.py data` in `build_scan_archive.py --branches` aus allen `auto/*` dazu, was dem Bestand fehlt; Vorhandenes ändert es nie. Jeder Bau trägt so die früheren weiter, bis `main` sie hat.
- **Bossnamen an normalen Gegnern:** öffnet man nach einem Boss, den ein anderer geplündert hat, zuerst eine andere Leiche, bekam deren NPC den Namen des Bosses. Kennen die Dungeondaten den Boss als anderen NPC, bleibt der Name jetzt weg;
  falsche verschwinden beim Einloggen (`Collect/Drops.lua`) und beim Bau (`build_scan.drop_wrong_names`).
- **ForeverDB** verpackt seine Dateien seit dem 2026-12-27 als Text, den sie selbst laden. Der Leser kannte `rawget` nicht und ließ sie still weg: Beutechancen und Questgeber hätten gefehlt. Er liest sie jetzt in demselben leeren Raum wie vorher.
- **Der Test** `test_dungeon_notes.lua` hing an einem einzelnen Zufallsfund und prüft jetzt nur noch die Reihenfolge.
**Durchgesetzt durch:** `tools/tests/test_scan_archive.py`, `tools/tests/test_open_sources.py`, `tools/tests/test_open_drops.py`, `tests/test_drops.lua`.

## D-292 Rezepte aus dem Raid-Trash: LootReserve füllt auch die Berufsdaten

**Datum:** 2026-12-27
**Entscheidung:** (F-383; Nutzer mit einem Bild von "Waffe - Zauberkraft", "soll angeblich" beim Trash der Barrow Deeps droppen.) Ergänzt D-239 und D-278.
- `build_professions.py` liest die Rezeptlisten der Raids aus LootReserve (MIT), die der Ausrüstungsbau schon nutzt. Steht ein Rezept-Item sonst ohne Quelle oder nur als Weltdrop da, nennt es die Raids (`K<Raid>`);
  einen genannten Mob, Händler oder eine Quest ersetzt das nie. Auch was AllTheThings nur als Beute irgendwo im Raid führt, hieß bisher "Weltdrop".
- AllTheThings nennt für die Formel nur den Geschmolzenen Kern von Classic. Die Daten von Forever gehen vor; Rezepte, die nur dort stehen, bleiben ohne Quelle.
- Fehlt LootReserve, bricht der Bau ab wie bei den anderen offenen Quellen.
**Durchgesetzt durch:** `tools/tests/test_build_professions.py::test_the_recipes_of_the_raids_trash`, `tools/tests/test_build_professions.py::test_the_shipped_raid_recipes`, `tests/test_prof_status.lua`.

## D-293 Gildenaufträge werden weitergegeben, solange der Auftraggeber offline ist

**Datum:** 2026-12-27
**Entscheidung:** (F-382, Spec `docs/specs/2026-12-27-gildenauftraege-weitergabe.md`; Nutzer: "damit ich da auch so Benachrichtigungen bekomme und nicht erst, wenn er online kommt".) Ergänzt D-164.
- **Eine Quelle bleibt:** was der Auftraggeber selbst sagt, ersetzt jede weitergegebene Fassung, egal welche Revision sie trägt. Annehmen geht nur, wenn er online ist.
- **An die Gilde, nicht geflüstert:** so hören alle mit, und wer dieselbe Fassung noch sagen wollte, schweigt. Je Mitglied eine Runde in der Minute, nicht in fünf: sonst bekämen von mehreren, die sich kurz nacheinander einloggen, nur die Ersten Antwort.
- **Das Ende bleibt das Ende:** wer weiß, dass ein Auftrag zu ist, merkt es sich 14 Tage, nimmt ihn nicht wieder an und sagt es dem, der ihn noch verbreitet.
- **Keine Verlängerung:** jede Weitergabe nennt, wann der Auftraggeber zuletzt sprach; danach laufen die 14 Tage.
- **Eine erfundene Weitergabe** kostet niemanden etwas: "laut <Name>" steht dabei, es gibt keine Chatzeile je Auftrag, von einem Mitglied bleiben höchstens 20, und aus einer vollen Liste fallen sie zuerst.
- **Ist der Auftraggeber drei Minuten zurück**, fällt weg, was er nicht selbst bestätigt hat. Auch wer sich einloggt, sagt, was er noch von Offline-Spielern hat: so erfährt er, was inzwischen zu ist (Review 2026-12-27).
**Durchgesetzt durch:** `tests/test_guild_orders_relay.lua`, `tests/test_guild_orders.lua`.

## D-294 Offiziere dürfen Gildenaufträge anderer löschen

**Datum:** 2026-12-27
**Entscheidung:** (F-384, Spec `docs/specs/2026-12-27-gildenauftraege-loeschen.md`; Nutzer: "Passt".) Die eine Ausnahme von D-164: neben dem Auftraggeber beendet auch ein Offizier einen Auftrag.
- **Wer:** jeder Offiziersrang nach der Gildenliste des Empfängers, nie nach einem Feld der Nachricht. Immer mit Rückfrage, und der Auftraggeber liest den Namen.
- **Offline:** jeder Client merkt sich die Löschung 14 Tage und nimmt den Auftrag auch vom Auftraggeber nicht wieder an; meldet der ihn als offen, sagen es ihm die Offiziere, die davon wissen, geflüstert.
  Darum bleibt ein gelöschter Auftrag auch bei einem Auftraggeber mit alter Version für die anderen weg.
- **Kein Ändern, kein "alle löschen":** nur ein Auftrag je Klick, höchstens zehn in der Minute je Offizier; weitere warten bei ihm.
**Durchgesetzt durch:** `tests/test_guild_orders_delete.lua`, `tests/test_guild_orders_page.lua`.

## D-295 SR-Runde: nur die Änderung senden, nie den ganzen Raid einzeln beliefern

**Datum:** 2026-12-27
**Entscheidung:** (F-385; Nutzer: "dass es nicht so lange dauert", "für 40 Leute ausgelegt, dass alle das smooth reservieren können und wieder zurücknehmen können".) Ergänzt D-233.
- **Gemessen** mit 40 Clients im Testaufbau: vorher im Mittel 30 s bis zur Antwort, höchstens 45 s, und 39 von 40 hatten danach eine andere Liste; jetzt 3 s und 6 s, alle gleich.
- **Die Ursache:** das Spiel lässt ein Addon etwa eine Nachricht je Sekunde senden. Je Änderung ging die ganze Namensliste des Items hinaus, die Prüfsumme (`SS`) überholte die Einträge (`SI`), darum fragte jeder Raider nach dem ganzen Stand, und die Antworten an jeden einzeln verstopften den Sender.
- **Jetzt:** eine Reservierung sendet nur den neuen Namen (Marke `a`, die auch ältere Versionen verstehen), nur eine Rücknahme das ganze Item. Die erste Änderung geht sofort, die nächsten gesammelt alle 1,5 s und nie, solange ein `SI` wartet. `SS` steht immer hinter den Einträgen.
  Fragen drei oder mehr zugleich nach dem Stand, geht er einmal an die Gruppe.
- **Sofort sichtbar:** der Raider sieht seinen Klick gleich und kann weiterklicken; es gilt, was die Lootleitung bestätigt. Was sicher abgelehnt würde (voll, doppelt), sagt sein Client selbst.
- **Rollstart zuerst:** die Nachrichten der Runde gehen vor allem anderen, aber hinter dem Start und Ende eines Rolls und dem Pull-Timer (`first = 1` statt `true`): die leben nur wenige Sekunden (F-338).
- **Versteckte Runde:** statt jedem zu antworten sagt die Lootleitung der Gruppe, wessen Klicks bis zu welcher Nummer gelten (`SC`), ohne Items. Vorher liefen dort bei 40 Raidern alle Klicks in die 30 s, jetzt 3 s im Mittel.
- **Eine Liste in Teilen** ersetzt die alte erst, wenn sie vollständig ist; bis dahin lehnt der eigene Client nichts selbst ab. Ein Klick, der nie hinausging, geht zurück und sagt es.
- **Nicht gewählt:** mehrere Präfixe, um das Limit zu umgehen, wie es ein anderes Addon tut: ältere Amisia-Versionen hören nur die bekannten (D-19), und es geht ohne.
**Durchgesetzt durch:** `tests/test_softres_round_full.lua`, `tests/test_softres_round_busy.lua`, `tests/test_softres_round.lua`.

## D-296 Klassenfilter der SRs: was die Klasse trägt und braucht, nach festen Regeln

**Datum:** 2026-12-27
**Entscheidung:** (F-386, F-388; Nutzer: "wirklich richtig ordentlich und sauber. Gefiltert und sortiert.") "Tragbar" allein genügt nicht: Krieger und Paladine können fast alles tragen und sahen fast alles.
- **Rollen statt Gewichte:** Tankwerte nur für Krieger, Paladin und Druide; reine Heilung nur für Heiler; Schaden einer Schule nur für Klassen, die sie wirken; Zauberwerte nicht für Krieger, Schurke und Jäger, Nahkampfwerte nicht für Stoffträger; bloße Beweglichkeit nicht für Paladine.
  Feste Regeln statt der Gewichte des Planers, weil jeder nachsehen kann, warum etwas fehlt, und weil sie für jede Spezialisierung gelten.
- **Abgedunkelt, nicht weg** (Nutzer: "damit man trotzdem noch so einigermaßen sieht, die anderen Teile"): erst was für die Klasse ist, dann leichtere Rüstung (Deckkraft 0,7), dann der Rest (0,35). Alles bleibt reservierbar; eigene SRs sind nie abgedunkelt, unter der Maus steht jede Zeile hell da. Die Zahlen links zählen nur, was für die Klasse ist.
- **Ein Klick** auf das Klassensymbol schaltet die eigene Klasse an und aus; gemerkt wird nur "eigene Klasse" (`settings.srOwnClass`), damit es auf jedem Charakter stimmt.
- Items ohne bekannte Werte bleiben immer stehen: lieber eins zu viel als ein fehlendes.
- **Reihenfolge:** Set-Marken, Waffen, Schilde und Nebenhand, Rüstung von Kopf bis Fuß, Umhang, Hals, Ring, Schmuckstück, der Rest, leichtere Rüstung; dann Qualität und Name.
**Durchgesetzt durch:** `tests/test_softres_class_filter.lua`, `tests/test_softres_round_window.lua`.

## D-297 Welcher Boss ein Raid-Item fallen lässt: zwei Quellen, die sich einig sind, schlagen eine

**Datum:** 2026-12-28
**Entscheidung:** (F-390; Nutzer: "die neueste Version von Loot Reserve runterladen und checken, was für Loot da drin ist bei den Bossen, was bei uns fehlt ... Dann abgleichen und verbessern.") Ändert D-239.
- **Regel:** Nennt LootReserve für ein Item einen anderen Boss desselben Raids als unsere Quellen, gilt LootReserve, sobald WoWSims oder ein eigener Kill denselben Boss nennt. Allein überstimmt
  LootReserve niemanden, und ein dort als "unconfirmed" markiertes Item zählt nie. Ein Boss, an dem ein eigener Kill das Item gezeigt hat, behält es immer.
- **Questbelohnungen:** Was eine Quest gibt, die mit einem Bossitem beginnt (`QuestStarters` und `tokenMap`), bekommt diese Quest als Quelle, nur wo keine andere Quelle das Item nennt.
**Grund:** Drei Items aus Hyjal standen nach AllTheThings beim falschen Boss: "Phantom Commander Cloak" und "Basaltus' Seal" gehören zum Time-Lost Battalion (ein eigener Kill zeigt den Umhang
dort), "Dreamless Sky Epaulets" zu Nythus the Dreambound. Zwei unabhängige Quellen sagen es übereinstimmend.
**Durchgesetzt durch:** `tools/tests/test_open_raidloot.py`.

## D-298 Alte Kartenpunkte wandern nur mit Beweis, Himmelsgeborene sind die Völker 9 und 10

**Datum:** 2026-12-28
**Entscheidung:** (F-391; Nutzer: "Ja, korrigieren".)
- **Karten:** Forever hat die Karten von Mulgore, Sturmwind und den Östlichen Pestländern neu geschnitten; AllTheThings nennt manche Orte noch in Prozent der Classic-Karte. `questie_data.fix_old_maps` rechnet einen Punkt nur um,
  wenn QuestieDB dort keinen Standort des NPCs kennt, am umgerechneten Ort aber schon (je 1,5 Prozent der Karte). Steht der richtige Ort schon dabei, fällt der alte weg. Ohne Vergleich bleibt der Punkt, wie er ist.
  Das geschieht in `att_data.load` für den eigenen Download, also für alle Bauskripte gleich; die Testdaten bleiben unberührt.
  `Data/MapData.lua` nennt QuestieDB darum jetzt im Kopf und in `LICENSES/THIRD-PARTY.md`.
- **Völker:** Die Himmelsgeborenen haben im Client die IDs 95 (Allianz) und 96 (Horde). Als Bit einer Maske verlöre eine Lua-Zahl dabei die kleinen Bits, darum zählt Amisia sie als 9 und 10. AllTheThings nennt sie in seinen Listen ausdrücklich;
  bisher fiel eine solche Liste ganz weg. Alle alten Völker einer Seite gelten weiter als die ganze Fraktion, mit oder ohne Himmelsgeborene: lieber ein Volk zu viel als eins ausgesperrt.
**Folge:** Eine Quest, deren Liste die Himmelsgeborenen nicht nennt, gilt für sie als fremd.
**Durchgesetzt durch:** `tools/tests/test_questie_data.py::test_points_of_the_old_maps_move_to_the_forever_maps`, `tools/tests/test_att_data.py::test_race_lists_specializations_start_items_and_objects`, `tests/test_quest_opts.lua`.

## D-299 Boss-Zauber auch aus den Texten des Clients, wenn sie den Boss nennen; Bossmods bleiben draußen

**Datum:** 2026-12-28
**Entscheidung:** (F-392; Nutzer: "ich will nur die wichtigesn fähigkeiten von den bossen in barrow deeps", "mach die die fehlen noch".) Ergänzt D-256.
- **Neue Quelle:** `tools/boss_spells_hand.json` nimmt neben dem, was der Nutzer meldet, auch Zauber auf, die der Client selbst dem Boss zuordnet: Beschreibung oder Aura nennt ihn beim Namen, oder ein solcher Text verweist auf den Zauber. `src` nennt Build und Beleg.
- **Sonya Darkhallow:** Ihre Zauber sagen nur "The Warden". Dass sie das ist, folgt aus ihrer Beute ("Entschlossenheit der Wächterin", "Siegelring der Darkhallows").
- **Nicht:** BigWigs und LittleWigs, auch nicht deren Zaubernummern: BigWigs_Forever steht unter "All Rights Reserved". Die Module wurden am 2026-12-28 auf Wunsch des Nutzers angesehen; was nur dort steht (etwa Passion Nova, Infernal Slash, Shadow Strike), fehlt darum.
**Grund:** Für diese vier Bosse hat keine offene Quelle Daten (MyBossSuite: "Aucun log disponible").
**Folge:** 204 von 268 Bossen mit Zaubern, die Tiefengrabhügel 9 von 9. Neun Bosse der Forever-Dungeons ließen sich ebenso belegen; der Nutzer wollte vorerst nur die Tiefengrabhügel.
**Durchgesetzt durch:** `tools/tests/test_build_boss_spells.py` (test_the_hand_kept_spells_say_where_they_come_from, test_every_barrow_deeps_boss_has_spells).

## D-300 Modul "Auras": klein, ab Werk aus, das Spiel zeichnet die Auren selbst

**Datum:** 2026-12-28
**Entscheidung:** (F-393, Spec `docs/specs/2026-12-28-modul-auras.md`; Nutzer im Sprachanruf: "noch 'n Modul dazu machen, 'n eigenes", "nicht so groß. Man sollte halt Auren erstellen können und auf 'ne Position machen können", Name "Auras".)
- **Umfang:** Symbole und Balken für Stärkungszauber (ich, Begleiter, freundliches Ziel), Schwächungszauber auf einem feindlichen Ziel und Abklingzeiten aus dem Zauberbuch.
  Dazu viele Einstellungen fürs Aussehen (Nutzer: "richtig lightweight performancemäßig gut", "schon viele Einstellmöglichkeiten von Größe, Style, Schriftart. Schatten"): Schriftart, -größe, -farbe, Umriss, Schatten, Rahmen, Leuchten, Farben, Balkenart, Zuschnitt, Deckkraft, Ort der Zeit. Keine Gruppen, Animationen, eigener Code, Töne, kein Import und Export.
- **Ab Werk aus,** wie die anderen Zusatzmodule (D-158). Die Spracherkennung schrieb "das soll standardmäßig auch sein"; gelesen als "aus". Sagt der Nutzer "an", fällt nur `## DefaultState: disabled` weg.
- **Nichts Geheimes lesen:** Im Kampf sind Auren und Abklingzeiten geheim. Der Behälter des Spiels (`CustomAuraContainerTemplate`) sucht den Zauber nach seinen Nummern und füllt Symbol, Zeit, Stapel und Balken; das Zeitobjekt einer Abklingzeit
  geht ungelesen in die Anzeige, "bereit" ungelesen in die Deckkraft. "Fehlt" entsteht, weil der Behälter mit einer Aura breiter wird und das Symbol aus seinem Ausschnitt schiebt.
- **Wenig Last:** Auren derselben Einheit teilen sich einen Behälter, damit eine Änderung nur einmal durchgesehen wird. Kein OnUpdate; ein Ereignis wird nur abonniert, solange eine Aura es braucht, ohne Auren keines. Viele Abklingzeit-Ereignisse
  in einem Bild sind ein Blick; das Ende meldet die Uhr des Spiels, zur Sicherheit wird einmal je Sekunde nachgesehen. Rahmen und Leuchten entstehen erst für die Aura, die sie hat; das Pulsieren spielt das Spiel ab.
- **Grenzen des Spiels:** nach Zauber filtern darf ein Addon nur Hilfreiches bei Freunden und Schädliches bei Feinden. Darum gibt es keine Schwächungszauber auf einem selbst; die Seite sagt es.
- **Eigene Arbeit:** das große Auren-Addon, das der Nutzer als Vorbild nannte, wurde angesehen, aber kein Code und keine Daten daraus übernommen (GPL-2.0, passt nicht zu GPL-3.0; D-04). Grundlage sind Blizzards eigene Quellen und die Tabellen des Clients.
**Grund:** Ein kleines Werkzeug für das, was man täglich braucht; alles, was Werte im Kampf vergleichen müsste, ginge auf Forever ohnehin nicht.
**Folge:** Änderungen an einer laufenden Anzeige gelten erst nach dem Kampf, neue Anzeigen sofort. Bisher nur gegen einen nachgebauten Behälter geprüft, nicht im Spiel.
**Durchgesetzt durch:** `tests/test_auras.lua`, `tests/test_auras_page.lua`, `tests/test_without_auras.lua`, `tools/tests/test_build_auras.py`, `tools/tests/test_module_deps.py::test_only_the_professions_are_on_from_the_start`.

## D-301 Nur eine Gesamtprüfung gleichzeitig, der Datenlauf mit Speichergrenze

**Datum:** 2026-12-29
**Entscheidung:** (Nutzer: "Erst absichern".) `build.py check` hält eine Sperre für den ganzen Rechner (`~/.cache/amisia-check.lock`); eine zweite Prüfung, egal ob
aus einem Release, einer Sitzung oder dem Datenlauf, sagt, auf wen sie wartet, und beginnt danach. Das System löst die Sperre mit dem Ende des Prozesses, auch nach
einem Absturz. Der Dienst `amisia-auto-data` darf höchstens 12 GB Arbeitsspeicher und 4 GB Auslagerung nehmen und hat 90 statt 45 Minuten Zeit, weil er warten kann.
**Grund:** Am 2026-12-28 fror der N100 um 23:45 ein, nachdem 25 Sekunden auseinander ein Release und der Datenlauf ihre Prüfung begonnen hatten. Eine Prüfung allein
braucht rund 13 GB (gemessen 2026-12-29), der Rechner hat 16. Das Kernel-Protokoll wurde nicht gelesen; die Ursache ist aus Zeiten und Messung geschlossen.
**Folge:** Ein Release kann eine Prüfung lang warten (etwa 18 Minuten). Direkt gestartete `tests/run.py` und `tools/ui_layout.py` nehmen die Sperre nicht; wer sie neben
einer Prüfung startet, muss auf den Speicher achten. Unter Windows gibt es keine Sperre.
**Durchgesetzt durch:** `tools/tests/test_build_tool.py::test_a_second_check_waits_for_the_first`, `tools/tests/test_build_tool.py::test_the_check_runs_under_the_lock`.

## D-302 Addon-Tests in frischen Prozessen

**Datum:** 2026-12-29
**Entscheidung:** (Nutzer: "Ja, mach das".) `tests/run.py` führt je acht Testdateien in einem eigenen Prozess aus, zwei Prozesse nebeneinander (`--jobs N`, `--jobs 1` wie
früher in einem). Die Ergebnisse stehen in der Reihenfolge der Dateien; stirbt ein Prozess, gelten die Dateien, die er noch schuldete, als fehlgeschlagen.
**Grund:** Der Speicher einer Lua-Umgebung geht erst mit dem Ende des Prozesses ans System zurück; ein Lauf in einem Prozess wuchs auf mehrere GB (D-301). Gemessen auf dem N100:
beide Sprachen zusammen höchstens 3,6 GB, die ganze Prüfung höchstens 8,9 statt rund 13 GB und 949 statt 1069 Sekunden, bei denselben Ergebnissen aller 546 Dateien in beiden Sprachen.
**Folge:** Ein eigener Pool je Stück statt `max_tasks_per_child`: damit blieb der Pool stehen, sobald die ersten Prozesse verbraucht waren. Die Speichergrenze aus D-301 bleibt.
Den größten Anteil haben jetzt die Layoutregeln.
**Durchgesetzt durch:** `tools/tests/test_addon_runner.py::test_the_result_is_the_same_in_one_and_in_several_processes`,
`tools/tests/test_addon_runner.py::test_processes_are_replaced_until_every_file_ran`, `tools/tests/test_addon_runner.py::test_a_process_that_dies_is_a_failure`.

## D-303 Boss-Timer: eine Uhr ab Kampfbeginn, Zeiten vom Spieler, nie aus Bossmods

**Datum:** 2026-12-29
**Entscheidung:** (F-395, Spec `docs/specs/2026-12-29-boss-timer.md`; Nutzer: "dass man eine Anzeige kriegt oder einen Timer kriegt bei unseren amisia Auras, wann er die Attack macht. Für den Tank", "Position", "Sound auch noch".) Ergänzt D-300.
- **Uhr statt Erkennen:** Welchen Zauber ein Boss wirkt, ist im Kampf geheim, und die Boss-Zeitleiste des Spiels lädt nur auf Retail (`AllowLoadGameType: standard`). ENCOUNTER_START ist offen; ab da zählt Amisia mit den eigenen Sekunden.
- **Zeiten** trägt der Spieler ein. Vorgaben nur, wo der Nutzer sie nannte (Infernal Slash bei Umbrinoth, 20 s, 2026-12-29); aus Bossmods nichts, auch keine Zeiten (D-299).
- **Nach dem Boss richten:** D-305 (das erste, unveröffentlichte "Nach Boss richten" hörte nur auf `boss1` bis `boss4`, die es unter Forever wohl nicht gibt).
- **Rolle** aus der Gruppe; ohne eingetragene Rolle zählt jeder, lieber eine Anzeige zu viel.
- Töne nur aus dem Spiel, ab Werk keiner.
**Grund:** Mehr gibt der Client nicht her; ein Timer von Hand reicht für das, was in festem Abstand kommt.
**Folge:** Bei "etwa alle 20 Sekunden" wird die Uhr mit der Zeit ungenau; nach `/reload` im Kampf steht sie bis zum nächsten. Bisher nicht im Spiel geprüft. Infernal Slash steht durch die Nennung auch im Dungeon-Journal.
**Durchgesetzt durch:** `tests/test_auras_boss.lua`, `tests/test_auras_page.lua`.

## D-304 Auras ausgebaut: Gruppen, Laden, Texte zum Teilen; nichts, was Werte im Kampf vergleicht

**Datum:** 2026-12-29
**Entscheidung:** (F-396, Spec `docs/specs/2026-12-29-auras-ausbau.md`; Nutzer: "'n bisschen mehr Funktionen", "mit Übersicht und wie es gestaltet ist, auch 'n bisschen ähnlicher", "alles schön verschieben kann", "trotzdem irgendwie lightweight".) Ergänzt D-300 und D-303.
- **Nur Geladenes kostet:** Eine Aura, deren Ladebedingung nicht passt, hat keinen Rahmen und hört auf nichts. Rahmen werden wiederverwendet, ein neuer Platz zeichnet nichts neu.
- **Reihen** rücken nach Geladenem zusammen, nicht nach Sichtbarem: ob ein Zauber wirkt, ist im Kampf geheim.
- **Töne bei Auren und die Farbe der letzten Sekunden** macht das Spiel (`AddAuraSound`, Farbkurve). Es fragt beim Ton nicht, von wem der Zauber ist; je Aura die ersten 40 Ränge.
- **Kein eigener Code**, keine Bedingungen über geheime Werte.
- **Teilen** nur als Text, den man selbst kopiert, nur Daten; jedes Feld geht durch dieselbe Prüfung wie eine Eingabe. Texte anderer Addons liest Amisia nicht.
**Grund:** Viele Einstellungen, ohne dass jemand für die bezahlt, die er nicht nutzt.
**Folge:** Bisher nicht im Spiel geprüft.
**Durchgesetzt durch:** `tests/test_auras_more.lua`, `tests/test_auras_review.lua`, `tests/test_auras_page.lua`.

## D-305 Boss-Fähigkeiten: aus offenen Merkmalen geschlossen, Timer der Bossmods mitgelesen, der Zauber nur angezeigt

**Datum:** 2026-12-29
**Entscheidung:** (F-397, Spec `docs/specs/2026-12-29-boss-erkennen.md`; Nutzer: "Die Grenze kann es doch aber umgehen, oder?", "schauen, wie es funktioniert", dann "Ja" zu allen drei Teilen.) Ergänzt D-303, ändert D-299 nicht.
- **Lage:** Nummer, Name und Zeiten eines fremden Zaubers sind immer geheim (`SecretWhenUnitSpellCastRestricted`), auch für Bossmods. Offen sind: dass er läuft, seit wann, ob er kanalisiert ist, ob er ein Ziel hat (nicht wer), die laufende Nummer des Zauberbalkens. Sofortzauber sind unsichtbar. Einen geheimen Wert gegen eine Nummer zu halten, lässt der Client auch über Kurven nicht zu.
- **Erkennen** nur daran, und nur mit dem, was der Spieler einstellt. Keine fertigen Regeln je Boss: Die gibt es nur in Bossmods. Dafür zeigt die Seite nach dem Kampf, was der Boss gewirkt hat; die Namen stehen ungelesen in der Anzeige und nur im Speicher.
- **Bossmods** (BigWigs, DBM): Amisia liest mit, was sie über ihre Schnittstelle allen Addons melden, und legt nichts davon ab. Genannt werden sie nur in `Gear/BossMods.lua` und im Hinweis der Einstellung "Zeiten". Ab Werk "automatisch": Der erste, der einen passenden Timer meldet, ersetzt für diesen Kampf die eigene Uhr.
- **Wer der Boss ist:** im Raid Stufe -1, im Dungeon der höchste Elite-Gegner des Kampfs, gesehen über Ziel, Ziel des Ziels, Fokus und Namensplaketten. Kein Abfragen der Ziele aller Mitspieler im Takt: Das kostet im Raid ständig Zeit, und ein Tank hat den Boss im Ziel.
- **"Boss wirkt gerade"** reicht Name, Symbol und Zeit ungelesen an Text, Bild und Balken weiter.
**Grund:** Mehr gibt der Client nicht her; so arbeitet auch, wer mehr Aufwand treibt.
**Folge:** Zwei Bosse zugleich lassen sich nicht trennen. Eine Fähigkeit mit denselben Merkmalen wie eine andere wird verwechselt. Bisher nicht im Spiel geprüft.
**Durchgesetzt durch:** `tests/test_auras_cast.lua`, `tests/test_auras_boss.lua`, `tests/test_auras_review.lua`.

## D-306 Charaktere: Symbole wählen den Bereich, beim Ausloggen zählt die letzte Antwort

**Datum:** 2026-12-29
**Entscheidung:** (F-398 bis F-400, Spec `docs/specs/2026-12-29-charaktere-uebersichtlicher.md`; Nutzer: "Gold und Paket 1", "mit Icons so anzeigen", "nicht so voll", "übersichtlicher".) Ergänzt D-219.
- **Wenig auf einmal:** Die Übersicht zeigt je Bereich höchstens fünf Spalten, die Einzelansicht je Bereich nur ein Thema. Den Bereich wählen kleine Spielsymbole (`C.IconTabs`), der Name des gewählten steht daneben, die der anderen im Tooltip. Was selten gebraucht wird (Schnitt der Haltbarkeit, Orte eines Items), steht im Tooltip.
- **Ausloggen:** Der Client antwortet bei `PLAYER_LOGOUT` für einen Charakter, den es schon nicht mehr gibt: 0 Gold, die Stufe vom Einloggen, keine Erfahrung (Spielstand des Nutzers 2026-12-28: alle acht Charaktere mit 0 Gold). Gold, Stufe, Erfahrung und Ort liest Amisia dann nicht mehr, Gold dafür sofort bei jeder Änderung. Eine alte 0 gilt als unbekannt.
- **Post an eigene Charaktere** zählt ab der Bestätigung des Versands; nur sichere Hooks, nur lesen. Nicht für Charaktere anderer Accounts: deren Abgleich nähme sie wieder weg.
- **Rezept-Tooltip** nennt nur den Skill, nicht Ruf oder Spezialisierung; wessen Rezepte nie gelesen wurden, steht getrennt.
**Grund:** Der Nutzer fand die Seiten zu voll; ein Vergleich zeigte die drei Lücken.
**Folge:** Das Gold jedes Charakters fehlt ("-"), bis man ihn einmal gespielt hat. Neue Dateien: WoW einmal ganz neu starten. Bisher nicht im Spiel geprüft.
**Durchgesetzt durch:** `tests/test_chars.lua`, `tests/test_chars_page.lua`, `tests/test_char_mail.lua`, `tests/test_recipe_owners.lua`, `tests/test_char_items.lua`.

## D-307 Modul Charaktere: ab Werk aus

**Datum:** 2026-12-29
**Entscheidung:** (Nutzer am Telefon: das Modul soll "standardmäßig ausgeschaltet sein".) Ändert D-219: `Amisia_Characters` trägt wie die meisten Module `## DefaultState: disabled`; nur Berufe (D-281) bleibt an.
**Grund:** Wer keine Twinks spielt, braucht es nicht; Amisia soll klein anfangen.
**Folge:** Wer das Modul nie selbst an- oder ausgeschaltet hat, für den kann der Reiter mit dem Update verschwinden. `AmisiaDB.chars` bleibt; unter Einstellungen > Module ist es je Charakter wieder an. Es schreibt nur bei Charakteren mit, bei denen es an ist, darum am besten bei allen einschalten.
**Durchgesetzt durch:** `tools/tests/test_module_deps.py`.

## D-308 Charaktere: eigene Auktionen, Ruf und Währungen

**Datum:** 2026-12-29
**Entscheidung:** (F-401, F-402, Spec `docs/specs/2026-12-29-charaktere-auktionen-ruf.md`; Nutzer am Telefon: "Paket 2".) Ergänzt D-219 und D-306, ergänzt D-280.
- **Auktionen:** Amisia fragt im Auktionshaus von selbst nur nach den eigenen, einmal nach dem Öffnen und einmal 3 Sekunden nach dem letzten Einstellen oder Abbrechen, wenn der Client frei ist, keine Preissuche läuft und der Spieler nicht gerade seine Auktionen ansieht (jede Antwort verwirft dort seine Auswahl). Preise fragt es weiter nur auf Klick (D-280). Laufende zählen als Besitz am Ort "Auktionshaus", verkaufte und abgelaufene nicht. Kein Vermögenswert (D-219).
- **Ruf und Währungen** liest es, ohne die Fenster des Spielers zu verändern: Zugeklappte Überschriften bleiben zu, bekannte Fraktionen fragt es über ihre Nummer. Die Liste der Nummern steht im Code (Tabelle Faction des Clients), neue lernt es von jedem Charakter, der sie aufgeklappt hat.
- **Eine Seite** für beides, Symbole wählen; der Rang steht in Farbe da, die Zahlen im Tooltip (D-306: wenig auf einmal).
**Grund:** Beides sah man bisher nur mit dem jeweiligen Charakter.
**Folge:** Eine neue Fraktion oder Währung fehlt, solange ihre Überschrift bei jedem Charakter zugeklappt ist; die Seite sagt es. Bisher nicht im Spiel geprüft.
**Durchgesetzt durch:** `tests/test_char_auctions.lua`, `tests/test_char_rep.lua`, `tests/test_chars_page.lua`.

## D-309 Auras voll einstellbar: was der Client im Kampf selbst anzeigt, mehr nicht

**Datum:** 2026-12-29
**Entscheidung:** (F-405 bis F-407, Spec `docs/specs/2026-12-29-auras-voll.md`; Nutzer im Sprachanruf: "mehr Einstellmöglichkeiten, viel mehr, fast alles", "trotzdem noch relativ lightweight und optimiert", "guck, was am besten für uns ist", "so gut personalisieren wie nur möglich".) Ergänzt D-300, D-304, D-305.
- **Auswahl:** Ein großes Auren-Addon wurde Einstellung für Einstellung aufgenommen (nur was es kann, kein Code, keine Daten: seine Lizenz passt nicht). Gebaut ist, was im Kampf wirklich geht und wenig kostet. Draußen bleiben eigener Code, fremde Texte einlesen, Chatansagen, 3D-Modelle, Filmstreifen, Auren je Gruppenmitglied.
- **Geheime Werte** (Leben, Ressource, Punkte, Totems, Aufladungen) gehen ungelesen in Balken, Text und Deckkraft. "Nur unter 20 %" ist eine Stufenkurve, die der Client auswertet; einen Ton kann es dabei nicht geben, die Seite sagt es.
- **Aurenreihe** statt sortierender Gruppen: Der Client sucht, sortiert und ordnet selbst, auch im Kampf. Gruppen eigener Auren rücken weiter nur nach Geladenem zusammen.
- **Bedingungen in zwei Arten:** Zone, Stufe und gelernter Zauber laden (ohne sie kein Rahmen); beritten, Ziel, Haltung, Boss und Ähnliches zeigen und verbergen nur, weil sie im Kampf wechseln und jeder neue Rahmen im Kampf für immer bliebe.
- **Globale Abklingzeit:** Die übliche Zaubernummer dafür fehlt in den Tabellen von Forever; gelesen wird ein Zauber des Zauberbuchs, von dem der Client sagt, dass ihn gerade die globale aufhält.
- **Schriften, Balken und Töne** nur aus dem Spiel: Auch die Sammlung, mit der andere Addons ihre teilen, ist eine fremde Bibliothek, und die benutzt Amisia nicht.
- **Wenig Last:** Ereignisse nur für geladene Auren und deren Einheiten, kein OnUpdate außer für eine sichtbare Aura am Mauszeiger und die Wahl eines Rahmens; jeder Teil des Aussehens entsteht erst, wenn eine Aura ihn hat.
**Grund:** Der Nutzer will alles einstellen können, ohne ein schweres Addon zu laden.
**Folge:** Einiges folgt nur aus Blizzards Beschreibung und hat dort kein Beispiel (Leuchten ab X Stapeln, Zeitformate, Felder je Combopunkt); bisher nicht im Spiel geprüft.
**Durchgesetzt durch:** `tests/test_auras_full.lua`, `tests/test_auras_full_review.lua`, `tests/test_auras_fields.lua`.

## D-310 Eigene Wahl im Ausrüstungsplaner nur mit Alt-Klick oder über das Menü

**Datum:** 2026-12-29
**Entscheidung:** (F-408; Nutzer im Sprachanruf: "dass das nicht direkt als meine Wahl ausgewählt wird", "am besten noch mit STRG oder so was oder mit 'ner anderen Tastenkombination", "sonst, wenn ich auf irgend 'n Item klicke, dann ist direkt schon meine Auswahl, das will ich nicht".) Ändert D-55 (Nachtrag D-80) und D-77: Ein einfacher Klick auf eine Item-Zeile des Ausrüstungsplaners (Vorschläge, "Alle Plätze", Teile eines Sets, Suche, Item-Link oder ID) wählt nichts mehr.
- **Alt-Klick** macht das Item zur eigenen Wahl seines Platzes, ein zweiter hebt sie auf (`ns.BisSetPick` wie bisher, auch im Plan einer anderen Klasse).
- **Menü:** Der Rechtsklick hat als ersten Eintrag "Als deine Wahl nehmen", bei der eigenen Wahl "Wahl entfernen".
- **Nicht Strg:** Strg-Klick ist im ganzen Spiel die Anprobe und bleibt es hier, Umschalt-Klick der Link (`K.modifiedClick`).
- **Hinweis:** Der erste einfache Klick einer Sitzung schreibt eine Zeile in den Chat, der Tooltip der Zeile und die Fußzeile nennen den Alt-Klick.
- **Unverändert:** der Stern (Wunschliste), das rote X und "Übernehmen" bei "Deine Wahl", "Übernehmen" eines Sets, und die Verzauberungsliste, in der ein Klick das Ziel des Platzes wählt (F-364): dort gibt es nichts anderes anzuklicken.
**Grund:** Beim Durchsehen der Liste wurde ein Item mit jedem Klick zur Wahl, die dann die Ziele, das Modell und die Wertung änderte.
**Folge:** Wer die Wahl bisher mit einem Klick traf, muss umlernen; der Hinweis im Chat sagt es einmal je Sitzung.
**Durchgesetzt durch:** `tests/test_gear_planner.lua`, `tests/test_goals_picks.lua`, `tests/test_goals_catalog.lua`, `tests/test_planner_class.lua`, `tests/test_gear_nosource.lua`.

## D-312 Auktionshaus: auf der Einkaufstour kauft ein Klick je Material, zum genannten Preis

**Datum:** 2026-12-29
**Entscheidung:** (F-411; Nutzer mit einem Bild des Levelfensters am Halt "Auktionshaus": "Können wir hier noch einen Button hinmachen, dass er dann die Sachen im AH automatisch kauft, wenn es gescannt wurde? Damit er weiß, wie viel es kostet und was wir alles berechnet haben.") Ändert D-280 ("Gekauft wird nichts, auch nicht auf Klick") und den Satz "Im Auktionshaus kauft weiter der Spieler" in D-286.
- **Nur im Levelfenster:** mit dem Knopf am Halt "Auktionshaus" einer gestarteten Tour, und seit F-418 (Nutzer am 2026-12-29 mit einem Bild der Materialzeilen: "dass ich da drauf drücken kann mit Shift oder so und das dann direkt kaufen") mit Umschalt-Klick auf die Zeile eines Materials, mit Tour oder ohne: der erste Umschalt-Klick zeigt es in der Liste des Spiels und liest die Angebote, der zweite kauft die fehlende Menge zum genannten Preis. Für beide Wege gilt alles Folgende. Das Fenster "Fehlt dir noch" am Auktionshaus (D-287) kauft weiter nicht.
- **Erst die Preise:** der Knopf heißt "Preise holen", bis die Angebote der Materialien bei diesem Besuch gelesen sind. Der erste Klick fragt den ganzen Beruf ab (`A.FetchProf`), damit das Fenster sagen kann, ob ein anderer Weg mit den neuen Preisen billiger wäre; der Plan ändert sich nicht von selbst (D-277).
- **Ein Klick, ein Material:** der Client nimmt den Beginn eines Kaufs nur aus einem Klick (`StartCommoditiesPurchase`, `PlaceBid`). Danach nennt er den verbindlichen Preis. Liegt der höchstens 2 % über dem, was auf dem Knopf stand, bestätigt Amisia sofort (`ConfirmCommoditiesPurchase` braucht in Forever keinen Klick); sonst gibt es das Angebot zurück, sagt den neuen Preis und liest neu. So zahlt man, was der Knopf sagte, und D-280s Sorge (der Preis ändert sich zwischen Suche und Kauf) ist erledigt.
- **Was liegen bleibt:** eigene Auktionen; Angebote über dem Dreifachen dessen, was das mittlere Stück der Menge kostet (ein Lockangebot von 6 Stück zu 500 Gold soll kein Klick mitnehmen), auch nach einem Teilkauf; ein einzelnes Ding (Rezept), das mehr kostet, als der Weg gerechnet hat.
- **Zu wenig im Angebot** wird gesagt und gekauft, was da ist; den Rest überspringt der Spieler oder holt die Preise später neu.
- **Nichts doppelt:** während ein Kauf läuft, beginnt kein zweiter, und ein gekauftes Material steht erst wieder zur Wahl, wenn die Tour es gezählt hat. Gezählt wird wie bisher über die Ereignisse des Clients (D-286, "unterwegs").
- **Kein Bestätigungsfenster:** der Knopf nennt Menge, Material und Preis; das ist die Frage. Anders als beim Händler (D-279) kauft hier nichts von selbst.
**Grund:** Der Nutzer will die gerechnete Einkaufsliste nicht Material für Material von Hand abtippen. Sein eigenes Addon Vulscan kauft in Forever seit Wochen auf dieselbe Art (Klick, verbindlicher Preis, Bestätigung).
**Folge:** Bisher nur gegen den nachgebauten Client geprüft. Die Dokumentation des Clients nennt die Ereignisse `COMMODITY_PRICE_UPDATED`, `COMMODITY_PURCHASE_SUCCEEDED` und `COMMODITY_PURCHASED`; bleibt eines aus, sagt das Fenster nach 8 Sekunden "keine Antwort" und kauft nicht noch einmal, bevor neu gelesen ist.
**Durchgesetzt durch:** `tests/test_ah_buy.lua`, `tests/test_ah_way.lua` (das Fenster am Auktionshaus und der Preisabruf rufen keine Kauffunktion).

**Nachtrag 2026-12-30:** Das mittlere Stück, an dem "zu teuer" gemessen wird, ist das der fehlenden Menge oder, wenn weniger im Angebot ist, das des Angebots.
Vorher galt bei wenig Angebot das teuerste als Maß, und ein Lockangebot rutschte durch (`tests/test_audit_profroute_buy.lua`).

## D-313 Lehrer: wer welche Stufe beibringt, steht in den Daten; genannt wird nur, wer es kann

**Datum:** 2026-12-29
**Entscheidung:** (F-412; Nutzer mit einem Bild des Levelfensters, Alchimie 225, "Doctor Marsh, Undercity": "Das ist auch falsch, er kann das nicht. Den Sumpflande, der Meister, Alchemiemeister kann mir das nur beibringen. [...] informier dich mal ganz genau, was im Forever, welcher Lehrer was genau einem beibringen kann. Für alle Berufe.") Ersetzt die Regel "ab der dritten Stufe die Lehrer der Hauptstädte zuerst" und den Hinweis "die Lehrer in den Hauptstädten können am meisten": für die Stufe bis 300 stimmte er bei keinem der sechs Handwerksberufe.
- **Quelle:** die Forever-Daten von AllTheThings (MIT, schon Quelle, D-03/D-157). Jeder Lehrer nennt dort die Stufenliste, die er lehrt (`SymSelector.select("ALCHEMY_ARTISAN")`); die höchste Liste mit Rangzeile ist seine Stufe (`TT`). Kein neuer Abruf.
- **Eine Liste ohne Rangzeile zählt nicht:** die Köche nennen `COOKING_ARTISAN` wegen eines Rezepts und lehren doch nur bis 150.
- **Der Titel begrenzt** in den sechs Handwerksberufen: "Expert Alchemist" lehrt bis Geselle (150), "Artisan" bis Experte (225). Wo die Liste mehr sagt als der Titel, gilt der Titel; das trifft zwei Lehrer (Lawrence Schneider, Sylvanna Forestmoon), und die Daten der Classic-Server sagen dort dasselbe.
- **Gegenprobe:** für 226 Lehrer, die auch die Daten der Classic-Server kennen, stimmt die höchste Stufe bei 222 überein; zwei der vier Abweichungen behebt die Titelregel, bei Bena Winterhoof hat Classic eine Lücke, bei Katoom (Angeln) bleibt AllTheThings.
- **Genannt wird nur, wer die Stufe lehrt,** auch wenn ein anderer näher steht: lieber ein weiter Weg als ein vergeblicher. Ein Lehrer einer Stufe lehrt auch die Rezepte der Stufen darunter; so wählt auch "Beim Lehrer lernen" und die Einkaufstour.
- **Annora** (Verzauberkunst bis 300) steht in Uldaman und hat in den Daten keinen Ort: der Wegpunkt zeigt auf den Seiteneingang im Ödland.
- **Kochen, Erste Hilfe, Angeln:** die dritte Stufe lehrt ein Buch vom Händler, die vierte eine Quest (`TS`); der Schritt heißt dann "Buch kaufen" oder "Quest machen" und führt zu Händler oder Questgeber.
- **Ältere Daten ohne `TT`** verhalten sich wie bisher, und das Fenster sagt dann, dass die Daten es nicht wissen.
**Grund:** Ein Wegpunkt zu einem Lehrer, der die Stufe nicht anbietet, kostet den Spieler den ganzen Weg.
**Folge:** Keine Stufe ist bisher im Spiel gelesen: der Leser der Lehrer (F-155) merkt sich nur Rezepte, keine Rangstufen. Was Forever anders macht als die Liste, fällt erst im Spiel auf; die Prüfung in F-412 bittet darum, es zu melden. Die Rezepte je Lehrer folgen aus seiner Stufe, sie sind nicht einzeln belegt.
**Durchgesetzt durch:** `tests/test_trainer_tiers.lua`, `tools/tests/test_build_professions.py`.

## D-314 Eigene Notiz in ihrem eigenen Fenster, Notizfenster zeigen nur ihren Text

**Datum:** 2026-12-29
**Entscheidung:** (F-413; Nutzer mit einem Bild der Seite und des Fensters: "Können wir hier die eigene Notiz als eigenes Fenster machen und das auch komplett den Rahmen also durchsichtig machen, nur den Text auch bei beiden Fenstern hinstellen.") Ändert D-126 und D-138: Die eigene Notiz, im Dungeon die Notiz zu ihm, steht nicht mehr unter der Raid- oder Gruppen-Notiz, sondern im Fenster "Eigene Notiz" mit eigener Stelle, Größe und eigenem Schloss (`settings.ownNoteWindow`).
- **Nur der Text** (`raidnote.bare`, an): kein Rahmen, kein Grund, kein Titel, keine Absenderzeile; die Schrift bekommt dafür einen Umriss. Mit der Maus darüber erscheint das ganze Fenster an derselben Stelle, der Text verrutscht nicht. Gesperrt bringt die Maus nur Schloss und Schließen.
- **Öffnen:** Öffnet sich das Fenster einer neuen Notiz von selbst, kommt das eigene mit, wenn es einen Text hat; wer es schließt, behält es zu, solange das andere offen ist. Beim Betreten eines Dungeons öffnet sich jedes der beiden, das etwas zu diesem Dungeon zeigt.
**Grund:** Im Kampf soll die Notiz wie ein Teil des Bildschirms stehen, nicht wie ein Fenster.
**Folge:** Ein nicht gesperrtes Fenster fängt Klicks auch dort ab, wo man nur Text sieht; das Schloss hebt das auf.
**Durchgesetzt durch:** `tests/test_raidnote.lua`, `tests/test_dungeon_notes.lua`.

## D-315 Jeder Raider mit Amisia liefert seinen Raid; die Aufnahme eines Offiziers geht vor

**Datum:** 2026-12-29
**Entscheidung:** (F-416; Nutzer mit einem Bild der Seite Vergaben: "Hier fehlt RAID 2 von gestern", dann: "Nicht nur Offis sollen einen Raid aufzeichnen, auch Raider. Jeder, der das Addon hat.") Ändert D-260: Dort schickten nur Offiziere.
- **Raider liefern:** Aufgezeichnet hat jeder Client schon immer. Nun bietet auch ein Mitglied ohne Offiziersrang seine drei neuesten Raids der letzten 10 Tage an (`HM`): 6 bis 10 Minuten nach dem Raid und auf die Frage eines Offiziers. In die Gilde gehen weder Namen noch Items, nur Tag, Instanz, Zahl der Vergaben und ein Fingerabdruck der Teilnehmer. Die Vergaben gehen per Flüstern an den Offizier, der sie holt.
- **Offizier geht vor:** Geholt wird eine solche Aufnahme nur für eine Gruppe, die kein Offizier aufgenommen hat, und dort die vollste. Kommt später eine von einem Offizier, zählt nur noch diese. Vertrauen in Angaben eines Raiders gibt es weiter nicht (D-18): Die Seite nennt ihn, und wie jede Kopie zählt sie nicht für Plus-Eins und Punkte.
- **Sehen** können fremde Raids weiter nur Offiziere.
- **Nichts verpassen:** Die Frage nach dem Login kommt alle 30 Minuten wieder, bis ein Offizier antwortet, auch nach einem `/reload`. Und wer eine Antwort bekommt, bietet dem Antwortenden an, was in dessen Liste fehlt.
**Grund:** Im Spielstand vom 2026-12-29 lag vom 28.12. nur die eigene Gruppe, von acht Offizieren aufgenommen. Die Ankündigung der anderen Gruppe geht nur einmal hinaus; danach fragte der Client genau einmal, 45 bis 105 Sekunden nach dem Login, und nach einem `/reload` innerhalb von 30 Minuten gar nicht. Wer den Raid hatte und später kam, bot ihn nicht an.
**Folge:** Ältere Versionen verstehen `HM` nicht und verwerfen es still. Gemessen mit 38 nachgebauten Clients: Nach dem ersten Austausch wird es still. War ein Offizier nur einen Teil des Raids dabei, fehlt der Rest, auch wenn ein Raider ihn hat.
**Durchgesetzt durch:** `tests/test_guild_raids_late.lua`, `tests/test_guild_raids_raiders.lua`.

## D-316 Loot-Tabelle: Charaktere gegen Plätze, aus den Vergaben aller Gruppen

**Datum:** 2026-12-29
**Entscheidung:** (F-417; Nutzer mit einem Bild der Seite Beute: "irgendwie 'n neuen Tab", "mit Raster", "in welchem Slot wie viele Items und was für Items", "mit Item-Level", "ungefähr so wie auf der Webseite") Eine eigene Seite im Reiter Raid nach dem Vorbild "Slot Coverage" der früheren Webseite (D-251).
- **Quelle sind die Vergaben**, nicht die Seite Beute: Diese hält nur die letzten 200 geplünderten Items des eigenen Clients, und wer plündert, behält nicht immer.
- **Je Charakter eine Zeile**, Twinks nicht zusammengefasst; auch wer dabei war und nichts bekam, steht da. Ringe und Schmuck haben je eine Spalte, die Zahl sagt, wie viele es sind.
- **Set-Marken** stehen beim Platz und mit der Itemstufe des Teils, das der Gewinner dafür bekommt. Rezepte und Questgegenstände stehen unter "Sonstiges" und zählen nicht im Schnitt.
- **Nur Offiziere** haben die Seite, den Link auf der Seite Beute und den Befehl (Nutzer am 2026-12-29 vor dem Release: "Diese Loot-Tabelle sehen aber nur Offiziere."). Zuerst gebaut war: Offiziere sehen alle, ein Raider seine Charaktere; so rechnet die Liste weiter, falls sie je einem Raider gezeigt wird.
- **Nur Forever:** Platz und Itemstufe vieler Items stehen nur in den Item-Daten, die TBC und Era nicht laden.
**Grund:** Wer bei welchem Platz schon versorgt ist, war nirgends auf einen Blick zu sehen.
**Folge:** Gibt ein Gewinner sein Item ohne Änderung der Vergabe weiter, steht es bei ihm.
**Durchgesetzt durch:** `tests/test_loot_grid.lua`.

## D-317 Raids anderer Gruppen zählen in der Statistik; ein Abend ist ein Raid für die Teilnahme; Raider füllen, was kein Offizier aufnahm

**Datum:** 2026-12-29
**Entscheidung:** (F-419; Nutzer: "jeder, der das Add-on hat und der Gilde ist, zeichnet die Vergabe mit auf", "dass auch nichts doppelt ist", "als Raid 1, Raid 2 benannt. Oder Raid 3", "in den Statistics alles so perfekt einsortiert", auf die Frage, ob fremde Raids in der Statistik zählen sollen: "Ja, bauen") Ändert D-260 ("sie zählen nirgends") und D-315 ("geholt nur für eine Gruppe, die kein Offizier aufgenommen hat").
- **Statistik zählt mit:** `ns.StatsBuild` nimmt neben den eigenen Raids die Kopien (`GuildRaids.Raids`) und was andere von einem eigenen Raid mehr haben (`GuildRaids.More`). Plus-Eins, Punkte, Übergabe und Export zählen sie weiter nicht: Die entscheiden über Loot, und geprüft sind die Angaben nicht.
- **Ein Abend, ein Raid:** Für Teilnahme, Serie und "Items pro Raid" ist ein Abend in einer Instanz ein Raid, egal in welcher Gruppe ein Spieler war. Sonst hätte jeder die Hälfte der Raids "verpasst". Die Seite nennt beide Zahlen ("3 Abende, 6 Raids").
- **Name:** Mehrere Raids eines Abends heißen "Raid 1", "Raid 2", "Raid 3", nach dem Beginn (vorher "Gruppe").
- **Bosskills** reisen mit der Aufnahme (`k`, Name und Zeit). Sie stehen nicht in der Prüfsumme, damit alte und neue Versionen dieselbe rechnen; eine ältere Version reicht sie nicht weiter.
- **Raider füllen Lücken:** Hat ein Offizier die Gruppe aufgenommen, gilt in seiner Zeit (Beginn bis Ende seiner Aufnahme, je eine Minute Rand) nur sein Wort, auch für Gelöschtes. Aus der Aufnahme eines Raiders kommen nur Vergaben und Kills außerhalb dieser Zeit dazu; die Seite Vergaben nennt den Raider. Geholt wird eine Aufnahme eines Raiders nun auch, wenn sie mehr Vergaben hat als die der Offiziere (Gelöschtes mitgezählt).
**Grund:** Mit zwei Zehnergruppen zeigte die Statistik eines Offiziers nur die eigene Gruppe. Und ging der Offizier einer Gruppe früher, fehlte der Rest des Raids, obwohl ein Raider ihn hatte.
**Folge:** Ein Offizier oder Raider könnte erfundene Vergaben in die Statistik bringen; sie stehen mit seinem Namen da und entscheiden über kein Item. Offiziere und Raider sehen verschiedene Zahlen: Ein Raider hat nur die eigenen Raids. Zwei Durchgänge derselben Gruppe am selben Abend in derselben Instanz zählen als ein Abend. Je Gruppe und Abend holt ein Offizier bis zu eine Aufnahme eines Raiders mehr als bisher.
**Durchgesetzt durch:** `tests/test_guild_raids_stats.lua`, `tests/test_guild_raids_raiders.lua`, `tests/test_stats.lua`.

## D-318 Auktionshaus: die Menge stellt der Spieler ein; das Levelfenster kommt dort auch ohne Tour, wenn man es einschaltet

**Datum:** 2026-12-29
**Entscheidung:** (F-420; Nutzer mit einem Bild des Levelfensters am Halt "Auktionshaus": "Können wir auch einstellen, dass wir weniger kaufen und können wir das Fenster auch anzeigen, wenn wir nur das AHA öffnen, ohne das Berufsfenster?") Ergänzt D-312.
- **Menge:** ein Feld über dem Knopf, von 1 bis zu dem, was fehlt und im Angebot ist. Was getippt ist, gilt sofort; der Knopf nennt Menge und Preis, bevor man klickt, und kauft nur, was er nannte. Die Menge gilt für den nächsten Kauf dieses Materials, nicht für den Weg.
- **Der Rest** bleibt auf der Liste und wird erst nach allen anderen Materialien wieder angeboten: wer weniger nimmt, will das nächste Material kaufen und nicht gleich noch einmal dasselbe.
- **Was zu teuer ist,** misst sich weiter an der ganzen fehlenden Menge, nicht an der eingestellten: sonst machte ein einzelnes billiges Lockangebot alle anderen "zu teuer".
- **Ohne Tour:** neue Einstellung `prof.ahLevel` "Levelfenster auch am Auktionshaus", aus (Fenster, die von selbst aufgehen, schaltet man ein, D-287). Das Fenster zeigt denselben Halt, den eine Tour hätte (`TR.Work`), für den zuletzt gezeigten Beruf unter dem Höchstrang, dem dort etwas fehlt; der Pfeil bleibt, wo er ist, gespeichert wird nichts. Eine laufende Tour und das offene Berufsfenster gehen vor.
**Grund:** Wer nur einen Teil kaufen wollte, musste es von Hand tun, und wer nur am Auktionshaus stand, sah nichts von seiner Einkaufsliste.
**Folge:** Gekauft wird jetzt auch ohne gestartete Tour mit dem Knopf, weiter nur auf Klick (ändert "einer gestarteten Tour" in D-312). Bisher nur gegen den nachgebauten Client geprüft.
**Durchgesetzt durch:** `tests/test_ah_amount.lua`, `tests/test_ah_buy.lua`.

## D-319 Teilnahme zählt je Raid-ID, nicht je Abend; ein Raid der Gilde braucht 5 Gildenmitglieder

**Datum:** 2026-12-30
**Entscheidung:** (F-421; Nutzer mit einem Bild der Statistik, in dem er bei 90 % (9/10) stand: "Ich war bei 100% von allen Raids dabei", "bei allen Raidern, dass es alles genau stimmt"; zu den Aufnahmen der Raider: "nur übermittelt, wenn mindestens 5 Guild-Mitglieder oder so da mit drin sind. Nicht, dass irgendwie ein Raider random gegangen ist und das dann auch aufgezeichnet wird") Ändert D-317 ("ein Abend ist ein Raid für die Teilnahme") und D-315.
- **Eine ID, ein Raid:** Alle Gruppen und Abende einer Instanz zwischen zwei wöchentlichen Resets zählen für Teilnahme, Serie und "Items pro Raid" als ein Raid. Wer in einer Gruppe war, ist in der ID und kann beim zweiten Abend der anderen gar nicht mit.
- **Kürzere IDs:** Tötet dieselbe Gruppe in der Woche einen Boss noch einmal, beginnt ein neuer Raid. Das gilt nur für aufgezeichnete Kills, nicht für aus Vergaben erschlossene. Nennt der Client keinen Reset, zählt wie bisher der Abend.
- **5 aus der Gilde:** Ein Raid wird nur angeboten, angenommen, gezeigt und gezählt, wenn mindestens 5 seiner Spieler im Gildenroster stehen. Das gilt für Raider und Offiziere, und auch beim Empfänger, weil ältere Versionen alles schicken. Ein Ja bleibt gemerkt (`ours`), damit ein Raid nicht verschwindet, wenn Spieler die Gilde verlassen. Die eigene Aufnahme eines Zufallsraids bleibt auf der Seite Vergaben, zählt aber nicht in Statistik und Loot-Tabelle.
- **Bosse ohne Kills:** Aufnahmen aus Versionen vor F-419 nennen keine Kills. Für sie zählt jeder Boss, von dem eine Vergabe stammt.
**Grund:** Eine Gruppe beendete ihren Raid vom 21.12. am 22.12.; seit D-317 fehlte dieser Abend allen anderen. Und ein Raider reichte jeden Raid ein, auch ohne die Gilde: geprüft wurde nur seine eigene Gilde.
**Folge:** Wer nur an einem von zwei Abenden einer ID da war, steht auf "da". Zwei verschiedene Gruppen, die in derselben Woche zwei verschiedene kurze IDs machen, zählen als ein Raid. Ein Boss ohne eine einzige Vergabe fehlt bei alten fremden Aufnahmen.
**Durchgesetzt durch:** `tests/test_stats_lockouts.lua`, `tests/test_guild_raids_random.lua`.

## D-320 Beste Upgrades im SR-Fenster: Gewichte und BiS-Listen von WoWSims, gerechnet gegen alles, was man besitzt

**Datum:** 2026-12-30
**Entscheidung:** (F-422; Nutzer: "dass es berechnet wird, welche 2 Items am besten, die sollen ganz nach oben mir angezeigt werden, auch als Filter neben Klasse", "nach dem Spec und den Items, die man im Inventar und angelegt hat ... nach den Listen von Wow-Sims für jeden jeweiligen Spec") Ergänzt D-233 und D-296.
- **Punkte je Wert:** die Vorlage der Simulation für die Spezialisierung (`SIM`; Raid-Ausrüstung vor Pre-BiS, mit angelegter Zweihandwaffe deren eigene Vorlage), auch wenn im Planer eine andere Wertung gewählt ist. Magier, Hexenmeister und einige Heiler haben dort keine Vorlage: für sie gelten Amisias Gewichte für Raids, die BiS-Listen aber trotzdem.
- **Liste und Gewinn:** Im selben Platz geht ein Item der BiS-Sets (`SETS`, ohne Pre-BiS) vor, und wer es hat, bekommt für den Platz nichts anderes vorgeschlagen. Zwischen den Plätzen entscheidet der Gewinn, sonst stünde ein BiS-Gürtel mit 3 Punkten vor einer Waffe mit 60.
- **Ganze Ausrüstung statt Slot:** Verglichen wird mit dem Besten aus Angelegtem, Taschen und Bank, mit Ringpaaren, Zweihand gegen beide Hände, Setboni und der Treffergrenze eines Raidbosses.
- **Das zweite Item:** Ein reserviertes Item droppt nur manchmal. Ein zweites für denselben Platz zählt darum noch zu drei Vierteln (`DROPS` = 0,25, eine runde Schätzung), nicht voll und nicht gar nicht.
- **Nur ein Vorschlag:** Amisia reserviert nichts von selbst und sendet nichts davon. Hard-Reserves und Rezepte fehlen in der Liste.
**Grund:** Die Punkte sind über alle Plätze vergleichbar; die Prozente des Planers sind es bei eigenen Gewichten nicht, sie messen nur den einen Platz.
**Folge:** Die Zahlen können von denen im Tooltip abweichen, wenn dort eine andere Wertung gewählt ist. Effekte ohne gemessenen Wert zählen nicht; steht ein solches Item in der BiS-Liste, kommt es am Ende mit "Wert unbekannt".
**Durchgesetzt durch:** `tests/test_sr_best.lua`.

## D-321 Neue Kopie eines Dungeons: ein Boss stirbt ein zweites Mal; die zoneUID zählt nicht mehr; Bestzeit nur mit mehr als dem letzten Boss

**Datum:** 2026-12-30
**Entscheidung:** (Prüfung des ganzen Addons) Ersetzt die Prüfung aus D-182 (F-254) und ergänzt D-96 und D-243:
- **Kopie:** Amisia liest die zoneUID der Kreaturen nicht mehr. Ein neuer Lauf beginnt, wenn ein Boss, der im Lauf schon tot ist, bei einem späteren Betreten noch einmal stirbt (`R.Kill`, `R.entry`; `R.copies` zählt sie). `ENCOUNTER_END` und `BOSS_KILL` desselben Kills sind einer, ein von Hand markierter Boss darf noch sterben. Die Uhr des neuen Laufs zählt ab dem ersten Kampf dieses Betretens. `run.zuid` fällt beim Laden weg, die Zeile im Selbsttest auch.
- **Bestzeit:** Ein beendeter Lauf zählt für Bestzeit und Strecken nur, wenn außer dem letzten Boss noch einer eine Zeit hat; ausgenommen Instanzen mit nur einem Boss und Düsterbruch Nord (Tribut-Lauf, D-243). Sonst steht er als "nicht beendet" im Verlauf. Beim Laden verlieren alte Läufe dieser Art ihre Bestzeit; Bestzeit und Strecken entstehen neu aus den übrigen beendeten Läufen. Instanzen ohne solche Läufe bleiben, wie sie sind.
- **Letzter Boss:** Untere Schwarzfelsspitze endet mit Overlord Wyrmthalak, die Obere mit General Drakkisath, Stratholme mit Baron Rivendare. Mor Grayhoof, Lord Valthalak, Jarien und Sothos und Isalien (Düsterbruch Ost) werden beschworen und sind Bonus-Bosse (D-250): Sie zählen nicht in "n/m".
- **Beute des letzten Bosses:** Gold, Beutewert, Ruf, XP und Rare zählen bis 5 Minuten nach ihm in den beendeten Lauf, solange die Figur in der Instanz bleibt.
**Grund:** D-182 ließ offen, ob die zoneUID je Kopie gleich bleibt. Der Spielstand vom 2026-12-30 zeigt: nein. An einem Raidabend trägt jeder Boss eine andere Server- und zoneUID (Hyjal am 2026-12-23 um 22:53:42 Uhr 35217/14723057, um 22:53:50 Uhr 26128/3962372). Seit dem 2026-12-02 zerfielen fast alle Läufe in Dungeons mit eigener Karte in Stücke mit null bis zwei Bossen (Scholomance am 2026-12-23: 11 Einträge mit demselben Start), die Haken der Bosse verschwanden, und Stücke mit nur dem letzten Boss wurden Bestzeiten (Todesminen 0:19, Scholomance 0:39, Zul'Farrak 0:40). Karten mehrerer Dungeons, auf denen die Prüfung aus war, blieben ganz. Acht Läufe der Oberen Schwarzfelsspitze, die mit Drakkisath endeten, galten als nicht beendet.
**Folge:** Ein Zurücksetzen durch einen anderen fällt erst auf, wenn ein Boss zum zweiten Mal stirbt; bis dahin zeigt die Seite die alten Haken. Ein Lauf nur durch die lebende Seite von Stratholme endet nicht von selbst. Alte Läufe, die nach der neuen Regel fertig wären, bleiben "nicht beendet".
**Durchgesetzt durch:** `tests/test_run_copy.lua`, `tests/test_audit_dungeonui_runs.lua`, `tests/test_bonus_boss.lua`, `tools/tests/test_build_dungeons.py`.

## D-322 Eine Einhandwaffe wird auch mit der Nebenhand verglichen

**Datum:** 2026-12-30
**Entscheidung:** (Prüfung des ganzen Addons) Wer zwei Waffen führen kann, bekommt eine Einhandwaffe für beide Hände bewertet; es zählt die Hand mit dem größeren Gewinn (`evaluate`, `offHandOpen`, `betterHand` in `Gear/Bis.lua`).
- **Wann:** in der Waffenhand liegt ein Einhänder, die Nebenhand trägt eine Waffe oder ist leer. Mit Schild oder Nebenhand-Gegenstand, mit Zweihandwaffe, mit dem Waffenplan "Zweihand" oder "Schild" und bei leerer Nebenhand einer Spezialisierung, die blockt, bleibt es bei der Waffenhand.
- **Fest:** Waffen nur für die Waffenhand oder nur für die Nebenhand behalten ihre Hand, eine angelegte Waffe die ihre, eine eigene Wahl und ein BiS-Vorschlag auch.
- **Treffergrenze:** Ringe und Schmuckstücke rechnen mit dem Platz, den der schwächere der beiden angelegten lässt, Zweihandwaffen mit dem beider Hände (`Gear.CapOf`): so viel Treffer fehlt wirklich noch, wenn das Item ihn ersetzt.
**Grund:** Der Planer nannte eine Waffe ein Upgrade für die Nebenhand, während Tooltip, Taschenpfeil, Beutehinweis und Würfelfenster bei derselben Waffe "kein Upgrade" sagten. Ringe und Schmuckstücke verglich Amisia schon immer mit dem schwächeren.
**Folge:** Kämpfer mit zwei Waffen sehen mehr Upgrades als bisher. Im Spiel noch nicht geprüft.
**Durchgesetzt durch:** `tests/test_audit_gear_offhand.lua`, `tests/test_audit_gear_hit.lua`, `tests/test_audit_gear_picks.lua`.

## D-323 Update-Hinweis: nur der Ersteller, als Zeile von Amisia im Chatfenster des Spielers, kein Flüstern

**Datum:** 2026-12-30
**Entscheidung:** (F-424; Nutzer: "Button hinmachen, aber nur für Vulo Vultrox ... nur wenn sie noch nicht die neueste Version haben, update bitte auf CurseForge", dann: "Es soll nicht anflüstern, das soll einfach nur im Chat erscheinen bei ihm im Allgemeinen") Ergänzt D-170.
- **Wer:** Den Link "Update-Hinweis" auf der Seite Amisia-Versionen gibt es nur auf den Charakteren in `Fb.AUTHORS`. Der Empfänger nimmt den Hinweis (`UN`) auch nur von diesen an.
- **Weg ab 2.183.0:** die Addon-Nachricht `UN` mit der neuesten Version. Amisia beim Spieler schreibt den Text in seiner Sprache ins Chatfenster (`ns.msg`).
- **Weg davor:** Ältere Versionen kennen `UN` nicht und haben nur feste Texte. Sie bekommen ein `HI` mit Mindestprotokoll 2 und "L"; darauf schreiben sie seit jeher "Deine Version ist zu alt für den Abgleich mit ... Bitte aktualisieren.", einmal je Sitzung. Direkt danach kommt das richtige `HI`, damit ihr Eintrag über den Ersteller wieder stimmt.
- **An wen:** online, mit gemeldeter Version, älter als die neueste (die eigene oder `ns.VersionNewer`). Vorher fragt Amisia die Gilde und wartet 17 s: Das Hallo nach dem Login fällt binnen 30 Minuten nach dem letzten aus, wer gerade aktualisiert hat, stünde sonst noch als veraltet da.
- **Wie oft:** höchstens einmal in 12 Stunden je Spieler (`AmisiaDB.sync.told`), 3 s Abstand, nie in der Sperre eines Bosskampfs, immer mit Rückfrage.
**Grund:** 57 von 70 Spielern hatten eine ältere Version; der eigene Hinweis des Addons (`sync.outdatedWarn`) kommt nur einmal je Version.
**Folge:** Der freundliche Text mit CurseForge erscheint erst bei Spielern, die 2.183.0 oder neuer haben. Der alte Text nennt den Abgleich als Grund, obwohl er noch ginge. Wer offline ist oder Amisia nicht hat, bekommt nichts. Im Spiel noch nicht geprüft.
**Durchgesetzt durch:** `tests/test_version_note.lua`.
**Nachtrag 2026-12-30:** Als benachrichtigt gilt ein Spieler erst, wenn die Nachricht wirklich hinausging (`opts.sent`), nicht schon in der Warteschlange: Dort verfällt sie nach 5 Minuten, etwa in der Sperre eines Bosskampfs. Chatzeile und Rückfrage nennen auch die schon Benachrichtigten, der Tooltip der Zeile die Zeit. Versionen vor 2.183.0 zeigen ihren Text nur einmal je Sitzung; ein zweiter Hinweis bliebe bei ihnen bis zum nächsten Einloggen oder `/reload` stumm.

## D-324 Würfel-Fenster: die Leiste gilt nur bis zum nächsten Item, ein Klick trifft nie das falsche Item

**Datum:** 2026-12-30
**Entscheidung:** (F-425; Nutzer: "Können wir bei dem Fenster einen Minimier-Button hinzufügen?", "wenn das Fenster noch da ist und das nächste schon verrollt wird, dass die nicht irgendwie überlappen") Ergänzt D-38 und D-227.
- **Minimiert** (`W.MinButton`, `W.MiniBar` wie F-323) bleibt eine Leiste mit Item, Restzeit und wer vorn liegt, am Ende mit dem Gewinner. Das nächste Item öffnet das große Fenster wieder; "minimiert" wird nicht gespeichert, anders als bei den Lauf-Zeiten (F-324). Das X der Leiste beendet die Runde hier wie das X des Fensters.
- **Trennung:** 10 px und eine goldene Linie zwischen zwei Runden.
- **Klicksperre:** Kommt eine Runde an den Platz, an dem gerade die Knöpfe einer anderen standen, ruhen ihre Knöpfe 0,5 s (`GUARD`). Ein Wurf zählt nur einmal und lässt sich nicht zurücknehmen.
- **Fester oberer Rand:** Das Fenster hängt immer an seiner oberen Kante; ein an der Mitte oder unten gespeicherter Platz wird beim Öffnen umgerechnet. Vorher wuchs es dort nach oben, und die Knöpfe rutschten unter der Maus weg.
- **Neben "Amisia Rolls":** Das große Fenster der Lootleitung liegt in einer höheren Ebene und verdeckte an den Standardplätzen den rechten Teil von "Würfeln". Treffen sie sich beim Öffnen, rückt "Würfeln" links daneben, sonst rechts, sonst bleibt es. Der verschobene Platz wird nicht gespeichert.
**Grund:** Eine Runde dauert meist 20 s; eine Leiste, die über mehrere Items bliebe, übersieht man leicht.
**Folge:** Im Spiel noch nicht geprüft.
**Durchgesetzt durch:** `tests/test_roll_window_mini.lua`.

## D-325 Würfeln: "Minor Upgrade" (1-98) und "Diss" (1-97), nur wenn die Lootleitung sie zählt

**Datum:** 2026-12-30
**Entscheidung:** (F-426; Nutzer mit einem Bild des Fensters: "noch 'n Button adden oder 2, direkt unter Main Spec Minor Upgrade und unter Off-Spec Diss, und dann das Entzauberungs-Icon") Ergänzt D-38 und D-227.
- **Zahl:** wie bisher nur vom Server, die Art steckt im Bereich: `/roll 98` ist Minor Upgrade (`MU`), `/roll 97` Diss (`DE`). Das geht auch ohne Amisia.
- **Reihenfolge** (`ns.ROLL_RANK`): Reserviert, Mainspec, Minor Upgrade, Offspec, Diss, dann die Zahl. Wer reserviert hat und "Diss" klickt, steht damit auch hinten: reserviert wird zum Tragen.
- **Nur mit neuer Lootleitung:** Eine ältere zählt die Bereiche nicht. Deshalb schickt die Lootleitung in Feld 7 von `WS` eine "2" (in einer Würfelrunde sonst unbenutzt, ältere Clients lesen darüber hinweg); ohne sie fehlen die Knöpfe. Ein neuer Buchstabe in den Flags hätte bei älteren Clients das ganze Fenster verhindert.
- **Nicht** im Stechen, in Punkterunden und in Runden anderer Loot-Addons.
- **Vergabe:** Die gespeicherten Arten bleiben MS, OS, SR und "-", damit Abgleich und ältere Clients sie verstehen. Minor Upgrade wird "MS" mit der Notiz "Minor Upgrade" und zählt als Plus-Eins wie Mainspec (der Haken ändert es), Diss wird "-" mit der Notiz "Diss" und zählt nie.
- **Rote Tasten (D-67):** Das Fenster darf jetzt fünf haben statt drei; alle sind gleichrangige Antworten auf dieselbe Frage.
**Folge:** Die Ansage im Chat nennt die beiden Bereiche nicht. Im Spiel noch nicht geprüft.
**Durchgesetzt durch:** `tests/test_roll_kinds.lua`.

## D-326 Handelszeit: vier Stunden auf Forever

**Datum:** 2027-01-01
**Entscheidung:** (Nutzer 2027-01-01: "Mach 1 und 2") `ns.TRADE_SECS` (Core/Registry.lua) ist auf Forever vier Stunden, auf TBC und Era zwei. Daran hängen, wie lange eine Vergabe
unter "Noch zu übergeben" stehen kann (D-39). Nicht daran hängt, wie lange danach eine Übergabe die Gruppenbeute desselben Items ersetzt (F-342):
das bleiben zwei Stunden. Im echten Spielstand lagen dazwischen 2 bis 6 Minuten, und ein längeres Fenster könnte eine echte zweite Kopie streichen.
**Grund:** Mit zwei Stunden fiel ein vergebenes Item nach 2:10 h aus der Liste, samt den Warnungen, obwohl es noch handelbar war.
**Folge:** Die vier Stunden sind im Spiel noch nicht selbst gemessen. Zu lang schadet in der Liste nichts: Ob eine Kopie handelbar ist und wie lange
noch, sagt weiter nur ihre Tooltipzeile.
**Durchgesetzt durch:** `tests/test_handover.lua`.

## D-327 SR-Runde übernehmen, nur wenn die Lootleitung weg ist

**Datum:** 2027-01-01
**Entscheidung:** (F-428, Spec `docs/specs/2027-01-01-sr-uebernahme.md`; Nutzer: "will ich das trotzdem auch noch so lassen, wie es bei uns ist. Nur
das noch dazu machen, falls passiert, dass irgendwie offline ist und gesperrt ist") Ergänzt D-237, ändert es nicht. Ist der Leiter einer SR-Runde
offline oder nicht mehr in der Gruppe, kann ein Offizier, der Raidleiter oder der Plündermeister sie ohne ihn weiterführen.
- **Neue, höhere Nummer** statt derselben wie bei der Übergabe: Sonst holte sich der alte Leiter mit seinem gespeicherten Stand die Raider beim
  Zurückkommen wieder. So folgen auch Raider mit älterem Amisia dem Neuen.
- **`SU` als eigene Nachricht:** Ältere Clients lehnen ein weiteres Feld in `SS` ab.
- **Drei Sekunden Einspruch** vor der Übernahme, damit zwei Klicks zugleich nicht zwei Leiter machen; überhören sie sich doch, gibt der mit der
  kleineren Nummer auf.
- **Meldet sich der Leiter in diesen drei Sekunden**, behält er die Runde, auch wenn die Gruppenliste ihn noch als offline zeigt.
- **`AmisiaDB.srTook`** merkt sich zwölf Stunden bei jedem, welche Runden übernommen wurden, getrennt von der Liste: Auch nach Löschen, einer neuen
  Runde oder `/reload` geht die alte nicht wieder auf. Ist auch der Neue weg, sagt es dem Zurückkehrenden ein anderer, der eine Runde führen dürfte.
- **Wer durchgehend da war, gibt nicht auf**, egal was `SU` behauptet: aufgeben kann nur ein Client, der seine Runde aus dem Spielstand geladen oder
  die Gruppe seit ihrem Start verlassen hat.
- **Alte Raids:** Die übernommene Runde ist dieselbe Liste (`R.Continues`), ihre Vergaben zählen ab dem Start der ersten Runde (`softres.began`).
- **Verdeckte Runden** nicht: Ihre Einträge kennt nur der Leiter. Offline sperrt er dafür keine neue Runde mehr.
**Folge:** Stürzt das Spiel des Leiters ab, ohne zu speichern, und er ist vor einer Übernahme wieder online, führt die Runde niemand; nach 8 Minuten ist
sie weg, wie bisher.
**Durchgesetzt durch:** `tests/test_softres_takeover.lua`, `tests/test_softres_takeover_cases.lua`, `tests/test_softres_takeover_faults.lua`.
