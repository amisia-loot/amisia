"""Writes tools/forever_dungeon_ways.json (F-308, D-232): the ways through the dungeons and raids, boss by boss, where the
bosses of the newest ones stand, their entrances and the passages between floors, from the data of two addons under the
GPL. Run by hand when newer versions are unpacked somewhere; tools/build_dungeonmaps.py reads only the checked-in JSON.

    python3 tools/import_dungeonways.py ROUTES GUIDE [--out FILE]

ROUTES: the unpacked addon Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later): the raids and Forever's
new dungeons (NEW). Its routes of the old dungeons are traced from another site's walkthrough maps and not read.
GUIDE: the unpacked addon EzWoW - Dungeon Route Guide (GPL-3.0): the ways of the old dungeons, which it computes over the
floors of its own minimap pictures; their marks come from CMaNGOS classic-db (GPL-3.0).

Both are read as text, never run, and no picture is read. Every point goes to the world (north and west in yards):
ROUTES' through the rectangle or frame of its floor (tools/import_dungeontiles.py), GUIDE's through the page's world matrix,
else through the places both know (its quest marks carry their world place, its bosses our spots' one): a page north up
with one scale, the fit most of them agree on within FIT pixels. A page without such a fit is left out and named.

Written per instance map id: legs [ { key (the dungeon), enc (the encounter it leads to, 0: no boss), src ("R"/"G"),
pts [north, west, ...], floor (ours, 1..n; left out: the builder finds it) } ] in their order, spots { encounter:
[north, west, floor or 0, "?" where the source says the place is a guess, "c" Classic data of GUIDE] }, ent [north, west, floor or 0] and links
[ [north, west, floor, to floor] ].
"""
import argparse
import itertools
import json
import math
import os
import re
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import build_dungeonmaps as maps  # noqa: E402
import import_dungeontiles as tiles  # noqa: E402

OUT = os.path.join(HERE, 'forever_dungeon_ways.json')
# ROUTES: its dungeon -> (our key, instance)
NEW = {'hallofthanes': ('thanes', 3065), 'ruinsoflordaeron': ('lordaeron', 2999), 'excavationsite': ('excavation', 2998),
       'dalaran': ('dalaran', 2959), 'drownedcity': ('drowned', 2970), 'kroldok': ('kroldok', 3039),
       'alcazprison': ('alcaz', 2994), 'blackmawhold': ('blackmaw', 2974), 'shapersterrace': ('shaper', 3001),
       'barrowdeeps': ('barrow', 3052), 'hyjalsummit': ('hyjal', 2981), 'onyxia': ('onyxia', 249)}
# GUIDE: its dungeon -> our key
OLD = {'rfc': 'rfc', 'wc': 'wc', 'dm': 'deadmines', 'sfk': 'sfk', 'bfd': 'bfd', 'stocks': 'stockade', 'gnomer': 'gnomer',
       'rfk': 'rfk', 'rfd': 'rfd', 'ulda': 'ulda', 'smgy': 'smgy', 'smlib': 'smlib', 'smarm': 'smarm', 'smcath': 'smcath',
       'zf': 'zf', 'stratlive': 'strat', 'stratud': 'strat', 'mara': 'mara', 'brd': 'brd', 'st': 'st', 'lbrs': 'lbrs',
       'ubrs': 'ubrs', 'scholo': 'scholo', 'dmeast': 'dmeast', 'dmnorth': 'dmnorth',
       'dmwest': 'dmwest'}
NEAR = 40           # yards a way may pass beside the boss it leads to
THIN = 1.5          # yards a left out point may lie beside the line
FIT = 8             # pixels a common place may be off
STRAIGHT = 0.05     # every page is drawn north up: a fit turned more than this slope is none
ENOUGH = 4          # common places a page's fit needs
NUMS = r'-?[\d.]+(?:e-?\d+)?'


