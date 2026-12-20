import os
import sys
import textwrap

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import build_scan as b  # noqa: E402

SV = textwrap.dedent(r'''
AmisiaDB = {
  ["scan"] = { ["items"] = {
    [32235] = "Cursed Vision of Sargeras\t4\t141\t70\t4\t1\tINVTYPE_HEAD\t134\t1",
    [32837] = "Warglaive\t5\t156\t70\t2\t7\tINVTYPE_WEAPONMAINHAND\t135\t1",
    [30000] = "Pattern: Thing\t3\t70\t70\t9\t2\t\t136\t0",
    [31000] = "World Drop Cloak\t4\t120\t70\t4\t1\tINVTYPE_CLOAK\t137\t2",
  },
  ["sources"] = {
    [31000] = { "Drop: Fel Reaver", "Haendler: Thrallmar Quartermaster" },
    [32235] = { "Quest: The Fall of the Betrayer" },
    [39999] = { "Auktionshaus" },
  } },
  ["itemNames"] = { [40000] = { ["n"] = "Only Seen", ["q"] = 4 } },
  ["sessions"] = {
    { ["zone"] = "Black Temple", ["instanceID"] = 564, ["date"] = "2026-09-19",
      ["drops"] = {
        ["Creature-1"] = { ["src"] = "Illidan Stormrage", ["items"] = { [32235] = 1, [32837] = 1 } },
        ["Creature-2"] = { ["src"] = "Ashtongue Guard", ["items"] = { [32235] = 1, [30000] = 2 } },
        ["Creature-3"] = { ["src"] = "?", ["items"] = { [40000] = 1 } },
      } },
    { ["zone"] = "New Raid", ["instanceID"] = 999, ["date"] = "2026-09-20",
      ["drops"] = { ["Creature-9"] = { ["src"] = "Old Name", ["items"] = { [32837] = 1 } } } },
  },
}
''')


def test_the_saved_variables_are_collected(tmp_path):
    p = tmp_path / 'Amisia.lua'
    p.write_text(SV, encoding='utf-8')
    db = b.load_sv(str(p))
    items, sessions, collected = b.collect([db])
    assert items[32235]['name'] == 'Cursed Vision of Sargeras' and items[32235]['q'] == 4
    assert collected[31000] == ['Drop: Fel Reaver', 'Haendler: Thrallmar Quartermaster']
    assert items[40000]['name'] == 'Only Seen', 'names from the export fallback'
    assert len(sessions) == 2 and len(sessions[0]['drops']) == 5



# ---------------------------------------------------------------- the guild's drop records
DROP_TEXT = '\n'.join([
    '#AMISIA 2 Vulo_Sturmwind',
    'DZ 2834 party Halle der Thane',
    'DZ 409 raid Geschmolzener Kern',
    'DN 213450 0 Faldrim Ambossmahl',
    'DN 213470 3012 Kurgor der Wächter',
    'DN 0 3020 Geheimer Boss',
    'DK a0000001 213450 2834 1 2026-10-05 3fa9c2e1 G 219004:1,219006:2',
    'DK a0000002 213450 2834 1 2026-10-04 11111111 G -',
    'DK a0000003 213470 409 9 2026-10-05 3fa9c2e1 G 219005:1',
    'DK a0000004 0 2834 1 2026-10-05 3fa9c2e1 E 219006:1',
    'DK a0000005 213450 2834 1 2026-13-05 3fa9c2e1 G -',
    'DK broken',
    '#END', ''])

