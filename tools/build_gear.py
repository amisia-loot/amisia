"""Builds Amisia_Gear/Data/GearData.lua: every WoW Forever item a levelling character can wear, with
where it comes from. The addon's gear window (/amisia gear) reads it, asks the client for the
item's stats and picks the best item per slot and level range.

    python tools/build_gear.py [--att DIR] [--refresh-att] [--wago DIR] [--sv <Amisia.lua>...]
                               [--refresh-wowsrc] [--no-wowsrc] [--itemsparse CSV] [--out FILE]

Runs on the N100: everything it needs by default comes from the AllTheThings download and the
files in the repo. PC-only inputs are optional and only add to it.

What an item is (slot, armour or weapon type, required level, quality, bind type):
  - the Amisia item scan (`/amisia scan`): the scan dumps in the repo root, the SavedVariables
    Syncthing brings to ~/addons/_SavedVariables/Amisia.lua, those of an installed Forever client,
    or the files given with --sv. A scanned item's fields win, because the scan reads the live client;
  - else AllTheThings' export of the Forever client's item table (tools/att_data.py).
  The scanned stats go into ST; an item no scan given here has seen keeps the stats of the current
  GearData.lua (earlier scans), so a rebuild without SavedVariables loses none.

Where an item comes from (tools/att_data.py reads all of it, MIT licence, see LICENSES/):
  - AllTheThings' Forever data: quest rewards with minimum level, faction, zone and dungeon; boss
    drops per dungeon; rares, vendors and zone drops with their NPC; world drops; PvP rank gear;
    crafted items per profession. The authors' Classic folders (zzOLD) fill what the Forever
    folders do not have yet. ATT gives no quest level (the minimum level stands in), no NPC levels
    and no recipe skill.
  - The Amisia item collector (`scan.sources`): drops, merchants, quests and the auction house as a
    player met them. These names are German.
  - The Amisia source collector (`collect`, shared in the guild): quests with giver, rewards and
    level, vendors, drops of non-boss NPCs. Below ATT: a quest or NPC ATT knows keeps ATT's record,
    the observation adds what ATT lacks (so a quest reward ATT lists as missing gets its source).
  - The quest scan by id (/amisia scan quests, tools/scan_archive.json, D-104): the reward and choice
    items of a quest, where the probe found the reward functions (layout 2, 2.74.1). An item that no
    quest source names yet (AllTheThings or the collector) gets the quest as its source: AllTheThings'
    record where it knows the quest (level, faction, class), the collector's where it saw it, else the
    scanned title and level without a faction.
  - The client tables (--wago): the item every recipe makes (SpellEffect) and the skill it needs,
    the higher of SkillLineAbility's MinSkillLineRank and the RequiredSkillRank of the recipe item
    that teaches it (ItemXItemEffect, ItemSparse).
  - wowsrc.com dungeon loot pages (drop chances), kept parsed in tools/gear_wowsrc.json;
    --refresh-wowsrc downloads them again, --no-wowsrc leaves them out.
  - Item sources kept by hand in tools/forever_gear_sources.json (D-156): what the user saw in game or
    told, each entry with where it came from ("src"); added after all the others where none says the same.
    A bad entry stops the build (load_hand_sources).
  - QuestieDB's Forever data (tools/questie_data.py, GPL-3.0, D-157), read from its download in
    ~/addons/_cache/questiedb (`python3 tools/build.py questie`; this build never downloads it): NPC drops,
    objects, vendors and quest rewards, only for an item none of the sources above names (questie_sources).
  - The open community sources (D-201, tools/open_world.py, read from ~/addons/_cache: `python3 tools/build.py
    sources`; this build never downloads them): the vendors players saw in Forever (EG Link output, CC BY 4.0;
    ForeverDB, GPL-3.0 with its credit) as V/P sources for an item no record names that vendor for yet (before
    QuestieDB), and for every vendor record its price, the currencies and items it costs and the standing it asks
    for (vendor_prices: the game first, the collector's merchant window; then the community; the client's
    ItemSparse standing always wins). --no-open-sources leaves them out.

The scanned gear no source names at all goes to Amisia_Gear/Data/GearNoSource.lua (lazy GEAR_NOSRC, the
planner's "ohne bekannte Quelle", D-107): the rows and stats of GearData.lua without sources, minus test
and placeholder items, quality below uncommon, items without a scored stat, what is no gear and old raid
gear (no_source). An item that gets a source later is a normal entry of GearData.lua and leaves that file.

Instance ids (what GetInstanceInfo reports) come from the client tables UiMapAssignment and
AreaTable (<Table>[.<build>].csv in --wago, default the newest copy of each table of the export,
wago.tools' CSV exports and the copies ATT ships, tools/client_tables.py), from tools/forever_dungeons.json (with
forever_dungeons_client.json) and from the collector's drop notes; a dungeon without one is placed
by its name.

AMISIA_WOW_ROOT overrides the WoW install path.
"""
import argparse
import csv
import glob
import html
import json
import os
import re
import sys
import shutil
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import att_data  # noqa: E402  (the AllTheThings reader)
import questie_data  # noqa: E402  (the QuestieDB reader, D-157)
import open_raidloot  # noqa: E402  (the Forever raids' loot tables, F-319, D-239)
import web_sources  # noqa: E402  (the fan sites' parsed item pages, D-157 step 2; never fetches here)
import open_world  # noqa: E402  (vendors, prices and standings of the open community sources, D-201; the cache only)
import wowsims_weights  # noqa: E402  (WoWSims' item database: item sources, F-346, D-252; the cache only)
import lua_data  # noqa: E402  (the lazy form of the data file)
import build_scan  # noqa: E402  (scan dump parsing is shared)
import build_finds  # noqa: E402  (what players outside the guild sent, F-356)
import build_scan_archive  # noqa: E402  (the scan archive the builds read under the SavedVariables)
import modules  # noqa: E402  (where each Data/* file stands, F-228)

WOW_ROOT = os.environ.get('AMISIA_WOW_ROOT', r'C:\Program Files (x86)\World of Warcraft')
# Forever moved from the beta product folder to its own (2026-10-31); the old one still counts
# while it exists.
FOREVER_FLAVORS = ('_forever_', '_classic_beta_')
WOWSRC_JSON = os.path.join(HERE, 'gear_wowsrc.json')
FACTS = os.path.join(HERE, 'forever_dungeons.json')
# item sources kept by hand: facts the user saw in game or told, each with where it came from (D-156)
HAND = os.path.join(HERE, 'forever_gear_sources.json')
ITEMSPARSE_JSON = os.path.join(HERE, 'gear_itemsparse.json')
# the quest types the addon learned from the quest log (AmisiaDB.questtags), kept for good
QUEST_TAGS = os.path.join(HERE, 'quest_tag_archive.json')
QUEST_TAG_CODES = ('G', 'D', 'R', 'P')
WAGO = os.path.expanduser('~/addons/_wago')
# ItemSparse class bits of the nine Classic classes; a mask holding all of them limits nothing.
ALL_CLASSES = 1 | 2 | 4 | 8 | 16 | 64 | 128 | 256 | 1024
OUT = modules.data_file('GearData.lua')
NOSRC_OUT = modules.data_file('GearNoSource.lua')
GEAR_LUA = os.path.join(ROOT, 'Amisia', 'Gear', 'Gear.lua')   # the item library is the core's (F-228)
USER_AGENT = att_data.USER_AGENT

# Equipment slots worth planning. Shirts, tabards, bags and ammo are left out.
EQUIP = {
    'INVTYPE_HEAD', 'INVTYPE_NECK', 'INVTYPE_SHOULDER', 'INVTYPE_CLOAK', 'INVTYPE_CHEST', 'INVTYPE_ROBE',
    'INVTYPE_WRIST', 'INVTYPE_HAND', 'INVTYPE_WAIST', 'INVTYPE_LEGS', 'INVTYPE_FEET', 'INVTYPE_FINGER',
    'INVTYPE_TRINKET', 'INVTYPE_WEAPON', 'INVTYPE_2HWEAPON', 'INVTYPE_WEAPONMAINHAND',
    'INVTYPE_WEAPONOFFHAND', 'INVTYPE_SHIELD', 'INVTYPE_HOLDABLE', 'INVTYPE_RANGED', 'INVTYPE_RANGEDRIGHT',
    'INVTYPE_THROWN', 'INVTYPE_RELIC',
}
# An item dropped by more NPCs than this outside instances is a world drop, not a named mob's loot.
WORLD_DROP_NPCS = 6
# The planner is about levelling: Classic raids and their quests stay out. Their items are in the
# Forever client too, which is why the scan finds them. One that Forever opened stands in the dungeon facts as
# a raid (Onyxia's Lair) and counts as Forever's: build() takes it off this list (D-212).
RAIDS = {"Molten Core", "Onyxia's Lair", "Blackwing Lair", "Zul'Gurub", "Ruins of Ahn'Qiraj",
         "Temple of Ahn'Qiraj", "Naxxramas"}
# Classic items above this item level come from raids or raid quests (AQ rings, Path of the
# Protector, Darkmoon decks); Forever's own items (id 200000 and up) are not capped.
CLASSIC_MAX_ILVL = 65
FOREVER_IDS = 200000
# Quests of one faction that no source calls so (F-331): the giver stands in that faction's own city or home zone,
# and the players who turned the quest in were all of that side (EG Link turn_ins, 2026-12-19).
QUEST_SIDE = {
    96395: 'A',   # An Ancient Grudge, inside Hall of Thanes (entrance in Ironforge): Alliance 3, Horde 0
    96403: 'A',   # Important Heirlooms, Thom Filch in Ironforge: Alliance 3, Horde 0
    97282: 'H',   # Stormy Potential, Rezlak in Durotar: Horde 7, Alliance 0
}
# GM and test items the client knows but no player gets (names come in the client's language, so by id).
TEST_ITEMS = {8350}   # The 1 Ring
# The crafting professions by skill line, as the addon names them.
CRAFT_SKILLS = {171: 'alchemy', 164: 'blacksmithing', 333: 'enchanting', 202: 'engineering', 165: 'leatherworking',
                197: 'tailoring', 185: 'cooking', 129: 'firstaid', 755: 'jewelcrafting'}
# The name PvP rank gear gets as a source: ATT lists it per faction, not per quartermaster.
PVP_SOURCE = 'Rank Quartermaster'


def log(*a):
    print(*a, file=sys.stderr)


# ---------------------------------------------------------------- recipes (client tables)
def quest_learned(quests):
    """{recipe spell: the lowest learnedAt of the quests that teach it themselves} from att_data.load()'s
    quests (recipe() or r() in a quest's groups, its learnedAt; F-051): only quests that name a rank."""
    out = {}
    for q in (quests or {}).values():
        at = q.get('learnedAt') or 0
        for sp in q.get('recipes') or ():
            if at > 0:
                out[sp] = min(at, out.get(sp, at))
    return out


def client_crafts(wago_dir, att_crafted=(), quest_at=None):
    """{profession key: [(item, skill)]} of the client's recipes: the item a recipe makes (SpellEffect)
    and the skill it needs, the higher of SkillLineAbility's MinSkillLineRank and the RequiredSkillRank
    of the recipe item that teaches it; where both leave the fallback 1, the rank the quest that teaches
    the recipe asks (quest_at: quest_learned(), as build_professions.py's learn rank). Recipes in the
    Season of Discovery spell range count only for items AllTheThings lists as crafted for Forever (as
    in build_professions.py). Empty without the tables."""
    import build_professions
    client = build_professions.read_client(wago_dir)
    if not client['sla'] or not client['create']:
        return {}
    need = {}
    for r in att_data.wago_rows('ItemSparse', wago_dir):
        try:
            rank = int(r.get('RequiredSkillRank') or 0)
        except ValueError:
            continue
        if rank:
            need[int(r['ID'])] = rank
    taught = {}
    for item, spell in client['teach'].items():
        taught[spell] = max(taught.get(spell, 0), need.get(item, 0))
    lo, hi = build_professions.SOD_RANGE
    forever = {item for item, _ in att_crafted}
    out = {}
    for (line, spell), v in client['sla'].items():
        key, made = CRAFT_SKILLS.get(line), client['create'].get(spell)
        if not key or not made or (lo <= spell < hi and made[0] not in forever):
            continue
        skill = max(v['min'], taught.get(spell, 0), 1)
        if skill == 1 and (quest_at or {}).get(spell):
            skill = quest_at[spell]
        rows = out.setdefault(key, {})
        rows[made[0]] = min(skill, rows.get(made[0], skill))
    return {k: sorted(rows.items()) for k, rows in sorted(out.items())}


# ---------------------------------------------------------------- wowsrc.com
def refresh_wowsrc(path=WOWSRC_JSON):
    """Downloads every dungeon loot page wowsrc lists and keeps what lies in each boss section."""
    def get(url):
        req = urllib.request.Request(url, headers={'User-Agent': USER_AGENT})
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.read().decode('utf-8')
    sitemap = get('https://wowsrc.com/sitemap-0.xml')
    slugs = sorted(set(re.findall(r'https://wowsrc.com/loot/([a-z0-9-]+)/', sitemap)))
    dungeons = []
    for slug in slugs:
        page = get(f'https://wowsrc.com/loot/{slug}/')
        dungeons.append(parse_wowsrc(page, slug))
        time.sleep(1)
    with open(path, 'w', encoding='utf-8') as fh:
        json.dump({'fetched': time.strftime('%Y-%m-%d'), 'dungeons': dungeons}, fh, ensure_ascii=False, indent=1)
    log(f'wowsrc: {len(dungeons)} dungeons -> {os.path.relpath(path, ROOT)}')


def parse_wowsrc(page, slug):
    name = html.unescape(re.search(r'<h1[^>]*>(.*?)</h1>', page, re.S).group(1)).strip()
    bosses = []
    for boss, body in re.findall(r'<section class="bc" id="[^"]*"[^>]*>\s*<h2[^>]*>(.*?)</h2>(.*?)</section>', page, re.S):
        items = []
        for tip in re.findall(r'data-tip="([^"]*)"', body):
            d = json.loads(html.unescape(tip))
            items.append({'n': d.get('n'), 'l': d.get('l'), 'd': d.get('d'), 'nw': bool(d.get('nw'))})
        bosses.append({'name': html.unescape(boss).strip(), 'items': items})
    return {'slug': slug, 'name': name, 'bosses': bosses}


# ---------------------------------------------------------------- ItemSparse (client item table)
def client_item_ids(wago_dir):
    """The item ids of the client's own ItemSparse table; None without the table."""
    path = att_data.wago_csv(wago_dir, 'ItemSparse') if wago_dir and os.path.isdir(wago_dir) else None
    if not path:
        return None
    with open(path, encoding='utf-8', newline='') as fh:
        return {int(r['ID']) for r in csv.DictReader(fh) if (r.get('ID') or '').isdigit()}


def client_reputation(wago_dir):
    """{item id: (faction id, standing)} of the client's ItemSparse table: the reputation an item
    asks for (MinFactionID, MinReputation 0 hated .. 7 exalted); {} without the table."""
    path = att_data.wago_csv(wago_dir, 'ItemSparse') if wago_dir and os.path.isdir(wago_dir) else None
    if not path:
        return {}
    out = {}
    with open(path, encoding='utf-8', newline='') as fh:
        for r in csv.DictReader(fh):
            try:
                iid, fac, rep = int(r['ID']), int(r.get('MinFactionID') or 0), int(r.get('MinReputation') or 0)
            except ValueError:
                continue
            if fac > 0 and 0 <= rep <= 7:
                out[iid] = (fac, rep)
    return out


def item_reputation(client, att_rep, community=None):
    """{item id: (faction id, standing)}: the client's ItemSparse (client_reputation) where it names a
    faction, else what ForeverDB says (community, open_world.item_standings: its client or seen rows, D-201), else
    AllTheThings' minReputation of the item (att_data.load()['item_rep']): ItemSparse leaves some reputation
    goods at MinFactionID 0 (the Barkskin Burrow quartermaster's, 274417 and others)."""
    out = dict(att_rep or {})
    out.update(community or {})
    out.update(client or {})
    return out


def client_named_ids(wago_dir):
    """The item ids the client names at all: its tables ItemSparse and Item together; None without
    ItemSparse. Item has ids ItemSparse lacks: items the server alone describes, and only once it
    reveals them (in 1.60.1.70959 most loot of the dungeons for level 55 to 60: 22267 Spellweaver's
    Turban answers in game, and ItemSparse has no row for it)."""
    known = client_item_ids(wago_dir)
    if known is None:
        return None
    path = att_data.wago_csv(wago_dir, 'Item')
    if path:
        with open(path, encoding='utf-8', newline='') as fh:
            known |= {int(r['ID']) for r in csv.DictReader(fh) if (r.get('ID') or '').isdigit()}
    return known


# The first item id of Forever's own set pieces. The client's ItemSet table also carries the sets of Classic and of
# Season of Discovery (pieces up to 251771 in 1.60.1.71037), which ItemSparse lacks because Forever has no such
# items; Forever's own pieces begin at 278476 (Scale of the Gods). Only those are worth a question to the client.
FOREVER_SET_PIECES = 270000


def set_items_unseen(wago_dir, seen):
    """Forever's set pieces (FOREVER_SET_PIECES and up) of the client's item sets (ItemSet) that neither
    ItemSparse nor a scan (seen) describes yet: pieces the server keeps back until it reveals them
    (1.60.1.71037: the 18 Forever Tier 0.5 sets 2098-2115 with 108 pieces, and 11 more). /amisia scan gear
    asks for them, so the sets reach the planner after the reveal. An empty set without the tables."""
    path = att_data.wago_csv(wago_dir, 'ItemSet') if wago_dir and os.path.isdir(wago_dir) else None
    sparse = client_item_ids(wago_dir)
    if not path or sparse is None:
        return set()
    out = set()
    with open(path, encoding='utf-8', newline='') as fh:
        for r in csv.DictReader(fh):
            for i in range(17):
                v = r.get(f'ItemID_{i}') or ''
                iid = int(v) if v.isdigit() else 0
                if iid >= FOREVER_SET_PIECES and iid not in sparse and iid not in seen:
                    out.add(iid)
    return out


def client_known(ids, wago_dir):
    """The ids of ids one of the client's item tables names (client_named_ids; an id both lack does
    not exist in Forever: /amisia scan gear would ask for it in vain). Without the tables, all of them."""
    known = client_named_ids(wago_dir)
    if known is None:
        return list(ids)
    kept = [i for i in ids if i in known]
    if len(kept) < len(ids):
        log(f'scan gear: {len(ids) - len(kept)} ids left out, the client has no such item')
    return kept


def itemsparse_path(arg):
    """--itemsparse: a CSV file, or a folder holding ItemSparse.csv or ItemSparse.<build>.csv (the
    newest build)."""
    if not os.path.isdir(arg):
        return arg
    path = att_data.wago_csv(arg, 'ItemSparse')
    if not path:
        raise SystemExit(f'no ItemSparse[.<build>].csv in {arg}')
    return path


