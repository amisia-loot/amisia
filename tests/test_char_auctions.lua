--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
STUB.ah = { list = {}, asked = 0, ready = true }
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.GetNumOwnedAuctions = function() return #STUB.ah.list end
C_AuctionHouse.GetOwnedAuctionInfo = function(i) return STUB.ah.list[i] end
C_AuctionHouse.IsThrottledMessageSystemReady = function() return STUB.ah.ready end
C_AuctionHouse.QueryOwnedAuctions = function(sorts) assert(type(sorts) == "table"); STUB.ah.asked = STUB.ah.asked + 1 end
local now = math.floor(time())
AmisiaDB = { chars = { v = 2, list = {
    ["Vulo Lager"] = { at = now, class = "WARRIOR", level = 10, realm = "Immerwacht", mailAt = now - 5000, ahAt = now - 9000,
        ah = (now + 3600) .. ":14047:20:5000," .. (now - 100) .. ":4306:5:0," .. (now - 6000) .. ":2589:5:0,kaputt,1:2:3" },
} } }
]]
-- The own auctions (F-401, D-308, Gear/CharAuctions.lua): what counts, when Amisia asks (once at the opening, once after the last change, never while the
-- client or the price search is busy or the auction house is closed), secret and missing answers, the owners index, the ended ones.
local C, I = NS.Chars, NS.CharItems
local ME = STUB.player
local function e() return AmisiaDB.chars.list[ME] end
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(8)
local function auction(item, n, left, more)
    local a = { itemKey = { itemID = item }, quantity = n, timeLeftSeconds = left, status = 0, buyoutAmount = 700 }
    for k, v in pairs(more or {}) do a[k] = v end
    return a
end

