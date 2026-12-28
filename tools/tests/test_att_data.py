"""tools/att_data.py: the shared reader of AllTheThings' Forever data (MIT) for build_gear.py,
build_map.py and build_dungeonquests.py. Runs on the hand-made fixture in tools/tests/fixtures/att
(the builder language, no real data): the sandbox, the preprocessor, timelines, quests, NPCs, drops,
vendors, zone drops, world drops, PvP gear, crafted items, the item export and the instance map ids."""
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import att_data  # noqa: E402

FIXTURE = os.path.join(HERE, 'fixtures', 'att')


@pytest.fixture(scope='module')
def db():
    return att_data.load(FIXTURE)


def test_the_sandbox_has_no_io_os_load_or_python(tmp_path):
    lua, S = att_data.sandbox()
    for name in ('io', 'os', 'python', 'require', 'loadstring', 'load', 'dofile', 'debug', 'package'):
        assert lua.eval(name) is None, name
    target = tmp_path / 'touched'
    # inside a data file "io" is only a stand-in: the call records nothing and touches nothing
    assert S.run('local f = io.open(%r, "w"); f:write("x")' % str(target), 'evil.lua', S.new()) is None
    assert not target.exists()


def test_preprocessor_keeps_the_forever_branches():
    src = '\n'.join(['a', '-- #if SEASON_OF_DISCOVERY', 'sod', '-- #elseif AFTER CATA', 'cata', '-- #else', 'forever',
                     '-- #endif', '-- #if BEFORE 4.0.3', 'classic', '-- #endif', '-- #if NOT ANYCLASSIC', 'retail',
                     '-- #endif', '-- #if AFTER 1.13.5 AND CAMELOT', 'both', '-- #endif'])
    out = att_data.preprocess(src).split('\n')
    assert len(out) == len(src.split('\n')), 'line numbers stay'
    assert [x for x in out if x] == ['a', 'forever', 'classic', 'both']
    assert att_data.pp_true('ANYCLASSIC') and not att_data.pp_true('TBC') and att_data.pp_true('BEFORE WRATH')
    assert att_data.pp_true('SEASON_OF_DISCOVERY OR FOREVER') and not att_data.pp_true('SEASON_OF_DISCOVERY')


def test_nothing_failed_and_the_commit(db):
    assert db['errors'] == {}
    assert db['files'][0].startswith('dungeons & raids/'), 'the Forever dungeon files first'
    assert any(f.startswith('zzOLD/') for f in db['files'])


def test_quests_from_a_zone_file(db):
    q = db['quests'][71001]
    assert q['name'] == 'Boar Trouble' and q['giver'] == 'Farmer Fixture' and q['givers'] == [81001]
    assert q['faction'] == 'A', 'Human and Dwarf'
    assert q['classes'] == 1 | 2, 'warrior and paladin as class bits'
    assert q['minLevel'] == 6 and q['zone'] == 1426 and q['points'] == [(1426, 4000, 6000)]
    assert q['rewards'] == [61001, 61002, 61003], 'the rewards and what a container holds, not the objective item'
    assert 71002 not in db['quests'], 'added with Cataclysm: not in Forever'
    assert 71003 not in db['quests'], 'the Season of Discovery branch is preprocessed away'
    q = db['quests'][71004]
    assert q['objects'] == [91001] and q['points'] == [(1426, 1000, 1000), (1455, 2000, 2000)], 'a bare map constant too'


def test_dungeon_quests_and_the_old_copy(db):
    q = db['quests'][70001]
    assert q['inst'] == 9001 and not q['old'] and q['minLevel'] == 10, 'the Forever record wins over the zzOLD copy'
    assert db['quests'][70002]['inside'], 'a giver on the dungeon map stands inside'
    assert db['quests'][70003]['startItem'] and db['quests'][70003]['rewards'] == [60003]


def test_npcs(db):
    n = db['npcs']
    assert n[81001]['title'] == 'Farmer' and n[81001]['points'] == [(1426, 4000, 6000)], 'a giver stands where the quest starts'
    assert n[81002]['kinds'] == {'rare'} and len(n[81002]['points']) == 2
    assert n[81003]['kinds'] == {'vendor'} and n[81003]['faction'] == 'H' and n[81003]['title'] == 'Armorer'
    assert n[81003]['points'] == [(1426, 5000, 4000)], 'the old zone file does not add its points'
    assert n[81006]['kinds'] == {'boss'} and n[81006]['inst'] == 9003 and n[81006]['old']
    assert n[81007]['name'] == 'Encounter Boss', 'an encounter boss named by its encounter'
    assert n[81004]['name'] == 'Gnoll Brute' and n[81004]['kinds'] == {'mob'}, 'a mob only a drop names'


