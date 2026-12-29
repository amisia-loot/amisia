"""Builds Amisia_Gear/Data/ProfessionData.lua (WoW Forever): every recipe of every profession for the
addon's professions page - what it makes, its difficulty, how it is learned (trainer, with the
profession, a recipe item and where that item comes from), the reagents when the client table is
there, Forever's camp objects and Merchant's Favor. Runs without a WoW install (on the N100).

    python tools/build_professions.py [--wago DIR] [--att DIR] [--scan-archive FILE] [--sv FILE...] [--trainers FILE]
                                      [--out FILE] [--empty]

Inputs:

- Client tables (CSV, wago.tools format, `<Table>.<build>.csv`; tools/export_db2.ps1 exports them on
  the PC, Syncthing brings them to ~/addons/_wago; or wago.tools' CSV exports; the newest copy of each
  table, tools/client_tables.py): SkillLineAbility (recipe -> profession,
  difficulty), SpellEffect (the item a recipe makes, enchants, camp placement), ItemSparse,
  ItemXItemEffect and ItemEffect (recipe item -> recipe, required rank and reputation, camp objects,
  certifications, writs), SpellName and Spell (only to recognise camp objects and writs; no text
  goes into the file), SpellReagents (optional: reagents; without it the addon asks the client),
  SpellCooldowns (optional: the recipes with a cooldown, CD; without it tools/prof_cooldowns.json),
  SpellCategories (optional: the cooldown category of CD, F-232), Faction (optional: the names of the reputations, F-367).
  SkillLineAbility falls back to the copy AllTheThings ships (.config/.wago).
- AllTheThings' Forever data (MIT, see tools/att_data.py and Amisia/LICENSES/):
  .config/structures/*.lua (trainer recipes per tier, the specialisations' recipes, Merchant's Favor
  recipes with price and standing per faction), profession db/*.lua (recipe item -> recipe), and the zone and dungeon files
  through att_data.load() (vendors, drops, quests of the recipe items; the quests that teach a recipe
  themselves, recipe() or r() in a quest, with their learnedAt (R's Q<quest>, F-051); the favor vendors; the
  vendors of reagents and recipe items for the price list V), and the ids of .config/exports/ItemDB.lua.
- Every ItemSparse build on disk (only the ids): a recipe item the client links to its recipe
  (ItemXItemEffect) that no build has a row for and AllTheThings' ItemDB does not know is a phantom
  (7994 for Orcish War Leggings); its link is left out, unless the recipe would then have no source
  at all in a skill line without a trainer list (the addon would take it for a trainer's).
- The scan archive (tools/scan_archive.json, the item collector's notes): the merchants the players
  saw selling a reagent or recipe item ("Haendler: Name [npc]"), for V beside AllTheThings, which
  lists only collectible vendor goods (no thread, dyes or vials).
- The trainers the addon read in the game (AmisiaDB.trainers, F-155, D-86), joined from the
  SavedVariables into tools/trainer_archive.json (kept for good; the addon drops a reading the data
  holds, TD): the real learn rank of each recipe a trainer teaches, the trainer (N<npc>), the
  learning cost (L).
- Merchant's Favor beyond the recipes (F-345, D-254): the Waylaid Crates (the client's item, its use
  spell's description names the bundles, $M<n> Name, and the spell's effect n-1 their count; AllTheThings'
  expansion features/waylaid crates.lua the sealed crate, its favor and where it is turned in, and the
  one-time quests of the trade camp), the Craftsman's Writs (AllTheThings' craftsman's writs.lua: quest,
  writ item, the item asked, customer and place, rank; the reputation a character saw it give,
  AmisiaDB.prof.writRep joined from the SavedVariables into tools/writ_rep.json), the trade factions (the
  client's tabards), and the specialisations (tools/prof_specs.json: only ids; quests, givers, places, levels
  and what to bring from AllTheThings).

Names are not written for recipes and items: the addon asks the client (German). Only NPC and quest
names (English, from AllTheThings' comments) go in, for sources the client cannot name; a quest with
its level, faction, giver and start.
Recipes in the Season of Discovery number range (spells 400000-999999) that AllTheThings does not
list for Forever are left out.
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
import build_scan  # noqa: E402  (parse_note: the collector's merchant notes)
import build_scan_archive  # noqa: E402  (the scan archive: those notes for good)
import lua_data  # noqa: E402  (the lazy form of the data file)
import modules  # noqa: E402  (where each Data/* file stands, F-228)
import open_raidloot  # noqa: E402  (the raids' loot tables, LootReserve)

OUT = modules.data_file('ProfessionData.lua')
TRAINERS = os.path.join(HERE, 'trainer_archive.json')
MAX_TRAINER_TOKENS = 3   # trainers per recipe (N), the newest readings first
WAGO = os.path.expanduser('~/addons/_wago')
ATT_CACHE = att_data.ATT_CACHE

# Skill lines in display order: the crafting professions, the secondary ones, gathering, poisons.
PROFESSIONS = [(171, 'alchemy'), (164, 'blacksmithing'), (333, 'enchanting'), (202, 'engineering'),
               (165, 'leatherworking'), (197, 'tailoring'), (185, 'cooking'), (129, 'firstaid'),
               (356, 'fishing'), (182, 'herbalism'), (186, 'mining'), (393, 'skinning'), (40, 'poisons')]
SKILL_OF = {k: s for s, k in PROFESSIONS}
# AllTheThings' constant names of the professions (structures files, favor vendors)
ATT_PROF = {'ALCHEMY': 171, 'BLACKSMITHING': 164, 'ENCHANTING': 333, 'ENGINEERING': 202,
            'LEATHERWORKING': 165, 'TAILORING': 197, 'COOKING': 185, 'FIRST_AID': 129, 'FISHING': 356,
            'HERBALISM': 182, 'MINING': 186, 'SKINNING': 393, 'POISONS': 40}
TIERS = {'APPRENTICE': 1, 'JOURNEYMAN': 2, 'EXPERT': 3, 'ARTISAN': 4}
# the structures blocks of a specialisation: only its trainer teaches them, and only to a character
# who chose it (token S, never a plain trainer recipe of the route)
SPEC_BLOCKS = {'WEAPONSMITHING', 'ARMORSMITHING', 'GNOMISH_ENGINEERING', 'GOBLIN_ENGINEERING', 'DRAGONSCALE',
               'ELEMENTAL', 'TRIBAL'}
# a spell cooldown from this long on (SpellCooldowns, milliseconds) marks a recipe that cannot be
# repeated for skill points (transmutes, Mooncloth): CD
COOLDOWN_MIN_MS = 10 * 60 * 1000
# a recipe item the client marks as replaced
OLD_ITEM = re.compile(r'\bOLD$')
HOUR_MS = 3600 * 1000
COOLDOWNS = os.path.join(HERE, 'prof_cooldowns.json')
SPECS = os.path.join(HERE, 'prof_specs.json')          # the specialisations, only ids (F-345)
WRIT_REP = os.path.join(HERE, 'writ_rep.json')         # the reputation a writ gave, seen in the game (F-345)
STATUS = os.path.join(HERE, 'prof_status.json')         # the recipes one cannot have yet (later_recipes, F-367)
# spells with a cooldown that are no recipe but belong on the cooldown tab, by their English name (F-258):
# Forever's legacy talent of the professions; only the spell of that name with a cooldown of an hour or more
SELF_COOLDOWN_NAMES = ('Dedicated Study',)
STANDING = {'Hated': 1, 'Hostile': 2, 'Unfriendly': 3, 'Neutral': 4, 'Friendly': 5, 'Honored': 6,
            'Revered': 7, 'Exalted': 8}
FAVOR_CURRENCY = 3402
SOD_RANGE = (400000, 1000000)
EFFECT_CREATE, EFFECT_ENCHANT, EFFECT_LEARN_TRIGGER = '24', '53', '6'
CAMP_TEXT = re.compile(r'(Campfire|Cooking Fire) nearby|placement of up to', re.I)
OVER = re.compile(r'May be placed over an? ([^.]+?) to replace it', re.I)
WRIT = re.compile(r"^Craftsman's Writ: (.+)$")
CERT = re.compile(r'^(.+) Certification$')
# F-345: the Waylaid Crates ("Waylaid Crate: Earthly Expert Herbs"), the bundles their use spell names
CRATE_NAME = re.compile(r'^Waylaid Crate: .*?\b(Apprentice|Journeyman|Expert|Artisan)\b')
BUNDLE = re.compile(r'\$M(\d+)\s+([^\n|$]+)')
TIER_WORD = {'Apprentice': 1, 'Journeyman': 2, 'Expert': 3, 'Artisan': 4}
# the trade factions by their tabards' names in the client (MinFactionID of "<name> Tabard")
TRADE_FACTION_NAMES = {'A': 'Azeroth Commerce Authority', 'H': 'Durotar Supply and Logistics'}
MAX_BUNDLES = 8
MAX_SOURCES = 6     # sources per recipe item
MAX_QUESTS = 12     # quests per recipe a quest teaches itself (Q<quest> in R; Camping 101: one per start zone)
RAID_CREDIT = open_raidloot.CREDIT
SOURCE_ORDER = {'F': 0, 'V': 1, 'Q': 2, 'D': 3, 'K': 4, 'Z': 4, 'W': 5}
OPEN_DROPS = 3             # drops of a recipe item only the open sources place (F-367)
MAX_VENDORS = 6     # vendors per item of the price list V
MAX_REAGENT_SOURCES = 6   # sources per reagent in RS (besides V and the recipes that make it)
MAX_GATHER_MAPS = 8       # zones of a gathered reagent in RS
GATHER_SKILL = {'herbalism': 182, 'mining': 186, 'skinning': 393, 'fishing': 356}


def log(*a):
    print(*a, file=sys.stderr)


def _int(v, default=0):
    try:
        return int(float(v))
    except (TypeError, ValueError):
        return default


def _rows(table, dirs):
    return list(att_data.wago_rows(table, *[d for d in dirs if d]))


def _build_of(dirs):
    for d in dirs:
        path = att_data.wago_csv(d, 'ItemSparse') if d else None
        if path:
            m = re.search(r'\.(\d+(?:\.\d+)+)\.csv$', path)
            return m.group(1) if m else ''
    return ''


# ---------------------------------------------------------------- client tables
def read_client(*dirs, att=None):
    """The client tables of the first folder that has each (the user's export first). att: an
    AllTheThings download whose .config/.wago copy of SkillLineAbility serves when no folder has
    one. Returns the parts combine() needs."""
    dirs = [d for d in dirs if d]
    sla_dirs = dirs + ([os.path.join(att, '.config', '.wago')] if att else [])
    out = {'client': _build_of(dirs), 'sla': {}, 'create': {}, 'enchant': set(), 'teach': {}, 'use': {},
           'items': {}, 'names': {}, 'desc': {}, 'reagents': {}, 'spellEffects': {}, 'reagentTable': False,
           'cooldowns': {}, 'cooldownTable': False, 'categories': {}, 'focus': {}, 'focusNames': {}, 'factions': {}}
    for r in _rows('SkillLineAbility', sla_dirs):
        sl, sp = _int(r.get('SkillLine')), _int(r.get('Spell'))
        if sl and sp and (sl, sp) not in out['sla']:
            out['sla'][(sl, sp)] = {'min': _int(r.get('MinSkillLineRank'), 1), 'acquire': _int(r.get('AcquireMethod')),
                                    'yellow': _int(r.get('TrivialSkillLineRankLow')),
                                    'grey': _int(r.get('TrivialSkillLineRankHigh'))}
    for r in _rows('SpellEffect', dirs):
        sp, eff = _int(r.get('SpellID')), str(r.get('Effect') or '')
        out['spellEffects'].setdefault(sp, []).append(r)
        if eff == EFFECT_CREATE and _int(r.get('EffectItemType')) and sp not in out['create']:
            out['create'][sp] = (_int(r.get('EffectItemType')), max(1, _int(r.get('EffectBasePointsF'))))
        elif eff == EFFECT_ENCHANT:
            out['enchant'].add(sp)
    effects = {r['ID']: r for r in _rows('ItemEffect', dirs)}
    for r in _rows('ItemXItemEffect', dirs):
        e = effects.get(r.get('ItemEffectID'))
        if not e:
            continue
        item, sp = _int(r.get('ItemID')), _int(e.get('SpellID'))
        if str(e.get('TriggerType')) == EFFECT_LEARN_TRIGGER:
            out['teach'].setdefault(item, sp)
        elif str(e.get('TriggerType')) == '0':
            out['use'].setdefault(item, sp)
    for r in _rows('ItemSparse', dirs):
        out['items'].setdefault(_int(r.get('ID')), {'name': r.get('Display_lang') or '', 'skill': _int(r.get('RequiredSkill')),
                                           'rank': _int(r.get('RequiredSkillRank')), 'faction': _int(r.get('MinFactionID')),
                                           'standing': _int(r.get('MinReputation')),
                                           # BuyPrice is what VendorStackCount of it cost at a vendor
                                           'buy': _int(r.get('BuyPrice')), 'stack': _int(r.get('VendorStackCount'), 1),
                                           # what a vendor pays for one (the route's estimate, S)
                                           'sell': _int(r.get('SellPrice')),
                                           # 1: bound when picked up (F-242)
                                           'bond': _int(r.get('Bonding')),
                                           # F-345: a writ's level and quest
                                           'level': _int(r.get('RequiredLevel')), 'quest': _int(r.get('StartQuestID'))})
    for r in _rows('SpellName', dirs):
        out['names'].setdefault(_int(r.get('ID')), r.get('Name_lang') or '')
    for r in _rows('Spell', dirs):
        out['desc'].setdefault(_int(r.get('ID')), r.get('Description_lang') or '')
    for r in _rows('SpellReagents', dirs):
        out['reagentTable'] = True
        sp, got = _int(r.get('SpellID')), []
        for i in range(8):
            item, n = _int(r.get(f'Reagent_{i}')), _int(r.get(f'ReagentCount_{i}'))
            if item > 0 and n > 0:
                got.append((item, n))
        if sp and got and sp not in out['reagents']:
            out['reagents'][sp] = got
    for r in _rows('SpellCooldowns', dirs):
        out['cooldownTable'] = True
        ms, sp = max(_int(r.get('RecoveryTime')), _int(r.get('CategoryRecoveryTime'))), _int(r.get('SpellID'))
        if ms >= COOLDOWN_MIN_MS and ms > out['cooldowns'].get(sp, 0):
            out['cooldowns'][sp] = ms
    # the cooldown category a recipe shares with others (all transmutes: 310; 0 none)
    for r in _rows('SpellCategories', dirs):
        sp, cat = _int(r.get('SpellID')), _int(r.get('Category'))
        if sp and cat and sp not in out['categories']:
            out['categories'][sp] = cat
    # the place a spell needs (F-366): the client's spell focus, without those every city has
    for r in _rows('SpellCastingRequirements', dirs):
        sp, focus = _int(r.get('SpellID')), _int(r.get('RequiresSpellFocus'))
        if sp and focus and focus not in CITY_FOCUS:
            out['focus'].setdefault(sp, focus)
    german = names_de('SpellFocusObject', dirs)
    for r in _rows('SpellFocusObject', dirs):
        focus, name = _int(r.get('ID')), (r.get('Name_lang') or '').strip()
        if focus and name:
            out['focusNames'].setdefault(focus, (name, german.get(focus) or name))
    # the factions whose reputation a recipe item asks for (F-367)
    german = names_de('Faction', dirs)
    for r in _rows('Faction', dirs):
        fac, name = _int(r.get('ID')), (r.get('Name_lang') or '').strip()
        if fac and name:
            out['factions'].setdefault(fac, (name, german.get(fac) or name))
    return out


# the spell focuses a city has: anvil, forge, cooking fire. Every other one is a camp object to put up or stands somewhere in the world
CITY_FOCUS = (1, 3, 4)


def names_de(table, dirs):
    """{id: German name} of <table>.<build>.deDE.csv (`build.py tables --tables <table> --locale deDE`; SpellFocusObject, Faction), the newest one
    beside the client tables or in the folder of wago.tools' tables; {} without one (then the English name stands for both)."""
    import client_tables
    pat = re.compile(r'^' + table + r'\.(\d+(?:\.\d+)*)\.deDE\.csv$')
    for d in list(dirs) + [client_tables.FETCHED]:
        if not d or not os.path.isdir(d):
            continue
        found = sorted((tuple(int(x) for x in m.group(1).split('.')), n) for n in os.listdir(d) for m in [pat.match(n)] if m)
        if found:
            with open(os.path.join(d, found[-1][1]), encoding='utf-8-sig', newline='') as fh:
                return {_int(r.get('ID')): (r.get('Name_lang') or '').strip() for r in csv.DictReader(fh)}
    return {}


def cooldown_value(category, ms):
    """CD's value of a recipe: "<category>:<hours>" (category 0 none; hours rounded, 0 under half an hour)."""
    return f'{int(category or 0)}:{int(round((ms or 0) / HOUR_MS))}'


def read_cooldown_file(path=COOLDOWNS):
    """The hand-kept recipe spells with a cooldown (tools/prof_cooldowns.json, "spells": {spell:
    "<category>:<hours>"}, CD's form): the fallback while the client table SpellCooldowns is not
    exported. A plain list of spells counts as "0:0" (a cooldown of unknown length: no route step,
    not on the cooldown tab)."""
    if not path or not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        spells = json.load(fh).get('spells', {})
    if isinstance(spells, list):
        return {int(x): '0:0' for x in spells}
    return {int(k): str(v) for k, v in spells.items()}


# ---------------------------------------------------------------- AllTheThings
_STRUCT_BLOCK = re.compile(r'^\t([A-Z_]+)\s*=')
_RECIPE = re.compile(r'\br\((\d+)')
_ITEM = re.compile(r'\bi\((\d+)')
_COST = re.compile(r'MERCHANTS_FAVOR\s*,\s*(\d+)')
_STANDING = re.compile(r'\{\s*--\s*([A-Z][a-z]+)\s*$')
_PROFDB = re.compile(r'\bi\((\d+),\s*(\d+)\)')
_NPC_OPEN = re.compile(r'\bn\((\d+),\s*\{')
_RACES = re.compile(r'\braces\s*=\s*(ALLIANCE|HORDE)_ONLY')
_FAVOR_VENDOR = re.compile(r'\bn\((\d+),\s*\{[^\n]*\n(?:(?!\bn\(\d)[^\n]*\n){0,8}?[^\n]*?\b([A-Z_]+)_RECIPES\.MERCHANTS_FAVOR_RECIPES_(HORDE|ALLIANCE)')


def _read(path):
    with open(path, encoding='utf-8-sig') as fh:
        return att_data.preprocess(fh.read())


def read_structures(base):
    """(trainer {spell: tier 0-4}, favor {item: [(price, standing, 'A'|'H')]}, spec {spell}, blocks {block:
    [spell]} of the specialisations' lists, F-345) from the
    structures files: the trainer lists by tier (other lists, as the master trainers' Shadoweave or
    First Aid's apprentice-journeyman list, tier 0), a specialisation's list (SPEC_BLOCKS) as spec,
    the Merchant's Favor lists by faction and standing. A recipe removed before Forever and the
    profession rank spells (with a "rank" field) are left out."""
    trainer, favor, spec, blocks = {}, {}, set(), {}
    folder = os.path.join(base, '.config', 'structures')
    if not os.path.isdir(folder):
        return trainer, favor, spec, blocks
    for name in sorted(os.listdir(folder)):
        if not name.endswith('.lua'):
            continue
        block, fac, standing, item, rank_open = None, None, 4, None, None
        for line in _read(os.path.join(folder, name)).split('\n'):
            m = _STRUCT_BLOCK.match(line)
            if m:
                block = m.group(1)
                fac = 'H' if block.endswith('_HORDE') else 'A' if block.endswith('_ALLIANCE') else None
                standing, item, rank_open = 4, None, None
            if block is None:
                continue
            if fac:
                s = _STANDING.search(line)
                if s and s.group(1) in STANDING:
                    standing = STANDING[s.group(1)]
                i = _ITEM.search(line)
                if i:
                    item = int(i.group(1))
                c = _COST.search(line)
                if c and item:
                    entry = (int(c.group(1)), standing, fac)
                    if entry not in favor.setdefault(item, []):
                        favor[item].append(entry)
                continue
            r = _RECIPE.search(line)
            if r:
                spell = int(r.group(1))
                if 'REMOVED' in line or 'DELETED' in line:
                    continue
                # a table opened on this line and not closed: its fields follow ("rank" marks the
                # profession's rank spell)
                code = line.split('--', 1)[0]
                rank_open = spell if '{' in code and '}' not in code else None
                if block in SPEC_BLOCKS:
                    spec.add(spell)
                    if spell not in blocks.setdefault(block, []):
                        blocks[block].append(spell)
                else:
                    trainer.setdefault(spell, TIERS.get(block, 0))
            elif rank_open and '["rank"]' in line:
                trainer.pop(rank_open, None)
                spec.discard(rank_open)
                for lst in blocks.values():
                    if rank_open in lst:
                        lst.remove(rank_open)
                rank_open = None
    return trainer, favor, spec, blocks


# ---------------------------------------------------------------- the trainers' tiers (F-412, D-313)
_SELECTOR = re.compile(r'symselector\s*=\s*SymSelector\.([A-Z_]+)')
_HEADER_SPELL = re.compile(r'header\(HEADERS\.SpellWithRank,\s*(\d+)')
_RANK_ROW = re.compile(r'\brank\s*=\s*(\d)\b')
_SELECT = re.compile(r'SymSelector\.select\("([A-Z_]+)"\)')
# the six crafts: the first word of a trainer's title is one tier above what he teaches ("Expert Alchemist"
# teaches up to Journeyman). Where the download's list says more than the title allows, the title counts
# (Lawrence Schneider, Sylvanna Forestmoon: the Classic server data agrees with the title).
CRAFTS = {171, 164, 333, 202, 165, 197}
TITLE_TIER = {'Journeyman': 1, 'Expert': 2, 'Artisan': 3, 'Master': 4}
# the rank spells of the tiers no trainer teaches and the download has no list with a rank for: a book
# (a recipe item of I) or a quest (quest_recipes) teaches them
TIER_SPELLS = {185: {3: 3413, 4: 18260}, 129: {3: 7924, 4: 10846}, 356: {3: 7732, 4: 18248}}
# a trainer the download lists without a place, inside an instance: its entrance stands for him
# (Annora, the only one who teaches Artisan Enchanting, in Uldaman: its side entrance in the Badlands)
TRAINER_PLACES = {11073: '1418:6400:4400'}


def read_tier_lists(base):
    """{selector: {'skill', 'tier', 'spell', 'rank'}} of the download's profession files: the lists a
    trainer names (ALCHEMY_ARTISAN), each with its skill line, tier, the header's spell and whether the
    list holds the rank itself (a row "rank = <tier>"). A list without it teaches recipes of that tier
    only: the cooks name COOKING_ARTISAN for one recipe and teach no rank beyond Journeyman."""
    out = {}
    folder = os.path.join(base, 'professions')
    if not os.path.isdir(folder):
        return out
    for name in sorted(os.listdir(folder)):
        if not name.endswith('.lua'):
            continue
        cur, spell = None, 0
        for line in _read(os.path.join(folder, name)).split('\n'):
            h = _HEADER_SPELL.search(line)
            if h:
                spell, cur = int(h.group(1)), None
            m = _SELECTOR.search(line)
            if m:
                prof, _, word = m.group(1).rpartition('_')
                cur = None
                if prof in ATT_PROF and word in TIERS:
                    cur = out[m.group(1)] = {'skill': ATT_PROF[prof], 'tier': TIERS[word], 'spell': spell, 'rank': False}
                continue
            r = _RANK_ROW.search(line)
            if cur and r and int(r.group(1)) == cur['tier']:
                cur['rank'] = True
    return out


def read_trainer_lists(base):
    """{npc: {selector}}: the lists each NPC of the download's data files names in its sym. An NPC's
    block ends with the first line that is not indented deeper than its opening."""
    out = {}
    for path in att_data.data_files(base):
        src = _read(path)
        if 'SymSelector.select' not in src:
            continue
        cur = None
        for line in src.split('\n'):
            body = line.lstrip('\t ')
            if not body:
                continue
            depth = len(line) - len(body)
            m = _NPC_OPEN.search(line)
            if m:
                cur = (depth, int(m.group(1)))
                continue
            if cur and depth <= cur[0]:
                cur = None
            if cur:
                for sel in _SELECT.findall(line):
                    out.setdefault(cur[1], set()).add(sel)
    return out


def trainer_tiers(trainers, lists, named, titles):
    """({skill line: {npc: highest tier taught}}, [(npc, skill line, list tier, title tier)] lowered by
    the title) for the trainers of read_att: the highest list with a rank a trainer names for that skill
    line, in the crafts never above what his title allows. A trainer of no such list has no entry."""
    out, lowered = {}, []
    for sl, ids in sorted(trainers.items()):
        for nid in ids:
            best = max([lists[s]['tier'] for s in named.get(nid, ()) if s in lists and lists[s]['skill'] == sl
                        and lists[s]['rank']] or [0])
            word = ((titles.get(nid) or '').split() or [''])[0]
            if best and sl in CRAFTS and TITLE_TIER.get(word, 9) < best:
                lowered.append((nid, sl, best, TITLE_TIER[word]))
                best = TITLE_TIER[word]
            if best:
                out.setdefault(sl, {})[nid] = best
    return out, lowered


def read_profession_db(base):
    """{recipe item: spell} of the profession db files (item 0 is a trainer line)."""
    out = {}
    folder = os.path.join(base, 'profession db')
    if not os.path.isdir(folder):
        return out
    for name in sorted(os.listdir(folder)):
        if name.endswith('.lua'):
            for a, b in _PROFDB.findall(_read(os.path.join(folder, name))):
                if int(a) > 0:
                    out.setdefault(int(a), int(b))
    return out


def read_favor_vendors(base):
    """{'A': [npc], 'H': [npc]}: the NPCs whose goods are a Merchant's Favor list."""
    out = {'A': set(), 'H': set()}
    for path in att_data.data_files(base):
        src = _read(path)
        if 'MERCHANTS_FAVOR_RECIPES_' not in src:
            continue
        for npc, _, fac in _FAVOR_VENDOR.findall(src):
            out['A' if fac == 'ALLIANCE' else 'H'].add(int(npc))
    # since AllTheThings' commit 212110ee83 (2026-12-15): the vendors in expansion features/trade logistics.lua, each
    # with its own goods priced in Merchant's Favor and its side by races
    folder = os.path.join(base, 'expansion features')
    for name in (sorted(os.listdir(folder)) if os.path.isdir(folder) else []):
        if not name.endswith('.lua'):
            continue
        src = _read(os.path.join(folder, name))
        if 'MERCHANTS_FAVOR' not in src:
            continue
        starts = [m for m in _NPC_OPEN.finditer(src)]
        for i, m in enumerate(starts):
            chunk = src[m.end():starts[i + 1].start() if i + 1 < len(starts) else len(src)]
            side = _RACES.search(chunk)
            if side and _COST.search(chunk):
                out['A' if side.group(1) == 'ALLIANCE' else 'H'].add(int(m.group(1)))
    return {k: sorted(v) for k, v in out.items()}


def read_att(base, db=None):
    """The parts of an AllTheThings download the professions need. db: att_data.load()'s result
    (read when not given)."""
    if not base or not os.path.isdir(base):
        return empty_att()
    if db is None:
        db = att_data.load(base, items=False)
    trainer, favor, spec, spec_blocks = read_structures(base)
    sources = {}

    def add(item, token):
        lst = sources.setdefault(item, [])
        if token not in lst:
            lst.append(token)
    other_cost = db.get('sold_cost') or {}
    sold = {}
    raids = {f['name']: f['key'] for f in raid_facts()}
    for item, vendor, _old in db['sold']:
        add(item, f'V{vendor}')
        # the price list: only what the vendor sells for gold (not for another currency or items)
        if other_cost.get((item, vendor)) != 'x' and vendor not in sold.setdefault(item, []):
            sold[item].append(vendor)
    for qid, q in sorted(db['quests'].items()):
        for item in q['rewards']:
            add(item, f'Q{qid}')
    for item, npc, _kind, _inst, zone, _old, _boss in db['drops']:
        add(item, f'D{npc}' if npc else (f'Z{zone}' if zone else 'W'))
    for item, crs, _inst, zone, _old in db['zone_drops']:
        if crs:
            for c in crs[:3]:
                add(item, f'D{c}')
        else:
            # the trash of a Forever raid (F-383): the raid, not "world drop"
            raid = None if zone else raids.get(((db.get('instances') or {}).get(_inst) or {}).get('name'))
            add(item, f'Z{zone}' if zone else f'K{raid}' if raid else 'W')
    for item in db['world']:
        add(item, 'W')
    npcs = {}
    for nid, n in db['npcs'].items():
        pt = n['points'][0] if n['points'] else None
        npcs[nid] = (n['name'] or '', f'{pt[0]}:{pt[1]}:{pt[2]}' if pt else (str(n['zone']) if n.get('zone') else ''),
                     n['faction'] or '')
    quests = {qid: quest_info(q, npcs) for qid, q in db['quests'].items()}
    # the recipes a quest teaches itself (recipe(spell) or r(spell) in its groups, F-051): {spell: [(quest, learnedAt)]}
    quest_recipes = {}
    for qid, q in sorted(db['quests'].items()):
        for sp in q.get('recipes') or ():
            quest_recipes.setdefault(sp, []).append((qid, q.get('learnedAt') or 0))
    # the trainers: the NPCs the zone files list under a profession in the header PROFESSIONS, with a
    # place ({skill line: [npc ids]})
    trainers = {}
    for nid, n in sorted(db['npcs'].items()):
        if not n['points']:
            continue
        for p in sorted(n.get('profs') or ()):
            sl = ATT_PROF.get(p)
            if sl:
                trainers.setdefault(sl, []).append(nid)
    # a trainer inside an instance has no place in the download: the entrance (TRAINER_PLACES)
    for nid, where in sorted(TRAINER_PLACES.items()):
        n = db['npcs'].get(nid)
        if n and not n['points']:
            npcs[nid] = (npcs[nid][0], where, npcs[nid][2])
            for p in sorted(n.get('profs') or ()):
                sl = ATT_PROF.get(p)
                if sl and nid not in trainers.setdefault(sl, []):
                    trainers[sl] = sorted(trainers[sl] + [nid])
    # F-412: the highest tier each of them teaches, and the rank spell of every tier
    lists = read_tier_lists(base)
    tiers, lowered = trainer_tiers(trainers, lists, read_trainer_lists(base),
                                   {nid: n.get('title') for nid, n in db['npcs'].items()})
    tier_spells = {sl: dict(v) for sl, v in TIER_SPELLS.items()}
    for l in lists.values():
        if l['spell'] and l['rank']:
            tier_spells.setdefault(l['skill'], {})[l['tier']] = l['spell']
    return {'commit': db.get('commit'), 'trainer': trainer, 'spec': spec, 'favor': favor, 'trainers': trainers,
            'trainer_tiers': tiers, 'tiers_lowered': lowered, 'tier_spells': tier_spells,
            'profdb': read_profession_db(base),
            'vendors': read_favor_vendors(base), 'sources': sources, 'npcs': npcs, 'quests': quests, 'sold': sold,
            'gathered': db.get('gathered') or {}, 'quest_recipes': quest_recipes, 'itemdb': read_itemdb_ids(base),
            # F-345: the specialisations' lists, the profession rank a quest asks, the trade camp's goods, the
            # download (for the costs of the specialisation quests)
            'spec_blocks': spec_blocks, 'learned': {qid: q.get('learnedAt') or 0 for qid, q in db['quests'].items()},
            'trade': read_trade(base, db.get('maps') or {}), 'base': base}


def empty_att():
    return {'commit': None, 'trainer': {}, 'spec': set(), 'favor': {}, 'trainers': {}, 'profdb': {}, 'vendors': {'A': [], 'H': []}, 'sources': {},
            'npcs': {}, 'quests': {}, 'sold': {}, 'gathered': {}, 'quest_recipes': {}, 'itemdb': set(),
            'trainer_tiers': {}, 'tiers_lowered': [], 'tier_spells': {},
            'spec_blocks': {}, 'learned': {}, 'trade': empty_trade(), 'base': None}


# ---------------------------------------------------------------- the trade camp (F-345)
_QOPEN = re.compile(r'^\s*q\((\d+),\s*\{(.*)$')
_PROF_OPEN = re.compile(r'\bprof\(([A-Z_]+),')
_QS = re.compile(r'\bqs\s*=\s*(\d+)')
_NPC_AT = re.compile(r'\b(qg|cr)\s*=\s*(\d+)\s*,?[ \t]*(?:--[ \t]*([^\n]*))?')
_COORD = re.compile(r'coord\s*=\s*\{\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*MAP\.([A-Z0-9_]+)')
_COST_ITEM = re.compile(r'\{\s*"i"\s*,\s*(\d+)\s*,\s*(\d+)\s*\}')
_FAVOR_AMOUNT = re.compile(r"currency\(3402\)\s*,?[ \t]*--[ \t]*Merchant's Favor x(\d+)")
_LVL = re.compile(r'\blvl\s*=\s*(\d+)')
_SOURCE_QUEST = re.compile(r'\bsourceQuest\s*=\s*(\d+)')
_SIDE_BLOCK = re.compile(r'\b([ah])qd\s*=\s*\{(.*?)\n\s*\},', re.S)
_RANK = re.compile(r'\[(Journeyman|Expert|Artisan)\]')
_CRATE_ITEM = re.compile(r'\bi\((\d+),\s*\{[ \t]*--[ \t]*Waylaid Crate:[^\n]*\n\s*i\((\d+)\)')


def att_quest_blocks(src, only=None):
    """{quest: (line index, the comment of its first line, the text of its block)} of the q(...) records of a
    file, each block up to the brace that closes it; only: the quest ids wanted (None all)."""
    lines, out = src.split('\n'), {}
    for i, line in enumerate(lines):
        m = _QOPEN.match(line)
        if not m:
            continue
        qid = int(m.group(1))
        if (only is not None and qid not in only) or qid in out:
            continue
        depth, body = 0, []
        for j in range(i, len(lines)):
            code = lines[j].split('--', 1)[0]
            depth += code.count('{') - code.count('}')
            body.append(lines[j])
            if depth <= 0:
                break
        rest = m.group(2)
        comment = rest.split('--', 1)[1].strip() if '--' in rest else ''
        out[qid] = (i, comment, '\n'.join(body))
    return out


def _point(text, maps):
    """The first coord of a text as "uiMapID:x:y" (hundredths of a percent), or ''."""
    m = _COORD.search(text)
    if not m or m.group(3) not in maps:
        return ''
    return f'{int(maps[m.group(3)])}:{att_data.hundredths(float(m.group(1)))}:{att_data.hundredths(float(m.group(2)))}'


def _npc(text, maps):
    """(npc, English name, point) of the qg or cr of a text, or None."""
    m = _NPC_AT.search(text)
    if not m:
        return None
    return int(m.group(2)), att_data.clean_name(m.group(3) or ''), _point(text, maps)


def _side(text):
    m = _RACES.search(text)
    return 'A' if m and m.group(1) == 'ALLIANCE' else 'H' if m else ''


def empty_trade():
    return {'crates': {}, 'sealed': {}, 'intro': {}, 'writs': {}}


def read_trade(base, maps):
    """The trade camp of AllTheThings' expansion features (F-345):
    {'crates': {crate item: {'sealed', 'made'}}, 'sealed': {sealed crate: {'favor', 'quest', 'A'/'H': (npc, name,
     point)}}, 'intro': {quest: {'name', 'favor', 'faction', 'pre', 'npc'}}, 'writs': {writ item: {'quest', 'item',
     'n', 'rank', 'skill', 'npc', 'faction', 'level'}}}; empty parts without the files."""
    out = empty_trade()
    folder = os.path.join(base, 'expansion features') if base else ''
    crates = os.path.join(folder, 'waylaid crates.lua')
    if os.path.exists(crates):
        src = _read(crates)
        crafted = src.find('readable = "Crafted"')
        for m in _CRATE_ITEM.finditer(src):
            out['crates'][int(m.group(1))] = {'sealed': int(m.group(2)), 'made': 0 <= crafted < m.start()}
        for qid, (_, comment, text) in sorted(att_quest_blocks(src).items()):
            fav = _FAVOR_AMOUNT.search(text)
            if not fav:
                continue
            qs = _QS.search(text)
            sides = {k.upper(): _npc(body, maps) for k, body in _SIDE_BLOCK.findall(text)}
            if qs and int(qs.group(1)) in {c['sealed'] for c in out['crates'].values()}:
                rec = {'favor': int(fav.group(1)), 'quest': qid}
                rec.update({k: v for k, v in sides.items() if v})
                out['sealed'].setdefault(int(qs.group(1)), rec)
            elif _side(text):
                pre = _SOURCE_QUEST.search(text)
                out['intro'][qid] = {'name': re.sub(r'\s*\([AH]\)$', '', att_data.clean_name(comment)),
                                     'favor': int(fav.group(1)), 'faction': _side(text),
                                     'pre': int(pre.group(1)) if pre else 0, 'npc': _npc(text, maps)}
    writs = os.path.join(folder, "craftsman's writs.lua")
    if os.path.exists(writs):
        src = _read(writs)
        profs = [(src[:m.start()].count('\n'), ATT_PROF.get(m.group(1), 0)) for m in _PROF_OPEN.finditer(src)]
        for qid, (at, comment, text) in sorted(att_quest_blocks(src).items()):
            qs, cost, npc = _QS.search(text), _COST_ITEM.search(text), _npc(text, maps)
            rank = _RANK.search(comment)
            if not (qs and cost and rank):
                continue
            skill = 0
            for line_no, sl in profs:
                if line_no <= at:
                    skill = sl
            lvl = _LVL.search(text)
            out['writs'][int(qs.group(1))] = {'quest': qid, 'item': int(cost.group(1)), 'n': int(cost.group(2)),
                                              'rank': TIERS[rank.group(1).upper()], 'skill': skill, 'npc': npc,
                                              'point': _point(text, maps),
                                              'faction': _side(text), 'level': int(lvl.group(1)) if lvl else 0}
    return out


_SHARED = re.compile(r'^([ \t]*)n\([A-Z_]+,\s*sharedData\(\{(.*?)\}\s*,\s*\{', re.S | re.M)
_LEARNED = re.compile(r'\blearnedAt\s*=\s*(\d+)')


def quest_facts(base, ids):
    """{quest: {'cost': [(item, count)], 'lvl', 'learned'}} of the quests asked, from the data files of the
    download: what to bring (cost), the level and the profession rank; a block without lvl or learnedAt takes
    those of the sharedData around it (the specialisation quests of professions/*.lua share them)."""
    want, out = set(ids), {}
    if not base or not want:
        return out
    pat = re.compile(r'\bq\((' + '|'.join(str(q) for q in sorted(want)) + r'),\s*\{')
    for path in att_data.data_files(base):
        src = _read(path)
        if not pat.search(src):
            continue
        shared = []
        for m in _SHARED.finditer(src):
            lv, la = _LVL.search(m.group(2)), _LEARNED.search(m.group(2))
            shared.append((src[:m.start()].count('\n'), len(m.group(1).expandtabs(4)),
                           int(lv.group(1)) if lv else 0, int(la.group(1)) if la else 0))
        lines = src.split('\n')
        for qid, (at, _, text) in att_quest_blocks(src, want - set(out)).items():
            indent = len(lines[at]) - len(lines[at].lstrip())
            lv, la = _LVL.search(text), _LEARNED.search(text)
            lvl, learned = int(lv.group(1)) if lv else 0, int(la.group(1)) if la else 0
            # the nearest sharedData before the quest that encloses it (a smaller indent; the last such one)
            near = None
            for line_no, ind, slv, sla in shared:
                if line_no < at and ind < len(lines[at][:indent].expandtabs(4)):
                    near = (slv, sla)
            if near:
                lvl, learned = lvl or near[0], learned or near[1]
            out[qid] = {'cost': [(int(a), int(b)) for a, b in _COST_ITEM.findall(text)], 'lvl': lvl, 'learned': learned}
    return out


def read_specs(path=SPECS):
    """The specialisation paths of tools/prof_specs.json (only ids), or [] without the file."""
    if not path or not os.path.exists(path):
        return []
    with open(path, encoding='utf-8') as fh:
        return json.load(fh).get('paths') or []


def writ_rep_from_sv(db):
    """{writ item: reputation} of a SavedVariables' AmisiaDB.prof.writRep, checked as the addon writes it."""
    prof = db.get('prof') if isinstance(db, dict) else None
    rep = prof.get('writRep') if isinstance(prof, dict) else None
    out = {}
    for k, v in (rep.items() if isinstance(rep, dict) else ()):
        if isinstance(k, int) and not isinstance(k, bool) and 0 < k < 10**7 and isinstance(v, int) \
                and not isinstance(v, bool) and 0 < v <= 10000:
            out[k] = v
    return out


def load_writ_rep(path=WRIT_REP):
    if not path or not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        return {int(k): int(v) for k, v in (json.load(fh).get('writs') or {}).items()}


def update_writ_rep(svs, path=WRIT_REP, today=None):
    """Joins the reputation the SavedVariables saw writs give into tools/writ_rep.json (per writ the smallest
    reading: a racial or other bonus only adds); returns the archive's {writ item: reputation}."""
    arch = load_writ_rep(path)
    old = dict(arch)
    for p in svs:
        for writ, rep in writ_rep_from_sv(build_scan.load_sv(p)).items():
            # the smallest reading: a character with a reputation bonus sees more than the writ gives
            arch[writ] = min(rep, arch.get(writ, rep))
    if arch != old or (arch and not os.path.exists(path)):
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            json.dump({'updated': today or time.strftime('%Y-%m-%d'),
                       'writs': {str(k): v for k, v in sorted(arch.items())}}, fh, indent=1)
            fh.write('\n')
        log(f'{os.path.relpath(path, ROOT)}: {len(arch)} writs with their reputation')
    return arch


def quest_info(q, npcs):
    """(English name, level, faction 'A'/'H'/'', giver npc or 0, the quest's own start "uiMapID:x:y" or '')
    of an att_data quest: what Q holds. The giver is the first with a record in npcs (its place is in N)."""
    giver = next((g for g in q.get('givers') or () if g in npcs), 0)
    pt = (q.get('points') or [None])[0]
    return (q.get('name') or '', q.get('minLevel') or 0, q.get('faction') or '', giver,
            f'{pt[0]}:{pt[1]}:{pt[2]}' if pt else '')


_ITEMDB_KEY = re.compile(r'^\[(\d+)\]=', re.M)


def read_itemdb_ids(base):
    """The item ids of AllTheThings' export of the client's item table (.config/exports/ItemDB.lua);
    only the ids: whether an item exists at all (a phantom recipe item, see combine())."""
    path = os.path.join(base, '.config', 'exports', 'ItemDB.lua')
    if not os.path.exists(path):
        return set()
    with open(path, encoding='utf-8-sig') as fh:
        return {int(x) for x in _ITEMDB_KEY.findall(fh.read())}


def known_item_ids(*dirs):
    """The ids of every ItemSparse copy on disk in the folders (all builds, not only the newest):
    an item none of them has rows for and AllTheThings' ItemDB does not know is a phantom."""
    import csv
    out = set()
    for d in dirs:
        if not d or not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if re.match(r'^ItemSparse(\.\d+)*\.csv$', name):
                with open(os.path.join(d, name), encoding='utf-8', newline='') as fh:
                    for row in csv.DictReader(fh):
                        i = _int(row.get('ID'))
                        if i:
                            out.add(i)
    return out


def read_seen_vendors(path):
    """{item: [npc]}: the merchants the item collector saw selling the item (the scan archive's
    "Haendler: Name [npc] @place" notes; a note without an NPC id is left out)."""
    out = {}
    for item, notes in build_scan_archive.load(path).get('sources', {}).items():
        for text in notes:
            n = build_scan.parse_note(text)
            if n and n['kind'] == 'vendor' and n['id'] and n['id'] not in out.setdefault(item, []):
                out[item].append(n['id'])
    return {k: v for k, v in out.items() if v}


# ---------------------------------------------------------------- combining
def _source_key(t):
    return (SOURCE_ORDER.get(t[0], 9), t)


def unit_price(buy, stack):
    """The copper one item costs at a vendor: BuyPrice is for VendorStackCount of it; rounded up, at
    least 1. 0 when the client names no price (sold for something else)."""
    if buy <= 0:
        return 0
    return max(1, -(-buy // max(1, stack)))


def pick_vendors(ids, npcs, limit=MAX_VENDORS):
    """At most limit of the vendor ids that have a record in npcs ({npc: (name, where, faction)}):
    the ones with a known position first, taken in turn from both factions and the neutral ones so
    that each side keeps its vendors; in that order (position first, then the id)."""
    def key(n):
        return (0 if ':' in npcs[n][1] else 1, n)
    known = sorted({n for n in ids if n in npcs}, key=key)
    out = []
    for placed in (True, False):
        groups = [[n for n in known if (':' in npcs[n][1]) == placed and (npcs[n][2] or '') == f] for f in ('', 'A', 'H')]
        while len(out) < limit and any(groups):
            for g in groups:
                if g and len(out) < limit:
                    out.append(g.pop(0))
    return sorted(out, key=key)


def vendor_prices(client, att, seen, items):
    """V: {item: "copper:npc,..."} of the items (reagents and recipe items) a vendor sells for gold
    (AllTheThings' vendors, the collector's merchants; the Merchant's Favor vendors never) with a
    client price. The npcs are those pick_vendors keeps (they go into N); an item whose vendors no
    record names keeps its price with an empty list."""
    favor = set(att['vendors'].get('A', [])) | set(att['vendors'].get('H', []))
    V = {}
    for item in sorted(items):
        ids = [n for n in list(att['sold'].get(item, [])) + list(seen.get(item, [])) if n not in favor]
        if not ids:
            continue
        it = client['items'].get(item, {})
        price = unit_price(it.get('buy', 0), it.get('stack', 1))
        if not price:
            continue
        V[item] = (price, pick_vendors(ids, att['npcs']))
    return V


# ---------------------------------------------------------------- trainers read in the game (F-155)
def trainers_from_sv(db):
    """{npc: {'t', 'n', 'p', 's': {spell: (rank, cost, level)}}} of a SavedVariables' AmisiaDB.trainers,
    checked as the addon checks it (ns.TrainersLoaded)."""
    out = {}
    tr = db.get('trainers') if isinstance(db, dict) else None
    if not isinstance(tr, dict):
        return out
    def whole(v, lo, hi):
        return isinstance(v, int) and not isinstance(v, bool) and lo <= v <= hi
    for npc, e in tr.items():
        if not whole(npc, 1, 9999999) or not isinstance(e, dict) or not whole(e.get('t'), 1, 4 * 10**9):
            continue
        offers = {}
        for sp, v in (e.get('s') or {}).items() if isinstance(e.get('s'), dict) else ():
            m = re.match(r'^(\d+):(\d+):(\d+)$', v) if isinstance(v, str) else None
            if whole(sp, 1, 99999999) and m:
                offers[sp] = tuple(int(x) for x in m.groups())
        if not offers:
            continue
        name = e.get('n') if isinstance(e.get('n'), str) and '|' not in e['n'] else ''
        pos = e.get('p') if isinstance(e.get('p'), str) and re.match(r'^\d+:\d+:\d+$', e['p']) else ''
        out[npc] = {'t': e['t'], 'n': name[:60], 'p': pos, 's': offers}
    return out


def load_trainer_archive(path=TRAINERS):
    """{'updated', 'trainers': {npc: {'t', 'n', 'p', 's': {spell: (rank, cost, level)}}}}"""
    if not os.path.exists(path):
        return {'updated': None, 'trainers': {}}
    with open(path, encoding='utf-8') as fh:
        raw = json.load(fh)
    out = {}
    for k, e in (raw.get('trainers') or {}).items():
        out[int(k)] = {'t': e['t'], 'n': e.get('n', ''), 'p': e.get('p', ''),
                       's': {int(sp): tuple(int(x) for x in v.split(':')) for sp, v in e.get('s', {}).items()}}
    return {'updated': raw.get('updated'), 'trainers': out}


def join_trainers(arch, read):
    """Joins readings into the archive: a newer reading of a trainer replaces the older, nothing is
    dropped. Returns how many changed."""
    n = 0
    for npc, e in sorted(read.items()):
        have = arch['trainers'].get(npc)
        if (have is None or e['t'] > have['t']) and have != e:
            arch['trainers'][npc] = e
            n += 1
    return n


def _trainer_text(arch):
    tr = {str(npc): {'t': e['t'], 'n': e['n'], 'p': e['p'],
                     's': {str(sp): ':'.join(str(x) for x in v) for sp, v in sorted(e['s'].items())}}
          for npc, e in sorted(arch['trainers'].items())}
    return json.dumps({'updated': arch.get('updated'), 'trainers': tr}, ensure_ascii=False, indent=1) + '\n'


def save_trainer_archive(arch, path=TRAINERS, today=None):
    """Writes the archive when its trainers changed (then with today's date). True when it wrote."""
    old = load_trainer_archive(path)
    if old['trainers'] == arch['trainers'] and os.path.exists(path):
        return False
    arch['updated'] = today or time.strftime('%Y-%m-%d')
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(_trainer_text(arch))
    return True


def update_trainers(svs, path=TRAINERS):
    """Joins the SavedVariables' trainer readings into the archive; returns its trainers."""
    arch = load_trainer_archive(path)
    for p in svs:
        n = join_trainers(arch, trainers_from_sv(build_scan.load_sv(p)))
        log(f'{p}: {n} trainers read new or newer')
    if save_trainer_archive(arch, path):
        log(f'{os.path.relpath(path, ROOT)}: {len(arch["trainers"])} trainers')
    return arch['trainers']


def trainer_offers(trainers):
    """{spell: {'rank', 'cost', 'npcs'}}: the newest reading's rank and cost, and up to
    MAX_TRAINER_TOKENS trainers that teach it (newest first)."""
    by = {}
    for npc, e in trainers.items():
        for sp, (rank, cost, _level) in e['s'].items():
            by.setdefault(sp, []).append((e['t'], npc, rank, cost))
    out = {}
    for sp, lst in by.items():
        lst.sort(key=lambda x: (-x[0], x[1]))
        out[sp] = {'rank': lst[0][2], 'cost': lst[0][3], 'npcs': [x[1] for x in lst[:MAX_TRAINER_TOKENS]]}
    return out


def phantom_items(client, att, known=None):
    """The recipe items of the client's teach links (ItemXItemEffect) that exist nowhere: no row in the
    newest ItemSparse, none in any other build on disk (known: known_item_ids()) and not in
    AllTheThings' ItemDB. The client keeps such links of items it never shipped (7994 for Orcish War
    Leggings, which a quest teaches); a recipe must not show them as its source. Empty when neither
    the other builds nor the ItemDB are given (nothing to check against)."""
    itemdb = att.get('itemdb') or set()
    if not known and not itemdb:
        return set()
    have = set(client['items']) | set(known or ()) | set(itemdb)
    return {item for item in client['teach'] if item not in have}


def combine(client, att, seen=None, cooldowns=None, trainers=None, known=None, specs=None, writ_rep=None, more=None):
    """The neutral form render() writes: P, R, I, G, V, S, CD, N, Q, TR, CAMP, FAVOR, L, TD, client,
    source, report. seen: read_seen_vendors()'s merchants (none when not given); cooldowns: the
    hand-kept cooldown recipes (read_cooldown_file()), used only without the client table
    SpellCooldowns; trainers: the trainer archive's readings (load_trainer_archive()['trainers']);
    known: the item ids of every ItemSparse build on disk (known_item_ids()), for phantom_items(); specs: the
    specialisation paths (read_specs()); writ_rep: {writ item: reputation} seen in the game (F-345); more: open_sources(), for the
    recipe items att has no source of (F-367)."""
    more = more or {}
    more_of, more_npcs = more.get('tokens') or {}, more.get('npcs') or {}
    trained = trainer_offers(trainers or {})
    with_trainer = set()      # the recipes that got their trainer (N): their costs go into L
    phantoms = phantom_items(client, att, known)
    teach = dict(att['profdb'])
    teach.update(client['teach'])          # the client's own link wins
    spec = att.get('spec') or set()
    # the skill lines whose trainer's recipes the data lists (T, S): elsewhere a recipe without any
    # source counts as a trainer's (Prof.PresumedTrainer in the addon)
    listed_lines = {sl for (sl, sp), a in client['sla'].items() if a['acquire'] != 1 and (sp in att['trainer'] or sp in spec)}
    att_spells = set(att['trainer']) | spec | set(att['profdb'].values())
    for item in att['favor']:
        if item in teach:
            att_spells.add(teach[item])
    by_spell_items = {}
    for item, sp in teach.items():
        by_spell_items.setdefault(sp, []).append(item)
    report = {'sod dropped': 0, 'reagents': 'table' if client['reagentTable'] else 'client', 'recipes': {},
              'phantom items': len(phantoms), 'quest recipes': 0}
    quest_recipes = att.get('quest_recipes') or {}
    recipes, used_items, dropped, quests_used = {}, set(), set(), set()
    for (sl, sp), a in sorted(client['sla'].items()):
        if sl not in dict(PROFESSIONS):
            continue
        create = client['create'].get(sp)
        is_enchant = sp in client['enchant']
        taught_all = sorted(by_spell_items.get(sp, []))
        # a phantom recipe item's link is left out (phantom_items())
        taught = [i for i in taught_all if i not in phantoms]
        if not create and not is_enchant and not taught:
            continue                      # a rank spell, a specialisation or a passive: no recipe
        if SOD_RANGE[0] <= sp < SOD_RANGE[1] and sp not in att_spells:
            report['sod dropped'] += 1
            dropped.add(sp)
            continue
        src = []
        if a['acquire'] == 1:
            src.append('A')
        elif sp in att['trainer']:
            src.append(f'T{att["trainer"][sp]}')
        elif sp in spec:
            src.append('S')
        offer = trained.get(sp)
        if offer and a['acquire'] == 1:
            offer = None
        qs = sorted(quest_recipes.get(sp, []))[:MAX_QUESTS]
        if len(taught) < len(taught_all):
            report['phantom links'] = report.get('phantom links', 0) + 1
            # without it the recipe would have no source at all in a skill line without a trainer
            # list, and the addon would take it for a trainer's: there the link stays
            if not (src or taught or offer or qs) and sl not in listed_lines:
                taught = taught_all
                report['phantom links kept'] = report.get('phantom links kept', 0) + 1
        ranks = []
        # a pattern the client itself marks as old beside the current one (Guardian Cloak's 4295 "... OLD", rank 125 against 160)
        if len(taught) > 1:
            taught = [i for i in taught if not OLD_ITEM.search(client['items'].get(i, {}).get('name') or '')] or taught
        for item in taught:
            src.append(f'I{item}')
            used_items.add(item)
            r = client['items'].get(item, {}).get('rank', 0)
            if r:
                ranks.append(r)
        learn = min(ranks) if ranks else max(1, a['min'])
        # a trainer read in the game: its rank is the game's own. A recipe item may ask less (Goblin Rocket Boots 130, the trainer
        # 225): that stands with the item (I), a player without it goes by the trainer
        if offer:
            rank = max(1, offer['rank'])
            learn = rank
            src += [f'N{n}' for n in offer['npcs']]
            with_trainer.add(sp)
            report['trainer recipes'] = report.get('trainer recipes', 0) + 1
        # the quests that teach it themselves (F-051): Q<quest>; with the 1 fallback the learn rank is
        # the lowest learnedAt they ask
        if qs:
            src += [f'Q{q}' for q, _ in qs]
            quests_used.update(q for q, _ in qs)
            report['quest recipes'] += 1
            asked = [at for _, at in qs if at > 0]
            if learn == 1 and asked and a['acquire'] != 1:
                learn = min(asked)
        item, count = create if create else (0, 0)
        line = f'{sp}:{item}:{count}:{learn}:{a["yellow"]}:{a["grey"]}:{",".join(src)}'
        recipes.setdefault(sl, []).append((a['yellow'], a['grey'], sp, line))
    R = {}
    for sl, lst in recipes.items():
        R[sl] = [x[3] for x in sorted(lst)]
        report['recipes'][sl] = len(lst)
    P = [(sl, key) for sl, key in PROFESSIONS if sl in R]

    # recipe items: the recipe, the required rank and reputation, the sources
    I, npcs_used = {}, set()
    favor_items = set(att['favor'])
    for item in sorted(used_items | (favor_items & set(teach))):
        sp = teach.get(item)
        if sp in dropped:
            continue
        it = client['items'].get(item, {})
        toks = [f'F{p}@{s}{f}' for p, s, f in att['favor'].get(item, [])]
        rest = sorted(att['sources'].get(item, []), key=_source_key)
        if not toks and not rest and more_of.get(item):
            rest = more_of[item]
            report['open sources'] = report.get('open sources', 0) + 1
        # the raids whose trash drops it, unless a source names its mob or vendor (F-383)
        raids = (more.get('raids') or {}).get(item) or []
        if raids and all(t == 'W' or t[0] == 'K' for t in toks + rest):
            rest = sorted({*raids, *(t for t in rest if t[0] == 'K')})
            report['raid recipes'] = report.get('raid recipes', 0) + 1
        toks += rest
        toks = toks[:MAX_SOURCES]
        for t in toks:
            if t[0] in 'VD':
                npcs_used.add(int(t[1:]))
            elif t[0] == 'Q':
                quests_used.add(int(t[1:]))
        I[item] = f'{sp}:{it.get("rank", 0)}:{it.get("faction", 0)}:{it.get("standing", 0)}:{",".join(toks)}'
    for fac in ('A', 'H'):
        npcs_used.update(att['vendors'].get(fac, []))

    G = {}
    if client['reagentTable']:
        listed = {int(l.split(':')[0]) for lst in R.values() for l in lst}
        for sp in sorted(listed):
            if sp in client['reagents']:
                G[sp] = ','.join(f'{i}:{n}' for i, n in client['reagents'][sp])

    # the price list: the reagents and the recipe items vendors sell
    reagents = {i for sp in G for i, _ in client['reagents'][sp]}
    prices = vendor_prices(client, att, seen or {}, reagents | set(I))
    V = {}
    for item, (price, npcs) in prices.items():
        npcs_used.update(npcs)
        V[item] = f'{price}:{",".join(str(n) for n in npcs)}'
    report['prices'] = {'items': len(V), 'recipe items': len(set(V) & set(I)), 'reagents': len(set(V) & reagents)}
    # where a reagent comes from besides vendors (V) and recipes (R): gathered (H<skill line>@<uiMapID>.<uiMapID>),
    # dropped (D<npc> in N, Z<uiMapID>, W), a quest reward (Q<quest>)
    RS = {}
    for item in sorted(reagents):
        toks = []
        g = (att.get('gathered') or {}).get(item)
        if g and GATHER_SKILL.get(g['skill']):
            maps = [m for m in g['maps'] if isinstance(m, int) and m > 0][:MAX_GATHER_MAPS]
            toks.append(f'H{GATHER_SKILL[g["skill"]]}' + ('@' + '.'.join(str(m) for m in maps) if maps else ''))
        rest = [t for t in sorted({'W' if t[0] == 'K' else t for t in att['sources'].get(item, [])}, key=_source_key) if t[0] in 'DZWQ']
        toks += rest[:MAX_REAGENT_SOURCES - len(toks)]
        for t in toks:
            if t[0] == 'D':
                npcs_used.add(int(t[1:]))
            elif t[0] == 'Q':
                quests_used.add(int(t[1:]))
        if toks:
            RS[item] = ','.join(toks)
    report['reagent sources'] = {'reagents': len(reagents), 'with a source': len(RS),
                                 'gathered': sum(1 for v in RS.values() if v.startswith('H')),
                                 'without any': len(reagents - set(RS) - set(V) - made_items(R))}
    # the route's estimate for a reagent no vendor sells: what a vendor pays for one
    S = {}
    for item in sorted(reagents - set(V)):
        sell = client['items'].get(item, {}).get('sell', 0)
        if sell > 0:
            S[item] = sell
    # the reagents bound when picked up: who of the guild holds them (F-242)
    BOP = sorted(i for i in reagents if client['items'].get(i, {}).get('bond') == 1)
    # the recipe items one can trade and learn without a standing: the auction house may have them (F-377)
    IT = sorted(i for i in I if client['items'].get(i, {}).get('bond', 1) != 1 and not client['items'][i].get('faction'))
    # what a vendor pays for one of a recipe's product (the route's sell value, F-243)
    SP = {}
    for item in sorted(made_items(R)):
        sell = client['items'].get(item, {}).get('sell', 0)
        if sell > 0:
            SP[item] = sell
    # the recipes with a cooldown: the client's table, else the hand-kept list; each with its category
    # and length (F-232)
    listed = {int(l.split(':')[0]) for lst in R.values() for l in lst}
    if client['cooldownTable']:
        cats = client.get('categories') or {}
        cd_all = {sp: cooldown_value(cats.get(sp), ms) for sp, ms in client['cooldowns'].items()}
    else:
        cd_all = dict(cooldowns or {})
    CD = {sp: v for sp, v in sorted(cd_all.items()) if sp in listed}
    ST = {sp: f for sp, f in sorted((client.get('focus') or {}).items()) if sp in listed}
    STN = {f: '|'.join((client.get('focusNames') or {}).get(f) or (f'#{f}', f'#{f}')) for f in sorted(set(ST.values()))}
    report['stations'] = {'recipes': len(ST), 'kinds': len(STN)}
    # F-367: what a vendor of a recipe item asks besides gold, the vendors only a festival brings
    VC, EV = {}, {}
    for item, line in sorted(I.items()):
        sold = [int(t[1:]) for t in line.split(':', 4)[4].split(',') if t.startswith('V')]
        asks = (more.get('costs') or {}).get(item) or {}
        told = [f'{n}={asks[n]}' for n in sold if n in asks]
        if told:
            VC[item] = ','.join(told)
        EV.update({n: more['events'][n] for n in sold if n in (more.get('events') or {})})
    # F-367: the factions of the recipe items, both names
    FN = {f: '|'.join((client.get('factions') or {}).get(f) or (f'#{f}', f'#{f}'))
          for f in sorted({int(v.split(':')[2]) for v in I.values()} - {0} | set(trade_factions(client)))}
    report['cooldowns'] = {'from': 'table' if client['cooldownTable'] else 'file', 'recipes': len(CD)}
    # F-258: the cooldown spells that are no recipe (Dedicated Study), "<category>:<hours>:s"; only with the table
    SELF = {}
    if client['cooldownTable']:
        cats = client.get('categories') or {}
        for sp, ms in sorted(client['cooldowns'].items()):
            if client['names'].get(sp) in SELF_COOLDOWN_NAMES and ms >= HOUR_MS and sp not in CD:
                SELF[sp] = cooldown_value(cats.get(sp), ms) + ':s'
    report['cooldowns']['self'] = len(SELF)
    # the reagents of the cooldown recipes, for the missing materials of a ready line (F-258)
    CDR = {sp: G[sp] for sp in CD if sp in G}
    # the trainers of each skill line of P (their NPCs go into N)
    TR = {}
    for sl, _key in P:
        ids = sorted(set((att.get('trainers') or {}).get(sl, [])))
        if ids:
            TR[sl] = ids
            npcs_used.update(ids)
    # F-412: the highest tier each trainer teaches (TT), and for a tier none of them teaches the book
    # (a recipe item of I that teaches the rank spell) or the quests that teach it (TS)
    TT, TS = {}, {}
    for sl, ids in TR.items():
        known_tiers = {n: t for n, t in sorted(((att.get('trainer_tiers') or {}).get(sl) or {}).items()) if n in ids}
        if known_tiers:
            TT[sl] = known_tiers
    for sl, spells in sorted((att.get('tier_spells') or {}).items()):
        for tier, spell in sorted(spells.items()):
            if sl not in TT or any(t >= tier for t in TT[sl].values()):
                continue
            toks = [f'I{i}' for i in sorted(I) if int(I[i].split(':')[0]) == spell]
            teaching = sorted(q for q, _at in quest_recipes.get(spell, []) if q in att['quests'])
            quests_used.update(teaching)
            toks += [f'Q{q}' for q in teaching]
            if toks:
                TS.setdefault(sl, {})[tier] = ','.join(toks)
    report['trainer tiers'] = {'trainers': sum(len(v) for v in TT.values()), 'without a tier': sum(len(v) for v in TR.values()) - sum(len(v) for v in TT.values()),
                               'lowered by the title': len(att.get('tiers_lowered') or []), 'tiers by book or quest': sum(len(v) for v in TS.values())}
    # the trainers read in the game: their recipes' learning costs (L), each trainer in N, what the
    # data holds (TD: the reading's time, the addon drops that reading)
    listed = {int(l.split(':')[0]) for lst in R.values() for l in lst}
    L = {sp: o['cost'] for sp, o in sorted(trained.items()) if sp in with_trainer and o['cost'] > 0}
    TD = {}
    for nid, e in sorted((trainers or {}).items()):
        TD[nid] = e['t']
        if any(sp in listed for sp in e['s']):
            npcs_used.add(nid)
    report['trainers'] = {'read': len(TD), 'recipes': report.get('trainer recipes', 0),
                          'offers not in the data': len(set(trained) - listed)}
    # F-345: the crates, writs, the trade camp's quests and the specialisations; their NPCs and quests into N and Q
    extra = {}
    trade = trade_info(client, att, R, specs or [], writ_rep or {}, npcs_used, quests_used, extra)
    report['trade'] = trade.pop('report')
    # the quests (I, RS and R's Q tokens) with their giver (in N)
    Q = {}
    for qid in sorted(quests_used):
        name, level, fac, giver, pt = att['quests'].get(qid) or ('', 0, '', 0, '')
        if giver:
            npcs_used.add(giver)
        Q[qid] = f'{name}|{level}|{fac}|{giver}|{pt}'
    N = {}
    for nid in sorted(npcs_used):
        name, where, fac = att['npcs'].get(nid) or extra.get(nid) or more_npcs.get(nid) or ('', '', '')
        if nid in extra and not re.match(r'^\d+:\d+:\d+$', where or '') and extra[nid][1]:
            where = extra[nid][1]
        e = (trainers or {}).get(nid)
        if e and not name:
            name = e.get('n') or ''
        if e and not re.match(r'^\d+:\d+:\d+$', where or '') and e.get('p'):
            where = e['p']
        N[nid] = f'{name}|{where}|{fac}'

    return {'P': P, 'R': R, 'I': I, 'G': G, 'V': V, 'RS': RS, 'S': S, 'SP': SP, 'BOP': BOP, 'IT': IT, 'CD': CD, 'ST': ST, 'STN': STN, 'FN': FN, 'VC': VC, 'EV': EV, 'SELF': SELF, 'CDR': CDR, 'N': N, 'Q': Q, 'TR': TR, 'TT': TT, 'TS': TS, 'CAMP': camp_objects(client),
            'FAVOR': favor_info(client, att, R), 'L': L, 'TD': TD, 'client': client['client'], **trade,
            'source': (att.get('commit') or '')[:10], 'report': report}


def trade_factions(client):
    """{faction: side} of the two trade camps, by the reputation their tabards ask for."""
    out = {}
    for side, name in TRADE_FACTION_NAMES.items():
        for _, it in sorted(client['items'].items()):
            if it['name'] == f'{name} Tabard' and it.get('faction'):
                out[it['faction']] = side
                break
    return out


# by a vendor's title or family name (some records lack the title): Winter Veil, Darkmoon Faire
EVENT_VENDORS = (('W', re.compile(r'Smokywood Pastures| (?:Copperpinch|Jinglepocket)$')), ('D', re.compile(r'Darkmoon')))


def raid_facts():
    """The raids of tools/forever_dungeons.json."""
    with open(os.path.join(HERE, 'forever_dungeons.json'), encoding='utf-8') as fh:
        return [f for f in json.load(fh)['dungeons'] if f.get('kind') == 'raid']


def raid_recipes(cache=None):
    """{recipe item: ['K<raid key>', ...]} of the recipes the raids' trash drops, by LootReserve's tables (MIT, tools/open_raidloot.py; F-383)."""
    out = {}
    for r in open_raidloot.raid_loot(raid_facts(), cache):
        for item in r['recipes']:
            out.setdefault(item, []).append(f'K{r["key"]}')
    return out


def open_sources():
    """What players recorded in Forever about who has an item (tools/open_world.py, tools/open_drops.py; D-201), for F-367:
    tokens {item: ['V<npc>', 'F<price>@<standing><side>', 'D<npc>', ...]} for the recipe items AllTheThings has no source of, npcs {npc: (name,
    "uiMapID:x:y" or '', side)}, costs {item: {npc: 'i<item>:n' or 'c<currency>:n', joined by '+'}} what a vendor asks besides gold and Merchant's
    Favor, events {npc: 'W' Winter Veil or 'D' Darkmoon Faire}. None when one of the caches is missing: a build without them would take back sources."""
    import open_drops
    import open_world
    offers, looted = open_world.vendor_offers(), open_drops.load().get('OC') or {}
    # both of the vendors' sources, EG Link (e) and ForeverDB (f), and the drops
    if not looted or not {'e', 'f'} <= {o['src'] for v in offers.values() for o in v['items'].values()}:
        return None
    vendors, favor, drops, npcs, costs, events = {}, {}, {}, {}, {}, {}
    places, names, standings = open_world.npc_places(), open_world.npc_names(), open_world.item_standings()

    def note(npc, name, place, side=''):
        npcs[npc] = (name or names.get(npc) or '', f'{place[0]}:{round(place[1] * 100)}:{round(place[2] * 100)}' if place else '', side or '')
    for npc, v in sorted(offers.items()):
        note(npc, v.get('name'), v.get('map') or places.get(('npc', npc)), v.get('side'))
        for tag, title in EVENT_VENDORS:
            if title.search(v.get('title') or '') or title.search(npcs[npc][0]):
                events[npc] = tag
        for item, offer in v['items'].items():
            asked = [(k, i, n) for k, i, n in offer['costs']]
            price = [n for k, i, n in asked if (k, i) == ('c', FAVOR_CURRENCY)]
            if price and npcs[npc][2]:
                rank = standings.get(item, (0, 3))[1] + 1
                favor.setdefault(item, set()).add((price[0], max(4, rank), npcs[npc][2]))
                continue
            vendors.setdefault(item, []).append(npc)
            other = [f'{k}{i}:{n}' for k, i, n in asked if (k, i) != ('c', FAVOR_CURRENCY)]
            if other:
                costs.setdefault(item, {})[npc] = '+'.join(other)
    for npc, row in sorted(looted.items()):
        for item, n in (row.get('it') or {}).items():
            drops.setdefault(int(item), []).append((-n, npc))
        if npc not in npcs:
            note(npc, None, places.get(('npc', npc)))
    tokens = {}
    for item in sorted(set(vendors) | set(drops) | set(favor)):
        tokens[item] = [f'F{p}@{st}{side}' for p, st, side in sorted(favor.get(item, ()))] + \
            [f'V{n}' for n in pick_vendors(vendors.get(item, []), npcs)] + \
            [f'D{n}' for _, n in sorted(drops.get(item, []))[:OPEN_DROPS] if npcs[n][0]]
    raids = raid_recipes()
    if not raids:
        return None
    return {'tokens': {k: v for k, v in tokens.items() if v}, 'npcs': npcs, 'costs': costs, 'events': events, 'raids': raids}


def later_recipes(data, phases, seen, enchants=()):
    """(later, unsure) of the recipes nobody can have now (F-367, D-278): no source of their own, none of their items' either, no trainer, and
    nobody saw the recipe item or the product (seen: build_enchants.seen_in_forever; a product that is an ordinary material proves nothing).
    later: the product (or, without one, every recipe item) is of a later phase of phases ({item: phase}, WoWSims' item database; 1 is in the
    game now), or build_enchants judged the recipe so (enchants, D-269), or it asks for a reputation nobody has seen a recipe of and others of
    which are later. unsure: nothing says anything about it (left over from another version, or not found yet)."""
    enchants = set(enchants)
    later, dated, sides, alive, met = set(), {}, {}, set(), set()
    for lst in data['R'].values():
        for line in lst:
            sp, item, *_, src = line.split(':')
            toks = [t for t in src.split(',') if t]
            items = [int(t[1:]) for t in toks if t.startswith('I')]
            of_item = {i: int(data['I'].get(i, '::0::').split(':')[2]) for i in items}
            sides[int(sp)] = set(of_item.values()) - {0}
            there = [i for i in items if i in seen or data['I'].get(i, '::::').split(':', 4)[4]]
            alive |= {of_item[i] for i in there}
            made = int(item)
            material = made in (data.get('RS') or {}) or made in (data.get('V') or {})
            if len(items) != len(toks) or int(sp) in data.get('L', {}) or there or (made in seen and not material):
                continue
            of = [phases[i] for i in ([made] if made in phases else items) if i in phases]
            if int(sp) in enchants or (of and all(p > 1 for p in of)):
                later.add(int(sp))
            else:
                dated[int(sp)] = bool(of)
                met |= {int(sp)} if made in seen else set()
    gone = {f for sp in later for f in sides[sp]} - alive
    later |= {sp for sp, known in dated.items() if not known and sides[sp] & gone}
    return sorted(later), sorted(sp for sp, known in dated.items() if not known and sp not in later | met)


# recipes Classic gave out at the Lunar Festival (rockets, their launchers, the festival clothes): while unsure they say so
LUNAR = {26403, 26407, *range(26416, 26429), 26442, 26443}


def load_later(path=STATUS):
    """{spell: 1 later, 2 unsure, 3 unsure and of the Lunar Festival in Classic} of tools/prof_status.json."""
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        d = json.load(fh)
    return {**{int(s): 3 if int(s) in LUNAR else 2 for s in d.get('unsure') or ()}, **{int(s): 1 for s in d.get('later') or ()}}


def save_later(later, unsure, names, path=STATUS):
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'_doc': 'Recipes one cannot have yet (later) and those nobody has seen and no source names (unsure), by spell; written by tools/build_professions.py (later_recipes, F-367, D-278)',
                   'later': {str(sp): names.get(sp) or '' for sp in sorted(later)},
                   'unsure': {str(sp): names.get(sp) or '' for sp in sorted(unsure)}}, fh, indent=1, ensure_ascii=False)
        fh.write('\n')


def made_items(R):
    """The items the recipes of R make."""
    return {int(l.split(':')[1]) for lst in R.values() for l in lst if int(l.split(':')[1]) > 0}


def camp_objects(client):
    """The camp objects: items whose use spell places something that needs a campfire nearby, or a
    campfire with places for others. Each "item:skillLine:rank:useSpell:recipeSpell:slots:overItem";
    campfires first, then by profession and rank."""
    made_by = {}
    for (sl, sp), _ in client['sla'].items():
        c = client['create'].get(sp)
        if c:
            made_by.setdefault(c[0], sp)
    camp = {}
    for item, use in client['use'].items():
        text = client['desc'].get(use, '')
        if not CAMP_TEXT.search(text):
            continue
        it = client['items'].get(item, {})
        if it.get('skill', 0) not in dict(PROFESSIONS) and 'placement of up to' not in text:
            continue                      # a banner or toy that needs a campfire, no profession's
        slots = 0
        if 'placement of up to' in text:
            for e in client['spellEffects'].get(use, []):
                if str(e.get('Effect')) == '50' and str(e.get('EffectIndex')) == '0':
                    slots = _int(e.get('EffectBasePointsF'))
        camp[item] = {'skill': it.get('skill', 0), 'rank': it.get('rank', 0), 'use': use,
                      'recipe': made_by.get(item, 0), 'slots': slots, 'text': text, 'name': it.get('name', '')}
    by_name = {c['name'].lower(): item for item, c in camp.items()}
    order = [s for s, _ in PROFESSIONS]
    out = []
    for item, c in camp.items():
        m = OVER.search(c['text'])
        over = by_name.get(m.group(1).strip().lower(), 0) if m else 0
        # campfires first (by rank), then by profession in display order, then rank
        prof = 0 if c['slots'] else (order.index(c['skill']) if c['skill'] in order else 99)
        out.append(((0 if c['slots'] else 1, prof, c['rank'], item),
                    f'{item}:{c["skill"]}:{c["rank"]}:{c["use"]}:{c["recipe"]}:{c["slots"]}:{over}'))
    return [x[1] for x in sorted(out)]


def favor_info(client, att, R):
    made = {}
    for lst in R.values():
        for line in lst:
            item = int(line.split(':')[1])
            if item:
                made.setdefault(item, True)
    by_name = {}
    for iid, it in client['items'].items():
        if iid in made:
            by_name.setdefault(it['name'].lower(), iid)
    writ, cert = {}, {}
    for iid, it in sorted(client['items'].items()):
        m = WRIT.match(it['name'])
        if m:
            target = by_name.get(m.group(1).strip().lower())
            if target:
                writ.setdefault(target, iid)
        m = CERT.match(it['name'])
        if m and it.get('skill') in dict(PROFESSIONS):
            cert.setdefault(it['skill'], iid)
    return {'currency': FAVOR_CURRENCY, 'cert': cert, 'writ': writ, 'vendor': att['vendors']}


def _by_name(client):
    """{English item name: id} of the client's items: the lowest id of a name, one a vendor buys first."""
    out = {}
    for iid, it in sorted(client['items'].items(), key=lambda x: (0 if x[1].get('sell') else 1, x[0])):
        if it['name']:
            out.setdefault(it['name'].strip(), iid)
    return out


def crate_bundles(client, item, by_name):
    """[(item, count)] the bundles that fill a Waylaid Crate: the names its use spell's description gives
    ("$M3 Peacebloom"), the count the spell's effect n-1 has; None when the client names none or a name is
    no item."""
    use = client['use'].get(item)
    found = BUNDLE.findall(client['desc'].get(use, '') if use else '')
    if not found:
        return None
    effects = {_int(e.get('EffectIndex')): e for e in client['spellEffects'].get(use, [])}
    out = []
    for n, name in found:
        iid = by_name.get(name.strip())
        e = effects.get(int(n) - 1)
        count = _int(e.get('EffectBasePointsF')) if e else 0
        if not iid or count <= 0:
            return None
        out.append((iid, count))
    return out[:MAX_BUNDLES]


def trade_info(client, att, R, specs, writ_rep, npcs_used, quests_used, extra):
    """F-345: CRATE, WRIT, FAVORQ, SPEC, QC and the trade factions (TFAC) for the data; the NPCs they name go into
    npcs_used (those AllTheThings' zone files lack into extra: {npc: (name, point, faction)}), the
    specialisations' quests into quests_used. A specialisation the sources cannot follow stops the build."""
    trade = att.get('trade') or empty_trade()
    by_name = _by_name(client)
    rep = {'crates': 0, 'crates without bundles': [], 'crates without favor': [], 'writs': 0, 'writs with reputation': 0}

    def npc(rec, fac=''):
        if not rec:
            return 0
        nid, name, point = rec
        npcs_used.add(nid)
        if nid not in att['npcs']:
            extra.setdefault(nid, (name, point, fac))
        return nid

    CRATE = {}
    for item, it in sorted(client['items'].items()):
        m = CRATE_NAME.match(it['name'])
        if not m:
            continue
        info = trade['crates'].get(item, {})
        sealed = trade['sealed'].get(info.get('sealed'), {})
        bundles = crate_bundles(client, item, by_name)
        if not bundles:
            rep['crates without bundles'].append(item)
        if not sealed.get('favor'):
            rep['crates without favor'].append(item)
        turn = f'{npc(sealed.get("A"), "A")}.{npc(sealed.get("H"), "H")}'
        CRATE[item] = (f'{TIER_WORD[m.group(1)]}:{1 if info.get("made") else 0}:{sealed.get("favor", 0)}:'
                       f'{info.get("sealed", 0)}:{turn}:' + ','.join(f'{i}:{n}' for i, n in bundles or []))
    rep['crates'] = len(CRATE)

    WRIT = {}
    for writ, w in sorted(trade['writs'].items()):
        it = client['items'].get(writ)
        if not it:
            continue
        r = writ_rep.get(writ, 0)
        if r:
            rep['writs with reputation'] += 1
        # without a customer the place the data gives (a trunk), "uiMapID/x/y"
        where = '' if w['npc'] else (w.get('point') or '').replace(':', '/')
        WRIT[writ] = (f'{w["quest"]}:{w["item"]}:{w["n"]}:{w["rank"]}:{w["skill"]}:{npc(w["npc"], w["faction"])}:'
                      f'{w["faction"]}:{w["level"] or it.get("level", 0)}:{r}:{where}')
    rep['writs'] = len(WRIT)

    FAVORQ = {}
    for qid, q in sorted(trade['intro'].items()):
        FAVORQ[qid] = f'{q["favor"]}|{q["faction"]}|{q["pre"]}|{npc(q["npc"], q["faction"])}|{q["name"]}'

    TFAC = {side: fac for fac, side in trade_factions(client).items()}

    SPEC, QC = {}, {}
    listed = {int(l.split(':')[0]) for lst in R.values() for l in lst}
    facts = quest_facts(att.get('base'), [q for p in specs for q in p['quests']])
    for p in specs:
        sp = int(p['spell'])
        if not client['names'].get(sp):
            raise SystemExit(f'tools/prof_specs.json: spell {sp} is not in the client (SpellName)')
        level, rank = 0, 0
        for q in p['quests']:
            if q not in att['quests']:
                raise SystemExit(f'tools/prof_specs.json: quest {q} of spell {sp} is not in AllTheThings')
            quests_used.add(q)
            f = facts.get(q) or {}
            level = max(level, att['quests'][q][1] or 0, f.get('lvl') or 0)
            rank = max(rank, (att.get('learned') or {}).get(q) or 0, f.get('learned') or 0)
            if f.get('cost'):
                QC[q] = ','.join(f'{i}:{n}' for i, n in f['cost'])
        unlocks = [x for x in (att.get('spec_blocks') or {}).get(p.get('block') or '', []) if x != sp and x in listed]
        SPEC[sp] = (f'{int(p["skill"])}:{p["group"]}:{int(p.get("needs") or 0)}:{rank}:{level}:'
                    + '.'.join(str(q) for q in p['quests']) + ':' + '.'.join(str(x) for x in unlocks))
    rep['specs'] = len(SPEC)
    return {'CRATE': CRATE, 'WRIT': WRIT, 'FAVORQ': FAVORQ, 'TFAC': TFAC, 'SPEC': SPEC, 'QC': QC, 'report': rep}


def empty():
    return {'P': [], 'R': {}, 'I': {}, 'G': {}, 'V': {}, 'RS': {}, 'S': {}, 'SP': {}, 'BOP': [], 'IT': [], 'SVC': {}, 'CD': {}, 'ST': {}, 'STN': {}, 'FN': {}, 'VC': {}, 'EV': {}, 'LATER': {}, 'SELF': {}, 'CDR': {}, 'N': {}, 'Q': {}, 'TR': {}, 'TT': {}, 'TS': {}, 'CAMP': [],
            'FAVOR': {'currency': FAVOR_CURRENCY, 'cert': {}, 'writ': {}, 'vendor': {'A': [], 'H': []}},
            'CRATE': {}, 'WRIT': {}, 'FAVORQ': {}, 'TFAC': {}, 'SPEC': {}, 'QC': {},
            'L': {}, 'TD': {}, 'client': '', 'source': '', 'report': {}}


# ---------------------------------------------------------------- writing
def lua_str(s):
    s = str(s)
    out = []
    for ch in s:
        if ch == '\\':
            out.append('\\\\')
        elif ch == '"':
            out.append('\\"')
        elif ord(ch) < 32 or ord(ch) == 127:
            out.append('\\%03d' % ord(ch))
        else:
            out.append(ch)
    return '"' + ''.join(out) + '"'


def _num_map(d, per_line=8, indent=4):
    parts = [f'[{k}] = {v}' for k, v in sorted(d.items())]
    rows = [', '.join(parts[i:i + per_line]) for i in range(0, len(parts), per_line)]
    pad = ' ' * indent
    return '{\n' + ''.join(f'{pad}    {r},\n' for r in rows) + pad + '}' if rows else '{}'


SERVICES = os.path.join(ROOT, 'tools', 'service_places.json')


def service_places(wago, path=SERVICES):
    """The auctioneers, bankers and mailboxes (questie_data.services), kept in tools/service_places.json for a machine without the download."""
    import questie_data
    new = questie_data.services(questie_data.area_zones(wago))
    if new is None:
        with open(path, encoding='utf-8') as fh:
            return json.load(fh)
    text = json.dumps(new, indent=1, sort_keys=True) + '\n'
    if not os.path.exists(path) or open(path, encoding='utf-8').read() != text:
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
    return new


def _str_map(d, per_line=4):
    parts = [f'[{k}] = {lua_str(v)}' for k, v in sorted(d.items())]
    rows = [', '.join(parts[i:i + per_line]) for i in range(0, len(parts), per_line)]
    return '{\n' + ''.join(f'        {r},\n' for r in rows) + '    }' if rows else '{}'


def _str_list(lst, indent, per_line=4):
    rows = [', '.join(lua_str(x) for x in lst[i:i + per_line]) for i in range(0, len(lst), per_line)]
    pad = ' ' * indent
    return '{\n' + ''.join(f'{pad}    {r},\n' for r in rows) + pad + '}' if rows else '{}'


def drop_recipes(data):
    """{npc: "item:skill line:rank,..."} the recipe items a mob drops (I's D<npc> sources), each with the
    skill line of its recipe (R) and the rank it needs (I): the boss view's group "Rezepte" (F-250) reads
    it outside the lazy table, as ns.PROF_DROPS."""
    skill_of = {}
    for sl, lines in (data.get('R') or {}).items():
        for line in lines:
            skill_of.setdefault(int(str(line).split(':')[0]), sl)
    out = {}
    for item, line in (data.get('I') or {}).items():
        f = str(line).split(':')
        if len(f) < 5:
            continue
        spell, rank = _int(f[0]), _int(f[1])
        sl = skill_of.get(spell)
        if not sl:
            continue
        for tok in ':'.join(f[4:]).split(','):
            m = re.match(r'^D(\d+)$', tok)
            if m:
                out.setdefault(int(m.group(1)), []).append(f'{int(item)}:{sl}:{rank}')
    return {npc: ','.join(sorted(v, key=lambda x: int(x.split(':')[0]))) for npc, v in out.items()}


def favor_items(data):
    """{item: 1 crate, 2 sealed crate, 3 writ} of CRATE and WRIT (ns.PROF_FAVOR_ITEMS)."""
    out = {}
    for item, line in (data.get('CRATE') or {}).items():
        out[int(item)] = 1
        sealed = _int(str(line).split(':')[3]) if str(line).count(':') >= 3 else 0
        if sealed:
            out.setdefault(sealed, 2)
    for item in (data.get('WRIT') or {}):
        out.setdefault(int(item), 3)
    return out


def render(data, built):
    out = ['-- GENERATED by tools/build_professions.py. Do not edit; rebuild instead.',
           f'-- Sources: the WoW Forever client tables ({data.get("client") or "none"}) and AllTheThings Forever data',
           f'-- ({att_data.ATT_LICENSE}; see LICENSES/) at {data.get("source") or "none"}.',
           '-- Recipe items AllTheThings has no source of: vendors and drops players recorded in Forever (tools/open_world.py,',
           '-- tools/open_drops.py; licences in LICENSES/THIRD-PARTY.md, D-201).',
           "-- The recipes of the raids' trash (token K<raid key>, F-383): " + RAID_CREDIT + '; see LICENSES/THIRD-PARTY.md.',
           *(line if line.startswith('--') else '-- ' + line for line in data.get('credits') or ()),
           '-- Where auctioneers, bankers and mailboxes stand (SVC): QuestieDB (GPL-3.0, see LICENSES/THIRD-PARTY.md; F-377).',
           'local _, ns = ...',
           '',
           '-- P: { skill line, key } in display order. R: [skill line] = recipes',
           '-- "spell:item:count:learn:yellow:grey:src" (item 0: an enchant or other spell; src: A learned with',
           '-- the profession, T1-T4 trainer tier, T0 trainer without tier, S a specialisation\'s trainer, I<item>',
           '-- recipe item (its own rank in I), N<npc> a trainer read in the game (then learn is that trainer\'s rank), Q<quest> a quest that',
           '-- teaches it itself (in Q; learn its learnedAt where the recipe has no other rank), empty unknown).',
           '-- I: [recipe item] = "spell:rank:faction:standing:sources" (F<price>@<standing><A|H> Merchant\'s Favor,',
           '-- V<npc> vendor, Q<quest> quest, D<npc> drop, Z<uiMapID> zone drop, K<raid key> trash of a raid, W world drop). G: [spell] =',
           '-- "item:n,..." reagents (only with the SpellReagents table). V: [item] = "copper:npc,..." a reagent or',
           '-- recipe item a vendor sells for gold: the price of one (BuyPrice / VendorStackCount, rounded up) and up',
           '-- to 6 vendors (known position first, both factions), each in N; an item without a vendor is not in V.',
           '-- RS: [reagent] = where it comes from besides V and the recipes: H<skill line>@<uiMapID>.<uiMapID> gathered',
           '-- (herbalism, mining, skinning, fishing; the zones), D<npc> drop (in N), Z<uiMapID> zone drop, W world drop,',
           '-- Q<quest> quest reward.',
           '-- S: [item] = copper a vendor pays for one (SellPrice) of a reagent not in V (the route\'s estimate).',
           '-- SP: [item] = copper a vendor pays for one (SellPrice) of a recipe\'s product (the route\'s sell value, F-243).',
           '-- CD: [spell] = "category:hours" a recipe with a cooldown (SpellCooldowns, SpellCategories, else',
           '-- tools/prof_cooldowns.json): no route step; the cooldown tab groups by category (0 none) from 20 hours on.',
           '-- ST: [spell] = the place a recipe needs besides anvil, forge and fire (the client\'s spell focus, F-366);',
           '-- STN: [focus] = "English name|German name".',
           '-- FN: [faction] = "English name|German name" of the reputations in I and of TFAC (F-367).',
           '-- VC: [recipe item] = "npc=i<item>:n+c<currency>:n,..." what a vendor asks besides gold. EV: [npc] = "W" a vendor only Winter',
           '-- Veil brings, "D" the Darkmoon Faire.',
           '-- LATER: [spell] = 1 a recipe one cannot have yet: no source names it, nobody saw it, a later phase in WoWSims',
           '-- for WoW Forever (MIT; LICENSES/WoWSims-MIT.txt; tools/prof_status.json); 2 the same without any word on the phase, 3 of them the Lunar Festival\'s in Classic.',
           '-- N: [npc] = "Name|uiMapID:x:y|A/H/" (English).',
           '-- Q: [quest] = "name|level|faction|giver|point": English name, quest level (0 unknown), A/H/empty, the giver',
           '-- (in N, 0 none), the quest\'s own start "uiMapID:x:y" or empty.',
           '-- CAMP: "item:skillLine:rank:useSpell:recipeSpell:slots:overItem".',
           '-- TR: [skill line] = { npc, ... } the trainers with a place (AllTheThings\' zone files), each in N.',
           '-- TT: [skill line] = { [npc] = the highest tier that trainer teaches (1 Apprentice ... 4 Artisan) }, from the tier',
           '-- lists AllTheThings names for him (F-412); a trainer of TR without an entry teaches no rank. TS: [skill line] =',
           '-- { [tier] = "I<item>,Q<quest>" } for a tier no trainer teaches: the book (a recipe item of I) or the quests (in Q).',
           '-- L: [spell] = copper a trainer read in the game asks. TD: [npc] = the time of its reading the data holds.',
           '-- F-345: CRATE: [Waylaid Crate] = "tier:made:favor:sealed:npcA.npcH:item:n,item:n,..." (tier 1-4, made 1 for',
           '-- crafted goods, the favor of the sealed crate, its item, the turn-in NPCs in N, 0 unknown; the bundles, one of',
           '-- them fills it). WRIT: [Craftsman\'s Writ] = "quest:item:n:rank:skill line:npc:faction:level:reputation:where"',
           '-- (the item asked, rank 2-4, the customer in N or 0, A/H/empty, reputation 0 unknown, without a customer the',
           '-- place "uiMapID/x/y" or empty). FAVORQ: [quest] =',
           '-- "favor|faction|pre|npc|name" the trade camp\'s one-time quests. TFAC: { A = faction id, H = ... } the trade',
           '-- factions. SPEC: [spell] = "skill line:group:needs:rank:level:quest.quest...:recipe.recipe..." the',
           '-- specialisations (group: the paths that exclude each other; the quests of both factions in Q; the recipes',
           '-- only that path learns). QC: [quest] = "item:n,..." what a specialisation quest asks to bring.',
           '-- IT: "item,item,..." the recipe items one can trade and learn without a standing (F-377). SVC: { A = the',
           '-- auctioneers, B = the bankers, M = the mailboxes }, each "uiMapID:x:y:side,...".',
           # the cooldown recipes once more, outside the lazy table: the cooldown exchange (F-232, D-163)
           # checks and reads them at login and on every message without building the data (D-28)
           '-- PROF_COOLDOWNS: CD again, read without building PROFESSIONS (Gear/ProfCooldowns.lua), and the cooldown',
           '-- spells that are no recipe (F-258, Dedicated Study): "category:hours:s", shown, never sent to the guild.',
           'ns.PROF_COOLDOWNS = {' + ','.join(f'[{k}]={lua_str(v)}' for k, v in
                                             sorted({**data['CD'], **(data.get('SELF') or {})}.items())) + '}',
           '-- PROF_CD_REAGENTS: [spell] = "item:n,..." the reagents of a cooldown recipe (G\'s), read without building',
           '-- PROFESSIONS (the missing materials of a ready line, F-258).',
           'ns.PROF_CD_REAGENTS = {' + ','.join(f'[{k}]={lua_str(v)}' for k, v in sorted((data.get('CDR') or {}).items())) + '}',
           '-- PROF_BOP: the reagents bound when picked up (F-242), read without building PROFESSIONS (Gear/ProfBound.lua).',
           'ns.PROF_BOP = {' + ','.join(f'[{k}]=true' for k in data.get('BOP') or []) + '}',
           '-- PROF_DROPS: [npc] = "item:skill line:rank,..." the recipe items a mob drops (I\'s D<npc>), read without',
           '-- building PROFESSIONS (the boss view of Dungeons and Raids, F-250).',
           'ns.PROF_DROPS = {' + ','.join(f'[{k}]={lua_str(v)}' for k, v in sorted(drop_recipes(data).items())) + '}',
           '-- PROF_FAVOR_ITEMS: [item] = 1 a Waylaid Crate, 2 a sealed crate, 3 a Craftsman\'s Writ (CRATE, WRIT; F-345): the',
           '-- item tooltip asks it before it builds PROFESSIONS.',
           'ns.PROF_FAVOR_ITEMS = {' + ','.join(f'[{k}]={v}' for k, v in sorted(favor_items(data).items())) + '}',
           '-- PROF_WRIT_QUESTS: [quest] = Craftsman\'s Writ (WRIT): the turn-in that measures a writ\'s reputation, read',
           '-- without building PROFESSIONS (D-28).',
           'ns.PROF_WRIT_QUESTS = {' + ','.join(f'[{int(str(v).split(":")[0])}]={int(k)}' for k, v in sorted((data.get('WRIT') or {}).items())) + '}',
           'ns.PROFESSIONS = {',
           f'    built = {lua_str(built)}, client = {lua_str(data.get("client") or "")}, source = {lua_str(data.get("source") or "")},',
           '    P = { ' + ', '.join(f'{{ {s}, {lua_str(k)} }}' for s, k in data['P']) + ' },',
           '    R = {']
    for sl, _ in data['P']:
        out.append(f'        [{sl}] = ' + _str_list(data['R'][sl], 8) + ',')
    out.append('    },')
    out.append('    I = ' + _str_map(data['I']) + ',')
    out.append('    G = ' + _str_map(data['G']) + ',')
    out.append('    V = ' + _str_map(data['V']) + ',')
    out.append('    RS = ' + _str_map(data.get('RS') or {}) + ',')
    out.append('    S = ' + _num_map(data['S'], per_line=10) + ',')
    out.append('    SP = ' + _num_map(data.get('SP') or {}, per_line=10) + ',')
    out.append('    CD = ' + _str_map(data['CD'], per_line=6) + ',')
    out.append('    ST = ' + _num_map(data.get('ST') or {}, per_line=12) + ',')
    out.append('    STN = ' + _str_map(data.get('STN') or {}, per_line=4) + ',')
    out.append('    FN = ' + _str_map(data.get('FN') or {}, per_line=3) + ',')
    out.append('    VC = ' + _str_map(data.get('VC') or {}, per_line=6) + ',')
    out.append('    EV = ' + _str_map(data.get('EV') or {}, per_line=10) + ',')
    out.append('    LATER = ' + _num_map(data.get('LATER') or {}, per_line=12) + ',')
    out.append('    N = ' + _str_map(data['N'], 3) + ',')
    out.append('    Q = ' + _str_map(data['Q'], 3) + ',')
    out.append('    TR = ' + _num_map({sl: '{ ' + ', '.join(str(n) for n in ids) + ' }' for sl, ids in (data.get('TR') or {}).items()},
                                  per_line=1) + ',')
    out.append('    TT = ' + _num_map({sl: '{ ' + ', '.join(f'[{n}] = {t}' for n, t in sorted(m.items())) + ' }'
                                       for sl, m in (data.get('TT') or {}).items()}, per_line=1) + ',')
    out.append('    TS = ' + _num_map({sl: '{ ' + ', '.join(f'[{t}] = "{v}"' for t, v in sorted(m.items())) + ' }'
                                       for sl, m in (data.get('TS') or {}).items()}, per_line=1) + ',')
    out.append('    CAMP = ' + _str_list(data['CAMP'], 4) + ',')
    out.append('    L = ' + _num_map(data.get('L') or {}, per_line=8) + ',')
    out.append('    TD = ' + _num_map(data.get('TD') or {}, per_line=6) + ',')
    F = data['FAVOR']
    vend = ', '.join(f'{k} = {{ {", ".join(str(n) for n in F["vendor"].get(k, []))} }}' for k in ('A', 'H'))
    out.append(f'    FAVOR = {{ currency = {F["currency"]}, vendor = {{ {vend} }},')
    out.append('        cert = ' + _num_map(F['cert'], indent=8) + ',')
    out.append('        writ = ' + _num_map(F['writ'], indent=8) + ',')
    out.append('    },')
    out.append('    CRATE = ' + _str_map(data.get('CRATE') or {}, per_line=2) + ',')
    out.append('    WRIT = ' + _str_map(data.get('WRIT') or {}, per_line=3) + ',')
    out.append('    FAVORQ = ' + _str_map(data.get('FAVORQ') or {}, per_line=2) + ',')
    tf = data.get('TFAC') or {}
    out.append('    TFAC = { ' + ', '.join(f'{k} = {int(v)}' for k, v in sorted(tf.items())) + ' },')
    out.append('    SPEC = ' + _str_map(data.get('SPEC') or {}, per_line=2) + ',')
    out.append('    QC = ' + _str_map(data.get('QC') or {}, per_line=3) + ',')
    out.append('    IT = ' + lua_str(','.join(str(i) for i in data.get('IT') or [])) + ',')
    out.append('    SVC = { ' + ', '.join(f'{k} = {lua_str(",".join(v))}' for k, v in sorted((data.get('SVC') or {}).items())) + ' },')
    out.append('}')
    # the addon builds the table on first use (Core/LazyData.lua)
    return lua_data.lazy('\n'.join(out) + '\n', 'PROFESSIONS', len(data['P']))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--wago', default=None, help='client tables (default: the newest copy of each table, tools/client_tables.py)')
    ap.add_argument('--att', default=ATT_CACHE, help=f'AllTheThings download (default {ATT_CACHE})')
    ap.add_argument('--scan-archive', default=build_scan_archive.ARCHIVE,
                    help='the scan archive whose merchant notes add vendors to V (default tools/scan_archive.json; "" for none)')
    ap.add_argument('--sv', nargs='*', help='Amisia SavedVariables with trainers read in the game (default: '
                    'those build_scan_archive finds)')
    ap.add_argument('--trainers', default=TRAINERS, help='the trainer archive (default tools/trainer_archive.json)')
    ap.add_argument('--specs', default=SPECS, help='the specialisations (default tools/prof_specs.json)')
    ap.add_argument('--writ-rep', default=WRIT_REP, help='the reputation writs gave (default tools/writ_rep.json)')
    ap.add_argument('--out', default=OUT)
    ap.add_argument('--empty', action='store_true', help='write the file without data')
    args = ap.parse_args(argv)
    if args.wago is None:
        import client_tables
        args.wago = client_tables.default_dir()
    if args.empty:
        data = empty()
    else:
        if not att_data.wago_csv(args.wago, 'ItemSparse'):
            raise SystemExit(f'no client tables in {args.wago} (or run with --empty)')
        att = read_att(args.att) if os.path.isdir(args.att) else empty_att()
        client = read_client(args.wago, att=args.att)
        if not client['sla']:
            raise SystemExit('no SkillLineAbility table: export it (export_db2.ps1 -Tables SkillLineAbility)')
        seen = read_seen_vendors(args.scan_archive) if args.scan_archive else {}
        svs = build_scan_archive.default_svs() if args.sv is None else args.sv
        trainers = update_trainers(svs, args.trainers)
        import client_tables
        known = known_item_ids(args.wago, *[d for _, d in client_tables.sources()])
        writ_rep = update_writ_rep(svs, args.writ_rep)
        more = open_sources()
        if more is None:
            raise SystemExit('the open sources are missing (build.py sources): without them recipes would lose their vendors; nothing written')
        data = combine(client, att, seen, read_cooldown_file(), trainers, known, read_specs(args.specs), writ_rep,
                       more=more)
        import build_enchants
        import wowsims_weights
        phases = wowsims_weights.load_phases()
        if phases is None:
            log('no WoWSims item database, tools/prof_status.json stays (build.py wowsims)')
        else:
            judged = [int(k[2:]) for k in build_enchants.load_status() if k.startswith('r:')]
            save_later(*later_recipes(data, phases, build_enchants.seen_in_forever(), judged), client['names'])
        data['LATER'] = load_later()
        data['SVC'] = service_places(args.wago)
        import open_world
        data['credits'] = [c for c in (open_world.foreverdb_credit(), open_world.EGLINK_CREDIT) if c]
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
        log(f'wrote {os.path.relpath(args.out, ROOT)} ({os.path.getsize(args.out) // 1024} KB)')
    rep = data.get('report', {})
    for sl, key in data['P']:
        log(f'  {key}: {len(data["R"][sl])} recipes')
    log(f'  recipe items: {len(data["I"])}, camp objects: {len(data["CAMP"])}, writs: {len(data["FAVOR"]["writ"])}, '
        f'SoD dropped: {rep.get("sod dropped", 0)}, reagents: {rep.get("reagents", "-")}')
    pr = rep.get('prices') or {}
    log(f'  vendor prices: {pr.get("items", 0)} items ({pr.get("reagents", 0)} reagents, {pr.get("recipe items", 0)} recipe items), '
        f'NPCs: {len(data["N"])}')
    tr = rep.get('trainers') or {}
    log(f'  trainers read in the game: {tr.get("read", 0)}, recipes with their rank: {tr.get("recipes", 0)}, '
        f'offers not in the data: {tr.get("offers not in the data", 0)}')
    log(f'  recipes a quest teaches: {rep.get("quest recipes", 0)}, phantom recipe items left out: '
        f'{rep.get("phantom items", 0)}')
    tr2 = rep.get('trade') or {}
    log(f'  crates: {tr2.get("crates", 0)} (without bundles: {tr2.get("crates without bundles") or "none"}, without favor: '
        f'{tr2.get("crates without favor") or "none"}), writs: '
        f'{tr2.get("writs", 0)} ({tr2.get("writs with reputation", 0)} with reputation), specialisations: {tr2.get("specs", 0)}')
    log(f'  recipe items only the open sources place: {rep.get("open sources", 0)}, of the raids\' trash: {rep.get("raid recipes", 0)}')
    marks = list((data.get('LATER') or {}).values())
    log(f'  recipes one cannot have yet: {marks.count(1)}, nobody knows: {len(marks) - marks.count(1)}')
    cd = rep.get('cooldowns') or {}
    log(f'  sell prices (estimate): {len(data["S"])} reagents; cooldown recipes: {cd.get("recipes", 0)} '
        f'(from the {cd.get("from", "-")})')


if __name__ == '__main__':
    main()
