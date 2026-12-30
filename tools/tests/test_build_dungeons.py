"""tools/forever_dungeons.json and tools/build_dungeons.py: the hand-kept dungeon and raid facts
(public facts only, every fact with its source), their coverage of the dungeon names the repo's
own data uses, and the generated DungeonData.lua (current, deterministic, valid Lua, in the TOC)."""
import json
import os
import re
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
ROOT = os.path.dirname(TOOLS)
ADDON = os.path.join(ROOT, 'Amisia_Gear')   # the gear module holds the data (F-202)
sys.path.insert(0, TOOLS)
import build_dungeons  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)

FACTS = os.path.join(TOOLS, 'forever_dungeons.json')
CLIENT = os.path.join(TOOLS, 'forever_dungeons_client.json')
WAGO = os.path.join(HERE, 'fixtures', 'wago')
WAGO_ACH = os.path.join(HERE, 'fixtures', 'wago_ach')   # a raid's achievement (F-249)
OUT = modules.data_file('DungeonData.lua')

# The public facts on Forever's new instances as the user gave them (2026-10-05); the boss lists are
# the item data's (GearData.lua), see test_every_label_says_where_its_facts_can_be_checked.
NEW = {
    'Hall of Thanes': (13, 18), 'Ruins of Lordaeron': (15, 20), 'Excavation Site': (26, 31),
    'City of Dalaran': (28, 33), 'Drowned City': (35, 40), "Krol'dok Stronghold": (40, 45),
    'Alcaz Prison': (48, 53), 'Blackmaw Hold': (55, 60), "Shaper's Terrace": (58, 60),
}
BOSSES = {
    'Hall of Thanes': ['Faldrim Anvilmar', 'Magmatus', 'Plunder', 'Durgen Dirgehammer'],
    'Ruins of Lordaeron': ['The Baron', 'Witherfang', 'The Abandoned', 'Bjork', "Rath'mael", 'Viktor the Vile'],
}
RAIDS = {'Barrow Deeps': 10, 'Hyjal Summit': 20, "Onyxia's Lair": 40}
# battlegrounds are no dungeons, even where the item data names them like one
NOT_DUNGEONS = {'Alterac Valley'}


def facts():
    with open(FACTS, encoding='utf-8') as fh:
        return json.load(fh)


def entries():
    return facts()['dungeons']


def repo_names():
    """Dungeon names the repo's own data uses: the item data's dungeon sources and dungeon quests,
    and the map data's entrances."""
    with open(modules.data_file('GearData.lua'), encoding='utf-8') as fh:
        gear = fh.read()
    with open(modules.data_file('MapData.lua'), encoding='utf-8') as fh:
        mapdata = fh.read()
    names = set(re.findall(r'\{"D",\s*"((?:[^"\\]|\\.)*)"', gear))
    # Q {name, quest level, minimum level, faction, zone, quest id, class mask, dungeon}
    for m in re.finditer(r'\{"Q",\s*"(?:[^"\\]|\\.)*",[^\n]*?,\s*"((?:[^"\\]|\\.)*)"\},', gear):
        names.add(m.group(1))
    names |= set(re.findall(r'\["N:((?:[^"\\]|\\.)*)"\]', mapdata))
    return {n.replace("\\'", "'") for n in names} - {'A', 'H'}


def test_every_entry_has_its_fields_and_a_known_source():
    f = facts()
    sources = f['sources']
    assert f['checked'] == '2026-10-05'
    keys = set()
    for e in entries():
        assert re.match(r'^[a-z][a-z0-9]*$', e['key']), e
        assert e['key'] not in keys, e['key']
        keys.add(e['key'])
        assert e['kind'] in ('party', 'raid'), e
        assert e['src'] in sources and sources[e['src']], e
        for k, v in e.items():
            if k.endswith('_src'):
                assert k[:-4] in e and v in sources and sources[v], (k, e)
        if e.get('min') is not None or e.get('max') is not None:
            assert 1 <= e['min'] <= e['max'] <= 60, e


def test_the_new_dungeons_and_their_level_ranges():
    by = {e['name']: e for e in entries()}
    for name, (lo, hi) in NEW.items():
        e = by[name]
        assert e['kind'] == 'party' and (e['min'], e['max']) == (lo, hi) and e['src'] == 'public', e
    for name, bosses in BOSSES.items():
        assert by[name]['bosses'] == bosses
    # what the item data calls the excavation site
    assert 'Excavation Site: Wetlands' in by['Excavation Site']['aliases']


def test_every_label_says_where_its_facts_can_be_checked():
    """A boss list labelled as the repo's item data is exactly what that data says: each boss is a
    dungeon source of GearData.lua for that dungeon. Nothing is labelled as from Blizzard."""
    sources = facts()['sources']
    assert 'forever' not in sources and 'Blizzard' not in json.dumps(sources), 'no claim the repo cannot back'
    with open(modules.data_file('GearData.lua'), encoding='utf-8') as fh:
        gear = fh.read()
    d_recs = set(re.findall(r'\{"D",\s*"((?:[^"\\]|\\.)*)",\s*"((?:[^"\\]|\\.)*)"', gear))
    d_recs = {(a.replace("\\'", "'"), b.replace("\\'", "'")) for a, b in d_recs}
    names = repo_names()
    labelled = 0
    for e in entries():
        if e.get('bosses'):
            assert e.get('bosses_src') == 'repo:GearData', e
            for b in e['bosses']:
                assert (e['name'], b) in d_recs, (e['name'], b)
            labelled += 1
        if e.get('aliases_src') == 'repo:GearData':
            assert all(a in names for a in e['aliases']), e
    assert labelled == 2


def test_blackrock_spire_hosts_two_dungeons():
    by = {e['key']: e for e in entries()}
    assert by['lbrs']['part'] == by['ubrs']['part'] == 'Blackrock Spire'
    assert [e['key'] for e in entries() if e.get('part')] == ['smgy', 'smlib', 'smarm', 'smcath', 'lbrs', 'ubrs',
                                                              'dmeast', 'dmwest', 'dmnorth']
    text = build_dungeons.render(facts())
    # the rares of the half (F-180) may follow the part
    assert 'aliases = { "Blackrock Spire" }, part = "Blackrock Spire"' in text
    assert re.search(r'\{ key = "ubrs", name = "Upper Blackrock Spire", kind = "party", lvl = 53, inst = 229, (order = \{[^}]*\}, enc = \{[^}]*\}, '
                     r'(final = 3069, bonus = \{ 3070 \}, )(npcs = \{[^}]*\}, )?(lv = \{[^}]*\}, )?)?part = "Blackrock Spire"( \}|, rares = |, keys = \{ \{ item = 12344, )', text)
    # each half only its own bosses of the instance's order (att_wing, D-106; before: one shared order with false)
    c = client()['dungeons']
    # Mor Grayhoof (encounter 3761, build 1.60.1.71346) is summoned in Halycon's den: ATT files him under the lower half
    assert c['lbrs']['order'][0] == 'Highlord Omokk' and c['lbrs']['order'][-2:] == ['Overlord Wyrmthalak', 'Mor Grayhoof']
    assert c['ubrs']['order'] == ['Pyroguard Emberseer', 'Warchief Rend Blackhand', 'The Beast', 'General Drakkisath', 'Lord Valthalak']
    assert not set(c['lbrs']['order']) & set(c['ubrs']['order']) and not set(c['lbrs']['enc']) & set(c['ubrs']['enc'])
    assert ', npcs = { 9196, 9236, 9237, 10596, 10584, 9736, 10220, 10268, 9568, 16080 }, ' in text
    assert 'false' not in text.replace('one = false', ''), 'no false among the NPCs (only an attunement\'s one = false)'
    assert '_src' not in text, 'the labels stay in the JSON'


SM_WINGS = (('smgy', 'Graveyard', 'Friedhof', 30, 38), ('smlib', 'Library', 'Bibliothek', 33, 41),
            ('smarm', 'Armory', 'Waffenkammer', 36, 44), ('smcath', 'Cathedral', 'Kathedrale', 38, 46))


