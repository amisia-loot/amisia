"""tools/build_bis.py: the extract of the wago CSVs (fixture CSVs written here, never the real
ones), the conversions and in-game measurements, the derivation of the weights (signs, unit,
fixpoint, tank and Hardcore), the computed stats with their 98 % check, sets, observed random
suffixes, the dungeon facts with their bosses' NPC ids, the drop base stock, and a whole build into
a temporary folder (own header, valid Lua, the same twice)."""
import csv
import json
import math
import os
import re
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import build_bis as bb  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)

BUILD = '1.60.1.99999'


def write_csv(folder, table, header, rows):
    path = os.path.join(folder, f'{table}.{BUILD}.csv')
    with open(path, 'w', encoding='utf-8', newline='') as fh:
        w = csv.writer(fh)
        w.writerow(header)
        w.writerows(rows)
    return path


SPARSE_HEADER = (['ID', 'Display_lang', 'InventoryType', 'OverallQualityID', 'ItemLevel', 'RequiredLevel', 'ItemSet']
                 + [f'StatModifier_bonusStat_{i}' for i in range(10)] + [f'StatPercentEditor_{i}' for i in range(10)])


def sparse_row(iid, inv, q, ilvl, stats=(), item_set=0, req=0):
    ids = [s for s, _ in stats] + [-1] * (10 - len(stats))
    alloc = [a for _, a in stats] + [0] * (10 - len(stats))
    return [iid, f'Item {iid}', inv, q, ilvl, req, item_set] + ids + alloc


def rpp_rows():
    head = ['ID'] + [f'{q}_{i}' for q in ('GoodF', 'SuperiorF', 'EpicF') for i in range(5)]
    rows = []
    for ilvl in range(1, 81):
        # a simple budget: item level per slot column 0, less for the others
        rows.append([ilvl] + [round(ilvl * f * m, 2) for f in (0.5, 0.65, 0.8) for m in (1, 0.75, 0.55, 0.42, 0.3)])
    return head, rows


@pytest.fixture
def wago(tmp_path):
    folder = tmp_path / 'wago'
    folder.mkdir()
    write_csv(folder, 'ItemSparse', SPARSE_HEADER, [
        sparse_row(1001, 1, 2, 30, [(4, 6000), (7, 4000)], item_set=7),   # head: strength, stamina
        sparse_row(1002, 7, 3, 40, [(5, 7000), (6, 3000)], item_set=7),   # legs: intellect, spirit
        sparse_row(1003, 13, 2, 30, [(7, 10000)]),                        # a one-hand weapon: no SC
        sparse_row(1004, 4, 1, 5, []),                                    # a shirt: no gear
        sparse_row(1005, 8, 2, 20, []),                                   # feet without stats: left out
        sparse_row(1006, 10, 2, 20, [(3, 10000), (999, 5000)]),           # an unknown stat id is skipped
    ])
    head, rows = rpp_rows()
    write_csv(folder, 'RandPropPoints', head, rows)
    write_csv(folder, 'ItemSet', ['ID', 'Name_lang'] + [f'ItemID_{i}' for i in range(17)],
              [[7, 'Garb of Tests', 1001, 1002] + [0] * 15, [8, 'Lonely', 1003] + [0] * 16])
    write_csv(folder, 'ItemSetSpell', ['ID', 'SpellID', 'ChrSpecID', 'Threshold', 'ItemSetID'],
              [[1, 501, 0, 2, 7], [2, 502, 0, 2, 7]])
    write_csv(folder, 'SpellEffect', ['ID', 'SpellID', 'EffectIndex', 'Effect', 'EffectAura', 'EffectBasePointsF',
                                      'EffectMiscValue_0'],
              [[1, 501, 0, 6, 29, 12, 0], [2, 502, 0, 6, 42, 5, 0], [3, 999, 0, 6, 29, 1, 0]])
    write_csv(folder, 'LFGDungeons', ['ID', 'Name_lang', 'TypeID', 'ContentTuningID'],
              [[1, 'Wailing Caverns', 0, 11], [57, 'Elwynn Forest', 4, 12]])
    write_csv(folder, 'ContentTuning', ['ID', 'MinLevel', 'MaxLevel'], [[11, 17, 24], [12, 1, 60]])
    return str(folder)


# ---------------------------------------------------------------- the extract
def test_extract_keeps_only_what_the_build_uses(wago):
    gd = bb.extract(wago)
    assert gd['build'] == BUILD
    assert set(gd['items']) == {1001, 1002, 1003, 1006}, 'gear with stats or a set; no shirt, no statless feet'
    # inventory type, quality, item level, required level, set, allocations, then class and subclass (no
    # Item table here: unknown), weapon delay in ms, damage variance and the caster flag
    assert gd['items'][1001] == [1, 2, 30, 0, 7, [[4, 6000], [7, 4000]], None, None, 0, 0, 0]
    assert gd['rpp'][30]['GoodF'][0] == 15.0
    assert gd['sets'] == {7: {'name': 'Garb of Tests', 'items': [1001, 1002]}}, 'a set needs two items'
    assert gd['setspells'][7] == [[2, 501], [2, 502]]
    assert set(gd['spells']) == {501, 502}, 'only the spells of set bonuses'
    assert gd['lfg'] == {1: ['Wailing Caverns', 17, 24]}, 'dungeons only, levels from ContentTuning'
    # what wago does not publish for Forever is named, with what is missing in the folder
    for t in ('ItemRandomSuffix', 'ItemRandomProperties', 'gtCombatRatings', 'gtChanceToMeleeCrit', 'Item',
              'SpellItemEnchantment'):
        assert t in gd['missing'], t


def test_gamedata_round_trip(wago, tmp_path):
    gd = bb.extract(wago)
    path = tmp_path / 'gd.json'
    bb.save_gamedata(gd, str(path))
    back = bb.load_gamedata(str(path))
    assert back['items'] == gd['items'] and back['rpp'] == gd['rpp'] and back['sets'] == gd['sets']
    text = path.read_text(encoding='utf-8')
    bb.save_gamedata(back, str(path))
    assert path.read_text(encoding='utf-8') == text, 'the same file twice'


def test_find_csv_takes_the_newest_build(tmp_path):
    for b in ('1.60.1.70100', '1.60.1.70235'):
        (tmp_path / f'ItemSparse.{b}.csv').write_text('ID\n', encoding='utf-8')
    assert bb.find_csv(str(tmp_path), 'ItemSparse').endswith('ItemSparse.1.60.1.70235.csv')
    assert bb.find_csv(str(tmp_path), 'ItemSet') is None
    assert bb.find_csv(str(tmp_path / 'nowhere'), 'ItemSparse') is None


# ---------------------------------------------------------------- computed stats
def test_computed_stats_from_allocation_and_budget(wago):
    gd = bb.extract(wago)
    # head (column 0), uncommon: budget 15 at item level 30
    assert bb.computed_stats(gd, 1001) == {'STRENGTH': 9, 'STAMINA': 6}
    # legs, rare, item level 40: budget 26
    assert bb.computed_stats(gd, 1002) == {'INTELLECT': 18, 'SPIRIT': 8}
    assert bb.computed_stats(gd, 1003) is None, 'weapons get no computed stats'
    assert bb.computed_stats(gd, 1006) == {'AGILITY': 8}, 'the unknown stat is left out'
    assert bb.computed_stats(gd, 4242) is None


def test_the_check_against_scans(wago):
    gd = bb.extract(wago)
    rate, n, misses = bb.check_computed(gd, {1001: 'STRENGTH=9;STAMINA=6;RESISTANCE0_NAME=80',
                                             1002: 'INTELLECT=18;SPIRIT=8', 1003: 'STAMINA=4'})
    assert (rate, n, misses) == (1.0, 2, []), 'armour ignored, the weapon not checked'
    rate, n, misses = bb.check_computed(gd, {1001: 'STRENGTH=9;STAMINA=7', 1002: 'INTELLECT=18;SPIRIT=8'})
    assert rate == 0.5 and n == 2 and misses[0][0] == 1001


# ---------------------------------------------------------------- conversions and measurements
def test_rating_curve_matches_gear_lua():
    c = bb.Conv()
    assert math.isclose(c.rating_pp('HIT', 60) * 10, 1)
    assert math.isclose(c.rating_pp('CRIT', 60) * 14, 1)
    assert math.isclose(c.rating_pp('HIT', 34), 2 * c.rating_pp('HIT', 60))
    assert c.rating_pp('HIT', 5) == c.rating_pp('HIT', 10)


REAL_LINE = ('AMISIA-WERTE 1 SHAMAN 18 race=Orc hp=509 mana=553 str=53,53,15,0 agi=35,35,11,0 sta=53,53,15,0 '
             'int=34,34,0,0 spi=48,48,9,0 apstr=106 apagi=0 apsta=0 apint=0 apspi=0 crit=11.563 rcrit=2.403 sc2=10.2516 '
             'sc3=10.2516 sc4=10.2516 sc5=10.2516 sc6=10.2516 sc7=10.2516 dodge=5.483 parry=0 block=4.8 ap=156,0,0 '
             'rap=0,0,0 regen=12.001,0.001 hm=0,0 hr=0,0 hs=0,0 cm=0,0 cr=0,0 cs=0,0 am=0,0 ar=0,0 as=0,0 def=0,0 dr=0,0 '
             'pr=0,0 br=0,0 exp=0,0')


def test_the_self_test_line():
    """The first line from the game (2026-10-06): one shaman at 18 without any rating."""
    s = bb.parse_werte(REAL_LINE)
    assert s['class'] == 'SHAMAN' and s['level'] == 18 and s['race'] == 'Orc'
    assert s['agi'] == 35 and s['int'] == 34 and s['str'] == 53, 'the effective value of base,effective,plus,minus'
    assert s['crit'] == 11.563 and s['spellcrit'] == 10.2516 and s['apstr'] == 106 and s['ap'] == 156
    assert s['ratings']['CRIT'] == [0, 0] and s['ratings']['HIT'] == [0, 0]
    m = bb.derive_measured([s])
    # no rating to pin, and one point cannot separate base crit from agility per percent
    assert m['rating60'] == {} and m['agiPerCritScale'] == {} and m['intPerCritScale'] == {}
    assert m['unpinned'] == ['SHAMAN 18'] and m['sources'] == ['SHAMAN 18']
    # shamans get two attack power per strength (the planner's assumption)
    assert s['apstr'] == 2 * s['str']


