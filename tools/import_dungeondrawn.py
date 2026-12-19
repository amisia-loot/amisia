"""Writes tools/forever_dungeon_client.json (F-321, D-241): the maps the game itself has drawn of the old dungeons, where they
lie in the world, and what of ours stands on which of them. Run by hand when the ways or the places change;
tools/build_dungeonmaps.py reads only the checked-in JSON.

    python3 tools/import_dungeondrawn.py ROUTES [--out FILE]

ROUTES: the unpacked addon Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later), read as text, never run:
its Data/Floors.lua names the Forever client's drawn maps (the uiMap id, the twelve file data ids, the rectangle in the world,
the name in English and German). No picture is read or copied: the addon shows them by their file ids.

MAPS says the rest, looked up on the maps (2026-12-18: our bosses and ways laid over each of them): per instance its maps in
their order with the bosses that stand on each (their place in the order of the key) and the pieces of the way that run over
it: the number of the leg in tools/forever_dungeon_ways.json, alone or with the parts of the map it counts in (left, top,
right, bottom in percent). Where the way leaves one map for another both get a door. LEGS guards the numbers: an instance
whose ways have another count of legs stops the script.

Not here: the Wailing Caverns (the game's drawing is of a later version and lacks their eastern part) and Forever's new
dungeons (not drawn). Of the Sunken Temple only the main floor is drawn: the ways over its galleries are left out.
"""
import argparse
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'forever_dungeon_client.json')
WAYS = os.path.join(HERE, 'forever_dungeon_ways.json')
NEAR = 25           # yards two doors between the same maps lie apart at least
STEP = 2            # yards between the points a way is looked at where it changes its map
ALL = (0, 0, 100, 100)


def one(ui, key, bosses, legs):
    return {'ui': ui, 'bosses': {key: bosses}, 'legs': legs}


# the legs of each instance counted when MAPS was written
LEGS = {389: 5, 36: 9, 33: 4, 34: 5, 48: 11, 47: 8, 90: 2, 129: 6, 189: 15, 70: 8, 209: 10, 349: 8, 230: 28, 229: 22, 429: 35,
        289: 10, 329: 20, 109: 12}
