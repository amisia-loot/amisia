"""The Forever raids' loot tables of LootReserve (MIT, F-319, D-239), read for tools/build_gear.py.

tools/open_sources.py downloads LootReserve's Data.lua and LICENCE into ~/addons/_cache/lootreserve
(`python3 tools/build.py sources --only lootreserve`); `build.py data` reads that cache only, never the network.

The file is Lua of another addon and is never run: only its Forever blocks are read as text, the entries
`[<id>] = Ternary(IS_FOREVER, { ... }),` of its instance table. In one block every `Name = "..."` opens a section and
the numbers of the `Loot = { ... }` after it are its items (0 is a line break there, comments are left out). A
comment "unconfirmed: <ids>" (or "unconfirmed: all") on a section's name marks items the authors have not seen drop
yet. Sections: a boss (its name as the authors write it), "Trash", the recipes under the header "Recipes" (one
section per profession), "Set Pieces" (what the set tokens turn into; Amisia has them from the tokens, F-295) and
"Quest Rewards" (Amisia has them from the quests); the last two are not read.

raid_loot() gives per raid of the facts (tools/forever_dungeons.json): {'key', 'name', 'bosses': {facts boss name:
[item, ...]}, 'trash': [...], 'recipes': [...], 'unconfirmed': {item, ...}, 'unmatched': [their boss name, ...]}.
Their raid and boss names are matched to the facts' names (BOSS_NAMES, RAID_NAMES); a boss no name matches stays out
(unmatched) and the build says so.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import open_sources  # noqa: E402

SOURCE = 'lootreserve'
DATA = 'Data.lua'
CREDIT = open_sources.SOURCES[SOURCE]['credit']

# their raid name -> the facts' raid name where the two differ
RAID_NAMES = {'Onyxia': "Onyxia's Lair"}
# their boss name -> the facts' boss name (the encounter's name in the client's DungeonEncounter table) where the two
# differ; matched by their items and the set tokens they list (2026-12-18): Elder Minderel's items are those of the
# Restoration of Ala'ro, Anara Chillwind's those of the Priestess of the Eclipse, and Ravus and Darlissa are the only
# boss of theirs no name matches as the Torment of the Sayaad is the only one of the facts' order without their items
BOSS_NAMES = {
    'Bandalar': 'Bandalar, Summit Guardian',
    'Sylvestris Dusksong': 'Sylvestris and Stormwraith',
    'Elder Minderel': "The Restoration of Ala'ro",
    'Anara Chillwind': 'Priestess of the Eclipse',
    'Ravus and Darlissa': 'Torment of the Sayaad',
}
SKIP = {'Set Pieces', 'Quest Rewards'}
RECIPE_HEADER = 'Recipes'
TRASH = 'Trash'
MAX_ID = 2 ** 31 - 1

BLOCK = re.compile(r'^(\s*)\[(\d+)\]\s*=\s*Ternary\(\s*IS_FOREVER\s*,\s*\{\s*$')
NAME = re.compile(r'Name\s*=\s*"((?:[^"\\]|\\.)*)"')
UNCONFIRMED = re.compile(r'--\s*unconfirmed:\s*(.*)$', re.I)


def path(cache=None):
    """The downloaded Data.lua, or None."""
    return open_sources.path_of(SOURCE, DATA, cache or open_sources.CACHE)


def revision(cache=None):
    """The commit of the download, or None."""
    return open_sources.revision(SOURCE, cache or open_sources.CACHE)


def _code(line):
    """The line without its comment (no strings with "--" in the loot lists)."""
    i = line.find('--')
    return line if i < 0 else line[:i]


def blocks(text):
    """[(instance id, [lines])] of the Forever entries of text, in their order."""
    out, cur, indent = [], None, None
    for line in text.splitlines():
        if cur is None:
            m = BLOCK.match(line)
            if m:
                indent, cur = m.group(1), (int(m.group(2)), [])
            continue
        if line.startswith(indent + '})') and line[len(indent):].strip() in ('}),', '})'):
            out.append(cur)
            cur = None
            continue
        cur[1].append(line)
    return out


def sections(lines):
    """(raid name, [(section name, header above it, [items], unconfirmed set or 'all')]) of one block."""
    raid, out, header = None, [], None
    cur, in_loot = None, False
    for line in lines:
        code = _code(line)
        m = NAME.search(code)
        if m:
            name = m.group(1).replace('\\"', '"')
            if raid is None:
                raid = name
                continue
            if re.search(r'Header\s*=\s*true', code):
                header = name
                continue
            u = UNCONFIRMED.search(line)
            unconf = set()
            if u:
                rest = u.group(1)
                if re.match(r'\s*all\b', rest, re.I):
                    unconf = 'all'
                else:
                    unconf = {int(x) for x in re.findall(r'\b\d{3,9}\b', rest)}
            cur = (name, header, [], unconf)
            out.append(cur)
            in_loot = False
            continue
        if re.search(r'Separator\s*=\s*true', code):
            header = None
            continue
        if cur is None:
            continue
        if re.search(r'\bLoot\s*=', code):
            in_loot = True
            code = code.split('=', 1)[1]
        if in_loot:
            for num in re.findall(r'\b\d+\b', code):
                n = int(num)
                if 0 < n <= MAX_ID and n not in cur[2]:
                    cur[2].append(n)
            if '}' in code:
                in_loot = False
    return raid, out


def parse(text):
    """{their raid name: {'bosses': {their boss name: [items]}, 'trash': [...], 'recipes': [...], 'unconfirmed':
    set}} of every Forever block of text."""
    out = {}
    for _iid, lines in blocks(text):
        raid, secs = sections(lines)
        if not raid:
            continue
        r = out.setdefault(raid, {'bosses': {}, 'trash': [], 'recipes': [], 'unconfirmed': set()})
        for name, header, items, unconf in secs:
            if name in SKIP or not items:
                continue
            if unconf == 'all':
                r['unconfirmed'].update(items)
            else:
                r['unconfirmed'].update(i for i in unconf if i in items)
            if header == RECIPE_HEADER:
                r['recipes'].extend(i for i in items if i not in r['recipes'])
            elif name == TRASH:
                r['trash'].extend(i for i in items if i not in r['trash'])
            else:
                r['bosses'].setdefault(name, []).extend(items)
    return out


def _key(s):
    return re.sub(r'[^a-z0-9]', '', (s or '').lower())


def match(parsed, facts):
    """raid_loot()'s list from parse()'s result and the facts' raids."""
    raids = {_key(f['name']): f for f in facts or () if f.get('kind') == 'raid' and f.get('name')}
    out = []
    for raid in sorted(parsed):
        f = raids.get(_key(RAID_NAMES.get(raid, raid)))
        if not f:
            continue
        order = list(f.get('order') or [])
        by_key = {_key(b): b for b in order}
        r = parsed[raid]
        res = {'key': f.get('key'), 'name': f['name'], 'bosses': {}, 'trash': list(r['trash']),
               'recipes': list(r['recipes']), 'unconfirmed': set(r['unconfirmed']), 'unmatched': []}
        for boss, items in r['bosses'].items():
            b = by_key.get(_key(BOSS_NAMES.get(boss, boss)))
            if not b:
                res['unmatched'].append(boss)
                continue
            res['bosses'].setdefault(b, []).extend(i for i in items if i not in res['bosses'].get(b, ()))
        out.append(res)
    return out


