"""tools/effect_values.py: what an effect is worth, measured with the WoWSims simulation (F-358, D-265). The simulation
itself never runs here: a stand-in answers with known damage. Then the way of the values into the addon's data."""
import json
import os
import random
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_bis as bb  # noqa: E402
import effect_values as ev  # noqa: E402


def noisy(mean, sd, calls=None):
    def diff(seed, fights):
        if calls is not None:
            calls.append((seed, fights))
        return random.Random(seed).gauss(mean, sd) or 1e-9
    return diff


def test_a_clear_effect_gets_its_value_in_points():
    calls = []
    r = ev.measure(noisy(10.0, 0.4, calls), per_point=0.2)
    assert r['v'] == pytest.approx(50, abs=3) and r['ci'] <= 7.5 and r['n'] == ev.MIN_PAIRS
    seeds = [s for s, _ in calls[1:]]
    assert all(b - a >= ev.SEED_STEP > 100 * ev.FIGHTS for a, b in zip(seeds, seeds[1:])), \
        'close seeds share fights and fake precision'


def test_no_difference_at_all_means_the_simulation_does_not_know_it():
    calls = []

    def diff(seed, fights):
        calls.append(fights)
        return 0.0
    assert ev.measure(diff, 0.2) == {'none': 'unknown'} and calls == [ev.SCREEN_FIGHTS]


def test_noise_a_loss_and_a_trifle_get_no_value():
    assert ev.measure(noisy(0.0, 3.0), 0.2)['none'] == 'small'
    assert ev.measure(noisy(-5.0, 0.3), 0.2)['none'] == 'small'
    assert ev.measure(noisy(0.3, 0.01), 0.2)['none'] == 'small', 'less than MIN_WORTH points'
    wild = ev.measure(noisy(6.0, 9.0), 0.2)
    assert 'none' in wild or wild['v'] > wild['ci'], 'a value stands clear of zero'
    assert set(range(ev.MIN_PAIRS, ev.MAX_PAIRS + 1)) <= set(ev.T99)


def test_the_copy_has_the_stats_and_no_effect():
    item = {'id': 11815, 'name': 'Hand of Justice', 'type': 12, 'quality': 3, 'setName': 'S', 'setId': 7,
            'scalingOptions': {'0': {'stats': {'14': 12}, 'ilvl': 58, 'randPropPoints': 25}}, 'itemEffects': [{'buffId': 15601}]}
    copy = ev.twin(item)
    assert copy['scalingOptions'] == {'0': {'stats': {'14': 12}}} and 'itemEffects' not in copy
    assert copy['id'] >= ev.TWIN and copy['setId'] == 7, 'a piece in its set stays in it: only the effect goes'
    assert 'setId' not in ev.twin(item, keep_set=False)
    assert ev.twin(dict(item, id=1, name='Other'))['id'] == copy['id'], 'the same stats share a copy'


def test_an_item_goes_where_nothing_else_disturbs():
    gear = [{'id': 100 + i} for i in range(17)]
    got, slot = ev.place(gear, 'TRINKET', 5)
    assert slot == 13 and got[12] == {} and gear[12] == {'id': 112}, 'two on-use trinkets share a cooldown'
    got, slot = ev.place(gear, '2HWEAPON', 5)
    assert slot == ev.MAIN and got[ev.OFF] == {}
    assert ev.place(gear, 'WEAPON', 5, off=True)[1] == ev.OFF
    assert ev.place(gear, 'FINGER', 110)[0][10] == {}, 'the same ring is not worn twice'