def test_measured_slopes_and_ratings(tmp_path):
    a = bb.parse_werte('AMISIA-WERTE 1 ROGUE 60 agi=300,300,0,0 crit=20 int=40,40,0,0 sc2=2 cm=28,2 hm=20,1.6')
    b = bb.parse_werte('AMISIA-WERTE 1 ROGUE 60 agi=271,271,0,0 crit=19 int=40,40,0,0 sc2=2')
    m = bb.derive_measured([a, b])
    assert m['rating60']['CRIT'] == 14 and m['rating60']['HIT'] == 12.5, 'one rating pair pins its kind'
    # 29 agility for 1 % between the two: the default for rogues at 60
    assert m['agiPerCritScale']['ROGUE'] == pytest.approx(1.0)
    assert 'ROGUE' not in m['intPerCritScale'], 'the same intellect pins nothing'
    assert m['unpinned'] == []
    old = bb.parse_werte('AMISIA-WERTE level=60 class=ROGUE agi=300 crit=10.35;cr_CRIT=28:2 junk=x')
    assert old['level'] == 60 and old['class'] == 'ROGUE' and old['ratings']['CRIT'] == [28, 2], 'the older test form'
    path = tmp_path / 'measured.json'
    path.write_text(json.dumps({'samples': [a, b], 'overrides': {'manaPerSpirit5': {'MAGE': 0.7}}}), encoding='utf-8')
    c = bb.Conv(bb.load_measured(str(path)))
    assert c.rating60['HIT'] == 12.5 and c.spirit['MAGE'] == 0.7 and c.sources == ['ROGUE 60', 'ROGUE 60']
    assert bb.Conv(bb.load_measured(str(tmp_path / 'none.json'))).rating60 == bb.RATING_60


def test_the_committed_measurements_load():
    """tools/bis_measured.json: the shaman at 18 with and without an agility item pins the slope
    (8.79 agility per percent, about 1.46 times Classic's curve) and the base crit; the paladin at 9
    is a single point. Unmeasured classes take the shaman's factor."""
    m = bb.load_measured(bb.MEASURED)
    assert m['agiPerCritScale']['SHAMAN'] == pytest.approx(8.79 / 6.0, rel=0.01)
    assert m['baseCrit']['SHAMAN'] == pytest.approx(7.58, abs=0.01)
    assert 'PALADIN 9' in m['unpinned'] and 'PALADIN' not in m['agiPerCritScale']
    c = bb.Conv(m)
    assert c.agi_per_crit('SHAMAN', 18) == pytest.approx(8.79, rel=0.01)
    assert c.agi_per_crit('PALADIN', 9) == pytest.approx(20 * 10 / 60 * m['agiPerCritScale']['SHAMAN'])
    assert c.base_crit('PALADIN') == bb.BASE_CRIT['PALADIN'] and c.base_crit('SHAMAN') == pytest.approx(7.58, abs=0.01)
    # the paladin's point as a check of that estimate: within a percent of crit
    pal = next(s for s in json.load(open(bb.MEASURED, encoding='utf-8'))['samples'] if s['class'] == 'PALADIN')
    assert abs(c.base_crit('PALADIN') + pal['agi'] / c.agi_per_crit('PALADIN', 9) - pal['crit']) < 1.0


# ---------------------------------------------------------------- the weights
def ref(cls, level, **kw):
    r = {'level': level, 'hit': 0, 'spellhit': 0, 'critRating': 0, 'spellCritRating': 0, 'dodgeRating': 0,
         'parryRating': 0, 'block': 0, 'def': 0, 'AP': 0, 'RAP': 0, 'FAP': 0, 'SPP': 0, 'SPD': 0, 'HEAL': 0, 'MP5': 0,
         'ARMOR': 0, 'BLOCKVAL': 0, 'wDPS': 40, 'speed': 3.3, 'ohDPS': 0, 'rDPS': 30, 'rSpeed': 2.8, 'plan': '2H'}
    for k in ('STR', 'AGI', 'STA', 'INT', 'SPI'):
        r[k] = bb.base_attr(cls, level, k)
    for s in bb.SCHOOLS:
        r[s] = 0
    r.update(kw)
    return r


@pytest.mark.parametrize('cls,key,model,p', [(s[0], s[1], s[4], s[5]) for s in bb.SPECS])
def test_every_spec_derives_sane_weights(cls, key, model, p):
    conv = bb.Conv()
    for level in (9, 30, 60):
        speed, hard, shown = bb.derive(cls, model, p, ref(cls, level, ARMOR=300 + 30 * level), conv)
        unit = bb.UNIT[model]
        assert speed[unit] == 1, f'{cls} {key}: the unit weighs 1'
        bb.check_signs(cls, key, speed)
        assert all(v >= 0 for k, v in speed.items()), f'{cls} {key}: no negative weight'
        # Hardcore adds survival: stamina never weighs less, for a damage dealer more
        assert hard['STA'] >= speed['STA']
        if model != 'tank':
            assert hard['STA'] > speed['STA'] and hard.get('ARMOR', 0) > speed.get('ARMOR', 0)
        assert p['why'] and '–' not in p['why'] and '...' not in p['why']


def test_physical_weights_follow_the_formula():
    conv = bb.Conv()
    p = dict(ap_str=2, ap_agi=0, r_spec=0, plan='2H', mana100=0)
    r = ref('WARRIOR', 60, AP=100, wDPS=50)
    w, shown = bb.phys_weights('WARRIOR', p, r, conv)
    ap = 100 + 2 * r['STR'] + 3 * 60 - 20
    B = 50 + ap / 14
    c = (r['AGI'] / conv.agi_per_crit('WARRIOR', 60)) / 100
    assert shown['AP'] == round(ap)
    assert w['CRIT'] == pytest.approx(14 * 0.01 * B / (1 + c))
    t = 1 - 0.08 - 0.056
    assert w['HIT'] == pytest.approx(14 * 0.01 * B / t)
    assert w['DPS'] == 14 and w['STR'] == 2
    assert w['AGI'] == pytest.approx(w['CRIT'] / conv.agi_per_crit('WARRIOR', 60))
    # weapon speed only with specials
    assert 'SPD_2H' not in w
    w2, _ = bb.phys_weights('WARRIOR', dict(p, r_spec=0.2), r, conv)
    assert w2['SPD_2H'] == pytest.approx(14 * 0.2 * B / (1 + 0.2 * 3.3), rel=1e-3) and w2['SPDREF_2H'] == 3.3
    # an off hand: half the damage, more misses
    assert w2['OHDPS'] == pytest.approx(0.5 * (1 - 0.27 - 0.056) / (1 - 0.08 - 0.056), rel=1e-3)


def test_tank_weights_are_the_derivative_of_effective_health():
    conv = bb.Conv()
    p = dict(parry=True, block=True, armor_mult=1.0, threat='WARRIOR')
    r = ref('WARRIOR', 60, ARMOR=5000)
    w, _ = bb.tank_weights('WARRIOR', p, r, conv)

    def eh(armor_items, sta):
        rr = dict(r, ARMOR=armor_items, STA=sta)
        hp = bb.base_hp('WARRIOR', 60) + 10 * rr['STA']
        K = 400 + 85 * 62
        armor = rr['ARMOR'] + 2 * rr['AGI']
        dodge = (rr['AGI'] / conv.agi_per_crit('WARRIOR', 60)) / 100
        av = min(0.6, 0.05 + dodge + 0.05 + 0.3 * 0.05)
        return hp * (armor + K) / K / (1 - av)
    d_sta = eh(5000, r['STA'] + 1) - eh(5000, r['STA'])
    d_arm = eh(5001, r['STA']) - eh(5000, r['STA'])
    assert w['STA'] == 1
    assert w['ARMOR'] == pytest.approx(d_arm / d_sta, rel=1e-3)
    assert w['DODGE'] > 0 and w['PARRY'] == w['DODGE'] and 0 < w['BLOCK'] < w['DODGE']
    # threat at 15 %: strength counts, but far below stamina
    assert 0 < w['STR'] < 0.5


def test_caster_mana_and_crit():
    conv = bb.Conv()
    frost = next(s for s in bb.SPECS if s[1] == 'frost')[5]
    lo, _ = bb.caster_weights('MAGE', frost, ref('MAGE', 60, SPD=50), conv)
    hi, _ = bb.caster_weights('MAGE', frost, ref('MAGE', 60, SPD=400), conv)
    assert hi['SCRIT'] > lo['SCRIT'], 'crit grows with spell damage'
    assert lo['SP_FROST'] == 1 and 'SP_FIRE' not in lo
    assert lo['SHIT'] > lo['SCRIT'] > 0 and lo['INT'] > 0 and lo['MP5'] > 0 and lo['SPI'] > 0 and lo['RDPS'] > 0
    holy = next(s for s in bb.SPECS if s[0] == 'PRIEST' and s[1] == 'holy')[5]
    h, _ = bb.caster_weights('PRIEST', holy, ref('PRIEST', 60, HEAL=300), conv, heal=True)
    assert h['HEAL'] == 1 and 'SHIT' not in h and 'SP' not in h


# ---------------------------------------------------------------- sets, suffixes, dungeons, drops
def test_set_bonus_text():
    assert bb.set_bonus_text([[6, 29, 12, 0]]) == 'STRENGTH=12'
    assert bb.set_bonus_text([[6, 29, 5, 2], [6, 99, 20, 0]]) == 'ATTACK_POWER=20;STAMINA=5'
    assert bb.set_bonus_text([[6, 13, 23, 126]]) == 'SPELL_DAMAGE_DONE=23'
    assert bb.set_bonus_text([[6, 42, 5, 0]]) is None, 'a proc is not a simple stat'
    assert bb.set_bonus_text([[3, 29, 5, 0]]) is None


