"""Downloads the six open community data sources of WoW Forever into the cache (D-201, spec
docs/specs/2026-12-05-offene-datenquellen.md).

    python3 tools/build.py sources [--only NAME]
    python3 tools/open_sources.py [--only NAME ...] [--cache DIR]

The only script that talks to these sources, and only to the URLs check_url allows:

  foreverdb   ForeverDB addon data (https://foreverdb.net), GPL-3.0 with an attribution term (section 7(b), its
              NOTICE.txt). The site's robots.txt (read on every run, rules for "*") and its addon manifest
              /downloads/addon-manifest.json (file list with sizes and SHA-256); then the addon zip
              /downloads/ForeverDB.zip (for LICENSE.txt, NOTICE.txt and the data files of the release) and the
              current data files /downloads/addon-data/<Name>.lua of FOREVERDB_FILES. Every download is checked
              against the manifest's SHA-256 and size; a mismatch is never saved.
  droptables  Forever Drop Tables (github.com/valcheffnet/DropTables): data/shared.json and its README, the
              licences. Data CC BY-SA 4.0 (LICENSE-DATA); the code is all rights reserved and never downloaded.
  eglink      EG Link output (github.com/JIVESCORP/eg-link-output-wowf), CC BY 4.0: data/wowf/<build>/<dataset>.json
              of every Forever build for EGLINK_DATASETS, data/index.json, DATASETS.md, README.md, LICENSE.
  spf         Shortest Path Forever (github.com/cjber/shortest-path-forever), GPL-3.0-or-later: the transport
              timetables Data/Routes.lua (boats, zeppelins), Data/Transports.lua (lifts, tram) and
              Transport/Timetable.lua, LICENSE, THIRD_PARTY.md.
  lootreserve LootReserve (github.com/Anonomit/LootReserve), MIT: its loot table Data.lua (the Forever raids' bosses
              and their items, F-319, D-239) and LICENCE. Read as text by tools/open_raidloot.py, never run.
  wowaddons   WoW Forever Community Data Pack (wowaddons.gg), a new zip every night: of it the SQLite file with what
              players recorded, LICENSE.txt and README.md (D-264). The observations are CC BY 4.0; its tables of the
              game client are not and never read. The site's robots.txt is read on every run.

The GitHub sources come through the GitHub API (the token of `gh`, through att_data._token): the branch's
commit, its tree, then only the blobs whose git hash differs from the file in the cache.

Rules: GET only, one request at a time, PAUSE seconds apart, a timeout, an honest User-Agent naming this tool, a
file never downloaded again while it is unchanged (the manifest's SHA-256 for ForeverDB, the git blob hash for
GitHub), an error answer never saved. Nothing downloaded is run: the zip is only unpacked (safe names, .lua, .txt,
.md, .toc, size limits), the Lua files are read by the builders in a sandbox later (phase 2).

Files (outside the repo): ~/addons/_cache/<source>/ (or $AMISIA_SOURCES_CACHE/<source>) with the files at their
paths in the source and the manifest _manifest.json (source, title, author, home, licence, revision, date, per file:
URL, bytes, sha256, the date it came). `build.py data` never touches the network (D-101); it reads these folders.
"""
import argparse
import datetime
import hashlib
import http.client
import io
import json
import os
import re
import shutil
import sqlite3
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.expanduser(os.environ.get('AMISIA_SOURCES_CACHE') or '~/addons/_cache')
USER_AGENT = 'Amisia-build-tool/1.0 (tools/open_sources.py; GPL-3.0 WoW addon data build)'
UA_TOKEN = 'Amisia-build-tool'
PAUSE = 2.0          # seconds between two requests
TIMEOUT = 120        # seconds for one answer
MAX_BYTES = 64 * 1024 * 1024
MANIFEST = '_manifest.json'

FOREVERDB_HOST = 'foreverdb.net'
PACK_HOST = 'wowaddons.gg'
PACK_PATH = '/petit-oeil/wowforever-donnees.zip'
PACK_MEMBERS = ('LICENSE.txt', 'README.md', 'wowforever.sqlite')
PACK_LICENCE = 'Creative Commons Attribution 4.0 International'   # LICENSE.txt must still say so, else nothing is taken
GITHUB_API = 'api.github.com'

# the ForeverDB data files phase 2 reads (Data/<name> of the addon manifest); --files adds more for one run
FOREVERDB_FILES = ('DataSources.lua', 'Meta.lua', 'Loot.lua', 'LootCommunity.lua', 'Raids.lua', 'Dungeons.lua',
                   'Rares.lua', 'GearSources.lua', 'Favor.lua', 'NPCs.lua', 'Travel.lua', 'TravelCommunity.lua',
                   'Quests.lua', 'DungeonMaps.lua', 'QuestForever.lua')
