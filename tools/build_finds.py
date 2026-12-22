"""The finds of players outside the author's guild (F-356, D-259): what Collect/FindsSync.lua took in on the author's client, kept on the N100,
and what the builds may use of it.

    python3 tools/build_finds.py [update] [--sv FILE...] [--archive FILE] [--marker FILE]
    python3 tools/build_finds.py report [--archive FILE]

`update` (a step of `build.py data`) reads `AmisiaDB.finds.box` of the SavedVariables into `tools/finds.json` (committed): per record the
senders that said it. A sender is the salted checksum the addon made of the name the server gave; the salt never leaves the SavedVariables.
A blocked sender's records go. The archives of the auto/* branches join in (tools/auto_data.py builds each day from main, and the author's PC
gets the branch's marker, D-253: without this the finds of a branch not merged yet would be gone for good). Every record passes the same check as the addon's. Then it writes the marker `Data/FindsDone.lua`: up to when
the finds are here, so the addon lets them go.

Nobody can check a stranger's word, so the builds use a value only where
- no own observation and nothing the guild told says something, and for items and drops no other source either, and
- two accounts or more say the same (places within NEAR of each other count as the same; hearsay of the guild is no witness here).
The characters of an honest client count as one account (its mark), but a changed client with two characters could still play two witnesses: `report` names what is new, confirmed and contradicted, and nothing is released
without the user (D-51).
"""
import argparse
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import build_scan  # noqa: E402
import modules  # noqa: E402

ARCHIVE = os.path.join(HERE, 'finds.json')
MARKER = modules.data_file('FindsDone.lua')
NEAR = 100            # hundredths of a percent of a map: two players at one NPC
MAX_KEYS = 50000      # records kept
KEY = re.compile(r'^(?:([qsw])([1-9]\d{0,6})|d([0-9a-f]{8}))$')
SID = re.compile(r'^[0-9a-f]{8}$')
KEPT = re.compile(r'^(\d{1,10});([0-9a-f]{4});(.+)$', re.S)
KILL = re.compile(r'^(\d+);(\d+);(\d+);(\d+);(\d+);([GE]);(\d+:\d+(?:,\d+:\d+)*)$')


def kill_of(text):
    """A kill "npc;instance;difficulty;day;encounter;source;item:count,..." as a checked record, or None."""
    m = KILL.match(text) if isinstance(text, str) else None
    if not m:
        return None
    pairs = [e.split(':') for e in m.group(7).split(',')]
    items = {int(i): int(n) for i, n in pairs}
    if len(items) != len(pairs):
        return None
    npc, inst, diff, day, enc = (int(m.group(i)) for i in range(1, 6))
    return build_scan.check_record({'npc': npc, 'inst': inst, 'diff': diff, 'day': day, 'enc': enc, 'src': m.group(6), 'o': '0' * 8, 'it': items})


def valid(key, text):
    m = KEY.match(key) if isinstance(key, str) else None
    if not m:
        return False
    if m.group(3):
        return kill_of(text) is not None
    r = build_scan._parse_canonical(m.group(1), text)
    if r is None or r['own'] != 0 or r.get('minlvl', 0) != 0:
        return False
    return bool(r['giver'] or r['ender'] or r['rewards'] or r['choices']) if m.group(1) == 'q' else bool(r['items'])


def empty():
    return {'v': 1, 'at': 0, 'c': {}, 't': {}}


def load(path=ARCHIVE):
    """The archive {'v', 'at': epoch, 'c': {sender: account}, 't': {key: {sender: record}}}; empty when there is none. What is not valid stays
    out."""
    if not path or not os.path.exists(path):
        return empty()
    with open(path, encoding='utf-8') as fh:
        return parse(json.load(fh))


