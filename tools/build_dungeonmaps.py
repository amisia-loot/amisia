"""Builds Amisia_Dungeons/Data/DungeonMaps.lua (F-270, D-202): the maps of the dungeons whose floors the Forever client
has no uiMap art for, from the ForeverDB addon data in the cache tools/open_sources.py fills (D-201), and for the
instances it has no tiles for from the checked-in tools/forever_dungeon_tiles.json (D-218). Never asks the network;
`python3 tools/build.py data` runs it after the dungeon facts.

    python3 tools/build_dungeonmaps.py [--cache DIR] [--out FILE]

Read (ForeverDB, GPL-3.0 with its 7(b) credit; Data/<name>, else the copy in the addon zip addon/Data/<name>):

  DungeonMaps.lua  [instance map id] = { floors = { { n, w, h, s, x, y, z, t = "fdid:x:y:w:h:q ..." } },
                   boss = "order:floor:x:y ...", ent = "floor:x:y", why }. The tiles are the Forever client's own
                   minimap textures (file data ids) placed in floor pixels, q quarter turns; the boss and entrance spots
                   are Classic data (CMaNGOS classic-db, GPL-3.0), in percent of their floor. s, x, y: the floor's place in
                   the world (F-290): s pixels per yard, x the world north of its top edge, y the world west of its left
                   edge; z = "min:max" its heights.
  Dungeons.lua     [instance map id].boss = "order:encounter id:name|...": which boss a spot's order is.

Read besides (F-290, D-218):

  tools/forever_dungeon_tiles.json   floors and tiles of the instances ForeverDB has none for, from the data of the addon
                   Forever Dungeon Routes (GPL-3.0-or-later; tools/import_dungeontiles.py wrote it and describes it).
  tools/forever_dungeon_drawn.json   the drawn maps of the raids (F-320, D-240): the picture of a floor, its place in the
                   world and the rooms' names on it. Such a floor is laid out anew as its picture is (dress()).
  tools/forever_dungeon_client.json  the maps the game has drawn of the old dungeons (F-321, D-241; tools/import_dungeondrawn.py): they become
                   a second set of floors of their instance (redrawn()), shown unless the player wants the tiles.
  EG Link encounters.json (CC BY 4.0)   for those instances: where the bosses stood when players pulled them in Forever,
                   in world yards; of several places the one in their middle. Without one ForeverDB's Classic spot.

Written per instance a dungeon fact (Amisia/Data/DungeonData.lua, `inst`) points at and that has at least one floor
with tiles: the floors (name, size, tiles; a floor without tiles stays, with "" as its tiles, so the floor count is
right), the boss spots (floor, x, y and, where the encounter id of ForeverDB's order is one of a fact's `enc` of that
instance, the fact's key and the boss's place in its `order`; otherwise unnamed) and the entrance. A floor carries its
place in the world behind its tiles; a floor whose source lacks a part of it carries none (no position on it), and no
floor of an instance does when a terrain tile (533.33 yards) of it lies off the game's grid. A ForeverDB file missing,
without its credit line or with another legend leaves the written file as it is (a note in the log).
"""
import argparse
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import lua_data  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)
import open_sources  # noqa: E402  (the cache and its sandboxed Lua reader, D-201)

OUT = modules.data_file('DungeonMaps.lua')
FACTS = modules.data_file('DungeonData.lua')
EXTRA = os.path.join(HERE, 'forever_dungeon_tiles.json')
WAYS = os.path.join(HERE, 'forever_dungeon_ways.json')
DRAWN = os.path.join(HERE, 'forever_dungeon_drawn.json')
CLIENT = os.path.join(HERE, 'forever_dungeon_client.json')
CLIENT_W, CLIENT_H = 1002, 668     # what shows of the twelve pieces of a map the game has drawn
CACHE = open_sources.CACHE
# the legends this builder knows; another one leaves the file out (a changed format never breaks the build)
MAPS_LEGEND = '-- [map] = { floors = { { n, w, h, s, x, y, t = "fdid:x:y:w:h:q ..."'
DUNGEONS_LEGEND = '-- WoW Forever\'s dungeons and raids for the ForeverDB.net Companion\'s dungeon helper'
TILE = re.compile(r'^(\d+):(-?\d+):(-?\d+):(\d+):(\d+):([0-3])$')
SPOT = re.compile(r'^(\d+):(\d+):(-?[\d.]+):(-?[\d.]+)$')
ENTRANCE = re.compile(r'^(\d+):(-?[\d.]+):(-?[\d.]+)$')
HEIGHTS = re.compile(r'^(-?[\d.]+):(-?[\d.]+)$')
GRID = 1600 / 3         # a terrain tile of the game, yards: every one lies on this grid
GRID_SLACK = 1          # yards a terrain tile may be off it (the tiles' places are whole pixels)
HALF = 0.5              # share of a page's ways that has to run over a floor of ours
MOST = 0.75             # and the share of what lies inside of that floor: less, and the page is laid wrong (Shadowfang Keep)
ADDED = (3758, 3759, 3760, 3761)     # Theldren, Isalien, Jarien and Sothos, Mor Grayhoof
NEARBY = 60             # yards between the end of a way and the boss it leads to on the map of another floor
PASSAGE = 25            # yards two ways may lie apart where one floor leads to the other, and two passages to count as one
BESIDE = 20             # yards a boss may stand beside the tiles of a floor when none lies under him
PART = re.compile(r'^Part \d+(?::\s*(.*))?$')


