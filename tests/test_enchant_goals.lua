-- An enchantment as the goal of a slot (F-364): a click on its line chooses it, a second one lifts it, per spec and saved; the square's
-- edge says whether it is on the item; "Materialien" sums what the missing ones of all slots take; a broken save is cleaned.
local Gear, E, PL = NS.Gear, NS.Enchants, NS.Theme.PLANNER
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

STUB.class, STUB.level = "WARRIOR", 60
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.GEAR = { game = "forever", cap = 60, built = "test-goal", I = {}, Z = {}, S = { { "D", "Stratholme", "Baron", nil, 329, 2017 } } }
Gear._reset()
local function gear(id, name, loc)
    STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_" .. loc, 4, 4, 60
    it.stats = { ITEM_MOD_STRENGTH_SHORT = 50 }
    NS.GEAR.I[id] = { loc, 4, 4, 60, 4, 1, 141, 0, 0, 0, 1 }
    return it.link
end
local chest, wrist = gear(403, "Brust Kern", "CHEST"), gear(406, "Armschienen Kern", "WRIST")
STUB.item(7001, "Splitter", 3); STUB.item(7002, "Staub", 1); STUB.item(5001, "Rolle", 1)
NS.ENCHANT = { build = "test", built = "test", E = {
    [41] = "STRENGTH=5|0|0|Strength +5", [42] = "STAMINA=30|0|0|Stamina +30", [60] = "STRENGTH=9|0|0|Strength +9",
}, S = { "r:101:41:333:150:4:CHEST:", "i:5001:42:0:1:4:CHEST:", "r:103:60:333:150:4:WRIST:" } }
local bag = { [7001] = 1, [7002] = 20 }
NS.Prof.Count = function(id) return bag[id] or 0 end
NS.Prof.Reagents = function(spell) return ({ [101] = { { 7001, 2 }, { 7002, 5 } }, [103] = { { 7001, 3 } } })[spell] end
STUB.worn[5], STUB.worn[9] = chest, wrist
STUB.fire("PLAYER_EQUIPMENT_CHANGED")

NS.ShowPlanner("enchant", nil, "CHEST")
local f = NS.PageFrame("planner")
local list, slots = f.list, f.doll.slots
local function at(id) for i, e in ipairs(list.items) do if e.enchRow and e.enchRow.id == id then return list.rows[i] end end end
local function edge(key) local c = slots[key].ench.edges[1].color; return c and c[1] .. "," .. c[2] .. "," .. c[3] end
local function rgb(c) return c[1] .. "," .. c[2] .. "," .. c[3] end

-- nothing chosen
assert(list.items[2].enchPick and has(plain(list.rows[2].name:GetText()), "Noch keine") and not list.rows[2].del:IsShown(), "no choice yet")
assert(E.Goal("CHEST") == nil and f.enchMats:IsShown() and plain(f.enchMats.label:GetText()) == "Materialien")

-- a click chooses; the line, the row "Deine Wahl", the save
at(41):Click()
local c = NS.BisChar()
local spec = NS.BisSpec()
assert(c.ench[spec].CHEST == 41 and E.Goal("CHEST") == 41, "saved for the spec")
assert(at(41).sel:IsShown() and has(plain(list.rows[2].name:GetText()), "Deine Wahl: Strength +5") and list.rows[2].del:IsShown(), "marked")
assert(plain(f.enchMats.label:GetText()) == "Materialien (1)")
assert(E.Goal("CHEST", "andere") == nil, "another spec has its own")
-- another one takes its place, the same one again lifts it, the X too
at(42):Click()
assert(E.Goal("CHEST") == 42)
at(42):Click()
assert(E.Goal("CHEST") == nil and c.ench == nil, "nothing left behind")
at(41):Click()
list.rows[2].del:Click()
assert(E.Goal("CHEST") == nil, "the red X")
-- Shift links, it does not choose
local linked
local old, shift = E.Click, IsShiftKeyDown
E.Click = function(r) linked = r.id end
_G.IsShiftKeyDown = function() return true end
at(41):Click()
E.Click, _G.IsShiftKeyDown = old, shift
assert(linked == 41 and E.Goal("CHEST") == nil, "Shift: the link only")

-- two slots: the materials together, the missing first
at(41):Click()
slots.WRIST.ench:Click()
at(60):Click()
f.enchMats:Click()
assert(list.items[1].enchHead == "Materialien" and has(list.items[1].sub, "2 gewählte"), list.items[1].sub)
local a, b = list.items[2].mat, list.items[3].mat
assert(a.id == 7001 and a.need == 5 and a.have == 1 and table.concat(a.names, ",") == "Brust,Handgelenke", "summed over the slots")
assert(b.id == 7002 and b.need == 5 and b.have == 20, "what one has comes last")
assert(plain(list.rows[2].gain:GetText()) == "1/5" and plain(list.rows[3].gain:GetText()) == "20/5")
-- the squares: both missing, yellow
assert(edge("CHEST") == rgb(PL.STATE_COLOR.bag) and edge("WRIST") == rgb(PL.STATE_COLOR.bag), "missing: yellow, " .. tostring(edge("CHEST")))
-- a click on a chosen one: its slot
at(41):Click()
assert(list.items[1].enchItem and list.items[2].slot == "CHEST" and E.Goal("CHEST") == 41, "back in the slot, still chosen")
assert(edge("CHEST") == rgb(PL.ENCH_OPEN), "the open one white")

