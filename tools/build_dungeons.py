"""Builds Amisia_Gear/Data/DungeonData.lua from tools/forever_dungeons.json: the dungeons and raids of
WoW Forever for the addon's dungeon planner (Dungeons.lua).

The JSON file is kept by hand and holds facts only (names, level ranges, sizes, bosses known so
far, opening dates, instance ids), each entry with its source ("src", and "<field>_src" for a field
that comes from elsewhere, as boss lists read from the repo's item data); see its "sources" block.
tools/forever_dungeon_keys.json (kept by hand as well) adds the key and attunement items of a dungeon
(keys: item id, required or optional, what it opens, who needs it, the steps that lead to it; F-266, D-199).
Nothing is fetched. Run it after changing either JSON file:

    python tools/build_dungeons.py [--wago [DIR ...]]

--wago reads the client tables (<Table>.csv or <Table>.<build>.csv; default the newest copy of each
table of the export, wago.tools' CSV exports and the copies ATT ships, tools/client_tables.py) and rewrites
tools/forever_dungeons_client.json: per dungeon of the facts the level the client tunes it to
(LFGDungeons -> ContentTuning; one level, the minimum of the range where the public facts give one),
its instance id (AreaTable) and its bosses in the game's order (DungeonEncounter: the rows of the
instance, by OrderIndex; F-139) with their encounter ids (enc, one per name of order, what ENCOUNTER_END
and BOSS_KILL report) and the UI maps of its floors (UiMapAssignment: every uiMap of the instance's map
id; maps). With --wago it also reads AllTheThings' encounters and NPCs (its cache, tools/att_data.py;
--no-att leaves them out; F-170, D-100): ATT's AreaTable copy after the user's tables, ATT's encounters
as the order of an instance the client has no DungeonEncounter rows of (order_src "att"), and each
boss's NPC id (npcs, one per name of order; npcs_of). A raid the client has no DungeonEncounter rows of
yet takes its bosses from its achievement (Achievement, CriteriaTree, Criteria: "Defeat the following encounters
in <raid>.", one criterion per boss with its NPC or encounter id; order_src "achievement", F-249,
achievement_bosses); its NPCs fill the bosses no other source names. Without --wago that file is read as it is. The
hand facts win: the client's values only fill what the JSON leaves open (lvl always; inst where the
facts have none; order and enc where the facts give none; npcs and maps always: the planner sorts the
bosses it knows by order).

With --wago it also joins the rares Amisia learned in the game (AmisiaDB.rares of the SavedVariables,
F-235) into tools/rare_obs.json (kept for good: the addon keeps 12 per dungeon) and adds them to the
dungeon's rares after AllTheThings' (learned_rares, add_learned_rares): never a boss of the order, never a
rare twice; the English name where the NPC scan knows it, else the name the client saw. Likewise the
currencies a character gained inside a dungeon (AmisiaDB.coins, F-265) into tools/coin_obs.json and the
dungeon's coins (learned_coins, add_learned_coins).

With --wago it also reads QuestieDB's Forever data (GPL-3.0, only through tools/questie_data.py places(), its cache;
never the network, D-157) for the keys' steps (F-266, D-199): per quest of a step its name, faction, pre-quests and
first giver, per NPC and object of a step (and per giver) its name and first spawns as uiMap points (area_zones), a
spawn inside an instance as that dungeon (inside). It checks the steps (every quest and NPC or object in QuestieDB, each
quest's faction fits its list, the chain in pre-quest order; a break stops the build) and keeps the places in
tools/forever_dungeons_client.json (access). Without the cache the steps go out without givers and places (a note).
Where players saw such an NPC or object in Forever (the open community sources' cache, tools/open_world.py
npc_places: EG Link's positions, else ForeverDB's NPCs seen in Forever; D-201), that place stands over QuestieDB's
(src "e" or "f" in access; --no-open-sources leaves them out); a place measured by hand in the step still wins.
From the same cache the bosses' levels (lv, one per name of order, boss_levels: QuestieDB's NPC maxLevel, -1 for a
boss of rank 3, the game's skull "??", 0 unknown; F-351) for the marks of the instance map.

The generated table is ns.DUNGEON_FACTS. Once tools/build_bis.py writes ns.BIS.DG (task 2 of the
2.3 design: the same facts plus the level ranges of the client's LFGDungeons table and the bosses'
NPC ids), the planner takes that instead and this file can go.
"""
import argparse
import csv
import json
import re
import os
import sys

import att_data
import modules  # noqa: E402  (where each Data/* file stands, F-228)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FACTS = os.path.join(HERE, 'forever_dungeons.json')
CLIENT = os.path.join(HERE, 'forever_dungeons_client.json')
RARE_OBS = os.path.join(HERE, 'rare_obs.json')
COIN_OBS = os.path.join(HERE, 'coin_obs.json')
KEYS = os.path.join(HERE, 'forever_dungeon_keys.json')
OUT = modules.data_file('DungeonData.lua')
WAGO_DIRS = (os.path.expanduser('~/addons/_wago'), os.path.join(att_data.ATT_CACHE, '.config', '.wago'))
# where a client table in another language lies (build.py tables --locale deDE writes the first)
DE_DIRS = (os.path.expanduser('~/addons/_cache/wago'), os.path.expanduser('~/addons/_wago'))

# LFGDungeons names that differ from the facts' names and aliases (the client's own spellings).
LFG_NAMES = {'Stormwind Stockades': 'The Stockade', "Zul'Farak": "Zul'Farrak", 'Onyxia': "Onyxia's Lair"}
# The achievement of a raid's bosses (F-249): its description names the raid, its criteria the bosses.
ACH_BOSSES = re.compile(r'^Defeat the following encounters in (.+?)\.?$')
# Criteria types: 0 kill a creature (asset: its NPC id), 165 defeat a dungeon encounter (asset: its encounter id)
CRIT_KILL, CRIT_ENCOUNTER = 0, 165
# LFGDungeons types that are no dungeon: 4 an outdoor zone, 5 a battleground.
LFG_SKIP_TYPES = ('4', '5')

# Field order in the Lua table; anything else in the JSON (src and the <field>_src labels) is not
# written. part: the client's name of an instance that hosts several dungeons (Blackrock Spire).
# lvl: the level the client tunes the dungeon to (forever_dungeons_client.json).
# order: the bosses' English names in the game's order (DungeonEncounter, forever_dungeons_client.json);
# enc: their encounter ids, one per name of order; npcs: their NPC ids, one per name of order (0 unknown;
# a dungeon of one wing of an instance keeps only the bosses of its wing, att_wing, D-106). faces: per name of
# order the NPC whose portrait stands for the boss, 0 for its own (stand_ins, D-222). lv: per name of order the boss's
# level (QuestieDB's NPC maxLevel; -1 a boss of rank 3, the skull "??"; 0 unknown; boss_levels, F-351). maps: the uiMap ids of the
# instance's floors.
# keys: the key and attunement items (forever_dungeon_keys.json), each with the fields of KEY_FIELDS.
# wing: the English name of the wing a dungeon is (the Scarlet Monastery's four, F-174), part_area: the client's
# area id of the part's name (the addon shows "<part>: <wing>" in the client's language).
# rares: the dungeon's rare mobs, [NPC id, English name] each (AllTheThings, rares_of; F-180, D-112).
# final: the encounter id of the boss that ends a run (the hand facts name the boss) where it is not the last of the
# order, as a summoned or rare boss stands after it (Isalien, Tsu'zee), or where the other bosses may be left alive (F-328).
# bonus: the encounter ids of the bonus bosses, the bosses a clear does not need (F-343, D-250: a raid's extra boss, a dungeon's summoned one): from the
# client's DungeonEncounter Flags bit BONUS_FLAG, or named by the hand facts; never the run's end (Runs.Final skips them).
# coins: the currencies the addon saw the character gain inside, [currency id, the client's name] each (F-265).
# also: the other creatures of a boss's fight, [NPC id, the boss's NPC id] each: their loot is the boss's (D-263); from
# AllTheThings' encounters, and by name from the hand facts' boss_with (a pair AllTheThings lists as two NPCs).
FIELDS = ('key', 'name', 'kind', 'min', 'max', 'lvl', 'size', 'inst', 'area', 'from', 'bosses', 'order', 'enc',
          'final', 'bonus', 'npcs', 'also', 'faces', 'lv', 'maps', 'aliases', 'part', 'wing', 'part_area', 'keys', 'rares', 'coins')
KEY_FIELDS = ('item', 'need', 'why', 'opens', 'one', 'steps', 'stepsA', 'stepsH')
KEY_NEED = ('required', 'optional')
KEY_WHY = ('door', 'part', 'summon', 'attune', 'boss')
# the fields of a key item and of a step in forever_dungeon_keys.json (F-266, D-199)
KEY_JSON_FIELDS = {'item', 'name', 'need', 'why', 'opens', 'one', 'steps', 'stepsA', 'stepsH', 'src', 'note'}
STEP_FIELDS = {'kind', 'quest', 'title', 'desc', 'npc', 'object', 'item', 'inside', 'map', 'x', 'y', 'src'}
STEP_KINDS = ('quest', 'action')
TEXT_KEY = re.compile(r'^[a-z]+\.[A-Za-z0-9]+$')
# DungeonEncounter.Flags bit of a bonus boss (F-343, D-250). Its meaning is not documented; in build 1.60.1.71542 only
# Umbrinoth (Barrow Deeps, 3488) carries it, the one boss the raid's achievement "Conqueror of the Deeps" leaves out.
BONUS_FLAG = 0x40
MAX_POINTS = 4   # the first spawns of a giver or place written as points


