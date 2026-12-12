"""tools/pos_replay.py (F-290): the runs of AmisiaDB.posDiag read from a made-up SavedVariables file and counted again
with the addon's solver; the markers come from the simulated camera of tests/pos_sim.lua."""
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
ROOT = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)
import pos_replay as pr  # noqa: E402

# a standing player near Orgrimmar, the camera level, turned and steep: the lines as Gear/PosDiag.lua writes them
MADE = r'''
return function(simfile)
    local sim = dofile(simfile)
    local cam = sim.Camera({ x = 1600, y = -4400, z = 20, yaw = 1, pitch = math.rad(10), zoom = 10, noise = 0.1, seed = 4 })
    local out = { ("G 0 %.2f %.2f %.2f %.2f"):format(cam.w, cam.h, cam.fov, cam.mark) }
    local nodes = sim.Pick({ minX = 1400, maxX = 1800, minY = -4600, maxY = -4200 }, 2, 24)
    local t = 0
    for _, look in ipairs({ { 1, 10 }, { 2.5, 12 }, { 4, 25 } }) do
        cam.yaw, cam.pitch = look[1], math.rad(look[2])
        for _, n in ipairs(nodes) do
            local x, y, kind = sim.Screen(cam, n)
            out[#out + 1] = ("S %.2f %d %.2f %.2f 10 %s"):format(t, n.id, x, y, kind:sub(1, 1))
            if math.floor(t * 50 + 0.5) % 10 == 0 then
                out[#out + 1] = ("T %.2f 1600 -4400 0 57.3"):format(t)
                out[#out + 1] = ("P %.2f 1601 -4400 20 57 2"):format(t)
            end
            t = t + 0.02
        end
        t = t + 0.6
    end
    out[#out + 1] = ("T %.2f 1600 -4400 0 57.3"):format(t)
    out[#out + 1] = 'E 3 error x]].."[string'
    return table.concat(out, "\n")
end
'''


@pytest.fixture(scope='module')
def lines():
    import importlib.util
    path = os.path.join(ROOT, 'tests', 'run.py')
    sys.path.insert(0, os.path.dirname(path))
    spec = importlib.util.spec_from_file_location('amisia_tests_run', path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.fresh().execute(MADE)(os.path.join(ROOT, 'tests', 'pos_sim.lua'))


def lua(text):
    return '"' + text.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def save(tmp_path, runs):
    path = tmp_path / 'Amisia.lua'
    path.write_text('AmisiaDB = { ["posDiag"] = { ["v"] = 1, ["runs"] = { ' + ', '.join(runs) + ' } } }\n', encoding='utf-8')
    return str(path)


def made(lines):
    return ('{ ["at"] = 1797000000, ["kind"] = "test", ["out"] = true, ["inst"] = 0, ["side"] = 2, ["w"] = 1920, ["h"] = 1080, '
            '["fov"] = 90, ["mark"] = 32, ["dur"] = 20, ["fps"] = 60, ["first"] = 0.7, ["back"] = "yes", ["over"] = "pin", '
            '["lat"] = { [2] = 40, ["none"] = 3 }, ["blocked"] = { "Amisia_Dungeons Foo()" }, '
            '["counts"] = { ["samples"] = 72, ["free"] = 30, ["edge"] = 42, ["fixes"] = 3, ["refused"] = 2 }, ["lines"] = ' + lua(lines) + ' }')


def test_a_run_outdoors_is_counted_again(tmp_path, lines):
    path = save(tmp_path, ['{ ["kind"] = "fight", ["inst"] = 389, ["read"] = { ["ok"] = 70, ["secret"] = 1 } }', made(lines)])
    text, code = pr.report(path)
    print(text)
    assert code == 0
    first, second = text.split('\n\n')
    assert first.startswith('Lauf 1: 2026-') and 'draußen' in first, 'the newest first'
    assert '72 Marken (30 frei, 42 Rand), 3 Lösungen, Fehler Median 1,0 m' in first and 'abgelehnt 2' in first
    assert 'Verfolgung zurückgegeben: ja' in first and 'blockiert: Amisia_Dungeons Foo()' in first
    assert '2 Bilder: 40, nicht gesehen: 3' in first and 'Kartenpunkt vor Quest: ja' in first
    assert 'Faktor 0,60 passt am besten' in first
    assert 'Nachgerechnet mit Randmarken' in first and 'Nachgerechnet nur freie' in first
    solved = [ln for ln in first.splitlines() if 'mit Randmarken' in ln][0]
    assert 'Fehler Median 0,' in solved, solved
    assert 'Im Kampf: 70 Mal lesbar, 1 geheim' in second


def test_the_held_markers_one_by_one(tmp_path, lines):
    text, code = pr.report(save(tmp_path, [made(lines)]), only=1, held=True)
    assert code == 0 and 'erwartet' in text and text.count('Flugmeister') > 5
    assert pr.report(save(tmp_path, [made(lines)]), only=2)[1] == 1


def test_the_file_is_only_data(tmp_path, lines):
    # a run of nonsense, lines that are none, a file that is no table
    path = save(tmp_path, ['5', '{ ["lines"] = 7, ["counts"] = "x", ["lat"] = 3, ["blocked"] = 1, ["at"] = 1e300, ["dur"] = 1e999 }',
                           '{ ["kind"] = {}, ["inst"] = 1e999, ["lines"] = "S 1 2 3 4 5 f\\nS 0 nan inf 1 1 f\\n]] os.exit()\\nX 1" }'])
    text, code = pr.report(path)
    assert code == 0 and text.count('Lauf ') == 2
    broken = tmp_path / 'broken.lua'
    broken.write_text('AmisiaDB = {', encoding='utf-8')
    assert pr.report(str(broken))[1] == 1
    evil = tmp_path / 'evil.lua'
    evil.write_text('os.execute("touch %s") AmisiaDB = {}' % (tmp_path / 'ran'), encoding='utf-8')
    pr.report(str(evil))
    assert not (tmp_path / 'ran').exists()
    assert pr.clean('S 1 2 3 4 5 f\n]] evil\nE 1 error [a]b') == 'S 1 2 3 4 5 f\nE 1 error (a)b'


def test_nothing_measured_yet(tmp_path):
    assert pr.report(str(tmp_path / 'none.lua')) == (f'Keine Datei: {tmp_path / "none.lua"}', 0)
    assert 'Noch keine Messung' in pr.report(save(tmp_path, []))[0]
    assert pr.DEFAULT_SV == os.path.expanduser('~/addons/_SavedVariables/Amisia.lua')


def test_a_run_becomes_test_data(tmp_path, lines):
    from lupa.lua51 import LuaRuntime
    path = save(tmp_path, [made(lines)])
    target = pr.capture(path, 1, 'made_up', str(tmp_path))
    with open(target, encoding='utf-8') as fh:
        got = LuaRuntime().execute(fh.read())
    assert got['inst'] == 0 and got['fov'] == 90 and got['out'] is True
    assert got['lines'].strip() == pr.clean(lines)
    with pytest.raises(pr.Unreadable):
        pr.capture(path, 1, '../x', str(tmp_path))
