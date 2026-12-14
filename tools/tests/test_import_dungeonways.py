"""tools/import_dungeonways.py (F-308, D-232): a page laid on the world by the places both sources know, a line thinned, an
addon under another licence refused; the checked-in JSON names its sources and fits our facts."""
import json
import math
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_dungeonmaps as bm  # noqa: E402
import import_dungeonways as iw  # noqa: E402


def page_of(north, west, scale=2, right=300, down=400):
    return right - west * scale, down - north * scale


PLACES = [(10, 20), (80, -40), (-60, 35), (0, 100), (120, 110)]


def test_a_page_is_laid_by_the_places_both_know():
    marks = [(page_of(*p), p) for p in PLACES] + [((5, 5), (50, 50))]
    m, n, of = iw.fit(marks)
    assert (n, of) == (5, 6), 'the one that is off does not count'
    for p in PLACES:
        assert iw.to_world(m, *page_of(*p)) == pytest.approx(p)


def test_a_turned_page_is_no_fit():
    marks = [((y * 2, x * 2), (x, y)) for x, y in PLACES]      # mirrored and turned
    assert iw.fit(marks)[1] < iw.ENOUGH


def test_a_line_keeps_its_bends_only():
    assert iw.thin([(0, 0), (5, 0.5), (10, 0), (10, 5), (10, 10)]) == [(0, 0), (10, 0), (10, 10)]
    assert iw.flat([(0.2, 0), (0.4, 0.1), (3, 4)]) == [0, 0, 3, 4], 'no point twice'


def test_a_line_is_cut_where_it_passes_a_boss():
    line = [(0, 0), (100, 0), (100, 100)]
    assert iw.cut_at(line, [((50, 10), 7), ((100, 60), 8), ((300, 300), 9)]) == [
        (7, [(0, 0), (50, 0)]), (8, [(50, 0), (100, 0), (100, 60)]), (None, [(100, 60), (100, 100)])], 'also between two points'
    assert iw.cut_at(line, [((0, 0), 7)]) == [(None, line)], 'one at its start cuts nothing'


def test_another_licence_stops_the_import(tmp_path):
    (tmp_path / 'X.toc').write_text('## Version: 1\n## X-License: GPL-2.0\n', encoding='utf-8')
    with pytest.raises(SystemExit):
        iw.toc(str(tmp_path), r'GPL-3\.0')
    (tmp_path / 'X.toc').write_text('## Version: 1.2\n## X-License: GPL-3.0\n', encoding='utf-8')
    assert iw.toc(str(tmp_path), r'GPL-3\.0') == '1.2'


def test_the_checked_in_file():
    with open(iw.OUT, encoding='utf-8') as fh:
        data = json.load(fh)
    assert 'Checkov23' in data['_source'][0] and 'GPL-3.0' in data['_source'][1] and 'CMaNGOS' in data['_source'][1]
    facts = bm.load_facts()
    encs = {}
    for f in facts:
        encs.setdefault(str(f.get('inst')), {})[f['key']] = set(f.get('enc') or [])
    new = {str(i) for _, i in iw.NEW.values()}
    for inst, r in data['instances'].items():
        for leg in r['legs']:
            assert leg['src'] == ('R' if inst in new else 'G'), 'the traced routes of the old dungeons stay out'
            assert leg['key'] in encs[inst] and (not leg['enc'] or leg['enc'] in encs[inst][leg['key']]), (inst, leg)
            assert len(leg['pts']) >= 4 and len(leg['pts']) % 2 == 0 and ('floor' in leg) != ('page' in leg)
            assert max(map(abs, leg['pts'])) < 20000 and math.dist(leg['pts'][:2], leg['pts'][-2:]) < 3000
        for e, s in (r.get('spots') or {}).items():
            assert any(int(e) in v for v in encs[inst].values()) and s[3:] in ([], ['?'], ['c']), (inst, e)
