-- The auction house's prices of profession materials (F-369, D-280): asked for with one search on the player's click, heard along when he searches
-- himself, kept per realm and faction. The route and the shopping list reckon with them where no vendor sells a thing. Amisia never buys, bids or
-- posts here, never reads the whole auction house, and nothing is sent.
-- AmisiaDB.prices = { ["<realm>|<A/H>"] = { [item] = { { day, copper }, ... } } }: the last price seen that day (0: not on offer), oldest first.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local Pr = ns.Prof
local A = {
    DAYS = 5,          -- days with a price kept per item
    OLD = 14,          -- days after which a price no longer counts
    KEYS = 100,        -- items one search of the client takes
    WAIT = 10,         -- seconds an answer may take
    SINGLE = 30,       -- items asked for one by one where the search for many does not answer
    SINGLE_WAIT = 3,   -- seconds each of them may take
}
ns.AhPrices = A

local open = false         -- the auction house is open
local stamp = 0            -- grows with every change of a price, so results that used them are worked out again
local job                  -- the running question: { items = { [id] = true }, list, many (one search for all), at (index), tries }

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end
local function api(name) return type(_G.C_AuctionHouse) == "table" and _G.C_AuctionHouse[name] or nil end
local function today() return math.floor((type(time) == "function" and time() or 0) / 86400) end

function A.On() return ns.Get("prof.ahPrices") ~= false end
function A.Open() return open end
function A.Busy() return job ~= nil end
function A.Stamp() return stamp end

local function store(create)
    if not AmisiaDB then return nil end
    local realm = ns.Plain(call(_G.GetRealmName))
    local side = ns.OwnFaction and ns.OwnFaction()
    if type(realm) ~= "string" or realm == "" or not side then return nil end
    if type(AmisiaDB.prices) ~= "table" then
        if not create then return nil end
        AmisiaDB.prices = {}
    end
    local key = realm .. "|" .. side
    if type(AmisiaDB.prices[key]) ~= "table" then
        if not create then return nil end
        AmisiaDB.prices[key] = {}
    end
    return AmisiaDB.prices[key]
end