def test_build_sets(wago):
    gd = bb.extract(wago)
    sets = bb.build_sets(gd, {1001, 1002, 1003})
    assert sets == {7: {'name': 'Garb of Tests', 'items': [1001, 1002], 'b': [[2, 'STRENGTH=12'], [2, '']]}}
    assert bb.build_sets(gd, {1001}) == {}, 'a set needs two planner items'


def test_observed_suffixes():
    sv = {'scan': {'suffix': {12345: {-71: 'AGILITY=7;STAMINA=6', 5: 'bad text', 0: 'STRENGTH=1'}, 'x': {}, 99: 'no'}}}
    assert bb.observed_suffixes(sv) == {12345: {-71: 'AGILITY=7;STAMINA=6'}}
    assert bb.observed_suffixes(None) == {}


FACTS = {'checked': '2026-10-05', 'dungeons': [
    {'key': 'thanes', 'name': 'Hall of Thanes', 'kind': 'party', 'min': 13, 'max': 18,
     'bosses': ['Faldrim Anvilmar', 'Plunder', 'Somebody New']},
    {'key': 'wc', 'name': 'Wailing Caverns', 'kind': 'party'},
    {'key': 'lbrs', 'name': 'Lower Blackrock Spire', 'kind': 'party', 'aliases': ['Blackrock Spire'], 'part': 'Blackrock Spire'},
    {'key': 'ubrs', 'name': 'Upper Blackrock Spire', 'kind': 'party', 'part': 'Blackrock Spire'},
]}


def fake_att():
    return {'instances': {1: {'name': 'Hall of Thanes'}, 2: {'name': 'Wailing Caverns'}, 3: {'name': 'Blackrock Spire'},
                          4: {'name': 'Somewhere Else'}},
            'npcs': {261306: {'name': 'Faldrim Anvilmar', 'kinds': {'boss'}, 'inst': 1},
                     261311: {'name': 'Plunder', 'kinds': {'boss'}, 'inst': 1},
                     5000: {'name': 'A Giver', 'kinds': {'giver'}, 'inst': 1},
                     3653: {'name': 'Kresh', 'kinds': {'boss'}, 'inst': 2},
                     9196: {'name': 'Highlord Omokk', 'kinds': {'boss'}, 'inst': 3},
                     10363: {'name': 'General Drakkisath', 'kinds': {'boss'}, 'inst': 3},
                     777: {'name': 'Mystery', 'kinds': {'boss'}, 'inst': 3},
                     8: {'name': 'Elsewhere', 'kinds': {'boss'}, 'inst': 4}}}


def test_bosses_get_their_npc_ids():
    gear = {'S': [['D', 'Lower Blackrock Spire', 'Highlord Omokk'], ['D', 'Upper Blackrock Spire', 'General Drakkisath']]}
    bosses = bb.boss_npcs(FACTS, fake_att(), gear)
    assert bosses['thanes'] == [(261306, 'Faldrim Anvilmar'), (261311, 'Plunder')], 'bosses only, no quest giver'
    assert bosses['wc'] == [(3653, 'Kresh')]
    # one instance, two dungeons: each boss where the item data names it, an unknown one nowhere
    assert bosses['lbrs'] == [(9196, 'Highlord Omokk')] and bosses['ubrs'] == [(10363, 'General Drakkisath')]
    assert 777 not in [n for v in bosses.values() for n, _ in v]
    dg = bb.build_dungeons(FACTS, bosses, {'lfg': {1: ['Wailing Caverns', 17, 24]}})
    thanes = next(d for d in dg if d['key'] == 'thanes')
    assert thanes['bosses'] == [261306, 261311, 'Somebody New'], 'ids first, a name without an id stays a name'
    assert thanes['bossNames'] == {261306: 'Faldrim Anvilmar', 261311: 'Plunder'}
    assert thanes['min'] == 13 and thanes['max'] == 18
    wc = next(d for d in dg if d['key'] == 'wc')
    assert (wc['min'], wc['max']) == (17, 24), 'levels from LFGDungeons'
    assert bb.boss_npcs(FACTS, None, gear) == {}


def test_base_stock():
    arch = {'k': {'aaaaaaaa': {'npc': 10, 'day': 270, 'it': {'5': 1}}, 'bbbbbbbb': {'npc': 10, 'day': 272, 'it': {}},
                  'cccccccc': {'npc': 0, 'day': 272, 'it': {'6': 1}}}}
    O, OT, OI = bb.base_stock(arch)
    assert O == {10: {'k': 2, 'it': {5: 1}}} and OT == 272 and OI == {'bbbbbbbb': True, 'cccccccc': True}
    assert bb.base_stock({'k': {}}) == ({}, -1, {})


# ---------------------------------------------------------------- a whole build
GEAR_LUA = '''local _, ns = ...
ns.GEAR = { game = "forever", cap = 60, built = "test",
    S = { {"Q", "A Quest", 0, 1, "", 1429, 1, 0}, {"D", "Wailing Caverns", "Kresh", "10%%"}, {"V", "Smith", 1429, "", nil, 9} },
    Z = {},
    I = {
%s
    },
    ST = {
%s
    },
}
'''


def gear_file(tmp_path, scanned_ok=True):
    rows, st = [], []
    # 50 scanned heads whose computed stats match (or 2 of them do not), plus unscanned ones
    for i in range(50):
        iid = 20000 + i
        rows.append(f'        [{iid}] = {{"HEAD", 4, 1, {10 + i % 40}, 2, 0, 30, 0, 0, 0, 1}},')
        val = '9' if scanned_ok or i > 1 else '8'
        st.append(f'        [{iid}] = "STRENGTH={val};STAMINA=6",')
    for iid, loc, sub, lvl in ((1001, 'HEAD', 1, 20), (1002, 'LEGS', 1, 30), (30001, 'WEAPON', 7, 20), (30002, '2HWEAPON', 1, 25)):
        rows.append(f'        [{iid}] = {{"{loc}", {2 if loc in ("WEAPON", "2HWEAPON") else 4}, {sub}, {lvl}, 2, 0, 30, 0, '
                    f'{2.6 if loc == "WEAPON" else 3.4 if loc == "2HWEAPON" else 0}, 0, 2, 3}},')
    st.append('        [30001] = "DAMAGE_PER_SECOND=12;STRENGTH=3",')
    st.append('        [30002] = "DAMAGE_PER_SECOND=18;STRENGTH=6;CRIT_RATING=10",')
    path = tmp_path / 'GearData.lua'
    path.write_text(GEAR_LUA % ('\n'.join(rows), '\n'.join(st)), encoding='utf-8')
    return str(path)


def sparse_for_gear(folder):
    rows = [sparse_row(20000 + i, 1, 2, 30, [(4, 6000), (7, 4000)]) for i in range(50)]
    rows += [sparse_row(1001, 1, 2, 30, [(4, 6000), (7, 4000)], item_set=7), sparse_row(1002, 7, 3, 40, [(5, 7000)], item_set=7)]
    write_csv(folder, 'ItemSparse', SPARSE_HEADER, rows)


def build(tmp_path, wago, gear, specs=(('WARRIOR', 'dps'), ('MAGE', 'frost'))):
    facts = tmp_path / 'facts.json'
    facts.write_text(json.dumps(FACTS), encoding='utf-8')
    out_w, out_b = tmp_path / 'GearWeights.lua', tmp_path / 'BisData.lua'
    report, result = bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None, gear_path=gear,
                            facts_path=str(facts), archive_path=None, sv_path=None, att=fake_att(),
                            out_weights=str(out_w), out_bis=str(out_b), built='2026-10-06', specs=set(specs))
    return report, result, out_w, out_b


def lua_load(path):
    import lua_data
    return lua_data.load(path.read_text(encoding='utf-8'), path.name)


def test_a_whole_build(tmp_path, wago):
    sparse_for_gear(wago)
    report, result, out_w, out_b = build(tmp_path, wago, gear_file(tmp_path))
    assert report['sc'][1] == 1.0 and report['sc'][0] == 2, report
    assert report['fixpoint'] < 0.01
    # the subset build writes BisData, the weights file only for every spec
    assert not out_w.exists()
    text = out_b.read_text(encoding='utf-8')
    assert text.startswith('-- GENERATED by tools/build_bis.py')
    assert 'IsForever' not in text, 'the TOC limits the file to Forever'
    ns = lua_load(out_b)
    B = ns.BIS
    assert B.SC[1001] == 'STAMINA=6;STRENGTH=9' and B.SC[20000] is None, 'scanned items keep their scan'
    assert B.SET[7]['items'][1] == 1001 and B.SET[7].b[1][2] == 'STRENGTH=12' and B.SET[7].b[2][2] == ''
    assert B.EF.V == 1 and B.EF.D == 3 and B.OT == -1
    keys = [B.DG[i].key for i in range(1, len(B.DG) + 1)]
    assert keys == ['thanes', 'wc', 'lbrs', 'ubrs']
    assert B.DG[1].bosses[1] == 261306 and B.DG[1].bossNames[261306] == 'Faldrim Anvilmar'
    # the same twice
    build(tmp_path, wago, gear_file(tmp_path))
    assert out_b.read_text(encoding='utf-8') == text
    sr, hc, shown = result[('WARRIOR', 'dps')]
    assert len(sr) == len(bb.BRACKETS) == 12 and all(w['AP'] == 1 for w in sr)


def test_no_computed_stats_below_98_percent(tmp_path, wago):
    sparse_for_gear(wago)
    report, _, _, out_b = build(tmp_path, wago, gear_file(tmp_path, scanned_ok=False))
    assert report['sc'][0] == 0 and report['sc'][1] == pytest.approx(48 / 50), report
    assert 'SC = {\n    },' in out_b.read_text(encoding='utf-8')


