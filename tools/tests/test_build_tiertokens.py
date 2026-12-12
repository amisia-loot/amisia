"""tools/build_tiertokens.py (F-295, D-221): a set token meets the set pieces of its place and classes; a set without a piece
stops the build, missing sources leave the file; the committed file is whole and in the TOC."""
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_tiertokens as bt  # noqa: E402
import lua_data  # noqa: E402
import modules  # noqa: E402


def item(name, *classes):
    return {'name': name, 'classes': sum(1 << (c - 1) for c in classes)}


def rows(*sets):
    return [{'ID': str(sid), **{f'ItemID_{i}': str(v) for i, v in enumerate(ids)}} for sid, ids in sets]


SCAN = {str(i): f'Teil\t4\t65\t60\t4\t1\tINVTYPE_{loc}\t1\t1' for i, loc in ((11, 'HEAD'), (12, 'ROBE'), (21, 'HEAD'), (22, 'CHEST'), (31, 'HEAD'))}


def test_tokens_and_pieces_meet_by_class_and_place():
    tokens = bt.tokens_of({1: item('Corrupted Helm of the Sentinel', 5, 8), 2: item('Corrupted Helm and Chestpiece Set', 5),
                           3: item('Corrupted Chestguard of the Warden', 5)})
    assert tokens == {1: ('HEAD', 1 << 4 | 1 << 7), 3: ('CHEST', 1 << 4)}
    pieces = bt.pieces_of(rows((2104, (11, 12)), (2105, (21, 22)), (2098, (31,)), (999, (5,))), SCAN)
    assert pieces == {(2104, 'HEAD'): 11, (2104, 'CHEST'): 12, (2105, 'HEAD'): 21, (2105, 'CHEST'): 22, (2098, 'HEAD'): 31}
    assert bt.join(tokens, pieces) == {
        1: [('PRIEST', ('disc', 'holy'), 11), ('PRIEST', ('shadow',), 21), ('MAGE', (), 31)],
        3: [('PRIEST', ('disc', 'holy'), 12), ('PRIEST', ('shadow',), 22)]}


def test_a_gap_stops_the_build():
    with pytest.raises(SystemExit):
        bt.join({1: ('HEAD', 1 << 4)}, {(2104, 'HEAD'): 11})   # the shadow set has no helm
    with pytest.raises(SystemExit):
        bt.pieces_of(rows((2104, (11, 77))), SCAN)             # the scan does not know 77
    with pytest.raises(SystemExit):
        bt.pieces_of(rows((2104, (11, 21))), SCAN)             # two helms


def test_missing_sources_leave_the_file(tmp_path):
    out = tmp_path / 'TierTokens.lua'
    out.write_text('keep', encoding='utf-8')
    assert bt.main(['--wago', str(tmp_path), '--att', str(tmp_path), '--out', str(out)]) == 0
    assert out.read_text(encoding='utf-8') == 'keep'


def test_the_committed_file():
    with open(modules.data_file('TierTokens.lua'), encoding='utf-8') as fh:
        text = fh.read()
    data = dict(lua_data.load(text, 'TierTokens.lua').TIER_TOKENS.items())
    assert len(data) == 18 and all(len(v.split()) == 6 for v in data.values())
    ids = [p.split(':')[2] for v in data.values() for p in v.split()]
    assert len(ids) == len(set(ids)) == 108, 'no piece twice'
    assert 'PRIEST:shadow:280924' in data[279032].split(), "the user's picture: this token gives the shadow priest's crown"
    assert 'Data/TierTokens.lua' in [n for n, _, _ in modules.toc_entries()]
