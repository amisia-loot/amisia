"""The Amisia SavedVariables read in Python, and the archive of the guild's drop records.

    python3 tools/build_scan.py [--sv FILE ...] [--drops TEXT ...] [--archive FILE]

A library of the data builds first: load_sv runs an Amisia SavedVariables file in a sandbox, collect
gives the item scan (`scan.items`: name, quality, item level, required level, class, subclass, equip
location, icon, bind type per item), the collector's notes (`scan.sources`) and the raid sessions;
the source collector's records (`collect`: quests, vendors, world drops) are read as the addon writes
them (collect_observed): what an account saw itself, heard values only where two accounts hold them
alike, and only item ids the client's ItemSparse has that can be worn or are recipes.

Drop records of the guild (boss kills with the items of their loot window, no player names) are kept
for good in the archive tools/drop_obs.json, which build_dungeons.py and build_bis.py read. Run as a
program (build.py data does, step "drop archive"), this file joins into it the records of the
SavedVariables (`drops.k`, only the own records, D-153; default ~/addons/_SavedVariables/Amisia.lua, which Syncthing
brings to the N100, the addon keeps 28 days) and of the addon's text "Drops für die Website" (--drops,
DZ/DN/DK lines). The same kill from several sources is one record (items at their largest count, the
smaller origin, the earlier day). It writes nothing else; the site that showed the kills is gone (D-251).
Nothing here asks the network.
"""
import argparse
import datetime
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DROP_ARCHIVE = os.path.join(HERE, 'drop_obs.json')
# The addon's SavedVariables as Syncthing would bring them to the N100 (read for the drop records only)
DEFAULT_SV = os.path.expanduser('~/addons/_SavedVariables/Amisia.lua')
DAY0 = datetime.date(2026, 1, 1)   # day 0 of the drop records (UTC), as in the addon
JUNK_NAME = re.compile(r'\(test\)|\btest\b|deprecated|^monster - |\[ph\]|^zz|\(old\)|^old |unused|^qa', re.I)
CLASS_WEAPON, CLASS_ARMOR = 2, 4

# ---------------------------------------------------------------- SavedVariables
MAX_DEPTH = 60   # AmisiaDB nests a few levels; a loop or a crafted file goes far deeper

def lua_to_py(v, depth=0):
    """Recursively converts a lupa table: 1..n arrays become lists, everything else dicts. Deeper than
    MAX_DEPTH (a table that holds itself, a file written to loop) stops with ValueError instead of
    running out of stack."""
    if not hasattr(v, 'items'):
        return v
    if depth > MAX_DEPTH:
        raise ValueError('the tables nest deeper than %d levels' % MAX_DEPTH)
    keys = list(v.keys())
    if keys and all(isinstance(k, int) for k in keys) and sorted(keys) == list(range(1, len(keys) + 1)):
        return [lua_to_py(v[k], depth + 1) for k in range(1, len(keys) + 1)]
    return {k: lua_to_py(v[k], depth + 1) for k in keys}


# A SavedVariables file is Lua the client wrote, but it comes from another machine: it runs in a
# sandbox (as tools/att_data.py runs AllTheThings): lupa without its python bridge, an empty
# environment of its own, the dangerous globals gone, string methods out of reach, and an
# instruction budget (a real file of 2.4 MB needs a small fraction of it).
SV_SANDBOX = r'''
local loadstring, setfenv, pcall, tostring, error = loadstring, setfenv, pcall, tostring, error
local sethook = debug.sethook
local strmeta = getmetatable("")
for _, k in ipairs({ "os", "io", "require", "package", "debug", "dofile", "loadfile", "load", "loadstring",
                     "setfenv", "getfenv", "python", "collectgarbage", "module", "newproxy", "string" }) do
    _G[k] = nil
end
return function(src, name, budget)
    -- a precompiled chunk (starts with ESC) is refused: Lua 5.1 bytecode can break out of the sandbox
    if src:byte(1) == 27 then return nil, "binary chunk refused" end
    local f, err = loadstring(src, "@" .. name)
    if not f then return nil, tostring(err) end
    local env = {}
    setfenv(f, env)
    local index = strmeta.__index
    strmeta.__index = nil
    sethook(function() error("the file runs too long", 0) end, "", budget)
    local ok, e = pcall(f)
    sethook()
    strmeta.__index = index
    if not ok then return nil, tostring(e) end
    return env
end
'''
SV_BUDGET = 200000000   # Lua instructions
SV_MAX_BYTES = 64 * 1024 * 1024   # a real file is a few MB; a bigger one is refused before it runs


def run_sv(text, name, budget=SV_BUDGET):
    """Runs the text of a SavedVariables file in the sandbox. Returns (its globals as a Lua table, None)
    or (None, the Lua error)."""
    if text.startswith('\x1b'):
        return None, 'binary chunk refused'
    if len(text) > SV_MAX_BYTES:
        return None, f'the file is larger than {SV_MAX_BYTES // (1024 * 1024)} MB'
    from lupa.lua51 import LuaRuntime
    lua = LuaRuntime(register_eval=False, register_builtins=False, unpack_returned_tuples=True)
    run = lua.execute(SV_SANDBOX)
    res = run(text, name, budget)
    return res if isinstance(res, tuple) else (res, None)


