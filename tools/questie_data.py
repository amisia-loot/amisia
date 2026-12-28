"""QuestieDB's WoW Forever data, read into one neutral form for tools/build_gear.py (D-157).

Source: the folder data/Forever of https://github.com/Questie/questiedb (branch master). Its LICENSE.md:
contributions since 2026-10-21 are GPL-3.0; older content imported from Questie has no clear licence ("when in
doubt all rights reserved"). Amisia is GPL-3.0 since 2026-11-20 (D-157) and names the source in
Amisia/LICENSES/THIRD-PARTY.md.

refresh() (`python3 tools/build.py questie`) downloads through the GitHub API, one request after the other,
only data/Forever/*.lua and the repository's LICENSE.md and PROVENANCE.md into ~/addons/_cache/questiedb (or
$AMISIA_QUESTIE_CACHE), outside the repo. `build.py data` never downloads: load() reads the cache, and a missing
cache means no QuestieDB sources (a printed note).

The files are Lua: each sets one table of the global QuestieDB (or returns it) as a string "return {...}" or as
a table, keyed by id, with numbered fields whose meaning the file's own key list gives. load() runs them in a
sandbox (lupa without its python bridge, an empty environment, no string methods, an instruction budget, a
precompiled chunk refused) and keeps for every item: the NPCs that drop it, the objects that hold it, the
vendors that sell it, the quests that give it; and the names, zones and levels of those NPCs, objects and quests.
"""
import json
import os
import re
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
QUESTIE_CACHE = os.path.expanduser(os.environ.get('AMISIA_QUESTIE_CACHE') or '~/addons/_cache/questiedb')
QUESTIE_REPO = 'Questie/questiedb'
QUESTIE_PATH = 'data/Forever'
QUESTIE_LICENSE = 'GPL-3.0 (contributions since 2026-10-21; older imported content of unclear licence)'
QUESTIE_SOURCE = f'QuestieDB Forever data (github.com/{QUESTIE_REPO}, {QUESTIE_LICENSE}; see LICENSES/THIRD-PARTY.md)'
USER_AGENT = 'Amisia-build-tool/1.0 (tools/questie_data.py; +https://github.com/amisia-loot/amisia)'
KEEP_FILES = ('LICENSE.md', 'PROVENANCE.md')
PAUSE = 1.0   # seconds between two requests


def log(*a):
    print(*a, file=sys.stderr)


def kept(path):
    """Whether refresh() downloads a file of the repository."""
    if path in KEEP_FILES:
        return True
    return path.startswith(QUESTIE_PATH + '/') and path.endswith('.lua') and path.count('/') == 2


def _token():
    import att_data
    return att_data._token()


def refresh(dest=QUESTIE_CACHE, ref='master'):
    """Downloads the files kept() names through the GitHub API into dest, one request at a time; files of an
    older download that the repository no longer has are removed. Returns the commit."""
    return refresh_counts(dest, ref)[0]


def refresh_counts(dest=QUESTIE_CACHE, ref='master'):
    """refresh() as (commit, downloaded, unchanged), with the rules of att_data.refresh_counts(): an unchanged file is
    not asked for again, nothing is written before all have come, COMMIT moves only with a change."""
    import att_data
    token = _token()

    def get(url, raw=False):
        headers = {'User-Agent': USER_AGENT}
        if token:
            headers['Authorization'] = 'Bearer ' + token
        if raw:
            headers['Accept'] = 'application/vnd.github.raw'
        time.sleep(PAUSE)
        with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=120) as r:
            return r.read()

    api = f'https://api.github.com/repos/{QUESTIE_REPO}'
    commit = json.loads(get(f'{api}/commits/{ref}'))['sha']
    tree = json.loads(get(f'{api}/' + f'git/commits/{commit}'))['tree']['sha']
    listing = json.loads(get(f'{api}/' + f'git/trees/{tree}?recursive=1'))
    if listing.get('truncated'):
        raise SystemExit('the repository listing is truncated')
    wanted = {t['path']: t['sha'] for t in listing['tree'] if t['type'] == 'blob' and kept(t['path'])}
    if not any(p.startswith(QUESTIE_PATH) for p in wanted):
        raise SystemExit(f'{QUESTIE_REPO}@{commit[:10]} has no {QUESTIE_PATH}/*.lua')
    new = {path: get(f'{api}/' + f'git/blobs/{blob}', raw=True) for path, blob in sorted(wanted.items())
           if att_data.blob_sha(os.path.join(dest, path)) != blob}
    for path, data in new.items():
        out = os.path.join(dest, path)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        with open(out, 'wb') as fh:
            fh.write(data)
    removed = 0
    for d, _dirs, files in os.walk(dest):
        for f in files:
            rel = os.path.relpath(os.path.join(d, f), dest).replace(os.sep, '/')
            if rel != 'COMMIT' and rel not in wanted:
                os.remove(os.path.join(d, f))
                removed += 1
    if new or removed or not commit_of(dest):
        with open(os.path.join(dest, 'COMMIT'), 'w', encoding='utf-8') as fh:
            fh.write(commit + '\n')
    commit = commit_of(dest)
    log(f'QuestieDB {commit[:10]}: {len(wanted)} files -> {dest}' + (f' ({removed} old files removed)' if removed else ''))
    return commit, len(new), len(wanted) - len(new)


