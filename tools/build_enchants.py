"""The permanent enchantments of WoW Forever for Amisia's enchant suggestions (F-128, spec
docs/specs/2026-10-31-verzauberungen.md), from the client's own tables only (D-03), never from the net.

    python tools/build_enchants.py [--wago DIR ...] [--out FILE] [--empty]

- An enchantment is a SpellItemEnchantment row a spell puts on an item for good (SpellEffect 53
  "enchant item"; 54, the temporary oils and stones, stays out: spec question 2).
- Its sources: a recipe of Enchanting or Engineering (SkillLineAbility: the spell, the skill rank), or
  an item whose use effect is the spell (ItemXItemEffect -> ItemEffect, trigger 0: armour kits, scopes,
  shield spikes, counterweights, librams). Recipe items (class 9) are no source of their own (the
  professions data names them); items the client has no name for and QA/test items fall out.
- What fits: SpellEquippedItems of the source's spell (item class, inventory types, subclasses).
  A source without such a row fits nothing and falls out.
- Its stats as the client names item stats (ItemSparse keys without ITEM_MOD_, build_bis.STAT_KEY):
  effect 5 (a stat), 4 with school 0 (armour), 2 (weapon damage: WDMG, the addon divides it by the
  weapon's speed), 3 (an equip spell: its auras through build_bis.aura_stats). Anything else (a proc,
  a use spell, a resistance) marks the enchantment as "has an effect the scoring does not count".

- fx 2: an effect that only a weapon's own strikes have (a chance on hit, damage against a kind of creature, faster
  swings, no disarm): nothing for casters and healers (strikes_only, D-269).
- Whether one can have it yet (D-269): the client's tables hold enchantments of raids Forever has not opened. availability()
  judges each source, not each enchantment (Agility +15 is there for weapons, not yet for gloves), and keeps the result
  in tools/enchant_status.json, which the build reads: what somebody saw in Forever (the own collector's sources, the vendors
  and drops of the open sources) counts most, then HAND, then the phase of WoWSims' item database.

Reads <Table>.csv or <Table>.<build>.csv from the folders given with --wago (default: the newest copy of each
table, tools/client_tables.py).
Writes Amisia_Gear/Data/EnchantData.lua (ns.ENCHANT, lazy).
"""
import argparse
import csv
import json
import os
import re
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import att_data  # noqa: E402
import build_bis  # noqa: E402
import lua_data  # noqa: E402
import modules  # noqa: E402  (where each Data/* file stands, F-228)

OUT = modules.data_file('EnchantData.lua')
STATUS = os.path.join(HERE, 'enchant_status.json')
WAGO = os.path.expanduser('~/addons/_wago')

REQUIRED = ['SpellEffect', 'SpellItemEnchantment', 'SpellEquippedItems', 'SkillLineAbility', 'ItemEffect',
            'ItemXItemEffect', 'Item', 'ItemSparse']

OPTIONAL = ['SpellAuraOptions']

EFFECT_ENCHANT_ITEM = 53
TRIGGER_USE = 0
SKILLS = {333: 'enchanting', 202: 'engineering'}
ITEM_CLASS_RECIPE = 9
# enchantment effect types (SpellItemEnchantment.Effect_n)
E_NONE, E_COMBAT_SPELL, E_DAMAGE, E_EQUIP_SPELL, E_RESISTANCE, E_STAT = 0, 1, 2, 3, 4, 5
# InventoryType -> the equip location the client names (C_Item.GetItemInfoInstant, without INVTYPE_)
INVTYPE = {1: 'HEAD', 2: 'NECK', 3: 'SHOULDER', 4: 'BODY', 5: 'CHEST', 6: 'WAIST', 7: 'LEGS', 8: 'FEET', 9: 'WRIST',
           10: 'HAND', 11: 'FINGER', 12: 'TRINKET', 13: 'WEAPON', 14: 'SHIELD', 15: 'RANGED', 16: 'CLOAK',
           17: '2HWEAPON', 19: 'TABARD', 20: 'ROBE', 21: 'WEAPONMAINHAND', 22: 'WEAPONOFFHAND', 23: 'HOLDABLE',
           25: 'THROWN', 26: 'RANGEDRIGHT', 28: 'RELIC'}
