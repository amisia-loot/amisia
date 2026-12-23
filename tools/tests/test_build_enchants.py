"""tools/build_enchants.py: the permanent enchantments of the enchant suggestions (F-128) from the
client tables (hand-made fixture CSVs in tests/fixtures/wago_enchants, not real data), and the
generated Amisia_Gear/Data/EnchantData.lua (valid Lua, lazy, Forever only, before Gear/Enchants.lua)."""
import os
import re
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
ROOT = os.path.dirname(TOOLS)
ADDON = os.path.join(ROOT, 'Amisia_Gear')   # the gear module holds the data (F-202)
sys.path.insert(0, TOOLS)
import build_enchants  # noqa: E402
import lua_data  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)

FIX = os.path.join(HERE, 'fixtures', 'wago_enchants')
OUT = modules.data_file('EnchantData.lua')


@pytest.fixture(scope='module')
def data():
    return build_enchants.build([FIX])


def test_recipes_and_items_with_what_fits(data):
    src = [(s['kind'], s['id'], s['enchant']) for s in data['sources']]
    assert src == [('i', 2304, 15), ('r', 100, 24), ('i', 4406, 32), ('r', 204, 77)]
    by = {s['id']: s for s in data['sources']}
    assert by[100]['fits'] == (4, ['CHEST', 'ROBE'], []) and by[100]['skill'] == 333 and by[100]['level'] == 1
    assert by[2304]['fits'] == (4, ['CHEST', 'ROBE'], [1, 2, 3, 4]) and by[2304]['level'] == 1
    assert by[4406]['fits'] == (2, [], [2, 3, 18]) and by[4406]['level'] == 10


def test_left_out(data):
    ids = {s['id'] for s in data['sources']}
    # 201 is temporary (effect 54), 202 has no SpellEquippedItems row, 9001/9004 are recipe items,
    # 9002 a QA item, 9003 has no name in ItemSparse
    assert not ids & {201, 202, 9001, 9002, 9003, 9004}
    assert set(data['enchants']) == {15, 24, 32, 77}


def test_stats_from_stat_equip_spell_damage_and_procs(data):
    e = data['enchants']
    assert e[24]['stats'] == {'INTELLECT': 2} and not e[24]['fx']
    assert e[15]['stats'] == {'STAMINA': 1, 'RESISTANCE0_NAME': 8} and not e[15]['fx'], 'the $k values of the equip spell'
    assert e[32]['stats'] == {'WDMG': 2}
    assert e[77]['stats'] == {} and e[77]['fx'] and e[77]['ilvl'] == 35


def test_render_is_lazy_lua(data):
    lupa = pytest.importorskip('lupa.lua51')
    lua = build_enchants.render_lua(data, built='2026-10-31')
    assert 'ns.LazyData("ENCHANT", [=[\nreturn {\n' in lua and lua.rstrip().endswith(']=], 4)')
    t = lua_data.load(lua, 'EnchantData.lua', lupa.LuaRuntime(unpack_returned_tuples=True)).ENCHANT
    assert t.E[15] == 'RESISTANCE0_NAME=8;STAMINA=1|0|0|Stamina +$k2 and Armor +$k1'
    assert t.E[77] == '|2|35|Crusader', 'a chance on hit'
    assert t.S[1] == 'i:2304:15:0:1:4:CHEST,ROBE:1,2,3,4' and t.S[2] == 'r:100:24:333:1:4:CHEST,ROBE:'


def test_shipped_data_file_in_toc_and_valid():
    with open(modules.data_toc('EnchantData.lua'), encoding='utf-8') as fh:
        toc = fh.read()
    assert 'Data\\EnchantData.lua' in toc
    assert 'Gear\\Enchants.lua' in toc
    assert toc.index('Data\\EnchantData.lua') < toc.index('Gear\\Enchants.lua')
    for flavor in ('_TBC', '_Vanilla'):
        name = modules.data_toc('EnchantData.lua', flavor)
        with open(name, encoding='utf-8') as fh:
            assert 'Enchant' not in fh.read(), f'{name}: Forever only'
    with open(OUT, encoding='utf-8') as fh:
        src = fh.read()
    lupa = pytest.importorskip('lupa.lua51')
    t = lua_data.load(src, 'EnchantData.lua', lupa.LuaRuntime(unpack_returned_tuples=True)).ENCHANT
    n = int(src.rsplit(', ', 1)[1].rstrip(')\n'))
    assert n == len(list(t.S.keys())), 'the count is the number of sources'