def commit_of(base):
    p = os.path.join(base, 'COMMIT')
    if os.path.exists(p):
        with open(p, encoding='utf-8') as fh:
            return fh.read().strip() or None
    return None


# ---------------------------------------------------------------- reading
# A data file is Lua from another repository: it runs in a sandbox as the SavedVariables do
# (tools/build_scan.py SV_SANDBOX): lupa without its python bridge, an empty environment of its own that
# offers only QuestieLoader:ImportModule (it hands out the one table the file fills), the dangerous globals
# gone, string methods out of reach, an instruction budget, and a precompiled chunk (it starts with ESC:
# Lua 5.1 bytecode can break out of a sandbox) refused, the file and every data string it holds.
SANDBOX = r'''
local loadstring, setfenv, pcall, tostring, error, type, pairs = loadstring, setfenv, pcall, tostring, error, type, pairs
local byte = string.byte
local sethook = debug.sethook
local strmeta = getmetatable("")
for _, k in ipairs({ "os", "io", "require", "package", "debug", "dofile", "loadfile", "load", "loadstring",
                     "setfenv", "getfenv", "python", "collectgarbage", "module", "newproxy", "string" }) do
    _G[k] = nil
end
local function chunk(src, name)
    if byte(src, 1) == 27 then return nil, "binary chunk refused" end
    local f, err = loadstring(src, "@" .. name)
    if not f then return nil, tostring(err) end
    return f
end
return function(src, name, budget)
    local f, err = chunk(src, name)
    if not f then return nil, err end
    local DB = {}
    local loader = {}
    function loader.ImportModule(_, _) return DB end
    setfenv(f, { QuestieLoader = loader })
    local index = strmeta.__index
    strmeta.__index = nil
    sethook(function() error("the file runs too long", 0) end, "", budget)
    local ok, e = pcall(function()
        f()
        -- the data tables stand as a string "return {...}" (or as the table itself)
        for k, v in pairs(DB) do
            if type(v) == "string" then
                local g, gerr = chunk(v, name .. ":" .. k)
                if not g then error(gerr, 0) end
                setfenv(g, {})
                DB[k] = g()
            end
        end
    end)
    sethook()
    strmeta.__index = index
    if not ok then return nil, tostring(e) end
    return DB
end
'''
BUDGET = 400000000   # Lua instructions; the four files of 2026-11 need a small part of it
MAX_BYTES = 32 * 1024 * 1024   # a real file is about 2 MB; a bigger one is refused before it runs
FILES = {'item': 'foreverItemDB.lua', 'npc': 'foreverNpcDB.lua', 'object': 'foreverObjectDB.lua',
         'quest': 'foreverQuestDB.lua'}
GEAR_CLASSES = (2, 4)   # the item classes kept: weapons and armour
ALLIANCE_RACES = 1 | 4 | 8 | 64     # human, dwarf, night elf, gnome
HORDE_RACES = 2 | 16 | 32 | 128     # orc, undead, tauren, troll


def run(text, name, budget=BUDGET):
    """Runs one data file in the sandbox. Returns (the QuestieDB table it filled, None) or (None, the error)."""
    if text.startswith('\x1b'):
        return None, 'binary chunk refused'
    if len(text) > MAX_BYTES:
        return None, f'the file is larger than {MAX_BYTES // (1024 * 1024)} MB'
    from lupa.lua51 import LuaRuntime
    lua = LuaRuntime(register_eval=False, register_builtins=False, unpack_returned_tuples=True)
    res = lua.execute(SANDBOX)(text, name, budget)
    return res if isinstance(res, tuple) else (res, None)


def _rows(db, kind):
    """(the field index of each key name, the data table) of one kind ("item", "npc", ...)."""
    keys, data = db[kind + 'Keys'], db[kind + 'Data']
    if keys is None or data is None:
        raise ValueError(f'no QuestieDB.{kind}Keys / {kind}Data')
    return {str(k): int(v) for k, v in keys.items()}, data


def _ids(v):
    """A Lua list of ids as sorted Python ints (anything else: [])."""
    if v is None or not hasattr(v, 'values'):
        return []
    return sorted({int(x) for x in v.values() if isinstance(x, (int, float)) and not isinstance(x, bool) and x > 0})


def _int(v):
    return int(v) if isinstance(v, (int, float)) and not isinstance(v, bool) else 0


def _str(v):
    return v if isinstance(v, str) else None


def _faction(text):
    """friendlyToFaction ("A", "H", "AH" or nil) as the faction a vendor serves: A, H or None (both, or none)."""
    text = text or ''
    if text in ('A', 'H'):
        return text
    return None


def race_faction(mask):
    """A quest's requiredRaces as its faction: A or H when it names only one side's races, else None."""
    mask = _int(mask)
    a, h = mask & ALLIANCE_RACES, mask & HORDE_RACES
    if a and not h:
        return 'A'
    if h and not a:
        return 'H'
    return None


