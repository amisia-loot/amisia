# Third-party data in Amisia

Amisia is free software under the GNU General Public License, version 3 (GPL-3.0); the full text is in
`LICENSE` in each of the three addon folders (Amisia, Amisia_Raid, Amisia_Gear). The generated data files of
Amisia: Gear & Dungeons are built in part from the data below.

## AllTheThings (MIT)

- Source: https://github.com/ATTWoWAddon/AllTheThings, folder `.contrib/.db/forever` (the hand-kept WoW Forever data).
- Licence: MIT, Copyright (c) 2026 AllTheThings WoW Addon. The licence text and the list of the files built from
  it are in `AllTheThings-MIT.txt` next to this file.

## QuestieDB (GPL-3.0)

- Source: https://github.com/Questie/questiedb, folder `data/Forever` (the WoW Forever item, NPC, object and quest
  tables).
- Used for: the item sources (NPC drops, objects, vendors, quest rewards) in `Amisia_Gear/Data/GearData.lua`, only
  for items none of Amisia's other sources knows; the quest level and the required level of the quests in
  `Amisia_Quests/Data/QuestData.lua` and `Amisia/Data/DungeonQuestData.lua` (where the game itself has not shown one);
  the steps to the dungeon keys and attunements in `Amisia/Data/DungeonData.lua` (the quest chains, their givers, the
  NPCs and objects of the steps without a quest, and their places; F-266); where auctioneers, bankers and mailboxes stand in
  `Amisia_Professions/Data/ProfessionData.lua` (F-377); where givers stand in Mulgore, Stormwind and the Eastern
  Plaguelands, whose maps Forever drew anew, in `Amisia_Dungeons/Data/MapData.lua` and the quest data named above (F-391).
