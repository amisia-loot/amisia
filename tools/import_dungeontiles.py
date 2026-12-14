"""Writes tools/forever_dungeon_tiles.json (F-290, D-218): the floors of the instances ForeverDB has no minimap tiles
for, from the data of the addon Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later). Run by hand when
a newer version of it is unpacked somewhere; tools/build_dungeonmaps.py reads only the checked-in JSON.

    python3 tools/import_dungeontiles.py FOLDER [--out FILE]      FOLDER: the unpacked addon (with its Data/)

Read, as text, never run: Data/Minimaps.lua (the Forever client's own minimap pictures by file data id, as rectangles of a
1002 x 668 map with the texture coordinates of their corners), Data/Floors.lua and Data/Pictures.lua (where that map lies
in the world, the floors' names), Data/DefaultRoutes.lua (only which floor a boss stands on, no place). Never its maps/
(another artist's pictures, all rights reserved) nor its tiles/ (copies of Blizzard's drawn maps): no picture is read.

Every picture is taken back to its true place: the texture coordinates of the visible part give the whole tile, the floor's
rectangle or frame the world place of its corners. A floor's tiles all have the same turn against north (or a quarter more),
so each floor is laid out along its tiles: they stay upright rectangles with q quarter turns, as ForeverDB's, and the floor
as a whole is turned by "a" degrees (0 for most). Terrain tiles are 533.33 yards on the game's grid and snap to it.

Written per instance map id: floors { n (English name), de (German), w, h (floor pixels), s (pixels per yard), x, y (world
north and west of the floor's top left corner), a (degrees the floor is turned clockwise against north up, left out when 0),
t ("fdid:x:y:w:h:q ..." in drawing order) } and level { encounter id: floor }, which of the floors a boss stands on.
"""
import argparse
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'forever_dungeon_tiles.json')
# instance map id -> its floors there (uiMap ids, or 1000000 + instance * 10 + level for its own), the order of ours
FLOORS = {
    33: (310, 311, 312, 313, 314, 315), 47: (301,), 209: (219,), 2959: (1029591, 1029592), 2970: (1029701, 1029702),
    2974: (1029741, 1029742, 1029743, 1029744, 1029745, 1029746), 2981: (1029811, 1029812, 1029813, 1029814), 2994: (1029941, 1029942),
    2998: (1029981,), 3001: (1030011,), 3039: (1030391,), 3052: (1030521,),
}
MAP_W, MAP_H = 1002, 668
GRID = 1600 / 3             # a terrain tile, yards
SCALE, MAX_PIXELS = 2, 2048   # pixels per yard, and the most a floor measures (as ForeverDB's floors)
NUM = r'(-?[\d.]+(?:e-?\d+)?)'
PART = re.compile(r'\{ (\d+), ' + ', '.join([NUM] * 13) + r' \}')
WORLD = r'world = \{ ' + ', '.join([NUM] * 4) + r' \}'


def text_of(folder, name):
    with open(os.path.join(folder, 'Data', name), encoding='utf-8') as fh:
        return fh.read()


def read_places(folder):
    """{floor: {'world': (min north, min west, max north, max west), 'frame': 6 numbers or None, 'n', 'de'}}."""
    out = {}
    for m in re.finditer(r'^\t\[(\d+)\] = (\{[^\n]*)', text_of(folder, 'Floors.lua'), re.M):
        out[int(m.group(1))] = m.group(2)
    for m in re.finditer(r'^DR\.Floors\[(\d+)\] = (\{.*?)\n(?=DR\.|\n|--)', text_of(folder, 'Pictures.lua'), re.M | re.S):
        out[int(m.group(1))] = m.group(2)
    places = {}
    for floor, body in out.items():
        w = re.search(WORLD, body)
        if not w:
            continue
        f = re.search(r'\bframe = \{ ([^}]*) \}', body)
        n, de = re.search(r'\bname = "([^"]*)"', body), re.search(r'\bnameDE = "([^"]*)"', body)
        places[floor] = {'world': tuple(map(float, w.groups())),
                         'frame': tuple(float(v) for v in f.group(1).split(',')) if f else None,
                         'n': n.group(1) if n else '', 'de': de.group(1) if de else ''}
    return places