SV_DROPS = textwrap.dedent(r'''
AmisiaDB = {
  ["scan"] = { ["items"] = {
    [219004] = "Ring der Thane\t3\t20\t15\t4\t0\tINVTYPE_FINGER\t133345\t1",
    [32235] = "Cursed Vision of Sargeras\t4\t141\t70\t4\t1\tINVTYPE_HEAD\t134\t1",
  } },
  ["sessions"] = {
    { ["zone"] = "Black Temple", ["instanceID"] = 564, ["date"] = "2026-09-19",
      ["drops"] = { ["Creature-1"] = { ["src"] = "Illidan Stormrage", ["items"] = { [32235] = 1 } } } },
  },
  ["drops"] = { ["v"] = 1, ["me"] = "00000001",
    ["k"] = {
      ["a0000001"] = { ["npc"] = 213450, ["inst"] = 2834, ["diff"] = 1, ["day"] = 277, ["o"] = "00000001",
                       ["it"] = { [219004] = 1, [219007] = 1 }, ["src"] = "G", ["mine"] = true },
      ["c0000001"] = { ["npc"] = 213450, ["inst"] = 2834, ["diff"] = 1, ["day"] = 270, ["o"] = "00000001",
                       ["it"] = {}, ["src"] = "G", ["mine"] = true },
      ["d0000001"] = { ["npc"] = 0, ["inst"] = 2834, ["diff"] = 1, ["day"] = 270, ["o"] = "00000001",
                       ["it"] = { [219006] = 1 }, ["src"] = "E", ["enc"] = 3020, ["mine"] = true },
      ["kaputt"] = { ["npc"] = 1 },
    },
    ["npc"] = { [213450] = "Faldrim" },
    ["inst"] = { [2834] = { "party", "Halle der Thane" } },
    ["enc"] = { [3020] = "Geheimer Boss" },
    ["peers"] = {},
  },
}
''')

def test_drop_days():
    assert b.drop_day('2026-01-01') == 0 and b.drop_day('2026-10-05') == 277 and b.drop_day('2027-01-01') == 365
    assert b.drop_day('2026-02-30') is None and b.drop_day('x') is None
    assert b.drop_date(277) == '2026-10-05'


def test_drop_records_from_the_text():
    got = b.obs_from_text(DROP_TEXT)
    assert sorted(got['k']) == ['a0000001', 'a0000002', 'a0000003', 'a0000004']
    assert got['k']['a0000001'] == {'npc': 213450, 'inst': 2834, 'diff': 1, 'day': 277, 'o': '3fa9c2e1', 'src': 'G',
                                    'it': {219004: 1, 219006: 2}}
    assert got['k']['a0000004']['npc'] == 0 and got['k']['a0000004']['src'] == 'E'
    assert got['npc'] == {213450: 'Faldrim Ambossmahl', 213470: 'Kurgor der Wächter'}
    assert got['inst'] == {2834: ['party', 'Halle der Thane'], 409: ['raid', 'Geschmolzener Kern']}
    assert got['bad'] == 2, 'a wrong date and a broken line'


def test_drop_records_from_the_saved_variables(tmp_path):
    p = tmp_path / 'Amisia.lua'
    p.write_text(SV_DROPS, encoding='utf-8')
    sv = b.obs_from_sv(b.load_sv(str(p)))
    assert sorted(sv['k']) == ['a0000001', 'c0000001', 'd0000001'], 'a broken record stays out'
    assert sv['k']['a0000001']['it'] == {219004: 1, 219007: 1} and 'mine' not in sv['k']['a0000001'], 'no own marker'
    assert sv['k']['d0000001']['enc'] == 3020
    assert sv['npc'] == {213450: 'Faldrim'} and sv['inst'] == {2834: ['party', 'Halle der Thane']}


def test_only_own_drop_records_with_their_own_items_reach_the_archive(tmp_path):
    # D-153: a heard record (no mine) stays out, an own one keeps only what its own window showed (oi)
    p = tmp_path / 'Amisia.lua'
    p.write_text(textwrap.dedent(r'''
    AmisiaDB = {
      ["drops"] = {
        ["v"] = 1, ["me"] = "00000001",
        ["k"] = {
          ["e0000001"] = { ["npc"] = 213450, ["inst"] = 2834, ["diff"] = 1, ["day"] = 270, ["o"] = "00000009",
                           ["it"] = { [219009] = 1 }, ["src"] = "G" },
          ["f0000001"] = { ["npc"] = 213460, ["inst"] = 2834, ["diff"] = 1, ["day"] = 270, ["o"] = "00000001",
                           ["it"] = { [219010] = 1, [219011] = 1 }, ["oi"] = { [219010] = 1 }, ["src"] = "G", ["mine"] = true },
        },
        ["npc"] = { [213450] = "Gehoerter Boss", [213460] = "Eigener Boss" },
        ["inst"] = { [2834] = { "party", "Halle der Thane" } },
        ["enc"] = {}, ["peers"] = {},
      },
    }
    '''), encoding='utf-8')
    sv = b.obs_from_sv(b.load_sv(str(p)))
    assert sorted(sv['k']) == ['f0000001'], 'a heard record stays out'
    assert sv['k']['f0000001']['it'] == {219010: 1}, 'only the own window\'s items'
    assert sv['npc'] == {213460: 'Eigener Boss'}, 'names only of the records taken'