def test_weights_file_has_our_own_header(tmp_path, wago):
    sparse_for_gear(wago)
    (tmp_path / 'facts.json').write_text(json.dumps(FACTS), encoding='utf-8')
    out_w = tmp_path / 'GearWeights.lua'
    bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None, gear_path=gear_file(tmp_path),
           facts_path=str(tmp_path / 'facts.json'), archive_path=None, sv_path=None, att=None,
           out_weights=str(out_w), out_bis=str(tmp_path / 'B.lua'), built='2026-10-06')
    text = out_w.read_text(encoding='utf-8')
    assert "Amisia's own weights" in text and 'RestedXP' not in text and 'CC BY' not in text
    ns = lua_load(out_w)
    G = ns.GEAR_WEIGHTS
    assert [G.brackets[i] for i in range(1, 13)] == bb.BRACKETS
    assert G.ratings.CRIT == 14
    n = 0
    for cls in bb.CLASS_ORDER:
        specs = G.specs[cls]
        for i in range(1, len(specs) + 1):
            sp = specs[i]
            n += 1
            assert sp.unit in ('AP', 'SP', 'HEAL', 'STA') and sp.why
            assert len(sp.Speedrun) == 12 and len(sp.Hardcore) == 12 and len(sp.ref) == 12
            assert sp.Speedrun[12][sp.unit] == 1
            # the weighting "Raid" (F-225): one set of its own, for the last bracket, with its reference
            # character; none for a healer
            if sp.model == 'heal':
                assert sp.Raid is None and sp.rref is None, (cls, sp.key)
            else:
                assert list(sp.Raid.keys()) == [12] and sp.Raid[12][sp.unit] == 1 and sp.rref is not None, (cls, sp.key)
                if sp.model == 'caster':
                    assert sp.Raid[12].INT < 0.5 * sp.Speedrun[12].INT and sp.Raid[12].RDPS is None, (cls, sp.key)
                    assert sp.Raid[12].HASTE > sp.Speedrun[12].HASTE, (cls, sp.key)
    assert n == len(bb.SPECS) == 22
    assert G.model.raid.level == 60 and G.model.raid.spellMiss == 16 and G.model.raid.meleeMiss == 9


def test_the_committed_data_is_current():
    """GearWeights.lua and BisData.lua come from build_bis.py (header) and hold every spec."""
    with open(modules.data_file('GearWeights.lua'), encoding='utf-8') as fh:
        w = fh.read()
    assert w.startswith('-- GENERATED by tools/build_bis.py') and "Amisia's own weights" in w
    with open(modules.data_file('BisData.lua'), encoding='utf-8') as fh:
        b = fh.read()
    assert b.startswith('-- GENERATED by tools/build_bis.py') and 'DG = {' in b
    # the weights, the BiS data and the item library are the core's (F-228)
    names = [n for n, _, _ in modules.toc_entries()]
    assert names.index('Data/GearWeights.lua') < names.index('Gear/Gear.lua') < names.index('Gear/Bis.lua')
    # ns.BIS holds the dungeon facts and the drop stock too: the core's, read by every part (F-228)
    assert modules.module_of('Data/BisData.lua') == 'core' and names.index('Data/BisData.lua') < names.index('Gear/Gear.lua')


def test_attack_power_per_stat_matches_the_game():
    """The planner's attack power per strength and agility against the measured lines: shaman and
    paladin 2 per strength, 0 per agility; hunter ranged 2 per agility - 10 without a level part."""
    samples = json.load(open(bb.MEASURED, encoding='utf-8'))['samples']
    melee = {cls: p for cls, key, _, _, model, p in bb.SPECS if model == 'phys' and not p.get('ranged')}
    for s in samples:
        cls = s['class']
        if cls in melee and s.get('apstr') is not None:
            assert s['apstr'] == melee[cls]['ap_str'] * s['str'], (cls, s['apstr'])
        if cls in melee and s.get('apagi') is not None:
            assert s['apagi'] == melee[cls]['ap_agi'] * s['agi'], (cls, s['apagi'])
    hunter = next(s for s in samples if s['class'] == 'HUNTER')
    assert hunter['apagi'] == hunter['agi'] and hunter['apstr'] == hunter['str'], 'hunter melee: 1 per strength and agility'
    p = next(sp[5] for sp in bb.SPECS if sp[0] == 'HUNTER')
    r = ref('HUNTER', 5, AGI=hunter['agi'])
    _, shown = bb.phys_weights('HUNTER', p, r, bb.Conv())
    assert shown['AP'] == 2 * hunter['agi'] - 10 == 40, 'ranged attack power as the game shows it'


def test_spell_power_counts_for_casters_and_healers():
    """Forever items carry ITEM_MOD_SPELL_POWER_SHORT (seen in game 2026-10-06 on a random-suffix
    cloak): ItemSparse's stat 45 computes to it, Gear.lua maps it to SPP, and SPP counts with the
    spell damage plus the healing weight - one for every caster and healer."""
    assert bb.STAT_KEY[45] == 'SPELL_POWER'
    stat_map = bb.gear_stat_map()
    assert stat_map['SPELL_POWER'] == 'SPP'
    assert bb.parse_stats('SPELL_POWER=12;INTELLECT=4', stat_map) == {'SPP': 12, 'INT': 4}
    conv = bb.Conv()
    for cls, key, _, role, model, p in bb.SPECS:
        if model in ('caster', 'heal'):
            w, hard, _ = bb.derive(cls, model, p, ref(cls, 30), conv)
            assert bb.score({'SPP': 10}, w, 30, None, cls, conv) >= 10, (cls, key)


def test_measured_pairs_confirm_the_model():
    """Warrior 15 with a strength/stamina item off: 2 attack power per strength, 10 health per
    stamina (the tank model's unit), crit unchanged. Priest 23 with an intellect/spirit cloak off:
    19.8 intellect per 1 % spell crit and 0.625 mana per spirit and five seconds (Classic's value)."""
    samples = json.load(open(bb.MEASURED, encoding='utf-8'))['samples']
    war = sorted((s for s in samples if s['class'] == 'WARRIOR'), key=lambda s: s['str'])
    assert len(war) == 2
    lo, hi = war
    assert hi['ap'] - lo['ap'] == 2 * (hi['str'] - lo['str'])
    assert hi['hp'] - lo['hp'] == 10 * (hi['sta'] - lo['sta'])
    assert hi['crit'] == lo['crit']
    m = bb.load_measured(bb.MEASURED)
    c = bb.Conv(m)
    assert c.int_per_crit('PRIEST', 23) == pytest.approx(19.8, rel=0.01)
    assert c.base_spell_crit('PRIEST') == pytest.approx(0.8, abs=0.01)
    assert m['manaPerSpirit5']['PRIEST'] == pytest.approx(0.625)


def test_werte_lines_must_be_finite(tmp_path, capsys):
    """Review 25: float() takes nan, inf and 1e400; such a value never becomes a sample value, a
    line without a class or with a level outside 1-60 is refused before anything is saved, and an
    invalid line already in the file is skipped with a warning (the build goes on)."""
    for line in ('AMISIA-WERTE level=nan class=ROGUE', 'AMISIA-WERTE level=inf class=ROGUE',
                 'AMISIA-WERTE level=1e400 class=ROGUE', 'AMISIA-WERTE 1 ROGUE 61', 'AMISIA-WERTE 1 ROGUE 0',
                 'AMISIA-WERTE level=12.5 class=ROGUE', 'AMISIA-WERTE 1 KNIGHT 20', 'AMISIA-WERTE 1 60'):
        assert bb.werte_problem(bb.parse_werte(line)), line
    s = bb.parse_werte('AMISIA-WERTE 1 ROGUE 60 agi=nan,nan,0,0 crit=inf cm=1e400,2 hm=20,nan dodge=-inf')
    assert bb.werte_problem(s) is None and s['level'] == 60
    assert 'agi' not in s and 'crit' not in s and 'dodge' not in s and s['ratings'] == {}, s
    # main: refused before the file is written
    path = tmp_path / 'measured.json'
    path.write_text(json.dumps({'samples': []}), encoding='utf-8')
    rc = bb.main(['--measured', str(path), '--werte', 'AMISIA-WERTE 1 ROGUE 60 cm=28,2',
                  '--werte', 'AMISIA-WERTE level=nan', '--no-att', '--wago', str(tmp_path)])
    assert rc == 2 and json.loads(path.read_text(encoding='utf-8')) == {'samples': []}, 'nothing saved'
    # saved before this check: skipped with a warning
    good = bb.parse_werte('AMISIA-WERTE 1 ROGUE 60 cm=28,2')
    path.write_text(json.dumps({'samples': [{'line': 'AMISIA-WERTE level=nan class=ROGUE'},
                                            {'class': 'ROGUE', 'level': float('inf'), 'ratings': {}},
                                            dict(good, line='AMISIA-WERTE 1 ROGUE 60 cm=28,2')]}), encoding='utf-8')
    capsys.readouterr()
    m = bb.load_measured(str(path))
    assert m['rating60'] == {'CRIT': 14} and m['sources'] == ['ROGUE 60']
    assert capsys.readouterr().err.count('skipped') == 2


def test_set_bonus_percent_auras_become_level_60_ratings():
    # +2 % hit (Devilsaur), +1 % spell hit, +1 % crit, +1 % spell crit, +10 defence
    assert bb.set_bonus_text([[6, 54, 2, 0]]) == 'HIT_MELEE_RATING=20'
    assert bb.set_bonus_text([[6, 55, 1, 0]]) == 'HIT_SPELL_RATING=8'
    assert bb.set_bonus_text([[6, 52, 1, 0]]) == 'CRIT_MELEE_RATING=14'
    assert bb.set_bonus_text([[6, 57, 1, 0]]) == 'CRIT_SPELL_RATING=14'
    assert bb.set_bonus_text([[6, 30, 10, 95]]) == 'DEFENSE_SKILL_RATING=15'
    # a proc or a spell modifier stays unscored
    assert bb.set_bonus_text([[6, 42, 0, 0]]) is None and bb.set_bonus_text([[6, 107, 5, 11]]) is None


# ---------------------------------------------------------------- BiS picks (tools/bis_picks.json)
PICK_SPARSE = SPARSE_HEADER + ['ItemDelay', 'Bonding', 'AllowableClass']
ITEM_HEADER = ['ID', 'ClassID', 'SubclassID', 'InventoryType']


