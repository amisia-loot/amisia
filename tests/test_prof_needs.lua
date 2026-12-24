-- What materials are still needed for and the window beside the merchant (Gear/ProfNeeds.lua, UI/MerchantList.lua, F-368): the crafting list, the
-- route's next step, only orders one took or brings the material for, crates; the tooltip's lines; buying in packs, limited stock, the money,
-- no other currency, never twice, the question before a dear purchase, the switches.
local Pr, N, R = NS.Prof, NS.ProfNeeds, NS.ProfRoute
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
Pr._reset()
local bags = {}
R.Have = function(item) return bags[item] or 0 end
Pr.Count = function(item) return bags[item] or 0 end
Pr.Reagents = function(spell) return ({ [2663] = { { 2840, 2 }, { 2880, 1 } }, [3321] = { { 2840, 4 }, { 3371, 1 } } })[spell] end
local opened = {}
R.Opened = function() return opened end
local others, mine = {}, {}
NS.GuildOrders.Others = function() return others, {} end
NS.GuildOrders.Mine = function() return mine end
NS.GuildOrders.IsMine = function(by) return by == "Ich" end
local clock = 100
GetTime = function() return clock end
local function changed() clock = clock + 5 end

-- nothing needed: no data is built, no line
assert(next(N.Map()) == nil and N.Lines(2840) == nil)
Pr.QueueAdd(2663, 5)
assert(N.Of(2840).need == 10 and N.Of(2840).missing == 10 and N.Of(2880).need == 5, "the list")
opened = { { skill = 164, need = { [2840] = 6.2 } } }
others = { { sender = "Vulo", state = "T", mats = "H", by = "Ich", spell = 3321, n = 2 }, { sender = "Fremd", state = "O", mats = "H", spell = 3321, n = 50 },
    { sender = "Andere", state = "T", mats = "H", by = "Jemand", spell = 3321, n = 50 }, { sender = "Bringt", state = "T", mats = "B", by = "Ich", spell = 3321, n = 50 } }
mine = { { state = "O", mats = "B", spell = 3321, n = 1 }, { state = "D", mats = "B", spell = 3321, n = 50 }, { state = "O", mats = "H", spell = 3321, n = 50 } }
changed()
local e = N.Of(2840)
assert(e.need == 10 + 7 + 8 + 4, "list, route, the order taken, the own one: " .. e.need)
bags[2840] = 9
local lines = N.Lines(2840)
assert(lines[1][1] == "Du brauchst 29, hast 9" and lines[1][2] == false, lines[1][1])
assert(has(lines[2][1], "Herstellliste 10") and has(lines[2][1], "Route Schmiedekunst 7") and has(lines[2][1], "Auftrag von Vulo 8")
    and has(lines[2][1], "dein Gildenauftrag 4") and not has(lines[2][1], "Fremd"), lines[2][1])
bags[2840] = 29
assert(N.Lines(2840)[1][2] == true and N.Of(2840).missing == 0)
-- a crate in the bags
NS.PROF_FAVOR_ITEMS = { [9001] = 1, [9003] = 3 }
NS.ProfFavor.Crate = function(id) return id == 9001 and { item = 9001, full = false, bundles = { { item = 2770, n = 20 } } } or nil end
NS.ProfFavor.Writ = function(id) return id == 9003 and { item = 3471, n = 2 } or nil end
bags[9001], bags[9003] = 1, 1
changed()
assert(has(N.Lines(2770)[1][1], "20 füllen: ") and N.Of(2770).need == 0 and has(N.Lines(3471)[1][1], "2 verlangt: "))
-- in a fight without the data: no line, nothing kept
local loaded = NS.DataLoaded
NS.DataLoaded = function() return false end
InCombatLockdown = function() return true end
changed()
assert(N.Lines(2840) == nil)
InCombatLockdown = function() return false end
NS.DataLoaded = loaded
opened, others, mine, bags = {}, {}, {}, {}
Pr.QueueRemove()
Pr.QueueAdd(2663, 5)      -- 10x 2840, 5x 2880
Pr.QueueAdd(3321, 3)      -- 12x 2840, 3x 3371

-- the merchant: 2840 in packs of 5, 2880 single, 3371 limited to 2, 2840 again dearer, 14047 not needed
local wares, gold, buys
local function shop(list)
    wares, buys = list, {}