# instance: its maps. Shadowfang Keep without a way: the one we have runs through its walls (build_dungeonmaps.py, MOST)
MAPS = {
    389: [one(213, 'rfc', range(1, 5), range(5))],
    36: [one(291, 'deadmines', range(1, 5), [0, 1, 2, (3, (0, 54.5, 100, 100))]),
         one(292, 'deadmines', range(5, 9), [(2, (0, 0, 100, 91)), 3, 4, 5, 6, 7, 8])],
    33: [one(310, 'sfk', [1, 4], []), one(311, 'sfk', [2, 3], []), one(316, 'sfk', [5], []),
         one(312, 'sfk', [], []), one(313, 'sfk', [6], []), one(314, 'sfk', [], []), one(315, 'sfk', [7, 8], [])],
    34: [one(225, 'stockade', range(1, 6), range(5))],
    48: [one(221, 'bfd', range(1, 5), [0, 1, 2, 3, 4, 5, (6, (0, 0, 100, 75))]),
         one(222, 'bfd', [6, 7], [4, 5, 6, 7, 8, (9, (0, 0, 47.5, 100), (47.5, 78.5, 100, 100)),
                                  (10, (0, 0, 47.5, 100), (47.5, 78.5, 100, 100))]),
         one(223, 'bfd', [5], [(9, (39.9, 0, 100, 64.5)), (10, (39.9, 0, 100, 64.5))])],
    47: [one(301, 'rfk', range(1, 7), range(8))],
    90: [one(226, 'gnomer', [1], []), one(227, 'gnomer', [2, 3], [0, 1]), one(228, 'gnomer', [4], []),
         one(229, 'gnomer', [5], [])],
    109: [one(220, 'st', range(1, 9), [0, 1, 2, 3, (6, (60, 52, 100, 100)), 7, 8, 9, 10, 11])],
    129: [one(300, 'rfd', range(1, 7), range(6))],
    189: [one(302, 'smgy', range(1, 4), 'smgy'), one(303, 'smlib', range(1, 4), 'smlib'), one(304, 'smarm', range(1, 4), 'smarm'),
          one(305, 'smcath', range(1, 5), 'smcath')],
    70: [one(230, 'ulda', range(1, 8), range(8)), one(231, 'ulda', [8], [(7, (40, 0, 100, 70))])],
    209: [one(219, 'zf', range(1, 10), range(10))],
    349: [one(280, 'mara', [1, 2, 4], [0, 1, 2, (3, (16, 0, 100, 100))]),
          one(281, 'mara', [3, 5, 6, 7, 8], [(3, (22, 2, 31, 100)), 4, 5, 6, 7])],
    230: [one(242, 'brd', [1, 2, 6, 7, 9, 10],
              [0, 1, 2, 3, 4, 6, (7, (0, 62, 100, 100)), (9, (58, 0, 100, 31.5)), 10, 11, 12,
               (13, (0, 50, 34, 100), (34, 58, 42, 100))]),
          one(243, 'brd', [3, 4, 5, 8, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
              [4, 5, 7, 8, (9, (55, 62, 100, 100)), (13, (42, 0, 100, 100), (34, 70, 42, 84.5))] + list(range(14, 28)))],
    229: [one(253, 'lbrs', [5], [(8, (0, 0, 48, 63)), 9]), one(252, 'lbrs', [1], [0, 1, 2, (8, (46, 62, 50, 100))]),
          one(250, 'lbrs', [3], [5, (6, (0, 0, 100, 68))]), one(251, 'lbrs', [2, 4], [3, (6, (0, 68, 100, 100)), 7, (8, (50, 0, 100, 100))]),
          one(254, 'lbrs', [6, 7, 8], [10, 11, 12, (13, (0, 61.5, 41, 100))]),
          one(255, 'lbrs', [9, 10], [(13, (0, 0, 100, 61.5), (41, 0, 100, 70))]),
          one(1002297, 'ubrs', range(1, 6), range(15, 21))],
    429: [one(239, 'dmeast', [1, 4], [0, 1, 2, 6, 7]), one(240, 'dmeast', [2, 3, 5, 6], [3, 4, 5, 8, 9, 10]),
          one(236, 'dmwest', [1, 2], [21, 22, 23, 25, 26, 27, 28, 31, 32]), one(237, 'dmwest', [3, 7], [24, 29, 30]),
          one(238, 'dmwest', [4, 5, 6], [33, 34]), one(235, 'dmnorth', range(1, 8), range(12, 20))],
    289: [one(306, 'scholo', [1], []), one(307, 'scholo', [4, 5], [(0, (0, 0, 100, 92.3)), (2, (0, 0, 100, 92.3)), (3, (0, 0, 64.5, 100))]),
          one(308, 'scholo', [2, 3, 8, 9, 10, 14], [3, 4, 5, (6, (0, 0, 100, 38))]),
          one(309, 'scholo', [6, 7, 11, 12, 13], [0, 1, 2, (6, (0, 23, 100, 100)), 7, 8, 9])],
    329: [one(317, 'strat', [1, 2, 3, 4, 5, 6, 7, 15, 16, 17, 18, 20], range(11)),
          one(318, 'strat', [8, 9, 10, 11, 12, 13, 14, 19], range(11, 20))],
}
# the entrance stands on the first map that holds it, but here: ours lies beside the drawn halls
NO_ENTRANCE = {229}
# doors no way tells: where two maps show the same stairs or room [north, west, map, to map] (both ways)
DOORS = {33: [(-183.6, 2257.5, 1, 2)], 70: [(64, 256, 1, 2)], 90: [(-615, 130, 1, 2), (-626.7, 368.6, 2, 3), (-793.4, 307, 3, 4)],
         289: [(202, 70, 1, 2)]}
NUMS = r'\{ (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}'


def floors(folder):
    """{uiMap id: {'client': [12 ids], 'world': [north and west from, to], 'n', 'de'}} of the addon's Data/Floors.lua."""
    with open(os.path.join(folder, 'Data', 'Floors.lua'), encoding='utf-8') as fh:
        text = fh.read()
    out = {}
    for m in re.finditer(r'^\t\[(\d+)\] = \{([^\n]*)\n\t\ttiles = \{([^}]*)\}', text, re.M):
        w = re.search(r'world = ' + NUMS, m.group(2))
        ids = [int(v) for v in re.findall(r'\d+', m.group(3))]
        if w and len(ids) == 12:
            n = re.search(r'\bname = "([^"]*)"', m.group(2)).group(1)
            de = re.search(r'\bnameDE = "([^"]*)"', m.group(2))
            out[int(m.group(1))] = {'client': ids, 'world': [float(v) for v in w.groups()], 'n': n, 'de': de.group(1) if de else n}
    return out


def percent(world, n, w):
    n0, w0, n1, w1 = world
    return (w1 - w) / (w1 - w0) * 100, (n1 - n) / (n1 - n0) * 100


def within(p, boxes):
    return any(b[0] <= p[0] <= b[2] and b[1] <= p[1] <= b[3] for b in boxes)


def fine(pts):
    """[(north, west, is a corner of the way)] of a leg, at most STEP yards apart."""
    ps = list(zip(pts[0::2], pts[1::2]))
    out = [(*ps[0], True)]
    for a, b in zip(ps, ps[1:]):
        n = max(1, math.ceil(math.dist(a, b) / STEP))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n, k == n) for k in range(1, n + 1)]
    return out


