-- What the own character still needs materials for (F-368, D-279): the crafting list, the next step of a route opened this session, guild orders
-- whose material one brings, and the crates and writs in the bags. The item tooltip names it, the merchant's window (UI/MerchantList.lua) buys
-- what is missing. Nothing is saved or sent.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local Pr, Route = ns.Prof, ns.ProfRoute
local N = {
    KEEP = 2,           -- seconds a result is kept while nothing tells of a change (guild orders)
    CALLS = 20,         -- purchases one click starts at most
    ASK = 10000,        -- copper from which "Alles kaufen" asks first
}
ns.ProfNeeds = N

local cache

local function drop() cache = nil end
ns.Listen("PROF_LISTS_CHANGED", drop)
ns.Listen("PROF_CHANGED", drop)
ns.OnEvent("BAG_UPDATE_DELAYED", drop)

-- The crates (kind 1) and writs (3) one has on oneself: { { item, kind } }; asks only the bags, not the lazy data.
local function carried()
    local out = {}
    for item, kind in pairs(type(ns.PROF_FAVOR_ITEMS) == "table" and ns.PROF_FAVOR_ITEMS or {}) do
        if (kind == 1 or kind == 3) and Pr.Count(item) > 0 then out[#out + 1] = { item = item, kind = kind } end
    end
    table.sort(out, function(a, b) return a.item < b.item end)
    return out
end

-- The guild orders whose material the own character brings: taken by oneself with "vom Hersteller", own ones with "bringe ich mit".
local function orders()
    local out = {}
    local GO = ns.GuildOrders
    if not GO or ns.Get("orders.on") == false then return out end
    for _, o in ipairs((GO.Others())) do
        if o.state == "T" and o.mats == "H" and GO.IsMine(o.by) then out[#out + 1] = { who = o.sender, spell = o.spell, n = o.n } end
    end
    for _, o in ipairs(GO.Mine()) do
        if o.mats == "B" and (o.state == "O" or o.state == "T") then out[#out + 1] = { own = true, spell = o.spell, n = o.n } end
    end
    return out
end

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
    local bags, open = carried(), orders()
    local routes = Route.Opened()
    local listed = Pr.HasQueue()
    if not listed and #bags == 0 and #open == 0 and #routes == 0 then return map, false end
    -- the reagents stand in the lazy data: never built in a fight (D-28)
    if not ns.DataLoaded("PROFESSIONS") and type(InCombatLockdown) == "function" and ns.Plain(InCombatLockdown()) == true then return nil end
    if listed then
        for item, n in pairs((Pr.QueueNeeds())) do add(item, n, { kind = "list" }) end
    end
    for _, r in ipairs(routes) do
        for item, n in pairs(r.need) do add(item, math.ceil(n - 1e-6), { kind = "route", skill = r.skill }) end
    end
    for _, o in ipairs(open) do
        for _, g in ipairs(Pr.Reagents(o.spell) or {}) do add(g[1], g[2] * (o.n or 1), { kind = "order", who = o.who, own = o.own }) end
    end
    local PF = ns.ProfFavor
    for _, b in ipairs(PF and bags or {}) do
        if b.kind == 1 then
            local c = PF.Crate(b.item)
            for _, x in ipairs(c and not c.full and c.bundles or {}) do add(x.item, x.n, { kind = "crate", item = b.item, fill = true }) end
        else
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
        out[#out + 1] = { L["Du brauchst %d, hast %d"]:format(e.need, e.have), e.missing == 0 }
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

-- Slot i: { item, price (one purchase), batch (its pieces), left (purchases in stock, nil: any number), other (asks more than gold) }, or nil.
local function slot(i)
    local id = ns.ItemID(ns.Plain((call(_G.GetMerchantItemLink, i))))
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
    return { item = id, price = price, batch = batch, left = left and left >= 0 and left or nil, other = other == true or price <= 0 or able == false }
end

-- What the open merchant sells of the missing things, by need: { { index, item, missing, uses, batch, price, other, times (purchases), n (pieces they
-- give), cost } }. The same item twice: the one for gold, then the cheaper piece. times 0: sold out.
function N.Merchant()
    local best = {}
    local count = tonumber(ns.Plain((call(_G.GetMerchantNumItems)))) or 0
    local map = N.Map()
    for i = 1, math.min(count, 300) do
        local s = slot(i)
        if s and map[s.item] and map[s.item].need > 0 then
            local old = best[s.item]
            if not old or (old.other and not s.other) or (old.other == s.other and s.price / s.batch < old.price / old.batch) then
                s.index = i
                best[s.item] = s
            end
        end
    end
    local out = {}
    for item, s in pairs(best) do
        local e = N.Of(item)
        if e.missing > 0 then
            s.missing, s.uses = e.missing, e.uses
            s.times = math.ceil(e.missing / s.batch)
            if s.left then s.times = math.min(s.times, s.left) end
            s.n, s.cost = s.times * s.batch, s.times * s.price
            out[#out + 1] = s
        end
    end
    table.sort(out, function(a, b)
        if a.other ~= b.other then return b.other end
        if a.missing ~= b.missing then return a.missing > b.missing end
        return a.item < b.item
    end)
    return out
end

-- Buys a row of N.Merchant (after the player's click): never for anything but gold, only while the slot still holds the item, as much as money
-- (copper, default the own) and CALLS allow. Goods in packs go pack by pack without a number: the client has counted a number as pieces and
-- as packs. Returns the pieces asked for, their cost and the calls used.
function N.Buy(row, money, calls)
    local s = row and slot(row.index)
    calls = calls or N.CALLS
    if not s or s.other or s.item ~= row.item or type(_G.BuyMerchantItem) ~= "function" then return 0, 0, 0 end
    money = money or tonumber(ns.Plain((call(_G.GetMoney)))) or 0
    local times = math.min(row.times, math.floor(money / s.price))
    if s.left then times = math.min(times, s.left) end
    local bought, used = 0, 0
    if s.batch > 1 then
        while bought < times and used < calls do
            _G.BuyMerchantItem(row.index)
            bought, used = bought + 1, used + 1
        end
    else
        local stack = math.max(1, tonumber(ns.Plain((call(_G.GetMerchantItemMaxStack, row.index)))) or 1)
        while bought < times and used < calls do
            local k = math.min(stack, times - bought)
            _G.BuyMerchantItem(row.index, k)
            bought, used = bought + k, used + 1
        end
    end
    return bought * s.batch, bought * s.price, used
end

-- Every row that costs gold, one after the other, while the money lasts: { [item] = pieces asked for }.
function N.BuyAll(rows)
    local money = tonumber(ns.Plain((call(_G.GetMoney)))) or 0
    local calls, out = N.CALLS, {}
    for _, row in ipairs(rows) do
        if not row.other and calls > 0 then
            local n, cost, used = N.Buy(row, money, calls)
            if n > 0 then out[row.item] = n end
            money, calls = money - cost, calls - used
        end
    end
    return out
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
