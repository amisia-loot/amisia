-- Audit 2026-12-30: buying at the auction house on the tour. A row of the stops mailbox, bank and alts offers no purchase of what is there already; an offer far
-- above the others stays left alone where less than half of the amount is on offer.
local TR, R, Pr, A, B, LW = NS.ProfTour, NS.ProfRoute, NS.Prof, NS.AhPrices, NS.AhBuy, NS.LevelWindow
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
NS.PROFESSIONS.SVC = { A = "1453:6000:7000:A", B = "1453:6300:8000:A", M = "1453:3600:6900:A" }
NS.PROFESSIONS.IT = ""
Pr._reset()
R._reset()
GetRealmName = function() return "Forever" end
local SKILL, LINEN, THREAD = 197, 2589, 2320
STUB.item(LINEN, "Leinenstoff", 1)
STUB.item(THREAD, "Grober Faden", 1)
local rank, max, known = 1, 75, { [2963] = true, [2393] = true }
Pr.Rank = function(skill) if skill == SKILL then return rank, max end end
Pr.Own = function() return { { skill = SKILL, rank = rank, max = max } } end
Pr.Known = function(spell, skill) if skill == SKILL then return known[spell] == true end end
local bags, clock, now, gold = {}, 1000, 1800000000, 100000000
C_Item.GetItemCount = function(item) return bags[item] or 0 end
Pr.Count = function(item) return bags[item] or 0 end
time = function() return now end
GetMoney = function() return gold end
local target
NS.MapTarget = function() return target end
NS.MapSetPoint = function(p, label) target = { map = p.map, x = p.x, y = p.y, label = label } return true end
NS.MapClearTarget = function() target = nil end
NS.MapNearest = function(list) return list[1] end
local function settle() STUB.fire("BAG_UPDATE_DELAYED") for _ = 1, 12 do clock = clock + 0.2 STUB.tick(0.2) end end

-- the client: a search for many, a search for one, the offers of a material, a purchase in two steps
local OFFERS = { [LINEN] = { { 10, 100, own = 100 }, { 30, 50 }, { 40, 5000 } } }   -- unit price, pieces, of them the player's own
local asked, started, confirmed, cancelled, bids, results, current = {}, {}, {}, 0, {}, {}, nil
C_AuctionHouse = {
    MakeItemKey = function(id) return { itemID = id } end,
    IsThrottledMessageSystemReady = function() return true end,
    SearchForItemKeys = function(keys)
        asked[#asked + 1] = #keys
        results = {}
        for _, k in ipairs(keys) do if OFFERS[k.itemID] then results[#results + 1] = { itemKey = k, minPrice = 30 } end end
    end,
    SendSearchQuery = function(k) asked[#asked + 1] = "one " .. k.itemID current = k.itemID end,
    GetBrowseResults = function() return results end,
    HasFullBrowseResults = function() return true end,
    HasFullCommoditySearchResults = function() return true end,
    GetNumCommoditySearchResults = function(id) return #(OFFERS[id] or {}) end,
    GetCommoditySearchResultInfo = function(id, i)
        local o = OFFERS[id] and OFFERS[id][i]
        return o and { itemID = id, unitPrice = o[1], quantity = o[2], numOwnerItems = o.own or 0 }
    end,
    StartCommoditiesPurchase = function(item, n) started[#started + 1] = { item, n } end,
    ConfirmCommoditiesPurchase = function(item, n) confirmed[#confirmed + 1] = { item, n } end,
    CancelCommoditiesPurchase = function() cancelled = cancelled + 1 end,
    PlaceBid = function(id, copper) bids[#bids + 1] = { id, copper } end,
}
-- answers every question of Amisia's until it asks no more
local function answer()
    for _ = 1, 40 do
        if not A.Busy() then break end
        if current then
            local id = current
            current = nil
            STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", id)
        else
            STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
        end
        for _ = 1, 15 do clock = clock + 0.2 STUB.tick(0.2) end
    end
    assert(not A.Busy(), "the questions end")
    settle()
end

local function start(offers)
    if AmisiaDB.prof then AmisiaDB.prof.lists = nil end
    Pr._reset()
    R._reset()
    bags, OFFERS[LINEN], started = {}, offers, {}
    assert(TR.Start(SKILL))
    settle()
    STUB.fire("AUCTION_HOUSE_SHOW")
    settle()
    LW.Frame().act:Click()
    settle()
    answer()
end
local function stop()
    STUB.fire("AUCTION_HOUSE_CLOSED")
    TR.Stop()
    settle()
end

-- 26 on offer of the many needed: the six dear ones are no usual price
start({ { 30, 20 }, { 5000000, 6 } })
local f = LW.Frame()
local need = TR.Current().items[1].missing
assert(need > 60 and has(f.act:GetText(), "20x Leinenstoff für " .. Pr.Money(600)), f.act:GetText())
stop()
-- few, all honest: all of them; the same dear price for all of them is what they cost
start({ { 30, 10 }, { 50, 10 } })
assert(has(f.act:GetText(), "20x Leinenstoff für " .. Pr.Money(800)), f.act:GetText())
stop()
start({ { 5000, 10 } })
assert(has(f.act:GetText(), "10x Leinenstoff"), f.act:GetText())
stop()
-- enough on offer: the middle piece of the needed amount, as before
start({ { 30, need - 6 }, { 60, 6 }, { 3000, 5000 } })
assert(has(f.act:GetText(), need .. "x Leinenstoff"), f.act:GetText())

-- bought: the stop mailbox at the still open auction house buys nothing again
f.act:Click()
STUB.fire("COMMODITY_PRICE_UPDATED", 30, B._pending().total)
STUB.fire("COMMODITY_PURCHASED", LINEN, need)
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
settle()
assert(TR.Current().key == "mail" and TR.Mail(LINEN) == need and #started == 1)
local row = f.rows[1]
assert(row.item == LINEN and has(row.have:GetText(), need .. " Stück") and row.lack == 0, tostring(row.lack))
assert(B.ItemState(row.item, row.lack) == nil)
IsShiftKeyDown = function() return true end
NS.ProfWhereMenu = function() end
local before = #asked
row:Click()
settle()
row:Click()
assert(#started == 1 and #asked == before, "on its way already: neither asked for nor bought")
stop()
print("audit profroute buy ok")
