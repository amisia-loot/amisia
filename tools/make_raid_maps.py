"""Draws the maps of the Forever raids the client has no picture of into Amisia_Dungeons/Media/Maps/<name>.blp (F-320,
D-240): parchment with a torn rim, the halls in the colours of their rooms cut into darker rock, water, a compass rose
and an empty banner (the addon writes the title and the rooms' names over it, in the player's language).

    ~/.venvs/amisia/bin/python tools/make_raid_maps.py FOLDER [--only NAME ...] [--png DIR]

FOLDER: the unpacked addon Forever Dungeon Routes (Copyright (c) 2026 Checkov23, GPL-3.0-or-later). Read are only the five
pictures of SOURCES in its maps/: its maps/CREDITS.txt names them as "this addon's own drawings, made from the floors in
the game's files", under the GNU GPL of that addon. Every other picture there belongs to another artist (all rights
reserved) and is never opened (D-218, D-240). Changed for Amisia: only the halls' shapes and the lines in them are taken,
at twice the size; the ground, the rock, the colours, the rose and the banner are drawn here, its lettering is cut out.

Run by hand. Where a picture lies in the world and where its rooms' names stand: tools/forever_dungeon_drawn.json. A map is
W x H, packed into a TEX_W x TEX_H texture, half of it for a plain one (tex; BLP2, DXT1, all mip levels; the addon
stretches it back). No fine grain: it is what would make the files large. Needs Pillow.
"""
import argparse
import math
import os
import random
from concurrent.futures import ProcessPoolExecutor

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from make_raid_art import blp

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), 'Amisia_Dungeons', 'Media', 'Maps')
W, H = 2048, 1366               # the map as drawn
SW, SH = 1024, 683              # the part of the source picture that holds its map
TEX_W, TEX_H = 2048, 1024
EDGE = (26, 19, 12)             # round the parchment: the addon's ground behind a drawn map (T.DMAP.DRAWN_BG)
FLOOR = (216, 204, 168)         # the source's plain floor
SAND, GOLD, GREEN, TEAL = (228, 208, 160), (236, 196, 92), (150, 196, 104), (104, 196, 180)
VIOLET, RED, BLUE, SNOW = (186, 146, 206), (222, 124, 96), (118, 160, 214), (214, 226, 232)