def refresh_itemsparse(csv_path, scan_items, path=ITEMSPARSE_JSON):
    """Keeps what the addon needs from an ItemSparse export: class limits, weapon speed and the
    profession an item needs to be worn (engineering goggles).

    The export is the user's own: tools/export_db2.ps1 on the PC (product wow_classic_beta, with
    hotfixes), or wago.tools' ItemSparse CSV export (tools/fetch_tables.py, D-101)."""
    import csv
    classes, delay, skill = {}, {}, {}
    with open(csv_path, encoding='utf-8') as fh:
        for row in csv.DictReader(fh):
            iid = int(row['ID'])
            it = scan_items.get(iid)
            if not it or it['equipLoc'] not in EQUIP:
                continue
            mask = int(row.get('AllowableClass') or -1)
            if mask > 0 and mask & ALL_CLASSES != ALL_CLASSES:
                classes[str(iid)] = mask & ALL_CLASSES
            d = int(row.get('ItemDelay') or 0)
            if d > 0 and it['classID'] == build_scan.CLASS_WEAPON:
                delay[str(iid)] = d
            line = int(row.get('RequiredSkill') or 0)
            if line > 0:
                skill[str(iid)] = [line, int(row.get('RequiredSkillRank') or 0)]
    with open(path, 'w', encoding='utf-8') as fh:
        json.dump({'source': os.path.basename(csv_path), 'classes': classes, 'delay': delay, 'skill': skill}, fh,
                  indent=0, sort_keys=True)
    log(f'itemsparse: {len(classes)} class-limited items, {len(delay)} weapon speeds, {len(skill)} need a profession '
        f'-> {os.path.relpath(path, ROOT)}')


# ---------------------------------------------------------------- learned quest types (AmisiaDB.questtags)
def quest_tags_from_sv(db):
    """{quest id: code} of a SavedVariables' AmisiaDB.questtags (G group or elite, D dungeon, R raid,
    P PvP), checked as the addon checks it."""
    q = db.get('questtags') if isinstance(db, dict) else None
    lst = q.get('list') if isinstance(q, dict) else None
    if not isinstance(lst, dict):
        return {}
    return {k: v for k, v in lst.items()
            if isinstance(k, int) and not isinstance(k, bool) and 0 < k <= 9999999 and v in QUEST_TAG_CODES}


def load_quest_tags(path=QUEST_TAGS):
    if not os.path.exists(path):
        return {'updated': None, 'tags': {}}
    with open(path, encoding='utf-8') as fh:
        arch = json.load(fh)
    arch.setdefault('tags', {})
    return arch


def update_quest_tags(dbs, path=QUEST_TAGS, today=None):
    """Joins the SavedVariables' learned quest types into the archive (a later file wins, nothing is
    dropped) and writes it when it changed; returns {quest id: code}."""
    arch = load_quest_tags(path)
    tags = dict(arch['tags'])
    for db in dbs:
        for qid, code in quest_tags_from_sv(db).items():
            tags[str(qid)] = code
    if tags != arch['tags'] or not os.path.exists(path):
        arch = {'updated': today or time.strftime('%Y-%m-%d'),
                'tags': dict(sorted(tags.items(), key=lambda kv: int(kv[0])))}
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(json.dumps(arch, indent=1) + '\n')
        log(f'{os.path.relpath(path, ROOT)}: {len(tags)} learned quest types')
    return {int(k): v for k, v in tags.items() if v in QUEST_TAG_CODES}


# ---------------------------------------------------------------- the quest scan by id (D-104)
def scan_quest_info(scans):
    """{quest id: (level, type code)} of the quest scan (build_scan_archive.id_scans): the quest level
    where the client gave one, else the difficulty level (0 unknown), and G/D/R/P or ''."""
    out = {}
    for part in ((scans or {}).get('quests') or {}).values():
        for qid, f in part.items():
            lvl = f.get('qlevel') or f.get('level') or 0
            old = out.get(qid, (0, ''))
            out[qid] = (old[0] or (lvl if 0 < lvl <= 99 else 0), old[1] or f.get('tag') or '')
    return out


def apply_quest_scan(src, info):
    """The quest records of src (Q: name, quest level, minimum level, faction, zone, quest id, ...) with
    the scanned level where theirs is 0. In place; returns how many took one."""
    n = 0
    for i, rec in enumerate(src.rows):
        if rec[0] != 'Q' or len(rec) < 7 or rec[2]:
            continue
        lvl = (info.get(rec[6]) or (0, ''))[0]
        if lvl:
            src.rows[i] = rec[:2] + (lvl,) + rec[3:]
            n += 1
    return n


TOP_ILVL = 55       # from here on an item nobody knows a level of is one of level 60 (the dungeon sets' vendors)
LOW_ILVL = 15


def quest_level(rec):
    """The level a quest is done at: about four below its own, never before it can be taken; a class quest is given at its level."""
    least = rec[3] or 0
    if least and len(rec) > 7 and rec[7]:
        return least
    return max(least, (rec[2] or 0) - 4)


def settle_levels(src, keep):
    """The level an item counts from, once every quest level is known (apply_quest_scan). A quest record without any level
    says nothing (the same quest often stands there twice); an item still at 0 takes the client's usual gap of five under
    its item level, so no level 60 set reaches the lists of level 10 (D-288). In place; how many changed."""
    n = 0
    for iid, row in keep.items():
        it, nums, level = row[0], row[1], row[2]
        recs = [src.rows[i - 1] for i in nums]
        new = level
        quests = [quest_level(r) for r in recs if r[0] == 'Q' and (r[2] or r[3])]
        if quests and all(r[0] == 'Q' for r in recs):
            new = max(level, min(quests))
        ilvl = it['ilvl'] or 0
        if not new and ilvl >= LOW_ILVL:
            new = 60 if ilvl >= TOP_ILVL else ilvl - 5
        if new != level:
            keep[iid] = row[:2] + (new,) + row[3:]
            n += 1
    return n


def scan_quest_tags(qtags, info):
    """The learned quest types with the scanned ones where the quest log taught none."""
    out = dict(qtags)
    for qid, (_, tag) in info.items():
        if tag in QUEST_TAG_CODES and qid not in out:
            out[qid] = tag
    return out


def scan_quest_rewards(scans):
    """{quest id: {'title', 'level', 'items': [item ids, rewards then choices]}} of the quest scan's
    lines with rewards (layout 2); the English title where an English client scanned it, else the
    first language's. Empty without such lines."""
    out = {}
    parts = (scans or {}).get('quests') or {}
    for loc in sorted(parts, key=lambda x: (x not in ('enUS', 'enGB'), x)):
        for qid, f in parts[loc].items():
            items = [i for i, _ in f.get('rewards') or []] + list(f.get('choices') or [])
            if not items:
                continue
            lvl = f.get('qlevel') or f.get('level') or 0
            r = out.setdefault(qid, {'title': f.get('title') or '', 'level': lvl if 0 < lvl <= 99 else 0, 'items': []})
            for i in items:
                if i not in r['items']:
                    r['items'].append(i)
    return out


# ---------------------------------------------------------------- joining
class Sources:
    """Interns source records so items can point at them by number."""

    def __init__(self):
        self.rows, self.index = [], {}
        self.prices = {}   # what vendors ask for an item: {item: {npc: (copper, standing, costs)}} (D-201)
        self.loot = {}     # what a raid boss drops that is no gear: {npc: [item]} (F-289)
        self.raid_list = {}  # what the Forever raids' loot tables name: {raid key: {boss or '': [item]}} (F-319)

    def add(self, *rec):
        rec = tuple(rec)
        while rec and rec[-1] is None:
            rec = rec[:-1]
        if rec not in self.index:
            self.index[rec] = len(self.rows) + 1
            self.rows.append(rec)
        return self.index[rec]


# Vendors by name that sell for battleground reputation but carry no PvP title in our data (the hand file's
# "pvp_vendors": the Darkspear Islands quartermasters the fan site names without an NPC id; user 2026-11-20)
PVP_VENDOR_NAMES = set()


def is_pvp_vendor(title, name=None):
    """PvP rank quartermasters: their gear needs an honour rank, not just gold."""
    title = str(title or '')
    # the battleground supply officers (Silverwing, Arathor, Frostwolf...) sell for reputation with the
    # battleground: PvP as well (user 2026-11-20)
    return ('Quartermaster' in title and ('Armor' in title or 'Accessories' in title or 'Weapons' in title)
            or 'Legacy' in title
            or 'Supply Officer' in title or (name is not None and str(name) in PVP_VENDOR_NAMES))


def zone_name(const):
    """A map constant as a name: STORMWIND_CITY -> Stormwind City (the fallback when the client
    has no name for the uiMapID)."""
    return ' '.join(w.capitalize() for w in const.split('_')).replace("'S ", "'s ")


def load_facts(path=FACTS):
    """The dungeon facts with the client's instance ids filled in (build_dungeons.merge)."""
    import build_dungeons
    with open(path, encoding='utf-8') as fh:
        return build_dungeons.merge(json.load(fh), build_dungeons.load_client())


# ---------------------------------------------------------------- item sources kept by hand (D-156)
# kind -> (required fields, optional fields) besides "kind" and "src"
HAND_KINDS = {
    'D': (('dungeon', 'boss', 'npc'), ()),                      # a boss drop in a dungeon or raid of the facts
    'Q': (('quest',), ('name', 'level', 'min', 'faction')),     # a quest reward
    'V': (('npc', 'name', 'zone'), ('faction',)),               # sold by a vendor
    'R': (('npc', 'name', 'zone'), ()),                         # a rare mob's drop
    'W': ((), ('npc', 'name', 'zone')),                         # a world drop, or a named mob's outside instances
}
HAND_IDS = ('npc', 'quest', 'zone')
HAND_TEXTS = ('dungeon', 'boss', 'name')


class HandSourceError(ValueError):
    """A bad entry of tools/forever_gear_sources.json: the build stops with what is wrong."""


def _positive_id(v):
    return isinstance(v, int) and not isinstance(v, bool) and v > 0


def load_hand_holidays(path=HAND):
    """{item id: why} of the hand file's "holiday" object: items of a holiday (a Winter Veil hat a boss drops only
    then) that the gear data leaves out (user 2026-11-20). A missing file or object: none."""
    if not path or not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        try:
            data = json.load(fh)
        except ValueError as e:
            raise HandSourceError(f'{os.path.basename(path)}: no valid JSON ({e})')
    h = data.get('holiday') if isinstance(data, dict) else None
    if h is None:
        return {}
    if not isinstance(h, dict):
        raise HandSourceError(f'{os.path.basename(path)}: "holiday" must be an object {{"<item id>": "why"}}')
    out = {}
    for key, why in h.items():
        if not (isinstance(key, str) and key.isdigit() and int(key) > 0) or not (isinstance(why, str) and why.strip()):
            raise HandSourceError(f'{os.path.basename(path)}: holiday "{key}" needs an item id and a reason')
        out[int(key)] = why
    return out


def load_hand_pvp_vendors(path=HAND):
    """{vendor name: why} of the hand file's "pvp_vendors" object (vendors that count as PvP, P)."""
    if not path or not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        data = json.load(fh)
    v = data.get('pvp_vendors') if isinstance(data, dict) else None
    if v is None:
        return {}
    if not isinstance(v, dict) or not all(isinstance(k, str) and k.strip() and isinstance(w, str) and w.strip()
                                          for k, w in v.items()):
        raise HandSourceError(f'{os.path.basename(path)}: "pvp_vendors" must be {{"<vendor name>": "why"}}')
    return dict(v)


def load_hand_sources(path=HAND, facts=()):
    """{item id: [entry dict, ...]} of the hand file, checked strictly: a known kind, its fields (none
    missing, none unknown), positive ids, non-empty names and src, a dungeon key of the facts and for D
    the boss's NPC id where the facts' boss order names it. A missing file is no hand source."""
    if not path or not os.path.exists(path):
        return {}
    name = os.path.basename(path)
    with open(path, encoding='utf-8') as fh:
        try:
            data = json.load(fh)
        except ValueError as e:
            raise HandSourceError(f'{name}: no valid JSON ({e})')
    if not isinstance(data, dict) or not isinstance(data.get('items'), dict):
        raise HandSourceError(f'{name}: needs an object "items" ({{"<item id>": [entries]}})')
    by_key = {f['key']: f for f in facts or () if f.get('key')}
    out = {}
    for key, entries in data['items'].items():
        if not (isinstance(key, str) and key.isdigit() and int(key) > 0):
            raise HandSourceError(f'{name}: "{key}" is no item id')
        iid = int(key)
        if not isinstance(entries, list) or not entries:
            raise HandSourceError(f'{name}: item {iid} needs a list of entries')
        for n, e in enumerate(entries, 1):
            where = f'{name}: item {iid}, entry {n}'
            if not isinstance(e, dict):
                raise HandSourceError(f'{where}: not an object')
            kind = e.get('kind')
            if kind not in HAND_KINDS:
                raise HandSourceError(f'{where}: unknown kind {kind!r} (one of {", ".join(HAND_KINDS)})')
            need, may = HAND_KINDS[kind]
            for f in need + ('src',):
                if e.get(f) in (None, ''):
                    raise HandSourceError(f'{where}: kind {kind} needs "{f}"')
            extra = set(e) - set(need) - set(may) - {'kind', 'src'}
            if extra:
                raise HandSourceError(f'{where}: kind {kind} has no field(s) {", ".join(sorted(extra))}')
            if not isinstance(e['src'], str) or not e['src'].strip():
                raise HandSourceError(f'{where}: "src" must say where the fact came from')
            for f in HAND_IDS:
                if f in e and not _positive_id(e[f]):
                    raise HandSourceError(f'{where}: "{f}" must be a positive whole number, not {e[f]!r}')
            for f in HAND_TEXTS:
                if f in e and (not isinstance(e[f], str) or not e[f].strip()):
                    raise HandSourceError(f'{where}: "{f}" must be a name')
            for f in ('level', 'min'):
                if f in e and not (isinstance(e[f], int) and not isinstance(e[f], bool) and 0 <= e[f] <= 60):
                    raise HandSourceError(f'{where}: "{f}" must be a level 0-60, not {e[f]!r}')
            if 'faction' in e and e['faction'] not in ('A', 'H'):
                raise HandSourceError(f'{where}: "faction" is "A" or "H", not {e["faction"]!r}')
            if kind == 'W' and ('npc' in e) != ('name' in e):
                raise HandSourceError(f'{where}: a named mob\'s drop (W) needs both "npc" and "name"')
            if kind == 'D':
                fact = by_key.get(e['dungeon'])
                if fact is None:
                    raise HandSourceError(f'{where}: no dungeon "{e["dungeon"]}" in forever_dungeons.json')
                order, npcs = fact.get('order') or [], fact.get('npcs') or []
                if e['boss'] in order and len(npcs) == len(order):
                    known = npcs[order.index(e['boss'])]
                    if known and known != e['npc']:
                        raise HandSourceError(f'{where}: {e["boss"]} of {fact["name"]} is NPC {known}, not {e["npc"]}')
            out.setdefault(iid, []).append(dict(e))
    return out


class Places:
    """Dungeons and raids by ATT instance, name or instance id: (name, instance id, area id).

    The name is the one tools/forever_dungeons.json gives a dungeon (else ATT's); the instance id
    comes from the client's UiMapAssignment and AreaTable tables (via the ATT reader), the facts file
    (with tools/forever_dungeons_client.json), or what the collector's drop notes reported (learn())."""

    def __init__(self, att, facts=()):
        self.facts = list(facts or ())
        self.att = {}       # ATT instance id -> [name, instance id, area id]
        self.by_key = {}    # dungeon_key(name) -> the same list
        # an instance whose wings are dungeons of their own (the facts' part and att_wing: the halves of
        # Blackrock Spire, the Scarlet Monastery's four wings; D-106): dungeon_key(part) -> {ATT wing
        # header: fact}, the facts in their order; its ATT instance's place carries the part's name and
        # split() gives a boss the wing it stands in
        self.wings, self.first_wing = {}, {}
        for f in self.facts:
            if f.get('part') and f.get('att_wing'):
                pk = dungeon_key(f['part'])
                self.wings.setdefault(pk, {})[f['att_wing']] = f
                self.first_wing.setdefault(pk, f)
        self.npc_wing = {}    # ATT NPC id -> its wing header
        self.boss_wing = {}   # (part key, norm_name(boss)) -> wing header (ATT's NPCs and encounters)
        part_iids = {}
        for iid in sorted(att.get('instances', {})):
            i = att['instances'][iid]
            pk = next((k for k in (dungeon_key(i['name']), dungeon_key(i.get('stem') or '')) if k in self.wings), None)
            if pk:
                part = next(iter(self.wings[pk].values()))['part']
                place = [part, i.get('mapID') or self.first_wing[pk].get('inst'), i.get('area')]
                part_iids[iid] = pk
                self.att[iid] = place
                for n in [part, i['name']]:
                    self.by_key.setdefault(dungeon_key(n), place)
                continue
            fact = self._fact(i['name'], i.get('area')) or self._fact(i.get('stem'), None)
            name = fact['name'] if fact else i['name']
            place = [name, i.get('mapID') or (fact or {}).get('inst'), i.get('area') or (fact or {}).get('area')]
            self.att[iid] = place
            for n in [name, i['name']] + list((fact or {}).get('aliases') or []):
                self.by_key.setdefault(dungeon_key(n), place)
        for nid, n in sorted((att.get('npcs') or {}).items()):
            pk = part_iids.get(n.get('inst'))
            if pk and n.get('wing') in self.wings[pk]:
                self.npc_wing[nid] = n['wing']
                if n.get('name'):
                    self.boss_wing.setdefault((pk, norm_name(n['name'])), n['wing'])
        for eid, e in sorted((att.get('encounters') or {}).items()):
            pk = part_iids.get(e.get('inst'))
            if pk and e.get('wing') in self.wings[pk] and e.get('name'):
                self.boss_wing.setdefault((pk, norm_name(e['name'])), e['wing'])
        for f in self.facts:
            place = self.by_key.get(dungeon_key(f['name'])) or [f['name'], f.get('inst'), f.get('area')]
            for n in [f['name']] + list(f.get('aliases') or []):
                self.by_key.setdefault(dungeon_key(n), place)

    def _fact(self, name, area):
        if area:
            for f in self.facts:
                if f.get('area') == area:
                    return f
        key = dungeon_key(name or '')
        for f in self.facts:
            if key and key in {dungeon_key(n) for n in [f['name']] + list(f.get('aliases') or [])}:
                return f
        return None

    def of_att(self, iid):
        return tuple(self.att[iid]) if iid in self.att else (None, None, None)

    def of_name(self, name):
        """By name: exactly, else by containment ("Scarlet Monastery - Armory")."""
        key = dungeon_key(name or '')
        place = self.by_key.get(key)
        if place is None and key:
            near = sorted((abs(len(k) - len(key)), k) for k in self.by_key if k and (k in key or key in k))
            place = self.by_key[near[0][1]] if near else None
        return tuple(place) if place else (None, None, None)

    def of_instance(self, inst):
        for place in self.att.values():
            if inst and place[1] == inst:
                return tuple(place)
        return (None, None, None)

    def split(self, place, boss=None, npc=None, wing=None):
        """place (name, instance id, area id) as of_att()/of_name()/of_instance() give it; for the part of
        an instance whose wings are dungeons of their own (D-106) the place of the wing: the given ATT wing
        header, else the wing of the NPC (its ATT header), else of the boss's name (ATT's NPCs and
        encounters of the instance), else the part's first wing (the facts' order: Lower Blackrock Spire,
        the Graveyard; trash and unknown names). Any other place stays as it is."""
        name = place[0] if place else None
        pk = dungeon_key(name or '')
        wings = self.wings.get(pk)
        if not wings:
            return place
        w = wing if wing in wings else None
        if w is None and npc is not None:
            w = self.npc_wing.get(npc)
        if w is None and boss:
            w = self.boss_wing.get((pk, norm_name(boss)))
        f = wings.get(w) or self.first_wing[pk]
        # a wing has no area of its own: with the part's the addon would show the part's name alone (F-328)
        area = None if f.get('wing') else place[2] or f.get('area')
        return (f['name'], place[1] or f.get('inst'), area)

    def boss_in(self, place, boss):
        """(boss, ATT wing header or None) of a boss name that ends in its wing, "Hydrospawn (East)", as a page of a
        whole instance writes it (Dire Maul, F-328): the name without it and the wing; any other name as it is."""
        m = re.match(r'^(.+) \(([^()]+)\)$', boss or '')
        for w, f in (self.wings.get(dungeon_key((place or (None,))[0] or '')) or {}).items():
            if m and f.get('wing') == m.group(2):
                return m.group(1), w
        return boss, None

    def page_name(self, place, wing):
        """The name of a wing as the pages of one wing write it ("Scarlet Monastery - Armory"), None without a wing."""
        f = (self.wings.get(dungeon_key((place or (None,))[0] or '')) or {}).get(wing)
        return f"{f['part']} - {f['wing']}" if f else None

    def quest_wings(self, place, q):
        """The wings a quest of a part's instance belongs to (D-106): its own ATT wing header, else the
        wings whose maps it names, else the wings of the NPCs its objectives name (every wing it needs, in the facts' order), else the part's
        first wing. [place] for a place of no such instance."""
        pk = dungeon_key((place or (None,))[0] or '')
        wings = self.wings.get(pk)
        if not wings:
            return [place]
        if q.get('wing') in wings:
            return [self.split(place, wing=q['wing'])]
        # the maps the quest names, where each wing has its own (the facts' wing_maps: Dire Maul, F-328)
        maps = set(q.get('maps') or [])
        named = {w for w, f in wings.items() if maps & set(f.get('wing_maps') or [])}
        if named:
            return [self.split(place, wing=f['att_wing']) for f in self.facts if f.get('att_wing') in named
                    and f is wings[f['att_wing']]]
        need = {self.npc_wing.get(t) for t in q.get('targets') or []} & set(wings)
        if not need:
            return [self.split(place)]
        return [self.split(place, wing=f['att_wing']) for f in self.facts if f.get('att_wing') in need
                and f is wings[f['att_wing']]]

    def learn(self, inst, name):
        """An instance id a drop note reported for a dungeon name: kept where the id was unknown."""
        if not inst or not name:
            return
        place = self.by_key.get(dungeon_key(name))
        if place is not None and not place[1]:
            place[1] = inst


