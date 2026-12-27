"""Drop counts of the open community sources (F-268 part A, D-201, spec docs/specs/2026-12-05-offene-datenquellen.md).

Reads the cache of `build.py sources` (tools/open_sources.py, never the network) and gives, per NPC, the drop counts of
the ONE community source that saw it killed most often, and the Classic chances of ForeverDB apart:

  f  ForeverDB Loot.lua, rows "item:pct:f:h:kills[:seen]" (seen in Forever): n = pct x kills / 100, K = kills
  d  Forever Drop Tables data/shared.json: the buckets (solo, party, raid) added up first, then
     chance = lootable / kills x drops / opened, so n = lootable x drops / opened, K = kills
  e  EG Link loot.json of every Forever build added up, the corpses of `npc:<id>` and `npc:<id>|quest` (never the
     `|group` keys, whose empty corpses overcount): K = deaths - unknown, n = (K - empty) x drops / windows
  r  EG Link loot.json `rolls`, a dungeon boss's need/greed rolls in groups (threshold Uncommon), every build added
     up: K = kills + unconfirmed, n = drops; the encounter's boss from EG Link's encounters.json (one boss only)

  w  WowAddons' data pack (its own collector's players), loot windows of an NPC without a profession: n = drops,
     K = opened

The sources overlap (Drop Tables holds EG Link's solo counts, ForeverDB's LootCommunity.lua is Drop Tables, which is
never read), so they are never added up, not to each other and not to the guild's own kills: per NPC the source with
the most kills wins (ties: f, d, e, r, w). Classic (ForeverDB Loot.lua `c`, Rares.lua `c`) is a chance in percent only,
kept apart and never counted as a Forever rate. ForeverDB Rares.lua's `s` counts are not read: the file names no kill
count they belong to.

A source missing in the cache, or one whose format changed (each reader checks the legend in the file's header), is
left out with a note in the log; the build goes on without it.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import open_sources  # noqa: E402

ORDER = ('f', 'd', 'e', 'r', 'w')   # the tie rule: the first of these with the most kills
LEGEND = {'f': 'ForeverDB seen in Forever', 'd': 'Drop Tables', 'e': 'EG Link loot windows', 'r': 'EG Link group rolls',
          'w': 'WowAddons data pack'}
ROLL_KEY = re.compile(r'^encounter:(\d+)\|threshold:2$')
NPC_KEY = re.compile(r'^npc:(\d+)(\|quest)?$')
# the legends the readers know (a changed one leaves the file out)
LOOT_LEGEND = 'Loot "item:pct:src[:h[:kills[:seen]]]": src f seen'
RARE_LEGEND = '-- Row: name|lvLo|lvHi|lvSrc|rank|rankSrc|type|respawnLo|respawnHi|look|poolLimit|flags|spawns|' \
              'seenSpots|seenInfo|loot|inst'
RARE_SOURCES = 'c = Classic data'


def log(*a):
    print(*a, file=sys.stderr)


class FormatError(ValueError):
    """A source file in a form the reader does not know."""


def head_of(path):
    """The leading comment lines of a Lua file, one string; of a file that holds its data as a text it loads itself (ForeverDB
    since 2026-12-27) those of that text."""
    out = []
    with open(path, encoding='utf-8') as fh:
        lines = fh.read().split('\n')
        start = next((i for i, x in enumerate(lines[:12]) if re.match(r'local \w+ = \[=+\[$', x)), -1)
        for line in lines[start + 1:]:
            if line.startswith('--'):
                out.append(line.rstrip('\n'))
            elif out and line.strip() == 'local _, ns = ...':
                continue
            elif out:
                break
    return '\n'.join(out)


def _int(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return None


def _num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def add_count(out, npc, item, n, k):
    """One item's n drops in k kills under npc: out[npc] = {'k': K, 'it': {item: n}, 'ik': {item: k}} (ik only where
    an item's kills differ from the NPC's most)."""
    e = out.setdefault(npc, {'k': 0, 'it': {}, 'ik': {}})
    e['it'][item] = n
    e['ik'][item] = k
    e['k'] = max(e['k'], k)


def _finish(out):
    for e in out.values():
        e['ik'] = {i: k for i, k in e['ik'].items() if k != e['k']}
    return out


# ---------------------------------------------------------------- ForeverDB
def foreverdb_loot(loot, head):
    """(counts, classic) of ForeverDB's Loot.lua (ns.lootDB, read_lua): counts {npc: {k, it, ik}} of the `f` rows with
    a kill count, classic {npc: {item: pct}} of the `c` rows with a chance. Hidden items (h 1) stay out."""
    if LOOT_LEGEND not in head or 'c Classic data' not in head:
        raise FormatError('Loot.lua: the legend of its loot rows changed')
    counts, classic = {}, {}
    for inst in (loot or {}).get('inst') or []:
        for b in inst.get('bosses') or []:
            npc = b.get('npc')
            if not isinstance(npc, int) or npc <= 0:
                continue
            for row in (b.get('loot') or '').split(';'):
                p = row.split(':')
                if len(p) < 3:
                    continue
                item, pct, src = _int(p[0]), _num(p[1]), p[2]
                h = _int(p[3]) if len(p) > 3 else None
                kills = _int(p[4]) if len(p) > 4 else None
                if not item or pct is None or h == 1:
                    continue
                if src == 'f' and kills and kills > 0 and pct > 0:
                    n = min(kills, max(1, round(pct * kills / 100)))
                    add_count(counts, npc, item, n, kills)
                elif src == 'c' and pct > 0:
                    classic.setdefault(npc, {})[item] = round(pct, 2)
                elif src not in ('f', 'c'):
                    raise FormatError(f'Loot.lua: an unknown source mark {src!r}')
    return _finish(counts), classic


RARE_SHORT = re.compile(r'\$(\d+),([\d.]*,[a-z])')
_LUA_ROW = re.compile(r'\[(\d+)\]="((?:[^"\\]|\\.)*)"')


def rare_rows(text):
    """{'rareRows': {npc: row}} of Rares.lua read as text. Since the data of 2026-12 a loot entry "$<item>,<n>,<src>" stands
    for "<item>,<quality>,<n>,<src>,<Name>" with quality and name in the file's own `local items`, which the file fills in
    with a loop at the end; the sandbox gives a data file no functions, so it is done here."""
    unesc = lambda s: re.sub(r'\\(.)', r'\1', s)   # noqa: E731
    head, sep, tail = text.partition('ns.rareRows')
    body, _, rest = tail.partition('\n}')
    if not sep:
        raise FormatError('Rares.lua: no rareRows')
    m = re.search(r'^local items = \{(.*)\}\s*$', rest, re.M)
    names = {int(i): unesc(v).split(',', 1) for i, v in _LUA_ROW.findall(m.group(1))} if m else {}

    def full(x):
        q, name = (names.get(int(x.group(1))) or ['', ''])[:2] if int(x.group(1)) in names else ('', '')
        return f'{x.group(1)},{q},{x.group(2)},{name}'
    return {'rareRows': {int(i): RARE_SHORT.sub(full, unesc(row)) for i, row in _LUA_ROW.findall(body)}}


def foreverdb_rares(rares, head):
    """classic {npc: {item: pct}} of ForeverDB's Rares.lua (ns.rareRows): the loot entries "item,quality,n,c,Name"."""
    if RARE_LEGEND not in head or RARE_SOURCES not in head:
        raise FormatError('Rares.lua: the legend of its rows changed')
    classic = {}
    for npc, row in ((rares or {}).get('rareRows') or {}).items():
        f = row.split('|') if isinstance(row, str) else []
        if not isinstance(npc, int) or len(f) < 16:
            continue
        for e in f[15].split('~') if f[15] else ():
            p = e.split(',', 4)
            if len(p) < 4:
                continue
            item, pct, src = _int(p[0]), _num(p[2]), p[3]
            if src == 'c' and item and pct and pct > 0:
                classic.setdefault(npc, {})[item] = round(pct, 2)
    return classic


