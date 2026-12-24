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
local bank = {}
C_Item.GetItemCount = function(item) return (bags[item] or 0) - (bank[item] or 0) end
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
others = { { id = 7, sender = "Vulo", state = "T", mats = "H", by = "Ich", spell = 3321, n = 2 }, { sender = "Fremd", state = "O", mats = "H", spell = 3321, n = 50 },
    { sender = "Andere", state = "T", mats = "H", by = "Jemand", spell = 3321, n = 50 }, { sender = "Bringt", state = "T", mats = "B", by = "Ich", spell = 3321, n = 50 } }
mine = { { state = "O", mats = "B", spell = 3321, n = 1 }, { state = "T", mats = "B", spell = 3321, n = 50 }, { state = "D", mats = "B", spell = 3321, n = 50 }, { state = "O", mats = "H", spell = 3321, n = 50 } }
changed()
local e = N.Of(2840)
assert(e.need == 10 + 7 + 8 + 4, "list, route, the order taken, the own one: " .. e.need)
bags[2840] = 9
local lines = N.Lines(2840)
assert(lines[1][1] == "Du brauchst 29, hast 9" and lines[1][2] == false, lines[1][1])
assert(has(lines[2][1], "Herstellliste 10") and has(lines[2][1], "Route Schmiedekunst 7") and has(lines[2][1], "Auftrag von Vulo 8")
    and has(lines[2][1], "dein Gildenauftrag 4") and not has(lines[2][1], "Fremd"), lines[2][1])