def test_drops_vendors_and_the_rest(db):
    assert (60200, 80100, 'boss', 9001, 9101, False, 'Boss') in db['drops']
    assert (61004, 81002, 'rare', None, 1426, False, None) in db['drops']
    assert (61013, 81007, 'boss', 9003, 9102, True, 'Encounter Boss') in db['drops']
    assert (61006, [81004], None, 1426, False) in db['zone_drops'] and (61007, [], None, 1426, False) in db['zone_drops']
    assert (61011, [81005], 9003, 9102, True) in db['zone_drops']
    assert db['sold'] == [(61005, 81003, False), (61014, 81003, True)]
    assert db['world'] == [61015] and db['pvp'] == [(61016, 'A')] and db['crafted'] == [(61017, 'tailoring')]


def test_gathered_items_with_their_zones(db):
    g = db['gathered']
    # the ore under its node: the node's zone; the gem: its own zones and its provider node's
    assert g[61018] == {'skill': 'mining', 'maps': [1426]}
    assert g[61019]['skill'] == 'mining' and sorted(g[61019]['maps']) == [1426, 1455]
    assert g[61020] == {'skill': 'herbalism', 'maps': []}
    assert all(item not in g for item, _ in db['crafted']), 'gathered items are not crafted'


def test_gathered_items_of_the_profession_files():
    """AllTheThings' commit 212110ee83 (2026-12-15) moved the gathering objects into professions/<profession>.lua:
    profession(MINING, {...}) with the veins' items as sym = gather(...). Their items are gathered in the zones of
    every object that gives them; an item of another profession's file counts as nothing (no crafted item)."""
    db = att_data.load(os.path.join(HERE, 'fixtures', 'att_gather'))
    assert db['errors'] == {}
    g = db['gathered']
    assert g[64001] == {'skill': 'mining', 'maps': [1460, 1461]}
    assert g[64002] == {'skill': 'mining', 'maps': [1460, 1461]}
    assert 64003 not in g and all(item != 64003 for item, _ in db['crafted'])


def test_instances_and_their_map_ids(db):
    i = db['instances']
    assert i[9001]['name'] == 'Test Halls' and i[9001]['area'] == 99001 and i[9001]['mapID'] == 4001
    assert i[9003]['mapID'] == 4002, 'the first assignment of a uiMap'
    assert i[9003]['points'] == [(1426, 7000, 2000)] and i[9003]['old']
    assert i[9002]['mapID'] is None


def test_the_item_export(db):
    it = db['items']
    assert it[61001] == {'name': 'Boar Hide Belt', 'q': 2, 'ilvl': 10, 'min': 5, 'classID': 4, 'subclassID': 2,
                         'equipLoc': 'INVTYPE_WAIST', 'icon': '', 'bind': 1, 'classes': 0, 'skill': 0, 'stats': ''}
    assert it[61005]['classes'] == 1 | 2 and it[61006]['equipLoc'] == 'INVTYPE_2HWEAPON'
    assert db['item_names'][61017] == 'Woven Robe'


def test_what_a_refresh_keeps():
    assert att_data.kept('zones/kalimdor/durotar.lua') and att_data.kept('zzOLD/02 - Outdoor Zones/x.lua')
    assert att_data.kept('.config/exports/ItemDB.lua') and att_data.kept('.config/.wago/UiMapAssignment.1.60.1.70170.csv')
    assert not att_data.kept('.config/.wago/Item.1.60.1.70170.csv') and not att_data.kept('holidays/x.lua')
    assert not att_data.kept('zzOLD/10 - Professions/x.lua') and not att_data.kept('00 - Missing DB/MissingItems.txt')


