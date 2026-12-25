-- What the own character still needs materials for (F-368, D-279): the crafting list, the next step of a route opened this session, guild orders
-- whose material one brings, and the crates and writs in the bags. The item tooltip names it, the merchant's window (UI/MerchantList.lua) buys
-- what is missing. Saved are only the crafts for taken orders; nothing is sent.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local Pr, Route = ns.Prof, ns.ProfRoute
local N = {
    KEEP = 2,           -- seconds a result is kept while nothing tells of a change (guild orders)
    CALLS = 40,         -- purchase calls one click makes at most
    GAP = 0.2,          -- seconds between them
    SETTLE = 20,        -- seconds without a change after which goods on their way are given up
    REFUSED = 2,        -- the same after the client said why it does not go (bags full, no money, sold out)
    MADE_DAYS = 30,     -- how long the crafts for an order are remembered
    ASK = 10000,        -- copper from which a purchase asks first
}
ns.ProfNeeds = N

local cache

local function drop() cache = nil end
ns.Listen("PROF_LISTS_CHANGED", drop)
ns.Listen("PROF_CHANGED", drop)
local taken                 -- [spell] = true of the orders the player took; nil: to be looked up again
ns.Listen("GUILD_ORDERS", function()
    cache, taken = nil, nil
    N.Forget()
end)
ns.OnEvent("BAG_UPDATE_DELAYED", drop)
ns.Listen("SETTING", drop)
ns.Listen("PROF_TOUR", drop)

local function fighting() return type(InCombatLockdown) == "function" and ns.Plain(InCombatLockdown()) == true end

-- What the own character crafted for the orders it took: AmisiaDB.prof.lists[<character>].made = { ["sender|id"] = { crafts, epoch } }; that part of an
-- order no longer asks for material.
local function made(create) return Pr.OrdersMade(create) end
local function orderKey(o) return tostring(o.sender) .. "|" .. tostring(o.id) end
local function epoch() return type(time) == "function" and time() or 0 end
local function madeOf(o)
    local e = (made(false) or {})[orderKey(o)]
    return type(e) == "table" and tonumber(e[1]) or 0
end