def empty_db():
    return {'commit': None, 'items': {}, 'npcs': {}, 'objects': {}, 'quests': {}, 'npc_names': {}}


def load(base=QUESTIE_CACHE):
    """QuestieDB's Forever data in a neutral form, or None when the cache has no data (a note is printed):

    {'commit': sha or None,
     'items':   {item id: {'name', 'npcs': [npc ids that drop it], 'objects': [object ids that hold it],
                           'vendors': [npc ids that sell it], 'quests': [quest ids that give it]}}  (weapons and
                armour with at least one source only),
     'npcs':    {npc id: {'name', 'min', 'max' (levels), 'rank' (0 normal, 1 elite, 2 rare elite, 3 boss, 4 rare),
                          'zone' (AreaTable id of its main zone, 0 unknown), 'title', 'friendly' (A, H or None)}},
     'objects': {object id: {'name', 'zone'}},
     'quests':  {quest id: {'name', 'level', 'min', 'faction' (A, H or None), 'classes', 'zone' (AreaTable id
                            when > 0)}}}

    Only the NPCs, objects and quests an item names are kept. A file that fails to run stops with its error."""
    folder = os.path.join(base, *QUESTIE_PATH.split('/'))
    paths = {k: os.path.join(folder, f) for k, f in FILES.items()}
    if not os.path.exists(paths['item']):
        log(f'QuestieDB: no download in {base} (python3 tools/build.py questie); no QuestieDB sources')
        return None
    dbs = {}
    for kind, path in paths.items():
        if not os.path.exists(path):
            dbs[kind] = None
            continue
        with open(path, encoding='utf-8', errors='replace') as fh:
            db, err = run(fh.read(), os.path.basename(path))
        if db is None:
            raise SystemExit(f'{path}: {err}')
        dbs[kind] = db
    out = empty_db()
    out['commit'] = commit_of(base)
    keys, data = _rows(dbs['item'], 'item')
    k = {n: keys.get(n) for n in ('name', 'npcDrops', 'objectDrops', 'vendors', 'questRewards', 'class')}
    for iid, rec in data.items():
        if not isinstance(iid, int) or rec is None or not hasattr(rec, 'keys'):
            continue
        if k['class'] and _int(rec[k['class']]) not in GEAR_CLASSES:
            continue
        it = {'name': _str(rec[k['name']]) if k['name'] else None,
              'npcs': _ids(rec[k['npcDrops']]) if k['npcDrops'] else [],
              'objects': _ids(rec[k['objectDrops']]) if k['objectDrops'] else [],
              'vendors': _ids(rec[k['vendors']]) if k['vendors'] else [],
              'quests': _ids(rec[k['questRewards']]) if k['questRewards'] else []}
        if it['npcs'] or it['objects'] or it['vendors'] or it['quests']:
            out['items'][iid] = it
    want_npcs = {n for it in out['items'].values() for n in it['npcs'] + it['vendors']}
    want_objs = {o for it in out['items'].values() for o in it['objects']}
    want_quests = {q for it in out['items'].values() for q in it['quests']}
    if dbs['npc'] is not None:
        keys, data = _rows(dbs['npc'], 'npc')
        for nid in sorted(want_npcs):
            rec = data[nid]
            if rec is None:
                continue
            g = lambda n: rec[keys[n]] if n in keys else None   # noqa: E731
            out['npcs'][nid] = {'name': _str(g('name')), 'min': _int(g('minLevel')), 'max': _int(g('maxLevel')),
                                'rank': _int(g('rank')), 'zone': _int(g('zoneID')), 'title': _str(g('subName')),
                                'friendly': _faction(_str(g('friendlyToFaction')))}
        # every NPC's name (F-269): a boss or mob no other source names keeps its name, not "NPC 123"
        at = keys.get('name')
        if at is not None:
            for nid, rec in data.items():
                name = _str(rec[at]) if rec is not None else None
                if name and isinstance(nid, (int, float)) and not isinstance(nid, bool):
                    out['npc_names'][int(nid)] = name
    if dbs['object'] is not None:
        keys, data = _rows(dbs['object'], 'object')
        for oid in sorted(want_objs):
            rec = data[oid]
            if rec is None:
                continue
            out['objects'][oid] = {'name': _str(rec[keys['name']]), 'zone': _int(rec[keys['zoneID']]) if 'zoneID' in keys else 0}
    if dbs['quest'] is not None:
        keys, data = _rows(dbs['quest'], 'quest')
        for qid in sorted(want_quests):
            rec = data[qid]
            if rec is None:
                continue
            g = lambda n: rec[keys[n]] if n in keys else None   # noqa: E731
            zone = _int(g('zoneOrSort'))
            out['quests'][qid] = {'name': _str(g('name')), 'level': max(0, _int(g('questLevel'))),
                                  'min': max(0, _int(g('requiredLevel'))), 'faction': race_faction(g('requiredRaces')),
                                  'classes': _int(g('requiredClasses')), 'zone': zone if zone > 0 else 0}
    log(f'QuestieDB {(out["commit"] or "?")[:10]}: {len(out["items"])} weapons and armour with a source, '
        f'{len(out["npcs"])} NPCs, {len(out["objects"])} objects, {len(out["quests"])} quests')
    return out