def test_class_race_profession_and_flags(db):
    q = db['quests']
    assert q[72001]['classes'] == 1 << 2 and q[72001]['races'] == 1 << 3 and q[72001]['faction'] == 'A', 'a night elf hunter'
    assert q[72002]['pre'] == [72001] and q[72002]['rewards'] == [61090, 61098]
    assert q[72003]['skill'] == 171 and q[72003]['races'] == 0 and q[72003]['faction'] == 'A', 'ALCHEMY by name'
    assert q[72004]['breadcrumb'] and q[72004]['repeatable'] and q[72004]['races'] == 0, 'all Alliance races are no race limit'
    assert q[72005]['alt'] == [72006] and q[72005]['skill'] == 164 and not q[72005]['breadcrumb']
    assert q[71001]['races'] == 1 | 4, 'Human and Dwarf'
    assert q[72100]['old'] and q[72100]['skill'] == 164 and q[72100]['minLevel'] == 20
    assert q[71001]['skill'] == 0 and not q[71001]['repeatable']
    assert q[72007]['pre'] == [72005, 72006] and q[72007]['sqreq'] == 1, 'any one of the two'
    assert q[72002]['sqreq'] == 0, 'without sourceQuestNumRequired every pre-quest counts'


def test_names_from_comments():
    src = ('q(5, {\t-- A Quest -- note\n\t["qg"] = 7,\t-- Giver <Title>\n\tcrs = {\n\t\t8,\t-- Mob\n\t},\n'
           'i(9),\t-- Sword [Classic] / New Name [CATA+]\nn(10, {\t-- Vendor (PET!)\n')
    names = att_data.comment_names(src)
    assert names[('q', 5)] == ('A Quest', None) and names[('n', 7)] == ('Giver', 'Title')
    assert names[('n', 8)] == ('Mob', None) and names[('i', 9)] == ('Sword', None) and names[('n', 10)] == ('Vendor', None)


# hand-made client tables in the shape of wago.tools downloads (<Table>.<build>.csv), not real data
WAGO = os.path.join(HERE, 'fixtures', 'wago')


def test_a_client_table_by_its_download_name(tmp_path):
    assert os.path.basename(att_data.wago_csv(WAGO, 'AreaTable')) == 'AreaTable.1.60.1.10.csv', 'the newest build, by number'
    assert att_data.wago_csv(WAGO, 'HolidayNames') is None, 'a localised table is another table'
    assert att_data.wago_csv(WAGO, 'Map') is None and att_data.wago_csv(str(tmp_path / 'none'), 'AreaTable') is None
    (tmp_path / 'ItemSparse.csv').write_text('ID\n1\n', encoding='utf-8')
    assert att_data.wago_csv(str(tmp_path), 'ItemSparse').endswith('ItemSparse.csv'), 'the plain name too'
    (tmp_path / 'ItemSparse.1.60.1.70235.csv').write_text('ID\n2\n', encoding='utf-8')
    assert att_data.wago_csv(str(tmp_path), 'ItemSparse').endswith('ItemSparse.1.60.1.70235.csv'), 'a build beats none'
    assert [r['ID'] for r in att_data.wago_rows('ItemSparse', None, str(tmp_path))] == ['2']


def test_instance_ids_from_the_area_table():
    by_area, by_name = att_data.read_area_instances(WAGO)
    assert by_area == {99001: 4777, 99002: 4003, 99003: 4003, 99011: 4100, 99012: 4101, 99020: 4020}, 'no open-world area'
    assert by_name == {'testhalls': 4777, 'testraid': 4003, 'testwing': 4020}, \
        'top areas only, a name on two maps left out, a leading "The" ignored'
    # the uiMap first, then the area, then the name (ATT's own spelling or the client's)
    assert att_data.instance_map_id([9101], 99001, ['Test Halls'], {9101: 4001}, (by_area, by_name)) == 4001
    assert att_data.instance_map_id([], 99003, ['Nothing'], {}, (by_area, by_name)) == 4003
    assert att_data.instance_map_id([], 99010, ['The Test Raid'], {}, (by_area, by_name)) == 4003, 'an outdoor area: by name'
    assert att_data.instance_map_id([], None, ['Westfall'], {}, (by_area, by_name)) is None


def test_load_takes_the_area_table_of_the_download():
    db = att_data.load(FIXTURE, items=False, wago=WAGO)
    i = db['instances']
    assert i[9001]['mapID'] == 4001, 'UiMapAssignment wins over the area'
    assert i[9002]['mapID'] == 4003, 'an instance without uiMap and area: by its name'
    assert i[9003]['mapID'] == 4002


def test_a_refresh_keeps_the_area_and_tuning_tables():
    assert att_data.kept('.config/.wago/AreaTable.1.60.1.70170.csv') and att_data.kept('.config/.wago/ContentTuning.1.60.1.70170.csv')
    assert not att_data.kept('.config/.wago/AreaTableX.1.60.1.70170.csv')