# the members of the addon zip kept (unpacked into addon/): the licence, the notice and the data
ZIP_MEMBER = re.compile(r'^(?:ForeverDB/)?(?:LICENSE\.txt|NOTICE\.txt|COPYING\.txt|README\.md|[A-Za-z0-9_]+\.toc|Data/[A-Za-z0-9_]+\.lua)$')
EGLINK_DATASETS = ('loot', 'vendors', 'npcs', 'creatures', 'encounters', 'flights', 'turn_ins', 'objectives',
                   'quest_prerequisites')

SOURCES = {
    'foreverdb': {
        'kind': 'foreverdb',
        'title': 'ForeverDB addon data',
        'author': 'ForeverDB.net',
        'home': 'https://foreverdb.net',
        'licence': 'GPL-3.0 with an additional attribution term (GPL-3.0 section 7(b)), see NOTICE.txt',
        'licence_files': ('addon/LICENSE.txt', 'addon/NOTICE.txt'),
        # its LICENSE.txt (7(b)): keep the file's first line "-- Data: ForeverDB.net (https://foreverdb.net), ..." and
        # show this line where Amisia lists its licences and sources (Amisia/LICENSES/THIRD-PARTY.md)
        'credit': 'Data from ForeverDB.net (https://foreverdb.net)',
    },
    'droptables': {
        'kind': 'github',
        'repo': 'valcheffnet/DropTables',
        'ref': 'main',
        'title': 'Forever Drop Tables',
        'author': 'valcheffnet and the contributors named in its data/README.md',
        'home': 'https://github.com/valcheffnet/DropTables',
        'licence': 'data CC BY-SA 4.0 (LICENSE-DATA); the code is all rights reserved and not used',
        'licence_files': ('LICENSE-DATA', 'LICENSE'),
        # its LICENSE-DATA and data/README.md
        'credit': 'Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables '
                  '(CC BY-SA 4.0, https://creativecommons.org/licenses/by-sa/4.0/)',
        'keep': ('data/shared.json', 'data/README.md', 'README.md', 'LICENSE', 'LICENSE-DATA'),
    },
    'eglink': {
        'kind': 'github',
        'repo': 'JIVESCORP/eg-link-output-wowf',
        'ref': 'main',
        'title': 'EG Link output (WoW Forever)',
        'author': 'JIVESCORP and the EG Link contributors',
        'home': 'https://github.com/JIVESCORP/eg-link-output-wowf',
        'licence': 'CC BY 4.0 (LICENSE)',
        'licence_files': ('LICENSE',),
        # its README.md, "Please credit it as"; "Say so if you changed the data"
        'credit': 'Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 '
                  '(https://creativecommons.org/licenses/by/4.0/)',
        'keep': ('data/index.json', 'DATASETS.md', 'README.md', 'LICENSE'),
        'keep_re': re.compile(r'^data/wowf/\d+\.\d+\.\d+\.\d+/(' + '|'.join(EGLINK_DATASETS) + r')\.json$'),
    },
    'spf': {
        'kind': 'github',
        'repo': 'cjber/shortest-path-forever',
        'ref': 'main',
        'title': 'Shortest Path Forever',
        'author': 'cjber and the contributors named in its THIRD_PARTY.md',
        'home': 'https://github.com/cjber/shortest-path-forever',
        'licence': 'GPL-3.0-or-later (LICENSE)',
        'licence_files': ('LICENSE', 'THIRD_PARTY.md'),
        'credit': 'Shortest Path Forever (https://github.com/cjber/shortest-path-forever), GPL-3.0-or-later',
        # Data/Routes.lua: boats and zeppelins (period, stops with arrive/depart in ms); Data/Transports.lua: lifts and
        # the tram; Transport/Timetable.lua: how the addon turns a sighting into a phase (read, never run)
        'keep': ('Data/Routes.lua', 'Data/Transports.lua', 'Transport/Timetable.lua', 'LICENSE', 'THIRD_PARTY.md'),
    },
    'lootreserve': {
        'kind': 'github',
        'repo': 'Anonomit/LootReserve',
        'ref': 'main',
        'title': 'LootReserve loot tables',
        'author': 'Anonomit',
        'home': 'https://github.com/Anonomit/LootReserve',
        'licence': 'MIT (LICENCE), Copyright (c) 2022 Anonomit',
        'licence_files': ('LICENCE',),
        'credit': 'LootReserve (https://github.com/Anonomit/LootReserve), MIT, Copyright (c) 2022 Anonomit',
        # Data.lua: the loot of every raid the addon knows, the Forever raids in blocks of their own (F-319, D-239);
        # only that file and the licence, none of its code
        'keep': ('Data.lua', 'LICENCE'),
    },
    'wowaddons': {
        'kind': 'pack',
        'title': 'WoW Forever Community Data Pack',
        'author': 'WowAddons and the contributors of its collector',
        'home': 'https://wowaddons.gg/data',
        'licence': 'the community observations CC BY 4.0 (LICENSE.txt), the game client tables not used',
        'licence_files': ('LICENSE.txt',),
        # its LICENSE.txt, "Recommended credit", with the link to the licence it asks for
        'credit': 'Data from the WoW Forever Community Data Pack by WowAddons (https://wowaddons.gg/data) and its contributors, under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)',
    },
}
ORDER = ('foreverdb', 'droptables', 'eglink', 'spf', 'lootreserve', 'wowaddons')
REPOS = tuple(cfg['repo'] for cfg in SOURCES.values() if cfg['kind'] == 'github')