def parse(raw):
    out = empty()
    raw = raw if isinstance(raw, dict) else {}
    out['at'] = raw.get('at') if isinstance(raw.get('at'), int) else 0
    for key, who in (raw.get('t') or {}).items():
        good = {s: v for s, v in who.items() if SID.match(s) and valid(key, v)} if isinstance(who, dict) else {}
        if good:
            out['t'][key] = good
    senders = {s for w in out['t'].values() for s in w}
    out['c'] = {s: c for s, c in (raw.get('c') or {}).items() if s in senders and isinstance(c, str) and SID.match(c)}
    return out


def branch_archives(root=ROOT):
    """The finds of the local auto/* branches, the newest first."""
    def git(*a):
        return subprocess.run(['git', *a], cwd=root, capture_output=True, text=True).stdout
    out = []
    for ref in git('for-each-ref', '--sort=-committerdate', '--format=%(refname:short)', 'refs/heads/auto/').split():
        try:
            out.append(parse(json.loads(git('show', f'{ref}:tools/finds.json') or '{}')))
        except ValueError:
            continue
    return out


def join(arch, other):
    """Takes from another archive what this one lacks. Returns how many records."""
    n = 0
    for key, who in other['t'].items():
        for sid, v in who.items():
            if sid not in arch['t'].get(key, {}):
                arch['t'].setdefault(key, {})[sid] = v
                n += 1
    for sid, c in other['c'].items():
        arch['c'].setdefault(sid, c)
    if n:
        arch['at'] = max(arch['at'], other['at'])
    return n


def text(arch):
    rows = [f'  {json.dumps(k)}: {json.dumps(arch["t"][k], ensure_ascii=False, sort_keys=True)}' for k in sorted(arch['t'])]
    return '{"v": 1, "at": ' + str(arch['at']) + ', "c": ' + json.dumps(arch['c'], sort_keys=True) + ', "t": {\n' + ',\n'.join(rows) + ('\n' if rows else '') + '}}\n'


def write(path, new):
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            if fh.read() == new:
                return False
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(new)
    return True


def absorb(arch, db, until=None):
    """Joins the finds of one SavedVariables table; {'new', 'changed', 'bad', 'blocked'}. until: when the file was written (epoch): no time
    in it counts for later."""
    got = {'new': 0, 'changed': 0, 'bad': 0, 'blocked': 0}
    finds = db.get('finds') if isinstance(db, dict) else None
    box = finds.get('box') if isinstance(finds, dict) else None
    if not isinstance(box, dict):
        return got
    for sid, s in (box.get('t') or {}).items() if isinstance(box.get('t'), dict) else ():
        recs = s.get('r') if isinstance(s, dict) else None
        if not isinstance(sid, str) or not SID.match(sid) or not isinstance(recs, dict):
            continue
        for key, v in recs.items():
            m = KEPT.match(v) if isinstance(v, str) else None
            if not m or not valid(key, m.group(3)):
                got['bad'] += 1
                continue
            if key not in arch['t'] and len(arch['t']) >= MAX_KEYS:
                continue   # nor does its time count: the addon keeps what is not here
            at = int(m.group(1))
            arch['at'] = max(arch['at'], at if until is None else min(at, int(until)))
            who = arch['t'].setdefault(key, {})
            if who.get(sid) != m.group(3):
                got['changed' if sid in who else 'new'] += 1
                who[sid] = m.group(3)
        if any(sid in w for w in arch['t'].values()) and isinstance(s.get('c'), str) and SID.match(s['c']):
            arch['c'][sid] = s['c']
    blocked = {s for s, on in box['blocked'].items() if on} if isinstance(box.get('blocked'), dict) else set()
    for key in list(arch['t']):
        for sid in blocked & set(arch['t'][key]):
            del arch['t'][key][sid]
            got['blocked'] += 1
        if not arch['t'][key]:
            del arch['t'][key]
    for sid in blocked:
        arch['c'].pop(sid, None)
    return got


def marker_text(arch):
    return ('-- GENERATED by tools/build_finds.py. Do not edit; rebuild instead.\n'
            '-- Source: the finds of other players in the SavedVariables (F-356), kept in tools/finds.json. FINDS_DONE: up to when (epoch) they are\n'
            '-- there; Collect/FindsSync.lua then takes them out of AmisiaDB.finds.\n'
            'local _, ns = ...\n'
            f'ns.FINDS_DONE = {arch["at"]}\n')


