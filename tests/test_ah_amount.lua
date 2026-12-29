-- The amount to buy and the auction house without a tour (F-420): the levelling window comes with the auction house when switched on, without a tour and
-- without the profession window; the field over the button sets fewer pieces, typed, by arrow or wheel; exactly that is bought, the rest comes after the others.
local TR, R, Pr, A, B, LW = NS.ProfTour, NS.ProfRoute, NS.Prof, NS.AhPrices, NS.AhBuy, NS.LevelWindow
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
NS.PROFESSIONS.SVC = { A = "1453:6000:7000:A", B = "1453:6300:8000:A", M = "1453:3600:6900:A" }
NS.PROFESSIONS.IT = ""
Pr._reset()
R._reset()
local WOOL = 2320   -- a second material the fixture knows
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
    for _ = 1, 100 do
        if not A.Busy() then break end
        if current then
            local id = current
            current = nil
            STUB.fire("COMMODITY_SEARCH_RESULTS_UPDATED", id)
        else
            STUB.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
        end
        for _ = 1, 15 do if current then break end clock = clock + 0.2 STUB.tick(0.2) end   -- the next question is answered before it is given up
    end
    assert(not A.Busy(), "the questions end")
    settle()
end


local missing = 90
local work = TR.Work
-- two materials from the auction house, whatever the way of the fixture says: what was bought is on its way and no longer missing
TR.Work = function(route, skip)
    local out = work(route, skip)
    local items = {}
    for _, x in ipairs({ { LINEN, missing }, { WOOL, 20 } }) do
        local n = x[2] - TR.Mail(x[1])
        if n > 0 then items[#items + 1] = { item = x[1], need = x[2], bags = 0, bank = 0, twinks = 0, missing = n, price = 30 } end
    end
    out.stops = {}
    if #items > 0 and not skip.auction then out.stops[1] = { key = "auction", kind = "auction", name = "Auktionshaus", items = items } end
    return out
end
OFFERS[LINEN], OFFERS[WOOL] = { { 1, 1 }, { 30, 50 }, { 40, 5000 } }, { { 50, 500 } }
local function frame() return LW.Frame and LW.Frame() end
local function open() STUB.fire("AUCTION_HOUSE_SHOW") settle() end
local function close() STUB.fire("AUCTION_HOUSE_CLOSED") settle() end

-- off by default: the auction house alone brings no window
open()
assert(not (frame() and frame():IsShown()) and not TR.Visit(), "off by default")
-- switched on while it is open it comes, and goes with the auction house
NS.Set("prof.ahLevel", true)
settle()
local f = frame()
assert(f and f:IsShown() and TR.Visit() == SKILL and not TR.Active(), "without a tour and without the profession window")
assert(f.name:GetText() == "Das fehlt dir noch" and #TR.Auction().items == 2 and f.act:GetText() == "Preise holen", f.act:GetText())
assert(not f.skip:IsShown() and not f.quit:IsShown() and f.shop:IsShown() and not f.switch:IsShown() and not f.amount:IsShown())
assert(target == nil, "the arrow stays")
close()
assert(not f:IsShown() and not TR.Visit())
-- closed by its x it stays away for this visit only
open()
assert(f:IsShown())
f.CloseButton:Click()
settle()
assert(not f:IsShown())
close()
open()
assert(f:IsShown(), "the next visit")
-- closed there, it still comes with the profession window
f.CloseButton:Click()
settle()
local skill = Pr.OpenSkill
Pr.OpenSkill = function() return SKILL end
STUB.fire("TRADE_SKILL_SHOW")
settle()
assert(f:IsShown() and f.name:GetText() ~= "Das fehlt dir noch", "beside the profession window")
STUB.fire("TRADE_SKILL_CLOSE")
settle()
assert(not f:IsShown(), "still closed at the auction house")
Pr.OpenSkill = skill
close()
open()

-- the prices, then the amount: all that is missing at first
f.act:Click()
settle()
answer()
local step, edit = f.amount.step, f.amount.step.edit
assert(f.act:GetText():find("90x Leinenstoff", 1, true) and f.amount:IsShown() and step.current == 90 and has(f.amount.of:GetText(), "von 90"), f.act:GetText())
-- the arrow, and never above what is missing or below one
step.plus:Click()
settle()
assert(step.current == 90)
step.minus:Click()
settle()
assert(step.current == 89 and has(f.act:GetText(), "89x Leinenstoff") and has(f.rows[1].sub:GetText(), "davon 89"), f.act:GetText())
-- typed: the button follows at once, before the field is left
local function type_(text)
    edit:SetFocus()
    edit:GetScript("OnEditFocusGained")(edit)
    edit:SetText(text)
    edit:GetScript("OnTextChanged")(edit, true)
    settle()
end
type_("30")
-- (the bait of one piece at a copper does not make the others look dear)
local sum = 1 + 29 * 30
assert(has(f.act:GetText(), ("30x Leinenstoff für %s kaufen"):format(Pr.Money(sum))), f.act:GetText())
assert(edit:GetText() == "30" and edit:HasFocus(), "a redraw leaves the field alone")
type_("")
assert(has(f.act:GetText(), "30x"), "an empty field changes nothing")
type_("99")
assert(has(f.act:GetText(), "90x"), "no more than is missing")
type_("30")
edit.before = "90"
edit:GetScript("OnEscapePressed")(edit)
settle()
assert(has(f.act:GetText(), "90x") and step.current == 90 and not edit:HasFocus(), "Escape takes it back: " .. f.act:GetText())
-- the button as drawn before the number was typed buys nothing
local before = LW.StateNow().action
B.Want(LINEN, 30, 90)
assert(not B.Buy(before) and #started == 0, "not what the button said")
settle()

-- exactly that is bought, and the rest comes after the others
f.act:Click()
assert(#started == 1 and started[1][1] == LINEN and started[1][2] == 30, tostring(started[1] and started[1][2]))
settle()
assert(not f.amount:IsShown(), "nothing to choose while it buys")
STUB.fire("COMMODITY_PRICE_UPDATED", 29, sum)
assert(#confirmed == 1 and confirmed[1][2] == 30)
STUB.fire("COMMODITY_PURCHASED", LINEN, 30)
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
settle()
assert(TR.Mail(LINEN) == 30 and TR.Auction().items[1].missing == 60, "the rest is still missing")
assert(has(f.act:GetText(), "20x Grober Faden") and step.current == 20, "the next material: " .. f.act:GetText())
f.act:Click()
STUB.fire("COMMODITY_PRICE_UPDATED", 50, 1000)
STUB.fire("COMMODITY_PURCHASED", WOOL, 20)
STUB.fire("COMMODITY_PURCHASE_SUCCEEDED")
settle()
f.act:Click()
settle()
answer()
assert(has(f.act:GetText(), "60x Leinenstoff"), "then the rest, all of it: " .. f.act:GetText())
-- a purchase that failed keeps the amount; the Shift-click on the row takes it too
B.Want(LINEN, 10, 60)
settle()
assert(B.ItemState(LINEN, 60).buy.n == 10)
f.act:Click()
STUB.fire("COMMODITY_PURCHASE_FAILED")
settle()
f.act:Click()
settle()
answer()
assert(has(f.act:GetText(), "10x Leinenstoff"), f.act:GetText())
-- a tour begun from here takes over, with the same field; ended, the window is the auction house's again
f.shop:Click()
settle()
assert(TR.Active() == SKILL and not TR.Visit() and f.quit:IsShown() and has(f.act:GetText(), "10x Leinenstoff") and f.amount:IsShown(), f.act:GetText())
f.quit:Click()
settle()
assert(not TR.Active() and TR.Visit() == SKILL and f:IsShown() and not f.quit:IsShown())
-- the amount goes with the auction house; nothing missing: no window
close()
open()
f.act:Click()
settle()
answer()
assert(has(f.act:GetText(), "60x Leinenstoff"), f.act:GetText())
missing = 0
settle()
assert(not f:IsShown() and not TR.Visit(), "all there")
close()

-- two professions: the first that lacks something, the other by the link; one that lacks nothing is passed over
local levelling = R.Levelling
local get, lacks = R.Get, { [SKILL] = 90, [333] = 0, [171] = 40 }
R.Levelling = function() return { 333, SKILL, 171 } end
R.Get = function() return get(SKILL, false, true) end
Pr.Rank = function(skill) if lacks[skill] then return rank, max end end
local asking
local slices = NS.Slices.Run
NS.Slices.Run = function(name, id, ...)
    if name == "profvisit" then asking = id end
    return slices(name, id, ...)
end
TR.Work = function()
    local n = lacks[asking]
    return { stops = n > 0 and { { key = "auction", kind = "auction", name = "Auktionshaus", items = { { item = LINEN, missing = n } } } } or {} }
end
open()
assert(TR.Visit() == SKILL and f:IsShown() and f.switch:IsShown() and TR.Auction().items[1].missing == 90, tostring(TR.Visit()))
f.switch:Click()
settle()
assert(TR.Visit() == 171 and TR.Auction().items[1].missing == 40, tostring(TR.Visit()))
f.switch:Click()
settle()
assert(TR.Visit() == SKILL)
-- three of them: each has its turn, whatever stands first in the list
lacks[333] = 20
close()
open()
local seen, turns = {}, 0
for _ = 1, 3 do
    if not seen[TR.Visit()] then seen[TR.Visit()], turns = true, turns + 1 end
    f.switch:Click()
    settle()
    local first = TR.Visit()
    R.Levelling = function()
        local out = { first }
        for _, s in ipairs({ 333, SKILL, 171 }) do if s ~= first then out[#out + 1] = s end end
        return out
    end
end
assert(turns == 3, "a third never comes")
R.Levelling = function() return { 333, SKILL, 171 } end
lacks[333] = 0
while TR.Visit() ~= SKILL do f.switch:Click() settle() end
lacks[SKILL] = 0
settle()
assert(TR.Visit() == 171 and not f.switch:IsShown(), "the one that is done is passed over")
NS.Set("prof.ahLevel", false)
settle()
assert(not f:IsShown(), "switched off")
close()
R.Levelling = levelling
print("ah amount ok")
