--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
STUB.level = 60
local now = math.floor(time())
local function c(level, e) e.at, e.realm, e.faction, e.level = now, "Immerwacht", "A", level; return e end
local list = {
    -- head, neck, shirt, chest, two rings (the same one twice), a two-hander
    ["Vulo Lager"] = c(60, { class = "WARRIOR", worn = "1001:1,1002:1,1003:1,1004:1,1005:2,1006:1" }),
    -- one-hander and shield, two trinkets, a tabard; an item the client does not know (987654321)
    ["Vulo Vultrox"] = c(40, { class = "PRIEST", worn = "1007:1,1008:1,1009:1,1010:1,1011:1,987654321:1" }),
    -- two one-handers: main hand and off hand
    ["Vulo Klinge"] = c(20, { class = "ROGUE", worn = "1007:2" }),
    -- nothing worn: no column
    ["Vulo Leer"] = c(10, { class = "MAGE", bags = "1001:1" }),
}
for i = 1, 20 do list["Twink " .. string.char(64 + i)] = c(5, { class = "HUNTER", worn = "1001:1" }) end
AmisiaDB = { chars = { v = 1, list = list } }
]]
-- The worn gear as a grid on the page Gegenstände (F-410): the place "Getragen" without a search text shows a row per slot and a
-- column per character that wears something: the item's icon in its quality's frame with its item level, an empty slot dark; the
-- class icon heads a column and opens the character; as many columns as fit, the arrows turn on; a search text brings the list back.
local I, C, T = NS.CharItems, NS.Chars, NS.Theme
local S = T.CHARS
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
local function item(id, name, q, loc, ilvl, o)
    STUB.item(id, name, q)
    local it = STUB.items[id]
    it.equipLoc, it.ilvl, it.classID, it.subclassID = "INVTYPE_" .. loc, ilvl, o or 4, 1
end
item(1001, "Helm", 4, "HEAD", 66)
item(1002, "Kette", 3, "NECK", 60)
item(1003, "Hemd", 1, "BODY", 1)
item(1004, "Robe", 3, "ROBE", 58)
item(1005, "Ring", 2, "FINGER", 45)
item(1006, "Zweihänder", 4, "2HWEAPON", 63, 2)
item(1007, "Dolch", 2, "WEAPON", 30, 2)
item(1008, "Schild", 2, "SHIELD", 31)
item(1009, "Schmuck A", 3, "TRINKET", 52)
item(1010, "Schmuck B", 3, "TRINKET", 53)
item(1011, "Wappenrock", 1, "TABARD", 1)
STUB.serverOnly = { [987654321] = true }
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(8)

