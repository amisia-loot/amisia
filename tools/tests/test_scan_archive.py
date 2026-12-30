"""tools/build_scan_archive.py: the scan archive (merge without loss, newer wins), the marker the addon
trims by (Data/ScanDone.lua), the builds reading archive and SavedVariables together, and the round
trip with the real files: a build after the addon trimmed its file gives the same data as before."""
import json
import os
import shutil
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
import build_scan_archive as sa  # noqa: E402
import build_scan  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)

REAL_ARCHIVE = os.path.join(ROOT, 'tools', 'scan_archive.json')
REAL_MARKER = modules.data_file('ScanDone.lua')


def sv(items=None, sources=None, suffix=None, **rest):
    return dict({'scan': {'items': items or {}, 'sources': sources or {}, 'suffix': suffix or {}, 'next': 9}}, **rest)


def test_absorb_loses_nothing_and_the_file_wins():
    arch = sa.empty()
    s = sa.absorb(arch, sv({1: 'Eins\t1', 2: 'Zwei\t2'}, {1: ['Auktionshaus'], 2: ['Quest: A [3] L2']}, {1: {7: 'STRENGTH=1'}}))
    assert s == {'items': 2, 'changed': 0, 'sources': 2, 'suffix': 1}
    # a later file: item 1 changed, item 3 new, item 2 trimmed away (absent), one more note for 1
    s = sa.absorb(arch, sv({1: 'Eins neu\t1', 3: 'Drei\t3'}, {1: ['Haendler: B [4] @Z', 'Auktionshaus']}, {1: {7: 'STRENGTH=2', 8: 'AGILITY=1'}}))
    assert s == {'items': 1, 'changed': 1, 'sources': 1, 'suffix': 2}
    assert arch['items'] == {1: 'Eins neu\t1', 2: 'Zwei\t2', 3: 'Drei\t3'}, 'newer wins, nothing absent is dropped'
    assert arch['sources'] == {1: ['Auktionshaus', 'Haendler: B [4] @Z'], 2: ['Quest: A [3] L2']}, 'notes joined in order'
    assert arch['suffix'] == {1: {7: 'STRENGTH=2', 8: 'AGILITY=1'}}
    # lists from lupa (keys 1..n), junk and empty values
    sa.absorb(arch, {'scan': {'items': ['Item eins'], 'sources': {'x': ['?'], 5: [''], 6: 'Auktionshaus'}}})
    assert arch['items'][1] == 'Item eins' and 5 not in arch['sources'] and arch['sources'][6] == ['Auktionshaus']
    assert sa.absorb(arch, {}) == {'items': 0, 'changed': 0, 'sources': 0, 'suffix': 0}


def test_a_note_that_may_name_a_player_is_not_taken_over():
    """Until 2.182 a chest opened with a player targeted was noted as his drop."""
    arch = sa.empty()
    arch['npcs']['deDE'] = {5: 'Kampfeber\tWildtier'}
    arch['sources'][9] = ['Drop: Altbestand @Durotar']
    notes = ['Drop: Fremder @Stratholme #party:329', 'Haendler: Fremder @Mulgore', 'Drop: Kampfeber @Mulgore', 'Drop: ? @Mulgore',
             'Drop: Zwei Worte @Mulgore', 'Drop: Nachtsauger', 'Drop: Scherbenwelpe [77] @Mulgore', 'Drop: Scherbenwelpe @Durotar']
    kept = notes[2:]
    s = sa.absorb(arch, sv(sources={1: notes, 2: notes[:1], 9: ['Drop: Altbestand @Durotar']}))
    assert arch['sources'] == {1: kept, 9: ['Drop: Altbestand @Durotar']} and s['sources'] == len(kept)
    # nor from another branch's archive
    other = sa.empty()
    other['sources'] = {1: notes, 3: notes[:2]}
    assert sa.join(arch, other) == 0 and 3 not in arch['sources'] and arch['sources'][1] == kept


def test_a_low_character_does_not_lower_a_quests_level():
    """The client names a scaling quest's level for the character who asks; everything else of the new line counts."""
    def scan(line):
        return {'scan': {'quests': {'loc': 'deDE', 'list': {97029: line}}}}
    arch = sa.empty()
    sa.absorb(arch, scan('Alt\t60'))
    sa.absorb(arch, scan('Neu\t5\t0\tD'))
    assert arch['quests']['deDE'][97029] == 'Neu\t60\t0\tD'
    sa.absorb(arch, scan('Neu\t61'))
    assert arch['quests']['deDE'][97029] == 'Neu\t61', 'a higher level counts'


