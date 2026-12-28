"""Builds Amisia_Gear/Data/QuestData.lua (WoW Forever): every quest of the world for the addon's quest
tracker - zone, name, required level, faction, class and race limits, profession, the quest giver
and where it stands, pre-quests, quests it excludes, gear rewards. Runs without a WoW install (on
the N100).

    python tools/build_quests.py [--att DIR] [--refresh-att] [--json FILE] [--empty]

- --att DIR (default ~/addons/_cache/att): AllTheThings' hand-kept Forever data, the folder
  .contrib/.db/forever of https://github.com/ATTWoWAddon/AllTheThings (MIT licence; the copyright
  line and the licence text ship in Amisia/LICENSES/). --refresh-att downloads it through the
  GitHub API. The shared reader tools/att_data.py runs the files in its sandbox; this build reads
  its usual folders (the Forever ones and the Classic zzOLD ones the authors have not moved yet, a
  Forever record winning). The class and profession quests live in the zone files there; the
  folders character/ and zzOLD/10 - Professions held no other quest at f8d7232/bf0a1ad.
- --open-sources DIR (default ~/addons/_cache, "" for none; none with --json): EG Link's quest_prerequisites (CC BY
  4.0, tools/open_world.py, D-201) check the pre-quests: confirmed or doubtful in the log, never added or removed.
- --questie DIR (default ~/addons/_cache/questiedb, "" for none; none with --json): QuestieDB's Forever data
  (GPL-3.0, tools/questie_data.py, D-157): its required level fills a minLevel of 0 and beats AllTheThings' where
  both have one (D-198); the changes go to the log.
- --json FILE: the neutral form as JSON (hand-made data, tests).
- Without any input (--empty) the file is written empty: the addon then says the data is missing.

The output is compact: one string per quest, the givers once in an NPC table (name and places), only
gear among the rewards, English zone names only as the fallback for the client's own. The size goes
to the log. No data of other quest databases goes in but QuestieDB's required levels (D-198).
"""
import argparse
import json
import os
import re
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import att_data  # noqa: E402  (the AllTheThings reader)
import lua_data  # noqa: E402  (the lazy form of the data file)
import build_gear  # noqa: E402  (Lua strings)
import modules  # noqa: E402  (where each Data/* file stands, F-228)
import questie_data  # noqa: E402  (QuestieDB's quest levels, D-157, D-198)
import open_world  # noqa: E402  (EG Link's quest prerequisites, a check only, D-201)

OUT = modules.data_file('QuestData.lua')
ATT_CACHE = att_data.ATT_CACHE
MAX_POINTS = 4
GEAR_CLASSES = (2, 4)      # weapon, armour
NOT_GEAR = ('', 'INVTYPE_AMMO', 'INVTYPE_BAG', 'INVTYPE_QUIVER')

# NEUTRAL: {'source': text for the header, 'commit': text or None,
#           'zones': {uiMapID: English name},
#           'npcs': {NPC id: {'name', 'points' [(uiMapID, x, y) in hundredths of a percent]}},
#           'quests': {quest id: QUEST_DEFAULTS with values}}
QUEST_DEFAULTS = {'zone': 0, 'name': '', 'minLevel': 0, 'faction': '', 'classes': 0, 'races': 0, 'skill': 0,
                  'giver': 0, 'points': [], 'start': '', 'pre': [], 'sqreq': 0, 'alt': [], 'rewards': [],
                  'breadcrumb': False, 'repeatable': False, 'old': False}


def log(*a):
    print(*a, file=sys.stderr)


def empty():
    return {'source': 'none yet', 'commit': None, 'zones': {}, 'npcs': {}, 'quests': {}}


_SMALL = {'of', 'the', 'and', 'in'}


def zone_name(const):
    """"ELWYNN_FOREST" -> "Elwynn Forest", "THE_BARRENS" -> "The Barrens"."""
    words = const.lower().split('_')
    return ' '.join(w if i and w in _SMALL else w.capitalize() for i, w in enumerate(words))