def lua_str(s):
    return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'


def lua_val(v):
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, list):
        return '{ ' + ', '.join(lua_val(x) for x in v) + ' }'
    if isinstance(v, dict):
        # a key item in KEY_FIELDS' order, a step in STEP_OUT's (written by key_lua), empty lists left out
        order = KEY_FIELDS if 'item' in v and 'need' in v else STEP_OUT
        return '{ ' + ', '.join(lua_key(k) + ' = ' + lua_val(v[k]) for k in order
                                if v.get(k) is not None and v.get(k) != []) + ' }'
    return lua_str(v)


# a step in the Lua file: k "q" (quest) or "a" (action), q quest id, alt the quests of "one of" ({ q, t, g, p }
# each), t title (the quest's English name, an action's text key), g who or what gives the place (English), p its
# points ("uiMap:x:y ..." in hundredths of a percent, Map.ParsePoints), inside the dungeon it lies in, i the item it
# brings, d the text key of its line (Amisia_Dungeons/Gear/AccessText.lua)
STEP_OUT = ('k', 'q', 'alt', 't', 'g', 'p', 'inside', 'i', 'd')


def lua_key(k):
    # "from" is no Lua keyword, but a bracketed key reads the same in every Lua
    return k if k.isidentifier() else '[' + lua_str(k) + ']'


