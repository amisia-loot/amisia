-- F-257 (D-188): the planner for another class. A click on the own name lists the classes; a paladin's plan shows
-- "Plan für: Paladin · <Spec>" over the list, its suggestions at the range's top without the own items, a click makes
-- a row the paladin's pick (AmisiaDB.bis.plans, for every character of the account), the doll wears the plan's
-- targets only, Ziele and Wunschliste are grey with their tooltip, the score, the enchant squares and the stars go;
-- the own picks, the own spec and the own targets the tooltips read stay as they were; the own name brings the own
-- character back; a template fills the plan; ns.ShowPlanner and /reload open the own character.
local Gear = NS.Gear
local PL = NS.Theme.PLANNER
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
-- a row is chosen with Alt held (D-310)
local function alt(row) STUB.alt = true; row:Click(); STUB.alt = false end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function tipOf(fn)
    local out, keepAdd, keepSet = {}, GameTooltip.AddLine, GameTooltip.SetText
    GameTooltip.AddLine = function(_, t) out[#out + 1] = tostring(t) end
    GameTooltip.SetText = function(_, t) out[#out + 1] = tostring(t) end
    fn()
    GameTooltip.AddLine, GameTooltip.SetText = keepAdd, keepSet
    return table.concat(out, "\n")
end

_G.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Krieger", PALADIN = "Paladin", MAGE = "Magier", PRIEST = "Priester" }
STUB.class, STUB.level = "WARRIOR", 58
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.GEAR = { game = "forever", cap = 60, built = "test-planner-class", I = {}, Z = {}, S = {
    { "X", "Geschmolzener Kern", "Ragnaros", 409, 2717, 1, 0 },
    { "D", "Stratholme", "Baron Totenschwur", nil, 329, 2017 },
} }
STUB.areas[2717], STUB.areas[2017] = "Geschmolzener Kern", "Stratholme"
Gear._reset()
local LINKS = {}
local function gear(id, name, loc, stats, level, sources, sub)
    LINKS[id] = STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID = "INVTYPE_" .. loc, 4, sub or 4
    it.stats, it.minLevel = stats, level
    NS.GEAR.I[id] = { loc, 4, sub or 4, level, 4, 1, 60, 0, 0, 0 }
    for _, n in ipairs(sources) do NS.GEAR.I[id][#NS.GEAR.I[id] + 1] = n end
end
gear(401, "Helm des Kerns", "HEAD", { ITEM_MOD_STRENGTH_SHORT = 40 }, 60, { 1 })
gear(402, "Helm der Pest", "HEAD", { ITEM_MOD_STRENGTH_SHORT = 30 }, 58, { 2 })
gear(410, "Alter Helm", "HEAD", { ITEM_MOD_STRENGTH_SHORT = 2 }, 1, { 2 })
gear(430, "Stoffkappe", "HEAD", { ITEM_MOD_INTELLECT_SHORT = 30 }, 55, { 2 }, 1)
NS.BIS = { SET = {} }
NS.Catalog._reset()
STUB.worn[1] = LINKS[410]
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
assert(Gear.Available())
NS.BisSetSpec("dps")
NS.BisSetPick("HEAD", 402)
local ownSpec = NS.BisSpec()

NS.ShowTab("gear")
assert(NS.CurrentPage() == "planner")
local f = NS.PageFrame("planner")
local d = f.doll
local function ids()
    local out = {}
    for _, e in ipairs(f.list.items) do
        if e.id then out[#out + 1] = tostring(e.id) end
    end
    return table.concat(out, ",")
end
local function rowOf(id)
    for _, r in ipairs(f.list.rows) do
        if r:IsShown() and r.item and r.item.id == id and not r.item.pickRow then return r end
    end
end
local function menuLabels()
    local out = {}
    for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() then out[#out + 1] = plain(b.label:GetText()) end end
    return out
end
local function clickMenu(label)
    for _, b in ipairs(AmisiaMenu.buttons) do
        if b:IsShown() and plain(b.label:GetText()):find(label, 1, true) then return b:Click() end
    end
    error("no menu entry " .. label .. ": " .. table.concat(menuLabels(), " | "))
end

-- the own character first: the name and its arrow, the own pick, the stars and the score
assert(has(plain(f.who:GetText()), "Stufe 58") and f.whoBtn:IsShown(), plain(f.who:GetText()))
assert(f.score:IsShown() and f.showGoals:IsShown(), "the own score and doll switch")
assert(f.tabGoals:IsEnabled() and f.tabWish:IsEnabled(), "the own tabs")

-- the name's menu: the own character, then the classes but the own one, in their colours
f.whoBtn:Click()
local labels = menuLabels()
assert(has(labels[1], "Meine (") and not has(table.concat(labels, "|"), "Krieger"), table.concat(labels, " | "))
assert(has(table.concat(labels, "|"), "Paladin") and has(table.concat(labels, "|"), "Magier"), table.concat(labels, " | "))
clickMenu("Paladin")

---------------------------------------------------------------------------
-- the paladin's plan
---------------------------------------------------------------------------
local o = NS.BisWithPlan("PALADIN", 58, NS.BisOpts)
assert(o.class == "PALADIN" and o.planFor == "PALADIN" and o.exclude == nil and o.style == nil, "the plan's options")
local sp = Gear.SpecInfo("PALADIN", o.spec)
assert(sp, "the paladin's first spec")
assert(has(plain(f.who:GetText()), "Paladin"), plain(f.who:GetText()))
assert(has(plain(f.title:GetText()), "Plan für: Paladin · " .. NS.L[sp.name]), plain(f.title:GetText()))
-- the level range 1 to 58: the paladin's plate up to it, not the helm of level 60; the own pick 402 is no pick of the plan
assert(has(ids(), "402") and not has(ids(), "401"), ids())
assert(not f.list.items[1].stored, "the plan has no pick yet")
-- greyed tabs with their tooltip, no score, no switch, no stars, no enchant squares
assert(not f.tabGoals:IsEnabled() and not f.tabWish:IsEnabled(), "Ziele and Wunschliste grey")
assert(has(tipOf(function() f.tabGoals.scripts.OnEnter(f.tabGoals) end), "Nur für deinen Charakter"), "their tooltip")
assert(not f.score:IsShown() and not f.showGoals:IsShown() and not f.showWorn:IsShown(), "no score, no switch")
assert(not rowOf(402).star:IsShown(), "no wish star")
-- the doll wears the plan's targets only: nothing of what the own character wears
assert(d.slots.HEAD.item and d.slots.HEAD.item.id == 402, "the plan's head target: " .. tostring(d.slots.HEAD.item and d.slots.HEAD.item.id))
assert(not d.slots.SHIRT.item, "no own shirt")

-- a click: the paladin's pick, saved for the account; the own pick stays
f.all:Click()
assert(has(ids(), "401"), "Alle: up to 60 " .. ids())
alt(rowOf(402))
local plans = AmisiaDB.bis.plans
assert(plans and plans.PALADIN and plans.PALADIN.pick and plans.PALADIN.pick[o.spec].HEAD == 402, "the plan's pick")
assert(NS.BisPick("HEAD") == 402 and NS.BisSpec() == ownSpec, "the own pick and spec stay")
assert(f.list.items[1].pickRow and f.list.items[1].stored == 402, "Deine Wahl of the plan")
assert(d.slots.HEAD.item.id == 402, "the doll wears it")
-- its row says it is the plan's choice; the other head counts against it
assert(has(plain(rowOf(402).gain:GetText()), "gewählt"), plain(rowOf(402).gain:GetText()))
-- the own targets the tooltips read are never the plan's: kept beside the plan's
local own = NS.BisTargets()
f.whoBtn:Click()
clickMenu("Paladin")
assert(NS.BisTargetsCached() == own and own.HEAD[1].id == 402, "the own targets stay cached beside the plan")
assert(NS.BisOpts().class == "WARRIOR", "outside the plan: the own character")

-- a template fills the plan: "Leere Plätze füllen" leaves its head
f.tpl:Click()
clickMenu("Leere Plätze füllen")
assert(plans.PALADIN.pick[o.spec].HEAD == 402, "the plan's pick stays")
assert(NS.BisPick("HEAD") == 402, "the own pick stays")
AmisiaMenu:Hide()

-- the X lifts the plan's pick, the own stays
local pr
for _, r in ipairs(f.list.rows) do if r:IsShown() and r.item and r.item.pickRow then pr = r end end
pr.del:Click()
assert(not (plans.PALADIN and plans.PALADIN.pick), "the plan's pick gone")
assert(NS.BisPick("HEAD") == 402, "the own pick stays")
alt(rowOf(401))
assert(plans.PALADIN.pick[o.spec].HEAD == 401)

---------------------------------------------------------------------------
-- back to the own character; a twink sees the same plan; ShowPlanner and /reload: the own character
---------------------------------------------------------------------------
f.whoBtn:Click()
clickMenu("Meine (")
assert(has(plain(f.who:GetText()), "Stufe 58") and f.score:IsShown() and f.tabGoals:IsEnabled(), "the own character again")
assert(f.list.items[1].stored == 402, "the own pick")
assert(d.slots.HEAD.item.id == 402)
f.whoBtn:Click()
clickMenu("Paladin")
NS.ShowPlanner("suggest")
assert(has(plain(f.who:GetText()), "Stufe 58"), "ShowPlanner opens the own character")
-- another character of the account: the paladin's plan is there
STUB.player = "Zweitchar"
f.whoBtn:Click()
clickMenu("Paladin")
assert(f.list.items[1].stored == 401, "the plan is the account's")
-- a mage by its crest over the list: no plate in the list, the cloth cap; its crest framed
local mageCrest
for _, b in ipairs(f.classIcons) do if b.class == "MAGE" then mageCrest = b end end
mageCrest:Click()
assert(mageCrest.on and not f.classIcons[1].on, "the mage's crest framed")
assert(has(ids(), "430") and not has(ids(), "402") and not has(ids(), "401"), "the mage's list: " .. ids())
-- the migration keeps a plan and drops what is wrong
AmisiaDB.bis.plans.NOCLASS = { spec = "x" }
AmisiaDB.bis.plans.MAGE = { spec = 5, pick = { frost = { HEAD = "x" } } }
NS.BisMigrate(AmisiaDB)
assert(AmisiaDB.bis.plans.PALADIN.pick[o.spec].HEAD == 401 and AmisiaDB.bis.plans.NOCLASS == nil and AmisiaDB.bis.plans.MAGE == nil,
    "the migration")
print("planner class ok")
