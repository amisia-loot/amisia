"""tools/import_dungeontiles.py (F-290, D-218): a picture cut and turned on a drawn map comes back as the whole tile at its
place in the world; a floor is laid out along its tiles; terrain snaps to the game's grid; the checked-in JSON is what the
map build reads."""
import json
import math
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_dungeonmaps as bm  # noqa: E402
import import_dungeontiles as it  # noqa: E402

# floors the client has no minimap picture of (F-308)
BARE = ('The Underbelly', 'The Undergrove', 'The Rootspire', 'Dreambound Pinnacle')
WORLD = (0, 0, 668, 1002)     # a map of one pixel per yard: north 668 at the top, west 1002 at the left


def tile(fdid, east, south, side, turn, level=0):
    """A whole tile by its top left corner (yards right and down of the map's corner), turned clockwise."""
    c, s = math.cos(math.radians(turn)) * side, math.sin(math.radians(turn)) * side
    tl = (east - WORLD[3], south - WORLD[2])
    return fdid, tl, (tl[0] + c, tl[1] + s), (tl[0] - s, tl[1] + c), level


def test_the_visible_part_gives_the_whole_tile():
    # the right half of a 128 yard tile at 100, 50, stored as ForeverDB's q = 1: its top edge runs down the right side
    part = (7, 164, 50, 64, 128, 0, 0.5, 1, 0.5, 0, 0, 1, 0, 0)
    fdid, tl, tr, bl, _ = it.whole_tile(part, WORLD)
    assert fdid == 7 and tl == pytest.approx((228 - 1002, 50 - 668)) and tr == pytest.approx((228 - 1002, 178 - 668))
    assert bl == pytest.approx((100 - 1002, 50 - 668))
    fl = it.lay_out([(fdid, tl, tr, bl, 0)])
    assert (fl['w'], fl['h'], fl['s'], fl['x'], fl['y'], fl['t']) == (256, 256, 2, 618, 902, '7:0:0:256:256:1')


def test_a_frame_turns_the_map():
    # u = west / -100, v = north / 100: the same as a rectangle; and one turned a quarter
    assert it.to_world(0.25, 0.5, None, (0, -0.01, 1, -0.01, 0, 1)) == pytest.approx((50, 75))
    assert it.to_world(0.25, 0.5, None, (0.01, 0, 0, 0, 0.01, 0)) == pytest.approx((25, 50))


def test_a_floor_is_laid_out_along_its_tiles():
    fl = it.lay_out([tile(1, 300, 100, 64, 20), tile(2, 300 + 64 * math.cos(math.radians(20)),
                                                     100 + 64 * math.sin(math.radians(20)), 64, 20, 1)])
    assert fl['a'] == -20 and fl['t'] == '1:0:0:128:128:0 2:128:0:128:128:0' and (fl['w'], fl['h']) == (256, 128)
    assert (fl['x'], fl['y']) == (568, 702), 'the top left corner in the world'
    frame = (fl['s'], fl['x'], fl['y'], None, None, fl['a'])
    north, west = bm.to_world(frame, 128, 0)
    assert (north, west) == pytest.approx((568 - 64 * math.sin(math.radians(20)), 702 - 64 * math.cos(math.radians(20))), abs=0.01)
    with pytest.raises(ValueError):
        it.lay_out([tile(1, 300, 100, 64, 20), tile(2, 400, 100, 64, 40)])


def test_terrain_snaps_to_the_grid_and_is_cut_to_the_place():
    g = it.GRID
    t = (5, (-g + 0.3, -g - 0.2), (0.3, -g - 0.2), (-g + 0.3, -0.2), 0)
    fl = it.lay_out([t], clip=(100, 50, 400, 450))
    assert (fl['x'], fl['y'], fl['w'], fl['h']) == (400, 450, 800, 600)
    assert fl['t'] == '5:-167:-267:1067:1067:0'
    with pytest.raises(ValueError):
        it.lay_out([(5, (-g + 9, -g), (9, -g), (-g + 9, 0), 0)])


def test_the_checked_in_file():
    with open(it.OUT, encoding='utf-8') as fh:
        data = json.load(fh)
    assert 'Checkov23' in data['_source'] and data['_licence'].startswith('GPL-3.0-or-later')
    assert sorted(map(int, data['instances'])) == sorted(it.FLOORS)
    for inst, r in data['instances'].items():
        assert len(r['floors']) == len(it.FLOORS[int(inst)])
        assert bm.off_grid(bm.extra_floors(r, None)) is None
        for f in r['floors']:
            assert len(bm.tiles(f['t'])) == len(f['t'].split()) and bool(f['t']) == (f['n'] not in BARE), f['n']
            assert max(f['w'], f['h']) <= 2048 and abs(f.get('a', 0)) <= 45