def pick_wago(folder):
    """ItemSparse with the columns a pick reads (name, delay, bind, classes) and the Item table."""
    rows = [sparse_row(20000 + i, 1, 2, 30, [(4, 6000), (7, 4000)]) + [0, 0, -1] for i in range(50)]
    rows += [sparse_row(1001, 1, 2, 30, [(4, 6000), (7, 4000)], item_set=7) + [0, 2, -1],
             sparse_row(1002, 7, 3, 40, [(5, 7000)], item_set=7) + [0, 1, -1],
             # the two-hand mace of the request: rare, item level 40, intellect and stamina, 3.6 s
             sparse_row(3001, 17, 3, 40, [(5, 6956), (7, 6521)], req=1) + [3600, 1, -1],
             sparse_row(3002, 2, 2, 30, [(7, 10000)], req=25) + [0, 1, -1],     # a neck
             sparse_row(3003, 4, 1, 5, []) + [0, 0, -1],                        # a shirt
             sparse_row(3004, 13, 2, 30, [(4, 10000)], req=20) + [2600, 1, 1024]]  # a one-hander for druids
    write_csv(folder, 'ItemSparse', PICK_SPARSE, rows)
    write_csv(folder, 'Item', ITEM_HEADER, [[3001, 2, 5, 17], [3002, 4, 0, 2], [3003, 4, 0, 4], [3004, 2, 7, 13]])


def pick(**kw):
    p = {'class': 'SHAMAN', 'spec': 'enh', 'from': 30, 'to': 34, 'slot': 'MAINHAND', 'item': 3001,
         'note': 'BiS für Verstärkung auf Stufe 30; ihr Effekt fehlt in der Wertung.', 'source': 'Quelle noch unbekannt'}
    p.update(kw)
    return p


def test_extract_keeps_what_a_pick_needs(wago):
    pick_wago(wago)
    gd = bb.extract(wago, pick_ids={3001, 3003, 9999})
    p = gd['picks'][3001]
    assert p == {'name': 'Item 3001', 'inv': 17, 'q': 3, 'ilvl': 40, 'req': 1, 'bind': 1, 'delay': 3.6, 'cls': 2,
                 'sub': 5, 'mask': 0, 'stats': [[5, 6956], [7, 6521]]}
    assert gd['picks'][3003]['inv'] == 4, 'a pick keeps its row even when it is no gear (the check refuses it)'
    assert 9999 not in gd['picks']
    assert 'picks' not in bb.extract(wago) or bb.extract(wago)['picks'] == {}


def test_pick_checks(wago):
    pick_wago(wago)
    gd = bb.extract(wago, pick_ids={3001, 3002, 3003, 3004})
    ok, errors = bb.check_picks([pick()], gd)
    assert errors == [] and ok == [{'class': 'SHAMAN', 'spec': 'enh', 'from': 30, 'to': 34, 'slot': 'MAINHAND',
                                    'item': 3001, 'note': pick()['note'], 'src': 'Quelle noch unbekannt'}]
    # no source given: it is unknown
    assert bb.check_picks([{k: v for k, v in pick().items() if k != 'source'}], gd)[0][0]['src'] == 'Quelle unbekannt'
    bad = [
        (pick(spec='storm'), 'spec'),
        (pick(**{'class': 'MONK'}), 'spec'),
        (pick(item=5555), 'ItemSparse'),
        (pick(slot='OFFHAND'), 'slot'),
        (pick(slot='KNEE'), 'slot'),
        (pick(item=3003, slot='CHEST'), 'slot'),
        (pick(**{'from': 35, 'to': 30}), 'level'),
        (pick(to=61), 'level'),
        (pick(note=''), 'note'),
        (pick(item=3002, slot='NECK', **{'from': 20, 'to': 24}), 'level 25'),   # the item needs 25
        (pick(item=3004, **{'class': 'WARRIOR', 'spec': 'dps'}), 'class'),         # druids only
        (pick(**{'class': 'PRIEST', 'spec': 'holy'}), 'class'),                    # priests carry no maces
    ]
    for p, part in bad:
        ok, errors = bb.check_picks([p], gd)
        assert ok == [] and len(errors) == 1 and part in errors[0], (p, errors)
    # two picks for one spec, slot and level: refused
    ok, errors = bb.check_picks([pick(), pick(**{'from': 34, 'to': 40})], gd)
    assert len(errors) == 1 and 'overlap' in errors[0]
    # the two rings are separate rows
    ring = dict(item=3002, slot='NECK')
    assert bb.check_picks([pick(**ring), pick(**ring, **{'class': 'SHAMAN', 'spec': 'ele'})], gd)[1] == []


def test_a_build_with_picks(tmp_path, wago):
    pick_wago(wago)
    path = tmp_path / 'picks.json'
    path.write_text(json.dumps({'picks': [pick()]}), encoding='utf-8')
    facts = tmp_path / 'facts.json'
    facts.write_text(json.dumps(FACTS), encoding='utf-8')
    out_b = tmp_path / 'BisData.lua'
    report, _ = bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None,
                       gear_path=gear_file(tmp_path), facts_path=str(facts), archive_path=None, sv_path=None,
                       att=None, out_weights=str(tmp_path / 'W.lua'), out_bis=str(out_b), built='2026-10-06',
                       specs={('SHAMAN', 'enh')}, picks_path=str(path))
    assert report['picks'] == 1
    B = lua_load(out_b).BIS
    p = B.PICK[1]
    assert (p['class'], p.spec, p['from'], p.to, p.slot, p.item, p.src) == (
        'SHAMAN', 'enh', 30, 34, 'MAINHAND', 3001, 'Quelle noch unbekannt')
    assert p.note.startswith('BiS für Verstärkung'), 'German text survives'
    # the item's row as GearData has it (no sources): the required level 1 of the table becomes the pick's 30
    row = B.PI[3001]
    assert [row[i] for i in range(1, 11)] == ['2HWEAPON', 2, 5, 30, 3, 1, 40, 0, 3.6, 0] and row.name == 'Item 3001'
    # intellect and stamina computed (two-hand budget column 0: 26 at rare item level 40)
    assert B.SC[3001] == 'INTELLECT=18;STAMINA=17'
    # the cache holds the pick's row: the next build without CSVs needs no download
    report, _ = bb.run(wago=None, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None,
                       gear_path=gear_file(tmp_path), facts_path=str(facts), archive_path=None, sv_path=None,
                       att=None, out_weights=str(tmp_path / 'W.lua'), out_bis=str(out_b), built='2026-10-06',
                       specs={('SHAMAN', 'enh')}, picks_path=str(path))
    assert lua_load(out_b).BIS.PI[3001] is not None
    # a bad pick stops the build before BisData.lua is written
    out_b.unlink()
    path.write_text(json.dumps({'picks': [pick(slot='HEAD')]}), encoding='utf-8')
    with pytest.raises(bb.PickError) as err:
        bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None, gear_path=gear_file(tmp_path),
               facts_path=str(facts), archive_path=None, sv_path=None, att=None,
               out_weights=str(tmp_path / 'W.lua'), out_bis=str(out_b), built='2026-10-06',
               specs={('SHAMAN', 'enh')}, picks_path=str(path))
    assert 'slot' in str(err.value) and not out_b.exists()


def test_the_committed_picks_are_valid():
    """tools/bis_picks.json passes the checks against the committed client data and is in BisData.lua."""
    picks = bb.load_picks(bb.PICKS)
    gd = bb.load_gamedata()
    ok, errors = bb.check_picks(picks, gd)
    assert errors == [] and len(ok) == len(picks) >= 1
    with open(modules.data_file('BisData.lua'), encoding='utf-8') as fh:
        b = fh.read()
    with open(modules.data_file('GearData.lua'), encoding='utf-8') as fh:
        gear = fh.read()
    for p in ok:
        # the pick's item row: in the gear data when a source there has it, else in BisData.PI
        assert f'item = {p["item"]}' in b and (f'[{p["item"]}] = {{' in b or f'\n[{p["item"]}]={{' in gear)
    enh = [p for p in ok if p['item'] == 280604]
    assert enh and enh[0]['class'] == 'SHAMAN' and enh[0]['spec'] == 'enh' and enh[0]['from'] <= 30 <= enh[0]['to']
    assert 'Gilde' not in json.dumps(picks, ensure_ascii=False)


# ---------------------------------------------------------------- weapon damage, armour, equip effects (client tables)
FULL_SPARSE = SPARSE_HEADER + ['ItemDelay', 'DmgVariance', 'Flags_4']


def full_row(iid, inv, q, ilvl, stats=(), delay=0, var=0, flags4=0, req=0):
    return sparse_row(iid, inv, q, ilvl, stats, req=req) + [delay, var, flags4]