def test_the_scarlet_monastery_is_four_dungeons():
    """F-174, D-106: the four wings with the user's level ranges, ATT's headers, one map and area, each its own
    bosses in the game's order with their encounters and NPCs; the key on the Armory and the Cathedral."""
    by = {e['key']: e for e in entries()}
    assert 'sm' not in by
    for key, wing, _, lo, hi in SM_WINGS:
        e = by[key]
        assert e['name'] == 'Scarlet Monastery: ' + wing and e['aliases'] == ['Scarlet Monastery - ' + wing], e
        assert (e['min'], e['max']) == (lo, hi) and e['min_src'] == e['max_src'] == 'screenshot:sm'
        assert e['part'] == 'Scarlet Monastery' and e['att_wing'] == e['wing'] == wing and e['part_area'] == 796
    assert 'Nutzer 2026-11-10 (Bildschirmfoto)' in facts()['sources']['screenshot:sm']
    c = client()['dungeons']
    assert c['smgy']['order'] == ['Interrogator Vishas', 'Bloodmage Thalnos'] and c['smgy']['enc'] == [444, 2779]
    assert c['smlib']['order'] == ['Houndmaster Loksey', 'Arcanist Doan'] and c['smlib']['enc'] == [446, 447]
    assert c['smarm']['order'] == ['Herod'] and c['smarm']['enc'] == [448]
    assert c['smcath']['order'] == ['High Inquisitor Fairbanks', 'High Inquisitor Whitemane'] and c['smcath']['enc'] == [449, 450]
    assert c['smgy']['npcs'] == [3983, 4543] and c['smcath']['npcs'] == [4542, 3977]
    for key, *_ in SM_WINGS:
        assert c[key]['inst'] == 189 and c[key]['lvl'] == 30 and c[key]['lfg'] == ['Scarlet Monastery'], \
            "one map and one LFGDungeons row for the whole instance"
    text = build_dungeons.render(facts())
    assert ('{ key = "smarm", name = "Scarlet Monastery: Armory", kind = "party", min = 36, max = 44, lvl = 30, inst = 189, '
            'order = { "Herod" }, enc = { 448 }, npcs = { 3975 }, lv = { 40 }, aliases = { "Scarlet Monastery - Armory" }, '
            'part = "Scarlet Monastery", wing = "Armory", part_area = 796, keys = { { item = 7146, need = "required", why = "door", '
            'opens = "sm.armory", one = true, steps = { { k = "a", t = "sm.chestT", g = "Doan\'s Strongbox", inside = "smlib", '
            'i = 7146, d = "sm.chest" } } } } },') in text
    assert 'key = "smgy"' in text and 'keys' not in text.split('key = "smgy"')[1].split('\n')[0], 'the Graveyard needs no key'


def test_dire_maul_is_three_dungeons():
    """F-328, D-243: the three wings with the user's level ranges, each its own bosses with their encounters; the boss that
    ends a run is the wing's real last one; the Crescent Key on the West and the North, from Pusillin in the East."""
    by = {e['key']: e for e in entries()}
    assert 'dire' not in by
    for key, wing, lo in (('dmeast', 'East', 54), ('dmwest', 'West', 56), ('dmnorth', 'North', 56)):
        e = by[key]
        assert e['name'] == 'Dire Maul: ' + wing and e['aliases'] == ['Dire Maul - ' + wing] and e['wing'] == wing
        assert (e['min'], e['max']) == (lo, 60) and e['min_src'] == 'screenshot:dm' and e['part_area'] == 2557
    c = client()['dungeons']
    assert c['dmeast']['enc'] == [343, 344, 345, 2792, 346, 3759] and c['dmeast']['order'][-1] == 'Isalien'
    assert c['dmwest']['enc'] == [350, 347, 348, 349, 361, 2793, 2794] and c['dmwest']['order'][-1] == "Tsu'zee"
    assert c['dmnorth']['enc'] == [362, 363, 364, 365, 366, 367, 368] and c['dmnorth']['order'][-1] == 'King Gordok'
    assert c['dmeast']['inst'] == c['dmwest']['inst'] == c['dmnorth']['inst'] == 429
    text = build_dungeons.render(facts())
    line = {k: text.split('key = "%s"' % k)[1].split('\n')[0] for k in ('dmeast', 'dmwest', 'dmnorth')}
    assert 'final = 346,' in line['dmeast'] and 'final = 361,' in line['dmwest'] and 'final = 368,' in line['dmnorth']
    assert 'keys' not in line['dmeast'] and [line[k].count('item = ') for k in ('dmwest', 'dmnorth')] == [1, 3]
    assert all('item = 18249, need = "required"' in line[k] and 'inside = "dmeast"' in line[k] for k in ('dmwest', 'dmnorth'))


def test_a_final_boss_must_be_one_of_the_order():
    f = {'dungeons': [{'key': 'a', 'name': 'A', 'kind': 'party', 'final': 'Two'}]}
    c = {'dungeons': {'a': {'order': ['One', 'Two', 'Three'], 'enc': [1, 2, 3]}}}
    assert build_dungeons.merge(f, c)[0]['final'] == 2
    f['dungeons'][0]['final'] = 'Nobody'
    with pytest.raises(ValueError, match='final boss'):
        build_dungeons.merge(f, c)


def test_a_bonus_boss_must_be_one_of_the_order_and_no_final():
    """F-343: the hand facts' or the client's bonus names become encounter ids; a name outside the order or a final
    boss that is a bonus boss stops the build."""
    f = {'dungeons': [{'key': 'a', 'name': 'A', 'kind': 'raid'}]}
    c = {'dungeons': {'a': {'order': ['One', 'Two', 'Three'], 'enc': [1, 2, 3], 'bonus': ['Three']}}}
    assert build_dungeons.merge(f, c)[0]['bonus'] == [3]
    f['dungeons'][0]['bonus'] = ['Nobody']
    with pytest.raises(ValueError, match='bonus boss'):
        build_dungeons.merge(f, c)
    f['dungeons'][0].update(bonus=['Two'], final='Two')
    with pytest.raises(ValueError, match='final boss is a bonus boss'):
        build_dungeons.merge(f, c)
    # the client's bonus names only where the order holds them (a wing keeps only its own bosses): no stop
    c2 = {'dungeons': {'a': {'order': ['One', 'Two'], 'enc': [1, 2], 'bonus': ['Three']}}}
    assert 'bonus' not in build_dungeons.merge({'dungeons': [{'key': 'a', 'name': 'A', 'kind': 'raid'}]}, c2)[0]
    assert 'bonus' not in build_dungeons.merge({'dungeons': [{'key': 'a', 'name': 'A', 'kind': 'raid'}]},
                                               {'dungeons': {'a': {'order': ['One'], 'enc': [1]}}})[0]


def test_no_boss_of_the_old_scarlet_monastery_is_lost():
    """Against the one dungeon before F-174 (fixture): every boss of its order in exactly one wing, in the same
    order, with its encounter and NPC; every boss NPC of the build in a wing; every item of a boss with its wing;
    every quest in at least one wing."""
    with open(os.path.join(HERE, 'fixtures', 'scarlet_monastery_2026-11-10.json'), encoding='utf-8') as fh:
        old = json.load(fh)
    c = client()['dungeons']
    keys = [k for k, *_ in SM_WINGS]
    order = [n for k in keys for n in c[k]['order']]
    assert order == old['order'], 'the same bosses in the same order, wing after wing'
    assert [x for k in keys for x in c[k]['enc']] == old['enc'] and [x for k in keys for x in c[k]['npcs']] == old['npcs']
    with open(modules.data_file('BisData.lua'), encoding='utf-8') as fh:
        bis = fh.read()
    npcs = {}
    for line in bis.splitlines():
        key, names = re.search(r'\bkey = "([a-z0-9]+)"', line), re.search(r'\bbossNames = \{ (.*?) \}, bosses = ', line)
        if key and key.group(1) in keys and names:
            for i, n in re.findall(r'\[(\d+)\] = "((?:[^"\\]|\\.)*)"', names.group(1)):
                assert i not in npcs, ('one wing per NPC', i)
                npcs[i] = (key.group(1), n)
    assert {i: n for i, (_, n) in npcs.items()} == old['bossNames'], 'every boss NPC of the build, under its name'
    assert npcs['3976'][0] == 'smcath' and npcs['6489'][0] == 'smgy', 'Mograine in the Cathedral, the rares in the Graveyard'
    with open(modules.data_file('GearData.lua'), encoding='utf-8') as fh:
        gear = fh.read()
    recs = set(re.findall(r'\{"D","Scarlet Monastery: (\w+)","((?:[^"\\]|\\.)*)"', gear))
    wing_of = {}
    for wing, boss in recs:
        wing_of.setdefault(boss.replace("\\'", "'"), set()).add(wing)
    for boss in old['loot']:
        assert boss in wing_of, boss
        assert len(wing_of[boss]) == 1 or boss == 'Trash', (boss, wing_of[boss])
    assert wing_of['Trash'] == {'Graveyard', 'Library', 'Armory', 'Cathedral'}, 'each wing page lists its trash'
    assert '{"D","Scarlet Monastery",' not in gear and ',"Scarlet Monastery"},' not in gear, 'no source names the old dungeon'
    with open(modules.data_file('DungeonQuestData.lua'), encoding='utf-8') as fh:
        dq = fh.read()
    listed = set()
    for k in keys:
        listed |= {int(x) for x in re.search(r'\b' + k + r' = \{ ([\d, ]+) \}', dq).group(1).split(', ')}
    # plus the Forever chain A Brother In Need of the Graveyard (AllTheThings' commit 212110ee83, 2026-12-15)
    assert listed == set(old['quests']) | {79946, 79963, 79970}


