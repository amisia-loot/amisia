"""tools/build_professions.py: the recipes of every profession for the addon's professions page.
Client tables as hand-made CSVs (tools/tests/fixtures/wago_prof, no real data), AllTheThings'
builder language as a hand-made fixture (tools/tests/fixtures/att_prof): recipes and their
difficulty, recipe items and their sources, the Season of Discovery filter, trainers, Merchant's
Favor, camp objects, writs, reagents with and without SpellReagents, the vendor price list V (with
hand-made collector notes, tools/tests/fixtures/scan_archive_prof.json), and the generated Lua file
(valid, deterministic, compact, in the TOC)."""
import os
import re
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
ROOT = os.path.dirname(TOOLS)
ADDON = os.path.join(ROOT, 'Amisia_Gear')   # the gear module holds the data (F-202)
WAGO = os.path.join(HERE, 'fixtures', 'wago_prof')
REAGENTS = os.path.join(WAGO, 'reagents')
ATT = os.path.join(HERE, 'fixtures', 'att_prof')
SCAN = os.path.join(HERE, 'fixtures', 'scan_archive_prof.json')
sys.path.insert(0, TOOLS)
import build_professions as bp  # noqa: E402
import lua_data  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)


@pytest.fixture(scope='module')
def data():
    return bp.combine(bp.read_client(REAGENTS, WAGO), bp.read_att(ATT), bp.read_seen_vendors(SCAN))


@pytest.fixture(scope='module')
def checked():
    """With every ItemSparse build of the fixture (known_item_ids): the phantom recipe items show."""
    return bp.combine(bp.read_client(REAGENTS, WAGO), bp.read_att(ATT), known=bp.known_item_ids(WAGO))


@pytest.fixture(scope='module')
def plain():
    return bp.combine(bp.read_client(WAGO), bp.read_att(ATT))


def lua_load(text):
    # the table comes as text for ns.LazyData (Core/LazyData.lua)
    assert 'ns.LazyData("PROFESSIONS", [' in text
    return lua_data.load(text, 'ProfessionData.lua').PROFESSIONS


def lines(data, skill):
    return {int(r.split(':')[0]): r for r in data['R'][skill]}


def test_professions_in_display_order(data):
    assert [p[0] for p in data['P']] == [171, 164, 333, 185], 'only professions with recipes, crafting first'
    assert data['P'][1] == (164, 'blacksmithing')
    assert data['client'] == '1.60.1.1'


def test_recipe_lines(data):
    bs = lines(data, 164)
    assert bs[2663] == '2663:2853:1:1:20:60:A', 'learned with the profession; the duplicate row counts once'
    assert bs[3321] == '3321:3471:1:10:35:75:I3609', 'taught by a recipe item: learn rank from the item'
    assert bs[1252229] == '1252229:251001:1:1:50:80:T1', 'an apprentice trainer recipe'
    assert bs[3491] == '3491:3848:1:105:130:170:T3', 'expert trainer, learn rank from MinSkillLineRank'
    assert bs[10011] == '10011:7723:1:1:240:260:S', "a specialisation's recipe: S, no plain trainer recipe"
    assert bs[1301421] == '1301421:276992:1:60:60:100:I276928'
    assert lines(data, 333)[7418] == '7418:0:0:1:40:70:', 'an enchant makes no item; no source known'
    assert lines(data, 171)[2330] == '2330:118:3:1:25:55:A', 'three potions per craft'
    assert 2018 not in bs, 'the profession rank spell is no recipe'
    assert all(not str(k).startswith('762') for k in data['R']), 'riding is no profession'


def test_season_of_discovery_filter(data):
    bs = lines(data, 164)
    assert 439120 in bs, 'an SoD-range spell AllTheThings lists for Forever stays'
    assert 439122 not in bs, 'an SoD-range spell nobody lists for Forever goes'
    assert data['report']['sod dropped'] == 1
    assert 888002 not in data['I'], 'its recipe item goes with it'


def test_recipe_items_and_sources(data):
    I = data['I']
    assert I[3609] == '3321:10:0:0:V80100', 'sold by a vendor'
    assert I[276928] == '1301421:60:2758:5:D80300', 'reputation requirement and the NPC that drops it'
    assert I[251358] == '1252255:1:0:0:F30@5A,F35@6H', "Merchant's Favor per faction with price and standing"
    assert I[250388] == '1234001:50:0:0:F45@4A,D80400', 'favor and a zone drop of a named mob'
    assert I[273086] == '1263041:140:0:0:Q70900', 'a quest reward'
    assert 250999 not in I, 'a branch the Forever build does not see stays out'
    assert 2901 not in I, 'a vendor item that teaches nothing is no recipe item'


def test_names_of_sources(data):
    assert data['N'][80100] == 'Suppla Smith|1455:1250:3300|'
    assert data['N'][80300] == 'Skyforged Golem|1455:7000:7000|'
    assert data['N'][80400] == 'Vale Ooze|1455|', 'a mob named only by id: the zone of its drop'
    assert data['N'][80200].startswith("Gor'mak|1455:4980:2960|")
    assert data['Q'] == {70900: 'The Anvil Plan|20||80900|1455:4000:5000',
                         2756: 'The Old Ways|40|H|7792|1455:8060:2320'}, 'name|level|faction|giver|point'
    assert data['N'][7792].startswith('Aturk the Anvil|1455:8060:2320|'), 'the giver is in N with his place'


def test_trainer_lists_skip_removed_and_rank_spells(data):
    att = bp.read_att(ATT)
    assert 5555 not in att['trainer'], 'removed before Forever'
    assert att['trainer'][1252229] == 1 and att['trainer'][3491] == 3
    assert 10011 not in att['trainer'] and 10011 in att['spec'], 'Weaponsmithing: a specialisation, not the trainer'
    assert 2018 not in att['trainer'] and 3538 not in att['trainer'], 'rank spells are no recipes'


def test_sell_prices_for_the_route_estimate(data, plain):
    assert data['S'] == {2840: 15}, ('Copper Bar: no vendor sells it, so what a vendor pays for one; '
                                     'Weak Flux and Empty Vial have a vendor price (V) instead')
    assert plain['S'] == {}, 'without reagents no estimate'


