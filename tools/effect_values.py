"""What an item's effect is worth on level 60, measured with the WoWSims simulation (F-358, D-265).

Amisia scores an item's stats; what it does on a hit or when used it cannot compute. This tool measures it: per spec it
runs the simulation (github.com/wowsims/forever, MIT) with two equal characters, one wearing the item and one a copy
with the same stats and no effect, and turns the difference in damage into attack power (AP) or spell power (SP), by
what 100 points of it add to the same character. Set bonuses (the pieces in the set against copies outside it) and
enchantments (the worn item with and without) go the same way.

    python3 tools/build.py effects [--refresh] [--only items|sets|enchants] [--build NAME] [--limit N] [--minutes N]

--refresh downloads the simulation: the official release CLI_VERSION, its SHA-256 checked against CLI_SHA256, and the
ready characters of the same version, into ~/addons/_cache/wowsims-cli (or $AMISIA_WOWSIMS_CLI). The program runs with
DO_NOT_TRACK=1 (no reports to its makers) and gets presets and item ids only. `build.py data` never starts it: it reads
the result, tools/effect_values.json, which is committed. Only damage specs are measured (BUILDS); healers and tanks
have no value, nor has anything below level MIN_LEVEL.

Rules of a measurement (measure()): pairs of runs with the same seed, the seeds of two pairs SEED_STEP apart (the
simulation counts a seed up per fight, so close seeds would share fights and fake precision). A first short pair with no
difference at all means the simulation does not know the effect or the rotation never uses it: no value, never "0".
Else pairs until the 99 % interval is small enough, at most MAX_PAIRS; a value counts only when the whole interval is
above zero and it is worth at least MIN_WORTH points. A result is kept while the version, the character and the item's record
stay the same (its "h"), so a later run measures only what is new and an interrupted one goes on.
"""
import argparse
import concurrent.futures
import copy
import hashlib
import io
import json
import math
import os
import re
import subprocess
import sys
import tempfile
import threading
import time
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'effect_values.json')
ENCHANT_DATA = os.path.join(os.path.dirname(HERE), 'Amisia_Gear', 'Data', 'EnchantData.lua')
CLI_DIR = os.path.expanduser(os.environ.get('AMISIA_WOWSIMS_CLI') or '~/addons/_cache/wowsims-cli')
WOWSIMS_REPO = 'wowsims/forever'
CLI_VERSION = 'v1.0.130'
CLI_SHA256 = '526c901861382de6a9f112baf5f939e512e0cf314b3172dbc2ed98c147bcf276'
CLI_ZIP = 'wowsimcli_linux_amd64.zip'
USER_AGENT = 'Amisia-build-tool/1.0 (tools/effect_values.py; +https://github.com/amisia-loot/amisia)'
PAUSE = 0.2             # seconds between two requests

LEVEL = 60
MIN_LEVEL = 50          # items below are not measured (the user, 2026-12-23)
FIGHTS = 1000           # per run; many short pairs know the spread better than a few long ones
SCREEN_FIGHTS = 300     # the first, short pair
SEED_STEP = 10_000_000  # far more than the fights of a run
MIN_PAIRS, MAX_PAIRS = 6, 16
MIN_WORTH = 3.0         # points of AP or SP; less is not worth a line
CLOSE_ENOUGH = (0.15, 5.0)   # the interval's half: 15 % of the value or 5 points, whichever is larger
# Student's t, 99 % two-sided, by the number of pairs
T99 = {2: 63.66, 3: 9.925, 4: 5.841, 5: 4.604, 6: 4.032, 7: 3.707, 8: 3.499, 9: 3.355, 10: 3.250,
       11: 3.169, 12: 3.106, 13: 3.055, 14: 3.012, 15: 2.977, 16: 2.947}

STAT_AP, STAT_RAP, STAT_SP = 14, 15, 5   # proto/common.proto: Stat
UNIT_STATS = {'AP': (STAT_AP, STAT_RAP), 'SP': (STAT_SP,)}
UNIT_POINTS = 100

# GearData's equip locations -> the simulation's equipment list (proto/common.proto: ItemSlot)
SLOT = {'HEAD': 0, 'NECK': 1, 'SHOULDER': 2, 'CLOAK': 3, 'CHEST': 4, 'ROBE': 4, 'WRIST': 5, 'HAND': 6, 'WAIST': 7,
        'LEGS': 8, 'FEET': 9, 'FINGER': 11, 'TRINKET': 13, 'WEAPON': 14, 'WEAPONMAINHAND': 14, '2HWEAPON': 14,
        'WEAPONOFFHAND': 15, 'SHIELD': 15, 'HOLDABLE': 15, 'RANGED': 16, 'RANGEDRIGHT': 16, 'THROWN': 16, 'RELIC': 16}
PAIRED = {11: 10, 13: 12}
MAIN, OFF = 14, 15
DAGGER = 15             # the item subclass
SPECS_DIR = 'ui/specs/'