-- put on: green, no longer in the materials
STUB.worn[5] = "|cffa335ee|Hitem:403:41::::::::60:::::|h[Brust Kern]|h|r"
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
NS.Refresh()
assert(has(plain(list.rows[2].sub:GetText()), "Auf deinem Item"), plain(list.rows[2].sub:GetText()))
f.enchMats:Click()
assert(list.items[2].mat.need == 3 and not list.items[3].mat, "only the wrist's are left")
assert(edge("CHEST") == rgb(PL.STATE_COLOR.done), "on the item: green")
f.enchBack:Click()
assert(not list.items[1].enchItem and not f.enchMats:IsShown(), "back to the items")

-- the finished scroll in the bags takes no reagents
STUB.worn[5] = chest
bag[5001] = 1
E.SetGoal("CHEST", 42)
E.SetGoal("WRIST", nil)
local _, mats, todo = E.Plan({ CHEST = E.ForSlot("CHEST") })
assert(todo == 1 and #mats == 1 and mats[1].id == 5001 and mats[1].have == 1, "the scroll itself")
-- one scroll serves one slot: the second goal takes its reagents
E.SetGoal("CHEST", 42)
local both = E.ForSlot("CHEST")
for _, r in ipairs(both.all) do if r.id == 42 then r.sources[2] = { kind = "r", id = 103, skill = 333, level = 1, enchant = 42 } end end
local keep = NS.Enchants.Goal
E.Goal = function(slot) return (slot == "CHEST" or slot == "WRIST") and 42 or nil end
_, mats, todo = E.Plan({ CHEST = both, WRIST = both })
E.Goal = keep
assert(todo == 2 and #mats == 2 and mats[1].id == 7001 and mats[1].need == 3 and mats[2].id == 5001 and mats[2].need == 1, "one scroll, one set of reagents")
-- one enchantment, a recipe per slot with a name of its own: each slot by its own
NS.ENCHANT = { build = "test2", built = "test2", E = { [41] = "STRENGTH=5|0|0|Strength +5" },
    S = { "r:101:41:333:150:4:CHEST:", "r:103:41:333:200:4:WRIST:" } }
local spellName = NS.Prof.SpellName
NS.Prof.SpellName = function(id) return ({ [101] = "Brust - Stärke", [103] = "Armschiene - Große Stärke" })[id] end
NS.BisBump()
local w, c5 = E.ForSlot("WRIST"), E.ForSlot("CHEST")
assert(w.all[1].name == "Armschiene - Große Stärke" and w.all[1].short == "Große Stärke" and c5.all[1].short == "Stärke", w.all[1].name)
-- the worn one too
STUB.worn[9] = wrist:gsub("item:406:%d*:", "item:406:41:")
assert(E.ForSlot("WRIST").current.short == "Große Stärke", "the worn one by its slot's recipe")
STUB.worn[9] = wrist
NS.Prof.SpellName = spellName
-- a right click chooses nothing; materials in the bags show at once
E.SetGoal("CHEST", nil)
NS.ShowPlanner("enchant", nil, "CHEST")
at(41).scripts.OnClick(at(41), "RightButton")
assert(E.Goal("CHEST") == nil, "the right button does nothing")
at(41):Click()
f.enchMats:Click()
assert(plain(list.rows[2].gain:GetText()) == "1/2", plain(list.rows[2].gain:GetText()))
bag[7001] = 2
STUB.fire("BAG_UPDATE_DELAYED"); STUB.tick(0.5)
assert(list.items[2].mat.have == 2 or list.items[3].mat.have == 2, "counted anew")

-- a goal that does not fit the item: kept, not shown
E.SetGoal("CHEST", 60)
assert(E.GoalRow(E.ForSlot("CHEST"), "CHEST") == nil and E.Goal("CHEST") == 60)

-- a broken save
c.ench = { [spec] = { CHEST = 41, NOSLOT = 3, WRIST = "x" }, ["1"] = {}, x = 5 }
NS.BisMigrate(AmisiaDB)
assert(c.ench[spec].CHEST == 41 and c.ench[spec].NOSLOT == nil and c.ench[spec].WRIST == nil and c.ench.x == nil and c.ench["1"] == nil, "cleaned")
print("enchantment goals ok")
