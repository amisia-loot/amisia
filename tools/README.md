# Tools

## build.py

The one entry point for the addon's data, checks and releases. It needs `lupa` and `pytest`; when
the Python that starts it has no `lupa`, it starts again in `~/.venvs/amisia`, so on the N100
`python3 tools/build.py ...` is enough.

```
python3 tools/build.py data [--sv FILE] [--wago DIR] [--att DIR] [--refresh-att]
python3 tools/build.py tables [--version V] [--tables T ...] [--locale deDE]
python3 tools/build.py check
python3 tools/build.py tocs
python3 tools/build.py whatsnew
python3 tools/build.py snapshots [--out DIR] [--compare DIR] [--scale N] [--mono]
python3 tools/build.py release X.Y.Z [-m "summary"] [--no-push] [--no-copy] [--no-upload]
python3 tools/build.py testlist [--all] [--out FILE]
python3 tools/build.py tested F-001 [F-002 ...] [--raid]
python3 tools/build.py errors [--sv FILE] [--all]
python3 tools/build.py perf [--sv FILE] [--rows N]
```

- `build_finds.py` (F-356, D-259; a step of `data`): the finds of players outside the guild from the SavedVariables into `finds.json`, the marker
  `Data/FindsDone.lua`, and what the gear, map and dungeon quest builds may use of them (two senders); `build_finds.py report` sums them up.
- `data` runs the data builds in dependency order: `build_scan_archive.py update`, `build_dungeons.py --wago`, `build_gear.py`,
  `build_map.py`, `build_dungeonquests.py`, `build_quests.py`, `build_questitems.py`, `build_professions.py`,
  `build_talents.py`, `build_auras.py` (F-393, below), `build_magescrolls.py`, `build_raidcheck.py`, `build_raidbuffs.py` (F-224, below), `build_enchants.py`, `build_dungeonart.py --wago`, `build_dungeonmaps.py` (F-270, below), `build_navanchors.py`, `build_tiertokens.py`, `build_scan.py` (the drop archive, F-187, below), `build_bis.py`,
  `build_scan_lists.py` (last: it reads the NPC ids of the files before it). It stops at the first build
  that fails and ends with `git diff --stat` of every part's `Data` and `tools`. Without `--wago` it first
  chooses the newest, fullest copy of every client table (`client_tables.py`, below) and prints per table
  the file it took (version, rows, source); `--wago DIR` reads only that folder instead. Professions, talents, mage scrolls, the raid check and the raid buffs are skipped with a
  note naming the missing tables (`build.py tables`, or export them on the PC with `tools/export_db2.ps1 -Tables ...`),
  dungeons and dungeon art fall back to their kept snapshots. `--sv` goes to `build_gear.py`,
  `build_map.py` (learned entrances), `build_professions.py` (trainers read in the game), `build_dungeonquests.py` (the collector's own quest observations), `build_questitems.py` (the own links of quest items, F-173),
  `build_bis.py`, `build_scan_archive.py`, `build_scan.py` (the drop records), `build_dungeons.py` and `build_scan_lists.py` (the scans by id, D-104;
  default: what each finds, e.g. `~/addons/_SavedVariables/Amisia.lua`);
  `--att DIR` builds every step from another AllTheThings download (it sets `AMISIA_ATT_CACHE`, see
  `att_data.py`; e.g. a fresh download in `~/addons/_cache/att_<date>` to compare before it replaces the
  cache); `--refresh-att` downloads the AllTheThings data first. `data` never asks wago.tools: it builds
  from what is on disk, so the same files give the same data.
- `questie` downloads QuestieDB's Forever data into `~/addons/_cache/questiedb` (`questie_data.py`, below;
  D-157). `data` only reads that cache.
- `wowsims` downloads the WoWSims presets and gear sets for WoW Forever into `~/addons/_cache/wowsims`
  (`wowsims_weights.py`, below; F-230, F-239, D-161). By hand before a release when the templates should change, not in the automatic run;
  `data` only reads that cache.
- `effects [--refresh] [--only items|sets|enchants] [--build NAME] [--limit N] [--minutes N]` measures what item effects are
  worth with the WoWSims simulation (`effect_values.py`, below; F-358, D-265). By hand before a release; hours the first time,
  then only what is new. `data` only reads its result, `tools/effect_values.json`.
- `web [--site SITE] [--limit N] [--parse]` fetches the fan sites' item pages for the items no other source
  explains into `~/addons/_cache/web/<site>` and parses them into `~/addons/_cache/web/<site>.json`
  (`web_sources.py`, below; D-157 step 2). `data` only reads the parsed files.
- `tables` downloads the client tables from wago.tools (`fetch_tables.py`, below): the newest `wowf` build
  or `--version`, every table of `client_tables.TABLES` or only `--tables`. The one step that asks the site.
  `--locale deDE` writes `<Table>.<build>.deDE.csv` beside the others (the builders' chooser never takes such a
  file): only `DungeonEncounter` (the boss matching of the NPC scan, `build_dungeons.py`, D-104) and `Map`,
  `LFGDungeons`, `AreaTable` (the German dungeon and town names of the scanned dungeon quests,
  `build_dungeonquests.py`, D-109) are wanted that way; the newest build on disk serves.
- `check` runs `tests/syntax.cjs`, `tests/run.py`, the layout rules of every page and
  window (`tools/ui_layout.py rules`, see below), `pytest tools/tests` (which holds the
  "generated file is current" checks), a UTF-8 check of every addon text file (no byte order mark),
  the TOC against the addon folder (every listed file exists, every `.lua`/`.xml` is listed) and
  luacheck with `.luacheckrc`. The tool tests include `tools/tests/test_contracts.py`, which holds
  `docs/ARCHITECTURE.md` (message kinds, blob arts, export lines, paste-in blocks, saved keys,
  settings sections, module map) and `docs/DECISIONS.md` against the code. One line per step; the exit code is 1 when one fails. A missing
  node/luaparse or luacheck is reported as `skip`. The quick steps (syntax, translations, UTF-8, TOC, luacheck, tool
  tests; about 1.5 min) run first, one after the other; when one fails, the long ones are reported as `skip` and not
  run. Otherwise the long steps (the addon tests in German and in English, the layout rules; 6 to 10 min each) run side
  by side (`CHECK_JOBS`, 3), each line printed as it ends: the check takes about as long as the layout rules.
- `tocs` writes the core's `## Version` into the modules' TOCs (`Amisia_Gear.toc`, `Amisia_Dungeons.toc`,
  `Amisia_Talents.toc`, `Amisia_Quests.toc`, `Amisia_Characters.toc`, `Amisia_Professions.toc`, `Amisia_Auras.toc`; D-16, D-130, D-158, D-187, D-219, D-281, D-300) and, for each of the eight folders, `<folder>_TBC.toc` (20506) and `<folder>_Vanilla.toc` (11509): the
  folder's TOC without the lines tagged `[AllowLoadGameType camelot]`, because TBC Anniversary loads those anyway
  (D-57), and without any file when the folder's `## Interface` does not name that client (the modules, Forever
  only). The classic clients
  load their suffixed TOC instead of `Amisia.toc`. `check` (TOC against the folder) fails while they differ; edit only
  `Amisia.toc`, then run `tocs`. `release` writes them with the new version.
- `release X.Y.Z` refuses a dirty tree (and untracked addon files), a version that is not newer and,
  unless `--no-push`, a branch other than main. It sets `## Version:` in the TOC (the only place the
  version stands; `Core/Core.lua` reads it with `C_AddOns.GetAddOnMetadata`), runs `check` and puts
  everything back when it fails, builds `dist/Amisia.zip` (never committed: `dist/` is in `.gitignore`, and a release
  that fails after it removes it again; D-251; tracked files under `Amisia/`, `Amisia_Gear/`, `Amisia_Dungeons/`, `Amisia_Talents/`, `Amisia_Quests/`, `Amisia_Characters/`, `Amisia_Professions/` and `Amisia_Auras/`, one top folder each, no
  dotfiles), turns the English notes under `## Unreleased` in `CHANGELOG.md` into the version's
  section (D-60): heading `## [vX.Y.Z](<repo>/releases/tag/vX.Y.Z) (date)`, a line `[Full Changelog]`
  (compare with the last version) `[Previous Releases]`, then the notes; it stops before anything
  changes when there are none (the commit subjects are German). Then it commits `Amisia X.Y.Z:
  <summary>` (default summary: the commit subjects since the last `Amisia X.Y.Z:` commit), tags it
  `vX.Y.Z`, pushes `origin main` with the tag, makes the tag a GitHub release with the section (`gh`;
  `build.py github-release X.Y.Z` retries) and runs `tools/release_addon.sh` (the three folders into `~/addons/_release/Amisia/<folder>/`, F-202). `--no-push` and
  `--no-copy` leave out the push (and tag push, GitHub release, upload) and the copy.
- A note in `## Unreleased`, written with the change itself, in English: `- type(scope): summary (F-xxx)`
  (types feat, fix, perf, data, docs, chore), a blank line, then two spaces and a short paragraph of what
  a player notices. GitHub shows the version's section as it is; CurseForge gets its short form (D-160):
  the heading, the links and one line per note (no type(scope), no F-/D- numbers, no paragraph), so the
  summary must stand on its own. `python3 tools/curseforge.py notes [X.Y.Z]` prints it.
- After a successful push `release` uploads the zip to CurseForge with `tools/curseforge.py` (D-58): the
  project is `## X-Curse-Project-ID` in `Amisia.toc`, the token `~/.config/amisia/curseforge.token` (or
  `$CURSEFORGE_TOKEN`), the game versions are the TOC's interface numbers as CurseForge names them
  (16001 -> 1.60.1), the changelog is the version's section of `CHANGELOG.md`. Without a project id or a
  token it says "skipped"; a game version CurseForge does not know stops the upload. A failed upload leaves
  the release as it is (exit 1); `python3 tools/curseforge.py upload [--dry-run]` tries again,
  `python3 tools/curseforge.py versions` shows the ids CurseForge has for the TOC's clients (and checks the
  token). An error never shows the token (CurseForge repeats a malformed one) and says when the file does
  not hold exactly one token id. `--no-upload` leaves it out.
- `release` also prints, before it starts, a warning with Amisia's errors from the game (see `errors`)
  and, at the end, the test list of the new version: the entries of `docs/FEATURES.md` whose
  `Version:` is the new one, with their checks, to pass on to the user. When no entry carries the
  version it says so (a warning, the release still happens).
- `tools/auto_data.py` (D-51): run every 15 minutes by the systemd user timer (`tools/systemd/install.sh`
  installs it). When `~/addons/_wago` has a complete, settled export of a build newer than the data on main,
  it builds and checks the data on branch `auto/data-<build>` in its own worktree and writes the outcome to
  `~/addons/_auto/amisia-data.txt`; it never pushes, merges or releases. `--dry-run`, `--force`, `--base`,
  `--look-now`, `--sv`, `--force-sv`.
  On the PC `tools/install_junctions.ps1` (once, as administrator, after a release with a new set of folders;
  F-202, F-228, F-253) makes one junction per folder: `Amisia` in `_forever_`, `_anniversary_` and `_classic_era_`, the
  modules `Amisia_Gear`, `Amisia_Dungeons`, `Amisia_Talents`, `Amisia_Quests`, `Amisia_Characters`, `Amisia_Professions`, `Amisia_Auras` in `_forever_` only, and removes the junctions of
  `Amisia_Raid` (the core's since F-228). It removes junctions only, never a real folder, changes nothing while a subfolder is missing,
  prints each step, and a second run says "ok" (`-DryRun` only prints; `tools/tests/test_install_junctions.py`).
  On the PC `tools/install_export_task.ps1` (once, as administrator) sets up the task that runs
  `export_db2.ps1` after logon and every two hours, from the Syncthing folder "Amisia PC-Skripte"
  (`~/addons/_pcscripts`, which `auto_data.py` fills with main's committed version; D-154), never from GitHub.
- Only one `build.py check` runs at a time on the machine (D-301), the release's and the timer's alike: the second
  says "waiting: another check is running (pid ...)" and starts when the first ends. The lock is
  `~/.cache/amisia-check.lock`; the system frees it when the process ends, so there is nothing to delete by hand.
  `tests/run.py` and `ui_layout.py` started directly do not take it. One check needs about 9 GB (13 GB before D-302), so the timer's
  service has a memory limit (`MemoryMax`, `MemorySwapMax` in `tools/systemd/amisia-auto-data.service`; after a change
  `systemctl --user daemon-reload`).
- `tests/run.py [name] [--locale enUS] [--jobs N] [-v]` runs the addon tests in N processes at once (default 2), a fresh one
  for every 8 files: a Lua runtime's memory only goes back to the system when its process ends (D-302). `--jobs 1` runs
  them all in one process, as a debugger needs it. A process that dies counts as a failure of the files it still owed.
- `auto_data.py` runs `build.py data` without `--wago`, so the automatic build also takes the newest copy of
  each table (D-101).
- Its second trigger (D-103): when the PC's export has nothing to build, at most once a day (the time and
  answer of the last look in `~/addons/_auto/amisia-wago.json`) it runs `tools/fetch_tables.py --latest`,
  one request to the site's API for the newest `wowf` build. Newer than main's data, not on a branch and
  not tried: `tools/fetch_tables.py --version <build>` fetches its tables (the tool's rules; a table already
  there is not asked for again), then the same build and check on `auto/data-<build>`. A fetch with errors
  in its manifest or without a table the last fetched build had builds nothing; that, a network failure or
  an answer the tool does not expect is one line `wago.tools (täglich, <time>): ...` in
  `~/addons/_auto/amisia-data.txt` (the line stays there under the next build report). Off: the file
  `~/addons/_auto/amisia-wago.off`, or `AMISIA_AUTO_WAGO=0` in the service's environment. `--look-now`
  looks inside the day. auto_data.py names no address of the site and does not import the fetcher: it
  runs it as a program, like `build.py tables`.
- Its third trigger (D-122, F-190): the SavedVariables. When A and B build nothing and no new client build
  waits (an export newer than main's data, not tried, its report less than a day old; a wago.tools fetch that
  came back incomplete), and `~/addons/_SavedVariables/Amisia.lua` has a content (SHA-256) other than the file
  taken over last, has rested 5 minutes (`SV_SETTLE`) and the last run of this trigger is 6 hours ago
  (`SV_GAP`; state in `~/addons/_auto/amisia-sv.json`): `build.py data --sv <file>` in the worktree detached at
  the committed main (every builder writes beside its own script, so the worktree's archives; the main checkout
  may be dirty or mid-release). Nothing changed: one line "nichts Neues", no branch, no check. Otherwise
  `build.py check`, a commit (red too) and branch `auto/sv-<YYYY-MM-DD>`; a second run the same day starts from
  main again and moves the day's branch; only the newest 5 `auto/sv-*` stay. A block `Spielstand vom ...` in
  `amisia-data.txt` (kept under every later build report, above the wago.tools line) names branch, commit, the
  check (red: its first failing lines), what is new against main per archive (new and changed entries: items,
  item sources, quest and NPC names, observed quests, quest items, quest tags, entrances, trainers, kills) and
  the changed files. A file without `AmisiaDB` or one the build's parser refuses is a line in the block, not a
  crash. `--force-sv` takes it over now; off: `~/addons/_auto/amisia-sv.off` or `AMISIA_AUTO_SV=0`; `--sv FILE`
  for another file. Before the triggers, a report about a client build whose data main has by now is replaced
  by one line saying so.
- Trigger D (D-211), before C and under the same conditions (A and B built nothing, no client build waits): at most
  once a day (`DAILY`; state in `~/addons/_auto/amisia-sources.json`) `build.py sources` in the main checkout (it
  writes only to `~/addons/_cache`). Its summary lines say per source how many files came new and the revision.
  No file new and every revision that of the last build: one line "nichts Neues". Otherwise (a first run and caches
  refreshed by hand build once) `build.py data` in the worktree detached at main, `build.py check`, a commit (red
  too) and branch `auto/sources-<YYYY-MM-DD>` (the newest 5 stay); no generated file changed: one line. When `data` itself
  broke off (no branch), the next day tries the same revisions again. AllTheThings and QuestieDB come in the same run
  (D-262); when it fails and one of them came new, `build.py sources --back` brings the copy before back, the next run
  builds the other sources without it (state `hold`), and a day later it is tried again. A block
  `Offene Quellen (täglich, ...)` at the end of `amisia-data.txt`, kept under every later build report, names the
  branch, the check and the new files per source. `--sources-now` runs it now; off: `~/addons/_auto/amisia-sources.off`
  or `AMISIA_AUTO_SOURCES=0`.
- Step E (F-344, D-253), after the triggers, from 6 o'clock (`PC_HOUR`) and at most once a day (state in
  `~/addons/_auto/amisia-pc.json`): the newest `auto/*` branch whose commit says "Prüfung grün" goes into the release
  folder `~/addons/_release/Amisia` (`git archive` of the addon folders, as `tools/release_addon.sh`; Syncthing sends it
  to the PC), with its commit in `.amisia-commit` (`release_addon.sh` writes it too). Nothing when the branch lacks the
  newest tag `v*` (a release is newer) or when its addon files outside `Data/` differ from the marker's commit (else from
  the last tag): no untested code with the data, and a session's test copy stays. Never a push, a merge or a release.
  The block `Auf dem PC (...)` of `amisia-data.txt` says what was copied or why not, with Amisia's errors from the
  game. `--pc-now` runs it now; off: `~/addons/_auto/amisia-pc.off` or `AMISIA_AUTO_PC=0`.
- After every automatic build `tools/build_diff.py` compares main's build with the new one: its first lines
  ("new in this build") go to the end of `amisia-data.txt`, the whole report to
  `~/addons/_auto/amisia-data-diff.txt`. Not into the branch: the report is rebuilt any time with
  `build.py diff OLD NEW` from the tables on disk, and the branch is merged into main, where a report per
  build would only pile up.
- `diff [OLD NEW] [--out FILE]` (`tools/build_diff.py`, D-103): the client tables of two builds on disk (each
  table the file of exactly that build with the most rows of the three places; default: the build of the
  data on main against the newest on disk), rows matched by ID; a field counts as changed only when both
  builds have the column and the values differ, numbers within a relative 1e-5 (ItemSparse 1.60.1.70862
  against 70888: 8760 rows differ as text, 16 as numbers). Sections: items (new by quality and slot, the
  best 25 listed, removed, changed with the fields and old -> new), quests (QuestV2 ids, names where
  `Data/QuestData.lua` knows them), dungeons and raids (`Map` InstanceType 1/2), bosses
  (`DungeonEncounter` with their map), the dungeon finder (`LFGDungeons`), flight points (`TaxiNodes`),
  the spells of professions (`SkillLineAbility` of `SkillLine` categories 9 and 11) and of talents
  (`TraitDefinition`) that are new or whose rows in Spell, SpellName, SpellMisc or SpellEffect changed
  (the first 15 listed), and every table's counts. A table only one build has is named, not compared.
  `--short` prints the head only.
- Before the test list `release` says what to do in the game: a full restart of WoW when the TOC's file
  list changed or a file under `Amisia/Media` is new since the last release (the client reads both only
  at start), otherwise `/reload`.
- `testlist` prints the German check list for the user from `docs/FEATURES.md` (`tools/features.py`):
  every feature with status `gebaut` and no `Braucht:` line, grouped by version, newest first, each
  check as `- [ ] ...`. `--all` adds the features that need a group, guild or raid under
  "Erst nach dem Start (Gruppe/Gilde/Raid)". `--out FILE` writes it instead of printing.
- `tested F-001 [F-002 ...]` sets the `Status:` line of those entries to `im Spiel geprüft (YYYY-MM-DD)`
  with today's date (`--raid`: `im Raid bewährt (YYYY-MM-DD)`) and touches nothing else; an unknown id
  changes nothing and exits 1. Commit the file afterwards. The format of the file stands at its top;
  `tools/tests/test_features.py` checks it.