def test_a_build_only_gets_weapons_it_fights_with():
    row = lambda loc, kind, sub: [loc, kind, sub, 55, 3, 1, 60, 0, 2.0, 0]  # noqa: E731
    assert ev.fits(row('2HWEAPON', 2, 1), ('2H',)) and not ev.fits(row('WEAPON', 2, 7), ('2H',))
    assert ev.fits(row('WEAPON', 2, 15), ('DAGGER',)) and not ev.fits(row('WEAPON', 2, 7), ('DAGGER',))
    assert ev.fits(row('TRINKET', 4, 0), ('2H',)) and not ev.fits(row('HOLDABLE', 4, 0), ('2H',))
    assert not ev.fits(row('BAG', 4, 0), None)
    only = row('TRINKET', 4, 0)
    only[7] = 64
    assert ev.has_class(only, 'SHAMAN') and not ev.has_class(only, 'MAGE')


def test_every_build_names_a_damage_spec_of_amisia():
    specs = {(s[0], s[1]): (s[3], s[4]) for s in bb.SPECS}
    for cls, spec, name, unit, how, _weapons, _dual in ev.BUILDS:
        role, model = specs[(cls, spec)]
        assert role == 'dps' and unit == ('SP' if model == 'caster' else 'AP'), name
        assert ('files' in how) != ('hand' in how)
    names = [b[2] for b in ev.BUILDS]
    assert len(set(names)) == len(names) and not any(n.endswith(' OH') for n in names)


def test_a_wrong_checksum_is_never_unpacked(tmp_path):
    with pytest.raises(SystemExit, match='not used'):
        ev.unpack(b'something else', str(tmp_path / 'cli'))
    assert not (tmp_path / 'cli').exists()


class FakeSim:
    """Counts runs; an item of EFFECT adds its damage, 100 points of a stat add 20."""
    EFFECT = {1: 10.0}

    def __init__(self):
        self.items = {1: {'id': 1, 'type': 12}, 2: {'id': 2, 'type': 12}}
        self.encounter, self.enchants, self.runs = {}, [], 0

    def character(self, how):
        return {'player': {'equipment': {'items': [{} for _ in range(17)]}}}

    def request(self, c, gear, seed, fights, bonus=None, fakes=()):
        return gear, seed, bonus

    def run(self, request, keep=False):
        gear, seed, bonus = request
        self.runs += 1
        return 1000 + random.Random(seed).gauss(0, 5) + (20 if bonus else 0) + sum(
            self.EFFECT.get(g.get('id'), 0) for g in gear)


def test_a_run_goes_on_where_the_last_one_stopped(tmp_path, monkeypatch):
    rows = {i: ['TRINKET', 4, 0, 55, 3, 1, 60, 0, 0, 0] for i in (1, 2)}
    monkeypatch.setattr(ev, 'planner', lambda: (rows, {1: 'x', 2: 'x'}, None))
    out = str(tmp_path / 'v.json')
    args = type('A', (), dict(out=out, only='items', build=None, limit=None, minutes=None, workers=2))
    sim = FakeSim()
    ev.Session(sim, args).go()
    with open(out, encoding='utf-8') as fh:
        data = json.load(fh)
    assert data['items']['1']['enhancement']['v'] == pytest.approx(50, abs=0.5)
    assert data['items']['2']['enhancement']['none'] == 'unknown'
    assert data['builds']['enhancement']['spec'] == 'SHAMAN/enh' and data['sim'] == ev.CLI_VERSION
    again = FakeSim()
    ev.Session(again, args).go()
    assert again.runs == 0, 'everything is known'
    assert data['open'] == {'items': []}, 'nothing is left open'
    # an item whose record changed is measured again, and so is one whose effect text did
    sim.items[1]['quality'] = 4
    before = sim.runs
    ev.Session(sim, args).go()
    assert sim.runs > before
    before = sim.runs
    monkeypatch.setattr(ev, 'planner', lambda: (rows, {1: 'x', 2: 'something new'}, None))
    ev.Session(sim, args).go()
    assert sim.runs > before
    # what is no longer in the planner leaves the file
    monkeypatch.setattr(ev, 'planner', lambda: (rows, {1: 'x'}, None))
    ev.Session(sim, args).go()
    assert list(ev.load_values(out)['items']) == ['1']


def run_args(tmp_path, **kw):
    return type('A', (), dict(dict(out=str(tmp_path / 'v.json'), only='items', build=None, limit=None, minutes=None, workers=2), **kw))