def test_cooldown_recipes(data, plain):
    assert data['CD'] == {3321: '310:24'}, ('SpellCooldowns: a day on Copper Chain Vest (category 310 from '
                                           'SpellCategories); 1.5 s on Copper Bracers is no cooldown')
    assert data['report']['cooldowns'] == {'from': 'table', 'recipes': 1, 'self': 1}
    assert plain['CD'] == {}, 'without the table and without a hand-kept list: none'
    # F-258: Dedicated Study, no recipe, its spell with the cooldown only (the other of that name has none)
    assert data['SELF'] == {1225469: '2615:23:s'} and plain['SELF'] == {}, 'the cooldown spells that are no recipe'
    assert 1225469 not in data['CD'], 'never a recipe of the route'
    assert data['CDR'] == {3321: '2840:4,2880:1,3371:1'}, 'the reagents of the cooldown recipes'
    fallback = bp.combine(bp.read_client(WAGO), bp.read_att(ATT), cooldowns={2663: '0:95', 999999: '310:23'})
    assert fallback['CD'] == {2663: '0:95'}, 'the hand-kept list serves without the table, only for listed recipes'
    assert fallback['report']['cooldowns']['from'] == 'file'
    table = bp.combine(bp.read_client(REAGENTS, WAGO), bp.read_att(ATT), cooldowns={2663: '0:1'})
    assert table['CD'] == {3321: '310:24'}, 'with the table the hand-kept list is not used'


def test_cooldown_value():
    assert bp.cooldown_value(310, 169200000) == '310:47', 'Arcanite: category 310, 47 hours'
    assert bp.cooldown_value(None, 342000000) == '0:95', 'Mooncloth: no category'
    assert bp.cooldown_value(310, 600000) == '310:0', 'ten minutes round to 0 hours'


def test_the_shipped_cooldown_list(tmp_path):
    spells = bp.read_cooldown_file()
    assert {11479, 17187, 17562, 18560} <= set(spells), 'Iron to Gold, Arcanite, Water to Air, Mooncloth'
    assert spells[17187] == '310:47' and spells[18560] == '0:95' and spells[11479] == '0:1'
    assert bp.read_cooldown_file(os.path.join(HERE, 'no such file.json')) == {}
    old = tmp_path / 'old.json'
    old.write_text('{"spells": [17187]}', encoding='utf-8')
    assert bp.read_cooldown_file(str(old)) == {17187: '0:0'}, 'the old plain list: a cooldown of unknown length'


def test_favor(data):
    F = data['FAVOR']
    assert F['currency'] == 3402
    assert F['vendor'] == {'A': [80201], 'H': [80200]}
    assert F['cert'] == {164: 271622}
    assert F['writ'] == {3471: 264020}, "Craftsman's Writ: Copper Chain Vest -> the item the recipe makes"


def test_camp(data):
    assert data['CAMP'] == [
        '279981:185:1:1307227:1229737:3:0',
        '279944:164:20:1307392:1230171:0:0',
        '279988:164:140:1307175:1263041:0:279944',
    ], 'campfire with its places first, then by profession and rank; the anvil replaces the wheel'


def test_reagents_only_with_the_table(data, plain):
    assert data['G'] == {2663: '2840:2', 3321: '2840:4,2880:1,3371:1'}
    assert plain['G'] == {}, 'without SpellReagents the addon asks the client'
    assert plain['report']['reagents'] == 'client'


def test_render_is_valid_deterministic_lua(data):
    text = bp.render(data, '2026-10-06')
    assert text == bp.render(data, '2026-10-06')
    assert text.startswith('-- GENERATED by tools/build_professions.py')
    P = lua_load(text)
    assert P.built == '2026-10-06' and P.client == '1.60.1.1'
    assert P.R[164][1] is not None and P.I[3609] == '3321:10:0:0:V80100'
    assert P.P[2][1] == 164 and P.P[2][2] == 'blacksmithing'
    assert P.FAVOR.vendor.A[1] == 80201 and P.FAVOR.writ[3471] == 264020
    assert P.CAMP[3] == '279988:164:140:1307175:1263041:0:279944'
    assert P.G[3321] == '2840:4,2880:1,3371:1'
    assert P.V[2880] == '100:80100' and P.V[3371] == '4:80600'
    assert P.S[2840] == 15 and P.S[2880] is None, 'S: the sell price of a reagent without a vendor price'
    assert P.CD[3321] == '310:24' and P.CD[2663] is None, 'CD: the cooldown recipes with category and hours'
    ns = lua_data.load(text, 'ProfessionData.lua')
    assert ns.PROF_COOLDOWNS[3321] == '310:24' and ns.PROF_COOLDOWNS[2663] is None, 'CD once more outside the lazy table'
    assert ns.PROF_COOLDOWNS[1225469] == '2615:23:s', 'with the cooldown spells that are no recipe (F-258)'
    assert ns.PROF_CD_REAGENTS[3321] == '2840:4,2880:1,3371:1' and ns.PROF_CD_REAGENTS[2663] is None


def test_trainers(data):
    """TR: the NPCs a zone file lists under a profession in the header PROFESSIONS, with a place, by
    skill line; each in N with its faction (D-78)."""
    assert data['TR'] == {171: [80800, 80801], 164: [80803]}
    assert data['N'][80800] == 'Lilyssia|1455:4180:6700|A'
    assert data['N'][80801].endswith('|H') and data['N'][80803] == 'Brikk|1455:2000:2000|'
    assert 80802 not in data['N'], 'a trainer without a place is left out'
    P = lua_load(bp.render(data, '2026-10-06'))
    assert P.TR[171][1] == 80800 and P.TR[171][2] == 80801 and P.TR[164][1] == 80803 and P.TR[185] is None
    assert lua_load(bp.render(bp.empty(), '2026-10-06')).TR is not None


def test_vendor_prices(data, plain):
    V = data['V']
    assert V[2880] == '100:80100', ('a reagent AllTheThings lists at a vendor; the barterer wants copper bars and '
                                    'the stranger no record names: both left out')
    assert V[3371] == '4:80600', 'only the collector saw it: 20 copper for a stack of 5 is 4 each'
    assert V[3609] == '500:80100', 'a recipe item a vendor sells'
    assert 2840 not in V, 'a reagent no vendor sells (a drop note is no vendor)'
    assert 251358 not in V, "a Merchant's Favor recipe costs the currency, not gold"
    assert data['N'][80600] == 'Tamar|1455:6000:4000|H', 'the vendor goes into N with place and faction'
    assert 80700 not in data['N'] and 80999 not in data['N']
    assert data['report']['prices'] == {'items': 3, 'recipe items': 1, 'reagents': 2}
    assert plain['V'] == {3609: '500:80100'}, 'without reagents and collector notes only the recipe items'


