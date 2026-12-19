"""tools/build_dungeonart.py: the client's own loading screen per dungeon (client tables Map and
LoadingScreens), the snapshot tools/forever_dungeon_art.json and the generated DungeonArt.lua
(current, deterministic, valid Lua, in the TOC before the planner)."""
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
import build_dungeonart  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)

OUT = modules.data_file('DungeonArt.lua')
SNAPSHOT = os.path.join(TOOLS, 'forever_dungeon_art.json')

MAP_HEAD = 'ID,Directory,MapName_lang,InstanceType,LoadingScreenID\n'
LS_HEAD = ('ID,NarrowScreenFileDataID,WideScreenFileDataID,WideScreen169FileDataID,LoadingScreenSkinID,'
           'MainImageFileDataID,LogoFileDataID\n')


def write_tables(folder, maps, screens, build='1.60.1.70235'):
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f'Map.{build}.csv').write_text(MAP_HEAD + ''.join(f'{a},{b},{c},{d},{e}\n' for a, b, c, d, e in maps),
                                              encoding='utf-8')
    (folder / f'LoadingScreens.{build}.csv').write_text(
        LS_HEAD + ''.join(f'{a},{b},0,0,{c},{d},0\n' for a, b, c, d in screens), encoding='utf-8')


FACTS = [
    {'key': 'deadmines', 'name': 'The Deadmines', 'kind': 'party', 'inst': 36},
    {'key': 'lordaeron', 'name': 'Ruins of Lordaeron', 'kind': 'party', 'inst': 2999},
    {'key': 'lbrs', 'name': 'Lower Blackrock Spire', 'kind': 'party', 'inst': 229},
    {'key': 'ubrs', 'name': 'Upper Blackrock Spire', 'kind': 'party', 'inst': 229},
    {'key': 'drowned', 'name': 'Drowned City', 'kind': 'party'},
    {'key': 'nofile', 'name': 'Has No File', 'kind': 'party', 'inst': 77},
    {'key': 'onyxia', 'name': "Onyxia's Lair", 'kind': 'raid', 'inst': 249},
]
MAPS = [(36, 'DeadminesInstance', 'Deadmines', 1, 142), (2999, '2999', 'Ruins of Lordaeron', 1, 650),
        (229, 'BlackRockSpire', 'Blackrock Spire', 1, 189), (77, 'X', 'Has No File', 1, 999),
        (249, 'OnyxiaLairInstance', "Onyxia's Lair", 2, 61), (35, 'StormwindPrison', '<unused>', 0, 23)]
SCREENS = [(142, 131833, 0, 0), (650, 0, 11, 7963782), (189, 131825, 0, 0), (61, 131863, 0, 0), (23, 131838, 0, 0),
           (999, 0, 0, 0)]


def test_art_per_dungeon_from_map_and_loading_screens(tmp_path):
    write_tables(tmp_path / 'wago', MAPS, SCREENS)
    art = build_dungeonart.client_art(FACTS, [str(tmp_path / 'wago')])
    assert art['tables'] == {'Map': 'Map.1.60.1.70235.csv', 'LoadingScreens': 'LoadingScreens.1.60.1.70235.csv'}
    assert art['build'] == '1.60.1.70235'
    d = art['dungeons']
    assert d['deadmines'] == [131833, 'n'], 'a classic 4:3 screen (square texture)'
    assert d['lordaeron'] == [7963782, 'w'], "Forever's own wide screens"
    assert d['lbrs'] == d['ubrs'] == [131825, 'n'], 'both halves of one instance'
    assert 'drowned' not in d, 'no instance id: the fallback'
    assert 'nofile' not in d, 'a loading screen row without a file: the fallback'
    assert d['onyxia'] == [131863, 'n']
    # the fallbacks: the client's general dungeon and raid screens, as its Map table uses them
    assert art['party'] == [131838, 'n'] and art['raid'] == [131863, 'n']