def load_sv(path):
    # errors='replace': a text the addon cut inside a character (the quest scan of 2.74.0 did) must not
    # stop the build; the archive drops the replacement mark (build_scan_archive)
    with open(path, encoding='utf-8', errors='replace') as fh:
        env, err = run_sv(fh.read(), os.path.basename(path))
    if env is None:
        raise SystemExit(f'{path}: {err}')
    db = env['AmisiaDB']
    if db is None or not hasattr(db, 'items'):
        raise SystemExit(f'{path}: no AmisiaDB table in this file')
    return lua_to_py(db)


def parse_item_line(line):
    f = str(line).split('\t')
    f += [''] * (10 - len(f))
    num = lambda x: int(x) if str(x).lstrip('-').isdigit() else 0
    # the tenth field, only on gear from Amisia 1.3.0 on, holds the client's stats: "KEY=value;..."
    return {'name': f[0], 'q': num(f[1]), 'ilvl': num(f[2]), 'min': num(f[3]), 'classID': num(f[4]),
            'subclassID': num(f[5]), 'equipLoc': f[6], 'icon': f[7], 'bind': num(f[8]), 'stats': f[9]}


NOTE_RE = re.compile(r'^(?P<kind>Drop|Haendler|Händler|Quest): (?P<name>.*?)'
                     r'(?: \[(?P<id>\d+)\])?(?: L(?P<level>\d+))?'
                     r'(?: @(?P<place>.*?))?(?: #(?P<itype>[a-z]+):(?P<instance>\d+))?$')


def parse_note(text):
    """A collector note as a dict: kind (drop, vendor, quest, ah), name, id (NPC or quest), level
    (the player's, on quests), place (zone or instance name), itype (party/raid) and instance id.
    Older notes carry only the name."""
    text = str(text).strip()
    if text in ('Auktionshaus', 'Auction House'):
        return {'kind': 'ah'}
    m = NOTE_RE.match(text)
    if not m:
        return None
    kind = {'Drop': 'drop', 'Haendler': 'vendor', 'Händler': 'vendor', 'Quest': 'quest'}[m.group('kind')]
    num = lambda x: int(x) if x else None
    name = m.group('name').strip()
    return {'kind': kind, 'name': None if name in ('', '?') else name, 'id': num(m.group('id')),
            'level': num(m.group('level')), 'place': m.group('place'), 'itype': m.group('itype'),
            'instance': num(m.group('instance'))}


def note_label(text):
    """A note for people: the name with the place, without ids."""
    n = parse_note(text)
    if not n or n['kind'] == 'ah':
        return str(text)
    prefix = str(text).split(':', 1)[0]
    who = n['name'] or (f"NPC {n['id']}" if n['id'] and n['kind'] != 'quest' else '?')
    return f"{prefix}: {who}" + (f" ({n['place']})" if n['place'] else '')


def collect(dbs):
    """Union of the scans (a later file wins), the collector's sources, and every session with its drops."""
    items, sessions, names, collected = {}, [], {}, {}
    for db in dbs:
        scan = (db.get('scan') or {}).get('items') or {}
        for k, line in scan.items():
            try:
                items[int(k)] = parse_item_line(line)
            except (TypeError, ValueError):
                continue
        for k, v in ((db.get('scan') or {}).get('sources') or {}).items():
            try:
                item = int(k)
            except (TypeError, ValueError):
                continue
            seen = collected.setdefault(item, [])
            for src in (v if isinstance(v, list) else [v]):
                src = str(src).strip()
                if src and src not in seen:
                    seen.append(src)
        for k, v in (db.get('itemNames') or {}).items():
            try:
                names[int(k)] = {'name': str(v.get('n') or ''), 'q': int(v.get('q') or 0)}
            except (TypeError, ValueError, AttributeError):
                continue
        for s in (db.get('sessions') or []):
            drops = []
            for src in (s.get('drops') or {}).values():
                for item, count in (src.get('items') or {}).items():
                    drops.append({'src': str(src.get('src') or '?'), 'item': int(item), 'count': int(count or 1)})
            sessions.append({'zone': str(s.get('zone') or '?'), 'instance': int(s.get('instanceID') or 0),
                             'date': str(s.get('date') or ''), 'drops': drops})
    for k, v in names.items():
        if k not in items:
            items[k] = {'name': v['name'], 'q': v['q'], 'ilvl': 0, 'min': 0, 'classID': 0, 'subclassID': 0, 'equipLoc': '', 'icon': '', 'bind': 0}
    # in id order: what the builds write does not hang on the order a file (or the scan archive in
    # front of it) holds its items in, so a trimmed file and the archive build the same data
    return dict(sorted(items.items())), sessions, dict(sorted(collected.items()))