def read_att(base, commit=None):
    """The neutral form from a download of AllTheThings' .contrib/.db/forever folder."""
    db = att_data.load(base, items=True)
    items = db['items']
    report = {'files': len(db['files']), 'errors': db['errors'],
              'npcs': {i: n for i, n in db['npcs'].items() if n.get('name')}}

    def gear(i):
        it = items.get(i)
        return it is not None and it['classID'] in GEAR_CLASSES and it['equipLoc'] not in NOT_GEAR

    npcs, quests, used_maps = {}, {}, set()
    for qid, q in db['quests'].items():
        giver = q['givers'][0] if q['givers'] else 0
        npc = db['npcs'].get(giver) if giver else None
        gpts = list((npc or {}).get('points') or [])[:MAX_POINTS]
        own = list(q['points'][:MAX_POINTS])
        # the quest's own points only where the giver's do not say the same
        points = own if (not giver or not set(own) <= set(gpts)) else []
        start = ''
        if own:
            start = 'I' if q['inside'] else 'O'
        elif gpts:
            start = 'I' if (npc or {}).get('inst') is not None else 'O'
        elif not q['givers'] and q['startItem']:
            start = 'X'
        eff = own or gpts
        zone = q['zone'] or (eff[0][0] if eff else 0)
        if giver:
            npcs[giver] = {'name': (npc or {}).get('name') or q['giver'] or f'NPC {giver}', 'points': gpts}
        for p in eff:
            used_maps.add(p[0])
        if zone:
            used_maps.add(zone)
        quests[qid] = dict(QUEST_DEFAULTS, zone=zone or 0, name=q['name'] or f'Quest {qid}', minLevel=q['minLevel'] or 0,
                           faction=q['faction'] or '', classes=q['classes'] or 0, races=q.get('races') or 0,
                           skill=q.get('skill') or 0, giver=giver, points=points, start=start, pre=list(q['pre']),
                           sqreq=q.get('sqreq') or 0,
                           alt=list(q['alt']), rewards=[i for i in q['rewards'] if gear(i)],
                           breadcrumb=bool(q.get('breadcrumb')), repeatable=bool(q.get('repeatable')), old=bool(q['old']))
    zones = {}
    for const, mid in sorted(db['maps'].items()):
        if isinstance(mid, (int, float)) and int(mid) in used_maps:
            zones.setdefault(int(mid), zone_name(const))
    for inst in db['instances'].values():
        for m in inst['maps']:
            if m in used_maps:
                zones[m] = inst['name']
    report['quests'] = len(quests)
    return {'source': att_data.ATT_SOURCE, 'commit': commit or db.get('commit'), 'zones': zones, 'npcs': npcs,
            'quests': quests}, report


def read_json(path):
    with open(path, encoding='utf-8') as fh:
        data = json.load(fh)
    out = empty()
    out.update({k: data[k] for k in ('source', 'commit') if k in data})
    out['zones'] = {int(k): v for k, v in data.get('zones', {}).items()}
    out['npcs'] = {int(k): {'name': v.get('name') or '', 'points': [tuple(p) for p in v.get('points') or []]}
                   for k, v in data.get('npcs', {}).items()}
    out['quests'] = {int(k): dict(QUEST_DEFAULTS, **{**v, 'points': [tuple(p) for p in v.get('points') or []]})
                     for k, v in data.get('quests', {}).items()}
    return out


def apply_questie(data, levels):
    """QuestieDB's required levels ({quest id: (quest level, required level)}, questie_data.quest_levels) over the
    data's (D-198): a minLevel of 0 is filled, a different one replaced (QuestieDB before AllTheThings). In place;
    returns (filled, changed), each a list of (quest id, old, new)."""
    filled, changed = [], []
    for qid, q in data['quests'].items():
        req = (levels or {}).get(qid, (0, 0))[1]
        old = int(q.get('minLevel') or 0)
        if not req or req == old:
            continue
        (changed if old else filled).append((qid, old, req))
        q['minLevel'] = req
    return filled, changed