-- the saved text is checked, the running and the ended ones of another character
local lager = AmisiaDB.chars.list["Vulo Lager"]
assert(not lager.ah:find("kaputt", 1, true) and not lager.ah:find("1:2:3$"), lager.ah)
local run, ended = C.Auctions(lager)
assert(#run == 1 and run[1][2] == 14047 and #ended == 1 and ended[1][2] == 4306, "ended before the mailbox was open: gone")
local owners, sum = I.Owners(14047)
assert(sum == 20 and owners[1].ah == 20 and I.PlacesText(owners[1]) == "Auktionshaus 20", I.PlacesText(owners[1]))
assert(select(2, I.Owners(4306)) == 0, "an ended one is no longer owned")

-- the opening: one question after a moment
STUB.fire("AUCTION_HOUSE_SHOW")
assert(STUB.ah.asked == 0)
STUB.tick(1.5)
assert(STUB.ah.asked == 1)
STUB.ah.list = { auction(4306, 3, 7000), auction(2589, 40, nil, { timeLeft = 2, buyoutAmount = false, bidAmount = 90 }), auction(12360, 1, 600, { status = 1 }) }
STUB.fire("OWNED_AUCTIONS_UPDATED")
run = C.Auctions(e())
assert(#run == 2 and run[1][2] == 4306 and run[1][3] == 3 and run[1][4] == 700 and run[2][2] == 2589 and run[2][4] == 90, e().ah)
assert(math.abs(run[2][1] - time() - 43200) < 3, "the end of the client's span")
assert(select(2, I.Owners(12360)) == 0, "sold: no longer owned")
ended = select(2, C.Auctions(e()))
assert(#ended == 1 and ended[1][2] == 12360, "but ended until the mailbox was open")
STUB.tick(5)
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(#select(2, C.Auctions(e())) == 1, "the client names it again: once")
-- the played character's own lines: it lies in the auction house, so the tooltip speaks
assert(I.TipNames(4306)[ME])
STUB.tick(60)
assert(STUB.ah.asked == 1, "not again on its own")

-- several put up: one question after the last; a busy client is waited for
STUB.fire("AUCTION_HOUSE_AUCTION_CREATED", 1); STUB.tick(2)
STUB.fire("AUCTION_HOUSE_AUCTION_CREATED", 2); STUB.tick(2)
assert(STUB.ah.asked == 1)
STUB.ah.ready = false
STUB.tick(2)
assert(STUB.ah.asked == 1, "busy")
STUB.ah.ready = true
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY"); STUB.tick(0.1)
assert(STUB.ah.asked == 2)
STUB.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY"); STUB.tick(0.1)
assert(STUB.ah.asked == 2, "once")
-- the price search of the professions goes first
local busy = NS.AhPrices.Busy
NS.AhPrices.Busy = function() return true end
STUB.fire("AUCTION_CANCELED", 1); STUB.tick(4)
assert(STUB.ah.asked == 2)
NS.AhPrices.Busy = busy
NS.Fire("AH_PRICES"); STUB.tick(0.1)
assert(STUB.ah.asked == 3, "once the search has ended")
-- and so does a purchase
local buying = NS.AhBuy.Buying
assert(buying() == false)
NS.AhBuy.Buying = function() return true end
STUB.fire("AUCTION_CANCELED", 1); STUB.tick(4)
assert(STUB.ah.asked == 3, "not while a purchase waits for its answer")
NS.AhBuy.Buying = buying
NS.Fire("AH_BUY"); STUB.tick(0.1)
assert(STUB.ah.asked == 4, "once it is over")
STUB.ah.asked = 3
-- the client asks itself at a cancel, or the player looks at his auctions: Amisia does not
STUB.fire("AUCTION_CANCELED", 1); STUB.tick(1); STUB.fire("OWNED_AUCTIONS_UPDATED"); STUB.tick(5)
assert(STUB.ah.asked == 3)
AuctionHouseFrame = { AuctionsFrame = { IsVisible = function() return true end } }
STUB.fire("AUCTION_CANCELED", 1); STUB.tick(5)
assert(STUB.ah.asked == 3)
AuctionHouseFrame = nil
-- closed: a waiting question is dropped
STUB.fire("AUCTION_CANCELED", 1)
STUB.fire("AUCTION_HOUSE_CLOSED"); STUB.tick(5)
assert(STUB.ah.asked == 3)

-- a secret or missing answer keeps the old state; none at all is an answer
local before = e().ah
STUB.secret[4711] = true
STUB.ah.list = { auction(4711, 1, 60) }
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(e().ah == before)
STUB.ah.list = { auction(4306, 1, 60), false }
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(e().ah == before)
STUB.combat = true
STUB.ah.list = {}
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(e().ah == before)
STUB.combat = false
STUB.fire("OWNED_AUCTIONS_UPDATED")
run, ended = C.Auctions(e())
assert(#run == 0 and #ended == 1, "the sold one stays")
-- one that runs out stays as ended over the next reading, until the mailbox was open
STUB.ah.list = { auction(4306, 7, 50) }
STUB.fire("OWNED_AUCTIONS_UPDATED"); STUB.tick(60)
STUB.ah.list = {}
STUB.fire("OWNED_AUCTIONS_UPDATED")
run, ended = C.Auctions(e())
assert(#run == 0 and #ended == 2 and ended[2][3] == 7, e().ah)
STUB.tick(2)
e().mailAt = math.floor(time())
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(e().ah == "", "taken from the mail: " .. e().ah)
-- an empty list that is not whole yet is no answer
STUB.ah.list = { auction(4306, 7, 5000) }
STUB.fire("OWNED_AUCTIONS_UPDATED")
STUB.ah.list = {}
C_AuctionHouse.HasFullOwnedAuctionResults = function() return false end
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(#C.Auctions(e()) == 1)
C_AuctionHouse.HasFullOwnedAuctionResults = function() return true end
STUB.fire("OWNED_AUCTIONS_UPDATED")
assert(#C.Auctions(e()) == 0)
-- at most a hundred, the next to end stay
for i = 1, 130 do STUB.ah.list[i] = auction(4306, 1, 10000 - i) end
STUB.fire("OWNED_AUCTIONS_UPDATED")
run = C.Auctions(e())
assert(#run == 100 and run[1][1] <= time() + 9870)
print("char auctions ok")

-- a cancelled one goes at once, by the client's number of it: closed before the next reading, its item is not counted here and in the mail
STUB.ah.list = { auction(14047, 20, 5000, { auctionID = 71 }), auction(14047, 20, 5000, { auctionID = 72 }) }
STUB.fire("AUCTION_HOUSE_SHOW"); STUB.fire("OWNED_AUCTIONS_UPDATED")
STUB.fire("AUCTION_CANCELED", 99); STUB.fire("AUCTION_CANCELED")
assert(#C.Auctions(e()) == 2, "an unknown number changes nothing")
STUB.fire("AUCTION_CANCELED", 71); STUB.fire("AUCTION_CANCELED", 71); STUB.fire("AUCTION_HOUSE_CLOSED")
assert(#C.Auctions(e()) == 1 and select(2, I.Owners(14047)) == 40, "one of two alike, the other character's 20 beside it")
