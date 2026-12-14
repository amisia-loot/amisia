"""Packs a picture the user gave for a dungeon or raid into Amisia_Dungeons/Media/<key>.blp (F-306, D-230).

    ~/.venvs/amisia/bin/python tools/make_raid_art.py PICTURE KEY [--crop LEFT TOP RIGHT BOTTOM]

Only where the client's own file is not known: build_dungeonart.py draws the client's files by their id
and names the pictures of this folder in PICTURES. The picture is stored as the client stores its own:
BLP2 with DXT1 and every mip level, W x H whatever its shape (PICTURES keeps width / height, the addon
draws it in its proportions). Needs Pillow.
"""
import argparse
import io
import os
import struct

W, H = 1024, 512
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), 'Amisia_Dungeons', 'Media')
DDS_HEADER = 128
BLP_HEADER = 20 + 16 * 4 * 2 + 256 * 4


def dxt1(img):
    """The DXT1 blocks of img (Pillow's DDS writer without its header), padded to whole blocks."""
    from PIL import Image
    w, h = img.size
    if w < 4 or h < 4:
        img = img.resize((max(4, w), max(4, h)), Image.NEAREST)
    out = io.BytesIO()
    img.save(out, 'DDS', pixel_format='DXT1')
    return out.getvalue()[DDS_HEADER:]


def blp(img):
    """img (RGB, sides powers of two) as a BLP2 file: DXT1, no alpha, all mip levels."""
    from PIL import Image
    w, h = img.size
    assert w & (w - 1) == 0 and h & (h - 1) == 0, 'the sides are powers of two'
    levels, size = [], (w, h)
    while True:
        levels.append(dxt1(img if size == (w, h) else img.resize(size, Image.LANCZOS)))
        if size == (1, 1):
            break
        size = (max(1, size[0] // 2), max(1, size[1] // 2))
    offsets, at = [], BLP_HEADER
    for data in levels:
        offsets.append(at)
        at += len(data)
    pad = [0] * (16 - len(levels))
    head = b'BLP2' + struct.pack('<I4B2I', 1, 2, 0, 0, 1, w, h)
    head += struct.pack('<16I', *(offsets + pad)) + struct.pack('<16I', *([len(d) for d in levels] + pad))
    return head + bytes(256 * 4) + b''.join(levels)


def main():
    from PIL import Image
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('picture')
    ap.add_argument('key', help="the dungeon's key, e.g. barrow")
    ap.add_argument('--crop', nargs=4, type=int, default=None, metavar=('LEFT', 'TOP', 'RIGHT', 'BOTTOM'))
    args = ap.parse_args()
    img = Image.open(args.picture).convert('RGB')
    if args.crop:
        img = img.crop(tuple(args.crop))
    print('width / height for PICTURES: %d / %d' % img.size)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, args.key + '.blp')
    with open(path, 'wb') as fh:
        fh.write(blp(img.resize((W, H), Image.LANCZOS)))
    print('wrote %s (%d KB)' % (path, os.path.getsize(path) // 1024))


if __name__ == '__main__':
    main()