# ---------------------------------------------------------------- the source collector
# AmisiaDB.collect (Collector.lua, table version 3): one string per record, fields split by ";", the
# free text last. own is a bit mask of the fields after it that the client saw itself (bit 0 the
# first field); the others, if they hold anything, were heard from the guild. Tables of version 1 and
# 2 are read as the addon migrates them (version 2 quests had no enderName and objective).
#   q: day;own;giver;giverPos;ender;enderPos;rewards;choices;questLevel;minPlayerLevel;faction;pre;giverName;enderName;objective;title
#   s: day;own;pos;items(id:price:flags:rep,...);name
#   w: day;own;class;pos;instance;items(id:count,...);name
# The check and the merge are the addon's (tools/tests/test_collect_records.py holds them side by
# side): one canonical form, so a record reads back to exactly the same string.
COLLECT_FIELDS = {
    'q': ('giver', 'gpos', 'ender', 'epos', 'rewards', 'choices', 'qlevel', 'minlvl', 'fac', 'pre', 'gname', 'ename', 'obj', 'title'),
    's': ('pos', 'items', 'name'),
    'w': ('class', 'pos', 'inst', 'items', 'name'),
}
COLLECT_LIMITS = {'rewards': 8, 'vItems': 48, 'wItems': 16, 'wCount': 99, 'maxLen': 2000, 'name': 48, 'objective': 300}
_MAX_ID = 9999999
_NUM = re.compile(r'-?[0-9]+')
_LUA_SPACE = re.compile(r'[ \t\n\v\f\r]+')
_CTRL = re.compile(r'[\x00-\x1f\x7f|]')
_CLASSES = ('', 'n', 'e', 'r', 'R', 'b')
_CLASS_RANK = {c: i for i, c in enumerate(_CLASSES)}
_FLAGS = ('', 'L', 'x', 'Lx')


def _num(s, lo, hi):
    """The addon's num(): a decimal integer in its one spelling ("00", "-0", "+1" are not)."""
    if not isinstance(s, str) or len(s) > 10 or not _NUM.fullmatch(s):
        return None
    v = int(s)
    if str(v) != s or not lo <= v <= hi:
        return None
    return v


def _pos_ok(s):
    if s == '':
        return True
    parts = s.split(':')
    if len(parts) == 3:
        return (_num(parts[0], 1, 999999) is not None and _num(parts[1], 0, 10000) is not None
                and _num(parts[2], 0, 10000) is not None)
    return len(parts) == 1 and _num(s, 1, 999999) is not None


def _clean(v, sep=None):
    """Drops.lua's cleanName (no control characters or bars, trimmed, 48 bytes at most at a whole
    character) and Collector.lua's clean (the separators of the field as spaces, runs of spaces as one)."""
    if not isinstance(v, str):
        return ''
    v = _CTRL.sub('', v).strip(' \t\n\v\f\r')
    raw = v.encode('utf-8')
    if len(raw) > COLLECT_LIMITS['name']:
        v = raw[:COLLECT_LIMITS['name']].decode('utf-8', 'ignore').strip(' \t\n\v\f\r')
    if sep:
        v = _LUA_SPACE.sub(' ', re.sub('[' + re.escape(sep) + ']', ' ', v)).strip(' \t\n\v\f\r')
    return v


def _text_ok(s, sep=None):
    return isinstance(s, str) and (s == '' or _clean(s, sep) == s)


_OBJ_CODES = (re.compile(r'\|c[0-9a-fA-F]{8}'), re.compile(r'\|r'))
_OBJ_LINK = re.compile(r'\|H.*?\|h(.*?)\|h', re.S)
_OBJ_ART = (re.compile(r'\|T.*?\|t', re.S), re.compile(r'\|A.*?\|a', re.S))


def clean_objective(v):
    """Collector.lua's cleanObjective: colour, link (its text stays), texture and atlas codes out, no
    "|", control characters as spaces, ";" as ",", runs of spaces as one, 300 characters at most."""
    if not isinstance(v, str) or v == '':
        return ''
    for p in _OBJ_CODES:
        v = p.sub('', v)
    v = _OBJ_LINK.sub(lambda m: m.group(1), v)
    for p in _OBJ_ART:
        v = p.sub('', v)
    v = re.sub(r'[\x00-\x1f\x7f]', ' ', v.replace('|', '')).replace(';', ',')
    v = _LUA_SPACE.sub(' ', v).strip(' \t\n\v\f\r')
    if len(v) > COLLECT_LIMITS['objective']:
        v = v[:COLLECT_LIMITS['objective']].strip(' \t\n\v\f\r')
    return v


def _objective_ok(s):
    return isinstance(s, str) and (s == '' or clean_objective(s) == s)


def quest_v2_to_v3(text):
    """A quest record of the collector's version 2 (12 fields after day and own) as one of version 3:
    enderName and objective empty, the title's own bit moved along (as the addon's questV2toV3);
    None when its day or own mask cannot be read."""
    if not isinstance(text, str):
        return None
    f = text.split(';', 13)
    if len(f) != 14:
        return None
    own = _num(f[1], 0, (1 << 12) - 1)
    if own is None or _num(f[0], 0, 99999) is None:
        return None
    f[1] = str((own & ((1 << 11) - 1)) | ((own >> 11 & 1) << 13))
    return ';'.join(f[:13] + ['', ''] + f[13:])


def _id_list(s, limit):
    out = []
    if s == '':
        return out
    for e in s.split(','):
        v = _num(e, 1, _MAX_ID)
        if v is None or len(out) >= limit or (out and out[-1] >= v):
            return None
        out.append(v)
    return out


def _empty(v):
    return v in ('', 0) or (isinstance(v, (list, dict)) and not v)