def test_unit_price():
    assert bp.unit_price(10, 1) == 10, 'Coarse Thread: 10 copper each'
    assert bp.unit_price(20, 5) == 4 and bp.unit_price(25, 5) == 5
    assert bp.unit_price(10, 3) == 4, 'rounded up'
    assert bp.unit_price(1, 5) == 1, 'at least one copper'
    assert bp.unit_price(0, 1) == 0, 'no client price: not in the list'


def test_pick_vendors_keeps_both_factions_and_places_first():
    npcs = {1: ('A1', '1453:1:1', 'A'), 2: ('A2', '1453:2:2', 'A'), 3: ('A3', '1453:3:3', 'A'),
            4: ('A4', '1453:4:4', 'A'), 5: ('A5', '1453:5:5', 'A'), 6: ('A6', '1453:6:6', 'A'),
            7: ('A7', '1453:7:7', 'A'), 8: ('H1', '1411', 'H'), 9: ('H2', '1454:9:9', 'H'), 10: ('N1', '', '')}
    got = bp.pick_vendors(list(range(1, 12)), npcs)
    assert got == [1, 2, 3, 4, 5, 9], 'at most six with a known place, the Horde one kept; no record, no vendor'
    assert bp.pick_vendors([8, 10, 1], npcs) == [1, 8, 10], 'known place first, then without one by id'
    assert bp.pick_vendors([], npcs) == []


def test_empty_file_is_valid():
    P = lua_load(bp.render(bp.empty(), '2026-10-06'))
    assert P.P[1] is None and P.built == '2026-10-06'


def test_shipped_file_is_in_the_toc_and_compact():
    with open(modules.data_toc('ProfessionData.lua'), encoding='utf-8') as fh:
        toc = fh.read()
    # the module Berufe's (F-370): its TOC is Forever only
    assert re.search(r'^Data\\ProfessionData\.lua$', toc, re.M)
    assert toc.index('Data\\ProfessionData.lua') < toc.index('Gear\\Professions.lua') < toc.index('UI\\Pages\\Professions.lua')
    path = modules.data_file('ProfessionData.lua')
    with open(path, encoding='utf-8') as fh:
        text = fh.read()
    assert text.startswith('-- GENERATED by tools/build_professions.py')
    # 330 KB since F-243 added the products' sell prices (SP, numbers only); 360 KB since AllTheThings' commit 212110ee83
    # (2026-12-15) names more vendors and drop mobs (N: about 15 KB more); 380 KB since F-345 (crates, writs, specialisations);
    # 400 KB since F-377 (the tradable recipe items, the places of the shopping tour: 7 KB, numbers only)
    assert os.path.getsize(path) < 400 * 1024, 'compact: numbers only, names come from the client'
    P = lua_load(text)
    assert P.P[1] is not None


def test_shipped_vendor_prices():
    path = modules.data_file('ProfessionData.lua')
    with open(path, encoding='utf-8') as fh:
        P = lua_load(fh.read())
    V, N, I = P.V, P.N, P.I
    reagents = {int(x.split(':')[0]) for _, g in P.G.items() for x in g.split(',')}
    seen = 0
    for item, line in V.items():
        m = re.fullmatch(r'(\d+):((?:\d+(?:,\d+){0,5})?)', line)
        assert m and int(m.group(1)) >= 1, f'V[{item}] = {line}'
        assert item in reagents or I[item] is not None, f'{item}: neither a reagent nor a recipe item'
        for npc in filter(None, m.group(2).split(',')):
            assert N[int(npc)] is not None, f'vendor {npc} of {item} has no N entry'
        seen += 1
    assert seen > 100
    price, npcs = V[2320].split(':')
    assert price == '10' and npcs, 'Coarse Thread: 10 copper at a vendor with a record'
    assert V[2840] is None, 'Copper Bar: no vendor sells it, so no price'
    recipe = [i for i, l in V.items() if I[i] is not None and l.split(':')[1]]
    assert recipe, 'recipe items a vendor sells are in V'


def test_shipped_estimates_and_cooldowns():
    path = modules.data_file('ProfessionData.lua')
    with open(path, encoding='utf-8') as fh:
        P = lua_load(fh.read())
    reagents = {int(x.split(':')[0]) for _, g in P.G.items() for x in g.split(',')}
    n = 0
    for item, sell in P.S.items():
        assert item in reagents and P.V[item] is None and sell >= 1, f'S[{item}] = {sell}'
        n += 1
    assert n > 200, 'most reagents without a vendor price have a sell price'
    assert P.S[14047] and P.S[2840], 'Runecloth and Copper Bar: estimated'
    assert P.CD[11479] == '0:1' and P.CD[18560] == '0:95', 'Transmute: Iron to Gold (an hour) and Mooncloth (95 hours)'
    assert P.CD[17187] == '310:47' and P.CD[17559] == '310:23', 'Arcanite and the element transmutes share category 310'
    with open(path, encoding='utf-8') as fh:
        ns = lua_data.load(fh.read(), 'ProfessionData.lua')
    eager = dict(ns.PROF_COOLDOWNS.items())
    selfs = {k: v for k, v in eager.items() if v.endswith(':s')}
    assert {k: v for k, v in eager.items() if k not in selfs} == dict(P.CD.items()), 'PROF_COOLDOWNS is CD ...'
    assert selfs == {1225469: '2615:23:s'}, '... and Dedicated Study (F-258)'
    cdr = dict(ns.PROF_CD_REAGENTS.items())
    assert cdr == {k: v for k, v in P.G.items() if k in dict(P.CD.items())}, 'PROF_CD_REAGENTS: G of the CD recipes'
    assert cdr[17187], 'Arcanite: its reagents'
    assert P.CD[2963] is None, 'Bolt of Linen Cloth has none'
    # the recipe items a mob drops (F-250): I's D<npc> sources with their recipe's skill line and rank
    with open(path, encoding='utf-8') as fh:
        drops = lua_data.load(fh.read(), 'ProfessionData.lua').PROF_DROPS
    want = bp.drop_recipes({'R': {sl: list(v.values()) for sl, v in P.R.items()}, 'I': dict(P.I.items())})
    assert dict(drops.items()) == want, 'PROF_DROPS is the D<npc> sources of I'
    assert '4413:202:' in drops[7800], 'Thermaplugg drops engineering schematics'


