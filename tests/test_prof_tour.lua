-- The shopping tour (F-377, Gear/ProfTour.lua) played through: stops in order, the arrow going on by itself, the merchant selling the right amount with its reserve
-- once and only on the tour, purchases at the auction house on their way through the mail, nothing bought twice, /reload in between, skipping, ending.
local TR, R, Pr, N, A, LW = NS.ProfTour, NS.ProfRoute, NS.Prof, NS.ProfNeeds, NS.AhPrices, NS.LevelWindow
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
NS.PROFESSIONS.SVC = { A = "1453:6000:7000:A", B = "1453:6300:8000:A", M = "1453:3600:6900:A" }
NS.PROFESSIONS.IT = ""
Pr._reset()
R._reset()
local SKILL, LINEN, THREAD = 197, 2589, 2320
STUB.item(LINEN, "Leinenstoff", 1)
STUB.item(THREAD, "Grober Faden", 1)
local rank, max, known = 1, 75, { [2963] = true, [2393] = true }
Pr.Rank = function(skill) if skill == SKILL then return rank, max end end
Pr.Own = function() return { { skill = SKILL, rank = rank, max = max } } end
Pr.Known = function(spell, skill) if skill == SKILL then return known[spell] == true end end
local bags, bank, clock, now = {}, {}, 1000, 1800000000
C_Item.GetItemCount = function(item, withBank) return (bags[item] or 0) + (withBank and bank[item] or 0) end
Pr.Count = function(item) return (bags[item] or 0) + (bank[item] or 0) end
time = function() return now end
A.Price = function(item) if item == LINEN then return 40, 0 end end
A.Stamp = function() return 1 end
local points, target = {}, { map = 1429, x = 0.1, y = 0.2, label = "Davor" }
NS.MapTarget = function() return target end
NS.MapSetPoint = function(p, label) target = { map = p.map, x = p.x, y = p.y, label = label } points[#points + 1] = label return true end
NS.MapClearTarget = function() target = nil end
NS.MapNearest = function(list) return list[1] end
local function settle() STUB.fire("BAG_UPDATE_DELAYED") for _ = 1, 12 do clock = clock + 0.2 STUB.tick(0.2) end end
local function keys() local out = {} for _, s in ipairs(TR.Plan().stops) do out[#out + 1] = s.key end return table.concat(out, " ") end
-- the merchant
local gold, wares, spent, calls = 1000000, {}, 0, 0
GetMerchantNumItems = function() return #wares end
GetMerchantItemLink = function() return nil end
GetMerchantItemID = function(i) return wares[i] and wares[i][1] end
C_MerchantFrame = { GetItemInfo = function(i) return { price = wares[i][2], stackCount = 1, numAvailable = -1, hasExtendedCost = false, isPurchasable = true } end }
GetMerchantItemMaxStack = function() return 200 end
GetMoney = function() return gold end
BuyMerchantItem = function(i, n) calls = calls + 1 spent = spent + n * wares[i][2] bags[wares[i][1]] = (bags[wares[i][1]] or 0) + n end
local function merchant(list)
    wares, calls = list, 0
    STUB.fire("MERCHANT_SHOW")
    settle()
    STUB.fire("MERCHANT_CLOSED")
    settle()
end

-- no tour: a merchant sells nothing by himself
R.Get(SKILL, false)
merchant({ { THREAD, 10 } })
assert(calls == 0, "only on the tour")
bank[LINEN] = 10
assert(TR.Start(SKILL))
settle()
local p = TR.Plan()
assert(p and keys():find("^bank auction vendor:"), keys())
local want = p.need[THREAD]
local linen = p.need[LINEN]
local route = R.Get(SKILL, false)
local times = 0
for _, s in ipairs(route.steps) do if s.kind == "recipe" and s.to <= 75 then for item, n in pairs(s.reagents) do if item == THREAD then times = times + n end end end end
assert(want > times and want <= math.ceil(times * 1.1) + 3, ("the reserve: %d for %d"):format(want, times))
assert(target.label == "Bank" and #points == 1, "the arrow at the first stop: " .. tostring(target.label))
local f = LW.Frame()
assert(f and f:IsShown() and has(f.label:GetText(), "Einkaufstour, noch") and f.skip:IsShown() and f.quit:IsShown() and not f.whole:IsShown(), "without a profession window")
assert(has(f.rows[1].have:GetText(), "10 Stück"), f.rows[1].have:GetText())
-- the bank emptied: on to the auction house by itself
STUB.fire("BANKFRAME_OPENED")
settle()
bags[LINEN], bank[LINEN] = 10, nil
settle()
STUB.fire("BANKFRAME_CLOSED")
settle()
assert(target.label == "Auktionshaus" and has(f.name:GetText(), "Auktionshaus") and has(f.rows[1].sub:GetText(), "gerechnet mit 40c"), f.rows[1].sub:GetText())
-- bought there: on its way, not asked for again, also after a /reload; then out of the mailbox
STUB.fire("AUCTION_HOUSE_SHOW")
STUB.fire("COMMODITY_PURCHASED", LINEN, linen - 10)
STUB.fire("AUCTION_HOUSE_CLOSED")
settle()
assert(TR.Mail(LINEN) == linen - 10 and target.label == "Briefkasten", target.label)
for _, e in ipairs(N.Auction()) do assert(e.item ~= LINEN, "not twice") end
TR.Refresh()
settle()
assert(TR.Current().key == "mail")
bags[LINEN] = bags[LINEN] + 100          -- half of it taken out
settle()
assert(TR.Mail(LINEN) == linen - 110 and TR.Current().key == "mail")
bags[LINEN] = linen
settle()
assert(TR.Mail(LINEN) == 0 and has(TR.Current().key, "vendor:") and has(f.sub:GetText(), "Amisia kauft"), TR.Current().key)
-- the vendor: the amount with its reserve, once, and said
gold = 1000000
STUB.messages = {}
merchant({ { 14047, 5 }, { THREAD, 10 } })
assert(bags[THREAD] == want and spent == want * 10 and calls == 1, ("%s of %s"):format(tostring(bags[THREAD]), want))
local told = false
for _, m in ipairs(STUB.messages) do told = told or has(m, "Einkaufstour: ") and has(m, "gekauft") end
assert(told, "the chat says so")
-- the trainer is not needed yet (his recipe asks rank 45): the tour is over, the arrow back where it was, the window gone
assert(not TR.Active() and target.label == "Davor" and not f:IsShown(), tostring(target and target.label))
merchant({ { THREAD, 10 } })
assert(calls == 0, "nothing more")

-- what was bought is enough to craft with: 200 players do what the way says up to the next thing to learn
math.randomseed(3)
local short, stock = 0, { [LINEN] = bags[LINEN], [THREAD] = bags[THREAD] }
for _ = 1, 200 do
    rank, bags = 1, { [LINEN] = stock[LINEN], [THREAD] = stock[THREAD] }
    local main
    while rank < 45 do
        local s = NS.LevelStep.State(SKILL, (R.Get(SKILL, false)), false, main)
        main = s.main
        if s.kind ~= "craft" and s.kind ~= "part" then short = short + 1 break end
        local r = Pr.Recipe(s.action.spell)
        for _, g in ipairs(Pr.Reagents(r.spell)) do bags[g[1]] = bags[g[1]] - g[2] end
        bags[r.item] = (bags[r.item] or 0) + r.count
        if math.random() < R.Chance(r, rank) then rank = rank + 1 end
    end
end
assert(short <= 20, "short of material in 200 tries: " .. short)

-- skipping the auction house, a dear purchase asks, by hand ended the player's own new waypoint stays, the switch off buys nothing
rank, bags = 1, {}
R._reset()
settle()
assert(TR.Start(SKILL))
settle()
assert(TR.Current().key == "auction")
f.skip:Click()
settle()
assert(has(TR.Current().key, "vendor:"), "skipped")
NS.Set("prof.tourBuy", false)
merchant({ { THREAD, 10 } })
assert(calls == 0, "switched off")
NS.Set("prof.tourBuy", true)
merchant({ { THREAD, 5000 } })
assert(calls == 0 and _G.AmisiaConfirmFrame, "a gold and more: asked first")
target = { map = 1, x = 0.5, y = 0.5, label = "Eigenes" }
f.quit:Click()
settle()
assert(not TR.Active() and target.label == "Eigenes")
-- a single thing by its auction; what is in the bags before the client tells of it does not count twice; mail is forgotten after three days
C_AuctionHouse = { GetNumItemSearchResults = function() return 1 end, GetItemSearchResultInfo = function() return { auctionID = 77, quantity = 1, buyoutAmount = 5 } end }
NS.PROFESSIONS.IT = "9001"
R._reset()
R.Tradable = function(item) return item == 9001 end
STUB.fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 9001 })
STUB.fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 77)
STUB.fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 77)
assert(TR.Mail(9001) == 1, "the recipe is in the mail")
now = now + 4 * 86400
assert(TR.Mail(9001) == 0, "given up")
print("prof tour ok")