TEST_NAME = re.compile(r'^(QA|TEST|Test|\[PH\])|Deprecated|DEPRECATED|\bOLD\b|zzOLD', re.I)


def num(v, default=0):
    try:
        f = float(v)
    except (TypeError, ValueError):
        return default
    return int(f) if f == int(f) else f


def find_table(dirs, table):
    for d in dirs:
        path = att_data.wago_csv(d, table)
        if path:
            return path
    return None


def read_table(dirs, table):
    path = find_table(dirs, table)
    if not path:
        return None
    with open(path, encoding='utf-8-sig', newline='') as fh:
        return list(csv.DictReader(fh))


def build_of(dirs):
    m = re.search(r'\.(\d+(?:\.\d+)+)\.csv$', find_table(dirs, 'SpellItemEnchantment') or '')
    return m.group(1) if m else ''


def load_client(dirs):
    missing = [t for t in REQUIRED if not find_table(dirs, t)]
    if missing:
        raise SystemExit('build_enchants: client tables missing in %s: %s (export them with '
                         'tools/export_db2.ps1 -Tables %s)' % (', '.join(dirs), ', '.join(missing), ','.join(missing)))
    # SpellAuraOptions (what a proc answers to) only where it is there: without it a proc counts for everyone
    return {t: read_table(dirs, t) for t in REQUIRED + [o for o in OPTIONAL if find_table(dirs, o)]}


def bits(mask, names=None):
    """The set bits of mask as a sorted list (of names when given)."""
    out = []
    mask = num(mask)
    if mask <= 0:
        return out
    for i in range(32):
        if mask & (1 << i):
            out.append(names.get(i) if names is not None else i)
    return [x for x in out if x is not None]


# auras only a weapon's own strikes have: damage against a kind of creature, melee and ranged speed, no disarm
STRIKE_AURAS = {59, 77, 319}
AURA_PROC = 42
PROC_MELEE = 0x4 | 0x10          # the wearer's melee swings and melee abilities (SpellAuraOptions.ProcTypeMask_0)


def strikes_only(row, spell_effects, proc_masks):
    """Whether everything the scoring does not count needs the weapon to strike: an effect on hit (type 1), or an equip spell
    with only STRIKE_AURAS or a proc on the wearer's melee attacks. A spell the tables do not know says nothing."""
    found = False
    for i in range(3):
        effect, arg = num(row.get(f'Effect_{i}')), num(row.get(f'EffectArg_{i}'))
        if effect == E_NONE:
            continue
        if effect == E_COMBAT_SPELL:
            found = True
        elif effect == E_EQUIP_SPELL:
            auras = [e[1] for e in spell_effects.get(arg, []) if e[0] == 6]
            if not auras:
                continue
            mask = proc_masks.get(arg, 0)
            if not all(a in STRIKE_AURAS or a == AURA_PROC and mask and not mask & ~PROC_MELEE for a in auras):
                return False
            found = True
        else:
            return False
    return found


def enchant_stats(row, spell_effects):
    """({client key: value}, fx): the stats of an enchantment and whether it has more than the
    scoring counts."""
    stats, fx = {}, False

    def add(key, v):
        v = num(v)
        if v:
            stats[key] = stats.get(key, 0) + v
    for i in range(3):
        effect, points, arg = num(row.get(f'Effect_{i}')), num(row.get(f'EffectPointsMin_{i}')), num(row.get(f'EffectArg_{i}'))
        if effect == E_NONE:
            continue
        if effect == E_STAT and arg in build_bis.STAT_KEY and build_bis.STAT_KEY[arg] not in build_bis.SC_UNSCORED:
            add(build_bis.STAT_KEY[arg], points)
        elif effect == E_STAT and arg == 50:
            add('RESISTANCE0_NAME', points)
        elif effect == E_RESISTANCE and arg == 0:
            add('RESISTANCE0_NAME', points)
        elif effect == E_DAMAGE:
            add('WDMG', points)
        elif effect == E_EQUIP_SPELL and arg in spell_effects:
            got, rest = build_bis.aura_stats(spell_effects[arg])
            for k, v in got.items():
                add(k, v)
            fx = fx or rest or not got
        else:
            fx = True
    return stats, fx