-- The crates (kind 1) and writs (3) one has on oneself: { { item, kind } }; asks only the bags, not the lazy data.
local function carried()
    local out = {}
    for item, kind in pairs(type(ns.PROF_FAVOR_ITEMS) == "table" and ns.PROF_FAVOR_ITEMS or {}) do
        if (kind == 1 or kind == 3) and Pr.Count(item) > 0 then out[#out + 1] = { item = item, kind = kind } end
    end
    table.sort(out, function(a, b) return a.item < b.item end)
    return out
end

-- The guild orders whose material the own character brings: taken by oneself with "vom Hersteller", as far as it is not crafted yet, and own open ones
-- with "bringe ich mit" (once somebody took it, it may be handed over already: nobody can tell).
local function orders()
    local out = {}
    local GO = ns.GuildOrders
    if not GO or ns.Get("orders.on") == false then return out end
    for _, o in ipairs((GO.Others())) do
        if o.state == "T" and GO.IsMine(o.by) then
            -- whoever brings the material: the next crafts of it are the order's, not the own list's
            local n = (o.n or 1) - madeOf(o)
            if n > 0 then out[#out + 1] = { who = o.sender, spell = o.spell, n = n, key = orderKey(o), theirs = o.mats ~= "H" } end
        end
    end
    for _, o in ipairs(GO.Mine()) do
        if o.mats == "B" and o.state == "O" then out[#out + 1] = { own = true, spell = o.spell, n = o.n } end
    end
    return out
end

-- Drops the crafts remembered for orders that are no longer the player's (given back, done, taken by another) or MADE_DAYS old. An order nobody has
-- told of yet this session stays.
function N.Forget()
    local m = made(false)
    if not m or not next(m) then return end
    local GO = ns.GuildOrders
    local forMe, rest = {}, {}
    if GO then forMe, rest = GO.Others() end
    for _, list in ipairs({ forMe, rest }) do
        for _, o in ipairs(list) do if not (o.state == "T" and GO.IsMine(o.by)) then m[orderKey(o)] = nil end end
    end
    for key, e in pairs(m) do
        if type(e) ~= "table" or epoch() - (tonumber(e[2]) or 0) > N.MADE_DAYS * 86400 then m[key] = nil end
    end
end

-- A craft of the own character: it serves an order he took first, else the crafting list, which counts down.
ns.OnEvent("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
    if ns.Plain(unit) ~= "player" then return end
    spell = tonumber(ns.Plain(spell))
    if not spell then return end
    -- every spell of a fight comes by here: only a look into two small tables
    if not taken then
        taken = {}
        for _, o in ipairs(orders()) do if o.key then taken[o.spell] = true end end
    end
    if taken[spell] then
        for _, o in ipairs(orders()) do
            if o.key and o.spell == spell then
                local m = made(true)
                if m then
                    local e = type(m[o.key]) == "table" and m[o.key] or { 0 }
                    m[o.key] = { (tonumber(e[1]) or 0) + 1, epoch() }
                end
                taken = nil
                return ns.Fire("PROF_LISTS_CHANGED")
            end
        end
    end
    Pr.QueueMade(spell)
end)

local function build()
    local map, any = {}, false
    local function add(item, n, entry)
        if not n or n <= 0 then return end
        local e = map[item]
        if not e then
            e = { need = 0, uses = {}, fills = {} }
            map[item] = e
        end
        any = true
        entry.n = n
        if entry.fill then
            e.fills[#e.fills + 1] = entry
        else
            e.need = e.need + n
            e.uses[#e.uses + 1] = entry
        end
    end
    local bags, open = carried(), {}
    for _, o in ipairs(orders()) do if not o.theirs then open[#open + 1] = o end end
    local routes = Route.Opened()
    local listed = Pr.HasQueue()
    if not listed and #bags == 0 and #open == 0 and #routes == 0 then return map, false end
    -- the reagents stand in the lazy data: never built in a fight (D-28)
    if not ns.DataLoaded("PROFESSIONS") and fighting() then return nil end
    if listed then
        for item, n in pairs((Pr.QueueNeeds())) do add(item, n, { kind = "list" }) end
    end
    for _, r in ipairs(routes) do
        -- on a shopping tour (F-377) all of its part of the way, else the next step
        for item, n in pairs(ns.ProfTour and ns.ProfTour.NeedFor(r.skill) or r.need) do add(item, math.ceil(n - 1e-6), { kind = "route", skill = r.skill }) end
    end
    for _, o in ipairs(open) do
        for _, g in ipairs(Pr.Reagents(o.spell) or {}) do add(g[1], g[2] * (o.n or 1), { kind = "order", who = o.who, own = o.own }) end
    end
    local PF = ns.ProfFavor
    for _, b in ipairs(PF and bags or {}) do
        if b.kind == 1 then
            local c = PF.Crate(b.item)
            -- a bundle that is complete stays named, or it would be sold; the others no longer matter then
            for _, x in ipairs(c and c.bundles or {}) do
                if x.enough or not c.full then add(x.item, x.n, { kind = "crate", item = b.item, fill = true }) end
            end
        elseif not fighting() then   -- the writs' index is built at its first use
            local w = PF.Writ(b.item)
            if w and w.item then add(w.item, w.n, { kind = "writ", item = b.item, fill = true }) end
        end
    end
    return map, any
end

-- { [item] = { need = pieces, uses = { { kind = "list"/"route"/"order", n, skill, who, own } }, fills = { { kind = "crate"/"writ", n, item } } } }; {}
-- while a fight keeps the data from being built.
function N.Map()
    local now = GetTime and GetTime() or 0
    if cache and now >= cache.at and now - cache.at < N.KEEP then return cache.map end
    local map = build()
    if not map then return {} end
    cache = { at = now, map = map }
    return map
end

-- What stands for an item: { need, have, missing, uses, fills }, or nil when nothing needs it.
function N.Of(item)
    local e = N.Map()[tonumber(item) or 0]
    if not e then return nil end
    local have = Route.Have(tonumber(item))
    return { need = e.need, have = have, missing = math.max(0, e.need - have), uses = e.uses, fills = e.fills }
end

-- "Herstellliste 10 · Route Schneiderei 14 · Auftrag von Vulo 4"
function N.UsesText(uses)
    local out = {}
    for _, u in ipairs(uses) do
        local what
        if u.kind == "list" then
            what = L["Herstellliste"]
        elseif u.kind == "route" then
            what = L["Route %s"]:format(Pr.Name(u.skill))
        elseif u.own then
            what = L["dein Gildenauftrag"]
        else
            what = L["Auftrag von %s"]:format(tostring(u.who))
        end
        out[#out + 1] = what .. " " .. u.n
    end
    return table.concat(out, " · ")
end

-- The tooltip's lines: { { text, enough } }, nil for an item nothing needs.
function N.Lines(item)
    local e = N.Of(item)
    if not e then return nil end
    local out = {}
    if e.need > 0 then
        local bags = tonumber(ns.Plain(C_Item.GetItemCount and C_Item.GetItemCount(tonumber(item), false))) or e.have
        out[#out + 1] = { L["Du brauchst %d, hast %d"]:format(e.need, e.have) .. (bags < e.have and L[" (mit Bank)"] or ""), e.missing == 0 }
        out[#out + 1] = { "  " .. N.UsesText(e.uses) }
    end
    for _, f in ipairs(e.fills) do
        local name = ns.ItemName(f.item)
        out[#out + 1] = { (f.kind == "crate" and L["%d füllen: %s"] or L["%d verlangt: %s"]):format(f.n, name), e.have >= f.n }
    end
    return out
end

-- The merchant
local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g, h end
end

-- Slot i: { index, item, price (one purchase), batch (its pieces), left (purchases in stock, nil: any number), other (asks more than gold),
-- shut (not for sale to this character) }, or nil. The stock is read as pieces: read as purchases a pack would promise more than there is.
local function slot(i)
    local id = tonumber(ns.Plain((call(_G.GetMerchantItemID, i)))) or ns.ItemID(ns.Plain((call(_G.GetMerchantItemLink, i))))
    if not id then return nil end
    local api = _G.C_MerchantFrame
    local info = type(api) == "table" and call(api.GetItemInfo, i)
    local price, batch, left, other, able
    if type(info) == "table" then
        price, batch, left = ns.Plain(info.price), ns.Plain(info.stackCount), ns.Plain(info.numAvailable)
        other, able = ns.Plain(info.hasExtendedCost), ns.Plain(info.isPurchasable)
    else
        local _, _, p, n, avail, buyable, _, ext = call(_G.GetMerchantItemInfo, i)
        price, batch, left, able, other = ns.Plain(p), ns.Plain(n), ns.Plain(avail), ns.Plain(buyable), ns.Plain(ext)
    end
    price, batch, left = tonumber(price) or 0, math.max(1, tonumber(batch) or 1), tonumber(left)
    if left and left < 0 then left = nil end
    return { index = i, item = id, price = price, batch = batch, other = other == true, shut = able == false or (price <= 0 and other ~= true),
        left = left and (left > 0 and math.max(1, math.floor(left / batch)) or 0) }
end

-- What is missing and could be bought at the auction house, dearest gap first: { { item, missing, uses, price (nil: never seen), days, gone (not on offer at
-- the last look, look days ago), vendor (a vendor sells it for this) } }; bound things are left out, what a vendor sells no dearer stands last.
function N.Auction()
    local out, A = {}, ns.AhPrices
    for item, e in pairs(N.Map()) do
        local missing = e.need > 0 and math.max(0, e.need - Route.Have(item) - N.Coming(item)) or 0
        if missing > 0 and not (type(ns.PROF_BOP) == "table" and ns.PROF_BOP[item]) then
            local price, days, gone, look = A.Last(item)
            local vendor = Route.Price(item)
            out[#out + 1] = { item = item, missing = missing, uses = e.uses, price = price, days = days, gone = gone, look = look, vendor = vendor,
                shop = vendor ~= nil and (not price or vendor <= price) }
        end
    end
    table.sort(out, function(a, b)
        if a.shop ~= b.shop then return b.shop end
        local x, y = a.gone and 0 or (a.price or 0) * a.missing, b.gone and 0 or (b.price or 0) * b.missing
        if x ~= y then return x > y end
        return a.item < b.item
    end)
    return out
end

-- What was bought and is still on its way: coming[item] = { left (pieces), have (the count last seen), at (the last change) }. It counts as held,
-- so nothing is bought twice, whatever the server's delay, a second click or another merchant; without a change for N.SETTLE seconds
-- (bags full, refused) it is given up.
local coming = {}
local function now() return GetTime and GetTime() or 0 end
function N.Coming(item)
    local c = coming[item]
    local mail = ns.ProfTour and ns.ProfTour.Mail(item) or 0   -- bought at the auction house, not in the bags yet
    if not c then return mail end
    local have = Route.Have(item)
    if have ~= c.have then
        if have > c.have then c.left = c.left - (have - c.have) end
        c.have, c.at = have, now()
    end
    if c.left <= 0 or now() - c.at > (c.refused and N.REFUSED or N.SETTLE) then
        coming[item] = nil
        return mail
    end
    return c.left + mail
end
-- The client says why a purchase does not go: the run ends, and what was asked for last will not come. Only right after a purchase (the same words
-- come from other things too), and only that item: earlier ones may just be late.
local last                  -- { item, at } of the last call
ns.OnEvent("UI_ERROR_MESSAGE", function(_, text)
    text = ns.Plain(text)
    if not last or now() - last.at > N.REFUSED or type(text) ~= "string" then return end
    for _, name in ipairs({ "ERR_INV_FULL", "ERR_NOT_ENOUGH_MONEY", "ERR_VENDOR_SOLD_OUT", "ERR_ITEM_MAX_COUNT", "ERR_VENDOR_TOO_FAR" }) do
        if text == _G[name] then
            N.Refused(last.item)
            N.Stop()
            local c = coming[last.item]
            if c then c.refused, c.at = true, now() end
            last = nil
            return
        end
    end
end)
local function ordered(item, n)
    local left = N.Coming(item) - (ns.ProfTour and ns.ProfTour.Mail(item) or 0)
    coming[item] = { left = left + n, have = Route.Have(item), at = now() }
    last = { item = item, at = now() }
end

-- What the open merchant sells of the missing things, by need: { slot's fields, missing, coming, uses, times (purchases that cover it) }. The same item
-- twice: the one for gold, then the cheaper piece. A thing all of which is on its way stays with missing 0.
function N.Merchant()
    local best, map = {}, N.Map()
    local count = tonumber(ns.Plain((call(_G.GetMerchantNumItems)))) or 0
    local function ways(s) return (s.shut and 2 or 0) + (s.other and 1 or 0) end
    for i = 1, math.min(count, 300) do
        local s = slot(i)
        if s and map[s.item] and map[s.item].need > 0 then
            local old = best[s.item]
            if not old or ways(s) < ways(old) or (ways(s) == ways(old) and s.price / s.batch < old.price / old.batch) then best[s.item] = s end
        end
    end
    local out = {}
    for item, s in pairs(best) do
        local e = N.Of(item)
        s.coming = N.Coming(item)
        s.missing, s.uses = math.max(0, e.missing - s.coming), e.uses
        s.times = math.ceil(s.missing / s.batch)
        if s.left then s.times = math.min(s.times, s.left) end
        if s.missing > 0 or s.coming > 0 then out[#out + 1] = s end
    end
    table.sort(out, function(a, b)
        if ways(a) ~= ways(b) then return ways(a) < ways(b) end
        if a.missing ~= b.missing then return a.missing > b.missing end
        return a.item < b.item
    end)
    return out
end

-- What a click on these rows buys with the money (default the own), one call after the other, at most N.CALLS: { steps = { { index, item, price,
-- batch, times } }, cost, pieces = { [item] = n }, kinds }. The window names exactly this, and N.Run buys exactly this. Goods in packs go pack by
-- pack and without a number: the client has counted a number as pieces and as packs.
function N.Plan(rows, money)
    money = money or tonumber(ns.Plain((call(_G.GetMoney)))) or 0
    local plan = { steps = {}, cost = 0, pieces = {}, kinds = 0 }
    for _, s in ipairs(rows) do
        if not s.other and not s.shut and s.price > 0 then
            local most = s.batch > 1 and 1 or math.max(1, tonumber(ns.Plain((call(_G.GetMerchantItemMaxStack, s.index)))) or 1)
            local todo = math.min(s.times, math.floor((money - plan.cost) / s.price))
            local any = false
            while todo > 0 and #plan.steps < N.CALLS do
                local k = math.min(most, todo)
                plan.steps[#plan.steps + 1] = { index = s.index, item = s.item, price = s.price, batch = s.batch, times = k }
                plan.cost, todo, any = plan.cost + k * s.price, todo - k, true
                plan.pieces[s.item] = (plan.pieces[s.item] or 0) + k * s.batch
            end
            if any then plan.kinds = plan.kinds + 1 end
        end
    end
    return plan
end

local running
-- The client refused the last call: it is none of what was bought.
function N.Refused(item)
    local x = running and running.last
    if not x or x.item ~= item then return end
    local left = (running.got[item] or 0) - x.times * x.batch
    running.got[item], running.cost, running.last = left > 0 and left or nil, running.cost - x.times * x.price, nil
end
function N.Running() return running ~= nil end
function N.Stop()
    local was = running
    running = nil
    if was and was.done then was.done(was.got, was.cost) end
end

-- Buys a plan after the player's click, one call every N.GAP seconds. Before each the slot must still hold the item at the price and in the pack
-- the player saw, else it ends there; what is no longer missing (the list cleared, looted meanwhile) is left out. done() when it is over; N.Stop() (the
-- merchant or the window closes, the switch, an error of the client) ends it at once.
-- alive (optional): asked before each call; false ends it (the shopping tour was ended meanwhile).
function N.Run(plan, done, alive)
    if running or type(_G.BuyMerchantItem) ~= "function" or #plan.steps == 0 then return false end
    local mine, at = { done = done, got = {}, cost = 0 }, 0
    running = mine
    local function step()
        if running ~= mine then return end
        if alive and not alive() then return N.Stop() end
        local x
        repeat
            at = at + 1
            x = plan.steps[at]
            local e = x and N.Of(x.item)
        until not x or (e and e.missing - N.Coming(x.item) > 0)
        local s = x and slot(x.index)
        if not s or s.item ~= x.item or s.price ~= x.price or s.batch ~= x.batch or s.other or s.shut or s.left == 0 then
            return N.Stop()
        end
        ordered(x.item, x.times * x.batch)
        mine.got[x.item], mine.cost = (mine.got[x.item] or 0) + x.times * x.batch, mine.cost + x.times * x.price
        mine.last = x
        if x.batch > 1 then _G.BuyMerchantItem(x.index) else _G.BuyMerchantItem(x.index, x.times) end
        C_Timer.After(N.GAP, step)
    end
    step()
    return true
end

local GREY, GREEN, ORANGE = { 0.56, 0.53, 0.64 }, { 0.25, 0.75, 0.25 }, { 1, 0.5, 0.25 }
local hooked = false
ns.OnEvent("ADDON_LOADED", function(name)
    if name ~= ns.ADDON or hooked or not ns.OnItemTooltip then return end
    hooked = true
    ns.OnItemTooltip("needs", function(tip, _, id)
        if not ns.Get("prof.needTooltip") then return false end
        local lines = N.Lines(id)
        if not lines then return false end
        for _, l in ipairs(lines) do
            local c = l[2] == nil and GREY or l[2] and GREEN or ORANGE
            tip:AddLine(l[1], c[1], c[2], c[3])
        end
        return true
    end)
end)
end)