def thin(pts, eps=THIN):
    """The points of a line without those that lie within eps of it (Douglas-Peucker)."""
    if len(pts) < 3:
        return pts
    (ax, ay), (bx, by) = pts[0], pts[-1]
    length = math.hypot(bx - ax, by - ay)
    best, at = 0, 0
    for i, (x, y) in enumerate(pts[1:-1], 1):
        d = abs((bx - ax) * (ay - y) - (ax - x) * (by - ay)) / length if length else math.hypot(x - ax, y - ay)
        if d > best:
            best, at = d, i
    if best <= eps:
        return [pts[0], pts[-1]]
    return thin(pts[:at + 1], eps)[:-1] + thin(pts[at:], eps)


def cut_at(pts, stops):
    """A line cut where it passes the stops [((north, west), encounter)]: [(encounter or None, points)], the last piece with
    None. A stop more than NEAR beside it, or one at the very start of a piece, cuts nothing."""
    hits = []
    for at, enc in stops:
        best = None
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            dx, dy = b[0] - a[0], b[1] - a[1]
            length = dx * dx + dy * dy
            t = max(0, min(1, ((at[0] - a[0]) * dx + (at[1] - a[1]) * dy) / length)) if length else 0
            p = (a[0] + dx * t, a[1] + dy * t)
            if best is None or math.dist(p, at) < best[0]:
                best = (math.dist(p, at), i + t, p)
        if best and best[0] <= NEAR:
            hits.append((best[1], best[2], enc))
    out, gone, start = [], 0, pts[0]
    for pos, p, enc in sorted(hits):
        piece = [start] + [pts[k] for k in range(len(pts)) if gone < k < pos] + [p]
        if sum(map(math.dist, piece, piece[1:])) > THIN:
            out.append((enc, piece))
            gone, start = pos, p
    rest = [start] + [pts[k] for k in range(len(pts)) if k > gone]
    if sum(map(math.dist, rest, rest[1:])) > THIN:
        out.append((None, rest))
    return out


def flat(pts):
    out = []
    for p in pts:
        q = (round(p[0]), round(p[1]))
        if not out or out[-2:] != list(q):
            out += q
    return out


def pairs(text):
    v = [float(x) for x in re.findall(NUMS, text)]
    return list(zip(v[0::2], v[1::2]))


# ---------------------------------------------------------------- ROUTES
def blocks(text, start, end):
    i = text.find(start)
    return text[i:text.index(end, i)] if i >= 0 else ''