def _parse_raw(kind, text):
    """A record as the addon's parse gives it (positions as their strings), or None."""
    fields = COLLECT_FIELDS.get(kind)
    if not fields or not isinstance(text, str) or len(text.encode('utf-8')) > COLLECT_LIMITS['maxLen']:
        return None
    f = text.split(';', len(fields) + 1)
    if len(f) != len(fields) + 2:
        return None
    r = {'day': _num(f[0], 0, 99999), 'own': _num(f[1], 0, (1 << len(fields)) - 1)}
    if r['day'] is None or r['own'] is None:
        return None
    f = f[2:]
    if kind == 'q':
        r.update(giver=_num(f[0], -_MAX_ID, _MAX_ID), gpos=f[1], ender=_num(f[2], -_MAX_ID, _MAX_ID), epos=f[3],
                 rewards=_id_list(f[4], COLLECT_LIMITS['rewards']), choices=_id_list(f[5], COLLECT_LIMITS['rewards']),
                 qlevel=_num(f[6], 0, 99), minlvl=_num(f[7], 0, 99), fac=f[8], pre=_num(f[9], 0, _MAX_ID), gname=f[10],
                 ename=f[11], obj=f[12], title=f[13])
        if any(r[k] is None for k in ('giver', 'ender', 'rewards', 'choices', 'qlevel', 'minlvl', 'pre')):
            return None
        if not _pos_ok(r['gpos']) or not _pos_ok(r['epos']) or r['fac'] not in ('', 'A', 'H', 'AH'):
            return None
        if not _text_ok(r['gname'], ';') or not _text_ok(r['ename'], ';') or not _objective_ok(r['obj']) or not _text_ok(r['title']):
            return None
    elif kind == 's':
        r.update(pos=f[0], items={}, name=f[2])
        if not _pos_ok(r['pos']) or not _text_ok(r['name']):
            return None
        if f[1]:
            last = 0
            for e in f[1].split(','):
                m = re.fullmatch(r'([0-9]+):([0-9]+):([A-Za-z]*):(.*)', e, re.S)
                if not m:
                    return None
                iid, price = _num(m.group(1), 1, _MAX_ID), _num(m.group(2), 0, 2147483647)
                flags, rep = m.group(3), m.group(4)
                if iid is None or price is None or flags not in _FLAGS or iid <= last:
                    return None
                if rep:
                    rm = re.fullmatch(r'([0-9])@(.+)', rep, re.S)
                    if not rm or _num(rm.group(1), 1, 8) is None or _clean(rm.group(2), ',;:@') != rm.group(2):
                        return None
                last = iid
                if len(r['items']) >= COLLECT_LIMITS['vItems']:
                    return None
                r['items'][iid] = {'price': price, 'flags': flags, 'rep': rep}
    else:
        r.update({'class': f[0], 'pos': f[1], 'inst': _num(f[2], 0, 99999), 'items': {}, 'name': f[4]})
        if r['class'] not in _CLASSES or not _pos_ok(r['pos']) or r['inst'] is None or not _text_ok(r['name']):
            return None
        if f[3]:
            last = 0
            for e in f[3].split(','):
                m = re.fullmatch(r'([0-9]+):([0-9]+)', e)
                if not m:
                    return None
                iid, c = _num(m.group(1), 1, _MAX_ID), _num(m.group(2), 1, COLLECT_LIMITS['wCount'])
                if iid is None or c is None or iid <= last:
                    return None
                last = iid
                if len(r['items']) >= COLLECT_LIMITS['wItems']:
                    return None
                r['items'][iid] = c
    for i, name in enumerate(fields):
        if r['own'] >> i & 1 and _empty(r[name]):
            return None
    return r


def format_collect_record(kind, r):
    """A record dict (positions as strings) as the addon writes it."""
    own = r.get('own', 0)
    if kind == 'q':
        parts = [r['day'], own, r['giver'], r['gpos'], r['ender'], r['epos'], ','.join(map(str, r['rewards'])),
                 ','.join(map(str, r['choices'])), r['qlevel'], r['minlvl'], r['fac'], r['pre'], r['gname'], r.get('ename', ''),
                 r.get('obj', ''), r['title']]
    elif kind == 's':
        items = ','.join(f"{i}:{x['price']}:{x['flags']}:{x['rep']}" for i, x in sorted(r['items'].items()))
        parts = [r['day'], own, r['pos'], items, r['name']]
    else:
        items = ','.join(f'{i}:{c}' for i, c in sorted(r['items'].items()))
        parts = [r['day'], own, r['class'], r['pos'], r['inst'], items, r['name']]
    return ';'.join(str(p) for p in parts)


def _parse_canonical(kind, text):
    r = _parse_raw(kind, text)
    if r is None or format_collect_record(kind, r) != text:
        return None
    return r


def _pos_tuple(v):
    """A position "map:x:y" or "map" as (map, x, y) or (map, None, None); None when empty."""
    if not v:
        return None
    p = [int(x) for x in v.split(':')]
    return (p[0], p[1], p[2]) if len(p) == 3 else (p[0], None, None)


def _public(r):
    out = dict(r)
    for k in ('gpos', 'epos', 'pos'):
        if k in out:
            out[k] = _pos_tuple(out[k])
    return out


def parse_collect_record(kind, text):
    """One collector record as a dict (positions as tuples, own the mask), or None when it is not a
    valid record in its one canonical form (the addon's check)."""
    r = _parse_canonical(kind, text)
    return _public(r) if r is not None else None


def mark_collect_record(kind, text, how):
    """The record with its own mask set as the addon's CollectMark does: every field that holds
    something ('own') or none ('heard'); None when it is not valid."""
    r = _parse_canonical(kind, text)
    if r is None:
        return None
    r['own'] = sum(1 << i for i, f in enumerate(COLLECT_FIELDS[kind]) if not _empty(r[f])) if how == 'own' else 0
    return format_collect_record(kind, r)