def build(dirs):
    t = load_client(dirs)
    spell_effects, enchant_of = {}, {}
    for r in t['SpellEffect']:
        sp = num(r.get('SpellID'))
        spell_effects.setdefault(sp, []).append((num(r.get('EffectIndex')), [
            num(r.get('Effect')), num(r.get('EffectAura')), num(r.get('EffectBasePointsF')), num(r.get('EffectMiscValue_0'))]))
        if num(r.get('Effect')) == EFFECT_ENCHANT_ITEM and num(r.get('EffectMiscValue_0')) > 0:
            enchant_of.setdefault(sp, num(r.get('EffectMiscValue_0')))
    spell_effects = {sp: [e for _, e in sorted(v, key=lambda x: x[0])] for sp, v in spell_effects.items()}
    fits = {}
    for r in t['SpellEquippedItems']:
        sp = num(r.get('SpellID'))
        cls = num(r.get('EquippedItemClass'), -1)
        if sp in enchant_of and cls in (2, 4):
            fits[sp] = (cls, bits(r.get('EquippedItemInvTypes'), INVTYPE), bits(r.get('EquippedItemSubclass')))
    sparse = {num(r['ID']): r for r in t['ItemSparse']}
    item_class = {num(r['ID']): num(r.get('ClassID'), -1) for r in t['Item']}
    effects = {num(r['ID']): (num(r.get('TriggerType')), num(r.get('SpellID'))) for r in t['ItemEffect']}

    sources = []
    for r in t['SkillLineAbility']:
        sp, skill = num(r.get('Spell')), num(r.get('SkillLine'))
        if skill in SKILLS and sp in enchant_of and sp in fits:
            sources.append({'kind': 'r', 'id': sp, 'enchant': enchant_of[sp], 'skill': skill,
                            'level': num(r.get('MinSkillLineRank')), 'fits': fits[sp]})
    seen = set()
    for r in sorted(t['ItemXItemEffect'], key=lambda x: num(x['ID'])):
        item = num(r.get('ItemID'))
        trig, sp = effects.get(num(r.get('ItemEffectID')), (None, 0))
        if trig != TRIGGER_USE or sp not in enchant_of or sp not in fits or item in seen:
            continue
        s = sparse.get(item)
        name = (s or {}).get('Display_lang') or ''
        if not name or TEST_NAME.search(name) or item_class.get(item) == ITEM_CLASS_RECIPE:
            continue
        seen.add(item)
        sources.append({'kind': 'i', 'id': item, 'enchant': enchant_of[sp], 'skill': 0,
                        'level': num(s.get('RequiredLevel')), 'fits': fits[sp]})
    sources.sort(key=lambda x: (x['enchant'], x['kind'], x['id']))

    rows = {num(r['ID']): r for r in t['SpellItemEnchantment']}
    masks = {num(r.get('SpellID')): num(r.get('ProcTypeMask_0')) for r in t.get('SpellAuraOptions') or ()}
    enchants = {}
    for src in sources:
        e = src['enchant']
        if e in enchants or e not in rows:
            continue
        stats, fx = enchant_stats(rows[e], spell_effects)
        if fx and src['fits'][0] == 2 and strikes_only(rows[e], spell_effects, masks):
            fx = 2
        enchants[e] = {'stats': stats, 'fx': fx, 'name': rows[e].get('Name_lang') or '',
                       'ilvl': num(rows[e].get('ItemLevelMin'))}
    sources = [s for s in sources if s['enchant'] in enchants]
    return {'build': build_of(dirs), 'enchants': enchants, 'sources': sources}