FOREVERDB_PATHS = (re.compile(r'^/robots\.txt$'), re.compile(r'^/downloads/addon-manifest\.json$'),
                   re.compile(r'^/downloads/ForeverDB\.zip$'), re.compile(r'^/downloads/addon-data/[A-Za-z0-9_]+\.lua$'))
GITHUB_PATH = re.compile(r'^/repos/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)/(commits/[A-Za-z0-9_.-]+|git/trees/[0-9a-f]{40}|'
                         r'git/blobs/[0-9a-f]{40})$')
SHA256 = re.compile(r'^[0-9a-f]{64}$')
# the line every ForeverDB data file starts with and every file built from one keeps (ForeverDB's LICENSE.txt, 7(b))
FOREVERDB_CREDIT_LINE = '-- Data: ForeverDB.net (https://foreverdb.net)'
FOREVERDB_CREDIT = 'Data from ForeverDB.net (https://foreverdb.net)'


class Refused(ValueError):
    """A URL this script must not ask for."""


class Failed(RuntimeError):
    """An answer that is no usable file (status, size, hash)."""


def log(*a):
    print(*a, file=sys.stderr)


def check_url(url, robots=None):
    """url unchanged when it is one this script may ask for: on foreverdb.net only robots.txt, the addon manifest,
    the addon zip and the addon data files (query only v=<hex>), and none the site's robots.txt (when given)
    disallows; on api.github.com only the commit, tree and blobs of the four repositories of SOURCES (query only
    recursive=1 for a tree); on wowaddons.gg only robots.txt and the data pack. Raises Refused otherwise."""
    u = urllib.parse.urlsplit(url)
    if u.scheme != 'https' or u.fragment or u.username or u.password or u.port:
        raise Refused(f'not an allowed URL: {url}')
    if u.netloc == FOREVERDB_HOST:
        if not any(p.match(u.path) for p in FOREVERDB_PATHS):
            raise Refused(f'not the robots.txt, the addon manifest, zip or data of {FOREVERDB_HOST}: {url}')
        if u.query and not re.match(r'^v=[0-9a-f]{6,64}$', u.query):
            raise Refused(f'only ?v=<hex> on {FOREVERDB_HOST}: {url}')
        if robots is not None and u.path != '/robots.txt' and not robots_allows(robots, u.path):
            raise Refused(f'robots.txt of {FOREVERDB_HOST} disallows {u.path}')
        return url
    if u.netloc == GITHUB_API:
        m = GITHUB_PATH.match(u.path)
        if not m or m.group(1) not in REPOS:
            raise Refused(f'not the commit, tree or a blob of {", ".join(REPOS)}: {url}')
        if u.query and not (u.query == 'recursive=1' and m.group(2).startswith('git/trees/')):
            raise Refused(f'no query but recursive=1 on a tree: {url}')
        return url
    if u.netloc == PACK_HOST:
        if u.path not in ('/robots.txt', PACK_PATH) or u.query:
            raise Refused(f'not the robots.txt or the data pack of {PACK_HOST}: {url}')
        if robots is not None and u.path != '/robots.txt' and not robots_allows(robots, u.path):
            raise Refused(f'robots.txt of {PACK_HOST} disallows {u.path}')
        return url
    raise Refused(f'not an allowed host ({FOREVERDB_HOST}, {GITHUB_API}, {PACK_HOST}): {url}')


def robots_rules(text, agent=UA_TOKEN):
    """The Allow/Disallow rules of the group for agent (or "*" when no group names it): [(allow, pattern)]."""
    groups, cur, in_rules = [], None, False
    for raw in (text or '').splitlines():
        line = raw.split('#', 1)[0].strip()
        if ':' not in line:
            continue
        key, val = (s.strip() for s in line.split(':', 1))
        key = key.lower()
        if key == 'user-agent':
            if cur is None or in_rules:
                cur, in_rules = {'agents': [], 'rules': []}, False
                groups.append(cur)
            cur['agents'].append(val.lower())
        elif key in ('allow', 'disallow') and cur is not None:
            in_rules = True
            if val:
                cur['rules'].append((key == 'allow', val))
    named = [g for g in groups if any(a != '*' and a in agent.lower() for a in g['agents'])]
    chosen = named or [g for g in groups if '*' in g['agents']]
    return [r for g in chosen for r in g['rules']]