def quest_levels(base=QUESTIE_CACHE):
    """{quest id: (quest level, required level)} of QuestieDB's quest file (run in the sandbox; 0 unknown, a scaling
    -1 as 0; quests with neither left out), for the quest builds (build_quests.py, build_dungeonquests.py, D-198);
    None without a download (a note is printed)."""
    path = os.path.join(base, *QUESTIE_PATH.split('/'), FILES['quest'])
    if not os.path.exists(path):
        log(f'QuestieDB: no quest file in {base} (python3 tools/build.py questie); no QuestieDB quest levels')
        return None
    with open(path, encoding='utf-8', errors='replace') as fh:
        db, err = run(fh.read(), os.path.basename(path))
    if db is None:
        raise SystemExit(f'{path}: {err}')
    keys, data = _rows(db, 'quest')
    lk, mk = keys.get('questLevel'), keys.get('requiredLevel')
    out = {}
    for qid, rec in data.items():
        if not isinstance(qid, int) or rec is None or not hasattr(rec, 'keys'):
            continue
        lvl = max(0, _int(rec[lk])) if lk else 0
        req = max(0, _int(rec[mk])) if mk else 0
        lvl, req = (lvl if lvl <= 99 else 0), (req if req <= 99 else 0)
        if lvl or req:
            out[qid] = (lvl, req)
    return out


def quest_sides(base=QUESTIE_CACHE):
    """{quest id: 'A' or 'H'} of the quests QuestieDB gives to one faction (F-331): by their requiredRaces
    (race_faction), else by who starts them, when every starter is an NPC friendly to the same one faction. What
    starts at an object or an item, at a neutral NPC or at NPCs of both sides is left out; so is a quest whose giver
    has one of the same name for the other side ("The Treasure of the Shen'dralar" 7462 and 7877, the class quests of
    "Armaments of War"): the other sources often know only one of the two. {} without a download (a note is
    printed)."""
    folder = os.path.join(base, *QUESTIE_PATH.split('/'))
    dbs = {}
    for kind in ('quest', 'npc'):
        path = os.path.join(folder, FILES[kind])
        if not os.path.exists(path):
            log(f'QuestieDB: no {kind} file in {base} (python3 tools/build.py questie); no quest factions from it')
            return {}
        with open(path, encoding='utf-8', errors='replace') as fh:
            db, err = run(fh.read(), os.path.basename(path))
        if db is None:
            raise SystemExit(f'{path}: {err}')
        dbs[kind] = _rows(db, kind)
    (qk, quests), (nk, npcs) = dbs['quest'], dbs['npc']
    races, started, friendly = qk.get('requiredRaces'), qk.get('startedBy'), nk.get('friendlyToFaction')
    out, twins = {}, {}
    for qid, rec in quests.items():
        if not isinstance(qid, int) or rec is None or not hasattr(rec, 'keys'):
            continue
        side = race_faction(rec[races]) if races else None
        start = rec[started] if started and not side else None
        if start is not None and hasattr(start, 'keys') and not _ids(start[2]) and not _ids(start[3]):
            rows = [npcs[n] for n in _ids(start[1])]
            sides = {_faction(_str(r[friendly])) if r is not None and friendly else None for r in rows}
            side = sides.pop() if len(sides) == 1 else None
        if side:
            out[qid] = side
            name = _str(rec[qk['name']]) if 'name' in qk else None
            givers = rec[started] if started else None
            for n in _ids(givers[1]) if name and givers is not None and hasattr(givers, 'keys') else ():
                twins.setdefault((name, n), []).append(qid)
    for ids in twins.values():
        if len({out.get(q) for q in ids} - {None}) > 1:
            for q in ids:
                out.pop(q, None)
    return out


def _spawns(v):
    """A spawns table {[zone] = {{x, y}, ...}} as [(zone, x, y), ...]: the zones with the most spawns first (then by
    id, the Lua table has no order), each zone's spawns in their order; a spawn inside an instance is (zone, -1, -1)."""
    if v is None or not hasattr(v, 'items'):
        return []
    zones = []
    for z, pts in v.items():
        if not isinstance(z, int) or pts is None or not hasattr(pts, 'values'):
            continue
        out = []
        for p in pts.values():
            if p is None or not hasattr(p, 'values'):
                continue
            xy = list(p.values())
            if len(xy) >= 2 and all(isinstance(c, (int, float)) and not isinstance(c, bool) for c in xy[:2]):
                out.append((z, float(xy[0]), float(xy[1])))
        if out:
            zones.append(out)
    zones.sort(key=lambda zs: (-len(zs), zs[0][0]))
    return [p for zs in zones for p in zs]


