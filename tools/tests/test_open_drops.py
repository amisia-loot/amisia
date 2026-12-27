"""tools/open_drops.py (F-268 part A, D-201): the community drop counts of ForeverDB, Drop Tables and EG Link from a
small cache in their own forms (tools/tests/fixtures/open_drops), the one source per NPC with the most kills, the
Classic chances kept apart, a changed format left out, and the header credits."""
import json
import os
import shutil
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import open_drops  # noqa: E402
import open_sources  # noqa: E402

CACHE = os.path.join(HERE, 'fixtures', 'open_drops')

pytest.importorskip('lupa')


def fdb(name):
    p = os.path.join(CACHE, 'foreverdb', 'Data', name)
    return open_sources.read_lua(p), open_drops.head_of(p)


def test_foreverdb_loot_counts_only_the_rows_seen_in_forever():
    data, head = fdb('Loot.lua')
    counts, classic = open_drops.foreverdb_loot(data['lootDB'], head)
    # 25 % of 40 kills, 10 % of 20 (its own kills), a row seen without kills and a hidden item (h 1) stay out
    assert counts[100] == {'k': 40, 'it': {501: 10, 502: 2}, 'ik': {502: 20}}
    assert counts[200] == {'k': 4, 'it': {601: 2}, 'ik': {}}
    assert 300 not in counts, 'a boss with Classic rows only has no Forever count'
    # Classic rows: a chance in percent, never a count; a chance 0 is unknown
    assert classic == {100: {505: 12.5}, 300: {701: 20}}


def test_foreverdb_rares_give_classic_chances_only():
    data, head = fdb('Rares.lua')
    assert open_drops.foreverdb_rares(data, head) == {400: {902: 30}}, 'the "s" counts name no kills: not read'


def test_a_changed_legend_leaves_the_file_out():
    data, head = fdb('Loot.lua')
    with pytest.raises(open_drops.FormatError):
        open_drops.foreverdb_loot(data['lootDB'], head.replace('item:pct:src', 'item:src:pct'))
    rares, rhead = fdb('Rares.lua')
    with pytest.raises(open_drops.FormatError):
        open_drops.foreverdb_rares(rares, rhead.replace('seenInfo|loot', 'loot|seenInfo'))
    with pytest.raises(open_drops.FormatError):
        open_drops.foreverdb_loot({'inst': [{'bosses': [{'npc': 1, 'loot': '5:10:x::3'}]}]}, head)


def test_drop_tables_add_the_buckets_up_first():
    with open(os.path.join(CACHE, 'droptables', 'data', 'shared.json'), encoding='utf-8') as fh:
        counts = open_drops.droptables(json.load(fh))
    # lootable / kills x drops / opened, so n = lootable x drops / opened: 10 x 5 / 10
    assert counts[100] == {'k': 10, 'it': {501: 5}, 'ik': {}}
    # solo and party added up before dividing: 8 lootable, 8 opened, 3 drops in 10 kills
    assert counts[200] == {'k': 10, 'it': {601: 3, 602: 1}, 'ik': {}}
    assert 500 not in counts, 'no corpse opened: no chance'
    with pytest.raises(open_drops.FormatError):
        open_drops.droptables({'mob': {}})


def test_eg_link_adds_its_builds_and_keeps_rolls_apart():
    loots = [json.load(open(p, encoding='utf-8')) for _, p in open_sources.eglink_files('loot', CACHE)]
    encs = [json.load(open(p, encoding='utf-8')) for _, p in open_sources.eglink_files('encounters', CACHE)]
    solo, rolls = open_drops.eglink(loots, encs)
    # npc:300 and npc:300|quest of both builds: 10 looked deaths, 8 with loot, 8 windows, 3 drops; |group is left out
    assert solo == {300: {'k': 10, 'it': {701: 3}, 'ik': {}}}
    # the Uncommon rolls of encounter 9 (boss 100) of both builds: 22 + 30 kills; threshold 3 and the council not
    assert rolls == {100: {'k': 52, 'it': {501: 9, 502: 1}, 'ik': {}}}
    with pytest.raises(open_drops.FormatError):
        open_drops.eglink([{'format': 4}], [])


def test_one_source_per_npc_never_added_up():
    cands = {'f': {1: {'k': 40, 'it': {5: 10}, 'ik': {}}, 2: {'k': 7, 'it': {5: 1}, 'ik': {}}},
             'd': {1: {'k': 30, 'it': {5: 20}, 'ik': {}}, 2: {'k': 7, 'it': {5: 3}, 'ik': {}}},
             'r': {2: {'k': 8, 'it': {6: 1}, 'ik': {}}}}
    out = open_drops.choose(cands)
    assert out[1] == {'k': 40, 's': 'f', 'it': {5: 10}, 'ik': {}}, 'the most kills, not the sum'
    assert out[2]['s'] == 'r' and out[2]['it'] == {6: 1}, 'one source whole, its items only'
    cands['r'] = {}
    assert open_drops.choose(cands)[2]['s'] == 'f', 'a tie goes to the first of f, d, e, r'