def test_the_archive_merges_every_source_once(tmp_path):
    p = tmp_path / 'Amisia.lua'
    p.write_text(SV_DROPS, encoding='utf-8')
    arch = b.load_archive(str(tmp_path / 'none.json'))
    assert arch == {'v': 1, 'k': {}, 'npc': {}, 'inst': {}, 'enc': {}}
    parts = [b.obs_from_text(DROP_TEXT), b.obs_from_sv(b.load_sv(str(p)))]
    stats = [b.merge_obs(arch, part) for part in parts]
    assert stats[0] == {'new': 4, 'merged': 0} and stats[1] == {'new': 2, 'merged': 1}
    a1 = arch['k']['a0000001']
    assert a1['it'] == {219004: 1, 219006: 2, 219007: 1} and a1['o'] == '00000001', 'items at their largest count, the smaller origin'
    assert arch['npc'][213450] == 'Faldrim Ambossmahl', 'the first name stays'
    assert arch['inst'][2834] == ['party', 'Halle der Thane']
    assert arch['enc'][3020] == 'Geheimer Boss'
    # merging everything again changes nothing, in any order
    again = [b.merge_obs(arch, part) for part in reversed(parts)]
    assert all(s == {'new': 0, 'merged': 0} for s in again)
    path = tmp_path / 'drop_obs.json'
    b.save_archive(str(path), arch)
    assert b.load_archive(str(path)) == arch, 'the archive reads back the same'
    first = path.read_bytes()
    b.save_archive(str(path), b.load_archive(str(path)))
    assert path.read_bytes() == first, 'stable on disk'
    text = path.read_text(encoding='utf-8')
    for name in ('Vulo', 'Sturmwind', 'Fraktur'):
        assert name not in text, 'no player names in the archive'


def test_the_program_joins_the_drop_records_into_the_archive(tmp_path, monkeypatch):
    monkeypatch.setattr(b, 'DEFAULT_SV', str(tmp_path / 'missing' / 'Amisia.lua'))
    arch = tmp_path / 'drop_obs.json'
    # nothing observed yet: the archive is made, empty
    assert b.main(['--archive', str(arch)]) == 0
    assert arch.exists() and b.load_archive(str(arch))['k'] == {}
    text = tmp_path / 'drops.txt'
    text.write_text(DROP_TEXT, encoding='utf-8')
    assert b.main(['--archive', str(arch), '--drops', str(text)]) == 0
    assert sorted(b.load_archive(str(arch))['k']) == ['a0000001', 'a0000002', 'a0000003', 'a0000004']
    before = arch.read_bytes()
    assert b.main(['--archive', str(arch), '--drops', str(text)]) == 0
    assert arch.read_bytes() == before, 'the same text again changes nothing'
    # the SavedVariables Syncthing brings to the N100, read without --sv
    sv = tmp_path / 'Amisia.lua'
    sv.write_text(SV_DROPS, encoding='utf-8')
    monkeypatch.setattr(b, 'DEFAULT_SV', str(sv))
    assert b.main(['--archive', str(arch)]) == 0
    assert sorted(b.load_archive(str(arch))['k']) == ['a0000001', 'a0000002', 'a0000003', 'a0000004', 'c0000001', 'd0000001']
    # a file named with --sv instead of the default one
    other = tmp_path / 'other.json'
    assert b.main(['--archive', str(other), '--sv', str(sv)]) == 0
    assert sorted(b.load_archive(str(other))['k']) == ['a0000001', 'c0000001', 'd0000001']
    assert not list(tmp_path.glob('*.js')), 'nothing but the archive is written'