# ---------------------------------------------------------------- output
def _text(s):
    """A name as one field: the separators of the record become commas, controls go."""
    return re.sub(r'[\x00-\x1f\x7f]', '', str(s or '')).replace(';', ',').strip()


def _ids(v):
    return ','.join(str(int(x)) for x in v)


def _points(v):
    return ' '.join(f'{int(m)}:{int(x)}:{int(y)}' for m, x, y in list(v)[:MAX_POINTS])


def record(q, known, qid=None):
    # a quest is no pre-quest of itself (the source lists a few that way)
    pre = sorted({p for p in q.get('pre') or [] if p in known and p != qid})
    need = int(q.get('sqreq') or 0)
    flags = ('B' if q.get('breadcrumb') else '') + ('R' if q.get('repeatable') else '') + ('C' if q.get('old') else '')
    if 0 < need < len(pre):
        flags += f'N{need}'
    alt = sorted({p for p in q.get('alt') or [] if p in known})
    return ';'.join([str(int(q.get('zone') or 0)), _text(q.get('name')), str(int(q.get('minLevel') or 0)),
                     q.get('faction') or '', str(int(q.get('classes') or 0)), str(int(q.get('races') or 0)),
                     str(int(q.get('skill') or 0)), str(int(q.get('giver') or 0)), _points(q.get('points') or []),
                     q.get('start') or '', _ids(pre), _ids(alt), _ids(q.get('rewards') or []), flags])


MAX_SPOTS = 4          # the places of one mob or object (cluster centres, the biggest first)
SPOT_GAP = 6.0         # spawns closer than this (percent of the map) are one place


def spots(spawns, zones):
    """Spawns [(area, x, y)] (0-100) as up to MAX_SPOTS places [(uiMap, x, y)] in hundredths of a percent: the spawns
    grouped where they lie within SPOT_GAP of a group's first one, the biggest groups first, each group by its spawn
    nearest its middle (a real place, not a point between two camps). Spawns inside an instance and areas without a
    map fall away."""
    groups = []
    for area, x, y in spawns:
        ui = zones.get(area)
        if not ui or not (0 <= x <= 100 and 0 <= y <= 100):
            continue
        for g in groups:
            if g['ui'] == ui and abs(g['pts'][0][0] - x) <= SPOT_GAP and abs(g['pts'][0][1] - y) <= SPOT_GAP:
                g['pts'].append((x, y))
                break
        else:
            groups.append({'ui': ui, 'pts': [(x, y)]})
    groups.sort(key=lambda g: -len(g['pts']))
    out = []
    for g in groups[:MAX_SPOTS]:
        mx = sum(p[0] for p in g['pts']) / len(g['pts'])
        my = sum(p[1] for p in g['pts']) / len(g['pts'])
        x, y = min(g['pts'], key=lambda p: (p[0] - mx) ** 2 + (p[1] - my) ** 2)
        out.append((g['ui'], round(x * 100), round(y * 100)))
    return out


def inside_map(spawns, zones):
    """The uiMap of an instance a thing only stands in (its spawns all -1, -1), else 0."""
    if not spawns or any(x >= 0 or y >= 0 for _a, x, y in spawns):
        return 0
    for area, _x, _y in spawns:
        if zones.get(area):
            return zones[area]
    return 0