# The characters: Amisia's class and spec, a name, how the character is put together, the weapons it fights with
# ('2H', '1H', 'DAGGER'; None: any) and whether an off-hand weapon is measured too. A spec with several ways to play has
# several; the smallest value counts, over those that can hold the item. "files": a ready character of the simulation, a
# later file laid over the earlier ones; "hand": put together here from its gear set and rotation (the site builds it in
# TypeScript), the numbers from the same version's presets.ts.
WARRIOR_BUFFS = dict(
    race='RaceOrc', individual={'greaterBlessingOfKings': True, 'greaterBlessingOfMight': 1},
    raid={'powerWordFortitude': True, 'markOfTheWild': True, 'strengthOfEarthTotem': 1, 'windfuryTotem': True,
          'graceOfAirTotem': 1, 'leaderOfThePack': True},
    debuffs={'giftOfArthas': True, 'exposeArmor': True, 'faerieFire': True, 'sunderArmor': True, 'curseOfRecklessness': True})
MAGE_BUFFS = dict(
    race='RaceGnome', individual={'greaterBlessingOfKings': True, 'greaterBlessingOfWisdom': 1},
    raid={'prayerOfSpirit': True, 'arcaneIntellect': True, 'markOfTheWild': True, 'powerWordFortitude': True,
          'moonkinAura': True},
    party={'manaSpringTotem': 2, 'manaTideTotems': 1}, debuffs={'curseOfElements': True, 'judgementOfWisdom': True})
WARRIOR_FOOD = {'flaskId': 274274, 'foodId': 20452, 'mhImbueId': 18262, 'elixirIds': [13452], 'extraIds': [12451, 12460],
                'resourcePotId': 13442}
ROGUE_FOOD = {'flaskId': 274275, 'foodId': 250072, 'elixirIds': [13452], 'extraIds': [12451, 12460], 'conjuredId': 7676,
              'mhImbueId': 18262, 'ohImbueId': 18262}
MAGE_FOOD = {'flaskId': 13512, 'foodId': 13933, 'elixirIds': [13454], 'mhImbueId': 20750, 'resourcePotId': 13444}
INSTANT, DEADLY = 8928, 8985


def _warrior(gear, apl, talents, off=False):
    return dict(WARRIOR_BUFFS, cls='ClassWarrior', gear=f'warrior/dps/gear_sets/{gear}.gear.json', apl=f'warrior/dps/apls/{apl}.apl.json',
                talents=talents, food=dict(WARRIOR_FOOD, **({'ohImbueId': 18262} if off else {})), distance=25,
                options=('dpsWarrior', {'options': {'classOptions': {
                    'queueDelay': 250, 'startingRage': 50, 'useBattleShout': True, 'defaultStance': 'WarriorStanceBerserker',
                    'stanceSnapshot': True}}}))


def _rogue(gear, talents, mh, oh):
    return dict(WARRIOR_BUFFS, cls='ClassRogue', gear=f'rogue/dps/gear_sets/{gear}.gear.json', apl='rogue/dps/apls/default.apl.json',
                talents=talents, food=dict(ROGUE_FOOD, mhWeaponImbueId=mh, ohWeaponImbueId=oh), distance=5,
                options=('rogue', {'options': {'classOptions': {}}}))


def _mage(gear, apl, talents, distance=20):
    return dict(MAGE_BUFFS, cls='ClassMage', gear=f'mage/dps/gear_sets/{gear}.gear.json', apl=f'mage/dps/apls/{apl}.apl.json',
                talents=talents, food=MAGE_FOOD, distance=distance,
                options=('mage', {'options': {'classOptions': {'defaultMageArmor': 'MageArmorMageArmor'}}}))


