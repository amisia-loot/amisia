-- Audit 2026-12-30: a one-hander counts for the hand it brings more in, where two weapons can be wielded and no two-hander, shield
-- or held item is in the way; tooltip, bag arrow, toast and targets say the same. A row or list of one hand asks for that hand.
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
item(912, "WEAPON", 2, 7, dps(20))
item(913, "WEAPON", 2, 7, dps(50))
item(914, "WEAPONMAINHAND", 2, 7, dps(50))
item(915, "WEAPONOFFHAND", 2, 7, dps(50))
item(916, "SHIELD", 4, 6, { ITEM_MOD_STRENGTH_SHORT = 5 })
item(917, "2HWEAPON", 2, 8, dps(70))
item(918, "WEAPON", 2, 7, dps(90))
item(919, "WEAPON", 2, 7, dps(10))
Gear._reset()
NS.BisBump()
local function up(id, slot) return NS.UpgradeOf(LINKS[id], nil, slot) end

-- two weapons worn
wear({ [16] = 911, [17] = 912 })
local u = up(913)
assert(u.up and u.slotKey == "OFFHAND" and near(u.gain, 150) and near(u.mine, 100) and u.against[1] == LINKS[912], "better in the off hand: " .. tostring(u.gain))
u = up(918)
assert(u.up and u.slotKey == "OFFHAND" and near(u.gain, 350), "the hand with the larger gain: " .. u.slotKey)
assert(not up(919).up, "worse than both")
assert(near(up(913, "MAINHAND").gain, -100) and up(913, "MAINHAND").slotKey == "MAINHAND", "asked for the main hand")
u = up(914)
assert(u.slotKey == "MAINHAND" and near(u.gain, -100) and not u.up, "a main hand weapon stays there")
assert(up(915).slotKey == "OFFHAND" and near(up(915).gain, 150), "an off hand weapon stays there")
-- the targets, the gain of a row and the explanation agree
local t = NS.BisTargets().OFFHAND
local row
for _, e in ipairs(t) do if e.id == 913 then row = e end end
assert(row and row.upgrade and near(row.gain, up(913).gain), "the targets' row")
assert(near((NS.BisGain(913, nil, "OFFHAND")), 150) and near((NS.BisGain(913, nil, "MAINHAND")), -100), "a list of one hand")
assert(NS.BisExplain(913)[1]:find("Schildhand", 1, true) and NS.BisExplain(913, nil, "MAINHAND")[1]:find("Waffenhand", 1, true), NS.BisExplain(913)[1])
local lines = NS.BisTooltipLines(LINKS[913])
assert(lines[1] and lines[1][1]:find("Upgrade für dich", 1, true) and lines[1][1]:find("Schildhand", 1, true), "the tooltip")
-- the bag arrow
VuloGear.Judge(LINKS[913])
VuloGear.Judge(LINKS[919])
STUB.tick(0.5)
assert(VuloGear.Judge(LINKS[913]) == true and VuloGear.Judge(LINKS[919]) == false, "the bag arrow")
-- the toast
STUB.loot = { { link = LINKS[913] } }
STUB.fire("LOOT_OPENED")
assert(NS.BisToastState().shown == 913, "the toast")
STUB.loot = {}
STUB.tick(20)

-- the planner: a row found by name says the better hand, but becomes the pick of the hand that is chosen
NS.ShowPlanner("search", "item 913", "MAINHAND")
local f = NS.PageFrame("planner")
local e = f.list.items[1]
assert(e.id == 913 and e.slotKey == "OFFHAND" and near(e.gain, 150) and e.pickSlot == "MAINHAND", "chosen main hand: " .. tostring(e.pickSlot))
NS.ShowPlanner("search", "item 913", "HEAD")
assert(f.list.items[1].pickSlot == "OFFHAND", "else the hand of its gain")
NS.WishAdd(913)
NS.ShowPlanner("wish")
e = f.list.items[2]
assert(e.id == 913 and e.slotKey == "OFFHAND" and e.slotName == "Schildhand" and near(e.gain, 150), "a wish names that hand too")
NS.WishRemove(913)

-- a worn weapon stands in its own hand
u = up(912)
assert(u.slotKey == "OFFHAND" and near(u.mine, 100) and near(u.gain, 0) and not u.up, "worn in the off hand")
u = up(911)
assert(u.slotKey == "MAINHAND" and near(u.gain, 0) and not u.up, "worn in the main hand")

-- a pick keeps its hand, and nothing beats a worn pick
assert(NS.BisSetPick("MAINHAND", 913))
u = up(913)
assert(u.slotKey == "MAINHAND", "the hand it is the pick of")
assert(NS.BisSetPick("MAINHAND", nil) and NS.BisSetPick("OFFHAND", 912))
assert(select(1, NS.BisGain(913)) <= 0, "the worn pick of the off hand stands")
assert(NS.BisSetPick("OFFHAND", nil))

-- an empty off hand
wear({ [16] = 911 })
u = up(913)
assert(u.up and u.slotKey == "OFFHAND" and near(u.gain, 250) and #u.against == 0, "an empty off hand")
NS.BisSetPlan("SHIELD")
assert(up(913).slotKey == "MAINHAND" and not up(913).up, "a planned shield")
NS.BisSetPlan("2H")
assert(up(913).slotKey == "MAINHAND", "a planned two-hander")
NS.BisSetPlan("auto")
weights(nil, true)
NS.BisBump()
assert(up(913).slotKey == "MAINHAND", "a spec that blocks waits for its shield")
weights()
NS.BisBump()
-- a shield, a two-hander, no weapon
wear({ [16] = 911, [17] = 916 })
u = up(913)
assert(u.slotKey == "MAINHAND" and near(u.gain, -100) and not u.up, "with a shield as before")
wear({ [16] = 917 })
local none, _, code = up(913)
assert(none == nil and code == "switch", "a two-hander: a weapon switch")
wear({})
assert(up(913).slotKey == "MAINHAND" and near(up(913).gain, 500), "the empty main hand first")
-- too low to wield two weapons, and a class that never does
STUB.level = 19
for _, id in ipairs({ 911, 912, 913 }) do NS.GEAR.I[id][4] = 1 end
wear({ [16] = 911, [17] = 912 })
assert(up(913).slotKey == "MAINHAND" and near(up(913).gain, -100), "not before level 20")
STUB.level, STUB.class = 60, "PALADIN"
weights(nil, nil, "PALADIN")
STUB.fire("PLAYER_TALENT_UPDATE")
wear({ [16] = 911 })
assert(up(913).slotKey == "MAINHAND" and near(up(913).gain, -100), "no paladin wields two")

-- with the model: the percent is the off hand's too
STUB.class = "WARRIOR"
NS.GEAR_WEIGHTS = W0
STUB.fire("PLAYER_TALENT_UPDATE")
NS.BisSetSpec("fury")
wear({ [16] = 911, [17] = 912 })
u = up(913)
assert(u.slotKey == "OFFHAND" and u.total and u.total > 0 and u.up, "the model's percent: " .. tostring(u.total))
assert(up(913, "MAINHAND").total < 0, "worse in the main hand")
