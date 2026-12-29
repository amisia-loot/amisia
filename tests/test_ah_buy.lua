-- Buying at the auction house on the shopping tour (F-411, D-312, Gear/AhBuy.lua): the levelling window's button reads the prices, then buys one material per
-- click at the price it named; a dearer binding price buys nothing; own auctions and offers far above the others are left; too few on offer is said; nothing
-- without a click, nothing without a tour, nothing with the prices switched off; a single thing (a recipe) by its auction, never above what the way reckoned with.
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

-- without a tour nothing is offered
STUB.fire("AUCTION_HOUSE_SHOW")
assert(B.State(nil) == nil and not B.Buy() and not B.Read() and #started == 0)
STUB.fire("AUCTION_HOUSE_CLOSED")

assert(TR.Start(SKILL))
settle()
assert(TR.Current().key == "auction", TR.Current().key)
local need = TR.Current().items[1].missing
assert(TR.Current().items[1].item == LINEN and need > 60, tostring(need))
local f = LW.Frame()
assert(f:IsShown() and f.act:GetText() == "Wegpunkt" and has(f.sub:GetText(), "dort Preise holen und per Klick kaufen"), f.sub:GetText())
assert(has(f.rows[1].sub:GetText(), "Preis noch unbekannt"))

-- at the open auction house: first the prices, with one click, for the whole profession and then the stop's amounts
STUB.fire("AUCTION_HOUSE_SHOW")
settle()
assert(f.act:GetText() == "Preise holen" and f.act:IsEnabled() and #asked == 0, f.act:GetText())
assert(not B.Buy() and #started == 0, "nothing to buy before the prices are read")
f.act:Click()
settle()
assert(A.Busy() and not f.act:IsEnabled() and type(asked[1]) == "number", "the whole way first: " .. tostring(asked[1]))
answer()
local total = 50 * 30 + (need - 50) * 40
local word = ("%dx Leinenstoff für %s kaufen"):format(need, Pr.Money(total))
assert(f.act:GetText() == word and f.act:IsEnabled(), f.act:GetText() .. " / " .. word)
assert(has(f.rows[1].sub:GetText(), "zusammen " .. Pr.Money(total)), "the price stands at the material, without the own auctions: " .. f.rows[1].sub:GetText())
assert(#started == 0 and #confirmed == 0, "reading buys nothing")
-- the material's row says what a Shift-click does (F-418), and a plain click still opens "Woher?"
local lines, where = {}, 0
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
NS.ProfWhereMenu = function() where = where + 1 end
f.rows[1]:GetScript("OnEnter")(f.rows[1])
assert(has(table.concat(lines, "|"), ("Umschalt-Klick: %d Stück für %s kaufen"):format(need, Pr.Money(total))), table.concat(lines, "|"))
f.rows[1]:Click()
assert(where == 1 and #started == 0, "without Shift the row buys nothing")

-- the click starts the purchase; the binding price is dearer than the button said: nothing is bought, and it is read anew before the next offer
f.act:Click()
assert(#started == 1 and started[1][1] == LINEN and started[1][2] == need, "one click, one material")
settle()
assert(f.act:GetText() == "Kauft ..." and not f.act:IsEnabled())
f.act:Click()
assert(#started == 1 and not B.Buy(), "no second purchase meanwhile")
STUB.fire("COMMODITY_PRICE_UPDATED", 60, need * 60)
settle()
assert(#confirmed == 0 and cancelled == 1 and has(f.note:GetText(), "nicht gekauft") and f.act:GetText() == "Preise holen", f.note:GetText())
local before = #asked
f.act:Click()
settle()
assert(asked[#asked] == "one " .. LINEN and #asked == before + 1, "only what the stop lacks is read again")
answer()
assert(f.act:GetText() == word and not has(f.note:GetText() or "", "nicht gekauft"))

-- as the button said: confirmed at once, told in the chat, on its way, the tour goes on to the mailbox, never twice
STUB.messages = {}
f.act:Click()
STUB.fire("COMMODITY_PRICE_UPDATED", 39, math.floor(total * 1.01))
assert(#confirmed == 1 and confirmed[1][2] == need and cancelled == 1, "within the slack: bought")
STUB.fire("COMMODITY_PURCHASED", LINEN, need)
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
local told = false
for _, m in ipairs(STUB.messages) do told = told or has(m, "Einkaufstour: " .. need .. "x Leinenstoff") and has(m, "gekauft") end
assert(told, "the chat says what was bought for how much")
assert(TR.Mail(LINEN) == need and not B.Buy() and #started == 2, "counted once, not offered again before the tour looked")
settle()
assert(TR.Current().key == "mail" and #started == 2, TR.Current().key)
STUB.fire("AUCTION_HOUSE_CLOSED")
TR.Stop()
settle()

-- too few on offer: what is there is bought and said; an offer far above the others is left alone
local function again(offers)
    AmisiaDB.prof.lists = nil
    Pr._reset()
    R._reset()
    bags, OFFERS[LINEN], started, confirmed, cancelled = {}, offers, {}, {}, 0
    assert(TR.Start(SKILL))
    settle()
    STUB.fire("AUCTION_HOUSE_SHOW")
    settle()
    f.act:Click()
    settle()
    answer()
end
again({ { 30, 20 } })
assert(has(f.act:GetText(), "20x Leinenstoff") and has(f.rows[1].sub:GetText(), "nur 20 im Angebot"), f.rows[1].sub:GetText())
f.act:Click()
STUB.fire("COMMODITY_PRICE_UPDATED", 30, 600)
STUB.fire("COMMODITY_PURCHASED", LINEN, 20)
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
settle()
assert(TR.Mail(LINEN) == 20 and TR.Current().key == "auction" and TR.Current().items[1].missing == need - 20 and f.act:GetText() == "Preise holen", f.act:GetText())
-- (what is left after a purchase is no "usual price": the dear rest stays where it is)
OFFERS[LINEN] = { { 5000, 1000 } }
f.act:Click()
settle()
answer()
assert(f.act:GetText() == "Preise holen" and has(f.rows[1].sub:GetText(), "nicht im Angebot") and has(f.note:GetText(), "Nicht im Angebot: Leinenstoff"), f.note:GetText())
STUB.fire("AUCTION_HOUSE_CLOSED")
TR.Stop()
settle()
again({ { 30, need - 6 }, { 3000, 500 } })
assert(has(f.act:GetText(), (need - 6) .. "x Leinenstoff") and has(f.rows[1].sub:GetText(), ("nur %d im Angebot"):format(need - 6)), f.act:GetText())

-- the offers changed since the window was drawn: the click buys nothing it did not name
local shown = LW.StateNow().action
OFFERS[LINEN] = { { 35, need - 6 }, { 3000, 500 } }
STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", LINEN)
assert(shown.kind == "ahbuy" and not B.Buy(shown) and #started == 0, "dearer than shown")
OFFERS[LINEN] = { { 30, need - 6 }, { 3000, 500 } }
STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", LINEN)
settle()

-- no answer to the price: given back and said; the auction house closing gives an open offer back too; not enough gold buys nothing
f.act:Click()
assert(#started == 1 and B._pending())
for _ = 1, 50 do clock = clock + 0.2 STUB.tick(0.2) end
assert(not B._pending() and cancelled == 1 and has(f.note:GetText(), "keinen Preis genannt"), f.note:GetText())
f.act:Click()
settle()
answer()
gold = 5
f.act:Click()
settle()
assert(#started == 1 and has(f.note:GetText(), "Dafür fehlen dir"), f.note:GetText())
gold = 100000000
f.act:Click()
assert(#started == 2)
STUB.fire("AUCTION_HOUSE_CLOSED")
settle()
assert(cancelled == 2 and not B._pending() and f.act:GetText() == "Wegpunkt", "the stop is a way again")
-- the tour ended while the client's offer is open: given back, a late price buys nothing
STUB.fire("AUCTION_HOUSE_SHOW")
settle()
f.act:Click()
settle()
answer()
f.act:Click()
assert(#started == 3 and B._pending())
TR.Stop()
STUB.fire("COMMODITY_PRICE_UPDATED", 30, 30 * (need - 6))
assert(cancelled == 3 and #confirmed == 0 and not B._pending(), "no purchase without the tour")
STUB.fire("AUCTION_HOUSE_CLOSED")
settle()

-- one material by itself, without a tour (F-418): the first Shift-click shows it in the client's list and reads its offers, the second buys what the row named
OFFERS[LINEN] = { { 30, 500 } }
started, confirmed, cancelled = {}, {}, 0
assert(B.ItemState(LINEN, 40) == nil, "not at a closed auction house")
STUB.fire("AUCTION_HOUSE_SHOW")
local row = B.ItemState(LINEN, 40)
assert(B.ItemState(LINEN, 0) == nil and row and not row.buy and has(row.tip, "Preis für 40 Stück holen"), "nothing missing, nothing to buy")
local shownAt = #asked
assert(B.ItemClick(LINEN, 40) and #started == 0 and type(asked[shownAt + 1]) == "number", "shown in the client's list, nothing bought yet")
answer()
row = B.ItemState(LINEN, 40)
assert(row.buy and row.buy.n == 40 and row.buy.total == 1200 and has(row.more, "zusammen") and has(row.tip, "40 Stück für"), tostring(row.more))
assert(not B.ItemClick(LINEN, 40, { n = 40, total = 1000 }) and not B.ItemClick(LINEN, 40, { n = 30, total = 1200 }) and #started == 0, "not what the row said")
local mailed = TR.Mail(LINEN)
STUB.messages = {}
assert(B.ItemClick(LINEN, 40, row.buy) and #started == 1 and started[1][1] == LINEN and started[1][2] == 40)
assert(B.ItemState(LINEN, 40).busy and not B.ItemClick(LINEN, 40), "one purchase at a time")
STUB.fire("COMMODITY_PRICE_UPDATED", 30, 1200)
STUB.fire("COMMODITY_PURCHASED", LINEN, 40)
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
told = false
for _, m in ipairs(STUB.messages) do told = told or has(m, "Gekauft: 40x Leinenstoff") end
assert(#confirmed == 1 and told and TR.Mail(LINEN) == mailed + 40 and not B.ItemState(LINEN, 40).buy, "bought once, on its way, read anew before the next")
-- dearer at the purchase: nothing bought, said in the chat (no stop's note to say it in)
assert(B.ItemClick(LINEN, 40))
answer()
STUB.messages = {}
assert(B.ItemClick(LINEN, 40, B.ItemState(LINEN, 40).buy))
STUB.fire("COMMODITY_PRICE_UPDATED", 60, 2400)
told = false
for _, m in ipairs(STUB.messages) do told = told or has(m, "nicht gekauft") end
assert(#confirmed == 1 and cancelled == 1 and told, "dearer: not bought")
STUB.fire("AUCTION_HOUSE_CLOSED")
AmisiaDB.prof.lists = nil
settle()

-- the prices switched off: the stop is the player's own business as before
NS.Set("prof.ahPrices", false)
assert(TR.Start(SKILL))
settle()
STUB.fire("AUCTION_HOUSE_SHOW")
settle()
assert(f.act:GetText() == "Wegpunkt" and has(f.sub:GetText(), "dort kaufst du selbst") and not B.Read() and not B.Buy(), f.sub:GetText())
STUB.fire("AUCTION_HOUSE_CLOSED")
NS.Set("prof.ahPrices", true)
TR.Stop()
settle()

-- a single thing (a recipe) by its auction: the cheapest that is not the player's own, never above what the way reckoned with
local RECIPE = 9001
STUB.item(RECIPE, "Muster: Probe", 1)
R.Tradable = function(item) return item == RECIPE end
local stop = { key = "auction", kind = "auction", name = "Auktionshaus", items = { { item = RECIPE, missing = 1, recipe = { spell = 1 }, price = 500 } } }
local plan = { skill = SKILL, stops = { stop }, need = {}, buy = {}, left = {} }
TR.Active, TR.Plan, TR.Current = function() return SKILL end, function() return plan end, function() return stop, 1 end
local ROWS = { { auctionID = 78, buyoutAmount = 100, quantity = 1, containsOwnerItem = true }, { auctionID = 77, buyoutAmount = 505, quantity = 1 },
    { auctionID = 76, buyoutAmount = 900, quantity = 1 } }
C_AuctionHouse.GetNumItemSearchResults = function() return #ROWS end
C_AuctionHouse.GetItemSearchResultInfo = function(_, i) return ROWS[i] end
STUB.fire("AUCTION_HOUSE_SHOW")
assert(B.State(stop).action.kind == "ahread")
STUB.fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = RECIPE })
local st = B.State(stop)
assert(st.action.kind == "ahbuy" and st.action.auction == 77 and st.action.total == 505 and st.action.n == 1, tostring(st.action.total))
local commodities = #started
assert(B.Buy() and #bids == 1 and bids[1][1] == 77 and bids[1][2] == 505 and #started == commodities, "by its auction, at its buyout")
STUB.fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 5)
assert(B._pending(), "another auction's purchase is not this one")
STUB.fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 77)
assert(not B._pending() and TR.Mail(RECIPE) == 1 and B.State(stop).more[RECIPE] == "gekauft", "on its way")
plan = { skill = SKILL, stops = { stop }, need = {}, buy = {}, left = {} }
ROWS = { { auctionID = 80, buyoutAmount = 600, quantity = 1 } }
STUB.fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = RECIPE })
st = B.State(stop)
assert(st.action.kind == "ahread" and has(st.more[RECIPE], "kostet jetzt") and not B.Buy() and #bids == 1, "dearer than reckoned: the player's own business")
-- the client refuses: said, nothing counted
ROWS = { { auctionID = 81, buyoutAmount = 400, quantity = 1 } }
STUB.fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = RECIPE })
assert(B.Buy() and #bids == 2)
STUB.fire("AUCTION_HOUSE_SHOW_ERROR", 5)
assert(not B._pending() and has(B.State(stop).note, "ging nicht") and TR.Mail(RECIPE) == 1)
print("ah buy ok")
