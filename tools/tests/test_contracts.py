"""The project's knowledge, held against the code.

docs/ARCHITECTURE.md lists the addon's files, its message kinds and blob arts, the export lines, the
paste-in blocks, the saved keys and the settings sections; docs/DECISIONS.md the user's decisions.
These tests read the tables marked "(checked)" and the code and fail when the two drift apart either
way: a new message kind, export line or saved key needs its row in the same commit, a row whose code
went needs to go. The decision guards check what of DECISIONS.md a machine can check, and that every
test DECISIONS.md names exists.
"""
import json
import os
import re
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import modules  # noqa: E402 - the addon folders of the core and its modules (F-202, D-130)

ADDON = os.path.join(ROOT, 'Amisia')
TOOLS = os.path.join(ROOT, 'tools')
ARCH = os.path.join(ROOT, 'docs', 'ARCHITECTURE.md')
DECISIONS = os.path.join(ROOT, 'docs', 'DECISIONS.md')


def read(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read()


def addon_files(exts=('.lua',), skip=()):
    """(path relative to its addon folder with "/", text) of every addon file with one of exts, in the
    core's folder and the modules' (a path stands in one folder only)."""
    out = []
    for module in modules.MODULES:
        base = modules.folder(module)
        for d, dirs, files in os.walk(base):
            dirs[:] = sorted(x for x in dirs if not x.startswith('.'))
            for f in sorted(files):
                if f.endswith(exts):
                    rel = os.path.relpath(os.path.join(d, f), base).replace(os.sep, '/')
                    if not any(rel.startswith(s) for s in skip):
                        out.append((rel, read(os.path.join(d, f))))
    return out


def code_files():
    """The hand-written addon Lua (no generated data, no translations)."""
    return addon_files(skip=('Data/', 'Locales/'))


def tool_files():
    out = []
    for f in sorted(os.listdir(TOOLS)):
        if f.endswith(('.py', '.ps1', '.sh')):
            out.append((f, read(os.path.join(TOOLS, f))))
    return out


def section(text, heading):
    """The lines under the first heading that contains heading, up to the next heading."""
    lines = text.splitlines()
    for i, line in enumerate(lines):
        if line.startswith('#') and heading in line:
            out = []
            for rest in lines[i + 1:]:
                if rest.startswith('#'):
                    break
                out.append(rest)
            return out
    raise AssertionError(f'{os.path.basename(ARCH)} has no heading "{heading}"')


def rows(text, heading):
    """{first backticked word of the first cell: [cells]} of the table under heading."""
    out = {}
    for line in section(text, heading):
        m = re.match(r'^\|\s*`([^`]+)`', line)
        if m:
            cells = [c.strip() for c in line.strip().strip('|').split('|')]
            assert m.group(1) not in out, f'"{m.group(1)}" stands twice under "{heading}"'
            out[m.group(1)] = cells
    assert out, f'no table rows under "{heading}"'
    return out


@pytest.fixture(scope='module')
def arch():
    return read(ARCH)


@pytest.fixture(scope='module')
def comm():
    return read(modules.path_of('Core/Comm.lua'))


def lua_table(src, name):
    """{key: value text} of a one-line Lua table "local NAME = { A = 1, B = true }"."""
    m = re.search(r'^local ' + name + r'\s*=\s*\{([^}\n]*)\}', src, re.M)
    assert m, f'Comm.lua has no one-line table {name}'
    return dict(re.findall(r'([A-Z]{2,3})\s*=\s*([^,\s]+)', m.group(1)))


def lua_number(src, name):
    """The number a "local A, B = 1, 2" line gives name."""
    m = re.search(r'^local ([^=\n]*\b' + name + r'\b[^=\n]*)=([^\n]+)', src, re.M)
    assert m, name
    names = [x.strip() for x in m.group(1).split(',')]
    values = [x.strip() for x in m.group(2).split('--')[0].split(',')]
    return int(values[names.index(name)])


# ---------------------------------------------------------------- comm
def valid_kinds(comm):
    block = re.search(r'^local VALID = \{\n(.*?)^\}', comm, re.M | re.S)
    assert block, 'Comm.lua has no VALID table'
    return set(re.findall(r'^    ([A-Z]{2}) = ', block.group(1), re.M))


def test_every_message_kind_has_its_row_and_no_row_is_left_over(arch, comm):
    code = valid_kinds(comm)
    doc = set(rows(arch, 'Message kinds'))
    assert code, 'no kinds found in VALID'
    assert not code - doc, 'kinds without a row in ARCHITECTURE.md "Message kinds": ' + ', '.join(sorted(code - doc))
    assert not doc - code, 'rows of kinds Comm.lua does not know: ' + ', '.join(sorted(doc - code))


def test_every_blob_art_has_its_row_with_its_part_cap(arch, comm):
    arts = set(lua_table(comm, 'BLOB_ARTS'))
    doc = rows(arch, 'Blob arts')
    assert arts == set(doc), f'blob arts in Comm.lua {sorted(arts)} against ARCHITECTURE.md {sorted(doc)}'
    caps = lua_table(comm, 'ART_PARTS')
    named = {'MAX_PARTS': lua_number(comm, 'MAX_PARTS'), 'MAX_PARTS_OP': lua_number(comm, 'MAX_PARTS_OP'),
             'MAX_PARTS_DK': lua_number(comm, 'MAX_PARTS_DK')}
    for art, cells in doc.items():
        cap = caps.get(art, 'MAX_PARTS')
        cap = named[cap] if cap in named else int(cap)
        assert cells[3] == str(cap), f'blob {art}: ARCHITECTURE.md says {cells[3]} parts, Comm.lua {cap}'


def test_the_gap_of_every_kind_is_the_documented_one(arch, comm):
    gaps = lua_table(comm, 'KIND_GAP')
    keyed = lua_table(comm, 'KEYED_GAP')
    for kind, cells in rows(arch, 'Message kinds').items():
        gap = cells[3]
        if kind in gaps:
            assert gap.startswith(gaps[kind] + ' s'), f'{kind}: gap {gaps[kind]} s in Comm.lua, "{gap}" in ARCHITECTURE.md'
        elif kind in keyed:
            assert gap.startswith('keyed ' + keyed[kind] + ' s'), f'{kind}: keyed gap {keyed[kind]} s, "{gap}" documented'
        elif kind == 'BL':
            assert gap == 'sender limits'
        else:
            assert gap.startswith('none'), f'{kind} has no gap in Comm.lua, ARCHITECTURE.md says "{gap}"'


def test_every_kind_is_sent_and_handled_somewhere(comm):
    others = [text for rel, text in code_files() if rel != 'Core/Comm.lua']
    joined = '\n'.join(others)
    for kind in valid_kinds(comm) - {'BL'}:
        assert re.search(r'CommOn\("' + kind + '"', joined), f'{kind}: no handler (ns.CommOn)'
        assert re.search(r'"' + kind + r'"', joined.replace('CommOn("' + kind + '"', '')), f'{kind}: never sent'
    for art in lua_table(comm, 'BLOB_ARTS'):
        assert 'CommOnBlob("' + art + '"' in joined, f'blob {art}: no handler'
        assert 'CommSendBlob("' + art + '"' in joined, f'blob {art}: never sent'


def test_two_prefixes_and_one_sender(comm):
    assert re.search(r'local PREFIX_CTRL, PREFIX_DATA = "Amisia", "AmisiaD"', comm), 'exactly the two prefixes'
    # PARTY since D-97 (the routes shared with a party of five), only in an own home group
    assert re.search(r'^local CHANNELS = \{ RAID = true, PARTY = true, GUILD = true, WHISPER = true \}', comm, re.M), \
        'only RAID, PARTY, GUILD and WHISPER (never INSTANCE_CHAT)'
    assert 'if chan == "PARTY" and not ns.HomeGroup() then' in comm, 'PARTY only in an own home group (D-97)'
    for rel, text in code_files():
        if rel in ('Core/Comm.lua', 'Core/SelfTest.lua'):
            continue
        assert 'SendAddonMessage' not in text, f'{rel} sends addon messages past Comm.lua'
        assert 'RegisterAddonMessagePrefix' not in text, f'{rel} registers a prefix of its own'
        # D-195: the third prefix in plain text (D-145, the other layer addon's) went with the layer part
        assert 'CommSendPlain' not in text and 'CommPlainPrefix' not in text, f'{rel} speaks the other layer addon\'s format'
        # D-209: the other loot addons' prefixes only from their two files
        if rel not in ('Raid/ForeignRoll.lua', 'Raid/ForeignCouncil.lua'):
            assert 'CommSendForeign' not in text and 'CommForeign(' not in text, f'{rel} speaks another loot addon\'s format'


# ---------------------------------------------------------------- export
WRITE = re.compile(r'\[#lines \+ 1\] = \(?"([A-Z]{1,3})[ "]')


def written_lines():
    """{line kind: set of writer files (basename without .lua)}."""
    out = {}
    for rel, text in code_files():
        for kind in WRITE.findall(text):
            out.setdefault(kind, set()).add(os.path.basename(rel)[:-4])
    return out


def test_every_export_line_has_its_row(arch):
    written = written_lines()
    doc = rows(arch, 'Export lines')
    assert {'S', 'E', 'A', 'N', 'DK', 'WL'} <= set(written), 'the writer pattern still finds the export'
    assert not set(written) - set(doc), 'export lines without a row: ' + ', '.join(sorted(set(written) - set(doc)))
    assert not set(doc) - set(written), 'rows of export lines no code writes: ' + ', '.join(sorted(set(doc) - set(written)))
    for kind, files in written.items():
        for f in files:
            assert f + '.lua' in doc[kind][2], f'{kind} is written by {f}.lua, ARCHITECTURE.md names "{doc[kind][2]}"'


def test_paste_in_blocks(arch):
    # the site that wrote most of them is gone (D-251); the addon still reads every block of the table
    in_addon = set()
    for _, text in code_files():
        in_addon |= set(re.findall(r'#AMISIA%-([A-Z]+)', text))
    table = rows(arch, 'Paste-in blocks')
    doc = {k.replace('#AMISIA-', '') for k in table}
    assert in_addon == doc, f'blocks the addon reads {sorted(in_addon)} against ARCHITECTURE.md {sorted(doc)}'
    pts = read(modules.path_of('Raid/Points.lua'))
    parser = re.search(r'^function ns\.ParsePointsSite\(.*?^end', pts, re.M | re.S)
    assert parser, 'Points.lua has ns.ParsePointsSite'
    kinds = set(re.findall(r'kind == "([A-Z]+)"', parser.group(0)))
    assert {'CFG', 'P'} <= kinds
    cell = rows(arch, 'Paste-in blocks')['#AMISIA-PTS'][1]
    for k in kinds:
        assert '`' + k + ' ' in cell, f'the #AMISIA-PTS line {k} is not in ARCHITECTURE.md'


# ---------------------------------------------------------------- saved variables, settings, files
def saved_keys():
    keys = set()
    for _, text in code_files():
        keys |= set(re.findall(r'\b(?:AmisiaDB|DB|db|root)\.([A-Za-z_]\w*)', text))
    return keys


def test_every_saved_key_has_its_row(arch):
    code = saved_keys()
    doc = set(rows(arch, 'SavedVariables'))
    assert {'sessions', 'settings', 'points'} <= code
    assert not code - doc, 'AmisiaDB keys without a row: ' + ', '.join(sorted(code - doc))
    assert not doc - code, 'rows of AmisiaDB keys no code uses: ' + ', '.join(sorted(doc - code))


def test_every_settings_section_is_listed(arch):
    code = set()
    for _, text in code_files():
        code |= set(re.findall(r'(?:RegisterSettings\s*\{|SETTINGS\s*=\s*\{|Settings\s*=\s*\{)\s*key\s*=\s*"(\w+)"', text))
    doc = set()
    for line in section(arch, 'Settings registry'):
        if line.startswith('|'):
            # two sections per row: the first and the third cell
            cells = [c.strip() for c in line.strip().strip('|').split('|')]
            for c in cells[0::2]:
                m = re.fullmatch(r'`([a-z][A-Za-z]*)`', c)
                if m:
                    doc.add(m.group(1))
    assert code, 'no settings sections found'
    assert not code - doc, 'settings sections not in ARCHITECTURE.md: ' + ', '.join(sorted(code - doc))
    assert not doc - code, 'sections in ARCHITECTURE.md the code does not register: ' + ', '.join(sorted(doc - code))


def toc_files():
    """The files of the core's and the modules' TOCs (paths relative to their folder)."""
    return [name for name, _, _ in modules.toc_entries()]


def test_the_module_map_has_every_toc_file(arch):
    doc = set(rows(arch, 'Module map'))
    listed = toc_files()
    missing = [f for f in listed if f not in doc and not (f.startswith('UI/Pages/') and 'UI/Pages/*.lua' in doc)]
    assert not missing, 'TOC files without a row in the module map: ' + ', '.join(missing)
    gone = [f for f in doc if '*' not in f and f not in listed]
    assert not gone, 'module map rows of files the TOC does not load: ' + ', '.join(gone)


# ---------------------------------------------------------------- decision guards
# the Forever parts (D-57): exactly these files load on Forever only; tests/test_tbc_raid.lua loads the rest alone
FOREVER_DIRS = ('Data/', 'Collect/', 'Gear/')
FOREVER_FILES = {'Core/Duels.lua', 'Raid/Handover.lua', 'Raid/TradeAnnounce.lua', 'Raid/GroupLoot.lua', 'Raid/GroupLootWindow.lua',
                 'Raid/SoftResRound.lua', 'Raid/SoftResWatch.lua', 'UI/SoftResWindow.lua', 'UI/SoftResChanges.lua',   # F-309: the SR round reads the raid facts (Data/)
                 'UI/GearDoll.lua', 'UI/SlotCard.lua', 'UI/DuelInfo.lua',
                 'UI/ItemKit.lua', 'UI/MerchantList.lua', 'UI/AuctionList.lua', 'UI/DungeonMapView.lua', 'UI/DungeonMapPlayer.lua'} | {
    f'UI/Pages/{p}.lua' for p in ('Gear', 'JournalParts', 'Dungeons', 'RaidJournal', 'Map', 'Professions', 'Quests', 'Talents',
                                  'MageScrolls', 'Duels', 'Tools', 'Export', 'Planner', 'Characters', 'CharItems', 'CharLocks', 'CharAccounts')}
# generated data every client reads: the news after an update (F-236, D-168)
ALL_CLIENTS = {'Data/WhatsNew.lua'}


def test_the_classic_clients_have_their_own_toc_without_the_forever_parts():
    # TBC Anniversary loaded the camelot-tagged files anyway; <folder>_TBC.toc and <folder>_Vanilla.toc,
    # which those clients prefer, are the folder's TOC without them (D-57, build.py tocs); the modules'
    # list no file at all (Forever only, D-130, D-158)
    for module in modules.MODULES:
        base = read(os.path.join(modules.folder(module), modules.toc_name(module))).splitlines()
        for flavor, interface in (('_TBC', '20506'), ('_Vanilla', '11509')):
            name = modules.toc_name(module, flavor)
            lines = read(os.path.join(modules.folder(module), name)).splitlines()
            assert f'## Interface: {interface}' in lines, f'{name} targets {interface}'
            assert not any('AllowLoadGameType' in ln for ln in lines), f'{name} lists a Forever part'
            want = [ln for ln in base if 'AllowLoadGameType camelot' not in ln and not ln.startswith('## Interface:')]
            if module != 'core':
                want = [ln for ln in want if ln.startswith('##') or not ln.strip()]
            have = [ln for ln in lines if not ln.startswith('## Interface:') and not re.match(r'#(?!#)', ln)]
            assert have == want, f'{name} is not {modules.toc_name(module)} without the Forever parts (python3 tools/build.py tocs)'


def test_the_toc_loads_the_forever_parts_on_forever_only():
    # the core (with the raid part) targets all three clients and marks its Forever parts per file, the
    # modules WoW Forever only (D-130, D-158)
    for module in modules.MODULES:
        toc = read(os.path.join(modules.folder(module), modules.toc_name(module)))
        targets = '16001, 20506, 11509' if module == 'core' else '16001'
        assert re.search(r'^## Interface: ' + targets + r'\s*$', toc, re.M), f'{module}: ## Interface: {targets}'
        assert '## AllowLoadGameType' not in toc, 'no TOC-wide load condition'
        # a module needs the core and the modules modules.DEPENDS names (F-253: Quests needs Dungeons & Raids)
        needs = ', '.join(['Amisia'] + [modules.FOLDERS[m] for m in modules.DEPENDS.get(module, ())])
        assert module == 'core' or re.search(r'^## Dependencies: ' + needs + r'\s*$', toc, re.M), f'{module} needs {needs}'
        for line in toc.splitlines():
            if not line.strip() or line.startswith('#'):
                continue
            name = re.sub(r'\s*\[[^\]]*\]', '', line).replace('\\', '/').strip()
            forever = (name.startswith(FOREVER_DIRS) or name in FOREVER_FILES) and name not in ALL_CLIENTS
            conds = re.findall(r'\[([^\]]*)\]', line)
            if module != 'core':
                assert not conds, f'a module is Forever\'s by its TOC, no mark per file: {line}'
                assert forever or name.startswith('Locales/') or name == modules.FIRST_FILE[module], f'not a Forever part: {line}'
            elif forever:
                assert conds == ['AllowLoadGameType camelot'], f'a Forever part loads on Forever only: {line}'
            else:
                assert not conds, f'the rest of the core loads on all three clients: {line}'


def test_no_tbc_client_left_in_the_addon():
    for rel, text in addon_files(exts=('.lua', '.toc', '.xml')):
        for word in ('_anniversary_', '_classic_era_', 'BisDataTBC', 'MapDataTBC', 'BisWeightsTBC', 'IsForever'):
            assert word not in text, f'{rel} still names {word} (no code of the TBC client of 1.9, D-01)'


# the site's own services (Supabase, its script and font CDNs) went with the site (D-251)
ALLOWED_HOSTS = ('wowhead.com', 'zamimg.com', 'github.com', 'blizzard.com', 'w3.org')


# a licence text ships verbatim: the GPL names the FSF's pages (D-02); ForeverDB's LICENSE.txt names its site (D-201)
LICENCE_HOSTS = ('fsf.org', 'gnu.org', 'foreverdb.net')
# the credit lines the open sources' licences ask for (D-201), only in the header of a generated Data file: ForeverDB's
# "-- Data: ForeverDB.net (https://foreverdb.net)" (its 7(b) term), EG Link's "Data from Efficient Games
# (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/...)"; never a link the addon shows
CREDIT_HOSTS = ('foreverdb.net', 'efficient.games', 'creativecommons.org', 'wowaddons.gg')   # the last: D-264


# the author's own channels, shown in the main window's footer as a link to copy (D-108): exactly these
# two, and only in the theme's T.LINKS
AUTHOR_LINKS = ('https://www.twitch.tv/mrvulo', 'https://discord.gg/mxhvFBSXSf')
# D-224, the user's yes of 2026-12-13: the raid chat may get the address of the guild's own reserve list, from here only
SOFTRES_LINK = '"https://softres.it/raid/"'


# where the addon may name a fan site whose item pages tools/web_sources.py reads (D-157 step 2): as a credit in
# the header of the gear data and in LICENSES/THIRD-PARTY.md (not read here: .md), never as a link
FAN_SITE_CREDITS = {'Data/GearData.lua'}


def test_no_links_to_fan_sites():
    texts = addon_files(exts=('.lua', '.toc', '.xml', '.txt'))
    for rel, text in texts:
        body = text.split('local _, ns', 1)[-1] if rel in FAN_SITE_CREDITS else text
        for site in ('foreverchanges', 'metaforge'):
            assert site not in body.lower(), f'{rel} names {site} (no links to fan sites; a credit only in a data header)'
        allowed = ALLOWED_HOSTS + (LICENCE_HOSTS if rel.startswith('LICENSES/') else ())
        if rel.startswith('Data/'):
            head = header(text)
            for host in re.findall(r'https?://([A-Za-z0-9.-]+)', head):
                assert host.endswith(allowed + CREDIT_HOSTS), f'{rel} header links to {host}'
            text = text[len(head):]
        if rel.replace('\\', '/').endswith('UI/Theme.lua'):
            for url in AUTHOR_LINKS:
                assert text.count(url) == 1, f'{rel}: the author\'s link {url} stands once in T.LINKS (D-108)'
                text = text.replace(url, '')
        if rel.replace('\\', '/').endswith('Raid/SoftRes.lua'):
            assert text.count(SOFTRES_LINK) == 1, f'{rel}: the list\'s link stands once (D-224)'
            text = text.replace(SOFTRES_LINK, '')
        for host in re.findall(r'https?://([A-Za-z0-9.-]+)', text):
            assert host.endswith(allowed), f'{rel} links to {host}: only Wowhead and the hosts of ALLOWED_HOSTS'


# fetchers kept from the TBC ledger and the first Forever builds (DECISIONS.md D-03): none since build_scan.py lost
# the site's icon lookup (D-251)
WOWHEAD_FETCH_KNOWN = set()
# the one tool that may ask wago.tools, and only along its API and CSV routes (DECISIONS.md D-101)
WAGO_FETCHER = 'fetch_tables.py'
# the one tool that downloads QuestieDB, through the GitHub API (DECISIONS.md D-157)
QUESTIE_FETCHER = 'questie_data.py'
# the one tool that downloads the WoWSims presets, through the GitHub API (DECISIONS.md D-161)
WOWSIMS_FETCHER = 'wowsims_weights.py'
# the one tool that may ask foreverchanges.pro (and name metaforge.app), only for item pages and the item sitemap
# within the sites' robots.txt (DECISIONS.md D-157, step 2); Wowhead stays forbidden everywhere
WEB_FETCHER = 'web_sources.py'
# the one tool that downloads the four open community sources (ForeverDB, Drop Tables, EG Link, Shortest Path
# Forever), behind its URL check (DECISIONS.md D-201); the builders read its cache through its helpers, never the net
OPEN_FETCHER = 'open_sources.py'
OPEN_SOURCE_URL = re.compile(r'https?://[^\s\'"]*(foreverdb\.net|valcheffnet/DropTables|JIVESCORP/eg-link-output-wowf|'
                             r'cjber/shortest-path-forever|efficient\.games)', re.I)


def test_no_tool_fetches_from_the_forbidden_sites():
    for name, text in tool_files():
        if name != WAGO_FETCHER:
            assert not re.search(r'https?://[^\s\'"]*wago\.tools', text), \
                f'tools/{name} has a wago.tools URL (only tools/{WAGO_FETCHER} may ask the site, D-101)'
            assert not re.search(r'^\s*(import|from)\s+fetch_tables\b', text, re.M), \
                f'tools/{name} imports the fetcher (build.py tables runs it as its own program)'
        if name != WEB_FETCHER:
            for site in ('foreverchanges', 'metaforge'):
                assert site not in text.lower(), f'tools/{name} names {site} (only tools/{WEB_FETCHER} may, D-157)'
            assert not re.search(r'^\s*(import|from)\s+web_sources\b', text, re.M) or name == 'build_gear.py', \
                f'tools/{name} imports the fan-site fetcher (build.py web runs it as its own program)'
        if name != QUESTIE_FETCHER:
            assert 'questie/questiedb' not in text.lower(), \
                f'tools/{name} names the QuestieDB repository (only tools/{QUESTIE_FETCHER} downloads it, D-157)'
            assert 'questie_data.refresh(' not in text, f'tools/{name} downloads QuestieDB (build.py questie does)'
        if name != WOWSIMS_FETCHER:
            assert 'wowsims_weights.refresh(' not in text, f'tools/{name} downloads WoWSims (build.py wowsims does)'
            for site in ('icy-veins', 'icyveins'):
                assert site not in text.lower(), f'tools/{name} names {site} (never a source, F-230)'
        if name not in WOWHEAD_FETCH_KNOWN:
            assert not re.search(r'https?://[^\s\'"]*wowhead\.com', text), f'tools/{name} fetches from Wowhead'
        if name != OPEN_FETCHER:
            assert not OPEN_SOURCE_URL.search(text), \
                f'tools/{name} names a URL of the open sources (only tools/{OPEN_FETCHER}; credits from its SOURCES, D-201)'
            assert not re.search(r'open_sources\.(refresh|fetch_foreverdb|fetch_github|Client|http_get)\b', text), \
                f'tools/{name} downloads the open sources (build.py sources runs tools/{OPEN_FETCHER})'
            assert not re.search(r'^\s*(import|from)\s+open_sources\b', text, re.M) or name in OPEN_SOURCE_READERS, \
                f'tools/{name} reads the open sources (only {sorted(OPEN_SOURCE_READERS)}, D-201)'
    # the fetcher: every wago.tools URL it names is one of the two allowed routes, it asks nothing else
    # (one urlopen, in http_get, behind check_url) and no other site
    text = read(os.path.join(TOOLS, WAGO_FETCHER))
    for url in re.findall(r'https?://[^\s\'"\)\]]+', text):
        assert re.match(r'^https://wago\.tools/(api/builds|db2/)', url), f'tools/{WAGO_FETCHER} names {url}'
    assert text.count('urlopen(') == 1, f'tools/{WAGO_FETCHER}: one place that asks the network'
    body = text[text.index('def http_get('):]
    body = body[:body.index('\ndef ')]
    assert body.index('check_url(url)') < body.index('urlopen('), 'http_get checks the URL before it asks'
    assert not re.search(r'method=[\'"](?!GET)', text), 'GET only'
    # the QuestieDB fetcher: the GitHub API of that one repository, one place that asks the network
    text = read(os.path.join(TOOLS, QUESTIE_FETCHER))
    for url in re.findall(r'https?://[^\s\'"\)\]]+', text):
        assert re.match(r'^https://(api\.github\.com/repos/\{QUESTIE_REPO\}|github\.com/Questie/questiedb\b|github\.com/amisia-loot/amisia\b)',
                        url), f'tools/{QUESTIE_FETCHER} names {url}'
    assert "QUESTIE_REPO = 'Questie/questiedb'" in text
    assert text.count('urlopen(') == 1, f'tools/{QUESTIE_FETCHER}: one place that asks the network'
    # the WoWSims fetcher: the GitHub API of that one repository, one place that asks the network, nothing it reads runs
    text = read(os.path.join(TOOLS, WOWSIMS_FETCHER))
    for url in re.findall(r'https?://[^\s\'"\)\]]+', text):
        assert re.match(r'^https://(api\.github\.com/repos/\{WOWSIMS_REPO\}|github\.com/wowsims/forever\b|github\.com/amisia-loot/amisia\b)',
                        url), f'tools/{WOWSIMS_FETCHER} names {url}'
    assert "WOWSIMS_REPO = 'wowsims/forever'" in text
    assert text.count('urlopen(') == 1, f'tools/{WOWSIMS_FETCHER}: one place that asks the network'
    assert not re.search(r'\b(eval|exec|subprocess|lupa|node)\b\s*\(', text.replace('_token()', '')), \
        f'tools/{WOWSIMS_FETCHER} runs nothing it downloads'
    # the simulation (F-358, D-265): the official release in one version, behind its checksum, without reports to its makers
    text = read(os.path.join(TOOLS, 'effect_values.py'))
    for url in re.findall(r'https?://[^\s\'"\)\]]+', text):
        assert re.match(r'^https://(api\.github\.com/(repos/\{WOWSIMS_REPO\})?$|github\.com/wowsims/forever/releases/download/\{CLI_VERSION\}'
                        r'|github\.com/amisia-loot/amisia\b)', url), f'tools/effect_values.py names {url}'
    assert "WOWSIMS_REPO = 'wowsims/forever'" in text and text.count('urlopen(') == 1
    assert text.index('digest != CLI_SHA256') < text.index('zipfile.ZipFile(') and "DO_NOT_TRACK='1'" in text
    assert 'effect_values.' not in read(os.path.join(TOOLS, 'auto_data.py')), 'by hand, never in the automatic run'
    # the fan-site fetcher: only the item pages and the item sitemap of the two sites' hosts, one place that asks
    # the network, behind check_url, GET only, never Wowhead
    text = read(os.path.join(TOOLS, WEB_FETCHER))
    for url in re.findall(r'https?://[^\s\'"\)\]]+', text):
        assert re.match(r'^https://(\{cfg\[|(foreverchanges\.pro|metaforge\.app)(/item/|/wow-forever/|/terms\b|$))', url), \
            f'tools/{WEB_FETCHER} names {url}'
    assert 'wowhead' not in text.lower(), f'tools/{WEB_FETCHER} names Wowhead'
    assert text.count('urlopen(') == 1, f'tools/{WEB_FETCHER}: one place that asks the network'
    body = text[text.index('def http_get('):]
    body = body[:body.index('\ndef ')]
    assert body.index('check_url(') < body.index('urlopen('), 'http_get checks the URL before it asks'
    assert not re.search(r'method=[\'"](?!GET)', text), 'GET only'
    import web_sources
    assert web_sources.SITES['foreverchanges']['disallow'] == ('/admin', '/api/', '/search', '/spell/')
    assert web_sources.SITES['metaforge']['disallow'] == ('/api/wardogs/map/',)
    # the open sources' fetcher: only foreverdb.net's robots.txt, addon manifest, zip and data, the GitHub API of the
    # three repositories, and the credit and licence links; one place that asks the network, behind check_url, GET only
    text = read(os.path.join(TOOLS, OPEN_FETCHER))
    for url in re.findall(r'https?://[^\s\'"\)\]]+', text):
        assert re.match(r'^https://(foreverdb\.net(/|$|\))|wowaddons\.gg/data\b|github\.com/(valcheffnet/DropTables|JIVESCORP/eg-link-output-wowf|'
                        r'cjber/shortest-path-forever|Anonomit/LootReserve)\b|\{|efficient\.games|creativecommons\.org/licenses/)', url), \
            f'tools/{OPEN_FETCHER} names {url}'
    assert 'wowhead' not in text.lower() and 'raw.githubusercontent' not in text
    assert text.count('urlopen(') == 1, f'tools/{OPEN_FETCHER}: one place that asks the network'
    body = text[text.index('def http_get('):]
    body = body[:body.index('\ndef ')]
    assert body.index('check_url(') < body.index('urlopen('), 'http_get checks the URL before it asks'
    assert not re.search(r'method=[\'"](?!GET)', text), 'GET only'
    import open_sources
    assert open_sources.ORDER == ('foreverdb', 'droptables', 'eglink', 'spf', 'lootreserve', 'wowaddons')
    # of the data pack only what players recorded and its licence, never the tables of the game client (D-264)
    assert open_sources.PACK_MEMBERS == ('LICENSE.txt', 'README.md', 'wowforever.sqlite')
    for name, text in tool_files():
        for sql in re.findall(r'pack_rows\(\s*"([^"]*)"', text):
            assert set(re.findall(r'(?:FROM|JOIN)\s+(\w+)', sql)) <= {'loot', 'npcs', 'positions', 'quests', 'quest_npcs', 'vendors', 'trainers'}, sql
    assert open_sources.REPOS == ('valcheffnet/DropTables', 'JIVESCORP/eg-link-output-wowf', 'cjber/shortest-path-forever',
                                  'Anonomit/LootReserve')
    # of the other addon only its loot table and licence, never its code (D-239)
    assert open_sources.SOURCES['lootreserve']['keep'] == ('Data.lua', 'LICENCE')
    # the code of Drop Tables is all rights reserved: only its data and licences are kept
    assert not any(p.startswith('DropTables') for p in open_sources.SOURCES['droptables']['keep'])


# the tools that may read the open sources' cache through tools/open_sources.py (D-201): the fetcher, build.py (runs
# it), the readers of phase 2 (open_raidloot.py: the Forever raids' loot tables, F-319, D-239) and the builders the spec docs/specs/2026-12-05-offene-datenquellen.md names
OPEN_SOURCE_READERS = {'open_sources.py', 'build.py', 'open_drops.py', 'open_world.py', 'open_travel.py', 'open_raidloot.py',
                       'build_bis.py', 'build_gear.py', 'build_dungeons.py', 'build_quests.py', 'build_dungeonquests.py',
                       'build_map.py', 'build_dungeonmaps.py'}
# what a generated file's header must carry when it names an open source (D-201): the credit its licence asks for
OPEN_SOURCE_CREDITS = {
    'ForeverDB': ('-- Data: ForeverDB.net (https://foreverdb.net)', 'GPL-3.0'),
    'Drop Tables': ('Forever Drop Tables contributors', 'CC BY-SA 4.0'),
    'Efficient Games': ('Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0', 'CC BY 4.0'),
    'Shortest Path Forever': ('Shortest Path Forever', 'GPL-3.0-or-later'),
    'LootReserve': ('LootReserve (https://github.com/Anonomit/LootReserve), MIT, Copyright (c) 2022 Anonomit', 'MIT'),
    'WowAddons': ('Data from the WoW Forever Community Data Pack by WowAddons (https://wowaddons.gg/data)', 'CC BY 4.0'),
}


# the tools that may read QuestieDB (D-157): its reader and the gear build; build.py only runs the reader's download;
# build_bis.py only its item names (questie_data.item_names) for the WoWSims gear sets' .gear.siml files (F-239);
# the quest builds only the quest levels (questie_data.quest_levels, D-198); build_gear.py also the quest factions (D-244)
QUESTIE_READERS = {'questie_data.py', 'build_gear.py', 'build.py', 'build_bis.py', 'build_quests.py',
                   'build_dungeonquests.py', 'build_dungeons.py'}
# the generated files that name QuestieDB in their header (and only there)
QUESTIE_HEADERS = {'Data/GearData.lua', 'Data/QuestData.lua', 'Data/DungeonQuestData.lua', 'Data/DungeonData.lua'}


def test_questie_data_only_through_its_reader():
    for name, text in tool_files():
        if name not in QUESTIE_READERS:
            assert 'questie' not in text.lower(), f'tools/{name} reads QuestieDB (only {sorted(QUESTIE_READERS)}, D-157)'
    for rel, text in addon_files(skip=('Locales/',)):
        if rel in QUESTIE_HEADERS:
            assert 'questie' not in text.lower().split('local _, ns', 1)[1], f'{rel} names QuestieDB outside its header'
            continue
        assert 'questie' not in text.lower(), f'{rel} names QuestieDB (only the headers of {sorted(QUESTIE_HEADERS)}, D-157)'


def header(text):
    out = []
    for line in text.splitlines():
        if not line.startswith('--'):
            break
        out.append(line)
    return '\n'.join(out)


def test_every_generated_file_names_its_generator_and_sources():
    licence = read(os.path.join(ADDON, 'LICENSES', 'AllTheThings-MIT.txt'))
    wowsims = read(os.path.join(ADDON, 'LICENSES', 'WoWSims-MIT.txt'))
    third = read(os.path.join(ADDON, 'LICENSES', 'THIRD-PARTY.md'))
    data = addon_files(skip=('Core/', 'Raid/', 'Gear/', 'Collect/', 'UI/', 'Locales/'))
    data = [(rel, text) for rel, text in data if rel.startswith('Data/')]
    assert len(data) >= 10
    for rel, text in data:
        head = header(text)
        m = re.search(r'generated by tools/(build_\w+\.py)', head, re.I)
        assert m, f'{rel}: the header names no generator (GENERATED by tools/build_*.py)'
        script = read(os.path.join(TOOLS, m.group(1)))
        assert os.path.basename(rel) in script, f'{rel}: tools/{m.group(1)} does not write it'
        assert re.search(r'\bfrom\b|\bSources?:|\btables?\b', head), f'{rel}: the header names no source'
        if 'AllTheThings' in head:
            assert 'MIT' in head and 'LICENSES' in head, f'{rel}: AllTheThings data without its MIT credit'
            assert rel in licence, f'{rel} uses AllTheThings data but LICENSES/AllTheThings-MIT.txt does not list it'
        if re.search(r'foreverchanges|metaforge', head, re.I):
            assert rel in FAN_SITE_CREDITS, f'{rel}: fan-site data outside the gear data (D-157 step 2)'
            assert 'LICENSES/THIRD-PARTY.md' in head and rel in third, f'{rel}: fan-site data without its credit'
            # a fan site never as a link (D-02); only the links the open sources' licences ask for in their credit (D-201)
            assert all(h.endswith(CREDIT_HOSTS) for h in re.findall(r'https?://([A-Za-z0-9.-]+)', head)), \
                f'{rel}: a fan site as a link (D-02)'
        if 'WoWSims' in head:
            assert 'MIT' in head and 'LICENSES/WoWSims-MIT.txt' in head, f'{rel}: WoWSims data without its MIT credit'
            assert rel in wowsims and rel in third.replace('`Amisia/', '`'), f'{rel} uses WoWSims data but LICENSES does not name it'
        if 'QuestieDB' in head:
            assert 'GPL-3.0' in head and 'LICENSES/THIRD-PARTY.md' in head, f'{rel}: QuestieDB data without its credit'
            assert rel in third, f'{rel} uses QuestieDB data but LICENSES/THIRD-PARTY.md does not name it'
        for name, (credit, lic) in OPEN_SOURCE_CREDITS.items():
            if name in head:
                assert credit in head and lic in head and 'LICENSES/THIRD-PARTY.md' in head, \
                    f'{rel}: data of {name} without the credit its licence asks for (D-201)'
                assert rel in third, f'{rel} uses data of {name} but LICENSES/THIRD-PARTY.md does not name it'
        if 'EG Link' in head:
            assert 'Efficient Games' in head, f'{rel}: EG Link data without the credit "Data from Efficient Games" (D-201)'
        # D-157: Amisia is GPL-3.0, QuestieDB came in; other addons' data only after the user decides it (D-04)
        assert not re.search(r'OneForAll|AtlasLoot', head), f'{rel}: data of another addon nobody decided on (D-04)'
    for rel in re.findall(r'Data/\w+\.lua', licence):
        assert os.path.exists(modules.path_of(rel)), f'LICENSES names {rel}, which does not exist'
    # WoWSims-MIT.txt: decided with the spec F-230 (D-161); ForeverDB-LICENSE.txt with the open sources (D-201);
    # LootReserve-MIT.txt with the raids' loot tables (D-239, user 2026-12-18)
    assert sorted(os.listdir(os.path.join(ADDON, 'LICENSES'))) == ['AllTheThings-MIT.txt', 'ForeverDB-LICENSE.txt',
                                                                   'LootReserve-MIT.txt', 'THIRD-PARTY.md', 'WoWSims-MIT.txt'], \
        'a new licence file: decide it with the user first (D-04, D-157, D-161, D-201)'
    fdb = read(os.path.join(ADDON, 'LICENSES', 'ForeverDB-LICENSE.txt'))
    assert 'section 7(b)' in fdb and 'Data from ForeverDB.net (https://foreverdb.net)' in fdb
    assert wowsims.count('MIT License') == 1 and 'wowsims team' in wowsims and 'github.com/wowsims/forever' in wowsims


def test_amisia_ships_the_gpl_in_every_folder():
    """D-157: Amisia is GPL-3.0; the licence text stands at the root and in each addon folder (the release zip
    takes the tracked files of the folders), each TOC says so."""
    gpl = read(os.path.join(ROOT, 'LICENSE'))
    assert gpl.lstrip().startswith('GNU GENERAL PUBLIC LICENSE') and 'Version 3, 29 June 2007' in gpl
    for module in modules.MODULES:
        base = modules.folder(module)
        assert read(os.path.join(base, 'LICENSE')) == gpl, f'{base}/LICENSE is not the GPL-3.0 text of the root'
        for toc in sorted(f for f in os.listdir(base) if f.endswith('.toc')):
            assert '\n## X-License: GPL-3.0\n' in read(os.path.join(base, toc)), f'{toc} has no ## X-License: GPL-3.0'
    third = read(os.path.join(ADDON, 'LICENSES', 'THIRD-PARTY.md'))
    for word in ('AllTheThings', 'MIT', 'QuestieDB', 'GPL-3.0', 'github.com/Questie/questiedb', 'all rights reserved',
                 'WoWSims', 'github.com/wowsims/forever', 'WoWSims-MIT.txt',
                 # D-201: the four open sources with the credits their licences ask for
                 'Data from ForeverDB.net (https://foreverdb.net)', 'ForeverDB-LICENSE.txt',
                 'Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables', 'CC BY-SA 4.0',
                 'https://creativecommons.org/licenses/by-sa/4.0/', 'Copyright (c) 2026 Blackthornes',
                 'Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0',
                 'https://creativecommons.org/licenses/by/4.0/', 'Shortest Path Forever',
                 'https://github.com/cjber/shortest-path-forever', 'GPL-3.0-or-later'):
        assert word in third, f'LICENSES/THIRD-PARTY.md does not say {word}'


def test_bis_picks_are_a_bis_recommendation_not_a_guild_one():
    texts = [('tools/bis_picks.json', read(os.path.join(TOOLS, 'bis_picks.json')))]
    texts += addon_files(exts=('.lua',))
    for rel, text in texts:
        low = text.lower()
        for word in ('gilden-empfehlung', 'gildenempfehlung', 'guild recommendation', 'guild pick'):
            assert word not in low, f'{rel} calls the BiS picks "{word}" (they are "BiS-Empfehlung", not the guild\'s)'
    gear = '\n'.join(t for r, t in code_files() if r.startswith(('Gear/', 'UI/')))
    assert 'L["BiS-Empfehlung"]' in gear or 'BiS-Empfehlung)' in gear, 'the badge "BiS-Empfehlung" is shown'


def test_rage_of_the_storm_stays_at_30_to_34():
    picks = json.loads(read(os.path.join(TOOLS, 'bis_picks.json')))
    found = [p for p in picks['picks'] if p.get('item') == 280604]
    assert len(found) == 1, 'the pick of Rage of the Storm (280604) is there once'
    p = found[0]
    assert (p['class'], p['spec'], p['from'], p['to'], p['slot']) == ('SHAMAN', 'enh', 30, 34, 'MAINHAND'), p


# characters the game font has no glyph for (they draw as boxes; the curly quotes unverified, so kept out): use "·", straight quotes and textures
NO_GLYPH = re.compile('[–—…←-↓→•●▶▸„“”]')


def test_no_characters_the_game_font_lacks():
    for rel, text in addon_files(exts=('.lua', '.toc', '.xml')):
        for i, line in enumerate(text.splitlines(), 1):
            m = NO_GLYPH.search(line)
            assert not m, f'{rel}:{i}: U+{ord(m.group(0)):04X} has no glyph in the game font'


def test_the_forever_look():
    widgets = read(modules.path_of('UI/Widgets.lua'))
    theme = read(modules.path_of('UI/Theme.lua'))
    assert '"SharedButtonSmallTemplate"' in widgets, 'buttons and chips are the red profession-window button'
    assert '"PortraitFrameTemplate"' in widgets, 'windows are the client\'s portrait frame'
    atlases = re.search(r'T\.ATLASES = \{(.*?)\n\}', theme, re.S)
    assert atlases, 'Theme.lua keeps its atlas list'
    listed = set(re.findall(r'"([^"]+)"', atlases.group(1)))
    assert 'common-dropdown-a-button' in listed, 'dropdown and arrow buttons use the client\'s dropdown atlas'
    # D-06 (2026-10-10): talent nodes are square as in the classic talent window, a thin drawn frame;
    # neither the action bar's rounded rim nor the thick talents-node-square atlases
    assert 'UI-HUD-ActionBar-IconFrame' not in listed, 'talent nodes are square, no rounded action button rim'
    assert not any(a.startswith('talents-node-') for a in listed), 'no thick talent node atlases'
    assert re.search(r'T\.TALENT = \{', theme), 'the talent page\'s sizes and colours are theme tokens'
    assert 'common-dropdown-b-button' not in listed, 'no filter-button chips with the baked-in arrow'
    for rel, text in code_files():
        if rel == 'Core/SelfTest.lua':
            continue
        code = '\n'.join(line.split('--')[0] for line in text.splitlines())
        assert 'common-dropdown-b-button' not in code, f'{rel} uses the arrow chip atlas'


def test_no_foreign_libraries_menus_or_combat_log():
    words = ('LibStub', 'UIDropDownMenu', 'EasyMenu', 'MenuUtil', 'InterfaceOptions_AddCategory',
             'RegisterCanvasLayoutCategory', 'RegisterAddOnCategory', 'COMBAT_LOG_EVENT', 'CombatLogGetCurrentEventInfo')
    for rel, text in addon_files(exts=('.lua', '.xml', '.toc')):
        for w in words:
            assert w not in text, f'{rel} uses {w}'


# other addons are never named in what ships (AllTheThings only where its licence asks; see D-04)
OTHER_ADDONS = ('gargul', 'rclootcouncil', 'questie', 'atlasloot', 'oneforall', 'restedxp', 'tomtom', 'weakauras',
                'bigwigs', 'deadly boss mods', 'cepgp', 'monolithdkp', 'essentialdkp', 'zygor', 'guidelime',
                'fojji', 'foreverdungeonjournal', 'layerswap', 'foreverdungeonroutes', 'forever dungeon routes')

# D-05, exception of 2026-11-14 (F-205, D-131): the folder names of the addons that show a dungeon's bosses
# and time stand in one line of code, the list the dungeon bar looks for; nowhere else, no text, no comment.
# D-145's exception (the other layer addon's prefix in Gear/LayerForeign.lua) went with the layer part (D-195).
NAMED_IN_CODE = {
    'fojji': ('Gear/DungeonBar.lua', 'local OTHER_DUNGEON_ADDONS = {'),
    'foreverdungeonjournal': ('Gear/DungeonBar.lua', 'local OTHER_DUNGEON_ADDONS = {'),
}
# D-218: the GPL addon two files are adapted from, only in the comment at the head of these (its licence asks for it)
NAMED_IN_HEAD = {'foreverdungeonroutes': {'Gear/PosSolve.lua', 'Gear/PosTrack.lua'}}
# D-209: the prefix and folder of the other roll addon and of the loot council addon, one line of code each
NAMED_IN_CODE_TOO = {
    'gargul': ('Raid/ForeignRoll.lua', 'local PREFIX, ADDON_NAME = "GargulComm2", "Gargul"'),
    'rclootcouncil': ('Raid/ForeignCouncil.lua', 'local PREFIX, ADDON_NAME = "RCLC", "RCLootCouncil"'),
}


# D-05, exception of 2026-10-11 (spec docs/specs/2026-10-11-softres-gargul.md): "Gargul" only in these
# files, and there only in a comment or inside a text of L[...] (the import preview and its messages,
# the roll window mark "(Gargul)", the lead's hint); never in code, a setting key or a chat line sent.
NAMED_HERE = {
    'gargul': {'Raid/SoftRes.lua', 'Raid/Rolls.lua', 'Raid/RollWindow.lua', 'Raid/RollWatch.lua', 'Raid/RollFrame.lua',
               'UI/Pages/SoftRes.lua', 'UI/SoftResImport.lua', 'Locales/enUS_raid.lua', 'Locales/enUS_raid2.lua',
               'Raid/ForeignRoll.lua'},
    # D-209: the window mark, the setting and the lead's chat line; comments of its file
    'rclootcouncil': {'Raid/Rolls.lua', 'Raid/RollWindow.lua', 'Raid/ForeignCouncil.lua', 'Locales/enUS_raid2.lua'},
}


def _comment_start(line):
    """Where the Lua comment of line starts ("--" outside a quoted text), or -1."""
    quote, i = None, 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == '\\':
                i += 1
            elif c == quote:
                quote = None
        elif c in '"\'':
            quote = c
        elif line.startswith('--', i):
            return i
        i += 1
    return -1


def _named_where_allowed(rel, line, name):
    if name in NAMED_IN_HEAD:
        return rel in NAMED_IN_HEAD[name] and line.startswith('--')
    if name in NAMED_IN_CODE_TOO:
        where, start = NAMED_IN_CODE_TOO[name]
        if rel == where and line.startswith(start):
            return True
    if name in NAMED_IN_CODE:
        where, start = NAMED_IN_CODE[name]
        return rel == where and line.startswith(start)
    if rel not in NAMED_HERE.get(name, ()):
        return False
    low = line.lower()
    at = low.find(name)
    comment = _comment_start(low)
    if comment != -1 and comment < at:
        return True
    # inside L["..."]: every occurrence on the line stands in a quoted text after L[
    texts = re.findall(r'L\["((?:[^"\\]|\\.)*)"\]', line) + (re.findall(r'=\s*"((?:[^"\\]|\\.)*)"\s*$', line) if rel.startswith('Locales/') else [])
    return low.count(name) == sum(t.lower().count(name) for t in texts)


def test_other_addons_are_not_named_in_the_addon():
    for rel, text in addon_files(exts=('.lua', '.toc', '.xml'), skip=('Data/',)):
        for n, line in enumerate(text.splitlines(), 1):
            low = line.lower()
            for name in OTHER_ADDONS:
                if name in low:
                    assert _named_where_allowed(rel, line, name), f'{rel}:{n} names {name}'


def test_the_named_exception_stays_narrow():
    assert set(NAMED_HERE) == {'gargul', 'rclootcouncil'}
    assert set(NAMED_IN_CODE) == {'fojji', 'foreverdungeonjournal'}
    # D-218: once in each head, beside the licence; nowhere else in the addon, and in no document
    assert NAMED_IN_HEAD == {'foreverdungeonroutes': {'Gear/PosSolve.lua', 'Gear/PosTrack.lua'}}
    for rel, text in addon_files(exts=('.lua',), skip=('Data/',)):
        if rel in NAMED_IN_HEAD['foreverdungeonroutes']:
            head = text.split('local ADDON, ns = ...')[0]
            assert text.lower().count('foreverdungeonroutes') == 1 == head.lower().count('foreverdungeonroutes'), rel
            assert 'Copyright (c) 2026 Checkov23' in head and 'GPL-3.0-or-later' in head and 'THIRD-PARTY.md' in head, rel
    assert not _named_where_allowed('Gear/PosSolve.lua', 'local x = "ForeverDungeonRoutes"', 'foreverdungeonroutes')
    assert not _named_where_allowed('Gear/PosDiag.lua', '-- ForeverDungeonRoutes', 'foreverdungeonroutes')
    assert set(NAMED_IN_CODE_TOO) == {'gargul', 'rclootcouncil'}
    assert not _named_where_allowed('Raid/ForeignRoll.lua', 'local x = "Gargul"', 'gargul')
    assert _named_where_allowed('Raid/ForeignRoll.lua', 'local PREFIX, ADDON_NAME = "GargulComm2", "Gargul"', 'gargul')
    assert not _named_where_allowed('Gear/LayerForeign.lua', 'local OTHER_PREFIX = "X"', 'layerswap')
    # no line names the other layer addon any more, and no document either (D-05, D-195)
    lines = [ln for rel, text in addon_files(exts=('.lua', '.toc', '.xml'), skip=('Data/',))
             for ln in text.splitlines() if 'layerswap' in ln.lower()]
    assert not lines, lines
    for doc in (DECISIONS, os.path.join(ROOT, 'docs', 'ARCHITECTURE.md'), os.path.join(ROOT, 'docs', 'FEATURES.md'),
                os.path.join(ROOT, 'CHANGELOG.md')):
        assert 'layerswap' not in read(doc).lower(), f'{doc} names the other layer addon'
        assert not re.search(r'forever ?dungeon ?routes', read(doc), re.I), f'{doc} names the GPL addon of D-218'
    assert _named_where_allowed('Gear/DungeonBar.lua', 'local OTHER_DUNGEON_ADDONS = { "fojjicore" }', 'fojji')
    assert not _named_where_allowed('Gear/DungeonBar.lua', '-- fojjicore', 'fojji')
    assert not _named_where_allowed('Gear/RunTimer.lua', 'local OTHER_DUNGEON_ADDONS = { "fojjicore" }', 'fojji')
    assert not _named_where_allowed('Raid/Awards.lua', '-- Gargul', 'gargul')
    assert not _named_where_allowed('Raid/Rolls.lua', 'local x = "Gargul"', 'gargul')
    assert _named_where_allowed('Raid/Rolls.lua', 'ns.msg(L["Gargul-Runde"])', 'gargul')
    assert _named_where_allowed('Raid/Rolls.lua', 'local x = 1 -- "Gargul"', 'gargul')
    # a "--" inside a quoted text starts no comment: a chat line naming it is code, not a comment
    assert not _named_where_allowed('Raid/Rolls.lua', 'ns.Say("-- Gargul round", "RAID")', 'gargul')
    assert not _named_where_allowed('Raid/Rolls.lua', "local x = '--' .. 'Gargul'", 'gargul')
    assert not _named_where_allowed('Raid/Rolls.lua', 'local x = "a\\"--" .. "Gargul"', 'gargul')


def test_the_version_stands_only_in_the_toc():
    for rel, text in code_files():
        assert not re.search(r'ns\.VERSION\s*=\s*"', text), f'{rel} sets a version literal (the TOC holds it)'
    core = read(modules.path_of('Core/Core.lua'))
    assert re.search(r'ns\.VERSION = GetAddOnMetadata and GetAddOnMetadata\(ADDON, "Version"\)', core)


# ---------------------------------------------------------------- the documents themselves
def test_every_decision_says_how_it_is_kept():
    text = read(DECISIONS)
    blocks = re.split(r'^## ', text, flags=re.M)[1:]
    ids = []
    for b in blocks:
        title = b.splitlines()[0]
        m = re.match(r'(D-\d\d) ', title)
        if not m:
            continue
        ids.append(m.group(1))
        assert re.search(r'^\*\*Datum:\*\* \d{4}-\d{2}-\d{2}', b, re.M), f'{title}: no date'
        for field in ('Entscheidung', 'Grund', 'Folge'):
            assert f'**{field}:**' in b, f'{title}: no {field}'
        assert '**Durchgesetzt durch:**' in b or '**Nicht maschinell geprüft**' in b, f'{title}: says neither how it is enforced nor that it is not'
    assert len(ids) >= 20 and len(ids) == len(set(ids)), 'decisions D-01 ... are numbered once each'


def test_every_test_the_decisions_name_exists():
    text = read(DECISIONS)
    named = re.findall(r'`((?:tools|tests|Amisia|Amisia_Gear|Amisia_Dungeons|Amisia_Talents|Amisia_Quests|Amisia_Characters|Amisia_Professions)/[\w./-]+?)(?:::(\w+))?`', text)
    assert named
    for path, func in named:
        full = os.path.join(ROOT, path)
        assert os.path.exists(full), f'DECISIONS.md names {path}, which does not exist'
        if func:
            src = read(full)
            assert re.search(r'^def ' + func + r'\(', src, re.M), f'DECISIONS.md names {path}::{func}, which does not exist'


def test_claude_md_points_to_the_documents():
    text = read(os.path.join(ROOT, 'CLAUDE.md'))
    assert 'docs/ARCHITECTURE.md' in text and 'docs/DECISIONS.md' in text


# ---------------------------------------------------------------- specs (DECISIONS D-35)
SPECS = os.path.join(ROOT, 'docs', 'specs')


def template_headings():
    heads = [ln[3:].strip() for ln in read(os.path.join(SPECS, 'TEMPLATE.md')).splitlines() if ln.startswith('## ')]
    assert heads == ['Ziel', 'Was es tut', 'Was es ausdrücklich nicht tut', 'Abläufe', 'Abnahmekriterien',
                     'Sonderfälle', 'Missbrauch/Vertrauen', 'Daten', 'Offene Fragen', 'Entscheidungen'], heads
    return heads


def test_every_spec_has_the_template_headings():
    heads = template_headings()
    assert os.path.exists(os.path.join(SPECS, 'README.md'))
    for name in sorted(os.listdir(SPECS)):
        if not name.endswith('.md') or name in ('README.md', 'TEMPLATE.md'):
            continue
        have = [ln[3:].strip() for ln in read(os.path.join(SPECS, name)).splitlines() if ln.startswith('## ')]
        missing = [h for h in heads if h not in have]
        assert not missing, f'docs/specs/{name} lacks the headings: {", ".join(missing)}'


def test_the_documents_point_to_features_and_specs(arch):
    claude = read(os.path.join(ROOT, 'CLAUDE.md'))
    for doc in ('docs/FEATURES.md', 'docs/specs'):
        assert doc in claude, f'CLAUDE.md does not name {doc}'
        assert doc in arch, f'ARCHITECTURE.md does not name {doc}'


def test_the_key_bindings_are_read_by_the_client_itself():
    # a folder's Bindings.xml loads without the TOC (listed there it would load as a frame file); each binding has its
    # name and its function in the folder's code (F-291)
    for module in modules.MODULES:
        folder = modules.folder(module)
        path = os.path.join(folder, 'Bindings.xml')
        assert 'Bindings.xml' not in read(os.path.join(folder, modules.toc_name(module)))
        if not os.path.exists(path):
            continue
        xml = read(path)
        code = '\n'.join(text for _, text in addon_files(exts=('.lua',)))
        names = re.findall(r'<Binding name="(\w+)" header="(\w+)"', xml)
        assert names
        for name, header in names:
            assert f'BINDING_NAME_{name} =' in code and f'BINDING_HEADER_{header} =' in code, name
        for fn in re.findall(r'\bif (\w+) then \1\(\) end', xml):
            assert f'_G.{fn} =' in code, fn