def test_the_file_round_trips_and_is_written_only_on_change(tmp_path):
    arch = sa.empty()
    sa.absorb(arch, sv({25: 'Kurzschwert\t1', 3: 'Ä\t2'}, {3: ['Auktionshaus']}, {25: {9: 'STAMINA=2'}}))
    arch['client'] = {'build': '1.60.1.70235', 'ids': sa.ranges([1, 2, 3, 7, 8, 25])}
    assert arch['client']['ids'] == [[1, 3], [7, 8], [25, 25]]
    path = tmp_path / 'a.json'
    assert sa.save(str(path), arch) is True
    assert sa.save(str(path), arch) is False, 'unchanged: not written again'
    back = sa.load(str(path))
    assert back['items'] == arch['items'] and back['sources'] == arch['sources'] and back['suffix'] == arch['suffix']
    assert back['client'] == arch['client']
    text = path.read_text(encoding='utf-8')
    assert json.loads(text)['items']['3'] == 'Ä\t2' and text.index('"3":') < text.index('"25":'), 'ids in order, one per line'
    assert sa.load(str(tmp_path / 'none.json')) == sa.empty()


def test_builds_read_the_archive_under_the_files(tmp_path):
    arch = sa.empty()
    sa.absorb(arch, sv({1: 'Alt\t2\t10', 2: 'Archiv\t3\t20'}, {2: ['Auktionshaus']}, {2: {5: 'STRENGTH=4'}}))
    path = tmp_path / 'a.json'
    sa.save(str(path), arch)
    trimmed = sv({1: 'Neu\t2\t10', 4: 'Frisch\t2\t5'}, {4: ['Quest: Q [8] L4']})
    items, _, collected = build_scan.collect(sa.with_archive([trimmed], str(path)))
    assert items[1]['name'] == 'Neu' and items[2]['name'] == 'Archiv' and items[4]['name'] == 'Frisch'
    assert list(items) == [1, 2, 4] and list(collected) == [2, 4], 'in id order whatever the files hold'
    assert sa.with_archive([trimmed], str(tmp_path / 'none.json')) == [trimmed]
    over = sa.overlay(trimmed, str(path))
    assert over['scan']['items'][2] == 'Archiv\t3\t20' and over['scan']['items'][1] == 'Neu\t2\t10'
    assert over['scan']['suffix'] == {2: {5: 'STRENGTH=4'}} and over['scan']['next'] == 9
    assert sa.overlay(None, str(path))['scan']['items'][2] == 'Archiv\t3\t20'
    assert sa.overlay(trimmed, '') is trimmed


def test_the_hash_and_base36_are_the_addons():
    assert sa.lua_hash('') == 0 and sa.lua_hash('a') == 97 and sa.lua_hash('ab') == 97 * 31 + 98
    assert sa.lua_hash('Händler: Wuark [3881] @Brachland') == 40464479, 'over the UTF-8 bytes'
    assert [sa.b36(n) for n in (0, 35, 36, 1000000006)] == ['0', 'z', '10', int_to_36(1000000006)]
    pytest.importorskip('lupa')
    import run
    lua = run.fresh()
    h = lua.eval('NS.ScanTrimHash')
    for text in ('Rekrutenhemd\t1\t1\t0\t4\t0\tINVTYPE_BODY\t135009\t0', 'Händler: Wuark [3881] @Brachland', 'x' * 500):
        assert h(text) == sa.lua_hash(text)


def int_to_36(n):
    out = ''
    while n:
        n, r = divmod(n, 36)
        out = '0123456789abcdefghijklmnopqrstuvwxyz'[r] + out
    return out


def decode(marker):
    """The marker's parts read back: ({id: hash}, {id: [hashes]}, [[first, last]])."""
    items, prev = {}, 0
    for e in marker['I'].split(','):
        step, h = e.split('.')
        prev += int(step, 36)
        items[prev] = int(h, 36)
    srcs, prev = {}, 0
    for e in marker['S'].split(','):
        step, *hs = e.split('.')
        prev += int(step, 36)
        srcs[prev] = [int(h, 36) for h in hs]
    ranges, last = [], 0
    for e in (marker['C'].split(',') if marker['C'] else []):
        step, n = e.split('.')
        first = last + int(step, 36)
        last = first + int(n, 36) - 1
        ranges.append([first, last])
    return items, srcs, ranges