def test_the_raids_open_on_the_ninth_of_december():
    by = {e['name']: e for e in entries()}
    for name, size in RAIDS.items():
        e = by[name]
        assert e['kind'] == 'raid' and e['size'] == size and e['from'] == '2026-12-09', e
    assert by["Onyxia's Lair"]['inst'] == 249 and by["Onyxia's Lair"]['area'] == 2159, 'from forever_zones.json'
    assert len([e for e in entries() if e['kind'] == 'raid']) == 3, 'no other raid on Forever yet'


def test_classic_dungeons_come_from_the_repo_and_wait_for_the_client_table():
    names = repo_names()
    sources = facts()['sources']
    assert 'LFGDungeons' in sources['repo'], 'says where the levels will come from'
    classic = [e for e in entries() if e['src'] == 'repo']
    assert len(classic) >= 17, len(classic)
    for e in classic:
        assert e['kind'] == 'party' and e.get('min') is None and e.get('max') is None, e
        assert e['name'] in names or any(a in names for a in e.get('aliases', [])), e['name']


def test_every_dungeon_the_data_names_has_an_entry():
    known = set()
    for e in entries():
        known.add(e['name'])
        known.update(e.get('aliases', []))
        # the instance of several dungeons by its own name (the entrances, the zone's trash; D-106)
        if e.get('part'):
            known.add(e['part'])
    missing = sorted(n for n in repo_names() - NOT_DUNGEONS if n not in known)
    assert not missing, missing


def test_no_loot_table_and_no_link():
    text = open(FACTS, encoding='utf-8').read()
    for e in entries():
        assert not set(e) - {'key', 'name', 'kind', 'src', 'min', 'max', 'size', 'inst', 'area', 'from', 'bosses',
                              'aliases', 'part', 'bosses_src', 'aliases_src', 'inst_src', 'order', 'order_src', 'enc',
                              'enc_src', 'boss_alias', 'boss_alias_src', 'boss_with', 'att_wing', 'att_wing_src', 'min_src', 'max_src',
                              'wing', 'part_area', 'part_area_src', 'wing_maps', 'final', 'bonus', 'entrance', 'entrance_src'}, e
        # a boss alias names another boss name, never an NPC id (the ids come from AllTheThings, D-100)
        assert all(isinstance(a, str) and isinstance(b, str) for a, b in (e.get('boss_alias') or {}).items()), e
    assert 'http' not in text and 'www.' not in text
    text.encode('latin-1')


def test_the_generated_file_is_current_and_deterministic():
    data = facts()
    one = build_dungeons.render(data)
    assert one == build_dungeons.render(facts()), 'the same input gives the same file'
    with open(OUT, encoding='utf-8') as fh:
        assert fh.read() == one, 'DungeonData.lua is behind: python tools/build_dungeons.py'
    assert one.startswith('-- GENERATED by tools/build_dungeons.py from tools/forever_dungeons.json and\n'
                          '-- tools/forever_dungeons_client.json.')
    assert 'IsForever' not in one and 'then return end' not in one, 'no guard: the TOC loads it on Forever only'
    one.encode('latin-1')


def test_the_generated_file_is_valid_lua():
    lupa = pytest.importorskip('lupa.lua51')
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    ns = lua.eval('{}')
    with open(OUT, encoding='utf-8') as fh:
        chunk = lua.eval('function(s) return assert(loadstring(s)) end')(fh.read())
    chunk('Amisia', ns)
    f = ns.DUNGEON_FACTS
    assert f.checked == '2026-10-05'
    n = len(entries())
    assert len(f.list) == n
    first = entries()[0]
    assert f.list[1].key == first['key'] and f.list[1].name == first['name']
    ony = [f.list[i] for i in range(1, n + 1) if f.list[i].key == 'onyxia'][0]
    assert ony.inst == 249 and ony.size == 40 and ony['from'] == '2026-12-09' and ony.kind == 'raid'
    thanes = [f.list[i] for i in range(1, n + 1) if f.list[i].key == 'thanes'][0]
    assert thanes.min == 13 and thanes.max == 18 and thanes.bosses[1] == 'Faldrim Anvilmar'


def test_the_toc_loads_the_facts_on_forever_and_the_planner_after_bis():
    # every part's TOC in load order (core, gear, dungeons, talents; F-228): paths with "/"
    names = [n for n, _, _ in modules.toc_entries()]
    # the facts are the core's (the raid part reads them, F-228), the planner the module Dungeons & Raids'
    assert modules.module_of('Data/DungeonData.lua') == 'core'
    assert names.index('Data/DungeonData.lua') < names.index('Data/MapData.lua') < names.index('Gear/Dungeons.lua')
    assert names.index('Gear/Bis.lua') < names.index('Gear/Dungeons.lua')


# --- the client tables (tools/forever_dungeons_client.json, build_dungeons.py --wago)

def client():
    with open(CLIENT, encoding='utf-8') as fh:
        return json.load(fh)


def test_the_client_levels_and_instance_ids():
    c = client()
    keys = {e['key'] for e in entries()}
    assert set(c['tables']) == {'LFGDungeons', 'ContentTuning', 'AreaTable', 'DungeonEncounter', 'UiMapAssignment',
                                'Achievement', 'CriteriaTree', 'Criteria'}
    assert set(c['dungeons']) <= keys
    by = {e['key']: e for e in entries()}
    for k, v in c['dungeons'].items():
        assert set(v) <= {'lvl', 'inst', 'lfg', 'order', 'enc', 'npcs', 'faces', 'npcs_scan', 'order_src', 'maps', 'rares',
                          'coins', 'bonus', 'lv', 'also'}, v
        assert v.get('order_src') in (None, 'att', 'achievement'), (k, v)
        # coins: the currencies a character gained inside (F-265), [currency id, the client's name] each
        for coin in v.get('coins') or []:
            assert len(coin) == 2 and isinstance(coin[0], int) and coin[0] > 0 and coin[1], (k, coin)
        if 'npcs' in v:
            order = v.get('order') or by[k].get('order')
            assert len(v['npcs']) == len(order), (k, v)
        # lv: per NPC its level (F-351), -1 a boss of rank 3 ("??"), 0 unknown
        if 'lv' in v:
            assert len(v['lv']) == len(v['npcs']) and any(v['lv']), (k, v)
            assert all(isinstance(x, int) and (x == -1 or 0 <= x <= 63) for x in v['lv']), (k, v)
        assert v.get('lvl') is None or 1 <= v['lvl'] <= 60, (k, v)
    by = {e['key']: e for e in entries()}
    # the client's level is the low end of the public range wherever both are known; Shaper's Terrace
    # alone is tuned to the top of its range (60 of 58-60, build 1.60.1.70888; the range stays the facts', D-101);
    # the Scarlet Monastery's wings have the level of the whole instance (30), their ranges are the user's (D-106), and Dire Maul's likewise (54, F-328)
    both = [k for k, v in c['dungeons'].items() if v.get('lvl') and by[k].get('min') is not None and by[k]['kind'] == 'party']
    assert len(both) >= 13, both
    assert [k for k in both if c['dungeons'][k]['lvl'] != by[k]['min']] == ['dmnorth', 'dmwest', 'shaper', 'smarm', 'smcath', 'smlib'], both
    assert c['dungeons']['shaper']['lvl'] == by['shaper']['max'] == 60
    # (its rares, F-180, are AllTheThings' and may change with its data: test_the_rares_... checks their form)
    assert {k: v for k, v in c['dungeons']['deadmines'].items() if k not in ('rares', 'lv')} == {'lvl': 16, 'lfg': ['Deadmines'], 'inst': 36, 'order': [
        "Rhahk'Zor", 'Sneed', 'Miner Johnson', 'Gilnid', 'Captain Greenskin', 'Mr. Smite', 'Cookie', 'Edwin VanCleef'],
        'enc': [2741, 2742, 3676, 2743, 2744, 2745, 2746, 2747],
        'npcs': [644, 643, 3586, 1763, 647, 646, 645, 639]}, \
        "the bosses in the game's order (F-139)"
    assert [c['dungeons'][k]['lfg'] for k in ('dmeast', 'dmwest', 'dmnorth')] == [['Dire Maul - East'], ['Dire Maul - West'], ['Dire Maul - North']]
    assert c['dungeons']['lbrs']['inst'] == c['dungeons']['ubrs']['inst'] == 229, 'one instance, two dungeons'
    assert build_dungeons.conflicts(facts(), c) == ["Shaper's Terrace: level 60 in the client, 58 in the facts"]


