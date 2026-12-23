"""tools/open_world.py: vendors, prices, standings, places and quest prerequisites of the open community sources
(D-201, spec docs/specs/2026-12-05-offene-datenquellen.md part B), read from a cache, never from the network."""
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import open_sources  # noqa: E402
import open_world  # noqa: E402

CACHE = os.path.join(HERE, 'fixtures', 'open_world')


def test_eglink_vendors_newest_build_lowest_standing_and_costs():
    eg = open_world.eglink_vendors(CACHE)
    # a newer build's entry wins; the price at the lowest standing seen; a name in another script is not taken
    assert eg[900]['name'] == 'Griselda' and eg[900]['map'] == (1429, 40.0, 60.0)
    assert eg[900]['items'][30] == {'copper': 1450, 'at': 5, 'costs': [], 'n': 3}
    # currencies and items besides money; the second listing of one item (#2) keeps the first
    assert eg[907]['items'][60] == {'copper': None, 'at': None, 'costs': [('c', 3469, 50)], 'n': 2}
    assert eg[907]['items'][61] == {'copper': 900, 'at': 4, 'costs': [], 'n': 1}
    assert eg[907]['map'] == (1434, 28.5, 75.8), 'an instance position (uiMap 0) never places a vendor'
    assert eg[902]['items'][32]['costs'] == [('c', 1792, 1200), ('i', 20558, 10)]
    assert eg[908]['items'] == {}, 'a vendor without entries'


def test_foreverdb_vendors_only_what_was_seen_in_forever():
    fdb = open_world.foreverdb_vendors(CACHE)
    assert fdb[900]['name'] == 'Griselda' and fdb[900]['title'] == 'Shoe Merchant' and fdb[900]['side'] == 'A'
    assert fdb[900]['items'][34]['copper'] == 1400
    assert 30 not in fdb[900]['items'], 'NPCs.lua sold lists do not say Classic or Forever: not read'
    assert 901 not in fdb, 'a vendor only Classic data places (NPCs.lua seen 0)'
    assert 903 not in fdb, 'a Classic (k) vendor row of GearSources.lua'
    assert fdb[904]['items'][37]['copper'] == 2500 and fdb[904]['side'] == 'H'
    assert fdb[905]['items'][40]['copper'] == 11042 and fdb[905]['items'][41]['copper'] is None, 'Loot.lua fv groups'
    assert fdb[902]['items'][43]['copper'] == 4029 and fdb[902]['side'] == 'H'
    # Merchant's Favor: the currency of Favor.lua and its vendors' places
    assert fdb[906]['items'][51]['costs'] == [('c', 3402, 120)] and fdb[906]['map'] == (1413, 49.7, 29.7)
    assert all(it['n'] == 1 for v in fdb.values() for it in v['items'].values()), 'a ForeverDB row counts as one'


def test_vendor_offers_take_the_source_with_the_most_observations_never_added():
    v = open_world.vendor_offers(CACHE)
    assert v[900]['items'][30] == {'copper': 1450, 'at': 5, 'costs': [], 'n': 3, 'src': 'e'}, 'EG Link saw it 3 times'
    assert v[900]['items'][34]['src'] == 'f' and v[900]['src'] == 'f'
    assert v[902]['items'][32]['src'] == 'e', 'a tie goes to EG Link, which states its count'
    assert v[906]['items'][50] == {'copper': None, 'at': None, 'costs': [('c', 3402, 45)], 'n': 2, 'src': 'e'}
    assert v[907]['name'] == 'Pix Xizzix' and v[907]['src'] == 'e' and v[907]['side'] is None


def test_item_standings_from_the_client_and_seen_rows_never_classic():
    st = open_world.item_standings(CACHE)
    assert st[35] == (2819, 4), 'GearSources r of the Forever client (f), 0..7'
    assert st[37] == (576, 6), 'seen (s)'
    assert 36 not in st, 'Classic (k)'
    assert st[40] == (21, 4) and st[41] == (21, 5), 'Loot.lua fv group, 4..8 as 0..7'
    assert 42 not in st, 'a group not seen in Forever'
    assert 43 not in st, 'a PvP rank is no standing'


def test_foreverdb_items_seen_and_client_rows_never_classic():
    # F-272: ForeverDB's item sources besides vendors and standings
    it = open_world.foreverdb_items(CACHE)
    assert it[70] == [{'k': 'p', 'rank': 7, 'side': 'A'}], 'PvP rank gear of the Forever client (f)'
    assert it[71] == [{'k': 'p', 'rank': 13, 'side': 'H'}], 'a PvP clue (c): the rank is in the name'
    assert it[72] == [{'k': 'm', 'npc': 476, 'name': 'Kobold Geomancer'}], 'the Classic (k) mob stays out'
    assert it[73] == [{'k': 'd', 'inst': 209, 'boss': 'Nekrum Gutchewer'}]
    assert it[74] == [{'k': 'q', 'quest': 86777, 'title': None, 'level': 48, 'side': None, 'map': 1447}], \
        'a "Quest n" title is no title; the Classic quest stays out'
    assert it[75] == [{'k': 'R', 'npc': 10080, 'name': 'Sandarr Dunereaver'}]
    assert it[76] == [{'k': 'm', 'npc': 260202, 'name': None}], '"NPC n" is no name'
    assert it[77] == [{'k': 'o', 'name': 'Arena Chest'}], 'a Classic object and a clue that is no PvP stay out'
    for i in (34, 35, 36, 37):
        assert i not in it, 'vendor and standing rows are read elsewhere'


