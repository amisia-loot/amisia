"""tools/auto_data.py: when an export counts as complete, which build the data has (DECISIONS D-51)."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import auto_data  # noqa: E402


def write(path, text, age):
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write(text)
    t = 1_000_000 - age
    os.utime(path, (t, t))


def test_complete_builds_wants_every_ok_table_and_a_quiet_folder(tmp_path):
    d = str(tmp_path)
    now = 1_000_000
    # complete and settled
    write(os.path.join(d, '_export.1.60.1.70338.txt'), 'Item\tok\tx\nJournalInstance\tleer\tx\n', 900)
    write(os.path.join(d, 'Item.1.60.1.70338.csv'), 'ID\n', 900)
    # a table still missing (Syncthing busy)
    write(os.path.join(d, '_export.1.60.1.70425.txt'), 'Item\tok\tx\nSpell\tok\tx\n', 900)
    write(os.path.join(d, 'Item.1.60.1.70425.csv'), 'ID\n', 900)
    assert auto_data.complete_builds(d, now=now) == ['1.60.1.70338']
    # all there, but one file only a minute old
    write(os.path.join(d, 'Spell.1.60.1.70425.csv'), 'ID\n', 60)
    assert auto_data.complete_builds(d, now=now) == ['1.60.1.70338']
    # settled: the newest comes last, sorted by number, not by text
    write(os.path.join(d, 'Spell.1.60.1.70425.csv'), 'ID\n', 600)
    write(os.path.join(d, '_export.1.60.1.9999.txt'), 'Item\tok\tx\n', 900)
    write(os.path.join(d, 'Item.1.60.1.9999.csv'), 'ID\n', 900)
    assert auto_data.complete_builds(d, now=now) == ['1.60.1.9999', '1.60.1.70338', '1.60.1.70425']
    # a report without any exported table is no export
    write(os.path.join(d, '_export.1.60.1.80000.txt'), 'Item\tleer\tx\n', 900)
    assert '1.60.1.80000' not in auto_data.complete_builds(d, now=now)
    assert auto_data.complete_builds(str(tmp_path / 'none'), now=now) == []


def test_data_build_reads_the_talent_data_line():
    text = '-- header\nns.LazyData("TALENTS", [=[\nreturn {\nbuild="1.60.1.70425",max=51,\n'
    assert auto_data.data_build(text) == '1.60.1.70425'
    assert auto_data.data_build('') is None
    assert auto_data.build_key('1.60.1.9999') < auto_data.build_key('1.60.1.70338')


def test_the_repo_talent_data_has_a_build():
    with open(os.path.join(auto_data.ROOT, auto_data.TALENT_DATA), encoding='utf-8') as fh:
        assert auto_data.data_build(fh.read())


def test_the_data_build_takes_the_newest_copy_of_each_table():
    """Without a folder of its own the data build chooses per table (tools/client_tables.py, D-101)."""
    assert auto_data.data_args(auto_data.WAGO) == []
    assert auto_data.data_args('/elsewhere') == ['--wago', '/elsewhere']


# ---------------------------------------------------------------- the daily look at wago.tools (D-103)
import argparse  # noqa: E402
import json  # noqa: E402

import pytest  # noqa: E402

OLD, NEW = '1.60.1.70888', '1.60.1.70999'
DAY = auto_data.DAILY


@pytest.fixture(autouse=True)
def no_switches(monkeypatch):
    """The tests do not depend on the switches of the service's environment (a run of the check inside
    auto_data.py with AMISIA_AUTO_WAGO=0 turned the look's tests red)."""
    monkeypatch.delenv(auto_data.WAGO_OFF_ENV, raising=False)
    monkeypatch.delenv(auto_data.SV_OFF_ENV, raising=False)


def look_args(tmp_path, **kw):
    a = dict(state_dir=str(tmp_path / 'auto'), fetched=str(tmp_path / 'wago'), wago=str(tmp_path / 'export'),
             worktree=str(tmp_path / 'wt'), base='main', dry_run=False, force=False, look_now=False)
    a.update(kw)
    (tmp_path / 'wago').mkdir(exist_ok=True)
    return argparse.Namespace(**a)


def manifest(folder, version, tables, errors=None):
    with open(os.path.join(folder, f'_fetch.wowf.{version}.json'), 'w', encoding='utf-8') as fh:
        json.dump({'product': 'wowf', 'version': version, 'tables': {t: {'rows': 1} for t in tables},
                   'missing': {}, 'errors': errors or {}}, fh)


class Calls:
    """Canned answers for the look: the site's newest build (or why there is none), what the fetch leaves
    behind, which branches exist; records every call."""

    def __init__(self, args, answer=(NEW, None), tables=('Item', 'Map'), errors=None, branches=()):
        self.args, self.answer, self.tables, self.errors, self.branches = args, answer, tables, errors, branches
        self.asked = self.fetched = 0
        self.built = []

    def ask(self):
        self.asked += 1
        return self.answer

    def fetch(self, version, out):
        self.fetched += 1
        if self.tables is not None:
            manifest(out, version, self.tables, self.errors)
        return (1 if self.errors else 0), ''

    def exists(self, branch):
        return branch in self.branches

    def build(self, args, version, on_main, trigger):
        self.built.append((version, on_main, trigger))
        return 0

    def look(self, now, on_main=OLD, state=None):
        return auto_data.daily_look(self.args, on_main, state or {}, now=now, ask=self.ask, fetch=self.fetch,
                                    built=self.exists, build=self.build, log=lambda *_: None)


def status(args):
    with open(os.path.join(args.state_dir, 'amisia-data.txt'), encoding='utf-8') as fh:
        return fh.read()


def test_a_newer_build_is_fetched_and_built_once_a_day_at_most(tmp_path):
    args = look_args(tmp_path)
    manifest(args.fetched, OLD, ('Item', 'Map'))
    c = Calls(args)
    assert c.look(now=1_000_000) == 0
    assert (c.asked, c.fetched, c.built) == (1, 1, [(NEW, OLD, 'wago.tools')])
    assert 'neuer Build 1.60.1.70999 von wago.tools geladen und gebaut' in status(args)
    # the next run within the day asks nothing
    assert c.look(now=1_000_000 + DAY - 60) == 0 and c.asked == 1
    # a day later it asks again; the build is tried already: not fetched or built again
    assert c.look(now=1_000_000 + DAY) == 0 and (c.asked, c.fetched, len(c.built)) == (2, 1, 1)
    assert 'schon gebaut oder versucht' in status(args)
    # --look-now asks inside the day
    args.look_now = True
    assert c.look(now=1_000_000 + DAY + 60) == 0 and c.asked == 3


def test_not_newer_or_on_a_branch_already_is_nothing_new(tmp_path):
    args = look_args(tmp_path)
    c = Calls(args, answer=(OLD, None))
    c.look(now=1)
    assert (c.fetched, c.built) == (0, []) and 'nichts Neues' in status(args)
    args.look_now = True
    c = Calls(args, branches=(f'auto/data-{NEW}',))
    c.look(now=2)
    assert (c.fetched, c.built) == (0, []) and 'schon gebaut' in status(args)
    c = Calls(args)
    c.look(now=3, state={'build': NEW, 'result': 'ok'})
    assert (c.fetched, c.built) == (0, []), 'the PC export built it first: whichever sees it first wins'