def full_wago(folder):
    """The wago fixture plus the damage, armour, effect, tuning and encounter tables. Item level 20, uncommon:
    one-hand 10, two-hand 13 damage per second (the caster tables are copies, as in Forever's base data)."""
    rows = [
        full_row(4001, 13, 2, 20, delay=2600, var=0.6),                         # one-hand sword
        full_row(4002, 17, 2, 20, [(5, 10000)], delay=3000, var=0.4, flags4=0x300),   # caster staff
        full_row(4003, 15, 2, 20, delay=2800, var=0.6),                         # bow
        full_row(4004, 26, 2, 20, delay=1500, var=0.6),                         # wand: damage unknown
        full_row(4005, 20, 2, 20, [(50, 2000), (7, 8000)]),                     # cloth robe with extra armour
        full_row(4006, 14, 3, 20),                                              # shield
        full_row(4007, 12, 3, 30),                                              # trinket: equip AP, use Zeal
        full_row(4008, 17, 3, 40, [(5, 6956), (7, 6521)], delay=3600, var=0.4),  # the mace with a spell modifier
        full_row(4009, 13, 2, 20, delay=1800, var=0.6),                         # dagger with a chance on hit
        full_row(4010, 11, 3, 30),                                              # ring: equip spell power
        full_row(4011, 12, 3, 30),                                              # trinket: proc, extra attack
    ]
    write_csv(folder, 'ItemSparse', FULL_SPARSE, rows)
    write_csv(folder, 'Item', ITEM_HEADER, [[4001, 2, 7, 13], [4002, 2, 10, 17], [4003, 2, 2, 15], [4004, 2, 19, 26],
                                            [4005, 4, 1, 20], [4006, 4, 6, 14], [4007, 4, 0, 12], [4008, 2, 5, 17],
                                            [4009, 2, 15, 13], [4010, 4, 0, 11], [4011, 4, 0, 12]])
    head = ['ID', 'ItemLevel'] + [f'Quality_{q}' for q in range(7)]
    one = [[il, il] + [10.0 * il / 20 * (0.5 + 0.25 * q) for q in range(7)] for il in range(1, 61)]
    two = [[il, il] + [13.0 * il / 20 * (0.5 + 0.25 * q) for q in range(7)] for il in range(1, 61)]
    for table, data in (('ItemDamageOneHand', one), ('ItemDamageOneHandCaster', one), ('ItemDamageTwoHand', two),
                        ('ItemDamageTwoHandCaster', two)):
        write_csv(folder, table, head, data)
    write_csv(folder, 'ItemArmorQuality', ['ID'] + [f'Qualitymod_{q}' for q in range(7)],
              [[il, 0.9, 0.95, 1, 1.1, 1.2, 1.2, 1.2] for il in range(1, 61)])
    write_csv(folder, 'ItemArmorTotal', ['ID', 'ItemLevel', 'Cloth', 'Leather', 'Mail', 'Plate'],
              [[il, il, 5 * il, 10 * il, 15 * il, 20 * il] for il in range(1, 61)])
    write_csv(folder, 'ItemArmorShield', ['ID'] + [f'Quality_{q}' for q in range(7)] + ['ItemLevel'],
              [[il] + [25 * il + q for q in range(7)] + [il] for il in range(1, 61)])
    write_csv(folder, 'ArmorLocation', ['ID', 'Clothmodifier', 'Leathermodifier', 'Chainmodifier', 'Platemodifier',
                                        'Modifier'],
              [[i, 0.16 if i == 5 else 0.13 if i == 1 else 0, 0, 0, 0, 0] for i in range(1, 24)])
    write_csv(folder, 'ItemXItemEffect', ['ID', 'ItemEffectID', 'ItemID'],
              [[1, 701, 4007], [2, 702, 4007], [3, 703, 4008], [4, 704, 4009], [5, 705, 4010], [6, 706, 4010],
               [7, 707, 4011]])
    write_csv(folder, 'ItemEffect', ['ID', 'LegacySlotIndex', 'TriggerType', 'SpellID', 'PlayerConditionID'],
              [[701, 0, 1, 801, 0], [702, 1, 0, 802, 0], [703, 0, 1, 803, 0], [704, 0, 2, 804, 0],
               [705, 0, 1, 805, 0], [706, 1, 1, 806, 0], [707, 0, 1, 807, 0]])
    write_csv(folder, 'SpellName', ['ID', 'Name_lang'],
              [[501, 'Set Strength'], [502, 'Set Spell'], [801, 'Authority'], [802, 'Zeal'], [803, 'Rage of Earth'],
               [804, 'Fireball'], [805, 'Stolen Power'], [806, 'Stolen Power'], [807, 'Hand of Justice'],
               [808, 'Hand of Justice']])
    write_csv(folder, 'Spell', ['ID', 'NameSubtext_lang', 'Description_lang', 'AuraDescription_lang'],
              [[801, '', '+$s1 Attack Power.', ''], [802, '', 'Increases damage by $s1 and armor by $s2 for $d.', ''],
               [803, '', 'Increases the damage dealt by your Stormstrike ability by $m1%.', ''],
               [804, '', 'Hurls a fiery ball that causes $s1 Fire damage.', ''],
               [805, '', 'Increases damage and healing done by magical spells and effects by up to $s1.', ''],
               [806, '', '', 'In a Forest area, more.'],   # hidden: a condition the tooltip does not show
               [807, '', '$h% chance on melee hit to gain 1 extra attack.', ''], [808, '', 'Extra attack.', '']])
    write_csv(folder, 'SpellMisc', ['ID', 'SchoolMask', 'SpellID'], [[1, 4, 804], [2, 1, 802], [3, 1, 808]])
    write_csv(folder, 'SpellEffect', ['ID', 'SpellID', 'EffectIndex', 'Effect', 'EffectAura', 'EffectBasePointsF',
                                      'EffectMiscValue_0', 'EffectTriggerSpell'],
              [[1, 501, 0, 6, 29, 12, 0, 0], [2, 502, 0, 6, 42, 5, 0, 0],
               [10, 801, 0, 6, 99, 20, 0, 0], [11, 801, 1, 6, 124, 20, 0, 0],
               [12, 802, 0, 6, 13, 10, 1, 0], [13, 802, 1, 6, 22, 150, 1, 0],
               [14, 803, 0, 6, 108, 10, 0, 0],
               [15, 804, 0, 2, 0, 176, 0, 0], [16, 804, 1, 6, 3, 8, 0, 0],
               [17, 805, 0, 6, 13, 8, 126, 0], [18, 805, 1, 6, 135, 8, 126, 0],
               [19, 806, 0, 6, 13, 16, 126, 0], [20, 806, 1, 6, 135, 16, 126, 0],
               [21, 807, 0, 6, 42, 1, 0, 808], [22, 808, 0, 19, 0, 1, 0, 0]])
    write_csv(folder, 'ContentTuning', ['ID', 'MinLevelSquish', 'MaxLevelSquish'], [[11, 17, 17], [12, 0, 0], [13, 22, 26]])
    write_csv(folder, 'LFGDungeons', ['ID', 'Name_lang', 'TypeID', 'ContentTuningID'],
              [[1, 'Wailing Caverns', 0, 11], [57, 'Elwynn Forest', 4, 12], [9, 'Blackfathom Deeps', 0, 13]])
    write_csv(folder, 'DungeonEncounter', ['Name_lang', 'ID', 'MapID', 'DifficultyID', 'OrderIndex'],
              [['Faldrim Anvilmar', 3493, 3065, 0, 0], ['Plunder', 3494, 3065, 0, 2500], ['Kresh', 585, 43, 0, 0],
               ['Nobody Known', 3495, 3065, 0, 2000]])
    return folder


KEEP = set(range(4001, 4012))


def test_extract_reads_the_new_tables(wago, tmp_path):
    full_wago(wago)
    gd = bb.extract(wago, keep_ids=KEEP)
    # every kept item, with or without stats, with class and subclass, delay, variance and the caster bits
    assert gd['items'][4001] == [13, 2, 20, 0, 0, [], 2, 7, 2600, 0.6, 0]
    assert gd['items'][4002][6:] == [2, 10, 3000, 0.4, 0x300], 'the caster bits of Flags_4'
    assert 4004 in gd['items'] and gd['items'][4006][6:8] == [4, 6]
    assert gd['dmg']['1H'][20][2] == pytest.approx(10.0) and gd['dmg']['2HC'][20][2] == pytest.approx(13.0)
    assert gd['armor']['total'][20] == [100, 200, 300, 400] and gd['armor']['loc'][5][0] == 0.16
    assert gd['armor']['shield'][20][3] == 503 and gd['armor']['q'][20][3] == 1.1
    assert gd['effects'][4007] == [[1, 801], [0, 802]] and gd['effects'][4010] == [[1, 805], [1, 806]]
    fx = gd['fx'][804]
    assert fx['name'] == 'Fireball' and fx['vis'] == 1 and fx['school'] == 4
    assert fx['e'] == [[2, 0, 176, 0, 0], [6, 3, 8, 0, 0]]
    assert gd['fx'][806]['vis'] == 0, 'a spell without a description is hidden on the tooltip'
    assert gd['fx'][808]['e'] == [[19, 0, 1, 0, 0]], 'the spell a proc triggers comes along'
    assert gd['fx'][803]['ab'] == 'Stormstrike', 'the ability a spell modifier changes, from the description'
    # ContentTuning's squished levels (one level in Forever), and a range where a table has one
    assert gd['lfg'] == {1: ['Wailing Caverns', 17, 17], 9: ['Blackfathom Deeps', 22, 26]}
    assert gd['enc'][3493] == ['Faldrim Anvilmar', 3065] and gd['enc'][585] == ['Kresh', 43]
    # the cache gives the same back
    p = str(tmp_path / 'gd.json')
    bb.save_gamedata(gd, p)
    back = bb.load_gamedata(p)
    for k in ('items', 'dmg', 'armor', 'effects', 'fx', 'lfg', 'enc'):
        assert back[k] == gd[k], k
    # without keep_ids only items with stats or a set stay (the old extract)
    assert 4001 not in bb.extract(wago)['items']


def test_an_item_only_the_scan_knows_keeps_its_effects(wago):
    """ItemSparse lacks over half of the planner's items; the effect tables name them all the same (F-358)."""
    full_wago(wago)
    path = bb.find_csv(wago, 'ItemXItemEffect')
    with open(path, 'a', encoding='utf-8', newline='') as fh:
        fh.write('8,704,4999\n9,704,4998\n')
    gd = bb.extract(wago, keep_ids=KEEP | {4999})
    assert 4999 not in gd['items'] and bb.item_effects(gd, 4999)[1] == [
        'Chance bei Treffer: Fireball (176 Feuerschaden, 8 Feuerschaden je Tick)']
    assert 4998 not in gd['effects'], 'an item the planner does not list stays out'