def places(base=QUESTIE_CACHE, quests=(), npcs=(), objects=()):
    """For the keys' steps (tools/build_dungeons.py, F-266, D-199): the quests, NPCs and objects asked for, and the
    NPCs and objects that start those quests, from QuestieDB's quest, NPC and object files (run in the sandbox); None
    without a download (a note is printed).

    {'commit': sha or None,
     'quests':  {quest id: {'name', 'faction' (A, H or None, race_faction), 'pre' (preQuestSingle: one of them),
                            'preGroup' (all of them), 'npcs', 'objects', 'items' (who or what starts it)}},
     'npcs':    {npc id: {'name', 'spawns': [(AreaTable id, x, y), ...]}},   (0-100; -1, -1 inside an instance)
     'objects': {object id: {'name', 'spawns'}}}

    Ids QuestieDB lacks are left out (the build names them)."""
    folder = os.path.join(base, *QUESTIE_PATH.split('/'))
    paths = {k: os.path.join(folder, FILES[k]) for k in ('quest', 'npc', 'object')}
    if not os.path.exists(paths['quest']):
        log(f'QuestieDB: no quest file in {base} (python3 tools/build.py questie); the keys\' steps without places')
        return None
    dbs = {}
    for kind, path in paths.items():
        if not os.path.exists(path):
            dbs[kind] = None
            continue
        with open(path, encoding='utf-8', errors='replace') as fh:
            db, err = run(fh.read(), os.path.basename(path))
        if db is None:
            raise SystemExit(f'{path}: {err}')
        dbs[kind] = db
    out = {'commit': commit_of(base), 'quests': {}, 'npcs': {}, 'objects': {}}
    want_npcs, want_objs = set(npcs), set(objects)
    keys, data = _rows(dbs['quest'], 'quest')
    for qid in sorted(set(quests)):
        rec = data[qid]
        if rec is None:
            continue
        g = lambda n: rec[keys[n]] if n in keys else None   # noqa: E731
        start = g('startedBy')
        part = lambda i: _ids(start[i]) if start is not None and hasattr(start, 'keys') else []   # noqa: E731
        q = {'name': _str(g('name')), 'faction': race_faction(g('requiredRaces')), 'pre': _ids(g('preQuestSingle')),
             'preGroup': _ids(g('preQuestGroup')), 'npcs': part(1), 'objects': part(2), 'items': part(3)}
        # QuestieDB keeps the starters in the order it lists them; the first one gives the place
        if start is not None and hasattr(start, 'keys') and start[1] is not None and hasattr(start[1], 'values'):
            q['npcs'] = [int(x) for x in start[1].values() if isinstance(x, (int, float)) and x > 0]
        out['quests'][qid] = q
        want_npcs.update(q['npcs'][:1])
        want_objs.update(q['objects'][:1])
    for kind, want in (('npc', want_npcs), ('object', want_objs)):
        if dbs[kind] is None:
            continue
        keys, data = _rows(dbs[kind], kind)
        for oid in sorted(want):
            rec = data[oid]
            if rec is None:
                continue
            out[kind + 's'][oid] = {'name': _str(rec[keys['name']]),
                                    'spawns': _spawns(rec[keys['spawns']]) if 'spawns' in keys else []}
    return out


# Forever drew the maps of Mulgore and Stormwind (and of the Eastern Plaguelands) anew: uiMapID -> (AreaTable id, x scale,
# x offset, y scale, y offset) from percent of the Classic map to percent of Forever's (QuestieDB's figures, from the
# clients' map tables, 1.15.9.69722 -> 1.60.1.69893).
OLD_MAPS = {1412: (215, 0.8348002, 7.0074531, 0.8349418, 13.1538733),
            1423: (139, 0.8997578, -1.6464926, 0.9004359, -3.7790495),
            1453: (1519, 0.7736792, 19.6804496, 0.7738269, 24.4332878)}
SAME_PLACE = 1.5       # percent of the map: this near a spawn a point means it


def npc_spawns(base=QUESTIE_CACHE):
    """{npc id: [(AreaTable id, x, y), ...]} of QuestieDB's NPC file (0-100), {} without a download."""
    path = os.path.join(base, *QUESTIE_PATH.split('/'), FILES['npc'])
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8', errors='replace') as fh:
        db, err = run(fh.read(), os.path.basename(path))
    if db is None:
        raise SystemExit(f'{path}: {err}')
    keys, data = _rows(db, 'npc')
    if 'spawns' not in keys:
        return {}
    return {nid: _spawns(rec[keys['spawns']]) for nid, rec in data.items()
            if isinstance(nid, int) and rec is not None and hasattr(rec, 'keys')}