def test_expansion_features_quest_givers_of_a_header_and_quest_maps():
    db = att_data.load(FIXTURE, items=False, dirs=('expansion features',))
    assert db['errors'] == {} and db['files'] == ['expansion features/library books.lua']
    q = db['quests']
    assert q[78501]['name'] == 'A Dusty Tome' and q[78501]['givers'] == [81501, 81502], 'aqd and hqd give every quest below'
    assert q[78501]['startItem'] and q[78501]['startItems'] == [69501] and q[78501]['rewards'] == [69500]
    assert q[78501]['maps'] == [1426] and q[78503]['startItems'] == []
    assert q[78502]['faction'] == 'A' and q[78502]['maps'] == [1455, 1426], 'a map constant or a number'
    assert q[78503]['pre'] == [78501, 78502] and q[78503]['sqreq'] == 2 and q[78503]['minLevel'] == 20
    n = db['npcs']
    assert n[81501]['name'] == 'Fixture Librarian' and n[81501]['title'] == 'Librarian'
    assert n[81501]['faction'] == 'A' and n[81501]['points'] == [(1455, 4900, 8640)]
    assert n[81502]['faction'] == 'H' and n[81502]['points'] == [(1426, 7360, 3300)]


def test_the_default_folders_leave_expansion_features_out(db):
    assert not any(f.startswith('expansion features/') for f in db['files'])
    assert 78501 not in db['quests']
    assert att_data.kept('expansion features/library books.lua')


def test_map_constants_of_the_newer_file_fill_the_shared_map():
    # since October 2026 the file keeps its constants in a local _MAP and copies them into MAP
    src = ('local _MAP = setmetatable({ TEST_TOWN = 1453; }, { __index = function(t, k) error("x") end });\n'
           'for k, v in pairs(_MAP) do _G[k] = v; MAP[k] = v end\n')
    lua, S = att_data.sandbox()
    S.maps(src)
    assert dict(S.mapNames()) == {'TEST_TOWN': 1453}


def test_flight_paths_with_their_flight_master(db):
    f = db['flights']
    assert f[9001] == {'place': 'Hill Rest, Test Hills', 'npc': 80901, 'name': 'Wing Master', 'points': [(1426, 2050, 3025)],
                       'faction': 'A', 'file': 'zones/eastern kingdoms/dun morogh.lua', 'old': False}
    assert f[9002]['npc'] is None and f[9002]['faction'] == '', 'a path without its flight master, both factions'
    assert att_data.empty_db()['flights'] == {}


# ---------------------------------------------------------------- the form since November 2026
# tools/tests/fixtures/att_new (hand-made, no real data): instanceroot(), zoneTextAreaID, plain keys,
# the race lists of .config/constants/races.lua, maproot() with one map, the zzOLD folders gone
NEW = os.path.join(HERE, 'fixtures', 'att_new')


@pytest.fixture(scope='module')
def new():
    return att_data.load(NEW, items=False)


def test_instanceroot_and_its_quests(new):
    assert new['errors'] == {} and new['files'] == ['dungeons & raids/test keep.lua', 'zones/eastern kingdoms/test moor.lua']
    inst = new['instances'][9201]
    assert inst['name'] == 'Test Keep' and inst['area'] == 99201 and inst['maps'] == [9201] and not inst['old']
    assert inst['points'] == [(1427, 6150, 2250)] and inst['stem'] == 'test keep'
    q = new['quests']
    assert {i for i, r in q.items() if r['inst'] == 9201} == {73001, 73002, 73004, 73005, 73006, 73007, 73008}
    assert q[73002]['giver'] == 'Sir Moorhelm' and q[73002]['pre'] == [73003] and q[73003]['breadcrumb']