def read_parts(folder):
    """({floor: parts}, {floor: (world, parts)}) of the map as drawn and of the same pictures north up."""
    drawn, north = {}, {}
    for m in re.finditer(r'^\t\[(\d+)\] = \{([^\n]*)\n(.*?)^\t\},', text_of(folder, 'Minimaps.lua'), re.M | re.S):
        parts = [tuple([int(p[0])] + [float(v) for v in p[1:]]) for p in PART.findall(m.group(3))]
        w = re.search(WORLD, m.group(2))
        if w:
            north[int(m.group(1))] = (tuple(map(float, w.groups())), parts)
        else:
            drawn[int(m.group(1))] = parts
    return drawn, north


def to_world(u, v, world, frame=None):
    """(north, west) of a point (u, v, 0..1) of a map over the rectangle world, or with the affine frame."""
    if frame:
        a, b, c, d, e, f = frame
        det = a * e - b * d
        return ((u - c) * e - b * (v - f)) / det, (a * (v - f) - (u - c) * d) / det
    return world[2] - v * (world[2] - world[0]), world[3] - u * (world[3] - world[1])


def whole_tile(part, world, frame=None):
    """(fdid, (east, south) of the texture's corners top left, top right, bottom left, level) of a part, extended from its
    visible rectangle to the whole texture. East and south are the world's, in yards (east = -west, south = -north)."""
    fdid, x, y, w, h, ulx, uly, llx, lly, urx, ury, _, _, level = part
    a, b, c, d = urx - ulx, llx - ulx, ury - uly, lly - uly
    det = a * d - b * c

    def corner(s, t):
        ds, dt = s - ulx, t - uly
        p, q = (d * ds - b * dt) / det, (a * dt - c * ds) / det
        n, west = to_world((x + p * w) / MAP_W, (y + q * h) / MAP_H, world, frame)
        return -west, -n
    return fdid, corner(0, 0), corner(1, 0), corner(0, 1), level


def turn_of(tiles):
    """The degrees the tiles of a floor are turned clockwise against north up, without whole quarters (-45..45)."""
    x = y = 0.0
    for _, tl, tr, _, _ in tiles:
        ang = 4 * math.atan2(tr[1] - tl[1], tr[0] - tl[0])
        size = math.hypot(tr[0] - tl[0], tr[1] - tl[1])
        x, y = x + size * math.cos(ang), y + size * math.sin(ang)
    deg = math.degrees(math.atan2(y, x)) / 4
    return 0.0 if abs(deg) < 0.05 else deg


def snap(v):
    """A tile's side in yards: the terrain grid or a power of two (the parts are rounded to hundredths of a pixel)."""
    if abs(v - GRID) < 6:
        return GRID
    p = 2 ** round(math.log2(v))
    if abs(v - p) > 0.03 * p:
        raise ValueError(f'a tile of {v:.2f} yards')
    return p


def lay_out(tiles, clip=None):
    """The floor {w, h, s, x, y, a, t} of whole tiles; clip (min north, min west, max north, max west) cuts a floor of
    terrain tiles, which reach far past the place."""
    th = math.radians(turn_of(tiles))
    cos, sin = math.cos(th), math.sin(th)

    def along(p):     # (east, south) -> along the floor's right and down
        return p[0] * cos + p[1] * sin, -p[0] * sin + p[1] * cos
    boxes = []
    for fdid, tl, tr, bl, level in tiles:
        w, h = snap(math.dist(tl, tr)), snap(math.dist(tl, bl))
        mid = along(((tr[0] + bl[0]) / 2, (tr[1] + bl[1]) / 2))
        p, r = along(tl), along(tr)
        turn = math.degrees(math.atan2(r[1] - p[1], r[0] - p[0])) / 90
        q = round(turn) % 4
        if abs(turn - round(turn)) * 90 > 1:
            raise ValueError(f'{fdid}: turned against the other tiles of its floor')
        if q % 2:
            w, h = h, w
        x, y = mid[0] - w / 2, mid[1] - h / 2
        if w == GRID:
            gx, gy = round(x / GRID) * GRID, round(y / GRID) * GRID
            if th or math.dist((x, y), (gx, gy)) > 1:
                raise ValueError(f'{fdid}: a terrain tile off the grid')
            x, y = gx, gy
        boxes.append((level, fdid, x, y, w, h, q))
    x0, y0 = min(b[2] for b in boxes), min(b[3] for b in boxes)
    x1, y1 = max(b[2] + b[4] for b in boxes), max(b[3] + b[5] for b in boxes)
    if clip and any(b[4] == GRID for b in boxes):
        x0, y0, x1, y1 = max(x0, -clip[3]), max(y0, -clip[2]), min(x1, -clip[1]), min(y1, -clip[0])
    s = round(min(SCALE, MAX_PIXELS / (x1 - x0), MAX_PIXELS / (y1 - y0)), 5)
    out, seen = [], set()
    for _, fdid, x, y, w, h, q in sorted(boxes, key=lambda b: b[0]):
        px, py = math.floor((x - x0) * s + 0.01), math.floor((y - y0) * s + 0.01)
        tok = '%d:%d:%d:%d:%d:%d' % (fdid, px, py, math.ceil((x - x0 + w) * s - 0.01) - px,
                                     math.ceil((y - y0 + h) * s - 0.01) - py, q)
        if tok not in seen:
            seen.add(tok)
            out.append(tok)
    east, south = x0 * cos - y0 * sin, x0 * sin + y0 * cos
    floor = {'w': math.ceil((x1 - x0) * s - 0.01), 'h': math.ceil((y1 - y0) * s - 0.01), 's': s,
             'x': round(-south, 2), 'y': round(-east, 2)}
    if th:
        floor['a'] = round(-math.degrees(th), 2)
    floor['t'] = ' '.join(out)
    return floor