def test_weapon_damage_as_the_client_computes_it(wago):
    full_wago(wago)
    gd = bb.extract(wago, keep_ids=KEEP)
    # one-hand: 10 per second at 2.6 s: average 26, 18 to 34 (min floored, max rounded)
    assert bb.weapon_damage(gd, 4001) == (18, 34, pytest.approx(10.0))
    assert bb.weapon_kind(gd, 4001) == '1H' and bb.weapon_kind(gd, 4002) == '2HC' and bb.weapon_kind(gd, 4003) == 'ranged'
    # caster staff: the caster table is a copy of the melee one, so the measured factor applies
    mn, mx, dps = bb.weapon_damage(gd, 4002)
    avg = 13.0 * bb.DMG_FACTOR['2HC'] * 3.0
    assert (mn, mx) == (math.floor(avg * 0.8), math.floor(avg * 1.2 + 0.5)) and dps == pytest.approx((mn + mx) / 2 / 3.0)
    # a caster table of its own (a later export with the hotfixes) is used as it is
    gd2 = dict(gd, dmg={k: dict(t) for k, t in gd['dmg'].items()})
    gd2['dmg']['2HC'][20] = [x * 0.5 for x in gd['dmg']['2HC'][20]]
    assert bb.weapon_damage(gd2, 4002)[2] == pytest.approx(
        (math.floor(19.5 * 0.8) + math.floor(19.5 * 1.2 + 0.5)) / 2 / 3.0)
    # bow: the two-hand table times the ranged factor
    avg = 13.0 * bb.DMG_FACTOR['ranged'] * 2.8
    assert bb.weapon_damage(gd, 4003)[:2] == (math.floor(avg * 0.7), math.floor(avg * 1.3 + 0.5))
    assert bb.weapon_damage(gd, 4004) is None, 'wands follow no table'
    assert bb.weapon_damage(gd, 4005) is None, 'no weapon'
    # without the damage tables nothing is known
    assert bb.weapon_damage(dict(gd, dmg={}), 4001) is None


def test_armour_value(wago):
    full_wago(wago)
    gd = bb.extract(wago, keep_ids=KEEP)
    # robe = chest: 100 cloth at 20 * 0.16 * quality 1.0 = 16, plus 2 extra armour from its allocation
    assert bb.armour_value(gd, 4005) == 18
    assert bb.armour_value(gd, 4006) == 503, 'shields: the shield table, no quality factor'
    assert bb.armour_value(gd, 4010) == 0, 'a ring has none'
    assert bb.armour_value(dict(gd, armor={}), 4005) is None


def test_equip_effects_become_stats_and_the_rest_a_text(wago):
    full_wago(wago)
    gd = bb.extract(wago, keep_ids=KEEP)
    stats, texts = bb.item_effects(gd, 4007)
    assert stats == {'ATTACK_POWER': 20}, 'melee and ranged attack power of one aura pair'
    assert texts == ['Benutzen: Zeal (+10 Schaden, +150 Rüstung)']
    stats, texts = bb.item_effects(gd, 4010)
    assert stats == {'SPELL_POWER': 8} and texts == [], 'damage and healing alike: spell power; the hidden one left out'
    assert bb.item_effects(gd, 4008) == ({}, ['Anlegen: Rage of Earth (+10 % Schaden: Stormstrike)'])
    assert bb.item_effects(gd, 4009) == ({}, ['Chance bei Treffer: Fireball (176 Feuerschaden, 8 Feuerschaden je Tick)'])
    assert bb.item_effects(gd, 4011) == ({}, ['Anlegen: Hand of Justice (1 zusätzlicher Angriff)'])
    assert bb.item_effects(gd, 4001) == ({}, [])
    # a use effect's plain stats read as one: melee and ranged attack power alike are attack power
    gd['fx'][9999] = {'name': 'Molten Fury', 'vis': 1, 'school': 1, 'e': [[6, 99, 55, 0, 0], [6, 124, 55, 0, 0]]}
    assert bb.describe(gd, 9999) == ['+55 Angriffskraft']
    # the computed stats of an item: allocations, armour, damage and equip stats
    assert bb.full_stats(gd, 4007) == ({'ATTACK_POWER': 20}, set())
    full, unknown = bb.full_stats(gd, 4001)
    assert full == {'DAMAGE_PER_SECOND': pytest.approx(10.0)} and unknown == set()
    assert bb.full_stats(gd, 4004)[1] == {'DPS'}
    assert bb.full_stats(gd, 4005)[0] == {'RESISTANCE0_NAME': 18, 'STAMINA': 8}
    # a caster weapon's spell power: twice the budget of its level (10 at uncommon 20), on top of its
    # allocations; a healing weapon (0x400) spell damage and healing instead
    full, _ = bb.full_stats(gd, 4002)
    assert full['SPELL_POWER'] == 20 and full['INTELLECT'] == 10 and 'DAMAGE_PER_SECOND' in full
    gd['items'][4002][10] = 0x500
    assert bb.caster_power(gd, 4002) == {'SPELL_DAMAGE_DONE': 12, 'SPELL_HEALING_DONE': 37}
    assert bb.caster_power(gd, 4001) == {}
    # extra armour of a weapon's or a ring's allocation is its armour
    gd['items'][4010][5] = [[50, 5000]]
    assert bb.armour_value(gd, 4010) == math.floor(5000 * gd['rpp'][30]['SuperiorF'][2] / 10000 + 0.5)


def test_the_check_per_kind(wago):
    full_wago(wago)
    gd = bb.extract(wago, keep_ids=KEEP)
    kinds = {}
    rate, n, misses = bb.check_computed(gd, {
        4001: 'DAMAGE_PER_SECOND=10.0000004',              # float noise of the client
        4005: 'RESISTANCE0_NAME=18;STAMINA=8;EMPTY_SOCKET_RED=1',
        4006: 'RESISTANCE0_NAME=500',                      # wrong
        4007: 'ATTACK_POWER=20',
        4004: 'DAMAGE_PER_SECOND=14',                      # a wand: not checked
    }, by_kind=kinds)
    assert n == 4 and rate == 0.75 and [m[0] for m in misses] == [4006]
    assert kinds == {'melee': [1, 1], 'armour': [1, 1], 'shield': [0, 1], 'trinket': [1, 1]}
    assert bb.item_kind(gd, 4002) == 'caster' and bb.item_kind(gd, 4003) == 'ranged' and bb.item_kind(gd, 4004) == 'wand'
    assert bb.item_kind(gd, 4010) == 'jewellery'


def test_a_build_with_weapons_and_effects(tmp_path, wago):
    full_wago(wago)
    facts = tmp_path / 'facts.json'
    facts.write_text(json.dumps(dict(FACTS, dungeons=FACTS['dungeons'] + [
        {'key': 'bfd', 'name': 'Blackfathom Deeps', 'kind': 'party'}])), encoding='utf-8')
    rows, st, sparse, items, xs = [], [], [], [], []
    # ten scanned swords and trinkets that match, so their kinds pass the check (98 %, at least 10 items)
    for i in range(10):
        iid = 5000 + i
        rows.append(f'        [{iid}] = {{"WEAPON", 2, 7, 15, 2, 0, 20, 0, 2.6, 0, 1}},')
        st.append(f'        [{iid}] = "DAMAGE_PER_SECOND=10",')
        sparse.append(full_row(iid, 13, 2, 20, delay=2600, var=0.6))
        items.append([iid, 2, 7, 13])
        iid = 5100 + i
        rows.append(f'        [{iid}] = {{"TRINKET", 4, 0, 25, 3, 0, 30, 0, 0, 0, 1}},')
        st.append(f'        [{iid}] = "ATTACK_POWER=20",')
        sparse.append(full_row(iid, 12, 3, 30))
        items.append([iid, 4, 0, 12])
        xs.append([100 + i, 701, iid])
    for table, extra in (('ItemSparse', sparse), ('Item', items), ('ItemXItemEffect', xs)):
        with open(os.path.join(wago, f'{table}.{BUILD}.csv'), encoding='utf-8') as fh:
            old = list(csv.reader(fh))
        write_csv(wago, table, old[0], old[1:] + extra)
    for iid, loc, cls, sub in ((4001, 'WEAPON', 2, 7), (4004, 'RANGEDRIGHT', 2, 19), (4007, 'TRINKET', 4, 0),
                               (4008, '2HWEAPON', 2, 5), (4009, 'WEAPON', 2, 15)):
        rows.append(f'        [{iid}] = {{"{loc}", {cls}, {sub}, 20, 2, 0, 20, 0, 2.6, 0, 1}},')
    gear = tmp_path / 'GearData.lua'
    gear.write_text(GEAR_LUA % ('\n'.join(rows), '\n'.join(st)), encoding='utf-8')
    out_b = tmp_path / 'BisData.lua'
    report, _ = bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None, gear_path=str(gear),
                       facts_path=str(facts), archive_path=None, sv_path=None, att=fake_att(),
                       out_weights=str(tmp_path / 'W.lua'), out_bis=str(out_b), built='2026-10-06',
                       specs={('WARRIOR', 'dps')})
    assert report['sc_kinds']['melee'] == [10, 10] and report['sc_kinds']['trinket'] == [10, 10]
    B = lua_load(out_b).BIS
    assert B.SC[4001] == 'DAMAGE_PER_SECOND=10', 'an unscanned weapon gets its damage'
    assert B.SC[4007] == 'ATTACK_POWER=20', 'a trinket its equip stats'
    assert B.SC[4004] is None, 'no damage known: no computed stats'
    assert B.FX[4007] == 'Benutzen: Zeal (+10 Schaden, +150 Rüstung)'
    assert B.FX[4009] == 'Chance bei Treffer: Fireball (176 Feuerschaden, 8 Feuerschaden je Tick)'
    assert B.FX[4001] is None and B.FX[5100] is None
    # encounters: the client's ids of the bosses with an NPC id, by name on the dungeon's map
    assert B.EN[3493] == 261306 and B.EN[3494] == 261311 and B.EN[3495] is None
    dg = {B.DG[i].key: B.DG[i] for i in range(1, len(B.DG) + 1)}
    assert dg['bfd']['min'] == 22 and dg['bfd']['max'] == 26, 'a real range from ContentTuning'
    assert dg['wc']['min'] is None, 'one level is no range (it stays lvl)'