# The join of Collector.lua: per field an own value beats a heard one; two own or two heard values
# join (ids and texts: the smaller one there; lists: the union, capped at the smallest ids; levels
# and instance: the larger; minimum level and pre-quest: the smallest above 0; prices: the lower, 0 meaning
# unknown).
def _join_price(a, b):
    """0 is "price unknown": a real price wins over it, else the lower one (as the addon's joinPrice)."""
    if a == 0:
        return b
    if b == 0:
        return a
    return min(a, b)


def _pick_text(a, b):
    if a == '':
        return b
    return a if b == '' or a.encode('utf-8') <= b.encode('utf-8') else b


def _pick_id(a, b):
    if a == 0:
        return b
    if b == 0:
        return a
    return min(a, b)


def _union(a, b, limit):
    return sorted(set(a) | set(b))[:limit]


def _flags(a, b):
    return ('L' if 'L' in a + b else '') + ('x' if 'x' in a + b else '')


def _vendor_items(a, b):
    out = {i: dict(x) for i, x in a.items()}
    for i, x in b.items():
        if i in out:
            y = out[i]
            out[i] = {'price': _join_price(y['price'], x['price']), 'flags': _flags(y['flags'], x['flags']), 'rep': _pick_text(y['rep'], x['rep'])}
        else:
            out[i] = dict(x)
    return {i: out[i] for i in sorted(out)[:COLLECT_LIMITS['vItems']]}


def _world_items(a, b):
    out = dict(a)
    for i, c in b.items():
        out[i] = max(out.get(i, 0), c)
    return {i: out[i] for i in sorted(out)[:COLLECT_LIMITS['wItems']]}


def _list(a, b):
    return _union(a, b, COLLECT_LIMITS['rewards'])


_JOIN = {
    'q': {'giver': _pick_id, 'gpos': _pick_text, 'ender': _pick_id, 'epos': _pick_text, 'rewards': _list, 'choices': _list,
          'qlevel': max, 'minlvl': _pick_id, 'fac': lambda a, b: ('A' if 'A' in a + b else '') + ('H' if 'H' in a + b else ''),
          'pre': _pick_id, 'gname': _pick_text, 'ename': _pick_text, 'obj': _pick_text, 'title': _pick_text},
    's': {'pos': _pick_text, 'items': _vendor_items, 'name': _pick_text},
    'w': {'class': lambda a, b: a if _CLASS_RANK[a] >= _CLASS_RANK[b] else b, 'pos': _pick_text, 'inst': max,
          'items': _world_items, 'name': _pick_text},
}


def _merge_raw(kind, a, b):
    out = {'day': max(a['day'], b['day']), 'own': 0}
    for i, f in enumerate(COLLECT_FIELDS[kind]):
        oa, ob = a['own'] >> i & 1, b['own'] >> i & 1
        v = _JOIN[kind][f](a[f], b[f]) if oa == ob else (a[f] if oa else b[f])
        out[f] = v
        if (oa or ob) and not _empty(v):
            out['own'] |= 1 << i
    return out


def merge_collect(kind, x, y):
    """Two record strings as one, as the addon merges them; None when either is not valid."""
    a, b = _parse_canonical(kind, x), _parse_canonical(kind, y)
    if a is None or b is None:
        return None
    return format_collect_record(kind, _merge_raw(kind, a, b))


def observed_item_filter(wago_dir):
    """A test for item ids by the client's own tables in wago_dir (ItemSparse, Item; downloaded from
    wago.tools): the id is in ItemSparse, and it can be worn (an inventory type) or is a recipe
    (class 9), as the addon keeps them. None when the folder has no ItemSparse."""
    import csv
    import att_data
    path = att_data.wago_csv(wago_dir, 'ItemSparse') if wago_dir else None
    if not path:
        return None
    kinds = {}
    with open(path, encoding='utf-8', newline='') as fh:
        for row in csv.DictReader(fh):
            if (row.get('ID') or '').isdigit():
                kinds[int(row['ID'])] = int(row.get('InventoryType') or 0)
    classes = {}
    item = att_data.wago_csv(wago_dir, 'Item')
    if item:
        with open(item, encoding='utf-8', newline='') as fh:
            for row in csv.DictReader(fh):
                if (row.get('ID') or '').isdigit():
                    classes[int(row['ID'])] = int(row.get('ClassID') or 0)

    def ok(iid):
        return iid in kinds and (kinds[iid] != 0 or classes.get(iid) == 9)
    return ok


def _source_of(db, index):
    """Which account a SavedVariables file is: the addon's random client id (drops.me); a copy of a
    file is the same account."""
    me = (db.get('drops') or {}).get('me') if isinstance(db.get('drops'), dict) else None
    return me if isinstance(me, str) and me else f'#file{index}'


