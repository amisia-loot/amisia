"""tools/build_finds.py (F-356, D-259): the finds of players outside the guild. What is not valid or of a blocked sender stays out, a value
counts only where two senders say it, an own value always wins, and without finds every build stays as it was."""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_finds  # noqa: E402
import build_scan  # noqa: E402

A, B, C = 'aaaaaaaa', 'bbbbbbbb', 'cccccccc'


def quest(giver=3344, gpos='1411:5234:4011', ender=4455, obj='Bringt den Schlüssel', minlvl=0, own=0):
    return f'100;{own};{giver};{gpos};{ender};1411:1000:2000;280604;;34;{minlvl};H;0;Sturmrufer;Grimm;{obj};Die Waffen'


def sv(recs, blocked=(), accounts=None):
    t = {}
    for sid, r in recs.items():
        t[sid] = {'at': 1, 'c': (accounts or {}).get(sid), 'r': {k: f'{at};abcd;{v}' for k, (at, v) in r.items()}}
    return {'finds': {'v': 1, 'box': {'salt': 'geheimgeheimgehe', 't': t, 'blocked': {b: True for b in blocked}}}}


KILL = '11502;409;9;100;672;G;17182:1'


def two():
    arch = build_finds.empty()
    got = build_finds.absorb(arch, sv({
        A: {'q2001': (50, quest()), 'dabcdef01': (60, KILL), 's904': (50, '100;0;1411:2500:7500;6001:1520::;Grimm')},
        B: {'q2001': (55, quest(gpos='1411:5290:3990')), 'dabcdef02': (70, '11502;409;9;101;672;G;17182:1,18815:1')}}))
    assert got == {'new': 5, 'changed': 0, 'bad': 0, 'blocked': 0}
    return arch


def test_absorb_checks_every_record_and_keeps_no_salt(tmp_path):
    arch = build_finds.empty()
    got = build_finds.absorb(arch, sv({
        A: {'q1': (5, quest(own=1)), 'q2': (5, quest(minlvl=30)), 'x3': (5, quest()), 'q4': (5, 'kaputt'), 'd00000001': (5, '1;2;3'),
            'd00000002': (5, '11502;409;9;99999;672;G;17182:1'), 'q5': (5, quest())},
        'kein-hex!': {'q6': (5, quest())}}))
    assert got['bad'] == 6 and list(arch['t']) == ['q5']
    p = tmp_path / 'finds.json'
    assert build_finds.write(p, build_finds.text(arch)) and not build_finds.write(p, build_finds.text(arch))
    assert build_finds.load(p) == arch and 'geheim' not in p.read_text(encoding='utf-8')
    assert build_finds.absorb(arch, {}) == {'new': 0, 'changed': 0, 'bad': 0, 'blocked': 0}
    # a file changed by hand: what is not valid stays out
    p.write_text(json.dumps({'v': 1, 'at': 5, 't': {'q5': {A: 'kaputt'}, 'q7': 3}}), encoding='utf-8')
    assert build_finds.load(p)['t'] == {}


def test_a_blocked_sender_goes_also_from_the_archive():
    arch = two()
    got = build_finds.absorb(arch, sv({}, blocked=[A]))
    assert got['blocked'] == 3 and all(A not in w for w in arch['t'].values()) and 's904' not in arch['t'] and 'q2001' in arch['t']


def test_the_marker_says_up_to_when():
    arch = two()
    assert arch['at'] == 70 and re.search(r'^ns\.FINDS_DONE = 70$', build_finds.marker_text(arch), re.M)


def test_two_senders_make_a_value_one_does_not():
    arch = two()
    got = build_scan.collect_observed(build_finds.as_dbs(arch))
    q = got['q'][2001]
    # two players at one NPC stand some steps apart: one place
    assert q['giver'] == 3344 and q['gpos'] == (1411, 5234, 4011) and q['obj'] == 'Bringt den Schlüssel' and q['minlvl'] == 0
    assert 904 not in got['s'], 'a vendor only one player saw'
    # an own value wins over both
    own = {'drops': {'me': 'mine'}, 'collect': {'ver': 3, 'q': {2001: f'100;1;77;;0;;;;0;0;;0;;;;'}, 's': {}, 'w': {}}}
    assert build_scan.collect_observed([own] + build_finds.as_dbs(arch))['q'][2001]['giver'] == 77
    # places far apart are two places: neither counts
    far = build_finds.empty()
    build_finds.absorb(far, sv({A: {'q9': (1, quest())}, B: {'q9': (1, quest(gpos='1411:9000:9000'))}}))
    assert build_scan.collect_observed(build_finds.as_dbs(far))['q'][9]['gpos'] is None