def test_race_lists_specializations_start_items_and_objects(new):
    q = new['quests']
    assert q[73002]['races'] == 1 | 4 and q[73002]['faction'] == 'A', 'ALLIANCE_PALADINS from races.lua: Human and Dwarf'
    assert q[73002]['skill'] == 164, 'a blacksmith specialization counts as Blacksmithing'
    assert q[73005]['faction'] == 'H' and q[73005]['races'] & 1 << 9, 'the Skyborne of the Horde are race 10 (F-391)'
    assert q[73101]['faction'] == 'H' and q[73101]['zone'] == 2521, 'maproot() naming its map once'
    # F-331: one race without a list, and a faction without one of its races
    assert q[73104]['faction'] == 'A' and q[73104]['races'] == 1 << 8, 'races = SKYBORNE_ALLIANCE: race 9 (F-391)'
    assert q[73105]['faction'] == 'H' and q[73105]['races'] == 2 | 16 | 128 | 512, 'exclude(TAUREN, HORDE_ONLY): the other four'
    assert q[73001]['startItem'] and q[73001]['startItems'] == [63001], 'qs: the item that starts the quest'
    assert not q[73006]['startItem'] and q[73006]['startItems'] == [], 'qi: an item the quest hands out, no start'
    assert q[73004]['objects'] == [93001] and new['object_names'] == {93001: 'Odd Altar'}
    assert new['item_names'][63001] == 'Torn Keep Note' and new['npc_names'][83002] == 'Sir Moorhelm'
    assert (63001, [83001], 9201, 9201, False) in new['zone_drops']
    assert new['npcs'][83003]['inst'] == 9201 and new['npcs'][83002]['points'] == [(1427, 4050, 6025)]
    assert att_data.empty_db()['npc_names'] == {} and att_data.empty_db()['object_names'] == {}


def test_the_items_a_quest_works_with(new, db):
    """F-173: a quest's own provider items, the items it hands out and its objectives' provider items
    (a providers list, an objective in a plain group), not a kill objective, a reward or a nested quest's."""
    q = new['quests']
    assert q[73102]['items'] == [63101, 63102, 63103, 63104, 63105], q[73102]['items']
    assert q[73103]['items'] == [63107], 'the nested quest keeps its own objective'
    assert q[73006]['items'] == [63005], 'qi: an item the quest hands out'
    assert q[73001]['items'] == [], 'qs (the start item) is no provider: the client table names start items'
    assert q[73101]['items'] == []
    assert db['quests'][71001]['items'] == [61008], 'the objective item, not the rewards'
    assert db['quests'][71001]['rewards'] == [61001, 61002, 61003]


def test_the_cache_folder_can_be_pointed_elsewhere(tmp_path):
    import subprocess
    code = 'import att_data; print(att_data.ATT_CACHE)'
    out = subprocess.run([sys.executable, '-c', code], capture_output=True, text=True, cwd=os.path.dirname(HERE),
                         env=dict(os.environ, AMISIA_ATT_CACHE=str(tmp_path)))
    assert out.stdout.strip() == str(tmp_path)
    env = {k: v for k, v in os.environ.items() if k != 'AMISIA_ATT_CACHE'}
    out = subprocess.run([sys.executable, '-c', code], capture_output=True, text=True, cwd=os.path.dirname(HERE), env=env)
    assert out.stdout.strip() == os.path.expanduser('~/addons/_cache/att')


# ---------------------------------------------------------------- the bosses of an instance (F-170, D-100)
def test_encounters_wings_and_their_creatures(new):
    enc = new['encounters']
    assert enc[3201] == {'name': 'Warden Grim', 'npcs': [83010], 'inst': 9201, 'wing': 'Inner Ward',
                         'file': 'dungeons & raids/test keep.lua', 'old': False}
    assert enc[3202]['npcs'] == [83011, 83012] and enc[3202]['name'] == 'Twin Guards', 'a group encounter lists all'
    assert new['npcs'][83003]['wing'] == 'Inner Ward', "inside the instance's own header"
    assert new['npcs'][83013].get('wing') is None, 'outside it no wing'
    # a quest under the header stands in its wing; a kill objective names its NPC (F-174, D-106)
    q = new['quests']
    assert q[73007]['wing'] == 'Inner Ward' and q[73007]['targets'] == []
    assert q[73008]['wing'] is None and q[73008]['targets'] == [83010], 'the objective\'s NPC, not the giver'
    assert q[73002]['targets'] == [] and q[73006]['targets'] == [], 'no kill objective: none'
    assert att_data.empty_db()['encounters'] == {}