def log(*a):
    print(*a, file=sys.stderr)


def _path(name, cache):
    """The cached ForeverDB data file: the current download Data/<name>, else the addon zip's copy."""
    return (open_sources.path_of('foreverdb', 'Data/' + name, cache)
            or open_sources.path_of('foreverdb', 'addon/Data/' + name, cache))


def _read(name, legend, cache):
    """(ForeverDB's <name> as Python, its credit line) when it is there with the known legend and its credit; else
    (None, None) with a note."""
    path = _path(name, cache)
    if not path:
        log(f'build_dungeonmaps: no ForeverDB {name} in the cache (python3 tools/build.py sources)')
        return None, None
    with open(path, encoding='utf-8') as fh:
        head = fh.read(4096)
    if legend not in head:
        log(f'build_dungeonmaps: ForeverDB {name} has another legend than "{legend[:60]}...": left out')
        return None, None
    credit = open_sources.credit_line(path)
    if not credit:
        log(f'build_dungeonmaps: ForeverDB {name} lacks its credit line: left out')
        return None, None
    try:
        return open_sources.read_lua(path), credit
    except Exception as e:   # a file the sandbox refuses is no data, not a broken build
        log(f'build_dungeonmaps: ForeverDB {name}: {e}: left out')
        return None, None


def _num(v):
    f = float(v)
    return int(f) if f == int(f) else round(f, 2)


def tiles(text):
    """The tiles of a floor's t string: [(fdid, x, y, w, h, q)]; a token in another shape is left out."""
    out = []
    for tok in (text or '').split():
        m = TILE.match(tok)
        if m:
            out.append(tuple(int(g) for g in m.groups()))
        else:
            log(f'build_dungeonmaps: a tile "{tok}" in another shape: left out')
    return out


def frame_of(fl):
    """A ForeverDB floor's place in the world: (s, x, y, z0, z1, 0), or None when the source lacks a part of it."""
    m = HEIGHTS.match(str(fl.get('z') or ''))
    if not m or any(not isinstance(fl.get(k), (int, float)) for k in 'sxy') or fl['s'] <= 0:
        return None
    return fl['s'], fl['x'], fl['y'], _num(m.group(1)), _num(m.group(2)), 0


def to_world(frame, px, py):
    """The world (north, west) of a point of a floor, in its pixels."""
    s, fx, fy, _, _, turn = frame
    a = math.radians(turn)
    e, d = px / s, py / s
    return fx + e * math.sin(a) - d * math.cos(a), fy - e * math.cos(a) - d * math.sin(a)


def to_floor(frame, x, y):
    """The floor pixels of a world point (north, west): the floor is turned by its last number, degrees clockwise."""
    s, fx, fy, _, _, turn = frame
    a = math.radians(turn)
    east, south = fy - y, fx - x
    return (east * math.cos(a) - south * math.sin(a)) * s, (east * math.sin(a) + south * math.cos(a)) * s


def is_terrain(tile, frame):
    return tile[3] / frame[0] > 500


def off_grid(floors):
    """The first terrain tile that does not lie on the game's grid ("fdid: how far"), or None."""
    for _, _, _, ts, frame, _ in floors:
        for t in ts if frame else ():
            if is_terrain(t, frame):
                north, west = to_world(frame, t[1], t[2])
                off = max(abs(v - round(v / GRID) * GRID) for v in (north, west))
                if off > GRID_SLACK + 1 / frame[0]:
                    return f'{t[0]}: {off:.1f} yards'
    return None


def floor_at(floors, x, y, level=None):
    """The floor (1..n) a boss at the world point stands on: the one floor with a tile under him; of several the one the
    data name (level), else the one of terrain tiles (the place from above); else None. A boss beside every tile counts
    for the nearest floor within BESIDE yards (a wall walk the client has no tiles for)."""
    under, best = [], (BESIDE, None)
    for i, (_, w, h, ts, frame, _) in enumerate(floors, 1):
        px, py = to_floor(frame, x, y)
        if not (0 <= px <= w and 0 <= py <= h):
            continue
        if not ts:
            # no picture to stand on: only when the data name this floor
            if i == level:
                under.append(i)
            continue
        dist = min(math.hypot(max(t[1] - px, 0, px - t[1] - t[3]), max(t[2] - py, 0, py - t[2] - t[4])) for t in ts)
        if dist == 0:
            under.append(i)
        else:
            best = min(best, (dist / frame[0], i), key=lambda b: b[0])
    if not under:
        return best[1]
    if len(under) == 1 or level in under:
        return level if level in under else under[0]
    land = [i for i in under if any(is_terrain(t, floors[i - 1][4]) for t in floors[i - 1][3])]
    return land[0] if len(land) == 1 else None


def percent(floor, x, y):
    _, w, h, _, frame, _ = floor
    px, py = to_floor(frame, x, y)
    return _num(round(100 * px / w, 2)), _num(round(100 * py / h, 2))


