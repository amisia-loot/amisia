"""Builds Amisia_Dungeons/Data/BossSpellData.lua (F-352, D-256): the most important spells of every boss of the
dungeons and raids the addon knows (the NPCs of tools/forever_dungeons_client.json), at most MAX_SPELLS each, with
the spell's icon. Names and descriptions come in the game from the client itself (C_Spell, its language).

    python tools/build_boss_spells.py [--bossdb DIR] [--wago DIR] [--out FILE]

- --bossdb DIR (default ~/addons/_cache/bossdb): the spells per NPC from CMaNGOS classic-db, the ScriptDevAI scripts
  of mangos-classic and MyBossSuite's Warcraft Logs files (tools/boss_db.py; `build.py bossdb` downloads them).
- tools/boss_spells_hand.json: spells of bosses no source knows, as the user names them from the game or as the client's
  own spell texts name the boss (F-392, D-299; each with its source note); they go first.
- --wago DIR: the client tables SpellName, SpellMisc, SpellEffect of WoW Forever (default: the newest copy of each,
  tools/client_tables.py). A spell the client does not know is left out (Forever changed it or dropped it).

Which spells count (the score, highest first; equal ones in the order the sources list them): crowd control (stun,
fear, confuse, root, silence, pacify, charm, slow, or such a mechanic) 3; a summon, a knock-back, an area, a spell at a
health threshold 2; damage over time, direct damage, a heal, an enrage, any other aura, a spell seen in Warcraft Logs
1. Left out:
passive spells, the ranged fillers (Shoot, Throw, Auto Shot), spells without any of the above (visuals, triggers), a
second spell of the same name.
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
import att_data  # noqa: E402  (wago_rows)
import boss_db  # noqa: E402
import lua_data  # noqa: E402
import build_gear  # noqa: E402  (lua_str)
import modules  # noqa: E402

OUT = modules.data_file('BossSpellData.lua')
HAND = os.path.join(HERE, 'boss_spells_hand.json')
CLIENT = os.path.join(HERE, 'forever_dungeons_client.json')
MAX_SPELLS = 5

PASSIVE = 0x40                      # SpellMisc Attributes_0
FILLER_NAMES = {'shoot', 'throw', 'auto shot', 'attack', 'shoot gun', 'shoot bow', 'shoot crossbow'}
CC_AURAS = {5, 6, 7, 12, 25, 26, 27, 33, 60}   # confuse, charm, fear, stun, pacify, root, silence, slow, pacify+silence
CC_MECHANICS = {1, 2, 5, 7, 9, 10, 11, 12, 13, 14, 17, 18, 24}   # charm, disorient, fear, root, silence, sleep, snare,
#                                                                   stun, freeze, knockout, polymorph, banish, horror
DOT_AURAS = {3, 23, 89}             # periodic damage, periodic trigger, periodic damage percent
ENRAGE_AURAS = {138, 129, 193}      # melee haste, run speed, all haste
HEAL_AURAS = {8}
SUMMONS = {28, 41, 42, 56, 87, 88, 89, 90, 93, 97, 112}
KNOCKS = {98, 144, 145}
DAMAGE = {2, 8, 9, 17, 31, 58, 121}  # school damage, power drain, health leech, weapon damage (all kinds)
HEALS = {10, 67}
AREA_TARGETS = {8, 15, 16, 20, 22, 24, 28, 30, 31, 52, 53, 56, 104}


def log(*a):
    print(*a, file=sys.stderr)


def client_spells(wago):
    """{spell: {'name', 'icon', 'passive', 'effects': [(effect, aura, mechanic, area)]}} of the client tables."""
    names = {}
    for r in att_data.wago_rows('SpellName', wago):
        try:
            names[int(r['ID'])] = r.get('Name_lang') or ''
        except (KeyError, ValueError):
            continue
    out = {sp: {'name': n, 'icon': 0, 'passive': False, 'effects': []} for sp, n in names.items()}
    for r in att_data.wago_rows('SpellMisc', wago):
        try:
            sp = int(r['SpellID'])
        except (KeyError, ValueError):
            continue
        s = out.get(sp)
        if s is None or s['icon']:
            continue
        s['icon'] = int(r.get('SpellIconFileDataID') or 0)
        s['passive'] = bool(int(r.get('Attributes_0') or 0) & PASSIVE)
    for r in att_data.wago_rows('SpellEffect', wago):
        try:
            sp = int(r['SpellID'])
        except (KeyError, ValueError):
            continue
        s = out.get(sp)
        if s is None:
            continue
        num = lambda k: int(float(r.get(k) or 0))   # noqa: E731
        area = num('EffectRadiusIndex_0') > 0 or num('EffectRadiusIndex_1') > 0 \
            or num('ImplicitTarget_0') in AREA_TARGETS or num('ImplicitTarget_1') in AREA_TARGETS
        s['effects'].append((num('Effect'), num('EffectAura'), num('EffectMechanic'), area))
    return out


def score(spell, hows):
    """How important a boss's spell is (0: not shown)."""
    pts = 0
    effects = spell['effects']
    if any(a in CC_AURAS or m in CC_MECHANICS for _e, a, m, _x in effects):
        pts += 3
    if any(e in SUMMONS for e, _a, _m, _x in effects):
        pts += 2
    if any(e in KNOCKS for e, _a, _m, _x in effects):
        pts += 2
    if any(x for _e, _a, _m, x in effects):
        pts += 2
    if any(a in DOT_AURAS for _e, a, _m, _x in effects):
        pts += 1
    if any(e in DAMAGE for e, _a, _m, _x in effects):
        pts += 1
    if any(e in HEALS or a in HEAL_AURAS for e, a, _m, _x in effects):
        pts += 1
    if any(a in ENRAGE_AURAS for _e, a, _m, _x in effects):
        pts += 1
    if pts == 0 and any(a > 0 for _e, a, _m, _x in effects):
        pts = 1    # another aura: a curse, a buff of the boss
    if pts == 0:
        return 0   # a visual, a trigger, a script effect: nothing a player sees as an ability
    if 'ai-hp' in hows:
        pts += 2
    if 'wcl' in hows:
        pts += 1
    return pts


