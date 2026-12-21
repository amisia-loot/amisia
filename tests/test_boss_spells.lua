-- The abilities of a boss (Gear/BossSpells.lua, F-352, D-256): the data's spells of an NPC in their order with the
-- client's name, icon and description; a spell the client has not loaded yet is asked for once, its answer fires
-- BOSS_SPELLS_LOADED; without data an empty list.
NS.BOSS_SPELLS = { built = "test", count = 1, B = { [4831] = "865:135848 8435:136015 246:136091" } }
local known = { [865] = { "Frostnova", "Friert Gegner ein." }, [8435] = { "Gabelblitzschlag", "Fügt Naturschaden zu." } }
local asked = {}
_G.C_Spell = _G.C_Spell or {}
C_Spell.GetSpellName = function(id) return known[id] and known[id][1] or nil end
C_Spell.GetSpellDescription = function(id) return known[id] and known[id][2] or "" end
C_Spell.GetSpellTexture = function(id) return known[id] and (100000 + id) or nil end
C_Spell.IsSpellDataCached = function(id) return known[id] ~= nil end
C_Spell.RequestLoadSpellData = function(id) asked[#asked + 1] = id end

local BS = assert(NS.BossSpells, "ns.BossSpells")
assert(BS.Has(4831) and not BS.Has(1) and not BS.Has(nil), "Has")
local list = BS.Of(4831)
assert(#list == 3, "three abilities")
assert(list[1].id == 865 and list[1].name == "Frostnova" and list[1].text == "Friert Gegner ein." and list[1].icon == 100865
    and not list[1].loading, "the client's name, text and icon")
assert(list[2].name == "Gabelblitzschlag", "the data's order")
-- not loaded yet: its number, the data's icon, asked once
assert(list[3].name == "#246" and list[3].icon == 136091 and list[3].loading, "loading: " .. tostring(list[3].name))
assert(#asked == 1 and asked[1] == 246, "asked once")
BS.Of(4831)
assert(#asked == 1, "not asked twice while it loads")
local fired
NS.Listen("BOSS_SPELLS_LOADED", function(id) fired = id end)
known[246] = { "Verlangsamen", "Verlangsamt das Ziel." }
STUB.fire("SPELL_DATA_LOAD_RESULT", 246, true)
assert(fired == 246, "the answer fires BOSS_SPELLS_LOADED")
list = BS.Of(4831)
assert(list[3].name == "Verlangsamen" and not list[3].loading, list[3].name)
-- without data
assert(#BS.Of(9999) == 0)
NS.BOSS_SPELLS = nil
print("boss spells: order, client texts, loading, no data")
