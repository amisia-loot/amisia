"""The addon's export texts, held against the format of docs/ARCHITECTURE.md.

The addon runs under the Lua stub of tests and writes real exports: the wishlist and the drop records stay
out of the raid export and its fingerprint, the text "Drops für die Website" follows its format without a
player name, and the guild bank lines go out once. The site that read these texts is gone (D-251); the
addon still writes them, so their format is kept here.
"""
import os
import re
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ADDON_TESTS = os.path.join(ROOT, 'tests')
DROPS = os.path.join(ROOT, 'Amisia', 'Collect', 'Drops.lua')

sys.path.insert(0, ADDON_TESTS)


def export_wishes_from_addon():
    """Records a raid, exports it, puts three wishes on the list (one with a note that holds spaces
    and a bar) and exports the raid again; returns both raid exports and the wishlist text."""
    run = pytest.importorskip('run', reason='tests/run.py needs lupa')
    lua = run.fresh()
    lua.execute(r'''
        STUB.player = "Vulo Sturmwind"
        STUB.roster = { { name = "Vulo Sturmwind", class = "WARRIOR" }, { name = "Fraktur", class = "SHAMAN" } }
        STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
        local epic = STUB.item(32235, "Cursed Vision of Sargeras", 4)
        STUB.fire("CHAT_MSG_LOOT", ("%s receives loot: %s."):format("Fraktur", epic))
        local s = NS.Active()
        BEFORE, HASH_BEFORE = NS.ExportText({ s }), NS.SessionHash(s)
        for _, id in ipairs({ 28830, 29434, 30000 }) do
            STUB.item(id, "Item " .. id, 4)
            STUB.items[id].equipLoc = "INVTYPE_CHEST"
        end
        assert(NS.WishAdd(28830, 3, "nur MS | bitte"))
        STUB.tick(5)
        assert(NS.WishAdd(29434, 1))
        assert(NS.WishAdd(30000))
        AFTER, HASH_AFTER = NS.ExportText({ s }), NS.SessionHash(s)
        WISHES = NS.WishExportText()
    ''')
    g = lua.globals()
    return g.BEFORE, g.AFTER, g.HASH_BEFORE, g.HASH_AFTER, g.WISHES


@pytest.fixture(scope='module')
def wishes():
    return export_wishes_from_addon()


def test_the_wishlist_text(wishes):
    text = wishes[4]
    assert text.startswith('#AMISIA 2 Vulo_Sturmwind\n') and text.endswith('\n#END')
    assert len([l for l in text.split('\n') if l.startswith('WL ')]) == 3, text


def test_the_raid_export_is_the_same_with_and_without_wishes(wishes):
    before, after, hb, ha = wishes[:4]
    assert before == after, 'wishes are not part of the raid export'
    assert hb == ha, 'nor of its fingerprint'
    assert '\nWL ' not in after


def drops_from_addon(record):
    """Records a raid with two boss loot windows (one after a kill event, one with an epic) and a
    dungeon boss; returns the raid export, its fingerprint and the text "Drops fuer die Website"."""
    run = pytest.importorskip('run', reason='tests/run.py needs lupa')
    lua = run.fresh()
    lua.execute(r'''
        NS.Set("drops.record", %s)
        STUB.roster = {
            { name = "Vuloo", class = "PRIEST" },
            { name = "Fraktur", class = "SHAMAN" },
            { name = "Vulo Sturmwind", class = "MAGE" },
        }
        STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
        local s = NS.Active()
        local epic = STUB.item(32235, "Cursed Vision of Sargeras", 4)
        local green = STUB.item(32236, "Green Thing", 2)
        STUB.fire("ENCOUNTER_END", 601, "Hochkriegsfürst Naj'entus", 4, 25, 1)
        STUB.tick(5)
        STUB.target, STUB.targetGUID = "Hochkriegsfürst Naj'entus", "Creature-0-1-564-1-22887-1"
        STUB.loot = { { link = green, name = "Green Thing", src = "Creature-0-1-564-1-22887-1" } }
        STUB.fire("LOOT_OPENED")
        STUB.tick(600)
        STUB.target, STUB.targetGUID = "Illidan Sturmgrimm", "Creature-0-1-564-1-22917-1"
        STUB.loot = { { link = epic, name = "Cursed Vision of Sargeras", src = "Creature-0-1-564-1-22917-1" },
                      { link = green, name = "Green Thing", src = "Creature-0-1-564-1-22917-1", qty = 2 } }
        STUB.fire("LOOT_OPENED")
        RAID, HASH = NS.ExportText({ s }), NS.SessionHash(s)
        DROPS = NS.DropsExportText()
    ''' % ('true' if record else 'false'))
    g = lua.globals()
    return g.RAID, g.HASH, g.DROPS