# ---------------------------------------------------------------- trainers read in the game (F-155)
SV_TRAINERS = {'trainers': {
    80803: {'t': 2000, 'n': 'Brikk', 'p': '1455:2000:2000', 's': {1252229: '35:150:10', 2663: '1:10:5', 999999: '70:1:1'}},
    90001: {'t': 1000, 'n': 'Neuer Lehrer', 'p': '1455:5000:5000', 's': {7418: '40:500:12', 1252229: '30:90:10'}},
    'bad': {'t': 1, 's': {1: '1:1:1'}},
    90002: {'t': 5, 'n': 'A|B', 'p': 'x', 's': {7418: 'nope', 'x': '1:1:1'}},
}}


def test_trainers_from_sv_checks_like_the_addon():
    read = bp.trainers_from_sv(SV_TRAINERS)
    assert sorted(read) == [80803, 90001], 'no npc id, no good offer: left out'
    assert read[80803]['s'][1252229] == (35, 150, 10) and read[80803]['n'] == 'Brikk'
    assert bp.trainers_from_sv({}) == {} and bp.trainers_from_sv({'trainers': 5}) == {}


def test_trainer_archive_join_keeps_the_newest(tmp_path):
    path = str(tmp_path / 'trainer_archive.json')
    arch = bp.load_trainer_archive(path)
    assert bp.join_trainers(arch, bp.trainers_from_sv(SV_TRAINERS)) == 2
    assert bp.save_trainer_archive(arch, path, today='2026-11-08')
    again = bp.load_trainer_archive(path)
    assert again['updated'] == '2026-11-08' and again['trainers'] == arch['trainers']
    older = {80803: dict(arch['trainers'][80803], t=10, s={2663: (5, 5, 5)})}
    assert bp.join_trainers(again, older) == 0, 'an older reading changes nothing'
    assert not bp.save_trainer_archive(again, path), 'unchanged: not written'


def test_trainers_in_the_data():
    trainers = bp.trainers_from_sv(SV_TRAINERS)
    d = bp.combine(bp.read_client(WAGO), bp.read_att(ATT), trainers=trainers)
    bs = lines(d, 164)
    # the newest reading's rank is the learn rank, its trainers newest first
    assert bs[1252229] == '1252229:251001:1:35:50:80:T1,N80803,N90001'
    assert bs[2663] == '2663:2853:1:1:20:60:A', 'learned with the profession: no trainer'
    assert lines(d, 333)[7418] == '7418:0:0:40:40:70:N90001', 'a recipe without a source gets its trainer'
    assert d['L'] == {1252229: 150, 7418: 500}
    assert d['TD'] == {80803: 2000, 90001: 1000}
    assert d['N'][80803] == 'Brikk|1455:2000:2000|', "AllTheThings' entry wins"
    assert d['N'][90001] == 'Neuer Lehrer|1455:5000:5000|', 'a trainer AllTheThings lacks: the reading'
    assert d['report']['trainers'] == {'read': 2, 'recipes': 2, 'offers not in the data': 1}
    P = lua_load(bp.render(d, '2026-11-08'))
    assert P.L[1252229] == 150 and P.TD[90001] == 1000
    E = lua_load(bp.render(bp.empty(), '2026-11-08'))
    assert E.L is not None and E.TD is not None


def test_reagent_sources():
    att = bp.read_att(ATT)
    att['gathered'] = {2840: {'skill': 'mining', 'maps': [1426, 1429]}, 3371: {'skill': 'herbalism', 'maps': []}}
    att['sources'] = dict(att['sources'])
    att['sources'][2880] = ['W', 'V5', 'D90001']
    att['npcs'] = dict(att['npcs'])
    att['npcs'][90001] = ('Test Mob', '1426:100:200', '')
    d = bp.combine(bp.read_client(REAGENTS, WAGO), att)
    # gathered with its zones, a mob before the world drop, never the vendor (that is V)
    assert d['RS'] == {2840: 'H186@1426.1429', 2880: 'D90001,W', 3371: 'H182'}
    assert d['N'][90001] == 'Test Mob|1426:100:200|', 'the mob goes into N'
    assert lua_load(bp.render(d, '2026-01-01')).RS[2840] == 'H186@1426.1429'


def test_shipped_reagent_sources():
    path = modules.data_file('ProfessionData.lua')
    with open(path, encoding='utf-8') as fh:
        P = lua_load(fh.read())
    reagents = {int(x.split(':')[0]) for _, g in P.G.items() for x in g.split(',')}
    n = 0
    for item, line in P.RS.items():
        assert item in reagents, f'RS[{item}] is no reagent'
        for tok in line.split(','):
            assert re.fullmatch(r'H(182|186|393|356)(@\d+(\.\d+){0,7})?|D\d+|Z\d+|W|Q\d+', tok), f'RS[{item}]: {tok}'
            if tok[0] == 'D':
                assert P.N[int(tok[1:])] is not None, f'mob {tok} of {item} has no N entry'
        n += 1
    assert n > 200
    assert P.RS[2770].startswith('H186@'), 'Copper Ore: mined'
    assert P.RS[2447].startswith('H182@'), 'Peacebloom: a herb'


def test_quest_teaches_a_recipe(checked):
    """F-051: a quest that teaches the recipe itself (recipe(9957) in "The Old Ways") is its source
    Q<quest>, its learnedAt the learn rank where the recipe has no other (the 1 fallback)."""
    bs = lines(checked, 164)
    assert bs[9957] == '9957:7929:1:210:225:245:Q2756', 'quest source, learn rank from learnedAt, no phantom item'
    assert checked['report']['quest recipes'] == 1
    assert 2756 in checked['Q'] and 7792 in checked['N']


def test_learned_at_only_replaces_the_fallback():
    att = dict(bp.read_att(ATT))
    att['quest_recipes'] = {3491: [(70901, 300)], 3321: [(70902, 0)]}
    att['quests'] = {**att['quests'], 70901: ('Late Quest', 50, '', 0, ''), 70902: ('No Rank', 0, 'A', 0, '')}
    bs = lines(bp.combine(bp.read_client(WAGO), att), 164)
    assert bs[3491] == '3491:3848:1:105:130:170:T3,Q70901', "MinSkillLineRank's 105 stays"
    assert bs[3321] == '3321:3471:1:10:35:75:I3609,Q70902', "the recipe item's rank stays; no learnedAt"