def norm_name(s):
    return re.sub(r'[^a-z0-9]+', '', (s or '').lower())


def drop_chance(text):
    """Percent from a dungeon page's chance ("12.5%", "<0.1%"); unknown counts as certain."""
    m = re.search(r'([\d.]+)', str(text or ''))
    if not m:
        return 100.0
    v = float(m.group(1))
    return v / 2 if str(text).lstrip().startswith('<') else v


def dungeon_key(name):
    """Dungeon names differ between the sources ("The Deadmines", "Deadmines", "Scarlet Monastery -
    Armory"); this key compares them by containment."""
    return re.sub(r'^the', '', norm_name(name))


def pick_id(ids, scan_items, new_in_forever=False):
    """The item id a dungeon page's name means: one the Forever scan knows, the Forever remake
    (id 200000 and up) when the page marks the item new, else the Classic original."""
    ids = sorted(i for i in (ids or ()) if i in scan_items)
    if not ids:
        return None
    if new_in_forever:
        return ids[-1]
    old = [i for i in ids if i < 200000]
    return old[0] if old else ids[0]


def fill_boss_npcs(src, names=None):
    """The NPC id of a D record (its 7th field, F-269) where another record of the same dungeon and boss
    names exactly one, else by name in names ({npc id: name} or a list of them: QuestieDB's and ATT's; NPCs
    of one name give the lowest id; a note like "(East)" or "(Rare)" aside): the portrait and the client's name follow the NPC, not the name. In
    place; returns how many it filled."""
    def bare(name):
        # "Bannok Grimaxe (Rare)", "Zevrim Thornhoof (East)": the name without its note
        return norm_name(re.sub(r'\s*\([^)]*\)\s*$', '', str(name)))

    by_name = {}
    for source in (names if isinstance(names, (list, tuple)) else [names or {}]):
        for nid, name in source.items():
            if isinstance(nid, int) and nid > 0 and isinstance(name, str):
                by_name.setdefault(bare(name), set()).add(nid)
    npcs = {}
    for rec in src.rows:
        if rec[0] == 'D' and len(rec) > 6 and isinstance(rec[6], int) and rec[6] > 0:
            npcs.setdefault((rec[1], bare(rec[2])), set()).add(rec[6])
    n = 0
    for i, rec in enumerate(src.rows):
        if rec[0] != 'D' or (len(rec) > 6 and rec[6]):
            continue
        known = npcs.get((rec[1], bare(rec[2])))
        if not known and rec[2] != 'Trash':
            known = by_name.get(bare(rec[2]))
            # NPCs of one name (Forever's copies of a Classic NPC): the lowest id, as the addon's BossNpc
            known = {min(known)} if known else None
        if known and len(known) == 1:
            src.rows[i] = tuple(rec[:6]) + (None,) * (6 - len(rec[:6])) + (next(iter(known)),)
            n += 1
    return n


def learn_zone_names(collected, observed):
    """{zone name in the client's language: uiMapID}: the older collector notes name an NPC's zone ("[2115] @Tirisfal"), the
    newer records have its position. An NPC in both teaches the name; the map most of them stand on wins."""
    votes = {}
    obs = observed or {}
    for texts in (collected or {}).values():
        for text in texts:
            n = build_scan.parse_note(text)
            if not n or not n.get('id') or not n.get('place') or n.get('itype'):
                continue
            pos = next((r['pos'] for r in ((obs.get(k) or {}).get(n['id']) for k in ('s', 'w')) if r and r.get('pos')), None)
            if pos and pos[0] and pos[0] > 0:
                votes.setdefault(n['place'], {}).setdefault(pos[0], set()).add(n['id'])
    out = {}
    for name, by in votes.items():
        ui, ids = max(by.items(), key=lambda kv: (len(kv[1]), -kv[0]))
        if 2 * len(ids) > sum(len(v) for v in by.values()):
            out[name] = ui
    return out


# where a source record has its zone and its NPC id
NPC_FIELDS = {'V': (2, 6), 'P': (2, 6), 'R': (3, 4), 'W': (4, 5)}


def one_record_per_npc(nums, rows):
    """An item's source numbers with each vendor and mob once. Several collectors and lists name the same NPC: with an id and
    without (older notes), with its zone as a map or only as a name, with another language's name. Left out: a record with
    only a name beside one with that name and an id; of several with the same id those without a map, or on the map of a fuller
    one. A mob seen in two zones keeps both."""
    def parts(num):
        r = rows[num - 1]
        f = NPC_FIELDS.get(r[0])
        if not f:
            return None
        zone, npc = (r[i] if len(r) > i else None for i in f)
        return 'V' if r[0] in ('V', 'P') else 'W', r[1], zone if zone and zone > -1000000 else None, npc

    info = {n: parts(n) for n in nums}
    named = {(p[0], p[1]) for p in info.values() if p and p[3]}
    if any(p is None or p[1] != '?' for p in info.values()):
        named |= {('V', '?'), ('W', '?')}      # an NPC nobody could name says nothing beside a real source
    best = {}
    for n in nums:
        p = info[n]
        if p and p[3]:
            r = rows[n - 1]
            # the fullest first: a map, a rare as a rare, then what else it says (faction, title); the earlier source on a tie
            rank = (p[2] is not None, r[0] in ('R', 'P'), sum(1 for x in r[2:] if x not in (None, 0)))
            best.setdefault((p[0], p[3]), []).append((rank, -nums.index(n), n))
    keep = set()
    for lst in best.values():
        zones = set()
        for _rank, _i, n in sorted(lst, reverse=True):
            zone = info[n][2]
            if not zones or (zone is not None and zone not in zones and None not in zones):
                keep.add(n)
                zones.add(zone)
    return [n for n in nums if not info[n] or (n in keep if info[n][3] else not info[n][1] or (info[n][0], info[n][1]) not in named)]


def merge_dungeon_sources(nums, rows):
    """One boss is often listed by several sources. A dungeon page with a drop chance wins over the
    others for that dungeon; otherwise the same boss is kept once, and "Trash" goes when a boss of
    that dungeon is named."""
    recs = [(n, rows[n - 1]) for n in nums]
    with_chance = [dungeon_key(r[1]) for _, r in recs if r[0] == 'D' and len(r) > 3 and r[3]]
    named = {dungeon_key(r[1]) for _, r in recs if r[0] == 'D' and r[2] != 'Trash'}
    out, seen = [], set()

    def related(a, b):
        return a in b or b in a

    for n, r in recs:
        if r[0] == 'D':
            key = dungeon_key(r[1])
            chance = len(r) > 3 and r[3]
            # a record with a drop chance always stays; the others give way to it, and trash to a boss
            if not chance and any(related(key, k) for k in with_chance):
                continue
            if not chance and r[2] == 'Trash' and any(related(key, k) for k in named):
                continue
            sig = (key, norm_name(r[2]))
            if sig in seen:
                continue
            seen.add(sig)
        out.append(n)
    return out


PREV_STUB = r'''
return function(src)
    local ns = {}
    local f = assert(loadstring(src, "@GearData.lua"))
    setfenv(f, {})
    f("Amisia", ns)
    local d, out = ns.GEAR, {}
    if not d then return out end
    for id, row in pairs(d.I) do
        local only = true
        for i = 11, #row do
            local rec = d.S[row[i]]
            if not rec or rec[1] ~= "Q" then only = false end
        end
        out[id] = { "INVTYPE_" .. row[1], row[2], row[3], row[4], row[5], row[6], row[7], row[8], only and #row > 10 }
    end
    return out
end
'''


def previous_items(path=OUT):
    """{item id: item dict} of the I table of a generated GearData.lua: what earlier scans said about
    the items (slot, class, subclass, quality, bind, item level, class mask). Its level column is the
    planner's level, not the item's required level; for an item whose only sources were quests it
    holds a quest level, so there it is given as 0 (unknown) and the quest data sets it again."""
    if not os.path.exists(path):
        return {}
    from lupa.lua51 import LuaRuntime
    lua = LuaRuntime(register_eval=False, register_builtins=False, unpack_returned_tuples=True)
    with open(path, encoding='utf-8') as fh:
        rows = lua.execute(PREV_STUB)(lua_data.eager(fh.read()))
    out = {}
    for iid, r in rows.items():
        loc, cls, sub, level, q, bind, ilvl, mask, quest_only = (r[i] for i in range(1, 10))
        out[int(iid)] = {'name': '', 'q': int(q or 0), 'ilvl': int(ilvl or 0), 'min': 0 if quest_only else int(level or 0),
                         'classID': int(cls or 0), 'subclassID': int(sub or 0), 'equipLoc': loc, 'icon': '',
                         'bind': int(bind or 0), 'classes': int(mask or 0), 'stats': ''}
    return out


def item_master(scan_items, att_items, prev_items=None, names=None):
    """The items the build knows: ATT's export of the client's item table; over it what the last
    GearData.lua said (earlier scans; the required level stays ATT's where ATT has one); over both a
    scanned item's fields (the scan reads the live client). names fills missing names."""
    out = {iid: dict(it) for iid, it in (att_items or {}).items()}
    for iid, it in (prev_items or {}).items():
        base = out.get(iid)
        out[iid] = dict(it)
        if base:
            out[iid].update(name=base.get('name') or '', min=base.get('min') or it['min'], skill=base.get('skill') or 0,
                            classes=it.get('classes') or base.get('classes') or 0)
    for iid, name in (names or {}).items():
        if iid in out and not out[iid].get('name'):
            out[iid]['name'] = name
    for iid, it in (scan_items or {}).items():
        if not it.get('equipLoc') and iid in out:
            # an itemNames-only record (name and quality): what else ATT knows stays
            out[iid].update({k: v for k, v in it.items() if v})
            continue
        base = out.get(iid, {})
        out[iid] = dict(base, **it)
        for k in ('classes', 'skill'):
            if base.get(k):
                out[iid][k] = base[k]
    return out


def is_junk(name):
    """Test, unused and old items by name; ATT's export marks retired ones "OLD<name>"."""
    name = name or ''
    return bool(build_scan.JUNK_NAME.search(name)) or bool(re.match(r'OLD[A-Z]', name))


# ---------------------------------------------------------------- QuestieDB (D-157)
def questie_sources(questie, src, places, facts, quests, npcs, zone_ref, npc_zone, quest_rec, obs, obs_quest,
                    skip=()):
    """{item id: [(kind for the counts, source number), ...]} from QuestieDB (tools/questie_data.py) for the
    items not in skip (the ones another source names already). An NPC that the dungeon facts name as a boss
    gives a D record of that dungeon under the facts' boss name (X for a raid of the facts); another NPC inside
    a dungeon a D record when AllTheThings calls it a boss, else the dungeon's trash; outside instances a rare
    (QuestieDB rank 2 or 4, or AllTheThings' rare) an R record, any other mob a W record with its levels and
    zone. More than WORLD_DROP_NPCS mobs (bosses aside) make one world drop with their level range (and their
    zone when they share one). An object gives its dungeon's trash inside one, else a W record of its name and
    zone. A vendor gives V (P for a PvP rank quartermaster; AllTheThings' record where it knows the NPC), a
    quest Q (AllTheThings' record, else the collector's, else QuestieDB's). Raids outside the facts and
    instances Amisia does not know are left out, as for AllTheThings' drops."""
    if not questie:
        return {}
    qn, qo, qq = questie.get('npcs') or {}, questie.get('objects') or {}, questie.get('quests') or {}
    zones, area_inst = questie.get('zones') or {}, questie.get('area_inst') or {}
    area_names = questie.get('area_names') or {}
    boss_of = {}   # npc id -> (fact, boss name of the facts' order)
    for f in facts or ():
        for b, n in zip(f.get('order') or [], f.get('npcs') or []):
            if n:
                boss_of.setdefault(n, (f, b))

    def place_of(area):
        """(inside an instance, its dungeon place or None for one Amisia does not know, uiMapID or None).
        An area of the open world without a map of its own whose name is a dungeon's (QuestieDB files the
        mobs of Blackrock Spire under such an area) counts as that dungeon."""
        inst = area_inst.get(area)
        if inst:
            place = places.of_instance(inst)
            return True, (place if place[0] else None), None
        if area not in zones and area in area_names:
            place = places.by_key.get(dungeon_key(area_names[area]))
            if place is not None:
                return True, tuple(place), None
        return False, None, zones.get(area)

    def boss_rec(nid):
        f, boss = boss_of[nid]
        place = places.of_name(f['name'])
        if not place[0]:
            place = (f['name'], f.get('inst'), f.get('area'))
        dname, inst, area = places.split(place, boss, nid)
        if f.get('kind') == 'raid':
            return 'raid', src.add('X', dname, boss, inst or 0, area or 0, 1, 0)
        return 'dungeon', src.add('D', dname, boss, None, inst, area, nid)

    def zone_of(n, att_npc):
        ui = place_of(n.get('zone'))[2]
        return zone_ref(ui or npc_zone(att_npc))

    out = {}
    for iid in sorted(questie.get('items') or {}):
        if iid in skip:
            continue
        it = questie['items'][iid]
        recs = []
        # --- drops of NPCs
        bosses, others = [], []
        for nid in it['npcs']:
            n = qn.get(nid)
            if nid in boss_of:
                bosses.append(boss_rec(nid))
                continue
            if not n or not n.get('name'):
                continue
            an = npcs.get(nid)
            inside, place, _ = place_of(n.get('zone'))
            if inside:
                if not place:
                    continue   # an instance Amisia does not know
                dname, inst, area = places.split(place, n['name'], nid)
                if dname in RAIDS:
                    continue
                if an and 'boss' in an.get('kinds', ()):
                    bosses.append(('dungeon', src.add('D', dname, an.get('name') or n['name'], None, inst, area, nid)))
                else:
                    others.append(('trash', dname, n))
            elif n.get('rank') in (2, 4) or (an and 'rare' in an.get('kinds', ())):
                others.append(('rare', nid, n))
            else:
                others.append(('mob', nid, n))
        recs += bosses
        if len(others) > WORLD_DROP_NPCS:
            dungeons = {o[1] for o in others if o[0] == 'trash'}
            if len(dungeons) == 1 and all(o[0] == 'trash' for o in others):
                recs.append(('world', src.add('W', f'Trash ({dungeons.pop()})', 0, 0)))
            else:
                outside = [o[2] for o in others if o[0] != 'trash']
                lo = min((n['min'] for n in outside if n.get('min')), default=0)
                hi = max((n['max'] for n in outside if n.get('max')), default=0)
                zs = {zone_of(o[2], npcs.get(o[1])) for o in others if o[0] != 'trash'}
                zone = zs.pop() if len(zs) == 1 else None
                recs.append(('world', src.add('W', None, lo, hi or lo, zone)))
        else:
            for kind, key, n in others:
                if kind == 'trash':
                    recs.append(('world', src.add('W', f'Trash ({key})', 0, 0)))
                elif kind == 'rare':
                    recs.append(('rare', src.add('R', n['name'], n.get('max') or 0, zone_of(n, npcs.get(key)), key)))
                else:
                    recs.append(('world', src.add('W', n['name'], n.get('min') or 0, n.get('max') or 0,
                                                  zone_of(n, npcs.get(key)), key)))
        # --- objects (chests and the like)
        objs = []
        for oid in it['objects']:
            o = qo.get(oid)
            if not o or not o.get('name'):
                continue
            inside, place, ui = place_of(o.get('zone'))
            if inside:
                if not place:
                    continue
                dname = places.split(place)[0]
                if dname in RAIDS:
                    continue
                objs.append(('W', f'Trash ({dname})', 0, 0))
            else:
                objs.append(('W', o['name'], 0, 0, zone_ref(ui)))
        if len(objs) > WORLD_DROP_NPCS:
            zs = {r[4] if len(r) > 4 else None for r in objs}
            objs = [('W', None, 0, 0, zs.pop() if len(zs) == 1 else None)]
        recs += [('world', src.add(*r)) for r in objs]
        # --- vendors
        for nid in it['vendors']:
            n, an = qn.get(nid) or {}, npcs.get(nid)
            if an:
                k = 'P' if is_pvp_vendor(an.get('title')) else 'V'
                recs.append(('pvp' if k == 'P' else 'vendor',
                             src.add(k, an.get('name') or n.get('name') or f'NPC {nid}', zone_of(n, an),
                                     an.get('faction') or n.get('friendly'), an.get('title'), None, nid)))
            elif n.get('name'):
                k = 'P' if is_pvp_vendor(n.get('title')) else 'V'
                recs.append(('pvp' if k == 'P' else 'vendor',
                             src.add(k, n['name'], zone_of(n, None), n.get('friendly'), n.get('title'), None, nid)))
        # --- quest rewards
        for qid in it['quests']:
            aq = quests.get(qid)
            num = quest_rec(qid, aq) if aq else None
            if aq and num is None:
                continue   # a raid quest
            if num is None and qid in (obs.get('q') or {}):
                num = obs_quest(qid, obs['q'][qid])
            if num is None:
                q = qq.get(qid)
                if not q or not q.get('name'):
                    continue
                inside, place, ui = place_of(q.get('zone'))
                if inside and place and places.split(place)[0] in RAIDS:
                    continue
                dname = places.split(place)[0] if place else None
                num = src.add('Q', q['name'], q.get('level') or 0, q.get('min') or 0, q.get('faction'),
                              zone_ref(ui), qid, q.get('classes') or 0, dname)
            recs.append(('quest', num))
        seen, uniq = set(), []
        for kind, num in recs:
            if num not in seen:
                seen.add(num)
                uniq.append((kind, num))
        if uniq:
            out[iid] = uniq
    return out



