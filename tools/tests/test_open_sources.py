"""tools/open_sources.py: the fetcher of the four open community sources (D-201). No test touches the network:
the client gets a fake GET and a fake clock."""
import hashlib
import io
import json
import os
import sys
import zipfile

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import open_sources as osrc  # noqa: E402

FDB = 'https://foreverdb.net'
API = 'https://api.github.com/repos'
ROBOTS = """# rules for crawlers; tools welcome
User-agent: *
Allow: /
Disallow: /api/
Disallow: /auth/
Disallow: /feed$

User-agent: ClaudeBot
Allow: /
Disallow: /api/
"""


# ---------------------------------------------------------------- the URL check
@pytest.mark.parametrize('url', [
    f'{FDB}/robots.txt',
    f'{FDB}/downloads/addon-manifest.json',
    f'{FDB}/downloads/ForeverDB.zip?v=2dfb07ac2d',
    f'{FDB}/downloads/addon-data/Loot.lua?v=ced9a7d35f',
    f'{API}/valcheffnet/DropTables/commits/main',
    f'{API}/JIVESCORP/eg-link-output-wowf/git/trees/{"a" * 40}?recursive=1',
    f'{API}/cjber/shortest-path-forever/git/blobs/{"0" * 40}',
])
def test_the_listed_urls_are_allowed(url):
    assert osrc.check_url(url, ROBOTS) == url


@pytest.mark.parametrize('url', [
    f'{FDB}/api/v1/items',                                   # robots.txt and not a download
    f'{FDB}/item/18316',                                     # a page of the site, not the addon data
    f'{FDB}/downloads/ForeverDB-Helper.exe?v=610b335249',    # a program, never
    f'{FDB}/downloads/addon-data/Loot.lua?v=abc&x=1',
    f'{FDB}/downloads/addon-data/../secret.lua',
    f'http://{"foreverdb.net"}/downloads/addon-manifest.json',
    f'https://foreverdb.net:8443/downloads/addon-manifest.json',
    f'{API}/Questie/questiedb/commits/master',               # another repository (questie_data.py)
    f'{API}/valcheffnet/DropTables/contents/data/shared.json',
    f'{API}/valcheffnet/DropTables/git/blobs/{"0" * 40}?recursive=1',
    'https://raw.githubusercontent.com/valcheffnet/DropTables/main/data/shared.json',
    'https://www.wowhead.com/classic/item=18316',
    'https://wago.tools/api/builds',
])
def test_every_other_url_is_refused(url):
    with pytest.raises(osrc.Refused):
        osrc.check_url(url, ROBOTS)


def test_robots_txt_rules():
    assert osrc.robots_allows(ROBOTS, '/downloads/addon-manifest.json')
    assert not osrc.robots_allows(ROBOTS, '/api/v1/items')
    assert not osrc.robots_allows(ROBOTS, '/feed')
    assert osrc.robots_allows(ROBOTS, '/feed/rss')                 # "$" anchors the end
    assert not osrc.robots_allows('User-agent: *\nDisallow: /downloads/\n', '/downloads/ForeverDB.zip')
    assert osrc.robots_allows('User-agent: *\nDisallow: /downloads/\nAllow: /downloads/addon', '/downloads/addon-data/x.lua')
    # a group naming our tool wins over "*"
    assert not osrc.robots_allows('User-agent: *\nAllow: /\n\nUser-agent: Amisia-build-tool\nDisallow: /\n', '/robots2')
    with pytest.raises(osrc.Refused):
        osrc.check_url(f'{FDB}/downloads/addon-manifest.json', 'User-agent: *\nDisallow: /downloads/\n')


# ---------------------------------------------------------------- a fake site
def _zip(files):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w') as zf:
        for name, data in files.items():
            zf.writestr(name, data)
    return buf.getvalue()


def _sha(b):
    return hashlib.sha256(b).hexdigest()


class Site:
    """A fake network: url -> body (bytes); records every URL asked for."""

    def __init__(self, bodies):
        self.bodies, self.asked = dict(bodies), []

    def get(self, url, accept=None, token=None, robots=None):
        osrc.check_url(url, robots)
        self.asked.append(url)
        if url in self.bodies:
            return 200, {}, self.bodies[url]
        return 404, {}, b'not found'