def _agreed(kind, field, per_source):
    """The heard values of a field that two accounts or more hold alike, joined; lists and item
    tables entry by entry."""
    join = _JOIN[kind][field]
    if field in ('rewards', 'choices'):
        count = {}
        for vals in per_source.values():
            for i in set().union(*vals):
                count[i] = count.get(i, 0) + 1
        return sorted(i for i, n in count.items() if n >= 2)[:COLLECT_LIMITS['rewards']]
    if field == 'items':
        seen = {}
        for vals in per_source.values():
            entries = set()
            for v in vals:
                for i, x in v.items():
                    entries.add((i, tuple(sorted(x.items())) if isinstance(x, dict) else None))
            for e in entries:
                seen[e] = seen.get(e, 0) + 1
        out = {}
        for (i, x), n in seen.items():
            if n < 2:
                continue
            if x is None:   # world items: the id agrees, the largest count of the accounts that saw it
                out[i] = max(c for vals in per_source.values() for v in vals for j, c in v.items() if j == i)
            else:
                out[i] = dict(x) if i not in out else _vendor_items({i: out[i]}, {i: dict(x)})[i]
        cap = COLLECT_LIMITS['vItems'] if kind == 's' else COLLECT_LIMITS['wItems']
        return {i: out[i] for i in sorted(out)[:cap]}
    count = {}
    for vals in per_source.values():
        for v in set(vals):
            count[v] = count.get(v, 0) + 1
    good = sorted(v for v, n in count.items() if n >= 2)
    out = None
    for v in good:
        out = v if out is None else join(out, v)
    return out


_EMPTY = {'rewards': [], 'choices': [], 'items': {}, 'giver': 0, 'ender': 0, 'qlevel': 0, 'minlvl': 0, 'pre': 0, 'inst': 0}
_EMPTY = {f: _EMPTY.get(f, '') for fields in COLLECT_FIELDS.values() for f in fields}


def collect_observed(dbs, item_ok=None):
    """The collector records of the SavedVariables for the builds: {'q': {questID: record},
    's': {npcID: record}, 'w': {npcID: record}}, each field taken as follows (in any file order the
    same):

    - what an account saw itself (its own values) counts; the own values of several files join;
    - a heard value (from the guild exchange, which any member can fill with anything) counts only
      where no file has an own value and two accounts or more hold it alike (list entries one by one);
      the files of one account (the same drops.me) are one source;
    - item ids item_ok rejects (not in the client's tables, nor wearable nor a recipe) are left out.

    Broken records are left out; a record with nothing left is too. Version 1 tables (no own mask)
    count as heard, as in the addon."""
    per = {'q': {}, 's': {}, 'w': {}}
    for index, db in enumerate(dbs):
        c = db.get('collect') if isinstance(db, dict) else None
        if not isinstance(c, dict):
            continue
        src = _source_of(db, index)
        for kind in per:
            t = c.get(kind)
            if isinstance(t, list):
                t = {i + 1: v for i, v in enumerate(t)}
            for k, v in (t or {}).items():
                if not isinstance(k, int) or isinstance(k, bool) or not 1 <= k <= _MAX_ID or not isinstance(v, str):
                    continue
                if c.get('ver') == 1:
                    v = re.sub(r'^([0-9]+;)', r'\g<1>0;', v, count=1)
                if kind == 'q' and c.get('ver') in (1, 2):
                    v = quest_v2_to_v3(v)
                r = _parse_canonical(kind, v)
                if r is not None:
                    per[kind].setdefault(k, []).append((src, r))
    out = {'q': {}, 's': {}, 'w': {}}
    for kind, recs in per.items():
        fields = COLLECT_FIELDS[kind]
        for rid, lst in recs.items():
            res = {'day': max(r['day'] for _, r in lst)}
            for i, f in enumerate(fields):
                own = [r[f] for _, r in lst if r['own'] >> i & 1]
                if own:
                    v = own[0]
                    for x in own[1:]:
                        v = _JOIN[kind][f](v, x)
                else:
                    heard = {}
                    for src, r in lst:
                        if not _empty(r[f]):
                            heard.setdefault(src, []).append(r[f])
                    v = _agreed(kind, f, heard) if len(heard) >= 2 else None
                    if v is None:
                        v = _EMPTY[f]
                res[f] = v
            if item_ok is not None:
                for f in ('rewards', 'choices'):
                    if f in res:
                        res[f] = [i for i in res[f] if item_ok(i)]
                if 'items' in res:
                    res['items'] = {i: x for i, x in res['items'].items() if item_ok(i)}
            if all(_empty(res[f]) for f in fields):
                continue
            out[kind][rid] = _public(res)
    return out


# ---------------------------------------------------------------- the guild's drop records
HEX8 = re.compile(r'^[0-9a-f]{8}$')
DROP_MAX_ITEMS, DROP_MAX_COUNT, DROP_MAX_NAME = 30, 200, 48


def drop_day(text):
    """Days since 2026-01-01 of "YYYY-MM-DD", or None."""
    m = re.match(r'^(\d{4})-(\d{2})-(\d{2})$', str(text or ''))
    if not m:
        return None
    try:
        d = datetime.date(int(m.group(1)), int(m.group(2)), int(m.group(3)))
    except ValueError:
        return None
    day = (d - DAY0).days
    return day if day >= 0 else None


def drop_date(day):
    return (DAY0 + datetime.timedelta(days=day)).isoformat()


def _today():
    return (datetime.datetime.now(datetime.timezone.utc).date() - DAY0).days


def _int(v, lo, hi):
    if isinstance(v, bool):
        return None
    if isinstance(v, float) and v.is_integer():
        v = int(v)
    if isinstance(v, str) and v.isdigit():
        v = int(v)
    return v if isinstance(v, int) and lo <= v <= hi else None


def _pairs(v):
    """Key and value of a converted Lua table: a dict as it is, a list from key 1 on."""
    if isinstance(v, dict):
        return list(v.items())
    if isinstance(v, list):
        return list(enumerate(v, 1))
    return []