def test_phantom_recipe_items(checked, data):
    """A recipe item the client links (ItemXItemEffect) that no ItemSparse build has and the ItemDB does
    not know is left out (7994); in a skill line without a trainer list a recipe it alone teaches keeps
    it (else the addon would presume a trainer: 263505)."""
    assert bp.phantom_items(bp.read_client(WAGO), bp.read_att(ATT), bp.known_item_ids(WAGO)) == {7994, 263505}
    assert 7994 not in checked['I'], 'a phantom recipe item is no recipe item'
    assert lines(checked, 185)[1270632] == '1270632:263507:1:1:80:85:I263505', 'kept: cooking has no trainer list'
    assert 263505 in checked['I']
    assert checked['report']['phantom links'] == 2 and checked['report']['phantom links kept'] == 1
    assert lines(data, 164)[9957] == '9957:7929:1:210:225:245:I7994,Q2756', 'nothing to check against: the link stays'
    assert bp.phantom_items(bp.read_client(WAGO), bp.read_att(ATT)) == set()


def test_read_itemdb_ids_and_known_item_ids(tmp_path):
    (tmp_path / '.config' / 'exports').mkdir(parents=True)
    (tmp_path / '.config' / 'exports' / 'ItemDB.lua').write_text('_.ItemDB = {\n[25]={name="A"},\n[7929]={name="B"},\n}\n')
    assert bp.read_itemdb_ids(str(tmp_path)) == {25, 7929}
    assert {118, 7000, 3609} <= bp.known_item_ids(WAGO, str(tmp_path / 'none'))
    assert 7994 not in bp.known_item_ids(WAGO)


def test_favor_vendors_of_the_trade_logistics_file(tmp_path):
    """AllTheThings' commit 212110ee83 (2026-12-15): the Merchant's Favor vendors stand in expansion features with their
    own goods priced in the currency, the side by races; a vendor without such a price is none."""
    folder = tmp_path / 'expansion features'
    folder.mkdir()
    (folder / 'trade logistics.lua').write_text('''
n(91001, {	-- Test Alchemist
	races = HORDE_ONLY,
	groups = bubbleDownClassicRep(TEST_REP, {
		{	-- Neutral
			i(61001, { cost = {{ "c", MERCHANTS_FAVOR, 45 }} }),
		},
	}),
}),
n(91002, {	-- Test Smith
	races = ALLIANCE_ONLY,
	groups = { i(61002, { cost = {{ "c", MERCHANTS_FAVOR, 90 }} }) },
}),
n(91003, {	-- Test Innkeeper
	races = ALLIANCE_ONLY,
	groups = { i(61003, { cost = 500 }) },
}),
''', encoding='utf-8')
    assert bp.read_favor_vendors(str(tmp_path)) == {'A': [91002], 'H': [91001]}


# ---------------------------------------------------------------- F-345: crates, writs, specialisations
SPEC_PATHS = [{'spell': 9787, 'skill': 164, 'block': 'WEAPONSMITHING', 'group': 'smith', 'quests': [5284]}]


@pytest.fixture(scope='module')
def trade():
    return bp.combine(bp.read_client(WAGO), bp.read_att(ATT), specs=SPEC_PATHS, writ_rep={264020: 75})


def test_crates(trade):
    """A crate's bundles: the names its use spell's description gives ($M3, $M4) and the counts of the spell's
    effects 2 and 3; its sealed crate, favor and turn-in NPCs from AllTheThings; made goods marked."""
    assert trade['CRATE'][248682] == '1:0:5:248765:256390.256386:2447:20,765:10'
    assert trade['CRATE'][248702] == '1:1:10:248770:256390.256386:2996:20', 'crafted goods: made 1, double favor'
    assert trade['CRATE'][248699] == '4:0:0:0:0.0:', 'a bundle the client cannot name: the crate without bundles'
    assert trade['report']['trade']['crates without bundles'] == [248699]
    assert trade['report']['trade']['crates without favor'] == [248699]
    assert trade['N'][256390] == 'Marcy Baker|1455:975:7102|A' and trade['N'][256386].endswith('|H')


def test_writs(trade):
    assert trade['WRIT'][264020] == '94220:3471:1:2:164:257281::0:75:', 'quest, item, rank, skill, customer, reputation seen'
    assert trade['WRIT'][264023] == '94223:15869:1:2:164:0::20:0:1455/2620/3620', 'without a customer: the place'
    assert trade['N'][257281] == "Sos'mol|1455:3840:6120|"


def test_trade_camp_quests_and_factions(trade):
    assert trade['FAVORQ'] == {98247: '50|A|0|256390|Shipping Label', 100360: "25|A|98247|256390|You're Hired!"}
    assert 93862 not in trade['FAVORQ'], 'a quest without favor is left out'
    assert trade['TFAC'] == {'A': 2586, 'H': 2587}


def test_specialisations(trade):
    """Level and rank from the sharedData around the quest, what to bring from its cost, the path's recipes
    from its structures block (not the path's own spell)."""
    assert trade['SPEC'] == {9787: '164:smith:0:225:40:5284:10011'}
    assert trade['QC'] == {5284: '3853:4,7941:2'}
    assert trade['Q'][5284].startswith('The Way of the Weaponsmith|') and trade['N'][80803].startswith('Brikk|')
    with pytest.raises(SystemExit):
        bp.combine(bp.read_client(WAGO), bp.read_att(ATT), specs=[dict(SPEC_PATHS[0], quests=[99999])])
    with pytest.raises(SystemExit):
        bp.combine(bp.read_client(WAGO), bp.read_att(ATT), specs=[dict(SPEC_PATHS[0], spell=424242)])


