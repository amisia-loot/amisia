-- Audit 2026-12-30: an own weapon pick stands in one hand only, and the off hand still offers the best weapon the pick left free.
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
local function dps(v) return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = v } end
item(911, "WEAPON", 2, 7, dps(60))
item(912, "WEAPON", 2, 7, dps(50))
item(913, "WEAPON", 2, 7, dps(40))
item(916, "SHIELD", 4, 6, { ITEM_MOD_STRENGTH_SHORT = 1 })
item(917, "2HWEAPON", 2, 8, dps(200))
Gear._reset()
NS.BisBump()
STUB.worn = {}
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
STUB.tick(1)
local function ids(list)
    local out = {}
    for i, e in ipairs(list) do out[i] = e.id end
    return table.concat(out, ",")
end
local function check(mh, oh, what)
    local r = NS.BisTargets()
    assert(ids(r.MAINHAND) == mh and ids(r.OFFHAND) == oh, what .. ": " .. ids(r.MAINHAND) .. " / " .. ids(r.OFFHAND))
end
NS.BisSetPlan("DW")
check("911,912,913", "912,913", "no pick")
NS.BisSetPick("OFFHAND", 911)
check("912,913", "911,913", "the best one picked for the off hand leaves the main hand")
assert(NS.BisPick("OFFHAND") == 911 and NS.BisTargets().OFFHAND[1].own)
NS.BisSetPick("OFFHAND", nil)
NS.BisSetPick("MAINHAND", 912)
check("912,911,913", "911,913", "the best one is free for the off hand")
NS.BisSetPick("OFFHAND", 913)
check("912,911,913", "913,911", "both picked")
NS.BisSetPick("OFFHAND", 912)
check("912,911,913", "912,911,913", "the same item in both hands on purpose")
NS.BisSetPick("MAINHAND", nil)
NS.BisSetPick("OFFHAND", nil)
-- a two-hander is the best: a one-hand pick makes the plan one-hand
NS.BisSetPlan("auto")
assert(NS.BisTargets().plan == "2H")
NS.BisSetPick("MAINHAND", 912)
check("912,911,913", "911,913,916", "one-hand by the pick")
NS.BisSetPick("MAINHAND", nil)
NS.BisSetPick("OFFHAND", 916)
check("911,912,913", "916,912,913", "a shield picked")
NS.BisSetPick("OFFHAND", nil)
