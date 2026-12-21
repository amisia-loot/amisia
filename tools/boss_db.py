"""The spells of the dungeon and raid bosses (F-352, D-256): which spells a boss casts, from three open sources
(each GPL-3.0 or GPL-2.0-or-later, so GPL-3.0 may use them; notices in Amisia/LICENSES/THIRD-PARTY.md):

- CMaNGOS classic-db (github.com/cmangos/classic-db, GPL-3.0): the world database of the Classic emulator, its
  Full_DB dump. creature_template (Entry, Name, SpellList, ScriptName), creature_template_spells (spell1-10),
  creature_spell_list (SpellId per list) and creature_ai_scripts (EventAI: a cast is action type 11, its spell the
  action's first parameter; event_type says when).
- cmangos/mangos-classic (GPL-2.0-or-later, every file "or (at your option) any later version"): the ScriptDevAI
  scripts of the bosses whose creature_template names a ScriptName. Only facts are read: the spell numbers of the
  `SPELL_*` names a boss's AI struct uses (`enum { SPELL_X = 123 }`); no code is taken.
- MyBossSuite (github.com/dldvlpr-addons-wow/MyBossSuite, GPL-3.0): the spell timers of Forever raid bosses, only the
  files its tool wcl-ingest generated from Warcraft Logs (their head says so); the others it made from boss mods of
  other licences stay out (D-04).

    python3 tools/build.py bossdb        downloads them into ~/addons/_cache/bossdb (GitHub API, one request at a time)

`build.py data` reads the cache only (tools/build_boss_spells.py) and never downloads it.
"""
import csv
import gzip
import io
import json
import os
import re
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

CACHE = os.path.expanduser(os.environ.get('AMISIA_BOSSDB_CACHE') or '~/addons/_cache/bossdb')
USER_AGENT = 'Amisia-build-tool/1.0 (tools/boss_db.py; +https://github.com/amisia-loot/amisia)'
PAUSE = 1.0   # seconds between two requests

# (folder in the cache, repository, the files kept: a test of the path)
CMANGOS = ('classic-db', 'cmangos/classic-db',
           lambda p: p in ('LICENSE.md', 'README.md', 'COPYRIGHT.md') or re.match(r'^Full_DB/ClassicDB_[\w.]+\.sql\.gz$', p))
SCRIPTS_ROOT = 'src/game/AI/ScriptDevAI/scripts'
MANGOS = ('mangos-classic', 'cmangos/mangos-classic',
          lambda p: p in ('LICENSE', 'README.md')
          or re.match(r'^' + SCRIPTS_ROOT + r'/(eastern_kingdoms|kalimdor)/[^/]+/[^/]+\.cpp$', p))
MYBOSS = ('mybosssuite', 'dldvlpr-addons-wow/MyBossSuite',
          lambda p: p in ('LICENSE', 'LICENSE.md', 'README.md') or re.match(r'^Modules/BossTimer/Data/vanilla/.+\.lua$', p))
SOURCES = (CMANGOS, MANGOS, MYBOSS)

CMANGOS_SOURCE = 'CMaNGOS classic-db (github.com/cmangos/classic-db, GPL-3.0; see LICENSES/THIRD-PARTY.md)'
MANGOS_SOURCE = 'the ScriptDevAI scripts of cmangos/mangos-classic (GPL-2.0-or-later; spell numbers only)'
MYBOSS_SOURCE = 'MyBossSuite (github.com/dldvlpr-addons-wow/MyBossSuite, GPL-3.0; its Warcraft Logs files only)'
WCL_MARK = re.compile(r'wcl-ingest', re.I)

# EventAI events in combat (CreatureEventAI): timer in combat 0, health 2, mana 3, aggro 4, range 9, out-of-combat
# LOS 10, target health 12, target casting 13, friendly health 14, friendly CC 15, friendly missing buff 16; not:
# out-of-combat timer 1, killed a unit 5, death 6, evade 7, spell hit 8, spawned 11, reached home 21 ...
COMBAT_EVENTS = {0, 2, 3, 4, 9, 12, 13, 14, 15, 16}
HEALTH_EVENT = 2
CAST = 11