BUILDS = [
    ('SHAMAN', 'enh', 'enhancement', 'AP', {'files': ['shaman/enhancement/defaults.siml']}, None, False),
    ('SHAMAN', 'ele', 'elemental', 'SP', {'files': ['shaman/elemental/defaults.siml']}, None, False),
    ('PRIEST', 'shadow', 'shadow', 'SP', {'files': ['priest/dps/defaults.siml']}, None, False),
    ('DRUID', 'balance', 'balance', 'SP', {'files': ['druid/balance/defaults.siml']}, None, False),
    ('HUNTER', 'dps', 'marksmanship', 'AP', {'files': ['hunter/dps/defaults.siml', 'hunter/dps/builds/mm.siml']}, None, False),
    ('HUNTER', 'dps', 'beastmastery', 'AP', {'files': ['hunter/dps/defaults.siml', 'hunter/dps/builds/bm.siml']}, None, False),
    ('PALADIN', 'ret', 'unsealed wrath', 'AP', {
        'files': ['paladin/retribution/defaults.siml', 'paladin/retribution/builds/unsealed_wrath.siml'],
        'apl': 'paladin/retribution/apls/default.apl.siml'}, ('2H',), False),
    ('WARLOCK', 'affli', 'affliction', 'SP', {'files': ['warlock/dps/builds/aff_wrack.build.json']}, None, False),
    ('WARLOCK', 'destro', 'destruction', 'SP', {'files': ['warlock/dps/builds/destro.build.json']}, None, False),
    ('WARRIOR', 'dps', 'arms', 'AP', {'hand': _warrior('bis_arms', 'arms', '30303213132215201-05050005012-1')}, ('2H',), False),
    ('WARRIOR', 'dps', 'fury', 'AP', {'hand': _warrior('bis_fury', 'fury', '30303213102-050530035122100231', True)},
     ('1H', 'DAGGER'), True),
    ('ROGUE', 'dps', 'combat', 'AP', {'hand': _rogue('sinister/sinister_ar', '00530320201-3200132202012321551', DEADLY, INSTANT)},
     ('1H', 'DAGGER'), True),
    ('ROGUE', 'dps', 'mutilate', 'AP', {'hand': _rogue('muti/muti', '00530311231251031-32030302020103-001', INSTANT, DEADLY)},
     ('DAGGER',), True),
    ('MAGE', 'frost', 'frost', 'SP', {'hand': _mage('raidFrost', 'frost', '203205-3-053500031121331251', 28)}, None, False),
    ('MAGE', 'fire', 'fire', 'SP', {'hand': _mage('raidFire', 'deepFire', '0502052001001-55500001230133031-003')}, None, False),
    ('MAGE', 'arcane', 'arcane', 'SP', {'hand': _mage('raidArcane', 'arcane', '050205223101311531-5500003-003')}, None, False),
    ('DRUID', 'feral', 'cat', 'AP', {'hand': dict(
        WARRIOR_BUFFS, race='RaceTauren', cls='ClassDruid', gear='druid/feralcat/gear_sets/cat.gear.siml',
        apl='druid/feralcat/apls/adaptive.apl.siml', talents='050021-53200032123012125001-055', distance=5,
        food={'flaskId': 274274, 'foodId': 250072, 'conjuredId': 12662, 'mhImbueId': 12643, 'extraIds': [12460, 12451],
              'elixirIds': [13452], 'resourcePotId': 13444},
        options=('feralCatDruid', {'options': {'assumeBleedActive': True}}))}, None, False),
]
ENCOUNTER_FROM = 'shaman/enhancement/defaults.siml'


def log(*a):
    print(*a, file=sys.stderr, flush=True)


# ---------------------------------------------------------------- the download
def wanted_files():
    """The files of the repository a measurement reads: the item database, the licence, every setup of BUILDS and what the
    .siml files lay under them ("use" lines name files beside them, so a spec's whole set of .siml files)."""
    out = {'LICENSE', 'go.mod', 'assets/database/db.json'}
    for *_, how, _weapons, _off in BUILDS:
        hand = how.get('hand') or {}
        out |= {SPECS_DIR + f for f in how.get('files', ()) if not f.endswith('.siml')}
        out |= {SPECS_DIR + f for f in (how.get('apl'), hand.get('gear'), hand.get('apl')) if f}
    return out


SIML = re.compile(r'^ui/specs/[a-z]+/[a-z]+/(?:[a-z_]+/)?[\w.-]+\.siml$')


def refresh(dest=CLI_DIR):
    """Downloads the program and the characters of CLI_VERSION; a file whose checksum is wrong is never unpacked."""
    import att_data
    token = att_data._token()

    def get(url, raw=True):
        headers = {'User-Agent': USER_AGENT}
        if token and url.startswith('https://api.github.com/'):
            headers['Authorization'] = 'Bearer ' + token
        if raw and url.startswith('https://api.github.com/'):
            headers['Accept'] = 'application/vnd.github.raw'
        time.sleep(PAUSE)
        with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=180) as r:
            return r.read()

    api = f'https://api.github.com/repos/{WOWSIMS_REPO}'
    blob = get(f'https://github.com/wowsims/forever/releases/download/{CLI_VERSION}/{CLI_ZIP}')
    unpack(blob, dest)
    listing = json.loads(get(f'{api}/git/trees/{CLI_VERSION}?recursive=1', raw=False))
    if listing.get('truncated'):
        raise SystemExit('the repository listing is truncated')
    want = wanted_files()
    n = 0
    for t in listing['tree']:
        if t['type'] == 'blob' and (t['path'] in want or SIML.match(t['path'])):
            out = os.path.join(dest, 'repo', t['path'])
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with open(out, 'wb') as fh:
                fh.write(get(f"{api}/git/blobs/{t['sha']}"))
            n += 1
    with open(os.path.join(dest, 'VERSION'), 'w', encoding='utf-8') as fh:
        fh.write(CLI_VERSION + '\n')
    log(f'WoWSims {CLI_VERSION}: the program and {n} files -> {dest}')


def unpack(blob, dest):
    digest = hashlib.sha256(blob).hexdigest()
    if digest != CLI_SHA256:
        raise SystemExit(f'{CLI_ZIP} of {CLI_VERSION} has the checksum {digest}, not the known one: not used')
    os.makedirs(dest, exist_ok=True)
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        data = z.read('wowsimcli')
    path = os.path.join(dest, 'wowsimcli')
    with open(path + '.new', 'wb') as fh:
        fh.write(data)
    os.chmod(path + '.new', 0o755)
    os.replace(path + '.new', path)


