-- Audit 2026-12-30: the hit that still counts on a new ring, trinket or two-hander is the room left by what it replaces (the weaker one
-- of a pair, both hands); a worn item keeps the room of its own row.
local Gear = NS.Gear
STUB.class, STUB.level, STUB.faction = "WARRIOR", 60, "Alliance"
local W0 = NS.GEAR_WEIGHTS
NS.GEAR = { built = "audit", cap = 60, Z = {}, S = { { "V", "H", 1429, "" } }, I = {}, ST = {} }
local function weights(model, block, class)
    class = class or "WARRIOR"
    NS.GEAR_WEIGHTS = { brackets = { 60 }, order = { class }, ratings = W0.ratings, specs = { [class] = {
        { key = "fury", name = "Furor", role = "dps", unit = "AP", why = "T", p = { block = block },
          all = { AP = 1, STR = 2, HIT = 15, DPS = 10, OHDPS = 0.5 } } } } }
end
weights()
NS.BIS = {}
local LINKS = {}
local function item(id, loc, classID, sub, stats)
    LINKS[id] = STUB.item(id, "Item " .. id, 3)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.stats, it.minLevel = "INVTYPE_" .. loc, classID, sub, stats, 60
    NS.GEAR.I[id] = { loc, classID, sub, 60, 3, 1, 60, 0, classID == 2 and 2.6 or 0, 0, 1 }
end
local function wear(t)
    STUB.worn = {}
    for inv, id in pairs(t) do STUB.worn[inv] = LINKS[id] end
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
    STUB.tick(1)
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end
local HIT = 20   -- 2 percent
item(901, "FINGER", 4, 0, { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_HIT_RATING_SHORT = HIT })
item(902, "FINGER", 4, 0, { ITEM_MOD_STRENGTH_SHORT = 10 })
item(903, "FINGER", 4, 0, { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_HIT_RATING_SHORT = HIT })
item(911, "WEAPON", 2, 7, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 })
item(912, "WEAPON", 2, 7, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30, ITEM_MOD_HIT_RATING_SHORT = HIT })
item(913, "2HWEAPON", 2, 8, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 45, ITEM_MOD_HIT_RATING_SHORT = HIT })
GetCombatRatingBonus = function(cr) return cr == 6 and 6 or 0 end   -- at the cap
GetHitModifier = function() return 0 end
Gear._reset()
NS.BisBump()
local function both(what)
    local o = NS.BisOpts()
    local gain, _, mine, score = NS.BisGain(903)
    assert(near(mine, 20) and near(score, 10) and near(gain, -10), what .. ": the hit of the strong ring stays, that of the new one is wasted: " .. tostring(gain))
    for _, e in ipairs(NS.BisTargets().FINGER1) do
        if e.id == 903 then assert(near(e.score, 10), what .. ": the targets the same") end
    end
    local s = NS.BisWornScores(o).slot
    assert(near(math.max(s.FINGER1, s.FINGER2), 70), what .. ": the worn ring counts its own hit")
end
wear({ [11] = 901, [12] = 902 })
both("strong ring first")
wear({ [11] = 902, [12] = 901 })
both("the same rings swapped")
wear({ [16] = 911, [17] = 912 })
local gain, _, mine, score = NS.BisGain(913)
assert(near(score, 480), "the two-hander's hit takes the off hand's place: " .. tostring(score))
assert(near(mine, 300 + 150 + 30) and near(gain, 0), "against both hands: " .. tostring(mine))
-- the weights decide which ring is the weaker: another weighting asks again
wear({ [11] = 901, [12] = 902 })
assert(near(NS.BisOpts().cap.FINGER.HIT, 0))
NS.GEAR_WEIGHTS.specs.WARRIOR[1].all = { AP = 1, STR = -1 }
NS.BisBump()
assert(near(NS.BisOpts().cap.FINGER.HIT, 2), "the other ring is the weaker now")
GetCombatRatingBonus, GetHitModifier = nil, nil
