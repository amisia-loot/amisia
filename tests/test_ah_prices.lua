-- The auction house's prices of profession materials (Gear/AhPrices.lua, UI/AuctionList.lua, F-369): one search for all, the answer told from the
-- player's own search, parts of a long answer, a busy or dropping server, item by item where the search for many is silent; what is kept and reckoned
-- with; the window, its order and words; the route's costs and way; nothing is ever bought.
local A, N, R, Pr = NS.AhPrices, NS.ProfNeeds, NS.ProfRoute, NS.Prof
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
STUB.faction = "Alliance"
local none = function() return false end
C_Spell = { GetSpellName = function(id) return "Rezept " .. id end, GetSpellDescription = function() return "" end }
NS.PROFESSIONS = { built = "2026-12-24", client = "1.60.1.1", source = "abc", P = { { 197, "tailoring" } },
    R = { [197] = { "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" } }, I = {},
    G = { [5001] = "2589:10,2320:1", [5002] = "2592:1" }, N = { [90001] = "Händlerin|1429:4000:4000|A" }, Q = {}, TR = {},
    V = { [2320] = "10:90001" }, S = { [2589] = 5, [2592] = 5 }, SP = {}, CD = {}, ST = {}, STN = {} }
Pr._reset()
R._reset()
local day, bags = 20000, {}
assert(not A.Note(2589, 100) and AmisiaDB.prices == nil, "a realm nobody names keeps nothing")
GetRealmName = function() return "Forever" end
time = function() return day * 86400 + 100 end
R.Have = function(item) return bags[item] or 0 end
Pr.Count = function(item) return bags[item] or 0 end

