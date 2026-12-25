-- The way with the auction house (F-377, D-286): "Preise für ... holen" asks in batches of 100, then reads the offers of the chosen way's materials; what an amount
-- costs a piece is reckoned with; a recipe seen on offer is planned when it makes the way cheaper, one in the own bags at once; the plan never changes by itself,
-- the saving is named. On the shipped data the switch never makes a way worse.
local A, R, Pr = NS.AhPrices, NS.ProfRoute, NS.Prof
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
local shipped = NS.PROFESSIONS
STUB.faction = "Alliance"
GetRealmName = function() return "Forever" end
C_Spell = { GetSpellName = function(id) return "Rezept " .. id end, GetSpellDescription = function() return "" end }
-- 5001: known, 10 linen; 5002: a tradable drop recipe, 1 wool; 130 more recipes, each with a material of its own that no vendor sells
local list, G = { "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:I7002" }, { [5001] = "2589:10", [5002] = "2592:1" }
for i = 1, 130 do
    list[#list + 1] = ("%d:%d:1:1:300:310:D1"):format(5100 + i, 6100 + i)
    G[5100 + i] = (8000 + i) .. ":1"
end
NS.PROFESSIONS = { built = "2026-12-25", client = "1.60.1.1", source = "abc", P = { { 197, "tailoring" } }, R = { [197] = list }, I = { [7002] = "5002:1:0:0:W" }, G = G,
    N = {}, Q = {}, TR = {}, V = {}, S = { [2589] = 5, [2592] = 5 }, SP = {}, CD = {}, ST = {}, STN = {}, IT = "7002,7003",
    SVC = { A = "1453:6000:7000:A,1454:5000:6000:H,1446:5000:3000:", M = "1453:3600:6900:A" } }
Pr._reset()
R._reset()
Pr.Rank = function(skill) if skill == 197 then return 1, 75 end end
Pr.Own = function() return { { skill = 197, rank = 1, max = 75 } } end
Pr.Known = function(spell, skill) if skill then return spell == 5001 end end
local bags = {}
Pr.Count = function(item) return bags[item] or 0 end
R.Have = Pr.Count
assert(R.Tradable(7002) and not R.Tradable(2589))
assert(R.Service("A") and R.Service("A").point.map ~= 1454 and R.Service("M").name == "Briefkasten", "never the other side's")
local before = R.Get(197, false)
assert(before.steps[1].recipe.spell == 5001 and R.Levelling()[1] == 197)
local wanted = R.Wanted(197)
assert(#wanted == 133 and wanted[#wanted] == 7002, "132 materials and the recipe: " .. #wanted)

-- the client: two batches, then one search per material of the way
local asked, results = {}, {}
local PRICE = { [2589] = 100, [2592] = 30, [7002] = 500 }
local OFFERS = { [2592] = { { 30, 5 }, { 60, 1000 } }, [2589] = { { 100, 5000 } } }
local current
C_AuctionHouse = {
    MakeItemKey = function(id) return { itemID = id } end,
    IsThrottledMessageSystemReady = function() return true end,
    SearchForItemKeys = function(keys)
        asked[#asked + 1] = #keys
        results = {}
        for _, k in ipairs(keys) do results[#results + 1] = { itemKey = k, minPrice = PRICE[k.itemID] or 900, totalQuantity = 9 } end
    end,
    SendSearchQuery = function(k) asked[#asked + 1] = "one " .. k.itemID current = k.itemID end,
    GetBrowseResults = function() return results end,
    HasFullBrowseResults = function() return true end,
    GetNumCommoditySearchResults = function(id) return #(OFFERS[id] or {}) end,
    GetCommoditySearchResultInfo = function(id, i) local o = OFFERS[id] and OFFERS[id][i] return o and { itemID = id, unitPrice = o[1], quantity = o[2] } end,
}
for _, name in ipairs({ "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase", "PlaceBid", "ReplicateItems" }) do C_AuctionHouse[name] = function() error("never: " .. name) end end
assert(not A.FetchProf(197), "not without the auction house")
STUB.fire("AUCTION_HOUSE_SHOW")
STUB.tick(0.1)
local f = _G.AmisiaAuctionFrame
assert(f:IsShown() and f.prof:IsShown() and f.prof:GetText() == "Preise für Schneiderei holen", f.prof:GetText())
f.prof:Click()
STUB.tick(0.1)
assert(asked[1] == 100 and #asked == 1 and has(f.prof:GetText(), "1 von 2") and A.Busy(), tostring(f.prof:GetText()))
STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(asked[2] == 33, "the second batch")
STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
STUB.tick(0.1)
assert(asked[3] == "one 2592" and #asked == 3, "the material of the new way only: " .. tostring(asked[3]))
STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", current)
STUB.tick(0.2)
STUB.tick(0.2)
assert(not A.Busy() and A.RecipePrice(7002) == 500, "done")
local unit, _, pieces = A.Price(2592)
assert(unit > 55 and unit < 60 and pieces >= 74 and pieces <= 76, ("five cheap ones do not make the price of %s: %s"):format(tostring(pieces), unit))
-- the kept plan stays; the saving is said, in the window and on the page
assert(R.Get(197, false).steps[1].recipe.spell == 5001, "the plan stays")
local save = R.Saving(197)
assert(save and save > 60000 and has(f.say:GetText(), "spart er"), f.say:GetText())
NS.ShowProfRoute(197, "steps")
local page = NS.PageFrame("professions")
assert(has(page.routeNote:GetText(), "billiger") and page.marketC:IsShown() and page.marketC.on, page.routeNote:GetText())
page.routeAnew:Click()
local way = R.Get(197, false)
assert(way.steps[1].kind == "buy" and way.steps[1].market and way.steps[1].price == 500 and way.steps[2].recipe.spell == 5002, "bought at the auction house")
assert(has(page.steps.rows[1].line1:GetText(), "Auktionshaus") and R.Saving(197) == nil, page.steps.rows[1].line1:GetText())
local s = NS.LevelStep.State(197, way, false)
assert(s.kind == "buy" and has(s.sub, "etwa") and s.action.kind == "way", s.kind)
-- the recipe in the own bags: nothing to buy, to be used
bags[7002] = 1
R._reset()
way = R.Get(197, false)
assert(way.steps[1].own and way.steps[1].price == 0 and NS.LevelStep.State(197, way, false).kind == "use")
bags[7002] = nil
-- switched off: not planned
R._reset()
page.marketC:Click()
assert(not R.MarketOn() and R.Get(197, false).steps[1].recipe.spell == 5001)
page.marketC:Click()
assert(R.MarketOn())
-- an old look at a recipe is no price; nobody answering ends it and says so
local real = time
time = function() return real() + 3 * 86400 end
assert(A.RecipePrice(7002) == nil and A.Last(7002) == 500)
time = real
C_AuctionHouse.SearchForItemKeys = function() end
f.prof:Click()
STUB.tick(A.WAIT + 1)
STUB.tick(1)
assert(not A.Busy() and has(f.say:GetText(), "nicht geantwortet"), f.say:GetText())
STUB.fire("AUCTION_HOUSE_CLOSED")

-- the shipped data, made-up prices: never worse by the way's own measure (138 lists on 2026-12-25: 0 worse, 58 better)
NS.PROFESSIONS = shipped
Pr._reset()
local d = NS.Data("PROFESSIONS")
local better = 0
for i, skill in ipairs({ 129, 185, 171, 197 }) do
    math.randomseed(i)
    local mat, rec = {}, {}
    A.Stamp = function() return 1000 + i end
    A.Price = function(id) mat[id] = mat[id] or math.max(20, (tonumber(d.S[id]) or 50) * 4) * (0.3 + math.random() * 2.2) return mat[id], 0 end
    A.RecipePrice = function(id) if rec[id] == nil then rec[id] = math.random() < 0.5 and math.floor(500 * (0.2 + math.random() * 3)) or false end if rec[id] then return rec[id], 0 end end
    local function compute(market) return R.Compute(skill, { known = function() return false end, rank = 1, max = 75, vendor = true, market = market }) end
    local a, b = compute(false), compute(true)
    assert(b.measure <= a.measure + 1e-6, skill .. " got worse")
    if b.measure < a.measure - 1e-6 then better = better + 1 end
end
assert(better >= 2, "recipes of the auction house are used: " .. better)
print("ah way ok")