def _int(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return None


def _keys(e):
    return {att_data.name_key(n) for n in [e['name']] + list(e.get('aliases') or []) if n}


def tuning_levels(rows):
    """{ContentTuning id: (min level, max level)} of ContentTuning rows: the squished levels
    (MinLevelSquish/MaxLevelSquish, Forever 1.60 and the other modern clients) or MinLevel/MaxLevel
    (tables of older builds). Forever gives every dungeon one level (min = max). Rows without a level
    are left out; the first row of an id wins. tools/build_bis.py reads the table through this too."""
    out = {}
    for row in rows:
        cid = _int(row.get('ID'))
        lo = _int(row.get('MinLevelSquish') or row.get('MinLevel'))
        hi = _int(row.get('MaxLevelSquish') or row.get('MaxLevel'))
        if cid is not None and cid not in out and lo:
            out[cid] = (lo, max(lo, hi or lo))
    return out


def client_facts(facts, dirs=WAGO_DIRS, att=None, scans=None, enc_names=None):
    """{'tables': {table: file name}, 'dungeons': {fact key: {'lvl', 'inst', 'lfg', 'order', 'enc', 'npcs',
    'order_src', 'maps'}}, 'unmatched': [names]} from the client tables in dirs (the first folder holding a
    table wins, its newest build) and, with att (att_data.load()), AllTheThings' encounters and NPCs.

    lvl: LFGDungeons' ContentTuningID -> ContentTuning's MinLevelSquish (or MinLevel in tables of
    other builds); a dungeon split into wings ("Dire Maul - East") counts for the facts' dungeon.
    inst: the AreaTable row of the dungeon's name (an area at the top whose map is no continent).
    With att the AreaTable copy AllTheThings ships counts after dirs: the user's export lacks the rows of
    the dungeons the base data of the build does not have yet (the Drowned City and the other new ones).
    order: the DungeonEncounter rows of its instance (the facts' inst, else the client's) of the normal
    difficulty (0 and 1) by OrderIndex, each name once (only the first folder holding the table counts);
    an instance without rows there takes ATT's encounters of the instance in its file's order
    (order_src 'att': ATT's e() id is the client's encounter id in Forever's new dungeons).
    npcs: the boss NPC of each name of the order (the facts' own order where they have one; see npcs_of());
    where no source names one, the NPC scan by id (scans, enc_names; boss_npcs_from_scan(), D-104).
    rares: the dungeon's rare mobs from AllTheThings (rares_of(), F-180)."""
    tables = {}
    for t in ('LFGDungeons', 'ContentTuning', 'AreaTable', 'DungeonEncounter', 'UiMapAssignment'):
        for d in dirs:
            path = att_data.wago_csv(d, t)
            if path:
                tables[t] = os.path.basename(path)
                break
    tuning = {cid: lo for cid, (lo, _) in tuning_levels(att_data.wago_rows('ContentTuning', *dirs)).items()}
    by_key, by_part = {}, {}
    for e in facts['dungeons']:
        for k in _keys(e):
            by_key.setdefault(k, e['key'])
        if e.get('part'):
            by_part.setdefault(att_data.name_key(e['part']), []).append(e['key'])
    out, unmatched, seen = {}, [], set()
    for row in att_data.wago_rows('LFGDungeons', *dirs):
        lid = _int(row.get('ID'))
        if lid is None or lid in seen or row.get('TypeID') in LFG_SKIP_TYPES:
            continue
        seen.add(lid)
        raw = (row.get('Name_lang') or '').strip()
        name = LFG_NAMES.get(raw, raw)
        key = by_key.get(att_data.name_key(name)) or by_key.get(att_data.name_key(name.split(' - ')[0]))
        # the row of an instance whose wings are dungeons of their own (the Scarlet Monastery, F-174): the
        # client has one row for the whole instance; it counts for every wing
        keys = [key] if key is not None else by_part.get(att_data.name_key(name), [])
        if not keys:
            unmatched.append(raw)
            continue
        lvl = tuning.get(_int(row.get('ContentTuningID')))
        for key in keys if lvl else ():
            rec = out.setdefault(key, {})
            rec.setdefault('lvl', lvl)
            rec.setdefault('lfg', [])
            rec['lfg'].append(raw)
    area_dirs = tuple(dirs) + (tuple(d for d in WAGO_DIRS[1:] if d not in dirs) if att else ())
    _, by_name = att_data.read_area_instances(*area_dirs)
    for e in facts['dungeons']:
        names = [e['name']] + list(e.get('aliases') or []) + ([e['part']] if e.get('part') else [])
        inst = next((by_name[att_data.name_key(n)] for n in names if att_data.name_key(n) in by_name), None)
        if inst:
            out.setdefault(e['key'], {})['inst'] = inst
    if tables.get('DungeonEncounter'):
        folder = next(d for d in dirs if att_data.wago_csv(d, 'DungeonEncounter'))
        # per map and difficulty; the normal dungeon is difficulty 0 and 1 together (the client splits a
        # dungeon's bosses over both), other difficulties (198, 201: other versions of the dungeon) only
        # where a map has no normal one: then the difficulty with the most bosses
        groups = {}
        for row in att_data.wago_rows('DungeonEncounter', folder):
            mid, name = _int(row.get('MapID')), (row.get('Name_lang') or '').strip()
            if mid is not None and name:
                diff = _int(row.get('DifficultyID')) or 0
                diff = 0 if diff in (0, 1) else diff
                groups.setdefault(mid, {}).setdefault(diff, []).append(
                    (_int(row.get('OrderIndex')) or 0, _int(row.get('ID')) or 0, name, _int(row.get('Flags')) or 0))
        by_map = {mid: g[0] if 0 in g else max(g.values(), key=len) for mid, g in groups.items()}
        for e in facts['dungeons']:
            inst = e.get('inst') or (out.get(e['key']) or {}).get('inst')
            names, enc, bonus = [], [], []
            for _, eid, name, flags in sorted(by_map.get(inst, [])):
                if name not in names:
                    names.append(name)
                    enc.append(eid)
                    if flags & BONUS_FLAG:
                        bonus.append(name)
            if names:
                out.setdefault(e['key'], {})['order'] = names
                out[e['key']]['enc'] = enc
                if bonus:
                    out[e['key']]['bonus'] = bonus
    # a raid the client has no DungeonEncounter rows of yet: the bosses of its achievement (F-249); the
    # encounter ids only where every boss has one (the run list counts a kill by its encounter id)
    ach_tables, ach = achievement_bosses(dirs)
    tables.update(ach_tables)
    ach_of = {}
    for e in facts['dungeons']:
        a = next((ach[att_data.name_key(n)] for n in [e['name']] + list(e.get('aliases') or [])
                  if att_data.name_key(n) in ach), None)
        if not a:
            continue
        ach_of[e['key']] = a
        rec = out.get(e['key']) or {}
        if a.get('inst') and not e.get('inst') and not rec.get('inst'):
            out.setdefault(e['key'], rec)['inst'] = a['inst']
        if not e.get('order') and not rec.get('order'):
            rec = out.setdefault(e['key'], rec)
            rec['order'], rec['order_src'] = list(a['order']), 'achievement'
            if all(a['enc']):
                rec['enc'] = list(a['enc'])
    if att:
        index = att_data.boss_index(att)
        for e in facts['dungeons']:
            rec = out.get(e['key']) or {}
            inst = e.get('inst') or rec.get('inst')
            iid = att_instance(att, e, inst)
            if iid is None:
                continue
            if not rec.get('order') and not e.get('order'):
                encs = [(eid, x['name']) for eid, x in att.get('encounters', {}).items()
                        if x.get('inst') == iid and x.get('name') and not x.get('old')]
                if encs:
                    rec = out.setdefault(e['key'], rec)
                    rec['order'], rec['enc'], rec['order_src'] = [n for _, n in encs], [i for i, _ in encs], 'att'
            order = e.get('order') or rec.get('order')
            if order:
                npcs = npcs_of(e, order, e.get('enc') or rec.get('enc'), index, iid)
                out.setdefault(e['key'], rec)['npcs'] = npcs
                if e.get('att_wing') and not e.get('order') and False in npcs:
                    # a dungeon of one wing keeps only the bosses of its wing (D-106): the order, the
                    # encounters and the NPCs of the other wings go
                    keep = [i for i, n in enumerate(npcs) if n is not False]
                    rec['order'] = [rec['order'][i] for i in keep]
                    rec['enc'] = [rec['enc'][i] for i in keep]
                    rec['npcs'] = [npcs[i] for i in keep]
            # the dungeon's rare mobs (F-180, D-112)
            rares = rares_of(att, iid, e, e.get('order') or rec.get('order') or [], rec.get('npcs') or [])
            if rares:
                out.setdefault(e['key'], rec)['rares'] = rares
    # the achievement's NPC of every boss of the order no other source names (F-249)
    for e in facts['dungeons']:
        a = ach_of.get(e['key'])
        rec = out.get(e['key']) or {}
        order = e.get('order') or rec.get('order')
        if not a or not order:
            continue
        by_name = dict(zip(a['order'], a['npcs']))
        # a boss the client names otherwise than the achievement (Barrow Deeps, build 1.60.1.71427: encounter
        # 3485 "Torment of the Sayaad", the achievement's "Ravus and Darlissa") by its encounter id
        by_enc = {x: n for x, n in zip(a['enc'], a['npcs']) if x and n}
        enc = list(e.get('enc') or rec.get('enc') or [])
        enc += [0] * (len(order) - len(enc))
        npcs = list(rec.get('npcs') or [0] * len(order))
        if len(npcs) == len(order):
            npcs = [n if n is False or n else by_name.get(name) or by_enc.get(x, 0)
                    for name, n, x in zip(order, npcs, enc)]
            if any(npcs):
                out.setdefault(e['key'], rec)['npcs'] = npcs
    if scans:
        for key, name, npc in boss_npcs_from_scan(out, scans, enc_names or {}):
            print(f'NPC scan: {key} {name} -> {npc}')
    # the other creatures of a boss's fight (D-263)
    if att:
        for e in facts['dungeons']:
            rec = out.get(e['key']) or {}
            iid = att_instance(att, e, e.get('inst') or rec.get('inst'))
            also = fight_npcs(e, rec, index, iid) if iid is not None else []
            if also:
                rec['also'] = also
    # the portrait of a boss whose NPC the client does not know: another creature of its encounter (D-222)
    if att and scans:
        for e in facts['dungeons']:
            rec = out.get(e['key']) or {}
            iid = att_instance(att, e, e.get('inst') or rec.get('inst'))
            faces = stand_ins(rec.get('npcs') or [], (index.get(iid) or {}).get('encs') or [], scans, att) \
                if iid is not None else []
            if any(faces):
                rec['faces'] = faces
                print(f"portrait stand-ins: {e['key']} " + ', '.join(
                    f'{n} -> {f}' for n, f in zip(rec['npcs'], faces) if f))
    if tables.get('UiMapAssignment'):
        out_maps = uimap_floors(next(d for d in dirs if att_data.wago_csv(d, 'UiMapAssignment')))
        for e in facts['dungeons']:
            inst = e.get('inst') or (out.get(e['key']) or {}).get('inst')
            if out_maps.get(inst):
                out.setdefault(e['key'], {})['maps'] = out_maps[inst]
    return {'tables': tables, 'dungeons': {k: out[k] for k in sorted(out)}, 'unmatched': sorted(set(unmatched))}


# ---------------------------------------------------------------- a raid's bosses from its achievement (F-249)
def achievement_bosses(dirs):
    """({table: file name}, {name_key(raid): {'order', 'enc', 'npcs', 'inst'}}) from the client tables
    Achievement, CriteriaTree and Criteria (the first folder of dirs holding each; nothing without all three).

    A raid's achievement says "Defeat the following encounters in <raid>." (Forever: Conqueror of the Wilds,
    Hyjal Summit; Conqueror of the Deeps, the Barrow Deeps); the children of its criteria tree are the bosses
    by OrderIndex, each named by the node, its criterion a kill of a creature (type 0: the NPC id) or of an
    encounter (type 165: the encounter id). Several achievements of one raid (the client has two each) join
    by boss name, the lowest achievement id first: order, enc and npcs line up, 0 where none names one.
    inst: the Instance_ID of the achievements of an instance (the statistics "<boss> kills (<raid>)") whose
    criteria name one of the raid's bosses, when they agree on one."""
    tables, rows = {}, {}
    for t in ('Achievement', 'CriteriaTree', 'Criteria'):
        folder = next((d for d in dirs if att_data.wago_csv(d, t)), None)
        if folder is None:
            return {}, {}
        tables[t] = os.path.basename(att_data.wago_csv(folder, t))
        rows[t] = list(att_data.wago_rows(t, folder))
    crit = {_int(r.get('ID')): r for r in rows['Criteria']}
    kids = {}
    for r in rows['CriteriaTree']:
        kids.setdefault(_int(r.get('Parent')), []).append(r)

    def children(tid):
        return sorted(kids.get(tid, []), key=lambda r: (_int(r.get('OrderIndex')) or 0, _int(r.get('ID')) or 0))

    def asset(node):
        c = crit.get(_int(node.get('CriteriaID'))) or {}
        return _int(c.get('Type')), _int(c.get('Asset')) or 0

    def leaves(tid, depth=0):
        found = set()
        for node in children(tid):
            kind, a = asset(node)
            if a:
                found.add((kind, a))
            if depth < 8:
                found |= leaves(_int(node.get('ID')), depth + 1)
        return found

    out = {}
    for a in sorted(rows['Achievement'], key=lambda r: _int(r.get('ID')) or 0):
        m = ACH_BOSSES.match((a.get('Description_lang') or '').strip())
        if not m:
            continue
        rec = out.setdefault(att_data.name_key(m.group(1)), {'order': [], 'enc': [], 'npcs': []})
        for node in children(_int(a.get('Criteria_tree'))):
            name = (node.get('Description_lang') or '').strip()
            if not name:
                continue
            if name not in rec['order']:
                rec['order'].append(name)
                rec['enc'].append(0)
                rec['npcs'].append(0)
            i = rec['order'].index(name)
            kind, val = asset(node)
            if kind == CRIT_KILL and not rec['npcs'][i]:
                rec['npcs'][i] = val
            elif kind == CRIT_ENCOUNTER and not rec['enc'][i]:
                rec['enc'][i] = val
    insts = {}
    for a in rows['Achievement']:
        inst = _int(a.get('Instance_ID'))
        if not inst or inst <= 0:
            continue
        found = leaves(_int(a.get('Criteria_tree')))
        for key, rec in out.items():
            if any((CRIT_KILL, n) in found for n in rec['npcs'] if n) \
                    or any((CRIT_ENCOUNTER, x) in found for x in rec['enc'] if x):
                insts.setdefault(key, set()).add(inst)
    for key, rec in out.items():
        if len(insts.get(key) or ()) == 1:
            rec['inst'] = next(iter(insts[key]))
    return tables, out


# ---------------------------------------------------------------- boss NPCs from the NPC scan (D-104)
def scan_key(name):
    """A name compared without case, blanks and punctuation (letters of every language kept)."""
    return re.sub(r'[\W_]+', '', (name or '').casefold())


def encounter_names(dirs, locale='deDE'):
    """{encounter id: name} of the client table DungeonEncounter in another language
    (DungeonEncounter.<build>.<locale>.csv, as `build.py tables --tables DungeonEncounter --locale deDE`
    writes it; the newest build of the first folder holding one), or {} without one."""
    pat = re.compile(r'^DungeonEncounter\.(\d+(?:\.\d+)*)\.' + re.escape(locale) + r'\.csv$')
    for d in dirs:
        if not d or not os.path.isdir(d):
            continue
        found = sorted((tuple(int(x) for x in m.group(1).split('.')), name)
                       for name in os.listdir(d) for m in [pat.match(name)] if m)
        if found:
            out = {}
            with open(os.path.join(d, found[-1][1]), encoding='utf-8-sig', newline='') as fh:
                for row in csv.DictReader(fh):
                    eid, name = _int(row.get('ID')), (row.get('Name_lang') or '').strip()
                    if eid is not None and name:
                        out[eid] = name
            return out
    return {}


DROP_ARCHIVE = os.path.join(HERE, 'drop_obs.json')
DROP_LOCALE = 'deDE'


def add_drop_names(scans, path=DROP_ARCHIVE, loc=DROP_LOCALE):
    """Adds the NPC names of the guild's observed kills (tools/drop_obs.json `npc`, written by the client in
    loc) to the NPC scan of loc where the scan by id has no line for that NPC, so boss_npcs_from_scan finds a
    boss that neither AllTheThings nor the scan names (Lady Illucia Barov, only in a crs list of ATT, D-193).
    In place; returns how many were added."""
    if not os.path.exists(path):
        return 0
    with open(path, encoding='utf-8') as fh:
        names = json.load(fh).get('npc') or {}
    part = scans.setdefault('npcs', {}).setdefault(loc, {})
    as_str = any(isinstance(k, str) for k in part)
    added = 0
    for nid, name in sorted(names.items()):
        try:
            k = int(nid)
        except (TypeError, ValueError):
            continue
        key = str(k) if as_str else k
        if k > 0 and name and key not in part:
            part[key] = {'name': name, 'sub': '', 'rank': '', 'kind': ''}
            added += 1
    return added


def fight_npcs(e, rec, index, iid):
    """[[NPC id, the boss's NPC id], ...] sorted: the creatures AllTheThings lists in the encounter of a boss of the order
    besides its own NPC, and those the hand facts name (boss_with {boss: [names]}, looked up in the instance). A boss of
    the order is never another's creature."""
    order, npcs = e.get('order') or rec.get('order') or [], rec.get('npcs') or []
    own = {n for n in npcs if n}
    out = {}
    if len(order) != len(npcs):
        return []
    for _, _, crs, _ in (index.get(iid) or {}).get('encs') or []:
        lead = next((n for n in crs if n in own), None)
        for n in crs if lead else ():
            if n not in own:
                out.setdefault(n, lead)
    for name, npc in zip(order, npcs):
        for other in (e.get('boss_with') or {}).get(name) or () if npc else ():
            nid = att_data.find_boss(index, iid, other)[0]
            if nid and nid not in own:
                out[nid] = npc
    return [[n, out[n]] for n in sorted(out)]


def boss_scan(archive, dbs=()):
    """(scans, enc_names, added) for client_facts(): the NPC scan by id of the scan archive (a path or None) and the
    SavedVariables dbs, with the names of the observed kills (added: how many), and the encounters' names in the scan's
    languages. The dungeon build and build_bis.py both take their boss NPCs with it: a boss only the scan names must not
    stand in one file and miss in the other (Sonya Darkhallow since build 1.60.1.71619)."""
    import build_scan_archive
    scans = build_scan_archive.id_scans(archive, list(dbs))
    added = add_drop_names(scans)
    return scans, {loc: encounter_names(DE_DIRS, loc) for loc in (scans.get('npcs') or {}) if loc not in ('enUS', 'enGB')}, added


def boss_npcs_from_scan(dungeons, scans, enc_names):
    """Fills the NPC id of a boss no other source names (npcs 0) from the NPC scan by id
    (build_scan_archive.id_scans): a scanned NPC whose name is the encounter's name in the scan's
    language: the order's own name for an English scan, the DungeonEncounter name of that language
    (enc_names {locale: {encounter id: name}}) for any other. Of several NPCs with that name the one
    nearest to the dungeon's other boss NPCs. In place; returns [(dungeon key, boss, NPC id)]."""
    taken = []
    for key, rec in dungeons.items():
        order, enc, npcs = rec.get('order') or [], rec.get('enc') or [], rec.get('npcs')
        if not npcs or len(npcs) != len(order):
            continue
        known = [n for n in npcs if n]
        for i, name in enumerate(order):
            if npcs[i] != 0:
                continue
            eid = enc[i] if i < len(enc) else None
            for loc, part in sorted(((scans or {}).get('npcs') or {}).items()):
                target = name if loc in ('enUS', 'enGB') else (enc_names.get(loc) or {}).get(eid)
                if not target:
                    continue
                cands = sorted(nid for nid, f in part.items() if scan_key(f.get('name')) == scan_key(target))
                if not cands:
                    continue
                npc = min(cands, key=lambda c: (min((abs(c - k) for k in known), default=0), c))
                npcs[i] = npc
                rec.setdefault('npcs_scan', []).append(name)
                taken.append((key, name, npc))
                break
    return taken


BOSS_RANK = 3   # QuestieDB's NPC rank of a boss: the game shows its level as the skull "??"


def boss_levels(base, npc_ids):
    """{NPC id: level} of npc_ids from QuestieDB's NPC file (its cache, tools/questie_data.py; never the network,
    D-157): the NPC's maxLevel, -1 for a boss of rank 3 (the skull "??"); ids QuestieDB lacks or gives no level are
    left out. None without the file (a note is printed). F-351."""
    import questie_data
    path = os.path.join(base, *questie_data.QUESTIE_PATH.split('/'), questie_data.FILES['npc'])
    if not os.path.exists(path):
        print(f'QuestieDB: no NPC file in {base} (python3 tools/build.py questie); the bosses without levels')
        return None
    with open(path, encoding='utf-8', errors='replace') as fh:
        db, err = questie_data.run(fh.read(), os.path.basename(path))
    if db is None:
        raise SystemExit(f'{path}: {err}')
    keys, data = questie_data._rows(db, 'npc')
    out = {}
    for nid in sorted(set(npc_ids)):
        rec = data[nid]
        if rec is None:
            continue
        rank = questie_data._int(rec[keys['rank']]) if 'rank' in keys else 0
        level = questie_data._int(rec[keys['maxLevel']]) if 'maxLevel' in keys else 0
        if rank == BOSS_RANK:
            out[nid] = -1
        elif level > 0:
            out[nid] = level
    return out


def add_boss_levels(dungeons, levels):
    """Per dungeon of dungeons (client_facts' records) with npcs its bosses' levels lv, one per NPC (0 unknown, also
    for an NPC 0 or False); none where no level is known. F-351."""
    for rec in dungeons.values():
        npcs = rec.get('npcs') or []
        lv = [(levels or {}).get(n, 0) if n else 0 for n in npcs]
        if any(lv):
            rec['lv'] = lv
        else:
            rec.pop('lv', None)


def stand_ins(npcs, encs, scans, att=None):
    """Per NPC of npcs the creature whose portrait stands for it, 0 for its own (D-222): an NPC the client knows
    no creature of (the NPC scan by id asked for it and got nothing, npc_empty in every language, no name in any)
    shows the first other creature of its encounter (encs: att_data.boss_index()'s (encounter id, key, [npc ids],
    wing)) that the scan names, helper creatures last (att_data.shown_first): Council of Thorns is Basaltus
    (250080), whom the client does not know, and shows Elder Sendariel (250082) of the same council."""
    named, empty, names = set(), None, {}
    for part in ((scans or {}).get('npcs') or {}).values():
        for nid, f in part.items():
            if (f or {}).get('name'):
                named.add(nid)
                names.setdefault(nid, f['name'])
    for ids in ((scans or {}).get('npc_empty') or {}).values():
        empty = set(ids) if empty is None else empty & set(ids)
    for nid, n in ((att or {}).get('npcs') or {}).items():
        if n.get('name'):
            names[nid] = n['name']
    names.update((att or {}).get('npc_names') or {})
    out = []
    for n in npcs:
        face = 0
        if n and n not in named and n in (empty or ()):
            for _, _, crs, _ in encs:
                if n in (crs or []):
                    face = next((c for c in att_data.shown_first(list(crs), names) if c != n and c in named), 0)
                    break
        out.append(face)
    return out


def att_instance(att, e, inst):
    """The ATT instance id of fact e: the one whose map id is the dungeon's instance id, else the one
    whose name is the dungeon's name, an alias or its part (att_data.name_key: "The Drowned City" =
    "Drowned City"); None without one."""
    insts = att.get('instances') or {}
    if inst:
        hit = sorted(iid for iid, x in insts.items() if x.get('mapID') == inst and not x.get('old'))
        if hit:
            return hit[0]
    names = {att_data.name_key(n) for n in [e['name']] + list(e.get('aliases') or []) + ([e['part']] if e.get('part') else [])}
    hit = sorted(iid for iid, x in insts.items() if att_data.name_key(x.get('name')) in names and not x.get('old'))
    return hit[0] if hit else None


def npcs_of(e, order, enc, index, iid):
    """The boss NPC of each name of order (att_data.find_boss in ATT instance iid; a name of the facts'
    boss_alias is looked up by its alias where its own name finds none), lined up with order: the NPC id,
    0 where no source names one, False where the boss stands in the wing of another dungeon of the same
    instance (the facts' att_wing: the two halves of Blackrock Spire, the Scarlet Monastery's four wings;
    client_facts() then drops those bosses from the dungeon's order, D-106)."""
    alias = e.get('boss_alias') or {}
    wing = e.get('att_wing')
    out = []
    for i, name in enumerate(order):
        eid = enc[i] if enc and i < len(enc) else None
        npc, _, at = att_data.find_boss(index, iid, name, eid, order)
        if npc is None and alias.get(name):
            npc, _, at = att_data.find_boss(index, iid, alias[name], None, order)
        if npc is not None and wing and at and at != wing:
            out.append(False)
        else:
            out.append(npc or 0)
    return out


RARE_SUFFIX = re.compile(r'\s*\(rare\)\s*$', re.I)


def rares_of(att, iid, e, order, npcs):
    """The rare mobs of fact e in ATT instance iid (F-180, D-112): [[NPC id, English name], ...] by id, every
    NPC of the instance AllTheThings files as rare (under its header "Rares" or described as a rare creature,
    att_data: kind 'rare') and never as a boss; in a dungeon of one wing (the facts' att_wing) only those
    under its wing (a rare without a wing there is left out). A rare that is a boss of the dungeon's order
    (its NPC in npcs or its name in order: Miner Johnson, Skul, Stonespine) stays a boss. ATT's " (Rare)"
    after a name goes. [] where ATT knows none."""
    wing = e.get('att_wing')
    bosses = {n for n in npcs if n}
    names = {att_data.boss_key(n) for n in order}
    out = []
    for nid, n in sorted((att.get('npcs') or {}).items()):
        kinds = set(n.get('kinds') or ())
        if n.get('inst') != iid or 'rare' not in kinds or 'boss' in kinds or n.get('old') or not n.get('name'):
            continue
        if wing and n.get('wing') != wing:
            continue
        name = RARE_SUFFIX.sub('', n['name']).strip()
        if not name or nid in bosses or att_data.boss_key(name) in names:
            continue
        out.append([nid, name])
    return out


# ---------------------------------------------------------------- rares learned in the game (F-235)
KEY_RE = re.compile(r'^[\w-]{1,40}$')


# the client's word for a creature it has not loaded yet (UNKNOWNOBJECT): no name to keep
UNKNOWN_NAMES = {'Unknown', 'Unbekannt', 'Inconnu', 'Desconocido', 'Sconosciuto', 'Desconhecido', 'Неизвестно'}


def _rare_name(n):
    ok = isinstance(n, str) and 0 < len(n) <= 60 and '|' not in n and not any(ord(c) < 32 for c in n)
    return n if ok and n not in UNKNOWN_NAMES else None


def learned_rares(dbs, path=RARE_OBS):
    """The rares the addon learned in the game (AmisiaDB.rares = {v, list = {[dungeon key] = {[NPC id] =
    {n = the client's name, t}}}}) of the SavedVariables tables dbs, joined into the archive at path (the
    name first archived stays; written when it grew): {key: {NPC id: name}}. Bad keys, ids and names are
    left out, so is the client's "Unknown" (UNKNOWN_NAMES), also one archived before."""
    arch = {}
    if path and os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            for key, part in (json.load(fh).get('rares') or {}).items():
                arch[key] = {int(npc): name for npc, name in part.items() if _rare_name(name)}
    before = json.dumps({k: sorted(v) for k, v in arch.items()}, sort_keys=True)
    for db in dbs:
        lst = ((db or {}).get('rares') or {}).get('list') if isinstance((db or {}).get('rares'), dict) else None
        for key, part in (lst or {}).items():
            if not isinstance(key, str) or not KEY_RE.match(key) or not isinstance(part, dict):
                continue
            for npc, x in part.items():
                try:
                    nid = int(npc)
                except (TypeError, ValueError):
                    continue
                name = _rare_name((x or {}).get('n')) if isinstance(x, dict) else None
                if not (1 <= nid <= 9999999 and nid == float(npc)) or not name:
                    continue
                arch.setdefault(key, {}).setdefault(nid, name)
    if path and json.dumps({k: sorted(v) for k, v in arch.items()}, sort_keys=True) != before:
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            json.dump({'v': 1, 'rares': {k: {str(n): arch[k][n] for n in sorted(arch[k])} for k in sorted(arch)}},
                      fh, ensure_ascii=False, indent=1, sort_keys=True)
            fh.write('\n')
    return arch


# ---------------------------------------------------------------- currencies learned in the game (F-265)
def learned_coins(dbs, path=COIN_OBS):
    """The currencies the addon saw the character gain inside a dungeon (AmisiaDB.coins = {v, list =
    {[dungeon key] = {[currency id] = {n = the client's name, t}}}}) of the SavedVariables tables dbs, joined
    into the archive at path (the name first archived stays; written when it grew): {key: {currency id:
    name}}. Bad keys, ids and names are left out."""
    arch = {}
    if path and os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            for key, part in (json.load(fh).get('coins') or {}).items():
                arch[key] = {int(cid): name for cid, name in part.items() if _rare_name(name)}
    before = json.dumps({k: sorted(v) for k, v in arch.items()}, sort_keys=True)
    for db in dbs:
        lst = ((db or {}).get('coins') or {}).get('list') if isinstance((db or {}).get('coins'), dict) else None
        for key, part in (lst or {}).items():
            if not isinstance(key, str) or not KEY_RE.match(key) or not isinstance(part, dict):
                continue
            for cid, x in part.items():
                try:
                    nid = int(cid)
                except (TypeError, ValueError):
                    continue
                name = _rare_name((x or {}).get('n')) if isinstance(x, dict) else None
                if not (1 <= nid <= 999999 and nid == float(cid)) or not name:
                    continue
                arch.setdefault(key, {}).setdefault(nid, name)
    if path and json.dumps({k: sorted(v) for k, v in arch.items()}, sort_keys=True) != before:
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            json.dump({'v': 1, 'coins': {k: {str(n): arch[k][n] for n in sorted(arch[k])} for k in sorted(arch)}},
                      fh, ensure_ascii=False, indent=1, sort_keys=True)
            fh.write('\n')
    return arch


def add_learned_coins(dungeons, keys, learned):
    """Adds the learned currencies (learned_coins) as coins = [[id, name]] to the dungeons of keys (the facts'
    keys), by id. In place; returns [(key, currency id, name)] added."""
    added = []
    for key in sorted(learned):
        if key not in keys:
            continue
        rec = dungeons.setdefault(key, {})
        have = {c[0] for c in rec.get('coins') or []}
        for cid in sorted(learned[key]):
            if cid in have:
                continue
            rec.setdefault('coins', []).append([cid, learned[key][cid]])
            added.append((key, cid, learned[key][cid]))
    return added


def add_learned_rares(dungeons, keys, learned, scans=None):
    """Adds the learned rares (learned_rares) to the rares of the dungeons of keys (the facts' keys; a dict
    {key: instance map id} or a set, the map then from dungeons[key]['inst']) after the ones there: never an
    NPC that is a boss (npcs) or a rare of any dungeon of the same map (D-106: a wing's rare seen while the
    addon guessed another wing), never one twice; the English name of the NPC scan where there is one. In
    place; returns [(key, NPC id, name)] added."""
    english = {}
    for loc in ('enUS', 'enGB'):
        for nid, f in (((scans or {}).get('npcs') or {}).get(loc) or {}).items():
            if f.get('name'):
                english.setdefault(int(nid), f['name'])
    def inst_of(k):
        return (dungeons.get(k) or {}).get('inst') or (keys.get(k) if isinstance(keys, dict) else None)

    def known(k):
        """The NPCs that are bosses or rares of k or of a dungeon on its map."""
        inst = inst_of(k)
        out = set()
        for o in keys:
            if o == k or (inst is not None and inst_of(o) == inst):
                rec = dungeons.get(o) or {}
                out |= {n for n in rec.get('npcs') or [] if n} | {r[0] for r in rec.get('rares') or []}
        return out

    added = []
    for key in sorted(learned):
        if key not in keys:
            continue
        rec = dungeons.setdefault(key, {})
        for nid in sorted(learned[key]):
            if nid in known(key):
                continue
            name = english.get(nid) or learned[key][nid]
            rec.setdefault('rares', []).append([nid, name])
            added.append((key, nid, name))
    return added


def uimap_floors(folder):
    """{map id: [uiMap id, ...]} from the UiMapAssignment table in folder: every uiMap assigned to the
    map, in the order of its first assignment (smallest OrderIndex, then smallest row ID, then the uiMap
    id). The client keeps a dungeon's floors in that order (OrderIndex 0 the first floor). The tables of
    Forever 1.60.1 hold the outdoor zones and battlegrounds only (see att_data.read_uimap_instances), so
    there no dungeon gets floors yet."""
    first = {}
    for row in att_data.wago_rows('UiMapAssignment', folder):
        ui, mid = _int(row.get('UiMapID')), _int(row.get('MapID'))
        if ui is None or mid is None:
            continue
        rank = (_int(row.get('OrderIndex')) or 0, _int(row.get('ID')) or 0)
        if (mid, ui) not in first or rank < first[(mid, ui)]:
            first[(mid, ui)] = rank
    out = {}
    for (mid, ui), rank in sorted(first.items(), key=lambda kv: (kv[0][0], kv[1], kv[0][1])):
        out.setdefault(mid, []).append(ui)
    return out


def load_keys(path=KEYS):
    """{dungeon key: [key item, ...]} of forever_dungeon_keys.json (empty without the file)."""
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        return json.load(fh).get('dungeons') or {}


def check_keys(keys, facts=None):
    """The form of the keys (forever_dungeon_keys.json's dungeons), without QuestieDB: a list of what is wrong (empty
    when all is well). Every key item has its fields, every step its kind, its text keys and the fields its kind
    allows; quest lists give way to steps (F-266, D-199); hand coordinates only with a src."""
    out = []
    known = {e['key'] for e in (facts or {}).get('dungeons', [])} if facts else None
    for dkey, items in sorted((keys or {}).items()):
        for it in items:
            where = f'{dkey} {it.get("item")}'
            extra = set(it) - KEY_JSON_FIELDS
            if extra:
                out.append(f'{where}: unknown fields {sorted(extra)} (quests* became steps*, D-199)')
            if it.get('need') not in KEY_NEED or it.get('why') not in KEY_WHY:
                out.append(f'{where}: need or why')
            if not TEXT_KEY.match(str(it.get('opens') or '')):
                out.append(f'{where}: no opens text key')
            if 'one' in it and not isinstance(it['one'], bool):
                out.append(f'{where}: one is true or false')
            if it.get('steps') is not None and (it.get('stepsA') is not None or it.get('stepsH') is not None):
                out.append(f'{where}: steps for both or stepsA + stepsH, not both')
            if (it.get('stepsA') is None) != (it.get('stepsH') is None):
                out.append(f'{where}: stepsA and stepsH go together')
            for field in ('steps', 'stepsA', 'stepsH'):
                for n, st in enumerate(it.get(field) or [], 1):
                    out += [f'{where} {field} {n}: {e}' for e in check_step(st, known)]
    return out


def check_step(st, known=None):
    out = []
    if not isinstance(st, dict):
        return ['a step is an object']
    extra = set(st) - STEP_FIELDS
    if extra:
        out.append(f'unknown fields {sorted(extra)}')
    kind = st.get('kind')
    if kind not in STEP_KINDS:
        out.append('kind quest or action')
    if not TEXT_KEY.match(str(st.get('desc') or '')):
        out.append('no desc text key')
    q = st.get('quest')
    if kind == 'quest':
        ids = q if isinstance(q, list) else [q]
        if not ids or not all(isinstance(i, int) and not isinstance(i, bool) and i > 0 for i in ids):
            out.append('quest: an id or a list of ids')
        if 'title' in st:
            out.append('a quest step takes its title from the quest')
    elif kind == 'action':
        if q is not None:
            out.append('an action has no quest')
        if not TEXT_KEY.match(str(st.get('title') or '')):
            out.append('an action needs a title text key')
    for f in ('npc', 'object', 'item', 'map'):
        if f in st and not (isinstance(st[f], int) and not isinstance(st[f], bool) and st[f] > 0):
            out.append(f'{f}: a positive id')
    if 'npc' in st and 'object' in st:
        out.append('npc or object, not both')
    if 'inside' in st and (not isinstance(st['inside'], str) or (known is not None and st['inside'] not in known)):
        out.append(f'inside: a dungeon key of the facts, not {st["inside"]!r}')
    hand = [f for f in ('map', 'x', 'y') if f in st]
    if hand:
        if len(hand) != 3 or not all(isinstance(st[f], (int, float)) and 0 <= st[f] <= 100 for f in ('x', 'y')):
            out.append('map, x and y go together (x, y 0-100)')
        if not re.match(r'^ingame:\d{4}-\d{2}-\d{2}$', str(st.get('src') or '')):
            out.append('hand coordinates only with src ingame:YYYY-MM-DD')
    elif 'src' in st:
        out.append('src only with hand coordinates')
    return out


def key_ids(keys):
    """(quest ids, NPC ids, object ids) the steps of keys name."""
    qs, ns_, os_ = set(), set(), set()
    for items in (keys or {}).values():
        for it in items:
            for field in ('steps', 'stepsA', 'stepsH'):
                for st in it.get(field) or []:
                    q = st.get('quest')
                    qs.update(q if isinstance(q, list) else ([q] if q else []))
                    if st.get('npc'):
                        ns_.add(st['npc'])
                    if st.get('object'):
                        os_.add(st['object'])
    return qs, ns_, os_


def points_text(spawns, zones):
    """The first MAX_POINTS spawns [(area, x, y)] on a uiMap as "uiMap:x:y ..." (hundredths of a percent), or None."""
    out = []
    for area, x, y in spawns:
        ui = zones.get(area)
        if ui and 0 <= x <= 100 and 0 <= y <= 100:
            out.append('%d:%d:%d' % (ui, round(x * 100), round(y * 100)))
        if len(out) >= MAX_POINTS:
            break
    return ' '.join(out) or None


def inside_of(spawns, area_dungeon):
    """The dungeon key of a spawn inside an instance (-1, -1) by its area, or None."""
    for area, x, y in spawns:
        if x < 0 and y < 0 and area_dungeon.get(area):
            return area_dungeon[area]
    return None


def area_dungeons(facts, names):
    """{AreaTable id: dungeon key} for the areas whose name is one dungeon's name or alias (names: {area id: name},
    questie_data.area_names); a part of several dungeons (Blackrock Spire, the Scarlet Monastery) is none."""
    by = {}
    for e in facts['dungeons']:
        for n in [e['name']] + list(e.get('aliases') or []):
            by.setdefault(att_data.name_key(n), set()).add(e['key'])
    out = {}
    for area, name in names.items():
        hit = by.get(att_data.name_key(name)) or set()
        if len(hit) == 1:
            out[area] = next(iter(hit))
    return out


def access_block(keys, q, zones, area_dungeon, forever=None):
    """The places of the keys' steps for forever_dungeons_client.json (access), from QuestieDB's places (q,
    questie_data.places): {'commit', 'quests': {id: {name, faction, pre, preGroup, giver, points, inside}}, 'npcs':
    {id: {name, points, inside}}, 'objects': {...}} with string ids (JSON). forever ({(kind 'npc'|'object', id):
    (uiMap, x, y, src)}, open_world.npc_places: EG Link's positions 'e', else ForeverDB's NPCs seen in Forever 'f';
    D-201) places an NPC or object where players saw it in Forever, over QuestieDB's spawns (src names it); a
    place measured by hand in the step (map, x, y) still wins (step_lua)."""
    out = {'commit': q.get('commit'), 'quests': {}, 'npcs': {}, 'objects': {}}

    def place(rec, kind, oid):
        p = {'name': rec.get('name')}
        pts = points_text(rec.get('spawns') or [], zones)
        seen = (forever or {}).get((kind, oid))
        if seen:
            pts = '%d:%d:%d' % (seen[0], round(seen[1] * 100), round(seen[2] * 100))
            p['src'] = seen[3]
        if pts:
            p['points'] = pts
        ins = inside_of(rec.get('spawns') or [], area_dungeon)
        if ins:
            p['inside'] = ins
        return p
    for kind in ('npcs', 'objects'):
        for oid, rec in sorted(q.get(kind, {}).items()):
            out[kind][str(oid)] = place(rec, kind[:-1], oid)
    for qid, rec in sorted(q.get('quests', {}).items()):
        r = {'name': rec.get('name'), 'faction': rec.get('faction'), 'pre': rec.get('pre') or [],
             'preGroup': rec.get('preGroup') or []}
        giver = None
        if rec.get('npcs'):
            giver = out['npcs'].get(str(rec['npcs'][0]))
        elif rec.get('objects'):
            giver = out['objects'].get(str(rec['objects'][0]))
        if giver:
            r['giver'] = giver.get('name')
            for f in ('points', 'inside'):
                if giver.get(f):
                    r[f] = giver[f]
        out['quests'][str(qid)] = r
    return out


def check_access(keys, access):
    """What QuestieDB says against the steps (F-266, D-199): every quest, NPC and object in it; a quest's faction
    fits its list (steps: both, stepsA: Alliance, stepsH: Horde); the chain in pre-quest order (every pre-quest of a
    step's quest that stands in the list stands before it, and a quest after another quest step needs one of them
    before it, unless an action lies between). A list of what is wrong."""
    out = []
    aq, an, ao = access.get('quests', {}), access.get('npcs', {}), access.get('objects', {})
    for dkey, items in sorted(keys.items()):
        for it in items:
            for field in ('steps', 'stepsA', 'stepsH'):
                want = {'steps': None, 'stepsA': 'A', 'stepsH': 'H'}[field]
                seen, prev = [], None
                listed = set()
                for st in it.get(field) or []:
                    q = st.get('quest')
                    listed.update(q if isinstance(q, list) else ([q] if q else []))
                for n, st in enumerate(it.get(field) or [], 1):
                    where = f'{dkey} {it["item"]} {field} {n}'
                    if st.get('npc') and str(st['npc']) not in an:
                        out.append(f'{where}: NPC {st["npc"]} not in QuestieDB')
                    if st.get('object') and str(st['object']) not in ao:
                        out.append(f'{where}: object {st["object"]} not in QuestieDB')
                    if st['kind'] != 'quest':
                        prev = 'action'
                        continue
                    ids = st['quest'] if isinstance(st['quest'], list) else [st['quest']]
                    for qid in ids:
                        r = aq.get(str(qid))
                        if r is None:
                            out.append(f'{where}: quest {qid} not in QuestieDB')
                            continue
                        if r.get('faction') not in (None, want) or (want is None and r.get('faction')):
                            out.append(f'{where}: quest {qid} is {r.get("faction")} in {field}')
                        pres = set(r.get('pre') or []) | set(r.get('preGroup') or [])
                        later = [p for p in pres & listed if p not in seen]
                        if later:
                            out.append(f'{where}: quest {qid} needs {sorted(later)} first')
                        if prev == 'quest' and not (pres & set(seen)):
                            out.append(f'{where}: quest {qid} has no pre-quest before it (QuestieDB: {sorted(pres)})')
                    seen += ids
                    prev = 'quest'
    return out


def step_lua(st, access, dkey):
    """One step of the JSON as the Lua file's step (STEP_OUT), with the places of access (may be empty)."""
    aq, an, ao = access.get('quests', {}), access.get('npcs', {}), access.get('objects', {})
    out = {'k': 'q' if st['kind'] == 'quest' else 'a'}
    own = an.get(str(st['npc'])) if st.get('npc') else ao.get(str(st['object'])) if st.get('object') else None
    if st['kind'] == 'quest':
        ids = st['quest'] if isinstance(st['quest'], list) else [st['quest']]
        alts = []
        for qid in ids:
            r = aq.get(str(qid)) or {}
            giver = own or ({'name': r.get('giver'), 'points': r.get('points'), 'inside': r.get('inside')} if r else {})
            alts.append({'q': qid, 't': r.get('name'), 'g': giver.get('name'), 'p': giver.get('points'),
                         'inside': giver.get('inside')})
        if len(alts) > 1:
            out['alt'] = [{k: a[k] for k in ('q', 't', 'g', 'p') if a.get(k) is not None} for a in alts]
        else:
            out.update({k: v for k, v in alts[0].items() if v is not None})
    else:
        out['t'] = st['title']
        if own:
            for k, f in (('g', 'name'), ('p', 'points'), ('inside', 'inside')):
                if own.get(f):
                    out[k] = own[f]
    if st.get('map'):
        out['p'] = '%d:%d:%d' % (st['map'], round(st['x'] * 100), round(st['y'] * 100))
    if st.get('inside'):
        out['inside'] = st['inside']
    if st.get('item'):
        out['i'] = st['item']
    out['d'] = st['desc']
    return out


def key_lua(item, access, dkey):
    """A key item of the JSON as the Lua file's key: KEY_FIELDS, one filled in (false for an attunement, else
    true), the steps with their places."""
    out = {k: item[k] for k in ('item', 'need', 'why', 'opens') if k in item}
    out['one'] = item.get('one', item.get('why') != 'attune')
    for field in ('steps', 'stepsA', 'stepsH'):
        if item.get(field) is not None:
            out[field] = [step_lua(st, access, dkey) for st in item[field]]
    return out


def load_client(path=CLIENT):
    if not os.path.exists(path):
        return {'dungeons': {}}
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)


