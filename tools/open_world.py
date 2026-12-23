"""Reads the vendors, prices, standings, places and quest prerequisites of the open community sources (D-201, spec
docs/specs/2026-12-05-offene-datenquellen.md, part B) from the cache tools/open_sources.py fills. Never asks the
network; the builders call it:

  tools/build_gear.py           vendor_offers() and item_standings(): the vendors of an item with price, currency and
                                item costs and the standing it asks for
  tools/build_dungeons.py       npc_places(): where the NPCs and objects of the keys' steps stand in Forever
  tools/build_quests.py         quests_seen(): who starts and takes back a quest where no other source knows (D-264)
  tools/build_quests.py,        quest_prerequisites(): what EG Link saw done before a quest, to check the pre-quests of
  tools/build_dungeonquests.py  the quest data (a log only, never a new pre-quest)

Sources (each only what players saw in Forever or the Forever client says; Classic rows stay out):

  EG Link output (CC BY 4.0), every Forever build in the cache, a newer build's record over an older one:
    vendors.json   vendors[npc].entries: costs[standing] in copper (the price as the game showed it at that standing),
                   costItems (itemId/currencyId, amount), sources (players' files); name, positions
    npcs.json      npcs[npc] / objects[id]: positions (where players stood at it), side, name, sources
    quest_prerequisites.json  quests[id]: members, characters, before (what every character had done first: a
                   superset of the real pre-quests)
  ForeverDB (GPL-3.0 with its 7(b) credit), Data/:
    NPCs.lua       npcs[npc] = {name, title, uiMap, x, y, side, seen}: only seen (1) counts (its sold lists say
                   nothing of where a row comes from, Classic or Forever, and are not read)
    GearSources.lua  "V^npc^price^side^label" (label s: seen in Forever), "r^faction^standing^name^label" (standing
                   0 hated .. 7 exalted; label f: the Forever client, s: seen; k Classic stays out); the item sources
                   "p^rank^side^label" (PvP rank gear; c a clue, its rank in its name), "m^npc^name^chance^label",
                   "R^npc^name^chance^label", "d^instance^boss^chance^?^label", "q^quest^title^level^side^label^map^x^y^
                   label", "o^name^chance^label" (foreverdb_items, F-272: s and f only)
    Loot.lua       lootDB.vend: per vendor group (npc, faction, fv seen in Forever) "item:standing:copper[:h]" with the
                   standing 4 neutral .. 8 exalted or r<PvP rank>
    Favor.lua      favor.offers[npc] = {item, Merchant's Favor, ...} (currency favor.cur), favor.vendors[npc] = {name,
                   side, uiMap, x, y, profession}

Rules (D-201, the user 2026-12-05): per vendor and item the community source with the most observations (EG Link's
`sources`; a ForeverDB row counts as one, a tie goes to EG Link, which states its count); never added up. The
standing an item asks for comes from ForeverDB alone (EG Link only says at which standing a price was seen). A file
missing or in a shape this reader does not know is left out with a note (log), never a broken build.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import open_sources  # noqa: E402  (the cache and its sandboxed Lua reader, D-201)

CACHE = open_sources.CACHE
STANDINGS = range(1, 9)        # the game's reaction numbers: 4 neutral, 5 friendly ... 8 exalted
MERCHANTS_FAVOR = 3402         # the currency of the Merchant's Favor vendors (Favor.lua cur)
# the legends this reader knows; another one leaves the file out (the spec: a changed format never breaks the build)
GEAR_SOURCES_LEGEND = '-- Labels: s Seen in Forever, c Clue (unconfirmed), f Forever client, k Classic data.'
NPCS_LEGEND = '-- Vendors and trainers: [npc] = {name, title, map, x, y, side (A/H), seen in Forever}.'
QUESTS_LEGEND = '-- [quest] = "title|level|min level|objective text|starts|ends|players who saw it|1 = new in Forever|'
LOOT_LEGEND = '-- Vendor items "item:standing:copper[:h]"'


def log(*a):
    print(*a, file=sys.stderr)


def _int(v):
    try:
        n = int(v)
    except (TypeError, ValueError):
        return None
    return n if n > 0 else None


def latin(name):
    """A name in a Latin script (EG Link keeps the name of the newest upload, in that client's language: a Korean
    or Russian name is no use in the English and German data)."""
    return isinstance(name, str) and name.strip() != '' and all(ord(c) < 0x250 for c in name)


def _legend(path, line):
    if not path:
        return False
    with open(path, encoding='utf-8') as fh:
        head = fh.read(4096)
    return line in head


def _foreverdb(name, legend, cache):
    """ForeverDB's Data/<name> as Python when its legend is the known one; None (with a note) otherwise."""
    path = open_sources.path_of('foreverdb', 'Data/' + name, cache)
    if not path:
        return None
    if legend and not _legend(path, legend):
        log(f'open_world: ForeverDB {name} has another legend than "{legend[:60]}...": left out')
        return None
    if not open_sources.credit_line(path):
        log(f'open_world: ForeverDB {name} lacks its credit line: left out')
        return None
    try:
        return open_sources.foreverdb_data(name, cache)
    except Exception as e:   # a file the sandbox refuses is no data, not a broken build
        log(f'open_world: ForeverDB {name}: {e}: left out')
        return None


