"""tests/run.py: the files it loads from the TOC. XML lines (the pin template) are the client's
business; the Lua runner must skip them, and the TOC must still list them."""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
import run  # noqa: E402


def test_toc_files_skip_xml():
    files = run.toc_files()
    assert files, 'the TOCs list files'
    assert not [f for _, f in files if f.lower().endswith('.xml')], files
    assert all(f.endswith('.lua') for _, f in files), files
    # the core's files first, then each module's in load order (F-202, F-228, F-253, F-292)
    parts = [p for p, _ in files]
    assert parts == sorted(parts, key=['core', 'gear', 'dungeons', 'talents', 'quests', 'characters', 'professions', 'auras'].index)
    # on TBC the core alone, without its Forever lines
    tbc = run.toc_files('tbc')
    assert tbc and {p for p, _ in tbc} == {'core'}
    assert 'Gear/Gear.lua' not in {f.replace(os.sep, '/') for _, f in tbc}


def test_toc_loads_the_map_pins_without_a_template():
    with open(os.path.join(ROOT, 'Amisia_Dungeons', 'Amisia_Dungeons.toc'), encoding='utf-8') as fh:
        # the load condition ([AllowLoadGameType camelot], D-57) stays out of the name
        lines = [re.sub(r'\s*\[[^\]]*\]', '', ln.strip()) for ln in fh if ln.strip() and not ln.startswith('#')]
    # the pins are Amisia's own buttons on its own layer of the world map: no XML template
    assert not [ln for ln in lines if ln.lower().endswith('.xml')], lines
    assert lines.index('Gear\\MapPins.lua') < lines.index('Gear\\MapPlaces.lua')


# ---------------------------------------------------------------- the runner's processes (D-302)
def _files(tmp_path, **sources):
    out = []
    for name, src in sources.items():
        p = tmp_path / f'test_{name}.lua'
        p.write_text(src, encoding='utf-8')
        out.append(str(p))
    return out


def _run(monkeypatch, capfd, files, *args):
    monkeypatch.setattr(run, 'test_files', lambda only=None: files)
    rc = run.main(['run.py', *args])
    return rc, [ln for ln in capfd.readouterr().out.splitlines() if ln.startswith(('ok ', 'FAIL ', 'text ', '      ', 'locale '))]


def test_the_result_is_the_same_in_one_and_in_several_processes(tmp_path, monkeypatch, capfd):
    files = _files(tmp_path, a='assert(NS)', b='error("broken on purpose")', c='assert(AmisiaDB)', d='local x = nil; x.y = 1')
    one = _run(monkeypatch, capfd, files, '--jobs', '1')
    two = _run(monkeypatch, capfd, files, '--jobs', '2')
    assert one == two
    rc, lines = two
    assert rc == 1
    assert [ln.split()[:2] for ln in lines if not ln.startswith(' ')] == [
        ['ok', 'test_a.lua'], ['FAIL', 'test_b.lua'], ['ok', 'test_c.lua'], ['FAIL', 'test_d.lua']], 'in the order of the files'
    assert any('broken on purpose' in ln for ln in lines)


def test_processes_are_replaced_until_every_file_ran(tmp_path, monkeypatch, capfd):
    """More files than the first processes take: a pool that did not replace them stood still after 16 of 543."""
    monkeypatch.setattr(run, 'FILES_PER_PROCESS', 2)
    files = _files(tmp_path, **{f'n{i}': 'assert(NS)' for i in range(12)})
    rc, lines = _run(monkeypatch, capfd, files, '--jobs', '2')
    assert rc == 0 and [ln.split() for ln in lines] == [['ok', f'test_n{i}.lua'] for i in range(12)]


def test_the_locale_reaches_the_processes(tmp_path, monkeypatch, capfd):
    monkeypatch.setattr(run, 'LOCALE', run.LOCALE)
    files = _files(tmp_path, a='assert(GetLocale() == "enUS", "attempt to test in " .. GetLocale())',
                   b='assert(GetLocale() == "enUS", "attempt to test in " .. GetLocale())')
    rc, lines = _run(monkeypatch, capfd, files, '--jobs', '2', '--locale', 'enUS')
    assert rc == 0, lines
    assert lines[-1].startswith('locale enUS: 0 failed')


def test_a_process_that_dies_is_a_failure(tmp_path, monkeypatch, capfd):
    """Killed for its memory, say: the files it owed are named as failed, never left out."""
    files = _files(tmp_path, a='assert(NS)', b='os.exit(3)')
    rc, lines = _run(monkeypatch, capfd, files, '--jobs', '2')
    assert rc == 1
    assert ['FAIL', 'test_b.lua'] in [ln.split()[:2] for ln in lines]
    assert len([ln for ln in lines if not ln.startswith(' ')]) == 2, 'every file has its line'


def test_every_test_file_is_found():
    names = [os.path.basename(p) for p in run.test_files()]
    assert names == sorted(n for n in os.listdir(os.path.join(ROOT, 'tests')) if n.startswith('test_') and n.endswith('.lua'))
    assert [os.path.basename(p) for p in run.test_files('test_alts')] == ['test_alts.lua']