def test_the_marker_holds_what_the_archive_holds():
    pytest.importorskip('lupa')
    import lua_data
    arch = sa.empty()
    sa.absorb(arch, sv({5: 'Fünf\t1', 7: 'Sieben\t2', 1000: 'Tausend\t3'}, {7: ['Auktionshaus', 'Quest: Q [2] L1']}))
    arch['client'] = {'build': '1.60.1.70235', 'ids': sa.ranges([1, 2, 3, 5, 7, 1000])}
    arch['updated'] = '2026-10-08'
    text = sa.marker_text(arch)
    assert text.startswith('-- GENERATED by tools/build_scan_archive.py') and 'ns.LazyData("SCAN_DONE", [' in text
    assert text.rstrip().endswith(', 3)'), 'the count is the number of item lines'
    m = lua_data.load(text, 'ScanDone.lua').SCAN_DONE
    assert m.built.startswith('2026-10-08:') and m['items'] == 3 and m['sources'] == 1 and m.cmax == 1000 and m.client == '1.60.1.70235'
    items, srcs, ranges = decode({'I': m.I, 'S': m.S, 'C': m.C})
    assert items == {k: sa.lua_hash(v) for k, v in arch['items'].items()}
    assert srcs == {7: [sa.lua_hash('Auktionshaus'), sa.lua_hash('Quest: Q [2] L1')]}
    assert ranges == [[1, 3], [5, 5], [7, 7], [1000, 1000]]
    assert sa.marker_text(arch) == text, 'the same archive, the same file'
    arch['items'][5] = 'Fünf anders\t1'
    assert sa.marker_text(arch) != text, 'the stamp follows the content'


def test_update_merges_the_files_and_writes_both(tmp_path):
    pytest.importorskip('lupa')
    f = tmp_path / 'Amisia.lua'
    f.write_text('AmisiaDB = { ["scan"] = { ["items"] = { [12] = "Zwölf\\t1", [30] = "Dreißig\\t2" }, '
                 '["sources"] = { [12] = { "Auktionshaus" } }, ["next"] = 31 } }\n', encoding='utf-8')
    wago = tmp_path / 'wago'
    wago.mkdir()
    (wago / 'ItemSparse.1.60.1.70235.csv').write_text('ID,Display_lang\n12,a\n13,b\n30,c\n', encoding='utf-8')
    archive, marker = tmp_path / 'a.json', tmp_path / 'ScanDone.lua'
    import datetime
    arch = sa.update(str(archive), [str(f)], str(wago), str(marker), today=datetime.date(2026, 10, 8), log=lambda *_: None)
    assert arch['items'] == {12: 'Zwölf\t1', 30: 'Dreißig\t2'} and arch['client'] == {'build': '1.60.1.70235', 'ids': [[12, 13], [30, 30]]}
    assert arch['updated'] == '2026-10-08' and archive.exists() and marker.exists()
    first = archive.read_text(encoding='utf-8')
    # the file trimmed in game: an update loses nothing and does not touch the date
    f.write_text('AmisiaDB = { ["scan"] = { ["items"] = {}, ["next"] = 31 } }\n', encoding='utf-8')
    arch = sa.update(str(archive), [str(f)], str(wago), str(marker), today=datetime.date(2026, 10, 9), log=lambda *_: None)
    assert archive.read_text(encoding='utf-8') == first and arch['updated'] == '2026-10-08'


def test_the_committed_marker_is_current():
    """Data/ScanDone.lua is what tools/scan_archive.json says (python3 tools/build.py data writes both)."""
    assert os.path.exists(REAL_ARCHIVE) and os.path.exists(REAL_MARKER)
    with open(REAL_MARKER, encoding='utf-8') as fh:
        assert fh.read() == sa.marker_text(sa.load(REAL_ARCHIVE)), 'rebuild: python3 tools/build_scan_archive.py marker'


def test_the_marker_is_in_the_toc_after_the_other_data():
    names = [n for n, _, _ in modules.toc_entries()]
    assert 'Data/ScanDone.lua' in names and 'Collect/ScanTrim.lua' in names
    assert modules.module_of('Data/ScanDone.lua') == modules.module_of('Collect/ScanTrim.lua') == 'core'


# ---------------------------------------------------------------- the round trip with the real files
REAL_SV = sa.DEFAULT_SV