def read_routes(folder):
    places, text = tiles.read_places(folder), tiles.text_of(folder, 'DefaultRoutes.lua')
    out = {}
    for m in re.finditer(r'^DR\.DefaultRoutes\["(\w+)"\] = \{\n(.*?)^\}', text, re.S | re.M):
        if m.group(1) not in NEW:
            continue
        key, inst = NEW[m.group(1)]
        body = m.group(2)
        # a dungeon with several routes: the first
        body = body.split('\n}, {', 1)[0]
        ours = {f: i for i, f in enumerate(tiles.FLOORS.get(inst) or (), 1)}

        def world(fid, x, y):
            p = places[fid]
            return tiles.to_world(x, y, p['world'], p['frame'])
        r = {'legs': [], 'spots': {}, 'links': []}
        stops = []
        for s in re.finditer(r'\{kind="(\w+)", floor=(\d+), x=([\d.]+), y=([\d.]+),([^\n]*)', blocks(body, '  stops = {', '\n  }')):
            enc = re.search(r'encounters=\{([\d, ]+)\}', s.group(5))
            fid = int(s.group(2))
            if fid not in places:
                continue
            at = world(fid, float(s.group(3)), float(s.group(4)))
            encs = [int(e) for e in enc.group(1).split(',')] if enc else []
            stops.append((fid, at, encs[0] if encs else 0))
            guess = 'exact place is not known' in s.group(5) or 'How you get' in s.group(5)
            for e in encs:
                r['spots'][str(e)] = [round(at[0]), round(at[1]), ours.get(fid, 0)] + (['?'] if guess else [])
        legs = []
        for p in re.finditer(r'\{kind="(\w+)", floor=(\d+),([^\n]*?)pts=\{([^}]*)\}', blocks(body, '  paths = {', '\n  }')):
            fid = int(p.group(2))
            if fid in places:
                wing = re.search(r'wing=(\d+)', p.group(3))
                legs.append((fid, wing.group(1) if wing else '', [world(fid, *q) for q in pairs(p.group(4))]))
        cut = []
        for fid, wing, pts in legs:
            # the stops of this floor the way passes, each at its nearest point
            cut += [[fid, wing, enc, piece] for enc, piece in cut_at(pts, [(at, enc) for f, at, enc in stops if f == fid])]
        # the rest of a floor's way leads to the next boss of the next floor (of the same wing)
        for i, c in enumerate(cut):
            if c[2] is None:
                c[2] = next((d[2] for d in cut[i + 1:] if d[2] and d[1] in ('', c[1])), 0)
        for fid, _, enc, pts in cut:
            leg = {'key': key, 'enc': enc, 'src': 'R', 'pts': flat(thin(pts))}
            if fid in ours:
                leg['floor'] = ours[fid]
            else:
                leg['page'] = f'{key}/{fid}'
            if len(leg['pts']) >= 4:
                r['legs'].append(leg)
        for s in re.finditer(r'\{floor=(\d+), x=([\d.]+), y=([\d.]+), to=(\d+)', blocks(body, '  links = {', '\n  }')):
            a, b = int(s.group(1)), int(s.group(4))
            if a in ours and b in ours:
                at = world(a, float(s.group(2)), float(s.group(3)))
                r['links'].append([round(at[0]), round(at[1]), ours[a], ours[b]])
        if legs:
            fid, _, pts = legs[0]
            r['ent'] = [round(pts[0][0]), round(pts[0][1]), ours.get(fid, 0)]
        out[inst] = r
    return out


# ---------------------------------------------------------------- GUIDE
def balanced(text, i):
    """The {...} of text that begins at or after i."""
    i = text.index('{', i)
    depth = 0
    for j in range(i, len(text)):
        depth += text[j] == '{'
        depth -= text[j] == '}'
        if not depth:
            return text[i:j + 1]
    raise ValueError('no end')


def read_guide(folder):
    """{dungeon: {'pages': {page: matrix or None}, 'steps': {id: (page, x, y)}, 'npc': {id: [npc]}, 'legs': [(step, page,
    points)], 'marks': {page: [((x, y), (north, west))]}}}"""
    def text_of(name):
        with open(os.path.join(folder, 'Data', name), encoding='utf-8') as fh:
            return fh.read()
    ways, pics, facts = text_of('RoutePaths.lua'), text_of('MinimapData.lua'), text_of('DungeonData.lua')
    ways, quests = ways.split('ns.RoutePathsLayered', 1)
    out = {}
    for d in OLD:
        g = {'pages': {}, 'steps': {}, 'npc': {}, 'legs': [], 'marks': {}}
        m = re.search(r'^  \["%s"\] = ' % re.escape(d), ways, re.M)
        body = balanced(ways, m.end()) if m else ''
        for leg in re.finditer(r'to ?= ?"(\w+)", ?page ?= ?"(\w+)", ?pts ?= ?\{([^}]*)\}', body):
            g['legs'].append((leg.group(1), leg.group(2), pairs(leg.group(3))))
        m = re.search(r'\["%s"\]=(?=\{\["pages"\])' % re.escape(d), pics)
        body = balanced(pics, m.end()) if m else '{}'
        head = body.split('["steps"]', 1)[0]
        for p in re.finditer(r'\{\["key"\]="(\w+)"', head):
            page = balanced(head, p.start())
            w = re.search(r'\["world"\]=\{\["map"\]=\d+,\["matrix"\]=\{([^}]*)\},\["offset"\]=\{([^}]*)\}', page)
            g['pages'][p.group(1)] = [float(v) for v in (w.group(1) + ',' + w.group(2)).split(',')] if w else None
        for s in re.finditer(r'\["(s\d+)"\]=\{\["page"\]="(\w+)",\["pos"\]=\{([^}]*)\}', body):
            g['steps'][s.group(1)] = (s.group(2), *pairs(s.group(3))[0])
        m = re.search(r'^    key = "%s",' % re.escape(d), facts, re.M)
        body = facts[m.start():]
        for s in re.finditer(r'\{ id = "(s\d+)",([^\n]*)', body[:body.find('\n  },\n', 1) if '\n  },\n' in body else None]):
            n = re.search(r'npc = \{([\d, ]*)\}', s.group(2))
            g['npc'].setdefault(s.group(1), [int(v) for v in re.findall(r'\d+', n.group(1))] if n else [])
        m = re.search(r'^  \["%s"\] = ' % re.escape(d), quests, re.M)
        body = balanced(quests, m.end()) if m else ''
        for s in re.finditer(r'page="(\w+)",pos=\{([^}]*)\},p3=\{([^}]*)\}', body):
            w = [float(v) for v in s.group(3).split(',')]
            # its places are the building's own, which stands turned round in the world
            g['marks'].setdefault(s.group(1), []).append((pairs(s.group(2))[0], (-w[0], -w[1])))
        out[d] = g
    return out


