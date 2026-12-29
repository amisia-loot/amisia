-- Enchant suggestions per slot (Gear/Enchants.lua, F-128): the enchantment of a link, what fits the
-- worn item (class, equip location, subclass), the order by what it brings the own spec, an item
-- above the own level at the end of the scored ones, unscored effects after them, nothing for an
-- empty slot or an item nothing fits; the goals window's section and the slot card's line.
local Gear = NS.Gear
local E = NS.Enchants
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function plain(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

STUB.class, STUB.level = "WARRIOR", 60
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.GEAR = { game = "forever", cap = 60, built = "test-ench", I = {}, Z = {}, S = { { "D", "Stratholme", "Baron", nil, 329, 2017 } } }
Gear._reset()
local function gear(id, name, loc, stats, o)
    o = o or {}
    STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID = "INVTYPE_" .. loc, o.classID or 4, o.sub or 4
    it.stats, it.minLevel = stats, 60
    NS.GEAR.I[id] = { loc, o.classID or 4, o.sub or 4, 60, 4, 1, 141, 0, 0, 0, 1 }
    return it.link
end
gear(403, "Brust Kern", "CHEST", { ITEM_MOD_STRENGTH_SHORT = 50 })
gear(404, "Ring Hort", "FINGER", { ITEM_MOD_STRENGTH_SHORT = 20 }, { sub = 0 })
gear(405, "Zweihand", "2HWEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 60 }, { classID = 2, sub = 1 })
STUB.items[405].stats.ITEM_MOD_STRENGTH_SHORT = 20

-- the enchantments: intellect (on the chest now), strength, stamina (an item), agility (an item for
-- level 65), a proc for weapons, strength for the wrist only, weapon damage for two-handers
NS.ENCHANT = { build = "test", built = "test", E = {
    [24] = "INTELLECT=2|0|0|Intellect +2", [41] = "STRENGTH=5|0|0|Strength +5", [42] = "STAMINA=30|0|0|Stamina +30",
    [50] = "AGILITY=7|0|0|Agility +7", [99] = "|1|0|Crusader", [60] = "STRENGTH=9|0|0|Strength +9",
    [70] = "WDMG=6|0|0|Scope (+6 Damage)",
}, S = {
    "r:100:24:333:1:4:CHEST,ROBE:", "r:101:41:333:150:4:CHEST,ROBE:", "i:5001:42:0:1:4:CHEST,ROBE:",
    "i:5002:50:0:65:4:CHEST:", "r:102:99:333:200:2::", "r:103:60:333:150:4:WRIST:", "r:104:70:333:200:2:2HWEAPON:1,8",
} }
assert(E.Available(), "the data is there")

---------------------------------------------------------------------------
-- the enchantment of a link
---------------------------------------------------------------------------
assert(E.OfLink("|cffa335ee|Hitem:403:24::::::::60:::::|h[Brust Kern]|h|r") == 24)
assert(E.OfLink(STUB.items[403].link) == nil, "no enchantment")
assert(E.OfLink("item:403:0:0") == nil)

---------------------------------------------------------------------------
-- the chest with intellect: strength first, stamina after, agility (level 65) last of the scored,
-- nothing for weapons or the wrist, not the one on it
---------------------------------------------------------------------------
STUB.worn[5] = "|cffa335ee|Hitem:403:24::::::::60:::::|h[Brust Kern]|h|r"
STUB.worn[11] = STUB.items[404].link
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
local res = assert(E.ForSlot("CHEST"))
assert(res.current and res.current.id == 24 and res.current.name == "Intellect +2", "the one on it, by its English name")
local ids = {}
for _, r in ipairs(res.list) do ids[#ids + 1] = r.id end
assert(table.concat(ids, ",") == "41,42,50", "strength, stamina, then agility above the own level: " .. table.concat(ids, ","))
assert(res.list[1].scored and res.list[1].sources[1].kind == "r" and res.list[3].later == 65)
assert(res.better, "something brings more")
assert(has(E.Text(41), "+5 Stärke") and has(E.GainText(res.list[1]), "+"), E.Text(41))
assert(has(E.SourceText(res.list[3]), "ab Stufe 65") and has(E.SourceText(res.list[3]), "Gegenstand"))
assert(has(E.SourceText(res.list[1]), "150"), E.SourceText(res.list[1]))

-- nothing fits a ring; an empty slot has no section
assert(E.ForSlot("FINGER1") == nil, "nothing fits a ring")
assert(E.ForSlot("HEAD") == nil, "an empty slot")

-- the two-hander: weapon damage through its speed, the proc after it without a number
STUB.items[405].stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 60
NS.GEAR.I[405][9] = 3.6
STUB.worn[16] = STUB.items[405].link
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
local w = assert(E.ForSlot("MAINHAND"))
assert(#w.list == 2 and w.list[1].id == 70 and w.list[1].scored and w.list[2].id == 99 and not w.list[2].scored,
    "the scope's damage counts, the proc comes after it")
assert(E.GainText(w.list[2]) == "")

-- the best one on it already: nothing better
STUB.worn[5] = "|cffa335ee|Hitem:403:41::::::::60:::::|h[Brust Kern]|h|r"
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
local best = assert(E.ForSlot("CHEST"))
for _, r in ipairs(best.list) do assert(r.id ~= 41) end
assert(best.list[1] == nil or best.list[1].id ~= 24, "intellect brings a warrior nothing")

---------------------------------------------------------------------------
-- the slot card's line and the goals window's section
---------------------------------------------------------------------------
STUB.worn[5] = "|cffa335ee|Hitem:403:24::::::::60:::::|h[Brust Kern]|h|r"
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
local line = plain(E.CardLine("CHEST"))
assert(has(line, "Verzauberung: Intellect +2") and has(line, "besser:"), line)
assert(E.CardLine("FINGER1") == nil)
local card = NS.ShowSlotCard("CHEST")
assert(card and card.ench:IsShown() and has(plain(card.ench.text:GetText()), "besser:"), "the card's line")
card:Hide()

-- the planner's square beside the chest (D-80): the enchantment on it as its icon, the menu with
-- what brings more; nothing on it: "+"; a ring: no square
NS.ShowPlanner("suggest", nil, "CHEST")
local doll = NS.PageFrame("planner").doll
local q = doll.slots.CHEST.ench
assert(q:IsShown() and q.icon:IsShown() and not q.plus:IsShown() and q.data.current.id == 24, "the one on it")
q:Click()
local page = NS.PageFrame("planner")
local list = page.list
local function row(id) for i, e in ipairs(list.items) do if e.enchRow and e.enchRow.id == id then return list.rows[i], e.enchRow, i end end end
assert(plain(page.title:GetText()) == "Verzauberung: Brust" and page.enchBack:IsShown() and not page.lo:IsShown(), "the head of the view")
assert(list.items[1].enchItem and has(plain(list.rows[1].sub:GetText()), "Intellect +2 (+2 Intelligenz)"), "the item and what is on it: " .. tostring(list.rows[1].sub:GetText()))
local r41, e41, at41 = row(41)
assert(at41 == 4 and plain(r41.name:GetText()) == "Strength +5" and has(plain(r41.sub:GetText()), "+5 Stärke · ") and has(plain(r41.gain:GetText()), "+"), "name, stats, gain: " .. plain(r41.name:GetText()))
assert(has(plain(r41.sub:GetText()), "150"), "where it comes from: " .. plain(r41.sub:GetText()))
-- the one on it stands in the list too, as "angelegt"
local r24, e24, at24 = row(24)
assert(e24.worn and plain(r24.gain:GetText()) == "angelegt" and at24 > at41, "the worn one is not left out")
-- the mouse on a row: what it is, what it needs
local tipText, keep = {}, GameTooltip.AddLine
GameTooltip.AddLine = function(_, t) tipText[#tipText + 1] = plain(t) end
r41.scripts.OnEnter(r41)
GameTooltip.AddLine = keep
tipText = table.concat(tipText, "|")
assert(GameTooltip:IsShown() and has(tipText, "Strength +5") and has(tipText, "Bringt dir") and has(tipText, "Rezept:"), tipText)
r41.scripts.OnLeave(r41)
-- who of the guild can make it (F-403): a line each, above the recipe; nobody known: says so
do
    local realCr, add, double = NS.Crafters, GameTooltip.AddLine, GameTooltip.AddDoubleLine
    local function tip(list)
        local out = {}
        NS.Crafters = { ForSpell = function(id) return id == 101 and list or {} end, ForItem = function() return {} end, Has = function() return true end }
        GameTooltip.AddLine = function(_, t) out[#out + 1] = plain(t) end
        GameTooltip.AddDoubleLine = function(_, l, r) out[#out + 1] = plain(l) .. "=" .. plain(r) end
        E.Tooltip(r41, e41)
        GameTooltip.AddLine, GameTooltip.AddDoubleLine, NS.Crafters = add, double, realCr
        return table.concat(out, "|")
    end
    local t = tip({ { name = "Anna", rank = 300, online = true }, { name = "Bob", rank = 290, online = true, away = true }, { name = "Cora", rank = 280 } })
    assert(has(t, "Wer es in der Gilde kann:|  Anna (300)=online|  Bob (290)=abwesend|  Cora (280)=|"), t)
    assert(t:find("Anna", 1, true) < t:find("Rezept:", 1, true), "above the recipe: " .. t)
    local many = {}
    for i = 1, 11 do many[i] = { name = "N" .. i, rank = 300 } end
    t = tip(many)
    assert(has(t, "N8 (300)") and not has(t, "N9 (300)") and has(t, "+3 weitere"), t)
    assert(has(tip({}), "Niemand aus der Gilde kann es, soweit bekannt."), "nobody known")
end
-- the profession's symbol: the way to its source
local clicked
local oldClick = E.Click
E.Click = function(r) clicked = r.id end
r41.srcBtn:Click()
E.Click = oldClick
assert(clicked == 41, "a click on the symbol")
-- back to the items: the link, another slot, a tab
page.enchBack:Click()
assert(not list.items[1].enchItem and not page.enchBack:IsShown() and page.lo:IsShown(), "items again")
NS.ShowPlanner("enchant", nil, "CHEST")
assert(list.items[1].enchItem, "opened from outside")
page.tabWish:Click()
assert(not (list.items[1] and list.items[1].enchItem), "a tab leaves it")
NS.ShowPlanner("enchant", nil, "FINGER1")
assert(not (list.items[1] and list.items[1].enchItem) and not page.enchBack:IsShown(), "nothing fits a ring: its items")

-- the slot an enchanting recipe puts before its name is left out in the menu; an item's name stays whole
local oldName = E.Name
E.Name = function(id) return id == 41 and "Schildhand - Überragende Intelligenz" or "Kette - Klein" end
assert(E.ShortName(41) == "Überragende Intelligenz" and E.ShortName(42) == "Kette - Klein", E.ShortName(41))
E.Name = oldName

-- a menu is as wide as its longest line (up to a limit), and small again for the next one
local M = NS.Theme.MENU
local long = "Ausgezeichnete Willenskraft (+12 Willenskraft)  +1,2 %"
NS.W.Menu(q, { { long, function() end }, { "kurz", function() end } })
local lb = AmisiaMenu.buttons[1].label
assert(AmisiaMenu:GetWidth() > M.W and lb:GetStringWidth() <= lb:GetWidth(), "nothing cut off")
assert(AmisiaMenu.buttons[2]:GetWidth() == AmisiaMenu.buttons[1]:GetWidth(), "all rows alike")
AmisiaMenu:Hide()
NS.W.Menu(q, { { ("x"):rep(400), function() end } })
assert(AmisiaMenu:GetWidth() == M.MAX_W, "never wider than the limit")
AmisiaMenu:Hide()
NS.W.Menu(q, { { "kurz", function() end } })
assert(AmisiaMenu:GetWidth() == M.W, "small again")
AmisiaMenu:Hide()
STUB.worn[5] = STUB.items[403].link
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
NS.Refresh()
assert(q:IsShown() and q.plus:IsShown() and not q.icon:IsShown(), "nothing on it: +")
assert(not doll.slots.FINGER1.ench:IsShown(), "no square for a ring")