def test_trade_in_the_lua(trade):
    P = lua_load(bp.render(trade, '2026-12-21'))
    assert P.CRATE[248682] == '1:0:5:248765:256390.256386:2447:20,765:10'
    assert P.WRIT[264020] == '94220:3471:1:2:164:257281::0:75:' and P.TFAC.A == 2586 and P.TFAC.H == 2587
    assert P.SPEC[9787] == '164:smith:0:225:40:5284:10011' and P.QC[5284] == '3853:4,7941:2'
    assert P.FAVORQ[98247] == '50|A|0|256390|Shipping Label'
    ns = lua_data.load(bp.render(trade, '2026-12-21'), 'ProfessionData.lua')
    assert ns.PROF_FAVOR_ITEMS[248682] == 1 and ns.PROF_FAVOR_ITEMS[248765] == 2 and ns.PROF_FAVOR_ITEMS[264020] == 3
    assert ns.PROF_FAVOR_ITEMS[3471] is None, 'outside the lazy table: only the crates, sealed crates and writs'
    assert ns.PROF_WRIT_QUESTS[94220] == 264020 and ns.PROF_WRIT_QUESTS[94223] == 264023, 'quest -> writ outside it too'
    E = lua_load(bp.render(bp.empty(), '2026-12-21'))
    assert E.CRATE is not None and E.WRIT is not None and E.SPEC is not None


def test_writ_rep_from_sv_and_archive(tmp_path):
    assert bp.writ_rep_from_sv({'prof': {'writRep': {264020: 75, 'x': 5, 264021: 0, 264022: True, 264023: 125}}}) == \
        {264020: 75, 264023: 125}
    assert bp.writ_rep_from_sv({}) == {} and bp.writ_rep_from_sv({'prof': {'writRep': 3}}) == {}
    path = str(tmp_path / 'writ_rep.json')
    sv = tmp_path / 'Amisia.lua'
    sv.write_text('AmisiaDB = { ["prof"] = { ["writRep"] = { [264020] = 75 } } }\n', encoding='utf-8')
    assert bp.update_writ_rep([str(sv)], path, today='2026-12-21') == {264020: 75}
    assert bp.load_writ_rep(path) == {264020: 75}
    sv.write_text('AmisiaDB = { ["prof"] = { ["writRep"] = { [264020] = 82, [264021] = 125 } } }\n', encoding='utf-8')
    assert bp.update_writ_rep([str(sv)], path) == {264020: 75, 264021: 125}, 'the smallest reading stays (a bonus adds)'


def test_shipped_specs_file():
    paths = bp.read_specs()
    assert {p['spell'] for p in paths} == {9788, 9787, 17039, 17040, 17041, 20219, 20222, 10656, 10658, 10660}
    for p in paths:
        assert p['skill'] in (164, 202, 165) and p['group'] and p['quests']


def test_the_place_a_recipe_needs(tmp_path):
    """F-366: the client's spell focus, without anvil, forge and fire; both names; a recipe without one not listed."""
    (tmp_path / 'SpellCastingRequirements.1.60.1.1.csv').write_text(
        'ID,SpellID,RequiresSpellFocus\n1,3321,2261\n2,2663,1\n3,99999,2250\n', encoding='utf-8')
    (tmp_path / 'SpellFocusObject.1.60.1.1.csv').write_text('Name_lang,ID\nMaster Forge,2261\nAnvil,1\nSpinning Wheel,2250\n', encoding='utf-8')
    (tmp_path / 'SpellFocusObject.1.60.1.1.deDE.csv').write_text('Name_lang,ID\nMeisterschmiede,2261\n', encoding='utf-8')
    d = bp.combine(bp.read_client(str(tmp_path), WAGO), bp.read_att(ATT))
    assert d['ST'] == {3321: 2261} and d['STN'] == {2261: 'Master Forge|Meisterschmiede'}
    text = bp.render(d, 'x')
    lua = lua_load(text)
    assert lua.ST[3321] == 2261 and lua.STN[2261] == 'Master Forge|Meisterschmiede'
    assert bp.combine(bp.read_client(WAGO), bp.read_att(ATT))['ST'] == {}, 'without the tables none'


def test_a_trainers_rank_stands_beside_a_recipe_items(plain):
    """F-366: the trainer's own rank is the learn rank even when the recipe item asks less; an item the client calls OLD does not count."""
    client = bp.read_client(WAGO)
    item = next(int(t[1:]) for l in plain['R'][164] for t in l.split(':')[6].split(',') if t.startswith('I'))
    spell = client['teach'][item]
    archive = {900001: {'t': 1, 'n': 'Trainer', 'p': '1429:1000:1000', 's': {spell: (client['items'][item]['rank'] + 25, 100, 0)}}}
    d = bp.combine(client, bp.read_att(ATT), trainers=archive)
    assert int(lines(d, 164)[spell].split(':')[3]) == client['items'][item]['rank'] + 25
    assert int(d['I'][item].split(':')[1]) == client['items'][item]['rank'], "the item keeps its own"
    assert bp.OLD_ITEM.search('Pattern: Double-stitched Leather Gloves OLD') and not bp.OLD_ITEM.search('Pattern: Gold Belt')


@pytest.mark.skipif(not os.path.exists(os.path.join(bp.ROOT, 'Amisia_Professions', 'Data', 'ProfessionData.lua')), reason='no data')
def test_the_shipped_stations_and_ranks():
    with open(os.path.join(bp.ROOT, 'Amisia_Professions', 'Data', 'ProfessionData.lua'), encoding='utf-8') as fh:
        d = lua_load(fh.read())
    ranks = {l.split(':')[0]: int(l.split(':')[3]) for sl in d.R for l in d.R[sl].values()}
    assert ranks['8895'] == 225 and ranks['7153'] == 160 and ranks['1257426'] == 150
    assert d.ST[19047] == 2249 and d.STN[2249] == 'Tanning Rack|Gerbrahmen' and len(list(d.ST)) > 400