def foreverdb_site(loot=b'-- Data from ForeverDB.net\nLoot = {}\n', bad_hash=False):
    zdata = _zip({'ForeverDB/LICENSE.txt': 'GPL-3.0', 'ForeverDB/NOTICE.txt': 'Data from ForeverDB.net',
                  'ForeverDB/ForeverDB.toc': '## Title: x', 'ForeverDB/Data/Loot.lua': loot,
                  'ForeverDB/Core.lua': 'print(1)', '../evil.lua': 'x', 'ForeverDB/Data/../../evil.lua': 'x'})
    man = {'addon': {'version': '0.86.0', 'url': 'downloads/ForeverDB.zip?v=aaaaaaaaaa', 'sha256': _sha(zdata),
                     'bytes': len(zdata)},
           'data': {'version': '2026-12-05.e9167c3f', 'files': [
               {'path': 'Data/Loot.lua', 'url': 'downloads/addon-data/Loot.lua?v=bbbbbbbbbb',
                'sha256': '0' * 64 if bad_hash else _sha(loot), 'bytes': len(loot)}]}}
    return Site({f'{FDB}/robots.txt': ROBOTS.encode(),
                 f'{FDB}/downloads/addon-manifest.json': json.dumps(man).encode(),
                 f'{FDB}/downloads/ForeverDB.zip?v=aaaaaaaaaa': zdata,
                 f'{FDB}/downloads/addon-data/Loot.lua?v=bbbbbbbbbb': loot})


def client_for(site):
    return osrc.Client(get=site.get, sleep=lambda s: None, pause=0, clock=lambda: 0.0)


def test_foreverdb_checks_the_hash_and_keeps_the_licence(tmp_path):
    site = foreverdb_site()
    res = osrc.refresh(['foreverdb'], str(tmp_path), client_for(site), files=('Loot.lua', 'Gone.lua'), today='2026-12-05')
    assert res['foreverdb']['revision'] == '2026-12-05.e9167c3f'
    folder = tmp_path / 'foreverdb'
    assert (folder / 'addon' / 'NOTICE.txt').read_text() == 'Data from ForeverDB.net'
    assert (folder / 'addon' / 'LICENSE.txt').exists() and (folder / 'addon' / 'Data' / 'Loot.lua').exists()
    assert not (folder / 'addon' / 'Core.lua').exists(), 'code of the addon is not kept'
    assert not list(tmp_path.rglob('evil.lua')), 'a member outside the folder is never written'
    assert (folder / 'Data' / 'Loot.lua').read_bytes().startswith(b'-- Data from ForeverDB.net')
    man = json.loads((folder / '_manifest.json').read_text())
    assert man['licence'].startswith('GPL-3.0') and 'NOTICE.txt' in man['licence']
    assert man['files']['Data/Loot.lua']['sha256'] == _sha((folder / 'Data' / 'Loot.lua').read_bytes())
    assert man['files']['Data/Loot.lua']['got'] == '2026-12-05'
    assert man['files']['ForeverDB.zip']['version'] == '0.86.0'
    assert site.asked[0] == f'{FDB}/robots.txt', 'robots.txt first'
    # a second run asks only robots.txt and the manifest: nothing unchanged is downloaded again
    site.asked.clear()
    res = osrc.refresh(['foreverdb'], str(tmp_path), client_for(site), files=('Loot.lua',), today='2026-12-06')
    assert site.asked == [f'{FDB}/robots.txt', f'{FDB}/downloads/addon-manifest.json']
    assert res['foreverdb']['got'] == 0
    man = json.loads((folder / '_manifest.json').read_text())
    assert man['files']['Data/Loot.lua']['got'] == '2026-12-05', 'the date it came stays'


