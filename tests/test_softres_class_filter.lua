-- The class filter and the order of the SR window's items (F-388, SoftResRound.lua: R.ForClass, R.Sorted, R.KindText), on hand-made items: no tank gear for
-- who does not tank, no healing gear for who does not heal, a school's damage only for who casts it; tokens, weapons, armour from head to feet with the
-- own kind before lighter pieces, cloaks, jewellery, the rest.
local R, G = NS.SRRound, NS.Gear
local ITEMS = {
    -- id = { place, class, subclass, stats, name }
    [1] = { "HEAD", 4, 4, { STR = 20, CRIT = 14 }, "Plattenhelm" }, [2] = { "HEAD", 4, 1, { INT = 18, SPP = 29 }, "Zauberhut" },
    [3] = { "CHEST", 4, 1, { INT = 12, HEAL = 60, SPD = 20 }, "Heilerrobe" }, [4] = { "LEGS", 4, 1, { INT = 18, SP_SHADOW = 54 }, "Schattenhose" },
    [5] = { "LEGS", 4, 2, { AGI = 14, STR = 19, DEF = 10 }, "Bärenhose" }, [6] = { "FEET", 4, 2, { AGI = 26, CRIT = 14 }, "Schleicher" },
    [7] = { "2HWEAPON", 2, 8, { STR = 28 }, "Zweihänder" }, [8] = { "NECK", 4, 0, { STR = 17 }, "Kette" }, [9] = { "CLOAK", 4, 1, { AP = 16 }, "Umhang" },
    [10] = { "WAIST", 4, 3, { STR = 26, INT = 12 }, "Kettengurt" }, [11] = { "TRINKET", 4, 0, nil, "Unbekanntes" }, [12] = { "FEET", 4, 4, { DEF = 8, STA = 20 }, "Tankstiefel" },
}
G.Item = function(id) local x = ITEMS[id] return x and { x[1], x[2], x[3], 60, 4, 1, 1, 0, 0, 0 } or nil end
G.ScannedStats = function(id) return ITEMS[id] and ITEMS[id][4] or nil end
G.ComputedStats = function() return nil end
local names = NS.ItemName
NS.ItemName = function(id) return ITEMS[id] and ITEMS[id][5] or id == 99 and "Ein Rezept" or names(id) end
local function of(class)
    local ids = {}
    for _, id in ipairs({ 99, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1 }) do if R.ForClass(id, class) then ids[#ids + 1] = id end end
    return table.concat(R.Sorted(ids, class), " ")
end
local want = {
    WARRIOR = "7 1 12 9 8 11 99 10 5 6",       -- the lighter belt, trousers and boots last
    MAGE = "2 11 99", WARLOCK = "2 4 11 99", PRIEST = "2 3 4 11 99",
    ROGUE = "6 9 8 11 99",                     -- no tank trousers
    PALADIN = "7 1 12 9 8 11 99 2 3 10 5",     -- no bare agility, no shadow damage
    DRUID = "5 6 9 8 11 99 2 3",
}
for class, list in pairs(want) do assert(of(class) == list, class .. ": " .. of(class)) end
assert(R.IsLighter(10, "WARRIOR") and not R.IsLighter(1, "WARRIOR") and not R.IsLighter(9, "WARRIOR") and not R.IsLighter(10, nil))
-- without a class: by place alone, the heavier first
assert(table.concat(R.Sorted({ 99, 8, 9, 2, 1, 7 }), " ") == "7 1 2 9 8 99", "no filter")
-- the kind in the client's words
_G.INVTYPE_HEAD, _G.INVTYPE_NECK = "Kopf", "Hals"
C_Item.GetItemSubClassInfo = function(c, s) return c == 4 and ({ "Stoff", "Leder", "Schwere Rüstung", "Platte" })[s] or nil end
assert(R.KindText(1) == "Kopf, Platte" and R.KindText(8) == "Hals" and R.KindText(99) == "", R.KindText(1))
print("sr class filter ok")