def raid_loot(facts, cache=None):
    """match() of the downloaded Data.lua, or [] when it is not downloaded."""
    p = path(cache)
    if not p:
        return []
    with open(p, encoding='utf-8', errors='replace') as fh:
        text = fh.read()
    return match(parse(text), facts)


# ---------------------------------------------------------------- the second list (D-264)
SECOND = 'spyglass'
SECOND_FILES = ('hyjal_summit', 'onyxias_lair', 'the_barrow_deeps')
SECOND_CREDIT = open_sources.SOURCES[SECOND]['credit']
SECOND_NAMES = {'The Barrow Deeps': 'Barrow Deeps'}


def parse_second(raids):
    """parse()'s form from Spyglass' raid files (each {'name', 'encounters': [{'name', 'loot': [{'item'}]}], 'trash':
    [{'item'}]}); a row without an item id (a name only) is left out."""
    def items(rows):
        out = []
        for r in rows if isinstance(rows, list) else ():
            i = r.get('item') if isinstance(r, dict) else None
            if isinstance(i, int) and 0 < i <= MAX_ID and i not in out:
                out.append(i)
        return out
    out = {}
    for d in raids:
        if not isinstance(d, dict) or not isinstance(d.get('name'), str):
            continue
        r = {'bosses': {}, 'trash': items(d.get('trash')), 'recipes': [], 'unconfirmed': set()}
        for e in d.get('encounters') or ():
            if isinstance(e, dict) and isinstance(e.get('name'), str):
                r['bosses'].setdefault(e['name'], []).extend(items(e.get('loot')))
        out[SECOND_NAMES.get(d['name'], d['name'])] = r
    return out


def second_loot(facts, cache=None):
    """match() of Spyglass' raid files, or [] when they are not downloaded; a file that does not parse is left out."""
    raids = []
    for name in SECOND_FILES:
        try:
            d = open_sources.read_json(SECOND, f'.contribute/data/raids/{name}.json', cache or open_sources.CACHE)
        except ValueError:
            d = None
        if d:
            raids.append(d)
    return match(parse_second(raids), facts)


def second_revision(cache=None):
    return open_sources.revision(SECOND, cache or open_sources.CACHE)