# ---------------------------------------------------------------- fan-site item pages (D-157, step 2)
def foreverdb_records(items, src, places, facts, quests, npcs, zone_ref, npc_zone, quest_rec, obs, obs_quest,
                      name_of=None, skip=()):
    """{item id: [(kind for the counts, source number), ...]} from ForeverDB's item sources (open_world.foreverdb_items,
    F-272) for the items not in skip. PvP rank gear gives P (the rank quartermaster of its side, as AllTheThings'
    PvP gear); a mob the dungeon facts name as a boss, or a dungeon boss row, D of that dungeon under the facts'
    name (X for a raid of the facts; a raid outside them and an instance Amisia does not know are left out); a mob
    AllTheThings places inside a dungeon D when it calls it a boss, else that dungeon's trash; a rare
    R, another mob W with its zone and NPC (more than WORLD_DROP_NPCS mobs one world drop); a quest Q
    (AllTheThings' record, else the collector's, else ForeverDB's title, level, side and map); an object W of its
    name. name_of(npc) is the name of an NPC ForeverDB gives none for; without one "NPC n" (the game names it from
    the NPC scan, ns.NpcName)."""
    if not items:
        return {}
    boss_of = {}   # npc id -> (fact, boss name of the facts' order)
    boss_name = {}  # (fact name, norm boss name) -> (fact, boss name)
    for f in facts or ():
        for b, n in zip(f.get('order') or [], f.get('npcs') or []):
            if n:
                boss_of.setdefault(n, (f, b))
        for b in f.get('order') or []:
            boss_name.setdefault((f['name'], norm_name(b)), (f, b))

    def fact_rec(f, boss, nid=None):
        place = places.of_name(f['name'])
        if not place[0]:
            place = (f['name'], f.get('inst'), f.get('area'))
        nid = nid or dict(zip(f.get('order') or [], f.get('npcs') or [])).get(boss)
        dname, inst, area = places.split(place, boss, nid)
        if f.get('kind') == 'raid':
            return 'raid', src.add('X', dname, boss, inst or 0, area or 0, 1, 0)
        return 'dungeon', src.add('D', dname, boss, None, inst, area, nid)

    def npc_name(nid, given):
        an = npcs.get(nid) or {}
        return given or an.get('name') or (name_of(nid) if name_of else None)

    # a Forever raid's boss named by its creature (Sylvestris Dusksong of "Sylvestris and Stormwraith"): the same boss
    for f in facts or ():
        if f.get('kind') == 'raid':
            by_npc = dict(zip(f.get('npcs') or [], f.get('order') or []))
            for nid, lead in [(n, n) for n in by_npc if n] + [tuple(x) for x in f.get('also') or ()]:
                if by_npc.get(lead) and npc_name(nid, None):
                    boss_name.setdefault((f['name'], norm_name(npc_name(nid, None))), (f, by_npc[lead]))

    out = {}
    for iid in sorted(items):
        if iid in skip:
            continue
        recs, mobs = [], []
        for r in items[iid]:
            k = r['k']
            if k == 'p':
                recs.append(('pvp', src.add('P', PVP_SOURCE, None, r.get('side') or None)))
            elif k in ('m', 'R'):
                nid = r['npc']
                if nid in boss_of:
                    recs.append(fact_rec(*boss_of[nid], nid))
                    continue
                an = npcs.get(nid) or {}
                if an.get('inst') is not None:
                    # inside an instance (AllTheThings): its boss a D record, any other mob its trash; a raid's and
                    # an unknown instance's are left out
                    place = places.of_att(an['inst'])
                    if not place[0]:
                        continue
                    dname, inst, area = places.split(place, an.get('name'), nid)
                    if dname in RAIDS:
                        continue
                    if 'boss' in an.get('kinds', ()):
                        recs.append(('dungeon', src.add('D', dname, an.get('name') or r.get('name'), None, inst, area,
                                                        nid)))
                    else:
                        recs.append(('world', src.add('W', f'Trash ({dname})', 0, 0)))
                    continue
                # a Forever NPC no source names: "NPC n", which the game names from the NPC scan (ns.NpcName)
                name = npc_name(nid, r.get('name')) or f'NPC {nid}'
                if k == 'R' or 'rare' in (npcs.get(nid) or {}).get('kinds', ()):
                    recs.append(('rare', src.add('R', name, 0, zone_ref(npc_zone(npcs.get(nid), r.get('map'))), nid)))
                else:
                    mobs.append((nid, name, r.get('map')))
            elif k == 'd':
                place = places.of_instance(r['inst'])
                if not place[0]:
                    continue   # an instance Amisia does not know
                hit = next((boss_name[(f['name'], norm_name(r['boss']))] for f in facts or ()
                            if (f['name'], norm_name(r['boss'])) in boss_name
                            and dungeon_key(places.split(place)[0] or '') in
                            {dungeon_key(x) for x in [f['name']] + list(f.get('aliases') or [])}), None)
                if hit:
                    recs.append(fact_rec(*hit))
                    continue
                dname, inst, area = places.split(place, r['boss'])
                if dname in RAIDS:
                    continue
                recs.append(('dungeon', src.add('D', dname, r['boss'], None, inst, area, None)))
            elif k == 'q':
                qid = r['quest']
                aq = quests.get(qid)
                num = quest_rec(qid, aq) if aq else None
                if aq and num is None:
                    continue   # a raid quest
                if num is None and qid in (obs.get('q') or {}):
                    num = obs_quest(qid, obs['q'][qid])
                if num is None:
                    num = src.add('Q', r.get('title') or f'Quest {qid}', r.get('level') or 0, 0, r.get('side'),
                                  zone_ref(r.get('map')), qid, 0, None)
                recs.append(('quest', num))
            elif k == 'o':
                recs.append(('world', src.add('W', r['name'], 0, 0)))
        if len(mobs) > WORLD_DROP_NPCS:
            zs = {zone_ref(npc_zone(npcs.get(nid), ui)) for nid, _, ui in mobs}
            recs.append(('world', src.add('W', None, 0, 0, zs.pop() if len(zs) == 1 else None)))
        else:
            for nid, name, ui in mobs:
                an = npcs.get(nid) or {}
                recs.append(('world', src.add('W', name, an.get('min') or 0, an.get('max') or 0,
                                              zone_ref(npc_zone(an, ui)), nid)))
        seen, uniq = set(), []
        for kind, num in recs:
            if num not in seen:
                seen.add(num)
                uniq.append((kind, num))
        if uniq:
            out[iid] = uniq
    return out


def wowsims_records(found, src, places, facts, quests, npcs, zone_ref, npc_zone, quest_rec, obs, obs_quest,
                    area_ui=None, closed=(), skip=()):
    """{item id: [(kind for the counts, source number), ...]} from WoWSims' item database (F-346, D-252;
    wowsims_weights.load_item_sources) for the items not in skip. An NPC drop goes as ForeverDB's mob rows do
    (foreverdb_records: the facts' boss, AllTheThings' boss or trash of a dungeon, a rare, a mob of its zone); a mob
    neither knows inside a dungeon, and WoWSims' "Trash", is that dungeon's trash; a chest or other name of a
    dungeon ("Gordok Tribute", "Sothos and Jarien's Heirlooms") a D record of that name; "World Drop" and "Multiple
    NPCs" a world drop (of the zone, outside an instance). A raid of AllTheThings' Classic raids is left out (its
    loot tables come from elsewhere); a Forever raid's drops go as X through the facts. A quest is AllTheThings'
    record, else the collector's, else WoWSims' title, side and zone; a vendor (a PvP rank or battleground
    quartermaster as P) AllTheThings' NPC record where it has one. area_ui: {AreaTable id: uiMapID}."""
    if not found:
        return {}
    area_ui = area_ui or {}
    zones = found.get('zones') or {}
    att_known = {nid for nid, n in (npcs or {}).items() if isinstance(n, dict) and n.get('name')}
    bosses = {n for f in facts or () for n in (f.get('npcs') or ()) if n}
    raid_keys = {dungeon_key(n) for f in facts or () if f.get('kind') == 'raid'
                 for n in [f['name']] + list(f.get('aliases') or [])}

    def raid_boss(dname, name):
        """The boss of the facts a chest of a Forever raid belongs to: a boss of that name, else the raid's last boss that
        is no bonus boss (the chest after the end boss: "Cache of the Warden" is Sonya Darkhallow's, whose leg tokens
        GEAR BL names), never a row of its own."""
        f = next((f for f in facts or () if f.get('kind') == 'raid' and dungeon_key(dname) in
                  {dungeon_key(n) for n in [f['name']] + list(f.get('aliases') or [])}), None)
        order = list((f or {}).get('order') or [])
        hit = next((b for b in order if norm_name(b) == norm_name(name or '')), None)
        if hit or not order:
            return hit or name
        if f.get('final') in order:
            return f['final']
        bonus = set(f.get('bonus') or ())
        enc = dict(zip(order, f.get('enc') or []))
        return next((b for b in reversed(order) if enc.get(b) not in bonus and b not in bonus), order[-1])

    def ui_of(area):
        return area_ui.get(area) if area else None

    def dungeon(area, boss=None, npc=None):
        """(name, instance id, area id) of the instance an area is, None outside one; '' for an instance Amisia does
        not know or a Classic raid Forever has not opened (left out)."""
        zname, itype = zones.get(area) or (None, 0)
        if not zname or not itype:
            return None
        place = places.of_name(zname)
        if not place[0]:
            return ''   # an instance Amisia does not know (a Classic raid Forever has not opened among them)
        place = places.split(place, boss, npc)
        if place[0] in closed or (place[0] in RAIDS and dungeon_key(place[0]) not in raid_keys):
            return ''
        return place

    mob_rows, direct = {}, {}
    for iid in sorted(found.get('items') or {}):
        if iid in skip:
            continue
        rows, recs = [], []
        for r in found['items'][iid]:
            k, area = r['k'], r.get('area')
            if k == 'drop':
                npc, name = r.get('npc'), r.get('name')
                if npc and (npc in att_known or npc in bosses):
                    rows.append({'k': 'm', 'npc': npc, 'name': name, 'map': ui_of(area)})
                    continue
                place = dungeon(area, None if (name or '').lower() in ('trash', 'multiple npcs') else name, npc)
                if place == '':
                    continue
                if place:
                    if npc or (name or '').lower() in ('trash', 'multiple npcs'):
                        recs.append(('world', src.add('W', f'Trash ({place[0]})', 0, 0)))
                    elif dungeon_key(place[0]) in raid_keys:
                        # a chest of a Forever raid ("Cache of the Warden"): a raid source at its boss (raid_boss)
                        recs.append(('raid', src.add('X', place[0], raid_boss(place[0], name), place[1] or 0,
                                                     place[2] or 0, 1, 0)))
                    else:
                        recs.append(('dungeon', src.add('D', place[0], name, None, place[1], place[2], None)))
                elif npc:
                    rows.append({'k': 'm', 'npc': npc, 'name': name, 'map': ui_of(area)})
                elif (name or '').lower() in ('world drop', 'multiple npcs', 'trash'):
                    recs.append(('world', src.add('W', None, 0, 0, zone_ref(ui_of(area)))))
                elif name:
                    recs.append(('world', src.add('W', name, 0, 0, zone_ref(ui_of(area)))))
            elif k == 'quest':
                rows.append({'k': 'q', 'quest': r['quest'], 'title': r.get('title'), 'side': r.get('side'),
                             'map': ui_of(area)})
            elif k == 'vendor':
                nid = r['npc']
                n = (npcs or {}).get(nid) or {}
                title = n.get('title')
                kind = 'P' if is_pvp_vendor(title, r.get('name')) else 'V'
                recs.append(('pvp' if kind == 'P' else 'vendor',
                             src.add(kind, n.get('name') or r.get('name') or f'NPC {nid}', zone_ref(npc_zone(n, ui_of(area))) if n else zone_ref(ui_of(area)),
                                     n.get('faction') or r.get('side'), title, None, nid)))
        if rows:
            mob_rows[iid] = rows
        if recs:
            direct[iid] = recs
    names = found.get('npcs') or {}
    out = foreverdb_records(mob_rows, src, places, facts, quests, npcs, zone_ref, npc_zone, quest_rec, obs, obs_quest,
                            name_of=names.get)
    for iid, recs in direct.items():
        lst = out.setdefault(iid, [])
        have = {num for _, num in lst}
        for kind, num in recs:
            if num not in have:
                have.add(num)
                lst.append((kind, num))
    return out


def web_records(entries_of, src, places, facts, quests, npcs, zone_ref, zone_text_ref, zone_ids, quest_rec, obs,
                obs_quest, skip=()):
    """{item id: [(kind for the counts, source number), ...]} from one site's parsed item pages
    (tools/web_sources.py load(): {item id: [entries]}) for the items not in skip. The pages name NPCs by name
    only: a name that the dungeon facts list as a boss gives a D record of that dungeon (X for a raid of the
    facts), in the dungeon the page names, else the one dungeon whose boss it is; another creature the page files as a
    dungeon drop a D record under the page's name, any other drop inside a dungeon of Amisia that dungeon's trash; outside a rare (the page's "rare") an R record, any other a W record with its
    zone; a drop without a creature but with a zone a world drop of that zone. A vendor gives V (P for a PvP rank
    quartermaster), with AllTheThings' NPC where exactly one NPC carries that name; a quest Q (AllTheThings' or the
    collector's record where they know it); an object W with its name and zone. Raids outside the facts, unknown
    instances, crafted items (the client's recipes say more) and a drop the page knows nothing of are left out."""
    if not entries_of:
        return {}
    bosses = {}   # norm_name(boss) -> [(fact, boss name)]
    for f in facts or ():
        for b in f.get('order') or []:
            bosses.setdefault(norm_name(b), []).append(f)
    by_name = {}  # norm_name(npc name) -> [ATT npc ids]
    for nid, n in sorted((npcs or {}).items()):
        if n.get('name'):
            by_name.setdefault(norm_name(n['name']), []).append(nid)

    def named(f, key):
        return key in {dungeon_key(n) for n in [f['name']] + list(f.get('aliases') or [])}

    def dungeon_of(name):
        """(place, fact or None) of a dungeon or raid name the page gives, or (None, None)."""
        if not name:
            return None, None
        key = dungeon_key(name)
        place = places.by_key.get(key)
        fact = next((f for f in facts or () if named(f, key)), None)
        if place is None and fact is None:
            return None, None
        return tuple(place) if place else (fact['name'], fact.get('inst'), fact.get('area')), fact

    def boss_rec(f, boss):
        b = next(x for x in f.get('order') or [] if norm_name(x) == norm_name(boss))
        nid = dict(zip(f.get('order') or [], f.get('npcs') or [])).get(b)
        place = places.of_name(f['name'])
        if not place[0]:
            place = (f['name'], f.get('inst'), f.get('area'))
        dname, inst, area = places.split(place, b, nid)
        if f.get('kind') == 'raid':
            return 'raid', src.add('X', dname, b, inst or 0, area or 0, 1, 0)
        return 'dungeon', src.add('D', dname, b, None, inst, area, nid if isinstance(nid, int) and nid > 0 else None)

    def att_npc(name):
        ids = by_name.get(norm_name(name)) or []
        return (ids[0], npcs[ids[0]]) if len(ids) == 1 else (None, None)

    def zone_of(name):
        """A zone the page names: its uiMapID (zone_ids: norm_name(zone name) -> uiMapID), else a zone key of
        its own (the name)."""
        if not name:
            return None
        return zone_ref((zone_ids or {}).get(norm_name(name))) or zone_text_ref(name)

    out = {}
    for iid in sorted(entries_of):
        if iid in skip:
            continue
        recs = []
        for e in entries_of[iid] or ():
            kind = e.get('kind')
            name, zone = e.get('name'), e.get('zone')
            if kind == 'drop':
                place, fact = dungeon_of(zone)
                cands = bosses.get(norm_name(name)) or [] if name else []
                here = [f for f in cands if zone and named(f, dungeon_key(zone))]
                if here:
                    recs.append(boss_rec(here[0], name))
                elif place is None and fact is None and len(cands) == 1 and not zone:
                    recs.append(boss_rec(cands[0], name))
                elif place is not None:
                    dname, inst, area = places.split(place, name)
                    if dname in RAIDS or fact is not None and fact.get('kind') == 'raid':
                        continue
                    if name and e.get('boss'):
                        recs.append(('dungeon', src.add('D', dname, name, None, inst, area)))
                    else:
                        recs.append(('world', src.add('W', f'Trash ({dname})', 0, 0)))
                elif name:
                    nid, n = att_npc(name)
                    if e.get('rare') or (n and 'rare' in n.get('kinds', ())):
                        recs.append(('rare', src.add('R', name, 0, zone_of(zone), nid)))
                    else:
                        recs.append(('world', src.add('W', name, 0, 0, zone_of(zone), nid)))
                elif zone:
                    recs.append(('world', src.add('W', None, 0, 0, zone_of(zone))))
            elif kind == 'vendor' and name:
                nid, n = (e['npc'], npcs.get(e['npc'])) if e.get('npc') else att_npc(name)
                n = n or {}
                k = 'P' if is_pvp_vendor(n.get('title'), n.get('name') or name) else 'V'
                z = zone_of(zone) if zone else zone_ref((n.get('zone') or (n.get('points') or [[None]])[0][0]))
                recs.append(('pvp' if k == 'P' else 'vendor',
                             src.add(k, n.get('name') or name, z, n.get('faction') or None, n.get('title'), None, nid)))
            elif kind == 'quest' and (e.get('quest') or name):
                qid = e.get('quest')
                aq = quests.get(qid) if qid else None
                num = quest_rec(qid, aq) if aq else None
                if aq and num is None:
                    continue   # a raid quest
                if num is None and qid and qid in (obs.get('q') or {}):
                    num = obs_quest(qid, obs['q'][qid])
                if num is None:
                    num = src.add('Q', name or f'Quest {qid}', e.get('level') or 0, 0, e.get('faction'), None, qid)
                recs.append(('quest', num))
            elif kind == 'object' and name:
                place, fact = dungeon_of(zone)
                if place is not None:
                    dname = places.split(place)[0]
                    if dname in RAIDS or fact is not None and fact.get('kind') == 'raid':
                        continue
                    recs.append(('world', src.add('W', f'Trash ({dname})', 0, 0)))
                else:
                    recs.append(('world', src.add('W', name, 0, 0, zone_of(zone))))
        seen, uniq = set(), []
        for kind, num in recs:
            if num not in seen:
                seen.add(num)
                uniq.append((kind, num))
        if uniq:
            out[iid] = uniq
    return out

