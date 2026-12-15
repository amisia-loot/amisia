"""Builds Amisia_Gear/Data/DungeonArt.lua: the client's own loading screen per dungeon, for the header
image of the dungeon planner. Game data only (file data ids of the client's art), no image is
copied into the addon: the client draws its own file. The one exception is PICTURES (D-230).

The client table Map gives every instance its LoadingScreenID, the table LoadingScreens the file:
NarrowScreenFileDataID for the old dungeons (a 4:3 picture stored as a square texture, kind "n"),
MainImageFileDataID for Forever's own screens (wide, 2992 x 1684 with empty bands above and below,
kind "w"). The instance ids come from the dungeon facts (tools/forever_dungeons.json with the
client values of tools/forever_dungeons_client.json, as build_dungeons.py merges them). A dungeon
without an instance id or a file takes the general screen of its kind at runtime (party: the
client's general dungeon screen, raid: its raid screen, both used by rows of its Map table).

With --wago the tables are read (default: the newest copy of each table, tools/client_tables.py; of
each table the first folder given that has one counts) and the result is kept in
tools/forever_dungeon_art.json; without it that file is rendered as it is. The tables come from
wago.tools (build.py tables, D-101) or tools/export_db2.ps1 -Tables Map,LoadingScreens.

Two hand-kept additions (D-192): STAND_IN names a map of the Map table whose screen stands in for a
dungeon the tables do not show yet (a raid whose Map row the client still keeps encrypted before its
release), and JOURNAL lists per dungeon the client's journal pictures (Interface\\EncounterJournal, the
thumbnail of an instance and its lore picture) the addon tries first where the dungeon has no screen of
its own or only the general one: the first file the client has (GetFileIDFromPath) wins.
"""
import argparse
import csv
import json
import os
import re
import sys

import att_data
import build_dungeons
import modules  # noqa: E402  (where each Data/* file stands, F-228)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SNAPSHOT = os.path.join(HERE, 'forever_dungeon_art.json')
OUT = modules.data_file('DungeonArt.lua')
WAGO_DIRS = (os.path.expanduser('~/addons/_wago'), os.path.expanduser('~/addons/_cache/wago'))

# The general screens of the client's LoadingScreens table (LoadScreenDungeon, LoadScreenRaid).
FALLBACK_SCREENS = {'party': 23, 'raid': 61}

# A map whose screen stands in for a dungeon without its own (its Map row missing from the tables):
# Barrow Deeps the screen the client shows for the Starfall Barrow Den (2817), Hyjal Summit the one of
# Kalimdor (1), where Mount Hyjal lies. Their own screens replace them once the tables show their rows.
STAND_IN = {'barrow': 2817, 'hyjal': 1}

# A dungeon's own screen the client draws although its LoadingScreens row is missing from the tables (encrypted
# before release): the file checked in game (D-217). Hyjal Summit: Map names screen 649, the file is 7963778 (the
# user saw the World Tree, 2026-12-11). The tables' own row wins once they show it.
KNOWN_SCREENS = {'hyjal': [7963778, 'w']}

# A picture the user gave for a dungeon whose own file is not known (F-306, D-230), packed by tools/make_raid_art.py
# into Amisia_Dungeons/Media: used before the journal's picture and the stand-in, after the dungeon's own screen.
# Empty since build 1.60.1.71427: its LoadingScreens row 646 names Barrow Deeps' own file, so the user's picture went.
PICTURES = {}

EJ = 'Interface\\EncounterJournal\\'
# The client's journal pictures per dungeon, tried in this order: kind "b" the instance's thumbnail
# (UI-EJ-DUNGEONBUTTON, 175 x 95 in a 256 x 128 texture), "l" its lore picture (UI-EJ-LoreBg, 390 x 435
# in 512 x 512). Names as the client spells them, the old typo "Onxyia" included; a name the client
# lacks is skipped at runtime.
JOURNAL = {
    'onyxia': [('UI-EJ-DUNGEONBUTTON-OnyxiasLair', 'b'), ('UI-EJ-DUNGEONBUTTON-OnxyiasLair', 'b'),
               ('UI-EJ-LoreBg-OnxyiasLair', 'l'), ('UI-EJ-LoreBg-OnyxiasLair', 'l')],
    'hyjal': [('UI-EJ-DUNGEONBUTTON-HyjalSummit', 'b'), ('UI-EJ-DUNGEONBUTTON-CavernsofTimeHyjal', 'b'),
              ('UI-EJ-DUNGEONBUTTON-BattleforMountHyjal', 'b'), ('UI-EJ-DUNGEONBUTTON-MountHyjal', 'b'),
              ('UI-EJ-LoreBg-HyjalSummit', 'l'), ('UI-EJ-LoreBg-CavernsofTimeHyjal', 'l'),
              ('UI-EJ-LoreBg-MountHyjal', 'l')],
    'barrow': [('UI-EJ-DUNGEONBUTTON-BarrowDeeps', 'b'), ('UI-EJ-LoreBg-BarrowDeeps', 'l')],
}