def pieces(leg, world, boxes):
    """The runs of a leg inside of the boxes of a map, [[(north, west), ...]]: its corners and where it enters and leaves."""
    out, run = [], []
    for i, (n, w, corner) in enumerate(fine(leg['pts'])):
        if within(percent(world, n, w), boxes):
            run.append((n, w, corner))
        elif run:
            out.append(run)
            run = []
    if run:
        out.append(run)
    return [[(round(n, 1), round(w, 1)) for k, (n, w, c) in enumerate(r) if c or k in (0, len(r) - 1)] for r in out if len(r) > 1]


def instance(inst, maps, way, drawn):
    legs = way['legs']
    if len(legs) != LEGS[inst]:
        raise SystemExit(f'{inst}: {len(legs)} legs, MAPS was written for {LEGS[inst]}: look at its maps again')
    out, on = [], []      # on: per map {leg: boxes}
    for m in maps:
        d = drawn[m['ui']]
        mine = [i for i, leg in enumerate(legs) if leg['key'] == m['legs']] if isinstance(m['legs'], str) else m['legs']
        on.append({(x[0] if isinstance(x, tuple) else x): (list(x[1:]) if isinstance(x, tuple) else [ALL]) for x in mine})
        ways = []
        for i, leg in enumerate(legs):
            for run in pieces(leg, d['world'], on[-1][i]) if i in on[-1] else []:
                ways.append({'leg': i + 1, 'key': leg['key'], 'enc': leg['enc'], 'pts': [v for p in run for v in p]})
        one_map = len(maps) == 1
        out.append({'ui': m['ui'], 'n': '' if one_map else d['n'], 'de': '' if one_map else d['de'], 'client': d['client'],
                    'world': d['world'], 'bosses': {k: list(v) for k, v in m['bosses'].items()}, 'ways': ways})
    # the doors: where the way of one key is on another map than a step before (on both for a while: in the middle of that)
    links, last, both = [], None, []

    def door(a, b, p):
        for x, y in ((a, b), (b, a)):
            if not any(k[2:] == [x, y] and math.dist(k[:2], p) < NEAR for k in links):
                links.append([round(p[0], 1), round(p[1], 1), x, y])
    for n, w, a, b in DOORS.get(inst, ()):
        door(a, b, (n, w))
    key, at = None, None
    for i, leg in enumerate(legs):
        if leg['key'] != key:
            key, last, both = leg['key'], None, []
        for n, w, _ in fine(leg['pts']):
            here = {k for k in range(len(maps)) if i in on[k] and within(percent(out[k]['world'], n, w), on[k][i])}
            if not here:
                continue
            if last is not None and last in here:
                if len(here) > 1:
                    both.append((n, w))
                else:
                    both = []
                at = (n, w)
                continue
            # a jump in the way (another part of the dungeon) is no door
            if last is not None and math.dist(at, (n, w)) < NEAR:
                door(last + 1, min(here) + 1, both[len(both) // 2] if both else (n, w))
            last, both, at = min(here), [], (n, w)
    return {'maps': out, 'links': links, 'ent': inst not in NO_ENTRANCE}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('routes', help='the unpacked addon Forever Dungeon Routes')
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    drawn = floors(args.routes)
    with open(WAYS, encoding='utf-8') as fh:
        ways = json.load(fh)['instances']
    got = {str(i): instance(i, m, ways[str(i)], drawn) for i, m in sorted(MAPS.items())}
    text = json.dumps({'_comment': 'Written by tools/import_dungeondrawn.py (F-321, D-241); do not edit. The maps the WoW Forever '
                       'client has drawn of the old dungeons (twelve file data ids each, no picture), their rectangle in the world '
                       '(least north, least west, most north, most west) and names from the data of Forever Dungeon Routes (Copyright '
                       '(c) 2026 Checkov23, GPL-3.0-or-later); the ways on them from tools/forever_dungeon_ways.json (EzWoW - Dungeon '
                       'Route Guide, GPL-3.0), cut to the maps; links: doors [north, west, map, to map].', 'instances': got},
                      ensure_ascii=False)
    # a line per map
    text = text.replace('{"ui":', '\n  {"ui":').replace('"links":', '\n  "links":').replace('}, "', '},\n "')
    with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(text + '\n')
    print(f'{len(got)} instances, {sum(len(i["maps"]) for i in got.values())} maps, '
          f'{sum(len(i["links"]) for i in got.values())} doors -> {os.path.relpath(args.out)}')
    for i, d in got.items():
        print(' ', i, [(m['ui'], len(m['ways'])) for m in d['maps']], [k[2:] for k in d['links']])
    return 0


if __name__ == '__main__':
    sys.exit(main())