def test_foreverdb_never_saves_a_file_whose_hash_differs(tmp_path):
    res = osrc.refresh(['foreverdb'], str(tmp_path), client_for(foreverdb_site(bad_hash=True)), files=('Loot.lua',))
    assert res['foreverdb'].startswith('FAILED') and 'SHA-256' in res['foreverdb']
    assert not (tmp_path / 'foreverdb' / 'Data' / 'Loot.lua').exists()


def test_foreverdb_stops_when_robots_txt_disallows_the_downloads(tmp_path):
    site = foreverdb_site()
    site.bodies[f'{FDB}/robots.txt'] = b'User-agent: *\nDisallow: /downloads/\n'
    res = osrc.refresh(['foreverdb'], str(tmp_path), client_for(site), files=('Loot.lua',))
    assert res['foreverdb'].startswith('FAILED') and 'robots.txt' in res['foreverdb']
    assert site.asked == [f'{FDB}/robots.txt']


# ---------------------------------------------------------------- GitHub
def _blob(b):
    return hashlib.sha1(b'blob %d\0' % len(b) + b).hexdigest()


def github_site(repo, files, commit='c' * 40, tree='d' * 40):
    bodies = {f'{API}/{repo}/commits/main': json.dumps({'sha': commit, 'commit': {'tree': {'sha': tree}}}).encode(),
              f'{API}/{repo}/git/trees/{tree}?recursive=1': json.dumps({'truncated': False, 'tree': [
                  {'path': p, 'type': 'blob', 'sha': _blob(b)} for p, b in files.items()]}).encode()}
    for b in files.values():
        bodies[f'{API}/{repo}/git/blobs/{_blob(b)}'] = b
    return Site(bodies)


def test_github_keeps_only_the_data_and_licences_and_never_fetches_twice(tmp_path):
    files = {'data/shared.json': b'{"npcs": {}}', 'data/README.md': b'# data', 'README.md': b'# DropTables',
             'LICENSE': b'All rights reserved', 'LICENSE-DATA': b'CC BY-SA 4.0',
             'DropTables/Core.lua': b'-- code, all rights reserved', 'data/imports/everloot.json': b'{}'}
    site = github_site('valcheffnet/DropTables', files)
    res = osrc.refresh(['droptables'], str(tmp_path), client_for(site), today='2026-12-05')
    folder = tmp_path / 'droptables'
    assert res['droptables']['got'] == 5
    assert (folder / 'data' / 'shared.json').read_bytes() == b'{"npcs": {}}'
    assert not (folder / 'DropTables').exists(), 'the code (all rights reserved) is never downloaded'
    assert not any('Core.lua' in u or _blob(b'{}') in u for u in site.asked)
    man = json.loads((folder / '_manifest.json').read_text())
    assert man['revision'] == 'c' * 40 and 'CC BY-SA 4.0' in man['licence']
    assert man['files']['data/shared.json']['git'] == _blob(b'{"npcs": {}}')
    site.asked.clear()
    osrc.refresh(['droptables'], str(tmp_path), client_for(site))
    assert len(site.asked) == 2 and not any('/git/blobs/' in u for u in site.asked)


def test_eglink_takes_the_forever_builds_and_the_listed_datasets(tmp_path):
    files = {'data/index.json': b'{}', 'DATASETS.md': b'#', 'README.md': b'#', 'LICENSE': b'CC BY 4.0',
             'data/wowf/1.60.1.71309/loot.json': b'[1]', 'data/wowf/1.60.1.71309/vendors.json': b'[2]',
             'data/wowf/1.60.1.71309/hotfixes.enUS.json': b'[3]', 'data/wow_classic_beta/1.60.1.70009/loot.json': b'[4]'}
    osrc.refresh(['eglink'], str(tmp_path), client_for(github_site('JIVESCORP/eg-link-output-wowf', files)))
    folder = tmp_path / 'eglink' / 'data'
    assert sorted(p.name for p in (folder / 'wowf' / '1.60.1.71309').iterdir()) == ['loot.json', 'vendors.json']
    assert not (folder / 'wow_classic_beta').exists()