def test_quests_take_only_what_is_missing_and_only_of_the_same_giver():
    arch = two()
    obs = {2001: {'day': 1, 'giver': 77, 'objective': 'Eigener Text'}}
    assert build_finds.fill_quests(obs, arch) == 1
    assert obs[2001]['giver'] == 77 and 'gpos' not in obs[2001] and obs[2001]['objective'] == 'Eigener Text'
    assert obs[2001]['ender'] == 4455 and obs[2001]['ename'] == 'Grimm'
    new = {}
    build_finds.fill_quests(new, arch)
    assert new[2001]['gname'] == 'Sturmrufer' and new[2001]['objective'] == 'Bringt den Schlüssel'


def test_drops_need_two_senders():
    arch = two()
    assert build_finds.drops(arch) == {11502: {17182: 2}}
    items = {17182: [{'k': 'm', 'npc': 11502, 'name': 'Ragnaros'}]}
    assert build_finds.add_item_sources(items, arch) == 0 and len(items[17182]) == 1
    items = {}
    assert build_finds.add_item_sources(items, arch) == 1 and items == {17182: [{'k': 'm', 'npc': 11502, 'name': None}]}
    assert build_finds.add_item_sources({}, arch, item_ok=lambda i: False) == 0


def test_the_report_names_what_is_contradicted(tmp_path):
    arch = two()
    build_finds.absorb(arch, sv({C: {'q2001': (80, quest(giver=1))}}))
    p = tmp_path / 'finds.json'
    build_finds.write(p, build_finds.text(arch))
    line = build_finds.report_line(p)
    assert line == f'Funde von Spielern: 4 Sätze von 3 Absendern, 0 bestätigt, 1 widersprochen (q2001 von {A}/{B}/{C}).'
    assert build_finds.report_line(tmp_path / 'nichts.json') is None


def test_no_finds_change_nothing():
    none = build_finds.empty()
    obs = {1: {'day': 1}}
    assert build_finds.as_dbs(none) == [] and build_finds.fill_quests(obs, none) == 0 and obs == {1: {'day': 1}} and build_finds.drops(none) == {}


def test_the_shipped_marker_is_current():
    with open(build_finds.MARKER, encoding='utf-8') as fh:
        assert fh.read() == build_finds.marker_text(build_finds.load())


def test_two_characters_of_one_account_are_one_witness():
    arch = build_finds.empty()
    build_finds.absorb(arch, sv({A: {'q9': (1, quest()), 'dabcdef01': (1, KILL)}, B: {'q9': (1, quest()), 'dabcdef02': (1, KILL)}},
                                accounts={A: C, B: C}))
    assert arch['c'] == {A: C, B: C} and build_finds.drops(arch) == {} and build_finds.summary(arch)['confirmed'] == 0
    assert 9 not in build_scan.collect_observed(build_finds.as_dbs(arch))['q']


def test_hearsay_of_the_guild_and_one_stranger_are_no_two_witnesses():
    arch = build_finds.empty()
    build_finds.absorb(arch, sv({A: {'q9': (1, quest())}}))
    guild = {'drops': {'me': 'mine'}, 'collect': {'ver': 3, 'q': {9: quest()}, 's': {}, 'w': {}}}
    observed = build_scan.collect_observed([guild])
    assert build_finds.fill_observed(observed, arch) == 0 and 9 not in observed['q']
    two_ = two()
    assert build_finds.fill_observed(observed, two_) == 1 and observed['q'][2001]['giver'] == 3344
    observed['q'][2001] = {'giver': 1}
    assert build_finds.fill_observed(observed, two_) == 0 and observed['q'][2001] == {'giver': 1}


def test_finds_of_a_branch_not_merged_yet_stay(tmp_path):
    """The author's PC gets a branch's marker and lets the finds go; the next build from main must still have them."""
    archive, marker = tmp_path / 'finds.json', tmp_path / 'FindsDone.lua'
    old = two()
    arch = build_finds.update(archive, [], marker, log=lambda *a: None, branches=lambda: [old])
    assert arch['t'] == old['t'] and arch['at'] == 70 and build_finds.load(archive)['t'] == old['t']
    assert build_finds.join(arch, old) == 0


def test_the_marker_never_runs_ahead(monkeypatch):
    arch = build_finds.empty()
    build_finds.absorb(arch, sv({A: {'q9': (999, quest())}}), until=500)
    assert arch['at'] == 500
    monkeypatch.setattr(build_finds, 'MAX_KEYS', 1)
    build_finds.absorb(arch, sv({A: {'q10': (600, quest())}}))
    assert arch['at'] == 500 and list(arch['t']) == ['q9']
    # a record that says nothing is none
    assert not build_finds.valid('q1', '0;0;0;;0;;;;0;0;;0;;;;') and not build_finds.valid('s5', '5;0;;;Grimm')
