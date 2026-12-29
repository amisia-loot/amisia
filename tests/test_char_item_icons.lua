--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
STUB.level = 60
local now = math.floor(time())
local function c(e) e.at, e.realm, e.faction, e.level = now, "Immerwacht", "A", 60; return e end
AmisiaDB = { chars = { v = 1, list = {
    ["Vulo Lager"] = c({ class = "WARRIOR", bags = "3001:40,3002:1,3003:12000,3004:5,3005:1", bank = "3001:20,3006:3", bankAt = now }),
    ["Vulo Stoffe"] = c({ class = "MAGE", bags = "3001:5,3007:2,987654321:1" }),
} } }
]]
-- Bags, bank, mail and all places as icons on the page Gegenstände (F-414): without a search text a head per kind of item (the
-- client's word and how many) and under it the icons, the best quality first, with the count over everyone shown; the pickers
-- filter them, the tooltip names the owners; a search text shows the list with names, the place "Getragen" its own grid.
local I, T = NS.CharItems, NS.Theme
local S = T.CHARS
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
local function item(id, name, q, class, sub, kind)
    STUB.item(id, name, q)
    local it = STUB.items[id]
    it.classID, it.subclassID, it.kind = class, sub, kind
end
-- the client's word for an item's class (the stub says "Armor" for everything)
local KIND = { [0] = "Verbrauchbar", [2] = "Waffe", [4] = "Rüstung", [7] = "Handwerkswaren", [12] = "Quest" }
local instant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(x)
    local id, _, subName, loc, icon, class, sub = instant(x)
    if not id or not STUB.items[id] then return nil end
    return id, KIND[class] or "Verschiedenes", subName, loc, icon, class, sub
end
item(3001, "Runenstoff", 1, 7, 5)
item(3002, "Arkanitbarren", 2, 7, 7)
item(3003, "Leinenstoff", 1, 7, 5)
item(3004, "Manatrank", 1, 0, 1)
item(3005, "Epischer Helm", 4, 4, 1)
item(3006, "Blaues Schwert", 3, 2, 7)
item(3007, "Questding", 1, 12, 0)
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(8)

-- an item's kind
local class, sub, word = I.KindOf(3001)
assert(class == 7 and sub == 5 and word == "Handwerkswaren", tostring(word))
class, sub, word = I.KindOf(987654321)
assert(class == 99 and sub == 0 and word == "Sonstiges", "an item the client does not know: " .. tostring(word))

---------------------------------------------------------------------------
-- all places: the icons by kind
---------------------------------------------------------------------------
NS.ShowCharItems()
local p = assert(NS.PageFrame("charitems"))
local v = p.icons
assert(v:IsShown() and not p.list:IsShown() and not p.head:IsShown() and not p.grid:IsShown(), "icons, no list")
assert(p.who:IsShown() and p.quality:IsShown() and p.slot:IsShown(), "the pickers stay")
local function heads()
    local out = {}
    for _, r in ipairs(v.list.items) do if r.head then out[#out + 1] = r.head end end
    return table.concat(out, "|")
end
local function line(head)
    for i, r in ipairs(v.list.items) do if r.head and r.head:find(head, 1, true) then return v.list.items[i + 1], v.list.rows[i + 1] end end
end
assert(heads() == "Waffe (1)|Rüstung (1)|Verbrauchbar (1)|Handwerkswaren (3)|Quest (1)|Sonstiges (1)", heads())
assert(#p.items == 8 and plain(p.counts:GetText()) == "8 verschiedene Items", plain(p.counts:GetText()))
-- the trade goods: the green bar first, then the cloth by name; the counts over both characters and all places
local goods, row = line("Handwerkswaren")
assert(#goods == 3 and goods[1].item == 3002 and goods[2].item == 3003 and goods[3].item == 3001, "quality, then subclass and name")
assert(row.buttons[1].count:GetText() == "" and row.buttons[2].count:GetText() == "12k" and row.buttons[3].count:GetText() == "65",
    "one: no number; many: thousands; the sum: " .. tostring(row.buttons[3].count:GetText()))
local q = T.QUALITY_RGB[2]
assert(row.buttons[1].edges[1].color[1] == q[1] and row.buttons[1].edges[1].color[2] == q[2], "the quality's frame")
assert(row.buttons[1]:IsShown() and row.buttons[3]:IsShown() and not (row.buttons[4] and row.buttons[4]:IsShown()), "three icons")
-- a head row has no icons
local _, hrow = nil, nil
for i, r in ipairs(v.list.items) do if r.head and r.head:find("Handwerkswaren", 1, true) then hrow = v.list.rows[i] end end
assert(plain(hrow.head:GetText()) == "Handwerkswaren (3)" and not (hrow.buttons[1] and hrow.buttons[1]:IsShown()))
-- the tooltip names the owners
local tip = {}
local add = GameTooltip.AddDoubleLine
GameTooltip.AddDoubleLine = function(self, a, b, ...) tip[#tip + 1] = plain(a) .. " | " .. plain(b); return add(self, a, b, ...) end
-- (where the item tooltip does not name them itself)
local shows = I.TipShows
I.TipShows = function() return false end
row.buttons[3]:GetScript("OnEnter")(row.buttons[3])
I.TipShows = shows
GameTooltip.AddDoubleLine = add
local joined = table.concat(tip, "\n")
assert(joined:find("Vulo Lager", 1, true) and joined:find("60", 1, true) and joined:find("Vulo Stoffe", 1, true), joined)
-- a click: the menu
row.buttons[3]:Click()
assert(AmisiaMenu and AmisiaMenu:IsShown(), "the menu")
AmisiaMenu:Hide()

-- as many icons in a line as fit: more of a kind go on in the next line
local cols = math.floor((T.PAGE_W - T.SCROLL_ROOM - S.GRID_X + S.GRID_GAP) / (S.GRID + S.GRID_GAP))
assert(cols >= 10 and S.BAG_ROWS * (S.GRID + S.GRID_GAP) <= S.ITEM_ROWS * S.ITEM_H, "the sizes: " .. cols)
local many = {}
for i = 1, cols + 3 do
    item(4000 + i, ("Kraut %02d"):format(i), 1, 7, 9)
    many[i] = (4000 + i) .. ":2"
end
AmisiaDB.chars.list["Vulo Stoffe"].bank = table.concat(many, ",")
AmisiaDB.chars.list["Vulo Stoffe"].bankAt = math.floor(time())
NS.CharsLoaded(AmisiaDB)
NS.Refresh()
local n, first, second = 0, nil, nil
for i, r in ipairs(v.list.items) do
    if r.head and r.head:find("Handwerkswaren", 1, true) then first, second = v.list.items[i + 1], v.list.items[i + 2] end
end
assert(#first == cols and #second == 6, "the kind goes on in a second line: " .. #first .. ", " .. #second)

---------------------------------------------------------------------------
-- the filters
---------------------------------------------------------------------------
p.places.bank:Click()
assert(v:IsShown() and heads() == ("Waffe (1)|Handwerkswaren (%d)"):format(cols + 4), "the bank alone: " .. heads())
local bank = line("Handwerkswaren")
assert(bank[1].item == 3001 and bank[1].n == 20, "what lies in the bank counts")
p.who.onPick("Vulo Lager")
assert(heads() == "Waffe (1)|Handwerkswaren (1)", "one character: " .. heads())
p.quality.onPick(3)
assert(heads() == "Waffe (1)", "from blue: " .. heads())
p.quality.onPick("all")
p.who.onPick("all")
p.places.all:Click()

-- a search text: the list with names and owners; cleared: the icons again
p.search:SetText("runen")
p.search:GetScript("OnTextChanged")(p.search, true)
assert(p.list:IsShown() and p.head:IsShown() and not v:IsShown() and #p.list.items == 1, "the list")
assert(plain(p.list.rows[1].who:GetText()):find("Vulo Lager 60", 1, true), plain(p.list.rows[1].who:GetText()))
p.search:SetText("")
p.search:GetScript("OnTextChanged")(p.search, true)
assert(v:IsShown() and not p.list:IsShown(), "the icons again")
-- one character whose bank was never opened: the empty state says so
p.who.onPick("Vulo Lager")
AmisiaDB.chars.list["Vulo Lager"].bank, AmisiaDB.chars.list["Vulo Lager"].bankAt = nil, nil
NS.CharsLoaded(AmisiaDB)
p.places.bank:Click()
assert(v:IsShown() and #v.list.items == 0 and p.empty:IsShown() and p.empty.title:GetText() == "Bank noch nie geöffnet", tostring(p.empty.title:GetText()))
print("char item icons ok")