def test_base_stock_counts_a_fallback_record_under_its_boss():
    arch = {'k': {'aaaaaaaa': {'npc': 0, 'enc': 3493, 'day': 270, 'it': {'5': 1}},
                  'bbbbbbbb': {'npc': 0, 'enc': 1, 'day': 270, 'it': {}}}}
    O, OT, OI = bb.base_stock(arch, {3493: 261306})
    assert O == {261306: {'k': 1, 'it': {5: 1}}} and OT == 270


def test_build_dungeons_reads_the_same_tuning():
    import build_dungeons
    rows = [{'ID': '5', 'MinLevelSquish': '17', 'MaxLevelSquish': '17'}, {'ID': '6', 'MinLevel': '20', 'MaxLevel': '25'},
            {'ID': '7', 'MinLevelSquish': '0', 'MaxLevelSquish': '0'}]
    assert build_dungeons.tuning_levels(rows) == {5: (17, 17), 6: (20, 25)}


# ---------------------------------------------------------------- every boss its NPC (F-170, D-100)
def test_more_boss_npcs_from_the_order_and_the_item_data():
    facts = {'dungeons': [
        {'key': 'thanes', 'name': 'Hall of Thanes', 'kind': 'party', 'order': ['Faldrim Anvilmar', 'Infurnus'],
         'npcs': [261306, 261316]},
        {'key': 'smcath', 'name': 'Scarlet Monastery: Cathedral', 'kind': 'party', 'inst': 189, 'part': 'Scarlet Monastery',
         'att_wing': 'Cathedral'},
    ]}
    att = {'instances': {1: {'name': 'Hall of Thanes'}, 316: {'name': 'Scarlet Monastery', 'mapID': 189}},
           'encounters': {},
           'npcs': {261306: {'name': 'Faldrim Anvilmar', 'kinds': {'boss'}, 'inst': 1},
                    261316: {'name': 'Magmatus', 'kinds': {'boss'}, 'inst': 1},
                    3977: {'name': 'High Inquisitor Whitemane', 'kinds': {'npc'}, 'inst': 316, 'wing': 'Cathedral'},
                    9: {'name': 'Somebody Else', 'kinds': {'npc'}, 'inst': 316}}}
    gear = {'S': [['D', 'Scarlet Monastery: Cathedral', 'High Inquisitor Whitemane'], ['D', 'Scarlet Monastery: Cathedral', 'Scorn']]}
    bosses = bb.boss_npcs(facts, att, gear)
    assert bosses['thanes'] == [(261306, 'Faldrim Anvilmar'), (261316, 'Magmatus')], \
        "the instance's bosses first, then the order's NPC by ATT's name of it (the client's Infurnus)"
    assert bosses['smcath'] == [(3977, 'High Inquisitor Whitemane')], \
        'an item-data boss by its NPC in a wing of the instance; one ATT does not know stays out'


def test_no_boss_lost_its_npc():
    """Every NPC id of the build's dungeons before F-170 stays, under the same name (D-100)."""
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fixtures', 'boss_npcs_2026-11-10.json'),
              encoding='utf-8') as fh:
        base = json.load(fh)['dungeons']
    with open(modules.data_file('BisData.lua'), encoding='utf-8') as fh:
        text = fh.read()
    dg = {}
    for line in text.splitlines():
        key, names = re.search(r'\bkey = "([a-z0-9]+)"', line), re.search(r'\bbossNames = \{ (.*?) \}, bosses = ', line)
        if key and names:
            dg[key.group(1)] = {int(i): n.replace('\\"', '"')
                                for i, n in re.findall(r'\[(\d+)\] = "((?:[^"\\]|\\.)*)"', names.group(1))}
    # Dire Maul is three wings since F-328: together they hold what the one dungeon held
    dg['dire'] = {i: n for k in ('dmeast', 'dmwest', 'dmnorth') for i, n in dg[k].items()}
    assert not set(dg['dmwest']) & set(dg['dmnorth']) and not set(dg['dmeast']) & set(dg['dmwest'])
    lost = [(k, int(i), n, dg.get(k, {}).get(int(i))) for k, v in base.items() for i, n in v.items()
            if dg.get(k, {}).get(int(i)) != n]
    assert not lost, lost
    # since D-106 each half of Blackrock Spire has only its own bosses (the Upper ones left Lower), and the
    # Scarlet Monastery is four wings: every NPC id stays in some dungeon
    assert sum(len(v) for v in base.values()) == 210 and sum(len(v) for v in dg.values()) >= 265
    assert len({i for v in dg.values() for i in v}) >= 260


def test_usable_knows_the_forever_weapon_rules():
    # Forever teaches druids polearms from level 20 and rogues one-hand axes, never two-hand axes
    assert bb.usable('DRUID', ['2HWEAPON', 2, 6], 20) and not bb.usable('DRUID', ['2HWEAPON', 2, 6], 19)
    assert bb.usable('ROGUE', ['WEAPON', 2, 0], 1) and not bb.usable('ROGUE', ['2HWEAPON', 2, 1], 60)


def test_candidates_take_the_sources_as_gear_sourceok():
    # D-59 as Gear.SourceOk and Bis.lua's defaults: world drops off, an epic world drop never, a rare mob always
    items = bb.Items.__new__(bb.Items)
    row = lambda q, src: ['CHEST', 4, 1, 1, q, 0, 30, 0, 0, 0, src]   # noqa: E731
    items.gear = {'S': [['W'], ['R', 1, 2], ['D', 1, 2]],
                  'I': {1: row(4, 1), 2: row(3, 1), 3: row(4, 2), 4: row(4, 3)}}
    items.stats = {i: {'INT': 5} for i in items.gear['I']}
    assert sorted(i for i, _, _ in items.candidates('MAGE', 60)) == [3, 4]
    assert sorted(i for i, _, _ in items.candidates('MAGE', 60, sources={'W', 'D'})) == [2, 3, 4]


def test_the_community_drop_chances_go_lazy_into_the_weights_file(tmp_path, wago):
    """F-268 part A: the counts of tools/open_drops.py, cut to the NPCs of the facts and the planner's items, as
    ns.DROP_CHANCES before ns.GEAR_WEIGHTS (the file's last count stays the weights'), with each source's credit."""
    pytest.importorskip('lupa')
    import open_drops
    import open_sources
    sparse_for_gear(wago)
    (tmp_path / 'facts.json').write_text(json.dumps(FACTS), encoding='utf-8')
    asked = {}
    cache = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fixtures', 'open_drops')

    def drops(npcs, items, whole=None):
        asked['npcs'], asked['items'], asked['whole'] = set(npcs), set(items), set(whole or ())
        # the fixture's NPCs and items stand in for the facts' (the fixture cache knows other ids)
        return open_drops.load(cache, npcs={100, 200, 400}, items={501, 502, 601, 902})
    out_w = tmp_path / 'GearWeights.lua'
    report, _ = bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None,
                       gear_path=gear_file(tmp_path), facts_path=str(tmp_path / 'facts.json'), archive_path=None,
                       sv_path=None, att=fake_att(), out_weights=str(out_w), out_bis=str(tmp_path / 'B.lua'),
                       built='2026-10-06', open_drops=drops)
    assert 261306 in asked['npcs'] and 3653 in asked['npcs'], 'the bosses of the facts'
    assert 1001 in asked['items'], "the planner's items"
    assert 261306 in asked['whole'] and asked['whole'] <= asked['npcs'], "a dungeon's bosses keep their whole loot (F-269)"
    assert report['open_drops']['npcs'] == 2
    text = out_w.read_text(encoding='utf-8')
    head = text.split('local _, ns = ...', 1)[0]
    assert text.startswith('-- GENERATED by tools/build_bis.py')
    assert open_sources.FOREVERDB_CREDIT_LINE in head and 'Forever Drop Tables contributors' in head
    assert 'Efficient Games' in head and 'LICENSES/THIRD-PARTY.md' in head
    assert text.index('ns.LazyData("DROP_CHANCES"') < text.index('ns.LazyData("GEAR_WEIGHTS"')
    assert text.rstrip().endswith(f'], {len(bb.CLASS_ORDER)})'), 'the last count is the weights\''
    ns = lua_load(out_w)
    D = ns.DROP_CHANCES
    assert D.OC[100].k == 52 and D.OC[100].s == 'r' and D.OC[100].it[501] == 9 and D.OC[100].it[502] == 1
    assert D.OC[200].s == 'd' and D.OC[200].it[601] == 3 and D.OC[400] is None
    assert D.OX[400][902] == 30 and D.OX[100] is None
    assert ns.GEAR_WEIGHTS.specs.WARRIOR is not None
    # without the sources: no DROP_CHANCES, no credit
    bb.run(wago=wago, gamedata_path=str(tmp_path / 'gd.json'), measured_path=None, gear_path=gear_file(tmp_path),
           facts_path=str(tmp_path / 'facts.json'), archive_path=None, sv_path=None, att=None,
           out_weights=str(out_w), out_bis=str(tmp_path / 'B.lua'), built='2026-10-06')
    text = out_w.read_text(encoding='utf-8')
    assert 'DROP_CHANCES' not in text and 'ForeverDB' not in text


def test_the_committed_drop_chances_name_their_sources():
    """The shipped DROP_CHANCES: community counts with their kills, Classic apart, the credits in the header."""
    with open(modules.data_file('GearWeights.lua'), encoding='utf-8') as fh:
        text = fh.read()
    if 'DROP_CHANCES' not in text:
        pytest.skip('built without the open sources')
    head = text.split('local _, ns = ...', 1)[0]
    assert 'tools/open_drops.py' in head and 'LICENSES/THIRD-PARTY.md' in head
    pytest.importorskip('lupa')
    import lua_data
    ns = lua_data.load(text, 'GearWeights.lua')
    for npc, e in ns.DROP_CHANCES.OC.items():
        assert e.k > 0 and e.s in ('f', 'd', 'e', 'r', 'w'), npc
        for item, n in e.it.items():
            k = (e.ik and e.ik[item]) or e.k
            assert 0 < n <= k, (npc, item)
        for item in (ns.DROP_CHANCES.OX[npc] or {}).keys():
            assert e.it[item] is None, 'a Classic chance only where no Forever count exists'