def test_github_refuses_a_download_that_does_not_match_its_hash_and_a_missing_file(tmp_path):
    files = {'Data/Routes.lua': b'R = {}', 'Data/Transports.lua': b'T = {}', 'Transport/Timetable.lua': b'x', 'LICENSE': b'GPL', 'THIRD_PARTY.md': b'#'}
    site = github_site('cjber/shortest-path-forever', files)
    site.bodies[f'{API}/cjber/shortest-path-forever/git/blobs/{_blob(b"x")}'] = b'tampered'
    res = osrc.refresh(['spf'], str(tmp_path), client_for(site))
    assert res['spf'].startswith('FAILED') and 'git hash' in res['spf']
    assert not (tmp_path / 'spf' / 'Transport' / 'Timetable.lua').exists()
    del files['THIRD_PARTY.md']
    res = osrc.refresh(['spf'], str(tmp_path / 'b'), client_for(github_site('cjber/shortest-path-forever', files)))
    assert res['spf'].startswith('FAILED') and 'THIRD_PARTY.md' in res['spf']


def test_one_request_at_a_time_with_the_pause():
    slept, now = [], [0.0]
    site = Site({f'{FDB}/robots.txt': b''})
    c = osrc.Client(get=site.get, sleep=slept.append, pause=2.0, clock=lambda: now[0])
    c(f'{FDB}/robots.txt')
    now[0] = 0.5
    c(f'{FDB}/robots.txt')
    assert slept == [1.5] and c.requests == 2
    with pytest.raises(osrc.Refused):
        c('https://example.com/')
    assert c.requests == 2, 'a refused URL is never asked'


def test_unknown_source_and_safe_paths():
    with pytest.raises(SystemExit):
        osrc.refresh(['everloot'], '/nonexistent', client_for(Site({})))
    for bad in ('../x', '/etc/passwd', 'a/../b', 'a\\b', ''):
        with pytest.raises(osrc.Refused):
            osrc.safe_rel(bad)


# ---------------------------------------------------------------- reading the cache
def test_read_lua_runs_a_data_file_in_the_sandbox(tmp_path):
    pytest.importorskip('lupa')
    d = tmp_path / 'foreverdb' / 'Data'
    d.mkdir(parents=True)
    (d / 'Meta.lua').write_text(osrc.FOREVERDB_CREDIT_LINE + ', build 1.60.1.71309.\nlocal _, ns = ...\n'
                                'ns.meta = {build="1.60.1.71309", list={3, 4}}\n')
    assert osrc.foreverdb_data('Meta.lua', str(tmp_path)) == {'meta': {'build': '1.60.1.71309', 'list': [3, 4]}}
    assert osrc.credit_line(str(d / 'Meta.lua')).startswith('-- Data: ForeverDB.net (https://foreverdb.net)')
    assert osrc.foreverdb_data('Loot.lua', str(tmp_path)) is None, 'not downloaded: nothing, never a download'
    for body in ('os.execute("true")', 'local _, ns = ...\nns.x = ("a"):rep(3)', 'while true do end',
                 'io.open("/etc/passwd")'):
        (d / 'Bad.lua').write_text(body)
        with pytest.raises(osrc.Failed):
            osrc.read_lua(str(d / 'Bad.lua'), budget=100000)
    # a file that holds its data as a text of its own (ForeverDB since 2026-12-27): read alike, in the same empty room
    lazy = ('local a, ns = ...\nlocal text = [=====[\nlocal _, ns = ...\n%s\n]=====]\nlocal lazy = rawget(ns, "lazyData")\n'
            'if lazy then lazy("X", "x", text) else (loadstring or load)(text, "=X")(a, ns) end\n')
    (d / 'Lazy.lua').write_text(lazy % 'ns.x = {5, 6}')
    assert osrc.read_lua(str(d / 'Lazy.lua')) == {'x': [5, 6]}
    for body in (lazy % 'os.execute("true")', lazy % 'while true do end', lazy % 'ns.x = ("a"):rep(3)',
                 'loadstring("\\27Lua")()'):
        (d / 'Bad.lua').write_text(body)
        with pytest.raises(osrc.Failed):
            osrc.read_lua(str(d / 'Bad.lua'), budget=100000)
    (d / 'Bin.lua').write_bytes(b'\x1bLua\x51')
    with pytest.raises(osrc.Failed):
        osrc.read_lua(str(d / 'Bin.lua'))