def fix_old_maps(db, base=QUESTIE_CACHE):
    """AllTheThings (att_data's neutral form) still gives some places on the maps of OLD_MAPS in percent of the Classic
    map (F-391). A point moves only with proof: QuestieDB has no spawn of that NPC near it, but one where the point lies
    once converted. A right place the record has already makes the old one go. A quest's own places follow its givers.
    In place; returns the ids of the NPCs whose points moved."""
    spawns = npc_spawns(base)

    def near(nids, area, x, y):
        return any(a == area and (sx - x) ** 2 + (sy - y) ** 2 < SAME_PLACE ** 2
                   for n in nids for a, sx, sy in spawns.get(n) or ())

    def fixed(points, nids):
        out, moved = [], []
        for p in points:
            m = OLD_MAPS.get(p[0])
            if m:
                x, y = p[1] / 100, p[2] / 100
                nx, ny = x * m[1] + m[2], y * m[3] + m[4]
                if not near(nids, m[0], x, y) and near(nids, m[0], nx, ny):
                    moved.append((p[0], round(nx * 100), round(ny * 100)))
                    continue
            out.append(p)
        for p in moved:
            if not any(o[0] == p[0] and (o[1] - p[1]) ** 2 + (o[2] - p[2]) ** 2 < (SAME_PLACE * 100) ** 2 for o in out):
                out.append(p)
        return out, bool(moved)

    if not spawns:
        return set()
    npcs, quests = set(), 0
    for nid, rec in db['npcs'].items():
        pts, moved = fixed(rec.get('points') or [], [nid])
        if moved:
            rec['points'] = pts
            npcs.add(nid)
    for rec in db['quests'].values():
        pts, moved = fixed(rec.get('points') or [], rec.get('givers') or [])
        if moved:
            rec['points'] = pts
            quests += 1
    if npcs or quests:
        log(f'places on the Classic maps moved to the Forever maps: {len(npcs)} NPCs, {quests} quests (F-391)')
    return npcs


MAX_DROPPERS = 4       # the NPCs named for an item a quest asks for (F-349)
MAX_DROP_OBJECTS = 2   # the objects (chests, plants) named for it


def _lua_list(v):
    """A Lua list as a Python list (anything else: [])."""
    return list(v.values()) if v is not None and hasattr(v, 'values') else []


def quest_goals(base=QUESTIE_CACHE, quests=()):
    """For the quest path of every quest (F-349, D-255): per quest asked for who takes it back and what it asks, and the
    NPCs, objects and items those name, from QuestieDB's quest, NPC, object and item files (run in the sandbox); None
    without a download (a note is printed).

    {'commit': sha or None,
     'quests':  {quest id: {'ender': ('n' | 'o', id) or None,
                            'goals': [('k', npc id) kill or talk, ('i', item id) bring, ('o', object id) use,
                                      ('e', (AreaTable id, x, y)) explore, ('s', item id) carry along]}},
     'npcs':    {npc id: {'name', 'spawns': [(AreaTable id, x, y), ...]}},   (0-100; -1, -1 inside an instance)
     'objects': {object id: {'name', 'spawns'}},
     'items':   {item id: {'name', 'npcs': [npc ids that drop it], 'objects': [object ids that hold it]}}}

    A kill-credit objective names its base creature; an NPC without spawns its waypoints. An item's droppers: those with a spawn in the quest's zone first,
    then the ones with the most spawns, MAX_DROPPERS at most (MAX_DROP_OBJECTS objects). Quests without finisher and
    goals are left out."""
    folder = os.path.join(base, *QUESTIE_PATH.split('/'))
    paths = {k: os.path.join(folder, FILES[k]) for k in ('quest', 'npc', 'object', 'item')}
    if not os.path.exists(paths['quest']):
        log(f'QuestieDB: no quest file in {base} (python3 tools/build.py questie); quests without goals')
        return None
    dbs = {}
    for kind, path in paths.items():
        if not os.path.exists(path):
            dbs[kind] = None
            continue
        with open(path, encoding='utf-8', errors='replace') as fh:
            db, err = run(fh.read(), os.path.basename(path))
        if db is None:
            raise SystemExit(f'{path}: {err}')
        dbs[kind] = db
    out = {'commit': commit_of(base), 'quests': {}, 'npcs': {}, 'objects': {}, 'items': {}}
    nkeys, ndata = _rows(dbs['npc'], 'npc') if dbs['npc'] is not None else ({}, None)
    okeys, odata = _rows(dbs['object'], 'object') if dbs['object'] is not None else ({}, None)
    ikeys, idata = _rows(dbs['item'], 'item') if dbs['item'] is not None else ({}, None)
    spawn_memo = {}

    def spawns(kind, oid):
        key = (kind, oid)
        if key not in spawn_memo:
            keys, data = (nkeys, ndata) if kind == 'n' else (okeys, odata)
            rec = data[oid] if data is not None else None
            sp = _spawns(rec[keys['spawns']]) if rec is not None and 'spawns' in keys else None
            # a mob that only walks its round (Frostmaw) has its path, not a spawn
            if not sp and rec is not None and 'waypoints' in keys:
                sp = _spawns(rec[keys['waypoints']]) or sp
            spawn_memo[key] = sp
        return spawn_memo[key]

    def name(kind, oid):
        keys, data = (nkeys, ndata) if kind == 'n' else (okeys, odata)
        rec = data[oid] if data is not None else None
        return _str(rec[keys['name']]) if rec is not None else None

    want_n, want_o = set(), set()
    keys, data = _rows(dbs['quest'], 'quest')
    for qid in sorted(set(quests)):
        rec = data[qid]
        if rec is None:
            continue
        g = lambda n: rec[keys[n]] if n in keys else None   # noqa: E731
        q = {'ender': None, 'goals': []}
        fin = g('finishedBy')
        if fin is not None and hasattr(fin, 'keys'):
            ends_n = [int(x) for x in _lua_list(fin[1]) if isinstance(x, (int, float)) and x > 0]
            ends_o = [int(x) for x in _lua_list(fin[2]) if isinstance(x, (int, float)) and x > 0]
            if ends_n:
                q['ender'] = ('n', ends_n[0])
            elif ends_o:
                q['ender'] = ('o', ends_o[0])
        zone = _int(g('zoneOrSort'))
        obj = g('objectives')
        if obj is not None and hasattr(obj, 'keys'):
            for e in _lua_list(obj[1]):
                if e is not None and hasattr(e, 'keys') and _int(e[1]) > 0:
                    q['goals'].append(('k', _int(e[1])))
            for e in _lua_list(obj[2]):
                if e is not None and hasattr(e, 'keys') and _int(e[1]) > 0:
                    q['goals'].append(('o', _int(e[1])))
            for e in _lua_list(obj[3]):
                if e is not None and hasattr(e, 'keys') and _int(e[1]) > 0:
                    q['goals'].append(('i', _int(e[1])))
            for e in _lua_list(obj[5]):
                # {{creature, ...}, base creature, text}: the base creature names the goal
                if e is not None and hasattr(e, 'keys') and _int(e[2]) > 0:
                    q['goals'].append(('k', _int(e[2])))
        trig = g('triggerEnd')
        if trig is not None and hasattr(trig, 'keys'):
            for area, x, y in _spawns(trig[2])[:1]:
                q['goals'].append(('e', (area, x, y)))
        for it in _ids(g('requiredSourceItems')):
            if ('i', it) not in q['goals']:
                q['goals'].append(('s', it))
        if q['ender'] is None and not q['goals']:
            continue
        # one goal of each kind and id, in their order
        seen, goals = set(), []
        for gl in q['goals']:
            if gl not in seen:
                seen.add(gl)
                goals.append(gl)
        q['goals'] = goals
        out['quests'][qid] = q
        if q['ender']:
            (want_n if q['ender'][0] == 'n' else want_o).add(q['ender'][1])
        for kind, v in goals:
            if kind == 'k':
                want_n.add(v)
            elif kind == 'o':
                want_o.add(v)
            elif kind in ('i', 's') and idata is not None and v not in out['items']:
                irec = idata[v]
                if irec is None:
                    out['items'][v] = {'name': None, 'npcs': [], 'objects': []}
                    continue
                drops = _ids(irec[ikeys['npcDrops']]) if 'npcDrops' in ikeys else []
                objs = _ids(irec[ikeys['objectDrops']]) if 'objectDrops' in ikeys else []

                def rank(kind_, oid, zone=zone):
                    sp = spawns(kind_, oid) or []
                    return (0 if any(a == zone for a, _x, _y in sp) else 1, -len(sp), oid)
                drops = sorted(drops, key=lambda n: rank('n', n))[:MAX_DROPPERS]
                objs = sorted(objs, key=lambda o: rank('o', o))[:MAX_DROP_OBJECTS]
                out['items'][v] = {'name': _str(irec[ikeys['name']]), 'npcs': drops, 'objects': objs}
                want_n.update(drops)
                want_o.update(objs)
    for kind, want in (('n', want_n), ('o', want_o)):
        for oid in sorted(want):
            nm = name(kind, oid)
            if nm is None:
                continue
            out['npcs' if kind == 'n' else 'objects'][oid] = {'name': nm, 'spawns': spawns(kind, oid) or []}
    return out


