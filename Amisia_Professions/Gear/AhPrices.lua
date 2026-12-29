-- The auction house's prices of profession materials (F-369, D-280): asked for with one search on the player's click, heard along when he searches
-- himself, kept per realm and faction. The route and the shopping list reckon with them where no vendor sells a thing. This file never buys, bids or
-- posts, never reads the whole auction house, and nothing is sent. (Buying on the shopping tour, a click per material: Gear/AhBuy.lua, F-411.)
-- For a whole profession (F-377, D-286) it asks everything its way could use, in batches of KEYS, then the offers of the chosen way's materials one by one:
-- what the needed amount costs a piece, not the cheapest offer alone.
-- AmisiaDB.prices = { ["<realm>|<A/H>"] = { [item] = { { day, copper, gone, unit, pieces }, ... } } }: the last price seen that day (0: not on offer), oldest first;
-- gone 1: sold out later that day; unit: what a piece costs on average for the needed amount, of which so many pieces were on offer. Materials and tradable recipes.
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
    BULK = 30,         -- materials whose offers are read for the needed amount (the client allows 100 such searches a minute)
    BULK_ALL = 60,     -- of these searches in one run for a profession, over all ways it looks at
    BULK_DAYS = 1,     -- days what an amount costs counts before the plain price again
    MORE = 3,          -- times further offers are asked for where the first answer holds too few
    OFFERS = 500,      -- offers read of one material
    RECIPE_OLD = 2,    -- days a recipe's price counts: often there is a single offer
    SOON = 4,          -- seconds a click on "Suchen" waits for a busy client; later it would replace what the player looks at by then
    SURE = 2,          -- seconds a full answer that lacks some items waits for a better one: it may be another search's
}
ns.AhPrices = A

local open = false         -- the auction house is open
local stamp = 0            -- grows with every change of a price, so results that used them are worked out again
local job                  -- the running question: { items = { [id] = true }, list, many (one search for all), at (index), dropped, waiting, serial }
local prof                 -- the skill line A.FetchProf works for
local result               -- what its last run gave: { skill, total, save, failed }, until the auction house closes
local wanted, wantedTill   -- the item "Suchen" was clicked for while the client was busy, and until when that still holds

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end
local function api(name) return type(_G.C_AuctionHouse) == "table" and _G.C_AuctionHouse[name] or nil end
local function today() return math.floor((type(time) == "function" and time() or 0) / 86400) end