def test_half_a_spec_stays_open_and_an_error_is_tried_again(tmp_path, monkeypatch):
    rows = {i: ['TRINKET', 4, 0, 55, 3, 1, 60, 0, 0, 0] for i in (1, 2)}
    monkeypatch.setattr(ev, 'planner', lambda: (rows, {1: 'x', 2: 'x'}, None))
    args = run_args(tmp_path, build=['arms'])
    ev.Session(FakeSim(), args).go()
    data = ev.load_values(args.out)
    assert 'arms' in data['items']['1'] and '1' in data['open']['items'], 'the other characters are missing'
    assert bb.effect_worth(args.out) == {}, 'half a spec would look too good'

    class Broken(FakeSim):
        def run(self, request, keep=False):
            if any(g.get('id') == 1 for g in request[0]):
                raise KeyError('dps')       # not an error the tool expects
            return super().run(request, keep)
    args = run_args(tmp_path, out=str(tmp_path / 'w.json'))
    ev.Session(Broken(), args).go()
    data = ev.load_values(args.out)
    assert data['items']['2'] and data['items']['1']['enhancement']['none'].startswith('error'), 'the rest is measured and saved'
    assert '1' in data['open']['items'] and '2' not in data['open']['items']
    ev.Session(FakeSim(), args).go()
    assert ev.load_values(args.out)['items']['1']['enhancement']['v'] == pytest.approx(50, abs=0.5)


def test_a_class_set_does_nothing_for_another_class(tmp_path, monkeypatch):
    rows = {1: ['TRINKET', 4, 0, 55, 3, 1, 60, 0, 0, 0]}
    monkeypatch.setattr(ev, 'planner', lambda: (rows, {1: 'x'}, None))

    class OtherClass(FakeSim):
        def run(self, request, keep=False):
            if any(g.get('id') == 1 for g in request[0]):
                raise ev.SimError("{'message': 'interface conversion: *mage.Mage is not warlock.WarlockAgent'}")
            return super().run(request, keep)
    args = run_args(tmp_path)
    ev.Session(OtherClass(), args).go()
    data = ev.load_values(args.out)
    assert data['items']['1']['arcane']['none'] == 'unknown' and data['open'] == {'items': []}


def test_an_old_none_settles_nothing(tmp_path, monkeypatch):
    rows = {1: ['TRINKET', 4, 0, 55, 3, 1, 60, 0, 0, 0]}
    monkeypatch.setattr(ev, 'planner', lambda: (rows, {1: 'x'}, None))
    args = run_args(tmp_path)
    ev.Session(FakeSim(), args).go()
    data = ev.load_values(args.out)
    for name in ('arms', 'fury'):
        data['items']['1'][name] = {'none': 'unknown', 'h': 'of another day', 't': ev.text_hash('x')}
    ev.save_values(data, args.out)
    ev.Session(FakeSim(), args).go()
    got = ev.load_values(args.out)['items']['1']
    assert got['arms']['v'] == pytest.approx(50, abs=0.5) and got['fury']['v'] == pytest.approx(50, abs=0.5)


def test_an_effect_bound_to_an_area_is_not_measured():
    rows = {1: ['TRINKET', 4, 0, 55, 3, 1, 60, 0, 0, 0]}
    sim = FakeSim()
    assert ev.item_jobs(sim, rows, {1: 'x'}, bb.usable)
    sim.items[1]['areaTypes'] = [1]
    assert not ev.item_jobs(sim, rows, {1: 'x'}, bb.usable)