def _eglink(dataset, cache):
    """[(build, data)] of an EG Link dataset, oldest build first; a file that does not parse is left out."""
    out = []
    for build, path in open_sources.eglink_files(dataset, cache):
        try:
            with open(path, encoding='utf-8') as fh:
                data = json.load(fh)
        except (OSError, ValueError) as e:
            log(f'open_world: EG Link {dataset} {build}: {e}: left out')
            continue
        if not isinstance(data, dict):
            continue
        out.append((build, data))
    return out


CONTINENTS = {946, 947, 1414, 1415}


def place_of(positions):
    """(uiMap, x, y) of EG Link positions, x and y 0-100: the zone map most positions are on (an instance's 0 never; a
    continent's only without a zone's), the
    median there (where players stood at the NPC; one place, not every spot); None without one."""
    by = {}
    for p in positions or ():
        if not isinstance(p, dict):
            continue
        ui, x, y = _int(p.get('uiMap')), p.get('mapX'), p.get('mapY')
        if ui and isinstance(x, (int, float)) and isinstance(y, (int, float)) and 0 <= x <= 1 and 0 <= y <= 1:
            by.setdefault(ui, []).append((x, y))
    if not by:
        return None
    # a zone's map over a continent's (Kalimdor, the Eastern Kingdoms, Azeroth): where a zone map has the NPC at all
    zones = [k for k in by if k not in CONTINENTS] or list(by)
    ui = max(sorted(zones), key=lambda k: len(by[k]))
    xs = sorted(x for x, _ in by[ui])
    ys = sorted(y for _, y in by[ui])
    return ui, round(xs[len(xs) // 2] * 100, 1), round(ys[len(ys) // 2] * 100, 1)


SIDE = {'Alliance': 'A', 'Horde': 'H', 'A': 'A', 'H': 'H'}


# ---------------------------------------------------------------- vendors
def _costs_of(entry):
    """[(kind 'c' currency | 'i' item, id, amount)] of an EG Link entry's costItems."""
    out = []
    for c in entry.get('costItems') or ():
        if not isinstance(c, dict):
            continue
        amount = _int(c.get('amount'))
        if not amount:
            continue
        if _int(c.get('currencyId')):
            out.append(('c', int(c['currencyId']), amount))
        elif _int(c.get('itemId')):
            out.append(('i', int(c['itemId']), amount))
    return out


def eglink_vendors(cache=CACHE):
    """{npc: {'name', 'side', 'map', 'items': {item: {'copper', 'at', 'costs', 'n'}}}} of EG Link's vendors.json over
    every Forever build, a newer build's entry over an older one: copper the price at the lowest standing seen (`at`,
    4 neutral .. 8 exalted; the price the game showed there), costs the currencies and items it asks besides money,
    n the players' files it came from."""
    out = {}
    for _build, data in _eglink('vendors', cache):
        vendors = data.get('vendors')
        if not isinstance(vendors, dict):
            continue
        for k, v in vendors.items():
            npc = _int(k)
            if not npc or not isinstance(v, dict):
                continue
            rec = out.setdefault(npc, {'name': None, 'side': None, 'map': None, 'items': {}})
            if latin(v.get('name')):
                rec['name'] = v['name']
            rec['map'] = place_of(v.get('positions')) or rec['map']
            # the same item listed twice (#2) keeps its first listing
            for key in sorted(v.get('entries') or {}, key=lambda s: ('#' in s, s)):
                e = v['entries'][key]
                item = _int(e.get('itemId')) if isinstance(e, dict) else None
                if not item or not key.startswith('item:'):
                    continue
                if '#' in key and item in rec['items'] and rec['items'][item].get('_build') == _build:
                    continue
                costs = e.get('costs') if isinstance(e.get('costs'), dict) else {}
                seen = sorted((int(s), c) for s, c in costs.items()
                              if str(s).isdigit() and int(s) in STANDINGS and isinstance(c, int) and c >= 0)
                at, copper = (seen[0] if seen else (None, None))
                rec['items'][item] = {'copper': copper or None, 'at': at, 'costs': _costs_of(e),
                                      'n': _int(e.get('sources')) or 1, '_build': _build}
    for rec in out.values():
        for it in rec['items'].values():
            it.pop('_build', None)
    return out


def _b36(text):
    return int(text, 36)


def foreverdb_vendors(cache=CACHE):
    """{npc: {'name', 'title', 'side', 'map', 'items': {item: {'copper', 'costs', 'n': 1}}}} of ForeverDB's vendors
    seen in Forever: GearSources.lua V rows labelled s, Loot.lua's vendor groups seen in Forever (fv) and Favor.lua
    (Merchant's Favor, players' data); names, titles and places from NPCs.lua where it saw the NPC in Forever (seen 1).
    Classic rows stay out."""
    out = {}

    def vendor(npc, name=None, title=None, side=None, place=None):
        rec = out.setdefault(npc, {'name': None, 'title': None, 'side': None, 'map': None, 'items': {}})
        for f, v in (('name', name), ('title', title), ('side', SIDE.get(side)), ('map', place)):
            if v and not rec[f]:
                rec[f] = v
        return rec

    def offer(npc, item, copper=None, costs=()):
        it = out[npc]['items'].setdefault(item, {'copper': None, 'costs': [], 'n': 1})
        if copper and not it['copper']:
            it['copper'] = copper
        for c in costs:
            if c not in it['costs']:
                it['costs'].append(c)

    npcs = _foreverdb('NPCs.lua', NPCS_LEGEND, cache) or {}
    seen = {}
    for k, v in (npcs.get('npcs') or {}).items():
        npc = _int(k)
        if npc and isinstance(v, list) and len(v) >= 7 and v[6] == 1:
            seen[npc] = v
            place = (int(v[2]), float(v[3]), float(v[4])) if _int(v[2]) and isinstance(v[3], (int, float)) else None
            vendor(npc, v[0] or None, v[1] or None, v[5], place)

    gs = _foreverdb('GearSources.lua', GEAR_SOURCES_LEGEND, cache) or {}
    for line in str(gs.get('gfItemText') or '').split('\n'):
        f = line.split('|')
        if len(f) < 8 or not re.match(r'^[0-9a-z]+$', f[0]):
            continue
        item = _b36(f[0])
        for s in f[7].split('~'):
            p = s.split('^')
            if len(p) == 5 and p[0] == 'V' and p[4] == 's' and _int(p[1]):
                npc = int(p[1])
                vendor(npc, side=p[3] and p[3].upper())
                offer(npc, item, _int(p[2]))

    loot = (_foreverdb('Loot.lua', LOOT_LEGEND, cache) or {}).get('lootDB') or {}
    for g in loot.get('vend') or ():
        npc = _int(g.get('npc')) if isinstance(g, dict) else None
        if not npc or not g.get('fv'):
            continue
        vendor(npc, side=g.get('side'))
        for part in str(g.get('items') or '').split(';'):
            p = part.split(':')
            if len(p) >= 3 and _int(p[0]):
                offer(npc, int(p[0]), _int(p[2]))

    favor = (_foreverdb('Favor.lua', None, cache) or {}).get('favor') or {}
    cur = _int(favor.get('cur'))
    for k, v in (favor.get('vendors') or {}).items():
        npc = _int(k)
        if npc and isinstance(v, list) and len(v) >= 5:
            place = (int(v[2]), float(v[3]), float(v[4])) if _int(v[2]) else None
            vendor(npc, v[0] or None, None, v[1], place)
    for k, row in (favor.get('offers') or {}).items():
        npc = _int(k)
        if not npc or not cur or not isinstance(row, list):
            continue
        vendor(npc)
        for i in range(0, len(row) - 1, 2):
            item, amount = _int(row[i]), _int(row[i + 1])
            if item and amount:
                offer(npc, item, None, [('c', cur, amount)])
    return out


def vendor_offers(cache=CACHE):
    """{npc: {'name', 'title', 'side', 'map', 'src', 'items': {item: {'copper', 'at', 'costs', 'n', 'src'}}}}: EG Link
    and ForeverDB together, per vendor and item the source with the most observations (src 'e' EG Link, 'f'
    ForeverDB), never added; a field the winner lacks (no price) from the other. The vendor's name, title, side and
    place: ForeverDB's (English) first, then EG Link's."""
    eg, fdb = eglink_vendors(cache), foreverdb_vendors(cache)
    out = {}
    for npc in sorted(set(eg) | set(fdb)):
        e, f = eg.get(npc) or {}, fdb.get(npc) or {}
        rec = {'name': f.get('name') or e.get('name'), 'title': f.get('title'), 'side': f.get('side') or e.get('side'),
               'map': f.get('map') or e.get('map'), 'src': 'f' if f else 'e', 'items': {}}
        ei, fi = e.get('items') or {}, f.get('items') or {}
        for item in sorted(set(ei) | set(fi)):
            a, b = ei.get(item), fi.get(item)
            if a and (not b or a['n'] >= b['n']):
                win, other, src = a, b, 'e'
            else:
                win, other, src = b, a, 'f'
            it = {'copper': win.get('copper'), 'at': win.get('at'), 'costs': list(win.get('costs') or ()),
                  'n': win['n'], 'src': src}
            if other and not it['copper'] and not it['costs']:
                it['copper'], it['costs'] = other.get('copper'), list(other.get('costs') or ())
                if not it.get('at'):
                    it['at'] = other.get('at')
            rec['items'][item] = it
        out[npc] = rec
    return out


# the labels of GearSources.lua a source of an item may carry: s seen in Forever, f the Forever client; c a clue (only
# for PvP rank gear, whose rank its name says) ; k Classic data never
ITEM_SOURCE_LABELS = {'p': ('s', 'f', 'c')}


def foreverdb_items(cache=CACHE):
    """{item: [source, ...]} of ForeverDB's GearSources.lua besides vendors and standings (F-272), each a dict by kind:
    {'k': 'p', 'rank', 'side'} PvP rank gear; {'k': 'm', 'npc', 'name'} a mob; {'k': 'R', 'npc', 'name'} a rare;
    {'k': 'd', 'inst', 'boss'} a dungeon boss (instance map id, boss name); {'k': 'q', 'quest', 'title', 'level',
    'side', 'map'} a quest reward; {'k': 'o', 'name'} an object. Only what was seen in Forever (s) or the Forever
    client says (f); PvP rank gear also as a clue (c: its rank is in its name). Classic rows (k) stay out."""
    out = {}
    gs = _foreverdb('GearSources.lua', GEAR_SOURCES_LEGEND, cache) or {}
    for line in str(gs.get('gfItemText') or '').split('\n'):
        f = line.split('|')
        if len(f) < 8 or not re.match(r'^[0-9a-z]+$', f[0]):
            continue
        item = _b36(f[0])
        for s in f[7].split('~'):
            p = s.split('^')
            kind = p[0]
            rec = None
            if kind == 'p' and len(p) == 4 and p[3] in ITEM_SOURCE_LABELS['p'] and _int(p[1]):
                rec = {'k': 'p', 'rank': int(p[1]), 'side': SIDE.get((p[2] or '').upper())}
            elif kind in ('m', 'R') and len(p) in (4, 5) and p[-1] in ('s', 'f') and _int(p[1]):
                rec = {'k': kind, 'npc': int(p[1]), 'name': p[2] if latin(p[2]) and not p[2].startswith('NPC ') else None}
            elif kind == 'd' and len(p) == 6 and p[5] in ('s', 'f') and _int(p[1]) and p[2]:
                rec = {'k': 'd', 'inst': int(p[1]), 'boss': p[2]}
            elif kind == 'q' and len(p) >= 6 and p[5] in ('s', 'f') and _int(p[1]):
                title = p[2] if p[2] and not re.match(r'^Quest \d+$', p[2]) else None
                rec = {'k': 'q', 'quest': int(p[1]), 'title': title, 'level': _int(p[3]) or 0,
                       'side': SIDE.get((p[4] or '').upper()), 'map': _int(p[6]) if len(p) > 6 else None}
            elif kind == 'o' and len(p) == 4 and p[3] in ('s', 'f') and p[1]:
                rec = {'k': 'o', 'name': p[1]}
            if rec and rec not in out.get(item, ()):
                out.setdefault(item, []).append(rec)
    return out


def item_standings(cache=CACHE):
    """{item: (faction id, standing 0 hated .. 7 exalted)} the item asks for, from ForeverDB: GearSources.lua r rows
    of the Forever client (f) or seen (s), then the vendor groups of Loot.lua seen in Forever (fv; standing 4..8 as
    0..7). Classic rows (k) stay out. The client's own ItemSparse (build_gear's RP) wins over this in the build."""
    out = {}
    gs = _foreverdb('GearSources.lua', GEAR_SOURCES_LEGEND, cache) or {}
    for line in str(gs.get('gfItemText') or '').split('\n'):
        f = line.split('|')
        if len(f) < 8 or not re.match(r'^[0-9a-z]+$', f[0]):
            continue
        for s in f[7].split('~'):
            p = s.split('^')
            if len(p) == 5 and p[0] == 'r' and p[4] in ('f', 's') and _int(p[1]) and str(p[2]).isdigit() \
                    and 0 <= int(p[2]) <= 7:
                out.setdefault(_b36(f[0]), (int(p[1]), int(p[2])))
    loot = (_foreverdb('Loot.lua', LOOT_LEGEND, cache) or {}).get('lootDB') or {}
    for g in loot.get('vend') or ():
        fac = _int(g.get('faction')) if isinstance(g, dict) else None
        if not fac or not g.get('fv') or g.get('kind') != 'faction':
            continue
        for part in str(g.get('items') or '').split(';'):
            p = part.split(':')
            if len(p) >= 2 and _int(p[0]) and p[1].isdigit() and 4 <= int(p[1]) <= 8:
                out.setdefault(int(p[0]), (fac, int(p[1]) - 1))
    return out


# ---------------------------------------------------------------- places
def npc_places(cache=CACHE):
    """{('npc'|'object', id): (uiMap, x, y, src)} where an NPC or object stands in Forever (x, y 0-100): EG Link's
    positions (src 'e', the newest build that has some, never a continent's map alone), else ForeverDB's NPCs.lua
    when seen in Forever ('f').
    An NPC that only Classic data places is not here."""
    out = {}
    for _build, data in _eglink('npcs', cache):
        for kind, field in (('npc', 'npcs'), ('object', 'objects')):
            for k, v in (data.get(field) or {}).items():
                oid = _int(k)
                place = place_of(v.get('positions')) if oid and isinstance(v, dict) else None
                # only a continent's map (inside a cave the game has no zone map for): too coarse to place a step
                if place and place[0] not in CONTINENTS:
                    out[(kind, oid)] = place + ('e',)
    npcs = _foreverdb('NPCs.lua', NPCS_LEGEND, cache) or {}
    for k, v in (npcs.get('npcs') or {}).items():
        npc = _int(k)
        if npc and ('npc', npc) not in out and isinstance(v, list) and len(v) >= 7 and v[6] == 1 and _int(v[2]) \
                and isinstance(v[3], (int, float)) and isinstance(v[4], (int, float)):
            out[('npc', npc)] = (int(v[2]), float(v[3]), float(v[4]), 'f')
    return out


# ---------------------------------------------------------------- who starts and takes back a quest (D-264)
SEEN_MIN = 3        # players who must have seen a quest before its NPCs count


def quests_seen(cache=CACHE, least=SEEN_MIN):
    """{quest: {'starts': [NPC ids], 'ends': [NPC ids], 'seen': players}} of ForeverDB's QuestForever.lua: what the players'
    recordings in Forever name, for the quests at least least players saw. An item or object that starts or ends a quest
    is not here; {} without the file or with another legend."""
    data = _foreverdb('QuestForever.lua', QUESTS_LEGEND, cache) or {}
    out = {}
    for k, v in (data.get('qfQuests') or {}).items():
        qid, f = _int(k), v.split('|') if isinstance(v, str) else []
        seen = _int(f[6]) if len(f) >= 7 else None
        if not qid or not seen or seen < least:
            continue
        starts, ends = ([int(x) for x in re.findall(r'\bn(\d+)', f[i])] for i in (4, 5))
        if starts or ends:
            out[qid] = {'starts': starts, 'ends': ends, 'seen': seen}
    return out


def npc_names(cache=CACHE):
    """{NPC id: English or other Latin name} as EG Link's files name them, the newest build's."""
    out = {}
    for _build, data in _eglink('npcs', cache):
        for k, v in (data.get('npcs') or {}).items():
            if _int(k) and isinstance(v, dict) and latin(v.get('name')):
                out[_int(k)] = v['name']
    return out


# ---------------------------------------------------------------- quest prerequisites
def quest_prerequisites(cache=CACHE):
    """{quest: {'members', 'characters', 'before': set}} of EG Link's quest_prerequisites over every Forever build:
    `before` what every character seen accepting the quest had done first, in all builds that list the quest (the
    intersection: each build's is one already), members and characters the most one build saw."""
    out = {}
    for _build, data in _eglink('quest_prerequisites', cache):
        for k, v in (data.get('quests') or {}).items():
            qid = _int(k)
            if not qid or not isinstance(v, dict) or not isinstance(v.get('before'), list):
                continue
            before = {int(b) for b in v['before'] if _int(b)}
            r = out.get(qid)
            if r is None:
                out[qid] = {'members': _int(v.get('members')) or 0, 'characters': _int(v.get('characters')) or 0,
                            'before': before}
            else:
                r['before'] &= before
                r['members'] = max(r['members'], _int(v.get('members')) or 0)
                r['characters'] = max(r['characters'], _int(v.get('characters')) or 0)
    return out


DOUBT_MEMBERS = 3


def doubtful_prerequisites(pre_of, seen, members=DOUBT_MEMBERS):
    """[(quest, pre-quest, members)]: a pre-quest of the quest data (pre_of: {quest: [pre-quests]}) that
    EG Link's characters of at least `members` members had not all done before taking the quest (not in `before`):
    worth a look, never taken out by this. A pre-quest of a list "one of" (pre_one) is not checked."""
    out = []
    for qid in sorted(pre_of):
        r = seen.get(qid)
        if not r or r['members'] < members:
            continue
        for p in sorted(set(pre_of[qid] or ())):
            if p not in r['before']:
                out.append((qid, p, r['members']))
    return out


def check_prerequisites(pre_of, cache=CACHE, members=DOUBT_MEMBERS):
    """What EG Link says of the pre-quests pre_of ({quest: [pre-quests all of]} of the quest data): None
    without its download, else (checked, confirmed, doubtful): the pre-quests of quests that characters of at least
    `members` members took, those all of them had done first, and doubtful_prerequisites(). A log only: the data's
    pre-quests stay as they are, and nothing from `before` alone is added (D-201)."""
    seen = quest_prerequisites(cache)
    if not seen:
        return None
    checked = confirmed = 0
    for qid, pres in pre_of.items():
        r = seen.get(qid)
        if not r or r['members'] < members:
            continue
        for p in set(pres or ()):
            checked += 1
            confirmed += p in r['before']
    return checked, confirmed, doubtful_prerequisites(pre_of, seen, members)


def prerequisite_lines(res, cache=CACHE, limit=12):
    """The log lines of check_prerequisites()'s result."""
    if res is None:
        return ['EG Link quest_prerequisites: not downloaded (python3 tools/build.py sources); pre-quests not checked']
    checked, confirmed, doubt = res
    rev = (open_sources.revision('eglink', cache) or '?')[:10]
    out = [f'EG Link {rev} quest_prerequisites (D-201, a check only): {checked} pre-quests of quests taken by '
           f'{DOUBT_MEMBERS}+ members, {confirmed} confirmed, {len(doubt)} doubtful (not done first by every character)']
    if doubt:
        out.append('  doubtful (quest <- pre-quest, members): ' + ', '.join(f'{q} <- {p} ({m})' for q, p, m in doubt[:limit])
                   + (' ...' if len(doubt) > limit else ''))
    return out


def revisions(cache=CACHE):
    """{'eglink': commit, 'foreverdb': data version} of the cache, for the logs and file headers."""
    return {s: open_sources.revision(s, cache) for s in ('eglink', 'foreverdb')}


def foreverdb_credit(cache=CACHE):
    """The first line of ForeverDB's data files (its 7(b) credit), which a file built from them keeps word for word;
    None without the download."""
    for name in ('GearSources.lua', 'NPCs.lua', 'Loot.lua', 'Favor.lua'):
        p = open_sources.path_of('foreverdb', 'Data/' + name, cache)
        line = open_sources.credit_line(p) if p else None
        if line:
            return line
    return None


EGLINK_CREDIT = open_sources.SOURCES['eglink']['credit']