def test_the_recipes_one_cannot_have_yet():
    """F-367: no source, nobody saw it and a later phase; the rest of a reputation nobody has seen a recipe of comes along."""
    data = {'R': {164: ['1:101:1:300:310:330:I901', '2:102:1:300:310:330:I902', '3:103:1:300:310:330:I903', '4:104:1:300:310:330:I904',
                        '5:105:1:300:310:330:T4', '6:106:1:300:310:330:I906', '7:107:1:300:310:330:I907', '8:0:0:300:310:330:',
                        '9:109:1:300:310:330:I909', '10:110:1:300:310:330:', '11:111:1:300:310:330:I911']},
            'I': {901: '1:300:270:5:', 902: '2:300:270:5:', 903: '3:300:0:0:V7', 904: '4:300:59:4:', 906: '6:300:59:5:', 907: '7:300:59:5:',
                  909: '9:300:0:0:', 911: '11:300:270:4:'}, 'L': {}}
    phases = {101: 2, 103: 2, 104: 2, 105: 2, 106: 2, 109: 1, 111: 1}
    data['RS'] = {112: 'W'}
    data['R'][164] += ['12:112:1:300:310:330:I912', '13:113:1:300:310:330:', '14:114:1:300:310:330:']
    data['I'][912] = '12:300:270:4:'
    seen = {904: 'a vendor', 112: 'auction house', 113: 'auction house'}
    later, unsure = bp.later_recipes(data, phases, seen, [8])
    assert later == [1, 2, 6, 8, 12], 'a product that is an ordinary material (12) proves nothing for its reputation'
    assert unsure == [7, 10, 14], 'nobody saw them and nothing dates them; phase 1 (9, 11) and a product seen (13) are in the game'


def test_the_open_sources_only_fill_gaps(plain):
    client = bp.read_client(WAGO)
    bare = [i for i, l in plain['I'].items() if not l.split(':', 4)[4]]
    told = [i for i, l in plain['I'].items() if l.split(':', 4)[4]]
    more = {'tokens': {i: ['V999001', 'D999002'] for i in bare + told}, 'npcs': {999001: ('Seller', '1429:4160:6580', 'A'), 999002: ('Mob', '', '')},
            'costs': {i: {999001: 'i500:8'} for i in bare}, 'events': {999001: 'W', 5: 'D'}}
    d = bp.combine(client, bp.read_att(ATT), more=more)
    assert all(d['I'][i] == plain['I'][i] for i in told)
    if bare:
        assert all(d['I'][i].endswith(':V999001,D999002') for i in bare) and d['N'][999001] == 'Seller|1429:4160:6580|A'
        assert d['report']['open sources'] == len(bare) and d['EV'] == {999001: 'W'} and d['VC'][bare[0]] == '999001=i500:8'


def test_the_recipes_of_the_raids_trash(plain):
    """F-383: a raid's trash fills a recipe item without a source or with "world drop" only; a named mob, vendor or quest stays."""
    raids = {i: ['Khyjal', 'Kbarrow'] for i in plain['I']}
    d = bp.combine(bp.read_client(WAGO), bp.read_att(ATT), more={'raids': raids})
    for i, line in plain['I'].items():
        toks = [t for t in line.split(':', 4)[4].split(',') if t]
        if all(t == 'W' or t[0] == 'K' for t in toks):
            assert d['I'][i].split(':', 4)[4] == 'Kbarrow,Khyjal'
        else:
            assert d['I'][i] == line


def test_the_shipped_raid_recipes():
    path = os.path.join(bp.ROOT, 'Amisia_Professions', 'Data', 'ProfessionData.lua')
    with open(path, encoding='utf-8') as fh:
        d = lua_load(fh.read())
    keys = {f['key'] for f in bp.raid_facts()}
    of = {i: re.findall(r'K(\w+)', d.I[i].split(':', 4)[4]) for i in d.I}
    assert of[18259] == ['barrow', 'hyjal'] and not d.LATER[22749], 'Enchant Weapon - Spell Power'
    assert sum(1 for v in of.values() if v) >= 20 and {k for v in of.values() for k in v} <= keys


def test_the_reputations_names(tmp_path):
    (tmp_path / 'Faction.1.60.1.1.csv').write_text('Name_lang,ID\nThorium Brotherhood,59\nNobody,5\n', encoding='utf-8')
    (tmp_path / 'Faction.1.60.1.1.deDE.csv').write_text('Name_lang,ID\nThoriumbruderschaft,59\n', encoding='utf-8')
    c = bp.read_client(str(tmp_path), WAGO)
    assert c['factions'][59] == ('Thorium Brotherhood', 'Thoriumbruderschaft') and c['factions'][5] == ('Nobody', 'Nobody')


@pytest.mark.skipif(not os.path.exists(os.path.join(bp.ROOT, 'Amisia_Professions', 'Data', 'ProfessionData.lua')), reason='no data')
def test_the_shipped_later_recipes():
    with open(os.path.join(bp.ROOT, 'Amisia_Professions', 'Data', 'ProfessionData.lua'), encoding='utf-8') as fh:
        d = lua_load(fh.read())
    assert dict(d.LATER) == bp.load_later() and d.FN[59] == 'Thorium Brotherhood|Thoriumbruderschaft'
    assert d.LATER[24399] == 1 and d.LATER[24365] == 1 and d.LATER[25146] == 1 and not d.LATER[27590], 'what Mishta sells is there'
    assert d.LATER[1213492] == 2 and d.LATER[26416] == 3 and not d.LATER[3308], 'left over from another version; gold bars somebody has seen'
    assert {int(v.split(':')[2]) for v in d.I.values()} - {0} | {d.TFAC.A, d.TFAC.H} == set(d.FN)
    assert d.EV[13433] == 'W' and d.EV[13420] == 'W' and d.EV[14828] == 'D' and d.VC[22729] == '14828=c515:40' and d.I[249887].endswith(':F30@4A,F30@4H')


def test_no_open_sources_no_file(monkeypatch):
    import open_world
    one = {1: {'name': 'A', 'title': '', 'side': 'A', 'map': None, 'items': {5: {'costs': [], 'src': 'e'}}}}
    for offers in ({}, one):
        monkeypatch.setattr(open_world, 'vendor_offers', lambda *a, o=offers: o)
        assert bp.open_sources() is None, 'main stops then: a build without one of them would take sources back'