def test_a_set_bonus_is_measured_alone(tmp_path):
    """The character wears three more pieces of the set: they become copies, or the bonus of five would be measured."""
    locs = ['HEAD', 'SHOULDER', 'CHEST', 'LEGS', 'FEET']
    s = ev.Session(FakeSim(), run_args(tmp_path, only='sets'))
    s.sim.items = {i: {'id': i, 'type': i, 'setId': 9, 'setName': 'S'} for i in range(1, 6)}
    s.rows = {i + 1: [loc, 4, 4, 55, 3, 1, 60, 0, 0, 0] for i, loc in enumerate(locs)}
    gear = [{} for _ in range(17)]
    for i, loc in ((3, 'CHEST'), (4, 'LEGS'), (5, 'FEET')):
        gear[ev.SLOT[loc]] = {'id': i, 'enchant': 77}
    s.char = lambda b: ({}, gear, 1.0, 'h')
    worn, bare, fakes = s.set('9:2', 0, (1, 2), False)

    def pieces(g):
        return sum(1 for x in g if x.get('id') in s.sim.items)
    assert pieces(worn) == 2 and pieces(bare) == 1
    assert worn[ev.SLOT['CHEST']]['enchant'] == 77 and {f['id'] for f in fakes} >= {x['id'] for x in worn + bare if x.get('id', 0) > 9}
    assert all('setId' not in f for f in fakes)
    # both runs name every copy they wear to the simulation, which refuses an unknown id
    s.hash_of = lambda job: 'h'
    seen = []

    def request(c, gear, seed, fights, bonus=None, fakes=()):
        known = set(s.sim.items) | {f['id'] for f in fakes}
        assert all(g['id'] in known for g in gear if g.get('id')), 'No item with id'
        seen.append(len(fakes))
        return gear, seed, bonus
    s.sim.request = request
    assert s.measured(('sets', '9:2', 0, (1, 2), False))[0] == {'none': 'unknown'} and seen == [3, 4]


def test_the_smallest_value_of_a_spec_reaches_the_addon(tmp_path):
    builds = {'arms': {'spec': 'WARRIOR/dps', 'unit': 'AP'}, 'fury': {'spec': 'WARRIOR/dps', 'unit': 'AP'},
              'frost': {'spec': 'MAGE/frost', 'unit': 'SP'}}
    t = {'t': ev.text_hash('x')}
    data = {'sim': ev.CLI_VERSION, 'open': {'items': ['7']}, 'builds': builds,
            'items': {'5': {'arms': dict(t, v=40.4), 'fury': dict(t, v=31.6), 'fury OH': dict(t, v=12), 'frost': dict(t, none='unknown')},
                      '6': {'arms': dict(t, v=40), 'fury': dict(t, none='small', v=1)}, '7': {'arms': dict(t, v=90)}},
            'sets': {'41:2': {'fury': {'v': 20}}, '41:4': {'fury': {'v': 7}}}, 'enchants': {'1900': {'arms': {'v': 60}, 'fury OH': {'v': 30}}}}
    p = str(tmp_path / 'v.json')
    ev.save_values(data, p)
    assert ev.load_values(p) == data, 'written and read alike'
    worth = bb.effect_worth(p)
    assert worth == {'WARRIOR/dps': {'u': 'AP', 'I': {5: 32}, 'O': {5: 12}, 'S': {41: {2: 20, 4: 7}}, 'E': {1900: 60},
                                     'EO': {1900: 30}}}
    text = '\n'.join(bb.render_worth(worth))
    assert '["WARRIOR/dps"] = { u = "AP",' in text and 'S = { [41] = { [2] = 20, [4] = 7 } },' in text
    assert bb.effect_worth(str(tmp_path / 'none.json')) == {}
    # what changed since the measurement counts no more: the effect's text, a bonus that is plain stats now
    sets = {41: {'b': [[2, ''], [4, ''], [4, 'ATTACK_POWER=5']]}}
    got = bb.effect_worth(p, fx={5: 'x'}, sets=sets)['WARRIOR/dps']
    assert got['I'] == {5: 32} and got['S'] == {41: {2: 20}}
    assert 'I' not in bb.effect_worth(p, fx={5: 'y'}, sets=sets)['WARRIOR/dps']
    ev.save_values(dict(data, sim='v0.1'), p)
    assert bb.effect_worth(p) == {}, 'values of another simulation'