-- keeping: materials only, the last look of a day, five days, none older than two weeks
assert(A.Price(2589) == nil and A.Last(2589) == nil)
assert(not A.Note(99999, 100) and not A.Note(2589, -1) and not A.Note(2589, 0 / 0) and AmisiaDB.prices == nil, "only a material's plain price")
local st = A.Stamp()
assert(A.Note(2589, 100) and A.Stamp() == st + 1 and A.Note(2589, 100) and A.Stamp() == st + 1, "the same again changes nothing")
A.Note(2589, 120)
local copper, days, gone = A.Last(2589)
assert(copper == 120 and days == 0 and not gone and A.Price(2589) == 120)
A.Note(2589, 0)
copper, days, gone = A.Last(2589)
assert(copper == 120 and gone == true and A.Price(2589) == 120, "sold out: the price of noon stays")
for i, c in ipairs({ 5, 130, 125, 110, 140 }) do day = 20000 + i A.Note(2589, c) end
assert(A.Price(2589) == 125 and A.Last(2589) == 140, "the middle one: a bait offer changes nothing")
A.Note(2592, 100)
day = 20006
A.Note(2592, 6)
assert(A.Price(2592) == 100, "of two the dearer")
A.Note(2592, 0)
day = 20007
A.Note(2592, 0)
local c2, d2, g2, look = A.Last(2592)
assert(c2 == 6 and d2 == 1 and g2 == true and look == 0, "the price is of yesterday, the look of today")
day = 20005
local key = next(AmisiaDB.prices)
assert(has(key, "|A") and #AmisiaDB.prices[key][2589] == 5, "five days: " .. key)
day = 20005 + 3
assert(select(2, A.Price(2589)) == 3 and A.AgeText(3) == "vor 3 Tagen" and A.AgeText(1) == "gestern" and A.AgeText(0) == "heute")
day = 20005 + 15
assert(A.Price(2589) == nil and select(2, A.Last(2589)) == 15, "too old to reckon with")
AmisiaDB.prices[key][7] = "x"
AmisiaDB.prices[key][2592] = { { "x", 5 }, 7, { day, -1 }, { day, 0 }, { day, 55, 9 } }
A.Loaded(AmisiaDB)
assert(#AmisiaDB.prices[key][2592] == 2 and A.Last(2592) == 55 and A.Price(2592) == 55 and AmisiaDB.prices[key][7] == nil, "only whole entries stay")
AmisiaDB.prices[key][2592] = nil
AmisiaDB.prices.odd = 5
day = 20005 + 61
A.Loaded(AmisiaDB)
assert(AmisiaDB.prices.odd == nil and next(AmisiaDB.prices[key]) == nil, "odd and stale ones go")

-- the auction house of the client
local sent, results, full, free, single = {}, {}, true, true, {}
local AH = {
    MakeItemKey = function(id) return { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end,
    IsThrottledMessageSystemReady = function() return free end,
    SearchForItemKeys = function(keys)
        local ids = {}
        for i, k in ipairs(keys) do ids[i] = k.itemID end
        table.sort(ids)
        sent[#sent + 1] = "many " .. table.concat(ids, ",")
    end,
    SendSearchQuery = function(k) sent[#sent + 1] = "one " .. k.itemID end,
    GetBrowseResults = function() return results end,
    HasFullBrowseResults = function() return full end,
    RequestMoreBrowseResults = function() sent[#sent + 1] = "more" end,
    GetCommoditySearchResultInfo = function(id) return single[id] and { itemID = id, quantity = 5, unitPrice = single[id] } or nil end,
}
for _, name in ipairs({ "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase", "PlaceBid", "PostCommodity", "PostItem", "ReplicateItems" }) do
    AH[name] = function() error("never: " .. name) end
end
C_AuctionHouse = AH
local function did(want, why)
    local got = table.concat(sent, " ")
    sent = {}
    if got ~= want then error((why or "") .. " [" .. got .. "]", 2) end
end
local function hit(id, price) return { itemKey = { itemID = id }, totalQuantity = 3, minPrice = price } end
local function answer(list)
    results = list
    STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
end

Pr.QueueAdd(5001, 2)      -- 20x 2589, 2x 2320 (vendor)
Pr.QueueAdd(5002, 5)      -- 5x 2592
assert(not A.Fetch({ 2589 }) and not A.Search(2589), "not without the auction house")
NS.Set("prof.ahWindow", true)   -- off by default (D-287)
STUB.fire("AUCTION_HOUSE_SHOW")
STUB.tick(0.1)
local f = _G.AmisiaAuctionFrame
assert(f and f:IsShown() and #f.list.items == 3, "beside the auction house")
did("", "nothing is asked by itself")
assert(f.list.items[3].item == 2320 and has(f.list.rows[3].sub:GetText(), "beim Händler 10c"), f.list.rows[3].sub:GetText())
assert(has(f.list.rows[1].sub:GetText(), "unbekannt") and has(f.list.rows[1].name:GetText(), "20x "), f.list.rows[1].name:GetText())
f.ask:Click()
f.ask:Click()
did("many 2320,2589,2592", "one search for all, once")
STUB.tick(0.1)
assert(A.Busy() and not f.ask:IsEnabled() and f.ask:GetText() == "Sucht ...")
-- the player's own search answers first: kept, but not taken for ours
answer({ hit(2592, 70), hit(4711, 9) })
assert(A.Busy() and A.Last(2592) == 70 and A.Last(4711) == nil)
-- ours, in two parts; what is missing at the end is not on offer
full = false
answer({ hit(2589, 100) })
did("more")
full = true
results = { hit(2589, 100), hit(2589, 90), hit(2592, 60) }
STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", {})
STUB.tick(0.1)
assert(A.Busy() and A.Last(2589) == 90, "2320 is missing: a better answer may follow")
STUB.tick(A.SURE + 0.1)
assert(not A.Busy() and A.Last(2589) == 90 and A.Last(2592) == 60 and select(3, A.Last(2320)) == true, "the cheapest of each")
assert(f.list.items[1].item == 2589 and has(f.list.rows[1].sub:GetText(), "~90c je Stück, heute"), f.list.rows[1].sub:GetText())
assert(has(f.sum:GetText(), "21s"), f.sum:GetText())     -- 20 x 90 + 5 x 60
assert(f.ask:IsEnabled())
STUB.tick(30)
did("", "no question of its own afterwards")
-- a row shows its item in the client's list
f.list.rows[1].find:Click()
did("many 2589")
assert(not A.Busy())

-- busy: it waits for the client's word, and gives up when none comes; a dropped question once more
free = false
f.ask:Click()
did("")
free = true
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
did("many 2320,2589,2592")
STUB.fire("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
did("many 2320,2589,2592", "once more")
STUB.fire("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
did("")
answer({ hit(2589, 95) })
STUB.tick(A.SURE + 0.1)
assert(not A.Busy() and A.Last(2589) == 95 and select(3, A.Last(2592)) == true)
free = false
assert(A.Fetch({ 2589 }))
STUB.tick(A.WAIT + 1)
assert(not A.Busy(), "the server does not take questions")
free = true
did("")

-- the client takes it after nine seconds: the old wait does not cut the new question short
free = false
assert(A.Fetch({ 2589, 2592 }))
STUB.tick(8.5)
free = true
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
did("many 2589,2592")
STUB.tick(5)
did("")
-- an empty answer of another search, then ours: nothing is "not on offer"
answer({})
STUB.tick(1)
answer({ hit(2589, 88), hit(2592, 61) })
assert(not A.Busy() and A.Last(2589) == 88 and A.Last(2592) == 61 and not select(3, A.Last(2592)), "all there: done at once")
STUB.tick(5)
assert(not select(3, A.Last(2592)))
-- dropped, and the client never says it is ready again: a look each second
assert(A.Fetch({ 2589 }))
did("many 2589")
STUB.fire("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
STUB.tick(1.1)
did("many 2589", "once more without a word of the client")
answer({ hit(2589, 88) })
-- "Suchen" while the client is busy comes later; in a purchase view the window says where the hit is
STUB.tick(0.1)
free = false
f.list.rows[1].find:Click()
did("")
free = true
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
did("many " .. f.list.rows[1].item.item)
STUB.tick(5)
did("", "once")
assert(not has(f.sum:GetText(), "Trefferliste"))
local listed = false
AuctionHouseFrame = { BrowseResultsFrame = { IsVisible = function() return listed end } }
f.list.rows[1].find:Click()
STUB.tick(0.1)
assert(has(f.sum:GetText(), "Trefferliste"), f.sum:GetText())
listed = true
STUB.tick(0.6)
assert(not has(f.sum:GetText(), "Trefferliste"), "gone once the player is back at the list")
sent = {}
-- busy too long: the click is forgotten, not carried out over what the player looks at by then
free = false
f.list.rows[1].find:Click()
STUB.tick(A.SOON + 1)
free = true
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
STUB.tick(3)
did("")
-- ours lacks one item, then an empty answer of another search: what was found stays found
assert(A.Fetch({ 2589, 2592 }))
sent = {}
answer({ hit(2589, 87) })
STUB.tick(1)
answer({})
STUB.tick(A.SURE + 0.1)
assert(not A.Busy() and A.Last(2589) == 87 and not select(3, A.Last(2589)) and select(3, A.Last(2592)) == true)
answer({ hit(2592, 61) })
STUB.tick(0.1)
-- parts of somebody else's long answer: only the new ones are read
local walked = AH.GetBrowseResults
AH.GetBrowseResults = function() return { hit(2592, 1) } end
STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", { hit(2592, 59) })
assert(A.Last(2592) == 59)
AH.GetBrowseResults = walked
-- item rows sorted by the player, one with a bid only
local rows = { {}, { buyoutAmount = 900 }, { buyoutAmount = 100 } }
AH.GetNumItemSearchResults = function() return #rows end
AH.GetItemSearchResultInfo = function(_, i) return rows[i] end
STUB.fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 2592 })
assert(A.Last(2592) == 100, "the lowest buyout")

-- no answer to the search for many: item by item, one that stays silent is passed over
assert(A.Fetch({ 2589, 2592 }))
did("many 2589,2592")
STUB.tick(A.WAIT + 0.5)
did("one 2589")
single[2589] = 80
STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", 2589)
STUB.tick(0.1)
did("one 2592")
STUB.tick(A.SINGLE_WAIT + 0.5)
assert(not A.Busy() and A.Last(2589) == 80)
did("")
-- the player opens an item himself; closing in the middle ends the question
single[2592] = 66
STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", 2592)
assert(A.Last(2592) == 66)
A.Fetch({ 2589 })
sent = {}
STUB.fire("AUCTION_HOUSE_CLOSED")
STUB.tick(A.WAIT + 1)
did("")
assert(not A.Busy() and not f:IsShown())

-- the tooltip's line
assert(A.TipLine(2589) == "Auktionshaus: 80c je Stück (heute)", tostring(A.TipLine(2589)))
A.Note(2589, 0)
assert(has(A.TipLine(2589), ", zuletzt nicht im Angebot") and A.TipLine(4711) == nil)
A.Note(2589, 80)

-- the route: 5001 costs 10x 80 + 10, 5002 66: the cheaper one, with its cost and the prices' age; the plan stays until it is worked out anew
Pr.QueueRemove()
Pr.Own = function() return { { skill = 197, rank = 1, max = 75 } } end
Pr.Rank = function() return 1, 75 end
local function first(rt) for _, s in ipairs(rt.steps) do if s.kind == "recipe" then return s end end end
local rt = R.Compute(197, { rank = 1, max = 75, known = none })
local s = first(rt)
assert(s.recipe.spell == 5002 and s.unpriced == 0 and s.marketAge == 0 and rt.marketAge == 0 and not rt.unknown)
assert(math.abs(s.cost - (s.to - s.from) * 66) < 1, "the cost names the price: " .. s.cost)
local kept = R.Get(197, false)
assert(first(kept).recipe.spell == 5002)
STUB.fire("AUCTION_HOUSE_SHOW")
A.Note(2592, 5000)
local dearer = R.Get(197, false)
assert(dearer ~= kept and first(dearer).recipe.spell == 5002 and dearer.total > kept.total * 10, "the same way, the new cost at once")
R.Renew(197)
assert(first(R.Get(197, false)).recipe.spell == 5001, "worked out anew: the other recipe")
-- an intermediate the plan makes stays made when it gets cheap at the auction house, until the route is worked out anew
NS.PROFESSIONS.R[197] = { "5004:6004:1:1:300:310:A", "5006:6005:1:1:2:3:A" }
NS.PROFESSIONS.G = { [5004] = "6005:1", [5006] = "2589:2" }
Pr._reset()
R._reset()
A.Note(2589, 100)
A.Note(6005, 1000)
bags[2589] = 1000
local bolts = first(R.Get(197, false))
assert(bolts.preEntry and bolts.cost < 1, "from the own cloth: " .. bolts.cost)
A.Note(6005, 60)
local still = first(R.Get(197, false))
assert(still.preEntry and still.cost < 1 and still.to == bolts.to, "the plan stays")
bags[6005] = 5000
still = first(R.Get(197, false))
bags[6005] = nil
assert(first(R.Get(197, false)).preEntry, "bolts held for a while do not take it out of the plan")
R.Renew(197)
assert(first(R.Get(197, false)).preEntry, "own cloth is cheaper still")
bags[2589] = nil
R.Renew(197)
assert(not first(R.Get(197, false)).preEntry, "without it the bolts are bought")
-- two parts made here, one of them held whole: the other is still made
NS.PROFESSIONS.R[197] = { "5004:6004:1:1:300:310:A", "5006:6005:1:1:2:3:A", "5007:6006:1:1:2:3:A" }
NS.PROFESSIONS.G = { [5004] = "6005:1,6006:1", [5006] = "2589:2", [5007] = "2592:2" }
Pr._reset()
R._reset()
A.Note(6005, 5000)
A.Note(6006, 5000)
A.Note(2592, 10)
bags[6005] = 100000
local function main(rt) for _, x in ipairs(rt.steps) do if x.kind == "recipe" and x.recipe.spell == 5004 then return x end end end
local two = main(R.Get(197, false))
assert(two.preEntry and two.preEntry.r.spell == 5007, "the second part: " .. tostring(two.preEntry and two.preEntry.r.spell))
A.Note(6006, 1)
two = main(R.Get(197, false))
assert(two.preEntry and two.preEntry.r.spell == 5007, "and stays in the plan")
bags[6005] = nil
NS.PROFESSIONS.R[197] = { "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" }
NS.PROFESSIONS.G = { [5001] = "2589:10,2320:1", [5002] = "2592:1" }
Pr._reset()
R._reset()
A.Note(2592, 5000)
local shop = R.ShoppingFor({ [2592] = 3, [2320] = 1 }, 197)
assert(shop[1].item == 2592 and shop[1].price == nil and shop[1].market == 5000 and shop[2].price == 10 and shop[2].market == nil)
-- switched off: nothing kept, nothing used, no window
NS.Set("prof.ahPrices", false)
STUB.tick(0.1)
assert(A.Price(2592) == nil and not A.Note(2592, 1) and not A.Fetch({ 2592 }) and not f:IsShown())
assert(R.Compute(197, { rank = 1, max = 75, known = none }).unknown, "estimates again")
NS.Set("prof.ahPrices", true)
Pr.QueueAdd(5002, 1)
STUB.tick(0.1)
assert(f:IsShown())
f.CloseButton:Click()
NS.Fire("AH_PRICES")
STUB.tick(0.1)
assert(not f:IsShown(), "closed for this visit")
print("ah prices ok")
