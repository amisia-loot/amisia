"""A raid material the addon learned on its own goes into the export with its name.

The addon runs under the Lua stub of tests: a trade good drops in a raid recording, is looted
and counted in the guild bank. The export carries it as an L line and a B line, both named in an N
line (the export format of docs/ARCHITECTURE.md; the site that read it is gone, D-251).
"""
import os
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ADDON_TESTS = os.path.join(ROOT, 'tests')

sys.path.insert(0, ADDON_TESTS)

PRELOAD = r'''--[[preload
STUB.gbank = { { [1] = { 61001, 9 } } }
GetNumGuildBankTabs = function() return #STUB.gbank end
GetGuildBankTabInfo = function(tab) return "Tab " .. tab, 0, true end
QueryGuildBankTab = function() end
GetCurrentGuildBankTab = function() return 1 end
GetGuildBankItemLink = function(tab, slot)
    local e = STUB.gbank[tab] and STUB.gbank[tab][slot]
    return e and ("|cffffffff|Hitem:%d::::::::60:::::|h[x]|h|r"):format(e[1])
end
GetGuildBankItemInfo = function(tab, slot)
    local e = STUB.gbank[tab] and STUB.gbank[tab][slot]
    return 134, e and e[2] or 0
end
]]
'''


@pytest.fixture(scope='module')
def export():
    run = pytest.importorskip('run', reason='tests/run.py needs lupa')
    lua = run.fresh(PRELOAD)
    lua.execute(r'''
        STUB.instance = { name = "Geschmolzener Kern", type = "raid", id = 409 }
        STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" } }
        STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
        local core = STUB.item(61001, "Fiery Core", 3)
        STUB.items[61001].classID, STUB.items[61001].subclassID = 7, 10
        STUB.loot = { { link = core, name = "x", src = "Creature-0-1-409-1-11982-1" } }
        STUB.fire("LOOT_OPENED")
        STUB.fire("CHAT_MSG_LOOT", ("%s receives loot: %sx2."):format("Fraktur", core))
        STUB.fire("GUILDBANKFRAME_OPENED"); STUB.tick(1)
        STUB.fire("GUILDBANKFRAME_CLOSED")
        EXPORT = NS.ExportText({ NS.Active() })
    ''')
    return lua.eval('EXPORT')


def test_the_export_carries_the_learned_material(export):
    lines = export.split('\n')
    assert 'L Fraktur 61001 2' in lines
    assert 'B 61001 9' in lines
    assert 'N 61001 3 Fiery Core' in lines
    assert not any(line.startswith('D ') or line.startswith('I ') for line in lines), 'a material is no drop and no item'