function A.On() return ns.Get("prof.ahPrices") ~= false end
function A.Open() return open end
function A.Busy() return job ~= nil or prof ~= nil end
function A.Prof() return prof end
function A.Result() return result end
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
    if #Pr.UsedIn(item) == 0 and not ns.ProfRoute.Tradable(item) then return false end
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
        -- one cheaper offer says nothing about an amount; a dearer one says that the cheap ones are gone
        if last[4] and copper > last[4] then last[4], last[5] = nil, nil end
        if copper > 0 then last[3] = nil end
    else
        list[#list + 1] = { today(), copper }
        while #list > A.DAYS do table.remove(list, 1) end
    end
    stamp = stamp + 1
    return true
end

-- The last look at an item: copper (nil: never seen on offer) and its age in days, whether it was not on offer at the last look, the age of that
-- look; nil without a look.
function A.Last(item)
    local list = (store(false) or {})[tonumber(item) or 0]
    local last = type(list) == "table" and list[#list]
    if type(last) ~= "table" or not A.On() then return nil end
    local gone = last[2] == 0 or last[3] == 1
    local look = math.max(0, today() - last[1])
    for i = #list, 1, -1 do
        if list[i][2] > 0 then return list[i][2], math.max(0, today() - list[i][1]), gone, look end
    end
    return nil, nil, true, look
end

-- What a vendor pays for a piece: nobody sells below it, such an offer is bait or a slip. nil while the data is not loaded.
local function floorOf(item)
    local d = ns.DataLoaded("PROFESSIONS") and ns.Data("PROFESSIONS")
    return d and d.S and tonumber(d.S[item]) or 0
end

-- What to reckon with: the middle one of the kept days' prices (of two the dearer: one bait offer changes nothing) and the age in days of the newest;
-- nil without one younger than A.OLD days or with the switch off.
function A.Price(item)
    if not A.On() then return nil end
    item = tonumber(item) or 0
    local list = (store(false) or {})[item]
    if type(list) ~= "table" then return nil end
    -- what the needed amount costs, read lately, says more than any day's cheapest offer
    local since = 0   -- the dearest cheapest offer seen after it
    for i = #list, 1, -1 do
        local e = list[i]
        if today() - e[1] > A.BULK_DAYS then break end
        if e[4] and e[4] >= floorOf(item) and since <= e[4] then return e[4], math.max(0, today() - e[1]), e[5] end
        since = math.max(since, e[2])
    end
    local prices, newest, least = {}, nil, floorOf(item)
    for _, e in ipairs(list) do
        local age = math.max(0, today() - e[1])
        if age <= A.OLD and e[2] > 0 and e[2] >= least then
            prices[#prices + 1] = e[2]
            newest = newest and math.min(newest, age) or age
        end
    end
    if #prices == 0 then return nil end
    table.sort(prices)
    return prices[math.floor(#prices / 2) + 1], newest
end

-- How many pieces of a material were on offer at the last look for an amount; nil without one.
function A.OnOffer(item)
    local _, _, pieces = A.Price(item)
    return pieces
end

-- What a recipe item was offered for lately and the age of the look; nil when it was not on offer then, or the look is older than A.RECIPE_OLD days.
function A.RecipePrice(item)
    local copper, days, gone = A.Last(item)
    if not copper or gone or days > A.RECIPE_OLD then return nil end
    return copper, days
end

-- Keeps what a piece costs on average when pieces of them are bought (after A.Note of the same look).
local function noteBulk(item, unit, pieces)
    local s = store(false)
    local list = s and s[item]
    local last = type(list) == "table" and list[#list]
    if type(last) ~= "table" or last[1] ~= today() then return end
    unit = math.ceil(unit)
    if last[4] ~= unit or last[5] ~= pieces then stamp = stamp + 1 end
    last[4], last[5] = unit, pieces
end

function A.AgeText(days)
    if not days or days <= 0 then return L["heute"] end
    if days == 1 then return L["gestern"] end
    return L["vor %d Tagen"]:format(days)
end

-- Asking
local function changed() ns.Fire("AH_PRICES") end

-- A batch of a long question: { id, ... } asked for with one search.
local function load(mine, list)
    mine.items, mine.list, mine.many, mine.at, mine.found, mine.dropped, mine.waiting = {}, list, mine.want == nil, 1, nil, nil, nil
    mine.again, mine.more = nil, nil
    for _, id in ipairs(list) do mine.items[id] = true end
end

local ask
local function finish()
    local mine = job
    if mine and open and mine.queue and #mine.queue > 0 then
        mine.step = mine.step + 1
        load(mine, table.remove(mine.queue, 1))
        changed()
        return ask()
    end
    job = nil
    changed()
    if mine and mine.done then mine.done(open and not mine.failed) end
end
-- Nobody answers: the batches still waiting would only wait as long.
local function giveUp()
    if job then job.queue, job.failed = nil, true end
    finish()
end

-- How far the running question is: the part being asked and how many there are.
function A.Progress()
    if not job or not job.steps then return nil end
    return math.min(job.steps, job.step + (job.want and job.at - 1 or 0)), job.steps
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

-- Calls fn after some seconds unless the question went on, ended or another wait took its place.
local function later(mine, seconds, fn)
    mine.serial = (mine.serial or 0) + 1
    local serial = mine.serial
    C_Timer.After(seconds, function() if job == mine and mine.serial == serial then fn() end end)
end

-- The client is busy: its event goes on, and a look each second in case it does not tell; after A.WAIT it is given up.
local function hold(mine, seconds)
    mine.waiting = true
    later(mine, 1, function()
        if ready() then return ask() end
        if seconds <= 1 then return giveUp() end
        hold(mine, seconds - 1)
    end)
end

-- Nothing came: the search for many is asked item by item, of those the next.
local function onward(mine)
    if mine.many and mine.queue then return giveUp() end
    if mine.many then mine.many, mine.at = false, 1 else mine.at, mine.more = mine.at + 1, nil end
    ask()
end

ask = function()
    local mine = job
    if not mine then return end
    if not open then return finish() end
    if mine.many and not api("SearchForItemKeys") then mine.many = false end
    if not mine.many and (mine.at > math.min(#mine.list, mine.want and A.BULK or A.SINGLE) or not api("SendSearchQuery")) then return finish() end
    if not ready() then return hold(mine, A.WAIT) end
    mine.waiting = false
    local ok
    if mine.many then
        local keys = {}
        for i = 1, math.min(#mine.list, A.KEYS) do keys[i] = key(mine.list[i]) end
        ok = pcall(api("SearchForItemKeys"), keys, sorts())
    else
        ok = pcall(api("SendSearchQuery"), key(mine.list[mine.at]), sorts(), false)
    end
    later(mine, ok and (mine.many and A.WAIT or A.SINGLE_WAIT) or 0, function() onward(mine) end)
end

-- Asks for the prices of these items ({ id, ... }) with the player's click. false when the auction house is closed, a question runs or the switch is off.
function A.Fetch(items)
    if not open or job or not A.On() or #items == 0 then return false end
    job, wanted = { items = {}, list = {}, many = true, at = 1 }, nil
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

-- Asks for any number of items in batches, on the player's click: done(ok) when it is over (not when the auction house closed or nobody answered).
function A.FetchAll(items, done)
    if not open or job or not A.On() or #items == 0 then return false end
    local queue, seen = {}, {}
    for _, id in ipairs(items) do
        if not seen[id] then
            seen[id] = true
            if #queue == 0 or #queue[#queue] >= A.KEYS then queue[#queue + 1] = {} end
            table.insert(queue[#queue], id)
        end
    end
    wanted = nil
    job = { done = done, step = 1, steps = #queue, queue = queue }
    load(job, table.remove(queue, 1))
    ask()
    changed()
    return true
end

-- Reads the offers of materials for the amounts needed ({ { item, n }, ... }, at most A.BULK), one search each.
function A.FetchAmounts(needs, done)
    if not open or job or not A.On() or #needs == 0 then return false end
    local list, want = {}, {}
    for i, x in ipairs(needs) do
        if i > A.BULK then break end
        list[i], want[x[1]] = x[1], math.max(1, math.ceil(x[2]))
    end
    wanted = nil
    job = { done = done, step = 1, steps = #list, want = want }
    load(job, list)
    ask()
    changed()
    return true
end

-- Everything for one profession after one click (F-377): the prices of all its way could use, then the way they give, then what the amounts of that way
-- cost, then whether it beats the kept one (ProfRoute's R.Saving). A.Prof(): the skill line under work.
function A.FetchProf(skill)
    local R = ns.ProfRoute
    if not open or job or prof or not A.On() then return false end
    local items = R.Wanted(skill)
    if #items == 0 then return false end
    local saved = AmisiaDB.settings and AmisiaDB.settings.professions
    local vendor = type(saved) == "table" and saved.routeVendor and true or false
    local function compare(after)
        local fresh, kept
        local function work() fresh, kept = R.Compare(skill, vendor) end
        local function done()
            if prof ~= skill then return end
            after(fresh, kept)
        end
        if ns.Slices.Run("ahprof", skill, work, done, function() return prof == skill end) then done() end
    end
    local function over(fresh, kept, why)
        prof, result = nil, { skill = skill, failed = why or not fresh and "work" or nil, total = fresh and fresh.total, kept = kept and kept.total, short = {} }
        for _, x in ipairs(fresh and R.Amounts(fresh) or {}) do
            local pieces = A.OnOffer(x[1])
            if pieces and pieces < x[2] then table.insert(result.short, { item = x[1], n = pieces, need = x[2] }) end
        end
        changed()
    end
    -- the amounts of the new way and of the kept one; other prices may lead to another way, whose amounts are read in turn, until there is nothing new
    local read, left = {}, A.BULK_ALL
    local function round(fresh, kept)
        local needs = {}
        for _, way in ipairs({ fresh or false, kept or false }) do
            for _, x in ipairs(way and R.Amounts(way) or {}) do
                if #needs < math.min(A.BULK, left) and x[2] > (read[x[1]] or 0) * 1.5 then
                    read[x[1]] = x[2]
                    needs[#needs + 1] = x
                end
            end
        end
        left = left - #needs
        if not A.FetchAmounts(needs, function() compare(round) end) then over(fresh, kept) end
    end
    prof, result = skill, nil
    local ok = A.FetchAll(items, function(answered)
        if not answered or not open then return over(nil, nil, "answer") end
        compare(round)
    end)
    if not ok then prof = nil end
    return ok
end

-- Shows one item in the client's own list; the player buys there. Busy, it is shown as soon as the client takes a question. false when it cannot.
local function show()
    local item = wanted
    if item and GetTime() > wantedTill then wanted, item = nil, nil end
    if not item or not open or job or not ready() then return end
    wanted = nil
    pcall(api("SearchForItemKeys"), { key(item) }, sorts())
end
function A.Search(item)
    if not open or job or not api("SearchForItemKeys") then return false end
    wanted, wantedTill = tonumber(item), GetTime() + A.SOON
    show()
    -- in case the client does not tell that it is ready
    if wanted then for i = 1, A.SOON - 1 do C_Timer.After(i, show) end end
    return true
end

-- Whether the client shows its list of hits now: not while one item's purchase, the sell or the auctions tab is open (only looked at, never changed).
-- nil when that cannot be told.
function A.Listed()
    local f = _G.AuctionHouseFrame
    local list = type(f) == "table" and f.BrowseResultsFrame
    if type(list) ~= "table" or type(list.IsVisible) ~= "function" then return nil end
    return ns.Plain(list:IsVisible()) == true
end

-- Hearing
-- { [item] = the lowest price of its keys } of browse results, and whether one of them is none of ours.
local function cheapest(results)
    local best, foreign = {}, false
    for _, r in ipairs(results) do
        local id = type(r) == "table" and type(r.itemKey) == "table" and tonumber(ns.Plain(r.itemKey.itemID))
        local price = id and tonumber(ns.Plain(r.minPrice))
        if id then
            if job and not job.items[id] then foreign = true end
            if price and price > 0 and (not best[id] or price < best[id]) then best[id] = price end
        end
    end
    return best, foreign
end

local function browsed(added)
    if not open then return end
    local asked = job ~= nil and job.many and not job.waiting
    -- the parts of a long answer come alone; the whole is only read for a question of our own
    local results = not asked and type(added) == "table" and added or call(api("GetBrowseResults"))
    if type(results) ~= "table" then return end
    local best, foreign = cheapest(results)
    for id, price in pairs(best) do A.Note(id, price) end
    if not asked or foreign then
        if next(best) then changed() end
        return
    end
    -- every answer adds to what is found: a later one of another search takes nothing back
    local mine, all = job, true
    mine.found = mine.found or {}
    for id in pairs(best) do mine.found[id] = true end
    for id in pairs(mine.items) do if not mine.found[id] then all = false end end
    if all then return finish() end
    if next(best) and ns.Plain(call(api("HasFullBrowseResults"))) == false and api("RequestMoreBrowseResults") then
        later(mine, A.WAIT, function() onward(mine) end)
        pcall(api("RequestMoreBrowseResults"))
        return
    end
    -- some are missing: not on offer, or this is the answer to another search (the player's, the favourites'). A better one may follow.
    changed()
    later(mine, A.SURE, function()
        -- of a whole batch most are missing: rather another search's answer than an empty auction house, so it is asked once more
        local found = 0
        for _ in pairs(mine.found) do found = found + 1 end
        if mine.queue and not mine.again and found * 4 < #mine.list * 3 then
            mine.again = true
            return ask()
        end
        for id in pairs(mine.items) do if not mine.found[id] then A.Note(id, 0) end end
        finish()
    end)
end

local function searched(id, price)
    id = tonumber(ns.Plain(id))
    if not id or not open then return end
    if not (job and job.want and job.want[id] and price) then A.Note(id, price or 0) end
    if job and not job.many and not job.waiting and job.list[job.at] == id then
        local mine = job
        later(mine, 0, function() onward(mine) end)
    end
    changed()
end

-- What a piece costs on average when n pieces are bought from the offers on hand (cheapest first), and how many of them there are; nil without any.
-- Pieces nobody offers are reckoned with at the dearest offer: they will hardly be cheaper.
local function average(id, n)
    local offers = {}
    for i = 1, math.min(tonumber(ns.Plain(call(api("GetNumCommoditySearchResults"), id))) or 1, A.OFFERS) do
        local r = call(api("GetCommoditySearchResultInfo"), id, i)
        local price, count = type(r) == "table" and tonumber(ns.Plain(r.unitPrice)), type(r) == "table" and tonumber(ns.Plain(r.quantity))
        if price and price > 0 and count and count > 0 then offers[#offers + 1] = { price, count } end
    end
    table.sort(offers, function(a, b) return a[1] < b[1] end)
    local sum, got = 0, 0
    for _, o in ipairs(offers) do
        local k = math.min(o[2], n - got)
        sum, got = sum + k * o[1], got + k
        if got >= n then break end
    end
    if got == 0 then return nil end
    return (sum + (n - got) * offers[#offers][1]) / n, got
end

-- The lowest price over the rows of a result: the player may have sorted them otherwise, and an offer may have a bid only.
local ROWS = 100
local function lowest(count, row, id, field)
    local n = math.min(tonumber(ns.Plain(call(api(count), id))) or 1, ROWS)
    local best
    for i = 1, n do
        local r = call(api(row), id, i)
        local price = type(r) == "table" and tonumber(ns.Plain(r[field]))
        if price and price > 0 and (not best or price < best) then best = price end
    end
    return best
end

ns.OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() browsed() end)
ns.OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", browsed)
local function commodity(id)
    if not open then return end
    local item = tonumber(ns.Plain(id))
    local n = item and job and job.want and job.want[item]
    local low = lowest("GetNumCommoditySearchResults", "GetCommoditySearchResultInfo", id, "unitPrice")
    if n and low and A.Note(item, low) then
        local unit, got = average(id, n)
        if unit then noteBulk(item, unit, got) end
        -- too few on hand, but the client has not told all of them yet
        local mine = job
        if unit and got < n and mine.list[mine.at] == item and not mine.waiting and (mine.more or 0) < A.MORE
            and ns.Plain(call(api("HasFullCommoditySearchResults"), item)) == false and api("RequestMoreCommoditySearchResults") then
            mine.more = (mine.more or 0) + 1
            later(mine, A.SINGLE_WAIT, function() onward(mine) end)
            pcall(api("RequestMoreCommoditySearchResults"), item)
            return
        end
    end
    searched(id, low)
end
ns.OnEvent("COMMODITY_SEARCH_RESULTS_UPDATED", commodity)
ns.OnEvent("COMMODITY_SEARCH_RESULTS_ADDED", commodity)
ns.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", function(k)
    if not open or type(k) ~= "table" then return end
    local low = lowest("GetNumItemSearchResults", "GetItemSearchResultInfo", k, "buyoutAmount")
    -- asked for with an amount (a recipe of the tour's stop, F-411): searched() leaves such a price to the materials' reading
    local id = tonumber(ns.Plain(k.itemID))
    if low and id and job and job.want and job.want[id] then A.Note(id, low) end
    searched(k.itemID, low)
end)
ns.OnEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function()
    if job and job.waiting then ask() elseif wanted then show() end
end)
-- the client threw the question away: once more, as soon as it takes one
ns.OnEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED", function()
    if not job or job.waiting or job.dropped then return end
    job.dropped = true
    hold(job, A.WAIT)
end)
ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    open = true
    changed()
end)
ns.OnEvent("AUCTION_HOUSE_CLOSED", function()
    open, job, wanted, prof, result = false, nil, nil, nil, nil
    changed()
end)
ns.Listen("SETTING", function(path) if path == "prof.ahPrices" then stamp = stamp + 1 end end)

-- Saved prices of odd shape or long out of date go at the login: everything behind relies on { whole day, price from 0 } entries.
function A.Loaded(db)
    if type(db.prices) ~= "table" then
        db.prices = nil
        return
    end
    for name, s in pairs(db.prices) do
        if type(s) ~= "table" then
            db.prices[name] = nil
        else
            for item, list in pairs(s) do
                local good = {}
                for _, e in ipairs(type(list) == "table" and list or {}) do
                    if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" and e[2] >= 0 and today() - e[1] <= 60 then
                        local unit = type(e[4]) == "number" and e[4] > 0 and e[4] < 1e11 and type(e[5]) == "number" and e[5] > 0
                        good[#good + 1] = { e[1], e[2], e[3] == 1 and 1 or nil, unit and e[4] or nil, unit and e[5] or nil }
                    end
                end
                while #good > A.DAYS do table.remove(good, 1) end
                s[item] = type(item) == "number" and #good > 0 and good or nil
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