# ---------------------------------------------------------------- Drop Tables
def droptables(shared):
    """counts {npc: {k, it, ik}} of Drop Tables' shared.json: the buckets added up first."""
    mobs = (shared or {}).get('mobs')
    if not isinstance(mobs, dict):
        raise FormatError('shared.json: no mobs')
    out = {}
    for key, mob in mobs.items():
        npc = _int(key)
        buckets = (mob or {}).get('buckets')
        if not npc or not isinstance(buckets, dict):
            continue
        kills = lootable = opened = 0
        drops = {}
        for b in buckets.values():
            kills += _int(b.get('kills')) or 0
            lootable += _int(b.get('lootable')) or 0
            opened += _int(b.get('opened')) or 0
            for item, it in (b.get('items') or {}).items():
                i = _int(item)
                if i:
                    drops[i] = drops.get(i, 0) + (_int((it or {}).get('drops')) or 0)
        if kills <= 0 or opened <= 0:
            continue
        for item, d in drops.items():
            if d > 0:
                n = min(kills, max(1, round(lootable * d / opened)))
                add_count(out, npc, item, n, kills)
    return _finish(out)


# ---------------------------------------------------------------- EG Link
def eglink(loots, encounters):
    """(solo, rolls) counts {npc: {k, it, ik}} of EG Link: loots the loot.json of every Forever build, encounters their
    encounters.json (encounter -> its one boss)."""
    boss = {}
    for enc in encounters:
        for eid, e in ((enc or {}).get('encounters') or {}).items():
            bosses = [b for b in (e or {}).get('bosses') or [] if isinstance(b, int)]
            if len(bosses) == 1 and boss.get(eid, bosses[0]) == bosses[0]:
                boss[eid] = bosses[0]
            elif bosses:
                boss[eid] = None   # several bosses, or builds that disagree: nobody's
    kills, windows = {}, {}
    rk, rd = {}, {}
    for loot in loots:
        if (loot or {}).get('format') != 3:
            raise FormatError(f'loot.json: format {(loot or {}).get("format")!r}, the reader knows 3')
        for key, k in (loot.get('kills') or {}).items():
            m = NPC_KEY.match(key)
            if m:
                c = kills.setdefault(int(m.group(1)), [0, 0])
                looked = (_int(k.get('deaths')) or 0) - (_int(k.get('unknown')) or 0)
                c[0] += looked
                c[1] += looked - (_int(k.get('empty')) or 0)
        for key, s in (loot.get('sources') or {}).items():
            m = NPC_KEY.match(key)
            if m:
                w = windows.setdefault(int(m.group(1)), [0, {}])
                w[0] += _int(s.get('windows')) or 0
                for item, it in (s.get('items') or {}).items():
                    i = _int(item)
                    if i:
                        w[1][i] = w[1].get(i, 0) + (_int((it or {}).get('drops')) or 0)
        for key, r in (loot.get('rolls') or {}).items():
            m = ROLL_KEY.match(key)
            if m:
                eid = m.group(1)
                rk[eid] = rk.get(eid, 0) + (_int(r.get('kills')) or 0) + (_int(r.get('unconfirmed')) or 0)
                d = rd.setdefault(eid, {})
                for item, it in (r.get('items') or {}).items():
                    i = _int(item)
                    if i:
                        d[i] = d.get(i, 0) + (_int((it or {}).get('drops')) or 0)
    solo = {}
    for npc, (K, withloot) in kills.items():
        w = windows.get(npc)
        if K <= 0 or not w or w[0] <= 0:
            continue
        for item, d in w[1].items():
            if d > 0:
                n = min(K, max(1, round(max(0, withloot) * d / w[0])))
                add_count(solo, npc, item, n, K)
    rolls = {}
    for eid, K in rk.items():
        npc = boss.get(eid)
        if not npc or K <= 0:
            continue
        for item, d in rd.get(eid, {}).items():
            if d > 0:
                add_count(rolls, npc, item, min(K, d), K)
    return _finish(solo), _finish(rolls)


