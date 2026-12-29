# Amisia loot ledger

- **Read `docs/ARCHITECTURE.md` and `docs/DECISIONS.md` before changing anything.** Update them in the
  same commit when you change a protocol (addon message kind, blob art), a paste-in
  block, a saved `AmisiaDB` key, a settings section, a TOC file or a decision. `tools/tests/test_contracts.py`
  fails when the code and the documents drift apart.
- Features and their status: `docs/FEATURES.md`; larger features get a spec in `docs/specs` first (README
  there). After a release relay the test list; record results with `build.py tested F-xxx`; game errors:
  `build.py errors`.
- Folders: the WoW Forever addon in eight addons (F-202, D-130; F-228, D-158; F-253, D-187; F-292, D-219; F-370, D-281; F-393, D-300), each with its TOC at its root and
  copied by the release: `Amisia/` the core (with Raid, Gilde, the collecting, the item library and the
  data several parts read), and one module per tab, Forever only: `Amisia_Gear/` Ausrüstung, `Amisia_Dungeons/`
  Dungeons & Raids, `Amisia_Talents/` Talente, `Amisia_Characters/` Charaktere (own characters, off by default, D-307), `Amisia_Professions/` Berufe (on by default), `Amisia_Auras/` Auras (own icons and bars for spells, off by default), and
  `Amisia_Quests/` Quests (needs Dungeons & Raids, off by default);
  a file's folder says its part, `tools/modules.py` `DATA_HOME` where
  each generated `Data/*` stands;
  `dist/` the release zip `Amisia.zip` (untracked; the website was removed, D-251);
  `tests/` the addon's Lua tests; `tools/` builders and tool tests; `docs/` the documents.
- One entry point: `python3 tools/build.py check` (must stay green), `tables`, `data [--sv FILE] [--wago DIR]`,
  `snapshots [--out DIR] [--compare DIR]`, `release X.Y.Z -m "summary"`. Details in `tools/README.md`.
- Every user-visible change adds an English note under `## Unreleased` in `CHANGELOG.md`
  (`- type(scope): summary (F-xxx)`, a blank line, an indented paragraph); the release stops without one (D-60).
  Tests one by one: `~/.venvs/amisia/bin/python -m pytest tools/tests -q`,
  `~/.venvs/amisia/bin/python tests/run.py [name]`,
  `NODE_PATH=~/addons/VuloForeverUI/tools/node_modules node tests/syntax.cjs` (Node in `~/.local/node/bin`).
- New user-visible text: German inside `L["…"]`, English in `Locales/enUS_<area>.lua` of its part's folder;
  `python3 tools/l10n.py check` stays clean.
- Every addon file but `Locales/Locale.lua` and the generated `Data/*` puts its body in `ns.Load(function()`
  ... `end)` right after `local ADDON, ns = ...`: the bodies run on ADDON_LOADED, once the chosen language
  (`ui.language`) is known (D-128, `tools/tests/test_load_order.py`).
- UI: sizes, fonts, colours and allowed atlases from `UI/Theme.lua`; rows with `W.Row`/`W.Column`/`W.Grid`,
  chips with `W.FitChip`. Before and after a UI refactor: `build.py snapshots --out A`, then `--out B --compare A`.
- Lazy data: read generated tables with `ns.Data("GEAR")` etc., check with `ns.HasData`/`ns.DataSize`.
- Scan data (`AmisiaDB.scan`) lives for good in `tools/scan_archive.json`; `build.py data` joins the
  SavedVariables into it and writes `Data/ScanDone.lua`, after which the addon trims its file (D-34).
  Commit and push the archive: it is the only copy of what the addon trimmed.
- Saving in the addon folders does not reach the game: only `tools/build.py release` (via
  `tools/release_addon.sh`) copies a committed version to the Syncthing release folder; then `/reload`.
  Machines and folders: ARCHITECTURE.md, "Machines".
- New client build: the PC exports the tables by itself and the N100 builds and checks them on branch
  `auto/data-<build>` (D-51). At the start of a session read `~/addons/_auto/amisia-data.txt` and tell the
  user when data is ready or red, and what its block "Spielstand vom ..." says is new or red (the SavedVariables
  built on `auto/sv-<date>`, D-122) and its block "Offene Quellen" (the community sources, daily, on
  `auto/sources-<date>`, D-211) and its block "Auf dem PC" (step E copies the newest green data to the own PC
  every morning from 6, never pushed or released, F-344, D-253); release only when the user asks. With a clean
  working tree, start with `git pull --rebase`; otherwise only say what came in.
- Client tables may be fetched from wago.tools, but only by `python3 tools/build.py tables`
  (`tools/fetch_tables.py`: its API and CSV exports of product `wowf`, one request at a time, nothing twice;
  DECISIONS D-101, which changed D-03). QuestieDB (GPL-3.0) only by `python3 tools/build.py questie`
  (`tools/questie_data.py`, GitHub API, D-157; daily with AllTheThings by `build.py sources`, D-262). The bosses' spell sources (CMaNGOS classic-db, mangos-classic, MyBossSuite's Warcraft Logs files)
  only by `python3 tools/build.py bossdb` (`tools/boss_db.py`, GitHub API, D-256). `build.py data` never touches the network; it takes per table the
  newest and fullest copy on disk (`tools/client_tables.py`). Amisia is GPL-3.0 (D-157). Never Wowhead (its
  robots.txt bars AI agents); foreverchanges.pro only by `python3 tools/build.py web` (`tools/web_sources.py`, its
  robots.txt and terms, only items no other source explains); MetaForge not (its terms forbid scripts). Other addons' data only
  under a compatible licence with a notice in `Amisia/LICENSES/`; their code never, unless GPL-compatible and noted
  there (D-03, D-04, D-157).
- Subagents only `opus-medium` or `sonnet-medium`, never Fable, no nested agents (DECISIONS D-31).
- A second developer, Drnazir, works through pull requests (guide: `ANLEITUNG.md`); `main` on GitHub is
  protected (pull request, one approval, check green; admins may push). So `git pull --rebase` before work
  and before a release; a push refused as non-fast-forward means a merged pull request: pull, check, push.
