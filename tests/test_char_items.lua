--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
STUB.level = 60
STUB.bags = { [0] = { 14047, 6948 } }
STUB.bagInfo = { [0] = { { count = 3 } } }
local now = math.floor(time())
local function c(name, n, e) e.at, e.realm, e.faction, e.level = now, e.realm or "Immerwacht", e.faction or "A", 10; return e end
AmisiaDB = { chars = { v = 1, list = {
    ["Vulo Lager"] = c("", 1, { class = "WARRIOR", bank = "14047:40,4306:7", bags = "2589:1", mail = { { now + 3600, 0, "4306:5" }, { now + 9e5, 10, "2589:9" } } }),
    ["Vulo Vultrox"] = c("", 1, { class = "WARRIOR", bags = "14047:20", worn = "1001:1", realm = "Zephras", faction = "H" }),
} } }
]]
-- Which own character has an item (F-293, D-219, Gear/CharItems.lua): the index (built once, at the first question), the
-- item tooltip and when it says nothing, mail that expired, the page's list with its filters, the guild bank beside
-- it, the main window's search, and that the line of bound reagents names the own characters no second time.
local I, C = NS.CharItems, NS.Chars
for id, n in pairs({ [14047] = "Runenstoff", [4306] = "Seidenstoff", [2589] = "Leinenstoff", [6948] = "Ruhestein", [1001] = "Schöner Helm" }) do
    STUB.item(id, n, 1)