def bare(world):
    """The floor of a rectangle of the world without tiles."""
    north, west = world[2] - world[0], world[3] - world[1]
    s = round(min(SCALE, MAX_PIXELS / north, MAX_PIXELS / west), 5)
    return {'w': math.ceil(west * s), 'h': math.ceil(north * s), 's': s, 'x': round(world[2], 2), 'y': round(world[3], 2), 't': ''}


def boss_levels(folder):
    """{encounter id: floor} of the boss stops of the default routes."""
    out = {}
    for m in re.finditer(r'\{kind="boss", floor=(\d+),[^\n]*?encounters=\{([\d, ]+)\}', text_of(folder, 'DefaultRoutes.lua')):
        for enc in m.group(2).split(','):
            out.setdefault(int(enc), int(m.group(1)))
    return out


def extract(folder):
    places, (drawn, north), levels = read_places(folder), read_parts(folder), boss_levels(folder)
    out = {}
    for inst, ids in FLOORS.items():
        floors = []
        for fid in ids:
            place = places[fid]
            if north.get(fid, (0, 0))[1]:     # already north up, so without the rounding of the turned texture coordinates
                world, parts = north[fid]
                tiles = [whole_tile(p, world) for p in parts]
            elif drawn.get(fid):
                world = place['world']
                tiles = [whole_tile(p, world, place['frame']) for p in drawn[fid]]
            else:
                # a floor the client has no minimap picture of: its place alone, for the bosses and the way (F-308)
                floors.append({'n': place['n'], 'de': place['de'], **bare(place['world'])})
                continue
            floors.append({'n': place['n'], 'de': place['de'], **lay_out(tiles, world)})
        r = {'floors': floors}
        level = {str(e): ids.index(f) + 1 for e, f in sorted(levels.items()) if f in ids}
        if len(ids) > 1:
            r['level'] = level
        out[str(inst)] = r
    return out


def version_of(folder):
    toc = [f for f in sorted(os.listdir(folder)) if f.endswith('.toc')][0]
    with open(os.path.join(folder, toc), encoding='utf-8') as fh:
        head = fh.read()
    if not re.search(r'^## X-License: GPL-3\.0-or-later\s*$', head, re.M):
        raise SystemExit(f'{toc}: another licence than GPL-3.0-or-later: look at it first (D-157)')
    return re.search(r'^## Version: (\S+)', head, re.M).group(1)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('folder')
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    data = {
        '_source': 'Forever Dungeon Routes ' + version_of(args.folder) + ', Copyright (c) 2026 Checkov23, '
                   'https://github.com/Checkov23/ForeverDungeonRoutes: Data/Minimaps.lua, Data/Floors.lua, '
                   'Data/Pictures.lua, Data/DefaultRoutes.lua (only the floor of a boss)',
        '_licence': 'GPL-3.0-or-later (data only; its folders maps/ and tiles/ are not under the GPL and not used)',
        '_changes': 'written by tools/import_dungeontiles.py: whole tiles at their place in the world, laid out in floor '
                    'pixels; the format is described there',
        'instances': extract(args.folder),
    }
    with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1)
        fh.write('\n')
    for inst, r in data['instances'].items():
        print(inst, '; '.join(f"{f['n']} {f['w']}x{f['h']} s {f['s']} a {f.get('a', 0)} ({len(f['t'].split())} tiles)"
                              for f in r['floors']))
    print('wrote ' + args.out)
    return 0


if __name__ == '__main__':
    sys.exit(main())