# ---------------------------------------------------------------- what the builds use
def _snap(places):
    """{sender: "map:x:y"} with the places near each other made one, the smallest of them; the others stay as they are."""
    out, seen = {}, []
    for sid, p in sorted(places.items(), key=lambda e: ([int(x) for x in e[1].split(':')], e[0])):
        c = [int(x) for x in p.split(':')]
        for q in seen:
            if len(q) == len(c) == 3 and q[0] == c[0] and abs(q[1] - c[1]) <= NEAR and abs(q[2] - c[2]) <= NEAR:
                c = q
                break
        else:
            seen.append(c)
        out[sid] = ':'.join(map(str, c))
    return out


def as_dbs(arch=None):
    """One SavedVariables-like table per sender, every record heard: build_scan.collect_observed then takes a value only where two hold it."""
    arch = load() if arch is None else arch
    dbs = {}
    for key, who in sorted(arch['t'].items()):
        m = KEY.match(key)
        if not m.group(1):
            continue
        kind, rid = m.group(1), int(m.group(2))
        recs = {sid: build_scan._parse_canonical(kind, v) for sid, v in who.items()}
        for f in ('gpos', 'epos', 'pos'):
            near = _snap({sid: r[f] for sid, r in recs.items() if r.get(f)})
            for sid, p in near.items():
                recs[sid][f] = p
        for sid, r in recs.items():
            db = dbs.setdefault(sid, {'drops': {'me': 'find:' + arch['c'].get(sid, sid)}, 'collect': {'ver': 3, 'q': {}, 's': {}, 'w': {}}})
            db['collect'][kind][rid] = build_scan.format_collect_record(kind, r)
    return [dbs[s] for s in sorted(dbs)]


QUEST_FIELDS = {'giver': 'giver', 'gpos': 'gpos', 'ender': 'ender', 'epos': 'epos', 'qlevel': 'qlevel', 'gname': 'gname', 'ename': 'ename',
                'obj': 'objective'}


def fill_quests(obs, arch=None):
    """Puts what two senders agree on into the own quest observations (build_dungeonquests.read_observed), only where a field is missing.
    A giver's place and name only with the same giver. Returns how many quests took something."""
    n = 0
    for qid, r in build_scan.collect_observed(as_dbs(arch))['q'].items():
        rec, took = dict(obs.get(qid) or {}), False
        for who, fields in (('giver', ('giver', 'gpos', 'gname')), ('ender', ('ender', 'epos', 'ename')), (None, ('qlevel', 'obj'))):
            if who and rec.get(who) and rec[who] != r.get(who):
                continue
            for f in fields:
                name = QUEST_FIELDS[f]
                if r.get(f) and not rec.get(name):
                    rec[name], took = r[f], True
        if took:
            rec.setdefault('day', r.get('day', 0))
            obs[qid] = rec
            n += 1
    return n


def drops(arch=None):
    """{npc: {item: senders}} of the bosses' loot two senders or more saw (each in a window of his own)."""
    arch = load() if arch is None else arch
    seen = {}
    for key, who in arch['t'].items():
        if key[0] != 'd':
            continue
        for sid, v in who.items():
            r = kill_of(v)
            if r and r['npc']:
                for item in r['it']:
                    seen.setdefault(r['npc'], {}).setdefault(item, set()).add(arch['c'].get(sid, sid))
    out = {}
    for npc, items in seen.items():
        good = {i: len(s) for i, s in items.items() if len(s) >= 2}
        if good:
            out[npc] = good
    return out