def clean_drop_name(v):
    """A boss or instance name as the addon keeps it: no control characters or bars, 48 at most."""
    if not isinstance(v, str):
        return None
    v = re.sub(r'[\x00-\x1f\x7f|]', '', v).strip()[:DROP_MAX_NAME].strip()
    return v or None


def check_record(r, today=None):
    """A kill record {npc, inst, diff, day, o, src, [enc], it} as the archive keeps it, or None.
    G records have an NPC, E records (the addon's fallback ids) have none."""
    if not isinstance(r, dict):
        return None
    today = _today() if today is None else today
    npc, inst = _int(r.get('npc'), 0, 9999999), _int(r.get('inst'), 1, 99999)
    # never a day after today (UTC): a wrong clock must not move obsThrough into the future
    diff, day = _int(r.get('diff'), 0, 255), _int(r.get('day'), 0, today)
    o, src, enc = r.get('o'), r.get('src'), r.get('enc')
    if None in (npc, inst, diff, day) or not isinstance(o, str) or not HEX8.match(o) or src not in ('G', 'E'):
        return None
    if (src == 'G' and npc < 1) or (src == 'E' and npc != 0):
        return None
    if enc in (None, 0):
        enc = None
    elif _int(enc, 1, 99999999) is None:
        return None
    items = {}
    for k, n in _pairs(r.get('it')):
        k, n = _int(k, 1, 9999999), _int(n, 1, DROP_MAX_COUNT)
        if k is None or n is None:
            return None
        items[k] = n
    if not isinstance(r.get('it'), (dict, list)) or len(items) > DROP_MAX_ITEMS:
        return None
    out = {'npc': npc, 'inst': inst, 'diff': diff, 'day': day, 'o': o, 'src': src, 'it': items}
    if enc is not None:
        out['enc'] = _int(enc, 1, 99999999)
    return out


def merge_record(store, h, r):
    """Merges record r under id h as the addon does: the same id is one kill; each item at its
    larger count, the smaller origin, the earlier day (a corpse looted on both sides of midnight is
    one kill), enc and the NPC filled in when missing. 'new', 'merged' or 'same'."""
    cur = store.get(h)
    if cur is None:
        store[h] = dict(r, it=dict(r['it']))
        return 'new'
    changed = False
    for i, n in r['it'].items():
        had = cur['it'].get(i)
        if (had or 0) < n and (had is not None or len(cur['it']) < DROP_MAX_ITEMS):
            cur['it'][i] = n
            changed = True
    if r['o'] < cur['o']:
        cur['o'], changed = r['o'], True
    if r['day'] < cur['day']:
        cur['day'], changed = r['day'], True
    if cur.get('enc') is None and r.get('enc') is not None:
        cur['enc'], changed = r['enc'], True
    if cur['npc'] == 0 and r['npc'] > 0 and cur['src'] == r['src']:
        cur['npc'], changed = r['npc'], True
    return 'merged' if changed else 'same'


def _part():
    return {'k': {}, 'npc': {}, 'inst': {}, 'enc': {}, 'bad': 0}


def obs_from_text(text):
    """The DZ/DN/DK lines of the addon's text "Drops für die Website"."""
    part = _part()
    for raw in str(text).splitlines():
        f = raw.strip().split()
        if not f or f[0] not in ('DZ', 'DN', 'DK'):
            continue
        if f[0] == 'DZ':
            inst, name = (_int(f[1], 1, 99999) if len(f) > 1 else None), clean_drop_name(' '.join(f[3:]))
            if inst and len(f) > 3 and f[2] in ('party', 'raid') and name:
                part['inst'][inst] = [f[2], name]
            else:
                part['bad'] += 1
        elif f[0] == 'DN':
            npc = _int(f[1], 0, 9999999) if len(f) > 1 else None
            enc = _int(f[2], 0, 99999999) if len(f) > 2 else None
            name = clean_drop_name(' '.join(f[3:]))
            if npc is None or enc is None or not name:
                part['bad'] += 1
            elif npc > 0:
                part['npc'][npc] = name
            elif enc > 0:
                part['enc'][enc] = name
        else:
            r, items = None, {}
            if len(f) == 9 and HEX8.match(f[1]):
                ok = True
                if f[8] != '-':
                    for p in f[8].split(','):
                        m = re.match(r'^(\d+):(\d+)$', p)
                        if not m:
                            ok = False
                            break
                        i = int(m.group(1))
                        items[i] = max(items.get(i, 0), int(m.group(2)))
                if ok:
                    r = check_record({'npc': f[2], 'inst': f[3], 'diff': f[4], 'day': drop_day(f[5]), 'o': f[6], 'src': f[7], 'it': items})
            if r is None:
                part['bad'] += 1
            else:
                merge_record(part['k'], f[1], r)
    return part


def _names(part, npc, inst, enc):
    for k, v in _pairs(npc):
        k, v = _int(k, 1, 9999999), clean_drop_name(v)
        if k and v:
            part['npc'][k] = v
    for k, v in _pairs(inst):
        k = _int(k, 1, 99999)
        if k and isinstance(v, list) and len(v) == 2 and v[0] in ('party', 'raid') and clean_drop_name(v[1]):
            part['inst'][k] = [v[0], clean_drop_name(v[1])]
    for k, v in _pairs(enc):
        k, v = _int(k, 1, 99999999), clean_drop_name(v)
        if k and v:
            part['enc'][k] = v