def test_reading_the_client_tables():
    facts_ = {'dungeons': [
        {'key': 'halls', 'name': 'Test Halls', 'kind': 'party', 'min': 13, 'max': 18},
        {'key': 'wing', 'name': 'Test Wing', 'kind': 'party'},
        {'key': 'stock', 'name': 'The Stockade', 'kind': 'party'},
        {'key': 'raid', 'name': 'Test Raid', 'kind': 'raid', 'inst': 999},
        {'key': 'upper', 'name': 'Upper Test', 'kind': 'party', 'part': 'Test Raid'},
    ]}
    c = build_dungeons.client_facts(facts_, [WAGO])
    assert c['tables'] == {'LFGDungeons': 'LFGDungeons.1.60.1.10.csv', 'ContentTuning': 'ContentTuning.1.60.1.10.csv',
                           'AreaTable': 'AreaTable.1.60.1.10.csv', 'DungeonEncounter': 'DungeonEncounter.1.60.1.10.csv'}
    d = c['dungeons']
    assert d['halls'] == {'lvl': 13, 'lfg': ['Test Halls'], 'inst': 4777, 'order': ['First Boss', 'Second Boss', 'Third Boss'],
                          'enc': [10, 11, 12]}, \
        'by OrderIndex, difficulties 0 and 1 together, each name once (its first row\'s encounter id), never another difficulty (F-139)'
    assert d['wing'] == {'lvl': 40, 'lfg': ['Test Wing - East', 'Test Wing - West'], 'inst': 4020, 'order': ['Wing Boss', 'Wing Boss B'],
                         'enc': [30, 31]}, \
        'the wings count for the dungeon; without a normal difficulty the one with the most bosses'
    assert d['stock'] == {'lvl': 23, 'lfg': ['Stormwind Stockades']}, "the client's own spelling"
    assert d['raid'] == {'inst': 4003, 'order': ['Raid Boss'], 'enc': [20]} and d['upper'] == {'inst': 4003}, \
        "the instance of its part; the order by the facts' own instance"
    assert c['unmatched'] == ['Unknown Place'], 'zones and battlegrounds are no dungeons'
    merged = {e['key']: e for e in build_dungeons.merge(facts_, c)}
    assert merged['halls']['order'] == ['First Boss', 'Second Boss', 'Third Boss']
    assert merged['halls']['lvl'] == 13 and merged['halls']['min'] == 13 and merged['raid']['inst'] == 999, 'the facts win'
    assert merged['wing']['inst'] == 4020 and 'lvl' not in facts_['dungeons'][1], 'the facts stay as they are'
    assert build_dungeons.conflicts(facts_, c) == ['Test Raid: instance 4003 in the client, 999 in the facts']
    text = build_dungeons.render({'checked': 'x', 'dungeons': facts_['dungeons']}, c, {})
    assert ('{ key = "wing", name = "Test Wing", kind = "party", lvl = 40, inst = 4020, order = { "Wing Boss", "Wing Boss B" }, '
            'enc = { 30, 31 } },') in text
    assert build_dungeons.render({'checked': 'x', 'dungeons': facts_['dungeons'][:1]}, {'dungeons': {}}, {}).count('lvl') == 1, \
        'without the client file no level (only the header names it)'


def test_without_client_tables_the_build_stops(tmp_path):
    with pytest.raises(SystemExit):
        build_dungeons.main(['--wago', str(tmp_path)])


# ---------------------------------------------------------------- AllTheThings' encounters (F-170, D-100)
def fake_att():
    return {'instances': {10: {'name': 'The Test Halls', 'mapID': 4777}, 11: {'name': 'New Place', 'mapID': 4900},
                          12: {'name': 'Test Raid', 'mapID': 4003}},
            'encounters': {50: {'name': 'Second Boss', 'npcs': [9002], 'inst': 10},
                           3001: {'name': 'New One', 'npcs': [9101], 'inst': 11},
                           3002: {'name': 'New Pair', 'npcs': [9102, 9103], 'inst': 11},
                           3003: {'name': 'Raid Boss', 'npcs': [9201], 'inst': 12, 'wing': 'Upper'}},
            'npcs': {9001: {'name': 'First Boss', 'kinds': {'npc'}, 'inst': 10},
                     9003: {'name': 'Third Boss the Long', 'kinds': {'boss'}, 'inst': 10},
                     9101: {'name': 'New One', 'kinds': {'boss'}, 'inst': 11}}}


def test_the_bosses_npcs_and_the_order_of_a_dungeon_the_client_lacks():
    facts_ = {'dungeons': [
        {'key': 'halls', 'name': 'Test Halls', 'kind': 'party', 'min': 13, 'max': 18, 'boss_alias': {'Third Boss': 'Third Boss the Long'}},
        {'key': 'new', 'name': 'New Place', 'kind': 'party', 'inst': 4900},
        {'key': 'raid', 'name': 'Test Raid', 'kind': 'raid', 'inst': 999},
        {'key': 'upper', 'name': 'Upper Test', 'kind': 'party', 'part': 'Test Raid', 'att_wing': 'Lower'},
    ]}
    c = build_dungeons.client_facts(facts_, [WAGO], fake_att())
    d = c['dungeons']
    assert d['halls']['order'] == ['First Boss', 'Second Boss', 'Third Boss'] and d['halls']['npcs'] == [9001, 9002, 9003], \
        "the client's order, an NPC by name, by the encounter's name, by the facts' alias"
    assert d['new'] == {'order': ['New One', 'New Pair'], 'enc': [3001, 3002], 'order_src': 'att', 'npcs': [9101, 9102],
                        'also': [[9103, 9102]]}, \
        "no client rows: ATT's encounters in its order, a group by its first creature, the others its fight's (D-263)"
    assert d['upper']['npcs'] == [] and d['upper']['order'] == [], 'a boss of the other wing leaves the order (D-106)'
    merged = {e['key']: e for e in build_dungeons.merge(facts_, c)}
    assert merged['new']['order'] == ['New One', 'New Pair'] and merged['new']['npcs'] == [9101, 9102]
    text = build_dungeons.render({'checked': 'x', 'dungeons': facts_['dungeons']}, c, {})
    assert 'order = { "New One", "New Pair" }, enc = { 3001, 3002 }, npcs = { 9101, 9102 }, also = { { 9103, 9102 } } },' in text
    assert 'false' not in text
    # without ATT as before: no npcs, no order of its own
    assert 'npcs' not in build_dungeons.client_facts(facts_, [WAGO])['dungeons']['halls']


def test_the_bosses_levels():
    """lv (F-351): per NPC of npcs its level from QuestieDB's NPCs, -1 a boss of rank 3, 0 unknown; in the Lua table
    after faces, only where its length fits the order."""
    d = {'a': {'order': ['X', 'Y', 'Z'], 'npcs': [11, 0, 13]}, 'b': {'order': ['Q'], 'npcs': [99]},
         'c': {'order': ['R'], 'npcs': [12], 'lv': [5]}}
    build_dungeons.add_boss_levels(d, {11: 25, 13: -1, 12: 0})
    assert d['a']['lv'] == [25, 0, -1], 'one per NPC, 0 for an NPC 0'
    assert 'lv' not in d['b'] and 'lv' not in d['c'], 'none without a known level, an old one goes'
    facts_ = {'checked': 'x', 'dungeons': [{'key': 'a', 'name': 'A', 'kind': 'party'},
                                           {'key': 'b', 'name': 'B', 'kind': 'party'}]}
    client_ = {'dungeons': {'a': d['a'], 'b': {'order': ['Q'], 'npcs': [99], 'lv': [1, 2]}}}
    merged = {e['key']: e for e in build_dungeons.merge(facts_, client_)}
    assert merged['a']['lv'] == [25, 0, -1] and 'lv' not in merged['b'], 'only a list as long as npcs'
    text = build_dungeons.render(facts_, client_, {})
    assert 'npcs = { 11, 0, 13 }, lv = { 25, 0, -1 } },' in text
    # the real data: the client file's levels where QuestieDB knows the bosses
    c = client()['dungeons']
    if any('lv' in v for v in c.values()):
        assert c['bfd']['lv'] == [25, 25, 26, 26, 26, 27, 28] and c['onyxia']['lv'] == [-1], (c['bfd'], c['onyxia'])