def fill_observed(observed, arch=None, item_ok=None):
    """Adds to build_scan.collect_observed's result the quests, vendors and mobs it has nothing of and two accounts of strangers agree on. Read
    apart, so that a stranger and what the guild told never make two witnesses together. Returns how many."""
    n = 0
    for kind, recs in build_scan.collect_observed(as_dbs(arch), item_ok).items():
        for rid, r in recs.items():
            if rid not in observed.setdefault(kind, {}):
                observed[kind][rid] = r
                n += 1
    return n


def add_item_sources(items, arch=None, item_ok=None):
    """Adds the confirmed drops to the sources of ForeverDB's shape (open_world.foreverdb_items), which build_gear.py takes only for items
    nothing else explains. Returns how many were added."""
    n = 0
    for npc, its in sorted(drops(arch).items()):
        for item in sorted(its):
            if item_ok is not None and not item_ok(item):
                continue
            recs = items.setdefault(item, [])
            if not any(r.get('npc') == npc for r in recs):
                recs.append({'k': 'm', 'npc': npc, 'name': None})
                n += 1
    return n


# ---------------------------------------------------------------- the report
def summary(arch):
    """{'records', 'senders', 'confirmed', 'against': [key, ...]}: confirmed, two senders say the same of a quest's giver and turn-in, a
    vendor's, mob's or kill's items; against, they name different givers or turn-ins, or another boss for one
    corpse (its loot may differ: who opens it later sees what is left)."""
    who = {s for w in arch['t'].values() for s in w}
    out = {'records': len(arch['t']), 'senders': len(who), 'confirmed': 0, 'against': []}
    for key, w in sorted(arch['t'].items()):
        if len(w) < 2:
            continue
        kind = key[0]
        if kind == 'd':
            clash = len({v.split(';')[0] for v in w.values()}) > 1
        elif kind == 'q':
            recs = [build_scan._parse_canonical('q', v) for v in w.values()]
            clash = any(len({r[f] for r in recs if r[f]}) > 1 for f in ('giver', 'ender'))
        else:
            clash = False
        if clash:
            out['against'].append(key)
        else:
            out['confirmed'] += len({arch['c'].get(s, s) for s in w}) > 1
    return out


def report_line(path=ARCHIVE):
    """One German line for the daily report, or None without finds."""
    arch = load(path)
    if not arch['t']:
        return None
    s = summary(arch)
    line = f'Funde von Spielern: {s["records"]} Sätze von {s["senders"]} Absendern, {s["confirmed"]} bestätigt, {len(s["against"])} widersprochen'
    if s['against']:
        line += ' (' + ', '.join(f'{k} von ' + '/'.join(sorted(arch['t'][k])) for k in s['against'][:4]) + (' ...' if len(s['against']) > 4 else '') + ')'
    return line + '.'


def update(archive=ARCHIVE, svs=None, marker=MARKER, log=print, branches=branch_archives):
    import build_scan_archive
    arch = load(archive)
    more = sum(join(arch, other) for other in branches())
    if more:
        log(f'auto/* branches: {more} finds main does not have yet')
    for p in (build_scan_archive.default_svs() if svs is None else svs):
        g = absorb(arch, build_scan.load_sv(p), os.path.getmtime(p))
        log(f'{p}: {g["new"]} new finds, {g["changed"]} changed, {g["bad"]} not valid, {g["blocked"]} of blocked senders out')
    wrote = write(archive, text(arch))
    write(marker, marker_text(arch))
    log(f'finds: {len(arch["t"])} records' + ('' if wrote else ' (unchanged)'))
    line = report_line(archive)
    if line:
        log(line)
    return arch


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('what', nargs='?', default='update', choices=('update', 'report'))
    ap.add_argument('--sv', nargs='*', help='Amisia SavedVariables files (default: as build_scan_archive.py)')
    ap.add_argument('--archive', default=ARCHIVE)
    ap.add_argument('--marker', default=MARKER)
    args = ap.parse_args(argv)
    if args.what == 'report':
        print(report_line(args.archive) or 'Keine Funde.')
        return 0
    update(args.archive, args.sv, args.marker)
    return 0


if __name__ == '__main__':
    sys.exit(main())