ITEM_LINE = re.compile(r"^\[(\d+)\]\s*=\s*\{'((?:[^'\\]|\\.)*)'(.*)\},?\s*$", re.M)


def item_names(base=QUESTIE_CACHE):
    """{item id: (English name, item level)} of the weapons and armour in QuestieDB's item file, read as text line by
    line (nothing runs; the gear sets of tools/wowsims_weights.py name their items, F-239); {} without a download."""
    path = os.path.join(base, *QUESTIE_PATH.split('/'), FILES['item'])
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8', errors='replace') as fh:
        text = fh.read()
    out = {}
    for m in ITEM_LINE.finditer(text):
        fields, depth, cur = [], 0, ''
        for ch in m.group(3).lstrip(','):
            if ch == ',' and depth == 0:
                fields.append(cur.strip())
                cur = ''
                continue
            depth += (ch == '{') - (ch == '}')
            cur += ch
        fields.append(cur.strip())
        # fields after the name: itemLevel is the 8th (QuestieDB.itemKeys 9), class the 11th (12)
        if len(fields) < 11 or not fields[10].isdigit() or int(fields[10]) not in GEAR_CLASSES:
            continue
        ilvl = int(fields[7]) if fields[7].isdigit() else 0
        out[int(m.group(1))] = (m.group(2).replace("\\'", "'"), ilvl)
    return out


AUCTIONEER, BANKER = 4096, 256       # npcFlags; 4096 stands on a smith and two quartermasters too (another client's "repairs"), so the name decides
MAILBOX_SIDE = {12: 'A', 55: 'A', 80: 'A', 29: 'H', 68: 'H', 104: 'H'}   # an object's faction template; the others serve both sides
CITY_SIDE = {1453: 'A', 1455: 'A', 1457: 'A', 1454: 'H', 1456: 'H', 1458: 'H'}   # the capitals' uiMaps