# ---------------------------------------------------------------- WowAddons' data pack
def pack(rows):
    """counts {npc: {k, it, ik}} of the pack's loot rows (npc, item, drops, opened)."""
    out = {}
    for npc, item, n, k in rows or ():
        npc, item, n, k = _int(npc), _int(item), _int(n), _int(k)
        if npc and item and n and k and npc > 0 and item > 0 and n > 0 and k > 0:
            add_count(out, npc, item, min(n, k), k)
    return _finish(out)


# ---------------------------------------------------------------- the choice
def choose(cands):
    """{npc: {'k', 's', 'it', 'ik'}}: per NPC the one source (cands {mark: counts}) with the most kills, ties by ORDER."""
    out = {}
    for mark in ORDER:
        for npc, e in (cands.get(mark) or {}).items():
            if e['k'] > 0 and e['it'] and (npc not in out or e['k'] > out[npc]['k']):
                out[npc] = dict(e, s=mark)
    return out


def trim(oc, ox, npcs=None, items=None, whole=None):
    """OC and OX cut to the NPCs and items the addon shows; an NPC of whole keeps every item (a dungeon's boss or mob:
    its whole loot, F-269); OX only where OC has no count of that item; an NPC without items left goes."""
    def keep_npc(n):
        return npcs is None or n in npcs

    def keeper(npc):
        if items is None or (whole is not None and npc in whole):
            return lambda i: True
        return lambda i: i in items
    c_out = {}
    for npc, e in oc.items():
        if not keep_npc(npc):
            continue
        keep_item = keeper(npc)
        it = {i: n for i, n in e['it'].items() if keep_item(i)}
        if it:
            ik = {i: k for i, k in (e.get('ik') or {}).items() if i in it}
            c_out[npc] = {'k': e['k'], 's': e['s'], 'it': it, 'ik': ik}
    x_out = {}
    for npc, row in ox.items():
        if not keep_npc(npc):
            continue
        have = c_out.get(npc, {}).get('it', {})
        keep_item = keeper(npc)
        it = {i: p for i, p in row.items() if keep_item(i) and i not in have}
        if it:
            x_out[npc] = it
    return c_out, x_out


def _read(what, fn):
    try:
        return fn()
    except (FormatError, open_sources.Failed, ValueError, KeyError, TypeError, OSError) as e:
        log(f'open_drops: {what} left out: {e}')
        return None


