"""One entry point for Amisia's builds, checks and releases.

    python3 tools/build.py data [--sv FILE] [--wago DIR] [--att DIR] [--refresh-att]
    python3 tools/build.py tables [--version V] [--tables T ...]
    python3 tools/build.py questie
    python3 tools/build.py bossdb
    python3 tools/build.py wowsims
    python3 tools/build.py web [--site SITE] [--limit N] [--parse]
    python3 tools/build.py sources [--only NAME]
    python3 tools/build.py diff [OLD NEW] [--out FILE]
    python3 tools/build.py check
    python3 tools/build.py tocs
    python3 tools/build.py whatsnew
    python3 tools/build.py snapshots [--out DIR] [--compare DIR] [--scale N] [--mono] [--only REGEX] [--jobs N]
    python3 tools/build.py release X.Y.Z [-m SUMMARY] [--no-push] [--no-copy] [--no-upload]
    python3 tools/build.py testlist [--all] [--out FILE]
    python3 tools/build.py tested F-001 [F-002 ...] [--raid]
    python3 tools/build.py errors [--sv FILE] [--all]
    python3 tools/build.py perf [--sv FILE] [--rows N]

data     rebuilds every generated file (Data/* of the core and the modules, tools/modules.py DATA_HOME) in dependency order (dungeons, gear, map,
         dungeon quests, quests, professions, talents, mage scrolls, raid check, enchants, dungeon art, BiS), stops at the first error
         and shows what changed. Without --wago it first chooses per client table the newest, fullest
         copy of the user's export (~/addons/_wago), the wago.tools exports (~/addons/_cache/wago) and
         AllTheThings' copies (tools/client_tables.py, D-101) and prints which file it took; an explicit
         --wago folder wins. A step whose client tables are missing is skipped with a note. data never
         touches the network for the tables: only `tables` does.
tables   downloads the client tables the builders read from wago.tools' CSV exports for the newest
         wowf build (or --version) into ~/addons/_cache/wago (tools/fetch_tables.py, D-101): its two
         allowed routes only, one request at a time, a table already there is never asked for again.
questie  downloads QuestieDB's WoW Forever data (data/Forever/*.lua, LICENSE.md, PROVENANCE.md of
         QuestieDB's GitHub repository, GPL-3.0, D-157) through the GitHub API into ~/addons/_cache/questiedb
         (tools/questie_data.py), one request at a time. data reads that cache only and never downloads it;
         without it the gear build has no QuestieDB sources.
bossdb   downloads the bosses' spell sources (F-352, D-256): CMaNGOS classic-db's Full_DB dump (GPL-3.0), the
         ScriptDevAI scripts of cmangos/mangos-classic (GPL-2.0-or-later, spell numbers only) and MyBossSuite's
         Warcraft Logs files (GPL-3.0) through the GitHub API into ~/addons/_cache/bossdb (tools/boss_db.py), one
         request at a time; by hand. data reads that cache only; without it the bosses have no spells.
wowsims  downloads the WoWSims presets for WoW Forever (ui/specs/*/*/presets.ts, the classes' *_ep.ts, the gear_sets,
         proto/common.proto, the item database assets/database/db.json (F-346), LICENSE of github.com/wowsims/forever,
         MIT, F-230, F-239, D-161) through the GitHub API
         into ~/addons/_cache/wowsims (tools/wowsims_weights.py), one request at a time; by hand before a release.
         data reads that cache only (the weight templates SIM and the gear sets SETS of GearWeights.lua) and never
         downloads it; without it there are no templates and no sets.
web      fetches the item pages of the fan sites (tools/web_sources.py, D-157 step 2) for the items no other
         source explains (Amisia_Gear/Data/GearNoSource.lua) into ~/addons/_cache/web/<site>, within their
         robots.txt and terms: one request at a time, 3 s apart, a cached page never again, a stop on 403/429;
         then parses the cache into ~/addons/_cache/web/<site>.json. data reads that file only, never fetches.
sources  downloads the four open community sources (tools/open_sources.py, D-201) into ~/addons/_cache/<source>:
         ForeverDB's addon data (foreverdb.net, GPL-3.0 with a 7(b) credit; SHA-256 of its manifest checked), Drop
         Tables' data (CC BY-SA 4.0), EG Link output (CC BY 4.0) and Shortest Path Forever's timetables
         (GPL-3.0-or-later) through the GitHub API; one request at a time, an unchanged file never again, a manifest
         per source. data reads that cache only and never downloads it. Then AllTheThings (tools/att_data.py) and
         QuestieDB (tools/questie_data.py) into their caches, only changed files, the copies before in <cache>_prev;
         --back brings those back (D-262).
diff     what a new client build brings (tools/build_diff.py, D-103): the client tables of two builds on
         disk compared (default: the build of the data on main against the newest on disk), new,
         removed and changed rows of items, quests, dungeons, bosses, flight points and the spells of
         talents and professions; floats compared as numbers. Touches no network.
check    the syntax check, the addon tests (German, then English), the translation check
         (tools/l10n.py), the layout rules of every page and window in both locales
         (tools/ui_layout.py), the tool tests (they include the "generated file is current" checks),
         a UTF-8 check of the addon files, the TOC against the folder, luacheck. Exit code 1 when
         anything fails. Ends with a note (never a failure) when the game caught errors of Amisia.
tocs     writes the core's ## Version into the modules' TOCs (Amisia_Gear.toc, Amisia_Dungeons.toc, ...) and each
         folder's <folder>_TBC.toc and <folder>_Vanilla.toc: its TOC without the Forever parts (D-57,
         D-130); check fails while they differ, release writes them with the new version.
whatsnew writes Amisia/Data/WhatsNew.lua for the TOC's version (tools/build_whatsnew.py, F-236): the German
         titles (docs/FEATURES.md) and English summaries (CHANGELOG.md) of the newest five versions for the window
         "Neu in Amisia"; check fails while it differs (tools/tests/test_build_whatsnew.py), release writes it.
snapshots  draws every page (raider, officer and expert view) and side window from the test stub
         (--locale deDE or enUS) into PNGs with an index.html contact sheet (default /tmp/amisia-snapshots); --compare names
         the shots whose layout boxes differ from an earlier run's folder.
release  refuses a dirty tree, sets ## Version in the TOC, writes Data/WhatsNew.lua for it (the notes under
         "## Unreleased" count as the new version's), runs check (and puts the TOC back when it
         fails), builds dist/Amisia.zip (not committed, D-251), turns the English notes under "## Unreleased" in
         CHANGELOG.md into the version's section (D-60; stops without notes), commits "Amisia X.Y.Z:
         <summary>", tags it vX.Y.Z, pushes origin main with the tag, makes the tag a GitHub release
         (gh; github-release X.Y.Z retries) and copies the release to the folder
         Syncthing sends (tools/release_addon.sh), then uploads the zip to CurseForge
         (tools/curseforge.py, D-58; skipped without a project id or token). --no-push, --no-copy and
         --no-upload leave those out; without the push there is no upload.
         Before: a warning with Amisia's errors from the game, if any. After: the test list of the
         features of this version from docs/FEATURES.md (a warning when no entry carries it).
testlist the German check list for the user from docs/FEATURES.md: every feature "gebaut" he can check
         alone, newest version first; --all adds the ones that need a group, guild or raid.
tested   sets the status of the named features to "im Spiel geprüft (today)", --raid "im Raid bewährt".
errors   the Lua errors the game caught that name Amisia (--all: every addon's), from the error
         catcher's SavedVariables (default ~/addons/_SavedVariables/!BugGrabber.lua). check and
         release mention them without failing; a missing file says nothing.
perf     Amisia's measurements of its own CPU time (/amisia leistung in the game, F-184): the saved runs
         of the SavedVariables (default ~/addons/_SavedVariables/Amisia.lua), newest first, each with its
         head and its costliest rows (--rows, default 20), via tools/perf_report.py.

The tests need lupa: without it in this Python, the build starts again in ~/.venvs/amisia.
"""
import argparse
import contextlib
import os
import re
import shutil
import subprocess
import sys
import time
import zipfile