---------------------------------------------------------------------------
-- the items by slot
---------------------------------------------------------------------------
local e = AmisiaDB.chars.list
local w = I.WornBySlot(e["Vulo Lager"])
assert(w.HEAD == 1001 and w.NECK == 1002 and w.SHIRT == 1003 and w.CHEST == 1004, "each where its kind is worn; a robe is the chest")
assert(w.FINGER1 == 1005 and w.FINGER2 == 1005, "the same ring twice: both ring slots")
assert(w.MAINHAND == 1006 and w.OFFHAND == nil, "a two-hander is the main hand")
assert(I.WornBySlot(e["Vulo Lager"]) == w, "kept while the text stays")
local v = I.WornBySlot(e["Vulo Vultrox"])
assert(v.MAINHAND == 1007 and v.OFFHAND == 1008 and v.TRINKET1 == 1009 and v.TRINKET2 == 1010 and v.TABARD == 1011, "weapon, shield, trinkets, tabard")
local n = 0
for _ in pairs(v) do n = n + 1 end
assert(n == 5, "an item the client does not know is left out: " .. n)
assert(I.WornBySlot(e["Vulo Vultrox"]) ~= v, "and asked again next time")
local k = I.WornBySlot(e["Vulo Klinge"])
assert(k.MAINHAND == 1007 and k.OFFHAND == 1007, "two one-handers: main and off hand")
assert(next(I.WornBySlot(e["Vulo Leer"])) == nil and next(I.WornBySlot(nil)) == nil, "nothing worn")
assert(I.ItemLevel(1001) == 66 and I.ItemLevel(1003) == 1, "the item level")
assert(#I.WORN_SLOTS == 19, "nineteen slots")

---------------------------------------------------------------------------
-- the page: the icons of all places until "Getragen" is chosen, then the grid
---------------------------------------------------------------------------
NS.ShowCharItems()
local p = assert(NS.PageFrame("charitems"))
assert(p.icons:IsShown() and not p.list:IsShown() and not p.grid:IsShown() and p.who:IsShown() and not p.prev:IsShown(), "the icons first")
p.places.worn:Click()
local g = p.grid
assert(g:IsShown() and not p.list:IsShown() and not p.icons:IsShown() and not p.head:IsShown(), "the grid in their place")
assert(not p.who:IsShown() and not p.quality:IsShown() and not p.slot:IsShown(), "the pickers go")
assert(#g.list.items == 19 and plain(g.list.rows[1].slot:GetText()) == "Kopf" and g.list.items[4].name == "Hemd", "a row per slot, as in the character window")
assert(g.list.items[11].name == "Finger 1" and g.list.items[12].name == "Finger 2" and g.list.items[19].name == "Wappenrock", "both rings told apart; the tabard last")

-- the columns: the highest level first, 23 characters wear something
local cols = math.floor((T.PAGE_W - T.SCROLL_ROOM - 6 - S.EQ_LABEL_W) / S.EQ_COL)
assert(cols >= 10 and cols < 23, "more characters than fit: " .. cols)
local head = g.heads
assert(head.c1:IsShown() and head["c" .. cols]:IsShown() and not head["c" .. (cols + 1)]:IsShown(), "as many columns as fit")
assert(head.c1.icon.texture == T.CLASS_ICON.TEXTURE, "the class icon heads the column")
local tip = {}
local addLine = GameTooltip.AddLine
GameTooltip.AddLine = function(self, text, ...) tip[#tip + 1] = plain(text); return addLine(self, text, ...) end
head.c1:GetScript("OnEnter")(head.c1)
assert(tip[1]:find("Vulo Lager", 1, true) and tip[2] == "Stufe 60 · iLvl 56", "level and the average of what is worn: " .. table.concat(tip, "|"))
tip = {}
head.c2:GetScript("OnEnter")(head.c2)
assert(tip[1]:find("Vulo Vultrox", 1, true) and tip[2]:find("^Stufe 40 · iLvl "), "by level: " .. table.concat(tip, "|"))

-- the cells: icon, item level, the quality's frame; an empty slot dark, without a number
local row = g.list.rows[1]
local c1, c2 = row.cells[1], row.cells[2]
assert(c1:IsShown() and c1.item == 1001 and c1.icon:IsShown() and c1.lvl:GetText() == "66" and c1.plate:IsShown(), "the helm with its level")
local q = T.QUALITY_RGB[4]
assert(c1.edges[1].color[1] == q[1] and c1.edges[1].color[3] == q[3], "epic: a purple frame")
assert(c2:IsShown() and c2.item == nil and not c2.icon:IsShown() and c2.lvl:GetText() == "" and not c2.plate:IsShown(), "no helm: dark")
assert(c2.edges[1].color[1] == S.EQ_EDGE[1], "and the plain frame")
assert(not row.cells[cols + 1]:IsShown(), "no cell past the last column")
-- a cell fits its column and its row
assert(S.EQ_ICON <= S.EQ_COL and S.EQ_ICON <= S.EQ_H and S.EQ_ROWS * S.EQ_H <= S.ITEM_ROWS * S.ITEM_H, "the sizes")
-- the tooltip names the character; an empty one the slot
tip = {}
c1:GetScript("OnEnter")(c1)
assert(tip[#tip]:find("Vulo Lager", 1, true), table.concat(tip, "|"))
tip = {}
c2:GetScript("OnEnter")(c2)
assert(tip[1] == "Kopf" and tip[2]:find("Vulo Vultrox", 1, true) and tip[3] == "Nichts angelegt.", table.concat(tip, "|"))
GameTooltip.AddLine = addLine
-- a click: the item's menu; Shift links it
c1:Click()
assert(AmisiaMenu and AmisiaMenu:IsShown(), "the menu")
AmisiaMenu:Hide()
c2:Click()
assert(not AmisiaMenu:IsShown(), "nothing on an empty slot")
-- a click on a head opens the character
head.c2:Click()
assert(NS.CurrentPage() == "characters", "the character's page: " .. tostring(NS.CurrentPage()))
NS.ShowPage("charitems")
assert(g:IsShown(), "the grid is kept")

-- the arrows turn on by whole pages
assert(p.prev:IsShown() and p.next:IsShown() and not p.prev:IsEnabled() and p.next:IsEnabled(), "more than fit: the arrows")
assert(plain(p.counts:GetText()) == ("1 bis %d von 23 Charakteren"):format(cols), plain(p.counts:GetText()))
p.next:Click()
assert(p.prev:IsEnabled() and plain(p.counts:GetText()):find(("^%d bis "):format(cols + 1)), plain(p.counts:GetText()))
assert(g.list.rows[1].cells[1].item == 1001, "the next characters: a twink with the helm")
p.next:Click(); p.next:Click(); p.next:Click()
assert(not p.next:IsEnabled() and plain(p.counts:GetText()):find("bis 23 von 23"), "the last page: " .. plain(p.counts:GetText()))
p.prev:Click(); p.prev:Click(); p.prev:Click(); p.prev:Click()
assert(not p.prev:IsEnabled() and g.list.rows[1].cells[1].item == 1001 and g.list.rows[1].cells[1].lvl:GetText() == "66", "back at the first")

-- a search text: the list of what is worn; cleared: the grid again
p.search:SetText("helm")
p.search:GetScript("OnTextChanged")(p.search, true)
assert(p.list:IsShown() and not g:IsShown() and p.who:IsShown() and not p.prev:IsShown() and #p.list.items == 1, "the search brings the list")
p.search:SetText("")
p.search:GetScript("OnTextChanged")(p.search, true)
assert(g:IsShown() and not p.list:IsShown(), "the grid again")
-- another place: its icons
p.places.bags:Click()
assert(p.icons:IsShown() and not g:IsShown() and not p.list:IsShown() and p.who:IsShown() and not p.next:IsShown(), "the bags as icons")

-- nobody wears anything: the empty state
p.places.worn:Click()
for _, x in pairs(AmisiaDB.chars.list) do x.worn = nil end
STUB.tick(70)
NS.Refresh()
assert(g:IsShown() and #g.list.items == 0 and p.empty:IsShown() and not p.counts:IsShown() and not p.next:IsShown(), "nothing to show: the empty state")
assert(not g.heads.c1:IsShown() and not g.heads.slot:IsShown(), "no heads")
print("char gear grid ok")