def merge(facts, client, keys=None):
    """The facts with the client's values filled in: lvl, and inst where the facts give none; order,
    enc, npcs and maps; the key items of keys (forever_dungeon_keys.json's dungeons) with the places of their steps
    (the client file's access, key_lua). The hand facts never change. enc and npcs line up with order: one
    encounter id and one NPC id per boss name."""
    cd = (client or {}).get('dungeons') or {}
    access = (client or {}).get('access') or {}
    keys = keys or {}
    out = []
    for e in facts['dungeons']:
        c = cd.get(e['key']) or {}
        m = dict(e)
        if c.get('lvl') and m.get('lvl') is None:
            m['lvl'] = c['lvl']
        if c.get('inst') and m.get('inst') is None:
            m['inst'] = c['inst']
        if c.get('order') and m.get('order') is None:
            m['order'] = c['order']
            if c.get('enc'):
                m['enc'] = c['enc']
        if m.get('enc') is not None and len(m['enc']) != len(m.get('order') or []):
            raise ValueError('%s: %d encounter ids for %d bosses' % (e['key'], len(m['enc']), len(m.get('order') or [])))
        if m.get('final') is not None:
            if m['final'] not in (m.get('order') or []) or not m.get('enc'):
                raise ValueError('%s: final boss %s is none of its order' % (e['key'], m['final']))
            m['final'] = m['enc'][m['order'].index(m['final'])]
        # the bonus bosses: the hand facts' names (a name outside the order stops the build), else the client's, only
        # those the order holds (a wing keeps only its own bosses, D-106); written as encounter ids (F-343)
        if m.get('bonus') is not None:
            bonus = m['bonus']
        else:
            bonus = [b for b in (c.get('bonus') or []) if b in (m.get('order') or [])]
        if bonus:
            if not m.get('enc') or any(b not in (m.get('order') or []) for b in bonus):
                raise ValueError('%s: bonus boss %s is none of its order' % (e['key'], ', '.join(bonus)))
            m['bonus'] = [m['enc'][i] for i, name in enumerate(m['order']) if name in bonus]
            if m.get('final') in m['bonus']:
                raise ValueError('%s: the final boss is a bonus boss' % e['key'])
        else:
            m.pop('bonus', None)
        if c.get('npcs') and len(c['npcs']) == len(m.get('order') or []):
            m['npcs'] = c['npcs']
            if c.get('also'):
                m['also'] = c['also']
            if c.get('faces') and len(c['faces']) == len(c['npcs']):
                m['faces'] = c['faces']
            if c.get('lv') and len(c['lv']) == len(c['npcs']):
                m['lv'] = c['lv']
        if c.get('maps'):
            m['maps'] = c['maps']
        if c.get('rares'):
            m['rares'] = c['rares']
        if c.get('coins'):
            m['coins'] = c['coins']
        if keys.get(e['key']):
            m['keys'] = [key_lua(item, access, e['key']) for item in keys[e['key']]]
        out.append(m)
    return out