bank[2840] = 4
assert(N.Lines(2840)[1][1] == "Du brauchst 29, hast 9 (mit Bank)")
bank, bags[2840] = {}, 29
assert(N.Lines(2840)[1][2] == true and N.Of(2840).missing == 0)
-- crafting counts down: the order one took first, then the list; other spells touch nothing
local fires = 0
NS.Listen("PROF_LISTS_CHANGED", function() fires = fires + 1 end)
NS.Fire("GUILD_ORDERS")
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 133)
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "x", 2663)
assert(fires == 0)
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 3321)
assert(N.Of(2840).need == 29 - 4 and fires == 1, "one of the order's two: " .. N.Of(2840).need)
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 3321)
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 3321)
assert(N.Of(2840).need == 29 - 8, "the order is done, nothing of it is on the list: " .. N.Of(2840).need)
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 2663)
assert(Pr.Queue()[1].n == 4 and N.Of(2840).need == 29 - 10)
for _ = 1, 4 do STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 2663) end
assert(#Pr.Queue() == 0 and Pr.queueMoved == clock, "the last one takes the line away")
-- the crafts for the order are saved; given back and taken again it asks for everything; one with the customer's material spares the own list
assert(Pr.OrdersMade()["Vulo|7"][1] == 2)
others[1].state = "O"
NS.Fire("GUILD_ORDERS")
assert(Pr.OrdersMade()["Vulo|7"] == nil)
others[1].state = "T"
others[#others].id = 8
NS.Fire("GUILD_ORDERS")
assert(N.Of(3371).need == 2 + 1, "all of the order again: " .. N.Of(3371).need)
others = { others[4] }
others[1].n = 2
NS.Fire("GUILD_ORDERS")
Pr.QueueAdd(3321, 1)
for _ = 1, 2 do STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 3321) end
assert(#Pr.Queue() == 1 and Pr.OrdersMade()["Bringt|8"][1] == 2, "the customer's two first")
STUB.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 3321)
assert(#Pr.Queue() == 0)
Pr.OrdersMade()["Alt|1"] = { 1, 5 }
time = function() return 40 * 86400 end
N.Forget()
assert(Pr.OrdersMade()["Alt|1"] == nil, "old ones go")
Pr.QueueAdd(2663, 5)
-- a crate in the bags
NS.PROF_FAVOR_ITEMS = { [9001] = 1, [9003] = 3 }
NS.ProfFavor.Crate = function(id) return id == 9001 and { item = 9001, full = false, bundles = { { item = 2770, n = 20 } } } or nil end
NS.ProfFavor.Writ = function(id) return id == 9003 and { item = 3471, n = 2 } or nil end
bags[9001], bags[9003] = 1, 1
changed()
NS.ProfFavor.Crate = function(id)
    local have = bags[2770] or 0
    return id == 9001 and { item = 9001, full = have >= 20, bundles = { { item = 2770, n = 20, enough = have >= 20 }, { item = 2771, n = 10 } } } or nil
end
assert(has(N.Lines(2770)[1][1], "20 füllen: ") and N.Of(2770).need == 0 and has(N.Lines(3471)[1][1], "2 verlangt: "))
bags[2770] = 20
changed()
assert(N.Lines(2770)[1][2] == true and N.Lines(2771) == nil, "the complete bundle stays named, or it would be sold")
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
local function shop(list) wares, buys = list, {} end
local function first() return { { 2840, 100, 5, -1 }, { 2880, 30, 1, -1 }, { 3371, 40, 1, 2 }, { 2840, 90, 1, -1 }, { 14047, 5, 1, -1 } } end
shop(first())
GetMerchantNumItems = function() return #wares end
GetMerchantItemLink = function() return nil end      -- not loaded yet: the id is enough
GetMerchantItemID = function(i) return wares[i] and wares[i][1] end
C_MerchantFrame = { GetItemInfo = function(i)
    local w = wares[i]
    return { price = w[2], stackCount = w[3], numAvailable = w[4], hasExtendedCost = w[5] == true, isPurchasable = w[6] ~= true }
end }
GetMerchantItemMaxStack = function() return 3 end
GetMoney = function() return gold end
BuyMerchantItem = function(i, n) buys[#buys + 1] = i .. ":" .. tostring(n) end
local function did(want, why) assert(table.concat(buys, " ") == want, (why or "") .. " " .. table.concat(buys, " ")) buys = {} end
local function wait(s_) for _ = 1, math.ceil(s_ / 0.1) do clock = clock + 0.1 STUB.tick(0.1) end end
gold = 100000
changed()
local rows = N.Merchant()
assert(#rows == 3 and rows[1].item == 2840 and rows[1].index == 1 and rows[1].missing == 22 and rows[1].times == 5, "the cheaper piece, whole packs")
local plan = N.Plan({ rows[1] })
assert(plan.cost == 500 and plan.pieces[2840] == 25 and #plan.steps == 5)
assert(rows[2].item == 2880 and N.Plan({ rows[2] }).pieces[2880] == 5 and #N.Plan({ rows[2] }).steps == 2, "single goods by the stack")
assert(rows[3].item == 3371 and rows[3].times == 2, "only what he has")
wares[1][4] = 10
assert(N.Merchant()[1].times == 2, "a stock of ten pieces is two packs")
wares[1][4] = 0
assert(N.Merchant()[1].index == 1 and N.Merchant()[1].times == 0)
wares[1][4] = -1
gold = 250
assert(N.Plan(N.Merchant()).cost == 230 and N.Plan({ rows[1] }).pieces[2840] == 10, "as much as the money gives")
gold = 10
assert(N.Plan(rows).cost == 0)
gold = 10000000
rows[1].times = 400
plan = N.Plan(rows)
assert(#plan.steps == N.CALLS and plan.cost == N.CALLS * 100 and plan.pieces[2840] == N.CALLS * 5, "the plan names no more than the calls buy")
wares[2] = { 2880, 30, 1, -1, true }
wares[3] = { 3371, 40, 1, -1, false, true }
rows = N.Merchant()
assert(rows[2].other and rows[3].shut and N.Plan({ rows[2], rows[3] }).cost == 0, "never for tokens, never what he does not sell")

-- the window
shop(first())
gold = 100000
STUB.fire("MERCHANT_SHOW")
wait(0.1)
local f = _G.AmisiaMerchantFrame
assert(f and f:IsShown() and #f.list.items == 3 and f.all:IsShown(), "beside the merchant")
local r1 = f.list.rows[1]
assert(r1.buy:GetText() == "25 kaufen" and has(r1.sub:GetText(), "fehlt 22 · 5s"), r1.sub:GetText())
r1.buy:Click()
r1.buy:Click()
f.all:Click()
did("1:nil", "one call at a time, no second click meanwhile")
wait(1.2)
did("1:nil 1:nil 1:nil 1:nil", "the rest of the packs")
assert(r1.item.item == 2880 or has(f.list.rows[3].sub:GetText(), "25 unterwegs"), "on its way")
-- half of it arrives, the rest late: never bought again, not even at another merchant
bags[2840] = 10
STUB.fire("BAG_UPDATE_DELAYED")
wait(3)
assert(N.Coming(2840) == 15 and N.Merchant()[3].missing == 0, N.Coming(2840))
STUB.fire("MERCHANT_CLOSED")
STUB.fire("MERCHANT_SHOW")
wait(0.1)
f.all:Click()
wait(2)
did("2:3 2:2 3:2", "all but what is on its way")
bags[2840], bags[2880] = 25, 5
STUB.fire("BAG_UPDATE_DELAYED")
wait(0.1)
assert(N.Coming(2840) == 0 and N.Coming(3371) == 2)
-- refused (bags full): the client says so, the row comes back by itself soon; without a word it takes N.SETTLE
ERR_INV_FULL = "Inventar ist voll."
wait(5)
STUB.fire("UI_ERROR_MESSAGE", 1, ERR_INV_FULL)      -- long after the purchase: somebody else's error
wait(N.REFUSED + 1.5)
assert(N.Coming(3371) == 2, "still on its way")
wait(N.SETTLE)
assert(N.Coming(3371) == 0 and f.list.items[1].item == 3371 and f.list.items[1].missing == 3)
f.list.rows[1].buy:Click()
STUB.fire("UI_ERROR_MESSAGE", 1, "Etwas anderes")
assert(N.Coming(3371) == 2)
did("3:2")
STUB.fire("UI_ERROR_MESSAGE", 1, ERR_INV_FULL)
wait(N.REFUSED + 1.5)
assert(#f.list.items == 1 and f.list.items[1].item == 3371 and f.list.items[1].missing == 3, "3371 again")

-- the slot changes between showing and clicking: price, pack, item
bags = {}
changed()
STUB.fire("BAG_UPDATE_DELAYED")
wait(0.1)
assert(f.list.rows[1].buy:GetText() == "25 kaufen")
wares[1] = { 2840, 9000, 20, -1 }
wares[4] = { 14047, 5, 1, -1 }
f.list.rows[1].buy:Click()
wait(1)
did("", "dearer than shown: nothing")
assert(f.list.rows[1].buy:GetText() == "40 kaufen", "the window shows the new state: " .. f.list.rows[1].buy:GetText())
-- dear: every purchase asks, also one row; the answer is worth nothing at another merchant or after a change
f.list.rows[1].buy:Click()
local q = _G.AmisiaConfirmFrame
assert(q:IsShown() and has(q.text:GetText(), "40x") and has(q.text:GetText(), "1g 80s"), q.text:GetText())
did("")
STUB.fire("MERCHANT_CLOSED")
assert(not q:IsShown(), "his question goes with him")
STUB.fire("MERCHANT_SHOW")
wait(0.1)
f.all:Click()
assert(q:IsShown() and has(q.text:GetText(), "3 Materialien"), q.text:GetText())
wares[1][2] = 90000
q.ok:Click()
wait(1)
did("", "the price went up meanwhile")
wares[1][2] = 9000
STUB.fire("MERCHANT_UPDATE")
wait(0.1)
f.all:Click()
q.ok:Click()
wait(3)
did("1:nil 1:nil 2:3 2:2 3:2", "yes at the same price")
-- the merchant closes in the middle of it
bags = {}
wait(N.SETTLE + 1)
shop(first())
STUB.fire("MERCHANT_UPDATE")
wait(0.1)
f.list.rows[1].buy:Click()
STUB.fire("MERCHANT_CLOSED")
wait(2)
did("1:nil", "nothing after he is gone")
assert(not N.Running())
-- an error touches only what was asked for last, not the late goods before it
Pr.QueueRemove()
Pr.QueueAdd(2663, 5)
Pr.QueueAdd(3321, 3)
bags = {}
wait(N.SETTLE + 1)
shop(first())
STUB.fire("MERCHANT_SHOW")
wait(0.1)
f.list.rows[1].buy:Click()
wait(2)
f.list.rows[1].buy:Click()
STUB.fire("UI_ERROR_MESSAGE", 1, ERR_INV_FULL)
wait(N.REFUSED + 1.5)
assert(N.Coming(2840) == 25 and N.Coming(2880) == 0, N.Coming(2840) .. " " .. N.Coming(2880))
STUB.fire("MERCHANT_CLOSED")
buys = {}
-- X, the switch and an emptied list stop it as well
for _, stop in ipairs({ function() f.CloseButton:Click() end, function() NS.Set("prof.vendorList", false) end, function() Pr.QueueRemove() end }) do
    wait(N.SETTLE + 1)
    Pr.QueueRemove()
    Pr.QueueAdd(2663, 5)
    NS.Set("prof.vendorList", true)
    STUB.fire("MERCHANT_CLOSED")
    STUB.fire("MERCHANT_SHOW")
    wait(0.1)
    assert(f.list.rows[1].item.item == 2840, f.list.rows[1].item.item)
    f.list.rows[1].buy:Click()
    stop()
    wait(2)
    did("1:nil", "stopped after the first")
    assert(not N.Running())
end
-- the event twice for one visit: X stays, another merchant opens it
UnitGUID = function(u) return u == "npc" and "Creature-1" or nil end
Pr.QueueAdd(2663, 5)
STUB.fire("MERCHANT_CLOSED")
wait(N.SETTLE + 1)
STUB.fire("MERCHANT_SHOW")
wait(0.1)
f.CloseButton:Click()
STUB.fire("MERCHANT_SHOW")
wait(0.1)
assert(not f:IsShown())
UnitGUID = function() return "Creature-2" end
STUB.fire("MERCHANT_SHOW")
wait(0.1)
assert(f:IsShown())
UnitGUID = function() return nil end
-- an order that goes takes its row along
wait(N.SETTLE + 1)
Pr.QueueRemove()
others = { { id = 9, sender = "Vulo", state = "T", mats = "H", by = "Ich", spell = 3321, n = 2 } }
NS.Fire("GUILD_ORDERS")
STUB.fire("MERCHANT_SHOW")
wait(0.1)
assert(f:IsShown() and #f.list.items == 2)
others = {}
NS.Fire("GUILD_ORDERS")
wait(0.1)
assert(not f:IsShown(), "nothing needed any more")
-- closed at this merchant it stays closed, the next one opens it; the switch
Pr.QueueAdd(2663, 5)
wait(0.1)
assert(f:IsShown())
f.CloseButton:Click()
STUB.fire("MERCHANT_UPDATE")
wait(0.1)
assert(not f:IsShown())
STUB.fire("MERCHANT_SHOW")
wait(0.1)
assert(f:IsShown())
NS.Set("prof.vendorList", false)
wait(0.1)
assert(not f:IsShown(), "switched off")
NS.Set("prof.vendorList", true)
wait(0.1)
assert(f:IsShown())
STUB.fire("MERCHANT_CLOSED")
assert(not f:IsShown())
-- a merchant with nothing of it
wares = { { 14047, 5, 1, -1 } }
STUB.fire("MERCHANT_SHOW")
wait(0.1)
assert(not f:IsShown())
print("prof needs ok")