def pulls(files):
    """{(instance, encounter id): (north, west)} of EG Link's encounters.json files (one per client build): where the
    boss stood when players pulled it; of several places the one with the least way to the others."""
    seen = {}
    for data in files:
        for enc, e in (data.get('encounters') or {}).items():
            for p in e.get('positions') or []:
                if p.get('map') == e.get('map') and enc.isdigit():
                    seen.setdefault((e['map'], int(enc)), []).append((p['x'], p['y']))
    return {k: min(ps, key=lambda a: (sum(math.dist(a, b) for b in ps), a)) for k, ps in seen.items()}


def extra_floors(r, src):
    """The floors of an instance of forever_dungeon_tiles.json. The heights of its one floor come from src, ForeverDB's
    floors without tiles; which of several floors has which heights no source says."""
    out = []
    one = len(r['floors']) == 1
    bands = [b for b in (frame_of(fl) for fl in (src or {}).get('floors') or []) if b] if one else []
    z0, z1 = (min(b[3] for b in bands), max(b[4] for b in bands)) if bands else (None, None)
    for fl in r['floors']:
        out.append(('' if one else fl['n'], fl['w'], fl['h'], tiles(fl['t']),
                    (fl['s'], fl['x'], fl['y'], z0, z1, fl.get('a') or 0), '' if one else fl['de']))
    return out


def extra_spots(inst, floors, level, src, orders, facts, seen, way=None):
    """The boss spots and the entrance of such an instance: where players pulled the boss in Forever ("f"), else the place
    of the ways ("g", "?" a guess; F-308), else ForeverDB's Classic spot, all through the world onto the floor with a tile
    there."""
    classic = {}
    frames = [frame_of(fl) for fl in (src or {}).get('floors') or []]

    def place(fl, x, y):
        if 1 <= fl <= len(frames) and frames[fl - 1]:
            f = src['floors'][fl - 1]
            return to_world(frames[fl - 1], float(x) / 100 * f['w'], float(y) / 100 * f['h'])
    for tok in ((src or {}).get('boss') or '').split():
        m = SPOT.match(tok)
        who = orders.get(int(m.group(1))) if m else None
        if who:
            classic[who[0]] = place(int(m.group(2)), m.group(3), m.group(4))
    spots = []
    for f in facts:
        for i, enc in enumerate(f.get('enc') or [], 1):
            told = ((way or {}).get('spots') or {}).get(str(enc))
            at = seen.get((inst, enc)) or told or classic.get(enc)
            named = level.get(str(enc)) or (told[2] if told else None)
            fl = floor_at(floors, at[0], at[1], named) if at else None
            if not fl:
                log(f'build_dungeonmaps: {f["key"]}: no spot for encounter {enc}' + (' (its floor is open)' if at else ''))
                continue
            src_mark = 'f' if (inst, enc) in seen else told and (told[3] if told[3:] else 'g')
            spots.append((fl, *percent(floors[fl - 1], *at[:2]), f['key'], i) + ((src_mark,) if src_mark else ()))
    m = ENTRANCE.match(((src or {}).get('ent') or '').strip())
    at = place(int(m.group(1)), m.group(2), m.group(3)) if m else None
    fl = floor_at(floors, *at) if at else None
    return spots, (fl, *percent(floors[fl - 1], *at)) if fl else told_entrance(floors, way)


def told_entrance(floors, way):
    """The entrance of the ways (F-308) on its floor, or None."""
    at = (way or {}).get('ent')
    # several floors over each other and none named: the first, as told_spots
    fl = at and (at[2] if at[2:] and at[2] else floor_at(floors, at[0], at[1], 1))
    return (fl, *percent(floors[fl - 1], *at[:2])) if fl and floors[fl - 1][4] else None


def told_spots(inst, floors, spots, facts, seen, way):
    """The bosses a ForeverDB instance has no spot for: where players pulled them ("f"), else the place of the ways."""
    have = {(b[3], b[4]) for b in spots}
    out = []
    for f in facts:
        for i, enc in enumerate(f.get('enc') or [], 1):
            told = ((way or {}).get('spots') or {}).get(str(enc))
            at = seen.get((inst, enc)) or told
            if (f['key'], i) in have or not told or not all(fl[4] for fl in floors):
                continue
            mark = 'f' if (inst, enc) in seen else told[3] if told[3:] else 'g'
            # "c": Classic data as ours, its floor not told
            fl = floor_at(floors, at[0], at[1], None if told[3:] == ['c'] else 1)
            if fl:
                out.append((fl, *percent(floors[fl - 1], *at[:2]), f['key'], i) + (() if mark == 'c' else (mark,)))
    return out


def on_tiles(floor, x, y):
    _, w, h, ts, frame, _ = floor
    px, py = to_floor(frame, x, y)
    return any(t[1] <= px <= t[1] + t[3] and t[2] <= py <= t[2] + t[4] for t in ts if 0 <= px <= w and 0 <= py <= h)


def inside(floor, pts):
    """The pieces of a line of floor pixels [(x, y)] inside of the floor, cut at its edge."""
    _, w, h = floor[:3]
    out = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        dx, dy, t0, t1 = bx - ax, by - ay, 0.0, 1.0
        for d, low, high in ((dx, -ax, w - ax), (dy, -ay, h - ay)):
            if d:
                t0, t1 = max(t0, min(low / d, high / d)), min(t1, max(low / d, high / d))
            elif low > 0 or high < 0:
                t1 = -1
        if t0 >= t1:
            continue
        a, b = (ax + dx * t0, ay + dy * t0), (ax + dx * t1, ay + dy * t1)
        if out and t0 == 0 and math.dist(out[-1][-1], a) < 1e-6:
            out[-1].append(b)
        else:
            out.append([a, b])
    return out