end
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(8)
assert(AmisiaDB.chars.list[STUB.player].bags == "14047:3,6948:1")

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
-- the lines our part adds to the tooltip of an item
local function tip(id)
    local lines = {}
    local t = { AddLine = function(_, s) lines[#lines + 1] = plain(s) end,
        AddDoubleLine = function(_, a, b) lines[#lines + 1] = plain(a) .. " | " .. plain(b) end }
    for _, fn in ipairs(TIP_PARTS) do fn(t, STUB.items[id] and STUB.items[id].link, id) end
    return lines
end
-- the registered part, loaded again into a catcher
TIP_PARTS = {}
do
    local keep = NS.OnItemTooltip
    NS.OnItemTooltip = function(key, fn) if key == "characters" then TIP_PARTS[#TIP_PARTS + 1] = fn end end
    assert(loadfile(ADDON_FILE("Gear/CharItems.lua")))("Amisia_Characters", NS)
    NS.OnItemTooltip = keep
    I = NS.CharItems
end
assert(#TIP_PARTS == 1)

-- the owners: the played one first, then the most; the sum over everyone
assert(I.builds == nil, "nothing is built before the first question")
local list, sum = I.Owners(14047)
assert(sum == 63 and #list == 3 and list[1].row.me and list[2].row.name == "Vulo Lager" and list[2].bank == 40, sum)
for _ = 1, 50 do I.Owners(4306); I.Owners(14047) end
assert(I.builds == 1, "the index is built once: " .. I.builds)
-- a change of the played character builds nothing again and counts at once
STUB.bagInfo[0][1].count = 8
STUB.fire("BAG_UPDATE_DELAYED"); STUB.tick(6)
assert(select(2, I.Owners(14047)) == 68 and I.builds == 1, "the played one is read beside the index")

-- the tooltip
local l = tip(14047)
assert(l[1] == "Deine Charaktere: 68" and l[3] == "  Vulo Lager | 40 (Bank 40)", table.concat(l, "\n"))
assert(l[2] == "  " .. STUB.player .. " | 8 (Taschen 8)" and l[4] == "  Vulo Vultrox (Zephras) | 20 (Taschen 20)", table.concat(l, "\n"))
assert(#tip(6948) == 0, "only the played one has it, in its bags: nothing to say")
assert(#tip(99999) == 0, "nobody has it")
assert(tip(4306)[2] == "  Vulo Lager | 12 (Bank 7, Post 5)", tip(4306)[2])
assert(tip(1001)[2] == "  Vulo Vultrox (Zephras) | 1 (angelegt 1)", tip(1001)[2])
NS.Set("chars.tooltip", false)
assert(#tip(14047) == 0 and not I.TipShows(14047), "switched off")
NS.Set("chars.tooltip", true)
-- in combat too: only saved data is read
STUB.combat = true
assert(#tip(14047) == 4)
STUB.combat = false
-- in the own bank it says so even for the played one alone
AmisiaDB.chars.list[STUB.player].bank = "6948:2"
C.SetHidden("Niemand", false)
STUB.bagInfo[0][1].count = 9
STUB.fire("BAG_UPDATE_DELAYED"); STUB.tick(6)
assert(tip(6948)[2] == "  " .. STUB.player .. " | 3 (Taschen 1, Bank 2)", tostring(tip(6948)[2]))

-- mail that expired counts no more
assert(select(2, I.Owners(4306)) == 12)
STUB.now = STUB.now + 2 * 3600
STUB.tick(61)
assert(select(2, I.Owners(4306)) == 7, "expired: " .. select(2, I.Owners(4306)))

-- more than six: the rest as a number
for i = 1, 8 do
    AmisiaDB.chars.list["Bank " .. string.char(64 + i)] = { at = time(), class = "MAGE", level = 1, realm = "Immerwacht", faction = "A", bags = "777:" .. i }
end
NS.CharsLoaded(AmisiaDB)
l = tip(777)
assert(#l == 8 and l[2] == "  Bank H | 8 (Taschen 8)" and l[8] == "  und 2 weitere", table.concat(l, "\n"))
-- hidden and forgotten characters count nowhere
C.SetHidden("Bank H", true)
C.Forget("Bank G")
assert(tip(777)[1] == "Deine Charaktere: 21" and #tip(777) == 7, tip(777)[1])

-- the page's list
local function names(opts)
    local out = {}
    for _, e in ipairs((I.List(opts))) do out[#out + 1] = (e.name or e.item) .. " " .. e.n end
    return table.concat(out, ",")
end
assert(names({ text = "stoff" }) == "Leinenstoff 10,Runenstoff 69,Seidenstoff 7", names({ text = "stoff" }))
assert(names({ text = "SCHONER" }) == "Schöner Helm 1", "case and umlauts do not matter")
assert(names({ text = "s", char = "Vulo Vultrox" }) == "Runenstoff 20,Schöner Helm 1", "one character; a single letter searches nothing")
assert(names({ place = "bank" }) == "Ruhestein 2,Runenstoff 40,Seidenstoff 7", names({ place = "bank" }))
assert(names({ place = "mail", text = "leinen" }) == "Leinenstoff 9")
assert(names({ place = "worn" }) == "Schöner Helm 1")
-- quality and gear slot (F-398)
STUB.items[1001].quality, STUB.items[2589].quality = 3, 0
STUB.items[1001].equipLoc = "INVTYPE_SHIELD"
for _, id in ipairs({ 14047, 4306, 2589, 6948 }) do STUB.items[id].equipLoc = "" end
I._forgetNames()
assert(names({ quality = 3 }) == "Schöner Helm 1" and names({ quality = "grey" }) == "Leinenstoff 10", names({ quality = "grey" }))
assert(names({ slot = "OFFHAND" }) == "Schöner Helm 1" and I.SlotOf(14047) == nil, names({ slot = "OFFHAND" }))
STUB.items[1001].equipLoc = "INVTYPE_2HWEAPON"
assert(I.SlotOf(1001) == "WEAPON")
local grid = I.PlaceItems({ bags = "2589:4,1001:1,14047:9" }, "bags")
assert(#grid == 3 and grid[1].item == 1001 and grid[2].item == 14047 and grid[2].n == 9 and grid[3].item == 2589, "the best quality first")
assert(#I.PlaceItems(nil, "bags") == 0 and #I.PlaceItems({}, "bank") == 0)
local all, unnamed = I.List({})
assert(unnamed == 1 and all[#all].item == 777 and all[#all].name == nil, "an item the client does not know yet stands last")
local e = I.List({ text = "runen" })[1]
assert(plain(I.OwnersText(e)) == STUB.player .. " 9, Vulo Lager 40, Vulo Vultrox (Zephras) 20", plain(I.OwnersText(e)))
e = I.List({ text = "seiden" })[1]
assert(plain(I.OwnersText(e, "bank")) == "Vulo Lager 7")
assert(I.PlacesText(e.owners[1]):find("Bank 7", 1, true), "where it lies: the tooltip")
-- the guild bank beside the own ones, never in their sum
local shown = NS.BankShown
NS.BankShown = function() return { counts = { [14047] = 300, [2589] = 1 } } end
e = I.List({ text = "runen" })[1]
assert(e.n == 69 and e.guild == 300 and plain(I.OwnersText(e)):find(", Gildenbank 300", 1, true))
assert(I.List({ text = "runen", place = "bags" })[1].guild == nil and I.List({ text = "runen", char = "Vulo Lager" })[1].guild == nil)
NS.BankShown = shown

-- the main window's search: characters by name, items one of them has
local function group(q)
    for _, g in ipairs(NS.Search(q)) do if g.key == "characters" then return g end end
end
local g = group("vultrox")
assert(g.label == "Deine Charaktere" and #g.hits == 1 and g.hits[1].text == "Vulo Vultrox")
g.hits[1].run()
assert(NS.CurrentPage() == "characters" and C.Chosen() == "Vulo Vultrox")
g = group("runenst")
assert(#g.hits == 1 and g.hits[1].item == 14047 and plain(g.hits[1].label) == "Runenstoff 69", plain(g.hits[1].label))
g.hits[1].run()
assert(NS.CurrentPage() == "charitems" and #NS.PageFrame("charitems").list.items == 1)
assert(group("Bank H") == nil, "a hidden one is not found")

-- a bound reagent: the guild's holders only, the own ones stand in our lines
local B = NS.ProfBound
local isBound, holders = B.IsBound, B.Holders
B.IsBound = function() return true end
B.Holders = function() return { { name = "Vulo Lager", n = 40, own = true }, { name = "Anna", n = 3 } } end
assert(B.TooltipLine(14047) == "Gebunden in der Gilde: Anna 3", tostring(B.TooltipLine(14047)))
assert(B.TooltipLine(99998):find("Vulo Lager 40 (Twink)", 1, true), "without our lines as before")
B.IsBound, B.Holders = isBound, holders
print("char items ok")