def test_find_boss_by_encounter_name_npc_and_prefix(new):
    ix = att_data.boss_index(new)
    assert att_data.find_boss(ix, 9201, 'Whatever The Client Says', 3201) == (83010, 'enc', 'Inner Ward'), \
        "the client's encounter id: a renamed boss"
    assert att_data.find_boss(ix, 9201, 'Twin Guards') == (83011, 'encname', 'Inner Ward'), \
        'a group encounter stands for the creature ATT lists first'
    assert att_data.find_boss(ix, 9201, 'Keep Prisoner') == (83003, 'npc', 'Inner Ward')
    assert att_data.find_boss(ix, 9201, 'Kirtonos') == (83013, 'prefix', None), 'a boss whose name begins with it'
    assert new['npcs'][83013]['kinds'] == {'boss'}
    # an encounter id that names another boss of the order is no match (ATT's Classic ids are other ids)
    assert att_data.find_boss(ix, 9201, 'Twin Guards', 3201, others=['Warden Grim', 'Twin Guards'])[1] == 'encname'
    assert att_data.find_boss(ix, 9201, 'Nobody') == (None, None, None)
    assert att_data.find_boss(ix, 4242, 'Warden Grim') == (None, None, None), 'another instance'


def test_find_boss_rules_on_a_made_index():
    db = {'encounters': {}, 'npcs': {
        10506: {'name': 'Kirtonos the Herald', 'kinds': {'boss'}, 'inst': 1},
        14861: {'name': 'Blood Steward of Kirtonos', 'kinds': {'npc'}, 'inst': 1},
        10508: {'name': 'Ras Frostwhisper', 'kinds': {'boss'}, 'inst': 1},
        11058: {'name': 'Fras Siabi / Ezra Grimm', 'kinds': {'npc'}, 'inst': 1},
        3872: {'name': 'Deathsworn Captain', 'kinds': {'rare'}, 'inst': 1},
        3871: {'name': 'Deathsworn Captain', 'kinds': {'mob'}, 'inst': 1},
        5: {'name': 'Ab', 'kinds': {'boss'}, 'inst': 1}}}
    ix = att_data.boss_index(db)
    assert att_data.find_boss(ix, 1, 'Kirtonos') == (10506, 'prefix', None)
    assert att_data.find_boss(ix, 1, 'Ras Frostwhisperer') == (10508, 'prefix', None), "the client's longer spelling"
    assert att_data.find_boss(ix, 1, 'Ezra Grimm') == (11058, 'npc', None), 'each part of a slashed name'
    assert att_data.find_boss(ix, 1, 'deathsworn captain')[0] == 3872, 'of two with the name the better kind'
    assert att_data.find_boss(ix, 1, 'A')[0] is None, 'no prefix match of a short name'


def test_a_creature_named_only_in_an_encounter_is_a_boss_of_its_instance():
    """The Sunken Temple (D-115): ATT lists Hazzas, Morphaz and Weaver only in the crs list of its encounter
    "Wardens of the Dream", with their names in the comments (npc_names); find_boss finds them by those names. A
    creature the data also files as an NPC of the instance keeps that record; an old encounter adds nobody."""
    db = {'npc_names': {5721: 'Dreamscythe', 5722: 'Hazzas', 5719: 'Morphaz', 5720: 'Weaver', 7001: 'Gone Drake'},
          'encounters': {459: {'name': 'Wardens of the Dream', 'npcs': [5721, 5722, 5719, 5720], 'inst': 237},
                         460: {'name': 'Old Pair', 'npcs': [7001], 'inst': 237, 'old': True}},
          'npcs': {5721: {'name': 'Dreamscythe', 'kinds': {'boss'}, 'inst': 237}}}
    ix = att_data.boss_index(db)
    assert att_data.find_boss(ix, 237, 'Hazzas') == (5722, 'npc', None)
    assert att_data.find_boss(ix, 237, 'Morphaz')[0] == 5719 and att_data.find_boss(ix, 237, 'Weaver')[0] == 5720
    assert att_data.find_boss(ix, 237, 'Wardens of the Dream')[:2] == (5721, 'encname'), 'the group: its first creature'
    assert [n for n, *_ in ix[237]['npcs']].count(5721) == 1, 'the NPC record of the instance is not doubled'
    assert att_data.find_boss(ix, 237, 'Gone Drake') == (None, None, None), 'an old encounter adds nobody'
    assert att_data.find_boss(ix, 238, 'Hazzas') == (None, None, None), 'only in the encounter\'s instance'