def test_trainer_tiers_from_the_lists_a_trainer_names(tmp_path):
    """F-412, D-313: the highest tier a trainer teaches is the highest list with a rank his sym names;
    a list without the rank row (the cooks' COOKING_ARTISAN) grants none; in the crafts the title caps
    it; another NPC's sym is not his."""
    (tmp_path / 'professions').mkdir()
    (tmp_path / 'zones').mkdir()
    (tmp_path / 'professions' / 'alchemy.lua').write_text(
        'root(ROOTS.Professions, prof(ALCHEMY, {\n'
        '\theader(HEADERS.SpellWithRank, 3101, {\n\t\tsymselector = SymSelector.ALCHEMY_JOURNEYMAN,\n\t\tgroups = {\n'
        '\t\t\tr(3101, {\n\t\t\t\tlvl = 10,\n\t\t\t\trank = 2,\n\t\t\t}),\n\t\t},\n\t}),\n'
        '\theader(HEADERS.SpellWithRank, 3464, {\n\t\tsymselector = SymSelector.ALCHEMY_EXPERT,\n\t\tgroups = {\n'
        '\t\t\tr(3464, {\n\t\t\t\tlvl = 20,\n\t\t\t\trank = 3,\n\t\t\t}),\n\t\t},\n\t}),\n'
        '\theader(HEADERS.SpellWithRank, 11611, {\n\t\tsymselector = SymSelector.ALCHEMY_ARTISAN,\n\t\tgroups = {\n'
        '\t\t\tr(11611, {\n\t\t\t\tlvl = 35,\n\t\t\t\trank = 4,\n\t\t\t}),\n\t\t},\n\t}),\n}));\n')
    (tmp_path / 'professions' / 'cooking.lua').write_text(
        'root(ROOTS.Professions, prof(COOKING, {\n'
        '\theader(HEADERS.SpellWithRank, 3102, {\n\t\tsymselector = SymSelector.COOKING_JOURNEYMAN,\n\t\tgroups = {\n'
        '\t\t\tr(3102, {\n\t\t\t\trank = 2,\n\t\t\t}),\n\t\t},\n\t}),\n'
        '\theader(HEADERS.SpellWithRank, 18260, {\n\t\tsymselector = SymSelector.COOKING_ARTISAN,\n\t\tgroups = {\n'
        '\t\t\tr(21175),\n\t\t},\n\t}),\n}));\n')
    (tmp_path / 'zones' / 'town.lua').write_text(
        'root(ROOTS.Zones, {\n\tn(PROFESSIONS, {\n\t\tprof(ALCHEMY, {\n'
        '\t\t\tn(4609, {\n\t\t\t\tsym = {\n\t\t\t\t\tSymSelector.select("ALCHEMY_JOURNEYMAN"),\n\t\t\t\t\t{"pop"},\n\t\t\t\t},\n\t\t\t}),\n'
        '\t\t\tn(1386, {\n\t\t\t\tsym = {\n\t\t\t\t\tSymSelector.select("ALCHEMY_ARTISAN"),\n\t\t\t\t},\n\t\t\t}),\n'
        '\t\t\tn(11042, {\n\t\t\t\tsym = {\n\t\t\t\t\tSymSelector.select("ALCHEMY_EXPERT"),\n\t\t\t\t},\n\t\t\t}),\n'
        '\t\t\tn(5, {\n\t\t\t\tcoord = { 1, 2, 3 },\n\t\t\t}),\n'
        '\t\t}),\n\t\tprof(COOKING, {\n'
        '\t\t\tn(3026, {\n\t\t\t\tsym = {\n\t\t\t\t\tSymSelector.select("COOKING_JOURNEYMAN"),\n\t\t\t\t\tSymSelector.select("COOKING_ARTISAN"),\n\t\t\t\t},\n\t\t\t}),\n'
        '\t\t}),\n\t}),\n\to(77, {\n\t\tsym = {\n\t\t\tSymSelector.select("ALCHEMY_ARTISAN"),\n\t\t},\n\t}),\n});\n')
    lists = bp.read_tier_lists(str(tmp_path))
    assert lists['ALCHEMY_ARTISAN'] == {'skill': 171, 'tier': 4, 'spell': 11611, 'rank': True}
    assert lists['COOKING_ARTISAN']['rank'] is False and lists['COOKING_JOURNEYMAN']['rank'] is True
    named = bp.read_trainer_lists(str(tmp_path))
    assert named == {4609: {'ALCHEMY_JOURNEYMAN'}, 1386: {'ALCHEMY_ARTISAN'}, 11042: {'ALCHEMY_EXPERT'},
                     3026: {'COOKING_JOURNEYMAN', 'COOKING_ARTISAN'}}, 'the object\'s list is nobody\'s, and not the last trainer\'s'
    tiers, lowered = bp.trainer_tiers({171: [5, 1386, 4609, 11042], 185: [3026]}, lists, named,
                                      {4609: 'Expert Alchemist', 1386: 'Alchemy Trainer', 11042: 'Expert Alchemist', 3026: 'Master Cook'})
    assert tiers == {171: {4609: 2, 1386: 4, 11042: 2}, 185: {3026: 2}}, tiers
    assert lowered == [(11042, 171, 3, 2)], 'an Expert teaches up to Journeyman, whatever the list says'


def test_shipped_trainer_tiers():
    """The shipped data: Doctor Marsh teaches up to Journeyman, Halsey Expert, Rogvar and Kylanna
    Windwhisper Artisan; nobody in a capital teaches a craft's fourth tier; Annora stands at Uldaman's
    entrance; cooking, first aid and fishing learn the third tier from a book and the fourth from a quest."""
    P = lua_load(open(bp.OUT, encoding='utf-8').read())
    tt = P.TT[171]
    assert (tt[4609], tt[4611], tt[1386], tt[7948]) == (2, 3, 4, 4)
    assert P.TT[197][1300] == 1 and tt[11042] == 2, 'the two the title lowers'
    capitals = {1453, 1454, 1455, 1456, 1457, 1458}
    for skill in (171, 164, 333, 202, 165, 197):
        top = [n for n, t in P.TT[skill].items() if t == 4]
        assert top, skill
        for n in top:
            where = P.N[n].split('|')[1]
            assert int(where.split(':')[0]) not in capitals, (skill, n, where)
        assert set(P.TT[skill].keys()) <= set(P.TR[skill].values()), 'only trainers of TR'
    assert [n for n, t in P.TT[333].items() if t == 4] == [11073] and P.N[11073] == 'Annora|1418:6400:4400|'
    assert dict(P.TS[185].items()) == {3: 'I16072', 4: 'Q6610'}
    assert dict(P.TS[129].items()) == {3: 'I16084', 4: 'Q6622,Q6624'}
    assert dict(P.TS[356].items()) == {3: 'I16083', 4: 'Q6607'}
    for q in (6607, 6610, 6622, 6624):
        assert P.Q[q] and P.N[int(P.Q[q].split('|')[3])], q
    assert P.TS[171] is None, 'a tier a trainer teaches needs no other way'