def test_a_failed_look_or_fetch_ends_quietly_without_a_branch(tmp_path):
    args = look_args(tmp_path, look_now=True)
    manifest(args.fetched, OLD, ('Item', 'Map'))
    # the network or an answer the tool does not expect
    c = Calls(args, answer=(None, 'status 0: timed out'))
    assert c.look(now=1) == 0 and (c.fetched, c.built) == (0, []) and 'keine Antwort (status 0: timed out)' in status(args)
    # errors in the manifest
    c = Calls(args, errors={'Item': 'status 502: Bad Gateway'})
    assert c.look(now=2) == 0 and c.built == [] and 'Tabellen unvollständig' in status(args) and 'Item: status 502' in status(args)
    # a table the last fetched build had is missing
    c = Calls(args, tables=('Item',))
    assert c.look(now=3) == 0 and c.built == [] and 'Map: missing' in status(args)
    # no manifest at all
    os.remove(os.path.join(args.fetched, f'_fetch.wowf.{NEW}.json'))
    c = Calls(args, tables=None)
    assert c.look(now=4) == 0 and c.built == [] and 'no manifest' in status(args)
    with open(os.path.join(args.state_dir, auto_data.WAGO_STATE), encoding='utf-8') as fh:
        assert json.load(fh)['result'] == 'fetch incomplete'
    # complete at last: built
    c = Calls(args)
    assert c.look(now=5) == 0 and c.built == [(NEW, OLD, 'wago.tools')]


def test_the_switch_turns_the_look_off(tmp_path, monkeypatch):
    args = look_args(tmp_path)
    os.makedirs(args.state_dir)
    c = Calls(args)
    monkeypatch.setenv(auto_data.WAGO_OFF_ENV, '0')
    assert c.look(now=1) == 0 and c.asked == 0
    monkeypatch.delenv(auto_data.WAGO_OFF_ENV)
    open(os.path.join(args.state_dir, auto_data.WAGO_OFF_FILE), 'w').close()
    assert c.look(now=1) == 0 and c.asked == 0
    os.remove(os.path.join(args.state_dir, auto_data.WAGO_OFF_FILE))
    assert c.look(now=1) == 0 and c.asked == 1
    assert auto_data.wago_on(args.state_dir, env={'AMISIA_AUTO_WAGO': 'off'}) is False
    assert auto_data.wago_on(args.state_dir, env={'AMISIA_AUTO_WAGO': '1'}) is True


def test_the_status_line_of_the_look_keeps_the_build_report(tmp_path):
    d = str(tmp_path)
    auto_data.write_report(d, {}, ['Amisia-Daten für Client-Build X: bereit', 'Prüfung grün.'])
    auto_data.set_status_line(d, auto_data.WAGO_LINE + ', 2026-11-10 18:00): nichts Neues.')
    auto_data.set_status_line(d, auto_data.WAGO_LINE + ', 2026-11-11 18:00): nichts Neues.')
    with open(os.path.join(d, 'amisia-data.txt'), encoding='utf-8') as fh:
        lines = fh.read().splitlines()
    assert lines == ['Amisia-Daten für Client-Build X: bereit', 'Prüfung grün.', '',
                     'wago.tools (täglich, 2026-11-11 18:00): nichts Neues.'], 'one line of the look, the newest'


def test_the_look_asks_through_the_fetch_tool_only():
    """No second way to the site: the look runs tools/fetch_tables.py --latest, the fetch its --version."""
    with open(os.path.join(auto_data.ROOT, 'tools', 'auto_data.py'), encoding='utf-8') as fh:
        text = fh.read()
    assert 'urlopen' not in text and 'http' not in text.replace('https?', '')
    assert "'fetch_tables.py'), '--latest'" in text and "'fetch_tables.py'), '--version'" in text


def test_the_new_build_report_goes_beside_the_status_file(tmp_path, monkeypatch):
    import build_diff
    monkeypatch.setattr(build_diff, 'report', lambda old, new: (['New in B against A', 'Items: 2 new'],
                                                               ['New in B against A', 'Items: 2 new', '', 'details']))
    lines = auto_data.diff_lines('A', 'B', str(tmp_path))
    assert lines[1].startswith('Neu in diesem Build') and lines[2:] == ['Items: 2 new']
    with open(os.path.join(str(tmp_path), auto_data.DIFF_FILE), encoding='utf-8') as fh:
        assert fh.read().endswith('details\n')

    def broken(old, new):
        raise ValueError('bad table')
    monkeypatch.setattr(build_diff, 'report', broken)
    assert auto_data.diff_lines('A', 'B', str(tmp_path))[-1] == 'Neu in diesem Build: kein Bericht (ValueError: bad table)'
    assert auto_data.diff_lines(None, 'B', str(tmp_path)) == []


def test_a_look_that_breaks_off_still_counts_for_the_day(tmp_path):
    args = look_args(tmp_path)
    manifest(args.fetched, OLD, ('Item', 'Map'))
    c = Calls(args)

    def broken(*a):
        raise RuntimeError('git worktree add failed')
    c.build = broken
    try:
        c.look(now=100)
    except RuntimeError:
        pass
    c.build = Calls.build.__get__(c)
    assert c.look(now=100 + 900) == 0 and c.asked == 1, 'the next run 15 minutes later does not ask again'


# ---------------------------------------------------------------- trigger C: the SavedVariables (D-122)
import subprocess  # noqa: E402
import time  # noqa: E402

# A stand-in for tools/build.py in a temporary repository: `data --sv FILE` reads lines "-- item N",
# "-- quest N", "-- kill N" and "-- red" of the file into the archives of ITS OWN checkout (beside this
# script, as the real builders do with HERE), `check` is red when the data build left Amisia/Data/Red.lua.
FAKE_BUILD = r'''
import json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def p(rel): return os.path.join(ROOT, rel)
def load(rel):
    with open(p(rel), encoding='utf-8') as fh: return json.load(fh)
def save(rel, data):
    with open(p(rel), 'w', encoding='utf-8') as fh: fh.write(json.dumps(data, indent=1, sort_keys=True) + '\n')
if sys.argv[1] == 'data' and '--sv' not in sys.argv:
    # a build from the source caches alone (trigger D): FAKE_SOURCES is what the new files change
    if os.environ.get('FAKE_SOURCES'):
        with open(p('Amisia/Data/Sources.lua'), 'w') as fh: fh.write('-- ' + os.environ['FAKE_SOURCES'] + '\n')
    print('built: sources')
elif sys.argv[1] == 'data':
    sv = sys.argv[sys.argv.index('--sv') + 1]
    text = open(sv, encoding='utf-8').read()
    if 'BROKEN' in text:
        print(sv + ': [string "Amisia.lua"]:3: unexpected symbol near "BROKEN"'); sys.exit(1)
    arch, drops = load('tools/scan_archive.json'), load('tools/drop_obs.json')
    for line in text.splitlines():
        w = line.split()
        if len(w) >= 2 and w[0] == '--':
            if w[1] == 'item': arch['items'][w[2]] = 'name ' + w[2]
            if w[1] == 'quest': arch['quests']['deDE'][w[2]] = 'quest ' + w[2]
            if w[1] == 'kill': drops['k'][w[2]] = [int(w[2])]
            if w[1] == 'red':
                with open(p('Amisia/Data/Red.lua'), 'w') as fh: fh.write('-- a dungeon without an entry\n')
    save('tools/scan_archive.json', arch); save('tools/drop_obs.json', drops)
    with open(p('Amisia/Data/ScanDone.lua'), 'w') as fh: fh.write('-- items %d\n' % len(arch['items']))
    print('built: scan archive')
elif sys.argv[1] == 'check':
    if os.path.exists(p('Amisia/Data/Red.lua')):
        print('ok    luacheck (1.0s)')
        print('FAILED tools/tests/test_dungeons.py::test_every_dungeon_has_an_entry - KeyError')
        print('check: 1 failed'); sys.exit(1)
    print('check: all ok')
'''


