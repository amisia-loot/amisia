-- The own auctions of each character (F-401, D-308, docs/specs/2026-12-29-charaktere-auktionen-ruf.md): read whenever the client names them
-- (OWNED_AUCTIONS_UPDATED). Amisia asks for them itself once after the auction house opened and once more LIM.again seconds after the last one was put up or
-- cancelled, only while the client is free, the module Berufe is not looking for prices or buying and the player is not looking at his own auctions (the client
-- asks itself there, and every answer drops his selection). It never posts, bids, buys or cancels.
-- Kept as e.ah = "end:item:count:copper,..." (copper: the buyout, else the bid; 0 unknown), e.ahAt = when.
local ADDON, ns = ...
ns.Load(function()
local C = ns.Chars
local Kit = C.Kit

local LIM = {
    max = 100,        -- auctions kept
    ended = 20,       -- of them sold or run out since the mailbox was last open
    first = 1,        -- seconds after the auction house opened
    again = 3,        -- seconds after the last change
}
-- the end of the span the client names without exact seconds (Enum.AuctionHouseTimeLeftBand: short, medium, long, very long)
local BAND = { [0] = 1800, 7200, 43200, 172800 }

local open, want, due = false, false, 0
local ids = {}   -- [the client's number of an auction] = its part of e.ah, from the last reading

local function api(key) return type(_G.C_AuctionHouse) == "table" and _G.C_AuctionHouse[key] or nil end

-- The active auctions into the played character's entry; sold ones and those that ran out since its mailbox was last open stay as ended. False when the client does not answer.
function C.ReadAuctions()
    if Kit.combat() then return false end
    local n = Kit.askNumber(api("GetNumOwnedAuctions"))
    if not n then return false end
    -- nothing, but the client says there is more to come: no answer yet
    if n == 0 and select(2, Kit.ask(api("HasFullOwnedAuctionResults"))) == false then return false end
    local t, rows, sold, numbers = math.floor(time()), {}, {}, {}
    for i = 1, n do
        local ok, a = Kit.ask(api("GetOwnedAuctionInfo"), i)
        if not ok or type(a) ~= "table" then return false end
        local key = type(a.itemKey) == "table" and a.itemKey or {}
        local item, count = tonumber(ns.Plain(key.itemID)), tonumber(ns.Plain(a.quantity))
        local left = tonumber(ns.Plain(a.timeLeftSeconds)) or BAND[tonumber(ns.Plain(a.timeLeft)) or -1]
        local status = tonumber(ns.Plain(a.status))
        if not item or not count or not status then return false end
        local copper = math.max(0, math.floor(tonumber(ns.Plain(a.buyoutAmount)) or tonumber(ns.Plain(a.bidAmount)) or 0))
        if item > 0 and count > 0 and status ~= 0 then
            sold[#sold + 1] = { t, item, math.floor(count), copper }
        elseif item > 0 and count > 0 and left then
            local row = { t + math.max(1, math.floor(left)), item, math.floor(count), copper }
            rows[#rows + 1] = row
            local id = tonumber(ns.Plain(a.auctionID))
            if id then numbers[id] = row end
        end
    end
    local e = Kit.entry()
    if not e then return false end
    local _, ended = C.Auctions(e, t)
    for _, s in ipairs(sold) do
        -- the client names a sold one again until its gold is sent
        local known = false
        for _, x in ipairs(ended) do
            if not x.seen and x[2] == s[2] and x[3] == s[3] and x[4] == s[4] then
                x.seen, known = true, true
                break
            end
        end
        if not known then
            s.seen = true
            ended[#ended + 1] = s
        end
    end
    table.sort(rows, function(x, y)
        if x[1] ~= y[1] then return x[1] < y[1] end
        return x[2] < y[2]
    end)
    local out = {}
    local function part(x) return ("%.0f:%.0f:%.0f:%.0f"):format(x[1], x[2], x[3], x[4]) end
    local function put(x) out[#out + 1] = part(x) end
    for i = math.max(1, #ended - LIM.ended + 1), #ended do put(ended[i]) end
    for i = 1, math.min(#rows, LIM.max - #out) do put(rows[i]) end
    e.ah, e.ahAt = table.concat(out, ","), t
    ids = {}
    for id, row in pairs(numbers) do ids[id] = part(row) end
    Kit.changed()
    return true
end

-- A cancelled auction goes at once: the next reading may be a visit away, and its item comes back by mail. Without a known number nothing changes.
local function cancelled(id)
    id = tonumber(ns.Plain(id))
    local gone = id and ids[id]
    local e = gone and Kit.entry()
    if not e then return end
    ids[id] = nil
    local out = {}
    for x in (e.ah or ""):gmatch("[^,]+") do
        if x == gone then gone = nil else out[#out + 1] = x end
    end
    if gone then return end
    e.ah = table.concat(out, ",")
    Kit.changed()
end

-- The auctions of an entry: the running ones, then those that ended since its mailbox was last open (sold, or back in the mail), each { end, item, count, copper }.
function C.Auctions(e, t)
    local run, ended = {}, {}
    if type(e) ~= "table" or type(e.ah) ~= "string" then return run, ended end
    t = t or math.floor(time())
    for till, item, n, copper in e.ah:gmatch("(%d+):(%d+):(%d+):(%d+)") do
        till = tonumber(till)
        local x = { till, tonumber(item), tonumber(n), tonumber(copper) }
        if till > t then run[#run + 1] = x elseif till > (e.mailAt or 0) then ended[#ended + 1] = x end
    end
    return run, ended
end

-- Whether the player looks at his own auctions: the client keeps those fresh itself.
local function tabOpen()
    local f = _G.AuctionHouseFrame
    f = type(f) == "table" and f.AuctionsFrame
    return type(f) == "table" and type(f.IsVisible) == "function" and f:IsVisible() and true or false
end

local function tryAsk()
    if not open or not want or Kit.combat() then return end
    local ready, query = api("IsThrottledMessageSystemReady"), api("QueryOwnedAuctions")
    if type(query) ~= "function" or tabOpen() then want = false return end
    if type(ready) == "function" and select(2, Kit.ask(ready)) ~= true then return end
    local A = ns.AhPrices
    if A and A.Busy and A.Busy() then return end
    local B = ns.AhBuy
    if B and B.Buying and B.Buying() then return end   -- an error of this question would be taken for the purchase's
    want = false
    pcall(query, {})
end
local function askSoon(seconds)
    due = due + 1
    local mine = due
    C_Timer.After(seconds, function()
        if mine ~= due or not open then return end
        want = true
        tryAsk()
    end)
end

ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    open = true
    askSoon(LIM.first)
end)
ns.OnEvent("AUCTION_HOUSE_CLOSED", function() open, want = false, false end)
ns.OnEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function() if want then C_Timer.After(0, tryAsk) end end)
-- a price search or a purchase that ends (the module Berufe) leaves the client free
for _, name in ipairs({ "AH_PRICES", "AH_BUY" }) do
    ns.Listen(name, function() if want then C_Timer.After(0, tryAsk) end end)
end
ns.OnEvent("OWNED_AUCTIONS_UPDATED", function()
    want, due = false, due + 1
    C.ReadAuctions()
end)
ns.OnEvent("AUCTION_CANCELED", cancelled)
for _, event in ipairs({ "AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_CANCELED" }) do
    ns.OnEvent(event, function() if open then askSoon(LIM.again) end end)
end
end)
