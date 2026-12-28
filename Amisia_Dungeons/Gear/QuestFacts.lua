-- What the Dungeons & Raids quests and the module Quests both need (F-253, D-187): the own character as the quest data
-- reads it (ns.QuestOpts), the names of the races of a race mask and of a skill line. The dungeon quests (Dungeons.lua,
-- map givers, group state) keep the faction, class and race limits without that module. Without it this file also fires
-- QUESTS_CHANGED on quest events (with it Gear/Quests.lua does, once).
local ADDON, ns = ...
ns.Load(function()
local L, N_ = ns.L, ns.N_
local Gear = ns.Gear

local QF = {}
ns.QuestFacts = QF

-- German keys, shown through L
QF.RACE_NAMES = { N_("Mensch"), N_("Orc"), N_("Zwerg"), N_("Nachtelf"), N_("Untoter"), N_("Tauren"), N_("Gnom"), N_("Troll"),
                  -- 9 and 10: the Skyborne of the Alliance and of the Horde (F-391)
                  N_("Himmelsgeborener"), N_("Himmelsgeborener") }
local RACE_IDS = { Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5, Undead = 5, Tauren = 6, Gnome = 7, Troll = 8 }
-- the client's race ids of the Skyborne -> Amisia's: a mask with bit 95 would lose its low bits
local SKYBORNE = { [95] = 9, [96] = 10 }
QF.CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
-- skill lines the data names (requireSkill) and their German names (the German client's skill line
-- names match them; shown through L, the English client's names match the English text)
QF.SKILL_NAMES = {
    [171] = N_("Alchimie"), [164] = N_("Schmiedekunst"), [185] = N_("Kochkunst"), [333] = N_("Verzauberkunst"),
    [202] = N_("Ingenieurskunst"), [129] = N_("Erste Hilfe"), [356] = N_("Angeln"), [182] = N_("Kräuterkunde"),
    [165] = N_("Lederverarbeitung"), [186] = N_("Bergbau"), [393] = N_("Kürschnerei"), [197] = N_("Schneiderei"),
    [755] = N_("Juwelierskunst"), [633] = N_("Schlossknacken"), [40] = N_("Gifte"),
}
-- the client's names: German and English as they stand (Amisia's language may differ from the
-- client's, F-199, so L[name] alone would miss them)
local SKILL_EN = {
    [171] = "Alchemy", [164] = "Blacksmithing", [185] = "Cooking", [333] = "Enchanting", [202] = "Engineering",
    [129] = "First Aid", [356] = "Fishing", [182] = "Herbalism", [165] = "Leatherworking", [186] = "Mining",
    [393] = "Skinning", [197] = "Tailoring", [755] = "Jewelcrafting", [633] = "Lockpicking", [40] = "Poisons",
}
local SKILL_BY_NAME = {}
for id, name in pairs(QF.SKILL_NAMES) do
    SKILL_BY_NAME[name:lower()] = id
    SKILL_BY_NAME[L[name]:lower()] = id
    if SKILL_EN[id] then SKILL_BY_NAME[SKILL_EN[id]:lower()] = id end
end

local function plain(v) return ns.Plain and ns.Plain(v) or v end
local function hasBit(mask, i) return math.floor(mask / 2 ^ (i - 1)) % 2 == 1 end

-- The races of a race mask ("Zwerg/Gnom") and the name of a skill line ("Schneiderei"), or nil.
function QF.RaceText(mask)
    local out = {}
    for i, name in ipairs(QF.RACE_NAMES) do
        if hasBit(mask, i) and out[#out] ~= L[name] then out[#out + 1] = L[name] end
    end
    return table.concat(out, "/")
end
function QF.SkillName(id) return QF.SKILL_NAMES[id] and L[QF.SKILL_NAMES[id]] or nil end

-- The own skill lines { [skill line] = rank }, or nil when the client tells none.
function QF.Skills()
    local lines = ns.SkillLines()
    if not lines then return nil end
    local out = {}
    for _, s in ipairs(lines) do
        local id = tonumber(s.skillID)
        if not id or id == 0 then id = type(s.name) == "string" and SKILL_BY_NAME[s.name:lower()] or nil end
        if id then out[id] = math.max(out[id] or 0, tonumber(s.rank) or 0) end
    end
    return out
end

-- The own character: { level, faction ("A"/"H"), class, race (1-10 or nil), skills ({ [skill line] = rank } or nil) }; made once
-- per state (QF.Bump: quest event, level, skill) and again when the client tells another level (PLAYER_LEVEL_UP may come
-- while UnitLevel still says the old).
local optsCache, gen, optsGen = nil, 0, nil
function ns.QuestOpts()
    local told = tonumber(plain(UnitLevel and UnitLevel("player")))
    if optsCache and optsGen == gen and (not told or optsCache.level == math.max(1, told)) then return optsCache end
    local o = {}
    o.level = math.max(1, told or 1)
    o.faction = ns.OwnFaction()
    if UnitClass then o.class = plain(select(2, UnitClass("player"))) end
    if UnitRace then
        local _, file, id = UnitRace("player")
        id = tonumber(plain(id))
        o.race = (id and id >= 1 and id <= 8) and id or SKYBORNE[id or 0] or RACE_IDS[plain(file) or ""]
    end
    o.skills = QF.Skills()
    optsCache, optsGen = o, gen
    return o
end

-- A new state: the options are made again; without the module Quests QUESTS_CHANGED for the quest givers'
-- pins (Gear/QuestGiverPins.lua), with it Gear/Quests.lua fires it (once per event).
function QF.Bump()
    gen = gen + 1
    if not ns.HasModule("quests") then ns.Fire("QUESTS_CHANGED") end
end
-- the ranks of the skill lines stay current in the kept options (a skill-up that adds no line)
function QF.SetSkills(sk)
    if optsCache and optsGen == gen then optsCache.skills = sk end
end

for _, ev in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do
    ns.OnEvent(ev, function() QF.Bump() end)
end
-- every skill-up (weapon skills too) fires this: a new state only when a skill line came or went
local lastSet
ns.OnEvent("SKILL_LINES_CHANGED", function()
    local sk = QF.Skills()
    local ids = {}
    for id in pairs(sk or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    local set = sk and table.concat(ids, ",") or false
    if set == lastSet then
        QF.SetSkills(sk)
        return
    end
    lastSet = set
    QF.Bump()
end)

-- the class names of a class mask ("Krieger/Paladin"), for the quest path's limits
function QF.ClassText(mask)
    local out = {}
    for _, c in ipairs(QF.CLASS_ORDER) do
        if Gear.HasClassBit(mask, c) then out[#out + 1] = Gear.CLASS_NAMES[c] or c end
    end
    return table.concat(out, "/")
end
end)