def conflicts(facts, client):
    """Where the client and the hand facts disagree: a fact's minimum level or instance id."""
    cd = (client or {}).get('dungeons') or {}
    out = []
    for e in facts['dungeons']:
        c = cd.get(e['key']) or {}
        # the client tunes an instance of several wings as a whole: the wings' own ranges are facts (F-174)
        if c.get('lvl') and e.get('min') is not None and c['lvl'] != e['min'] and not e.get('part'):
            out.append(f"{e['name']}: level {c['lvl']} in the client, {e['min']} in the facts")
        if c.get('inst') and e.get('inst') is not None and c['inst'] != e['inst']:
            out.append(f"{e['name']}: instance {c['inst']} in the client, {e['inst']} in the facts")
    return out


def open_credits(client):
    """The header lines the open sources' licences ask for when a step's place comes from them (D-201): ForeverDB's
    credit line word for word, EG Link's credit; none when no place does."""
    access = (client or {}).get('access') or {}
    used = {p.get('src') for kind in ('npcs', 'objects') for p in (access.get(kind) or {}).values()} - {None}
    if not used:
        return []
    out = []
    credit = (access.get('open') or {}).get('foreverdb')
    if 'f' in used and credit:
        out.append(credit)
    names = []
    if 'e' in used:
        names.append('EG Link output (' + (access.get('open') or {}).get('eglink_credit', '') + ', changed: one '
                     'place per NPC)')
    if 'f' in used:
        names.append('ForeverDB addon data (GPL-3.0, its credit above)')
    out.append('-- Places of the steps\' NPCs and objects players saw in Forever: ' + ' and '.join(names)
               + '; see LICENSES/THIRD-PARTY.md.')
    return out