def fit(marks):
    """The page's matrix from places both know, a turn, one scale and a shift: the one the most of them agree on, and how
    many; as GUIDE's own frames it maps (north, west) to (x, y)."""
    marks = sorted(set(marks))
    page = [complex(*p) for p, _ in marks]
    land = [complex(-w[1], -w[0]) for _, w in marks]      # east, south: as a page north up
    best = (0, 0, None)
    for i, j in itertools.combinations(range(len(marks)), 2):
        if abs(land[i] - land[j]) < 20:
            continue
        turn = (page[i] - page[j]) / (land[i] - land[j])
        if not 0.4 < abs(turn) < 4 or turn.real < 0 or abs(turn.imag) > STRAIGHT * turn.real:
            continue
        shift = ((page[i] - turn * land[i]) + (page[j] - turn * land[j])) / 2
        off = [abs(p - turn * q - shift) for p, q in zip(page, land)]
        good = [o for o in off if o <= FIT]
        if (len(good), -sum(good)) > best[:2]:
            c, d = turn.real, turn.imag
            # x = c * east - d * south, y = d * east + c * south
            best = (len(good), -sum(good), [d, -c, -c, -d, shift.real, shift.imag])
    return best[2], best[0], len(marks)


def to_world(m, x, y):
    a, b, c, d, e, f = m
    det = a * d - b * c
    return (d * (x - e) - b * (y - f)) / det, (a * (y - f) - c * (x - e)) / det