def apply_goals(data, goals, zones, forever=None):
    """QuestieDB's finishers and objectives (questie_data.quest_goals) into the data (F-349, D-255), in place:
    data['goals'] {quest id: {'ender': 'n<id>' | 'o<id>' | '', 'goals': ['k<npc>', 'i<item>', 'o<object>',
    'e<uiMap:x:y>', 's<item>']}} for the quests of the data; data['mobs'] {npc id: {'name', 'points', 'inside'}} for
    every NPC named that is no quest giver of the data, data['objects'] the same for objects, data['items'] {item id:
    {'name', 'npcs', 'objects'}}. forever ({('npc'|'object', id): (uiMap, x, y, src)}, open_world.npc_places): where
    players saw an NPC in Forever, the place of an NPC QuestieDB does not place (D-201). Returns how many quests got
    goals."""
    forever = forever or {}
    data['goals'], data['mobs'], data['objects'], data['items'] = {}, {}, {}, {}
    if not goals:
        return 0
    givers = {int(q.get('giver') or 0) for q in data['quests'].values()} - {0}
    used_n, used_o = set(), set()
    for qid, g in sorted(goals.get('quests', {}).items()):
        if qid not in data['quests']:
            continue
        ender = ''
        if g.get('ender'):
            kind, oid = g['ender']
            ender = f'{kind}{oid}'
            (used_n if kind == 'n' else used_o).add(oid)
        out = []
        for kind, v in g.get('goals') or []:
            if kind == 'e':
                area, x, y = v
                ui = zones.get(area)
                if ui and 0 <= x <= 100 and 0 <= y <= 100:
                    out.append(f'e{ui}:{round(x * 100)}:{round(y * 100)}')
                continue
            out.append(f'{kind}{int(v)}')
            if kind == 'k':
                used_n.add(v)
            elif kind == 'o':
                used_o.add(v)
            elif kind in ('i', 's'):
                it = goals.get('items', {}).get(v)
                if it:
                    data['items'][v] = {'name': it.get('name') or '', 'npcs': list(it.get('npcs') or []),
                                        'objects': list(it.get('objects') or [])}
                    used_n.update(it.get('npcs') or [])
                    used_o.update(it.get('objects') or [])
        if ender or out:
            data['goals'][qid] = {'ender': ender, 'goals': out}
    for kind, used, table, dest in (('npc', used_n, 'npcs', 'mobs'), ('object', used_o, 'objects', 'objects')):
        for oid in sorted(used):
            if kind == 'npc' and oid in givers:
                continue
            rec = goals.get(table, {}).get(oid)
            if not rec:
                continue
            sp = rec.get('spawns') or []
            pts = spots(sp, zones)
            seen = forever.get((kind, oid))
            if not pts and seen:
                pts = [(seen[0], round(seen[1] * 100), round(seen[2] * 100))]
            data[dest][oid] = {'name': rec.get('name') or f'NPC {oid}', 'points': pts,
                               'inside': 0 if pts else inside_map(sp, zones)}
    return len(data['goals'])


def apply_seen(data, seen, places, names, att=None):
    """Who starts and takes back a quest as players saw it in Forever (open_world.quests_seen, D-264), only where the data
    knows no giver or no finisher: never over AllTheThings or QuestieDB. places {('npc', id): (uiMap, x, y, src)}
    (open_world.npc_places), names {id: name}, att AllTheThings' NPCs (name, points first). Of several NPCs the first with a place. In place; returns the counts
    (givers, enders)."""
    npcs, mobs = data['npcs'], data.setdefault('mobs', {})
    goals = data.setdefault('goals', {})
    att = att or {}
    givers = ends = 0

    def known(nid):
        r = npcs.get(nid) or mobs.get(nid) or att.get(nid)
        return bool(r and r.get('points')) or ('npc', nid) in places

    def record_of(nid):
        a, p = att.get(nid) or {}, places.get(('npc', nid))
        return {'name': a.get('name') or names.get(nid) or f'NPC {nid}',
                'points': list(a.get('points') or [])[:MAX_POINTS] or
                ([(p[0], round(p[1] * 100), round(p[2] * 100))] if p else [])}

    for qid, s in sorted((seen or {}).items()):
        q = data['quests'].get(qid)
        if not q:
            continue
        if not q.get('giver') and q.get('start') in ('', None) and s['starts']:
            nid = next((n for n in s['starts'] if known(n)), None)
            if nid:
                if nid not in npcs:
                    npcs[nid] = record_of(nid)
                q['giver'], q['start'] = nid, 'O'
                mobs.pop(nid, None)
                givers += 1
        g = goals.get(qid) or {'ender': '', 'goals': []}
        if not g.get('ender') and s['ends']:
            nid = next((n for n in s['ends'] if known(n)), s['ends'][0])
            if nid not in npcs and nid not in mobs:
                mobs[nid] = dict(record_of(nid), inside=0)
            g['ender'] = f'n{nid}'
            goals[qid] = g
            ends += 1
    # a mob that became a giver stands in N alone
    used = {int(q.get('giver') or 0) for q in data['quests'].values()}
    for nid in [n for n in mobs if n in used]:
        del mobs[nid]
    return givers, ends


