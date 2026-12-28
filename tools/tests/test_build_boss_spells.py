"""tools/boss_db.py and tools/build_boss_spells.py (F-352, D-256): the bosses' spells from CMaNGOS classic-db (EventAI
casts in combat, spell lists, template spells), the ScriptDevAI scripts (the SPELL_* a boss's AI struct uses, by the
script name the file registers), MyBossSuite (only its Warcraft Logs files), the choice of the five most important
against the client's spell tables, the hand-kept file first, and the shipped file."""
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
ROOT = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)
import boss_db  # noqa: E402
import build_boss_spells as bb  # noqa: E402
import lua_data  # noqa: E402
import modules  # noqa: E402

SQL = """-- dump
CREATE TABLE `creature_template` (
  `Entry` mediumint NOT NULL,
  `Name` char(100) NOT NULL,
  `SpellList` int NOT NULL,
  `ScriptName` char(64) NOT NULL
) ENGINE=MyISAM;
INSERT INTO `creature_template` VALUES (4831,'Lady Sarevess',0,''),(100,'Scripted Boss',0,'boss_scripted'),(200,'List Boss',2001,'');
CREATE TABLE `creature_template_spells` (
  `entry` mediumint NOT NULL,
  `spell1` mediumint NOT NULL,
  `spell2` mediumint NOT NULL
) ENGINE=MyISAM;
INSERT INTO `creature_template_spells` VALUES (4831,777,0);
CREATE TABLE `creature_spell_list` (
  `Id` int NOT NULL,
  `SpellId` int NOT NULL
) ENGINE=MyISAM;
INSERT INTO `creature_spell_list` VALUES (2001,555),(2001,556);
CREATE TABLE `creature_ai_scripts` (
  `id` int NOT NULL,
  `creature_id` int NOT NULL,
  `event_type` int NOT NULL,
  `action1_type` int NOT NULL,
  `action1_param1` int NOT NULL,
  `action2_type` int NOT NULL,
  `action2_param1` int NOT NULL,
  `action3_type` int NOT NULL,
  `action3_param1` int NOT NULL,
  `comment` varchar(255) NOT NULL
) ENGINE=MyISAM;
INSERT INTO `creature_ai_scripts` VALUES (1,4831,0,11,246,0,0,0,0,'Lady Sarevess - Cast Slow'),(2,4831,9,11,865,0,0,0,0,'Cast Frost Nova (it\\'s close)'),(3,4831,2,11,8435,0,0,0,0,'at 30%'),(4,4831,1,11,999,0,0,0,0,'out of combat buff'),(5,4831,6,11,998,0,0,0,0,'on death');
"""

CPP = """
enum
{
    SPELL_BOLT      = 1111,
    SPELL_HELPER    = 2222,
    SPELL_OTHER     = 3333,
};

struct boss_scriptedAI : public ScriptedAI
{
    void UpdateAI(const uint32 uiDiff) override
    {
        DoCastSpellIfCan(m_creature, SPELL_BOLT);
    }
};

struct boss_modernAI : public ScriptedAI
{
    void UpdateAI(const uint32 uiDiff) override { DoCastSpellIfCan(m_creature, SPELL_HELPER); }
};

struct npc_otherAI : public ScriptedAI
{
    void UpdateAI(const uint32 uiDiff) override { DoCastSpellIfCan(m_creature, SPELL_OTHER); }
};

UnitAI* GetAI_boss_scripted(Creature* pCreature)
{
    return new boss_scriptedAI(pCreature);
}

UnitAI* GetAI_npc_other(Creature* pCreature)
{
    return new npc_otherAI(pCreature);
}

void AddSC_boss_scripted()
{
    Script* pNewScript = new Script;
    pNewScript->Name = "boss_scripted";
    pNewScript->GetAI = &GetAI_boss_scripted;
    pNewScript->RegisterSelf();

    pNewScript = new Script;
    pNewScript->Name = "boss_modern";
    pNewScript->GetAI = &GetNewAIInstance<boss_modernAI>;
    pNewScript->RegisterSelf();

    pNewScript = new Script;
    pNewScript->Name = "npc_other";
    pNewScript->GetAI = &GetAI_npc_other;
    pNewScript->RegisterSelf();
}
"""