@pytest.mark.skipif(not os.path.isdir(build_enchants.WAGO), reason='needs the client tables')
def test_shipped_file_is_current():
    import client_tables  # the newest copy of each table, as build.py data reads them (D-101)
    dirs = [client_tables.default_dir()]
    if any(build_enchants.find_table(dirs, t) is None for t in build_enchants.REQUIRED):
        pytest.skip('no client tables')
    with open(OUT, encoding='utf-8') as fh:
        shipped = fh.read()
    built = re.search(r'built\s*=\s*"([^"]*)"', shipped).group(1)
    assert build_enchants.render_lua(build_enchants.build(dirs), built=built) == shipped, \
        'rebuild: python3 tools/build_enchants.py'


# ---------------------------------------------------------------- what one can have, what a weapon's strike does (D-269)
def source(kind, sid, ench, cls=2, inv=(), sub=(15,)):
    return {'kind': kind, 'id': sid, 'enchant': ench, 'skill': 333, 'level': 300, 'fits': (cls, list(inv), list(sub))}


def test_each_source_is_judged_on_its_own():
    """Agility +15: the weapon's recipe is there, the gloves' comes with a later raid."""
    sim = [{'effectId': 2564, 'applySpellIds': [25080], 'recipeItemIds': [20731], 'phase': 2},
           {'effectId': 2564, 'applySpellIds': [23800], 'recipeItemIds': [19445], 'phase': 1},
           {'effectId': 2443, 'applySpellIds': [21931], 'recipeItemIds': [17725], 'phase': 2},
           {'effectId': 2583, 'itemId': 19782, 'applySpellIds': [24149], 'phase': 2}]
    src = [source('r', 25080, 2564, 4, ['HAND']), source('r', 23800, 2564), source('i', 900, 2564, 4, ['HAND']), source('i', 901, 2564),
           source('r', 21931, 2443), source('i', 902, 2443), source('i', 19782, 2583, 4, ['HEAD']), source('r', 23803, 2567),
           source('r', 5, 77)]
    later = build_enchants.availability(src, sim, {17725: 'own collector: Auktionshaus'})
    assert set(later) == {'r:25080', 'i:900', 'i:19782', 'r:23803'}, 'the scroll goes with its recipe; what somebody saw is there'
    assert later['r:23803'] == build_enchants.HAND[('r', 23803)]
    sim.append({'effectId': 2567, 'applySpellIds': [23803], 'recipeItemIds': [19448], 'phase': 1})
    assert 'r:23803' not in build_enchants.availability(src, sim, {19448: 'vendor'}), 'a sighting overrules the hand'


def test_what_only_a_strike_does():
    row = lambda *e: {f'Effect_{i}': x[0] for i, x in enumerate(e)} | {f'EffectArg_{i}': x[1] for i, x in enumerate(e)}  # noqa: E731
    spells = {7784: [[6, 59, 2, 1]], 7217: [[6, 319, 3, 0]], 458112: [[6, 42, 0, 0]], 1231163: [[6, 42, 0, 0]], 24303: [[6, 30, 5, 356]]}
    masks = {458112: 20, 1231163: 81920}
    only = lambda *e: build_enchants.strikes_only(row(*e), spells, masks)  # noqa: E731
    assert only((1, 13897)) and only((3, 7784)) and only((3, 7217)) and only((1, 20007), (3, 458112))
    assert not only((3, 1231163)), 'a proc on casts'
    assert not only((3, 24303)) and not only((5, 5)) and not only((1, 1), (3, 24303))
    assert not build_enchants.strikes_only(row((3, 458112)), spells, {}), 'without the proc table nothing is claimed'
    assert not only((3, 999)), 'an unknown spell says nothing'


def test_the_shipped_status():
    later = build_enchants.load_status()
    for key in ('r:1231164', 'r:25080', 'r:25074', 'i:19782', 'r:23804'):
        assert key in later, f'{key} is not there yet'
    for key in ('r:22749', 'r:22750', 'r:23800', 'r:21931', 'r:20034', 'r:1248607', 'r:1219580'):
        assert key not in later, f'{key} is there'
    with open(build_enchants.OUT, encoding='utf-8') as fh:
        text = fh.read()
    rows = [ln.strip().strip('",').split(':') for ln in text.split('\n') if re.match(r'^\s*"[ri]:', ln)]
    marked = {f'{r[0]}:{r[1]}' for r in rows if len(r) > 8 and r[8] == '1'}
    assert marked == {k for k in later if k in {f'{r[0]}:{r[1]}' for r in rows}} and len(marked) == len(later)
    assert re.search(r'\[1900\]\s*=\s*"\|2\|0\|Crusader"', text) and re.search(r'\[7942\]\s*=\s*"\|1\|', text)

