"""DKP and EPGP in the Amisia addon's export: the PS, PE, PA and PX lines of a raid recorded under each system.

The addon runs under the Lua stub of tests (tests/run.py). The site that read these lines is gone (D-251);
the addon's own tests (tests/test_points.lua) hold the points themselves.
"""
import os
import re
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tests'))


def addon():
    run = pytest.importorskip('run', reason='tests/run.py needs lupa')
    return run.fresh('--[[preload\nSTUB.toc = 16001\n]]')


def raid(lua, sys_):
    """A raid recorded by the addon under sys_ ('dkp' or 'epgp'): returns the export, the award's id,
    the raid date, the award's time, the addon's standings {name: (a, b)}, the correction's id."""
    head = ('#AMISIA-PTS 1 forever 2026-10-08 %s 0\\nCFG raid=10 boss=5 time=5 bench=10 base=100 scale=100 ref=66 os=50\\n#END' % sys_)
    res = lua.eval('''function()
        STUB.now = 1791400000
        STUB.instance = { name = "Naxxramas", type = "raid", id = 533 }
        STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf", class = "WARRIOR" },
                        { name = "Ziepel", class = "MAGE" }, { name = "Gast", class = "ROGUE" } }
        assert(NS.SetAlts("#AMISIA-ALTS 1 forever 2026-10-08\\nA Ziepel Fraktur\\n#END"))
        assert(NS.SetPointsSite("%s"))
        STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
        local s = NS.Active()
        s.members["Chorf"].late = true
        s.bench = { ["Bankdrücker"] = { t = STUB.now } }
        s.kills = { { enc = 1107, name = "Anub'Rekhan", start = STUB.now, t = STUB.now + 60, ok = true, who = { "Vuloo", "Fraktur", "Ziepel" } } }
        STUB.item(30000, "Brustplatte", 4)
        local a = NS.AddAwardTo(s, { name = "Ziepel", item = 30000, kind = "MS", src = "Noth", t = STUB.now + 100 })
        assert(NS.SetAwardPoints(s, a.id, 25))
        local c = assert(NS.PointsAdjust("Chorf", 7, "Pünktlich nachgetragen"))
        local st = {}
        for _, e in ipairs(NS.PointsStandings()) do st[e.name] = { e.a, e.b } end
        return NS.ExportText({ s }), a.id, s.date, math.floor(a.t), st, c.id
    end''' % head)()
    export, uid, date, at, st, cid = res
    standings = {k: (st[k][1], st[k][2]) for k in st.keys()}
    return export, uid, date, at, standings, cid


def test_the_export_lines():
    export, uid, _, _, _, cid = raid(addon(), 'dkp')
    lines = export.split('\n')
    assert any(re.match(r'^PS D dkp on \d{4}-\d{2}-\d{2}:533 \d+$', l) for l in lines), lines
    assert any(l.startswith('PA %s D 25 ' % uid) for l in lines), lines
    assert any(l.startswith('PX %s Chorf D 7 ' % cid) and l.endswith(' Vuloo Pünktlich nachgetragen') for l in lines), lines
    pe = [l for l in lines if l.startswith('PE ')]
    assert len(pe) == 13, pe   # 5 for the raid, 4 on time (Chorf came late), 3 for the boss, 1 for the bench
    assert any(' Ziepel 5 B ' in l and l.endswith("Anub'Rekhan") for l in pe)
    assert any(' Bankdrücker 10 N ' in l for l in pe), 'the bench'


def test_the_epgp_export_lines():
    export, uid, _, _, _, _ = raid(addon(), 'epgp')
    lines = export.split('\n')
    assert any(l.startswith('PS E epgp on ') for l in lines), lines
    assert any(l.startswith('PA %s G 25 ' % uid) for l in lines), lines
