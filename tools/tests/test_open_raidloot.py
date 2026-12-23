"""The Forever raids' loot tables (F-319, D-239): tools/open_raidloot.py reads the Forever blocks of the other addon's
Data.lua as text, and tools/build_gear.py adds their items at the bosses no other source places them at."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import att_data  # noqa: E402
import build_gear  # noqa: E402
import open_raidloot  # noqa: E402
import open_sources  # noqa: E402

DATA = '''
LootReserve.Data = {
    Categories = {
        [1010] = Ternary(not IS_FOREVER and not IS_SOD, {
            Name = "Molten Core",
            Children = Squish{
                { Name = "Lucifron", Loot = { 16800, 0, }, },
            },
        }),
        -- Hyjal Summit
        [60020] = Ternary(IS_FOREVER, {
            Name = "Hyjal Summit",
            ButtonName = "[20] Hyjal Summit",
            Children =
            Squish{
                {
                    Name = "Council of Thorns", -- unconfirmed: 503
                    Loot = {
                        501, 502, 0,
                        503, 0, -- 599
                    },
                },
                {
                    Name = "Elder Minderel",
                    Loot = {
                        504, 0,
                    },
                },
                {
                    Name = "Umbrinoth", -- unconfirmed: all. 505, 506
                    Loot = {
                        505, 506, 0,
                    },
                },
                {
                    Name = "Somebody New",
                    Loot = { 507, 0, },
                },
                { Separator = true },
                {
                    Name = "Trash",
                    Loot = {
                        510, 0,
                    },
                },
                { Separator = true },
                { Name = "Recipes", Header = true },
                {
                    Name = "Tailoring",
                    IndentType = 1,
                    Loot = {
                        520, 521, 0,
                    },
                },
                { Separator = true },
                {
                    Name = "Set Pieces",
                    IndentType = 2,
                    Loot = {
                        -- Warrior
                        530, 0,
                    },
                },
                {
                    Name = "Quest Rewards",
                    Loot = { 540, 0, },
                },
            },
        }),
    },
}
'''

FACTS = [{'key': 'hyjal', 'name': 'Hyjal Summit', 'kind': 'raid', 'inst': 2981, 'area': 16597,
          'order': ['Council of Thorns', "The Restoration of Ala'ro", 'Umbrinoth'], 'npcs': [250080, 253861, 0]}]


def test_only_the_forever_blocks_and_their_sections_are_read():
    p = open_raidloot.parse(DATA)
    assert list(p) == ['Hyjal Summit'], 'a Classic block (not IS_FOREVER) stays out'
    h = p['Hyjal Summit']
    assert h['bosses'] == {'Council of Thorns': [501, 502, 503], 'Elder Minderel': [504], 'Umbrinoth': [505, 506],
                           'Somebody New': [507]}, 'a number in a comment is no item'
    assert h['trash'] == [510]
    assert h['recipes'] == [520, 521], 'the sections under the header Recipes'
    assert '530' not in str(h) and '540' not in str(h), 'set pieces and quest rewards come from the tokens and quests'
    assert h['unconfirmed'] == {503, 505, 506}


def test_their_names_meet_the_facts_names():
    m = open_raidloot.match(open_raidloot.parse(DATA), FACTS)
    assert len(m) == 1 and m[0]['key'] == 'hyjal'
    assert m[0]['bosses'] == {'Council of Thorns': [501, 502, 503], "The Restoration of Ala'ro": [504],
                              'Umbrinoth': [505, 506]}
    assert m[0]['unmatched'] == ['Somebody New'], 'a boss no name matches stays out, and the build says so'
    assert open_raidloot.match(open_raidloot.parse(DATA), []) == [], 'a raid the facts lack stays out'


def test_the_source_is_kept_to_its_data_and_licence():
    cfg = open_sources.SOURCES['lootreserve']
    assert cfg['keep'] == ('Data.lua', 'LICENCE') and 'MIT' in cfg['licence']
    assert open_sources.check_url('https://api.github.com/repos/Anonomit/LootReserve/commits/main')


def test_the_build_adds_their_items_where_no_source_has_them():
    raid = open_raidloot.match(open_raidloot.parse(DATA), FACTS)
    scan = {i: {'name': f'I{i}', 'q': 4, 'ilvl': 70, 'min': 60, 'classID': 4, 'subclassID': 2,
                'equipLoc': 'INVTYPE_HEAD', 'icon': '', 'bind': 1} for i in (501, 502, 504)}
    # 502 another source already places at another boss of the raid: it stays there
    other = [('Hyjal Summit', 'The Restoration of Ala\'ro', 502, 2981, 16597)]
    src, keep, _, stats, *_ = build_gear.build(scan, {}, att_data.empty_db(), forever_raids=other, facts=FACTS,
                                               world={'raidloot': raid})

    def recs(i):
        return [src.rows[n - 1][:3] for n in keep[i][1]]
    assert recs(501) == [('X', 'Hyjal Summit', 'Council of Thorns')]
    assert recs(502) == [('X', 'Hyjal Summit', "The Restoration of Ala'ro")], 'the other source wins'
    assert recs(504) == [('X', 'Hyjal Summit', "The Restoration of Ala'ro")]
    assert stats['lootreserve raid'] == 5 and stats['lootreserve, known already'] == 1
    assert stats['lootreserve trash'] == 3
    # what no item table describes yet stands in RB by boss (Umbrinoth has no NPC id), the trash under ""
    assert src.raid_list == {'hyjal': {'Council of Thorns': [503], 'Umbrinoth': [505, 506], '': [510, 520, 521]}}
    assert 503 in src.named and 510 in src.named, 'they count as named (the gear scan asks for them)'


def test_the_second_list_reads_the_raid_files_and_never_moves_an_item():
    """Spyglass' raid lists (D-264): rows by item id, their raid and boss names matched to the facts'."""
    parsed = open_raidloot.parse_second([
        {'name': 'The Barrow Deeps', 'encounters': [
            {'id': 3485, 'name': 'Ravus and Darlissa', 'loot': [{'item': 601, 'name': 'A'}, {'name': 'no id'}, {'item': 601}]},
            {'id': 1, 'name': 'Nobody We Know', 'loot': [{'item': 602}]}, 'junk'],
         'trash': [{'item': 603, 'chance': 0.1}]},
        {'encounters': []}, None])
    assert parsed == {'Barrow Deeps': {'bosses': {'Ravus and Darlissa': [601], 'Nobody We Know': [602]}, 'trash': [603],
                                       'recipes': [], 'unconfirmed': set()}}
    facts = [{'key': 'barrow', 'name': 'Barrow Deeps', 'kind': 'raid', 'order': ['Chillhowl', 'Torment of the Sayaad']}]
    r = open_raidloot.match(parsed, facts)
    assert len(r) == 1 and r[0]['bosses'] == {'Torment of the Sayaad': [601]} and r[0]['unmatched'] == ['Nobody We Know']
    assert open_raidloot.second_loot(facts, cache='/nonexistent') == []