def test_load_from_the_cache():
    res = open_drops.load(CACHE)
    oc, ox = res['OC'], res['OX']
    assert oc[100]['s'] == 'r' and oc[100]['k'] == 52, '52 rolled kills beat 40 of ForeverDB and 10 of Drop Tables'
    assert oc[200]['s'] == 'd' and oc[300]['s'] == 'e'
    # Classic only where no Forever count of that item exists
    assert ox == {100: {505: 12.5}, 400: {902: 30}}
    assert res['used'] == ['c', 'd', 'e', 'r']
    assert res['credit'].startswith(open_sources.FOREVERDB_CREDIT_LINE)
    # cut to the NPCs and items the addon shows
    cut = open_drops.load(CACHE, npcs={100, 300}, items={501, 505})
    assert cut['OC'] == {100: {'k': 52, 's': 'r', 'it': {501: 9}, 'ik': {}}}
    assert cut['OX'] == {100: {505: 12.5}} and cut['used'] == ['c', 'r']
    # a dungeon's NPC keeps its whole loot, the others stay cut to the items (F-269)
    whole = open_drops.load(CACHE, npcs={100, 300}, items={501, 505}, whole={100})
    assert whole['OC'][100]['it'] == oc[100]['it'], "NPC 100's every item"
    assert set(whole['OC'].get(300, {}).get('it', {})) <= {501, 505}, 'NPC 300 cut as before'



def test_a_missing_or_broken_source_is_left_out(tmp_path, capsys):
    res = open_drops.load(str(tmp_path))
    assert res['OC'] == {} and res['OX'] == {} and res['credit'] is None
    assert 'no ForeverDB data' in capsys.readouterr().err
    shutil.copytree(CACHE, tmp_path / 'c')
    with open(tmp_path / 'c' / 'droptables' / 'data' / 'shared.json', 'w', encoding='utf-8') as fh:
        fh.write('{"nothing": 1}')
    res = open_drops.load(str(tmp_path / 'c'))
    assert 'Drop Tables shared.json left out' in capsys.readouterr().err
    assert res['OC'][200]['s'] == 'f', 'the build goes on with the other sources'


def test_the_header_carries_each_used_credit():
    res = open_drops.load(CACHE)
    head = '\n'.join(open_drops.header_lines(res))
    assert open_sources.FOREVERDB_CREDIT_LINE in head and 'GPL-3.0' in head
    assert open_sources.SOURCES['droptables']['credit'] in head
    assert open_sources.SOURCES['eglink']['credit'] in head
    assert 'LICENSES/THIRD-PARTY.md' in head
    only = dict(res, used=['d'])
    head = '\n'.join(open_drops.header_lines(only))
    assert 'ForeverDB' not in head and 'Efficient Games' not in head
    assert open_drops.header_lines(dict(res, used=[])) == []


def test_the_data_pack_counts_only_where_it_saw_the_most():
    """D-264: the pack's loot windows are one more source, never added to another."""
    w = open_drops.pack([(7, 70, 3, 9), (7, 71, 12, 9), (8, 80, 1, 2), (None, 1, 1, 1), (9, 90, 0, 5)])
    assert w == {7: {'k': 9, 'it': {70: 3, 71: 9}, 'ik': {}}, 8: {'k': 2, 'it': {80: 1}, 'ik': {}}}
    f = {8: {'k': 2, 'it': {80: 2}, 'ik': {}}}
    oc = open_drops.choose({'f': f, 'w': w})
    assert oc[7]['s'] == 'w' and oc[8] == dict(f[8], s='f'), 'the most kills win, a tie stays with the older source'
    head = '\n'.join(open_drops.header_lines({'used': ['w']}))
    assert open_sources.SOURCES['wowaddons']['credit'] in head and 'THIRD-PARTY' in head


def test_the_rares_short_loot_entries_are_written_out():
    """ForeverDB's Rares.lua of 2026-12 names an item by "$id" and fills quality and name in with a loop the sandbox
    refuses: the whole file was left out."""
    text = ('ns.rareRows = {\n[50]="Old \\"Tusk\\"|9|9|s|4|s||||||n||1:1,1|1,2,3,4|$700,12.5,c~701,2,3,s,Seen Thing~$702,1,s|",\n'
            '[51]="B|1|1|s|4|s||||||n|||||",\n}\nlocal items = {[700]="1,Plain, Name",[702]="0,Junk"}\n'
            'do\n  local function fill() end\n  for id in pairs(ns.rareRows) do end\nend\nns.rareByMap = {[1]="50"}\n')
    rows = open_drops.rare_rows(text)['rareRows']
    assert set(rows) == {50, 51} and rows[50].startswith('Old "Tusk"|')
    assert rows[50].split('|')[15] == '700,1,12.5,c,Plain, Name~701,2,3,s,Seen Thing~702,0,1,s,Junk'
    head = open_drops.RARE_LEGEND + '\n' + open_drops.RARE_SOURCES
    assert open_drops.foreverdb_rares({'rareRows': rows}, head) == {50: {700: 12.5}}


def test_the_head_of_a_file_that_loads_its_own_text(tmp_path):
    p = tmp_path / 'Loot.lua'
    p.write_text('-- Data: x\n-- lazy\nlocal a, n = ...\nlocal FDB_text = [=====[\n-- Data: x\nlocal _, ns = ...\n-- the legend\nns.x = 1\n]=====]\n')
    assert open_drops.head_of(str(p)) == '-- Data: x\n-- the legend'
    p.write_text('-- Data: x\nlocal _, ns = ...\n-- the legend\nns.x = 1\n-- later\n')
    assert open_drops.head_of(str(p)) == '-- Data: x\n-- the legend'