# name: the source picture; seed of the ground's noise; rooms { colour, [(x, y share of the map, half width, half height in
# map pixels)] } (a place takes the nearest room's colour, fading over reach); in source pixels cut: its lettering, plain:
# gaps in the passages and lettering on a floor, painted over with plain floor; land: one closed piece of land with a round
# rim, not halls; small: pieces of fewer source pixels are no floor; rose: the compass rose's middle and radius;
# tex: the share of TEX_W x TEX_H its texture has
SOURCES = {
    'barrow': dict(
        file='barrowdeeps.blp', seed=3, rose=(250, 1090, 120),
        rooms=[
            (GREEN, [(0.4284, 0.3267, 60, 60), (0.3453, 0.3, 60, 60), (0.3229, 0.3877, 60, 60), (0.25, 0.29, 40, 40)]),
            (VIOLET, [(0.4376, 0.2482, 40, 40)]),
            (TEAL, [(0.49, 0.34, 30, 40), (0.505, 0.40, 20, 20)]),
            (BLUE, [(0.39, 0.5, 60, 40), (0.345, 0.58, 60, 50), (0.28, 0.69, 60, 50)]),
            (VIOLET, [(0.5525, 0.53, 60, 60), (0.50, 0.53, 40, 50)]),
            (GOLD, [(0.4409, 0.8132, 50, 50), (0.4579, 0.67, 50, 50), (0.4913, 0.7844, 40, 40), (0.415, 0.65, 30, 40),
                    (0.49, 0.91, 40, 20)]),
            (RED, [(0.5695, 0.766, 40, 40), (0.6015, 0.3991, 40, 40)]),
            (TEAL, [(0.6626, 0.5289, 70, 70)]),
            (SAND, [(0.605, 0.529, 20, 60), (0.66, 0.64, 20, 40), (0.66, 0.42, 20, 40), (0.72, 0.52, 20, 20),
                    (0.75, 0.27, 20, 50), (0.75, 0.46, 20, 40)]),
            (BLUE, [(0.6072, 0.6594, 40, 40)]),
            (VIOLET, [(0.7491, 0.3646, 50, 50)]),
            (GREEN, [(0.7492, 0.1765, 50, 50)]),
        ],
        plain=((763, 208, 771, 225), (763, 266, 771, 283), (675, 304, 682, 321), (675, 400, 682, 415),
               (716, 357, 734, 364), (594, 352, 611, 370), (281, 232, 284, 248)),
        cut=((232, 136, 368, 160), (480, 152, 632, 176), (542, 200, 682, 238), (222, 352, 347, 390), (262, 536, 411, 556),
             (728, 376, 856, 414), (694, 446, 792, 482), (612, 502, 700, 540), (800, 98, 900, 136), (794, 158, 920, 196),
             (803, 226, 912, 264))),
    'hyjal': dict(
        file='hyjalsummit.blp', seed=11, rose=(1760, 1080, 120), land=True, small=3000,
        rooms=[(GREEN, [(0.62, 0.5, 420, 160), (0.45, 0.3, 200, 200)]), (SNOW, [(0.30, 0.80, 220, 240)])],
        cut=((140, 424, 250, 464), (750, 406, 862, 446))),
    'hyjal_undergrove': dict(
        file='hyjalsummit_undergrove.blp', seed=17, rose=(250, 1090, 120),
        rooms=[(SAND, [(0.5, 0.5, 400, 300)]), (VIOLET, [(0.7495, 0.7349, 110, 110)])],
        cut=((76, 246, 200, 286), (474, 510, 566, 548), (692, 570, 860, 590))),
    'hyjal_rootspire': dict(
        file='hyjalsummit_rootspire.blp', seed=23, tex=0.5, rose=(260, 1130, 110),
        rooms=[(GREEN, [(0.35, 0.52, 330, 300)]), (GOLD, [(0.87, 0.55, 110, 110)])],
        plain=((405, 228, 498, 247), (384, 247, 521, 266))),
    'hyjal_pinnacle': dict(
        file='hyjalsummit_pinnacle.blp', seed=29, tex=0.5, rose=(250, 1090, 120), reach=330,
        rooms=[(TEAL, [(0.5, 0.565, 1, 1)]),
               (GREEN, [(0.5, 0.28, 260, 1), (0.5, 0.86, 260, 1), (0.3, 0.565, 1, 160), (0.7, 0.565, 1, 160)])]),
}


# ---------------------------------------------------------------- helpers on masks (L pictures, 0 or 255)
def soft(img, r):
    return img.filter(ImageFilter.GaussianBlur(r))


def hard(mask):
    return mask.point(lambda v: 255 if v >= 128 else 0)


def _steps(mask, r, f):
    while r > 0:
        k = min(r, 7)
        mask, r = mask.filter(f(2 * k + 1)), r - k
    return mask


def grow(mask, r):
    return _steps(mask, r, ImageFilter.MaxFilter)


def shrink(mask, r):
    return _steps(mask, r, ImageFilter.MinFilter)