def render(facts, client=None, keys=None):
    """The Lua file for the facts (with the client's values and the key items, see merge()), always
    the same text for the same input."""
    if client is None:
        client = load_client()
    if keys is None:
        keys = load_keys()
    bad = check_keys(keys, facts)
    if bad:
        raise ValueError('forever_dungeon_keys.json: ' + '; '.join(bad))
    lines = [
        '-- GENERATED by tools/build_dungeons.py from tools/forever_dungeons.json and',
        '-- tools/forever_dungeons_client.json. The keys from tools/forever_dungeon_keys.json. Do not edit; rebuild instead.',
        '-- The bosses\' NPC ids (npcs) and the encounters of dungeons the client tables lack from AllTheThings\' Forever',
        '-- data (MIT, Copyright (c) 2026 AllTheThings WoW Addon; see LICENSES/AllTheThings-MIT.txt).',
        '-- Facts only (names, level ranges, sizes, bosses known so far, opening dates), checked by hand on '
        + facts['checked'] + ';',
        '-- the sources of every entry are named in the JSON file. lvl is the level the client tunes a dungeon',
        "-- to (its LFGDungeons and ContentTuning tables), the low end of its range; dungeons without a fact",
        '-- range take the high end from their items meanwhile. order: the bosses in the game\'s order, enc their',
        '-- encounter ids (DungeonEncounter, else AllTheThings\' encounters; one per name of order), npcs their NPC ids',
        '-- (AllTheThings; 0 unknown; a wing of an instance has only its own bosses); faces: per boss the NPC whose portrait',
        '-- stands for it, 0 its own (another creature of its encounter where the client knows no creature of the NPC);',
        '-- also: the other creatures of a boss\'s fight, { NPC id, the boss\'s NPC id } each (AllTheThings, by hand);',
        '-- lv: per boss its level (QuestieDB\'s NPC maxLevel; -1 a boss of rank 3, the skull "??"; 0 unknown);',
        '-- maps: the uiMap ids of the floors',
        '-- (UiMapAssignment, empty in the Forever tables so far); keys: the key and attunement items, checked',
        '-- by hand (item, need required/optional, why door/part/summon/attune/boss, opens the text key of what it opens,',
        '-- one: one of the group will do, steps or stepsA/stepsH leading to it: k q quest / a action, q, alt "one of",',
        '-- t title, g giver or place, p points, inside, i item, d text key; F-266); the chains, givers and places of the',
        '-- steps from QuestieDB\'s Forever data (GPL-3.0; see LICENSES/THIRD-PARTY.md); rares: the rare mobs, { NPC id,',
        '-- English name } each (AllTheThings\' rares, never a boss',
        '-- of the order); final: the encounter that ends a run where it is not the last of the order; bonus: the',
        '-- encounters of the bonus bosses, which a clear does not need (DungeonEncounter Flags 0x40, F-343);',
        '-- coins: the currencies Amisia saw a character gain inside, { currency id, the client\'s name }.',
    ] + open_credits(client) + [
        'local _, ns = ...',
        '',
        'ns.DUNGEON_FACTS = {',
        '    checked = ' + lua_str(facts['checked']) + ',',
        '    list = {',
    ]
    for e in merge(facts, client, keys):
        parts = []
        for k in FIELDS:
            v = e.get(k)
            if v is None or v == []:
                continue
            parts.append(lua_key(k) + ' = ' + lua_val(v))
        lines.append('        { ' + ', '.join(parts) + ' },')
    lines += ['    },', '}', '']
    return '\n'.join(lines)