def obs_from_sv(db):
    """The OWN drop records of a SavedVariables table (AmisiaDB.drops; D-153): only records whose loot window
    this client opened (mine), with only the items that window showed (oi; an own record of an older build
    without oi keeps its items). Records heard from other clients stay in the game: they cannot be checked, and
    one member with a changed client could otherwise put invented kills into the archive and the
    BiS data. Names only for the NPCs, instances and encounters of the records taken."""
    part = _part()
    d = db.get('drops') if isinstance(db, dict) else None
    if not isinstance(d, dict):
        return part
    used = {'npc': set(), 'inst': set(), 'enc': set()}
    for h, r in _pairs(d.get('k')):
        if not (isinstance(r, dict) and r.get('mine') is True):
            continue
        if isinstance(r.get('oi'), (dict, list)):
            r = dict(r, it=r['oi'])
        rec = check_record(r) if isinstance(h, str) and HEX8.match(h) else None
        if rec is None:
            part['bad'] += 1
        else:
            merge_record(part['k'], h, rec)
            used['npc'].add(rec.get('npc'))
            used['inst'].add(rec.get('inst'))
            used['enc'].add(rec.get('enc'))
    names = _part()
    _names(names, d.get('npc'), d.get('inst'), d.get('enc'))
    for kind in ('npc', 'inst', 'enc'):
        part[kind].update({k: v for k, v in names[kind].items() if k in used[kind]})
    return part


def empty_archive():
    return {'v': 1, 'k': {}, 'npc': {}, 'inst': {}, 'enc': {}}


def merge_obs(arch, part):
    """Merges a part into the archive; names only where none is known. {'new': n, 'merged': n}."""
    stats = {'new': 0, 'merged': 0}
    for h in sorted(part['k']):
        res = merge_record(arch['k'], h, part['k'][h])
        if res in stats:
            stats[res] += 1
    for key in ('npc', 'inst', 'enc'):
        for k, v in part[key].items():
            arch[key].setdefault(k, v)
    return stats


def load_archive(path):
    """tools/drop_obs.json, or an empty archive when there is none yet."""
    arch = empty_archive()
    if not os.path.exists(path):
        return arch
    with open(path, encoding='utf-8') as fh:
        raw = json.load(fh)
    for h, r in (raw.get('k') or {}).items():
        rec = check_record(r, today=10 ** 6) if HEX8.match(str(h)) else None
        if rec is not None:
            arch['k'][h] = rec
    part = _part()
    _names(part, raw.get('npc'), raw.get('inst'), raw.get('enc'))
    for key in ('npc', 'inst', 'enc'):
        arch[key] = part[key]
    return arch


def save_archive(path, arch):
    def keyed(d):
        return {str(k): v for k, v in d.items()}
    out = {'v': 1, 'k': {h: dict(r, it=keyed(r['it'])) for h, r in arch['k'].items()},
           'npc': keyed(arch['npc']), 'inst': keyed(arch['inst']), 'enc': keyed(arch['enc'])}
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(out, fh, indent=1, sort_keys=True, ensure_ascii=False)
        fh.write('\n')


def gather_drops(arch, sv_dbs, drop_files, log=print):
    """Merges the drop records of SavedVariables tables and addon texts into the archive."""
    total = {'new': 0, 'merged': 0}
    # the client's own records first, then its texts: the first name of a boss or an instance stays
    parts = [obs_from_sv(db) for db in sv_dbs]
    for p in drop_files:
        with open(p, encoding='utf-8') as fh:
            parts.append(obs_from_text(fh.read()))
    bad = 0
    for part in parts:
        bad += part['bad']
        s = merge_obs(arch, part)
        total['new'] += s['new']
        total['merged'] += s['merged']
    log(f'drop records: {len(arch["k"])} in the archive, {total["new"]} new, {total["merged"]} merged'
        + (f', {bad} broken skipped' if bad else ''))
    return total


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--sv', nargs='*', default=None,
                    help=f'Amisia SavedVariables files (default: {DEFAULT_SV} when it is there)')
    ap.add_argument('--drops', action='append', default=[], help='a text "Drops für die Website" of the addon (repeatable)')
    ap.add_argument('--archive', default=DROP_ARCHIVE, help='the archive of drop records (default tools/drop_obs.json)')
    args = ap.parse_args(argv)
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8', errors='replace')
    arch = load_archive(args.archive)
    before = json.dumps(arch, sort_keys=True, default=str)
    dbs = []
    for p in ([DEFAULT_SV] if args.sv is None and os.path.exists(DEFAULT_SV) else (args.sv or [])):
        try:
            dbs.append(load_sv(p))
        except (SystemExit, Exception) as exc:  # noqa: BLE001 - a broken file must not stop the data build
            print(f'  {p}: not read ({exc})')
    if not dbs and not args.drops:
        print('  no SavedVariables: the archive as it is')
    gather_drops(arch, dbs, args.drops, log=lambda line: print('  ' + line))
    if json.dumps(arch, sort_keys=True, default=str) != before or not os.path.exists(args.archive):
        save_archive(args.archive, arch)
        print(f'drop archive: {len(arch["k"])} kills -> {os.path.relpath(args.archive, ROOT)} (updated)')
    else:
        print(f'drop archive: {len(arch["k"])} kills (unchanged)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
