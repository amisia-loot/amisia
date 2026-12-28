"""tools/build_auras.py (F-393, D-300): the ranks of the class spells that leave an aura, for friends or for enemies, and the shipped file."""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_auras as ba  # noqa: E402
import lua_data  # noqa: E402

LINES = [{'ID': '1', 'CategoryID': '7', 'DisplayName_lang': 'Holy'}, {'ID': '2', 'CategoryID': '11', 'DisplayName_lang': 'Cooking'},
         {'ID': '3', 'CategoryID': '7', 'DisplayName_lang': 'Mounts'}]
ABILITIES = [{'SkillLine': '1', 'Spell': s} for s in ('10', '11', '20', '30', '40', '50', '60')] + [
    {'SkillLine': '2', 'Spell': '70'}, {'SkillLine': '3', 'Spell': '80'}]
NAMES = {10: 'Renew', 11: 'Renew', 12: 'Renew', 20: 'Pain', 30: 'Winter', 31: 'Winter', 40: 'Passive', 50: 'Mark', 60: 'Bolt', 70: 'Meal', 80: 'Horse'}


def effect(spell, aura, target, second=0):
    return {'SpellID': str(spell), 'EffectAura': str(aura), 'ImplicitTarget_0': str(target), 'ImplicitTarget_1': str(second)}


def test_families_marks_and_what_is_left_out():
    tables = {
        'SkillLine': LINES, 'SkillLineAbility': ABILITIES,
        'SpellName': [{'ID': str(i), 'Name_lang': n} for i, n in NAMES.items()],
        'SpellMisc': [{'SpellID': '40', 'Attributes_0': '64'}, {'SpellID': '10', 'Attributes_0': '65536'}],
        'SpellEffect': [effect(10, 8, 21), effect(11, 8, 21), effect(12, 8, 6), effect(20, 3, 6), effect(30, 0, 1), effect(31, 14, 6),
                        effect(40, 4, 1), effect(50, 99, 25), effect(60, 0, 6), effect(70, 84, 1), effect(80, 78, 1)],
    }
    # an NPC's copy of a name joins its family but does not decide the side; a talent's debuff counts under its name;
    # no passive spell, none without an aura, no profession, no mount
    assert ba.build(lambda t: tables[t]) == [('+', [10, 11, 12]), ('-', [20]), ('-', [31]), ('*', [50])]


def test_the_shipped_file():
    with open(ba.OUT, encoding='utf-8') as fh:
        text = lua_data.eager(fh.read())
    fam = [(m, [int(x) for x in ids.split()]) for m, ids in re.findall(r'"([+*-])([\d ]+)"', text)]
    by = {i: (m, ids) for m, ids in fam for i in ids}
    assert len(fam) > 300 and len(by) == sum(len(i) for _m, i in fam), 'each number once'
    for spell, mark, rank in ((139, '+', 25315), (589, '-', 10894), (7386, '-', 11597), (118, '-', 12826), (5171, '+', 6774), (19740, '+', 25291)):
        assert by[spell][0] == mark and rank in by[spell][1], spell