def cost_text(costs):
    """The currencies and items a vendor asks besides money as "c<currency>:<n>,i<item>:<n>" (GearData.lua S.V), or
    None for none."""
    if not costs:
        return None
    return ','.join(f'{k}{i}:{n}' for k, i, n in costs)


def vendor_price(item, npc, observed=None, offers=None, rep=None):
    """(copper, standing, costs) of an item at a vendor (D-201, spec part B): copper the price, standing the one the
    item asks for (the game's reaction numbers 4 neutral .. 8 exalted), costs cost_text(); each None when no source
    says. The game first: the collector's merchant window (observed['s'][npc], a price above 0, the standing it
    read off the tooltip); then the community's offer of that vendor (open_world.vendor_offers: EG Link or ForeverDB,
    the one with the most observations), which alone knows the currencies and items it costs; the standing of
    rep ({item: (faction, 0..7)}: the client's ItemSparse, else ForeverDB, else AllTheThings) wins over the
    collector's."""
    seen = ((((observed or {}).get('s') or {}).get(npc) or {}).get('items') or {}).get(item)
    offer = (((offers or {}).get(npc) or {}).get('items') or {}).get(item)
    copper = standing = None
    if seen and (seen.get('price') or 0) > 0:
        copper = seen['price']
    elif offer:
        copper = offer.get('copper')
    costs = cost_text(offer.get('costs')) if offer else None
    if item in (rep or {}):
        standing = rep[item][1] + 1
    else:
        m = re.match(r'^([1-8])@', str((seen or {}).get('rep') or ''))
        if m:
            standing = int(m.group(1))
    return copper, standing, costs