def guide_ways(folder, facts, ours):
    """The legs of the old dungeons in the world. facts: DungeonData's; ours: build_dungeonmaps.build()'s instances
    (their boss spots are the places both know)."""
    by_key = {f['key']: f for f in facts}
    out = {}
    for d, g in read_guide(folder).items():
        fact = by_key.get(OLD[d])
        if not fact or not fact.get('inst'):
            print(f'  {d}: no dungeon "{OLD[d]}" of ours')
            continue
        inst, encs = int(fact['inst']), {}
        spot = {}
        for f in (x for x in facts if x.get('inst') == inst):
            for i, npc in enumerate(f.get('npcs') or []):
                if i < len(f.get('enc') or []):
                    encs[npc] = (f['key'], f['enc'][i])
            for b in (ours.get(inst) or {}).get('boss') or []:
                if b[3] == f['key']:
                    fl = ours[inst]['floors'][b[0] - 1]
                    if fl[4]:
                        spot[(f['key'], f['enc'][b[4] - 1])] = maps.to_world(fl[4], b[1] / 100 * fl[1], b[2] / 100 * fl[2])
        who = {s: next((encs[n] for n in npcs if n in encs), None) for s, npcs in g['npc'].items()}
        for s, (page, x, y) in g['steps'].items():
            if who.get(s) in spot:
                g['marks'].setdefault(page, []).append(((x, y), spot[who[s]]))
        legs = []
        for page in dict.fromkeys(p for _, p, _ in g['legs']):
            m, how = g['pages'].get(page), 'its own frame'
            if not m:
                m, n, of = fit(g['marks'].get(page) or [])
                how = f'{n} of {of} marks' if m else None
                # two marks fit any turn and scale
                if m and n < ENOUGH:
                    m, how = None, None
                elif m:
                    how += ' (scale %.2f, turned %.0f)' % (math.hypot(m[0], m[1]), math.degrees(math.atan2(m[0], -m[1])))
            print(f'  {d}/{page}: ' + (how or f'no fit ({len(g["marks"].get(page) or [])} marks), left out'))
            g['pages'][page] = m
        for step, page, pts in g['legs']:
            m = g['pages'].get(page)
            if m:
                w = who.get(step)
                leg = {'key': w[0] if w else fact['key'], 'enc': w[1] if w else 0, 'src': 'G', 'page': d + '/' + page,
                       'pts': flat(thin([to_world(m, x, y) for x, y in pts]))}
                if len(leg['pts']) >= 4:
                    legs.append(leg)
        r = out.setdefault(inst, {'legs': [], 'spots': {}})
        r['legs'] += legs
        # a boss our map has no place of
        for s, (page, x, y) in g['steps'].items():
            m = g['pages'].get(page)
            if m and who.get(s) and who[s] not in spot:
                at = to_world(m, x, y)
                r['spots'].setdefault(str(who[s][1]), [round(at[0]), round(at[1]), 0, 'c'])
    return out


def toc(folder, licence):
    name = [f for f in sorted(os.listdir(folder)) if f.endswith('.toc')][0]
    with open(os.path.join(folder, name), encoding='utf-8') as fh:
        head = fh.read()
    if not re.search(r'^## X-License: ' + licence + r'\s*$', head, re.M):
        raise SystemExit(f'{name}: another licence than {licence}: look at it first (D-157)')
    return re.search(r'^## Version: (\S+)', head, re.M).group(1)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('routes')
    ap.add_argument('guide')
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    v1, v2 = toc(args.routes, r'GPL-3\.0-or-later'), toc(args.guide, r'GPL-3\.0')
    facts = maps.load_facts()
    ours = maps.built()
    data = {i: r for i, r in read_routes(args.routes).items()}
    for inst, r in guide_ways(args.guide, facts, ours).items():
        data[inst] = r
    text = {
        '_source': [f'Forever Dungeon Routes {v1}, Copyright (c) 2026 Checkov23, https://github.com/Checkov23/ForeverDungeonRoutes '
                    '(GPL-3.0-or-later): Data/DefaultRoutes.lua, only the raids and the new dungeons',
                    f'EzWoW - Dungeon Route Guide {v2} (GPL-3.0), https://www.curseforge.com/wow/addons/dungeonrouteguide: '
                    'Data/RoutePaths.lua, Data/MinimapData.lua, Data/DungeonData.lua; its marks from CMaNGOS classic-db (GPL-3.0)'],
        '_changes': 'written by tools/import_dungeonways.py: world yards, cut at the bosses, thinned; the format is described there',
        'instances': {str(i): data[i] for i in sorted(data)},
    }
    with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
        # one leg per line
        fh.write(re.sub(r'\[\s+((?:-?[\d.]+|"[?c]"),?\s*)+\]', lambda m: re.sub(r'\s+', ' ', m.group(0)).replace('[ ', '[').replace(' ]', ']'),
                        json.dumps(text, ensure_ascii=False, indent=1)) + '\n')
    for i, r in text['instances'].items():
        print(i, len(r['legs']), 'legs,', sum(1 for x in r['legs'] if x['enc']), 'to a boss,', len(r.get('spots') or {}), 'spots,',
              len(r.get('links') or []), 'passages')
    print('wrote ' + args.out)
    return 0


if __name__ == '__main__':
    sys.exit(main())