def _int(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return 0


def _table(table, dirs):
    """(file name, rows) of the first folder that has the table, else (None, [])."""
    for d in dirs:
        path = att_data.wago_csv(d, table)
        if path:
            with open(path, encoding='utf-8-sig') as fh:
                return os.path.basename(path), list(csv.DictReader(fh))
    return None, []


def _screen(row):
    """[file id, kind] of a LoadingScreens row, or None without a file."""
    if not row:
        return None
    main, narrow = _int(row.get('MainImageFileDataID')), _int(row.get('NarrowScreenFileDataID'))
    if main > 0:
        return [main, 'w']
    if narrow > 0:
        return [narrow, 'n']
    return None


def client_art(facts, dirs=WAGO_DIRS):
    """{'build', 'tables', 'dungeons': {key: [file id, kind]}, 'party', 'raid'} from the client
    tables Map and LoadingScreens for the facts (list of dicts with key and inst)."""
    map_name, maps = _table('Map', dirs)
    ls_name, screens = _table('LoadingScreens', dirs)
    tables = {}
    if map_name:
        tables['Map'] = map_name
    if ls_name:
        tables['LoadingScreens'] = ls_name
    build = None
    for name in (map_name, ls_name):
        m = name and re.match(r'^[A-Za-z]+\.(\d+(?:\.\d+)+)\.csv$', name)
        if m:
            build = m.group(1)
            break
    by_screen = {_int(r.get('ID')): r for r in screens}
    screen_of_map = {_int(r.get('ID')): _int(r.get('LoadingScreenID')) for r in maps}
    used = set(screen_of_map.values())
    out = {}
    for e in facts:
        inst = e.get('inst')
        if not inst or inst not in screen_of_map:
            continue
        art = _screen(by_screen.get(screen_of_map[inst]))
        if art:
            out[e['key']] = art
    for key, art in KNOWN_SCREENS.items():
        if key not in out and any(e.get('key') == key for e in facts):
            out[key] = list(art)
    stand = {}
    for key, mid in STAND_IN.items():
        if key in out or mid not in screen_of_map:
            continue
        a = _screen(by_screen.get(screen_of_map[mid]))
        if a:
            stand[key] = a
    art = {'build': build, 'tables': tables, 'dungeons': out, 'stand_in': stand}
    for kind, sid in FALLBACK_SCREENS.items():
        art[kind] = _screen(by_screen.get(sid)) if sid in used else None
    return art


def render(art):
    lines = [
        '-- GENERATED by tools/build_dungeonart.py from the client tables Map and LoadingScreens',
        '-- (build %s, kept in tools/forever_dungeon_art.json). Do not edit; rebuild instead.' % (art.get('build') or '?'),
        "-- The client's own loading screen of every dungeon by its key: { file data id, kind }, kind \"n\" a",
        '-- 4:3 picture stored as a square texture, "w" a wide one with empty bands above and below. party',
        '-- and raid: the general screens for a dungeon without its own; S: the screen of a related map that',
        "-- stands in until the tables show the dungeon's own; J: the client's journal pictures to try first",
        '-- (kind "b" the thumbnail, "l" the lore picture), the first file the client has wins (D-192). P: a picture',
        "-- of the addon's own folder, used until the tables show the dungeon's own screen (D-230).",
        'local _, ns = ...',
        '',
        'ns.DUNGEON_ART = {',
        '    build = "%s",' % (art.get('build') or ''),
    ]
    for kind in ('party', 'raid'):
        v = art.get(kind)
        if v:
            lines.append('    %s = { %d, "%s" },' % (kind, v[0], v[1]))
    lines.append('    D = {')
    for key in sorted(art.get('dungeons') or {}):
        fid, kind = art['dungeons'][key]
        lines.append('        %s = { %d, "%s" },' % (key, fid, kind))
    lines.append('    },')
    lines.append('    S = {')
    for key in sorted(art.get('stand_in') or {}):
        fid, kind = art['stand_in'][key]
        lines.append('        %s = { %d, "%s" },' % (key, fid, kind))
    lines.append('    },')
    lines.append('    P = {')
    for key in sorted(PICTURES):
        lines.append('        %s = "%s",' % (key, PICTURES[key].replace('\\', '\\\\')))
    lines.append('    },')
    lines.append('    J = {')
    for key in sorted(JOURNAL):
        lines.append('        %s = {' % key)
        for name, kind in JOURNAL[key]:
            lines.append('            { "%s%s", "%s" },' % (EJ.replace('\\', '\\\\'), name, kind))
        lines.append('        },')
    lines.append('    },')
    lines.append('}')
    return '\n'.join(lines) + '\n'


def load_facts():
    with open(build_dungeons.FACTS, encoding='utf-8') as fh:
        facts = json.load(fh)
    return build_dungeons.merge(facts, build_dungeons.load_client())


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--wago', nargs='*', default=None,
                    help='read the client tables first (default: the newest copy of each table, tools/client_tables.py)')
    args = ap.parse_args(argv)
    if args.wago is not None:
        if not args.wago:
            import client_tables
            args.wago = [client_tables.default_dir()]
        dirs = args.wago
        art = client_art(load_facts(), dirs)
        if set(art['tables']) != {'Map', 'LoadingScreens'}:
            raise SystemExit('need the Map and LoadingScreens CSV in ' + ', '.join(dirs))
        print('client tables: ' + ', '.join(f'{t} {n}' for t, n in sorted(art['tables'].items())))
        missing = [e['key'] for e in load_facts() if e['key'] not in art['dungeons']]
        print('%d dungeons with their own screen; general screen for: %s' % (len(art['dungeons']), ', '.join(missing) or '-'))
        with open(SNAPSHOT, 'w', encoding='utf-8', newline='\n') as fh:
            json.dump(art, fh, indent=1, sort_keys=True)
            fh.write('\n')
    with open(SNAPSHOT, encoding='utf-8') as fh:
        art = json.load(fh)
    text = render(art)
    old = None
    if os.path.exists(OUT):
        with open(OUT, encoding='utf-8') as fh:
            old = fh.read()
    if old == text:
        print('DungeonArt.lua is current')
        return 0
    with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(text)
    print('wrote %s (%d dungeons)' % (os.path.relpath(OUT, ROOT), len(art['dungeons'])))
    return 0


if __name__ == '__main__':
    sys.exit(main())