def log(*a):
    print(*a, file=sys.stderr)


def _token():
    import att_data
    return att_data._token()


def _get(url, token, raw=False):
    headers = {'User-Agent': USER_AGENT}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    if raw:
        headers['Accept'] = 'application/vnd.github.raw'
    time.sleep(PAUSE)
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=300) as r:
        return r.read()


def _tree(api, sha, token, prefix=''):
    """{path: blob sha} of a tree, recursively; a listing GitHub truncates is walked one level at a time."""
    listing = json.loads(_get(f'{api}/git/trees/{sha}?recursive=1', token))
    if not listing.get('truncated'):
        return {prefix + t['path']: t['sha'] for t in listing['tree'] if t['type'] == 'blob'}
    out = {}
    flat = json.loads(_get(f'{api}/git/trees/{sha}', token))
    for t in flat['tree']:
        path = prefix + t['path']
        if t['type'] == 'blob':
            out[path] = t['sha']
        elif t['type'] == 'tree' and (SCRIPTS_ROOT.startswith(path) or path.startswith(SCRIPTS_ROOT)
                                      or path.startswith('Modules') or path.startswith('Full_DB')):
            out.update(_tree(api, t['sha'], token, path + '/'))
    return out


def refresh(dest=CACHE, sources=SOURCES):
    """Downloads the kept files of each source into dest/<folder> through the GitHub API, one request at a time; a
    file the repository no longer has is removed. Returns {folder: commit}."""
    token = _token()
    out = {}
    for folder, repo, keep in sources:
        api = f'https://api.github.com/repos/{repo}'
        info = json.loads(_get(api, token))
        commit = json.loads(_get(f'{api}/commits/{info["default_branch"]}', token))['sha']
        tree = json.loads(_get(f'{api}/git/commits/{commit}', token))['tree']['sha']
        wanted = {p: s for p, s in _tree(api, tree, token).items() if keep(p)}
        base = os.path.join(dest, folder)
        for path, blob in sorted(wanted.items()):
            target = os.path.join(base, path)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            with open(target, 'wb') as fh:
                fh.write(_get(f'{api}/git/blobs/{blob}', token, raw=True))
        for d, _dirs, files in os.walk(base):
            for f in files:
                rel = os.path.relpath(os.path.join(d, f), base).replace(os.sep, '/')
                if rel != 'COMMIT' and rel not in wanted:
                    os.remove(os.path.join(d, f))
        with open(os.path.join(base, 'COMMIT'), 'w', encoding='utf-8') as fh:
            fh.write(commit + '\n')
        out[folder] = commit
        log(f'{repo} {commit[:10]}: {len(wanted)} files -> {base}')
    return out


def commit_of(base, folder):
    p = os.path.join(base, folder, 'COMMIT')
    if os.path.exists(p):
        with open(p, encoding='utf-8') as fh:
            return fh.read().strip() or None
    return None


# ---------------------------------------------------------------- CMaNGOS classic-db
TUPLE = re.compile(r"\(((?:[^()']|'(?:[^'\\]|\\.)*')*)\)")


def _columns(sql, table):
    m = re.search(r'CREATE TABLE `' + table + r'` \((.*?)\n\) ENGINE', sql, re.S)
    if not m:
        return None
    return [c for c in re.findall(r'^\s+`(\w+)`', m.group(1), re.M)]


def _rows(sql, table):
    """The rows of a table of the dump as dicts by column name (strings)."""
    cols = _columns(sql, table)
    if not cols:
        return []
    out = []
    for m in re.finditer(r'^INSERT INTO `' + table + r'` VALUES (.*?);$', sql, re.M | re.S):
        for t in TUPLE.finditer(m.group(1)):
            vals = next(csv.reader(io.StringIO(t.group(1)), quotechar="'", escapechar='\\'))
            if len(vals) == len(cols):
                out.append(dict(zip(cols, vals)))
    return out