def test_npc_places_eglink_then_foreverdb_seen():
    p = open_world.npc_places(CACHE)
    assert p[('npc', 8888)] == (1428, 28.9, 28.8, 'e'), 'the median where players stood'
    assert p[('object', 4004)] == (1449, 50.0, 47.0, 'e')
    assert p[('npc', 900)][3] == 'e'
    assert p[('npc', 902)] == (1454, 37.2, 64.7, 'f')
    assert ('npc', 7996) not in p and ('npc', 901) not in p, 'no positions; only Classic places'
    assert ('npc', 13697) not in p, 'only a continent map (a cave): too coarse for a step'
    assert p[('npc', 10877)] == (1455, 28.7, 21.4, 'e'), 'a zone map over the continent with more positions'


def test_quest_prerequisites_intersect_and_only_flag_doubts():
    q = open_world.quest_prerequisites(CACHE)
    assert q[1489] == {'members': 4, 'characters': 6, 'before': {880, 101}}
    doubt = open_world.doubtful_prerequisites({1489: [880, 999], 200: [11], 300: [30], 400: [1]}, q)
    assert doubt == [(1489, 999, 4)], 'only quests of 3 members or more; never a pre-quest added'


def test_a_missing_cache_gives_nothing(tmp_path):
    assert open_world.vendor_offers(str(tmp_path)) == {}
    assert open_world.item_standings(str(tmp_path)) == {}
    assert open_world.npc_places(str(tmp_path)) == {}
    assert open_world.quest_prerequisites(str(tmp_path)) == {}
    assert open_world.foreverdb_credit(str(tmp_path)) is None


def test_another_legend_or_no_credit_leaves_a_file_out(tmp_path):
    data = tmp_path / 'foreverdb' / 'Data'
    data.mkdir(parents=True)
    src = open(os.path.join(CACHE, 'foreverdb', 'Data', 'GearSources.lua'), encoding='utf-8').read()
    (data / 'GearSources.lua').write_text(src.replace('k Classic data', 'k Classic, x new'), encoding='utf-8')
    assert open_world.item_standings(str(tmp_path)) == {}
    (data / 'GearSources.lua').write_text(src.split('\n', 1)[1], encoding='utf-8')
    assert open_world.item_standings(str(tmp_path)) == {}, 'a file without its credit line is not used'
    assert open_world.foreverdb_credit(CACHE).startswith(open_sources.FOREVERDB_CREDIT_LINE)


@pytest.mark.skipif(not open_sources.path_of('foreverdb', 'Data/GearSources.lua'), reason='no ForeverDB download')
def test_the_real_cache_has_the_legends_this_reader_knows():
    for name, legend in (('GearSources.lua', open_world.GEAR_SOURCES_LEGEND), ('NPCs.lua', open_world.NPCS_LEGEND),
                         ('Loot.lua', open_world.LOOT_LEGEND)):
        path = open_sources.path_of('foreverdb', 'Data/' + name)
        assert open_world._legend(path, legend), f'ForeverDB {name} changed its legend: check the reader'


def test_quests_seen_by_players(tmp_path):
    folder = tmp_path / 'foreverdb' / 'Data'
    folder.mkdir(parents=True)
    head = ('-- Data: ForeverDB.net (https://foreverdb.net), build 1.60.1.71542. Reuse requires this credit: see NOTICE.txt '
            '(GPL-3.0 section 7(b)).\nlocal _, ns = ...\n')
    rows = ('ns.qfQuests = {\n[5]="A|20|17|Do it.|n288|n272 n273|130|0|0|17||17|",\n[6]="B|1|1|Do|i7|o9|50|0|0|1||1|",\n'
            '[7]="C|1|1|Do|n1|n2|2|0|0|1||1|",\n[8]="D|1|1||n1|n2|0|1|0|0||0|",\n}\n')
    (folder / 'QuestForever.lua').write_text(head + open_world.QUESTS_LEGEND + '..."\n' + rows, encoding='utf-8')
    got = open_world.quests_seen(str(tmp_path))
    assert got == {5: {'starts': [288], 'ends': [272, 273], 'seen': 130}}, 'items, objects and quests hardly seen stay out'
    (folder / 'QuestForever.lua').write_text(head + rows, encoding='utf-8')
    assert open_world.quests_seen(str(tmp_path)) == {}, 'another legend: left out'