- Licence: QuestieDB's `LICENSE.md` puts contributions made after 21.10.2026 under the GPL-3.0. Its data was first
  imported from Questie (https://github.com/Questie/Questie); for that older content its authors write that the
  licensing is unclear, that the Questie team considers it shared in the spirit of open source and is alright with
  others copying it under the GPLv3 terms, but cannot promise that every historic contributor agrees ("when in
  doubt ... all rights reserved"). Amisia uses the data under the GPL-3.0 on that basis.
- The Questie name and logo are not used by Amisia.

## WoWSims (MIT)

- Source: https://github.com/wowsims/forever, the stat weights of the files `ui/specs/<class>/<spec>/presets.ts` (the
  WoW Forever simulation of the wowsims team), read as text by Amisia's build tool, never run.
- Used for: the templates of the own weights (the table `SIM` in `Amisia/Data/GearWeights.lua`, shown as "<Name> (Sim)").
  Amisia's own weights do not use these numbers.
- Also its item database `assets/database/db.json` (F-346): where an item comes from (the creature, dungeon trash,
  chest, vendor or quest), in `Amisia/Data/GearData.lua`, only for items none of Amisia's other sources explains and
  only items of phase 1. And which classes may wear an item, where the client's own table lacks it, and which enchantments
  come with a later phase (`Amisia_Gear/Data/EnchantData.lua`).
- Also results of the simulation itself (F-358): what the effects of items, set bonuses and enchantments are worth, measured by
  Amisia's build tool with the official release (the table `FV` in `Amisia/Data/BisData.lua`). The program is not part of Amisia.
- Licence: MIT, Copyright (c) 2022 wowsims team. The licence text is in `WoWSims-MIT.txt` next to this file.

## foreverchanges.pro (item pages)

- Source: the item pages of the fan site foreverchanges.pro (Waypoint Digital SL), fetched on 2026-11-20 by
  Amisia's build tool, one page every three seconds, within the site's robots.txt, only for items none of Amisia's
  other sources (including QuestieDB) knows.
- Used for: where those items come from (the creature, vendor, quest or object the page names, with its zone) in
  `Amisia_Gear/Data/GearData.lua`. Nothing else of the site is used: no text, no images, no stats.
- Terms: the site's terms of use (3 November 2026) welcome links and short quotes and ask not to overload it with
  automated requests or to copy its compiled data wholesale to republish it as one's own. Amisia takes only the
  sources of the items no other source knows (229 items of the 13568 the site lists, on 2026-11-20) and names the
  site here and in the header of the data file. The game data itself
  (names of items, creatures, quests, zones) belongs to Blizzard Entertainment.
- MetaForge (metaforge.app) is not used: its terms of service do not allow scripts without permission.

## Open community data of WoW Forever (D-201)

Downloaded by Amisia's build tool (`tools/open_sources.py`, `python3 tools/build.py sources`) into a cache outside
the addon; the build turns facts from it (drop counts, vendor prices, places, timetables) into Amisia's own data
files. Each generated file that uses one of these sources names it with the credit below in its header and is
listed under the source. Changes Amisia makes: it reads only the parts named below, joins them with its own
observations and the game's tables, keeps the sample sizes (kills) next to every rate, marks or leaves out Classic
data, and writes the result in its own format.

### ForeverDB.net (GPL-3.0 with an attribution term)

Data from ForeverDB.net (https://foreverdb.net)

- Source: the data files (`Data/*.lua`) of the ForeverDB addon for WoW Forever, from the site's addon manifest
  (https://foreverdb.net/downloads/addon-manifest.json; each file checked against the SHA-256 the manifest gives).
  Copyright (C) 2026 ForeverDB.net.
- Licence: GPL-3.0 with an additional term under section 7(b) of the GPL: whoever copies, modifies or conveys the
  addon, its files or data taken from them keeps the line that starts "-- Data: ForeverDB.net
  (https://foreverdb.net)" and the other notices in every file taken, and shows the attribution "Data from
  ForeverDB.net (https://foreverdb.net)" where the work lists its licences and sources (here). The licence text
  with that term is in `ForeverDB-LICENSE.txt` next to this file; the GPL-3.0 text is `LICENSE` in each addon
  folder. Every Amisia data file built from ForeverDB data keeps that line in its header.
- ForeverDB labels each row by origin; Amisia counts only the rows "seen in Forever" as Forever data. Rows ForeverDB
  marks as Classic data (from CMaNGOS classic-db, GPL-3.0, https://github.com/cmangos/classic-db, Copyright (C) the
  CMaNGOS project and its contributors) are used only as a fallback and are marked Classic in Amisia.
- Not used: the foreverdb.net website and the ForeverDB API (their own terms), the addon's code.
- Used in: `Amisia/Data/ProfessionData.lua` (vendors and drops seen in Forever of recipe items no other source places; F-367).
- Used in: `Amisia/Data/GearWeights.lua` (`DROP_CHANCES`: boss drop counts of the rows "seen in Forever" with their
  kills, and the Classic chances of `Loot.lua` and `Rares.lua`, marked Classic; F-268 part A).
- Used in: `Amisia/Data/GearData.lua` (vendors seen in Forever as sources, `VP` prices, Merchant's Favor and other
  costs of `GearSources.lua`, `Loot.lua` and `Favor.lua`; `RP` standings of its Forever-client and seen rows where the
  client's ItemSparse has none; F-268 part B); item sources of `GearSources.lua` seen in Forever or of the Forever
  client for items no other source names: PvP rank gear, mob, rare and dungeon drops, quest rewards, objects (F-272).
- Used in: `Amisia/Data/DungeonData.lua` (places of the keys' steps: NPCs `NPCs.lua` saw in Forever; F-268 part B).
- Used in: `Amisia_Quests/Data/QuestData.lua` (who starts and takes back a quest as players recorded it in Forever, from
  `QuestForever.lua`, only where no other source knows; D-264).
- Used in: `Amisia_Dungeons/Data/DungeonMaps.lua` (the dungeon maps of `DungeonMaps.lua`: the Forever client's own minimap
  tiles by file data id with their place, size and turn, and the boss and entrance spots, which are Classic data
  ForeverDB derived from CMaNGOS classic-db, GPL-3.0, shown as such; the bosses' order from `Dungeons.lua`; F-270;
  each floor's place in the world and its heights, F-290).

### Forever Drop Tables (CC BY-SA 4.0)

- Credit: Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables. Licensed under the Creative
  Commons Attribution-ShareAlike 4.0 International licence (CC BY-SA 4.0,
  https://creativecommons.org/licenses/by-sa/4.0/).
- Source: `data/shared.json` (kills, looted corpses and drops per creature and group size). Only the data is used;
  the code of Drop Tables is all rights reserved and is neither downloaded nor used.
- Changes: Amisia reads the counts, turns them into its own per-creature form with the number of kills, and never
  adds them to other sources' counts of the same creature. As CC BY-SA 4.0 section 3(b) allows for a BY-SA
  compatible licence, Amisia shares the adapted counts under the GPL-3.0.
- The counts include data Drop Tables took from others, credited as Drop Tables asks:
  - EG Link output: "Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0
    (https://creativecommons.org/licenses/by/4.0/)." Changed by Drop Tables (see its LICENSE-DATA).
  - Everloot's public corpus: "Data from Everloot (https://everloot.app), CC BY-SA 4.0." Changed by Drop Tables.
  - Blackthornes Farmer (https://github.com/Blackthornes/Blackthornes_Farmer, commit
    43bc5ee7dada13896b358b33e6533182c36dbff0), under the MIT licence, whose notice follows:

        MIT License

        Copyright (c) 2026 Blackthornes

        Permission is hereby granted, free of charge, to any person obtaining a copy
        of this software and associated documentation files (the "Software"), to deal
        in the Software without restriction, including without limitation the rights
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
        copies of the Software, and to permit persons to whom the Software is
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
        SOFTWARE.

- Used in: `Amisia/Data/GearWeights.lua` (`DROP_CHANCES`: drop counts with their kills per creature, buckets added up;
  F-268 part A).

### EG Link output (CC BY 4.0)

- Credit: Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0
  (https://creativecommons.org/licenses/by/4.0/).
- Source: EG Link output for WoW Forever, https://github.com/JIVESCORP/eg-link-output-wowf, the datasets
  `data/wowf/<build>/<dataset>.json` (loot, vendors, npcs, creatures, encounters, flights, turn_ins, objectives,
  quest_prerequisites), recorded by the players running the EG Link addon.
- Changes: Amisia reads these datasets, adds up the counts of the client builds, keeps only what it uses (drop
  counts with their kills, vendor prices and standings, places, quest prerequisites) and writes them in its own
  format, joined with its other sources. The changed data is shared under the GPL-3.0 with this credit.
- Used in: `Amisia/Data/GearWeights.lua` (`DROP_CHANCES`: drop counts of loot windows and group rolls with their
  kills, all Forever builds added up; F-268 part A).
- Used in: `Amisia/Data/GearData.lua` (`vendors`: vendors as sources, `VP` prices, currency and item costs; the
  newest build's entry; F-268 part B).
- Used in: `Amisia/Data/DungeonData.lua` (`npcs`: one place per NPC or object of the keys' steps, where players stood
  at it; F-268 part B). `quest_prerequisites` only checks the pre-quests of `tools/build_quests.py` and
  `tools/build_dungeonquests.py` in their logs; nothing of it goes into a file.
- Used in: `Amisia_Dungeons/Data/DungeonMaps.lua` (`encounters`: the boss spots marked `"f"`, one of the places where
  players pulled the boss, in percent of the floor; F-290).

### Shortest Path Forever (GPL-3.0-or-later)

- Source: Shortest Path Forever, https://github.com/cjber/shortest-path-forever, Copyright (C) its author and
  contributors, licensed under the GNU General Public License v3.0 or later: the boat and zeppelin timetables of
  `Data/Routes.lua` (and the lifts and tram of `Data/Transports.lua`). Its periods come from the WoW Forever
  client's tables and from CMaNGOS classic-db (GPL-3.0), not from times measured in Forever.
- Used as: the period and the stops of a route only where Amisia's own measurements (F-267) have none. Its code is
  not used.
- Used in: `Amisia_Dungeons/Data/MapData.lua` (`R`, the round of each route marked `"c"`: period, the departure at B
  after the one at A, both dwell times, calculated; F-268, built by `tools/open_travel.py` and `tools/build_map.py`;
  `RT`, the path of each route from its `frames`, to tell the departure from a ride, F-278).

### LootReserve (MIT): the Forever raids' loot tables

LootReserve (https://github.com/Anonomit/LootReserve), MIT, Copyright (c) 2022 Anonomit

- Source: the loot table `Data.lua` of the addon LootReserve, only its blocks for the WoW Forever raids (Barrow Deeps,
  Hyjal Summit, Onyxia): which items each boss drops, the raid's trash and recipes. The licence text is in
  `LootReserve-MIT.txt` next to this file.
- Used as: a source of where a raid item drops, where none of Amisia's other sources places the item in that raid
  (F-319, D-239), or where a second source agrees with it against the one that does (F-390, D-297). Read as text by `tools/open_raidloot.py`; its code is not used, its set pieces are not taken
  (Amisia has them from the set tokens), of its quest rewards only those no other source names. Its boss names are matched to the game's encounter
  names.
- Used in: `Amisia/Data/GearData.lua` (raid sources `X` of the items, the trash records, and `RB`, the items of a boss
  that no item table describes yet); `Amisia_Professions/Data/ProfessionData.lua` (the raids whose trash drops a recipe
  no other source places, F-383).

### WoW Forever Community Data Pack (CC BY 4.0): drop counts

Data from the WoW Forever Community Data Pack by WowAddons (https://wowaddons.gg/data) and its contributors, under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)

- Source: the loot windows players recorded with the pack's own collector (table `loot` of `wowforever.sqlite`). The pack's
  tables of the game client are not covered by that licence and are not used.
- Used as: drop counts of an NPC only where the pack saw more of its corpses than every other open source; never added to
  another source's counts (D-264). Changed: cut to the items Amisia shows. Read by `tools/open_drops.py`.
- Used in: `Amisia/Data/GearWeights.lua` (`DROP_CHANCES`, rows marked `w`).

### Forever Dungeon Routes (GPL-3.0-or-later): code and map data

- Source: Forever Dungeon Routes 1.7.0, https://github.com/Checkov23/ForeverDungeonRoutes, Copyright (c) 2026
  Checkov23, licensed under the GNU General Public License v3.0 or later; `LICENSE` in each addon folder is the text
  of version 3.
- Code used, changed for Amisia (2026-12), both files say so at their head (F-290):
  - `Amisia_Dungeons/Gear/PosSolve.lua`, from its `Projection.lua`: the camera, the rule for markers held at the screen's
    edge and the least squares fit. New here: the screen's measures come in as numbers, the tables are reused, the search
    for a first place, the check for a second place that fits as well, the uncertainty and the rules a solution meets.
  - `Amisia_Dungeons/Gear/PosTrack.lua`, from its `Locator.lua`: the order of a session (noting what the player follows,
    keeping it up to date, giving it back, the check for somebody else's choice). New here: the states, the rest while
    standing, no call in combat, the priority order, the filter that follows the player, reading the marker.
- Data used: which of the Forever client's own minimap textures (file data ids) lie where on the floors of twelve instances,
  the floors' rectangles and names, and which floor a boss stands on (`Data/Minimaps.lua`, `Data/Floors.lua`,
  `Data/Pictures.lua`, `Data/DefaultRoutes.lua`).
- Pictures used, changed for Amisia (2026-12-18, F-320): the five raid maps of its folder `maps/` that its `CREDITS.txt` names as
  the addon's own drawings under its GPL (`barrowdeeps`, `hyjalsummit`, `hyjalsummit_undergrove`, `hyjalsummit_rootspire`,
  `hyjalsummit_pinnacle`). `tools/make_raid_maps.py` takes the shapes and lines of the halls from them and draws the
  rest anew: `Amisia_Dungeons/Media/Maps/*.blp`, under the same licence. With them the places of these maps and of
  the game's own drawn maps of Onyxia's Lair and the old dungeons (file data ids, rectangles, names; F-321), and the rooms'
  names (`Data/Floors.lua`, `Data/Pictures.lua`).
- Not used: the other pictures of `maps/` (by Santiago Reyes, all rights reserved) and its folder `tiles/` (copies of
  Blizzard's map art); Amisia ships no picture of either.
- Changes to the data (2026-12-12): `tools/import_dungeontiles.py` takes every tile back to its place in the world, lays each
  floor out along its tiles in Amisia's own floor pixels and writes `tools/forever_dungeon_tiles.json`.
- Data used in: `Amisia_Dungeons/Data/DungeonMaps.lua` (the floors and tiles of Shadowfang Keep, Razorfen Kraul, Zul'Farrak,
  Dalaran, the Drowned City, Blackmaw Hold, Hyjal Summit, Alcaz Prison, the Excavation Site, the Shaper's Terrace,
  Krol'dok Stronghold and the Barrow Deeps; F-290).
- Since 2026-12-14 from its version 1.7.1 also the ways through the raids and the new dungeons, the places of their bosses,
  their entrances and the passages between floors, and the floors without a picture (`Data/DefaultRoutes.lua`; F-308).
  Changed: turned into places in the world, cut at the bosses and thinned (`tools/import_dungeonways.py`,
  `tools/forever_dungeon_ways.json`). Not used: its routes of the old dungeons, which are drawn after another site's maps.

### EzWoW - Dungeon Route Guide (GPL-3.0): ways of the old dungeons

- Source: EzWoW - Dungeon Route Guide 2.0.44 by ezwow-addons, https://www.curseforge.com/wow/addons/dungeonrouteguide,
  licensed under the GNU General Public License v3.0 (its TOC and its `LICENSE.txt`; its `CREDITS.txt` still names version 2
  while pointing to that file). Many of its places come from CMaNGOS classic-db (GPL-3.0,
  https://github.com/cmangos/classic-db, Copyright (C) the CMaNGOS project and its contributors).
- Data used: the ways from boss to boss and the places of some bosses in the old dungeons (`Data/RoutePaths.lua`,
  `Data/MinimapData.lua`, `Data/DungeonData.lua`). None of its code and none of its pictures.
- Changes to the data (2026-12-14): `tools/import_dungeonways.py` turns them into places in the world, leaves out the pages
  whose place cannot be checked, thins the lines and writes `tools/forever_dungeon_ways.json`.
- Data used in: `Amisia_Dungeons/Data/DungeonMaps.lua` (`w`, and the boss places ForeverDB has none of; F-308).

## The bosses' spells (F-352, D-256)

Used in: `Amisia_Dungeons/Data/BossSpellData.lua` (which spells of a dungeon or raid boss the journal shows; the spell
numbers only, chosen and checked against the WoW Forever client's spell tables by `tools/build_boss_spells.py`; names,
icons and texts come from the game).

### CMaNGOS classic-db (GPL-3.0)

- Source: the world database of the CMaNGOS Classic project, https://github.com/cmangos/classic-db, its `Full_DB` dump,
  licensed under the GNU General Public License v3.0 (`LICENSE.md` of the repository). Copyright (C) the CMaNGOS project
  and its contributors.
- Data used: which spells a creature casts in combat (`creature_ai_scripts`, `creature_spell_list`,
  `creature_template_spells`, the `ScriptName` of `creature_template`). Changed: only the spell numbers of the bosses
  Amisia knows, the most important five, those the Forever client does not know left out.

### cmangos/mangos-classic ScriptDevAI (GPL-2.0-or-later)

- Source: the boss scripts of https://github.com/cmangos/mangos-classic (`src/game/AI/ScriptDevAI/scripts`), each file
  "either version 2 of the License, or (at your option) any later version" of the GNU General Public License, used under
  version 3. Copyright (C) the CMaNGOS and ScriptDev2 projects and their contributors.
- Data used: the spell numbers of the `SPELL_*` names a boss's script uses. None of its code.

### MyBossSuite (GPL-3.0)

- Source: MyBossSuite by dldvlpr-addons-wow, https://github.com/dldvlpr-addons-wow/MyBossSuite, licensed under the GNU
  General Public License v3.0. Only its files `Modules/BossTimer/Data/vanilla/**` whose head says its tool wcl-ingest
  made them from Warcraft Logs reports; its files made from boss mods of other licences are not used.
- Data used: the spell numbers of the Forever raid bosses (Hyjal Summit, Barrow Deeps). None of its code.