try:
    import fcntl
except ImportError:     # Windows: no lock there
    fcntl = None

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if os.path.dirname(os.path.abspath(__file__)) not in sys.path:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import modules  # noqa: E402  (the parts and their folders, F-202, F-228)

ADDON_REL = 'Amisia'
VENV_PY = os.path.expanduser('~/.venvs/amisia/bin/python')
WAGO = os.path.expanduser('~/addons/_wago')
SNAPSHOTS = '/tmp/amisia-snapshots'
NODE_DIRS = (os.path.expanduser('~/.local/node/bin'),)
LUAPARSE_DIRS = (os.path.join(ROOT, 'node_modules'), os.path.expanduser('~/addons/VuloForeverUI/tools/node_modules'))
TRAILER = 'Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>'
RELEASE_SUBJECT = re.compile(r'^Amisia (\d+\.\d+\.\d+): ')
REPO_URL = 'https://github.com/amisia-loot/amisia'
# the release zip: built by every release, uploaded to CurseForge, never committed (.gitignore; D-251)
ZIP_REL = 'dist/Amisia.zip'
CHANGELOG_HEAD = ('# Changelog\n\nWhat changed in each release of Amisia, in English (D-60). New notes go under the\n'
                  'heading "Unreleased" with the change itself; `build.py release` turns them into the version\'s section.\n')
UNRELEASED = '## Unreleased'

VERSION_LINE = re.compile(r'^(## Version:[ \t]*)(\S+)[ \t]*$', re.M)
TEXT_EXT = ('.lua', '.toc', '.xml', '.txt', '.md')
FEATURES_REL = 'docs/FEATURES.md'


def say(msg=''):
    print(msg, flush=True)


def run(cmd, cwd=ROOT, env=None, capture=False):
    """Runs cmd; with capture the output comes back as text (stdout and stderr together)."""
    if capture:
        p = subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        return p.returncode, p.stdout
    return subprocess.run(cmd, cwd=cwd, env=env).returncode, ''