def walked(pts, step=5):
    """Points every step yards along a leg's [north, west, ...]."""
    ps = list(zip(pts[0::2], pts[1::2]))
    out = [ps[0]]
    for a, b in zip(ps, ps[1:]):
        n = max(1, int(math.dist(a, b) // step))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(1, n + 1)]
    return out


def floors_of_pages(floors, spots, facts, legs, name=''):
    """{page: our floor} for the legs without one: the floor most of the page's ways run over, a boss at the end of one
    of them counting like a long way. A page that runs over no floor for at least HALF of its length, and for MOST of
    what lies inside of that floor, has none."""
    place = {(f['key'], f['enc'][b[4] - 1]): b[0] for f in facts for b in spots if b[3] == f['key'] and f.get('enc')}
    out, pages = {}, {}
    for leg in legs:
        if not leg.get('floor'):
            pages.setdefault(leg['page'], []).append(leg)
    for page, ls in pages.items():
        pts = [p for leg in ls for p in walked(leg['pts'])]
        best = []
        for i, fl in enumerate(floors, 1):
            if fl[4] and fl[3]:
                over = sum(on_tiles(fl, *p) for p in pts) / len(pts)
                within = sum(0 <= x <= fl[1] and 0 <= y <= fl[2] for x, y in (to_floor(fl[4], *p) for p in pts))
                if over * len(pts) < MOST * within:
                    over = 0
                last = {leg['enc']: leg for leg in ls if leg['enc']}
                met = sum(1 for e, leg in last.items() if place.get((leg['key'], e)) == i)
                best.append((over >= HALF, met, over, -i))
        best.sort(reverse=True)
        if best and best[0][0]:
            out[page] = -best[0][3]
        log(f'build_dungeonmaps: {name}{page}: ' + (f'floor {out[page]} ({best[0][2]:.0%}, {best[0][1]} bosses)' if page in out
                                                    else 'on no floor of ours, its ways left out'))
    return out


def ways_of(inst, d, facts, way):
    """(ways, passages) of an instance (F-308): the ways [(key, place in the order or 0, floor, [pixels])] in their order,
    the passages [(floor, x, y, to floor)], in percent: the told ones, where a way goes on on another floor, and where it
    ends at a boss who stands on the map of another one."""
    floors = d['floors']
    legs = (way or {}).get('legs') or []
    if not legs or not all(fl[4] for fl in floors):
        return [], []
    pages = floors_of_pages(floors, d['boss'], facts, legs, f'{inst} ')
    nth = {(f['key'], enc): i for f in facts for i, enc in enumerate(f.get('enc') or [], 1)}
    home = {(b[3], b[4]): b for b in d['boss'] if b[3]}
    out, run, ends = [], [], []
    for leg in legs:
        fl = leg.get('floor') or pages.get(leg.get('page'))
        # a floor of the ways ours does not have
        if not fl or fl > len(floors):
            run.append(None)
            continue
        for piece in inside(floors[fl - 1], [to_floor(floors[fl - 1][4], *p) for p in zip(leg['pts'][0::2], leg['pts'][1::2])]):
            px = [round(v) for p in piece for v in p]
            if math.dist(px[:2], px[-2:]) or len(px) > 4:
                out.append((leg['key'], nth.get((leg['key'], leg['enc']), 0), fl, px))
        run.append((fl, leg))
        # the boss stands there, but on the map of another floor
        b = home.get((leg['key'], nth.get((leg['key'], leg['enc']))))
        if b and b[0] != fl and out and out[-1][2] == fl:
            end = to_world(floors[fl - 1][4], *out[-1][3][-2:])
            at = to_world(floors[b[0] - 1][4], b[1] / 100 * floors[b[0] - 1][1], b[2] / 100 * floors[b[0] - 1][2])
            if math.dist(leg['pts'][-2:], at) < NEARBY:
                ends.append((*end, fl, b[0]))
    links = []

    def link(fl, to, x, y):
        near = [k for k in links if k[0] == fl and k[1] == to and math.dist(k[2:], (x, y)) < PASSAGE]
        if not near:
            links.append((fl, to, x, y))
    for x, y, fl, to in (way or {}).get('links') or []:
        link(fl, to, x, y)
    for a, b in zip(run, run[1:]):
        if a and b and a[0] != b[0] and a[1]['key'] == b[1]['key'] and math.dist(a[1]['pts'][-2:], b[1]['pts'][:2]) < PASSAGE:
            link(a[0], b[0], *a[1]['pts'][-2:])
            link(b[0], a[0], *b[1]['pts'][:2])
    for x, y, fl, to in ends:
        link(fl, to, x, y)
    # a door at the edge of the tiles stays on the floor
    return out, [(fl, *(min(100, max(0, v)) for v in percent(floors[fl - 1], x, y)), to) for fl, to, x, y in links]


def floor_name(n):
    """The floor's name without ForeverDB's "Part n:" (the page says "Ebene n von m") and without its "Map" and bare
    "Part n": the bosses it names, or ""."""
    n = (n or '').strip()
    if n == 'Map':
        return ''
    m = PART.match(n)
    return (m.group(1) or '').strip() if m else n


def boss_orders(dungeon):
    """ForeverDB's bosses of one instance as its map spots number them: {order: (encounter id, name)}. Dungeons.lua counts
    the encounters Forever added to the old dungeons (ADDED), the spots of DungeonMaps.lua do not: every boss after one
    moves up by it (found 2026-12-14 against a second source: Blackrock Depths and Dire Maul stood one boss off)."""
    out, less = {}, 0
    for part in ((dungeon or {}).get('boss') or '').split('|'):
        bits = part.split(':', 2)
        if len(bits) == 3 and bits[0].isdigit() and bits[1].isdigit():
            if int(bits[1]) in ADDED:
                less += 1
                continue
            out[int(bits[0]) - less] = (int(bits[1]), bits[2])
    return out


def _key(s):
    return re.sub(r'[^a-z0-9]', '', (s or '').lower())


def boss_of(enc, name, facts):
    """(fact key, place in its order) of the boss with encounter id enc among the facts of one instance; None when no
    fact has it. A name that differs from the fact's is logged (the encounter id decides)."""
    for f in facts:
        encs = list(f.get('enc') or [])
        if enc in encs:
            i = encs.index(enc)
            order = list(f.get('order') or [])
            if i < len(order) and _key(order[i]) != _key(name):
                log(f'build_dungeonmaps: encounter {enc} is "{order[i]}" in {f["key"]}, "{name}" in ForeverDB')
            return f['key'], i + 1
    return None


def build(maps, dungeons, facts, extra=None, seen=None, ways=None):
    """{instance: {'floors': [(name, w, h, [tiles], frame|None, German name)], 'boss': [(floor, x, y, key|None, n|None)
    or with a sixth "f"], 'ent': (f, x, y)}} for the instances of the facts with at least one tiled floor; and the notes
    (instance -> why it has no map). extra: the instances of forever_dungeon_tiles.json, taken where ForeverDB has no
    tiles; seen: pulls()."""
    by_inst = {}
    for f in facts:
        if f.get('inst'):
            by_inst.setdefault(int(f['inst']), []).append(f)
    out, why = {}, {}
    for inst in sorted(by_inst):
        r = maps.get(inst)
        keys = ', '.join(f['key'] for f in by_inst[inst])
        if str(inst) in (extra or {}) and not (isinstance(r, dict) and any(fl.get('t') for fl in r.get('floors') or [])):
            x = extra[str(inst)]
            floors = extra_floors(x, r)
            off = off_grid(floors)
            if off:
                why[inst] = f'{keys}: a terrain tile off the grid ({off})'
                continue
            spots, ent = extra_spots(inst, floors, x.get('level') or {}, r, boss_orders(dungeons.get(inst)), by_inst[inst],
                                     seen or {}, (ways or {}).get(str(inst)))
            out[inst] = {'floors': floors, 'boss': spots, 'ent': ent, 'extra': True}
            out[inst]['ways'], out[inst]['links'] = ways_of(inst, out[inst], by_inst[inst], (ways or {}).get(str(inst)))
            continue
        if not isinstance(r, dict) or not r.get('floors'):
            reason = r.get('why') if isinstance(r, dict) else None
            why[inst] = f'{keys}: ' + (reason or 'not in ForeverDB\'s maps')
            continue
        floors = [(floor_name(fl.get('n')), int(fl.get('w') or 1), int(fl.get('h') or 1), tiles(fl.get('t')),
                   frame_of(fl), '') for fl in r['floors']]
        if not any(f[3] for f in floors):
            why[inst] = f'{keys}: no floor with tiles in the ForeverDB maps'
            continue
        off = off_grid(floors)
        if off:
            log(f'build_dungeonmaps: {keys}: a terrain tile off the grid ({off}): no place in the world')
            floors = [f[:4] + (None, f[5]) for f in floors]
        orders = boss_orders(dungeons.get(inst))
        spots = []
        for tok in (r.get('boss') or '').split():
            m = SPOT.match(tok)
            if not m:
                continue
            o, fl, x, y = int(m.group(1)), int(m.group(2)), _num(m.group(3)), _num(m.group(4))
            if not 1 <= fl <= len(floors):
                continue
            who = orders.get(o)
            hit = boss_of(who[0], who[1], by_inst[inst]) if who else None
            spots.append((fl, x, y) + (hit if hit else (None, None)))
        ent = None
        m = ENTRANCE.match((r.get('ent') or '').strip())
        if m and 1 <= int(m.group(1)) <= len(floors):
            ent = (int(m.group(1)), _num(m.group(2)), _num(m.group(3)))
        way = (ways or {}).get(str(inst))
        spots += told_spots(inst, floors, spots, by_inst[inst], seen or {}, way)
        out[inst] = {'floors': floors, 'boss': spots, 'ent': ent or told_entrance(floors, way)}
        out[inst]['ways'], out[inst]['links'] = ways_of(inst, out[inst], by_inst[inst], way)
    return out, why


def dress(data, drawn):
    """Lays every floor of data (build()) that has a drawn map anew, in place: the picture becomes the floor (its size,
    north up, its scale and corner), and what stood on the floor (tiles, bosses, entrance, ways, passages) keeps its
    place in the world. Its picture goes to data[inst]['drawn'] = {floor number: the entry of forever_dungeon_drawn.json}.
    A floor without a place in the world, or one turned against north, stays as it is, with a note."""
    for inst, d in data.items():
        for no, pic in sorted((drawn.get(str(inst)) or {}).items()):
            no = int(no)
            if no > len(d['floors']) or not d['floors'][no - 1][4] or d['floors'][no - 1][4][5]:
                log(f'build_dungeonmaps: {inst}: no floor {no} with its place, north up, for its drawn map')
                continue
            name, w, h, ts, old, de = d['floors'][no - 1]
            (_, _, north, west), (nw, nh) = pic['world'], pic['size']
            frame = (nw / (west - pic['world'][1]), north, west) + old[3:]

            def moved(px, py):
                return to_floor(frame, *to_world(old, px, py))

            def spot(x, y):
                px, py = moved(x / 100 * w, y / 100 * h)
                return _num(min(100, max(0, px / nw * 100))), _num(min(100, max(0, py / nh * 100)))
            laid = []
            for fd, x, y, tw, th, q in ts:
                (x0, y0), (x1, y1) = (map(round, moved(*p)) for p in ((x, y), (x + tw, y + th)))
                laid.append((fd, x0, y0, x1 - x0, y1 - y0, q))
            d['floors'][no - 1] = (name, nw, nh, laid, frame, de)
            d['boss'] = [(b[0],) + spot(b[1], b[2]) + tuple(b[3:]) if b[0] == no else b for b in d['boss']]
            if d['ent'] and d['ent'][0] == no:
                d['ent'] = (no,) + spot(d['ent'][1], d['ent'][2])
            d['ways'] = [(k, n, fl, [round(v) for i in range(0, len(px), 2) for v in moved(px[i], px[i + 1])]) if fl == no
                         else (k, n, fl, px) for k, n, fl, px in d.get('ways') or []]
            d['links'] = [(fl,) + spot(x, y) + (to,) if fl == no else (fl, x, y, to) for fl, x, y, to in d.get('links') or []]
            d.setdefault('drawn', {})[no] = pic


def redrawn(data, client, facts):
    """The second set of floors of the instances in forever_dungeon_client.json: data[inst]['client'] = the same fields as
    data[inst], its floors the game's drawn maps. Bosses and entrance come over from the floors with tiles through the world,
    each boss to the map the file names; one with a spot but no map is logged (and fails the tests)."""
    nth = {(f['key'], enc): i for f in facts for i, enc in enumerate(f.get('enc') or [], 1)}
    for inst, c in client.items():
        d = data.get(int(inst))
        if not d or not all(fl[4] for fl in d['floors']):
            log(f'build_dungeonmaps: {inst}: no floors with their place for its drawn maps')
            continue

        def world(fl, x, y):
            _, w, h, _, frame, _ = d['floors'][fl - 1]
            return to_world(frame, x / 100 * w, y / 100 * h)
        floors, ways = [], []
        home = {}
        for no, m in enumerate(c['maps'], 1):
            n0, w0, n1, w1 = m['world']
            frame = (CLIENT_W / (w1 - w0), n1, w1, None, None, 0)
            floors.append((m['n'], CLIENT_W, CLIENT_H, [], frame, m['de']))
            home.update({(k, n): no for k, ns in m['bosses'].items() for n in ns})
            for w in m['ways']:
                px = [round(v) for p in zip(w['pts'][0::2], w['pts'][1::2]) for v in to_floor(frame, *p)]
                ways.append((w['key'], nth.get((w['key'], w['enc']), 0), no, px, w['leg']))
        ways.sort(key=lambda w: w[4])      # as they are walked, not map by map
        boss = []
        for b in d['boss']:
            no = b[3] and home.get((b[3], b[4]))
            if not no:
                if b[3]:
                    log(f'build_dungeonmaps: {inst}: boss {b[4]} of {b[3]} is on no drawn map')
                continue
            x, y = percent(floors[no - 1], *world(*b[:3]))
            if not (0 < x < 100 and 0 < y < 100):
                log(f'build_dungeonmaps: {inst}: boss {b[4]} of {b[3]} lies off its drawn map {no}')
                continue
            boss.append((no, x, y) + tuple(b[3:]))
        ent = None
        if d['ent'] and c['ent']:
            at = world(*d['ent'])
            for no, fl in enumerate(floors, 1):
                x, y = percent(fl, *at)
                if 0 <= x <= 100 and 0 <= y <= 100:
                    ent = (no, x, y)
                    break
        links = [(a, *percent(floors[a - 1], n, w), b) for n, w, a, b in c['links']]
        d['client'] = {'floors': floors, 'boss': boss, 'ent': ent, 'ways': ways, 'links': links,
                       'drawn': {no: m for no, m in enumerate(c['maps'], 1)}}


def _s(v):
    return '"' + str(v).replace('\\', '\\\\').replace('"', '\\"') + '"'


def _floor(name, w, h, ts, frame, de, pic=None):
    parts = [_s(name), str(w), str(h), _s(' '.join('%d:%d:%d:%d:%d:%d' % t for t in ts))]
    if frame:
        s, x, y, z0, z1, turn = frame
        parts += [str(_frame_num(v)) for v in (s, x, y) + ((z0, z1) if z0 is not None else ())]
        if turn:
            parts.append('a = %s' % _frame_num(turn))
    if de and de != name:
        parts.append('de = ' + _s(de))
    if pic:
        parts.append('p = ' + _s(pic['file'] if pic.get('file') else ' '.join(map(str, pic['client']))))
        rooms = ['{ %s, %s, %s%s%s }' % (r['x'], r['y'], _s(r['n']), ', de = ' + _s(r['de']) if r.get('de') else '',
                                         ', a = %d' % r['area'] if r.get('area') else '') for r in pic.get('rooms') or []]
        if rooms:
            parts.append('r = { ' + ', '.join(rooms) + ' }')
    return '{ ' + ', '.join(parts) + ' }'


def _frame_num(v):
    f = round(float(v), 5)
    return int(f) if f == int(f) else f


def _instance(d, pad):
    """The lines of one set of floors: f, b, e, w, l."""
    L = [pad + 'f = {']
    L += [pad + '    %s,' % _floor(*fl, (d.get('drawn') or {}).get(i)) for i, fl in enumerate(d['floors'], 1)]
    L.append(pad + '},')
    if d['boss']:
        parts = []
        for fl, x, y, key, n, *src in d['boss']:
            parts.append('{ %d, %s, %s%s%s }' % (fl, x, y, (', %s, %d' % (_s(key), n)) if key else '',
                                                 ', ' + _s(src[0]) if src else ''))
        L.append(pad + 'b = { %s },' % ', '.join(parts))
    if d['ent']:
        L.append(pad + 'e = { %d, %s, %s },' % d['ent'])
    if d.get('ways'):
        L.append(pad + 'w = {')
        L += [pad + '    { %s, %d, %d, "%s"%s },' % (_s(k), n, fl, ' '.join(map(str, px)), ''.join(', %d' % v for v in leg))
              for k, n, fl, px, *leg in d['ways']]
        L.append(pad + '},')
    if d.get('links'):
        L.append(pad + 'l = { %s },' % ', '.join('{ %d, %s, %s, %d }' % k for k in d['links']))
    return L


def render(data, credit):
    L = [
        '-- GENERATED by tools/build_dungeonmaps.py from the ForeverDB addon data Data/DungeonMaps.lua and Data/Dungeons.lua',
        '-- and the dungeon facts (DungeonData.lua). Do not edit; rebuild instead.',
        credit,
        '-- Sources: ForeverDB addon data (GPL-3.0 with the credit above; see LICENSES/THIRD-PARTY.md). The map art is the WoW',
        '-- Forever client\'s own minimap textures (file data ids, no picture is copied); the boss and entrance spots are',
        '-- Classic data ForeverDB derived from CMaNGOS classic-db (GPL-3.0), until spots seen in Forever exist.',
    ]
    extra = [i for i in sorted(data) if data[i].get('extra')]
    if extra:
        L += [
            '-- The floors and tiles of the instances ' + ', '.join(map(str, extra)) + ' come from the',
            '-- data of Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later), changed for Amisia',
            '-- (tools/forever_dungeon_tiles.json).',
        ]
    if any(b[5:] == ('f',) for d in data.values() for b in d['boss']):
        L.append('-- EG Link, the spots marked "f": ' + open_sources.SOURCES['eglink']['credit'] + ';')
        L.append('-- of the places where players pulled a boss one is kept, turned into percent of the floor (changed).')
    if any(d.get('ways') for d in data.values()):
        L += [
            '-- The ways (w), the passages (l) and the places "g" and "?" (F-308, tools/forever_dungeon_ways.json): the raids and',
            '-- Forever\'s new dungeons from Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later), the old',
            '-- dungeons from EzWoW - Dungeon Route Guide (GPL-3.0); both changed for Amisia.',
        ]
    if any(d.get('client') for d in data.values()):
        L += [
            '-- The game\'s drawn maps of the old dungeons (d; F-321, D-241, tools/forever_dungeon_client.json): file data ids, places and',
            '-- names from Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later); no picture is copied.',
        ]
    if any(d.get('drawn') for d in data.values()):
        L += [
            '-- The drawn maps (p) and the rooms\' names (r; F-320, D-240, tools/forever_dungeon_drawn.json): the places and names from',
            '-- Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later), the pictures in Media/Maps drawn for Amisia',
            '-- over that addon\'s own raid maps (tools/make_raid_maps.py).',
        ]
    L += [
        '-- [instance map id] = { f = floors { { name (the bosses ForeverDB names on it, or the place, ""), w, h (floor pixels),',
        '--   "fdid:x:y:w:h:q ..." (the client\'s tiles in floor pixels, q quarter turns clockwise; "" none),',
        '--   s, fx, fy, z0, z1 (its place in the world: s pixels per yard, fx the north and fy the west of its top left corner,',
        '--   z0..z1 its heights; all missing: unknown, z0 and z1 alone missing: only the heights are),',
        '--   a = degrees the whole floor is turned clockwise against north up (missing: 0), de = the name in German,',
        '--   p = its drawn map: a file of Media/Maps or the client\'s twelve pieces (file data ids, 4 across, 3 down),',
        '--   r = the rooms\' names on it { { x, y (percent), name, de = in German, a = AreaTable id } } } },',
        '--   b = boss spots { { floor, x, y (percent of the floor), dungeon key, place in its order (both nil: unnamed),',
        '--   "f" (where players pulled it in Forever), "g" (from the ways below), "?" (there too, but only guessed); missing:',
        '--   Classic data } }, e = the entrance { floor, x, y },',
        '--   w = the ways, in their order { { dungeon key, the boss it leads to (its place in the order, 0: none), floor,',
        '--   "x y x y ..." (floor pixels), the same number: pieces of one stretch (d only) } }, l = passages { { floor, x, y',
        '--   (percent), to floor } }, d = a second set of f, b, e, w, l: the maps the game has drawn of it (F-321), shown first } }',
        'local _, ns = ...',
        '',
        'ns.DUNGEON_MAPS = {',
    ]
    for inst in sorted(data):
        d = data[inst]
        L.append('    [%d] = {' % inst)
        L += _instance(d, '        ')
        if d.get('client'):
            L.append('        d = {')
            L += _instance(d['client'], '            ')
            L.append('        },')
        L.append('    },')
    L += ['}', '']
    return lua_data.lazy('\n'.join(L), 'DUNGEON_MAPS', len(data))


def load_extra(path=EXTRA):
    if not os.path.exists(path):
        log(f'build_dungeonmaps: no {os.path.basename(path)}')
        return {}
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)['instances']


def load_ways(path=WAYS):
    if not os.path.exists(path):
        log(f'build_dungeonmaps: no {os.path.basename(path)}')
        return {}
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)['instances']