def parse_drops(text):
    """The format the spec gives, read field by field: DZ <inst> <party|raid> <name>,
    DN <npc> <enc|0> <name>, DK <h> <npc> <inst> <diff> <YYYY-MM-DD> <origin> <G|E> <id>:<n>,...|-."""
    out = {'zones': {}, 'names': {}, 'kills': [], 'bad': 0}
    for line in text.split('\n'):
        f = line.split(' ')
        if f[0] == 'DZ':
            m = re.match(r'^DZ (\d+) (party|raid) (.+)$', line)
            if not m:
                out['bad'] += 1
                continue
            out['zones'][int(m.group(1))] = (m.group(2), m.group(3))
        elif f[0] == 'DN':
            m = re.match(r'^DN (\d+) (\d+) (.+)$', line)
            if not m:
                out['bad'] += 1
                continue
            out['names'][int(m.group(1))] = (int(m.group(2)), m.group(3))
        elif f[0] == 'DK':
            m = re.match(r'^DK ([0-9a-f]{8}) (\d+) (\d+) (\d+) (\d{4}-\d\d-\d\d) ([0-9a-f]{8}) ([GE]) (\S+)$', line)
            if not m or not re.match(r'^(-|\d+:\d+(,\d+:\d+)*)$', m.group(8)):
                out['bad'] += 1
                continue
            items = {} if m.group(8) == '-' else {int(a): int(b) for a, b in (x.split(':') for x in m.group(8).split(','))}
            out['kills'].append({'h': m.group(1), 'npc': int(m.group(2)), 'inst': int(m.group(3)), 'diff': int(m.group(4)),
                                 'date': m.group(5), 'o': m.group(6), 'src': m.group(7), 'items': items})
    return out


@pytest.fixture(scope='module')
def drops():
    raid_on, hash_on, text = drops_from_addon(True)
    raid_off, hash_off, empty = drops_from_addon(False)
    return raid_on, hash_on, text, raid_off, hash_off, empty


def test_the_drop_text_follows_the_format(drops):
    text = drops[2]
    lines = text.split('\n')
    assert lines[0] == '#AMISIA 2 Vuloo' and lines[-1] == '#END', 'header with who exports, and the end'
    body = lines[1:-1]
    assert body and all(l[:3] in ('DZ ', 'DN ', 'DK ') for l in body), body
    got = parse_drops(text)
    assert got['bad'] == 0
    assert len(got['kills']) == 2
    k = {x['npc']: x for x in got['kills']}
    assert k[22887]['items'] == {32236: 1} and k[22917]['items'] == {32235: 1, 32236: 2}
    assert all(x['inst'] == 564 and x['src'] == 'G' and x['o'] == k[22887]['o'] for x in got['kills'])
    assert got['zones'] == {564: ('raid', 'Black Temple')}
    assert got['names'][22887] == (601, "Hochkriegsfürst Naj'entus") and got['names'][22917] == (0, 'Illidan Sturmgrimm')


def test_no_player_name_in_the_drop_lines(drops):
    text = drops[2]
    for line in text.split('\n')[1:]:
        for name in ('Vuloo', 'Fraktur', 'Vulo', 'Sturmwind'):
            assert name not in line, line


def test_the_raid_export_is_the_same_with_and_without_drop_records(drops):
    raid_on, hash_on, text, raid_off, hash_off, empty = drops
    assert raid_on == raid_off, 'drop records are not part of the raid export'
    assert hash_on == hash_off, 'nor of its fingerprint'
    assert '\nDK ' not in raid_on and '\nDZ ' not in raid_on and '\nDN ' not in raid_on
    assert empty == '#AMISIA 2 Vuloo\n#END', 'recording off: an empty drop text'


def test_every_drop_line_the_addon_writes_follows_the_format(drops):
    written = set(re.findall(r'^\s*lines\[#lines \+ 1\] = \("([A-Z]{1,2})', open(DROPS, encoding='utf-8').read(), re.M))
    assert written == {'DZ', 'DN', 'DK'}, written
    got = parse_drops(drops[2])
    assert got['zones'] and got['names'] and got['kills'], 'the reference reader reads every kind'


def guild_bank_from_addon():
    """An officer's needs, a member's pledge and a read of the guild bank log, exported."""
    run = pytest.importorskip('run', reason='tests/run.py needs lupa')
    lua = run.fresh()
    lua.execute(r'''
        STUB.item(61001, "Feuerkern", 3); STUB.item(61002, "Runenstoff", 1)
        AmisiaDB.mats[61001] = { name = "Feuerkern", q = 3, first = 1 }
        NS.RebuildMats()
        assert(NS.SetBankNeed(61001, 40, 80))
        assert(NS.SetBankNeed(61002, 0, 200))
        AmisiaDB.bankPledges = { { name = "Anna Bergmann", item = 61001, count = 15, t = math.floor(STUB.now) - 60 } }
        NS.MergeBankLog({
            { k = 1, y = "deposit", n = "Anna Bergmann", i = 61001, c = 20, ago = 1 },
            { k = 1, y = "deposit", n = "Anna Bergmann", i = 61001, c = 20, ago = 1 },
            { k = 2, y = "move", n = "Vuloo", i = 61002, c = 5, a = 2, b = 3, ago = 0 },
            { k = 0, y = "repair", n = "Chorf", i = 0, c = 51234, ago = 30 },
        }, math.floor(STUB.now))
        EXPORT = NS.ExportText({})
        AGAIN = NS.ExportText({})
        NS.MarkExported({})
        AFTER = NS.ExportText({})
    ''')
    g = lua.globals()
    return g.EXPORT, g.AGAIN, g.AFTER


@pytest.fixture(scope='module')
def guild_bank():
    return guild_bank_from_addon()


def test_the_guild_bank_lines_are_written(guild_bank):
    text = guild_bank[0]
    for letter in ('BQ', 'BP', 'BT'):
        assert ('\n' + letter + ' ') in text, letter


def test_the_log_goes_out_once(guild_bank):
    text, again, after = guild_bank
    assert again == text, 'until it is marked exported'
    assert '\nBT ' not in after, 'an exported log entry does not come again'
    assert '\nBQ ' in after and '\nBP ' in after, 'the needs always come along'