# What no list gets right, each with its reason; somebody seeing it in Forever overrules it. (kind, id): why
HAND = {
    ('r', 23803): 'Mighty Spirit: WoWSims has it at the Thorium Brotherhood vendor, AllTheThings as unreleased; nobody saw it sold',
    ('r', 23804): 'Mighty Intellect: as Mighty Spirit',
    ('i', 212568): 'Wolfshead Trophy: left over from another version, no source names it',
    ('r', 1226210): 'left over from another version, no source names it',
    ('r', 1226211): 'left over from another version, no source names it',
    ('r', 1226212): 'left over from another version, no source names it',
}


def seen_in_forever():
    """{item: who saw it}: the own collector's sources (tools/scan_archive.json), the vendors, drops and other sources players
    recorded in Forever (D-201). A Classic list or a client table is no sighting."""
    import build_scan_archive
    import open_drops
    import open_world
    out = {}
    for item, texts in (build_scan_archive.load(build_scan_archive.ARCHIVE).get('sources') or {}).items():
        if texts:
            out.setdefault(int(item), 'own collector: ' + str(texts[0] if isinstance(texts, list) else texts))
    for npc, v in open_world.vendor_offers().items():
        for item in v['items']:
            out.setdefault(item, f"vendor {v.get('name') or npc}")
    for npc, row in (open_drops.load().get('OC') or {}).items():
        for item in row.get('it') or ():
            out.setdefault(int(item), f'drop of NPC {npc}')
    for item, recs in open_world.foreverdb_items().items():
        out.setdefault(item, 'ForeverDB: ' + recs[0]['k'])
    return out


def availability(sources, sim, seen):
    """{'r:<spell>' or 'i:<item>': why} of the sources one cannot have yet. sim: the enchants of WoWSims' item database (effectId,
    applySpellIds, itemId, recipeItemIds, phase; phase 1 is in the game now), seen: seen_in_forever(). The scroll of a recipe
    (an item with the same enchantment and the same fits) goes with its recipe."""
    by_spell, by_item = {}, {}
    for e in sim:
        for sp in e.get('applySpellIds') or ():
            by_spell.setdefault((e['effectId'], sp), []).append(e)
        if e.get('itemId'):
            by_item.setdefault(e['itemId'], []).append(e)
    recipes = {}
    for s in sources:
        if s['kind'] == 'r':
            recipes.setdefault((s['enchant'], str(s['fits'])), []).append(s)

    def judge(kind, sid, ench):
        entries = by_spell.get((ench, sid), []) if kind == 'r' else by_item.get(sid, [])
        items = {i for e in entries for i in e.get('recipeItemIds') or ()} | ({sid} if kind == 'i' else set())
        if any(i in seen for i in items):
            return None
        if (kind, sid) in HAND:
            return HAND[(kind, sid)]
        if entries and all((e.get('phase') or 1) > 1 for e in entries):
            return 'a later phase (WoWSims)'
        return None
    out = {}
    for s in sources:
        twins = recipes.get((s['enchant'], str(s['fits'])), []) if s['kind'] == 'i' and s['id'] not in by_item else []
        if twins:
            whys = [judge('r', r['id'], r['enchant']) for r in twins]
            why = whys[0] if all(whys) else None
        else:
            why = judge(s['kind'], s['id'], s['enchant'])
        if why:
            out[f"{s['kind']}:{s['id']}"] = why
    return out


def load_status(path=STATUS):
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            return json.load(fh).get('later') or {}
    return {}


def save_status(later, path=STATUS):
    def key(k):
        return k[0], int(k[2:])
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'_doc': 'Enchantments one cannot have yet, by source (r: the recipe\'s spell, i: the item); written by '
                           'tools/build_enchants.py (availability, D-269)',
                   'later': {k: later[k] for k in sorted(later, key=key)}}, fh, indent=1, ensure_ascii=False)
        fh.write('\n')


def empty_data():
    return {'build': '', 'enchants': {}, 'sources': []}