def services(zones, base=QUESTIE_CACHE):
    """Where the shopping tour goes (F-377, D-286): {'A': auctioneers, 'B': bankers, 'M': mailboxes}, each a sorted list of
    'uiMapID:x:y:side' (x and y in 1/10000 of the map, side A, H or empty); None without a download. zones: area_zones().
    Bankers and auctioneers of one side stand close together: of those within 3 % of a map only the first is kept."""
    folder = os.path.join(base, *QUESTIE_PATH.split('/'))
    out = {'A': [], 'B': [], 'M': []}
    for kind, key in (('npc', 'spawns'), ('object', 'spawns')):
        path = os.path.join(folder, FILES[kind])
        if not os.path.exists(path):
            return None
        with open(path, encoding='utf-8', errors='replace') as fh:
            db, err = run(fh.read(), os.path.basename(path))
        if db is None:
            raise SystemExit(f'{path}: {err}')
        keys, data = _rows(db, kind)
        found = []
        for oid, rec in data.items():
            if not isinstance(oid, int) or rec is None or not hasattr(rec, 'keys'):
                continue
            side = None
            if kind == 'npc':
                flags = _int(rec[keys['npcFlags']]) if 'npcFlags' in keys else 0
                auctioneer = flags & AUCTIONEER and (_str(rec[keys['name']]) or '').startswith('Auctioneer ')
                what = 'A' if auctioneer else 'B' if flags & BANKER else None
                friendly = _str(rec[keys['friendlyToFaction']])
                if not what or not friendly:
                    continue
                side = _faction(friendly)
            elif _str(rec[keys['name']]) == 'Mailbox':
                what, side = 'M', MAILBOX_SIDE.get(_int(rec[keys['factionID']]) if 'factionID' in keys else 0)
            else:
                continue
            for area, x, y in _spawns(rec[keys[key]]):
                ui = zones.get(area)
                if ui and x >= 0 and y >= 0:
                    found.append((what, ui, round(x * 100), round(y * 100), side or CITY_SIDE.get(ui) or '', oid))
        for what, ui, x, y, side, _ in sorted(found, key=lambda f: (f[0], f[1], f[5], f[2], f[3])):
            near = [p for p in out[what] if p[0] == ui and p[3] == side and abs(p[1] - x) < 300 and abs(p[2] - y) < 300]
            if not near:
                out[what].append((ui, x, y, side))
    return {k: [f'{m}:{x}:{y}:{s}' for m, x, y, s in sorted(v)] for k, v in out.items()}


def area_zones(*dirs):
    """{AreaTable id: uiMapID} from the client tables: an area's own map (UiMapAssignment, the first
    assignment), else its parent area's, up the chain. QuestieDB names zones by area, the gear data by uiMapID."""
    import att_data
    ui = {}
    for row in att_data.wago_rows('UiMapAssignment', *dirs):
        try:
            aid, um, order = int(row['AreaID']), int(row['UiMapID']), int(row.get('OrderIndex') or 0)
        except (KeyError, ValueError):
            continue
        if aid and order == 0:
            ui.setdefault(aid, um)
    parent = {}
    for row in att_data.wago_rows('AreaTable', *dirs):
        try:
            parent.setdefault(int(row['ID']), int(row.get('ParentAreaID') or 0))
        except (KeyError, ValueError):
            continue
    out = {}
    for aid in parent:
        a, seen = aid, set()
        while a and a not in ui and a not in seen:
            seen.add(a)
            a = parent.get(a, 0)
        if a in ui:
            out[aid] = ui[a]
    for aid, um in ui.items():
        out.setdefault(aid, um)
    return out


# QuestieDB's own zone ids that the client's AreaTable lacks (its Blackrock Depths)
ZONE_NAMES = {1585: 'Blackrock Depths'}


def area_names(*dirs):
    """{AreaTable id: name} of the top areas (no parent) of the client tables, with QuestieDB's own ids
    (ZONE_NAMES); build_gear places an area without a map of its own by this name when it is a dungeon's."""
    import att_data
    out = {}
    for row in att_data.wago_rows('AreaTable', *dirs):
        try:
            aid, parent = int(row['ID']), int(row.get('ParentAreaID') or 0)
        except (KeyError, ValueError):
            continue
        if not parent and row.get('AreaName_lang'):
            out.setdefault(aid, row['AreaName_lang'])
    for aid, name in ZONE_NAMES.items():
        out.setdefault(aid, name)
    return out


def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description='Download QuestieDB\'s WoW Forever data into the cache (D-157).')
    ap.add_argument('--dest', default=QUESTIE_CACHE)
    ap.add_argument('--ref', default='master')
    args = ap.parse_args(argv)
    commit, got, kept_ = refresh_counts(args.dest, args.ref)
    print(f'questie: {QUESTIE_LICENSE.replace(";", ",")}; revision {commit}; {got + kept_} files ({got} downloaded, {kept_} unchanged)')


if __name__ == '__main__':
    main()