# ---------------------------------------------------------------- the simulation
class Sim:
    """The program and the characters of one download. run(request) -> damage per second."""

    def __init__(self, base=CLI_DIR):
        self.base, self.repo, self.cli = base, os.path.join(base, 'repo'), os.path.join(base, 'wowsimcli')
        try:
            with open(os.path.join(base, 'VERSION'), encoding='utf-8') as fh:
                version = fh.read().strip()
        except OSError:
            version = None
        if version != CLI_VERSION:
            raise SystemExit(f'no simulation {CLI_VERSION} in {base} (found: {version}); python3 tools/build.py effects --refresh')
        self.env = dict(os.environ, DO_NOT_TRACK='1', GOMAXPROCS='1')
        with open(os.path.join(self.repo, 'assets/database/db.json'), encoding='utf-8') as fh:
            db = json.load(fh)
        self.items = {i['id']: i for i in db['items']}
        self.enchants = db['enchants']
        self.kept, self.gears = {}, {}
        self.encounter = self.load(ENCOUNTER_FROM)['encounter']

    def load(self, rel):
        path = os.path.join(self.repo, SPECS_DIR, rel)
        if rel.endswith('.json'):
            with open(path, encoding='utf-8') as fh:
                return json.load(fh)
        r = subprocess.run([self.cli, 'siml', 'parse', '-json', path], capture_output=True, text=True, env=self.env,
                           cwd=self.repo, timeout=60)
        if r.returncode:
            raise SystemExit(f'{rel}: {r.stderr.strip()[:300]}')
        return json.loads(r.stdout)

    def character(self, how):
        """{'player', 'raidBuffs', 'partyBuffs', 'debuffs'} of a BUILDS entry."""
        if 'files' in how:
            out = {'player': {}}
            for rel in how['files']:
                d = self.load(rel)
                out['player'].update(d.get('player') or {})
                for k in ('raidBuffs', 'partyBuffs', 'debuffs'):
                    if d.get(k):
                        out[k] = d[k]
            if how.get('apl'):
                out['player']['rotation'] = self.load(how['apl'])
        else:
            h = how['hand']
            field, options = h['options']
            out = {'player': {
                'name': 'Player', 'race': h['race'], 'class': h['cls'], 'equipment': self.load(h['gear']), 'consumables': h['food'],
                'buffs': h['individual'], field: options, 'talentsString': h['talents'], 'profession1': 'Engineering',
                'profession2': 'Enchanting', 'rotation': self.load(h['apl']), 'reactionTimeMs': 150, 'reactionTimeMaxMs': 350,
                'distanceFromTarget': h['distance']}, 'raidBuffs': h['raid'], 'partyBuffs': h.get('party', {}),
                'debuffs': h['debuffs']}
        items = out['player']['equipment']['items']
        items.extend({} for _ in range(17 - len(items)))
        rot = out['player'].get('rotation') or {}
        if rot.get('type') not in ('TypeAPL', 'TypeAuto'):
            raise SystemExit(f'a character without a rotation the program can run: {how}')
        return out

    def gear_of(self, b):
        if b not in self.gears:
            self.gears[b] = self.character(BUILDS[b][4])['player']['equipment']['items']
        return self.gears[b]

    def request(self, char, gear, seed, fights, bonus=None, fakes=()):
        """A run of char wearing gear (17 entries); fakes: item records the program does not know (the copies)."""
        p = copy.copy(char['player'])
        p['equipment'] = {'items': gear}
        if fakes:
            p['database'] = {'items': list(fakes)}
        if bonus:
            stats = [0] * (max(bonus) + 1)
            for k, v in bonus.items():
                stats[k] = v
            p['bonusStats'] = {'stats': stats}
        return {'raid': {'parties': [{'players': [p], 'buffs': char.get('partyBuffs') or {}}], 'numActiveParties': 1,
                         'buffs': char.get('raidBuffs') or {}, 'debuffs': char.get('debuffs') or {}},
                'encounter': self.encounter, 'simOptions': {'iterations': fights, 'randomSeed': str(seed)}}

    def run(self, request, keep=False):
        """The damage per second; keep: remember it, for a run that several measurements share."""
        if keep:
            key = record_hash(request)
            if key not in self.kept:
                self.kept[key] = self.run(request)
            return self.kept[key]
        with tempfile.TemporaryDirectory(prefix='amisia-sim-') as d:
            a, b = os.path.join(d, 'in.json'), os.path.join(d, 'out.json')
            with open(a, 'w', encoding='utf-8') as fh:
                json.dump(request, fh)
            r = subprocess.run([self.cli, 'sim', '--infile', a, '--outfile', b], capture_output=True, text=True, env=self.env,
                               cwd=self.repo, timeout=300, preexec_fn=lambda: os.nice(15))
            if r.returncode:
                raise SimError(r.stderr.strip()[-300:])
            with open(b, encoding='utf-8') as fh:
                res = json.load(fh)
        if res.get('error'):
            raise SimError(str(res['error'])[:300])
        return res['raidMetrics']['parties'][0]['players'][0]['dps']['avg']


class SimError(Exception):
    pass


# ---------------------------------------------------------------- the measurement
def interval(values):
    """(mean, half of the 99 % interval) of the differences of independent pairs."""
    n = len(values)
    mean = sum(values) / n
    if n < 2:
        return mean, math.inf
    sd = math.sqrt(sum((v - mean) ** 2 for v in values) / (n - 1))
    return mean, T99[min(n, max(T99))] * sd / math.sqrt(n)