# ---------------------------------------------------------------- output
def lua_str(s):
    return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'


def stats_text(stats):
    return ';'.join(f'{k}={v:g}' for k, v in sorted(stats.items()))


def render_lua(data, built=None, later=None):
    later = load_status() if later is None else later
    L = [
        '-- Generated by tools/build_enchants.py from the WoW Forever client tables (build %s): SpellEffect,' % (data['build'] or '?'),
        '-- SpellItemEnchantment, SpellEquippedItems, SkillLineAbility, ItemEffect, ItemXItemEffect, Item,',
        '-- ItemSparse. Do not edit; rebuild instead.',
        '-- E: [enchantment] = "stats|fx|item level|English name": stats as the client names item stats',
        '-- ("AGILITY=3;STAMINA=2", WDMG weapon damage), fx 1 when it does more than the scoring counts',
        '-- (2: only when the weapon strikes, nothing for casters and healers),',
        '-- item level the lowest the enchanted item may have (0: any).',
        '-- S: "kind:id:enchantment:skill:level:item class:equip locations:subclasses": kind r a recipe',
        '-- (id the spell, skill its skill line, level the skill rank) or i an item (id the item, level the',
        '-- level it needs); what fits: item class (2 weapon, 4 armour), INVTYPE_ names, subclass numbers',
        '-- (empty: any); a ninth field 1: one cannot have it yet (phase, WoWSims for WoW Forever, MIT; see',
        '-- LICENSES/WoWSims-MIT.txt; what somebody saw in Forever overrules it, tools/enchant_status.json).',
        'local _, ns = ...',
        '',
        'ns.ENCHANT = {',
        '    build = %s, built = %s,' % (lua_str(data['build']), lua_str(built or time.strftime('%Y-%m-%d'))),
        '    E = {',
    ]
    for e in sorted(data['enchants']):
        d = data['enchants'][e]
        L.append('        [%d] = %s,' % (e, lua_str('%s|%d|%d|%s' % (stats_text(d['stats']), int(d['fx']), d['ilvl'],
                                                                     d['name'].replace('|', '/')))))
    L += ['    },', '    S = {']
    for s in data['sources']:
        cls, inv, sub = s['fits']
        L.append('        %s,' % lua_str('%s:%d:%d:%d:%d:%d:%s:%s' % (s['kind'], s['id'], s['enchant'], s['skill'], s['level'],
                                                                     cls, ','.join(inv), ','.join(str(x) for x in sub))
                                         + (':1' if f"{s['kind']}:{s['id']}" in later else '')))
    L += ['    },', '}', '']
    return lua_data.lazy('\n'.join(L), 'ENCHANT', len(data['sources']))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--wago', action='append', default=None, help='client tables (default: the newest copy of each table, tools/client_tables.py); may repeat')
    ap.add_argument('--empty', action='store_true', help='write the file without data')
    ap.add_argument('--out', default=OUT)
    ap.add_argument('--wowsims', default=None, help='the WoWSims download (default ~/addons/_cache/wowsims)')
    args = ap.parse_args(argv)
    if args.empty:
        data = empty_data()
    else:
        if not args.wago:
            import client_tables
            args.wago = [client_tables.default_dir()]
        data = build([os.path.expanduser(d) for d in args.wago])
        import wowsims_weights
        sim = wowsims_weights.load_enchants(args.wowsims)
        if sim is None:
            print('build_enchants: no WoWSims item database, tools/enchant_status.json stays (build.py wowsims)')
        else:
            save_status(availability(data['sources'], sim, seen_in_forever()))
    with open(args.out, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(render_lua(data))
    kinds = {k: sum(1 for s in data['sources'] if s['kind'] == k) for k in ('r', 'i')}
    print(f"build_enchants: {len(data['enchants'])} enchantments, {kinds['r']} recipes, {kinds['i']} items "
          f"-> {os.path.relpath(args.out, ROOT)}")
    return 0


if __name__ == '__main__':
    sys.exit(main())