def test_the_loot_data_knows_every_boss_the_facts_know():
    """BisData.lua takes its boss NPCs from the same sources as the facts, the NPC scan too: a boss only the scan
    names stood in the facts and missed in the loot data (Sonya Darkhallow, build 1.60.1.71619)."""
    with open(os.path.join(ROOT, 'Amisia', 'Data', 'BisData.lua'), encoding='utf-8') as fh:
        text = fh.read()
    en = {int(a): int(b) for a, b in re.findall(r'\[(\d+)\] = (\d+)', re.search(r'\n    EN = \{(.*?)\}', text).group(1))}
    lost = [(k, name, npc) for k, v in client()['dungeons'].items()
            for name, eid, npc in zip(v.get('order') or [], v.get('enc') or [], v.get('npcs') or [])
            if eid and npc and npc is not True and eid not in en]
    assert len(en) > 200 and not lost, lost


def test_every_boss_of_the_order_has_its_npc():
    """Of the game's order of every dungeon only the bosses no source names stay without an NPC (D-100)."""
    c = client()['dungeons']
    by = {e['key']: e for e in entries()}
    missing = []
    for k, v in c.items():
        order = v.get('order') or by[k].get('order') or []
        missing += [f'{k}: {n}' for n, npc in zip(order, v.get('npcs') or []) if npc is not False and npc == 0]
    # Overseer Wrex (Alcaz Prison, 3403) and King Op (Shaper's Terrace, 3504) stand in the client's order since
    # build 1.60.1.70888 (D-101); AllTheThings has their encounters only as comments, without a creature. The NPC
    # scan (D-104) can fill them (npcs_scan names those it filled), so only these may stay without one
    # Time-Lost Battalion (Hyjal Summit, F-249): its achievement names only an encounter, no creature
    # Umbrinoth (Barrow Deeps, encounter 3488) has NPC 259913 from AllTheThings since 0350e3ff92 (F-347)
    assert set(missing) <= {'alcaz: Overseer Wrex', 'scholo: Lady Illucia Barov', 'shaper: King Op',
                            'hyjal: Time-Lost Battalion'}, missing
    for k, v in c.items():
        # Sonya Darkhallow: since build 1.60.1.71619 the raid's achievement asks for her encounter, no longer for her kill
        assert set(v.get('npcs_scan') or []) <= {'Overseer Wrex', 'Lady Illucia Barov', 'King Op', 'Time-Lost Battalion',
                                                 'Sonya Darkhallow'}, (k, v.get('npcs_scan'))
    # the new Forever dungeons: the game's own order and encounters from the client table (DungeonEncounter of
    # build 1.60.1.70888, D-101), no hand order and no order of AllTheThings any more
    drowned = c['drowned']
    assert 'order' not in by['drowned'] and drowned['inst'] == 2970 and drowned['lvl'] == 35
    assert drowned['order'] == ["Zul'Alai", "Var'Taka", 'Captain Dreadrise', 'Deathless Guardians', 'Primeval Elemental',
                                "Min'loth the Serpent"]
    assert drowned['enc'] == [3474, 3475, 3476, 3478, 3511, 3479]
    # Primeval Elemental: the first creature of encounter 3511 in AllTheThings (263886 since its commit 212110ee83, before 273738)
    assert drowned['npcs'] == [258905, 258924, 260042, 260213, 263886, 260243]
    for k, inst in (('kroldok', 3039), ('alcaz', 2994), ('blackmaw', 2974), ('shaper', 3001)):
        assert 'order_src' not in c[k] and c[k]['inst'] == inst and c[k]['lvl'], k
        assert all(npc > 0 for name, npc in zip(c[k]['order'], c[k]['npcs']) if name not in ('Overseer Wrex', 'King Op')), k
    assert c['alcaz']['order'][0] == 'Overseer Wrex' and c['alcaz']['enc'][0] == 3403
    assert c['shaper']['order'][6] == 'King Op' and c['shaper']['enc'][6] == 3504


# ---------------------------------------------------------------- a raid's bosses from its achievement (F-249)
def test_a_raid_takes_its_bosses_from_its_achievement():
    t, a = build_dungeons.achievement_bosses([WAGO_ACH])
    assert t == {'Achievement': 'Achievement.1.60.1.10.csv', 'CriteriaTree': 'CriteriaTree.1.60.1.10.csv',
                 'Criteria': 'Criteria.1.60.1.10.csv'}
    assert a['testpeak'] == {'order': ['First Guard', 'The Pair', 'Peak King'], 'enc': [4100, 4101, 4102],
                             'npcs': [9301, 0, 9300], 'inst': 5001}, \
        'two achievements join by name, the lowest id first; a kill names the NPC, an encounter the id; ' \
        'the instance of the statistic that names a boss'
    assert a['testhalls'] == {'order': ['Second Boss'], 'enc': [0], 'npcs': [9400]}, 'no statistic: no instance'
    assert build_dungeons.achievement_bosses([WAGO]) == ({}, {}), 'nothing without the three tables'
    facts_ = {'dungeons': [
        {'key': 'peak', 'name': 'Test Peak', 'kind': 'raid', 'size': 20},
        {'key': 'halls', 'name': 'Test Halls', 'kind': 'party'},
        {'key': 'own', 'name': 'Test Peak', 'kind': 'raid', 'aliases': [], 'inst': 77, 'order': ['Peak King']},
    ]}
    d = build_dungeons.client_facts(facts_, [WAGO, WAGO_ACH])['dungeons']
    assert d['peak'] == {'inst': 5001, 'order': ['First Guard', 'The Pair', 'Peak King'], 'enc': [4100, 4101, 4102],
                         'order_src': 'achievement', 'npcs': [9301, 0, 9300]}, \
        'no DungeonEncounter rows: the achievement\'s bosses, their encounters (all known) and NPCs, its instance'
    assert d['halls']['order'] == ['First Boss', 'Second Boss', 'Third Boss'] and d['halls']['enc'] == [10, 11, 12] \
        and d['halls']['npcs'] == [0, 9400, 0] and 'order_src' not in d['halls'], \
        "the client's order stays; the achievement's NPC fills its boss"
    assert d['own'] == {'npcs': [9300]}, "the facts' order and instance win; the NPC by name"
    # an encounter id missing: the order without enc (the run list counts a kill by its encounter id)
    t, a = build_dungeons.achievement_bosses([WAGO_ACH])
    facts_ = {'dungeons': [{'key': 'halls2', 'name': 'Test Halls', 'kind': 'raid', 'inst': 1}]}
    d = build_dungeons.client_facts(facts_, [WAGO_ACH])['dungeons']
    assert d['halls2'] == {'order': ['Second Boss'], 'order_src': 'achievement', 'npcs': [9400]}, d['halls2']
    merged = build_dungeons.merge(facts_, {'dungeons': d})[0]
    assert merged['order'] == ['Second Boss'] and 'enc' not in merged and merged['npcs'] == [9400]


def test_the_raids_have_their_bosses_from_the_client():
    """F-249: Hyjal Summit and the Barrow Deeps, from their achievements up to build 1.60.1.71346, since 1.60.1.71427 from
    the client's DungeonEncounter rows in the game's order; an NPC the achievement names under another boss name comes by
    the encounter id (Torment of the Sayaad, the achievement's Ravus and Darlissa)."""
    c = client()['dungeons']
    assert 'order_src' not in c['hyjal'] and 'order_src' not in c['barrow']
    assert c['hyjal']['inst'] == 2981 and c['barrow']['inst'] == 3052
    assert len(c['hyjal']['order']) == 13 and c['hyjal']['order'][-1] == 'The Wild King'
    assert c['hyjal']['enc'] == list(range(3337, 3350))
    assert c['barrow']['order'] == ['Chillhowl', 'Well of Sorrow', 'Amethrax', 'Khalith the Dreadspinner', 'Elder Tangleclaw',
                                    'Torment of the Sayaad', "Del'lynar Songwood", 'Sonya Darkhallow', 'Umbrinoth']
    assert c['barrow']['enc'] == [3491, 3483, 3484, 3489, 3486, 3485, 3487, 3490, 3488]
    # Torment of the Sayaad is the pair Ravus (259905) and Darlissa (259906); since AllTheThings 0350e3ff92 lists the pair's
    # loot under Darlissa, its boss_alias takes her NPC (tools/forever_dungeons.json, 2026-12-21)
    assert c['barrow']['npcs'][5] == 259906 and all(c['barrow']['npcs'][:8]) and c['barrow']['npcs'][8] == 259913
    # Ravus' loot is the pair's (D-263), and the elementals of the Council of Thorns are its boss, never trash
    assert [259905, 259906] in c['barrow']['also'] and [250082, 250080] in c['hyjal']['also']
    for v in c.values():
        assert all(n not in (v.get('npcs') or []) and lead in v['npcs'] for n, lead in v.get('also') or []), v
    # the one bonus boss (F-343, D-250): DungeonEncounter Flags bit 0x40, Umbrinoth alone in the whole client
    assert c['barrow']['bonus'] == ['Umbrinoth']
    assert [k for k, e in c.items() if e.get('bonus')] == ['barrow']
    line = build_dungeons.render(facts()).split('key = "barrow"')[1].split('\n')[0]
    assert 'bonus = { 3488 },' in line and 'final' not in line