def test_an_encounters_helper_creature_is_never_its_picture():
    """D-216: Hyjal's Time-Lost Battalion lists its invisible controller first in crs; the boss stands for the
    first real creature (Vaelorian), the helper goes last. An encounter of helpers only keeps its order."""
    db = {'npc_names': {263564: 'Time-Lost Battalion Controller', 250081: 'Vaelorian', 9: 'Trigger Bunny'},
          'encounters': {3339: {'name': 'Time-Lost Battalion', 'npcs': [263564, 250081], 'inst': 2981},
                         3999: {'name': 'Only Helpers', 'npcs': [9], 'inst': 2981}},
          'npcs': {}}
    ix = att_data.boss_index(db)
    assert att_data.find_boss(ix, 2981, 'Time-Lost Battalion', 3339)[:2] == (250081, 'enc')
    assert att_data.find_boss(ix, 2981, 'Only Helpers')[0] == 9
    assert att_data.shown_first([1, 2], {1: 'Boss Stalker', 2: 'Boss'}) == [2, 1]


def test_recipes_a_quest_teaches_and_its_learned_at(db):
    """F-051: recipe(spell) or r(spell) in a quest's groups is a recipe it teaches itself; learnedAt the rank
    it asks."""
    q = db['quests'][72003]
    assert q['recipes'] == [72903, 72904] and q['learnedAt'] == 150 and q['skill'] == 171
    assert q['rewards'] == [61099], 'the items stay rewards; the recipe is no item'
    assert db['quests'][72001]['recipes'] == [] and db['quests'][72001]['learnedAt'] == 0


def test_symbolic_links_and_reputation():
    """A vendor's sym list from a header that names itself (SymSelector.select, the Alliance PvP rank
    quartermasters): pop, find and exclude (a header, an item's slot filter); a sym with an unknown selector
    or another command adds nothing. minReputation as standing or points (a faction constant without a
    number is left out)."""
    db = att_data.load(os.path.join(HERE, 'fixtures', 'att_sym'))
    assert db['errors'] == {}
    sold = lambda npc: sorted(i for i, n, _ in db['sold'] if n == npc)  # noqa: E731
    assert sold(83001) == [63001, 63002, 63006, 63010], 'no weapons, no trinket, no neck'
    assert sold(83002) == [63005]
    assert sold(83003) == [] and sold(83004) == []
    assert db['syms'] == (2, 2)
    assert db['npcs'][83001]['title'] == 'Armor Quartermaster' and db['npcs'][83001]['faction'] == 'A'
    assert (63001, 'A') in db['pvp'], 'the selector header still counts as PvP gear'
    assert db['item_rep'] == {63020: (2747, 6), 63021: (509, 5)}


def test_a_refresh_asks_only_for_changed_files_and_keeps_the_commit_without_a_change(tmp_path, monkeypatch):
    import hashlib
    import io
    import json
    files = {'zones/a.lua': b'-- a', 'zones/b.lua': b'-- b'}
    state = {'commit': 'c1'}
    asked = []

    def sha(data):
        return hashlib.sha1(b'blob %d\0' % len(data) + data).hexdigest()

    def urlopen(req, timeout=None):
        url = req.full_url
        if '/commits/master' in url:
            out = {'sha': state['commit']}
        elif '/git/commits/' in url:
            out = {'tree': {'sha': 'root'}}
        elif url.endswith('?recursive=1'):
            out = {'tree': [{'path': p, 'sha': sha(d), 'type': 'blob'} for p, d in files.items()]}
        elif '/git/trees/' in url:
            out = {'tree': [{'path': p, 'sha': 't'} for p in att_data.ATT_PATH.split('/')]}
        else:
            asked.append(url.rsplit('/', 1)[1])
            return io.BytesIO(next(d for d in files.values() if sha(d) == asked[-1]))
        return io.BytesIO(json.dumps(out).encode())
    monkeypatch.setattr(att_data.urllib.request, 'urlopen', urlopen)
    monkeypatch.setattr(att_data, '_token', lambda: None)
    assert att_data.refresh_counts(str(tmp_path)) == ('c1', 2, 0) and len(asked) == 2
    state['commit'] = 'c2'
    assert att_data.refresh_counts(str(tmp_path)) == ('c1', 0, 2) and len(asked) == 2, 'a commit without a change here'
    files['zones/b.lua'] = b'-- new'
    assert att_data.refresh_counts(str(tmp_path)) == ('c2', 1, 1) and len(asked) == 3
    assert (tmp_path / 'zones' / 'b.lua').read_bytes() == b'-- new'
    del files['zones/a.lua']
    state['commit'] = 'c3'
    assert att_data.refresh(str(tmp_path)) == 'c3' and not (tmp_path / 'zones' / 'a.lua').exists()