def load(cache=None, npcs=None, items=None, whole=None):
    """{'OC', 'OX', 'used' (the marks of the sources the result holds, plus 'c' for Classic), 'credit' (ForeverDB's
    first line or None), 'report'} from the cache; empty tables where nothing is downloaded. npcs and items cut it
    (None: all); the NPCs of whole keep every item (trim)."""
    cache = cache or open_sources.CACHE
    cands, classic, credit, report = {}, {}, None, {}
    loot_path = open_sources.path_of('foreverdb', 'Data/Loot.lua', cache)
    if loot_path:
        res = _read('ForeverDB Loot.lua', lambda: foreverdb_loot(
            open_sources.read_lua(loot_path).get('lootDB'), head_of(loot_path)))
        if res:
            cands['f'], cx = res
            for npc, row in cx.items():
                classic.setdefault(npc, {}).update(row)
            credit = open_sources.credit_line(loot_path)
    rare_path = open_sources.path_of('foreverdb', 'Data/Rares.lua', cache)
    if rare_path:
        cx = _read('ForeverDB Rares.lua', lambda: foreverdb_rares(rare_rows(open(rare_path, encoding='utf-8').read()), head_of(rare_path)))
        for npc, row in (cx or {}).items():
            for i, p in row.items():
                classic.setdefault(npc, {}).setdefault(i, p)
        if cx and not credit:
            credit = open_sources.credit_line(rare_path)
    if not loot_path and not rare_path:
        log('open_drops: no ForeverDB data in the cache (build.py sources)')
    shared = open_sources.read_json('droptables', 'data/shared.json', cache) \
        if open_sources.path_of('droptables', 'data/shared.json', cache) else None
    if shared is None:
        log('open_drops: no Drop Tables data in the cache (build.py sources)')
    else:
        cands['d'] = _read('Drop Tables shared.json', lambda: droptables(shared))
    loots = open_sources.eglink_files('loot', cache)
    if not loots:
        log('open_drops: no EG Link data in the cache (build.py sources)')
    else:
        def eg():
            ls = [json.load(open(p, encoding='utf-8')) for _, p in loots]
            es = [json.load(open(p, encoding='utf-8')) for _, p in open_sources.eglink_files('encounters', cache)]
            return eglink(ls, es)
        res = _read('EG Link loot.json', eg)
        if res:
            cands['e'], cands['r'] = res
    if open_sources.path_of('wowaddons', 'wowforever.sqlite', cache):
        cands['w'] = _read('WowAddons data pack', lambda: pack(open_sources.pack_rows(
            "SELECT id, item, drops, opened FROM loot WHERE type = 'npc' AND profession = 0 ORDER BY id, item", cache)))
    for mark in ORDER:
        report[mark] = len(cands.get(mark) or {})
    oc, ox = trim(choose(cands), classic, npcs, items, whole)
    used = sorted({e['s'] for e in oc.values()} | ({'c'} if ox else set()))
    if not any(m in used for m in ('f', 'c')):
        credit = None
    report.update(npcs=len(oc), items=sum(len(e['it']) for e in oc.values()), classic_npcs=len(ox),
                  classic_items=sum(len(r) for r in ox.values()),
                  by_source={m: sum(1 for e in oc.values() if e['s'] == m) for m in ORDER})
    return {'OC': oc, 'OX': ox, 'used': used, 'credit': credit, 'report': report}


def header_lines(res):
    """The header lines of a generated file that holds res (load()): each used source with the credit its licence
    asks for (open_sources.SOURCES, ForeverDB's first line verbatim), and the pointer to LICENSES/THIRD-PARTY.md."""
    used = set(res.get('used') or ())
    out = []
    if 'f' in used or 'c' in used:
        line = res.get('credit') or open_sources.FOREVERDB_CREDIT_LINE
        out.append(line if line.startswith('--') else '-- ' + line)
        out.append('-- ForeverDB: ' + open_sources.SOURCES['foreverdb']['licence'] + '.')
    if 'd' in used:
        out.append('-- Drop Tables: ' + open_sources.SOURCES['droptables']['credit'] + '.')
    if 'e' in used or 'r' in used:
        out.append('-- EG Link: ' + open_sources.SOURCES['eglink']['credit'] + '. Counts added up over its Forever '
                   'builds and cut to the items Amisia shows (changed).')
    if 'w' in used:
        out.append('-- WowAddons: ' + open_sources.SOURCES['wowaddons']['credit'] + '. Cut to the items Amisia shows (changed).')
    if out:
        out.append('-- Credits and licences: LICENSES/THIRD-PARTY.md.')
    return out


def main(argv=None):
    res = load()
    print(json.dumps(res['report'], sort_keys=True))
    return 0


if __name__ == '__main__':
    sys.exit(main())