def test_the_sunken_temple_is_a_dungeon():
    """F-183, D-115: one entry catches every spelling (the item data's and the client's AreaTable "The Temple of
    Atal'Hakkar", AllTheThings' "The Temple of Atal'hakkar", the client's map and LFGDungeons name "Sunken Temple");
    the client gives its level, instance and the eight encounters; every boss has its NPC (Shade of Eranikus by
    AllTheThings' spelling, the dragons by the creatures of its encounter Wardens of the Dream)."""
    es = entries()
    keys = [e['key'] for e in es]
    assert keys.index('mara') < keys.index('st') < keys.index('alcaz'), 'among the dungeons of its level'
    st = es[keys.index('st')]
    assert st['name'] == "The Temple of Atal'Hakkar" and st['kind'] == 'party' and st['src'] == 'repo'
    assert st['aliases'] == ["The Temple of Atal'hakkar", 'Sunken Temple'] and st['aliases_src'] == 'client:st'
    assert st['boss_alias'] == {'Shade of Eranikus': 'Shade of Erankikus'} and st['boss_alias_src'] == 'att:alias'
    assert '2026-11-12' in facts()['sources']['client:st']
    assert 'min' not in st and 'max' not in st and 'order' not in st, 'the range and the order come from the client'
    c = client()['dungeons']['st']
    assert c['inst'] == 109 and c['lfg'] == ['Sunken Temple'] and isinstance(c['lvl'], int) and c['lvl'] > 0
    assert len(c['order']) == len(c['enc']) == len(c['npcs']) == 8 and 'order_src' not in c
    assert {"Atal'alarion", 'Avatar of Hakkar', 'Shade of Eranikus', 'Hazzas', 'Morphaz', 'Weaver', 'Dreamscythe',
            "Jammal'an the Prophet"} == set(c['order'])
    npc = dict(zip(c['order'], c['npcs']))
    assert npc['Shade of Eranikus'] == 5709 and npc['Hazzas'] == 5722 and npc['Morphaz'] == 5719 and npc['Weaver'] == 5720
    assert all(n > 0 for n in c['npcs']) and 'npcs_scan' not in c
    text = build_dungeons.render(facts())
    assert '{ key = "st", name = "The Temple of Atal\'Hakkar", kind = "party", lvl = ' in text
    assert 'inst = 109' in text.split('key = "st"')[1].split('\n')[0]


# ---------------------------------------------------------------- the rare mobs of a dungeon (F-180, D-112)
def test_the_rares_of_a_dungeon_come_from_allthethings_and_are_never_a_boss():
    att = fake_att()
    att['npcs'].update({
        9301: {'name': 'Odd Rare', 'kinds': {'rare'}, 'inst': 10},
        9302: {'name': 'Spire Thing (Rare)', 'kinds': {'rare'}, 'inst': 10},
        # a rare that is a boss of the order (by its NPC id, and by its name), a rare also filed as a boss
        9001: {'name': 'First Boss', 'kinds': {'rare'}, 'inst': 10},
        9304: {'name': 'Second Boss', 'kinds': {'rare'}, 'inst': 10},
        9305: {'name': 'Both', 'kinds': {'rare', 'boss'}, 'inst': 10},
        # an old one, one of another instance, the wings of an instance of several dungeons
        9306: {'name': 'Gone', 'kinds': {'rare'}, 'inst': 10, 'old': True},
        9307: {'name': 'Elsewhere', 'kinds': {'rare'}, 'inst': 11},
        9308: {'name': 'Lower Rare', 'kinds': {'rare'}, 'inst': 12, 'wing': 'Lower'},
        9309: {'name': 'Upper Rare', 'kinds': {'rare'}, 'inst': 12, 'wing': 'Upper'},
        9310: {'name': 'No Wing', 'kinds': {'rare'}, 'inst': 12},
    })
    facts_ = {'dungeons': [
        {'key': 'halls', 'name': 'Test Halls', 'kind': 'party', 'boss_alias': {'Third Boss': 'Third Boss the Long'}},
        {'key': 'lower', 'name': 'Lower Test', 'kind': 'party', 'part': 'Test Raid', 'att_wing': 'Lower'},
        {'key': 'raid', 'name': 'Test Raid', 'kind': 'raid', 'inst': 4003},
    ]}
    c = build_dungeons.client_facts(facts_, [WAGO], att)
    d = c['dungeons']
    assert d['halls']['rares'] == [[9301, 'Odd Rare'], [9302, 'Spire Thing']], d['halls'].get('rares')
    assert d['lower']['rares'] == [[9308, 'Lower Rare']], 'only the rares of its wing'
    assert d['raid']['rares'] == [[9308, 'Lower Rare'], [9309, 'Upper Rare'], [9310, 'No Wing']], 'one dungeon: every rare'
    assert 'rares' not in d.get('new', {}), 'no rares: no field'
    text = build_dungeons.render({'checked': 'x', 'dungeons': facts_['dungeons']}, c, {})
    assert 'rares = { { 9301, "Odd Rare" }, { 9302, "Spire Thing" } }' in text
    # without ATT no rares
    assert 'rares' not in build_dungeons.client_facts(facts_, [WAGO])['dungeons'].get('halls', {})


def test_the_rares_in_the_generated_facts_have_their_form():
    """Only the form: the list may grow with the next data build."""
    for k, v in client()['dungeons'].items():
        for r in v.get('rares') or []:
            assert isinstance(r, list) and len(r) == 2 and isinstance(r[0], int) and r[0] > 0, (k, r)
            assert isinstance(r[1], str) and r[1] and '(Rare)' not in r[1], (k, r)
            assert r[0] not in (v.get('npcs') or []), (k, r)


def test_learned_rares_join_the_archive_and_the_dungeons_rares(tmp_path):
    """F-235: the rares the addon learned (AmisiaDB.rares) join tools/rare_obs.json for good and the dungeon's
    rares after AllTheThings': never a boss of the order, never twice, the English scan name first, bad
    entries left out."""
    arch = tmp_path / 'rare_obs.json'
    db1 = {'rares': {'v': 1, 'list': {
        'deadmines': {599: {'n': "Marisa du'Paige", 't': 1}, 99002: {'n': 'Gelernter Rarer', 't': 2},
                      644: {'n': "Rhahk'Zor", 't': 3}, 99005: {'n': 'bad|name', 't': 4}},
        'bad key': {99006: {'n': 'x', 't': 1}},
        'thanes': {99007: {'n': 'Thanrarer', 't': 5}}}}}
    learned = build_dungeons.learned_rares([db1], str(arch))
    assert learned == {'deadmines': {599: "Marisa du'Paige", 99002: 'Gelernter Rarer', 644: "Rhahk'Zor"},
                       'thanes': {99007: 'Thanrarer'}}
    saved = json.loads(arch.read_text(encoding='utf-8'))
    assert saved['rares']['deadmines']['99002'] == 'Gelernter Rarer'
    # kept for good: a later file without them keeps them, the first name stays
    db2 = {'rares': {'v': 1, 'list': {'deadmines': {99002: {'n': 'Anderer Name', 't': 9}}}}}
    assert build_dungeons.learned_rares([db2, {}], str(arch)) == learned
    dungeons = {'deadmines': {'npcs': [644, 0], 'rares': [[599, "Marisa du'Paige"]]}}
    scans = {'npcs': {'enUS': {99002: {'name': 'Learned Rare'}}}}
    added = build_dungeons.add_learned_rares(dungeons, {'deadmines', 'thanes'}, learned, scans)
    assert dungeons['deadmines']['rares'] == [[599, "Marisa du'Paige"], [99002, 'Learned Rare']]
    assert dungeons['thanes']['rares'] == [[99007, 'Thanrarer']]
    assert added == [('deadmines', 99002, 'Learned Rare'), ('thanes', 99007, 'Thanrarer')]
    # a key the facts do not know gets nothing
    assert build_dungeons.add_learned_rares({}, set(), learned) == []


