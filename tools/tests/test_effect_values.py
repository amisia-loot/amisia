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
    # another way to play the spec that has no value settles it: the smallest counts
    warrior = data['items']['2']
    assert len([n for n in ('arms', 'fury') if n in warrior]) >= 1
    # an item whose record changed is measured again
    sim.items[1]['quality'] = 4
    before = sim.runs
    ev.Session(sim, args).go()
    assert sim.runs > before


def test_the_smallest_value_of_a_spec_reaches_the_addon(tmp_path):
    builds = {'arms': {'spec': 'WARRIOR/dps', 'unit': 'AP'}, 'fury': {'spec': 'WARRIOR/dps', 'unit': 'AP'},
              'frost': {'spec': 'MAGE/frost', 'unit': 'SP'}}
    data = {'sim': 'v', 'builds': builds,
            'items': {'5': {'arms': {'v': 40.4}, 'fury': {'v': 31.6}, 'fury OH': {'v': 12}, 'frost': {'none': 'unknown'}},
                      '6': {'arms': {'v': 40}, 'fury': {'none': 'small', 'v': 1}}},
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