def measure(diff, per_point):
    """diff(seed, fights) -> the damage the effect adds in one pair of runs; per_point: the damage of one point of AP or SP.
    Returns {'v': points, 'ci': half of the 99 % interval in points, 'n': pairs}, or {'none': why}."""
    if diff(1, SCREEN_FIGHTS) == 0:
        return {'none': 'unknown'}
    seen = []
    while len(seen) < MAX_PAIRS:
        seen.append(diff(1 + SEED_STEP * (len(seen) + 1), FIGHTS) / per_point)
        if len(seen) < MIN_PAIRS:
            continue
        mean, half = interval(seen)
        # clearly nothing (or worse than nothing), or known well enough
        if mean + half < MIN_WORTH or half <= max(CLOSE_ENOUGH[0] * abs(mean), CLOSE_ENOUGH[1]):
            break
    mean, half = interval(seen)
    if mean - half <= 0 or mean < MIN_WORTH:
        return {'none': 'small', 'v': round(mean, 1), 'ci': round(half, 1), 'n': len(seen)}
    return {'v': round(mean, 1), 'ci': round(half, 1), 'n': len(seen)}


TWIN = 9_000_000        # where the copies' ids start


def twin(item, keep_set=True):
    """A copy of a database item without its effect: the effects hang on the item's id, so another id has none. The id comes
    from the record, so two items with the same stats share their copy (and its runs)."""
    out = {k: item[k] for k in ('type', 'armorType', 'weaponType', 'handType', 'rangedWeaponType', 'weaponSpeed',
                                'quality', 'scalingOptions') if k in item}
    if keep_set:
        out.update({k: item[k] for k in ('setName', 'setId') if k in item})
    out['scalingOptions'] = {k: {f: v for f, v in o.items() if f not in ('randPropPoints', 'ilvl')}
                             for k, o in (out.get('scalingOptions') or {}).items()}
    out['id'] = TWIN + int(record_hash(out), 16) % 100_000_000
    return dict(out, name='Copy')


def place(gear, loc, iid, off=False):
    """(gear without what stands in the way, the slot for the item): the slot it already has, else its slot. The other trinket
    comes off (two on-use trinkets share a cooldown), and the off hand beside a two-hander."""
    gear = [dict(g) for g in gear]
    slot = OFF if off else SLOT[loc]
    other = PAIRED.get(slot)
    if loc == 'TRINKET':
        gear[other] = {}
    elif other is not None and gear[other].get('id') == iid:
        gear[other] = {}
    if loc == '2HWEAPON':
        gear[OFF] = {}
    if loc == 'WEAPON':
        rest = MAIN if off else OFF
        if gear[rest].get('id') == iid:
            gear[rest] = {}
    return gear, slot


def fits(row, weapons):
    """Whether a build can fight with an item: row is GearData's (location, class, subclass, level, ..., class mask)."""
    loc, kind, sub = row[0], row[1], row[2]
    if kind == 2 and SLOT.get(loc) in (MAIN, OFF) and weapons:
        have = '2H' if loc == '2HWEAPON' else 'DAGGER' if sub == DAGGER else '1H'
        return have in weapons
    if weapons == ('2H',) and loc in ('SHIELD', 'HOLDABLE'):
        return False
    return SLOT.get(loc) is not None


CLASS_BIT = {'WARRIOR': 1, 'PALADIN': 2, 'HUNTER': 4, 'ROGUE': 8, 'PRIEST': 16, 'SHAMAN': 64, 'MAGE': 128, 'WARLOCK': 256,
             'DRUID': 1024}


def has_class(row, cls):
    mask = row[7] or 0
    return mask <= 0 or bool(int(mask) & CLASS_BIT[cls])


def record_hash(*parts):
    return hashlib.sha256(json.dumps(parts, sort_keys=True).encode()).hexdigest()[:10]


KINDS = ('items', 'sets', 'enchants')


def empty_values():
    return {'sim': CLI_VERSION, 'open': {}, 'builds': {}, 'items': {}, 'sets': {}, 'enchants': {}}