def test_a_stand_in_screen_for_a_dungeon_the_tables_lack(tmp_path):
    den, kalimdor = (2817, '2817', 'Starfall Barrow Den', 1, 3), (3, 0, 11, 7963779)
    write_tables(tmp_path, MAPS + [den], SCREENS + [kalimdor])
    facts = FACTS + [{'key': 'barrow', 'inst': 3052}]
    art = build_dungeonart.client_art(facts, [str(tmp_path)])
    assert 'barrow' not in art['dungeons'] and art['stand_in']['barrow'] == [7963779, 'w']
    # once the tables show its own row, the stand-in goes
    write_tables(tmp_path, MAPS + [den, (3052, '3052', 'Barrow Deeps', 2, 142)], SCREENS + [kalimdor])
    art = build_dungeonart.client_art(facts, [str(tmp_path)])
    assert art['dungeons']['barrow'] == [131833, 'n'] and 'barrow' not in art['stand_in']


def test_a_screen_checked_in_game_for_a_dungeon_whose_row_is_missing(tmp_path):
    """D-217: Hyjal Summit's LoadingScreens row is missing; the file the user saw in game (7963778) is its own screen
    and no stand-in; the tables' own row wins once they show it."""
    write_tables(tmp_path, MAPS + [(1, 'Kalimdor', 'Kalimdor', 0, 3)], SCREENS + [(3, 0, 11, 7963779)])
    facts = FACTS + [{'key': 'hyjal', 'inst': 2981}]
    art = build_dungeonart.client_art(facts, [str(tmp_path)])
    assert art['dungeons']['hyjal'] == [7963778, 'w'] and 'hyjal' not in art['stand_in']
    assert 'hyjal' not in build_dungeonart.client_art(FACTS, [str(tmp_path)])['dungeons'], 'only for a dungeon of the facts'
    write_tables(tmp_path, MAPS + [(2981, '2981', 'Hyjal Summit', 2, 142)], SCREENS)
    assert build_dungeonart.client_art(facts, [str(tmp_path)])['dungeons']['hyjal'] == [131833, 'n']


def test_the_journal_pictures_are_rendered_per_raid():
    text = build_dungeonart.render({'build': 'x', 'dungeons': {}, 'stand_in': {'barrow': [7963779, 'w']}})
    assert '    S = {\n        barrow = { 7963779, "w" },' in text
    assert '{ "Interface\\\\EncounterJournal\\\\UI-EJ-DUNGEONBUTTON-OnyxiasLair", "b" },' in text
    for key in ('onyxia', 'hyjal', 'barrow'):
        assert '        %s = {\n' % key in text.split('    J = {')[1]
        assert all(kind in ('b', 'l') for _, kind in build_dungeonart.JOURNAL[key])


def test_missing_tables_give_nothing(tmp_path):
    art = build_dungeonart.client_art(FACTS, [str(tmp_path / 'none')])
    assert art['dungeons'] == {} and art['tables'] == {}


def test_a_later_folder_fills_a_table_the_first_lacks(tmp_path):
    write_tables(tmp_path / 'b', MAPS, SCREENS)
    (tmp_path / 'a').mkdir()
    (tmp_path / 'a' / 'Map.1.60.1.70235.csv').write_text(MAP_HEAD + '36,D,Deadmines,1,142\n', encoding='utf-8')
    art = build_dungeonart.client_art(FACTS, [str(tmp_path / 'a'), str(tmp_path / 'b')])
    assert art['dungeons']['deadmines'] == [131833, 'n']
    assert 'lordaeron' not in art['dungeons'], "the first folder's Map wins"


def test_render_is_lua_with_the_fallbacks():
    art = {'build': '1.60.1.70235', 'tables': {}, 'party': [131838, 'n'], 'raid': [131863, 'n'],
           'dungeons': {'wc': [131882, 'n'], 'thanes': [7963781, 'w']}}
    text = build_dungeonart.render(art)
    assert text.startswith('-- GENERATED by tools/build_dungeonart.py')
    assert 'ns.DUNGEON_ART = {' in text
    assert '        thanes = { 7963781, "w" },' in text and text.index('thanes') < text.index('wc =')
    assert '    party = { 131838, "n" },' in text and '    raid = { 131863, "n" },' in text