- `errors [--sv FILE] [--all]` reads the error catcher's SavedVariables (default
  `~/addons/_SavedVariables/!BugGrabber.lua`, synced from the PC, read only) in the same sandbox as
  Amisia's (`build_scan.run_sv`) and lists the errors whose message or stack names Amisia: count,
  file:line (Amisia's own frame first), the first line of the message, session and time
  (`tools/game_errors.py`). `--all` lists every addon's errors. A file that does not parse gives
  "Fehlerdatei nicht lesbar" and exit 1. `check` ends with a note "Fehler aus dem Spiel: N" when the
  file holds Amisia errors (never a failure); a missing file says nothing.
- `perf [--sv FILE] [--rows N]` reads the measurements of `/amisia leistung` (F-184, D-116) from Amisia's
  SavedVariables (default `~/addons/_SavedVariables/Amisia.lua`, synced from the PC after a logout, read
  only) in the same sandbox (`build_scan.run_sv`) and prints the saved runs newest first
  (`tools/perf_report.py`): a head per run (when, kind, duration, how it ended, Amisia's version, the client
  build, game, the instance types met, frames and fps, combat, Amisia's ms per second and per frame in %
  of 16.7 ms, calls, calls over 5 ms, garbage per second, memory, the load of files and login steps, the
  data built) and its rows by own time: ms, calls, ms per call, longest call, calls over 5 ms, KB, ms with
  the measured calls inside, label (`--rows`, default 20). Every field is read defensively; a file that
  does not parse gives "Datei nicht lesbar" and exit 1, a file without measurements says so.
- `snapshots` draws every page and side window into PNGs with a contact sheet (`tools/ui_layout.py
  snapshots`, below); default folder `/tmp/amisia-snapshots`.

### luacheck

`.luacheckrc` in the repo root: Lua 5.1, the client globals the addon reads (`read_globals`), the
globals it writes (`AmisiaDB`, `SLASH_AMISIA1`, the compartment callbacks,
`SlashCmdList`, `StaticPopupDialogs`). A new client API in the code needs its name in
`read_globals`. On the N100 luacheck 1.2.0 runs from the Debian packages unpacked without root into
`~/.local/luacheck` (`apt-get download lua-check lua5.1 liblua5.1-0 lua-filesystem lua-argparse`,
`dpkg -x` each into that folder) through the wrapper `~/.local/bin/luacheck`. GitHub Actions
installs `lua-check` with apt.

## ui_layout.py: UI snapshots and layout rules

Small visual bugs (a cut-off label, a button 2 px over a list, a chip narrower than its word) are
caught before the game. The test stub (`tests/wow_stub.lua`) keeps every frame it makes with
its parent, anchors, size, text, font object and atlas; `tests/uidump.lua` hands that tree
over as JSON; `tests/ui_scene.lua` is the world the shots show (an officer's raid with loot,
rolls, awards and soft-reserves, a level 24 priest with professions). `tools/ui_layout.py` solves
the anchors, checks the rules and draws.

```
python3 tools/build.py snapshots [--out DIR] [--compare DIR] [--scale N] [--mono] [--only REGEX] [--jobs N]
python3 tools/ui_layout.py rules [--locale deDE] [--only REGEX] [--jobs N]
python3 tools/ui_layout.py red [--write]
```

- Shots: every registered page in the raider, officer and expert view (with the gear page's views,
  the raid log's bench and Discord view, the soft-reserve views and the professions' camp, favor and
  recipe views, `S.STATES` in the scene), plus the roll window, the award dialog, the soft-reserve
  window, the gear window and the self-test window, each at the window's real size.
- `snapshots` writes `<view>-<shot>.png` (frames as boxes: red buttons and chips, edit boxes, pickers,
  lists, scroll frames, check boxes and arrows in their own colours; atlases outlined and named;
  text in its colour at the font object's size, each character at its estimated width, so a text
  wider than its box shows; whatever a rule found framed in red), `<view>-<shot>.boxes.json` and an
  `index.html` contact sheet with the findings under each shot. `--mono` draws text in a fixed 0.6 em
  grid. Not committed (they would change with every layout change).
- `--only professions` takes only the shots whose name matches (seconds instead of minutes; compare it with a run of the same filter, the
  states before a shot differ otherwise); `--jobs N` runs the views side by side, 2 by default (each process holds 1-2 GB).
- `--compare DIR` reads the `.boxes.json` of an earlier run and names the shots whose layout boxes
  (kind, rectangle, text, atlas, font) changed: run it before a refactor, again after, and expect
  "no layout box changed".
- Rules (`rules`; `build.py check` runs them; exit 1 on a finding):
  - **bounds**: every visible frame, texture and text lies inside its page (the content inset) or
    its window. The client template's own parts and the side tabs are left out.
  - **overlap**: no two visible interactive widgets (buttons, chips, edit boxes, check boxes,
    pickers, lists, arrows, scroll frames, row buttons) overlap unless one holds the other.
  - **text**: a one-line text fits its width (a font string held by two anchors or a set width);
    the label of a button or chip stays inside it; wrapped text with a fixed height fits it. Cells
    of list rows may end in the client's ellipsis (the tooltip shows them whole).
  - **minwidth**: every button and chip is as wide as its text plus `ns.Theme.CHIP_PAD` (8 px) on
    both sides (`W.FitChip` sizes one so).
  - **atlas**: only atlases of `ns.Theme.ATLASES` (the style allow-list) are used.
  - **nav**: every visible page opens and has its row inside the side bar (a page of the open group scrolled
    out of the bar is enough when it is listed; the open page needs its row, D-68).
  - **grid**: every page is built with the page scaffold `W.Page` (UI/Widgets.lua) and keeps its
    measures (`ns.Theme.LAYOUT`): the head row at the page's top and 22 high on every page; what a
    band (a row of controls, a line of text) holds sits centred on it; hint lines and footer lines
    in the hint font, a line 6 px in from the edge; column heads 18 high in the gold head font; the
    footer ends at the page's bottom and nothing of the content reaches into it; every empty state
    (`W.EmptyState`) is placed by the scaffold (`p:Empty`). The scaffold tags its parts
    (`layoutRole`, `layoutBand`), `tests/uidump.lua` hands the tags over.
  - **red** (D-67): a page shows no more red buttons and chips than its budget in
    `tools/ui_red_budget.json` (the target is one per view). A row action waiting for the mouse
    (`W.RowAction`, alpha 0) does not count, nor does the window's head. `ui_layout.py red` lists
    every page's count against its budget; `red --write` lowers the budget to the counts and adds new
    pages, never raises one (a higher count is a decision: edit the file by hand and say why).
- Text widths are estimated (`tests/textwidth.py`, shared with the stub's `GetStringWidth`):
  per-character advances close to Friz Quadrata, on the safe side, times the font object's size
  (Arial Narrow faces narrower), times the locale's factor. `LOCALES` in `ui_layout.py` holds the
  locales the rules run in (German now; English joins with its strings and factor).
- `UI/Theme.lua` holds the design tokens the rules and the widgets share (sizes, gaps, paddings,
  fonts, colours, the atlas allow-list, `LAYOUT` for the page scaffold); `W.Row`, `W.Column`,
  `W.Grid` and `W.FitChip` in `UI/Widgets.lua` lay out chip rows, headers, settings rows and cards.
- Every page is a `W.Page`: `p:Bands{ "row", "line", ... }` (the head row first), `p:Place(i, left,
  right)` (controls and texts centred on a band, left from the left edge, right up to the right one,
  `{ fs, fill = true }` takes the room left), `p:Line(i)`, `p:Columns(cols)` with `W.Cells(row, cols)`,
  `p:List`, `p:Detail` (the inset beside a split list), `p:Empty`, `p:BottomRow(left, right)`,
  `p:Footer{ "hint", "data" }` and `p:Bottom()` (where the content ends). Views a page switches
  with chips are `W.Page(page, { view = true })` with the same methods. A new page uses it, or the
  layout rule `grid` fails.
- The page scene also opens the mage scrolls (`scrolls`, by command), so its layout is checked too.

Tests: `tools/tests/test_ui_layout.py` (each rule on a made-up tree, the anchors, the drawing and
the comparison) and `tests/test_layout_helpers.lua`.

## Addon layout

Five addon folders (F-202, D-130; F-228, D-158; F-253, D-187), each with its TOC `<folder>.toc` and the classic TOCs at its root:

- `Amisia/`, the core: `Core/` (registry, lazy data, core, names, chat queue, comm, trust, version, minimap button,
  selftest, performance), `Raid/` (the raid part: recording, materials, awards, rolls, soft-reserves, loot lead,
  raid log, bench, sync, raid text, need, lineup, calendar, points, bank, alts), `UI/` (theme, widgets, main window,
  search, loot toast, the raid pages and windows) and the pages overview, settings, about and feedback,
  `Locales/Locale.lua` with `enUS_core.lua`, `enUS_selftest.lua`, `enUS_raid*.lua` and `enUS_forever.lua`, plus
  `Media/` (every texture, also the modules') and `LICENSES/`; on Forever only (camelot lines): `Collect/` (item
  scan, collector, drops and their guild exchange, quest XP), `Gear/Gear.lua` (the item library), professions, mage
  scrolls, duels, the page tools, `UI/ItemKit.lua` and the `Data/*` several parts read.
- `Amisia_Gear/`, the module "Amisia: Ausrüstung" (WoW Forever only): `Gear/` (module, BiS, play style, model,
  comparison, catalog, enchants, guild wishes, items without source), the gear and planner pages, doll and slot
  card under `UI/`, its `Data/*`, `Locales/enUS_gear.lua`.
- `Amisia_Dungeons/`, the module "Amisia: Dungeons & Raids" (WoW Forever only): `Dungeons/Module.lua`, `Gear/`
  (dungeons, runs, run times and timer, the quests' facts the dungeon quests read, map and map pins, routes, dungeon
  bar and notes, group quests), the pages dungeons, raids and map, its `Data/*`, `Locales/enUS_dungeons.lua`.
- `Amisia_Talents/`, the module "Amisia: Talente" (WoW Forever only): `Talents/Module.lua`, `Gear/Talents.lua`, the
  talent page, `Data/TalentData.lua`, `Locales/enUS_talents.lua`.
- `Amisia_Quests/`, the module "Amisia: Quests" (WoW Forever only, needs Dungeons & Raids, off by default, F-253):
  `Quests/Module.lua`, `Gear/` (quests, quest items to clear away and their window, quest start), the quest page,
  `Data/QuestData.lua`, `Data/QuestItemData.lua`, `Locales/enUS_quests.lua`.
- `Amisia_Auras/`, the module "Amisia: Auras" (WoW Forever only, off from the start, F-393): own icons and bars for buffs, debuffs and cooldowns.
- `Amisia_Professions/`, the module "Amisia: Berufe" (WoW Forever only, on from the start, F-370): the pages Berufe and Schriftrollen, crafters, orders,
  cooldowns, route, needs and prices, with `ProfessionData` and `MageScrollData`; what every part needs of the professions is the core's `Gear/ProfBase.lua`.
- `Amisia_Characters/`, the module "Amisia: Charaktere" (WoW Forever only, on from the start, F-292, F-293):
  `Characters/Module.lua`, `Gear/` (the collector of the own characters, who has which item), its three pages,
  `Locales/enUS_characters.lua`; no generated data.

A path inside its folder is unique over the six ("Raid/Awards.lua" is one file). Each TOC loads its files in
dependency order; `build.py check` fails when a file is missing from its TOC or stands in two folders. The client
loads the core, then Ausrüstung, Dungeons & Raids, Talente, Quests, Charaktere; the bodies run in that order once all are there (D-128).

### Modules (modules.py, F-202, D-130, D-158)

Every addon file belongs to the core or one of the modules (Ausrüstung, Dungeons & Raids, Talente, Quests, Charaktere), by the folder
that holds it; `tools/modules.py` reads the TOCs (`files`, `module_of`, `path_of`), names each part's first file
(`FIRST_FILE`) and where each generated data file stands (`DATA_HOME`, `data_file`, `data_toc`; F-228), and holds
the check that the core calls no module and the modules call each other only guarded (the rule in
`modules.check()`), run by `tools/tests/test_module_deps.py`.

```
python3 tools/modules.py            every forbidden reference, one line each (exit code 1 if any)
python3 tools/modules.py files      the files of each part in TOC order
python3 tools/modules.py symbols    the ns symbols each part defines
```

`tests/run.py` loads the core's files, fires `ADDON_LOADED` "Amisia", then each module's files (in a namespace of
its own, which its `Module.lua` points at the core's) and its `ADDON_LOADED`, as the client does; the stub's
`C_AddOns` answers for the modules (`STUB.addons`). A Lua test with a line `--[[without gear]]` (or
`dungeons`, `talents`) runs without that module's folder; `tests/test_without_gear.lua`, `test_without_dungeons.lua`
and `test_without_talents.lua` open every page and window that way (`tests/module_scene.lua`). A test reads or loads
an addon file by its path inside its folder with `ADDON_FILE("Gear/Map.lua")`; `ADDON_TOCS` lists the parts' TOCs.

### Lazy data

The big generated files (`GearData`, `GearNoSource`, `GearWeights`, `MapData`, `QuestData`, `QuestItemData`, `ProfessionData`, `TalentData`, `MageScrollData`, `RaidCheckData`, `RaidBuffData`, `ScanDone`)
hand their table to `ns.LazyData("KEY", [=[ return { ... } ]=], N)` as text (`tools/lua_data.py`:
`lazy()` in the generators, `eager()` and `load()` for the tools and tests that read a data file;
N is the generator's count of entries; the long string's level is 1 at least, as Lua 5.1 refuses a
`[[` inside a level-0 one). `Core/LazyData.lua` keeps the text and builds the table the
first time `ns.Data("KEY")` (or a read of `ns.KEY`) asks for it; `ns.HasData` and `ns.DataSize`
answer availability checks without building anything; assigning `ns.KEY` (a test fixture, or nil)
replaces what waits; `ns.DropData` lets it go. Consumers read through `ns.Data`, checks use
`ns.HasData`/`ns.DataSize`, so a login, the settings page or the page list build none of them.

```
python3 tools/load_cost.py [--eager] [--files N] [--locale enUS] [--sv FILE]
```

measures in the test stub what each data file costs to load and what the addon load and login cost,
then each table's first use; `--eager` adds the numbers with the tables built at load (as before).
First it lists what every TOC file holds after it loaded, grouped (code, English texts, lazy data
texts, data tables, saved data) with the `--files` biggest (default 25); `--sv` loads a SavedVariables
file as the client does and shows its cost before and after the scan trim at login.
On 2026-10-07: data files 30 ms and 4.3 MB of tables at load before, 5.5 ms and 1.5 MB of text now;
the whole addon load 98 ms and 8.3 MB of Lua memory before, 59 ms and 5.7 MB now; nothing is built at
login; the first use costs 13 ms (gear), 4 ms (quests), 1-2 ms (map, professions, talents).
On 2026-10-08 (`--files`): of 6.36 MB the addon held at load, 3.9 MB were code, 1.8 MB lazy data
texts, 0.75 MB data tables (GearWeights 559 KB of them) and 16 KB English texts (a German client loads
no English). GearWeights is lazy now and `lazy()` compacts the table's text (`lua_data.compact`: no
indentation, no blank next to `, ; { } ( ) [ ] =`; strings, comments and line breaks stay, so a diff
still shows one entry per line; the tables are the same): 1.72 MB of lazy texts became 1.41 MB, the
addon load 6.36 -> 5.62 MB (stub, without the scan marker of 0.23 MB, which goes after the trim).

### Guild bank needs, pledges and log

`Raid/BankNeeds.lua`, `Raid/BankLog.lua` and the four views of `UI/Pages/Bank.lua` (Bestand, Bedarf,
Protokoll, Text; `/amisia bank [bedarf|protokoll|text]`; the page is for everyone, its editors only
for the officer view).

- Needs travel by addon message, not as a pasted text: they change often and members must see them
  without anybody pasting. `GN <rev> <part> <parts> <set by> <id:min:target,...|->` (8 needs per
  part) goes to the guild a moment after an officer's change; receivers take it only from a verified
  officer (Trust.lua: the sender as the server names it, its rank from the roster) and only with a
  newer `rev`; a list with a part missing is not taken. `GQ <rev>` after the login: officers with a
  newer list answer by whisper, members answer an asking officer with their own pledges.
  `GP <itemID> <count> <epoch>` is a pledge (0 takes it back), first-hand only; it lasts
  `bank.pledgeDays` (7) on each client. An officer's tick on someone else's pledge is local.
- The log: when the guild bank opens, every tab the character may view and the money log
  (`QueryGuildBankLog(MAX_GUILDBANK_TABS + 1)`) are queried one after another and read on
  `GUILDBANKLOG_UPDATE` (or after 3 s). The client gives years, months, days and hours ago; an entry
  read at R with h hours ago lies in (R - (h+1) h, R - h h], months count 30 days, years 365, and a
  month-old entry gets three days of slack. Dedupe: same tab, kind, name, item, count (copper) and move
  tabs with overlapping windows (one minute of slack) is the same entry; one to one per read, so two
  equal deposits in an hour stay two; a match narrows the window. Limits: an entry that left the
  client's short log while an identical one came in within the same hour reads as the old one; a
  renamed or deleted character counts as another name. Kept: `bank.logDays` (90) and 1000 entries.
- Export lines (new, nothing old changed): `BQ <itemID> <min> <target|0> <set epoch> <set by>` (item 0:
  the list is empty now), `BP <itemID> <count> <epoch> <name>`, and
  `BT <from> <to> <tab|0> <kind> <itemID|0> <count|copper> <tab1|0> <tab2|0> <name>` for each log
  entry no export carried yet. (The site that kept the needs list and merged the log is gone, D-251.)

## client_tables.py and fetch_tables.py: where the client tables come from (D-101)

```
python3 tools/build.py tables [--version 1.60.1.70888] [--tables T ...]    # = tools/fetch_tables.py
python3 tools/fetch_tables.py [--version V] [--product wowf] [--tables T ...] [--locale deDE] [--retry-missing]
python3 tools/fetch_tables.py --latest                                       # only print the newest build (one request)
python3 tools/client_tables.py [--out DIR]                                   # show the choice
```

- Three folders hold client tables, each file `<Table>.<build>.csv` (wago.tools' name; `<Table>.csv`
  counts as the oldest): `~/addons/_wago` (the PC's export, `export_db2.ps1`, Syncthing), `~/addons/_cache/wago`
  (wago.tools' CSV exports, `fetch_tables.py`) and AllTheThings' copies in `~/addons/_cache/att/.config/.wago`
  (four tables). None of them is committed.
- `client_tables.choose(table)` takes the file of the highest build; at the same build the one with more rows
  (the PC's export lacks the rows of sections the client keeps encrypted: `Map`, `DungeonEncounter`,
  `AreaTable` of the new dungeons); a file without rows only when no file of the table has rows; a last tie
  goes to the export. `chosen_dir()` lays the choice out as links in `~/addons/_cache/wago_chosen` (one
  `<Table>.<build>.csv` per table, `chosen.txt` with the report, `.rows.json` the row counts it keeps), and
  every builder reads that folder when it gets no `--wago`; `--wago DIR` still wins. A line `WARNING` in the
  report means an older copy has more rows than the newest: look before the data ships.
- `client_tables.TABLES` is the one list of tables: read from `$RequiredTables`, `$OptionalTables` and
  `$TalentTables` of `export_db2.ps1`, so the PC's export and the fetch ask for the same tables
  (`tools/tests/test_client_tables.py` checks that every builder's tables are in it).
- `fetch_tables.py` is the only tool that may talk to wago.tools, and only along the two routes the site's
  robots.txt and llms.txt allow programs (read 2026-11-10): `/api/builds/<product>/latest` for the newest
  build and `/db2/<Table>/csv?version=<build>` (`&locale=` optional). `check_url` refuses every other URL
  before it is asked for. GET only, one request at a time with 2 seconds between, a timeout, the User-Agent
  `Amisia-build-tool/1.0 (tools/fetch_tables.py ...)`. A table file that is there and no error answer is
  never asked for again; an error answer (JSON with `errors`, an HTML page, an empty body, another status)
  is never saved and is reported; "Table not found" goes into the manifest and is not asked for again
  (`--retry-missing`). The manifest `_fetch.<product>.<build>.json` in the folder holds product, build,
  date, per table rows and bytes, and the tables the site does not have (for `wowf` 1.60.1.70888:
  `JournalInstance`, `JournalEncounter`, `JournalEncounterItem`, `JournalEncounterCreature`,
  `ItemRandomProperties`, `ItemRandomSuffix`, `SkillTiers`, `TraitNodeXTraitCond`).
- `--latest` asks only `/api/builds/<product>/latest` and prints the build (exit 1 with the reason when the
  answer holds no build); `tools/auto_data.py`'s daily look runs it (D-103).
- `TaxiNodes` (flight points, `build_map.py`) and `QuestV2` (quest ids, `build_diff.py`) joined the list on
  2026-11-10; for 1.60.1.70888 they came from a probe fetched by hand the same way (same manifest form) and
  were taken over into `~/addons/_cache/wago` without a new request.
- English only: the string columns the builders read are English names (`Name_lang`, `Display_lang`, ...);
  the PC's export is English too, and no builder reads a German name from a table (German names come from
  the game itself, except DungeonEncounter, Map, LFGDungeons and AreaTable in deDE: D-104, D-109).
  `--locale deDE` writes `<Table>.<build>.deDE.csv`, which the chooser leaves out.
- Never from wowhead.com or foreverchanges, never data of other addons (D-03, D-04).

Tests: `tools/tests/test_client_tables.py`, `tools/tests/test_fetch_tables.py` (no network: the URL guard,
error answers, no second download, the manifest, the build from a canned `/api/builds` answer, the pause,
`--latest`).

## build_scan_archive.py: the scan archive and the trim marker

```
python3 tools/build_scan_archive.py [update] [--sv FILE...] [--wago DIR] [--archive FILE] [--marker FILE]
python3 tools/build_scan_archive.py marker
```

`AmisiaDB.scan` (the item lines of `/amisia scan` and the collector, the collector's notes, the random
suffixes) only exists to reach the N100. It made the SavedVariables 2.3 MB and cost about 7 MB of Lua
memory at every login, so it is kept here for good and the addon lets go of what is kept.

- `update` (the first step of `build.py data`) joins the scan of the SavedVariables (`--sv`, default
  `~/addons/_SavedVariables/Amisia.lua` and an installed Forever client's file) into
  `tools/scan_archive.json`: an item line of the file replaces the archive's (the file is newer), notes
  and suffixes join, nothing is dropped. With `ItemSparse` in `--wago` the ids the client knows are
  kept too (ranges). `updated` changes only with the content. Committed (2.5 MB, about 480 KB in git):
  after the addon trimmed its file, the archive is the only copy, so commit and push it.
- Then it writes `Amisia/Data/ScanDone.lua` (lazy `SCAN_DONE`, also `marker` alone): a stamp,
  `I` per archived item `<step>.<hash of the line>`, `S` per item with notes `<step>.<hash>...`, `C` the
  client's ids as `<step>.<length>` up to `cmax`; numbers base 36, hash
  `h = (h * 31 + byte) % 1000000007` over the UTF-8 bytes (the same in `Collect/ScanTrim.lua`).
- In game `Collect/ScanTrim.lua` removes, 8 s after the login in steps of a small budget
  (`ns.SCAN_TRIM`), the item lines whose hash the marker has, the notes it has, and the retry ids the
  archive holds or the client does not know (up to `cmax`); then the marker is let go. Setting
  `tools.scanAutotrim` (default on), `/amisia scan aufräumen` (`cleanup`) at once with a report.
  The scan's progress (`next`, `from`, `to`) and the suffixes stay. The file shrinks at the next logout.
- `build_gear.py`, `build_dungeons.py` and `build_bis.py` read the archive under the files
  (`--scan-archive`, `""` for none); `build_scan.collect` hands items and notes in id order, so the
  trimmed file builds the same `GearData.lua` and reads the same scan (`tools/tests/test_scan_archive.py`
  runs that round trip with the real files when they are there).

The scans by id (D-104; `Collect/ScanQuests.lua`, `ScanNpcs.lua`) ride along: `scan.quests` and `scan.npcs`
of a file go into the archive keys `quests`, `quest_none`, `npcs`, `npc_empty`, per language (`loc` of the
scan; a German title never replaces an English one), the file's line winning, an id named later leaving the
empty ranges. The keys stand in the file only once there is a scan. The marker gets `QL`/`NL` (per language
`<step>.<hash>` of the lines) and `QE`/`NE` (the ids without an answer, `a-b,c`), also only then, and the trim
takes exactly those out of `scan.quests`/`scan.npcs` (their progress stays). `id_scans(archive, dbs)` hands
the builds `{quests: {loc: {id: {title, level, qlevel, tag, group, obj, rewards, choices, money, xp}}}, npcs:
{loc: {id: {name, sub, rank, kind}}}, npc_empty}`: `build_dungeonquests.py` and `build_gear.py` take quest levels
where the data has none (and `build_gear.py` the type for `QT` and, from lines of layout 2, the reward and choice
items as quest sources, D-107), `build_dungeons.py` boss NPC ids, `build_scan_lists.py` the names. A quest line of
layout 2 (2.74.1, only where the probe found the reward functions) ends in four more fields: rewards ("2001,2002*5"),
choices ("3001,3002"), money in copper, XP; `quest_fields` gives an older line empty ones.

Measured 2026-10-08 with the file of 2026-10-07 (2.24 MB; stub, lupa, `tools/load_cost.py --sv`): the
addon load with it 10.5 MB of Lua memory (the addon alone 6.4 MB, so the file cost about 4 MB here),
after the trim at login 6.6 MB. The trimmed table written back is 6 KB instead of 2.4 MB, and a login
with it costs 20 KB over the addon alone.

## build_scan_lists.py: what the scans by id ask, and the names they found (D-104)

```
python3 tools/build_scan_lists.py [--wago DIR] [--sv FILE...] [--scan-archive FILE] [--data DIR]
```

- `Amisia/Data/ScanLists.lua` (lazy `SCAN_LISTS`): `Q` every quest id of the client table `QuestV2` (ranges
  `<step>.<length>`), `NA` phase A of the NPC scan: every NPC id the data files name (DungeonData, BisData,
  QuestData givers, GearData rares, mobs and vendors, MapData `U:` points; `<step>,<step>`), `NB` phase B: the
  ids from `FOREVER_MIN` (200000) up in clusters no more than `GAP` (1000) apart, each padded by `PAD` (250).
  For 1.60.1.70888: 6626 quests, 2133 NPCs (quest givers 1423, map points 357, bosses 269/231, mobs 191, rares
  155, vendors 110), phase B 11 ranges with 34814 ids.
- `Amisia/Data/ScanNames.lua` (lazy `SCAN_NAMES`): `L = {deDE = {Q = {[quest] = title}, N = {[npc] = name}}}`,
  every language but English (the data has those); the addon shows them where the data has only the English
  name (`ns.ScannedQuestTitle`, `ns.ScannedNpcName`: quest titles the client has not loaded, boss names on the
  page Dungeons, quest givers). Empty until the first scan.
- Boss NPC ids: `build_dungeons.py` (`boss_npcs_from_scan`) gives a boss without an NPC (`npcs` 0) the
  scanned NPC whose name is the encounter's name in the scan's language: the order's own name for an English
  scan, `DungeonEncounter.<build>.deDE.csv` (`build.py tables --tables DungeonEncounter --locale deDE`, in
  `~/addons/_cache/wago` or `~/addons/_wago`) for a German one; of several, the nearest to the dungeon's other
  bosses. NPCs the scan never asked count with the names of the guild's observed kills (`add_drop_names`,
  `tools/drop_obs.json` `npc`, deDE; D-193: Lady Illucia Barov). The client names tooltips only in its own language, so without that table a German scan cannot
  match. Rares without an encounter (the Drowned City's Gill, Umbra, Zin'aka) have no German name in any
  table: they need an English client or a sighting.

## build_scan.py: the SavedVariables in Python and the drop archive

```
python3 tools/build_scan.py [--sv FILE ...] [--archive FILE]
```

First a library of the data builds: `load_sv` runs an Amisia SavedVariables file in a sandbox, `collect` gives the
item scan, the collector's notes and the raid sessions, `collect_observed` the source collector's records (own values,
heard ones only where two accounts agree). As a program it is the step "drop archive" of `build.py data` (F-187, D-119;
before `build_bis.py`, which reads the archive): the addon records every boss kill whose loot window a guild member
opens (no player names); the own records of the SavedVariables (`drops.k` with `mine`, D-153; default
`~/addons/_SavedVariables/Amisia.lua` when it is there) go into `tools/drop_obs.json` (committed) and stay there for good: one kill per
id, items at their larger count, the smaller origin, the earlier day. `build_bis.py` reads it for the drop rates
(`ns.BIS.O`), `build_dungeons.py` for boss names. It writes nothing else (until 2026-12-21 it also built the site's
loot tables `data/forever.js`, and `build_site_drops.py` the site's `data/drops-forever.js`; the site is gone, D-251).
A SavedVariables file that does not parse is named and skipped. No network.

Tests: `tools/tests/test_build_scan.py`, `tools/tests/test_collect_records.py`.

## att_data.py

The shared reader of AllTheThings' hand-kept WoW Forever data for `build_gear.py`, `build_map.py`
and `build_dungeonquests.py`: the folder `.contrib/.db/forever` of
https://github.com/ATTWoWAddon/AllTheThings, MIT licence (Copyright (c) 2026 AllTheThings WoW Addon;
the licence text ships in `Amisia/LICENSES/AllTheThings-MIT.txt`, approved by the user on
2026-10-06).

- `--refresh-att` (on each of the three builds) downloads through the GitHub API (the token of `gh`)
  into `~/addons/_cache/att`, outside the repo, with the commit in `COMMIT`: the Forever dungeons
  and zones, the Classic folders not yet moved (`zzOLD/01 - Dungeons Raids`, `zzOLD/02 - Outdoor
  Zones`; gone since ATT's commit of 2026-11-05, which moved them into the Forever folders), world drops,
  PvP gear, crafted items, the map and race constants, the item export
  `.config/exports/ItemDB.lua`, the client tables `UiMapAssignment`, `AreaTable`, `ContentTuning` and
  `SkillLineAbility` ATT ships, and for `build_professions.py` the recipe lists
  `.config/structures/` and `profession db/` (that build reads them itself, `load()` does not).
  Since ATT's commit 212110ee83 (2026-12-15) the gathering objects stand in `professions/<profession>.lua`
  (`profession(MINING, {...})`, the items of a vein as `sym = gather(...)`): `load()` reads that folder last, only for
  the gathered items and their zones; the Merchant's Favor vendors stand in `expansion features/trade logistics.lua`
  (`read_favor_vendors`). The commit no longer has `.config/structures/`; `refresh()` never removes a file under a
  folder whose name starts with a dot, so the copy of the earlier commit stays in the cache and still gives the
  trainer tiers.
- `ATT_CACHE` (every builder's default download) is `$AMISIA_ATT_CACHE` when set, else `~/addons/_cache/att`;
  `build.py data --att DIR` sets the variable for all its steps.
- Two forms of the files are read (tests on both): the older one (`root(ROOTS.Instances, inst(63, {...}))`,
  `["zone-text-areaID"]`, bracketed keys) and the one since 2026-11-05 (`instanceroot(63, {...})`,
  `zoneTextAreaID`, plain keys, `maproot(MAP.X, {...})` naming one map, the race lists of class quests
  such as `ALLIANCE_PALADINS` from `.config/constants/races.lua`, run before the data files). The
  Skyborne are the races 9 (Alliance) and 10 (Horde) of a mask (D-298); a blacksmith or engineer
  specialization (`ARMORSMITH`, `GNOMISH_ENGINEERING`, ...) counts as its profession. `qs` is the item
  that starts a quest; `qi`/`qis` are items it hands out (no start). A quest's `items` (F-173) are the items it
  works with: its own provider items, `qi`/`qis` and the provider items of its `objective(...)` entries (a
  `providers` list too, objectives inside plain groups; never a nested quest's, never a kill objective). An NPC under a profession in the
  header PROFESSIONS (`n(PROFESSIONS, { prof(ALCHEMY, { n(4611, ...) }) })`) is a trainer: its record gets
  `profs`, the set of those professions (`build_professions.py` writes them as `TR`). Raids ATT keeps commented out
  (Molten Core, Blackwing Lair, Zul'Gurub, Ahn'Qiraj, Naxxramas in the 2026-11-05 data) are not read.
- Symbolic links (`sym`), resolved once every file ran (`resolveSyms`): a vendor whose list is
  `SymSelector.select("CLASSIC_PVP_ALLIANCE")` takes the groups of the header that names itself with
  `symselector=SymSelector.CLASSIC_PVP_ALLIANCE` (`pvp/pvp gear.lua`), then `pop`, `find` and `exclude` by
  `headerID`, `itemID` or the slot filters `NECK_F`, `FINGER_F`, `TRINKET_F`, `CLOAK_F` (the item export's
  `inventoryType`): Captain Dirgehammer and Captain O'Neal, the Alliance rank quartermasters. Any other sym
  (`select` by item or NPC id, `sub`, `isnt`, a selector outside the folders read) adds nothing (`syms`: resolved,
  dropped). An item's `minReputation` (`{2747, REVERED}`, `{510, 9000}` in reputation points; a faction constant
  without a number is left out) is `item_rep`.
- Client tables (wago.tools CSV downloads) are read as `<Table>.csv` or `<Table>.<build>.csv`, the name
  wago.tools gives them (`UiMapAssignment.1.60.1.70235.csv`); of several builds in one folder the newest
  counts (`wago_csv()`). Which folder a build reads: `client_tables.py` (the newest copy of each table).
- The files are a Lua builder language. They run in a sandbox (lupa without its python bridge, an
  environment of a few safe functions, no `io`, `os`, `load`, `require`, `debug`) with stand-ins
  that only record what they are given. ATT's preprocessor (`-- #if SEASON_OF_DISCOVERY` ...) is
  applied first with the Forever build's tags; timelines decide what is in Forever 1.60.1 (an
  addition with Cataclysm or only in the 1.15 Era/SoD branch is not). Names come from the comments.
- Out comes one neutral form (see `load()`): quests (minimum level, faction, classes, givers with
  points, start object or item, pre-quests, rewards, zone, dungeon), NPCs (name, title, points,
  zone, faction, kind: boss, rare, vendor, giver, mob), boss and rare drops, zone drops with their
  mobs, vendor stock, world drops, PvP gear per faction, crafted items per profession, gathered items
  (`gathered`: herbs, ore, gems, leather, fish with their zones; `appendAllGroups(...)` joins all its
  lists, the nodes first), the items of the export, instances (name, area id, uiMaps, entrance, instance map id), flight paths (`fp()`: the
  place from the comment, the flight master's NPC id and name, points, faction), the names of NPCs,
  game objects and items from the comments (`npc_names`, `object_names`, `item_names`), the encounters
  (`encounters`: `e(id, ...)` with its creatures, `creatureID` then `crs`; in Forever's new dungeons the
  id is the client's `DungeonEncounter` id, in the Classic ones another) and the wing of an NPC or
  encounter (`wing`: the readable name of the instance's own `createHeader` above it, "Graveyard",
  "Hordemar City (Lower)"). `boss_index()`/`find_boss()` look a boss name up in an instance (F-170,
  D-100: the encounter by the client's id, an encounter or NPC by name, a shortened name). A record of a
  Forever folder wins over the same quest or NPC in a zzOLD folder.
- What ATT does not give: a quest's own level (the minimum level stands in), NPC levels, recipe
  skill levels, spawn points of mobs it only names, measured entrances of some dungeons (the new
  ones carry the middle of their zone, which `build_map.py` does not take), and instance map ids
  of dungeons. Those come from the client tables: `UiMapAssignment` (uiMap -> instance map; Forever
  1.60.1's table holds the outdoor zones and battlegrounds only), then `AreaTable` (an area's
  `ContinentID` is the instance map for an area inside an instance; ATT gives the outdoor area of some,
  as Gnomeregan's in Dun Morogh, so those are found by the client's name of the instance). With ATT's
  `AreaTable` of 1.60.1.70170 every ATT instance but Onyxia's Lair (249 from the facts) has its id.

Tests: `tools/tests/test_att_data.py` on the hand-made fixtures `tools/tests/fixtures/att` (the older
form), `tools/tests/fixtures/att_new` (the form since 2026-11-05) and `tools/tests/fixtures/att_sym` (symbolic
links, `minReputation`).

## questie_data.py: QuestieDB's Forever data (D-157)

```
python3 tools/build.py questie      # = tools/questie_data.py [--dest DIR] [--ref master]
```

- Downloads from QuestieDB's GitHub repository (branch `master`) through the GitHub API (the token of `gh`), one
  request after the other with a pause of a second, only `data/Forever/*.lua` (the item, NPC, object and quest
  tables) and the repository's `LICENSE.md` and `PROVENANCE.md`, into `~/addons/_cache/questiedb`
  (`$AMISIA_QUESTIE_CACHE`) with the commit in `COMMIT`; files an older download had and the repository no longer
  has are removed. Never committed, never fetched by `build.py data`.
- Licence: GPL-3.0 for contributions since 2026-10-21; older content imported from Questie has no clear licence
  (its authors: "when in doubt all rights reserved", alright with copies under the GPLv3). Amisia is GPL-3.0 and
  names it with this caveat in `Amisia/LICENSES/THIRD-PARTY.md`.
- `load()` runs each file in a sandbox like the SavedVariables (`SANDBOX`: lupa without its python bridge, an
  environment holding only `QuestieLoader:ImportModule`, no string methods, an instruction budget, a chunk
  starting with ESC refused, the file and each data string `"return {...}"` in it). The field numbers come from
  the files' own key tables (`itemKeys`, `npcKeys`, ...). It keeps the weapons and armour (item class 2 and 4)
  with a source: `npcDrops`, `objectDrops`, `vendors`, `questRewards`; and for the NPCs, objects and quests they
  name: names, levels, rank, title, faction, the main zone (an AreaTable id), the quest level, required level,
  races (as A/H) and classes. `area_zones()` turns AreaTable ids into uiMapIDs (`UiMapAssignment`, up the parent
  areas), `area_names()` names the top areas (and QuestieDB's own id 1585, Blackrock Depths) so `build_gear.py`
  can place a dungeon area without an instance map by its name.
- QuestieDB has Classic ids only (items up to about 20000, NPCs up to about 18000): no new Forever items.
- `quest_levels()` (D-198): {quest id: (quest level, required level)} of the whole quest file, for `build_quests.py`
  and `build_dungeonquests.py` (`--questie DIR`, `""` none, none with `--json`): the game's quest level first (the
  collector, the quest scan), then QuestieDB, then AllTheThings; QuestieDB's required level beats AllTheThings' and
  fills a 0. Both builds log what they filled and changed; the header of `QuestData.lua` and
  `DungeonQuestData.lua` names QuestieDB, `Amisia/LICENSES/THIRD-PARTY.md` both files.
- `places(base, quests, npcs, objects)` (F-266, D-199): for `build_dungeons.py`, the quests of the keys' steps (name,
  faction, `pre`/`preGroup`, the NPCs, objects and items that start them) and the NPCs and objects asked for plus the
  first giver of each quest (name, spawns `(area, x, y)` with the zones of most spawns first; `-1, -1` inside an
  instance); None without a download.

Tests: `tools/tests/test_questie_data.py` (a cut of the files in their format under
`tools/tests/fixtures/questiedb`, the sandbox, the download without network).

## effect_values.py: what an effect is worth, measured (F-358, D-265)

```
python3 tools/build.py effects --refresh      # the simulation (one fixed version, checksum) and its characters, once
python3 tools/build.py effects                # measures what is new; goes on after a stop; --minutes N ends a run early
```

- The program is `wowsimcli` of the official release `CLI_VERSION` (`github.com/wowsims/forever`, MIT), checked against `CLI_SHA256`,
  in `~/addons/_cache/wowsims-cli` (`$AMISIA_WOWSIMS_CLI`) with the characters of the same version. A new version: change both
  constants, `--refresh`, measure again (every value is made new).
- `BUILDS`: one or more level 60 characters per damage spec. Some are ready files of the simulation; warrior, rogue, mage and cat are put
  together from its gear sets and rotations. A spec with several ways to play: the smallest value counts.
- A measurement is pairs of runs with the same seed, one with the item and one with a copy of the same stats under an id the simulation
  does not know. Seeds of two pairs lie 10 million apart: close seeds share fights and fake precision. The first short pair without
  any difference: the simulation does not know the effect, no value. `measure()` has the rules.
- Result: `tools/effect_values.json`, one line per item, set threshold and enchantment, with the 99 % interval (`ci`), the number of
  pairs and the hash of what was measured. Runs on three of four cores with low priority.

Tests: `tools/tests/test_effect_values.py` (a stand-in for the simulation), `tests/test_effect_values.lua`.

## wowsims_weights.py: weight templates and gear sets from the WoWSims simulation (F-230, F-239, D-161)

```
python3 tools/build.py wowsims      # = tools/wowsims_weights.py [--dest DIR] [--ref master]
```

- Downloads from `github.com/wowsims/forever` (branch `master`, MIT) through the GitHub API (the token of `gh`), one
  request after the other with a pause of a second, only `ui/specs/<class>/<spec>/presets.ts`, the weights a class
  shares (`ui/specs/<class>/*_ep.ts`, e.g. `druid/feral_ep.ts` for the bear and the cat), the gear sets
  (`ui/specs/<class>/<spec>/gear_sets/*.gear.json` and `*.gear.siml`), `proto/common.proto` (the slot order), the
  item database `assets/database/db.json` (item sources, F-346) and `LICENSE`, into
  `~/addons/_cache/wowsims` (`$AMISIA_WOWSIMS_CACHE`) with the commit in `COMMIT`; files an older download had and
  the repository no longer has are removed. Never committed, never fetched by `build.py data`.
- `parse_presets()` reads the TypeScript as text, never runs it: each `makePresetEpWeights('<name>', ...)` with a
  `Stats.fromMap({ [Stat.X]: n, ... }, { [PseudoStat.Y]: n })` (or a name that leads to one through
  `const A = B;` in the file or the class's `*_ep.ts`), every pair whose value is a plain number. `STAT_KEY` maps
  the simulation's stats to Amisia's keys per point (`Gear.OWN_KEYS`; MainHandDps -> DPS, RangedDps -> RDPS, one
  hit, crit and haste for weapons and spells); `SKIPPED` names those Amisia does not score (FeralAttackPower,
  BonusArmor, ArmorPenetration, ...); any other stat, a computed value (`2.32 * Mechanics...`) or a computed preset
  (`CatEp.scale(...)`) is left out with a log line. `SPECS` maps the simulation's spec folders to Amisia's class
  and spec and names each preset in German by hand (its English name in `Amisia/Locales/enUS_forever.lua`); a
  preset not named there is left out with a log line.
- `load()` gives `{class: [{name, spec, w}]}` in the classes' order; `build_bis.py` writes it as `SIM` into
  `Amisia/Data/GearWeights.lua` (header: the source, the commit, `LICENSES/WoWSims-MIT.txt`). A missing download
  prints a note and writes no `SIM`. The 2026-11-22 download (3289d8314f): 26 templates for 12 of the 18 specs of
  the simulation (no mage, warlock, holy and protection paladin, restoration shaman and druid yet).
- Gear sets (F-239, the planner's "Bekannte Sets"): `parse_gear_presets()` reads each
  `makePresetGear('<label>', X[, { group: '...' } | OPTIONS_CONST])` and the `import X from './gear_sets/...'`
  lines; `X.player.equipment` of `./defaults.siml` is the `gear:` block of that file ("Phase 1 BiS", F-365), a call through a
  wrapper of the file (the warlock's `gear('P1', 'Destro', Json)`) counts too; any other gear is left out with a log line. Item
  names go to the simulation's own database first (`_own_item`), then to the client's; `RENAMED` holds the names the client changed.
  A spec folder with presets and no entry in `SET_NAMES` is logged.
  `SET_NAMES` maps spec folder, label and option group to Amisia's class and spec and a German name (its English
  one in `Amisia_Gear/Locales/enUS_gear.lua`); a preset not named there is left out with a log line. A `.gear.json`
  lists `{"id": N}` or `{}` in WoWSims' ItemSlot order (`SLOT_ORDER`, HEAD .. RANGED as in `proto/common.proto`;
  the test checks it against the download); empty slots and id 0 are left out. A `.gear.siml` names its items
  (`<slot>  <item slug>[ <suffix>][ + <enchant>]`): `slug()` of the English names `build_bis.gear_set_names` reads
  from disk (QuestieDB's item file as text, `questie_data.item_names`, then the client's ItemSparse over it) leads
  to the id; `_<id>` and `_ilvl<N>` pick among items of one name, then the planner's items, then the highest item
  level; a slug no name explains is left out with a log line (the set keeps its other slots). A set with the same
  items as an earlier one of its class is left out. `load_sets()` gives `{class: [{name, spec, items = {slot: id}}]}`;
  `build_bis.py` writes it as `SETS` into `GearWeights.lua`. The 2026-11-27 download (3b9c125a9b): 29 sets for all
  nine classes, 15 slots of the `.gear.siml` sets without an item (names not on disk).

Tests: `tools/tests/test_wowsims_weights.py` (a cut of the files under `tools/tests/fixtures/wowsims`, the mapping
against Amisia's specs and keys, the download without network, the header; the gear sets: a `.gear.json`, a
`.gear.siml`, options as a const and inline, the slot order against `proto/common.proto`).

- Item sources (F-346, D-252): `load_item_sources()` reads `assets/database/db.json` as JSON: per item of phase 1 its
  drops (NPC, or WoWSims' other name: "Trash", "World Drop", "Multiple NPCs", a chest), quests and vendors, with the
  zone as an AreaTable id; crafted, reputation and PvP sources and items of a later phase are left out. `classes` holds the items
  only some classes may wear (`classAllowlist`), for the items `ItemSparse` lacks (`build_gear.add_class_limits`, D-267).
  `build_gear.py` (`wowsims_records`, `--wowsims DIR`, `--no-wowsims`) gives them only to items no other source names,
  after LootReserve and before the fan sites: an NPC drop as ForeverDB's mob rows, a mob nobody knows inside a dungeon
  and "Trash" as the dungeon's trash, a chest as D (in a Forever raid X at the boss of its name, else at the end boss: no row of its own), a world drop as W, a quest and a vendor (P
  for a PvP quartermaster) with AllTheThings' record where it has one; an instance Amisia does not know and a Classic
  raid Forever has not opened are left out. The header of `GearData.lua` credits it with `LICENSES/WoWSims-MIT.txt`.
  Build of 2026-12-21 (master d500f7ebbf): 255 sources, 180 items out of "ohne bekannte Quelle" (the dungeon set
  vendors Deliana and Mokvar, the set pieces of the Forever raids at the boss of their token, a few drops and quests).
- The newer layout (D-252 Nachtrag): a spec's own `ep.ts` (`SPEC_EP`, the bear's `BearEp`) is read with the class's
  `*_ep.ts`; gear sets may stand in a subfolder of `gear_sets` (the rogue's); commented-out lines are no presets
  (`_uncommented`); `load_sets` names a `.gear.siml`'s items also through the item database (`database_names`, the
  caller's names win). 30 templates and 51 sets.

## web_sources.py: item sources from fan sites (D-157, step 2)

```
python3 tools/build.py web [--site foreverchanges] [--limit N] [--parse]
python3 tools/web_sources.py [--site S] [--limit N] [--items ID ...] [--refresh] [--refresh-sitemap] [--parse]
```

- The only script that asks foreverchanges.pro, and only for its item sitemap (`/item/sitemap.xml`) and the item
  pages it lists (`/item/<id>/<slug>`); `check_url` refuses any other path, host, query, and every path the site's
  robots.txt disallows (`/admin`, `/api/`, `/search`, `/spell/`, read 2026-11-20). Only the items of
  `Amisia_Gear/Data/GearNoSource.lua` (or `--items`) that the sitemap lists; no URL is guessed.
- Polite: GET only, one request at a time, `PAUSE` = 3 s apart, 30 s timeout, the User-Agent
  `Amisia-build-tool/1.0 (tools/web_sources.py; GPL-3.0 WoW addon data build)`. A cached page is never fetched
  again (`--refresh` asks once more), a 404 is recorded in `_fetch.json` and not asked again; 403, 429, any other
  status or a network failure stops the run at once (no retry).
- metaforge.app is refused (`SITES['metaforge']['refused']`): its robots.txt allows item pages, but its Terms of
  Service forbid "bots, scripts, or automated tools without permission". Nothing of it is fetched until the site
  gives permission.
- Cache (outside the repo, `$AMISIA_WEB_CACHE`): `~/addons/_cache/web/<site>/_item_sitemap.xml`,
  `item/<id>.html`, `_fetch.json` (per item URL, date, status; the request count); after each run the pages are
  parsed into `~/addons/_cache/web/<site>.json` (per item URL, fetch date, the entries). `build_gear.py` reads only
  that file (`load()`).
- `parse_page()`: the server-rendered block "Where it comes from" (`<section class="it-from">`), one group per
  kind (`<h3>`: "Creature drop", "Sold by a vendor", ...), each `<li>` with the name (`<b>` or a link), the place
  (`<span>`, coordinates removed) and the chance or price (`<em>`). A group of an unknown heading is kept as
  `{'kind': None, 'heading': ...}` so a new kind of the site shows up in the parsed file.

Tests: `tools/tests/test_web_sources.py` (the URL check, pause, no refetch, the stop on 403/429, the parser on
trimmed pages of 2026-11-20 under `tools/tests/fixtures/web`; no network).

## open_sources.py: the open community sources of WoW Forever (D-201)

```
python3 tools/build.py sources [--only foreverdb|droptables|eglink|spf|lootreserve|wowaddons|allthethings|questie] [--back]
python3 tools/open_sources.py [--only NAME ...] [--cache DIR] [--files Supplies.lua ...]
```

- The only script that downloads these five sources (spec `docs/specs/2026-12-05-offene-datenquellen.md`), into
  `~/addons/_cache/<source>/` (`$AMISIA_SOURCES_CACHE/<source>`), outside the repo, never committed:

  | Source | What | Licence | Route |
  |---|---|---|---|
  | `foreverdb` | ForeverDB's addon data: `Data/<Name>` of `FOREVERDB_FILES` (Loot, LootCommunity, Raids, Dungeons, Rares, GearSources, Favor, NPCs, Travel, TravelCommunity, Quests, DataSources, Meta); the addon zip, unpacked to `addon/` (only `LICENSE.txt`, `NOTICE.txt`, `COPYING.txt`, the TOCs and `Data/*.lua`; never its code) | GPL-3.0 with a 7(b) credit (`addon/LICENSE.txt`) | `https://foreverdb.net`: `robots.txt` (read each run, its rules for `*` obeyed), `/downloads/addon-manifest.json`, `/downloads/ForeverDB.zip`, `/downloads/addon-data/<Name>.lua` |
  | `droptables` | Forever Drop Tables: `data/shared.json`, `data/README.md`, `README.md`, `LICENSE`, `LICENSE-DATA` (never its code: all rights reserved) | data CC BY-SA 4.0 | GitHub API of `valcheffnet/DropTables` |
  | `eglink` | EG Link output: `data/wowf/<build>/<dataset>.json` of every Forever build for `EGLINK_DATASETS` (loot, vendors, npcs, creatures, encounters, flights, turn_ins, objectives, quest_prerequisites), `data/index.json`, `DATASETS.md` (the field descriptions), `README.md`, `LICENSE` | CC BY 4.0 | GitHub API of `JIVESCORP/eg-link-output-wowf` |
  | `spf` | Shortest Path Forever: `Data/Routes.lua` (boats, zeppelins: period and stops in ms), `Data/Transports.lua` (lifts, tram), `Transport/Timetable.lua`, `LICENSE`, `THIRD_PARTY.md` | GPL-3.0-or-later | GitHub API of `cjber/shortest-path-forever` |
  | `lootreserve` | LootReserve's loot table `Data.lua` (the Forever raids' bosses and items, F-319, D-239) and `LICENCE`; never its code | MIT | GitHub API of `Anonomit/LootReserve` |

- `check_url` refuses every other URL: on foreverdb.net only the four paths (query only `v=<hex>`) and none its
  robots.txt disallows; on api.github.com only the commit, the tree (`?recursive=1`) and the blobs of the four
  repositories. GET only, one request at a time, `PAUSE` = 2 s apart, a timeout, the User-Agent
  `Amisia-build-tool/1.0 (tools/open_sources.py; GPL-3.0 WoW addon data build)`, the token of `gh` for GitHub.
- Never twice: a ForeverDB file whose SHA-256 equals the manifest's, a GitHub file whose git blob hash equals the
  tree's, is not asked for again (a repeated run: 8 requests). A ForeverDB download whose size or SHA-256 differs
  from the manifest, a GitHub blob whose hash differs, any status but 200 is never saved (`FAILED` for that source,
  the others go on, exit 1). Files a source no longer lists are removed from its folder.
- `_manifest.json` per source: source, title, author, home, licence, licence files, revision (the commit, or
  ForeverDB's data version and `addon_version`), date, per file URL, bytes, SHA-256, the date it came (`got`), the
  git hash.
- Read helpers for the builders (no network): `folder`, `manifest`, `revision`, `path_of`, `read_json`,
  `eglink_files(dataset)` (`[(build, path)]`, oldest first), `read_lua` / `foreverdb_data(name)` (a ForeverDB file
  run in a sandbox like `questie_data.py`'s, the table `ns` it fills as Python), `credit_line(path)` (the first line
  of a ForeverDB file, which a file built from it keeps), `SOURCES[name]['credit']` (the credit line a generated
  header carries). Only the tools of `OPEN_SOURCE_READERS` in `tools/tests/test_contracts.py` import it; no other
  tool names a URL of these sources.
- First run 2026-12-05: ForeverDB data `2026-12-05.e9167c3f` (addon 0.86.0, client 1.60.1.71309), 18 files, 10.2 MB
  (zip 8.6 MB); Drop Tables `b3ea6f02c1`, 5 files, 3.6 MB; EG Link `0b2a341c4e`, 146 files (18 builds), 48 MB; Shortest
  Path Forever `828e9d6d0e`, 5 files, 0.12 MB; 180 requests.
- LootReserve (`lootreserve`, F-319, D-239) since 2026-12-18: `Data.lua` and `LICENCE` of
  github.com/Anonomit/LootReserve at `da245e8081`, 2 files, 0.9 MB; 4 requests.

Tests: `tools/tests/test_open_sources.py` (the URL check, robots.txt, the hash check, no second download, the zip
filter, the sandbox; no network).

### open_raidloot.py: the Forever raids' loot tables (F-319, D-239)

- Reads the loot table `Data.lua` of the addon LootReserve (MIT) from the cache `~/addons/_cache/lootreserve`
  (`python3 tools/build.py sources --only lootreserve`; never the network), as text, never run: only its entries
  `[<id>] = Ternary(IS_FOREVER, {...})`. Per raid its bosses with their items, the trash, the recipes (the sections
  under the header "Recipes") and the items it marks "unconfirmed"; set pieces and quest rewards are not read.
- `raid_loot(facts)` matches its raid and boss names to the facts' (`RAID_NAMES`, `BOSS_NAMES`: Bandalar, Sylvestris
  Dusksong, Elder Minderel, Anara Chillwind, Ravus and Darlissa); a boss no name matches stays out and the gear
  build logs it.
- `build_gear.py` adds an item at its boss (`X`) or as the raid's trash (`W "Trash (<raid>)"`) only where no other
  source has it in that raid (after QuestieDB and ForeverDB, before the fan-site pages); what no item table describes
  yet goes to `RB` by raid and boss.

Tests: `tools/tests/test_open_raidloot.py`.

### open_travel.py: calculated timetables (F-268 part C)

```
python3 tools/open_travel.py     # the calculated round of each route of tools/forever_transports.json
```

- Reads Shortest Path Forever's `Data/Routes.lua` from the cache (`open_sources.read_lua`, the sandbox; never the
  network): `ns.Routes[taxi path] = { kind, period (ms), stops = { { dock, arrive, depart } } }` and `ns.Docks`
  (world coordinates). A header line it does not know, a file that does not run or no download: the source is left
  out, with a line in the log.
- Which path is which route: `spf` of each route in `tools/forever_transports.json` (OU 302, OG 285, UG 301, RB 241,
  MT 292, MA 295, AR 293); the two stops are matched to the docks `a`/`b` by their world place on the dock's zone
  (client table UiMapAssignment via `build_map.Client.on_zones`, at most 3 % of the zone away; the nearer stop to
  `a` is side A). A path with other than two stops, or one that does not stop at the docks, stays out.
- Per route `[period, depB, dwellA, dwellB]` in tenths of a second (period 1-30 minutes, each dwell under half the
  period). No phase: Shortest Path Forever times each route from a sighting in game too, so one departure seen, or
  a member's `ZA`, completes the calculation in the addon.
- ForeverDB's `TravelCommunity.lua` (`tcLinks`) is made from an older Shortest Path Forever: only compared, a
  period more than 2 s off is logged; nothing of it ships.
- Called by `build_map.py` (full build and `--transports-only`).

Tests: `tools/tests/test_open_travel.py` (fixture `tools/tests/fixtures/open_travel`: the rounds, the sides, what does
not match, a missing or changed source, ForeverDB only compared, the credit, the hand list's paths).

### open_drops.py: community drop counts (F-268 part A)

```
python3 tools/open_drops.py      # the counts per source and of the result, from the cache
```

- Reads from the cache (never the network) ForeverDB's `Data/Loot.lua` (rows `item:pct:src[:h[:kills[:seen]]]`: `f`
  with kills gives n = pct x kills / 100; `c` a Classic chance; hidden items `h` 1 and rows without kills stay out)
  and `Data/Rares.lua` (only its Classic loot `item,quality,pct,c,Name`: its `s` counts name no kills), Drop Tables'
  `data/shared.json` (the buckets added up first, n = lootable x drops / opened, K = kills) and EG Link's
  `loot.json` of every Forever build added up (`npc:<id>` and `npc:<id>|quest`: K = deaths - unknown, n = (K - empty)
  x drops / windows, never the `|group` keys; `rolls` of threshold Uncommon: K = kills + unconfirmed, the boss from
  `encounters.json` where an encounter has one). ForeverDB's `LootCommunity.lua` (Drop Tables again) is not read.
- Per NPC the ONE source with the most kills (`f`, `d`, `e`, `r`, ties in that order), never added up (Drop Tables
  holds EG Link's solo counts); Classic chances apart (`OX`), only where that source has no count of the item.
- A legend in a file's header it does not know, a file that does not run, a JSON of another form or no download:
  that source is left out with a line in the log, the others go on.
- Called by `build_bis.py` (`--no-open-sources` leaves it out), which cuts the result to the NPCs of the dungeon
  facts, `EN` and the drop stock and to the planner's items, and writes `DROP_CHANCES` into `GearWeights.lua` with
  each used source's credit (`header_lines`). First build 2026-12-05: 285 NPCs with counts (167 Drop Tables, 99
  ForeverDB, 19 EG Link rolls), 1474 items; 124 Classic chances of 37 NPCs.

Tests: `tools/tests/test_open_drops.py` (fixture `tools/tests/fixtures/open_drops`: each reader, the choice, Classic
apart, a changed legend or a missing source left out, the credits).

### build_dungeonmaps.py: the tile maps of the dungeons (F-270, D-202)

`python3 tools/build_dungeonmaps.py [--cache DIR] [--out FILE]` (a step of `build.py data`, after the dungeon facts;
never the network). Reads ForeverDB's `Data/DungeonMaps.lua` and `Data/Dungeons.lua` from the cache (the current
download, else the addon zip's copy `addon/Data/`; `DungeonMaps.lua` is one of `open_sources.FOREVERDB_FILES`) and
writes the lazy `DUNGEON_MAPS` into `Amisia_Dungeons/Data/DungeonMaps.lua`: per instance map id a fact of
`DungeonData.lua` names and with at least one floor with tiles, the floors (name without "Part n:", size, the client's
minimap tiles; a floor without tiles stays with ""), the boss spots (named by the fact key and place in its `order`
only where ForeverDB's encounter id of that order is one of the instance's facts' `enc`; else unnamed) and the
entrance. A missing file, another legend or no credit line leaves the written file as it is. The log lists the
instances without a map and why. First build 2026-12-06: 19 instances, 43 floors, 133 spots, all named; no map for
sfk, rfk, zf, dalaran, excavation (ForeverDB has no tiles) and drowned, blackmaw, hyjal, alcaz, shaper, kroldok,
barrow (not in its maps).

Since 2026-12-12 (F-290, D-218) each floor carries its place in the world (pixels per yard, its top left corner, its
heights), checked by the terrain tiles on the game's 533.33 yard grid, and those twelve instances come from the
checked-in `tools/forever_dungeon_tiles.json`, their boss spots from EG Link's `encounters.json` (where players pulled
the boss; marked `"f"`), else ForeverDB's Classic spot. ForeverDB's tiles win once it has them. Since F-308 31 instances, 71
floors (four without tiles, shown all the same), 239 boss spots, 320 ways and 38 passages.

Tests: `tools/tests/test_build_dungeonmaps.py` (fixture `tools/tests/fixtures/open_maps`).

Since F-320 (D-240) `dress()` lays the floors of `tools/forever_dungeon_drawn.json` (the three raids, kept by hand: the picture,
its place in the world, the rooms' names) out as their drawn map is and moves tiles, spots, ways and passages with them.

### import_dungeondrawn.py: the game's drawn maps of the old dungeons (F-321, D-241)

`python3 tools/import_dungeondrawn.py FOLDER`, by hand only: reads `Data/Floors.lua` of the unpacked GPL addon (file data ids, places,
names; no picture) and the checked-in ways, and writes `tools/forever_dungeon_client.json`. Its table `MAPS` says which bosses and
which pieces of the way belong on which map; after a new `forever_dungeon_ways.json` it stops until `MAPS` and `LEGS` are looked at
again. `redrawn()` of `build_dungeonmaps.py` makes the second set of floors of it.

### import_dungeontiles.py: the tiles of the twelve instances ForeverDB lacks (F-290, D-218)

`python3 tools/import_dungeontiles.py FOLDER`, by hand only: reads the data files of an unpacked GPL addon (named in
`Amisia/LICENSES/THIRD-PARTY.md`; only file data ids and placements, never its pictures) and writes
`tools/forever_dungeon_tiles.json`; its head describes the format. Tests: `tools/tests/test_import_dungeontiles.py`.

### import_dungeonways.py: the ways, boss places and passages of the instance maps (F-308, D-232)

`python3 tools/import_dungeonways.py ROUTES GUIDE [--out FILE]`, by hand only: reads the data files of two unpacked GPL addons
as text (named in `Amisia/LICENSES/THIRD-PARTY.md`) and writes `tools/forever_dungeon_ways.json` in world yards; its head
describes the format. Another licence in their TOC stops it. The log names the pages left out for want of a checked place.
`build_dungeonmaps.py` lays the ways on our floors (cut at a floor's edge, a page off our tiles left out and named). Tests:
`tools/tests/test_import_dungeonways.py`, `tools/tests/test_build_dungeonmaps.py`.

### build_tiertokens.py: the raids' set tokens and their set pieces (F-295, D-221)

`python3 tools/build_tiertokens.py [--wago DIR] [--att DIR] [--scan FILE] [--out FILE]` (a step of `build.py data`): token and
set piece meet by class and place (`ItemSet`, AllTheThings' item table, the item scan) into the lazy `TIER_TOKENS`,
`Amisia_Dungeons/Data/TierTokens.lua`. Its table `SETS` names each set's class and specs by hand; a new raid's sets go there.
A gap stops it. Tests: `tools/tests/test_build_tiertokens.py`.

### build_navanchors.py: the flight masters in the world (F-290, D-218)

`python3 tools/build_navanchors.py [--wago DIR] [--out FILE]` (a step of `build.py data`): the client table `TaxiNodes`
into the lazy `NAV_ANCHORS`, `Amisia_Dungeons/Data/NavAnchors.lua`. Tests: `tools/tests/test_build_navanchors.py`.

### pos_replay.py: the position test of the game, counted again (F-290, D-218)

`python3 tools/pos_replay.py [--sv FILE] [--run N] [--held] [--capture N NAME]`, by hand only: reads `AmisiaDB.posDiag`
(written by `Amisia_Dungeons/Gear/PosDiag.lua`: `/amisia selbsttest position`, `... position kampf`, live sessions) from
`~/addons/_SavedVariables/Amisia.lua`, which Syncthing brings after every `/reload` and logout. Per run, the newest
first: the error against the true place, the rest of free and held markers, the field-of-view factor and eye height that
fit, marker latency, what the client refused, blocked or kept secret, and the solver run again with and without the
markers at the edge. `--held` lists every held marker, seen and expected. No build archives posDiag (D-122 joins only the
scan and collector data) and the file holds the last 12 runs: `--capture` writes one worth keeping as
`tests/pos_capture_NAME.lua`. Needs the venv (lupa). Tests: `tools/tests/test_pos_replay.py`.

### open_world.py: vendors, costs, standings, places, quest prerequisites (F-268 part B)

No command of its own: the builders call it, reading the cache only (never the network).

- `vendor_offers()`: EG Link's `vendors.json` (per vendor and item the newest build's entry; the price at the lowest
  standing seen, as the game showed it there; `costItems` as currency and item costs; `sources` the observations)
  and ForeverDB's vendors seen in Forever (`GearSources.lua` `V` rows "s", `Loot.lua` groups with `fv`, `Favor.lua`
  Merchant's Favor; names, titles and places of `NPCs.lua` only where it saw the NPC; its `sold` lists are not read:
  they do not say Classic or Forever). Per vendor and item the source with the most observations (a ForeverDB row
  counts one, a tie goes to EG Link), never added.
- `item_standings()`: `{item: (faction, standing 0..7)}` of ForeverDB's `GearSources.lua` `r` rows of the Forever
  client or seen, then `Loot.lua`'s `fv` faction groups; never Classic (`k`).
- `foreverdb_items()` (F-272, D-205): `{item: [source]}` of `GearSources.lua`'s other rows, seen in Forever (`s`) or of
  the Forever client (`f`): PvP rank gear `p` (also a clue `c`: the rank is in the name), mobs `m`, rares `R`, dungeon
  bosses `d`, quests `q`, objects `o`; never Classic (`k`).
- `npc_places()`: `{('npc'|'object', id): (uiMap, x, y, 'e'|'f')}`: EG Link's `npcs.json` positions (the median on the
  zone map with the most; a continent map alone is too coarse), else ForeverDB's `NPCs.lua` seen.
- `quest_prerequisites()`, `check_prerequisites()`, `prerequisite_lines()`: EG Link's `before` intersected over the
  builds; a pre-quest of a quest taken by characters of 3+ members is confirmed or doubtful in the log.
- A ForeverDB file with another legend or without its credit line, an EG Link file that does not parse, or no
  download: that file is left out with a line in the log, the build goes on.
- Callers: `build_gear.py` (`--open-sources DIR`, `--no-open-sources`: V/P sources, `VP`, `RP`),
  `build_dungeons.py --wago` (same flags: the keys' step places), `build_quests.py` and `build_dungeonquests.py`
  (`--open-sources DIR`, `""` none, none with `--json`: the pre-quest check in the log).

Tests: `tools/tests/test_open_world.py` (fixture `tools/tests/fixtures/open_world`).

## build_gear.py

Builds `Amisia/Data/GearData.lua` for the addon's gear window (`/amisia gear`, WoW Forever only):
every item a levelling character can wear and where it comes from; and `Amisia_Gear/Data/GearNoSource.lua`, the
scanned gear of unknown source (D-107). The stat weights
(`GearWeights.lua`) are Amisia's own and come from `build_bis.py`.

```
python tools/build_gear.py [--att DIR] [--refresh-att] [--wago DIR] [--sv FILE...]
                           [--no-wowsrc] [--itemsparse CSV|DIR]
```

- What an item is (slot, armour or weapon type, required level, quality, bind, class limits): the
  Amisia item scan where there is one (the scan dumps in the repo root,
  `~/addons/_SavedVariables/Amisia.lua`, the installed Forever client's SavedVariables, or `--sv`),
  else what the last `GearData.lua` said (earlier scans; a quest-only item's level is set again from
  the quest), else ATT's item export. The stats (`ST`) are the scan's, else the last build's, so a
  rebuild without SavedVariables loses none.
- Where it comes from (`att_data.py`): quest rewards (minimum level, faction, zone, class limits,
  dungeon), boss drops per dungeon, rares, vendors (PvP rank quartermasters, Armor, Weapons and Accessories,
  as `P`), zone drops (trash inside a dungeon, the named mobs outside), world drops, PvP rank gear, crafted items (the
  profession; the skill is 0 = unknown unless the client tables name it); and the Amisia item
  collector (drops, merchants, quests, the auction house as players met them; German names).
- The client tables in `--wago` (`client_crafts`): the item each recipe makes (`SpellEffect`) and the
  skill it needs, the higher of `SkillLineAbility.MinSkillLineRank` and the `RequiredSkillRank` of the
  recipe item that teaches it (`ItemXItemEffect`, `ItemSparse`); where both leave 1, the `learnedAt` of
  the quest that teaches the recipe itself (`quest_learned`, as `build_professions.py`). Season of Discovery recipes (spells
  400000-999999) only for items ATT lists as crafted for Forever, as in `build_professions.py`.
- wowsrc.com dungeon pages (drop chances) are kept in `tools/gear_wowsrc.json`;
  `--refresh-wowsrc` downloads them again, `--no-wowsrc` leaves them out.
- Item sources kept by hand (D-156): `tools/forever_gear_sources.json`, for an item none of the sources above
  knows. Only what the user saw in game or told; other sources come through their own scripts (QuestieDB below),
  never copied by hand, and never from Wowhead.
  Add an entry under `"items"`, keyed by the item id as a string, with `"src"` saying who saw it when:

  ```json
  "18316": [{"kind": "D", "dungeon": "dire", "boss": "Pusillin", "npc": 14354, "src": "Nutzer 2026-11-20 (im Spiel gesehen)"}]
  ```

  Kinds: `D` boss drop (`dungeon` the key in `tools/forever_dungeons.json`, `boss` English, `npc`; a raid of that
  file becomes an `X` record), `Q` quest reward (`quest`; optional `name`, `level`, `min`, `faction` A/H, used
  only where neither AllTheThings nor the collector knows the quest), `V` vendor (`npc`, `name`, `zone` uiMapID,
  optional `faction`), `R` rare (`npc`, `name`, `zone`), `W` world drop (optional `zone`; a named mob with `npc`
  and `name`). `load_hand_sources` stops the build on an unknown kind, a missing or unknown field, a bad id, an
  unknown dungeon or a boss whose NPC id differs from the dungeon data. The entries come after all automatic
  sources; one an automatic source already gives (same boss and dungeon, quest or NPC) is not added twice. Then
  `python3 tools/build.py data`: an item the scan or client has stats for joins `I`; one without goes to `M`
  until `/amisia scan gear` has asked the client for it.
- The open community sources (D-201, F-268 part B, `open_world.py` above; `--open-sources DIR`, `--no-open-sources`):
  after the collector and before the hand file and QuestieDB, a vendor players saw in Forever (EG Link, ForeverDB)
  becomes a `V`/`P` source of an item the data knows where no record names that vendor yet (AllTheThings' record of
  the NPC where it has one). Then for every `V`/`P` record with an NPC id what it asks for the item (`vendor_price`):
  the collector's merchant window first (price above 0, the standing read off the tooltip), else the community's
  price; currency and item costs only from the community; the standing of `RP` wins. They go into `VP` (`[item] =
  { [npc] = { copper, standing 4..8, "c<currency>:<n>,i<item>:<n>" } }`), not into the record: one record per vendor.
  `RP` takes the client's `ItemSparse`, else ForeverDB's client or seen standings (`item_standings`), else
  AllTheThings. The header then carries ForeverDB's credit line word for word and EG Link's credit.
- ForeverDB's item sources (F-272, D-205, `foreverdb_records`): after QuestieDB and before the fan-site pages, only for
  an item no source above names: PvP rank gear `P` (the rank quartermaster of its side), a boss of the facts or a mob
  AllTheThings calls a boss inside a dungeon `D` (a raid of the facts `X`), another mob inside a dungeon its trash, a
  rare `R`, another mob `W` with its NPC ("NPC n" where no source names it: the game names it from the NPC scan), a
  quest `Q`, an object `W`. The header names them with ForeverDB's credit.
- QuestieDB (D-157, `questie_data.py` below): last of all and only for an item that none of the sources above
  (hand file included) names, its NPC drops, objects, vendors and quest rewards (`questie_sources`): a boss of
  `tools/forever_dungeons.json` by NPC id -> `D` (a raid there -> `X`) under the facts' boss name; another NPC in
  a dungeon -> `D` when AllTheThings calls it a boss, else `W "Trash (<dungeon>)"`; outside, a rare (rank 2 or 4,
  or ATT's) -> `R`, another mob -> `W` with its levels and zone; more than `WORLD_DROP_NPCS` mobs -> one `W`
  world drop with their level range; an object -> its dungeon's trash, else `W` with its name and zone; a vendor
  -> `V` (`P` for a rank quartermaster); a quest -> `Q` (ATT's or the collector's record where they know it).
  Raids outside the facts and unknown instances are left out. `--questie DIR` reads another download,
  `--no-questie` leaves it out; a missing download prints a note and adds nothing.
- Fan-site item pages (D-157 step 2, `web_sources.py` below): after QuestieDB, site by site in
  `web_sources.ORDER`, each only for an item that still has no source and is no holiday item of the hand file
  (`web_records`). The pages name NPCs by name only: a boss of `tools/forever_dungeons.json` -> `D` (`X` for a raid
  there) in the dungeon the page names, or the one dungeon that has a boss of that name; another creature inside a
  dungeon -> `W "Trash (<dungeon>)"`; outside a rare -> `R`, another creature -> `W` with its zone (the page's zone
  name as uiMapID through the map names, else a zone key of its own); a drop with a zone but no creature -> `W`
  of that zone; a vendor -> `V` (`P` for a rank quartermaster; AllTheThings' NPC, faction and title where exactly
  one NPC has the name); a quest -> `Q`; an object -> `W` (its dungeon's trash inside one). A drop the page knows
  nothing about ("Creature drop" without name or place), crafted items, raid trash and raids outside the facts are
  left out. `--web DIR` reads other parsed files, `--no-web` leaves them out.
- In game, `/amisia scan gear` (outside instances) asks the client for every item the planner lists
  plus the ids its sources name but no item table knows (`M` in GearData.lua, items Forever still
  hides until they are revealed). It stores each item's stats too. Log out, rebuild: the stats go
  into `GearData.lua` (`ST`), so the window needs no loading, and newly revealed items join.
- Items without scanned stats are read from the client when the window opens.
- `N` and `IC` hold the scan's name and icon file id of every item the client's own ItemSparse lacks
  (from the export, else the scan archive's id ranges): only the server describes those, and once it
  stops (an event's items), the addon shows them with these and an own tooltip (`Gear.ScanTooltip`,
  D-59). The names are the German client's, shown only on a German client.
- The reputation an item asks for (`RP`, the play style "Jetzt holbar" and the catalog group "Ruf",
  F-124): `MinFactionID` and `MinReputation` of the client's `ItemSparse` in `--wago` (the user's
  `export_db2.ps1`); where it names no faction, AllTheThings' `minReputation` of the item (`item_reputation`:
  ItemSparse leaves the Barkskin Burrow quartermaster's goods, 274417-274420 and 268873, at faction 0).
- Quest types (`QT`, "Solo machbar"): `AmisiaDB.questtags` of the SavedVariables (the addon reads them
  from the own quest log) join `tools/quest_tag_archive.json` (committed; a later file wins, nothing is
  dropped); the data keeps the types of its own quests.
- The collector notes drops with NPC id and dungeon (`Drop: <mob> [<npcID>] @<place> #party:<instanceID>`)
  and quest rewards with quest id and the player's level, so the new Forever dungeons and quests fill
  in as the guild plays. Pass every officer's SavedVariables with `--sv` to merge them.
- The source collector (`AmisiaDB.collect`, `Collector.lua`, shared in the guild by `CollectSync.lua`)
  records quests (giver and turn-in NPC with places, rewards, choices, quest level, the lowest player
  level offered, faction), vendors (gear, recipes, limited goods) and drops of non-boss NPCs.
  `build_scan.collect_observed` reads it; `build_gear.py` uses it below ATT (a quest or NPC ATT knows
  keeps ATT's record, the observation adds what ATT lacks).
- Vendors, rare mobs and named mobs carry the NPC id as their last field (V and P at 7, R at 5, W
  at 6), from ATT or the collector's `[npcID]`; `Gear.lua` does not read it, `build_map.py` keys the
  map points by it.
- Dungeon sources carry the instance id and area id, so the gear page can find "here" through
  `GetInstanceInfo()`. The area id is ATT's; the instance id comes from the `UiMapAssignment` and
  `AreaTable` client tables (`--wago`, default the newest copy of each table, `client_tables.py`),
  `tools/forever_dungeons.json` with `tools/forever_dungeons_client.json`, or the collector's drop
  notes. Without one the dungeon is found by its English name only.
- `--itemsparse` takes the CSV or a folder with `ItemSparse[.<build>].csv` and rewrites
  `tools/gear_itemsparse.json` from it; ids the export does not hold lose their entry, so compare
  first (the 1.60.1.70235 download holds about 1,750 of the 2,340 cached weapon speeds and agrees on
  every one it has).
- Dungeon names are those of `tools/forever_dungeons.json` (ATT's and the other sources' spellings
  map to them through the names and aliases there).
- The quest scan by id (D-104, D-107): a quest's reward and choice items (lines of layout 2,
  `scan_quest_rewards`) become its quest source for each item no quest source names yet: AllTheThings'
  record of the quest where it has one, else the collector's, else the scan's title and level without a
  faction. Without such lines nothing changes (`test_an_empty_scan_part_changes_nothing`).
- `Amisia_Gear/Data/GearNoSource.lua` (`--nosrc-out`, lazy `GEAR_NOSRC`, D-107): the scanned gear no source
  names, for the planner's "+ N weitere ohne bekannte Quelle" (F-175). `no_source` leaves out an item any
  source names (also one left out of `GearData.lua` for its source), no gear, quality below uncommon, a test
  or placeholder name (`NOSRC_JUNK`, `is_junk`, `TEST_ITEMS`), Classic gear above item level 65 and an item
  without a scored stat; a required level of 0 stays (the planner's level is the item level less five).
  Class limits and weapon speeds come from the client's ItemSparse (`--wago`). The log line "without a known
  source" gives the count, the size and what each rule left out. An id is never in both files.
- `GearData.lua` carries `game = "forever"`, `cap = 60`; it, `GearNoSource.lua` and `GearWeights.lua` are
  loaded only on Forever (the gear module, D-130).

Runs on the N100. On the PC it also takes the installed client's SavedVariables. `AMISIA_WOW_ROOT`
overrides the WoW install path. Requires `lupa`.

Licences of the data: AllTheThings MIT (`GearData.lua`, `MapData.lua`, `DungeonQuestData.lua`;
`Amisia/LICENSES/AllTheThings-MIT.txt`), the client table exports and ATT's item export are
Blizzard's game data (`gear_itemsparse.json`). No copyleft data (OneForAll, AtlasLoot) since
2026-11-04 (D-04), so Amisia's own licence stays free. Still open: wowsrc.com, whose pages state no
licence (its robots.txt allows crawling, which is not one); `--no-wowsrc` leaves it out. No QuestieDB
data: it has no licence.

## build_map.py

Builds `Amisia_Dungeons/Data/MapData.lua` (WoW Forever) for the map: where each source of the gear data
stands, as up to four points `uiMapID:x:y` (x, y in hundredths of a percent) under a stable key per
source (`Q:<quest id>`, `V:`/`R:`/`W:<NPC name>`, `U:<NPC id>`, `I:<instance id>`,
`N:<dungeon name>`).

```
python tools/build_map.py [--att DIR] [--refresh-att] [--wago DIR] [--sv FILE...] [--entrances FILE]
                          [--transports FILE] [--transports-only]
```

- Places come from ATT's data (`att_data.py`): a quest's coordinates (where its giver or start
  object stands, else its givers' points), an NPC's own coordinates, those of the quests it gives,
  or for a mob only a drop names the drop's coordinates; dungeon and raid entrances from the
  instances' coordinates. A point on a dungeon's own map stands for its entrance; an entrance given
  as the middle of its zone (50, 50) is not measured and is left out.
- Where ATT knows no place, the source collector's own observation fills in (`observed_places`): for
  `Q:<quest id>` where a player took the quest (`tools/quest_obs.json` joined with the SavedVariables,
  own values only; the giver's observed name goes to `G`), for `U:<NPC id>` where a mob was looted or
  a vendor stood (the collector records of the SavedVariables over `tools/scan_archive.json`, by the
  rule of `build_scan.collect_observed`: own values, heard ones only when two accounts agree). ATT's
  place always wins; a point on a dungeon's own map stands for its entrance. The build prints
  "placed by own observation: N quests, M NPCs".
- F-105, the places on the world map (spec `docs/specs/2026-10-16-karte-orte.md`, D-50):
  - Entrances of every dungeon and raid of the facts, under `I:<instance id>` (else `N:<name>`); the
    gear data's `I:`/`N:` keys of a dungeon get the same points. Sources in this order, the first with a
    point wins: the client table `Map` (`Corpse_0/1` on `CorpseMapID`, the ghost's place at the portal,
    turned into a zone's x/y through the `UiMapAssignment` rectangles; of overlapping zones the one
    AllTheThings names, else the one that holds it deepest), AllTheThings, the learned ones.
    A later client or AllTheThings point joins on a map the winner has none on (Uldaman's, Blackrock
    Mountain's own outdoor map) or, when that source knows two entrances, 8 % away (Uldaman's back
    door). Continent points are left out. `E` names the winner per key (`c`, `a`, `l`).
  - Learned entrances: `AmisiaDB.entrances` of the SavedVariables (`--sv`, default as
    `build_scan_archive.py`) join `tools/entrance_archive.json` (committed; a newer sighting replaces
    the older), matched to the facts by instance id or the client's instance name (`Map`).
  - Flight points (`F`, F-171, D-102): the client table `TaxiNodes` (every flight point with its world
    position `Pos_0/1`, turned into a zone's x/y through `UiMapAssignment` like an entrance; of
    overlapping zones the one its name ends in, else the deepest). Side from `Flags` (0x1 Alliance,
    0x2 Horde, both: neutral). Left out, each named in the report with its reason: the client's `zzOLD`
    copies, other continents (Alterac Valley, a scenario), nodes no side's flight map shows (neither bit:
    quest paths, transports, test places), nodes no character learns (`CharacterBitNumber` 0: the druids'
    Nighthaven flights, the Plaguelands towers). The name is the flight master's from AllTheThings where
    one of the same side stands within 3 % (closest pairs first; else one with the same id and side
    further away, the place moved), on AllTheThings' zone (a city rather than the zone around it); else
    the node's own name. Field 6 is always the node's name (the tooltip shows it under the flight
    master's). The report counts per continent and side, the matches, the side disagreements, the
    flight masters no node took. Without `TaxiNodes`: AllTheThings' `fp()` records with their flight
    master as before. The `flights` of `tools/forever_transports.json` join only where no node stands
    (neither the name nor a point within 2 % of the same side); since 2026-11-10 the list is empty.
  - Docks (`T`): the `docks` of `tools/forever_transports.json` (by hand, a source per entry, the known
    Classic positions to be checked in game; zeppelins and ships are no taxi nodes). Destinations carry the client's area id (`AreaTable`), so
    the addon shows the client's own name ("Beutebucht").
  - Departure times (F-267, D-200): the `routes` of `tools/forever_transports.json` (key, kind, `a`/`b` the `src`
    of the dock at either end, `aTo`/`bTo` that dock's destination that is the other end, `period`, `depB`,
    `dwellA`, `dwellB` in tenths of a second or null) give every destination of `T` its route key and side.
    `AmisiaDB.transports.obs` of the SavedVariables join `tools/transport_archive.json` (committed, each
    measurement once, nothing dropped); `fit_route` gives per route the period (the shortest gap of two
    departures of one side and realm between 1 and 30 minutes, refined along the longest chain of whole
    periods within 3 s: its span over its rounds), the departure at B after the one at A and both dwells
    (medians); a number of the hand list wins. They go to `R` (`false` where unknown; only routes with a
    period) and into the archive's `routes`. `--transports-only` writes only `T` and `R` (and their head
    lines) of the built `MapData.lua` again, the area ids kept from it: for a new route or new measurements
    without the other sources (no AllTheThings; the client table UiMapAssignment only for the calculated rounds).
  - Calculated rounds (F-268, D-201, `tools/open_travel.py`): a route with neither measurements nor a number in
    the hand list takes the whole round of Shortest Path Forever (its taxi path `spf` in the hand list), marked
    `"c"` as the fifth field of `R`; the header of `MapData.lua` then credits Shortest Path Forever
    (GPL-3.0-or-later, `LICENSES/THIRD-PARTY.md`). Never mixed with measured numbers here; the addon lets the own
    round or a member's period replace it at once.
  - The report lists the winning source per dungeon and the flight masters and docks per source.
- Which keys are needed comes from `GearData.lua`: quests by their quest id (quests started by an
  item have no place), vendors, rare and named mobs by NPC id or by name (an NPC in the source's
  zone wins, names found in several zones are reported), raids and dungeons by instance id (matched
  through the `UiMapAssignment` table) or by name.
- Several points: points within 2 % are one, then the four farthest apart are kept.
- The file is loaded only on Forever (the gear module, D-130). Keys are sorted, so a
  second build gives the same file.
- The report lists per source kind how many have a place, ambiguous names, instance ids the data
  cannot place and quests without a place.

Runs on the N100 (no WoW install needed). Run it after every `build_gear.py`, then commit.
Requires `lupa`.
## build_dungeons.py

Builds `Amisia/Data/DungeonData.lua` (`ns.DUNGEON_FACTS`, loaded through
the gear module, Forever only) from `tools/forever_dungeons.json`, the hand-kept facts of the dungeon
planner: every dungeon and raid of WoW Forever with its level range, size, bosses known so far,
opening date and instance id where known. Facts only, never a loot table or a drop chance; every
entry names its source in `src`, explained in the file's `sources` block with the date of the check.

```
python tools/build_dungeons.py [--wago [DIR ...]] [--no-att] [--questie DIR | --no-questie]
                               [--open-sources DIR | --no-open-sources]
```

- The keys (`tools/forever_dungeon_keys.json`, F-266, D-199): per key item `opens` (a text key of
  `Amisia_Dungeons/Gear/AccessText.lua`), `one` and its steps (`steps`, or `stepsA`/`stepsH` per faction; a quest,
  a list of quests "one of", or an action with `title`; each with `desc`; `npc`/`object`, `item`, `inside`, hand
  coordinates `map`/`x`/`y` only with `src` "ingame:YYYY-MM-DD"). `check_keys` checks the form on every build (a
  wrong one stops it). With `--wago` QuestieDB's cache (`questie_data.places`, never the network) gives each quest
  its name, faction, pre-quests and first giver, each NPC and object its name and first four spawns as uiMap points
  (`area_zones`), a spawn -1/-1 the dungeon of its area (`area_dungeons`); `check_access` stops the build on a
  quest, NPC or object QuestieDB lacks, a faction that does not fit its list or a chain out of pre-quest order. The
  places go into `forever_dungeons_client.json` as `access`; without the cache (`--no-questie`) the steps go out
  without givers and places. Where players saw such an NPC or object (or giver) in Forever (`open_world.npc_places`:
  EG Link's positions, else ForeverDB's `NPCs.lua` seen; D-201, F-268 part B; `--open-sources DIR`,
  `--no-open-sources`), that place stands over QuestieDB's, marked `src` "e"/"f" in `access`, and the header of
  `DungeonData.lua` carries their credits; hand coordinates in the step still win.

- `--wago` reads the client tables (default the newest copy of each table, `client_tables.py`) and rewrites `tools/forever_dungeons_client.json`: per dungeon of
  the facts the level the client tunes it to (`LFGDungeons` -> `ContentTuningID` -> `ContentTuning`
  `MinLevelSquish`, read by `tuning_levels`, which `build_bis.py` uses too) and its instance id
  (`AreaTable`). Forever's `LFGDungeons` (1.60.1.70235) has no level range, map or group size of its own; the tuning level is one number, the low end of the range
  (it equals the public minimum of Hall of Thanes, Ruins of Lordaeron, Excavation Site and City of
  Dalaran). Without `--wago` the JSON file is used as it is.
- With `--wago` also AllTheThings' encounters and NPCs (its cache, `tools/att_data.py`; `--no-att` leaves
  them out), F-170, D-100: ATT's `AreaTable` copy counts after the user's tables (the user's export lacks
  the rows of the new dungeons: Drowned City, Krol'dok, Alcaz, Blackmaw, Shaper's Terrace); an instance
  without `DungeonEncounter` rows takes ATT's encounters in its file's order (`order`, `enc`,
  `order_src: "att"`); and every boss of the order gets its NPC (`npcs`, lined up with `order`: 0
  unknown) through `att_data.find_boss` (the
  encounter with the client's id in the same instance, an encounter or NPC of that name, a shortened
  name) and the facts' `boss_alias` (a name of the order -> the name ATT lists the boss under; group
  encounters: The Lost Dwarves -> Baelog). A dungeon of one wing of a map of several (`part` and
  `att_wing`: the halves of Blackrock Spire, the Scarlet Monastery's four wings `smgy`, `smlib`, `smarm`,
  `smcath`; F-174, D-106) keeps only the bosses whose NPC stands under its ATT wing header (order, enc,
  npcs); the map's one `LFGDungeons` row gives every wing its `lvl` (the wings' ranges are hand facts, no
  "differs"). `wing` (the wing's English name) and `part_area` (the client's area of the part's name) go
  into `DungeonData.lua` and `ns.BIS.DG` for the name the addon shows ("Scharlachrotes Kloster: Friedhof").
- The same rule in the other builders (`build_gear.Places`): `split()` gives a source of such an instance
  (an ATT drop, a wing page of the drop chances, a drop the collector saw) the wing of its NPC or boss name,
  else the first wing; `quest_wings()` gives a quest its ATT wing header, else every wing whose boss an
  objective names (`att_data` quests' `targets`), else the first wing; before the objectives come the maps the quest names
  (`wing_maps`: Dire Maul's `dmeast`, `dmwest`, `dmnorth`, F-328). `boss_in()` reads a wing off a boss name ("Hydrospawn (East)").
  `final` (a boss name in the facts) is the one that ends a run. `build_dungeonquests.py` lists a quest
  in each of its wings (field 11 the first); `build_gear.py` names the first in the quest's source. The facts may give `order`/`enc` by hand (the Drowned City, from the user's screenshot
  where ATT confirms the boss); then the client's order does not replace it.
- A raid the client has no `DungeonEncounter` rows of yet (Hyjal Summit, Barrow Deeps in 1.60.1.71139; F-249, D-181)
  takes its bosses from its achievement (`achievement_bosses`: `Achievement` "Defeat the following encounters in
  <raid>.", the children of its `CriteriaTree` by `OrderIndex`, each `Criteria` a kill of a creature, type 0, the NPC,
  or of an encounter, type 165, the encounter id; the client's two achievements per raid joined by boss name):
  `order`, `npcs` (0 unknown), `enc` only when every boss has one, `order_src: "achievement"`, and `inst` from the
  statistics "<boss> kills (<raid>)" (`Instance_ID`). Once `DungeonEncounter` has the raid, its order wins and the
  achievement's NPCs only fill bosses without one.
- The hand facts win: the client's values fill only what `forever_dungeons.json` leaves open (`lvl`, and
  `inst` where the facts have none); differences are printed. The addon takes `lvl` as the low end of a
  dungeon without a fact range and the required levels of its items for the high end ("~16-20").

- Forever's new dungeons and raids: public facts (Blizzard's announcements, the public dungeon list),
  checked by hand. Onyxia's instance and area id from the former `tools/forever_zones.json` (gone with the site, D-251).
- Classic dungeons: the names the repo's own data uses (`GearData.lua` dungeon sources and dungeon
  quests, `MapData.lua` entrances). Their level ranges stay empty in the facts; the client's level
  (`forever_dungeons_client.json`) and the required levels of the dungeon's items give an estimate,
  marked with "~".
- `build_bis.py` writes `ns.BIS.DG` (the same facts, with the bosses' NPC ids); the planner takes
  that table. This file stays as the fallback without `BisData.lua`.

Runs anywhere, no network. `tools/tests/test_build_dungeons.py` checks that the Lua file is current.

## build_bis.py

Builds `Amisia/Data/GearWeights.lua` (Amisia's own weights, `ns.GEAR_WEIGHTS`) and
`Amisia/Data/BisData.lua` (`ns.BIS`, Forever only: the gear module). Runs on the N100, no WoW
install, no network:

```
python tools/build_bis.py [--wago DIR] [--measured tools/bis_measured.json]
                          [--werte "AMISIA-WERTE level=60 class=ROGUE agi=300 crit=10.3 cr_CRIT=28:2"]
                          [--sv ~/addons/_SavedVariables/Amisia.lua] [--att DIR] [--no-att]
                          [--picks tools/bis_picks.json] [--wowsims ~/addons/_cache/wowsims]
                          [--no-open-sources]
```

Inputs:

- **Client tables** (CSV in wago.tools' format: `tools/export_db2.ps1` exports them from the WoW
  install on the PC (Syncthing brings them to `~/addons/_wago`), `build.py tables` loads wago.tools' CSV
  exports into `~/addons/_cache/wago`; files `<Table>.<build>.csv`, the newest copy of each table chosen by
  `client_tables.py`; never committed). Read when present: `ItemSparse`,
  `Item`, `RandPropPoints`, `ItemSet`, `ItemSetSpell`, `SpellEffect`, `SpellItemEnchantment`,
  `LFGDungeons`, `ContentTuning`, `DungeonEncounter`, the damage tables `ItemDamageOneHand(Caster)` and
  `ItemDamageTwoHand(Caster)`, the armour tables `ItemArmorQuality`, `ItemArmorTotal`, `ItemArmorShield`
  and `ArmorLocation`, and the effect tables `ItemXItemEffect`, `ItemEffect`, `SpellName`, `Spell`
  (tooltip text) and `SpellMisc` (school). The used columns and rows go to `tools/bis_gamedata.json`
  (committed; items: the planner's items and the picks, with stats or not); without CSVs the build
  runs from that file. Forever has no `ItemRandomProperties`, `ItemRandomSuffix` or `gt*` table, and
  its `Journal*` tables are empty (1.60.1.70235). `ContentTuning` is read through
  `build_dungeons.tuning_levels` (one reader for both builds).
- `Amisia/Data/GearData.lua` (items, sources, scanned stats; read only), `tools/forever_dungeons.json`
  (with the client's level and instance id of `build_dungeons.client_facts`, from the CSVs of this
  build when they are there, else `tools/forever_dungeons_client.json`), AllTheThings' Forever data
  (`tools/att_data.py`, MIT) for the bosses' NPC ids per dungeon, `tools/drop_obs.json` for the drop
  base stock, and the SavedVariables: the random suffixes the collector saw (`scan.suffix`) and the
  item scan (`scan.items`) of planner items and picks GearData.lua has no `ST` for (the check below).
- The WoWSims download (`wowsims_weights.py`, `--wowsims DIR`): its weight templates go into `GearWeights.lua` as
  `SIM` (F-230, D-161), apart from Amisia's own weights, which never read them; its gear sets as `SETS` (F-239),
  the `.gear.siml` items named through `gear_set_names` (QuestieDB's item names and ItemSparse, on disk only). `point_weights` turns an own set
  per point into the weights per percent at a level as `Gear.PointWeights` does
  (`tools/tests/test_score_parity.py::test_an_own_set_scores_alike`).
- The open community sources (`open_drops.py`, F-268 part A, D-201; the cache of `build.py sources`): `DROP_CHANCES`
  in `GearWeights.lua`, lazy and before `GEAR_WEIGHTS` (the file's last count stays the weights'): `OC` the community
  drop counts with their kills, `OX` Classic chances, for the NPCs of `drop_npcs` (bosses of `DG`, the facts' `npcs`
  and `rares`, `EN`, `O`) and the items of `drop_items` (GearData's `I`, the drop stock's); the credits in the header.
  Without a download the file has no `DROP_CHANCES`.
- **Conversions** (D-288): percent crit per agility and intellect by class and level come from the client table
  `PlayerExpectedStat`, kept in `tools/class_curve.json` (written by the build when the table is there); a rating counts the
  same on every level; health per stamina and mana per spirit are constants of the script with their proof. In-game
  measurements check them: `tools/bis_measured.json` holds `samples` (raw values, e.g. from the
  self-test's `AMISIA-WERTE` line via `--werte`: `level`, `class`, `agi`, `int`, `crit`, `spellcrit`,
  `cr_<KIND>=<rating>:<bonus %>`) and optional `overrides` (`rating60`). A measured rating replaces the value; a slope
  more than 5 % off the curve is named in the log.
- **Talents** (`talent_model.py`, F-378): what a rank changes, by hand from the client's talent texts and checked against
  the names in `TalentData.lua`; every bracket counts with the talents usual there; `TAL` in `GearWeights.lua` carries them
  for the character's own.
  Only finite numbers count (`nan`, `inf`, `1e400` are dropped); a `--werte` line without a known
  class or with a level outside 1-60 is refused before the file is written (exit 2), and such a
  sample already in the file is skipped with a warning.

What it does:

- **Weights** per spec and level bracket (the 12 columns of the planner, Speedrun and Hardcore) from
  game mechanics: physical damage (white swings plus weapon specials, crit, hit, weapon speed above
  a reference speed), spell damage and healing (a reference spell per spec, coefficient, crit, hit,
  mana while it runs short), tanks (effective health; threat at 15 %). The reference character of a
  bracket wears the best gear of the bracket's entry level under these very weights (fixpoint with a
  shrinking step; the build stops when a weight does not settle within 1 %). Every spec has a unit,
  a German reason (`why`) and its reference values (`ref`) for "Warum diese Gewichte".
- **Computed stats** (`SC`) of items no scan has seen (`full_stats`): ItemSparse's allocations times
  RandPropPoints' budget; the **armour** (quality factor of `ItemArmorQuality` x the material's
  `ItemArmorTotal` of the item level x the slot's `ArmorLocation` share, rounded, a robe counts as a
  chest; shields their `ItemArmorShield` value, no quality factor; plus the extra armour of the
  allocations, which rings and weapons have alone); a **weapon's damage per second** (DPS of the
  `ItemDamage*` table of its kind, level and quality; average hit = DPS x speed, minimum floored,
  maximum rounded with `DmgVariance`, DPS = (min + max) / 2 / speed); a **caster weapon's spell power**
  (`Flags_4` & 0x200: 2 x the RandPropPoints budget of column 0; & 0x400, healing weapons: spell damage
  floor(2b x 0.625) and healing floor(2b x 1.88)); and the plain stats of **equip effects** (auras of
  attributes, armour, attack power, spell damage and healing, mana per five, spell penetration, percent
  hit and crit as level-60 rating). What Forever's base data does not say, measured on 2026-10-06
  against the scans (`DMG_FACTOR`): its caster tables are copies of the melee ones, the client's caster
  damage is 2/3 (one-hand) and 0.7435 (two-hand) of them (a caster table of its own, as an export with
  the hotfixes might have, is taken without a factor); bows, guns and crossbows 0.6 of the two-hand
  table, thrown weapons 0.9 of the one-hand table; wands follow none (no damage, no `SC`).
  **The check:** the same computation for every scanned item the tables know, compared as Gear.lua
  scores (damage to a thousandth), per kind (`item_kind`); a kind gets `SC` only when at least 98 % of
  at least 10 scanned items come out exactly. 2026-10-06 (1.60.1.70235, 2,021 scanned items the tables
  know, 99.8 %): armour 1,379/1,379, shields 60/60, jewellery 148/150, trinkets 15/15, melee weapons
  306/307, caster weapons 44/44, bows, guns and crossbows 59/60, thrown 6/6 (too few: no `SC`), wands not
  checked. The misses: common-quality items (RandPropPoints has no budget for them) and one bow of
  item level 5 (the ranged factor misses the lowest levels). The item scan covers most planner items,
  so `SC` holds the pick (Rage of the Storm: its damage, intellect and stamina) and items without a
  scan to come.
- **Effects** (`FX`, item -> German text) the scoring does not count, for the planner's items and the
  picks: `ItemXItemEffect` -> `ItemEffect` (trigger 0/5 "Benutzen", 1 "Anlegen", 2 "Chance bei
  Treffer") -> the spell's name (`SpellName`, English) and what its effects plainly say
  (`SpellEffect`, school from `SpellMisc`: "176 Feuerschaden", "+10 % Schaden: Stormstrike" with the
  ability named in the spell's tooltip text, a proc's triggered spell). An equip effect of plain stats
  goes into `SC` instead; an effect whose spell has no tooltip text (a hidden condition of another
  effect) is left out. No proc value: chances and durations are not in the exported tables
  (`SpellAuraOptions`, `SpellDuration`), so a proc stays unscored and named, unless `FV` has its measured worth. The items
  `ItemSparse` lacks (over half of the planner's) have their effects too (F-358).
- **Worth of effects** (`FV`, per spec `u` the unit, `I` items, `O` off hand, `S` set bonuses, `E`/`EO` enchantments):
  `effect_worth()` from `tools/effect_values.json`; of several characters of a spec the smallest value, none when one has none.
- **Encounters** (`EN`, encounter id -> boss NPC id): first the facts' `enc` and `npcs`
  (`build_dungeons.py`, one NPC per encounter of the order), then `DungeonEncounter` names matched to the
  dungeons' bosses (`bossNames`; a name two dungeons share by the encounter's map = instance id).
  A drop record known only by its encounter (NPC 0) counts under that boss in the base stock (`O`)
  and in the addon (`ns.DropsBossOf`: rates, the boss list, the dungeon planner).
- **Dungeon levels:** `LFGDungeons` -> `ContentTuning` gives Forever's dungeons one level each
  (MinLevelSquish = MaxLevelSquish); that is `lvl` (the low end), not a range. `DG`'s `min`/`max` take
  the client's values only where a table has a real range (none in 1.60.1.70235).
- **Sets** (`SET`), **random suffixes** seen on links (`RP`), **dungeons** (`DG`: the facts with
  `bosses` as NPC ids and `bossNames`: ATT's bosses of the instance, then `more_boss_npcs` (F-170,
  D-100): the NPC of each boss of the order under ATT's name of it, and each boss of the item data an
  NPC of the instance carries by name, under the item data's name; nothing found before changes,
  `tools/tests/fixtures/boss_npcs_2026-11-10.json` keeps the ids of 2026-11-10), the **drop base stock** (`O`, `OT`, `OI`) and the **effort**
  per source kind (`EF`).

**BiS picks** (`tools/bis_picks.json`, hand-kept): best-in-slot items the stat scoring alone misses
(procs, equip effects), each with `class`, `spec` (the key of `SPECS`, e.g. `SHAMAN`/`enh`), `from`/`to`
(level range), `slot` (a planner row: `HEAD` … `MAINHAND`, `OFFHAND`, `RANGED`, `FINGER1`, `TRINKET2`),
`item`, a German `note` and an optional `source` (default "Quelle unbekannt"). The build checks every
pick (known spec, item in ItemSparse and the Item table, the item's inventory type fits the row, the
class can carry it at the range's end, its required level is not above `from`, no two picks of one spec
and row overlap) and stops with exit 2 before writing anything when one fails. `extract` keeps the
picked items' rows (name, slot, quality, item level, required level, bind, speed, class and subclass,
classes, stat allocations) in `bis_gamedata.json`, so later builds need the CSVs only for a new item.
It writes `PICK` (the picks) and `PI` (GearData's row, no sources, plus `name`, for picked items
GearData.lua lacks; the level is the table's required level, or the lowest `from` when the table says
less) into `BisData.lua`, and computed stats (`SC`) for a picked item GearData.lua has no scan of (as
any item of its kind; a pick of a kind without proof gets its allocations alone). Picks do not enter
the weights. In the addon `Gear.Best` puts a pick
first in its row for that spec and level (the weapon plan decides: a two-hand pick only with "auto" or
"Zweihand", which it then chooses; source filters do not apply), the computed options below; the own
targets, `ns.UpgradeOf`, `ns.BisGain` and the tooltip treat it as the row's target (an upgrade until
worn; while it is worn nothing else is an upgrade for that row). The setting `bis.picks`
("BiS-Empfehlungen zeigen", on) switches picks off.

`tools/tests/test_build_bis.py` (fixture CSVs) and `tools/tests/test_score_parity.py` (Python and
`Gear.Score` equal to 0.01 on 200 real items per spec).

## build_dungeonquests.py

Builds `Amisia/Data/DungeonQuestData.lua` (`ns.DUNGEON_QUESTS`, loaded through
the gear module, Forever only) for the quest list and the quest path (F-135) of the dungeon planner:
per dungeon of `tools/forever_dungeons.json` its quests, and per quest the level, faction, races,
profession, where it starts (quest giver with up to four map points, inside the dungeon, by an item
with where that item drops, at a game object), where it is turned in, its pre-quests and breadcrumbs
(each with its own record), its gear rewards and objective text. The fields stand in the head of the
generated file and in `docs/ARCHITECTURE.md` (module map, `Data/DungeonQuestData.lua`).

```
python tools/build_dungeonquests.py [--att ~/addons/_cache/att] [--refresh-att] [--json FILE] [--empty]
                                    [--sv FILE...] [--obs-archive tools/quest_obs.json] [--hints tools/quest_hints.json]
                                    [--wago DIR] [--de-dirs DIR...] [--no-place-scanned] [--report FILE] [--questie DIR]
                                    [--open-sources DIR]
```

- EG Link's `quest_prerequisites` (D-201, F-268 part B, `open_world.py`; `--open-sources DIR`, `""` none, none with
  `--json`) check the "all of" pre-quests of the quests that go in: a pre-quest of a quest taken by characters of 3+
  members is confirmed when all had done it first, else listed as doubtful in the log. The file never changes by
  it; nothing is added from `before` alone. `build_quests.py` does the same for every quest (not the lists "one of").

- Source: AllTheThings' hand-kept Forever data, folder `.contrib/.db/forever` of
  https://github.com/ATTWoWAddon/AllTheThings, **MIT licence**. The copyright line and the licence
  text ship with the addon in `Amisia/LICENSES/AllTheThings-MIT.txt` (approved by the user on
  2026-10-06; the UI does not name it). `--refresh-att` downloads it into `~/addons/_cache/att` (see
  `att_data.py`, the shared reader, which runs the files in its sandbox).
- Only the Forever folders count here (not the Classic zzOLD ones). A dungeon file is matched to the
  facts by its file name or the instance's area id; instances without facts are reported.
  Pre-quests are looked up in the zone files; one the download does not hold falls away. A quest
  without a place of its own takes its giver's NPC points; a giver the data lists inside the quest's
  dungeon makes it "I". A breadcrumb never stands in an "all of" list: it goes in with field 14 set
  and names the quests it leads to in field 13 (done, the breadcrumb is gone).
- Own observations first: the source collector's quest records (`AmisiaDB.collect.q` of `--sv`,
  default `~/addons/_SavedVariables/Amisia.lua` and an installed client's; collector versions 2 and 3,
  by `collect.ver`, else by the fields) give, from the fields their own mask marks only (never what
  was heard from the guild): the giver's name (German) and point (first, data points near it fall
  away; a negative giver is a game object: the start object's name), the turn-in NPC (the observed
  name, else the data's name for that id) with the observed point or the data's points of that NPC,
  the quest level where the data has none, the objective text (version 3; colour codes, links and
  `|` removed, 300 characters at most). They are joined into `tools/quest_obs.json` (committed;
  per quest the newer day wins a field, the others stay), so what the addon prunes from its table
  (2500 quests, 480 KB) still builds the same data; `--obs-archive ""` for none.
- Hand-kept hints (DECISIONS D-65): `tools/quest_hints.json` (`--hints ""` for none) fills gaps of
  quests whose start or turn-in no source knows, in own words: `startItemDungeon` (the dungeon key of
  a start item; the step's map button goes to its entrance), `ender` (a turn-in NPC id of the data:
  its name and places) or `enderName`, and `spots` (a key of its `spots` table: German and English
  lines on where in the dungeon the start item can lie, field 22, 8 lines of 300 characters at most).
  A value of the data stays; own observations still go first. A quest the data lacks takes nothing.
  `dungeon` (a dungeon key, or `""`) places one scanned quest by hand or keeps it out of the rule below.
- Dungeon quests of the quest scan (D-109, F-177; `--no-place-scanned` for none): a scanned quest tagged
  "D" or "R" (`tools/scan_archive.json` and the SavedVariables, `build_scan_archive.id_scans`) that no source
  places goes into the one dungeon its title or objective names: the dungeon's name (facts, aliases, Map and
  LFGDungeons of `--wago` in English and of `--de-dirs` in deDE), a boss's name (English, DungeonEncounter in
  deDE, the NPC scan's name), a wing's German name only beside its instance's. Whole words after a light
  German stemming (`stem()`); a dungeon name that is also a map outside any instance ("Dalaran"), boss names
  with an article and one-word boss names the German client translates do not count. Two dungeons, or only
  an instance of several dungeons without its wing, or none: not placed. A quest a source knows only gets
  its dungeon; one no source knows gets the scan's level, objective (without "Anforderungen:"), rewards,
  XP, no giver and no place, field 24 `true`, and the faction of the towns its text names
  (`FACTION_PLACES`, English names by hand, German ones from AreaTable in deDE), else both; of two quests of
  one title in one dungeon, one without a faction takes the other's opposite. The log line counts them per
  dungeon and per reason; `--report` (default `~/addons/_cache/dungeonquest_scan_report.txt`, outside the
  repo) lists each placed and each left quest. The XP of the scan goes into field 23 for every quest without one.
- The input is pluggable: every reader produces one neutral form (see `NEUTRAL` in the script),
  `--json` reads that form directly, `--empty` writes the file without data (the addon then says
  "Questdaten fehlen noch.").
- QuestieDB's levels (D-198, `--questie DIR`, see `questie_data.py`) after the game's: a quest level the
  collector or the quest scan saw stays (the log lists where it differs from QuestieDB), the others and the
  required levels come from QuestieDB where it has them.
- No data of other quest databases goes in but those levels (the hints are own words, D-65). The date alone does not
  rewrite the file.

Runs on the N100 (no WoW install needed). Rebuild with `--refresh-att` when the source has new
dungeons, then commit. Requires `lupa`. Tests: `tools/tests/test_build_dungeonquests.py` on
hand-made fixtures in the builder language (`tools/tests/fixtures/att`, `tools/tests/fixtures/att_new`,
no real data) and hand-made collector records.

## build_questitems.py

Builds `Amisia_Dungeons/Data/QuestItemData.lua` (lazy `QUEST_ITEMS`, F-173, D-105) for the window "Questgegenstände
aufräumen" and the quest item line of the item tooltip: per quest item the quests that use it.

```
python tools/build_questitems.py [--att DIR] [--wago DIR] [--sv FILE...] [--archive tools/quest_item_archive.json] [--empty]
```

- `I = { [item] = "<kind><quest>,..." }`, at most 8 quests per item by id, each quest once with the strongest kind:
  S the item starts the quest (client table ItemSparse `StartQuestID`), O Amisia saw it on the author's account (the
  turn-in dialog's required quest items, the log's item objectives: `AmisiaDB.questItems.links` of `--sv`, joined into
  `tools/quest_item_archive.json`, committed, a link once seen stays; `--archive ""` for none), D AllTheThings (the
  quests' `items` of `att_data.py`). Only items of the item class Quest (12) by the client table Item, else
  AllTheThings' item export; an item neither knows stays (the addon checks the class itself).
- What the addon needs besides (done, in the log, repeatable, faction, class, race) comes from the client and from
  `Data/QuestData.lua` under the same quest ids; nothing of it is repeated here. The addon counts O and D of this file
  as data: only the client's start quest and its own links on the player's account make an item sure.
- Without the client tables it builds from AllTheThings and the own links; without AllTheThings from the tables and the
  own links. The log names the numbers by kind (2026-11-10, build 1.60.1.70888: 2332 items, S 344, D 1994, O 0, 40 KB).
  The date alone does not rewrite the file.

Tests: `tools/tests/test_build_questitems.py` (the tables, the own links checked as the addon checks them, the archive,
the kinds, the class filter, the file, the shipped one with TOC and licence).

## build_professions.py

Builds `Amisia_Professions/Data/ProfessionData.lua` (`ns.PROFESSIONS`, loaded through
the gear module, Forever only) for the professions page (`/amisia berufe`): every recipe of every
profession with what it makes, its difficulty (`TrivialSkillLineRankLow` yellow,
`TrivialSkillLineRankHigh` grey, green between), how it is learned (with the profession, trainer
tier, recipe item) and where a recipe item comes from (vendor, Merchant's Favor with price and
standing per faction, drop, zone or world drop, quest); the camp objects (campfires with their
places, the objects per profession and rank, which one replaces which); Merchant's Favor (vendors,
certifications, the items a crafting order exists for); the vendor price list `V` for the profession
route (F-137). Specs: `docs/superpowers/specs/2026-10-06-amisia-professions-design.md`,
`docs/specs/2026-11-06-berufsroute.md`.

```
python tools/build_professions.py [--wago DIR] [--att ~/addons/_cache/att] [--scan-archive FILE] [--sv FILE...]
                                  [--trainers tools/trainer_archive.json] [--out FILE] [--empty]
```

- Client tables (`~/addons/_wago`): `SkillLineAbility`, `SpellEffect`, `ItemSparse`,
  `ItemXItemEffect`, `ItemEffect`, `SpellName`, `Spell`, optional `SpellReagents` and `SpellCooldowns`. Without a
  `SkillLineAbility` of its own the build takes the copy AllTheThings ships
  (`.config/.wago/SkillLineAbility.1.60.1.70170.csv`). Without `SpellReagents` the file has no
  reagents and the addon asks the client (`C_TradeSkillUI.GetRecipeSchematic`). Export the missing
  ones on the PC: `export_db2.ps1 -Tables SkillLineAbility,SpellReagents,SkillLine`.
- AllTheThings (MIT, see `att_data.py`): `.config/structures/*.lua` (trainer lists per tier,
  Merchant's Favor lists per faction and standing; read as text after the preprocessor),
  `profession db/*.lua` (recipe item -> recipe), and the zone and dungeon files through
  `att_data.load()` (vendors, drops, quests of the recipe items; the favor vendors by the list
  their goods name; the vendors of reagents and recipe items, without those that want another
  currency or items, `sold_cost`; the recipes a quest teaches itself, `recipe()` or `r()` in a quest,
  with its `learnedAt`), and the ids of `.config/exports/ItemDB.lua`.
- Recipe source `Q<quest>` (F-051, D-86 Nachtrag 2026-11-20): a quest that teaches the recipe itself
  (Orcish War Leggings from "The Old Ways"), at most 12 by quest id. Where the recipe has only the
  fallback learn rank 1 (no recipe item with a rank, no trainer read, not learned with the profession),
  the lowest `learnedAt` of those quests is its learn rank. `Q = { [quest] = "name|level|faction|giver|point" }`:
  English name, quest level (0 unknown), `A`/`H`/empty, the giver (in `N` with his place, 0 none),
  the quest's own start `uiMapID:x:y` or empty; the quests of `I` and `RS` too.
- Phantom recipe items: a recipe item the client links to its recipe (`ItemXItemEffect`) that no
  `ItemSparse` build on disk (every copy in `--wago`, `~/addons/_wago` and `~/addons/_cache/wago`) and
  no AllTheThings `ItemDB` knows does not exist (7994, 5577, 2556, the Season of Discovery 215150 ...): its
  link is left out (310 links, 183 recipe items fewer in 1.60.1.70959, none had a source). Only where the
  recipe would then have no source at all in a skill line without a trainer list (cooking, poisons,
  smelting) the link stays, or the addon would take it for a trainer's. The build reports both counts.
- `V = { [item] = "copper:npc,..." }`: every reagent of `G` and every recipe item of `I` a vendor
  sells for gold. The price of one: `BuyPrice` of `ItemSparse` is for `VendorStackCount` of it
  (Empty Vial 20 copper for 5), divided and rounded up, at least 1; an item with `BuyPrice` 0 is
  left out. The vendors: AllTheThings' (it lists only collectible goods: recipes, limited items)
  and the merchants the item collector saw selling the item (the scan archive
  `tools/scan_archive.json`, notes "Haendler: Name [npc]"; `--scan-archive ""` for none; thread,
  dyes, vials and spices come only from there, so only the merchants a player visited count);
  never the Merchant's Favor vendors. At most 6 per item, those with a record (they go into `N`,
  English name, place, faction), known place first, both factions in turn; an item whose vendors no
  record names keeps its price with an empty list. An item no vendor sells is not in `V` (the
  addon says "farmen oder Auktionshaus"). Trainer costs come only from the trainers read in the game
  (`L`, below); the rank limits are not in the data: AllTheThings names no trainer costs, and the limits per tier need the client table `SkillTiers`
  (`SkillRaceClassInfo.SkillTierID` 41 for the crafting professions, 61 cooking), which
  `export_db2.ps1` lists since 2026-11-06 but the generator does not read yet.
- Trainers read in the game (F-155, D-86): `AmisiaDB.trainers` of the SavedVariables (`--sv`, default as
  `build_scan_archive.py`) join `tools/trainer_archive.json` (committed and pushed: the addon drops a
  reading once the data holds it; a newer reading of a trainer replaces the older, nothing is dropped).
  A recipe a trainer teaches (not one learned with the profession) gets the newest reading's rank as
  its learn rank (with a recipe item the earlier of both) and up to 3 tokens `N<npc>`, newest first;
  `L = { [spell] = copper }` what that trainer asks; `TD = { [npc] = epoch }` the readings the file
  holds; a trainer AllTheThings lacks goes into `N` with the client's name and the reading's place.
  Offers of recipes the data does not have are only counted ("offers not in the data").
- `RS = { [reagent] = "tokens" }` (F-160, D-90): where a reagent of `G` comes from besides `V` and the
  recipes, for the menu "Woher?" of the professions page. `H<skill line>@<uiMapID>.<uiMapID>`: gathered
  (herbalism 182, mining 186, skinning 393, fishing 356) in up to 8 zones, from AllTheThings' gathering
  part of `crafted items` (`att_data.load()['gathered']`: the item's `maps_disp`, its `providers`
  objects and the node it lies under, with their `maps` and points; without zones only `H<skill>`);
  then up to 6 in all of `D<npc>` (a mob, in `N`), `Z<uiMapID>` (a zone drop), `W` (a world drop) and
  `Q<quest>` (a quest reward, in `Q`), in that order. The build reports how many reagents have no
  source at all ("reagent sources").
- `S = { [item] = copper }`: every reagent of `G` that is not in `V` and has a `SellPrice` in
  `ItemSparse` above 0: what a vendor pays for one. The route weighs such a material by it (times
  4, at least 20 copper; `Gear/ProfRoute.lua`), it is never shown as a cost.
- `CD = { [spell] = "category:hours" }`: the listed recipes with a cooldown (a transmute, Mooncloth): the
  route never makes them a step; the cooldown tab (F-232, `Gear/ProfCooldowns.lua`) shows those of 20 hours
  and more, one line per category (`SpellCategories.Category`, 0 none). From the client table
  `SpellCooldowns` (the larger of `RecoveryTime` and `CategoryRecoveryTime`, 10 minutes and more; hours
  rounded) when it is exported, else from the hand-kept `tools/prof_cooldowns.json` (`spells`: spell ->
  "category:hours", with a comment why; the file is only that fallback; an old plain list counts as "0:0").
  The same map stands once more before the lazy table as `ns.PROF_COOLDOWNS`, so the addon reads it at
  login without building the data (D-28, D-163); there also the cooldown spells that are no recipe as
  "category:hours:s" (F-258, D-191: the spell of each name in `SELF_COOLDOWN_NAMES`, Forever's legacy talent
  "Dedicated Study", with a cooldown of an hour or more; only with `SpellCooldowns`), and before it
  `ns.PROF_CD_REAGENTS = { [spell] = "item:n,..." }`, the `G` of the `CD` recipes (the missing materials).
  `export_db2.ps1` lists `SpellCooldowns`, `SpellCategories` and `SkillTiers` for this.
- The recipe source `S`: a specialisation's list of the structures files (Weaponsmithing,
  Armorsmithing, Gnomish and Goblin Engineering, Dragonscale, Elemental and Tribal Leatherworking):
  only its trainer teaches it, to characters who chose it; before 2026-11-06 these were `T0`. Other
  lists without a tier stay `T0` (First Aid's apprentice and journeyman list, the master trainers'
  Shadoweave, the Discolored Healing Potions). A recipe ATT names only inside an NPC or an object
  (Dimensional Ripper - Everlook; inside a quest it is `Q<quest>` since 2026-11-20: Restorative Potion), one it comments
  out (Gordok Ogre Suit, Gurubashi Mojo Madness in Zul'Gurub) or one new to Forever it does not list (the Glacial and Frosty sets) has no
  source; the addon counts such a recipe as a trainer's only in a skill line without a trainer list
  (cooking, poisons, smelting).
- No names of recipes or items go in: the addon asks the client (German). NPC and quest names are
  AllTheThings' English ones. Spells 400000-999999 (Season of Discovery) that AllTheThings does not
  list for Forever are left out (134 in 1.60.1.70235).
- Size: about 265 KB for 2,400 recipes, 1,950 recipe items, 380 vendor prices and 450 sell prices (the test allows
  300 KB). The date alone does not rewrite the
  file.

- Merchant's Favor beyond the recipes and the specialisations (F-345, D-254): `CRATE` (every client item "Waylaid
  Crate: ..."; the bundles from its use spell's description, `$M3 Peacebloom`, with the count of the spell's effect 2;
  `read_trade()` reads the sealed crate, its favor (`Merchant's Favor xN`) and the turn-in NPCs of `aqd`/`hqd` from
  AllTheThings' `expansion features/waylaid crates.lua`, the one-time quests with a side and favor as `FAVORQ`), `WRIT`
  (`craftsman's writs.lua`: `qs` the writ, `cost` the item, `cr` the customer, the rank from the comment `[Expert]`, the
  profession from the `prof(...)` around it; a writ without a customer keeps the place of its `coord`), `TFAC` (the
  tabards "Azeroth Commerce Authority Tabard" and "Durotar Supply and Logistics Tabard": their `MinFactionID`), `SPEC`
  and `QC` (`tools/prof_specs.json`, `--specs`: only spell, skill line, structures block, group, needs and the quests;
  `quest_facts()` takes each quest's `cost`, `lvl` and `learnedAt`, those of the `sharedData` around it where the block
  has none). A spell the client lacks or a quest AllTheThings lacks stops the build. The reputation of a writ:
  `update_writ_rep()` joins `AmisiaDB.prof.writRep` of the SavedVariables into `tools/writ_rep.json` (`--writ-rep`), per writ
  the smallest reading (a racial or other bonus only adds); `ns.PROF_WRIT_QUESTS` names the writs' quests outside the lazy table.
  `ns.PROF_FAVOR_ITEMS` outside the lazy table names the crates, sealed crates and writs for the item tooltip. First build
  2026-12-21: 30 crates (all with their bundles), 150 writs, 6 one-time quests, 10 specialisations; about 356 KB in all
  (the test allows 380 KB).

What one cannot learn yet (F-367, D-278): `later_recipes()` writes the recipes of raids and reputations that are not open into
`tools/prof_status.json` (committed; `LATER`): no source, nobody saw them, a later phase in WoWSims' item database (without that database the file
stays); `unsure`: no word on the phase either. A recipe item AllTheThings has no source of takes the vendors and drops of `open_world.py` and `open_drops.py` (`open_sources()`),
with what they ask besides gold (`VC`) and whether only a festival brings them (`EV`); without that cache the build stops.
The reputations' names come from the client table Faction (German: `build.py tables --tables Faction --locale deDE`).
`tools/service_places.json` (committed; `SVC`, F-377): where auctioneers, bankers and mailboxes stand, from QuestieDB (`questie_data.services`); written by
`build_professions.py` when the download is there, else read.


Tests: `tools/tests/test_build_professions.py` on hand-made CSVs (`tools/tests/fixtures/wago_prof`),
a hand-made AllTheThings fixture (`tools/tests/fixtures/att_prof`) and hand-made collector notes
(`tools/tests/fixtures/scan_archive_prof.json`).

## build_auras.py

Builds `Amisia_Auras/Data/AuraData.lua` (`ns.AURA_RANKS`, lazy) for the module Auras (F-393, D-300): the ranks of every class
spell that leaves an aura and whether it is for friends, for enemies or both. Only the client tables `SkillLine`,
`SkillLineAbility`, `SpellName`, `SpellMisc` and `SpellEffect`; names and icons come in the game from the client.

```
python tools/build_auras.py [--wago DIR] [--out FILE]
```

Tests: `tools/tests/test_build_auras.py`.

## build_talents.py

Builds `Amisia_Talents/Data/TalentData.lua` (`ns.TALENTS`, Forever only: the gear module)
for the talent calculator (`/amisia talente`): per class its trait tree, the three trees (node group,
name, icon), the row locks (counting groups) and the talents with row, column, ranks, prerequisites,
name and text (enUS, placeholders resolved; what changes per rank as `{1}` with the values per rank).

```
python tools/build_talents.py [--wago DIR ...] [--out FILE]
```

- Forever keeps its talents in the trait system (`C_Traits`): one `TraitTree` per class, split into
  three node groups. The old `Talent`/`TalentTab` tables still hold Classic's talents and are not
  read. Points: the tree's currency (`SourcedMax` 51, one per level 10-60); the legacy perk
  "Talented" only gives them earlier (rank k from level 10-k), never more.
- Client tables read (CSV in wago.tools' format, `--wago`, default the newest copy of each table, `client_tables.py`; the first
  folder with a table wins): `TraitNode`, `TraitNodeEntry`, `TraitNodeXTraitNodeEntry`,
  `TraitDefinition`, `TraitDefinitionEffectPoints`, `CurvePoint`, `TraitEdge`, `TraitNodeGroup`,
  `TraitNodeGroupXTraitNode`, `TraitNodeGroupXTraitCond`, `TraitCond`, `TraitNodeGroupDisplayInfo`,
  `TraitCurrency`, `TraitCurrencySource`, `TraitTreeXTraitCurrency`, `SkillLineXTraitTree`,
  `SkillLine`, `SkillRaceClassInfo`, `ChrClasses`, `Spell`, `SpellName`, `SpellMisc`, `SpellEffect`;
  when present also `TraitNodeXTraitCond`, `ChrSpecialization`, `SpellDuration`, `SpellRadius`,
  `SpellAuraOptions`. A missing required table stops the build with the `export_db2.ps1 -Tables`
  line to run.
- Nodes far off the 600 grid (old, replaced ones the client parks out of sight) are left out and
  reported; so is a node that would share a cell.
- The addon shows the client's own German texts and names at runtime (`C_Traits.GetTraitDescription`,
  `C_Spell.GetSpellName`, `C_Traits.GetGroupDisplayInfoByTreeID`); the data is the fallback.

Runs on the N100. Tests: `tools/tests/test_build_talents.py` on hand-made fixture CSVs
(`tools/tests/fixtures/talents`, a mage, a warrior and a legacy tree).

## build_magescrolls.py

Builds `Amisia_Professions/Data/MageScrollData.lua` (`ns.MAGESCROLLS`, lazy) for the scrolls page
(`/amisia schriftrollen`, under Ausrüstung for mages): WoW Forever's mage scrolls and the
Comprehension skill line ("Arkanes Verständnis"). From the client tables (`--wago`, default
the newest copy of each table, `client_tables.py`; ItemSparse, Item, SkillLine, SkillLineAbility, Spell, SpellName, SpellMisc,
SpellEffect, ItemEffect, ItemXItemEffect, optional SpellDuration/SpellRadius/SpellAuraOptions):
the untranslated scrolls (`RequiredSkill` = Comprehension) with their rank, the tiers (the distinct
ranks) with the yellow/grey steps of the "Comprehend Scroll" abilities matched in rank order, the
mage-only consumable scrolls the client knows as possible results (what a scroll gives is the
server's choice; no table says it), the Comprehension Charm and the spell that conjures it, the item
whose use spell raises the skill, Study (bundle of scrolls) and Research. From AllTheThings
(`att_data.load(dirs=('expansion features', 'world drops'))`): which scrolls are world drops, the
library books with their librarians (Stormwind, Undercity) and the Friend of the Library quests.
`--no-att` builds without sources, `--refresh-att` updates the cache first. `build.py data` runs it
after the talents (skipped without the tables).

## build_raidbuffs.py

Builds `Amisia/Data/RaidBuffData.lua` (`ns.RAIDBUFFS`, lazy) for the buffs of the lineup (F-224, D-149,
`Raid/LineupBuffs.lua`): a short list of English spell names in the builder, one row per thing an officer
thinks of (one "remove curse" row for the mage's and the druid's spell), each with its block (buff, boss,
util), its scope (raid or group: kept in the list, SpellEffect cannot tell it reliably), the roles a talent
buff needs (Leader of the Pack `TM`, Moonkin Aura `R`, Mana Tide `H`) and one fixed class (Blood Pact, the
imp's spell in no class skill line). The class comes from the client tables (`--wago`, default the newest
copy of each table, `client_tables.py`; SkillLineAbility -> SkillRaceClassInfo with a single class bit ->
ChrClasses), "talent" from the talent trees of `Amisia_Talents/Data/TalentData.lua` (`--talents`; the name or
the talent that gives it, `via`: Moonkin Form), the spell id for the client's name and icon is the highest
id of the first name in the class's skill line, its icon (SpellMisc) rides along. A name no class has is
dropped and reported. `build.py data` runs it after the raid check (after the talents; skipped without
SpellName, SkillLineAbility, SkillRaceClassInfo, ChrClasses). Tests: `tools/tests/test_build_raidbuffs.py`
(small tables written by the test; every listed name still a class's in the tables on disk, the shipped
file current).

## build_whatsnew.py

Builds `Amisia/Data/WhatsNew.lua` (`ns.WHATSNEW`, lazy) for the window "Neu in Amisia" after an update (F-236,
D-168, `UI/WhatsNew.lua`): per version, newest first, the features its `feat` notes in `CHANGELOG.md` name (the first
F number of a note, one line per feature, the scope `site` left out), then the features whose `docs/FEATURES.md`
entry carries the version; each with its German title (FEATURES.md), English summary (the note) and part: the note's
scope mapped by `WHERE` to `all` (every client), `forever` (the core's Forever-only files) or a module (`gear`,
`dungeons`, `talents`), a note without a scope taking another note's of the feature, an unknown scope `forever`; the
window shows only what the client loads. A note reads `- type(scope): summary (F-1, D-2)`, the scope may be
missing; `lint()` names a feat note of the coming or current version it cannot read or whose scope `WHERE` lacks
(the check fails then: add the scope to `WHERE` or fix the note). The newest five
versions with items, none newer than the version given (default the TOC's); the notes under "Unreleased" count as
that version's while the changelog has no section of it. Characters the game font lacks are replaced. Runs as
`build.py whatsnew`, and `build.py release` runs it after setting the new version and before its check, so the
shipped file names the released version and stays the same once the notes became its section. The core loads it on
every client (no camelot mark). Tests: `tools/tests/test_build_whatsnew.py` (the selection, the Lua it writes, the
release step in a temporary repository, the shipped file current: after editing FEATURES.md titles or a released
changelog section run `python3 tools/build.py whatsnew`).

## build_raidcheck.py

Builds `Amisia/Data/RaidCheckData.lua` (`ns.RAIDCHECK`, lazy) for the raid check (F-098,
`Raid/RaidCheck.lua`): which buff is a flask, an elixir or food and which spells are the class
buffs, from the client tables only (`--wago`, default the newest copy of each table, `client_tables.py`; Item, ItemEffect,
ItemXItemEffect, SpellEffect, SpellMisc, SpellDuration, SpellName; optional SpellEquippedItems with
SkillLineAbility). Flasks: the use spells of consumables of subclass 3. Elixirs: subclass 2, only an
aura of 10 minutes or more. Food: subclass 5, the auras of 10 minutes or more the use spell triggers
(EffectTriggerSpell, two steps), and every spell named "Well Fed". Class buffs: a short list of
English names in the builder, every rank by SpellName, each with the class that gives it (Divine
Spirit marked as a talent: counted only when someone in the raid carries it). Enchanted slots: from
SpellEquippedItems of the enchanting recipes (skill line 333, effect 53), head, shoulders and legs
never; without that table (not exported before 2.29.0: `tools/export_db2.ps1 -Tables
SpellEquippedItems`) the fixed list back, chest, wrist, hands, feet, main hand, shield, and a note.
`build.py data` runs it after the mage scrolls (skipped without the tables). Tests:
`tools/tests/test_build_raidcheck.py` on hand-made fixture CSVs (`tools/tests/fixtures/wago_raidcheck`).

## build_enchants.py

Builds `Amisia_Gear/Data/EnchantData.lua` (`ns.ENCHANT`, lazy) for the enchant suggestions (F-128,
`Gear/Enchants.lua`) from the client tables only (`--wago`, default the newest copy of each table, `client_tables.py`; SpellEffect,
SpellItemEnchantment, SpellEquippedItems, SkillLineAbility, ItemEffect, ItemXItemEffect, Item,
ItemSparse). An enchantment is what a spell with effect 53 ("enchant item", permanent; 54, the
temporary oils and stones, stays out) puts on an item. Its sources: Enchanting (333) and Engineering
(202) recipes, and items whose use effect is the spell (armour kits, scopes, spikes, scrolls,
librams; not recipe items, QA/test items or items without a name). What fits: SpellEquippedItems of
the source's spell; a source without it falls out. Stats: effect 5 (a stat), 4 with school 0 and
stat 50 (armour), 2 (weapon damage, `WDMG`), 3 (the equip spell's auras through
`build_bis.aura_stats`, so "$k" values come out as numbers); anything else marks an effect the
scoring does not count (fx 2: only when the weapon strikes, `strikes_only`). `build.py data` runs it after the raid check (skipped without the tables).

What one can have (D-269): `availability()` judges every source and writes the ones that are not there yet, with the reason, into
`tools/enchant_status.json` (committed; the render reads it). A sighting in Forever (own collector, vendors and drops of the open
sources) beats `HAND`, `HAND` beats the phase of WoWSims' item database. Without that database the file stays as it is.
To correct one: add it to `HAND` with a reason; a sighting later overrules it by itself.

Tests: `tools/tests/test_build_enchants.py` on hand-made fixture CSVs (`tools/tests/fixtures/wago_enchants`).

## make_icons.py

Makes the addon's icon `Amisia.tga` (128x128, genuine 32-bit TGA) from the picture the user chose,
`tools/art/Amisia.png` (see-through ground; not shipped). It is the one icon of the addon everywhere
it shows: window portraits, addon list and compartment, minimap button. The picture is scaled so every
visible pixel sits inside the round portrait; the windows and the minimap button lay a black disc under
it (`W.DISC`). The modules' icons in the addon list (F-202, F-228), `Amisia_Gear.tga`, `Amisia_Dungeons.tga`,
`Amisia_Talents.tga`, `Amisia_Quests.tga`, `Amisia_Characters.tga`, `Amisia_Professions.tga` and `Amisia_Auras.tga`, are the same picture with a round badge at the bottom right (a dark disc, a gold ring and the
line art of the tab: Lucide `shield`, `swords`, `sparkles`, `scroll` from `tools/art/lucide`, drawn by `make_ui_icons.py`). `--preview DIR` also writes PNGs
to look at (one on the black disc). A changed texture needs a full client restart before WoW shows it;
`/reload` is not enough. Requires Pillow (and resvg-py for the badges).

## make_ui_icons.py

```
~/.venvs/amisia/bin/python tools/make_ui_icons.py [--preview DIR] [--offline]
```

The hub's own symbols (D-81): for each key of `ICONS` (the keys of `ns.Theme.NAV_ICONS`, `tab_<group>` for a
tab) the Lucide icon (ISC, lucide-static 0.460.0; the SVG kept in `tools/art/lucide`, fetched from unpkg
once when missing) is drawn at 256 px with a thicker stroke, coloured with a gold gradient over a soft dark
rim, scaled to 64 px and written as a genuine TGA to `Amisia/Media/Icons/ui/<key>.tga`. `--preview` writes a
contact sheet `ui_icons.png`. Needs Pillow and `resvg-py` (`pip install resvg-py`, no system libraries). A new
texture needs a full client restart.

## make_raid_art.py

`~/.venvs/amisia/bin/python tools/make_raid_art.py PICTURE KEY [--crop L T R B]` packs a picture the user gave for a dungeon
or raid into `Amisia_Dungeons/Media/<key>.blp` (BLP2, DXT1, 1024 x 512, all mip levels; F-306, D-230). Only where the
client's own file is not known; `PICTURES` in `build_dungeonart.py` names it. Crop away borders and a mouse pointer
first; the picture should be about 2.58 times as wide as high (`ART_SHAPE.p` in `Gear/Dungeons.lua`).

## make_raid_maps.py

`~/.venvs/amisia/bin/python tools/make_raid_maps.py FOLDER [--only NAME] [--png DIR]` draws the maps of Barrow Deeps and Hyjal
Summit into `Amisia_Dungeons/Media/Maps/<name>.blp` (F-320, D-240), by hand only. FOLDER is the unpacked GPL addon that also
gives the tiles; only its five own raid drawings are read (`SOURCES`), never the other pictures beside them. The head
describes the recipe; where a map lies and its names: `tools/forever_dungeon_drawn.json`. Needs Pillow, about 20 s. A
changed picture needs a full client restart.

## make_place_icons.py

Draws the map pins of F-105 as genuine 32-bit TGAs, Amisia's own art: `place_flight.tga` (winged
boot, 64x64), `place_ship_a.tga` / `place_ship_h.tga` (a ship from above, blue or red sails, 64x64)
and `place_zeppelin.tga` (from above, 128x64). Shapes are drawn eight times larger, scaled down and
get a dark rim. `--preview DIR` also writes PNGs and an enlarged sheet. Requires Pillow; a changed
texture needs a full client restart.

## export_db2.ps1

Exports the Forever client tables the build scripts read (`ItemSparse`, `Item`, `ItemSet`,
`ItemSetSpell`, `ItemXItemEffect`, `ItemEffect`, `SpellEffect`, `SpellName`, `Spell`, `SpellMisc`,
`SpellItemEnchantment`, `RandPropPoints`, `LFGDungeons`, `ContentTuning`, `UiMapAssignment`,
`AreaTable`, `Map`, the `Journal*` and `DungeonEncounter` tables, plus the item damage and armour
tables `ItemDamage*`, `ItemArmor*` and `ArmorLocation`, which `build_bis.py` reads, and the talent
tables `Trait*`, `CurvePoint`, `SkillLine*`, `SkillRaceClassInfo`, `ChrClasses`, `ChrSpecialization`,
`SpellDuration`, `SpellRadius` and `SpellAuraOptions` for `build_talents.py`) as CSV straight from
the WoW install on the PC, instead of downloading them from wago.tools by hand. Runs on the PC only (it needs the WoW install).

It drives [wow.tools.local](https://github.com/Marlamin/wow.tools.local) (WTL), which reads the local
CASC storage (TACTSharp), decodes the DB2 files with DBCD and the WoWDBDefs definitions, and serves a
CSV export on localhost. The script reads Forever's TACT product from `_forever_\.flavor.info` (until
2026-10-31 `_classic_beta_`, product `wow_classic_beta`; the old folder still counts while it exists) and
the installed build from `.build.info`.

**Install (once):**

1. Download `Release-win-x64.zip` of wow.tools.local **0.9.9** or newer from
   <https://github.com/Marlamin/wow.tools.local/releases> (self-contained, no .NET install needed) and
   extract it to `%USERPROFILE%\Tools\wow.tools.local` (or set `AMISIA_WTL_DIR`, or pass `-WtlDir`).
2. Nothing else: on its first start WTL downloads the WoWDBDefs definitions, the community listfile
   and the TACT keys from GitHub (internet needed; the listfile is large), and keeps them for a day.

**Run** (WoW and the Battle.net launcher closed, so no files are locked):

```
powershell -ExecutionPolicy Bypass -File tools\export_db2.ps1
```

It starts WTL in the background on port 5077, waits until the build is loaded (minutes on the first
start), switches to the installed build if WTL picked a newer one from the patch server, writes
`<Table>.<build>.csv` (for example `ItemSparse.1.60.1.70235.csv`) into `%USERPROFILE%\VuloSync\wago`
and stops WTL again. Syncthing (folder `amisia-wago`) brings the files to `~/addons/_wago`; the builders
take per table the newest, fullest copy of this export, wago.tools' CSV exports and AllTheThings' copies
(`client_tables.py`, D-101). The export stays the way for tables the site does not have, and for a build
the site does not have yet.

- Array columns are renamed from `Name[0]` to `Name_0`, the form wago.tools uses, so the files are
  drop-in replacements. String columns are `enUS` (`-Locale`).
- Idempotent: tables already exported for the installed build are skipped, so after a client patch
  only the new build is exported. `_export.<build>.txt` in the output folder records the result per
  table; a table the build has empty or lacks is not asked for again. `-Force` exports everything
  again, `-Tables ItemSparse,Item` only those.
- `-Hotfixes` applies the client's `DBCache.bin` hotfixes (log in once first); without it the base
  data of the build is exported, as on wago.tools.
- Other options: `-WowDir` (or `AMISIA_WOW_ROOT`), `-Flavor`, `-Product`, `-OutDir`, `-Port`,
  `-StartTimeoutMin`, `-IgnoreRunningGame`. A WTL already answering on the port is used and left
  running.
- Exit code 0 when everything is there, 1 on a setup error (message says what to fix), 2 when a
  table failed; then the WTL log (`%TEMP%\amisia-wtl.out.log`) is printed. Tables encrypted with a key
  WTL does not know come out without those rows.

Licences: wow.tools.local, TACTSharp and DBCD are MIT; the WoWDBDefs definitions are CC BY-SA 4.0
(code BSD-3-Clause). The tool is only run, nothing of it is shipped. The exported tables are
Blizzard's game data, as with the wago.tools downloads: read by the build scripts, never committed.

## Languages (Locales/, l10n.py)

The addon speaks German on a German client (deDE) and English on every other client. German is the
source text in the code and the key: `L["Vergaben"]` shows "Vergaben" on deDE and the entry of
`Locales/enUS_*.lua` elsewhere. A key may carry a context after `##` (`L["Löschen##Knopf"]`); German
shows the part before it. `ns.N_("…")` marks German text kept as data and shown later through
`L[var]`. Numbers and dates go through `ns.Num`, `ns.FmtDay`, `ns.FmtDate`, `ns.FmtDayTime`.

- Machine formats stay as they are in every language: the lineup block (`#AMISIA-RAID`), addon messages,
  `AMISIA-WERTE`, talent codes, SavedVariables keys. Texts the addon sends to chat go out in the
  sender's language. Slash commands keep the German word and add an English one (`en =` in
  `ns.RegisterSlash`); both work in both languages.
- English lives in the part files `Locales/enUS_{core,selftest,raid,raid2,gear,world}.lua` (one per
  area of the code); a key stands in exactly one of them.
- New text: write it German in the code inside `L["…"]`, add the English to the part file of that
  area, run `python3 tools/l10n.py check` (no German outside L, every key translated, none unused or
  twice, format specifiers in the same order). A literal that must stay German (a typed sub-word, a
  data key) gets a `-- l10n-ok` comment at the end of its line.
- A further language: copy the enUS part files to `<locale>_*.lua`, change `ns.NewLocale("enUS")` to
  the locale, add them to the TOC after `Locales/Locale.lua`, and translate.
- `python3 tools/build.py check` runs the addon tests in German and English, the translation check
  and the layout rules in both languages; `python3 tools/build.py snapshots --locale enUS` draws the
  English pages.