WCL = """-- Elder Tangleclaw (npcId 259904)
-- GENERE PAR tools/wcl-ingest/wcl_ingest.py
local _, ns = ...
ns.BossTimerData[259904] = {
    npcIds = { 259904, 259950 },
    timers = {
        { trigger = "PULL", spellId = 1302131, repeatInterval = 14.5 },
        { trigger = "PULL", spellId = 1298801 },
    },
}
"""

MOD = """-- made from a boss mod
local _, ns = ...
ns.BossTimerData[12118] = { timers = { { spellId = 19702 } } }
"""


def cache(tmp_path):
    base = tmp_path / 'bossdb'
    full = base / 'classic-db' / 'Full_DB'
    full.mkdir(parents=True)
    with gzip.open(full / 'ClassicDB_1_12_1_z9999.sql.gz', 'wt', encoding='utf-8') as fh:
        fh.write(SQL)
    scripts = base / 'mangos-classic' / boss_db.SCRIPTS_ROOT / 'kalimdor' / 'blackfathom_deeps'
    scripts.mkdir(parents=True)
    (scripts / 'boss_scripted.cpp').write_text(CPP, encoding='utf-8')
    mb = base / 'mybosssuite' / 'Modules' / 'BossTimer' / 'Data' / 'vanilla' / 'Barrow_Deeps'
    mb.mkdir(parents=True)
    (mb / 'Elder_Tangleclaw.lua').write_text(WCL, encoding='utf-8')
    (mb / 'Lucifron.lua').write_text(MOD, encoding='utf-8')
    for f in ('classic-db', 'mangos-classic', 'mybosssuite'):
        (base / f / 'COMMIT').write_text('abc123\n', encoding='utf-8')
    return str(base)


def test_cmangos_reads_casts_in_combat_lists_and_template_spells(tmp_path):
    npcs = boss_db.read_cmangos(cache(tmp_path))
    sp = npcs[4831]['spells']
    assert (246, 'ai') in sp and (865, 'ai') in sp and (8435, 'ai-hp') in sp and (777, 'template') in sp
    assert all(s not in (999, 998) for s, _h in sp), 'not out of combat, not on death'
    assert npcs[200]['spells'] == [(555, 'list'), (556, 'list')]
    assert npcs[100]['script'] == 'boss_scripted'


def test_scripts_give_each_registered_ai_the_spells_it_uses(tmp_path):
    s = boss_db.read_scripts(cache(tmp_path))
    assert s['boss_scripted'] == [1111] and s['npc_other'] == [3333], s
    assert s['boss_modern'] == [2222], 'the template GetNewAIInstance<boss_modernAI>' 


def test_mybosssuite_only_its_warcraft_logs_files(tmp_path):
    mb = boss_db.read_mybosssuite(cache(tmp_path))
    assert mb[259904] == [1302131, 1298801] and mb[259950] == [1302131, 1298801]
    assert 12118 not in mb, 'a file made from a boss mod stays out (D-04)'


def test_read_joins_the_sources(tmp_path):
    db = boss_db.read(cache(tmp_path))
    assert (1111, 'script') in db['npcs'][100] and (1302131, 'wcl') in db['npcs'][259904]
    assert len(db['sources']) == 3 and db['commits']['classic-db'] == 'abc123'


def client():
    def sp(name, effects, icon=1, passive=False):
        return {'name': name, 'icon': icon, 'passive': passive, 'effects': effects}
    return {
        246: sp('Slow', [(6, 33, 0, False)], 136091),            # a slow: control, 3
        865: sp('Frost Nova', [(2, 0, 0, True), (6, 26, 0, True)], 135848),   # root + area + damage: 6
        8435: sp('Forked Lightning', [(2, 0, 0, True)], 136015),  # area + damage: 3, at a threshold: +2
        6660: sp('Shoot', [(2, 0, 0, False)]),                    # a filler
        777: sp('Passive Aura', [(6, 4, 0, False)], passive=True),
        555: sp('Visual', [(3, 0, 0, False)]),                    # a dummy: not shown
        556: sp('Curse', [(6, 118, 0, False)]),                   # another aura: 1
        557: sp('Curse', [(6, 118, 0, False)]),                   # the same name again
    }