end
shop({ { 2840, 100, 5, -1 }, { 2880, 30, 1, -1 }, { 3371, 40, 1, 2 }, { 2840, 90, 1, -1 }, { 14047, 5, 1, -1 } })
GetMerchantNumItems = function() return #wares end
GetMerchantItemLink = function(i) return wares[i] and STUB.item(wares[i][1], "Ware " .. wares[i][1], 1) end
C_MerchantFrame = { GetItemInfo = function(i)
    local w = wares[i]
    return { price = w[2], stackCount = w[3], numAvailable = w[4], hasExtendedCost = w[5] == true, isPurchasable = true }
end }
GetMerchantItemMaxStack = function() return 3 end
GetMoney = function() return gold end
BuyMerchantItem = function(i, n) buys[#buys + 1] = i .. ":" .. tostring(n) end
gold = 100000
changed()
local rows = N.Merchant()
assert(#rows == 3 and rows[1].item == 2840 and rows[1].index == 1 and rows[1].missing == 22 and rows[1].times == 5 and rows[1].n == 25 and rows[1].cost == 500,
    "the cheaper piece, whole packs")
assert(rows[2].item == 2880 and rows[2].n == 5 and rows[3].item == 3371 and rows[3].n == 2, "only what he has")
assert(N.Buy(rows[1]) == 25 and table.concat(buys, " ") == "1:nil 1:nil 1:nil 1:nil 1:nil", "pack by pack: " .. table.concat(buys, " "))
buys = {}
assert(N.Buy(rows[2]) == 5 and table.concat(buys, " ") == "2:3 2:2", "single goods by the stack: " .. table.concat(buys, " "))
buys, gold = {}, 250
assert(N.Buy(rows[1]) == 10 and #buys == 2, "as much as the money gives")
gold = 50
buys = {}
assert(N.Buy(rows[1]) == 0 and #buys == 0)
-- the slot holds something else now, or asks for tokens
gold = 100000
wares[2] = { 2881, 30, 1, -1 }
assert(N.Buy(rows[2]) == 0)
wares[2] = { 2880, 30, 1, -1, true }
changed()
rows = N.Merchant()
assert(rows[#rows].item == 2880 and rows[#rows].other and N.Buy(rows[#rows]) == 0 and #buys == 0, "never for tokens")
wares[2] = { 2880, 30, 1, -1 }

-- the window
STUB.fire("MERCHANT_SHOW")
STUB.tick(0.1)
local f = _G.AmisiaMerchantFrame
assert(f and f:IsShown() and #f.list.items == 3 and f.all:IsShown(), "beside the merchant")
local r1 = f.list.rows[1]
assert(r1.buy:GetText() == "25 kaufen" and has(r1.sub:GetText(), "fehlt 22 · 5s"), r1.sub:GetText())
buys = {}
r1.buy:Click()
assert(#buys == 5)
r1.buy:Click()
f.all:Click()
assert(#buys == 5, "not twice while it is on its way")
bags[2840] = 10
STUB.fire("BAG_UPDATE_DELAYED")
STUB.tick(0.1)
f.list.rows[1].buy:Click()
assert(#buys == 5, "only part of it has arrived")
bags[2840] = 25
STUB.fire("BAG_UPDATE_DELAYED")
STUB.tick(0.1)
assert(#f.list.items == 2 and f.list.items[1].item == 2880, "bought: the row is gone")
buys = {}
f.all:Click()
assert(table.concat(buys, " ") == "2:3 2:2 3:2", "all: " .. table.concat(buys, " "))
-- a dear purchase asks first
bags[2840], clock = 0, clock + 10
wares[1], wares[4] = { 2840, 9000, 5, -1 }, { 14047, 5, 1, -1 }
STUB.fire("MERCHANT_UPDATE")
STUB.tick(3)
buys = {}
f.all:Click()
assert(#buys == 0 and _G.AmisiaConfirmFrame:IsShown() and has(_G.AmisiaConfirmFrame.text:GetText(), "3 Materialien"),
    ("asked: %d %s %s %s"):format(#buys, tostring(_G.AmisiaConfirmFrame and _G.AmisiaConfirmFrame.text:GetText()), tostring(f.total), f.all:GetText()))
_G.AmisiaConfirmFrame.ok:Click()
assert(#buys > 0)
-- closed at this merchant it stays closed, the next one opens it; the switch
f.CloseButton:Click()
STUB.fire("MERCHANT_UPDATE")
STUB.tick(0.1)
assert(not f:IsShown())
STUB.fire("MERCHANT_CLOSED")
clock = clock + 10
STUB.fire("MERCHANT_SHOW")
STUB.tick(0.1)
assert(f:IsShown())
NS.Set("prof.vendorList", false)
STUB.tick(0.1)
assert(not f:IsShown(), "switched off")
NS.Set("prof.vendorList", true)
STUB.tick(0.1)
assert(f:IsShown())
STUB.fire("MERCHANT_CLOSED")
assert(not f:IsShown())
-- a merchant with nothing of it
wares = { { 14047, 5, 1, -1 } }
STUB.fire("MERCHANT_SHOW")
STUB.tick(0.1)
assert(not f:IsShown())
print("prof needs ok")