def sh(*args, cwd):
    return subprocess.run(args, cwd=cwd, check=True, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout


def put(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write(text)


@pytest.fixture
def repo(tmp_path, monkeypatch):
    """A temporary main repository with the fake build tool; auto_data's ROOT points at it."""
    r = str(tmp_path / 'repo')
    put(os.path.join(r, 'tools', 'build.py'), FAKE_BUILD)
    put(os.path.join(r, 'tools', 'scan_archive.json'), json.dumps(
        {'items': {'1': 'name 1'}, 'quests': {'deDE': {}}}, indent=1, sort_keys=True) + '\n')
    put(os.path.join(r, 'tools', 'drop_obs.json'), json.dumps({'k': {}}, indent=1, sort_keys=True) + '\n')
    put(os.path.join(r, 'Amisia', 'Data', 'ScanDone.lua'), '-- items 1\n')
    put(os.path.join(r, 'Amisia_Talents', 'Data', 'TalentData.lua'), f'build="{OLD}",max=51,\n')
    sh('git', 'init', '-q', '-b', 'main', cwd=r)
    sh('git', '-c', 'user.name=t', '-c', 'user.email=t@t', 'add', '-A', cwd=r)
    sh('git', '-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '-q', '-m', 'start', cwd=r)
    sh('git', 'config', 'user.name', 't', cwd=r)
    sh('git', 'config', 'user.email', 't@t', cwd=r)
    monkeypatch.setattr(auto_data, 'ROOT', r)
    monkeypatch.delenv(auto_data.SV_OFF_ENV, raising=False)
    return r


def sv_args(tmp_path, **kw):
    a = look_args(tmp_path, sv=str(tmp_path / 'sv' / 'Amisia.lua'), force_sv=False)
    os.makedirs(a.wago, exist_ok=True)
    vars(a).update(kw)
    return a


def write_sv(args, body, age):
    """The SavedVariables with body, last written age seconds ago (real time)."""
    put(args.sv, 'AmisiaDB = {\n}\n' + body)
    t = time.time() - age
    os.utime(args.sv, (t, t))


def branches(r, pattern='auto/*'):
    return sh('git', 'for-each-ref', '--format=%(refname:short)', f'refs/heads/{pattern}', cwd=r).split()


def main_state(r):
    """Everything of the main checkout a run must not touch: its commit, its files, its worktrees."""
    files = {}
    for d, _, names in os.walk(r):
        if '.git' in d.split(os.sep):
            continue
        for n in names:
            with open(os.path.join(d, n), 'rb') as fh:
                files[os.path.relpath(os.path.join(d, n), r)] = fh.read()
    return (sh('git', 'rev-parse', 'HEAD', cwd=r), sh('git', 'status', '--porcelain', cwd=r), files,
            sh('git', 'worktree', 'list', cwd=r).count('\n'))


def run_c(args, now=None):
    out = []
    rc = auto_data.sv_trigger(args, OLD, now=time.time() if now is None else now, log=out.append)
    return rc, '\n'.join(out)


def test_a_changed_file_is_taken_over_after_settle_and_gap(repo, tmp_path):
    args = sv_args(tmp_path)
    before = main_state(repo)
    write_sv(args, '-- item 25\n-- item 26\n-- quest 8\n-- kill 7\n', age=60)
    rc, out = run_c(args)
    assert rc == 0 and 'waiting until it settles' in out and branches(repo) == []
    write_sv(args, '-- item 25\n-- item 26\n-- quest 8\n-- kill 7\n', age=auto_data.SV_SETTLE + 60)
    rc, out = run_c(args)
    day = time.strftime('%Y-%m-%d')
    assert rc == 0 and branches(repo) == [f'auto/sv-{day}']
    text = status(args)
    assert f'übernommen auf Branch auto/sv-{day} (' in text and 'Prüfung grün.' in text
    assert 'Neu gegenüber main: 2 Items, 1 Questnamen, 1 Kills.' in text
    assert 'Amisia/Data/ScanDone.lua' in text and 'tools/scan_archive.json' in text
    assert 'Zum Veröffentlichen: build.py data auf main, dann build.py release.' in text
    # the branch has the build's archives; the main checkout, its commit and its worktrees are untouched
    assert '"25": "name 25"' in sh('git', 'show', f'auto/sv-{day}:tools/scan_archive.json', cwd=repo)
    assert main_state(repo) == before
    assert not os.path.exists(args.worktree), 'the worktree is removed again'
    # the same file again: nothing
    first = sh('git', 'rev-parse', f'auto/sv-{day}', cwd=repo)
    rc, out = run_c(args)
    assert rc == 0 and 'unchanged' in out
    # a new logout inside the gap waits; --force-sv takes it now and moves the day's branch
    write_sv(args, '-- item 25\n-- item 26\n-- item 27\n-- quest 8\n-- kill 7\n', age=auto_data.SV_SETTLE + 60)
    rc, out = run_c(args)
    assert rc == 0 and 'next take-over from' in out
    assert sh('git', 'rev-parse', f'auto/sv-{day}', cwd=repo) == first
    args.force_sv = True
    rc, out = run_c(args)
    args.force_sv = False
    assert rc == 0 and sh('git', 'rev-parse', f'auto/sv-{day}', cwd=repo) != first
    assert 'Neu gegenüber main: 3 Items' in status(args), 'counted against main, not against the earlier branch'
    assert branches(repo) == [f'auto/sv-{day}'] and main_state(repo) == before
    # after the gap a new file is taken over by itself
    write_sv(args, '-- item 28\n', age=auto_data.SV_SETTLE + 60)
    rc, out = run_c(args, now=time.time() + auto_data.SV_GAP)
    assert rc == 0 and 'Neu gegenüber main: 1 Items.' in status(args)


def test_an_unchanged_content_does_nothing(repo, tmp_path):
    args = sv_args(tmp_path)
    write_sv(args, '-- item 25\n', age=auto_data.SV_SETTLE + 60)
    assert run_c(args)[0] == 0
    sha = sh('git', 'rev-parse', f'auto/sv-{time.strftime("%Y-%m-%d")}', cwd=repo)
    # Syncthing writes the same bytes again later: a new mtime, the same hash
    write_sv(args, '-- item 25\n', age=auto_data.SV_SETTLE + 30)
    rc, out = run_c(args, now=time.time() + auto_data.SV_GAP)
    assert rc == 0 and 'content unchanged' in out
    assert sh('git', 'rev-parse', f'auto/sv-{time.strftime("%Y-%m-%d")}', cwd=repo) == sha
    with open(os.path.join(args.state_dir, auto_data.SV_STATE), encoding='utf-8') as fh:
        assert json.load(fh)['mtime'] == os.path.getmtime(args.sv), 'the next run skips the hash'


def test_nothing_new_is_one_line_and_no_branch(repo, tmp_path):
    args = sv_args(tmp_path)
    before = main_state(repo)
    write_sv(args, '-- nothing the build keeps\n', age=auto_data.SV_SETTLE + 60)
    rc, out = run_c(args)
    assert rc == 0 and branches(repo) == []
    block = auto_data.split_status(args.state_dir)[1]
    assert len(block) == 1 and block[0].startswith('Spielstand vom ') and block[0].endswith(': nichts Neues gegenüber main.')
    assert main_state(repo) == before and not os.path.exists(args.worktree)


def test_a_red_check_is_reported_and_the_branch_kept(repo, tmp_path):
    args = sv_args(tmp_path)
    before = main_state(repo)
    write_sv(args, '-- item 30\n-- red\n', age=auto_data.SV_SETTLE + 60)
    rc, out = run_c(args)
    day = time.strftime('%Y-%m-%d')
    assert rc == 1 and branches(repo) == [f'auto/sv-{day}']
    block = auto_data.split_status(args.state_dir)[1]
    assert block[0].endswith('Prüfung ROT:')
    assert '  FAILED tools/tests/test_dungeons.py::test_every_dungeon_has_an_entry - KeyError' in block
    assert '  check: 1 failed' in block and block[-1].startswith('Vor dem nächsten Release klären')
    assert 'Amisia/Data/Red.lua' in sh('git', 'show', '--stat', f'auto/sv-{day}', cwd=repo)
    assert main_state(repo) == before and not os.path.exists(args.worktree)


def test_a_broken_file_is_a_status_line(repo, tmp_path):
    args = sv_args(tmp_path)
    put(args.sv, 'garbage, no table\n')
    os.utime(args.sv, (time.time() - 900,) * 2)
    rc, out = run_c(args)
    assert rc == 1 and 'nicht lesbar (keine Tabelle AmisiaDB' in status(args) and branches(repo) == []
    # a file the build's parser refuses: the build's own message, no branch, the worktree gone
    write_sv(args, 'BROKEN\n', age=900)
    rc, out = run_c(args, now=time.time() + auto_data.SV_GAP)
    text = status(args)
    assert rc == 1 and 'build.py data ist damit fehlgeschlagen, nichts übernommen:' in text
    assert 'unexpected symbol near "BROKEN"' in text and branches(repo) == []
    assert not os.path.exists(args.worktree)
    # it is not tried again until the file changes
    assert 'unchanged' in run_c(args, now=time.time() + 2 * auto_data.SV_GAP)[1]


def test_dry_run_and_the_switch(repo, tmp_path, monkeypatch):
    args = sv_args(tmp_path, dry_run=True)
    write_sv(args, '-- item 25\n', age=900)
    rc, out = run_c(args)
    assert rc == 0 and f'would take over {args.sv}' in out and 'auto/sv-' in out
    assert branches(repo) == [] and not os.path.exists(os.path.join(args.state_dir, auto_data.SV_STATE))
    args.dry_run = False
    monkeypatch.setenv(auto_data.SV_OFF_ENV, '0')
    assert 'trigger off' in run_c(args)[1] and branches(repo) == []
    monkeypatch.delenv(auto_data.SV_OFF_ENV)
    put(os.path.join(args.state_dir, auto_data.SV_OFF_FILE), '')
    assert 'trigger off' in run_c(args)[1]
    os.remove(os.path.join(args.state_dir, auto_data.SV_OFF_FILE))
    assert run_c(args)[0] == 0 and len(branches(repo)) == 1
    assert 'no SavedVariables' in run_c(sv_args(tmp_path, sv=str(tmp_path / 'none.lua')))[1]


def test_a_dirty_main_checkout_does_not_matter(repo, tmp_path):
    """The work happens from the committed main in the worktree: an edit in the main checkout neither goes
    into the branch nor gets lost."""
    args = sv_args(tmp_path)
    put(os.path.join(repo, 'tools', 'drop_obs.json'), '{"k": {"half-done": [1]}}\n')
    before = main_state(repo)
    write_sv(args, '-- kill 9\n', age=900)
    assert run_c(args)[0] == 0
    on_branch = sh('git', 'show', f'auto/sv-{time.strftime("%Y-%m-%d")}:tools/drop_obs.json', cwd=repo)
    assert '"9"' in on_branch and 'half-done' not in on_branch
    assert main_state(repo) == before


def test_only_the_newest_sv_branches_stay(repo):
    for d in range(1, 8):
        sh('git', 'branch', f'auto/sv-2026-11-0{d}', cwd=repo)
    sh('git', 'branch', 'auto/data-1.60.1.70000', cwd=repo)
    auto_data.prune_sv_branches()
    assert branches(repo, 'auto/sv-*') == [f'auto/sv-2026-11-0{d}' for d in range(3, 8)]
    assert branches(repo, 'auto/data-*') == ['auto/data-1.60.1.70000'] and 'main' in sh('git', 'branch', cwd=repo)


def test_the_block_keeps_the_build_report_and_the_look(tmp_path):
    d = str(tmp_path)
    auto_data.write_report(d, {}, ['Amisia-Daten für Client-Build X: bereit', 'Prüfung grün.', '', 'Neu in diesem Build:', 'Items: 2 new'])
    auto_data.set_status_line(d, auto_data.WAGO_LINE + ', 2026-11-13 08:00): nichts Neues.')
    auto_data.set_sv_block(d, ['Spielstand vom 2026-11-13 12:01: nichts Neues gegenüber main.'])
    auto_data.set_sv_block(d, ['Spielstand vom 2026-11-13 19:01: übernommen auf Branch auto/sv-2026-11-13 (abc1234), Prüfung grün.',
                               'Neu gegenüber main: 3 Items.'])
    auto_data.set_status_line(d, auto_data.WAGO_LINE + ', 2026-11-14 08:00): nichts Neues.')
    with open(os.path.join(d, 'amisia-data.txt'), encoding='utf-8') as fh:
        lines = fh.read().splitlines()
    assert lines == ['Amisia-Daten für Client-Build X: bereit', 'Prüfung grün.', '', 'Neu in diesem Build:', 'Items: 2 new', '',
                     'Spielstand vom 2026-11-13 19:01: übernommen auf Branch auto/sv-2026-11-13 (abc1234), Prüfung grün.',
                     'Neu gegenüber main: 3 Items.', '',
                     'wago.tools (täglich, 2026-11-14 08:00): nichts Neues.'], 'one block, the newest; the look last'


def test_a_new_build_report_keeps_the_block(repo, tmp_path, monkeypatch):
    """build_branch rewrites the status file: the block of the SavedVariables and the look come back."""
    args = sv_args(tmp_path)
    os.makedirs(args.state_dir)
    with open(os.path.join(args.state_dir, auto_data.SV_STATE), 'w', encoding='utf-8') as fh:
        json.dump({'lines': ['Spielstand vom 2026-11-13 12:01: nichts Neues gegenüber main.']}, fh)
    with open(os.path.join(args.state_dir, auto_data.WAGO_STATE), 'w', encoding='utf-8') as fh:
        json.dump({'line': auto_data.WAGO_LINE + ', 2026-11-13 08:00): nichts Neues.'}, fh)
    monkeypatch.setattr(auto_data, 'run', lambda cmd, cwd: (0, 'check: all ok'))
    assert auto_data.build_branch(args, NEW, OLD, 'wago.tools') == 0
    rest, block, look = auto_data.split_status(args.state_dir)
    assert rest[0].startswith(f'Amisia-Daten für Client-Build {NEW}') and block == ['Spielstand vom 2026-11-13 12:01: nichts Neues gegenüber main.']
    assert look.endswith('nichts Neues.') and not os.path.exists(args.worktree)


def test_a_stale_report_is_replaced_when_main_has_the_build(tmp_path):
    args = look_args(tmp_path)
    state = {'build': NEW, 'branch': f'auto/data-{NEW}', 'commit': 'bbe0bfc', 'result': 'failed', 'at': '2026-11-13 09:17',
             'main': OLD, 'trigger': 'export'}
    auto_data.write_report(args.state_dir, state, [f'Amisia-Daten für Client-Build {NEW} (2026-11-13 09:17): FEHLER', 'build.py check ist rot.'])
    auto_data.set_sv_block(args.state_dir, ['Spielstand vom 2026-11-13 12:01: nichts Neues gegenüber main.'])
    auto_data.set_status_line(args.state_dir, auto_data.WAGO_LINE + ', 2026-11-13 08:00): nichts Neues.')
    assert auto_data.settle_stale(args, OLD, dict(state), log=lambda *_: None) is False, 'main is older: the report stays'
    args.dry_run = True
    assert auto_data.settle_stale(args, NEW, dict(state), log=lambda *_: None) is True and 'FEHLER' in status(args)
    args.dry_run = False
    assert auto_data.settle_stale(args, NEW, state, log=lambda *_: None) is True
    rest, block, look = auto_data.split_status(args.state_dir)
    assert rest == [f'Amisia-Daten für Client-Build {NEW}: main hat diese Daten inzwischen (bemerkt {state["settled"]}); '
                    f'der Bericht vom 2026-11-13 09:17 (FEHLER, Branch auto/data-{NEW}) ist erledigt.']
    assert block and look, 'the block and the look stay'
    saved = auto_data.load_state(os.path.join(args.state_dir, 'amisia-data.json'))
    assert saved['build'] == NEW and saved['settled']
    assert auto_data.settle_stale(args, NEW, saved, log=lambda *_: None) is False, 'once'


def run_main(args, monkeypatch, look_builds=False):
    """main() of the temporary repository with A's build, B, D and C recorded."""
    calls = []
    monkeypatch.setattr(auto_data, 'build_branch', lambda a, b, m, t: calls.append(('build', b, t)) or 0)

    def look(a, on_main, state, build=None):
        calls.append(('look',))
        return build(a, NEW, on_main, 'wago.tools') if look_builds else 0
    monkeypatch.setattr(auto_data, 'daily_look', look)
    monkeypatch.setattr(auto_data, 'sources_trigger', lambda a, on_main=None: calls.append(('sources', on_main)) or 0)
    monkeypatch.setattr(auto_data, 'sv_trigger', lambda a, on_main: calls.append(('sv', on_main)) or 0)
    argv = ['--state-dir', args.state_dir, '--wago', args.wago, '--worktree', args.worktree, '--sv', args.sv]
    assert auto_data.main(argv) == 0
    return calls


def test_a_new_client_build_comes_before_the_savedvariables(repo, tmp_path, monkeypatch):
    args = sv_args(tmp_path)
    # nothing for A and B: C runs, with main's build
    assert run_main(args, monkeypatch) == [('look',), ('sources', OLD), ('sv', OLD)]
    # B builds a new client build: C waits for the next run
    assert run_main(args, monkeypatch, look_builds=True) == [('look',), ('build', NEW, 'wago.tools')]
    # A has a complete, settled export: A builds, neither B nor C runs
    write(os.path.join(args.wago, f'_export.{NEW}.txt'), 'Item\tok\tx\n', 0)
    write(os.path.join(args.wago, f'Item.{NEW}.csv'), 'ID\n', 0)
    os.utime(os.path.join(args.wago, f'_export.{NEW}.txt'), (time.time() - 900,) * 2)
    os.utime(os.path.join(args.wago, f'Item.{NEW}.csv'), (time.time() - 900,) * 2)
    assert run_main(args, monkeypatch) == [('build', NEW, 'export')]
    # the export still arriving (a table missing): it waits, and so does C
    os.remove(os.path.join(args.wago, f'Item.{NEW}.csv'))
    assert run_main(args, monkeypatch) == [('look',)]
    # tried already (A's state): C runs again
    with open(os.path.join(args.state_dir, 'amisia-data.json'), 'w', encoding='utf-8') as fh:
        json.dump({'build': NEW, 'result': 'failed'}, fh)
    assert run_main(args, monkeypatch) == [('look',), ('sources', OLD), ('sv', OLD)]
    # a wago.tools fetch that came back incomplete for a newer build: C waits too
    os.remove(os.path.join(args.wago, f'_export.{NEW}.txt'))
    os.remove(os.path.join(args.state_dir, 'amisia-data.json'))
    with open(os.path.join(args.state_dir, auto_data.WAGO_STATE), 'w', encoding='utf-8') as fh:
        json.dump({'answer': NEW, 'result': 'fetch incomplete'}, fh)
    assert run_main(args, monkeypatch) == [('look',)]


def test_main_dry_run_names_what_c_would_do(repo, tmp_path, monkeypatch, capsys):
    args = sv_args(tmp_path)
    write_sv(args, '-- item 25\n', age=900)
    monkeypatch.setenv(auto_data.WAGO_OFF_ENV, '0')
    argv = ['--state-dir', args.state_dir, '--wago', args.wago, '--worktree', args.worktree, '--sv', args.sv, '--dry-run']
    assert auto_data.main(argv) == 0
    out = capsys.readouterr().out
    assert f'would take over {args.sv}' in out and branches(repo) == []


def test_the_failing_lines_are_the_steps_and_tests():
    out = '\n'.join(['ok    luacheck (9.5s)', 'FAIL  tool tests (pytest tools/tests) (32.9s)',
                     "        E       FileNotFoundError: [Errno 2] No such file or directory: 'x'",
                     "                    raise RuntimeError('git worktree add failed')",
                     '        FAILED tools/tests/test_auto_data.py::test_one', 'ok    TOC (0.0s)', 'check: 1 failed'])
    assert auto_data.failing_lines(out) == ['FAIL  tool tests (pytest tools/tests) (32.9s)',
                                            '        FAILED tools/tests/test_auto_data.py::test_one', 'check: 1 failed']
    assert auto_data.failing_lines('a\nb\ncheck: 2 failed', n=2) == ['b', 'check: 2 failed'], 'no step line: the end'


def test_the_pc_scripts_go_out_as_committed(tmp_path):
    # D-154: the committed version of main, written only when it differs, nothing from a file being edited.
    # The test reads HEAD, not main: the check of a release tag runs on a checkout without a branch main.
    import auto_data as ad
    out = tmp_path / 'pc'
    assert ad.publish_pc_scripts('HEAD', out=str(out)) == ['export_db2.ps1', 'install_export_task.ps1', 'install_junctions.ps1']
    assert (out / 'export_db2.ps1').read_bytes() == ad.subprocess.run(
        ['git', 'show', 'HEAD:tools/export_db2.ps1'], cwd=ad.ROOT, stdout=ad.subprocess.PIPE).stdout
    assert ad.publish_pc_scripts('HEAD', out=str(out)) == [], 'unchanged: nothing written'
    assert ad.publish_pc_scripts('HEAD', out=str(out), files=('tools/no_such_file.ps1',)) == []


# ---------------------------------------------------------------- trigger D: the open sources (D-211)
SRC_OUT = """foreverdb: GPL-3.0 ...; revision r1; 19 files, 10 bytes ({fdb} downloaded, 4 unchanged)
droptables: data CC BY-SA 4.0 ...; revision r2; 5 files, 9 bytes (0 downloaded, 5 unchanged)
eglink: CC BY 4.0 (LICENSE); revision {rev}; 155 files, 8 bytes ({eg} downloaded, 114 unchanged)
spf: GPL-3.0-or-later (LICENSE); revision r4; 5 files, 7 bytes (0 downloaded, 5 unchanged)
69 requests; then: python3 tools/build.py data (it reads the cache, never the network)
"""


def run_d(args, now, fetched=(0, 0), rc=0, build=None, on_main=OLD, rev='r3'):
    out, calls = [], []

    def fetch(only=()):
        calls.append('fetch')
        return rc, SRC_OUT.format(fdb=fetched[0], eg=fetched[1], rev=rev) if rc == 0 else 'urlopen error timed out\n'

    def fake_build(*a):
        calls.append(('build',) + a[1:])
        return build(*a) if build else ('ok', [a[1] + ': gebaut.'], a[3], 'abc1234')
    code = auto_data.sources_trigger(args, now=now, fetch=fetch, build=fake_build, on_main=on_main, log=out.append)
    return code, '\n'.join(out), calls


def src_block(args):
    return auto_data.split_parts(args.state_dir)[3]


def test_the_sources_are_looked_at_once_a_day(tmp_path):
    args = sv_args(tmp_path, sources_now=False)
    # the first run builds once even without a download: the caches may have been refreshed by hand
    rc, out, calls = run_d(args, now=1000 - auto_data.DAILY)
    assert rc == 0 and len(calls) == 2 and 'Neue Dateien der Quellen: keine, neuer Stand im Cache.' in src_block(args)
    rc, out, calls = run_d(args, now=1000)
    assert rc == 0 and calls == ['fetch'], 'nothing new, the same revisions: no build'
    assert src_block(args)[0].endswith('nichts Neues (droptables, eglink, foreverdb, spf unverändert).')
    assert run_d(args, now=1000 + auto_data.DAILY - 1)[2] == [], 'once a day'
    args.sources_now = True
    assert run_d(args, now=1000 + 10)[2] == ['fetch'], '--sources-now runs it at once'
    args.sources_now = False
    assert run_d(args, now=1000 + 10 + auto_data.DAILY)[2] == ['fetch']


def test_new_files_build_a_branch_of_their_own(tmp_path):
    args = sv_args(tmp_path, sources_now=False)
    day = time.strftime('%Y-%m-%d', time.localtime(5000))
    rc, out, calls = run_d(args, now=5000, fetched=(3, 41))
    head = auto_data.SRC_HEAD + ', ' + auto_data.stamp(5000) + ')'
    assert rc == 0 and calls == ['fetch', ('build', head, [], f'auto/sources-{day}',
                                           f'Offene Quellen vom {day} eingebaut', OLD, 'auto/sources-')]
    assert src_block(args) == [head + ': gebaut.', 'Neue Dateien der Quellen: eglink 41, foreverdb 3.']
    with open(os.path.join(args.state_dir, auto_data.SRC_STATE), encoding='utf-8') as fh:
        rec = json.load(fh)
    assert rec['result'] == 'ok' and rec['branch'] == f'auto/sources-{day}' and rec['got']['eglink'] == 41
    assert rec['lines'] == src_block(args), 'kept for the next build report'
    # a source with a new revision but no download (refreshed by hand): built once
    rc, out, calls = run_d(args, now=5000 + auto_data.DAILY // 2, rev='r9', build=lambda *a: ('ok', ['b'], 'x', 'y'))
    assert calls == [] , 'the same day: not yet'
    args.sources_now = True
    assert len(run_d(args, now=5001, rev='r9')[2]) == 2
    assert run_d(args, now=5002, rev='r9')[2] == ['fetch'], 'that revision is built'
    args.sources_now = False
    # new files that change no generated file: one line
    rc, out, calls = run_d(args, now=5002 + auto_data.DAILY, fetched=(1, 0),
                           build=lambda *a: ('nothing new', ['x'], None, None))
    assert rc == 0 and src_block(args) == [auto_data.SRC_HEAD + ', ' + auto_data.stamp(5002 + auto_data.DAILY)
                                           + '): neue Dateien (foreverdb 1), aber keine Änderung an den Daten.']


def test_a_new_copy_that_fails_the_check_is_held_back(tmp_path):
    """AllTheThings changes many times a day: a copy that turns the check red goes back, the other sources are built
    without it at the next run of the timer, and a day later it is tried again (D-262)."""
    args = sv_args(tmp_path, sources_now=False)
    calls, day = [], auto_data.DAILY

    def go(now, att, result='ok', eg=0):
        def fetch(only=()):
            calls.append(('fetch', tuple(only)))
            out = SRC_OUT.format(fdb=0, eg=eg, rev='r3')
            return 0, out if only else out + f'allthethings: MIT; revision {att[0]}; 173 files ({att[1]} downloaded, 9 unchanged)\n'

        def build(*a):
            calls.append('build')
            return result, [a[1] + ': gebaut.'], a[3], 'abc1234'

        def back():
            calls.append('back')
            return 0, ''
        del calls[:]
        rc = auto_data.sources_trigger(args, now=now, fetch=fetch, build=build, on_main=OLD, log=lambda *_: None, back=back)
        return rc, list(calls), src_block(args)
    assert go(1000, ('a1', 0))[1] == [('fetch', ()), 'build']
    rc, did, block = go(1000 + day, ('a2', 5), 'failed', eg=2)
    assert rc == 1 and did == [('fetch', ()), 'build', 'back']
    assert block[-1] == 'Der alte Stand von allthethings ist zurück; der nächste Lauf baut ohne den neuen.'
    # the timer's next run, 15 minutes later: only the open sources, whose news of the red run are built now
    with open(os.path.join(args.state_dir, auto_data.SRC_STATE), encoding='utf-8') as fh:
        rec = json.load(fh)
    assert rec['at'] is None and rec['revisions']['allthethings'] == 'a1'
    rec['revisions']['eglink'] = 'before'          # what the red run brought was never built
    with open(os.path.join(args.state_dir, auto_data.SRC_STATE), 'w', encoding='utf-8') as fh:
        json.dump(rec, fh)
    rc, did, block = go(1900 + day, ('a2', 5))
    assert rc == 0 and did == [('fetch', auto_data.SRC_OPEN), 'build'] and block[-1].startswith('Zurückgestellt bis morgen: allthethings')
    assert go(2000 + day, ('a2', 5))[1] == [], 'once a day again'
    assert go(1900 + 2 * day, ('a3', 7))[1] == [('fetch', ()), 'build'], 'the next day with the new copy'
    # the open sources alone never go back
    assert go(1900 + 3 * day, ('a3', 0), 'failed', eg=4)[1] == [('fetch', ()), 'build']


def test_a_build_that_broke_off_is_tried_again_the_next_day(tmp_path):
    # 2026-12-17: `build.py data` stopped at the weights; the revision counted as built and would never have come back
    args = sv_args(tmp_path, sources_now=False)
    run_d(args, now=1000)
    day = auto_data.DAILY

    def broke(*a):
        return 'failed', ['data fehlgeschlagen'], None, None

    def crashed(*a):
        raise RuntimeError('git worktree add failed')
    assert run_d(args, now=1000 + day, rev='r9', build=broke)[0] == 1
    assert run_d(args, now=1001 + day, rev='r9')[2] == [], 'still once a day'
    assert run_d(args, now=1000 + 2 * day, rev='r9', build=crashed)[0] == 1
    # a red check left a branch to look at: built, not again
    rc, out, calls = run_d(args, now=1000 + 3 * day, rev='r9', build=lambda *a: ('failed', ['Prüfung rot'], a[3], 'abc'))
    assert rc == 1 and len(calls) == 2, 'the same revision once more'
    assert run_d(args, now=1000 + 4 * day, rev='r9')[2] == ['fetch'], 'that revision is built'


def test_a_failed_download_is_a_line_and_counts_for_the_day(tmp_path):
    args = sv_args(tmp_path, sources_now=False)
    rc, out, calls = run_d(args, now=100, rc=1)
    assert rc == 1 and calls == ['fetch'] and 'Laden fehlgeschlagen, nichts gebaut:' in src_block(args)[0]
    assert '  urlopen error timed out' in src_block(args)
    assert run_d(args, now=200)[2] == [], 'not again the same day'

    def broken(*a):
        raise RuntimeError('git worktree add failed')
    args.sources_now = True
    rc, out, calls = run_d(args, now=300, fetched=(2, 0), build=broken)
    assert rc == 1 and src_block(args)[0].endswith('abgebrochen (RuntimeError: git worktree add failed).')


def test_the_switch_and_dry_run_of_the_sources(tmp_path, monkeypatch):
    args = sv_args(tmp_path, sources_now=False, dry_run=True)
    rc, out, calls = run_d(args, now=100)
    assert rc == 0 and calls == [] and 'would run build.py sources' in out
    assert not os.path.exists(os.path.join(args.state_dir, auto_data.SRC_STATE))
    args.dry_run = False
    monkeypatch.setenv(auto_data.SRC_OFF_ENV, 'off')
    assert run_d(args, now=100)[2] == [] and 'trigger off' in run_d(args, now=100)[1]
    monkeypatch.delenv(auto_data.SRC_OFF_ENV)
    put(os.path.join(args.state_dir, auto_data.SRC_OFF_FILE), '')
    assert run_d(args, now=100)[2] == []
    os.remove(os.path.join(args.state_dir, auto_data.SRC_OFF_FILE))
    assert run_d(args, now=100)[2][0] == 'fetch'


def test_the_sources_block_keeps_the_other_parts(tmp_path):
    d = str(tmp_path)
    auto_data.write_report(d, {}, ['Amisia-Daten für Client-Build X: bereit', 'Prüfung grün.'])
    auto_data.set_sv_block(d, ['Spielstand vom 2026-12-10 12:00: nichts Neues gegenüber main.'])
    auto_data.set_status_line(d, auto_data.WAGO_LINE + ', 2026-12-10 10:53): nichts Neues.')
    auto_data.set_src_block(d, [auto_data.SRC_HEAD + ', 2026-12-10 11:00): gebaut.', 'Neue Dateien der Quellen: foreverdb 3.'])
    # the other parts written again keep the block of the sources
    auto_data.set_status_line(d, auto_data.WAGO_LINE + ', 2026-12-11 10:53): nichts Neues.')
    auto_data.set_sv_block(d, ['Spielstand vom 2026-12-11 12:00: nichts Neues gegenüber main.'])
    # a new build report keeps them from their state files (as build_branch does)
    auto_data.write_report(d, {}, ['Amisia-Daten für Client-Build Y: bereit'])
    with open(os.path.join(d, auto_data.SV_STATE), 'w', encoding='utf-8') as fh:
        json.dump({'lines': ['Spielstand vom 2026-12-11 12:00: nichts Neues gegenüber main.']}, fh)
    with open(os.path.join(d, auto_data.WAGO_STATE), 'w', encoding='utf-8') as fh:
        json.dump({'line': auto_data.WAGO_LINE + ', 2026-12-11 10:53): nichts Neues.'}, fh)
    with open(os.path.join(d, auto_data.SRC_STATE), 'w', encoding='utf-8') as fh:
        json.dump({'lines': [auto_data.SRC_HEAD + ', 2026-12-10 11:00): gebaut.', 'Neue Dateien der Quellen: foreverdb 3.']}, fh)
    auto_data.keep_parts(d)
    with open(os.path.join(d, 'amisia-data.txt'), encoding='utf-8') as fh:
        lines = fh.read().splitlines()
    assert lines == ['Amisia-Daten für Client-Build Y: bereit', '',
                     'Spielstand vom 2026-12-11 12:00: nichts Neues gegenüber main.', '',
                     'wago.tools (täglich, 2026-12-11 10:53): nichts Neues.', '',
                     'Offene Quellen (täglich, 2026-12-10 11:00): gebaut.', 'Neue Dateien der Quellen: foreverdb 3.']


def test_a_sources_build_on_the_real_worktree(repo, tmp_path, monkeypatch):
    """data_on_branch without --sv: the branch auto/sources-<day> from main, the check, main untouched."""
    args = sv_args(tmp_path)
    before = main_state(repo)
    monkeypatch.setenv('FAKE_SOURCES', 'raid loot')
    day = time.strftime('%Y-%m-%d')
    result, lines, branch, commit = auto_data.data_on_branch(
        args, 'Offene Quellen (täglich, x)', [], f'auto/sources-{day}', f'Offene Quellen vom {day} eingebaut', OLD,
        auto_data.SRC_BRANCH)
    assert result == 'ok' and branch == f'auto/sources-{day}' and branches(repo) == [branch]
    assert lines[0] == f'Offene Quellen (täglich, x): übernommen auf Branch {branch} ({commit}), Prüfung grün.'
    assert 'raid loot' in sh('git', 'show', f'{branch}:Amisia/Data/Sources.lua', cwd=repo)
    assert f'Offene Quellen vom {day} eingebaut (automatisch gebaut, Prüfung grün)' in sh('git', 'log', '-1', branch, cwd=repo)
    assert main_state(repo) == before and not os.path.exists(args.worktree)
    monkeypatch.delenv('FAKE_SOURCES')
    assert auto_data.data_on_branch(args, 'h', [], f'auto/sources-{day}', 't', OLD, auto_data.SRC_BRANCH)[0] == 'nothing new'



# ---------------------------------------------------------------- step E: green data to the own PC (F-344, D-253)
def pc_args(tmp_path, **kw):
    a = argparse.Namespace(state_dir=str(tmp_path / 'auto'), release_dir=str(tmp_path / 'release'), dry_run=False,
                           pc_now=False)
    vars(a).update(kw)
    return a


def commit_on(r, branch, files, subject, start='main'):
    """A commit on branch (made from start) that writes files {path: text}; returns its full id."""
    sh('git', 'checkout', '-q', '-B', branch, start, cwd=r)
    for path, text in files.items():
        put(os.path.join(r, path), text)
    sh('git', 'add', '-A', cwd=r)
    sh('git', 'commit', '-q', '-m', subject, cwd=r)
    c = sh('git', 'rev-parse', 'HEAD', cwd=r).strip()
    sh('git', 'checkout', '-q', 'main', cwd=r)
    return c


GREEN = 'Spielstand vom 2026-12-20 übernommen (automatisch gebaut, Prüfung grün)'
RED = 'Spielstand vom 2026-12-20 übernommen (automatisch gebaut, Prüfung rot)'
MORNING = time.mktime((2026, 12, 21, 7, 0, 0, 0, 0, -1))


def pc_run(args, now=MORNING):
    log = []
    rc = auto_data.pc_trigger(args, now=now, errors=lambda: [], log=log.append)
    return rc, log


@pytest.fixture
def released(repo, monkeypatch):
    """The repo with the release tag v1.0.0 on main and no switch set."""
    monkeypatch.delenv(auto_data.PC_OFF_ENV, raising=False)
    sh('git', 'tag', 'v1.0.0', cwd=repo)
    return repo


def test_green_data_goes_to_the_pc_once_a_day_from_six(released, tmp_path):
    args = pc_args(tmp_path)
    c = commit_on(released, 'auto/sv-2026-12-20', {'Amisia/Data/ScanDone.lua': '-- items 2\n'}, GREEN)
    before = main_state(released)
    assert pc_run(args, now=time.mktime((2026, 12, 21, 5, 59, 0, 0, 0, -1)))[1] == [], 'not before six'
    rc, log = pc_run(args)
    assert rc == 0 and 'auto/sv-2026-12-20' in log[0] and 'kopiert' in log[0], log
    rel = args.release_dir
    with open(os.path.join(rel, 'Amisia', 'Data', 'ScanDone.lua'), encoding='utf-8') as fh:
        assert fh.read() == '-- items 2\n'
    assert auto_data.read_marker(rel) == c
    assert os.path.isdir(os.path.join(rel, 'Amisia_Talents')) and not os.path.exists(os.path.join(rel, 'tools'))
    assert main_state(released) == before, 'the main checkout stays as it was'
    assert 'Auf dem PC (2026-12-21 07:00): auto/sv-2026-12-20' in status(args)
    assert pc_run(args, now=MORNING + 3600)[1] == [], 'once a day'
    log = pc_run(args, now=MORNING + 86400)[1]
    assert 'ist schon auf dem PC' in log[0], log


def test_the_release_folder_keeps_the_syncthing_files_and_drops_the_rest(released, tmp_path):
    args = pc_args(tmp_path)
    for name in ('.stfolder', '.stignore', 'Amisia_Old'):
        put(os.path.join(args.release_dir, name, 'x') if name != '.stignore' else os.path.join(args.release_dir, name), 'x')
    commit_on(released, 'auto/sv-2026-12-20', {'Amisia/Data/ScanDone.lua': '-- items 2\n'}, GREEN)
    assert pc_run(args)[0] == 0
    names = set(os.listdir(args.release_dir))
    assert {'.stfolder', '.stignore', 'Amisia', auto_data.PC_MARKER} <= names and 'Amisia_Old' not in names


def test_red_or_older_than_the_release_stays_off_the_pc(released, tmp_path):
    args = pc_args(tmp_path)
    commit_on(released, 'auto/sv-2026-12-20', {'Amisia/Data/ScanDone.lua': '-- items 2\n'}, RED)
    log = pc_run(args)[1]
    assert 'kein grüner Datenstand' in log[0] and not os.path.exists(args.release_dir)
    # a green branch made before the newest release
    old = commit_on(released, 'auto/sources-2026-12-19', {'Amisia/Data/ScanDone.lua': '-- items 3\n'}, GREEN)
    commit_on(released, 'main', {'Amisia/Core.lua': '-- released code\n'}, 'Amisia 1.0.1')
    sh('git', 'tag', 'v1.0.1', cwd=released)
    log = pc_run(args, now=MORNING + 86400)[1]
    assert 'älter als der Release v1.0.1' in log[0] and old[:8] in log[0] and not os.path.exists(args.release_dir)


def test_untested_code_never_comes_in_with_the_data(released, tmp_path):
    args = pc_args(tmp_path)
    # main has code after the release; the data branch carries it
    commit_on(released, 'main', {'Amisia/Core.lua': '-- new, untested\n'}, 'Neues Feature')
    commit_on(released, 'auto/sv-2026-12-20', {'Amisia/Data/ScanDone.lua': '-- items 2\n'}, GREEN)
    log = pc_run(args)[1]
    assert 'nicht kopiert' in log[0] and 'Amisia/Core.lua' in log[0] and not os.path.exists(args.release_dir), log
    # a session copied that code for a test (tools/release_addon.sh writes the marker): now the data may follow
    put(os.path.join(args.release_dir, auto_data.PC_MARKER), sh('git', 'rev-parse', 'main', cwd=released))
    log = pc_run(args, now=MORNING + 86400)[1]
    assert 'kopiert' in log[0] and 'nicht' not in log[0], log


def test_a_session_test_copy_is_never_overwritten(released, tmp_path):
    args = pc_args(tmp_path)
    test_copy = commit_on(released, 'feature', {'Amisia/Core.lua': '-- being tested\n'}, 'Test')
    put(os.path.join(args.release_dir, auto_data.PC_MARKER), test_copy + '\n')
    commit_on(released, 'auto/sv-2026-12-20', {'Amisia/Data/ScanDone.lua': '-- items 2\n'}, GREEN)
    log = pc_run(args)[1]
    assert 'nicht kopiert' in log[0] and auto_data.read_marker(args.release_dir) == test_copy, log
    put(os.path.join(args.release_dir, auto_data.PC_MARKER), 'f' * 40 + '\n')
    log = pc_run(args, now=MORNING + 86400)[1]
    assert 'unbekannter Stand' in log[0], log


def test_the_switch_and_dry_run_of_the_pc_copy(released, tmp_path, monkeypatch):
    args = pc_args(tmp_path)
    commit_on(released, 'auto/sv-2026-12-20', {'Amisia/Data/ScanDone.lua': '-- items 2\n'}, GREEN)
    monkeypatch.setenv(auto_data.PC_OFF_ENV, '0')
    assert 'PC copy off' in pc_run(args)[1][0]
    monkeypatch.delenv(auto_data.PC_OFF_ENV)
    put(os.path.join(args.state_dir, auto_data.PC_OFF_FILE), '')
    assert 'PC copy off' in pc_run(args)[1][0]
    os.remove(os.path.join(args.state_dir, auto_data.PC_OFF_FILE))
    dry = pc_args(tmp_path, dry_run=True)
    log = pc_run(dry)[1]
    assert log[-1].startswith('would copy auto/sv-2026-12-20') and not os.path.exists(args.release_dir)
    assert not os.path.exists(os.path.join(args.state_dir, auto_data.PC_STATE))


def test_the_pc_block_keeps_the_other_parts(tmp_path):
    args = pc_args(tmp_path)
    auto_data.write_status(args.state_dir, ['Amisia-Daten für Client-Build x: bereit'], ['Spielstand vom 1: ok'],
                           'wago.tools (täglich, 1): nichts', ['Offene Quellen (täglich, 1): nichts'])
    auto_data.set_pc_block(args.state_dir, ['Auf dem PC (1): kopiert', 'zweite Zeile'])
    auto_data.set_sv_block(args.state_dir, ['Spielstand vom 2: ok'])
    rest, block, look, src, pc = auto_data.split_parts(args.state_dir)
    assert rest == ['Amisia-Daten für Client-Build x: bereit'] and block == ['Spielstand vom 2: ok']
    assert look.startswith('wago.tools') and src == ['Offene Quellen (täglich, 1): nichts']
    assert pc == ['Auf dem PC (1): kopiert', 'zweite Zeile']


def test_the_release_script_writes_the_marker():
    with open(os.path.join(os.path.dirname(__file__), '..', 'release_addon.sh'), encoding='utf-8') as fh:
        text = fh.read()
    assert f'git rev-parse HEAD > "$REL/{auto_data.PC_MARKER}"' in text
    assert 'FOLDERS=(' + ' '.join(auto_data.ADDON_FOLDERS) + ')' in text
