-- Audit 2026-12-30: the gear table (/amisia gear) holds a suggestion against what it replaces (the weaker ring, both hands) and computes
-- its ranges again only when a score changes, not for each equipped or looted item.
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
item(901, "FINGER", 4, 0, { ITEM_MOD_STRENGTH_SHORT = 20 })
item(902, "FINGER", 4, 0, { ITEM_MOD_STRENGTH_SHORT = 15 })
item(903, "FINGER", 4, 0, { ITEM_MOD_STRENGTH_SHORT = 1 })
item(911, "WEAPON", 2, 7, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 60 })
item(912, "WEAPONOFFHAND", 2, 7, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 60 })
item(913, "2HWEAPON", 2, 8, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 80 })
-- the worn weapons are nothing the table can offer
NS.GEAR.I[911], NS.GEAR.I[912], NS.GEAR.I[903] = nil, nil, nil
Gear._reset()
NS.BisBump()
local settings = AmisiaDB.settings
settings.gear = { class = "WARRIOR", view = "overview", col = #Gear.COLUMNS }
wear({ [11] = 902, [12] = 901, [16] = 911, [17] = 912 })
NS.ToggleGearFrame()
local col = #Gear.COLUMNS
local function cell(key)
    for r, sl in ipairs(Gear.SLOTS) do if sl.key == key then return NS._gearFrame.cells()[r][col] end end
end
local function listed(key)
    for _, b in ipairs(AmisiaGearFrame.listRows) do if b.slotKey == key then return b.score:GetText() end end
end
local function view(v)
    settings.gear.view = v
    NS.GearRefresh(true)
end
assert(cell("FINGER1").id == 901 and not cell("FINGER1").up:IsShown() and not cell("FINGER2").up:IsShown(), "both best rings worn, swapped: no dot")
assert(cell("MAINHAND").id == 913 and not cell("MAINHAND").up:IsShown(), "both worn weapons together are better: no dot")
view("list")
assert(not listed("FINGER1"):find("+", 1, true) and not listed("MAINHAND"):find("+", 1, true), listed("FINGER1") .. " " .. listed("MAINHAND"))
view("overview")
-- the weaker ring gives way, wherever it is
wear({ [11] = 903, [12] = 901, [16] = 911 })
NS.GearRefresh(true)
assert(not cell("FINGER1").up:IsShown() and cell("FINGER2").up:IsShown(), "the second ring beats the weak one in the first finger")
assert(cell("MAINHAND").up:IsShown(), "better than one weapon alone")

-- equipping computes nothing again, a new score does
local best, calls = Gear.Best, 0
Gear.Best = function(o) calls = calls + 1; return best(o) end
wear({ [11] = 901 })
NS.GearRefresh(true)
assert(calls == 0, "worn items change no range: " .. calls)
NS.BisBump()
NS.GearRefresh(true)
assert(calls == #Gear.COLUMNS, "a new score does: " .. calls)
Gear.Best = best
NS.ToggleGearFrame()