def write_client(client, path=CLIENT):
    doc = {'_comment': 'GENERATED by tools/build_dungeons.py --wago from the WoW Forever client tables (wago.tools '
                       'CSV downloads, or the copies AllTheThings ships): per dungeon of tools/forever_dungeons.json '
                       'the level the client tunes it to (LFGDungeons, ContentTuning), its instance id '
                       '(AreaTable), its bosses in the game\'s order with their encounter ids (DungeonEncounter) and '
                       'the uiMaps of its floors (UiMapAssignment); where the client has no encounters of an instance, '
                       'AllTheThings\' encounters (order_src "att"), and per name of the order its boss NPC from '
                       'AllTheThings (npcs: 0 unknown; a wing of an instance keeps only the bosses of its wing; faces: per boss the '
                       'NPC whose portrait stands for it, 0 its own, D-222; lv: per boss its level from QuestieDB\'s NPCs, -1 a boss '
                       'of rank 3 ("??"), 0 unknown, F-351); '
                       'the rare mobs AllTheThings files under the instance (rares: [NPC id, name], never a boss). '
                       'access: the places of the keys\' steps (tools/forever_dungeon_keys.json) from QuestieDB\'s '
                       'Forever data (GPL-3.0, its cache, tools/questie_data.py places(); F-266, D-199): per quest its '
                       'name, faction, pre-quests and first giver with its points (uiMap:x:y in hundredths of a percent) '
                       'or the dungeon it stands in (inside), per NPC and object the same. '
                       'Game data, no loot. Do not edit; rebuild instead.',
           **client}
    text = json.dumps(doc, indent=1, sort_keys=False, ensure_ascii=False) + '\n'
    old = None
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            old = fh.read()
    if old != text:
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
        print('wrote %s (%d dungeons)' % (os.path.relpath(path, ROOT), len(client['dungeons'])))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--wago', nargs='*', default=None,
                    help='read the client tables first (default: the newest copy of each table, tools/client_tables.py)')
    ap.add_argument('--no-att', action='store_true',
                    help='with --wago: without AllTheThings\' encounters and NPCs (default: its cache, see tools/att_data.py)')
    ap.add_argument('--sv', nargs='*', help='Amisia SavedVariables with the NPC scan (default: ~/addons/_SavedVariables/Amisia.lua ...)')
    ap.add_argument('--questie', default=None,
                    help='with --wago: the QuestieDB cache for the keys\' steps (default: tools/questie_data.py\'s, D-199)')
    ap.add_argument('--no-questie', action='store_true', help='with --wago: the keys\' steps without givers and places')
    ap.add_argument('--open-sources', default=None,
                    help='with --wago: the open community sources\' cache for the steps\' places (default: '
                         'tools/open_world.py\'s; python3 tools/build.py sources fills it, D-201)')
    ap.add_argument('--no-open-sources', action='store_true', help='with --wago: the steps\' places without them')
    ap.add_argument('--scan-archive', default=os.path.join(HERE, 'scan_archive.json'),
                    help='the scan archive with the NPC scan by id ("" for none)')
    args = ap.parse_args(argv)
    if args.questie is None and not args.no_questie:
        import questie_data
        args.questie = questie_data.QUESTIE_CACHE
    import open_world
    if args.open_sources is None:
        args.open_sources = open_world.CACHE
    with open(FACTS, encoding='utf-8') as fh:
        facts = json.load(fh)
    if args.wago is not None:
        att = None
        if not args.no_att and att_data.commit_of(att_data.ATT_CACHE):
            att = att_data.load(att_data.ATT_CACHE, items=False)
            print('AllTheThings %s: %d encounters' % ((att.get('commit') or '?')[:10], len(att.get('encounters') or {})))
        if not args.wago:
            import client_tables
            args.wago = [client_tables.default_dir()]
        # the NPC scan by id (D-104): boss NPCs no other source names, matched by the encounter's name
        import build_scan
        import build_scan_archive
        svs = args.sv if args.sv is not None else build_scan_archive.default_svs()
        dbs = [build_scan.load_sv(p) for p in svs]
        scans, enc_names, added = boss_scan(args.scan_archive or None, dbs)
        if added:
            print(f'NPC names of observed kills: {added} not in the scan')
        for loc, names in sorted(enc_names.items()):
            print(f'NPC scan {loc}: {len(scans["npcs"][loc])} names; DungeonEncounter.{loc}: '
                  + (f'{len(names)} encounters' if names else 'missing (python3 tools/build.py tables --tables DungeonEncounter --locale ' + loc + ')'))
        client = client_facts(facts, args.wago, att, scans, enc_names)
        # the rares learned in the game (F-235)
        learned = learned_rares(dbs)
        for key, nid, name in add_learned_rares(client['dungeons'], {e['key']: e.get('inst') for e in facts['dungeons']},
                                                learned, scans):
            print(f'learned rare: {key} {nid} {name}')
        # the currencies learned in the game (F-265)
        for key, cid, name in add_learned_coins(client['dungeons'], {e['key'] for e in facts['dungeons']}, learned_coins(dbs)):
            print(f'learned currency: {key} {cid} {name}')
        if not client['tables'].get('LFGDungeons') and not client['tables'].get('AreaTable'):
            raise SystemExit('no LFGDungeons or AreaTable CSV in ' + ', '.join(args.wago))
        # the keys' steps (F-266, D-199): QuestieDB's places from its cache, never the network (D-157)
        keys = load_keys()
        bad = check_keys(keys, facts)
        if bad:
            raise SystemExit('forever_dungeon_keys.json:\n  ' + '\n  '.join(bad))
        import questie_data
        qs, npcs, objs = key_ids(keys)
        q = None if args.no_questie else questie_data.places(args.questie, qs, npcs, objs)
        # the bosses' levels (F-351): QuestieDB's NPCs, its cache
        if not args.no_questie:
            levels = boss_levels(args.questie, [n for c in client['dungeons'].values() for n in c.get('npcs') or [] if n])
            if levels is not None:
                add_boss_levels(client['dungeons'], levels)
                print('bosses: %d levels from QuestieDB' % sum(1 for c in client['dungeons'].values() for x in c.get('lv') or [] if x))
        # where players saw the steps' NPCs and objects in Forever (D-201): the open sources' cache, never the network
        forever = {} if args.no_open_sources else open_world.npc_places(args.open_sources)
        if q:
            access = access_block(keys, q, questie_data.area_zones(*args.wago),
                                  area_dungeons(facts, questie_data.area_names(*args.wago)), forever)
            took = sorted(f'{k} {i}' for k in ('npcs', 'objects') for i, p in access[k].items() if p.get('src'))
            if took:
                access['open'] = {'foreverdb': open_world.foreverdb_credit(args.open_sources),
                                  'eglink_credit': open_world.EGLINK_CREDIT}
            print('keys: %d places from the open sources (EG Link, ForeverDB seen in Forever)%s' % (
                len(took), (': ' + ', '.join(took)) if took else ''))
            bad = check_access(keys, access)
            if bad:
                raise SystemExit('the keys\' steps against QuestieDB:\n  ' + '\n  '.join(bad))
            client['access'] = access
            print('keys: %d quests, %d NPCs, %d objects placed by QuestieDB %s' % (
                len(access['quests']), len(access['npcs']), len(access['objects']), (access.get('commit') or '?')[:10]))
        else:
            print('keys: the steps without givers and places (no QuestieDB cache)')
        print('client tables: ' + ', '.join(f'{t} {n}' for t, n in sorted(client['tables'].items())))
        print('client: %d dungeons with a level, %d with an instance id; LFGDungeons names without facts: %s' % (
            sum(1 for c in client['dungeons'].values() if c.get('lvl')),
            sum(1 for c in client['dungeons'].values() if c.get('inst')), ', '.join(client['unmatched']) or '-'))
        write_client(client)
    client = load_client()
    for c in conflicts(facts, client):
        print('differs: ' + c)
    text = render(facts, client)
    old = None
    if os.path.exists(OUT):
        with open(OUT, encoding='utf-8') as fh:
            old = fh.read()
    if old == text:
        print('DungeonData.lua is current (%d entries)' % len(facts['dungeons']))
        return 0
    with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(text)
    print('wrote %s (%d entries)' % (os.path.relpath(OUT, ROOT), len(facts['dungeons'])))
    return 0


if __name__ == '__main__':
    sys.exit(main())