def test_learned_rares_skip_the_other_wings_rares_and_bosses_and_unknown_names(tmp_path):
    """A map of several dungeons (D-106): a learned NPC that is a rare or boss of another dungeon of the same
    map stays out (seen while the addon guessed the wing); the client's "Unknown" is never a name, not even
    one archived before."""
    arch = tmp_path / 'rare_obs.json'
    arch.write_text(json.dumps({'v': 1, 'rares': {'lbrs': {'99020': 'Unbekannt', '99021': 'Alter Rarer'}}}),
                    encoding='utf-8')
    db = {'rares': {'v': 1, 'list': {'lbrs': {10509: {'n': 'Jed Runenblick', 't': 1}, 10363: {'n': 'Drakkisath', 't': 2},
                                              99022: {'n': 'Unknown', 't': 3}, 99010: {'n': 'Rarer der Spitze', 't': 4}}}}}
    learned = build_dungeons.learned_rares([db], str(arch))
    assert learned == {'lbrs': {99021: 'Alter Rarer', 10509: 'Jed Runenblick', 10363: 'Drakkisath',
                                99010: 'Rarer der Spitze'}}
    dungeons = {'lbrs': {'inst': 229, 'npcs': [9196], 'rares': [[9217, 'Spirestone Lord Magus']]},
                'ubrs': {'inst': 229, 'npcs': [10363], 'rares': [[10509, 'Jed Runewatcher']]},
                'deadmines': {'inst': 36, 'npcs': [644], 'rares': []}}
    added = build_dungeons.add_learned_rares(dungeons, {'lbrs': 229, 'ubrs': 229, 'deadmines': 36}, learned)
    assert added == [('lbrs', 99010, 'Rarer der Spitze'), ('lbrs', 99021, 'Alter Rarer')]
    assert dungeons['ubrs']['rares'] == [[10509, 'Jed Runewatcher']]
    # another map's rare is no reason: the same NPC learned in the Deadmines is kept there
    added = build_dungeons.add_learned_rares(dungeons, {'lbrs': 229, 'ubrs': 229, 'deadmines': 36},
                                             {'deadmines': {10509: 'Jed'}})
    assert added == [('deadmines', 10509, 'Jed')]


def test_observed_kill_names_fill_a_boss_npc_no_other_source_names(tmp_path):
    # D-193: Lady Illucia Barov stands in AllTheThings only in a crs list and the NPC scan never asked
    # 10502; the guild's observed kill names her, so the scan fallback finds her by the deDE encounter name
    drops = tmp_path / 'drop_obs.json'
    drops.write_text(json.dumps({'npc': {'10502': 'Lady Illucia Barov', '10505': 'Anders', 'x': 'kaputt'}}),
                     encoding='utf-8')
    scans = {'npcs': {'deDE': {10505: {'name': 'Instrukteurin Malicia', 'sub': '', 'rank': '', 'kind': ''}}}}
    assert build_dungeons.add_drop_names(scans, str(drops)) == 1
    assert scans['npcs']['deDE'][10505]['name'] == 'Instrukteurin Malicia', 'a scanned line wins'
    assert scans['npcs']['deDE'][10502]['name'] == 'Lady Illucia Barov'
    dungeons = {'scholo': {'order': ['Instructor Malicia', 'Lady Illucia Barov'], 'enc': [2803, 2806],
                           'npcs': [10505, 0]}}
    taken = build_dungeons.boss_npcs_from_scan(dungeons, scans, {'deDE': {2806: 'Lady Illucia Barov'}})
    assert taken == [('scholo', 'Lady Illucia Barov', 10502)] and dungeons['scholo']['npcs'] == [10505, 10502]
    assert build_dungeons.add_drop_names({}, str(tmp_path / 'none.json')) == 0, 'no archive: nothing'


def test_every_boss_of_the_committed_facts_has_its_npc():
    # the round portraits show a boss by its NPC (D-193): every boss of a released dungeon names one;
    # raids before their release (encrypted in the client) and group encounters may lack it
    with open(os.path.join(TOOLS, 'forever_dungeons_client.json'), encoding='utf-8') as fh:
        client = json.load(fh)['dungeons']
    # Umbrinoth (Barrow Deeps, encounter 3488) has NPC 259913 from AllTheThings since 0350e3ff92 (F-347)
    allowed = {('hyjal', 'Time-Lost Battalion')}
    missing = [(k, n) for k, rec in client.items() for n, npc in zip(rec.get('order') or [], rec.get('npcs') or [])
               if npc == 0 and (k, n) not in allowed]
    assert missing == [], missing


def test_a_boss_the_client_knows_no_creature_of_shows_another_of_its_encounter():
    # D-222: Council of Thorns is Basaltus (250080), whose NPC the scan asked for and got nothing; the portrait shows
    # the first other creature of the encounter the scan names (Elder Sendariel), a helper creature never first
    encs = [(3347, 'council', [250080, 250090, 250082, 250084], None), (3349, 'wild', [250079], None)]
    scans = {'npcs': {'deDE': {250082: {'name': 'Ältester Sendariel'}, 250079: {'name': 'Valdrus Schwarzdorn'},
                               250090: {'name': 'Thorn Trigger'}}},
             'npc_empty': {'deDE': {250080, 250084}}}
    assert build_dungeons.stand_ins([250080, 250079, 0], encs, scans) == [250082, 0, 0]
    # an NPC the scan has not asked for yet keeps its own portrait; so does one without other creatures
    assert build_dungeons.stand_ins([250080], encs, {'npcs': scans['npcs'], 'npc_empty': {}}) == [0]
    assert build_dungeons.stand_ins([250084], [(1, 'x', [250084], None)], scans) == [0]
    # the committed data: since the scan of 2026-12-15 (build 1.60.1.71427) the client names Basaltus (250080), so the
    # council shows its own portrait and needs no stand-in any more
    with open(CLIENT, encoding='utf-8') as fh:
        hyjal = json.load(fh)['dungeons']['hyjal']
    face = dict(zip(hyjal['order'], hyjal.get('faces') or []))
    assert not face.get('Council of Thorns') and not face.get('The Wild King'), face


def test_learned_coins_join_the_archive_and_the_dungeons_coins(tmp_path):
    """F-265, D-196: the currencies the addon learned in dungeons (AmisiaDB.coins) join tools/coin_obs.json for good
    (the first name stays, bad keys, ids and names left out) and the dungeon's coins, never one twice; the render
    writes them as coins = { { id, name } }."""
    arch = tmp_path / 'coin_obs.json'
    db1 = {'coins': {'v': 1, 'list': {
        'deadmines': {3001: {'n': 'Angelaufener Lorenhallreal', 't': 1}, 0: {'n': 'x', 't': 1},
                      3002: {'n': 'bad|name', 't': 2}, 3003: 'kaputt'},
        'bad key': {3004: {'n': 'x', 't': 1}}}}}
    learned = build_dungeons.learned_coins([db1], str(arch))
    assert learned == {'deadmines': {3001: 'Angelaufener Lorenhallreal'}}
    assert json.loads(arch.read_text(encoding='utf-8'))['coins']['deadmines']['3001'] == 'Angelaufener Lorenhallreal'
    db2 = {'coins': {'v': 1, 'list': {'deadmines': {3001: {'n': 'Anderer Name', 't': 9}}, 'wc': {3005: {'n': 'Splitter', 't': 3}}}}}
    learned = build_dungeons.learned_coins([db2, {}], str(arch))
    assert learned == {'deadmines': {3001: 'Angelaufener Lorenhallreal'}, 'wc': {3005: 'Splitter'}}
    dungeons = {'deadmines': {'coins': [[3001, 'Angelaufener Lorenhallreal']]}}
    added = build_dungeons.add_learned_coins(dungeons, {'deadmines', 'wc'}, learned)
    assert added == [('wc', 3005, 'Splitter')]
    assert dungeons['deadmines']['coins'] == [[3001, 'Angelaufener Lorenhallreal']] and dungeons['wc']['coins'] == [[3005, 'Splitter']]
    assert build_dungeons.add_learned_coins({}, set(), learned) == []
    facts = {'checked': '2026-12-04', 'dungeons': [{'key': 'wc', 'name': 'Wailing Caverns', 'kind': 'party'}]}
    text = build_dungeons.render(facts, {'dungeons': {'wc': {'coins': [[3005, 'Splitter']]}}}, {})
    assert 'coins = { { 3005, "Splitter" } }' in text, text


# --- the keys' steps (F-266, D-199): QuestieDB's places through tools/questie_data.py places()

QUESTIE_KEYS = os.path.join(HERE, 'fixtures', 'questiedb_keys')
# the fixture's areas on uiMaps (questie_data.area_zones of the client tables) and Gnomeregan's area
ZONES = {1519: 1453, 1537: 1455, 28: 1422, 440: 1446, 490: 1449}
AREA_DUNGEON = {721: 'gnomer'}