def trimmed_sv(text, out):
    """The SavedVariables after the addon's trim at login: the real file in the test stub, the
    committed marker, the login run; the file with the scan the stub left (the rest as it was, so only
    the trim differs)."""
    import run
    lua = run.fresh('', setup=lambda l: l.execute(text))
    lua.execute('STUB.fire("PLAYER_LOGIN"); STUB.tick(NS.SCAN_TRIM.delay + 120)')
    assert not lua.eval('NS.ScanTrimRunning()')
    # the trimmed scan in a function of its own: with the whole file before it, one chunk would hold more
    # constants than Lua allows once a fresh scan made the file large ("constant table overflow")
    out.write_text(text + '\n(function() AmisiaDB.scan = ' + lua.eval('STUB.dump(AmisiaDB.scan)') + ' end)()\n', encoding='utf-8')
    return lua


@pytest.mark.skipif(not os.path.exists(REAL_SV), reason='needs ~/addons/_SavedVariables/Amisia.lua')
def test_a_build_after_the_trim_gives_the_same_data(tmp_path):
    pytest.importorskip('lupa')
    import att_data
    import build_bis
    import build_gear
    # one copy for both builds: the game may save anew while this runs (it did during the release of 2026-12-20)
    sv = str(tmp_path / 'synced' / 'Amisia.lua')
    os.mkdir(os.path.dirname(sv))
    shutil.copy2(REAL_SV, sv)
    with open(sv, encoding='utf-8', errors='replace') as fh:
        text = fh.read()
    full = build_scan.load_sv(sv)
    trimmed_path = tmp_path / 'Amisia.lua'
    trimmed_sv(text, trimmed_path)
    trimmed = build_scan.load_sv(str(trimmed_path))
    # the trim takes exactly what the committed archive holds unchanged; how much that is depends on how many new
    # scans the file brings (101 of 146 on 2026-12-22, after a patch changed the raid items)
    items, left, kept = full['scan']['items'], trimmed['scan'].get('items') or {}, sa.load(REAL_ARCHIVE)['items']
    assert left == {i: v for i, v in items.items() if kept.get(i) != v}, 'the trim takes what the archive holds, no more, no less'
    # the scan progress stays, except a range above the client's items, which the login closes (to + 1)
    nxt, to = full['scan'].get('next'), full['scan'].get('to')
    assert trimmed['scan']['next'] in (nxt, (to or 0) + 1), 'the scan progress stays'
    if trimmed['scan']['next'] != nxt:
        assert nxt > 290000, 'only a range beyond the client\'s items is closed'
    # the archive as build.py data leaves it: the committed one with this file joined
    archive = tmp_path / 'scan_archive.json'
    shutil.copy(REAL_ARCHIVE, archive)
    arch = sa.load(str(archive))
    sa.absorb(arch, full)
    sa.save(str(archive), arch)

    # what the builds read: the same before (whole file) and after (trimmed file) the trim
    def scan_of(db):
        items, _, collected = build_scan.collect(sa.with_archive([db], str(archive)))
        return items, collected
    assert scan_of(trimmed) == scan_of(full)
    over_full, over_trim = sa.overlay(full, str(archive)), sa.overlay(trimmed, str(archive))
    assert build_bis.scan_stats(over_trim) == build_bis.scan_stats(over_full)
    assert build_bis.observed_suffixes(over_trim) == build_bis.observed_suffixes(over_full)

    # GearData.lua, built by build_gear.py from each
    if os.path.isdir(os.path.join(att_data.ATT_CACHE, 'dungeons & raids')):
        outs = []
        shipped = open(build_gear.NOSRC_OUT, 'rb').read() if os.path.exists(build_gear.NOSRC_OUT) else None
        tags_before = open(build_gear.QUEST_TAGS, 'rb').read() if os.path.exists(build_gear.QUEST_TAGS) else None
        for name, path in (('before', sv), ('after', str(trimmed_path))):
            out = tmp_path / f'GearData.{name}.lua'
            build_gear.main(['--sv', path, '--scan-archive', str(archive), '--out', str(out), '--no-wowsrc'])
            outs.append(out.read_text(encoding='utf-8'))
        assert outs[0] == outs[1], 'GearData.lua differs after the trim'
        # a build into another file leaves the shipped GearNoSource.lua alone (it once rewrote it on every
        # test run, and the release then refused the changed tree, 2026-11-11)
        assert (tmp_path / 'GearNoSource.lua').exists()
        now = open(build_gear.NOSRC_OUT, 'rb').read() if os.path.exists(build_gear.NOSRC_OUT) else None
        assert now == shipped, 'a trial build replaced Amisia_Gear/Data/GearNoSource.lua'
        # nor the committed quest type archive (it took the synced quest types on every check, 2026-11-16)
        assert (tmp_path / 'quest_tag_archive.json').exists()
        tags_now = open(build_gear.QUEST_TAGS, 'rb').read() if os.path.exists(build_gear.QUEST_TAGS) else None
        assert tags_now == tags_before, 'a trial build changed tools/quest_tag_archive.json'

    # the scan as build_scan.collect reads it under the archive (items, sessions, notes)
    reads = [build_scan.collect(sa.with_archive([build_scan.load_sv(path)], str(archive))) for path in (sv, str(trimmed_path))]
    assert reads[0] == reads[1], 'the scan reads differently after the trim'