def test_eglink_files_by_build(tmp_path):
    for build in ('1.60.1.71309', '1.60.1.70888', '1.60.1.9999'):
        p = tmp_path / 'eglink' / 'data' / 'wowf' / build
        p.mkdir(parents=True)
        (p / 'loot.json').write_text('{}')
    (tmp_path / 'eglink' / 'data' / 'wowf' / 'notes').mkdir()
    assert [b for b, _ in osrc.eglink_files('loot', str(tmp_path))] == ['1.60.1.9999', '1.60.1.70888', '1.60.1.71309']
    assert osrc.eglink_files('vendors', str(tmp_path)) == []


# ---------------------------------------------------------------- the community data pack (D-264)
PACK = 'https://wowaddons.gg'
PACK_LICENSE = 'The community observations are licensed\nunder the Creative Commons Attribution 4.0\nInternational License (CC BY 4.0).'


def _pack_db(tmp_path, rows):
    import sqlite3
    p = tmp_path / 'made.sqlite'
    if p.exists():
        p.unlink()
    con = sqlite3.connect(p)
    con.execute('CREATE TABLE loot (type TEXT, id INTEGER, profession INTEGER, item INTEGER, drops INTEGER, opened INTEGER)')
    con.executemany('INSERT INTO loot VALUES (?, ?, ?, ?, ?, ?)', rows)
    con.commit()
    con.close()
    return p.read_bytes()


def _pack_site(db, licence=PACK_LICENSE, robots='User-agent: *\nAllow: /\n'):
    z = _zip({'LICENSE.txt': licence, 'README.md': '# pack', 'wowforever.sqlite': db, 'squelette/MyAddon/Core.lua': 'print(1)'})
    return Site({f'{PACK}/robots.txt': robots.encode(), f'{PACK}{osrc.PACK_PATH}': z})


def test_the_data_pack_keeps_the_recordings_and_only_under_its_licence(tmp_path):
    db = _pack_db(tmp_path, [('npc', 5, 0, 9, 3, 4), ('npc', 5, 393, 10, 1, 4), ('object', 5, 0, 11, 1, 1)])
    cache = tmp_path / 'cache'
    res = osrc.refresh(['wowaddons'], str(cache), client_for(_pack_site(db)), today='2026-12-23')
    assert res['wowaddons']['got'] == 3 and not list(cache.rglob('Core.lua'))
    assert osrc.pack_rows("SELECT id, item, drops, opened FROM loot WHERE type = 'npc' AND profession = 0", str(cache)) == [(5, 9, 3, 4)]
    import pytest
    with pytest.raises(ValueError):
        osrc.pack_rows('SELECT nothing FROM nowhere', str(cache))
    rev = res['wowaddons']['revision']
    again = osrc.refresh(['wowaddons'], str(cache), client_for(_pack_site(db)), today='2026-12-24')['wowaddons']
    assert again['got'] == 0 and again['revision'] == rev, 'a night without news'
    # another licence, or a robots.txt that bars the file: nothing new is taken
    other = _pack_db(tmp_path, [('npc', 5, 0, 9, 4, 5)])
    assert 'LICENSE.txt' in osrc.refresh(['wowaddons'], str(cache), client_for(_pack_site(other, licence='All rights reserved')))['wowaddons']
    barred = _pack_site(other, robots='User-agent: *\nDisallow: /petit-oeil/\n')
    assert 'FAILED' in osrc.refresh(['wowaddons'], str(cache), client_for(barred))['wowaddons']
    assert osrc.revision('wowaddons', str(cache)) == rev and osrc.pack_rows('SELECT opened FROM loot', str(cache))[0] == (4,)
    for bad in (f'{PACK}/data', f'{PACK}{osrc.PACK_PATH}?x=1', 'http://wowaddons.gg/robots.txt'):
        with pytest.raises(osrc.Refused):
            osrc.check_url(bad)