def text_hash(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()[:6]


def load_values(path=OUT):
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            return json.load(fh)
    return empty_values()


def save_values(data, path=OUT):
    """One line per measured thing, so a diff reads."""
    out = ['{', f'"sim": {json.dumps(data["sim"])},', f'"open": {json.dumps(data["open"], sort_keys=True)},']
    parts = []
    for key in ('builds', 'items', 'sets', 'enchants'):
        def order(k):
            return [int(x) if x.isdigit() else x for x in k.split(':')]
        rows = [f'{json.dumps(k)}: {json.dumps(data[key][k], sort_keys=True, ensure_ascii=False)}'
                for k in sorted(data[key], key=order if key != 'builds' else str)]
        parts.append(f'"{key}": {{\n' + ',\n'.join(rows) + '\n}')
    with open(path + '.new', 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('\n'.join(out) + '\n' + ',\n'.join(parts) + '\n}\n')
    os.replace(path + '.new', path)


# ---------------------------------------------------------------- what is measured
def planner():
    """(gear rows {id: row}, {id: effect text}, sets {id: {items, bonuses, scored}}, usable(cls, row)) from the build's own files."""
    import build_bis
    gear = build_bis.load_gear(build_bis.GEAR_DATA)
    gd = build_bis.load_gamedata()
    effects = {}
    for iid in gear['I']:
        texts = build_bis.item_effects(gd, iid)[1]
        if texts:
            effects[iid] = '; '.join(texts)
    return gear['I'], effects, gd


def item_jobs(sim, rows, effects, usable):
    """[(key, build index, loc, off)] of the items with an effect Amisia does not score, from MIN_LEVEL on."""
    out = []
    for iid in sorted(effects):
        row = rows[iid]
        if row[3] < MIN_LEVEL or iid not in sim.items or SLOT.get(row[0]) is None:
            continue
        # an effect that works in some kind of area only: the measured fight stands in one, most do not
        if sim.items[iid].get('areaTypes'):
            continue
        for b, (cls, _spec, _name, _unit, _how, weapons, dual) in enumerate(BUILDS):
            if not usable(cls, row, LEVEL) or not fits(row, weapons) or not has_class(row, cls):
                continue
            if row[0] != 'WEAPONOFFHAND' or dual:
                out.append((str(iid), b, row[0], row[0] == 'WEAPONOFFHAND'))
            if dual and row[0] == 'WEAPON':
                out.append((str(iid), b, row[0], True))
    return out


def lua_table(path, field):
    """One table of a generated data file, read in an empty Lua without the game (as build_bis.load_gear does)."""
    import lua_data
    from lupa.lua51 import LuaRuntime
    lua = LuaRuntime(unpack_returned_tuples=True)
    with open(path, encoding='utf-8') as fh:
        src = lua_data.eager(fh.read())
    ns = lua.eval('{}')
    lua.eval('function(s, ns) return assert(loadstring(s))("Amisia", ns) end')(src, ns)
    return ns[field]


def set_jobs(sim, rows, sets, effects, usable):
    """[("set:threshold", build index, pieces, False)] of the bonuses Amisia does not score: pieces of the set, one per slot, as
    many as the bonus asks, the last one without an effect of its own (its copy outside the set is the other side)."""
    out = []
    for sid, bonuses, items in sets:
        scored = {thr for thr, text in bonuses if text}
        for thr in sorted({thr for thr, text in bonuses if not text} - scored):
            for b, (cls, _spec, _name, _unit, _how, weapons, _dual) in enumerate(BUILDS):
                by_slot = {}
                for iid in items:
                    row = rows.get(iid)
                    if (row and iid in sim.items and row[3] >= MIN_LEVEL and usable(cls, row, LEVEL) and has_class(row, cls)
                            and fits(row, weapons)):
                        by_slot.setdefault(SLOT[row[0]], iid)
                pieces = sorted(by_slot.values(), key=lambda i: (i not in effects, i))
                if len(pieces) >= thr and pieces[-1] not in effects:
                    out.append((f'{sid}:{thr}', b, tuple(pieces[:thr - 1] + pieces[-1:]), False))
    return out


def enchant_jobs(sim, rows, enchants, sources):
    """[("enchantment", build index, slot, off hand)] of the enchantments that do something Amisia does not score and add no
    stats it does: on the first item of the character it fits. sources: EnchantData's S rows."""
    known = {e['effectId'] for e in sim.enchants}
    where = {}
    for text in sources:
        _kind, _id, ench, _skill, _level, cls, inv, sub = (text.split(':') + [''] * 8)[:8]
        where.setdefault(int(ench), []).append((int(cls or 0), set(inv.split(',')) - {''}, set(sub.split(',')) - {''}))
    out = []
    for ench, text in sorted(enchants.items()):
        stats, fx = text.split('|')[:2]
        if stats or fx == '0' or ench not in known:
            continue
        for b, (*_, _weapons, dual) in enumerate(BUILDS):
            for slot, worn in enumerate(sim.gear_of(b)):
                row = rows.get(worn.get('id'))
                if not row or (slot == OFF and not dual and row[1] == 2):
                    continue
                if any(c == row[1] and (not inv or 'INVTYPE_' + row[0] in inv) and (not sub or str(row[2]) in sub)
                       for c, inv, sub in where.get(ench, ())):
                    off = slot == OFF and row[1] == 2
                    if (str(ench), b, off) not in {(o[0], o[1], o[3]) for o in out[-4:]}:
                        out.append((str(ench), b, slot, off))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--refresh', action='store_true', help=f'download the simulation {CLI_VERSION} first')
    ap.add_argument('--only', choices=('items', 'sets', 'enchants'), default=None)
    ap.add_argument('--build', action='append', default=None, help='only this character (a name of BUILDS)')
    ap.add_argument('--limit', type=int, default=None, help='at most N measurements')
    ap.add_argument('--minutes', type=float, default=None, help='stop after N minutes; the next run goes on')
    ap.add_argument('--workers', type=int, default=3, help='runs side by side (default 3 of the four cores)')
    ap.add_argument('--out', default=OUT)
    args = ap.parse_args(argv)
    if args.refresh:
        refresh()
    sim = Sim()
    return Session(sim, args).go()


class Session:
    def __init__(self, sim, args):
        self.sim, self.args = sim, args
        self.data = load_values(args.out)
        if self.data.get('sim') != CLI_VERSION:
            self.data = empty_values()
        self.chars, self.lock, self.rows, self.effects, self.siblings = {}, threading.RLock(), {}, {}, {}

    def char(self, b):
        """(character, its gear, damage of one point, hash) of a build; the point is measured once per version."""
        with self.lock:
            if b in self.chars:
                return self.chars[b]
        cls, spec, name, unit, how, _w, _d = BUILDS[b]
        c = self.sim.character(how)
        gear = c['player']['equipment']['items']
        h = record_hash(c, self.sim.encounter, FIGHTS)
        known = self.data['builds'].get(name)
        if not known or known.get('h') != h:
            bonus = {k: UNIT_POINTS for k in UNIT_STATS[unit]}
            diffs = []
            for i in range(MIN_PAIRS):
                seed = 1 + SEED_STEP * (i + 1)
                diffs.append(self.sim.run(self.sim.request(c, gear, seed, FIGHTS, bonus=bonus))
                             - self.sim.run(self.sim.request(c, gear, seed, FIGHTS)))
            mean, half = interval(diffs)
            if mean - half <= 0:
                raise SystemExit(f'{name}: {UNIT_POINTS} {unit} add no measurable damage ({mean:.2f} +- {half:.2f})')
            known = {'spec': f'{cls}/{spec}', 'unit': unit, 'point': round(mean / UNIT_POINTS, 5),
                     'ci': round(half / UNIT_POINTS, 5), 'h': h}
        with self.lock:
            self.data['builds'][name] = known
            self.chars[b] = (c, gear, known['point'], h)
            return self.chars[b]

    def item(self, key, b, loc, off):
        """(worn, bare, copies): the two sides of an item."""
        iid = int(key)
        gear = self.char(b)[1]
        rec = self.sim.items[iid]
        gear, slot = place(gear, loc, iid, off)
        worn, bare = list(gear), list(gear)
        # the slot keeps its enchantment on both sides
        ench = {'enchant': gear[slot]['enchant']} if gear[slot].get('enchant') else {}
        fake = twin(rec)
        worn[slot], bare[slot] = dict(ench, id=iid), dict(ench, id=fake['id'])
        return worn, bare, [fake]

    def set(self, _key, b, pieces, _off):
        """The two sides of a set bonus: every piece of it against all but the last, which is a copy outside the set. What else
        of the set the character wears becomes a copy too, or another threshold would be measured."""
        worn = [dict(g) for g in self.char(b)[1]]
        sid, fakes = self.sim.items[pieces[0]].get('setId'), []
        for slot, g in enumerate(worn):
            rec = self.sim.items.get(g.get('id'))
            if rec and sid and rec.get('setId') == sid:
                fakes.append(twin(rec, keep_set=False))
                worn[slot] = dict(g, id=fakes[-1]['id'])
        for iid in pieces:
            slot = SLOT[self.rows[iid][0]]
            worn[slot] = {'id': iid}
            if self.rows[iid][0] == '2HWEAPON':
                worn[OFF] = {}
        bare = list(worn)
        fake = twin(self.sim.items[pieces[-1]], keep_set=False)
        bare[SLOT[self.rows[pieces[-1]][0]]] = {'id': fake['id']}
        return worn, bare, list({f['id']: f for f in fakes + [fake]}.values())

    def enchant(self, key, b, slot, _off):
        worn = [dict(g) for g in self.char(b)[1]]
        bare = list(worn)
        worn[slot], bare[slot] = {'id': worn[slot]['id'], 'enchant': int(key)}, {'id': worn[slot]['id']}
        return worn, bare, []

    def measured(self, job):
        kind, key, b, what, off = job
        c, _gear, point, _h = self.char(b)
        worn, bare, fakes = {'items': self.item, 'sets': self.set, 'enchants': self.enchant}[kind](key, b, what, off)

        def diff(seed, fights):
            # a set bonus has copies on both sides (what else of the set the character wears)
            ids = {g.get('id') for g in worn}
            return (self.sim.run(self.sim.request(c, worn, seed, fights, fakes=[f for f in fakes if f['id'] in ids]))
                    - self.sim.run(self.sim.request(c, bare, seed, fights, fakes=fakes), keep=True))
        return measure(diff, point), self.hash_of(job)

    def go(self):
        import build_bis
        rows, effects, _gd = planner()
        self.rows, self.effects = rows, effects
        jobs = []
        if self.args.only in (None, 'sets'):
            sets = [(int(sid), [(int(p[1]), p[2]) for p in s.b.values()], [int(i) for i in s['items'].values()])
                    for sid, s in lua_table(build_bis.OUT_BIS, 'BIS')['SET'].items()]
            jobs += [('sets', *j) for j in set_jobs(self.sim, rows, sorted(sets), effects, build_bis.usable)]
        if self.args.only in (None, 'enchants'):
            d = lua_table(ENCHANT_DATA, 'ENCHANT')
            jobs += [('enchants', *j) for j in enchant_jobs(self.sim, rows, {int(k): v for k, v in d['E'].items()},
                                                            list(d['S'].values()))]
        if self.args.only in (None, 'items'):
            jobs += [('items', *j) for j in item_jobs(self.sim, rows, effects, build_bis.usable)]
        everything, kinds = jobs, [self.args.only] if self.args.only else list(KINDS)
        for j in jobs:
            self.siblings.setdefault((j[0], j[1], j[4], BUILDS[j[2]][:2]), []).append(j)
        names = [b[2] for b in BUILDS]
        # the characters first, side by side: every job needs its own
        with concurrent.futures.ThreadPoolExecutor(self.args.workers) as pool:
            list(pool.map(self.char, sorted({j[2] for j in jobs})))
        self.tidy(everything, kinds)
        if self.args.build:
            jobs = [j for j in jobs if names[j[2]] in self.args.build]
        todo = [j for j in jobs if not self.known(j) and not self.settled(j)]
        log(f'{len(jobs)} measurements, {len(jobs) - len(todo)} known, {len(todo)} to do')
        if self.args.limit:
            todo = todo[:self.args.limit]
        t0, done = time.time(), 0
        stop = t0 + self.args.minutes * 60 if self.args.minutes else math.inf

        def work(job):
            # another way to play the spec has no value for it already: the smallest counts, so nothing is left to find out
            if time.time() > stop or self.settled(job):
                return None
            try:
                res, h = self.measured(job)
            except SimError as e:
                # the simulation's code of a class set stops on another class ("interface conversion: *mage.Mage is not ..."):
                # the bonus does nothing there, today and next time
                other = 'interface conversion' in str(e)
                res, h = {'none': 'unknown' if other else f'error: {str(e)[:80]}'}, self.hash_of(job)
            except Exception as e:      # one bad measurement must not end a run of hours; it is tried again next time
                res, h = {'none': f'error: {type(e).__name__} {str(e)[:80]}'}, self.hash_of(job)
            res = dict(res, h=h)
            if job[0] == 'items':
                res['t'] = text_hash(effects[int(job[1])])
            return res

        with concurrent.futures.ThreadPoolExecutor(self.args.workers) as pool:
            futures = {pool.submit(work, j): j for j in todo}
            try:
                for f in concurrent.futures.as_completed(futures):
                    res = f.result()
                    if res is None:
                        continue
                    kind, key, b, _loc, off = futures[f]
                    with self.lock:
                        self.data[kind].setdefault(key, {})[self.name_of(b, off)] = res
                        done += 1
                        if done % 25 == 0:
                            save_values(self.data, self.args.out)
                            log(f'{done}/{len(todo)} after {(time.time() - t0) / 60:.1f} min')
            finally:
                pool.shutdown(wait=True, cancel_futures=True)
                with self.lock:
                    self.tidy(everything, kinds)
                    save_values(self.data, self.args.out)
        left = {k: len(v) for k, v in self.data['open'].items() if v}
        log(f'{done} measured in {(time.time() - t0) / 60:.1f} min; open: {left or "nothing"} -> {self.args.out}')
        return 0

    @staticmethod
    def name_of(b, off):
        return BUILDS[b][2] + (' OH' if off else '')

    def hash_of(self, job):
        kind, key, b, what, _off = job
        if kind == 'items':
            return record_hash(self.char(b)[3], self.sim.items[int(key)])
        if kind == 'sets':
            return record_hash(self.char(b)[3], [self.sim.items[i] for i in what])
        return record_hash(self.char(b)[3], key, what)

    def result(self, job):
        """The job's row when it still holds: the same character, item record and effect text, and no error; else None."""
        kind, key, b, _what, off = job
        r = self.data[kind].get(key, {}).get(self.name_of(b, off))
        if not r or r.get('h') != self.hash_of(job) or r.get('none', '').startswith('error'):
            return None
        return r if kind != 'items' or r.get('t') == text_hash(self.effects[int(key)]) else None

    def known(self, job):
        return self.result(job) is not None

    def settled(self, job):
        """Whether another character of the same spec already has no value for the same thing."""
        kind, key, b, _what, off = job
        return any('none' in (self.result(other) or {}) for other in self.siblings.get((kind, key, off, BUILDS[b][:2]), ())
                   if other[2] != b)

    def tidy(self, jobs, kinds):
        """Drops what is measured no more (an effect that became plain stats, an item that left the planner) and notes what is
        still open: build_bis.effect_worth gives nothing for an open one, half a spec would look too good."""
        for kind in kinds:
            keep = {}
            for j in jobs:
                if j[0] == kind:
                    keep.setdefault(j[1], set()).add(self.name_of(j[2], j[4]))
            rows = self.data[kind]
            for key in list(rows):
                rows[key] = {n: r for n, r in rows[key].items() if n in keep.get(key, ())}
                if not rows[key]:
                    del rows[key]
            self.data['open'][kind] = sorted({j[1] for j in jobs if j[0] == kind and not self.known(j) and not self.settled(j)})


if __name__ == '__main__':
    sys.exit(main())