def load_drawn(path=DRAWN):
    if not os.path.exists(path):
        log(f'build_dungeonmaps: no {os.path.basename(path)}')
        return {}
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)['instances']


def load_client(path=CLIENT):
    if not os.path.exists(path):
        log(f'build_dungeonmaps: no {os.path.basename(path)}')
        return {}
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)['instances']


def load_pulls(cache):
    files = open_sources.eglink_files('encounters', cache)
    if not files:
        log('build_dungeonmaps: no EG Link encounters in the cache (python3 tools/build.py sources)')
    out = []
    for _, path in files:
        with open(path, encoding='utf-8') as fh:
            out.append(json.load(fh))
    return pulls(out)


def load_facts(path=FACTS):
    with open(path, encoding='utf-8') as fh:
        ns = lua_data.load(fh.read(), 'DungeonData.lua')
    return [open_sources.to_py(e) for e in ns.DUNGEON_FACTS.list.values()]


def built(cache=CACHE):
    """build()'s instances from the cache as it is (tools/import_dungeonways.py)."""
    sources, _ = _read('DungeonMaps.lua', MAPS_LEGEND, cache)
    dungeons, _ = _read('Dungeons.lua', DUNGEONS_LEGEND, cache)
    if sources is None or dungeons is None:
        raise SystemExit('no ForeverDB data in the cache (python3 tools/build.py sources)')
    return build(sources.get('dungeonMaps') or {}, dungeons.get('dungeons') or {}, load_facts(), load_extra(), load_pulls(cache))[0]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--cache', default=CACHE, help=f'the cache folder (default {CACHE})')
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    maps, credit = _read('DungeonMaps.lua', MAPS_LEGEND, args.cache)
    dungeons, _ = _read('Dungeons.lua', DUNGEONS_LEGEND, args.cache)
    if maps is None or dungeons is None:
        log('build_dungeonmaps: without the ForeverDB files the written file stays as it is')
        return 0
    data, why = build(maps.get('dungeonMaps') or {}, dungeons.get('dungeons') or {}, load_facts(),
                      load_extra(), load_pulls(args.cache), load_ways())
    redrawn(data, load_client(), load_facts())
    dress(data, load_drawn())
    text = render(data, credit)
    old = None
    if os.path.exists(args.out):
        with open(args.out, encoding='utf-8') as fh:
            old = fh.read()
    floors = sum(len(d['floors']) for d in data.values())
    tiled = sum(1 for d in data.values() for f in d['floors'] if f[3])
    named = sum(1 for d in data.values() for b in d['boss'] if b[3])
    spots = sum(len(d['boss']) for d in data.values())
    print(f'build_dungeonmaps: {len(data)} instances, {floors} floors ({tiled} with tiles), {spots} boss spots '
          f'({named} named)')
    framed = sum(1 for d in data.values() for f in d['floors'] if f[4])
    seen = sum(1 for d in data.values() for b in d['boss'] if b[5:] == ('f',))
    print(f'  {framed} floors with their place in the world, {seen} boss spots seen in Forever')
    print('  %d ways in %d instances, %d passages' % (sum(len(d['ways']) for d in data.values()),
                                                      sum(1 for d in data.values() if d['ways']), sum(len(d['links']) for d in data.values())))
    print('  %d drawn maps of ours, %d of the game' % (sum(len(d.get('drawn') or {}) for d in data.values()),
                                                     sum(len(d['client']['floors']) for d in data.values() if d.get('client'))))
    for inst in sorted(why):
        print(f'  no map for {inst}: {why[inst]}')
    if old == text:
        print('DungeonMaps.lua is current')
        return 0
    with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(text)
    print('wrote ' + os.path.relpath(args.out, ROOT))
    return 0


if __name__ == '__main__':
    sys.exit(main())