def _int(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return 0


def read_cmangos(base):
    """{npc: {'name', 'script', 'spells': [(spell, 'ai' | 'ai-hp' | 'list' | 'template')]}} of the dump, or None."""
    folder = os.path.join(base, CMANGOS[0], 'Full_DB')
    dumps = sorted(f for f in os.listdir(folder) if f.endswith('.sql.gz')) if os.path.isdir(folder) else []
    if not dumps:
        return None
    with gzip.open(os.path.join(folder, dumps[-1]), 'rt', encoding='utf-8', errors='replace') as fh:
        sql = fh.read()
    npcs = {}
    lists = {}
    for r in _rows(sql, 'creature_spell_list'):
        sp = _int(r.get('SpellId'))
        if sp > 0:
            lists.setdefault(_int(r.get('Id')), []).append(sp)
    for r in _rows(sql, 'creature_template'):
        e = _int(r.get('Entry'))
        n = {'name': r.get('Name') or '', 'script': (r.get('ScriptName') or '').strip(), 'spells': []}
        for sp in lists.get(_int(r.get('SpellList')), []):
            n['spells'].append((sp, 'list'))
        npcs[e] = n
    for r in _rows(sql, 'creature_template_spells'):
        n = npcs.get(_int(r.get('entry')))
        if n is None:
            continue
        for k in range(1, 11):
            sp = _int(r.get(f'spell{k}'))
            if sp > 0:
                n['spells'].append((sp, 'template'))
    for r in _rows(sql, 'creature_ai_scripts'):
        n = npcs.get(_int(r.get('creature_id')))
        ev = _int(r.get('event_type'))
        if n is None or ev not in COMBAT_EVENTS:
            continue
        for k in (1, 2, 3):
            if _int(r.get(f'action{k}_type')) == CAST and _int(r.get(f'action{k}_param1')) > 0:
                n['spells'].append((_int(r.get(f'action{k}_param1')), 'ai-hp' if ev == HEALTH_EVENT else 'ai'))
    return npcs


# ---------------------------------------------------------------- mangos-classic ScriptDevAI
ENUM_SPELL = re.compile(r'\b(SPELL_\w+)\s*=\s*(\d+)')
STRUCT = re.compile(r'^struct\s+(\w+)\s*:', re.M)
SCRIPT_NAME = re.compile(r'->Name\s*=\s*"(\w+)"\s*;\s*\n\s*\w+->GetAI\s*=\s*&(\w+)(?:<(\w+)>)?')
GETAI = re.compile(r'(?:UnitAI|CreatureAI)\s*\*\s*(\w+)\s*\(\s*Creature\s*\*\s*\w+\s*\)\s*\{[^}]*?new\s+(\w+)\s*\(', re.S)


def read_scripts(base):
    """{script name: [spell, ...]} of the ScriptDevAI files: per AI struct the spell numbers of the SPELL_* names it uses
    (the file's enums), by the script name the file registers for it; or None without the download."""
    root = os.path.join(base, MANGOS[0], SCRIPTS_ROOT)
    if not os.path.isdir(root):
        return None
    out = {}
    for d, _dirs, files in os.walk(root):
        for f in sorted(files):
            if not f.endswith('.cpp'):
                continue
            with open(os.path.join(d, f), encoding='utf-8', errors='replace') as fh:
                text = fh.read()
            ids = {}
            for name, num in ENUM_SPELL.findall(text):
                ids.setdefault(name, int(num))
            if not ids:
                continue
            # each AI struct's block: from its line to the next struct (or the file's end)
            starts = [(m.start(), m.group(1)) for m in STRUCT.finditer(text)]
            uses = {}
            for i, (pos, name) in enumerate(starts):
                end = starts[i + 1][0] if i + 1 < len(starts) else len(text)
                block = text[pos:end]
                found = []
                for ref in re.findall(r'\b(SPELL_\w+)\b', block):
                    sp = ids.get(ref)
                    if sp and sp not in found:
                        found.append(sp)
                uses[name] = found
            getai = {fn: struct for fn, struct in GETAI.findall(text)}
            for script, fn, generic in SCRIPT_NAME.findall(text):
                # GetAI_x() returning new xAI, or the template GetNewAIInstance<xAI>
                struct = generic or getai.get(fn)
                if struct in uses and uses[struct]:
                    out.setdefault(script, [])
                    for sp in uses[struct]:
                        if sp not in out[script]:
                            out[script].append(sp)
    return out


# ---------------------------------------------------------------- MyBossSuite
MB_ENTRY = re.compile(r'BossTimerData\s*\[\s*(\d+)\s*\]\s*=')


def read_mybosssuite(base):
    """{npc: [spell, ...]} of MyBossSuite's Warcraft Logs files (their head names wcl-ingest), or None. A file's npc
    list (npcIds) shares its spells."""
    root = os.path.join(base, MYBOSS[0], 'Modules', 'BossTimer', 'Data', 'vanilla')
    if not os.path.isdir(root):
        return None
    out = {}
    for d, _dirs, files in os.walk(root):
        for f in sorted(files):
            if not f.endswith('.lua'):
                continue
            with open(os.path.join(d, f), encoding='utf-8', errors='replace') as fh:
                text = fh.read()
            if not WCL_MARK.search(text[:600]):
                continue
            for m in MB_ENTRY.finditer(text):
                npc = int(m.group(1))
                body = text[m.end():]
                nxt = MB_ENTRY.search(body)
                body = body[:nxt.start()] if nxt else body
                npcs = [npc]
                mm = re.search(r'npcIds\s*=\s*\{([^}]*)\}', body)
                if mm:
                    npcs += [int(x) for x in re.findall(r'\d+', mm.group(1))]
                spells = []
                tm = re.search(r'timers\s*=\s*\{(.*)\}', body, re.S)
                for sp in re.findall(r'spellId\s*=\s*(\d+)', tm.group(1) if tm else body) or \
                        re.findall(r'\{\s*(\d{3,})\s*,', tm.group(1) if tm else ''):
                    sp = int(sp)
                    if sp not in spells:
                        spells.append(sp)
                for n in npcs:
                    out.setdefault(n, [])
                    for sp in spells:
                        if sp not in out[n]:
                            out[n].append(sp)
    return out


def read(base=CACHE):
    """Every source's spells per NPC: {'npcs': {npc: [(spell, how)]}, 'names': {npc: name}, 'commits': {folder: sha},
    'sources': [source texts]} or None without any download. how: 'ai', 'ai-hp', 'list', 'template', 'script', 'wcl'."""
    cm = read_cmangos(base)
    scripts = read_scripts(base)
    mb = read_mybosssuite(base)
    if cm is None and mb is None:
        log(f'no boss spell sources in {base} (python3 tools/build.py bossdb)')
        return None
    npcs, names, sources = {}, {}, []
    if cm is not None:
        sources.append(CMANGOS_SOURCE)
        for npc, n in cm.items():
            names[npc] = n['name']
            spells = list(n['spells'])
            for sp in (scripts or {}).get(n['script'], []) if n['script'] else []:
                spells.append((sp, 'script'))
            if spells:
                npcs[npc] = spells
        if scripts:
            sources.append(MANGOS_SOURCE)
    if mb:
        sources.append(MYBOSS_SOURCE)
        for npc, spells in mb.items():
            npcs.setdefault(npc, [])
            npcs[npc] += [(sp, 'wcl') for sp in spells]
    commits = {f: commit_of(base, f) for f, _r, _k in SOURCES}
    return {'npcs': npcs, 'names': names, 'commits': commits, 'sources': sources}


def main(argv=None):
    import argparse
    ap = argparse.ArgumentParser(description='download the boss spell sources into the cache (F-352)')
    ap.add_argument('--dest', default=CACHE)
    args = ap.parse_args(argv)
    refresh(args.dest)
    return 0


if __name__ == '__main__':
    sys.exit(main())