def goal_record(g):
    """A quest's goals as "ender;goal,goal,..."."""
    return f'{g.get("ender") or ""};{",".join(g.get("goals") or [])}'


def render(data, built):
    lua_str = build_gear.lua_str
    Q = data['quests']
    known = set(Q)
    givers = sorted({int(q.get('giver') or 0) for q in Q.values()} - {0})
    commit = (data.get('commit') or '')[:10]
    lines = [
        '-- GENERATED by tools/build_quests.py. Do not edit; rebuild instead.',
        f'-- Source: {data["source"]}' + (f' at {commit}' if commit else '')
        + (f'; required levels, finishers and goals from {questie_data.QUESTIE_SOURCE}' if data.get('questie') else '') + '.',
    ] + ([data['seen_credit'], '-- Givers and finishers no other source names from it (GPL-3.0, credit above; NPC places also from '
          + open_world.EGLINK_CREDIT + ').'] if data.get('seen_credit') else []) + [
        'local _, ns = ...',
        '',
        '-- Z: [uiMapID] = English zone name (the fallback; the client\'s own name wins).',
        '-- N: [NPC id] = "name;points", points "uiMapID:x:y" apart by spaces, x and y in hundredths of a percent.',
        '-- Q: [quest id] = "zone;name;minLevel;faction;classes;races;skill;giver;points;start;pre;alt;rewards;flags":',
        '-- zone uiMapID (0 unknown); faction A, H or empty (both); classes and races as masks (bit id - 1, 0 all; races 9 and 10 the Skyborne);',
        '-- skill the skill line it needs (0 none); giver an NPC id of N (0 none); points the quest\'s own start where',
        '-- the giver\'s differ; start O outside, I inside a dungeon, X by an item, empty unknown; pre the quests to',
        '-- finish first (all of them, or as many as the flag N<n> says); alt the quests that exclude this one; rewards',
        '-- gear item ids; flags B breadcrumb, R repeatable, C Classic data the source has not moved to its Forever',
        '-- files yet, N<n> only n of pre needed (any one of them for N1).',
        '-- S: [quest id] = "ender;goals" (F-349): ender n<NPC id> or o<object id> who takes it back (empty unknown);',
        '-- goals apart by commas: k<NPC> kill or talk to, i<item> bring, o<object> use, e<uiMapID:x:y> explore,',
        '-- s<item> carry along. M: [NPC id] = "name;points;inside" of the NPCs S names that are no giver (inside the',
        '-- uiMapID of the instance it only stands in, 0 none); O: [object id] = "name;points;inside"; I: [item id] =',
        '-- "name;npcs;objects" who drops it and what holds it.',
        'ns.QUEST_DATA = {',
        f'    built = {lua_str(built)}, source = {lua_str(commit or data["source"][:20])}, count = {len(Q)},',
        '    Z = {',
    ]
    for z in sorted(data.get('zones') or {}):
        lines.append(f'        [{int(z)}] = {lua_str(_text(data["zones"][z]))},')
    lines += ['    },', '    N = {']
    for g in givers:
        n = (data.get('npcs') or {}).get(g) or {}
        lines.append(f'        [{g}] = {lua_str(_text(n.get("name") or f"NPC {g}") + ";" + _points(n.get("points") or []))},')
    lines += ['    },', '    Q = {']
    for qid in sorted(Q):
        lines.append(f'        [{int(qid)}] = {lua_str(record(Q[qid], known, qid))},')
    lines += ['    },']
    # the quest path (F-349): goals, the NPCs and objects they name, the items' droppers
    if data.get('goals'):
        lines.append('    S = {')
        for qid in sorted(data['goals']):
            lines.append(f'        [{int(qid)}] = {lua_str(goal_record(data["goals"][qid]))},')
        lines.append('    },')
        for key, table in (('M', 'mobs'), ('O', 'objects')):
            lines.append(f'    {key} = {{')
            for oid in sorted(data.get(table) or {}):
                r = data[table][oid]
                lines.append(f'        [{int(oid)}] = {lua_str(_text(r["name"]) + ";" + _points(r["points"]) + ";" + str(int(r.get("inside") or 0)))},')
            lines.append('    },')
        lines.append('    I = {')
        for iid in sorted(data.get('items') or {}):
            r = data['items'][iid]
            lines.append(f'        [{int(iid)}] = {lua_str(_text(r["name"]) + ";" + _ids(r["npcs"]) + ";" + _ids(r["objects"]))},')
        lines.append('    },')
    lines += ['}', '']
    text = '\n'.join(lines)
    if re.search(r'[\x00-\x08\x0b-\x1f\x7f]', text):
        raise SystemExit('control characters in the output')
    # the addon builds the table on first use (Core/LazyData.lua)
    return lua_data.lazy(text, 'QUEST_DATA', len(Q))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--att', default=None, help=f'AllTheThings download (default {ATT_CACHE})')
    ap.add_argument('--refresh-att', action='store_true', help='download the AllTheThings Forever folder first')
    ap.add_argument('--json', default=None, help='the neutral form as JSON')
    ap.add_argument('--empty', action='store_true', help='write the file without data')
    ap.add_argument('--questie', default=None, help=f'QuestieDB download for the required levels (default '
                                                    f'{questie_data.QUESTIE_CACHE}, none with --json; "" none; D-198)')
    ap.add_argument('--open-sources', default=None,
                    help=f'the open community sources\' cache to check the pre-quests against EG Link (default '
                         f'{open_world.CACHE}, none with --json; "" none; a log only, D-201)')
    ap.add_argument('--wago', default=None, help='client tables for the places of the goals (default: the newest copy of '
                                                 'each table, tools/client_tables.py; none with --json; "" none)')
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    if args.wago is None:
        if args.json:
            args.wago = ''
        else:
            import client_tables
            args.wago = client_tables.default_dir()
    if args.questie is None:
        args.questie = '' if args.json else questie_data.QUESTIE_CACHE
    if args.open_sources is None:
        args.open_sources = '' if args.json else open_world.CACHE
    report = {}
    if args.json:
        data = read_json(args.json)
    elif args.empty:
        data = empty()
    else:
        base = args.att or ATT_CACHE
        commit = att_data.refresh(base) if args.refresh_att else att_data.commit_of(base)
        if not os.path.isdir(os.path.join(base, 'zones')):
            raise SystemExit(f'no AllTheThings download in {base}: run with --refresh-att (or --empty)')
        data, report = read_att(base, commit)
    if args.questie and not args.empty:
        levels = questie_data.quest_levels(args.questie)
        if levels is not None:
            filled, changed = apply_questie(data, levels)
            data['questie'] = True
            known = sum(1 for qid in data['quests'] if qid in levels)
            log(f'QuestieDB {(questie_data.commit_of(args.questie) or "?")[:10]}: {known} of {len(data["quests"])} quests '
                f'known; required level filled for {len(filled)}, changed for {len(changed)} (D-198)'
                + (': ' + ', '.join(f'{q} {a}->{b}' for q, a, b in changed[:12]) + (' ...' if len(changed) > 12 else '')
                   if changed else ''))
        # a quest giver no other source names keeps QuestieDB's name, not "NPC 123" (F-269)
        names = (questie_data.load(args.questie) or {}).get('npc_names') or {}
        for nid, n in (data.get('npcs') or {}).items():
            if (not n.get('name') or re.match(r'^NPC \d+$', n['name'])) and names.get(nid):
                n['name'] = names[nid]
        # who takes a quest back and what it asks, with the places (F-349, D-255)
        goals = questie_data.quest_goals(args.questie, data['quests'])
        if goals is not None:
            zones = questie_data.area_zones(args.wago) if args.wago else {}
            forever = open_world.npc_places(args.open_sources) if args.open_sources else {}
            n = apply_goals(data, goals, zones, forever)
            log(f'QuestieDB goals: {n} quests with finisher or goals, {len(data["mobs"])} NPCs, '
                f'{len(data["objects"])} objects, {len(data["items"])} items; '
                f'{sum(1 for m in data["mobs"].values() if not m["points"] and not m["inside"])} NPCs without a place')
    if args.open_sources and not args.empty and not args.json:
        # who starts and takes back a quest, seen by players in Forever, where no source above knows it (D-264)
        seen = open_world.quests_seen(args.open_sources)
        if seen:
            names = dict((questie_data.load(args.questie) or {}).get('npc_names') or {}) if args.questie else {}
            names = {**open_world.npc_names(args.open_sources), **names}
            before = sum(1 for q in data['quests'] if not (data.get('goals') or {}).get(q, {}).get('ender'))
            givers, ends = apply_seen(data, seen, open_world.npc_places(args.open_sources), names, report.get('npcs'))
            data['seen_credit'] = open_world.foreverdb_credit(args.open_sources)
            log(f'ForeverDB: {len(seen)} quests players saw; {givers} givers and {ends} of {before} missing finishers filled')
    if args.open_sources and not args.empty:
        # EG Link confirms or doubts the pre-quests; it never adds one (D-201)
        pre_of = {qid: q.get('pre') for qid, q in data['quests'].items()
                  if q.get('pre') and not 0 < (q.get('sqreq') or 0) < len(q.get('pre'))}
        for line in open_world.prerequisite_lines(open_world.check_prerequisites(pre_of, args.open_sources),
                                                  args.open_sources):
            log(line)
    text = render(data, time.strftime('%Y-%m-%d'))
    old = None
    if os.path.exists(args.out):
        with open(args.out, encoding='utf-8') as fh:
            old = fh.read()
    if old is not None and re.sub(r'built = "[^"]*"', '', old) == re.sub(r'built = "[^"]*"', '', text):
        log(f'{os.path.relpath(args.out, ROOT)} is current')
    else:
        with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
        log(f'wrote {os.path.relpath(args.out, ROOT)}')
    Q = data['quests']
    size = len(text.encode('utf-8'))
    q_bytes = sum(len(record(q, set(Q), qid).encode('utf-8')) for qid, q in Q.items())
    log(f'  {len(Q)} quests ({sum(1 for q in Q.values() if q.get("old"))} from the Classic folders), '
        f'{len({q.get("giver") for q in Q.values()} - {0})} givers, {len(data.get("zones") or {})} zones')
    log(f'  size {size / 1024:.0f} KB (quest strings {q_bytes / 1024:.0f} KB)')
    log(f'  without a start place: {sum(1 for q in Q.values() if not q.get("start"))}, by an item: '
        f'{sum(1 for q in Q.values() if q.get("start") == "X")}, with gear rewards: '
        f'{sum(1 for q in Q.values() if q.get("rewards"))}, with pre-quests: {sum(1 for q in Q.values() if q.get("pre"))}')
    if report.get('errors'):
        log(f'  files that failed: {sorted(report["errors"])}')


if __name__ == '__main__':
    main()