def times(mask, k):
    """The mask at k / 255 of its strength."""
    return mask.point(lambda v: v * k // 255)


def lay(img, mask, color):
    """The colour on img where the mask says so."""
    img.paste(Image.new('RGB', img.size, color), (0, 0), mask)


def toned(img, color):
    return ImageChops.multiply(img, Image.new('RGB', img.size, color))


def noise(cells, seed):
    """Cloudy grey W x H: one layer of random dots per cell size, the finer ones over the coarser."""
    out = None
    for i, cell in enumerate(cells):
        rnd, w, h = random.Random(seed + i), W // cell + 2, H // cell + 2
        dots = Image.frombytes('L', (w, h), bytes(rnd.randint(0, 255) for _ in range(w * h))).resize((W, H), Image.BICUBIC)
        out = dots if out is None else Image.blend(out, dots, 0.42)
    return out


# ---------------------------------------------------------------- reading the source picture
def pieces(mask, small):
    """The connected pieces of the mask of at least small pixels (what is smaller is lettering or a speck)."""
    w, h = mask.size
    px, seen, out = mask.tobytes(), bytearray(w * h), bytearray(w * h)
    for start in range(w * h):
        if px[start] < 128 or seen[start]:
            continue
        stack, piece = [start], []
        seen[start] = 1
        while stack:
            at = stack.pop()
            piece.append(at)
            x = at % w
            for n in ((at + 1) if x < w - 1 else -1, (at - 1) if x else -1, at + w, at - w):
                if 0 <= n < w * h and not seen[n] and px[n] >= 128:
                    seen[n] = 1
                    stack.append(n)
        if len(piece) >= small:
            for at in piece:
                out[at] = 255
    return Image.frombytes('L', (w, h), bytes(out))


def closed(mask):
    """The mask with its holes filled."""
    o = mask.copy()
    ImageDraw.floodfill(o, (0, 0), 128)
    return o.point(lambda v: 0 if v == 128 else 255)


def shapes(src, cut, small, land):
    """(floor, water): masks of the source picture. Its floor is pale and hardly coloured, its water bluish, its parchment
    and rock neither."""
    r, _g, b = src.split()
    pale = ImageChops.multiply(r.point(lambda v: 255 if v >= 196 else 0),
                               ImageChops.subtract(r, b).point(lambda v: 255 if v <= 60 else 0))
    water = ImageChops.multiply(ImageChops.subtract(b, r, 1, 128).point(lambda v: 255 if v >= 126 else 0),
                                r.point(lambda v: 255 if v >= 60 else 0)).filter(ImageFilter.MedianFilter(5))
    floor = ImageChops.lighter(pale, water)
    d = ImageDraw.Draw(floor)
    for box in ((0, 0, SW, 84 if land else 82),) + tuple(cut):   # the source's own banner and lettering
        d.rectangle(box, fill=0)
    r = 7 if land else 2
    floor = shrink(grow(floor, r), r)
    if land:
        floor = hard(soft(hard(soft(closed(floor), 7)), 3.5))
    floor = pieces(floor, small)
    if land:
        floor = closed(floor)
    return floor, ImageChops.multiply(water, floor)


# ---------------------------------------------------------------- drawing
def parchment(seed):
    n = noise((520, 260, 130, 66), seed).point(lambda v: max(0, min(255, int((v - 128) * 1.5 + 150))))
    p = Image.composite(Image.new('RGB', (W, H), (214, 182, 122)), Image.new('RGB', (W, H), (150, 118, 66)), n)
    warm = noise((520, 240), seed + 50).point(lambda v: max(0, min(255, (v - 140) * 3)) * 110 // 255)
    return Image.composite(toned(p, (255, 214, 150)), p, warm)


def torn(seed):
    """The parchment's sheet, its rim torn."""
    d = Image.new('L', (W, H), 0)
    ImageDraw.Draw(d).rectangle((34, 34, W - 35, H - 35), fill=255)
    return hard(ImageChops.add(soft(d, 16), noise((70, 26, 9), seed + 99), 1, -128))


def colours(rooms, reach):
    """The floor's colour everywhere: the nearest room's, fading to sand over reach pixels."""
    k = 8
    img = Image.new('RGB', (W // k, H // k), SAND)
    px = img.load()
    boxes = [(c, x * W, y * H, w, h) for c, list_ in rooms for x, y, w, h in list_]
    for y in range(H // k):
        for x in range(W // k):
            far, c = min((math.hypot(max(0, abs(x * k - bx) - bw), max(0, abs(y * k - by) - bh)), c)
                         for c, bx, by, bw, bh in boxes)
            a = max(0, 1 - far / reach) * 0.62
            px[x, y] = tuple(int(SAND[i] + (c[i] - SAND[i]) * a) for i in range(3))
    return soft(img, 2.2).resize((W, H), Image.BICUBIC)


def rose(img, cx, cy, size):
    k = 4
    s = size * 2 * k + 8
    ink, c = Image.new('L', (s, s), 0), s / 2
    d = ImageDraw.Draw(ink)
    for r, w in ((0.74, 2), (0.68, 1)):
        r *= size * k
        d.ellipse((c - r, c - r, c + r, c + r), outline=200, width=w * k)
    for long, short, turn, dark, light in ((0.6, 0.16, 45, 190, 60), (1, 0.2, 0, 255, 70)):
        for i in range(4):
            a = math.radians(turn + i * 90)
            tip = (c + math.sin(a) * long * size * k, c - math.cos(a) * long * size * k)
            for side, fill in ((1, dark), (-1, light)):
                b = a + side * math.pi / 4
                foot = (c + math.sin(b) * short * size * k, c - math.cos(b) * short * size * k)
                d.polygon([(c, c), tip, foot], fill=fill)
                d.line([tip, foot], fill=255, width=k)
    ink = ink.resize((s // k, s // k), Image.LANCZOS)
    img.paste(Image.new('RGB', ink.size, (70, 44, 20)), (cx - ink.size[0] // 2, cy - ink.size[1] // 2), times(ink, 175))


def banner(img, cx=W // 2, cy=80, bw=820, bh=88):
    """The title's scroll, empty (the addon writes on it: T.DMAP.TITLE_Y)."""
    k, rim = 2, (62, 38, 16, 255)
    l = Image.new('RGBA', ((bw + 260) * k, (bh + 90) * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(l)
    ox, oy, w, h = 130 * k, 20 * k, bw * k, bh * k
    tail = [(ox + 50 * k, oy + 30 * k), (ox - 95 * k, oy + 30 * k), (ox - 62 * k, oy + (30 + bh // 2) * k),
            (ox - 95 * k, oy + (30 + bh) * k), (ox + 50 * k, oy + (30 + bh) * k)]
    fold = [(ox, oy + h), (ox + 50 * k, oy + h), (ox + 50 * k, oy + (30 + bh) * k)]
    for mirror in (False, True):
        for pts, fill, line in ((tail, (150, 108, 52, 255), 4), (fold, (92, 60, 26, 255), 3)):
            pts = [(2 * ox + w - x, y) if mirror else (x, y) for x, y in pts]
            d.polygon(pts, fill=fill)
            d.line(pts + pts[:1], fill=rim, width=line * k)
    top = [(ox + i * w / 40, oy - math.cos((i / 40 - 0.5) * math.pi) * 10 * k) for i in range(41)]
    foot = [(x, y + h) for x, y in reversed(top)]
    d.polygon(top + foot, fill=(216, 178, 104, 255))
    d.line(top + foot + top[:1], fill=rim, width=5 * k)
    for off in (9, bh - 9):
        d.line([(x, y + off * k) for x, y in top], fill=(150, 104, 48, 255), width=2 * k)
    l = l.resize((l.size[0] // k, l.size[1] // k), Image.LANCZOS)
    x, y = cx - l.size[0] // 2, cy - 20 - bh // 2
    img.paste(Image.new('RGB', l.size, (30, 16, 4)), (x + 6, y + 10), times(soft(l.getchannel('A'), 7), 150))
    img.paste(l, (x, y), l)


def draw(folder, name):
    m = SOURCES[name]
    seed, land = m['seed'], m.get('land', False)
    src = Image.open(os.path.join(folder, 'maps', m['file'])).convert('RGB').crop((0, 0, SW, SH))
    for box in m.get('plain', ()):
        ImageDraw.Draw(src).rectangle(box, fill=FLOOR)
    floor, water = (hard(soft(x.resize((W, H), Image.BICUBIC), 2.2)) for x in shapes(src, m.get('cut', ()), m.get('small', 60), land))
    img = parchment(seed)
    # the rock the halls are cut into: a wide darker body with a ragged rim
    wide = soft(grow(floor.resize((W // 4, H // 4)), 14).resize((W, H), Image.BICUBIC), 26)
    rock = ImageChops.add(wide, noise((90, 34, 12), seed + 7).point(lambda v: 64 + v // 2), 1, -128)
    rock = soft(rock.point(lambda v: 255 if v >= 150 else 0), 1.2)
    img = Image.composite(toned(img, (226, 206, 172)), img, soft(rock, 14))
    img = Image.composite(toned(img, (176, 150, 112)), img, rock)
    lay(img, times(soft(ImageChops.subtract(grow(rock, 2), rock), 0.8), 170), (66, 42, 18))
    lay(img, times(soft(grow(floor, 6), 13), 190), (40, 25, 10))
    lay(img, soft(grow(floor, 5), 0.9), (48, 31, 14))
    # the floor: the source's lines and shading over the rooms' colours
    grey = src.convert('L').resize((W, H), Image.LANCZOS)
    lines = grey.filter(ImageFilter.UnsharpMask(2, 90, 2)).point(
        lambda v: max(58, min(255, int(255 * (v / 205) ** (0.92 if v > 150 else 1)))))
    grain = noise((60, 24), seed + 21).point(lambda v: 226 + v * 29 // 255)
    top = colours(m['rooms'], m.get('reach', 150))
    for g in (lines, grain):
        top = ImageChops.multiply(top, Image.merge('RGB', (g,) * 3))
    top = ImageChops.add(top, Image.new('RGB', (W, H), (8, 6, 2)))
    wet = grey.point(lambda v: max(0, min(255, int(v * 1.62))))
    top.paste(toned(Image.merge('RGB', (wet,) * 3), (104, 164, 184)), (0, 0), soft(water, 1.2))
    lay(top, times(ImageChops.subtract(floor, soft(shrink(floor, 3), 7)), 85), (70, 44, 18))
    img.paste(top, (0, 0), soft(floor, 0.9))
    rose(img, *m['rose'])
    sheet = torn(seed)
    img = Image.composite(img, toned(img, (120, 78, 38)), soft(sheet, 26))
    out = Image.new('RGB', (W, H), EDGE)
    lay(out, times(soft(sheet, 9), 200), (10, 6, 3))
    out.paste(img, (0, 0), soft(sheet, 1))
    banner(out)
    return out


def make(job):
    folder, name, png = job
    img = draw(folder, name)
    if png:
        img.save(os.path.join(png, name + '.png'))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + '.blp')
    with open(path, 'wb') as fh:
        k = SOURCES[name].get('tex', 1)
        fh.write(blp(img.resize((int(TEX_W * k), int(TEX_H * k)), Image.LANCZOS)))
    return 'wrote %s (%d KB)' % (os.path.relpath(path, os.path.dirname(HERE)), os.path.getsize(path) // 1024)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('folder', help='the unpacked addon Forever Dungeon Routes (with its maps/)')
    ap.add_argument('--only', action='append', choices=sorted(SOURCES), help='only this map (repeatable)')
    ap.add_argument('--png', help='also write the maps as PNG into this folder')
    args = ap.parse_args()
    with ProcessPoolExecutor() as pool:
        for line in pool.map(make, [(args.folder, n, args.png) for n in args.only or SOURCES]):
            print(line)


if __name__ == '__main__':
    main()