def test_pick_ranks_and_leaves_out():
    got = bb.pick([(246, 'ai'), (865, 'ai'), (8435, 'ai-hp'), (6660, 'ai'), (777, 'template'), (555, 'list'),
                   (556, 'list'), (557, 'list'), (4242, 'ai')], client())
    assert [s for s, _i in got] == [865, 8435, 246, 556], got
    assert got[0] == (865, 135848), 'with the icon'


def test_hand_spells_come_first_and_cap_is_five():
    spells = [(556, 'hand')] + [(s, 'ai') for s in (246, 865, 8435)]
    got = bb.pick(spells, client())
    assert got[0][0] == 556 and len(got) == 4
    many = {i: {'name': f'S{i}', 'icon': 1, 'passive': False, 'effects': [(2, 0, 0, False)]} for i in range(1, 10)}
    assert len(bb.pick([(i, 'ai') for i in range(1, 10)], many)) == bb.MAX_SPELLS


def test_render_and_load():
    text = bb.render({4831: [(865, 135848), (246, 136091)]}, '2026-12-21', ['src'])
    d = lua_data.load(text, 'BossSpellData.lua').BOSS_SPELLS
    assert d.count == 1 and d.B[4831] == '865:135848 246:136091'


def test_the_shipped_file():
    path = modules.data_file('BossSpellData.lua')
    with open(path, encoding='utf-8') as fh:
        text = fh.read()
    assert text.startswith('-- GENERATED by tools/build_boss_spells.py')
    assert 'CMaNGOS classic-db' in text.split('local _, ns', 1)[0]
    d = lua_data.load(text, 'BossSpellData.lua').BOSS_SPELLS
    if d.count:
        assert all(len(v.split()) <= bb.MAX_SPELLS for v in d.B.values())
    with open(modules.data_toc('BossSpellData.lua'), encoding='utf-8') as fh:
        toc = fh.read()
    assert 'Data\\BossSpellData.lua' in toc and toc.index('Data\\BossSpellData.lua') < toc.index('Gear\\BossSpells.lua')
    with open(os.path.join(ROOT, 'Amisia', 'LICENSES', 'THIRD-PARTY.md'), encoding='utf-8') as fh:
        third = fh.read()
    assert 'BossSpellData.lua' in third and 'MyBossSuite' in third and 'cmangos/classic-db' in third


def test_the_hand_kept_spells_say_where_they_come_from():
    with open(bb.HAND, encoding='utf-8') as fh:
        npcs = json.load(fh)['npcs']
    for npc, v in npcs.items():
        assert v['name'] and re.match(r'user, \d{4}-\d\d-\d\d|client \d+\.\d+\.\d+\.\d+: .', v['src']), npc
        assert not re.search(r'big ?wigs|little ?wigs|\bdbm\b', v['src'], re.I), 'no boss mods (D-256, D-299)'
        assert 0 < len(v['spells']) == len(set(v['spells'])) <= bb.MAX_SPELLS, npc


def test_every_barrow_deeps_boss_has_spells():
    with open(bb.CLIENT, encoding='utf-8') as fh:
        barrow = json.load(fh)['dungeons']['barrow']['npcs']
    with open(modules.data_file('BossSpellData.lua'), encoding='utf-8') as fh:
        d = lua_data.load(fh.read(), 'BossSpellData.lua').BOSS_SPELLS
    assert len(barrow) == 9 and all(d.B[npc] for npc in barrow), 'F-392'
    kept = bb.hand()
    for npc in (259906, 259911, 259912, 259913):
        assert [int(s.split(':')[0]) for s in d.B[npc].split()] == kept[npc]