def _robots_match(pattern, path):
    rx = '^' + re.escape(pattern).replace(r'\*', '.*')
    if rx.endswith(r'\$'):
        rx = rx[:-2] + '$'
    return re.match(rx, path) is not None


def robots_allows(text, path, agent=UA_TOKEN):
    """Whether robots.txt lets agent ask for path: the longest matching rule wins, Allow on a tie; no rule allows."""
    best = None
    for allow, pattern in robots_rules(text, agent):
        if _robots_match(pattern, path):
            key = (len(pattern), allow)
            if best is None or key > best:
                best = key
    return best is None or best[1]


def http_get(url, accept=None, token=None, robots=None, timeout=TIMEOUT):
    """(status, headers dict, body bytes) of one GET of an allowed URL; a network failure is status 0."""
    check_url(url, robots)
    headers = {'User-Agent': USER_AGENT}
    if accept:
        headers['Accept'] = accept
    if token and urllib.parse.urlsplit(url).netloc == GITHUB_API:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(url, method='GET', headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.status, dict(resp.headers.items()), resp.read(MAX_BYTES + 1)
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers.items()) if e.headers else {}, e.read() or b''
    except (urllib.error.URLError, http.client.HTTPException, OSError) as e:
        return 0, {}, str(e).encode('utf-8', 'replace')


class Client:
    """Asks one request at a time, PAUSE seconds apart, and counts the requests."""

    def __init__(self, get=http_get, sleep=time.sleep, pause=PAUSE, clock=time.monotonic, token=None):
        self.get, self.sleep, self.pause, self.clock, self.token = get, sleep, pause, clock, token
        self.requests, self.last, self.robots = 0, None, None

    def __call__(self, url, accept=None):
        check_url(url, self.robots)
        if self.last is not None:
            wait = self.pause - (self.clock() - self.last)
            if wait > 0:
                self.sleep(wait)
        try:
            return self.get(url, accept=accept, token=self.token, robots=self.robots)
        finally:
            self.requests += 1
            self.last = self.clock()

    def ok(self, url, accept=None):
        """The body of a 200 answer; Failed otherwise."""
        status, _headers, body = self(url, accept)
        if status != 200:
            raise Failed(f'{url}: status {status}: {_short(body)}')
        if len(body) > MAX_BYTES:
            raise Failed(f'{url}: more than {MAX_BYTES} bytes')
        return body


def _short(body, n=160):
    return (body or b'')[:n].decode('utf-8', 'replace').replace('\n', ' ').strip() or '(empty)'


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def git_blob_sha(data):
    """The git object hash of a file's bytes (what the GitHub tree lists as a blob's sha)."""
    return hashlib.sha1(b'blob %d\0' % len(data) + data).hexdigest()


def file_bytes(path):
    try:
        with open(path, 'rb') as fh:
            return fh.read()
    except OSError:
        return None