def git(root, *args, check=True):
    p = subprocess.run(['git', *args], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if check and p.returncode != 0:
        raise SystemExit(f'git {" ".join(args)}: {p.stderr.strip()}')
    return p.stdout


def tool_module(name):
    """A module of tools/ (features, game_errors, ...)."""
    tools = os.path.join(ROOT, 'tools')
    if tools not in sys.path:
        sys.path.insert(0, tools)
    return __import__(name)


def has_lupa():
    try:
        import lupa  # noqa: F401
        return True
    except ImportError:
        return False


# ---------------------------------------------------------------- TOC
# The core and its modules (F-202, D-130): one addon folder each, its TOC <folder>.toc at its root. The
# core's TOC holds the version (D-16); the modules' TOCs carry the same (set_toc_version, check_toc).
ADDON_FOLDERS = tuple(modules.FOLDERS[m] for m in modules.PARTS)   # the core first (F-228, D-158)


def addon_folders(root=ROOT):
    """The addon folders that exist under root (core first), each with its TOC."""
    return [f for f in ADDON_FOLDERS if os.path.isfile(os.path.join(root, f, f + '.toc'))]


def toc_path(root, folder=ADDON_REL):
    return os.path.join(root, folder, folder + '.toc')


def toc_version(root=ROOT, folder=ADDON_REL):
    with open(toc_path(root, folder), encoding='utf-8') as fh:
        m = VERSION_LINE.search(fh.read())
    return m.group(2) if m else None


def set_toc_version(root, version):
    """## Version in the core's TOC and in every module's."""
    for folder in addon_folders(root):
        path = toc_path(root, folder)
        with open(path, encoding='utf-8', newline='') as fh:
            text = fh.read()
        new, n = VERSION_LINE.subn(lambda m: m.group(1) + version, text, count=1)
        if n != 1:
            raise SystemExit('no "## Version:" line in ' + path)
        with open(path, 'w', encoding='utf-8', newline='') as fh:
            fh.write(new)


# The classic clients load a TOC with their suffix instead of <folder>.toc. They do not honour
# [AllowLoadGameType camelot] (TBC Anniversary loaded the gear part with it), so their TOCs are the
# folder's TOC without the Forever parts (D-57): without the lines with the camelot mark, and without
# any file when the folder's ## Interface does not name that client (the modules, Forever only, D-130, D-158).
# Written by flavor_tocs and checked by check_toc.
FLAVORS = {'_TBC': '20506', '_Vanilla': '11509'}
FLAVOR_TOCS = {'Amisia' + suffix + '.toc': interface for suffix, interface in FLAVORS.items()}
FOREVER_TAG = '[AllowLoadGameType camelot]'


def flavor_toc(text, interface, folder=ADDON_REL):
    """A folder's TOC text for a classic client: its interface number, no Forever part."""
    m = re.search(r'^## Interface:(.*)$', text, re.M)
    targets = re.findall(r'\d+', m.group(1)) if m else []
    none = interface not in targets
    note = (f'# Written by tools/build.py from {folder}.toc (D-57, D-130): {folder} loads on WoW Forever only, '
            f'this client gets no file. Edit {folder}.toc.\n') if none else \
        f'# Written by tools/build.py from {folder}.toc (D-57): without the Forever-only files. Edit {folder}.toc.\n'
    out, noted = [], False
    for line in text.splitlines(keepends=True):
        if line.startswith('## Interface:'):
            line = f'## Interface: {interface}\n'
        elif line.startswith('##'):
            pass
        elif not noted:
            # after the "## Field:" lines
            out.append(note)
            noted = True
        if noted and line.strip() and not line.startswith('#') and (none or FOREVER_TAG in line):
            continue
        out.append(line)
    if not noted:
        out.append(note)
    return ''.join(out)


def flavor_toc_names(root=ROOT):
    """The classic TOCs relative to root ("Amisia_Gear/Amisia_Gear_TBC.toc"), every folder's."""
    return [f'{folder}/{folder}{suffix}.toc' for folder in addon_folders(root) for suffix in FLAVORS]


def flavor_tocs(root=ROOT, write=False):
    """{path: (wanted text, current text or None)} of the classic TOCs; write=True writes them."""
    out = {}
    for folder in addon_folders(root):
        with open(toc_path(root, folder), encoding='utf-8', newline='') as fh:
            base = fh.read()
        for suffix, interface in FLAVORS.items():
            path = os.path.join(root, folder, folder + suffix + '.toc')
            want = flavor_toc(base, interface, folder)
            have = None
            if os.path.exists(path):
                with open(path, encoding='utf-8', newline='') as fh:
                    have = fh.read()
            if write and have != want:
                with open(path, 'w', encoding='utf-8', newline='') as fh:
                    fh.write(want)
                have = want
            out[path] = (want, have)
    return out


def toc_files(root=ROOT, folder=ADDON_REL):
    """The files a folder's TOC loads, as paths relative to the folder with "/"."""
    out = []
    with open(toc_path(root, folder), encoding='utf-8') as fh:
        for line in fh:
            line = line.strip()
            if line and not line.startswith('#'):
                out.append(re.sub(r'\s*\[[^\]]*\]', '', line).replace('\\', '/'))
    return out


def version_key(v):
    return tuple(int(x) for x in v.split('.'))


# ---------------------------------------------------------------- data
# the client tables tools/build_magescrolls.py needs (its REQUIRED; kept here so build.py imports no builder)
MAGESCROLL_TABLES = ['ItemSparse', 'Item', 'SkillLine', 'SkillLineAbility', 'Spell', 'SpellName', 'SpellMisc', 'SpellEffect',
                     'ItemEffect', 'ItemXItemEffect']
# the client tables tools/build_raidcheck.py needs (its REQUIRED)
RAIDCHECK_TABLES = ['Item', 'ItemEffect', 'ItemXItemEffect', 'SpellEffect', 'SpellMisc', 'SpellDuration', 'SpellName']
# the client tables tools/build_raidbuffs.py needs (its REQUIRED)
RAIDBUFF_TABLES = ['SpellName', 'SkillLineAbility', 'SkillRaceClassInfo', 'ChrClasses']
# the client tables tools/build_enchants.py needs (its REQUIRED)
ENCHANT_TABLES = ['SpellEffect', 'SpellItemEnchantment', 'SpellEquippedItems', 'SkillLineAbility', 'ItemEffect',
                  'ItemXItemEffect', 'Item', 'ItemSparse']

# the client tables tools/build_auras.py needs (its REQUIRED)
AURA_TABLES = ['SkillLine', 'SkillLineAbility', 'SpellName', 'SpellMisc', 'SpellEffect']


def data_steps(sv=None, wago=WAGO, refresh_att=False):
    """The data builds in dependency order: (name, script, args, client tables it needs or None,
    what happens without them: 'skip' or the args to use instead)."""
    sv_args = ['--sv', sv] if sv else []
    return [
        # the scan archive first: the SavedVariables' scan joins it, the builds read both, and the
        # marker Data/ScanDone.lua tells the addon what it may trim
        ('scan archive', 'build_scan_archive.py', ['update', '--branches', '--wago', wago] + sv_args, None, None),
        # what players outside the guild sent (F-356): the gear, map and dungeon quest builds read it
        ('finds', 'build_finds.py', ['update'] + sv_args, None, None),
        # the dungeon facts first: the gear build places dungeon sources by them
        ('dungeons', 'build_dungeons.py', ['--wago', wago] + sv_args, [('LFGDungeons', 'AreaTable')], []),
        # the bosses' spells (F-352): the dungeon facts' NPCs, the boss spell cache, the client's spell tables
        ('boss spells', 'build_boss_spells.py', ['--wago', wago], ['SpellName', 'SpellMisc', 'SpellEffect'], 'skip'),
        ('gear', 'build_gear.py', ['--wago', wago] + sv_args + (['--refresh-att'] if refresh_att else []), None, None),
        ('map', 'build_map.py', ['--wago', wago] + sv_args, None, None),
        ('dungeon quests', 'build_dungeonquests.py', ['--wago', wago] + sv_args, None, None),
        ('quests', 'build_quests.py', ['--wago', wago], None, None),
        # the quest items' quests (F-173): ATT, the start items of ItemSparse, the own links of the SavedVariables
        ('quest items', 'build_questitems.py', ['--wago', wago] + sv_args, None, None),
        ('professions', 'build_professions.py', ['--wago', wago] + sv_args, ['ItemSparse', 'SkillLineAbility'], 'skip'),
        ('talents', 'build_talents.py', ['--wago', wago], 'talents', 'skip'),
        # the ranks of the class spells for the module Auras (F-393, D-300)
        ('auras', 'build_auras.py', ['--wago', wago], AURA_TABLES, 'skip'),
        # after the gear build's --refresh-att: the library books and world drops of the AllTheThings cache
        ('mage scrolls', 'build_magescrolls.py', ['--wago', wago], MAGESCROLL_TABLES, 'skip'),
        # the raid check's flasks, elixirs, food and class buffs (SpellEquippedItems optional)
        ('raid check', 'build_raidcheck.py', ['--wago', wago], RAIDCHECK_TABLES, 'skip'),
        # the buffs of the lineup (F-224): after the talents, whose data says which buff is a talent
        ('raid buffs', 'build_raidbuffs.py', ['--wago', wago], RAIDBUFF_TABLES, 'skip'),
        # the permanent enchantments of the enchant suggestions (F-128)
        ('enchants', 'build_enchants.py', ['--wago', wago], ENCHANT_TABLES, 'skip'),
        ('dungeon art', 'build_dungeonart.py', ['--wago', wago], ['Map', 'LoadingScreens'], []),
        # the tile maps of the dungeons without the client's uiMap art (F-270, D-202): ForeverDB's cache, after the facts
        ('dungeon maps', 'build_dungeonmaps.py', [], None, None),
        # the flight masters the position in instances is measured by (F-290, D-218)
        ('nav anchors', 'build_navanchors.py', ['--wago', wago], ['TaxiNodes'], 'skip'),
        # the raids' set tokens and the set pieces they stand for (F-295, D-221); after the scan archive
        ('tier tokens', 'build_tiertokens.py', ['--wago', wago], ['ItemSet'], 'skip'),
        # the guild's boss kills (F-187, D-119): the SavedVariables into tools/drop_obs.json (the site that showed
        # them is gone, D-251); before the BiS build, which reads the archive
        ('drop archive', 'build_scan.py', sv_args, None, None),
        ('bis', 'build_bis.py', ['--wago', wago] + sv_args, None, None),
        # last: reads the NPC ids of the files above; the quest list from QuestV2, the scanned names (D-104)
        ('scan lists', 'build_scan_lists.py', ['--wago', wago] + sv_args, None, None),
    ]


def missing_tables(needs, wago):
    """The client tables of needs not found in wago. A tuple in needs is "one of these"."""
    tools = os.path.join(ROOT, 'tools')
    if tools not in sys.path:
        sys.path.insert(0, tools)
    import att_data
    if needs == 'talents':
        import build_talents
        needs = build_talents.REQUIRED
    out = []
    for t in needs:
        alts = t if isinstance(t, tuple) else (t,)
        if not any(att_data.wago_csv(wago, a) for a in alts):
            out.append('/'.join(alts))
    return out


def cmd_data(args):
    if args.sv and not os.path.exists(args.sv):
        raise SystemExit('no SavedVariables file ' + args.sv)
    if getattr(args, 'att', None):
        att = os.path.abspath(os.path.expanduser(args.att))
        if not os.path.isdir(os.path.join(att, 'dungeons & raids')):
            raise SystemExit('no AllTheThings download in ' + att)
        # every builder reads att_data.ATT_CACHE, which honours this
        os.environ['AMISIA_ATT_CACHE'] = att
        say(f'AllTheThings download: {att}')
    if args.wago:
        wago = os.path.abspath(os.path.expanduser(args.wago))
        say(f'client tables: {wago} (given)')
    else:
        # the newest, fullest copy of each table (tools/client_tables.py); after the ATT choice above
        tools = os.path.join(ROOT, 'tools')
        if tools not in sys.path:
            sys.path.insert(0, tools)
        import client_tables
        say('client tables (table, version, rows, source; tools/client_tables.py):')
        wago = client_tables.chosen_dir(log=lambda line: say('  ' + line))
    py = sys.executable
    done, skipped = [], []
    for name, script, sargs, needs, without in data_steps(args.sv, wago, args.refresh_att):
        if needs:
            miss = missing_tables(needs, wago)
            if miss:
                note = (f'client tables missing in {wago}: {", ".join(miss)} '
                        f'(build.py tables, or export them on the PC: tools/export_db2.ps1 -Tables {",".join(miss)})')
                if without == 'skip':
                    say(f'skip  {name}: {note}')
                    skipped.append(name)
                    continue
                say(f'note  {name}: {note}; built from the kept snapshot')
                sargs = without
        say(f'---- {name}: tools/{script} {" ".join(sargs)}')
        t0 = time.time()
        rc, _ = run([py, os.path.join(ROOT, 'tools', script)] + sargs)
        if rc != 0:
            say(f'FAIL  {name} (exit {rc}); the later steps did not run')
            return 1
        done.append(f'{name} {time.time() - t0:.0f}s')
    say()
    say('built: ' + ', '.join(done) + (('; skipped: ' + ', '.join(skipped)) if skipped else ''))
    stat = git(ROOT, 'diff', '--stat', '--', *sorted({os.path.relpath(os.path.dirname(f), ROOT) for f in modules.data_files()}), 'tools').rstrip()
    say('changed:\n' + stat if stat else 'changed: nothing (every generated file is current)')
    return 0


def cmd_tables(args):
    """The client tables from wago.tools (tools/fetch_tables.py); the only network step of the data."""
    cmd = [sys.executable, os.path.join(ROOT, 'tools', 'fetch_tables.py')]
    if args.version:
        cmd += ['--version', args.version]
    if args.tables:
        cmd += ['--tables'] + list(args.tables)
    if getattr(args, 'locale', None):
        cmd += ['--locale', args.locale]
    rc, _ = run(cmd)
    return rc


def cmd_questie(args):
    """QuestieDB's Forever data into its cache (tools/questie_data.py, D-157); data never downloads it."""
    rc, _ = run([sys.executable, os.path.join(ROOT, 'tools', 'questie_data.py')])
    return rc


def cmd_bossdb(args):
    """The bosses' spell sources into their cache (tools/boss_db.py, F-352, D-256); data never downloads them."""
    rc, _ = run([sys.executable, os.path.join(ROOT, 'tools', 'boss_db.py')])
    return rc


def cmd_wowsims(args):
    """The WoWSims presets into their cache (tools/wowsims_weights.py, F-230, D-161); data never downloads them."""
    rc, _ = run([sys.executable, os.path.join(ROOT, 'tools', 'wowsims_weights.py')])
    return rc


def cmd_effects(args):
    """What item effects are worth, measured with the WoWSims simulation (tools/effect_values.py, F-358, D-265); by hand,
    for hours the first time; data only reads the result, tools/effect_values.json."""
    rc, _ = run([VENV_PY if os.path.exists(VENV_PY) else sys.executable, os.path.join(ROOT, 'tools', 'effect_values.py')] + args.rest)
    return rc


def cmd_web(args):
    """The fan sites' item pages into their cache, then parsed (tools/web_sources.py, D-157 step 2); data never
    fetches them."""
    cmd = [sys.executable, os.path.join(ROOT, 'tools', 'web_sources.py')]
    for site in args.site or ():
        cmd += ['--site', site]
    if args.limit is not None:
        cmd += ['--limit', str(args.limit)]
    if args.parse:
        cmd += ['--parse']
    rc, _ = run(cmd)
    return rc


def cmd_sources(args):
    """The open community sources into their cache (tools/open_sources.py, D-201); data never downloads them."""
    import att_data
    import questie_data
    # the two older sources in the daily run too (D-262), each its own reader and cache
    own = {'allthethings': ('att_data.py', att_data.ATT_CACHE), 'questie': ('questie_data.py', questie_data.QUESTIE_CACHE)}
    if args.back:
        for name, (_, cache) in own.items():
            if os.path.isdir(cache + '_prev'):
                shutil.rmtree(cache, ignore_errors=True)
                shutil.copytree(cache + '_prev', cache)
                say(f'{name}: back to the download before the last one')
        return 0
    only = args.only or []
    rc = 0
    if not only or any(n not in own for n in only):
        cmd = [sys.executable, os.path.join(ROOT, 'tools', 'open_sources.py')]
        for name in only:
            if name not in own:
                cmd += ['--only', name]
        rc, _ = run(cmd)
    for name, (script, cache) in own.items():
        if only and name not in only:
            continue
        if os.path.isdir(cache):
            shutil.rmtree(cache + '_prev', ignore_errors=True)
            shutil.copytree(cache, cache + '_prev')
        code, _ = run([sys.executable, os.path.join(ROOT, 'tools', script)])
        rc = rc or code
    return rc


def cmd_diff(args):
    """What a new client build brings (tools/build_diff.py, D-103); reads only the tables on disk."""
    cmd = [sys.executable, os.path.join(ROOT, 'tools', 'build_diff.py')] + list(args.builds)
    if args.out:
        cmd += ['--out', args.out]
    rc, _ = run(cmd)
    return rc


# ---------------------------------------------------------------- check
def node_env():
    node = shutil.which('node') or next((os.path.join(d, 'node') for d in NODE_DIRS
                                         if os.path.exists(os.path.join(d, 'node'))), None)
    env = dict(os.environ)
    paths = [p for p in [env.get('NODE_PATH')] + list(LUAPARSE_DIRS) if p and os.path.isdir(p)]
    if paths:
        env['NODE_PATH'] = os.pathsep.join(paths)
    return node, env


def luacheck_cmd():
    found = shutil.which('luacheck') or (os.path.expanduser('~/.local/bin/luacheck')
                                         if os.path.exists(os.path.expanduser('~/.local/bin/luacheck')) else None)
    return found


def addon_files(root=ROOT, folder=None):
    """The files of an addon folder relative to it; without folder those of every folder relative to
    root ("Amisia_Gear/Gear/Bis.lua")."""
    if folder is None:
        return [f'{d}/{rel}' for d in addon_folders(root) for rel in addon_files(root, d)]
    base = os.path.join(root, folder)
    out = []
    for d, dirs, files in os.walk(base):
        dirs[:] = sorted(x for x in dirs if not x.startswith('.'))
        for f in sorted(files):
            if not f.startswith('.'):
                out.append(os.path.relpath(os.path.join(d, f), base).replace(os.sep, '/'))
    return out


def check_utf8(root=ROOT):
    """Every text file of the addon is UTF-8 without a byte order mark. Returns the problems."""
    bad = []
    for rel in addon_files(root):
        if not rel.lower().endswith(TEXT_EXT):
            continue
        with open(os.path.join(root, rel), 'rb') as fh:
            data = fh.read()
        if data.startswith(b'\xef\xbb\xbf'):
            bad.append(f'{rel}: byte order mark')
        try:
            data.decode('utf-8')
        except UnicodeDecodeError as e:
            line = data[:e.start].count(b'\n') + 1
            bad.append(f'{rel}:{line}: not UTF-8 ({e.reason})')
    return bad


def check_toc(root=ROOT):
    """Each folder's TOC lists only files that exist, every .lua and .xml of the folder is in it (but the client's
    own Bindings.xml), a path
    stands in one folder only, the classic TOCs are current and the modules carry the core's version."""
    bad, seen = [], {}
    version = toc_version(root)
    for folder in addon_folders(root):
        listed = toc_files(root, folder)
        # Bindings.xml (F-229, the key bindings) is read by the client by itself and must not stand in the TOC
        have = [f for f in addon_files(root, folder) if f.endswith(('.lua', '.xml')) and f != 'Bindings.xml']
        pre = '' if folder == ADDON_REL else folder + '/'
        bad += [f'{pre}{f}: in the TOC, but no such file' for f in listed if f not in have]
        bad += [f'{pre}{f}: not in the TOC' for f in have if f not in listed]
        dup = sorted({f for f in listed if listed.count(f) > 1})
        bad += [f'{pre}{f}: twice in the TOC' for f in dup]
        for f in have:
            if f in seen:
                bad.append(f'{f}: in {seen[f]} and in {folder} (a path stands in one folder only)')
            seen.setdefault(f, folder)
        if folder != ADDON_REL and toc_version(root, folder) != version:
            bad.append(f'{folder}.toc: ## Version {toc_version(root, folder)} is not the core\'s {version} '
                       f'(python3 tools/build.py tocs)')
    for path, (want, have) in flavor_tocs(root).items():
        if want != have:
            bad.append(f'{os.path.basename(path)}: not current with {os.path.basename(os.path.dirname(path))}.toc '
                       f'(python3 tools/build.py tocs)')
    return bad


def fail_lines(out, limit=25):
    """The lines of a tool's output worth showing on a failure."""
    lines = [ln for ln in out.splitlines() if ln.strip()]
    keep = [ln for ln in lines if re.match(r'\s*(FAIL|FAILED|ERROR|E\s|\S+:\d+:\d+:|\s{6}\S)', ln)]
    return (keep or lines)[-limit:]


def run_long(quick, long_, timed, report, out=None):
    """The check's order: every quick step one after the other; when none failed, the long steps side by side
    (CHECK_JOBS at once), each reported as it ends; after a failed quick step the long ones are reported as skipped."""
    out = out or say
    failed = False
    for name, fn in quick:
        status, detail, took = timed(fn)
        report(name, status, detail, took)
        failed = failed or status == 'FAIL'
    if failed:
        for name, _ in long_:
            report(name, 'skip', ['not run: a quick step failed first'], 0.0)
        return
    out(f'... {len(long_)} long steps side by side')
    from concurrent.futures import ThreadPoolExecutor, as_completed
    with ThreadPoolExecutor(max_workers=CHECK_JOBS) as pool:
        jobs = {pool.submit(timed, fn): name for name, fn in long_}
        for job in as_completed(jobs):
            status, detail, took = job.result()
            report(jobs[job], status, detail, took)


# The check's long steps (the addon tests twice, the layout rules) run side by side; the quick ones go first, and a
# quick step that fails stops the check before the long ones (user 2026-12-16: a failed release check cost 26 min).
CHECK_JOBS = 3


# Only one check at a time on the machine (D-301): a release and the timer's data run checked side by side on
# 2026-12-28, six long steps of several GB each, and the N100 (16 GB) froze. The system frees the lock when its
# process ends, however it ends.
CHECK_LOCK = os.path.expanduser('~/.cache/amisia-check.lock')
CHECK_LOCK_ENV = 'AMISIA_CHECK_LOCK_HELD'


@contextlib.contextmanager
def one_check(path=None, out=None):
    """Holds the machine's check lock; waits, and says so once, while another check holds it. A check started from
    within one (the mark in the environment) does not wait; without fcntl (Windows) there is no lock."""
    if fcntl is None or os.environ.get(CHECK_LOCK_ENV):
        yield
        return
    path = path or CHECK_LOCK
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'a+', encoding='utf-8') as fh:
        try:
            fcntl.flock(fh, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            fh.seek(0)
            (out or say)(f'... waiting: another check is running ({fh.read().strip() or "unknown"})')
            fcntl.flock(fh, fcntl.LOCK_EX)
        fh.seek(0)
        fh.truncate()
        fh.write(f'pid {os.getpid()} in {ROOT}\n')
        fh.flush()
        os.environ[CHECK_LOCK_ENV] = '1'
        try:
            yield
        finally:
            os.environ.pop(CHECK_LOCK_ENV, None)


def cmd_check(args=None):
    with one_check():
        return run_check()


def run_check():
    py = sys.executable
    node, env = node_env()
    results = []

    def report(name, status, detail, took):
        results.append(status)
        say(f'{status:<5} {name} ({took:.1f}s)' + (f': {detail[0]}' if status == 'skip' and detail else ''))
        if status == 'FAIL':
            for ln in detail:
                say('      ' + ln)

    def timed(fn):
        t0 = time.time()
        status, detail = fn()
        return status, detail, time.time() - t0

    def syntax():
        if not node:
            return 'skip', ['node not found']
        rc, out = run([node, os.path.join(ROOT, 'tests', 'syntax.cjs')], env=env, capture=True)
        if rc == 2:
            return 'skip', ['luaparse not found (npm install luaparse, or NODE_PATH)']
        n = sum(1 for ln in out.splitlines() if ln.startswith('ok'))
        return ('ok', [f'{n} files']) if rc == 0 else ('FAIL', fail_lines(out))

    def addon_tests():
        rc, out = run([py, os.path.join(ROOT, 'tests', 'run.py')], capture=True)
        return ('ok', []) if rc == 0 else ('FAIL', fail_lines(out))

    def addon_tests_en():
        rc, out = run([py, os.path.join(ROOT, 'tests', 'run.py'), '--locale', 'enUS'], capture=True)
        summary = [ln for ln in out.splitlines() if ln.startswith('locale ')]
        return ('ok', summary) if rc == 0 else ('FAIL', fail_lines(out))

    def translations():
        rc, out = run([py, os.path.join(ROOT, 'tools', 'l10n.py'), 'check'], capture=True)
        lines = [ln for ln in out.splitlines() if ln.strip()]
        return ('ok', []) if rc == 0 else ('FAIL', lines[-40:])

    def layout_rules():
        rc, out = run([py, os.path.join(ROOT, 'tools', 'ui_layout.py'), 'rules'], capture=True)
        if rc == 0:
            return 'ok', []
        lines = [ln for ln in out.splitlines() if ln.strip()]
        return 'FAIL', lines[-40:]

    def tool_tests():
        rc, out = run([py, '-m', 'pytest', os.path.join(ROOT, 'tools', 'tests'), '-q', '-p', 'no:cacheprovider'],
                      capture=True)
        return ('ok', []) if rc == 0 else ('FAIL', fail_lines(out))

    def utf8():
        bad = check_utf8()
        return ('ok', []) if not bad else ('FAIL', bad)

    def toc():
        bad = check_toc()
        return ('ok', []) if not bad else ('FAIL', bad)

    def luacheck():
        exe = luacheck_cmd()
        if not exe:
            return 'skip', ['luacheck not installed (see tools/README.md)']
        rc, out = run([exe, '--no-color', '--formatter', 'plain', *addon_folders()], capture=True)
        return ('ok', []) if rc == 0 else ('FAIL', fail_lines(out, 40))

    quick = [('syntax (luaparse, Lua 5.1)', syntax),
             ('translations (tools/l10n.py check: no German outside L, enUS complete)', translations),
             ('UTF-8 of the addon files', utf8),
             ('TOC against the addon folder', toc),
             ('luacheck', luacheck),
             ('tool tests (pytest tools/tests, incl. generated files current)', tool_tests)]
    long_ = [('addon tests (tests/run.py)', addon_tests),
             ('addon tests in English (run.py --locale enUS: no Lua error, no missing text)', addon_tests_en),
             ('layout rules (tools/ui_layout.py rules, every page and window)', layout_rules)]
    run_long(quick, long_, timed, report, say)
    note = game_errors_note()
    if note:
        say(note[0])
        for ln in note[1:]:
            say('      ' + ln)
    failed = results.count('FAIL')
    skipped = results.count('skip')
    say(('check: %d failed' % failed if failed else 'check: all ok') + (', %d skipped' % skipped if skipped else ''))
    return 1 if failed else 0


# ---------------------------------------------------------------- errors from the game
def game_errors_note(path=None, limit=10):
    """Lines about Amisia's errors in the error catcher's file ("Fehler aus dem Spiel: N" first), or []
    when the file is missing or holds none of Amisia's. Never raises."""
    ge = tool_module('game_errors')
    path = path or ge.DEFAULT_SV
    try:
        found = ge.amisia_errors(path)
    except Exception as e:  # an unreadable file is a note, never a failure
        return [f'note  Fehler aus dem Spiel: Datei nicht lesbar ({str(e).splitlines()[0][:120]})']
    if not found or not found[1]:
        return []
    session, errors = found
    out = [f'note  Fehler aus dem Spiel: {len(errors)} (python3 tools/build.py errors)']
    out += ge.lines(errors, session)[:limit]
    if len(errors) > limit:
        out.append(f'... und {len(errors) - limit} weitere')
    return out


def cmd_errors(args):
    ge = tool_module('game_errors')
    text, rc = ge.report(os.path.expanduser(args.sv), all_=args.all)
    say(text)
    return rc


def cmd_perf(args):
    pr = tool_module('perf_report')
    text, rc = pr.report(os.path.expanduser(args.sv), rows=args.rows)
    say(text)
    return rc


# ---------------------------------------------------------------- features and test list
def load_features(root=ROOT):
    """The entries of docs/FEATURES.md, or None when the file is missing."""
    path = os.path.join(root, FEATURES_REL)
    if not os.path.exists(path):
        return None
    return tool_module('features').load(path)


def cmd_testlist(args):
    fe = tool_module('features')
    try:
        feats = load_features()
    except fe.FeatureError as e:
        say(f'{FEATURES_REL}:\n{e}')
        return 1
    if feats is None:
        say(f'no {FEATURES_REL}')
        return 1
    text = fe.testlist(feats, all_=args.all, version=toc_version())
    if args.out:
        with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
        say(f'written: {args.out}')
    else:
        say(text.rstrip('\n'))
    return 0


def cmd_tested(args):
    fe = tool_module('features')
    path = os.path.join(ROOT, FEATURES_REL)
    with open(path, encoding='utf-8', newline='') as fh:
        text = fh.read()
    try:
        new, msgs = fe.mark_tested(text, args.ids, raid=args.raid, day=time.strftime('%Y-%m-%d'))
    except fe.FeatureError as e:
        say(str(e))
        return 1
    with open(path, 'w', encoding='utf-8', newline='') as fh:
        fh.write(new)
    for m in msgs:
        say(m)
    say(f'{FEATURES_REL} updated; commit it')
    return 0


def release_test_list(root, version):
    """What release prints at the end: the features of this version and their checks, or a warning."""
    fe = tool_module('features')
    try:
        feats = load_features(root)
    except fe.FeatureError as e:
        return [f'WARNING: {FEATURES_REL} does not parse, no test list:', *str(e).splitlines()[:10]]
    if feats is None:
        return [f'WARNING: no {FEATURES_REL}, no test list for {version}']
    text = fe.release_list(feats, version)
    if not text:
        return [f'WARNING: no feature in {FEATURES_REL} carries {version}: add the entries of this release '
                f'(Version: {version}) with their checks and commit them']
    return text.rstrip('\n').split('\n')


# ---------------------------------------------------------------- release
def build_zip(root, out=None):
    """dist/Amisia.zip (untracked, .gitignore; D-251) from the tracked files of the addon folders (the core and its modules, one
    top folder each: Amisia/, Amisia_Gear/, Amisia_Dungeons/, Amisia_Talents/,
    Amisia_Quests/, Amisia_Characters/, Amisia_Professions/, Amisia_Auras/), without dotfiles."""
    out = out or os.path.join(root, ZIP_REL)
    n = 0
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zf:
        for folder in addon_folders(root):
            files = [f for f in git(root, 'ls-files', '--', folder).splitlines() if f]
            base = os.path.join(root, folder)
            for rel in sorted(files):
                inner = os.path.relpath(os.path.join(root, rel), base).replace(os.sep, '/')
                if any(part.startswith('.') for part in inner.split('/')):
                    continue
                path = os.path.join(root, rel)
                if not os.path.isfile(path):
                    continue
                zf.write(path, folder + '/' + inner)
                n += 1
    return out, n


def commits_since_release(root):
    """The subjects of the commits after the last release commit ("Amisia X.Y.Z: ..."), oldest first."""
    out = []
    for line in git(root, 'log', '--no-merges', '--format=%s').splitlines():
        if RELEASE_SUBJECT.match(line):
            break
        out.append(line)
    return list(reversed(out))


def changelog_parts(text):
    """(the notes under "## Unreleased", the released sections after them) of a CHANGELOG.md text."""
    body = text[text.index('\n## '):] if '\n## ' in text else ''
    m = re.search(r'^## Unreleased[ \t]*\n(.*?)(?=^## |\Z)', body, re.M | re.S)
    if not m:
        return '', body.strip('\n')
    return m.group(1).strip('\n'), (body[:m.start()] + body[m.end():]).strip('\n')


def release_heading(version, previous, day):
    """The heading and link line of a version's section (D-60)."""
    links = f'[Full Changelog]({REPO_URL}/compare/v{previous}...v{version}) ' if previous else ''
    return (f'## [v{version}]({REPO_URL}/releases/tag/v{version}) ({day})\n\n'
            f'{links}[Previous Releases]({REPO_URL}/releases)\n')


def update_changelog(root, version, previous, day):
    """Turns the English notes under "## Unreleased" into the section of version (D-60) and leaves an
    empty "## Unreleased" above it. Stops without notes: the commit subjects are German."""
    path = os.path.join(root, 'CHANGELOG.md')
    old = ''
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            old = fh.read()
    notes, rest = changelog_parts(old)
    if re.search(r'^## \[?v?' + re.escape(version) + r'[\] ]', rest, re.M):
        raise SystemExit(f'CHANGELOG.md already has {version}')
    if not notes.strip():
        raise SystemExit('CHANGELOG.md: write the English notes of this release under "## Unreleased" first '
                         '(- type(scope): summary (F-xxx), then a short paragraph; D-60)')
    section = release_heading(version, previous, day) + '\n' + notes + '\n'
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(CHANGELOG_HEAD + '\n' + UNRELEASED + '\n\n' + section + ('\n' + rest + '\n' if rest else ''))
    return path


def changelog_section(root, version):
    """The released section of version without its heading line (what CurseForge and GitHub show)."""
    with open(os.path.join(root, 'CHANGELOG.md'), encoding='utf-8') as fh:
        text = fh.read()
    m = re.search(r'^## \[?v?' + re.escape(version) + r'[\] ][^\n]*\n(.*?)(?=^## |\Z)', text, re.M | re.S)
    return m.group(1).strip() if m else ''


def github_release(root, version):
    """The tag v<version> as a GitHub release with the changelog section (gh); 0 when it is there."""
    notes = changelog_section(root, version)
    p = subprocess.run(['gh', 'release', 'create', f'v{version}', '--title', f'Amisia {version}', '--notes-file', '-',
                        '--verify-tag'], cwd=root, input=notes, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.returncode != 0:
        say('gh release: ' + (p.stderr or p.stdout).strip())
    return p.returncode


def last_release_commit(root):
    """The hash of the last release commit ("Amisia X.Y.Z: ..."), or None."""
    for line in git(root, 'log', '--no-merges', '--format=%H %s').splitlines():
        sha, _, subject = line.partition(' ')
        if RELEASE_SUBJECT.match(subject):
            return sha
    return None


def toc_lines(text):
    """The file lines of a TOC (no ## metadata, no comments, no blank lines)."""
    return [ln.strip() for ln in text.splitlines() if ln.strip() and not ln.lstrip().startswith('#')]


def restart_note(root, since):
    """What the player has to do in the game after this release: the client reads the TOC and finds
    new textures only when it starts, so a new or removed file in the TOC or a new file under Media
    needs a full restart; everything else a /reload. Compares the commit since with HEAD."""
    if not since:
        return 'Im Spiel: WoW ganz neu starten (erste Version, /reload reicht nicht).'
    why = []
    for toc in [f'{d}/{d}.toc' for d in addon_folders(root)] + flavor_toc_names(root):
        old = git(root, 'show', f'{since}:{toc}', check=False)
        new = git(root, 'show', f'HEAD:{toc}', check=False)
        if toc_lines(old) != toc_lines(new):
            why.append('neue Dateien in der TOC')
            break
    media = git(root, 'diff', '--name-only', '--diff-filter=AR', since, 'HEAD', '--',
                *[d + '/Media' for d in addon_folders(root)]).strip()
    if media:
        why.append('neue Bilder')
    if why:
        return f'Im Spiel: WoW ganz neu starten ({", ".join(why)}; /reload reicht nicht).'
    return 'Im Spiel: /reload.'


def default_summary(subjects, limit=200):
    text = '; '.join(subjects) if subjects else 'maintenance'
    return text if len(text) <= limit else text[:limit - 1].rstrip() + '…'


def release(root, version, summary=None, push=True, copy=True, check=None, day=None, errors_sv=None,
            upload=None, publish=None):
    """The release steps; check() returns 0 when everything passes. Returns the exit code. Before it, a
    warning with Amisia's errors from the game (errors_sv, default the synced file); after it, the
    test list of this version's features. upload(root) sends the pushed zip to CurseForge (cmd_release
    passes tools/curseforge.py's; None leaves it out). After the push the commit gets the tag v<version>
    (pushed too) and publish(root, version) makes it a GitHub release (cmd_release passes
    github_release; None leaves it out)."""
    if not re.fullmatch(r'\d+\.\d+\.\d+', version or ''):
        raise SystemExit('the version is X.Y.Z: ' + str(version))
    current = toc_version(root)
    if current and version_key(version) <= version_key(current):
        raise SystemExit(f'{version} is not newer than the TOC version {current}')
    dirty = git(root, 'status', '--porcelain', '--untracked-files=no').strip()
    untracked = git(root, 'ls-files', '--others', '--exclude-standard', '--', *addon_folders(root)).strip()
    if dirty or untracked:
        raise SystemExit('the tree is not clean; commit or stash first:\n' + '\n'.join(filter(None, [dirty, untracked])))
    branch = git(root, 'rev-parse', '--abbrev-ref', 'HEAD').strip()
    if push and branch != 'main':
        raise SystemExit(f'releases are pushed from main, this is {branch} (or use --no-push)')

    touched = [f'{d}/{d}.toc' for d in addon_folders(root)] + flavor_toc_names(root) + ['CHANGELOG.md']
    # the news after an update (F-236): written for the new version where the addon ships the file
    news = whatsnew_rel(root)
    if news:
        touched.append(news)
    previous = last_release_commit(root)
    note = game_errors_note(errors_sv)
    if note:
        say('WARNING: the game caught errors of Amisia; released anyway. Fixed already? Otherwise look first:')
        for ln in note:
            say('  ' + ln)

    built = []

    def undo():
        """Back to HEAD: no version bump or changelog entry is left behind by a failed release, nor the zip it
        built (dist/, never committed, D-251): a later upload must not send a version that was not released."""
        git(root, 'reset', '-q', '--', *touched, check=False)
        for rel in touched:
            if git(root, 'ls-files', '--', rel).strip():
                git(root, 'checkout', '--', rel, check=False)
            elif os.path.exists(os.path.join(root, rel)):
                os.remove(os.path.join(root, rel))
        for path in built:
            if os.path.exists(path):
                os.remove(path)

    try:
        set_toc_version(root, version)
        flavor_tocs(root, write=True)
        if news:
            tool_module('build_whatsnew').write(root, version)
        say(f'TOC: {current} -> {version}; running check')
        if (check or cmd_check)() != 0:
            undo()
            say(f'check failed: nothing released, the TOC stays at {current}')
            return 1
        zpath, n = build_zip(root)
        built.append(zpath)
        say(f'{os.path.relpath(zpath, root)}: {n} files')
        subjects = commits_since_release(root)
        update_changelog(root, version, current, day or time.strftime('%Y-%m-%d'))
        message = f'Amisia {version}: {summary or default_summary(subjects)}\n\n{TRAILER}\n'
        git(root, 'add', '--', *touched)
        p = subprocess.run(['git', 'commit', '-q', '-F', '-'], cwd=root, input=message, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if p.returncode != 0:
            raise SystemExit('git commit: ' + p.stderr.strip())
    except BaseException:
        undo()
        raise
    say('committed ' + git(root, 'log', '-1', '--format=%h %s').strip())
    git(root, 'tag', f'v{version}')
    rc = 0
    if push:
        rc, _ = run(['git', 'push', 'origin', 'main', f'refs/tags/v{version}'], cwd=root)
        if rc != 0:
            say('push failed: the release commit is local; push it by hand, then run tools/release_addon.sh')
            rc, copy, upload, publish = 1, False, None, None
    if push and publish and publish(root, version) != 0:
        say(f'WARNING: no GitHub release for v{version}: python3 tools/build.py github-release {version}')
        rc = 1
    if copy:
        rc, _ = run(['bash', os.path.join(root, 'tools', 'release_addon.sh')], cwd=root)
        rc = 1 if rc != 0 else 0
    if push and upload and upload(root) != 0:
        say('WARNING: the release is out, CurseForge has not got it: python3 tools/curseforge.py upload')
        rc = 1
    say()
    say(restart_note(root, previous))
    say()
    for ln in release_test_list(root, version):
        say(ln)
    return rc


def cmd_snapshots(args):
    tools = os.path.join(ROOT, 'tools')
    if tools not in sys.path:
        sys.path.insert(0, tools)
    import ui_layout
    argv = ['snapshots', '--out', args.out, '--scale', str(args.scale), '--locale', args.locale]
    if args.compare:
        argv += ['--compare', args.compare]
    if args.mono:
        argv.append('--mono')
    if args.only:
        argv += ['--only', args.only]
    argv += ['--jobs', str(args.jobs)]
    return ui_layout.main(argv)


def cmd_tocs(args=None):
    # the modules carry the core's version (D-16, D-130), then every folder's classic TOCs
    version = toc_version()
    for folder in addon_folders()[1:]:
        if toc_version(ROOT, folder) != version:
            set_toc_version(ROOT, version)
            break
    for path in flavor_tocs(write=True):
        say(os.path.relpath(path, ROOT))
    return 0


def whatsnew_rel(root):
    """The path of Data/WhatsNew.lua relative to root, or None where the checkout has none (F-236)."""
    rel = os.path.relpath(tool_module('build_whatsnew').out_path(root), root)
    return rel.replace(os.sep, '/') if os.path.exists(os.path.join(root, rel)) else None


def cmd_whatsnew(args=None):
    path, changed = tool_module('build_whatsnew').write(ROOT)
    say(f'{os.path.relpath(path, ROOT)}: {"written" if changed else "unchanged"}')
    return 0


def cmd_release(args):
    upload = None
    if not args.no_upload:
        upload = lambda root: tool_module('curseforge').upload(root)  # noqa: E731
    return release(ROOT, args.version, summary=args.message, push=not args.no_push, copy=not args.no_copy,
                   upload=upload, publish=None if args.no_push else github_release)


def cmd_github_release(args):
    return github_release(ROOT, args.version)


# ---------------------------------------------------------------- main
def main(argv=None):
    ap = argparse.ArgumentParser(prog='build.py', description=__doc__.split('\n\n')[0],
                                 formatter_class=argparse.RawDescriptionHelpFormatter, epilog=__doc__)
    sub = ap.add_subparsers(dest='cmd', required=True)
    d = sub.add_parser('data', help='rebuild the generated data files')
    d.add_argument('--sv', default=None, help='Amisia SavedVariables for build_gear and build_bis '
                                              '(default: what each build finds, e.g. ~/addons/_SavedVariables/Amisia.lua)')
    d.add_argument('--wago', default=None, help='folder of the client table CSVs (default: the newest copy of each '
                                                'table, tools/client_tables.py)')
    d.add_argument('--att', default=None, help='AllTheThings download to build from (default $AMISIA_ATT_CACHE or '
                                               '~/addons/_cache/att); sets AMISIA_ATT_CACHE for every step')
    d.add_argument('--refresh-att', action='store_true', help='download the AllTheThings Forever data first')
    tb = sub.add_parser('tables', help='download the client tables from wago.tools (tools/fetch_tables.py, D-101)')
    tb.add_argument('--version', default=None, help='the client build, e.g. 1.60.1.70888 (default: the newest wowf build)')
    tb.add_argument('--tables', nargs='*', default=None, help='only these tables (default: every table the builders read)')
    tb.add_argument('--locale', default=None, choices=('enUS', 'deDE'),
                    help='string columns in this language (deDE: DungeonEncounter for the boss matching of the NPC scan, D-104)')
    sub.add_parser('questie', help='download QuestieDB\'s Forever data into ~/addons/_cache/questiedb (tools/questie_data.py, D-157)')
    sub.add_parser('bossdb', help='download the bosses\' spell sources (CMaNGOS classic-db, mangos-classic, MyBossSuite) into '
                                  '~/addons/_cache/bossdb (tools/boss_db.py, D-256)')
    sub.add_parser('wowsims', help='download the WoWSims Forever presets into ~/addons/_cache/wowsims (tools/wowsims_weights.py, D-161)')
    ef = sub.add_parser('effects', help='measure what item effects, set bonuses and enchantments are worth with the WoWSims '
                                        'simulation (tools/effect_values.py, F-358, D-265)', add_help=False)
    ef.add_argument('rest', nargs=argparse.REMAINDER)
    wb = sub.add_parser('web', help='fetch and parse the fan sites\' item pages for the items without a source '
                                    '(tools/web_sources.py, D-157 step 2)')
    wb.add_argument('--site', action='append', default=None, help='only this site (a name of web_sources.SITES)')
    wb.add_argument('--limit', type=int, default=None, help='at most N new pages per site')
    wb.add_argument('--parse', action='store_true', help='only parse the cached pages again (no request)')
    so = sub.add_parser('sources', help='download the open community sources (ForeverDB, Drop Tables, EG Link, Shortest '
                                        'Path Forever, LootReserve, WowAddons) into ~/addons/_cache (tools/open_sources.py, D-201)')
    so.add_argument('--only', action='append', default=None, choices=('foreverdb', 'droptables', 'eglink', 'spf', 'lootreserve', 'wowaddons',
                                                                        'allthethings', 'questie'),
                    help='only this source (repeatable)')
    so.add_argument('--back', action='store_true', help='no download: AllTheThings and QuestieDB back to the copies before the '
                                                        'last download (the daily run does it when the check fails with them, D-262)')
    df = sub.add_parser('diff', help='what a new client build brings: the tables of two builds compared (tools/build_diff.py)')
    df.add_argument('builds', nargs='*', help='OLD NEW (default: the build of the data on main, the newest on disk)')
    df.add_argument('--out', default=None, help='also write the full report into this file')
    sub.add_parser('check', help='every test and check; exit 1 on a failure')
    sub.add_parser('whatsnew', help='Data/WhatsNew.lua for the TOC\'s version (tools/build_whatsnew.py, F-236)')
    sub.add_parser('tocs', help="the modules' version and every folder's _TBC/_Vanilla TOC from its TOC (D-57, D-130)")
    sn = sub.add_parser('snapshots', help='PNGs of every page and window with an index.html (tools/ui_layout.py)')
    sn.add_argument('--out', default=SNAPSHOTS, help=f'output folder (default {SNAPSHOTS})')
    sn.add_argument('--compare', default=None, help='an earlier run\'s folder: list the shots whose layout changed')
    sn.add_argument('--scale', type=int, default=1, help='pixels per UI pixel (default 1)')
    sn.add_argument('--mono', action='store_true', help='text in a fixed 0.6 em grid instead of the estimated widths')
    sn.add_argument('--locale', default='deDE', help='the client locale of the shots: deDE (default) or enUS')
    sn.add_argument('--only', default=None, metavar='REGEX', help='only the shots whose name matches, e.g. professions')
    sn.add_argument('--jobs', type=int, default=2, help='processes side by side (default 2)')
    r = sub.add_parser('release', help='check, version, zip, changelog, commit, push, copy to Syncthing')
    r.add_argument('version', help='X.Y.Z')
    r.add_argument('-m', '--message', default=None,
                   help='the summary after "Amisia X.Y.Z: " (default: the commit subjects since the last release)')
    r.add_argument('--no-push', action='store_true', help='commit only, do not push')
    r.add_argument('--no-copy', action='store_true', help='do not run tools/release_addon.sh')
    r.add_argument('--no-upload', action='store_true', help='do not upload the zip to CurseForge (tools/curseforge.py)')
    gr = sub.add_parser('github-release', help='make the pushed tag vX.Y.Z a GitHub release with its changelog section')
    gr.add_argument('version', help='X.Y.Z')
    t = sub.add_parser('testlist', help=f'the German check list of the built features ({FEATURES_REL})')
    t.add_argument('--all', action='store_true', help='also the features that need a group, guild or raid')
    t.add_argument('--out', default=None, help='write it to FILE instead of printing it')
    td = sub.add_parser('tested', help='record features the user checked in game (today\'s date)')
    td.add_argument('ids', nargs='+', help='F-001 ...')
    td.add_argument('--raid', action='store_true', help='"im Raid bewährt" instead of "im Spiel geprüft"')
    e = sub.add_parser('errors', help='the Lua errors the game caught that name Amisia')
    e.add_argument('--sv', default='~/addons/_SavedVariables/!BugGrabber.lua',
                   help='the error catcher\'s SavedVariables (default ~/addons/_SavedVariables/!BugGrabber.lua)')
    e.add_argument('--all', action='store_true', help='every addon\'s errors')
    pf = sub.add_parser('perf', help='Amisia\'s measurements of its own CPU time (/amisia leistung)')
    pf.add_argument('--sv', default='~/addons/_SavedVariables/Amisia.lua',
                    help='Amisia\'s SavedVariables (default ~/addons/_SavedVariables/Amisia.lua)')
    pf.add_argument('--rows', type=int, default=20, help='rows per run (default 20)')
    args = ap.parse_args(argv)
    if not has_lupa() and os.path.exists(VENV_PY) and not os.environ.get('AMISIA_BUILD_VENV'):
        # once only: the venv's python is a link to the same binary, so the guard is the variable
        os.environ['AMISIA_BUILD_VENV'] = '1'
        rest = sys.argv[1:] if argv is None else list(argv)
        os.execv(VENV_PY, [VENV_PY, os.path.abspath(__file__)] + rest)
    return {'data': cmd_data, 'tables': cmd_tables, 'questie': cmd_questie, 'bossdb': cmd_bossdb, 'wowsims': cmd_wowsims, 'effects': cmd_effects, 'web': cmd_web, 'sources': cmd_sources, 'diff': cmd_diff, 'check': cmd_check, 'snapshots': cmd_snapshots, 'release': cmd_release,
            'github-release': cmd_github_release,
            'testlist': cmd_testlist, 'tested': cmd_tested, 'errors': cmd_errors, 'perf': cmd_perf, 'tocs': cmd_tocs,
            'whatsnew': cmd_whatsnew}[args.cmd](args)


if __name__ == '__main__':
    sys.exit(main())