def key_doc():
    step = lambda q, d, **kw: dict(kind='quest', quest=q, desc=d, **kw)   # noqa: E731
    return {
        'scholo': [{'item': 13704, 'name': 'Skeleton Key', 'need': 'required', 'why': 'door', 'opens': 'scholo.door',
                    'stepsA': [step([5066, 5090], 'scholo.callA'), step(5092, 'scholo.clear'), step(5801, 'scholo.plume'),
                               dict(kind='action', title='scholo.forgeT', desc='scholo.forge', object=4004, item=14645),
                               step(5505, 'scholo.key')],
                    'stepsH': [step(5096, 'scholo.diversions')], 'src': 's', 'note': 'n'}],
        'gnomer': [{'item': 6893, 'name': 'Workshop Key', 'need': 'optional', 'why': 'door', 'opens': 'gnomer.door',
                    'steps': [dict(kind='action', title='gnomer.bossT', desc='gnomer.boss', npc=6235, item=6893)],
                    'src': 's', 'note': 'n'}],
        'onyxia': [{'item': 16309, 'name': 'Drakefire Amulet', 'need': 'required', 'why': 'attune', 'opens': 'ony.lair',
                    'steps': [dict(kind='action', title='x.t', desc='x.d', map=1453, x=12.5, y=40, src='ingame:2026-12-05')],
                    'src': 's', 'note': 'n'}],
    }


KEY_FACTS = {'checked': 'x', 'dungeons': [{'key': 'gnomer', 'name': 'Gnomeregan', 'kind': 'party'},
                                          {'key': 'scholo', 'name': 'Scholomance', 'kind': 'party'},
                                          {'key': 'onyxia', 'name': "Onyxia's Lair", 'kind': 'raid'}]}


def access_of(keys):
    import questie_data
    q = questie_data.places(QUESTIE_KEYS, *build_dungeons.key_ids(keys))
    return build_dungeons.access_block(keys, q, ZONES, AREA_DUNGEON)


def test_the_steps_with_givers_and_places_from_questiedb():
    pytest.importorskip('lupa.lua51')
    keys = key_doc()
    assert build_dungeons.check_keys(keys, KEY_FACTS) == []
    access = access_of(keys)
    assert build_dungeons.check_access(keys, access) == []
    assert access['quests']['5092'] == {'name': 'Clear the Way', 'faction': 'A', 'pre': [5066, 5090], 'preGroup': [],
                                        'giver': 'Commander Ashlam Valorfist', 'points': '1422:4270:8403'}
    assert access['npcs']['6235'] == {'name': 'Electrocutioner 6000', 'inside': 'gnomer'}, 'a spawn -1/-1: the dungeon'
    text = build_dungeons.render(KEY_FACTS, {'dungeons': {}, 'access': access}, keys)
    # one of several quests as alt, a quest with its giver and points, an action at its object
    assert ('stepsA = { { k = "q", alt = { { q = 5066, t = "A Call to Arms: The Plaguelands!", g = "Crier Goodman", '
            'p = "1453:5639:7409" }, { q = 5090, t = "A Call to Arms: The Plaguelands!", g = "Courier Hammerfall", '
            'p = "1455:5592:8139" } }, d = "scholo.callA" }, { k = "q", q = 5092, t = "Clear the Way", '
            'g = "Commander Ashlam Valorfist", p = "1422:4270:8403", d = "scholo.clear" }') in text
    assert ('{ k = "a", t = "scholo.forgeT", g = "Fire Plume Ridge Lava Lake", p = "1449:4886:4701", i = 14645, '
            'd = "scholo.forge" }') in text
    # inside a dungeon: no points, the dungeon; an attunement: one = false; hand coordinates as points
    assert ('keys = { { item = 6893, need = "optional", why = "door", opens = "gnomer.door", one = true, steps = { { k = "a", '
            't = "gnomer.bossT", g = "Electrocutioner 6000", inside = "gnomer", i = 6893, d = "gnomer.boss" } } } }') in text
    assert 'one = false, steps = { { k = "a", t = "x.t", p = "1453:1250:4000", d = "x.d" } }' in text
    assert 'QuestieDB' in text.split('local _, ns')[0], 'the header names QuestieDB'


def test_places_players_saw_in_forever_stand_over_questiedb_and_credit_their_source():
    """D-201 (F-268 part B): EG Link's positions (else ForeverDB's NPCs seen in Forever) place a step's NPC, object or
    giver over QuestieDB's spawn; a place measured by hand still wins; the header then carries their credits."""
    pytest.importorskip('lupa.lua51')
    import open_world
    keys = key_doc()
    import questie_data
    q = questie_data.places(QUESTIE_KEYS, *build_dungeons.key_ids(keys))
    cache = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fixtures', 'open_world')
    forever = open_world.npc_places(cache)
    forever[('npc', 2198)] = (1453, 62.6, 72.5, 'f')
    access = build_dungeons.access_block(keys, q, ZONES, AREA_DUNGEON, forever)
    assert access['objects']['4004'] == {'name': 'Fire Plume Ridge Lava Lake', 'points': '1449:5000:4700', 'src': 'e'}
    assert access['npcs']['10877']['points'] == '1455:2870:2140' and access['npcs']['10877']['src'] == 'e'
    assert access['npcs']['6235'] == {'name': 'Electrocutioner 6000', 'inside': 'gnomer'}, 'nobody saw it: QuestieDB'
    assert build_dungeons.check_access(keys, access) == []
    access['open'] = {'foreverdb': open_world.foreverdb_credit(cache), 'eglink_credit': open_world.EGLINK_CREDIT}
    text = build_dungeons.render(KEY_FACTS, {'dungeons': {}, 'access': access}, keys)
    assert 'g = "Crier Goodman", p = "1453:6260:7250"' in text, 'a giver at the place ForeverDB saw'
    assert 'g = "Fire Plume Ridge Lava Lake", p = "1449:5000:4700"' in text
    assert 'p = "1453:1250:4000"' in text, 'the hand measurement stays'
    head = text.split('local _, ns')[0]
    assert '-- Data: ForeverDB.net (https://foreverdb.net)' in head and 'Data from Efficient Games' in head
    assert 'LICENSES/THIRD-PARTY.md' in head
    # without places from the open sources no credit
    plain = build_dungeons.render(KEY_FACTS, {'dungeons': {}, 'access': access_of(keys)}, keys)
    assert 'ForeverDB' not in plain and 'Efficient Games' not in plain


def test_without_the_cache_the_steps_keep_their_form(tmp_path, capsys):
    import questie_data
    assert questie_data.places(str(tmp_path), [5092]) is None
    assert 'build.py questie' in capsys.readouterr().err
    text = build_dungeons.render(KEY_FACTS, {'dungeons': {}}, key_doc())
    assert '{ k = "q", q = 5092, d = "scholo.clear" }' in text and 'Crier Goodman' not in text
    assert '{ k = "q", alt = { { q = 5066 }, { q = 5090 } }, d = "scholo.callA" }' in text


def test_a_broken_chain_or_a_wrong_faction_stops_the_build():
    pytest.importorskip('lupa.lua51')
    keys = key_doc()
    steps = keys['scholo'][0]['stepsA']
    steps[1], steps[2] = steps[2], steps[1]      # Fire Plume Forged before Clear the Way
    keys['scholo'][0]['stepsH'] = [steps[2]] + keys['scholo'][0]['stepsH']   # an Alliance quest in the Horde's list
    keys['gnomer'][0]['steps'][0]['npc'] = 999999
    bad = build_dungeons.check_access(keys, access_of(keys))
    assert any('quest 5801 has no pre-quest before it' in b for b in bad), bad
    assert any('quest 5092 is A in stepsH' in b for b in bad), bad
    assert any('NPC 999999 not in QuestieDB' in b for b in bad), bad


def test_the_form_of_the_steps():
    keys = key_doc()
    keys['gnomer'][0]['quests'] = [1]
    keys['scholo'][0]['stepsA'][3].pop('title')
    keys['onyxia'][0]['steps'][0].pop('src')
    keys['scholo'][0]['stepsH'][0]['inside'] = 'nowhere'
    bad = build_dungeons.check_keys(keys, KEY_FACTS)
    assert any("unknown fields ['quests']" in b for b in bad), bad
    assert any('an action needs a title' in b for b in bad), bad
    assert any('hand coordinates only with src' in b for b in bad), bad
    assert any("inside: a dungeon key of the facts, not 'nowhere'" in b for b in bad), bad
    with pytest.raises(ValueError):
        build_dungeons.render(KEY_FACTS, {'dungeons': {}}, keys)