def write_file(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + '.part'
    with open(tmp, 'wb') as fh:
        fh.write(data)
    os.replace(tmp, path)


def safe_rel(path):
    """A relative path inside the cache folder (no absolute path, no .., no backslash), or Refused."""
    if not path or path.startswith('/') or '\\' in path or any(p in ('', '.', '..') for p in path.split('/')):
        raise Refused(f'not a safe relative path: {path!r}')
    return path


def load_manifest(folder):
    try:
        with open(os.path.join(folder, MANIFEST), encoding='utf-8') as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {}


def save_manifest(folder, man):
    man['files'] = {p: man['files'][p] for p in sorted(man['files'])}
    data = (json.dumps(man, indent=1, sort_keys=True) + '\n').encode('utf-8')
    write_file(os.path.join(folder, MANIFEST), data)


def new_manifest(name, old, today):
    cfg = SOURCES[name]
    return {'source': name, 'title': cfg['title'], 'author': cfg['author'], 'home': cfg['home'],
            'licence': cfg['licence'], 'licence_files': list(cfg['licence_files']), 'date': today,
            'revision': old.get('revision'), 'files': {}}


def _record(man, rel, url, data, old, today, **extra):
    prev = (old.get('files') or {}).get(rel) or {}
    digest = sha256(data)
    got = prev.get('got') if prev.get('sha256') == digest else today
    man['files'][rel] = dict({'url': url, 'bytes': len(data), 'sha256': digest, 'got': got or today}, **extra)


# ---------------------------------------------------------------- ForeverDB
def foreverdb_url(rel):
    """The absolute URL of a manifest entry ("downloads/addon-data/Loot.lua?v=..."), checked."""
    if not isinstance(rel, str) or rel.startswith(('/', 'http:', 'https:', '//')):
        raise Refused(f'not a relative ForeverDB download: {rel!r}')
    return check_url(f'https://{FOREVERDB_HOST}/' + rel)


def check_hash(data, want_sha, want_bytes, what):
    if not SHA256.match(str(want_sha or '')):
        raise Failed(f'{what}: the manifest has no SHA-256')
    if want_bytes is not None and len(data) != want_bytes:
        raise Failed(f'{what}: {len(data)} bytes, the manifest says {want_bytes}')
    if sha256(data) != want_sha:
        raise Failed(f'{what}: SHA-256 {sha256(data)[:12]} does not match the manifest ({want_sha[:12]})')


def unpack_zip(data, dest):
    """Unpacks the kept members (ZIP_MEMBER) of the addon zip into dest (emptied first), without the folder prefix.
    Returns the relative paths written."""
    if os.path.isdir(dest):
        shutil.rmtree(dest)
    out = []
    with zipfile.ZipFile(io.BytesIO(data)) as zf:
        total = 0
        for info in zf.infolist():
            name = info.filename
            if info.is_dir() or not ZIP_MEMBER.match(name):
                continue
            rel = safe_rel(name.split('/', 1)[1] if name.startswith('ForeverDB/') else name)
            if info.file_size > MAX_BYTES:
                raise Failed(f'zip member {name} too large')
            total += info.file_size
            if total > 4 * MAX_BYTES:
                raise Failed('the zip unpacks to too much')
            write_file(os.path.join(dest, rel), zf.read(info))
            out.append(rel)
    return sorted(out)


def fetch_foreverdb(folder, client, files=FOREVERDB_FILES, today=None):
    today = today or datetime.date.today().isoformat()
    old = load_manifest(folder)
    man = new_manifest('foreverdb', old, today)
    base = f'https://{FOREVERDB_HOST}'
    robots = client.ok(base + '/robots.txt').decode('utf-8', 'replace')
    write_file(os.path.join(folder, 'robots.txt'), robots.encode('utf-8'))
    client.robots = robots
    url = base + '/downloads/addon-manifest.json'
    check_url(url, robots)
    raw = client.ok(url, 'application/json')
    try:
        site = json.loads(raw.decode('utf-8'))
        addon, data = site['addon'], site['data']
        entries = {e['path']: e for e in data['files']}
    except (ValueError, KeyError, TypeError) as e:
        raise Failed(f'{url}: not the addon manifest ({e})')
    write_file(os.path.join(folder, 'addon-manifest.json'), raw)
    _record(man, 'addon-manifest.json', url, raw, old, today)
    got = kept = 0
    # the addon zip: LICENSE.txt, NOTICE.txt and the data of the release
    zpath = os.path.join(folder, 'ForeverDB.zip')
    zdata = file_bytes(zpath)
    zurl = foreverdb_url(addon['url'])
    if zdata is not None and sha256(zdata) == addon.get('sha256'):
        unpack_zip(zdata, os.path.join(folder, 'addon'))      # from the cached zip, no request
        kept += 1
        log(f'have  foreverdb ForeverDB.zip {addon.get("version")} ({len(zdata)} bytes)')
    else:
        zdata = client.ok(zurl, 'application/zip')
        check_hash(zdata, addon.get('sha256'), addon.get('bytes'), 'ForeverDB.zip')
        write_file(zpath, zdata)
        members = unpack_zip(zdata, os.path.join(folder, 'addon'))
        got += 1
        log(f'got   foreverdb ForeverDB.zip {addon.get("version")} ({len(zdata)} bytes, {len(members)} files kept)')
    _record(man, 'ForeverDB.zip', zurl, zdata, old, today, version=addon.get('version'))
    for rel in sorted(os.listdir(os.path.join(folder, 'addon'))) if os.path.isdir(os.path.join(folder, 'addon')) else ():
        if rel.endswith('.txt'):
            _record(man, 'addon/' + rel, zurl, file_bytes(os.path.join(folder, 'addon', rel)), old, today)
    # the current data files
    wanted = []
    for name in files:
        entry = entries.get('Data/' + name)
        if not entry:
            log(f'none  foreverdb Data/{name} (not in the manifest)')
            continue
        rel = 'Data/' + safe_rel(name)
        wanted.append(rel)
        path = os.path.join(folder, rel)
        have = file_bytes(path)
        furl = foreverdb_url(entry['url'])
        if have is not None and sha256(have) == entry.get('sha256'):
            kept += 1
        else:
            have = client.ok(furl)
            check_hash(have, entry.get('sha256'), entry.get('bytes'), rel)
            write_file(path, have)
            got += 1
            log(f'got   foreverdb {rel} ({len(have)} bytes)')
        _record(man, rel, furl, have, old, today)
    for f in sorted(os.listdir(os.path.join(folder, 'Data'))) if os.path.isdir(os.path.join(folder, 'Data')) else ():
        if 'Data/' + f not in wanted:
            os.remove(os.path.join(folder, 'Data', f))
    man['revision'] = data.get('version')
    man['addon_version'] = addon.get('version')
    save_manifest(folder, man)
    return {'got': got, 'kept': kept, 'revision': man['revision']}


# ---------------------------------------------------------------- GitHub
def github_kept(name, path):
    cfg = SOURCES[name]
    return path in cfg['keep'] or bool(cfg.get('keep_re') and cfg['keep_re'].match(path))


def fetch_github(name, folder, client, today=None):
    today = today or datetime.date.today().isoformat()
    cfg = SOURCES[name]
    old = load_manifest(folder)
    man = new_manifest(name, old, today)
    api = f'https://{GITHUB_API}/repos/{cfg["repo"]}'
    try:
        commit = json.loads(client.ok(f'{api}/commits/{cfg["ref"]}'))
        sha, tree = commit['sha'], commit['commit']['tree']['sha']
        listing = json.loads(client.ok(f'{api}/git/trees/{tree}?recursive=1'))
    except (ValueError, KeyError, TypeError) as e:
        raise Failed(f'{cfg["repo"]}: no commit or tree ({e})')
    if listing.get('truncated'):
        raise Failed(f'{cfg["repo"]}: the tree listing is truncated')
    wanted = {t['path']: t['sha'] for t in listing['tree'] if t.get('type') == 'blob' and github_kept(name, t['path'])}
    missing = [p for p in cfg['keep'] if p not in wanted]
    if missing:
        raise Failed(f'{cfg["repo"]}@{sha[:10]} lacks {", ".join(missing)}')
    got = kept = 0
    for rel, blob in sorted(wanted.items()):
        path = os.path.join(folder, safe_rel(rel))
        have = file_bytes(path)
        burl = f'{api}/git/blobs/{blob}'
        if have is not None and git_blob_sha(have) == blob:
            kept += 1
        else:
            have = client.ok(burl, 'application/vnd.github.raw')
            if git_blob_sha(have) != blob:
                raise Failed(f'{cfg["repo"]} {rel}: the download does not match its git hash {blob[:10]}')
            write_file(path, have)
            got += 1
            log(f'got   {name} {rel} ({len(have)} bytes)')
        _record(man, rel, f'{cfg["home"]}/blob/{sha}/{rel}', have, old, today, git=blob)
    removed = 0
    for d, _dirs, fs in os.walk(folder):
        for f in fs:
            rel = os.path.relpath(os.path.join(d, f), folder).replace(os.sep, '/')
            if rel != MANIFEST and rel not in wanted:
                os.remove(os.path.join(d, f))
                removed += 1
    man['revision'] = sha
    save_manifest(folder, man)
    return {'got': got, 'kept': kept, 'removed': removed, 'revision': sha}


def fetch_pack(name, folder, client, today=None):
    """The data pack: its zip once per run, PACK_MEMBERS out of it. Nothing is kept unless LICENSE.txt still names
    PACK_LICENCE. The revision is the hash of the SQLite file, so a night without news is no news."""
    today = today or datetime.date.today().isoformat()
    old = load_manifest(folder)
    man = new_manifest(name, old, today)
    status, _h, body = client(f'https://{PACK_HOST}/robots.txt')
    if status not in (200, 404):
        raise Failed(f'{PACK_HOST}/robots.txt: status {status}')
    client.robots = body.decode('utf-8', 'replace') if status == 200 else ''
    url = f'https://{PACK_HOST}{PACK_PATH}'
    data = client.ok(url)
    found = {}
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as zf:
            for info in zf.infolist():
                rel = info.filename.rsplit('/', 1)[-1]
                if rel in PACK_MEMBERS and not info.is_dir() and info.filename.count('/') <= 1 and rel not in found:
                    if info.file_size > MAX_BYTES:
                        raise Failed(f'zip member {rel} too large')
                    found[rel] = zf.read(info)
    except zipfile.BadZipFile as e:
        raise Failed(f'{url}: {e}')
    missing = [m for m in PACK_MEMBERS if m not in found]
    if missing:
        raise Failed(f'{url} lacks {", ".join(missing)}')
    if PACK_LICENCE not in ' '.join(found['LICENSE.txt'].decode('utf-8', 'replace').split()):
        raise Failed(f'{url}: LICENSE.txt no longer names {PACK_LICENCE}: nothing taken, read it first')
    if not found['wowforever.sqlite'].startswith(b'SQLite format 3\0'):
        raise Failed(f'{url}: wowforever.sqlite is no SQLite file')
    got = kept = 0
    for rel, blob in sorted(found.items()):
        path = os.path.join(folder, safe_rel(rel))
        if file_bytes(path) == blob:
            kept += 1
        else:
            write_file(path, blob)
            got += 1
            log(f'got   {name} {rel} ({len(blob)} bytes)')
        _record(man, rel, url, blob, old, today)
    man['revision'] = sha256(found['wowforever.sqlite'])[:16]
    save_manifest(folder, man)
    return {'got': got, 'kept': kept, 'removed': 0, 'revision': man['revision']}


def _token():
    import att_data
    return att_data._token()


def refresh(only=None, cache=CACHE, client=None, files=FOREVERDB_FILES, today=None):
    """Fetches each source of only (default ORDER) into cache/<source>; returns {source: counts or error text}."""
    names = list(only or ORDER)
    for n in names:
        if n not in SOURCES:
            raise SystemExit(f'unknown source {n!r} (known: {", ".join(ORDER)})')
    client = client or Client(token=_token())
    out = {}
    for name in names:
        folder = os.path.join(cache, name)
        os.makedirs(folder, exist_ok=True)
        client.robots = None
        try:
            if SOURCES[name]['kind'] == 'foreverdb':
                out[name] = fetch_foreverdb(folder, client, files, today)
            elif SOURCES[name]['kind'] == 'pack':
                out[name] = fetch_pack(name, folder, client, today)
            else:
                out[name] = fetch_github(name, folder, client, today)
        except (Failed, Refused) as e:
            out[name] = f'FAILED: {e}'
            log(f'FAIL  {name}: {e}')
    return out


def size_of(folder):
    man = load_manifest(folder)
    return len(man.get('files') or {}), sum(f.get('bytes', 0) for f in (man.get('files') or {}).values())


# ---------------------------------------------------------------- reading the cache (no network; for the builders)
# The builders of phase 2 read the cache only through these helpers (D-201): a missing source gives None or an empty
# list, never a download. The ForeverDB data files are Lua from another project: read_lua() runs one in a sandbox as
# the other data readers do (lupa without its python bridge, an empty environment that holds only the file's
# `...` = ("ForeverDB", ns), the dangerous globals gone, string methods out of reach, an instruction budget, a
# precompiled chunk refused) and gives back the table ns the file filled, turned into Python (to_py).
LUA_SANDBOX = r"""
local loadstring, setfenv, pcall, tostring, error, rawget, type = loadstring, setfenv, pcall, tostring, error, rawget, type
local byte = string.byte
local sethook = debug.sethook
local strmeta = getmetatable("")
for _, k in ipairs({ "os", "io", "require", "package", "debug", "dofile", "loadfile", "load", "loadstring",
                     "setfenv", "getfenv", "python", "collectgarbage", "module", "newproxy", "string" }) do
    _G[k] = nil
end
return function(src, name, budget)
    if byte(src, 1) == 27 then return nil, "binary chunk refused" end
    local f, err = loadstring(src, "@" .. name)
    if not f then return nil, tostring(err) end
    local ns = {}
    -- since 2026-12-27 a file may hold its data as a text it loads itself: text only, in the same empty room
    local env = { rawget = rawget }
    env.loadstring = function(text, chunk)
        if type(text) ~= "string" or byte(text, 1) == 27 then return nil, "no text" end
        local g, e = loadstring(text, chunk)
        if g then setfenv(g, env) end
        return g, e
    end
    setfenv(f, env)
    local index = strmeta.__index
    strmeta.__index = nil
    sethook(function() error("the file runs too long", 0) end, "", budget)
    local ok, e = pcall(f, "ForeverDB", ns)
    sethook()
    strmeta.__index = index
    if not ok then return nil, tostring(e) end
    return ns
end
"""
LUA_BUDGET = 400000000


def folder(source, cache=CACHE):
    """The cache folder of a source (whether or not it was downloaded)."""
    if source not in SOURCES:
        raise KeyError(source)
    return os.path.join(cache, source)


def manifest(source, cache=CACHE):
    """The manifest of a downloaded source, or None (never downloaded)."""
    return load_manifest(folder(source, cache)) or None


def revision(source, cache=CACHE):
    """The commit (GitHub) or data version (ForeverDB) of the download, or None."""
    return (manifest(source, cache) or {}).get('revision')


def path_of(source, rel, cache=CACHE):
    """The cached file rel of a source, or None when it is not there."""
    p = os.path.join(folder(source, cache), safe_rel(rel))
    return p if os.path.isfile(p) else None


def pack_rows(query, cache=CACHE):
    """The rows of one SELECT over the data pack's SQLite file, opened read only and never trusted (no functions or
    views of its own); None when it is not downloaded. Raises ValueError for a file in another shape."""
    path = path_of('wowaddons', 'wowforever.sqlite', cache)
    if path is None:
        return None
    try:
        con = sqlite3.connect('file:' + urllib.parse.quote(path) + '?mode=ro&immutable=1', uri=True)
        try:
            con.execute('PRAGMA trusted_schema=OFF')
            return con.execute(query).fetchall()
        finally:
            con.close()
    except sqlite3.Error as e:
        raise ValueError(f'wowforever.sqlite: {e}')


def read_json(source, rel, cache=CACHE):
    p = path_of(source, rel, cache)
    if p is None:
        return None
    with open(p, encoding='utf-8') as fh:
        return json.load(fh)


def _build_key(build):
    return tuple(int(x) for x in build.split('.'))


def eglink_files(dataset, cache=CACHE):
    """[(build, path)] of an EG Link dataset over every Forever build in the cache, oldest build first."""
    base = os.path.join(folder('eglink', cache), 'data', 'wowf')
    out = []
    for build in os.listdir(base) if os.path.isdir(base) else ():
        p = os.path.join(base, build, dataset + '.json')
        if re.match(r'^\d+\.\d+\.\d+\.\d+$', build) and os.path.isfile(p):
            out.append((build, p))
    return sorted(out, key=lambda bp: _build_key(bp[0]))


def to_py(obj):
    """A lupa table as Python: a dict, or a list when its keys are exactly 1..n; other values as they are."""
    if hasattr(obj, 'items') and type(obj).__name__ == '_LuaTable':
        d = {k: to_py(v) for k, v in obj.items()}
        if d and all(isinstance(k, int) for k in d) and sorted(d) == list(range(1, len(d) + 1)):
            return [d[i] for i in range(1, len(d) + 1)]
        return d
    return obj


def read_lua(path, budget=LUA_BUDGET):
    """The table ns a ForeverDB data file fills, as Python; raises Failed for a file that does not run."""
    with open(path, encoding='utf-8') as fh:
        text = fh.read()
    if len(text) > MAX_BYTES:
        raise Failed(f'{path}: larger than {MAX_BYTES} bytes')
    from lupa.lua51 import LuaRuntime
    lua = LuaRuntime(register_eval=False, register_builtins=False, unpack_returned_tuples=True)
    res = lua.execute(LUA_SANDBOX)(text, os.path.basename(path), budget)
    ns, err = res if isinstance(res, tuple) else (res, None)
    if ns is None:
        raise Failed(f'{path}: {err}')
    return to_py(ns)


def foreverdb_data(name, cache=CACHE):
    """read_lua() of the ForeverDB data file Data/<name> (e.g. "Loot.lua"), or None when it is not downloaded."""
    p = path_of('foreverdb', 'Data/' + name, cache)
    return read_lua(p) if p else None


def credit_line(path):
    """The first line of a ForeverDB data file ("-- Data: ForeverDB.net (https://foreverdb.net), build ..."), which
    every file built from it keeps (its licence's section 7(b) term); None when the file lacks it."""
    with open(path, encoding='utf-8') as fh:
        first = fh.readline().rstrip('\n')
    return first if first.startswith(FOREVERDB_CREDIT_LINE) else None


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--only', action='append', default=None, choices=ORDER, help='only this source (repeatable)')
    ap.add_argument('--cache', default=CACHE, help=f'the cache folder (default {CACHE})')
    ap.add_argument('--files', nargs='*', default=None, help='ForeverDB data files besides FOREVERDB_FILES, e.g. Supplies.lua')
    args = ap.parse_args(argv)
    files = tuple(FOREVERDB_FILES) + tuple(f for f in (args.files or ()) if f not in FOREVERDB_FILES)
    client = Client(token=_token())
    res = refresh(args.only, args.cache, client, files)
    bad = 0
    for name, r in res.items():
        n, size = size_of(os.path.join(args.cache, name))
        if isinstance(r, str):
            bad += 1
            print(f'{name}: {r}')
        else:
            print(f'{name}: {SOURCES[name]["licence"]}; revision {r["revision"]}; {n} files, {size} bytes '
                  f'({r["got"]} downloaded, {r["kept"]} unchanged)')
    print(f'{client.requests} requests; then: python3 tools/build.py data (it reads the cache, never the network)')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