def snapshot():
    with open(SNAPSHOT, encoding='utf-8') as fh:
        return json.load(fh)


def test_the_snapshot_covers_the_dungeons_the_client_has():
    s = snapshot()
    d = s['dungeons']
    for key in ('rfc', 'wc', 'deadmines', 'thanes', 'sfk', 'lordaeron', 'bfd', 'stockade', 'gnomer', 'rfk',
                'excavation', 'dalaran', 'smgy', 'smlib', 'smarm', 'smcath', 'rfd', 'ulda', 'zf', 'mara', 'st', 'brd', 'lbrs', 'ubrs', 'dmeast', 'dmwest', 'dmnorth', 'scholo',
                'strat', 'onyxia'):
        assert key in d, key
        fid, kind = d[key]
        assert isinstance(fid, int) and fid > 0 and kind in ('n', 'w'), (key, d[key])
    assert d['thanes'][1] == 'w' and d['deadmines'] == [131833, 'n']
    # the Scarlet Monastery's four wings are one map: one loading screen for all four (F-174)
    assert d['smgy'] == d['smlib'] == d['smarm'] == d['smcath'] and 'sm' not in d
    assert d['dmeast'] == d['dmwest'] == d['dmnorth'] and 'dire' not in d, 'Dire Maul too (F-328)'
    assert s['party'][0] > 0 and s['raid'][0] > 0


def test_the_generated_file_is_current_and_deterministic():
    one = build_dungeonart.render(snapshot())
    assert one == build_dungeonart.render(snapshot())
    with open(OUT, encoding='utf-8') as fh:
        assert fh.read() == one, 'DungeonArt.lua is behind: python tools/build_dungeonart.py'
    one.encode('ascii')


def test_the_generated_file_is_valid_lua():
    lupa = pytest.importorskip('lupa.lua51')
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    ns = lua.eval('{}')
    with open(OUT, encoding='utf-8') as fh:
        chunk = lua.eval('function(s) return assert(loadstring(s)) end')(fh.read())
    chunk('Amisia', ns)
    a = ns.DUNGEON_ART
    assert a.D.deadmines[1] == 131833 and a.D.deadmines[2] == 'n'
    assert a.party[1] > 0 and a.raid[1] > 0


def test_the_toc_loads_the_art_on_forever_before_the_planner():
    # every part's TOC in load order (core, gear, dungeons, talents; F-228): paths with "/"
    names = [n for n, _, _ in modules.toc_entries()]
    assert modules.module_of('Data/DungeonArt.lua') == 'dungeons'
    assert names.index('Data/DungeonData.lua') < names.index('Data/DungeonArt.lua') < names.index('Gear/Dungeons.lua')


def test_the_pictures_of_the_addon_are_there_and_whole():
    """D-230: every picture named in PICTURES lies in the module's folder as BLP2 with DXT1, 1024 x 512 and all mips."""
    import struct
    for key, path in build_dungeonart.PICTURES.items():
        folder, name = path.split('\\')[2], path.split('\\')[-1]
        assert folder == 'Amisia_Dungeons' and name == key
        with open(os.path.join(modules.ROOT, folder, 'Media', name + '.blp'), 'rb') as fh:
            data = fh.read()
        assert data[:4] == b'BLP2' and struct.unpack('<I4B2I', data[4:20]) == (1, 2, 0, 0, 1, 1024, 512)
        offsets, sizes = struct.unpack('<16I', data[20:84]), struct.unpack('<16I', data[84:148])
        assert sizes[0] == 1024 * 512 // 2 and sum(1 for n in sizes if n) == 11
        assert max(o + n for o, n in zip(offsets, sizes)) == len(data)