def pick(spells, client, limit=MAX_SPELLS):
    """The most important of a boss's spells [(spell, how)]: [(spell, icon)], at most limit."""
    seen, order, hows = set(), [], {}
    for sp, how in spells:
        hows.setdefault(sp, set()).add(how)
        if sp not in seen:
            seen.add(sp)
            order.append(sp)
    ranked, names = [], set()
    for i, sp in enumerate(order):
        s = client.get(sp)
        if not s or s['passive'] or not s['name']:
            continue
        name = s['name'].strip().lower()
        if name in FILLER_NAMES or name in names:
            continue
        pts = score(s, hows[sp]) if 'hand' not in hows[sp] else 99
        if pts <= 0:
            continue
        names.add(name)
        ranked.append((-pts, i, sp))
    ranked.sort()
    return [(sp, client[sp]['icon']) for _p, _i, sp in ranked[:limit]]


def bosses(path=CLIENT):
    """{npc: dungeon key} of every boss of the dungeons and raids (their npcs)."""
    with open(path, encoding='utf-8') as fh:
        data = json.load(fh)
    out = {}
    for key, d in (data.get('dungeons') or {}).items():
        for npc in d.get('npcs') or []:
            if npc:
                out.setdefault(int(npc), key)
    return out


def hand(path=HAND):
    """{npc: [spell, ...]} of the hand-kept file."""
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        data = json.load(fh)
    return {int(k): [int(s) for s in v.get('spells') or []] for k, v in (data.get('npcs') or {}).items()}


def build(db, client, boss_npcs, kept):
    """{npc: [(spell, icon)]} for the bosses."""
    out = {}
    for npc in sorted(boss_npcs):
        spells = [(sp, 'hand') for sp in kept.get(npc, [])]
        spells += (db or {}).get('npcs', {}).get(npc, [])
        chosen = pick(spells, client)
        if chosen:
            out[npc] = chosen
    return out


def render(spells, built, sources):
    lua_str = build_gear.lua_str
    lines = [
        '-- GENERATED by tools/build_boss_spells.py. Do not edit; rebuild instead.',
        '-- Sources: ' + ('; '.join(sources) if sources else 'none yet') + '; the WoW Forever client tables (SpellName, '
        'SpellMisc, SpellEffect) choose and check them.',
        'local _, ns = ...',
        '',
        '-- B: [NPC id] = "spell:icon spell:icon ...", the boss\'s most important spells first (at most 5), icon the',
        '-- FileDataID; name and description come from the client (C_Spell) in its language.',
        'ns.BOSS_SPELLS = {',
        f'    built = {lua_str(built)}, count = {len(spells)},',
        '    B = {',
    ]
    for npc in sorted(spells):
        lines.append(f'        [{npc}] = {lua_str(" ".join(f"{sp}:{icon}" for sp, icon in spells[npc]))},')
    lines += ['    },', '}', '']
    return lua_data.lazy('\n'.join(lines), 'BOSS_SPELLS', len(spells))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--bossdb', default=boss_db.CACHE)
    ap.add_argument('--wago', default=None)
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    if args.wago is None:
        import client_tables
        args.wago = client_tables.default_dir()
    db = boss_db.read(args.bossdb) if args.bossdb else None
    if db is None and os.path.exists(args.out) and re.search(r'count ?= ?[1-9]', open(args.out, encoding='utf-8').read()):
        # a machine without the download (build.py bossdb) keeps the spells it has rather than emptying them
        log(f'no boss spell sources in {args.bossdb}: {os.path.relpath(args.out, ROOT)} stays as it is')
        return
    client = client_spells(args.wago)
    boss_npcs = bosses()
    kept = hand()
    spells = build(db, client, boss_npcs, kept)
    sources = list((db or {}).get('sources') or [])
    if kept:
        sources.append('spells the client\'s own texts or the user name for a boss (tools/boss_spells_hand.json)')
    text = render(spells, time.strftime('%Y-%m-%d'), sources)
    old = None
    if os.path.exists(args.out):
        with open(args.out, encoding='utf-8') as fh:
            old = fh.read()
    strip = lambda t: re.sub(r'built ?= ?"[^"]*"', '', t or '')   # noqa: E731
    if old is not None and strip(old) == strip(text):
        log(f'{os.path.relpath(args.out, ROOT)} is current')
    else:
        with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
        log(f'wrote {os.path.relpath(args.out, ROOT)}')
    without = sorted(n for n in boss_npcs if n not in spells)
    log(f'  {len(spells)} of {len(boss_npcs)} bosses with spells; without: {len(without)}'
        + (' (' + ', '.join(str(n) for n in without[:20]) + (' ...' if len(without) > 20 else '') + ')' if without else ''))


if __name__ == '__main__':
    main()