def _rec(day, items=None, o='3fa9c2e1'):
    return {'npc': 213450, 'inst': 2834, 'diff': 1, 'day': day, 'o': o, 'src': 'G', 'it': dict(items or {})}


def test_a_kill_on_both_sides_of_midnight_keeps_the_earlier_day():
    store = {}
    assert b.merge_record(store, 'a0000001', _rec(277)) == 'new'
    assert b.merge_record(store, 'a0000001', _rec(276)) == 'merged' and store['a0000001']['day'] == 276
    assert b.merge_record(store, 'a0000001', _rec(277)) == 'same' and store['a0000001']['day'] == 276


def test_no_day_after_today():
    today = b._today()
    assert b.check_record(_rec(today)) is not None
    assert b.check_record(_rec(today + 1)) is None, 'a wrong clock is not taken'


def test_the_source_collector_records():
    p = b.parse_collect_record
    q = p('q', "280;0;3344;1440:5234:4011;4455;1440:1:1;280604;5001,5002;34;30;AH;2000;Sturmrufer;;;Titel; mit Semikolon")
    assert q['giver'] == 3344 and q['gpos'] == (1440, 5234, 4011) and q['rewards'] == [280604] and q['choices'] == [5001, 5002]
    assert q['fac'] == 'AH' and q['pre'] == 2000 and q['title'] == 'Titel; mit Semikolon' and q['own'] == 0
    assert p('q', '280;0;-178000;1440;0;;;;0;0;;0;;;;Steckbrief')['gpos'] == (1440, None, None)
    v = p('s', '280;2;;6001:1520:L:6@Orgrimmar;Grimm')
    assert v['items'][6001] == {'price': 1520, 'flags': 'L', 'rep': '6@Orgrimmar'} and v['pos'] is None and v['own'] == 2
    w = p('w', '280;0;r;1411:1:1;0;7001:2;Wolf')
    assert w['items'] == {7001: 2} and w['class'] == 'r'
    for kind, bad in (('q', 'x;0;1;;0;;;;0;0;;0;;;;T'), ('q', '1;0;1;;0;;;;0;0;X;0;;;;T'), ('q', '1;0;1;1:20000:1;0;;;;0;0;;0;;;;T'),
                      ('q', '1;0;1;;0;;;'), ('s', '1;0;;1:2:Q:;N'), ('w', '1;0;z;;0;;N'), ('w', '1;0;n;;0;1:100;N'), ('q', None),
                      ('q', '1;0;1;;0;;;;0;0;;0;;;;T\n'), ('q', '1;1;0;;0;;;;0;0;;0;;;;T')):
        assert p(kind, bad) is None, bad
    # two files of two accounts: own values join, broken records are left out
    own = b.mark_collect_record
    obs = b.collect_observed([
        {'drops': {'me': 'a1'}, 'collect': {'ver': 3, 'q': {7: own('q', '280;0;1;;0;;5;;0;20;A;0;;;;Sieben', 'own'), 8: 'kaputt'},
                                            'w': {299: own('w', '280;0;;;0;7001:1;', 'own')}}},
        {'drops': {'me': 'b2'}, 'collect': {'ver': 3, 'q': {7: own('q', '281;0;0;;9;;6;;12;0;H;0;Geber;;;', 'own')},
                                            'w': {299: own('w', '279;0;r;1411:1:1;0;7001:3;Wolf', 'own')}, 's': []}},
        {'other': 1}])
    assert set(obs['q']) == {7} and obs['q'][7]['rewards'] == [5, 6] and obs['q'][7]['fac'] == 'AH' and obs['q'][7]['ender'] == 9
    assert obs['q'][7]['title'] == 'Sieben' and obs['q'][7]['qlevel'] == 12 and obs['q'][7]['day'] == 281
    assert obs['w'][299]['items'] == {7001: 3} and obs['w'][299]['name'] == 'Wolf'
    assert b.note_label('Quest: Sieben [7]') == 'Quest: Sieben'