def test_what_only_an_automatic_branch_holds_comes_back(tmp_path):
    """The game gets a branch's data, trims its file by it, and the next build starts from main (2026-12-27)."""
    import subprocess
    repo = tmp_path / 'repo'
    (repo / 'tools').mkdir(parents=True)
    path = repo / 'tools' / 'scan_archive.json'

    def git(*a):
        subprocess.run(['git', '-c', 'user.name=t', '-c', 'user.email=t@t', *a], cwd=repo, check=True, capture_output=True)

    main = sa.empty()
    sa.absorb(main, sv({1: 'Eins\t1'}, {1: ['Auktionshaus']}))
    sa.save(str(path), main)
    git('init', '-q', '-b', 'main')
    git('add', '-A')
    git('commit', '-qm', 'main')
    git('checkout', '-qb', 'auto/sv-2026-12-26')
    day = sa.load(str(path))
    sa.absorb(day, sv({1: 'Eins alt\t1', 2: 'Zwei\t2'}, {1: ['Drop: ? [7247] @Zul'], 2: ['Auktionshaus']}, {2: {7: 'STRENGTH=1'}}))
    sa.save(str(path), day)
    git('commit', '-qam', 'day')
    git('branch', 'auto/sv-2026-12-27')   # the same archive twice is read once
    git('checkout', '-q', 'main')
    others = sa.branch_archives(str(repo))
    assert len(others) == 1 and others[0][0].startswith('auto/sv-')
    said = []
    sa.update(str(path), [], None, None, others=others, log=said.append)
    got = sa.load(str(path))
    assert got['items'] == {1: 'Eins\t1', 2: 'Zwei\t2'}, 'what main has stays, what it lacks comes'
    assert got['sources'] == {1: ['Auktionshaus', 'Drop: ? [7247] @Zul'], 2: ['Auktionshaus']}
    assert got['suffix'] == {2: {7: 'STRENGTH=1'}} and any('only this branch held' in x for x in said)
    sa.update(str(path), [], None, None, others=sa.branch_archives(str(repo)), log=said.append)
    assert sa.load(str(path)) == got, 'a second time changes nothing'


def test_the_data_build_joins_the_branches():
    import build
    args = {name: a for name, _, a, _, _ in build.data_steps()}
    assert '--branches' in args['scan archive']


def test_trash_keeps_no_name_of_a_boss_it_was_taken_for():
    rec = lambda npc, enc: {'npc': npc, 'inst': 209, 'diff': 1, 'day': 358, 'o': 'e8210148', 'src': 'G', 'enc': enc, 'it': {}}  # noqa: E731
    part = {'k': {'a': rec(7247, 595), 'b': rec(8127, 595), 'c': rec(9, 595)},
            'npc': {7247: "Antu'sul", 8127: "Antu'sul", 9: 'Sandfury Troll'}, 'inst': {}, 'enc': {}}
    build_scan.drop_wrong_names(part, {595: 8127})
    assert part['npc'] == {8127: "Antu'sul", 9: 'Sandfury Troll'}
    # looted again after another boss: the name is still the first one's, which only the whole file knows
    part = {'k': {'a': rec(7247, 596)}, 'npc': {7247: "Antu'sul"}, 'inst': {}, 'enc': {}}
    build_scan.drop_wrong_names(part, {595: 8127, 596: 7272}, {'npc': {8127: "Antu'sul", 7247: "Antu'sul"}, 'enc': {}})
    assert part['npc'] == {}
    assert build_scan.enc_npcs()[595] == 8127