def build(scan_items, collected, att, crafts=None, wowsrc=None,
          itemsparse=None, forever_raids=None, facts=None, prev_items=None, observed=None, scanned=None,
          hand=None, questie=None, holidays=None, web=None, world=None, wowsims=None):
    """Joins the sources to the items. att is the neutral form of tools/att_data.py (att_data.empty_db()
    for none); crafts client_crafts' form (None for none); observed the source
    collector's records (build_scan.collect_observed); scanned the quest scan's rewards
    (scan_quest_rewards); hand the item sources kept by hand (load_hand_sources, D-156), added after all
    the others where none of them says the same; questie QuestieDB's data (tools/questie_data.py, with
    'zones' and 'area_inst', D-157), only for the items no source above names (questie_sources); web the parsed
    item pages of the fan sites (tools/web_sources.py load(), D-157 step 2), site by site in web_sources.ORDER,
    each only for the items still without a source (web_records), never for a holiday item; world the open
    community sources (D-201: 'vendors' open_world.vendor_offers(), 'rep' item_reputation()): their vendors as V/P
    sources where no record names that vendor for the item yet (after the collector, before the hand file and
    QuestieDB), then for every vendor record of an item its price, standing and costs (vendor_price) in
    src.prices {item: {npc: (copper, standing, costs)}}. wowsims WoWSims' item sources
    (wowsims_weights.load_item_sources with 'area_ui', F-346, D-252): after LootReserve, before the fan sites, only for
    the items no source above names (wowsims_records).
    The ids any source names are kept as src.named (no_source). Returns the source
    records, the kept items {id: (item, source numbers, level, class mask, speed, skill line)}, the
    zone names, link counts, what was left out and why, wowsrc names without an item, and the ids to
    ask the client for."""
    items = item_master(scan_items, att.get('items'), prev_items, att.get('item_names'))
    places = Places(att, facts)
    # the Classic raids Forever has not opened: those the facts do not name as a raid
    opened = {dungeon_key(f['name']) for f in facts or () if f.get('kind') == 'raid'}
    closed = {r for r in RAIDS if dungeon_key(r) not in opened}
    quests, npcs = att.get('quests', {}), att.get('npcs', {})
    q_names = (questie or {}).get('npc_names') or {}

    npc_name_set = None

    def is_npc_name(name):
        # whether any NPC of ATT or QuestieDB has this name (a note like "(Rare)" aside)
        nonlocal npc_name_set
        if npc_name_set is None:
            bare = lambda t: norm_name(re.sub(r'\s*\([^)]*\)\s*$', '', str(t)))   # noqa: E731
            npc_name_set = {bare(t) for t in q_names.values() if t}
            npc_name_set |= {bare(n.get('name')) for n in npcs.values() if isinstance(n, dict) and n.get('name')}
        return norm_name(re.sub(r'\s*\([^)]*\)\s*$', '', str(name))) in npc_name_set or name == 'Trash'

    def known_name(nid):
        # an NPC's name where ATT has none: QuestieDB's (F-269), never "NPC 123" while a source names it
        return q_names.get(nid) if nid else None
    map_names = {}
    for const, ui in sorted((att.get('maps') or {}).items()):
        map_names.setdefault(ui, zone_name(const))
    src = Sources()
    found = {}   # item id -> list of source numbers
    stats = {}

    def note(item, num, kind):
        lst = found.setdefault(item, [])
        if num not in lst:
            lst.append(num)
            stats[kind] = stats.get(kind, 0) + 1

    zone_rows = {}

    def zone_ref(ui):
        """A uiMapID as a zone key; the name is the fallback for a client without one."""
        if not ui or ui <= 0:
            return None
        zone_rows.setdefault(ui, map_names.get(ui, ''))
        return ui

    text_zones = {}
    # a zone's name in the client's language -> its uiMapID, learned from the NPCs the collector also saw at a position
    text_ui = learn_zone_names(collected, observed)

    def zone_text_ref(name):
        """A zone the collector wrote down by name (the client's language): its uiMapID where an NPC taught it, else a key
        of its own."""
        if not name:
            return None
        if name in text_ui:
            return zone_ref(text_ui[name])
        if name not in text_zones:
            text_zones[name] = -(1000000 + len(text_zones))
            zone_rows[text_zones[name]] = name
        return text_zones[name]

    # English item names, for matching the wowsrc pages. One name can belong to a Classic item and a
    # Forever remake of it, so every id is kept and the match is picked later.
    by_name = {}

    def name_id(name, iid):
        by_name.setdefault(norm_name(name), set()).add(iid)

    for iid, it in (att.get('items') or {}).items():
        name_id(it.get('name'), iid)
    for iid, name in (att.get('item_names') or {}).items():
        name_id(name, iid)

    def npc_zone(n, fallback=None):
        """Where an NPC stands: its own zone, else the map of its first point."""
        z = n.get('zone') if n else None
        if not z and n and n.get('points'):
            z = n['points'][0][0]
        return z or fallback

    def quest_rec(qid, q):
        dname = places.of_att(q['inst'])[0] if q.get('inst') is not None else None
        # a quest of an instance of several wings names the first wing it belongs to (D-106)
        dname = places.quest_wings((dname, None, None), q)[0][0] if dname else None
        if dname in closed:
            return None
        zone = q.get('zone')
        if q.get('points') and not q.get('inside'):
            zone = q['points'][0][0]
        return src.add('Q', q.get('name') or f'Quest {qid}', 0, q.get('minLevel') or 0, q.get('faction') or None,
                       zone_ref(zone), qid, q.get('classes') or 0, dname)

    # --- AllTheThings: quest rewards
    for qid in sorted(quests):
        q = quests[qid]
        if not q.get('rewards'):
            continue
        num = quest_rec(qid, q)
        if num is None:
            continue
        for item in q['rewards']:
            note(item, num, 'quest')

    # --- boss, rare and named mob drops
    # a Forever raid of the facts (Hyjal Summit, Barrow Deeps): its bosses' drops are raid sources (X) under the
    # facts' boss name, as the other sources write them, so the Raids chip finds them (D-212)
    raid_facts = {dungeon_key(f['name']): f for f in facts or () if f.get('kind') == 'raid'}
    encs_of_npc = {}
    raid_loot = {}
    for e in (att.get('encounters') or {}).values():
        for c in e.get('npcs') or ():
            encs_of_npc.setdefault(c, []).append(e)

    def raid_boss(rf, nid):
        """The facts' boss name of raid fact rf for drop NPC nid: by its NPC, else by another creature or the
        name of an encounter nid belongs to (the drop names an encounter's helper, "Time-Lost Battalion
        Controller", where the facts show its real creature, D-216), else None."""
        order = rf.get('order') or []
        by_npc = dict(zip(rf.get('npcs') or [], order))
        for other, lead in rf.get('also') or ():      # another creature of the fight (Ravus of the Torment of the Sayaad)
            if by_npc.get(lead):
                by_npc.setdefault(other, by_npc[lead])
        if by_npc.get(nid):
            return by_npc[nid]
        by_key = {norm_name(b): b for b in order}
        for e in encs_of_npc.get(nid, ()):
            for c in e.get('npcs') or ():
                if by_npc.get(c):
                    return by_npc[c]
            if by_key.get(norm_name(e.get('name'))):
                return by_key[norm_name(e.get('name'))]
        return None
    for item, nid, kind, iid, zone, _old, boss in att.get('drops', []):
        n = npcs.get(nid) if nid is not None else None
        name = (n or {}).get('name') or boss
        if iid is not None:
            dname, inst, area = places.split(places.of_att(iid), name, nid)
            if dname in closed or not dname:
                continue
            rf = raid_facts.get(dungeon_key(dname))
            if rf and name:
                b = raid_boss(rf, nid) or name
                note(item, src.add('X', dname, b, inst or 0, area or 0, 1, 0), 'raid')
                at = dict(zip(rf.get('order') or [], rf.get('npcs') or [])).get(b) or nid
                if at:
                    raid_loot.setdefault(at, set()).add(item)
                continue
            note(item, src.add('D', dname, name or 'Trash', None, inst, area, nid if name else None), 'dungeon')
        elif not name:
            continue
        elif kind == 'rare':
            note(item, src.add('R', name, 0, zone_ref(npc_zone(n, zone)), nid), 'rare')
        else:
            note(item, src.add('W', name, 0, 0, zone_ref(npc_zone(n, zone)), nid), 'world')

    # --- zone drops: trash inside a dungeon, the named mobs outside, or a drop of the whole zone
    for item, crs, iid, zone, _old in att.get('zone_drops', []):
        if iid is not None:
            dname = places.of_att(iid)[0]
            if dname and dname not in closed:
                note(item, src.add('W', f'Trash ({dname})', 0, 0), 'world')
            continue
        named = [(c, npcs.get(c)) for c in crs if (npcs.get(c) or {}).get('name')]
        if not named or len(crs) > WORLD_DROP_NPCS:
            note(item, src.add('W', None, 0, 0, zone_ref(zone)), 'world')
            continue
        for c, n in named:
            note(item, src.add('W', n['name'], 0, 0, zone_ref(npc_zone(n, zone)), c), 'world')

    # --- vendors (PvP rank quartermasters as P), world drops, PvP rank gear
    for item, nid, _old in att.get('sold', []):
        n = npcs.get(nid) or {}
        kind = 'P' if is_pvp_vendor(n.get('title')) else 'V'
        num = src.add(kind, n.get('name') or known_name(nid) or f'NPC {nid}', zone_ref(npc_zone(n)), n.get('faction') or None,
                      n.get('title'), None, nid)
        note(item, num, 'pvp' if kind == 'P' else 'vendor')
    for item in att.get('world', []):
        note(item, src.add('W', None, 0, 0), 'world')
    for item, fac in att.get('pvp', []):
        note(item, src.add('P', PVP_SOURCE, None, fac or None), 'pvp')

    # --- the client's recipes with their skill (client_crafts)
    crafted = {}   # item -> professions a source named with a skill
    for key, rows in sorted((crafts or {}).items()):
        for item, skill in rows:
            note(item, src.add('C', key, skill), 'craft')
            crafted.setdefault(item, set()).add(key)

    # --- ATT's crafted items: the profession without a skill, unless a source above has one
    for item, key in att.get('crafted', []):
        if key not in crafted.get(item, ()):
            note(item, src.add('C', key, 0), 'craft')

    # --- wowsrc dungeon pages: drop chances, and loot of dungeons the other sources lack
    unmatched = []
    missing = set()   # gear the sources name that no item table knows: /amisia scan gear asks for it
    for d in (wowsrc or {}).get('dungeons', []):
        for boss in d['bosses']:
            whole = places.of_name(d['name'])
            bname, bwing = places.boss_in(whole, boss['name'])
            if bname.lower() == 'trash':
                bname = 'Trash'
            page = places.page_name(whole, bwing) or d['name']
            for it in boss['items']:
                ids = by_name.get(norm_name(it['n']))
                iid = pick_id(ids, items, it.get('nw'))
                if not iid:
                    unmatched.append(f"{d['name']}: {it['n']}" + ('' if ids else ' (no item id)'))
                    if ids:
                        missing.add(pick_id(ids, {i: True for i in ids}, it.get('nw')))
                    continue
                if drop_chance(it.get('d')) < 1:
                    # below one percent nobody farms it: a random drop like the world drops
                    note(iid, src.add('W', f"{page}: {bname} {it.get('d')}", 0, 0), 'world')
                else:
                    pname, inst, area = places.split(whole, bname, wing=bwing)
                    note(iid, src.add('D', pname or d['name'], bname, it.get('d'), inst, area), 'dungeon')

    # --- the collector: what players met in the Forever client
    offers = (world or {}).get('vendors') or {}

    def vendor_rec(nid, seen_name=None, seen_zone=None):
        """The one record of a vendor, whoever saw it: AllTheThings' name, zone, faction and title, then what players saw
        (EG Link, ForeverDB), then the collector's name and zone (seen_zone: a function). So a vendor AllTheThings lacks is
        not listed twice, and keeps its faction, once the own collector meets it."""
        n, v = npcs.get(nid) or {} if nid else {}, offers.get(nid) or {} if nid else {}
        title = n.get('title') or v.get('title')
        name = n.get('name') or v.get('name') or seen_name or known_name(nid) or (f'NPC {nid}' if nid else '?')
        pos = (((observed or {}).get('s') or {}).get(nid) or {}).get('pos')
        zone = zone_ref(npc_zone(n, (v.get('map') or (None,))[0]) or (pos[0] if pos else None)) or (seen_zone() if seen_zone else None)
        kind = 'P' if is_pvp_vendor(title, None if n else name) else 'V'
        return (kind, name, zone, n.get('faction') or v.get('side') or None, title, None, nid or None)

    notes = {iid: [n for n in (build_scan.parse_note(t) for t in texts) if n] for iid, texts in collected.items()}
    for ns in notes.values():
        for n in ns:
            if n['kind'] == 'drop' and n.get('itype') == 'party':
                places.learn(n['instance'], n['place'])
    for iid, ns in notes.items():
        for n in ns:
            if n['kind'] == 'ah':
                note(iid, src.add('A'), 'ah')
            elif n['kind'] == 'quest':
                q = quests.get(n['id']) if n['id'] else None
                num = quest_rec(n['id'], q) if q else None
                if q and num is None:
                    continue   # a raid quest
                if num is None:
                    # a quest the data does not know: the player's level stands in for the quest level
                    num = src.add('Q', n['name'] or '?', n['level'] or 0, 0, None, None, n['id'])
                note(iid, num, 'quest')
            elif n['kind'] == 'vendor':
                rec = vendor_rec(n['id'], n['name'], lambda n=n: zone_text_ref(n['place']))
                note(iid, src.add(*rec), 'pvp' if rec[0] == 'P' else 'vendor')
            else:
                if n['itype'] == 'raid':
                    continue
                npc = npcs.get(n['id']) if n['id'] else None
                name = (npc and npc.get('name')) or n['name'] or known_name(n['id']) or (f"NPC {n['id']}" if n['id'] else None)
                if not name:
                    continue
                if not n['id'] and n['itype'] == 'party' and not is_npc_name(name):
                    continue   # no NPC and a name no NPC has: a player's corpse or a chest, not a boss (F-269)
                if n['itype'] == 'party':
                    dname, inst, area = places.of_instance(n['instance'])
                    if not dname:
                        dname, inst, area = places.of_name(n['place'])
                    dname, inst, area = places.split((dname, inst, area), name, n['id'] or None)
                    if dname in closed:
                        continue
                    note(iid, src.add('D', dname or n['place'] or '?', name, None, n['instance'] or inst or None,
                                      area, n['id'] or None), 'dungeon')
                elif npc and 'rare' in npc.get('kinds', ()):
                    note(iid, src.add('R', name, 0, zone_ref(npc_zone(npc)), n['id']), 'rare')
                else:
                    zone_key = zone_ref(npc_zone(npc)) if npc else zone_text_ref(n['place'])
                    note(iid, src.add('W', name, 0, 0, zone_key, n['id'] or None), 'world')

    # --- the source collector (Collector.lua): quests, vendors and world drops the guild saw. What
    # ATT knows about a quest or NPC wins (the same record comes out, so it is one source); the
    # observation fills in what ATT lacks: a quest or vendor ATT does not have, a reward ATT does
    # not list, a mob nobody named.
    obs = observed or {}

    def obs_quest(qid, q):
        fac = q['fac'] if q['fac'] in ('A', 'H') else None
        zone = zone_ref(q['gpos'][0]) if q['gpos'] else None
        # the lowest player level that was offered the quest stands in for its minimum level
        return src.add('Q', q['title'] or f'Quest {qid}', q['qlevel'] or 0, q['minlvl'] or 0, fac, zone, qid)

    for qid, q in sorted((obs.get('q') or {}).items()):
        rewards = list(q['rewards']) + list(q['choices'])
        if not rewards:
            continue
        aq = quests.get(qid)
        num = quest_rec(qid, aq) if aq else None
        if aq and num is None:
            continue   # a raid quest
        if num is None:
            num = obs_quest(qid, q)
        for item in rewards:
            note(item, num, 'quest')
    # --- the quest scan by id (D-104, 2.74.1): rewards of quests for items no quest source names yet;
    # AllTheThings' record of the quest, else the collector's, else the scan's title and level
    for qid, r in sorted((scanned or {}).items()):
        todo = [i for i in r['items'] if not any(src.rows[n - 1][0] == 'Q' for n in found.get(i, ()))]
        if not todo:
            continue
        aq = quests.get(qid)
        num = quest_rec(qid, aq) if aq else None
        if aq and num is None:
            continue   # a raid quest
        if num is None and qid in (obs.get('q') or {}):
            num = obs_quest(qid, obs['q'][qid])
        if num is None:
            num = src.add('Q', r['title'] or f'Quest {qid}', r['level'] or 0, 0, None, None, qid)
        for item in todo:
            note(item, num, 'scan quest')
    for nid, v in sorted((obs.get('s') or {}).items()):
        rec = vendor_rec(nid, v['name'], lambda v=v: zone_ref(v['pos'][0]) if v['pos'] else None)
        kind, num = rec[0], src.add(*rec)
        for item in sorted(v['items']):
            note(item, num, 'pvp' if kind == 'P' else 'vendor')
    for nid, w in sorted((obs.get('w') or {}).items()):
        n = npcs.get(nid)
        name = (n and n.get('name')) or w['name'] or known_name(nid) or f'NPC {nid}'
        if w['inst']:
            dname, inst, area = places.of_instance(w['inst'])
            if not dname or dname in closed:
                continue
            rf = raid_facts.get(dungeon_key(dname))
            b = raid_boss(rf, nid) if rf else None
            if b:
                # a boss of a Forever raid the collector saw drop it: the raid source of the other branches (D-212)
                num, kind = src.add('X', dname, b, inst or 0, area or 0, 1, 0), 'raid'
                at = dict(zip(rf.get('order') or [], rf.get('npcs') or [])).get(b) or nid
                raid_loot.setdefault(at, set()).update(w['items'])
            elif n and 'boss' in n.get('kinds', ()):
                dname, inst, area = places.split((dname, inst, area), name, nid)
                num = src.add('D', dname, name, None, inst, area, nid)
                kind = 'dungeon'
            else:
                num = src.add('W', f'Trash ({dname})', 0, 0)
                kind = 'world'
        else:
            zone = zone_ref(npc_zone(n)) if n else (zone_ref(w['pos'][0]) if w['pos'] else None)
            if w['class'] in ('r', 'R') or (n and 'rare' in n.get('kinds', ())):
                num, kind = src.add('R', name, 0, zone, nid), 'rare'
            else:
                num, kind = src.add('W', name, 0, 0, zone, nid), 'world'
        for item in sorted(w['items']):
            note(item, num, kind)

    # --- the vendors players saw in Forever (EG Link, ForeverDB; D-201): for an item the data knows, where no record
    # names that vendor for it yet; AllTheThings' record of the NPC where it has one (name, zone, faction, title)
    def sells(iid, npc):
        return any(src.rows[n - 1][0] in ('V', 'P') and len(src.rows[n - 1]) > 6 and src.rows[n - 1][6] == npc
                   for n in found.get(iid, ()))

    for npc, v in sorted(offers.items()):
        rec = vendor_rec(npc)
        kind = rec[0]
        for iid in sorted(v.get('items') or ()):
            if iid in items and not sells(iid, npc):
                note(iid, src.add(*rec), 'open pvp' if kind == 'P' else 'open vendor')

    # --- raid drops the caller hands in (raid, boss, instance, area): phase 1, no token (the site's tables that
    # gave them are gone, D-251; the tests still place a raid source this way)
    for rname, boss, iid, inst, area in forever_raids or []:
        note(iid, src.add('X', rname, boss, inst or 0, area or 0, 1, 0), 'raid')

    # --- item sources kept by hand (tools/forever_gear_sources.json, D-156): facts the user saw or told,
    # after every automatic source; one an automatic source already says (the same boss of the same
    # dungeon, quest, vendor, rare or mob) is not added twice
    fact_by_key = {f['key']: f for f in facts or () if f.get('key')}

    def same(rec):
        k = rec[0]
        if k in ('D', 'X'):
            return (k, dungeon_key(rec[1]), norm_name(rec[2]))
        if k == 'Q':
            return (k, rec[6] if len(rec) > 6 else None, None if len(rec) > 6 else rec[1])
        if k in ('V', 'P'):
            return ('V', rec[6] if len(rec) > 6 else rec[1])
        if k == 'R':
            return (k, rec[4] if len(rec) > 4 else rec[1])
        if k == 'W':
            return (k, rec[5] if len(rec) > 5 else None, rec[1])
        return rec

    def hand_rec(e):
        kind = e['kind']
        if kind == 'D':
            f = fact_by_key[e['dungeon']]
            place = places.of_name(f['name'])
            if not place[0]:
                place = (f['name'], f.get('inst'), f.get('area'))
            dname, inst, area = places.split(place, e['boss'], e['npc'])
            if f.get('kind') == 'raid':
                return 'raid', src.add('X', dname, e['boss'], inst or 0, area or 0, 1, 0)
            return 'dungeon', src.add('D', dname, e['boss'], None, inst, area, e.get('npc') or None)
        if kind == 'Q':
            qid = e['quest']
            aq = quests.get(qid)
            num = quest_rec(qid, aq) if aq else None
            if aq and num is None:
                return 'quest', None   # a raid quest
            if num is None and qid in (obs.get('q') or {}):
                num = obs_quest(qid, obs['q'][qid])
            if num is None:
                num = src.add('Q', e.get('name') or f'Quest {qid}', e.get('level') or 0, e.get('min') or 0,
                              e.get('faction'), None, qid)
            return 'quest', num
        if kind == 'V':
            n = npcs.get(e['npc'])
            if n:
                k = 'P' if is_pvp_vendor(n.get('title')) else 'V'
                return 'vendor', src.add(k, n.get('name') or e['name'], zone_ref(npc_zone(n, e['zone'])),
                                         n.get('faction') or e.get('faction'), n.get('title'), None, e['npc'])
            return 'vendor', src.add('V', e['name'], zone_ref(e['zone']), e.get('faction'), None, None, e['npc'])
        if kind == 'R':
            return 'rare', src.add('R', e['name'], 0, zone_ref(e['zone']), e['npc'])
        if 'npc' in e:
            return 'world', src.add('W', e['name'], 0, 0, zone_ref(e.get('zone')), e['npc'])
        return 'world', src.add('W', None, 0, 0, zone_ref(e.get('zone')))

    for iid in sorted(hand or {}):
        for e in hand[iid]:
            kind, num = hand_rec(e)
            if num is None:
                continue
            have = {same(src.rows[n - 1]) for n in found.get(iid, ())}
            if num in found.get(iid, ()) or same(src.rows[num - 1]) in have:
                stats['hand, known already'] = stats.get('hand, known already', 0) + 1
                continue
            note(iid, num, 'hand ' + kind)

    # --- QuestieDB (D-157): only for an item none of the sources above names (the hand file wins: it came
    # first); its drops, objects, vendors and quest rewards as records of the same kinds as the others
    for iid, recs in questie_sources(questie, src, places, facts, quests, npcs, zone_ref, npc_zone, quest_rec,
                                     obs, obs_quest, skip=set(found)).items():
        for kind, num in recs:
            note(iid, num, 'questie ' + kind)

    # --- ForeverDB's item sources (F-272, D-205): after QuestieDB, only for an item none of the sources above names;
    # what players saw in Forever or the Forever client says, never its Classic rows
    for iid, recs in foreverdb_records((world or {}).get('items'), src, places, facts, quests, npcs, zone_ref, npc_zone,
                                       quest_rec, obs, obs_quest, name_of=known_name, skip=set(found)).items():
        for kind, num in recs:
            note(iid, num, 'foreverdb ' + kind)

    # --- the Forever raids' loot tables of LootReserve (tools/open_raidloot.py, MIT, F-319, D-239): an item at the
    # boss they name where no source above has it in that raid yet (after QuestieDB and ForeverDB, whose NPC drops
    # are more exact; one another source places at another boss of the raid stays there, unless WoWSims or a kill of
    # our own names their boss too, F-390, D-297); their trash and recipes
    # as the raid's trash. src.raid_list keeps every item they name, by raid (the facts' key) and boss ("" the
    # trash), for those no item table describes yet and no boss list (BL) shows (GEAR RB)
    def in_raid(iid, rk, trash):
        for n in found.get(iid, ()):
            row = src.rows[n - 1]
            if row[0] in ('X', 'D') and dungeon_key(row[1]) == rk:
                return True
            if row[0] == 'W' and row[1] == trash:
                return True
        return False

    def drops_at(rf, boss, iid):
        """Whether a kill the collector saw dropped item iid at this boss of raid fact rf."""
        return any(iid in w['items'] and raid_boss(rf, nid) == boss for nid, w in (obs.get('w') or {}).items())

    def seconded(rf, boss, iid):
        """Whether a source beside LootReserve names this boss for item iid: a kill of our own, or WoWSims."""
        if drops_at(rf, boss, iid):
            return True
        for d in ((wowsims or {}).get('items') or {}).get(iid) or ():
            if d['k'] == 'drop' and (raid_boss(rf, d['npc']) if d.get('npc') else d.get('name')) == boss:
                return True
        return False

    def move_to(rf, boss, iid):
        """Takes item iid from the other bosses of the raid where LootReserve and a second source agree on boss; a boss
        a kill of our own saw drop it keeps it."""
        lst = found.get(iid) or []
        wrong = [n for n in lst if src.rows[n - 1][0] == 'X' and dungeon_key(src.rows[n - 1][1]) == dungeon_key(rf['name'])
                 and src.rows[n - 1][2] != boss and not drops_at(rf, src.rows[n - 1][2], iid)]
        if not wrong or not seconded(rf, boss, iid):
            return
        npc_at = dict(zip(rf.get('order') or [], rf.get('npcs') or []))
        for n in wrong:
            lst.remove(n)
            raid_loot.get(npc_at.get(src.rows[n - 1][2]), set()).discard(iid)
        stats['lootreserve moved'] = stats.get('lootreserve moved', 0) + 1

    for r in (world or {}).get('raidloot') or ():
        f = fact_by_key.get(r.get('key'))
        if not f:
            continue
        place = places.of_name(f['name'])
        if not place[0]:
            place = (f['name'], f.get('inst'), f.get('area'))
        rk, trash = dungeon_key(f['name']), f'Trash ({f["name"]})'
        npc_of = dict(zip(f.get('order') or [], f.get('npcs') or []))
        added = src.raid_list.setdefault(f['key'], {})
        for boss in f.get('order') or ():
            dname, inst, area = places.split(place, boss, npc_of.get(boss) or None)
            for iid in r['bosses'].get(boss) or ():
                if not any(iid in ids for ids in added.values()):
                    added.setdefault(boss, []).append(iid)
                if iid not in r['unconfirmed']:
                    move_to(f, boss, iid)
                if in_raid(iid, rk, trash):
                    stats['lootreserve, known already'] = stats.get('lootreserve, known already', 0) + 1
                    continue
                note(iid, src.add('X', dname, boss, inst or 0, area or 0, 1, 0), 'lootreserve raid')
                if npc_of.get(boss):
                    raid_loot.setdefault(npc_of[boss], set()).add(iid)
        for iid in list(r.get('trash') or ()) + list(r.get('recipes') or ()):
            if not any(iid in ids for ids in added.values()):
                added.setdefault('', []).append(iid)
            if in_raid(iid, rk, trash):
                stats['lootreserve, known already'] = stats.get('lootreserve, known already', 0) + 1
                continue
            note(iid, src.add('W', trash, 0, 0), 'lootreserve trash')
        # what the quest gives that starts with a boss's item, where no source names it yet (F-390)
        for qid, _starter, rewards in r.get('quests') or ():
            todo = [i for i in rewards if not found.get(i)]
            if todo:
                num = (quest_rec(qid, quests[qid]) if quests.get(qid) else None) \
                    or src.add('Q', f'Quest {qid}', 60, 60, None, None, qid, 0, f['name'])
                for iid in todo:
                    note(iid, num, 'lootreserve quest')

    # --- the set pieces of a Forever raid (D-263): the boss that drops a set token is a source of every piece it stands for,
    # first in the piece's list, whatever else names the piece (the quest that takes the token)
    for token, pieces in sorted(((world or {}).get('tokens') or {}).items()):
        at = [n for n in found.get(token, ()) if src.rows[n - 1][0] == 'X']
        for piece in pieces if at else ():
            have = found.get(piece, [])
            new = [n for n in at if n not in have]
            if new:
                found[piece] = new + have
                stats['raid set piece'] = stats.get('raid set piece', 0) + 1

    # --- WoWSims' item database (F-346, D-252): only for an item none of the sources above names; dungeon trash, the
    # summoned bosses and chests, vendors and quests of items the other sources leave without a place
    for iid, recs in wowsims_records(wowsims, src, places, facts, quests, npcs, zone_ref, npc_zone, quest_rec, obs,
                                     obs_quest, area_ui=(wowsims or {}).get('area_ui'), closed=closed,
                                     skip=set(found)).items():
        for kind, num in recs:
            note(iid, num, 'wowsims ' + kind)

    # --- fan-site item pages (D-157, step 2): after QuestieDB, site by site, each only for the items that still
    # have no source; a holiday item of the hand file stays out
    zone_ids = {}
    for ui, name in sorted(map_names.items()):
        zone_ids.setdefault(norm_name(name), ui)
    for site in web_sources.ORDER:
        for iid, recs in web_records((web or {}).get(site), src, places, facts, quests, npcs, zone_ref, zone_text_ref,
                                     zone_ids, quest_rec, obs, obs_quest,
                                     skip=set(found) | set(holidays or ())).items():
            for kind, num in recs:
                note(iid, num, f'web {site} {kind}')

    # --- what each vendor of an item asks for it (D-201): src.prices {item: {npc: (copper, standing, costs)}}, the
    # table VP of GearData.lua; the vendor's record stays one for all its items
    rep = (world or {}).get('rep')
    src.prices = {}
    for iid, nums in found.items():
        for num in nums:
            row = src.rows[num - 1]
            if row[0] not in ('V', 'P') or len(row) < 7 or not row[6]:
                continue
            price = vendor_price(iid, row[6], obs, offers, rep)
            if price == (None, None, None):
                continue
            src.prices.setdefault(iid, {})[row[6]] = price
            for what, val in zip(('price', 'standing', 'costs'), price):
                if val is not None:
                    stats['vendor ' + what] = stats.get('vendor ' + what, 0) + 1

    att_names = {nid: n.get('name') for nid, n in npcs.items() if isinstance(n, dict) and n.get('name')}
    stats['boss npc filled'] = fill_boss_npcs(src, [q_names, att_names])

    # --- keep what the item table knows and a character can wear
    keep = {}
    dropped = {'unknown item': 0, 'not gear': 0, 'quality': 0, 'junk': 0, 'raid level': 0, 'holiday': 0}
    holidays = holidays or {}
    itemsparse = itemsparse or {}
    classes, delays, skills = itemsparse.get('classes', {}), itemsparse.get('delay', {}), itemsparse.get('skill', {})
    for iid, nums in found.items():
        nums = one_record_per_npc(merge_dungeon_sources(nums, src.rows), src.rows)
        it = items.get(iid)
        kinds = {src.rows[n - 1][0] for n in nums}
        if not it or not it.get('equipLoc') and not it.get('classID'):
            dropped['unknown item'] += 1
            # worth asking the client whatever source names it (a rare mob's or a world drop too):
            # client_known keeps the list to the ids the client's tables name
            missing.add(iid)
            continue
        if it['equipLoc'] not in EQUIP or it['classID'] not in (build_scan.CLASS_WEAPON, build_scan.CLASS_ARMOR):
            dropped['not gear'] += 1
            continue
        if iid in TEST_ITEMS or is_junk(it.get('name')):
            dropped['junk'] += 1
            continue
        if iid in holidays:
            dropped['holiday'] += 1
            continue
        if iid < FOREVER_IDS and it['ilvl'] > CLASSIC_MAX_ILVL and 'X' not in kinds:
            dropped['raid level'] += 1
            continue
        if kinds <= {'P'} and it['q'] < 3:
            dropped['quality'] += 1
            continue
        # grey is never worth it, white only as a quest reward or crafted
        if it['q'] < 1 or (it['q'] == 1 and not kinds & {'Q', 'C'}):
            dropped['quality'] += 1
            continue
        level = it['min'] or 0
        quest_levels = [quest_level(src.rows[n - 1]) for n in nums if src.rows[n - 1][0] == 'Q']
        if kinds == {'Q'} and quest_levels:
            level = max(level, min(quest_levels))
        # an item that binds on pickup and is only crafted needs the skill yourself: about five
        # points per level, as a levelling profession grows
        if kinds == {'C'} and it['bind'] == 1:
            skill = min(src.rows[n - 1][2] or 0 for n in nums)
            level = max(level, min(60, -(-skill // 5)))
        mask = int(classes.get(str(iid), 0))
        if not mask and it.get('classes') and it['classes'] & ALL_CLASSES != ALL_CLASSES:
            mask = it['classes'] & ALL_CLASSES
        speed = round(int(delays.get(str(iid), 0)) / 1000, 2)
        line, rank = skills.get(str(iid), (it.get('skill') or 0, 0))
        if line:
            # worn only with the profession, so not before that skill is reached
            level = max(level, min(60, -(-rank // 5)))
        keep[iid] = (it, nums, level, mask, speed, line)
    src.named = set(found)
    # what a raid boss drops that is no gear (set tokens, quest items, bags): shown in its loot only (F-289)
    for nid, ids in raid_loot.items():
        rest = sorted(i for i in ids if i not in keep and (items.get(i) or {}).get('name')
                      and items[i].get('classID') is not None and items[i].get('equipLoc') not in EQUIP
                      and i not in TEST_ITEMS and not is_junk(items[i]['name']))
        if rest:
            src.loot[nid] = rest
    # of what the Forever raids' loot tables added, the items neither kept as gear nor in a boss's other loot: those no
    # item table describes yet (until the gear scan does) and those of a boss without an NPC id (F-319)
    in_bl = {i for ids in src.loot.values() for i in ids}
    for rkey in list(src.raid_list):
        bosses = {}
        for boss, ids in src.raid_list[rkey].items():
            rest = [i for i in ids if i not in keep and i not in in_bl and i not in TEST_ITEMS]
            if rest:
                bosses[boss] = rest
        if bosses:
            src.raid_list[rkey] = bosses
        else:
            del src.raid_list[rkey]
    side_quests(src, (questie or {}).get('sides'), stats)
    return src, keep, zone_rows, stats, dropped, unmatched, sorted(missing)


def side_quests(src, sides, stats=None):
    """Gives the quest records (Q) without a faction theirs (F-331), in place: by QUEST_SIDE, else by sides
    (questie_data.quest_sides). A faction a record has stays; a quest neither names stays for both. The planner
    offers a quest of one faction to that faction only (Gear.SourceOk)."""
    n = 0
    for i, rec in enumerate(src.rows):
        if rec[0] != 'Q' or len(rec) < 7 or rec[4]:
            continue
        side = QUEST_SIDE.get(rec[6]) or (sides or {}).get(rec[6])
        if side:
            src.rows[i] = rec[:4] + (side,) + rec[5:]
            n += 1
    if stats is not None and n:
        stats['quest factions filled'] = n


# ---------------------------------------------------------------- gear without a known source (D-107)
# Names of test, placeholder and unused items, in both client languages: what no player gets ("TEST",
# "Ring of Critical Testing", "Template Item", "[DNT] ... Placeholder", "DNT HEAD", "NYI", "[PH]", "Nax PH ...",
# "DEPRECATED", "Monster - Shield", "UNUSED", "QATest", "zz...", "(OLD)", "63 Green Rogue Belt": the
# developers' stand-ins of a level and quality).
NOSRC_JUNK = re.compile(r'\btest(ing)?\b|template|placeholder|\[dnt\]|\bdnt\b|\bnyi\b|\[ph\]|\bph\b|deprecated|'
                        r'^monster - |\bunused\b|^qa|^zz|\(old\)|^old |^\d+ (green|blue|purple|epic|white)\b', re.I)
NOSRC_MIN_QUALITY = 2


def nosrc_level(it):
    """The planner's level of a source-less item: its required level, else (0) its item level less five
    (Classic gear asks about five levels below its item level), at least 1, at most 60."""
    if it.get('min'):
        return it['min']
    return max(1, min(60, (it.get('ilvl') or 0) - 5))


def add_class_limits(itemsparse, limits, client):
    """itemsparse with the class masks of limits (wowsims_weights.class_limits) for the items the client's table lacks
    (client: its ids, None: unknown, then nothing): the client only gets those from the server, so ItemSparse has no
    AllowableClass for them (D-267). An item the table has keeps what it says, also "every class"."""
    out = dict(itemsparse, classes=dict(itemsparse.get('classes') or {}))
    if client is None:
        return out
    for iid, mask in limits.items():
        mask &= ALL_CLASSES
        if mask and mask != ALL_CLASSES and str(iid) not in out['classes'] and not client_has(client, iid):
            out['classes'][str(iid)] = mask
    return out


def no_source(scan_items, named, keys, itemsparse=None):
    """The scanned gear no source names, by the rules of D-107: (rows {id: (item, level, mask, speed,
    stats)}, dropped {rule: [(id, name)]}). Left out: an item any source names (it is in GearData.lua or
    was left out there for its sources: a raid, a quality), no gear (slot or class), quality below
    uncommon, a test or placeholder name (NOSRC_JUNK, is_junk, TEST_ITEMS), Classic gear above the
    Classic item level cap (old raid gear the client keeps), and no stat the planner scores. A required
    level of 0 is no reason (nosrc_level)."""
    itemsparse = itemsparse or {}
    classes, delays = itemsparse.get('classes', {}), itemsparse.get('delay', {})
    rows, dropped = {}, {k: [] for k in ('not gear', 'quality', 'junk', 'raid level', 'no stats')}
    for iid, it in sorted((scan_items or {}).items()):
        if iid in named:
            continue
        name = it.get('name') or ''
        if it.get('equipLoc') not in EQUIP or it.get('classID') not in (build_scan.CLASS_WEAPON, build_scan.CLASS_ARMOR):
            rule = 'not gear'
        elif (it.get('q') or 0) < NOSRC_MIN_QUALITY:
            rule = 'quality'
        elif iid in TEST_ITEMS or is_junk(name) or NOSRC_JUNK.search(name):
            rule = 'junk'
        elif iid < FOREVER_IDS and (it.get('ilvl') or 0) > CLASSIC_MAX_ILVL:
            rule = 'raid level'
        else:
            st = compact_stats(it.get('stats'), keys)
            if not st:
                rule = 'no stats'
            else:
                mask = int(classes.get(str(iid), 0))
                speed = round(int(delays.get(str(iid), 0)) / 1000, 2)
                rows[iid] = (it, nosrc_level(it), mask, speed, st)
                continue
        if it.get('equipLoc') in EQUIP or rule != 'not gear':
            dropped[rule].append((iid, name))
    return rows, dropped


def sparse_for(wago_dir, ids):
    """Class limits and weapon speeds of ids from the client's ItemSparse in wago_dir, as
    gear_itemsparse.json holds them ({'classes', 'delay'} by str id); empty without the table."""
    path = att_data.wago_csv(wago_dir, 'ItemSparse') if wago_dir else None
    out = {'classes': {}, 'delay': {}}
    if not path or not ids:
        return out
    import csv as csv_mod
    want = set(ids)
    with open(path, encoding='utf-8') as fh:
        for row in csv_mod.DictReader(fh):
            if not (row.get('ID') or '').isdigit() or int(row['ID']) not in want:
                continue
            mask = int(row.get('AllowableClass') or -1)
            if mask > 0 and mask & ALL_CLASSES != ALL_CLASSES:
                out['classes'][row['ID']] = mask & ALL_CLASSES
            d = int(row.get('ItemDelay') or 0)
            if d > 0:
                out['delay'][row['ID']] = d
    return out


def write_no_source(out, rows, info):
    """Amisia_Gear/Data/GearNoSource.lua: lazy GEAR_NOSRC = { built, I (the columns of GearData.lua's I
    without sources), ST, N, IC (as GearData.lua) }."""
    lines = [
        '-- GENERATED by tools/build_gear.py. Do not edit; rebuild instead.',
        '-- Sources: the Amisia item scan (tools/scan_archive.json): gear no source of GearData.lua names (D-107).',
        'local _, ns = ...',
        '',
        '-- The planner\'s gear "ohne bekannte Quelle", built only when the planner asks (UI/Pages/Planner.lua,',
        '-- Gear/NoSource.lua). I: [itemID] = {equipLoc, classID, subclassID, level, quality, bind, item level, class',
        '-- mask, weapon speed, 0} as GearData.lua\'s I without sources (level: the required level, else the item',
        '-- level less five); ST, N, IC as in GearData.lua (N and IC only for the items the client\'s table lacks).',
        'ns.GEAR_NOSRC = {',
        f'    built = {lua_str(info["built"])},',
        '    I = {',
    ]
    for iid in sorted(rows):
        it, level, mask, speed, _ = rows[iid]
        vals = [lua_str(it['equipLoc'].replace('INVTYPE_', '')), it['classID'], it['subclassID'], level, it['q'],
                it.get('bind') or 0, it.get('ilvl') or 0, mask, f'{speed:g}', 0]
        lines.append(f'        [{iid}] = {{' + ', '.join(str(v) for v in vals) + '},')
    lines.append('    },')
    lines.append('    ST = {')
    for iid in sorted(rows):
        lines.append(f'        [{iid}] = {lua_str(rows[iid][4])},')
    lines.append('    },')
    unknown = [iid for iid in sorted(rows) if not client_has(info.get('client'), iid)]
    lines.append('    N = {')
    for iid in unknown:
        name = clean_name(rows[iid][0].get('name'))
        if name:
            lines.append(f'        [{iid}] = {lua_str(name)},')
    lines.append('    },')
    lines.append('    IC = {')
    for iid in unknown:
        icon = str(rows[iid][0].get('icon') or '')
        if icon.isdigit() and int(icon) > 0:
            lines.append(f'        [{iid}] = {icon},')
    lines.append('    },')
    lines.append('}')
    with open(out, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(lua_data.lazy('\n'.join(lines) + '\n', 'GEAR_NOSRC', len(rows)))


# ---------------------------------------------------------------- scanned stats
def scored_stat_keys(path=GEAR_LUA):
    """The client stat keys Gear.lua scores (its STAT table), without ITEM_MOD_ and _SHORT."""
    with open(path, encoding='utf-8') as fh:
        src = fh.read()
    block = src[src.index('local STAT = {'):src.index('Gear.STAT = STAT')]
    return {re.sub(r'^ITEM_MOD_|_SHORT$', '', k) for k in re.findall(r'\b([A-Z][A-Z0-9_]+) = "', block)}


def compact_stats(text, keys):
    """A scan's stat field, cut to what the planner scores: "STRENGTH_SHORT=5;FIRE_RESISTANCE_SHORT=3"
    becomes "STRENGTH=5". Gear.lua reads it back through STAT["ITEM_MOD_" .. key] or STAT[key]."""
    out = []
    for part in (text or '').split(';'):
        k, _, v = part.partition('=')
        k = re.sub(r'_SHORT$', '', k)
        if k in keys and v:
            out.append(f'{k}={v}')
    return ';'.join(out)


# ---------------------------------------------------------------- Lua output
_LUA_ESCAPES = {'\\': '\\\\', '"': '\\"', '\n': '\\n', '\r': '\\r', '\t': '\\t'}


def lua_str(s):
    """A Lua string literal: quotes, backslashes and every control character escaped, so a name
    with a line break or a stray control byte cannot break the generated file."""
    out = []
    for ch in str(s):
        if ch in _LUA_ESCAPES:
            out.append(_LUA_ESCAPES[ch])
        elif ord(ch) < 32 or ord(ch) == 127:
            out.append('\\%03d' % ord(ch))
        else:
            out.append(ch)
    return '"' + ''.join(out) + '"'


def lua_val(v):
    if v is None:
        return 'nil'
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, (int, float)):
        return str(v)
    return lua_str(v)


def previous_stats(path=OUT):
    """{item id: stat text} of the ST table of a generated GearData.lua: what earlier scans saw."""
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        text = fh.read()
    # the lazy text is compacted (lua_data.compact): no indentation, no blank around "=" and ","
    m = re.search(r'\n\s*ST\s*=\s*\{\n(.*?)\n\s*\},', text, re.S)
    if not m:
        return {}
    # stat texts are KEY=value pairs: no quotes or escapes in them
    return {int(i): v for i, v in re.findall(r'^\s*\[(\d+)\]\s*=\s*"([^"\\]*)",$', m.group(1), re.M)}


def client_has(client, iid):
    """Whether the client's own item table holds an id: client is a set of ids or a list of [from, to]
    ranges (the scan archive's); None: unknown, so every id counts as known."""
    if client is None:
        return True
    if isinstance(client, (set, frozenset)):
        return iid in client
    lo, hi = 0, len(client)
    while lo < hi:
        mid = (lo + hi) // 2
        if client[mid][1] < iid:
            lo = mid + 1
        else:
            hi = mid
    return lo < len(client) and client[lo][0] <= iid <= client[lo][1]


def clean_name(name):
    """An item name as the data may hold it: plain text, no codes, at most 64 bytes."""
    name = re.sub(r'\|c[0-9a-fA-F]{8}|\|r', '', str(name or '')).replace('|', '').strip()
    return name if 0 < len(name.encode('utf-8')) <= 64 else ''


def write_lua(out, src, keep, zone_rows, info, missing=(), old_stats=None):
    used = sorted({n for k in keep.values() for n in k[1]})
    renum = {n: i + 1 for i, n in enumerate(used)}
    zones_used = {}
    lines = [
        '-- GENERATED by tools/build_gear.py. Do not edit; rebuild instead.',
    ] + list(info.get('credits') or []) + [
        '-- Sources: ' + ', '.join(info.get('sources') or [att_data.ATT_SOURCE, 'the Amisia item scan']) + '.',
        'local _, ns = ...',
        '',
        '-- S: source records. Q quest {name, quest level (0 unknown), minimum level, faction, zone, quest id, class mask,',
        '-- dungeon},',
        '-- D dungeon {dungeon, boss, drop chance, instance id, area id, npc id}, X raid {raid, boss, instance id, area id,',
        '-- phase, token}, R rare mob {name, level, zone, npc id}, W world drop {mob or nil,',
        '-- min level, max level, zone, npc id}, V vendor {name, zone, faction, title, phase (nil), npc id}, P PvP rank vendor (as V),',
        '-- C crafted {profession, skill}, A seen at the auction house. Zones are uiMapIDs (localised in game), negative keys',
        '-- are zones the collector wrote down by name (Z holds the names).',
        '-- ST: [itemID] = the client stats the scan saw, scored keys only ("STRENGTH=5;RESISTANCE0_NAME=40"). M: ids the',
        '-- sources name but no item table knows yet; /amisia scan gear asks the client for them.',
        '-- I: [itemID] = {equipLoc, classID, subclassID, level, quality, bind, item level, class mask, weapon speed,',
        '-- profession needed to wear it (skill line, 0 none), source...}. Level is the required level, or later: the',
        '-- level its quest can be taken (quest-only items) or the profession skill / 5. Class mask 0 means every',
        '-- class (bits as in S.Q); speed 0 for non-weapons.',
        '-- RP: [itemID] = faction id * 10 + the standing it asks for (0 hated .. 7 exalted), from the client\'s',
        '-- ItemSparse (MinFactionID, MinReputation), else ForeverDB (client or seen), else AllTheThings\' minReputation.',
        '-- QT: [questID] = the quest',
        '-- type the addon learned from the quest log (G group or elite, D dungeon, R raid, P PvP;',
        '-- tools/quest_tag_archive.json), for the quests of S.',
        '-- VP: [itemID] = { [npc id] = { price in copper, standing it asks for (4 neutral .. 8 exalted), other costs',
        '-- ("c<currency id>:<n>,i<item id>:<n>") } } of the item\'s vendors (S.V, S.P), nil where unknown: the game (the',
        '-- collector\'s merchant window), else EG Link or ForeverDB; the standing of RP wins (D-201).',
        '-- N, IC: [itemID] = the name (as the German client showed it) and the icon file id the scan saw, only for',
        '-- the items the client\'s own item table lacks: the server alone describes those and may no longer do so.',
        '-- BL: [npc id] = what a Forever raid boss drops that is no gear (set tokens, quest items, bags; F-289).',
        '-- RB: [raid key][boss name] = what the Forever raids\' loot tables (LootReserve, MIT) name at a boss that is',
        '-- neither gear here yet (no item table describes it until the gear scan does) nor in BL; [""] the raid\'s trash and',
        '-- recipes (F-319).',
        'ns.GEAR = {',
        f'    game = "forever", cap = 60, built = {lua_str(info["built"])},',
        '    S = {',
    ]
    for n in used:
        rec = src.rows[n - 1]
        lines.append('        {' + ', '.join(lua_val(v) for v in rec) + '},')
        # D and X records hold instance and area ids, no zone (an instance id can equal a uiMapID)
        for v in rec[1:] if rec[0] not in ('D', 'X') else ():
            if isinstance(v, int) and v in zone_rows:
                zones_used[v] = zone_rows[v]
    lines.append('    },')
    lines.append('    Z = {')
    for k in sorted(zones_used):
        lines.append(f'        [{k}] = {lua_str(zones_used[k])},')
    lines.append('    },')
    lines.append('    I = {')
    for iid in sorted(keep):
        it, nums, level, mask, speed, line = keep[iid]
        vals = [lua_str(it['equipLoc'].replace('INVTYPE_', '')), it['classID'], it['subclassID'], level, it['q'],
                it['bind'], it['ilvl'], mask, f'{speed:g}', line] + sorted(renum[n] for n in nums)
        lines.append(f'        [{iid}] = {{' + ', '.join(str(v) for v in vals) + '},')
    lines.append('    },')
    # the client's stats from the scan, cut to what the planner scores
    keys = scored_stat_keys()
    lines.append('    ST = {')
    for iid in sorted(keep):
        st = compact_stats(keep[iid][0].get('stats'), keys) or (old_stats or {}).get(iid)
        if st:
            lines.append(f'        [{iid}] = {lua_str(st)},')
    lines.append('    },')
    # the reputation an item asks for, from the client's own item table
    rep = info.get('rep') or {}
    lines.append('    RP = {')
    for iid in sorted(keep):
        if iid in rep:
            fac, standing = rep[iid]
            lines.append(f'        [{iid}] = {fac * 10 + standing},')
    lines.append('    },')
    # what the vendors ask (D-201): only for the vendors of the item's kept sources
    prices = src.prices
    lines.append('    VP = {')
    for iid in sorted(keep):
        npcs = {src.rows[n - 1][6] for n in keep[iid][1] if src.rows[n - 1][0] in ('V', 'P') and len(src.rows[n - 1]) > 6}
        have = {npc: p for npc, p in (prices.get(iid) or {}).items() if npc in npcs}
        if have:
            parts = ['[%d] = { %s }' % (npc, ', '.join(lua_val(v) for v in have[npc])) for npc in sorted(have)]
            lines.append(f'        [{iid}] = {{ ' + ', '.join(parts) + ' },')
    lines.append('    },')
    qtags = info.get('qtags') or {}
    lines.append('    QT = {')
    # a quest record holds its id seventh (a short one, as the collector's, none)
    quest_ids = {src.rows[n - 1][6] for n in used if src.rows[n - 1][0] == 'Q' and len(src.rows[n - 1]) > 6}
    for qid in sorted(quest_ids & set(qtags)):
        lines.append(f'        [{qid}] = {lua_str(qtags[qid])},')
    lines.append('    },')
    # name and icon of the items only the server describes (the addon's own tooltip, D-59)
    unknown = [iid for iid in sorted(keep) if not client_has(info.get('client'), iid)]
    lines.append('    N = {')
    for iid in unknown:
        name = clean_name(keep[iid][0].get('name'))
        if name:
            lines.append(f'        [{iid}] = {lua_str(name)},')
    lines.append('    },')
    lines.append('    IC = {')
    for iid in unknown:
        icon = str(keep[iid][0].get('icon') or '')
        if icon.isdigit() and int(icon) > 0:
            lines.append(f'        [{iid}] = {icon},')
    lines.append('    },')
    # the raid bosses' loot that is no gear, by NPC (F-289)
    lines.append('    BL = {')
    for nid in sorted(src.loot):
        lines.append(f'        [{nid}] = {{' + ', '.join(str(i) for i in src.loot[nid]) + '},')
    lines.append('    },')
    # what the Forever raids' loot tables add that is neither gear nor a boss's other loot yet, by raid and boss (F-319)
    lines.append('    RB = {')
    for rkey in sorted(src.raid_list):
        lines.append(f'        [{lua_str(rkey)}] = {{')
        for boss in sorted(src.raid_list[rkey]):
            lines.append(f'            [{lua_str(boss)}] = {{' + ', '.join(str(i) for i in src.raid_list[rkey][boss]) + '},')
        lines.append('        },')
    lines.append('    },')
    lines.append('    M = {')
    for i in range(0, len(missing), 20):
        lines.append('        ' + ', '.join(str(x) for x in missing[i:i + 20]) + ',')
    lines.append('    },')
    lines.append('}')
    # the addon builds the table on first use (Core/LazyData.lua)
    with open(out, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(lua_data.lazy('\n'.join(lines) + '\n', 'GEAR', len(keep)))
    return len(used)


def default_svs():
    """The scan dumps in the repo root, the SavedVariables Syncthing brings to the N100 and those of
    an installed Forever client: whichever exist."""
    paths = [os.path.join(ROOT, f) for f in ('Amisia_teil1.lua', 'Amisia_teil2.lua')]
    paths.append(build_scan.DEFAULT_SV)
    for flavor in FOREVER_FLAVORS:
        paths += sorted(glob.glob(os.path.join(WOW_ROOT, flavor, 'WTF', 'Account', '*', 'SavedVariables', 'Amisia.lua')))
    return [p for p in paths if os.path.exists(p)]


def optional(what, fn, path, empty):
    """A PC-only source: read when its file is there, else empty."""
    if not os.path.exists(path):
        log(f'{what}: not found ({path}), left out')
        return empty
    return fn(path)


def token_pieces(path=None):
    """{set token: [the set pieces it stands for]} from the shipped TierTokens.lua (tools/build_tiertokens.py; D-263)."""
    path = path or modules.data_file('TierTokens.lua')
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as fh:
        return {int(t): sorted({int(x) for x in re.findall(r':(\d+)(?= |$)', text)})
                for t, text in re.findall(r'^\[(\d+)\]="([^"]*)"', fh.read(), re.M)}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--att', default=att_data.ATT_CACHE, help=f'AllTheThings download (default {att_data.ATT_CACHE})')
    ap.add_argument('--refresh-att', action='store_true', help='download the AllTheThings Forever files first')
    ap.add_argument('--wago', default=None, help='folder with the client tables (ItemSparse, UiMapAssignment, AreaTable, ...; default: the newest copy of each table, tools/client_tables.py)')
    ap.add_argument('--sv', nargs='*', help='Amisia SavedVariables files with item scans (default: repo dumps, '
                                            '~/addons/_SavedVariables/Amisia.lua, installed Forever client)')
    ap.add_argument('--scan-archive', default=build_scan_archive.ARCHIVE,
                    help='the scan archive read under the SavedVariables (default tools/scan_archive.json; "" for none)')
    ap.add_argument('--out', default=OUT)
    ap.add_argument('--nosrc-out', default=None,
                    help='the gear without a known source (default Amisia_Gear/Data/GearNoSource.lua when --out is the '
                         'addon\'s file, else GearNoSource.lua next to --out: a test or a trial build must not '
                         'replace the shipped file)')
    ap.add_argument('--refresh-wowsrc', action='store_true', help='download the wowsrc.com dungeon pages again')
    ap.add_argument('--no-wowsrc', action='store_true', help='leave the wowsrc.com dungeon pages out')
    ap.add_argument('--questie', default=questie_data.QUESTIE_CACHE,
                    help=f'QuestieDB download (default {questie_data.QUESTIE_CACHE}; python3 tools/build.py questie '
                         'refreshes it, D-157); a missing one gives no QuestieDB sources')
    ap.add_argument('--no-questie', action='store_true', help='leave QuestieDB out')
    ap.add_argument('--web', default=web_sources.CACHE,
                    help=f'the fan sites\' parsed item pages (default {web_sources.CACHE}/<site>.json; python3 tools/build.py web '
                         'fills them, D-157 step 2); missing ones give no sources from that site')
    ap.add_argument('--no-web', action='store_true', help='leave the fan sites\' item pages out')
    ap.add_argument('--open-sources', default=open_world.CACHE,
                    help=f'the open community sources\' cache (default {open_world.CACHE}; python3 tools/build.py sources '
                         'fills it, D-201): vendors, prices, costs and standings')
    ap.add_argument('--no-open-sources', action='store_true', help='leave the open community sources out')
    ap.add_argument('--wowsims', default=wowsims_weights.WOWSIMS_CACHE,
                    help=f'the WoWSims download (default {wowsims_weights.WOWSIMS_CACHE}; python3 tools/build.py wowsims '
                         'fills it, F-346, D-252): item sources of its item database')
    ap.add_argument('--no-wowsims', action='store_true', help='leave WoWSims\' item sources out')
    ap.add_argument('--show-unmatched', action='store_true')
    ap.add_argument('--itemsparse', help='ItemSparse CSV export of the Forever client (wago.tools, with hotfixes), or a '
                                         'folder holding ItemSparse[.<build>].csv; refreshes tools/gear_itemsparse.json')
    args = ap.parse_args(argv)
    if args.wago is None:
        import client_tables
        args.wago = client_tables.default_dir()

    if args.refresh_att:
        att_data.refresh(args.att)
    if not os.path.isdir(os.path.join(args.att, 'dungeons & raids')):
        raise SystemExit(f'no AllTheThings download in {args.att}: run with --refresh-att')
    att = att_data.load(args.att, wago=args.wago)
    log(f'AllTheThings {(att["commit"] or "?")[:10]}: {len(att["items"])} items, {len(att["quests"])} quests, '
        f'{len(att["npcs"])} NPCs, {len(att["instances"])} instances'
        + (f'; files that failed: {sorted(att["errors"])}' if att['errors'] else ''))

    svs = args.sv if args.sv is not None else default_svs()
    scan_items, collected, observed = {}, {}, {}
    dbs = [build_scan.load_sv(p) for p in svs]
    # the scan archive under the files (theirs win): what the addon trimmed after a build is kept there
    scan_dbs = build_scan_archive.with_archive(dbs, args.scan_archive)
    if scan_dbs:
        scan_items, _, collected = build_scan.collect(scan_dbs)
    if svs:
        # own observations, heard ones only where two accounts agree, item ids the client has
        item_ok = build_scan.observed_item_filter(args.wago)
        if item_ok is None:
            log(f'no ItemSparse in {args.wago}: the source collector\'s item ids are not checked against the client')
        observed = build_scan.collect_observed(dbs, item_ok)
    found = build_finds.fill_observed(observed, item_ok=build_scan.observed_item_filter(args.wago))   # players outside the guild (F-356)
    if found:
        log(f'finds: {found} quests, vendors and mobs nobody of the own files saw')
    log(f'scan: {len(scan_items)} items from {len(svs)} file(s)' + (' and the scan archive' if len(scan_dbs) > len(dbs) else '')
        + f', {len(collected)} with collector notes; source collector: '
        f'{len((observed or {}).get("q", {}))} quests, {len((observed or {}).get("s", {}))} vendors, '
        f'{len((observed or {}).get("w", {}))} mobs')

    wowsrc = {}
    if not args.no_wowsrc:
        if args.refresh_wowsrc or not os.path.exists(WOWSRC_JSON):
            refresh_wowsrc()
        with open(WOWSRC_JSON, encoding='utf-8') as fh:
            wowsrc = json.load(fh)

    if args.itemsparse:
        refresh_itemsparse(itemsparse_path(args.itemsparse), item_master(scan_items, att['items'], previous_items(OUT)))
    itemsparse = {}
    if os.path.exists(ITEMSPARSE_JSON):
        with open(ITEMSPARSE_JSON, encoding='utf-8') as fh:
            itemsparse = json.load(fh)
    else:
        log('no tools/gear_itemsparse.json: weapon speeds come from tooltips in game')

    crafts = client_crafts(args.wago, att.get('crafted', []), quest_learned(att.get('quests')))
    log(f'client recipes: {sum(len(r) for r in crafts.values())} crafted items with their skill')
    log(f'wowsrc: {len(wowsrc.get("dungeons", []))} dungeons')

    # what earlier scans said, kept in the generated file: the item table and the stats
    last = args.out if os.path.exists(args.out) else OUT
    prev_items, old_stats = previous_items(last), previous_stats(last)
    log(f'last build ({os.path.relpath(last, ROOT)}): {len(prev_items)} items, {len(old_stats)} with stats')
    # the quest scan by id (D-104): its rewards are quest sources where no quest names an item yet
    id_scans = build_scan_archive.id_scans(args.scan_archive or None, dbs)
    scanned = scan_quest_rewards(id_scans)
    facts = load_facts()
    try:
        hand = load_hand_sources(HAND, facts)
        holidays = load_hand_holidays(HAND)
        PVP_VENDOR_NAMES.update(load_hand_pvp_vendors(HAND))
    except HandSourceError as e:
        raise SystemExit(str(e))
    log(f'hand sources (tools/forever_gear_sources.json): {sum(len(v) for v in hand.values())} for {len(hand)} items')
    # QuestieDB (D-157): read from its cache only, never downloaded here; its zones are AreaTable ids
    questie = None if args.no_questie else questie_data.load(args.questie)
    if questie:
        questie['zones'] = questie_data.area_zones(args.wago)
        questie['area_inst'] = att_data.read_area_instances(args.wago)[0]
        questie['area_names'] = questie_data.area_names(args.wago)
        questie['sides'] = questie_data.quest_sides(args.questie)
    # the fan sites' item pages (D-157 step 2): read from the parsed cache only, never fetched here
    web = {} if args.no_web else web_sources.load(args.web)
    if not args.no_web and not web:
        log(f'fan-site item pages: none parsed in {args.web} (python3 tools/build.py web); no sources from them')
    # the open community sources (D-201): read from their cache only, never fetched here
    world, standings = {}, {}
    if not args.no_open_sources:
        world['vendors'] = open_world.vendor_offers(args.open_sources)
        world['items'] = open_world.foreverdb_items(args.open_sources)
        found = build_finds.add_item_sources(world['items'])   # loot two strangers saw (F-356)
        if found:
            log(f'finds: {found} drops two players or more saw, for items nothing else explains')
        standings = open_world.item_standings(args.open_sources)
        if not world['vendors']:
            log(f'open sources: no vendors in {args.open_sources} (python3 tools/build.py sources); none from them')
        world['tokens'] = token_pieces()
        world['raidloot'] = open_raidloot.raid_loot(facts, args.open_sources)
        for r in world['raidloot']:
            if r['unmatched']:
                log(f'raid loot tables: {r["name"]}: no boss of the facts for {", ".join(r["unmatched"])}')
    client_rep = client_reputation(args.wago)
    rep = item_reputation(client_rep, att.get('item_rep'), standings)
    world['rep'] = rep
    # the ids of the client's item table: the export, else the scan archive's ranges
    client = client_item_ids(args.wago)
    if client is None and args.scan_archive and os.path.exists(args.scan_archive):
        client = (build_scan_archive.load(args.scan_archive).get('client') or {}).get('ids')
    # WoWSims' item database (F-346, D-252): read from its cache only, never downloaded here; its zones are AreaTable ids
    wowsims = None if args.no_wowsims else wowsims_weights.load_item_sources(args.wowsims)
    if wowsims:
        wowsims['area_ui'] = (questie or {}).get('zones') or questie_data.area_zones(args.wago)
        itemsparse = add_class_limits(itemsparse, wowsims['classes'], client)
    src, keep, zone_rows, stats, dropped, unmatched, missing = build(
        scan_items, collected, att, crafts, wowsrc, itemsparse, None, facts,
        prev_items, observed, scanned, hand, questie, holidays, web, world, wowsims)
    if world.get('vendors'):
        took = {k: v for k, v in stats.items() if k.startswith('open ') or k.startswith('vendor ')}
        rev = open_world.revisions(args.open_sources)
        log(f'open sources (EG Link {(rev.get("eglink") or "?")[:10]}, ForeverDB {rev.get("foreverdb") or "?"}): '
            f'{len(world["vendors"])} vendors, {len(standings)} item standings; {took}')
    took = {k[len('foreverdb '):]: v for k, v in stats.items() if k.startswith('foreverdb ')}
    if took:
        log(f'ForeverDB item sources: {sum(took.values())} sources for items no other source names: {took}')
    took = {k[len('lootreserve '):]: v for k, v in stats.items() if k.startswith('lootreserve ')}
    if took:
        log(f'raid loot tables (LootReserve): {took}; not yet described, by raid: '
            f'{ {k: sum(len(v) for v in b.values()) for k, b in src.raid_list.items()} }')
    if questie:
        took = {k[len('questie '):]: v for k, v in stats.items() if k.startswith('questie ')}
        log(f'QuestieDB: {sum(took.values())} sources for items no other source names: {took}')
    if wowsims:
        took = {k[len('wowsims '):]: v for k, v in stats.items() if k.startswith('wowsims ')}
        log(f'WoWSims {(wowsims.get("commit") or "?")[:10]}: {len(wowsims["items"])} items with a source, '
            f'{sum(took.values())} sources for items no other source names: {took}')
    web_took = {}
    for site in web:
        took = {k[len(f'web {site} '):]: v for k, v in stats.items() if k.startswith(f'web {site} ')}
        web_took[site] = took
        log(f'{web_sources.site_name(site)}: {len(web[site])} item pages parsed, {sum(took.values())} sources for '
            f'items no other source names: {took}')
    log(f'quest scan rewards: {len(scanned)} quests with reward items, {stats.get("scan quest", 0)} items took one as their source')
    unseen = set_items_unseen(args.wago, scan_items) - set(missing)
    if unseen:
        log(f'scan gear: {len(unseen)} set pieces no item table or scan describes yet')
    missing = client_known(sorted(set(missing) | unseen), args.wago)
    sources = [att_data.ATT_SOURCE + (f' at {att["commit"][:10]}' if att.get('commit') else ''), 'the Amisia item scan']
    if crafts:
        sources.append('the WoW Forever client tables (recipes)')
    if wowsrc:
        sources.append('wowsrc.com')
    if hand:
        sources.append('item sources kept by hand (tools/forever_gear_sources.json)')
    if any(k.startswith('lootreserve ') for k in stats):
        rev = open_raidloot.revision(args.open_sources)
        sources.append(open_raidloot.CREDIT + (f' at {rev[:10]}' if rev else '') + ' (the Forever raids\' boss loot, F-319)')
    if questie and any(k.startswith('questie ') for k in stats):
        sources.append(questie_data.QUESTIE_SOURCE + (f' at {questie["commit"][:10]}' if questie.get('commit') else ''))
    if wowsims and any(k.startswith('wowsims ') for k in stats):
        sources.append(f"WoWSims' item database for WoW Forever (github.com/{wowsims_weights.WOWSIMS_REPO}, "
                       f'{wowsims_weights.WOWSIMS_LICENSE}; see LICENSES/WoWSims-MIT.txt)'
                       + (f' at {wowsims["commit"][:10]}' if wowsims.get('commit') else '')
                       + ' (dungeon trash, summoned bosses and chests, vendors, quests of items no other source names, F-346)')
    for site, took in web_took.items():
        if took:
            sources.append(web_sources.credit(site))
    credits = []
    used = {k for k in stats if k.startswith('open ') or k.startswith('vendor ') or k.startswith('foreverdb ')}
    # an item standing only ForeverDB gives (not the client's ItemSparse) is its data too
    if used or any(i in keep and i not in client_rep for i in standings):
        fdb = open_world.foreverdb_credit(args.open_sources)
        if fdb:
            credits.append(fdb)
        if any(k.startswith('foreverdb ') for k in stats):
            sources.append('item sources players saw in Forever or the Forever client names (PvP rank gear, drops, '
                           'quests): ForeverDB addon data (GPL-3.0 with its credit above)')
        sources.append('vendors, prices, costs and standings players saw in Forever: ForeverDB addon data (GPL-3.0 '
                       'with its credit above) and EG Link output: ' + open_world.EGLINK_CREDIT + ', changed (one '
                       'price per vendor and item, VP; see LICENSES/THIRD-PARTY.md)')
    # a build into another file keeps its own copy of the quest type archive beside it (a test's trial build
    # with the synced SavedVariables once wrote their new quest types into tools/quest_tag_archive.json on every
    # check, and the release refused the changed tree, 2026-11-16)
    tag_path = QUEST_TAGS
    if os.path.abspath(args.out) != os.path.abspath(OUT):
        tag_path = os.path.join(os.path.dirname(os.path.abspath(args.out)), 'quest_tag_archive.json')
        if not os.path.exists(tag_path) and os.path.exists(QUEST_TAGS):
            shutil.copyfile(QUEST_TAGS, tag_path)
    qtags = update_quest_tags(dbs, path=tag_path)
    # the quest scan by id (D-104): levels where the sources have none, types the quest log did not teach
    qinfo = scan_quest_info(id_scans)
    took = apply_quest_scan(src, qinfo)
    log(f'needed levels: {settle_levels(src, keep)} items take theirs from a quest\'s level or their item level')
    qtags = scan_quest_tags(qtags, qinfo)
    no_level = sum(1 for r in src.rows if r[0] == 'Q' and len(r) > 2 and not r[2])
    log(f'quest scan: {len(qinfo)} quests scanned, {took} quest levels taken; {no_level} quest sources still without a level')
    n_src = write_lua(args.out, src, keep, zone_rows, {'built': time.strftime('%Y-%m-%d'), 'sources': sources,
                                                      'credits': credits, 'rep': rep, 'qtags': qtags, 'client': client},
                      missing, old_stats)
    # the scanned gear without a known source (D-107), with its class limits and speeds from ItemSparse
    keys = scored_stat_keys()
    first, _ = no_source(scan_items, src.named, keys)
    limits = add_class_limits(sparse_for(args.wago, first), (wowsims or {}).get('classes') or {}, client)
    nsrc, ndropped = no_source(scan_items, src.named, keys, limits)
    if args.nosrc_out is None:
        args.nosrc_out = (NOSRC_OUT if os.path.abspath(args.out) == os.path.abspath(OUT)
                          else os.path.join(os.path.dirname(os.path.abspath(args.out)), 'GearNoSource.lua'))
    write_no_source(args.nosrc_out, nsrc, {'built': time.strftime('%Y-%m-%d'), 'client': client})
    log(f'without a known source: {len(nsrc)} items -> {os.path.relpath(args.nosrc_out, ROOT)} '
        f'({os.path.getsize(args.nosrc_out) // 1024} KB); left out: '
        + ', '.join(f'{k} {len(v)}' for k, v in ndropped.items()))
    log(f'reputation: {sum(1 for i in keep if i in rep)} of {len(keep)} items ask for a standing')
    scanned = sum(1 for k in keep.values() if k[0].get('stats'))
    kept_old = sum(1 for i, k in keep.items() if not k[0].get('stats') and i in old_stats)
    log(f'stats: {scanned} of {len(keep)} items from the scan, {kept_old} kept from the last build; '
        f'{len(missing)} ids for /amisia scan gear')
    # GearWeights.lua is Amisia's own since 2.5 (tools/build_bis.py); this build never writes it
    log(f'links found: {stats}')
    log(f'left out: {dropped}')
    no_id = sum(1 for u in unmatched if u.endswith('(no item id)'))
    log(f'wowsrc items left out: {len(unmatched) - no_id} not in the item tables, {no_id} without an item id')
    if args.show_unmatched:
        for u in unmatched:
            log('  ' + u)
    log(f'{os.path.relpath(args.out, ROOT)}: {len(keep)} items, {n_src} sources, {os.path.getsize(args.out) // 1024} KB')


if __name__ == '__main__':
    main()