-- Keeps a price per piece (0: not on offer) of today, of profession materials only.
function A.Note(item, copper)
    item, copper = tonumber(item), tonumber(copper)
    if not item or not copper or copper < 0 or copper ~= copper or copper >= 1e11 or not A.On() then return false end
    if #Pr.UsedIn(item) == 0 then return false end
    local s = store(true)
    if not s then return false end
    local list = type(s[item]) == "table" and s[item] or {}
    s[item] = list
    local last = list[#list]
    copper = math.floor(copper)
    if type(last) == "table" and last[1] == today() then
        if last[2] == copper then return true end
        -- sold out in the evening does not undo what it cost at noon
        if copper > 0 or last[2] == 0 then last[2] = copper else last[3] = 1 end
        if copper > 0 then last[3] = nil end
    else
        list[#list + 1] = { today(), copper }
        while #list > A.DAYS do table.remove(list, 1) end
    end
    stamp = stamp + 1
    return true
end

-- The last look at an item: copper (nil: never seen on offer), how many days ago, whether it was not on offer then; nil without a look.
function A.Last(item)
    local list = (store(false) or {})[tonumber(item) or 0]
    local last = type(list) == "table" and list[#list]
    if type(last) ~= "table" or not A.On() then return nil end
    local gone = last[2] == 0 or last[3] == 1
    for i = #list, 1, -1 do
        local e = list[i]
        if type(e) == "table" and (tonumber(e[2]) or 0) > 0 then return e[2], math.max(0, today() - e[1]), gone end
    end
    return nil, math.max(0, today() - last[1]), true
end

-- What to reckon with: the middle one of the kept days' prices (one bait offer changes nothing) and the age in days of the newest; nil without one
-- younger than A.OLD days or with the switch off.
function A.Price(item)
    if not A.On() then return nil end
    local list = (store(false) or {})[tonumber(item) or 0]
    if type(list) ~= "table" then return nil end
    local prices, newest = {}, nil
    for _, e in ipairs(list) do
        local age = type(e) == "table" and today() - (tonumber(e[1]) or 0)
        if age and age <= A.OLD and (tonumber(e[2]) or 0) > 0 then
            prices[#prices + 1] = e[2]
            newest = math.max(0, newest and math.min(newest, age) or age)
        end
    end
    if #prices == 0 then return nil end
    table.sort(prices)
    return prices[math.floor((#prices + 1) / 2)], newest
end

function A.AgeText(days)
    if not days or days <= 0 then return L["heute"] end
    if days == 1 then return L["gestern"] end
    return L["vor %d Tagen"]:format(days)
end

-- Asking
local function changed() ns.Fire("AH_PRICES") end

local function finish()
    job = nil
    changed()
end

local function key(item)
    local k = call(api("MakeItemKey"), item)
    return type(k) == "table" and k or { itemID = item, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
end
local function sorts()
    local order = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price
    return order and { { sortOrder = order, reverseSort = false } } or {}
end
local function ready()
    local f = api("IsThrottledMessageSystemReady")
    return f == nil or ns.Plain(call(f)) ~= false
end

local ask
-- Goes on when nothing came: once more, then one by one, then to the next.
local function watch(mine, seconds)
    local at, tries = mine.at, mine.tries
    C_Timer.After(seconds, function()
        if job ~= mine or mine.at ~= at or mine.tries ~= tries then return end
        if mine.waiting then return finish() end      -- the server does not take questions
        if mine.many then
            mine.many, mine.at, mine.tries = false, 1, 0
        else
            mine.at, mine.tries = mine.at + 1, 0
        end
        ask()
    end)
end

ask = function()
    local mine = job
    if not mine then return end
    if not open then return finish() end
    if mine.many and not api("SearchForItemKeys") then mine.many = false end
    if not mine.many and (mine.at > math.min(#mine.list, A.SINGLE) or not api("SendSearchQuery")) then return finish() end
    -- the client is busy: its event goes on (or the watch gives up)
    mine.waiting = not ready()
    if mine.waiting then return watch(mine, A.WAIT) end
    local ok
    if mine.many then
        local keys = {}
        for i = 1, math.min(#mine.list, A.KEYS) do keys[i] = key(mine.list[i]) end
        ok = pcall(api("SearchForItemKeys"), keys, sorts())
    else
        ok = pcall(api("SendSearchQuery"), key(mine.list[mine.at]), sorts(), false)
    end
    watch(mine, ok and (mine.many and A.WAIT or A.SINGLE_WAIT) or 0)
end

-- Asks for the prices of these items ({ id, ... }) with the player's click. false when the auction house is closed, a question runs or the switch is off.
function A.Fetch(items)
    if not open or job or not A.On() or #items == 0 then return false end
    job = { items = {}, list = {}, many = true, at = 1, tries = 0 }
    for _, id in ipairs(items) do
        if not job.items[id] and #job.list < A.KEYS then
            job.items[id] = true
            job.list[#job.list + 1] = id
        end
    end
    ask()
    changed()
    return true
end

-- Shows one item in the client's own list; the player buys there. false when the client is busy.
function A.Search(item)
    if not open or job or not ready() then return false end
    if api("SearchForItemKeys") then return (pcall(api("SearchForItemKeys"), { key(item) }, sorts())) end
    return false
end

-- Hearing
local function browsed()
    local results = open and call(api("GetBrowseResults"))
    if type(results) ~= "table" then return end
    local best, mine, any = {}, job ~= nil and job.many and not job.waiting, false
    for _, r in ipairs(results) do
        local id = type(r) == "table" and type(r.itemKey) == "table" and tonumber(ns.Plain(r.itemKey.itemID))
        local price = id and tonumber(ns.Plain(r.minPrice))
        if id then
            any = true
            -- another search (the player's own) answered first: noted, but not the answer to ours
            if mine and not job.items[id] then mine = false end
            if price and price > 0 and (not best[id] or price < best[id]) then best[id] = price end
        end
    end
    for id, price in pairs(best) do A.Note(id, price) end
    if mine then
        -- a long answer comes in parts; what is missing at its end is not on offer
        if any and ns.Plain(call(api("HasFullBrowseResults"))) == false and api("RequestMoreBrowseResults") then
            job.tries = job.tries + 1
            pcall(api("RequestMoreBrowseResults"))
            return watch(job, A.WAIT)
        end
        for id in pairs(job.items) do if not best[id] then A.Note(id, 0) end end
        return finish()
    end
    if next(best) then changed() end
end

local function searched(id, price)
    id = tonumber(ns.Plain(id))
    if not id or not open then return end
    A.Note(id, price or 0)
    if job and not job.many and not job.waiting and job.list[job.at] == id then
        job.at, job.tries = job.at + 1, 0
        if job.at > math.min(#job.list, A.SINGLE) then return finish() end
        C_Timer.After(0, ask)
    end
    changed()
end

ns.OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", browsed)
ns.OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", browsed)
ns.OnEvent("COMMODITY_SEARCH_RESULTS_UPDATED", function(id)
    local r = open and call(api("GetCommoditySearchResultInfo"), id, 1)
    searched(id, type(r) == "table" and tonumber(ns.Plain(r.unitPrice)) or nil)
end)
ns.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", function(k)
    if type(k) ~= "table" then return end
    local r = open and call(api("GetItemSearchResultInfo"), k, 1)
    searched(k.itemID, type(r) == "table" and tonumber(ns.Plain(r.buyoutAmount)) or nil)
end)
ns.OnEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function() if job and job.waiting then ask() end end)
-- the client threw the question away: once more
ns.OnEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED", function()
    if not job or job.waiting or job.tries > 0 then return end
    job.tries, job.waiting = job.tries + 1, true
    watch(job, A.WAIT)
end)
ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    open = true
    changed()
end)
ns.OnEvent("AUCTION_HOUSE_CLOSED", function()
    open, job = false, nil
    changed()
end)
ns.Listen("SETTING", function(path) if path == "prof.ahPrices" then stamp = stamp + 1 end end)

-- Saved prices of odd shape or long out of date go at the login.
function A.Loaded(db)
    if type(db.prices) ~= "table" then return end
    for name, s in pairs(db.prices) do
        if type(s) ~= "table" then
            db.prices[name] = nil
        else
            for item, list in pairs(s) do
                local last = type(list) == "table" and list[#list]
                if type(item) ~= "number" or type(last) ~= "table" or type(last[1]) ~= "number" or today() - last[1] > 60 then s[item] = nil end
            end
        end
    end
end

-- The tooltip's line for an item, nil without a price younger than A.OLD days. Only materials have a kept price: no lazy data is asked for.
function A.TipLine(item)
    local copper, days, gone = A.Last(item)
    if not copper or days > A.OLD then return nil end
    local text = L["Auktionshaus: %s je Stück (%s)"]:format(Pr.Money(copper), A.AgeText(days))
    return gone and text .. L[", zuletzt nicht im Angebot"] or text
end

local hooked = false
ns.OnEvent("ADDON_LOADED", function(name)
    if name ~= ns.ADDON or hooked then return end
    hooked = true
    if AmisiaDB then A.Loaded(AmisiaDB) end
    if not ns.OnItemTooltip then return end
    ns.OnItemTooltip("ahprice", function(tip, _, id)
        local text = ns.Get("prof.ahTooltip") and A.TipLine(id)
        if not text then return false end
        tip:AddLine(text, 0.56, 0.53, 0.64)
        return true
    end)
end)
end)
