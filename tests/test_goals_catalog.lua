-- The catalog (F-123; since 2.65.0 the set marks and the search of the page Ausrüstungsplaner, D-80):
-- the item sets by where their pieces come from (raid, dungeon, PvP, crafting, world) with counts, a
-- set opened with its pieces, a piece's click as the own pick; the level sets; the search over every
-- item by name and level range, the best for the own character first.
local Gear = NS.Gear
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
-- a row is chosen with Alt held (D-310)
local function alt(row) STUB.alt = true; row:Click(); STUB.alt = false end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

STUB.class, STUB.level = "WARRIOR", 60
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.GEAR = { game = "forever", cap = 60, built = "test-catalog", I = {}, Z = {}, S = {
    { "X", "Geschmolzener Kern", "Ragnaros", 409, 2717, 1, 0 },   -- 1
    { "D", "Stratholme", "Baron Totenschwur", nil, 329, 2017 },   -- 2
    { "C", "leatherworking", 300 },                                -- 3
} }
STUB.areas[2717], STUB.areas[2017] = "Geschmolzener Kern", "Stratholme"
Gear._reset()
local LINKS = {}
local function gear(id, name, loc, strength, level, sources)
    LINKS[id] = STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID = "INVTYPE_" .. loc, 4, 4
    it.stats, it.minLevel = { ITEM_MOD_STRENGTH_SHORT = strength }, level
    NS.GEAR.I[id] = { loc, 4, 4, level, 4, 1, 60, 0, 0, 0 }
    for _, n in ipairs(sources or {}) do NS.GEAR.I[id][#NS.GEAR.I[id] + 1] = n end
end
gear(401, "Helm des Kerns", "HEAD", 40, 60, { 1 })
gear(402, "Helm der Pest", "HEAD", 30, 58, { 2 })
gear(403, "Brust der Pest", "CHEST", 35, 58, { 2 })
gear(404, "Teufelssaurier-Stulpen", "HAND", 20, 53, { 3 })
gear(405, "Teufelssaurier-Gamaschen", "LEGS", 25, 53, { 3 })
gear(406, "Anfängerhelm", "HEAD", 5, 10, { 2 })
NS.BIS = { SET = {
    [1] = { name = "Pestset", items = { 402, 403 }, b = { { 2, "STRENGTH=10" } } },
    [2] = { name = "Teufelssaurier", items = { 404, 405 }, b = { { 2, "" } } },
} }
NS.Catalog._reset()
STUB.worn[1] = nil
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
assert(Gear.Available())

---------------------------------------------------------------------------
-- the logic: categories, sets, pieces, search
---------------------------------------------------------------------------
local Cat = NS.Catalog
assert(Cat.Count("dungeon", 1, 60) == 1 and Cat.Count("craft", 1, 60) == 1 and Cat.Count("raid", 1, 60) == 0)
assert(Cat.Count("dungeon", 1, 57) == 0, "the set's level is its highest piece's")
local sets = Cat.Sets("craft", 1, 60)
assert(#sets == 1 and sets[1].name == "Teufelssaurier" and sets[1].total == 2 and sets[1].have == 0 and sets[1].level == 53)
local pieces = Cat.Pieces(1)
assert(#pieces == 2 and pieces[1].id == 402 and pieces[1].slotKey == "HEAD" and pieces[1].gain > 0 and pieces[1].upgrade)
local hits, n = Cat.Search("helm", 1, 60)
assert(n == 3 and hits[1].id == 401 and hits[2].id == 402 and hits[3].id == 406, "by gain: " .. n)
hits, n = Cat.Search("HELM", 20, 60)
assert(n == 2, "the level range")
assert(select(2, Cat.Search("  ", 1, 60)) == 0, "no text: nothing")
-- 2.102.3: names are read and folded once a session, a missing one asked once, the same search kept
do
    local calls, getInfo = 0, C_Item.GetItemInfo
    C_Item.GetItemInfo = function(...) calls = calls + 1 return getInfo(...) end
    Cat._reset()
    Cat.Search("helm", 1, 60)
    local first = calls
    assert(first > 0, "the first search reads the names")
    Cat.Search("helm", 1, 60)
    Cat.Search("HELM", 1, 60)
    Cat.Search("stiefel", 1, 60)
    assert(calls == first, "later searches read no name again: " .. calls .. " vs " .. first)
    C_Item.GetItemInfo = getInfo
end
-- an item the client does not hold yet is found by the gear data's name on a German client (GEAR.N)
do
    local getInfo = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(id) if id == 406 then return nil end return getInfo(id) end
    local G = NS.Data("GEAR")
    local oldN = G.N
    G.N = { [406] = "Unbekannter Wunderhelm" }
    Cat._reset()
    local hits2, n2 = Cat.Search("wunderhelm", 1, 60)
    if GetLocale() == "deDE" then
        assert(n2 == 1 and hits2[1].id == 406, "found by the data's name before the client has it")
    end
    G.N = oldN
    C_Item.GetItemInfo = getInfo
    Cat._reset()
end
-- the level sets: per range of ten levels the best per slot at the range's top, for the own spec
assert(Cat.ValidCat("level") and Cat.CATS[1].key == "level", "the level sets first")
assert(Cat.Count("level", 1, 60) == 6 and Cat.Count("level", 1, 7) == 1 and Cat.Count("level", 25, 45) == 3)
local lv = Cat.Sets("level", 1, 60)
assert(#lv == 6 and lv[1].name == "Stufe 1 bis 19" and lv[6].name == "Auf Stufe 60" and lv[6].level == 60)
local function slotOf(set, slot)
    for i, k in ipairs(set.slots) do if k == slot then return set.items[i] end end
end
assert(#lv[1].items == 0 and lv[1].total == 0, "the fixture's plate: a warrior wears it from 40 on")
assert(slotOf(lv[4], "HEAD") == 406 and not slotOf(lv[4], "CHEST"), "at 49 only what a level 49 can wear")
assert(slotOf(lv[5], "HEAD") == 402 and slotOf(lv[5], "CHEST") == 403 and slotOf(lv[5], "HANDS") == 404, "at 59")
assert(slotOf(lv[6], "HEAD") == 401 and slotOf(lv[6], "LEGS") == 405, "at 60")
assert(lv[6].total == #lv[6].items and lv[6].have == 0)
assert(Cat.Set(lv[6].id) and Cat.Set(lv[6].id).name == "Auf Stufe 60", "a level set by its id")
local lp = Cat.Pieces(lv[6].id)
assert(#lp == #lv[6].items and lp[1].slotKey and lp[1].gain, "the pieces with slot and gain")

---------------------------------------------------------------------------
-- on the page Ausrüstungsplaner (D-80; until 2.64.0 the window's switch "Katalog"): a set category of
-- the side bar shows its sets, a set its pieces, a piece's click is the own pick; the search
---------------------------------------------------------------------------
NS.ShowPlanner("sets", "dungeon")
local f = NS.PageFrame("planner")
local items = f.list.items
assert(#items == 1 and items[1].set and items[1].set.name == "Pestset", "the dungeon sets")
f.list.rows[1]:Click()
items = f.list.items
assert(#items == 3 and items[1].open and items[2].id == 402 and items[3].id == 403, "the open set's pieces")
local lines = {}
local addLine = GameTooltip.AddLine
GameTooltip.AddLine = function(self, text, ...) lines[#lines + 1] = text; return addLine(self, text, ...) end
f.list.rows[1]:GetScript("OnEnter")(f.list.rows[1])
GameTooltip.AddLine = addLine
assert(has(table.concat(lines, "|"), "0 von 2 Teilen") and has(table.concat(lines, "|"), "(2) Stärke +10"), table.concat(lines, "|"))
alt(f.list.rows[2])
assert(NS.BisPick("HEAD") == 402, "a piece is the own pick")
NS.BisSetPick("HEAD", nil)
NS.ShowPlanner("sets", "pvp")
assert(f.list.items[1].note and has(f.list.items[1].note, "Keine Sets"))
NS.ShowPlanner("search", "helm")
items = f.list.items
assert(#items == 3 and items[1].id == 401 and has(f.title:GetText(), "3 Treffer"), f.title:GetText())
NS.ShowPlanner("search", "gibtsnicht")
assert(f.list.items[1].note == "Kein Item gefunden.")

-- the simulation's sets (F-365): the own class's, the spec in use first, every piece for its slot; "Übernehmen" takes the whole set
NS.GEAR_WEIGHTS.SETS = { WARRIOR = {
    { name = "Schutz offensiv", spec = "tank", items = { CHEST = 401 } },
    { name = "Furor BiS", spec = "dps", items = { HEAD = 402, FINGER1 = 990001, FINGER2 = 990002 } },
}, MAGE = { { name = "Feuer Raid", spec = "fire", items = { HEAD = 1 } } } }
NS.BisSetSpec("dps")
assert(Cat.ValidCat("sim") and Cat.Count("sim", 1, 10) == 2, "whatever the level range")
local sim = Cat.Sets("sim", 1, 10)
assert(#sim == 2 and sim[1].name == "Furor BiS" and sim[1].total == 3 and sim[1].map.HEAD == 402, "the own spec's first")
local simPieces = Cat.Pieces(sim[1].id)
assert(simPieces[1].id == 402 and simPieces[1].slotName == "Kopf" and simPieces[3].slotKey == "FINGER2", "each piece for its slot")
NS.ShowPlanner("sets", "sim", "FINGER1")
assert(has(plain(f.title:GetText()), "BiS-Sets") and f.list.items[1].set.name == "Furor BiS", f.title:GetText())
assert(f.list.rows[1].take:IsShown(), "take it")
local applied
local oldApply = NS.GearTemplates.Apply
NS.GearTemplates.Apply = function(map, replace, label) applied = { map, replace, label } end
f.list.rows[1].take:Click()
NS.GearTemplates.Apply = oldApply
assert(applied and applied[1].HEAD == 402 and applied[2] == true and applied[3] == "Furor BiS")
-- a set of another spec asks and changes to it; on a lower level it cannot be taken
local oldConfirm, asked = NS.W.Confirm, nil
NS.W.Confirm = function(_, text, _, ok) asked = text; ok() end
applied = nil
NS.GearTemplates.Apply = function(map, replace, label) applied = { map, NS.BisSpec(), label } end
f.list.rows[2].take:Click()
NS.W.Confirm, NS.GearTemplates.Apply = oldConfirm, oldApply
assert(has(asked, "Schutz") and applied[2] == "tank" and applied[1].CHEST == 401, tostring(asked))
NS.BisSetSpec("dps")
NS.Refresh()
f.list.opts = setmetatable({ level = 40 }, { __index = f.list.opts })
f.list:Redraw()
assert(not f.list.rows[1].take:IsEnabled(), "not below the set's level")
NS.Refresh()
assert(f.list.rows[1].take:IsEnabled())
f.list.rows[1]:Click()
-- the second ring is the second one's pick, whatever slot is chosen
for _, e in ipairs(f.list.items) do if e.slotName and e.id == 990002 then assert(e.pickSlot == "FINGER2", tostring(e.pickSlot)) end end
assert(f.list.items[2].piece and f.list.items[2].id == 402 and has(plain(f.list.rows[2].sub:GetText()), "Kopf"), "opened: the pieces with their slot")
NS.ShowPlanner("sets", "raid")
for _, r in ipairs(f.list.rows) do assert(not (r:IsShown() and r.take:IsShown()), "only the simulation's") end
print("test_goals_catalog ok")
