-- Amisia profession route (F-137, docs/specs/2026-11-06-berufsroute.md): the cheapest way from the own rank to the top of a
-- crafting profession, step by step, with trainer visits, recipes to buy (switch "auch Händler") and a shopping list; plus the
-- reagents in the own characters' bags and banks (column "Twinks", F-159) and where a reagent comes from (menu "Woher?",
-- F-160, D-90). Pure local: nothing is sent; computed at most once per rank change, never in combat or the lockdown.
-- The way with the smallest expected cost from the first rank to the last wins (F-366, D-277: a shortest path over all ranks, no more the
-- cheapest recipe of each rank alone): the cost per skill point of every rank, plus the one-time costs whenever a recipe starts, plus SWITCH
-- per change; ties: a known recipe, then fewer reagents. What lies in the own bags and bank counts less (OWN), as far as it reaches. A recipe
-- that needs a station (R.Station: loom, tanning rack ...) only stands where no other gives a point. Cost of a craft (copper): vendor prices of the reagents (an estimate where no vendor sells:
-- what the profession or smelting makes it from, else sell price x EST_FACTOR, at least EST_MIN, EST_NONE without a price)
-- plus CRAFT_PENALTY, divided by the expected
-- points (orange 1, yellow/green (grey - rank) / (grey - yellow), grey 0). The costs shown are real vendor costs only.
-- Allowed: known recipes, those learned with the profession, trainer recipes up to the trainer limit (Prof.LearnRank), source-less
-- recipes only where no trainer list exists (Prof.PresumedTrainer), with the switch recipe items a vendor of the own faction
-- sells. Never a recipe with a cooldown. An intermediate of the same profession is crafted in the step too.
-- AmisiaDB.prof.bags = { [character] = { day, realm, faction, items = { [item] = bags + bank }, bank = { [item] = bank part },
-- track = { item, ... } } }: saved on logout, at the bank and throttled on BAG_UPDATE_DELAYED. track (reagents worth counting)
-- is refreshed whenever the profession data is built anyway; events count only that list and never build the data (D-28).
-- F-243 (D-176): a recipe step's sell value = expected crafts x products per craft x vendor price (PROFESSIONS.SP); out.sell is the sum.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Pr = ns.Prof

local R = {}
ns.ProfRoute = R

R.SKILLS = { [171] = true, [164] = true, [333] = true, [202] = true, [165] = true, [197] = true, [185] = true,
    [129] = true, [40] = true }
R.NO_TIERS = { [40] = true }
R.DEFAULT_CAPS = { 75, 150, 225, 300 }
R.TIER_NAMES = { L["Lehrling"], L["Geselle"], L["Experte"], L["Fachmann"] }

-- The cost measure (copper), tuned on real data (1.60.1.70790) so routes read like a levelling guide: mostly orange and yellow recipes, green for a few ranks, no hundreds of rare materials.
-- EST_FACTOR: a material no vendor sells is worth its sell price times this; EST_MIN: at least this per piece; EST_NONE: neither vendor nor sell price;
-- CRAFT_PENALTY: per craft (main and intermediates), so ten green crafts lose against five orange ones;
-- MIN_CHANCE: a recipe with a lower point chance (green close to grey) is no step: ranks no other recipe covers are a "gap".
-- SWITCH: a change of the recipe must save this much; OWN: an owned piece is worth what a vendor would pay for it, not nothing.
R.EST_FACTOR, R.EST_MIN, R.EST_NONE, R.CRAFT_PENALTY, R.MIN_CHANCE = 4, 20, 2000, 30, 0.25
R.GONE = 3                 -- times its estimate counts a material that was not on offer at a look of the last days
R.SWITCH, R.OWN, R.LOOKS = 100, 1 / R.EST_FACTOR, 12
R.FAR, R.VENDORS = 2, 6    -- FAR: times its price counts a material only vendors of the other continent sell (F-380); VENDORS: so many the data names at most

local ENCHANTING, MINING = 333, 186
local BAGS_CHARS, BAGS_ITEMS = 40, 1500
local EPS = 1e-9

local function data() return ns.Data("PROFESSIONS") end
local function num(s) return tonumber(s) or 0 end
local function plainCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    return ns.Plain(a), ns.Plain(b)
end

local myFaction = ns.OwnFaction

local function myRealm()
    local r = GetRealmName and plainCall(GetRealmName) or nil
    return type(r) == "string" and r ~= "" and r or nil
end

function R.Has(skill) return R.SKILLS[tonumber(skill) or 0] == true and Pr.Key(skill) ~= nil end

-- Vendor prices, estimates, learning costs, trainer limits
local priceCache = { data = nil, items = {}, recipes = {} }
local function freshPrices()
    if priceCache.data ~= data() then priceCache = { data = data(), items = {}, recipes = {} } end
end

-- V[item] read: the price and the vendors as NPCs ({ id, name, point, zone, faction }) of the own faction or neutral; strict: without a vendor there no price.
local function vendorLine(item, strict)
    local d = data()
    local s = d and d.V and d.V[item]
    if type(s) ~= "string" then return false end
    local price, list = s:match("^(%d+):?(.*)$")
    if not price then return false end
    local fac, vendors = myFaction(), {}
    for id in list:gmatch("%d+") do
        local npc = Pr.Npc(id)
        if npc and (npc.faction == "" or npc.faction == nil or not fac or npc.faction == fac) then vendors[#vendors + 1] = npc end
    end
    if strict and #vendors == 0 then return false end
    return { price = num(price), vendors = vendors }
end

local function cached(store, item, strict)
    item = tonumber(item)
    if not item then return nil end
    freshPrices()
    local hit = priceCache[store][item]
    if hit == nil then
        hit = vendorLine(item, strict)
        priceCache[store][item] = hit
    end
    if not hit then return nil end
    return hit.price, hit.vendors
end

-- The vendor price of one reagent in copper and its own-faction (or neutral) vendors; nil when no vendor sells it. Trade goods
-- are sold to both sides but the data knows the vendors of one side only: a price whose vendors are all of the other faction
-- (or an empty list) still counts, with no vendor to go to (shopping list: "Händler (Ort unbekannt)").
function R.Price(item) return cached("items", item, false) end

-- The same for a recipe item, strictly: recipe vendors are bound to their faction, and one nobody is known to sell has no price (the
-- client's BuyPrice stands at drops and holiday recipes too).
function R.RecipePrice(item) return cached("recipes", item, true) end

-- The place a recipe needs besides anvil, forge and fire (F-366): its name in the client's language, nil without one.
function R.Station(spell)
    local d = data()
    local focus = d and d.ST and d.ST[tonumber(spell)]
    if not focus then return nil end
    local names = d.STN and d.STN[focus]
    if type(names) ~= "string" then return "?" end
    local en, de = names:match("^([^|]*)|(.*)$")
    return (GetLocale and GetLocale() == "deDE" and de ~= "" and de) or en or names
end

function R.LearnCost(spell)
    local d = data()
    local c = tonumber(d and d.L and d.L[tonumber(spell)])
    if c then return c end
    local offer = Pr.TrainerOffer and Pr.TrainerOffer(spell)
    return offer and offer.cost or nil
end

function R.Cooldown(spell)
    local d = data()
    return d and d.CD and d.CD[tonumber(spell)] ~= nil or false
end

local makerIndex = { data = nil }
local function makersOf(skill)
    if makerIndex.data ~= data() then makerIndex = { data = data() } end
    local m = makerIndex[skill]
    if m then return m end
    m = {}
    for _, r in ipairs(Pr.Recipes(skill)) do
        if r.item > 0 and not R.Cooldown(r.spell) then
            m[r.item] = m[r.item] or {}
            table.insert(m[r.item], r)
        end
    end
    makerIndex[skill] = m
    return m
end

function R.SellPrice(item)
    local d = data()
    local v = d and d.SP and tonumber(d.SP[tonumber(item) or 0])
    return v and v > 0 and v or nil
end

-- What the auction house asked for a piece lately (F-369): copper and the age of the look in days; nil without one, or switched off.
function R.Market(item)
    local A = ns.AhPrices
    if A then return A.Price(item) end
end
-- Whether a recipe item can be traded and learned without a standing (F-377, PROFESSIONS.IT): the auction house may have it.
local tradeCache
function R.Tradable(item)
    local d = data()
    if not d or type(d.IT) ~= "string" then return false end
    if not tradeCache or tradeCache.data ~= d then
        tradeCache = { data = d, set = {} }
        for id in d.IT:gmatch("%d+") do tradeCache.set[num(id)] = true end
    end
    return tradeCache.set[tonumber(item) or 0] == true
end

-- What the way of a skill line could use from the auction house (F-377): the materials no vendor sells of every recipe that still gives points at the own rank, and
-- the tradable recipe items of those not known. { item, ... }, the materials first.
function R.Wanted(skill)
    local rank = Pr.Rank(skill) or 1
    local S = ns.ProfStatus
    local mats, items, seen = {}, {}, {}
    for _, r in ipairs(Pr.Recipes(skill)) do
        if r.grey > rank and not R.Cooldown(r.spell) and not (S and S.Later(r) == 1) then
            for _, g in ipairs(Pr.Reagents(r.spell) or {}) do
                if not seen[g[1]] then
                    seen[g[1]] = true
                    if not R.Price(g[1]) and not (type(ns.PROF_BOP) == "table" and ns.PROF_BOP[g[1]]) then mats[#mats + 1] = g[1] end
                end
            end
            if Pr.Known(r.spell, skill) ~= true then
                for _, id in ipairs(r.items) do
                    if not seen[id] and R.Tradable(id) then
                        seen[id] = true
                        items[#items + 1] = id
                    end
                end
            end
        end
    end
    table.sort(mats)
    table.sort(items)
    for _, id in ipairs(items) do mats[#mats + 1] = id end
    return mats
end

local function marketStamp() return ns.AhPrices and ns.AhPrices.Stamp() or 0 end

local function sellEstimate(item)
    local d, A = data(), ns.AhPrices
    local sell = d and d.S and tonumber(d.S[item])
    local out = R.Market(item) or sell and math.max(R.EST_MIN, sell * R.EST_FACTOR) or nil
    -- looked for lately and nobody offered it: an estimate alone must not lead the way to what cannot be bought
    local gone, look
    if A then gone, look = select(3, A.Last(item)) end
    if out and gone and look and look <= A.RECIPE_OLD then out = out * R.GONE end
    return out
end

-- The worth of one piece of a material for the cost measure (copper) and whether it is a vendor price: the vendor price; else the cheaper of what the route's profession or smelting makes it from and what the auction house asked lately, else its sell price x EST_FACTOR (at least EST_MIN); else EST_NONE.
local worthCache = { data = nil }
function R.Worth(item, skill, depth, seen)
    item = tonumber(item)
    local price = R.Price(item)
    if price then return price, true end
    if worthCache.data ~= data() or worthCache.stamp ~= marketStamp() then worthCache = { data = data(), stamp = marketStamp() } end
    local key = tostring(skill) .. ":" .. tostring(item)
    if worthCache[key] then return worthCache[key], false end
    depth, seen = depth or 0, seen or {}
    local out = sellEstimate(item)
    if depth < 4 and not seen[item] then
        seen[item] = true
        for _, sk in ipairs({ skill, MINING }) do
            for _, r in ipairs(sk and makersOf(sk)[item] or {}) do
                local reagents = Pr.Reagents(r.spell)
                if reagents and #reagents > 0 then
                    local sum = 0
                    for _, g in ipairs(reagents) do sum = sum + g[2] * (R.Worth(g[1], skill, depth + 1, seen)) end
                    local each = sum / math.max(1, r.count)
                    if not out or each < out then out = each end
                end
            end
        end
        seen[item] = nil
    end
    out = out or R.EST_NONE
    if depth == 0 then worthCache[key] = out end
    return out, false
end

-- What a material costs that the route does not make: the vendor price, else its sell estimate or smelting it; second value: whether nothing but
-- making it in the profession itself gives a worth (then the route makes it where it can).
-- me: the player's place, nil: unknown (then no vendor is far).
local function boughtWorth(item, skill, me)
    local price, vendors = R.Price(item)
    if price then
        -- a full list of vendors may only lack the near ones
        if me and me.cont and #vendors > 0 and #vendors < R.VENDORS then
            local near, distance = false, ns.Map and ns.Map.Distance
            for _, npc in ipairs(vendors) do near = near or not npc.point or distance == nil or distance(npc.point, me) ~= nil end
            if not near then price = price * R.FAR end
        end
        return price, false
    end
    local out = sellEstimate(item)
    if skill ~= MINING and #(makersOf(MINING)[item] or {}) > 0 then
        local smelted = R.Worth(item, MINING)
        out = out and math.min(out, smelted) or smelted
    end
    if out then return out, false end
    return math.max(R.EST_NONE, (R.Worth(item, skill))), true
end

-- The trainer limits of a skill line: { { cap, cost } } ascending (cost nil: unknown) and the top rank. From the data (T), else
-- 75/150/225/300 up to the highest trainer tier of the recipes; the own maximum above the last adds one more (Forever's
-- ranks go past 300 for some professions). A skill line without tiers (R.NO_TIERS) has none: the top is the own maximum, else 300.
function R.Caps(skill, max)
    max = tonumber(max) or 0
    if R.NO_TIERS[skill] then return {}, max > 0 and max or R.DEFAULT_CAPS[#R.DEFAULT_CAPS] end
    local d = data()
    local caps = {}
    for _, s in ipairs(d and d.T and d.T[skill] or {}) do
        local tier, cap, cost = tostring(s):match("^(%d+):(%d+):(%d+)$")
        if tier then caps[#caps + 1] = { tier = num(tier), cap = num(cap), cost = num(cost) } end
    end
    table.sort(caps, function(a, b) return a.cap < b.cap end)
    if #caps == 0 then
        local n = 0
        for _, r in ipairs(Pr.Recipes(skill)) do
            for _, tok in ipairs(r.src) do
                local t = tonumber(tok:match("^T(%d)$"))
                if t and t > n then n = t end
            end
        end
        if n == 0 then n = #R.DEFAULT_CAPS end
        for i = 1, math.min(n, #R.DEFAULT_CAPS) do caps[i] = { tier = i, cap = R.DEFAULT_CAPS[i] } end
    end
    if max > caps[#caps].cap then caps[#caps + 1] = { tier = #caps + 1, cap = max } end
    return caps, caps[#caps].cap
end

-- Recipes
-- The chance of a skill point at a rank: orange 1, yellow and green (grey - rank) / (grey - yellow), grey 0.
function R.Chance(r, rank)
    if r.grey <= 0 or rank >= r.grey then return 0 end
    if rank < r.yellow then return 1 end
    local span = r.grey - r.yellow
    if span <= 0 then return 0 end
    return (r.grey - rank) / span
end

-- The trainer tier a recipe needs (0: learned with the profession or no tier), or nil when no trainer teaches it. A specialisation's recipe (S) is no trainer recipe; one without any source only where the skill line has no trainer list (Pr.PresumedTrainer).
local function trainerTier(r)
    local tier, path
    for _, tok in ipairs(r.src) do
        if tok == "A" then return 0 end
        if tok == "S" then path = true end
        local t = tok:match("^T(%d)$")
        if t then
            t = num(t)
            tier = tier and math.min(tier, t) or t
        end
    end
    -- its trainer teaches it only to those on that path
    if path and not tier and not (ns.ProfStatus and ns.ProfStatus.PathKnown(r.spell)) then return nil end
    if not tier and (Pr.HasTrainer(r) or Pr.PresumedTrainer(r)) then return 0 end
    return tier
end

local function isAuto(r)
    for _, tok in ipairs(r.src) do if tok == "A" then return true end end
    return false
end

-- A recipe a vendor of the own faction sells as a recipe item without a reputation: { item, price, vendors, rank }, or nil.
local function vendorRecipe(r)
    for _, id in ipairs(r.items) do
        local ri = Pr.RecipeItem(id)
        if ri and (ri.faction or 0) == 0 then
            local price, vendors = R.RecipePrice(id)
            -- a vendor who also asks for tokens is no plain purchase: the route would name only the gold
            local plain = {}
            for _, npc in ipairs(vendors or {}) do
                if not (ns.ProfStatus and ns.ProfStatus.Cost(id, npc.id)) then plain[#plain + 1] = npc end
            end
            if price and (#plain > 0 or #(vendors or {}) == 0) then
                return { item = id, price = price, vendors = plain, rank = ri.rank or 0 }
            end
        end
    end
    return nil
end

-- How a recipe no trainer teaches is had (F-377): the recipe item in one's own bags or bank (nothing to pay), else the cheaper of a vendor (vendor) and the
-- auction house as it was looked at lately (market). keep: the kept plan has it already, so a sold out offer or an old look is still reckoned with (gone): the plan
-- never changes by itself (D-277). A vendor who sells it no dearer than the auction house is named with either switch. { item, price, vendors, rank, market, age,
-- gone, own (true, or "mail": bought and not fetched yet) }, or nil.
local function recipeWay(r, vendor, market, keep)
    if ns.ProfStatus and ns.ProfStatus.PathKnown(r.spell) == false then return nil end
    local best = vendor and vendorRecipe(r) or nil
    for _, id in ipairs(r.items) do
        local ri = Pr.RecipeItem(id)
        if ri and (ri.faction or 0) == 0 then
            if Pr.Count(id) > 0 then return { item = id, price = 0, vendors = {}, rank = ri.rank or 0, own = true } end
            if ns.ProfTour and ns.ProfTour.Mail(id) > 0 then return { item = id, price = 0, vendors = {}, rank = ri.rank or 0, own = "mail" } end
            if market and ns.AhPrices and R.Tradable(id) then
                local price, age = ns.AhPrices.RecipePrice(id)
                local gone
                if not price and keep then
                    price, age = ns.AhPrices.Last(id)
                    gone = price ~= nil or nil
                end
                local shop = price and not vendor and vendorRecipe(r)
                if shop and shop.price <= price then
                    best = shop
                elseif price and (not best or price < best.price) then
                    best = { item = id, price = price, vendors = {}, rank = ri.rank or 0, market = true, age = age, gone = gone }
                end
            end
        end
    end
    return best
end

-- Prepares the recipes of a skill line for the route: each with reagents (parts: item, n, price or nil, worth), known, the tier it needs, the rank it can be learned from, and the one-time cost. Left out: recipes nobody can plan (drops, favor, reputation, other faction, specialisation, no source where the trainer list is known), cooldown recipes, and recipes without reagent data (the second value holds those).
local function prepare(skill, o)
    local list, noReagents = {}, {}
    local S = ns.ProfStatus
    local me = ns.Map and ns.Map.PlayerPosition and ns.Map.PlayerPosition() or nil
    for _, r in ipairs(Pr.Recipes(skill)) do
        if not R.Cooldown(r.spell) and not (o.skip and o.skip[r.spell]) and not (S and S.Later(r) == 1) then
            local known = o.known(r) or isAuto(r)
            local tier = trainerTier(r)
            local buy = (not known and tier == nil) and recipeWay(r, o.vendor, o.market, o.keep and o.keep[r.spell]) or nil
            if known or tier or buy then
                local reagents = Pr.Reagents(r.spell)
                if not reagents or #reagents == 0 then
                    noReagents[#noReagents + 1] = r
                else
                    local e = { r = r, known = known, tier = (not known) and tier or nil, buy = buy, parts = {},
                        station = R.Station(r.spell), guess = not known and S and S.Later(r) or nil,   -- nobody has seen it: like a station
                        presumed = not known and not buy and Pr.PresumedTrainer(r) or nil,
                        learn = known and 1 or (buy and buy.rank > 0 and buy.rank) or Pr.LearnRank(r),
                        learnCost = (not known and tier and R.LearnCost(r.spell)) or 0 }
                    e.oneTime = e.learnCost + (buy and buy.price or 0)
                    local sum = 0
                    for _, g in ipairs(reagents) do
                        local price = R.Price(g[1])
                        local worth, only = boughtWorth(g[1], skill, me)
                        local p = { item = g[1], n = g[2], price = price, worth = worth, only = only }
                        if not price then p.market, p.marketAge = R.Market(g[1]) end
                        e.parts[#e.parts + 1] = p
                        sum = sum + p.n * p.worth
                    end
                    e.unit = sum / math.max(1, r.count)
                    list[#list + 1] = e
                end
            end
        end
    end
    local makers = {}
    for _, e in ipairs(list) do
        if e.r.item > 0 and not e.station and not e.guess then
            local m = makers[e.r.item] or {}
            makers[e.r.item] = m
            if e.known then table.insert(m, 1, e) else m[#m + 1] = e end
        end
    end
    for _, e in ipairs(list) do
        for _, p in ipairs(e.parts) do
            local m = makers[p.item]
            if m then
                local own = {}
                for _, x in ipairs(m) do if x ~= e then own[#own + 1] = x end end
                if #own > 0 then p.makers = own end
            end
        end
    end
    return list, noReagents
end

-- The route
local function usable(e, rank, tier)
    return rank >= e.learn and (not e.tier or e.tier <= tier)
end

-- One craft of e at a rank: the expected points (pts), the cost measure per point (pp, without one-time costs), the real vendor copper, the
-- pieces without a vendor price, the intermediate used ({ e, k = crafts per main craft, part }) and its one-time cost still to pay (preOnce).
-- share(item, rank): the part of a material the own bags cover (0 to 1); those pieces count OWN of their worth, and an intermediate the
-- bags cover whole is not crafted.
-- want: nil decides whether the intermediate is made; in a kept plan the spell that makes it, false for none (another price or stock changes the
-- costs, not the plan). latent: where nothing else is made, the maker that joins once the bags
-- no longer cover the intermediate.
local function none() return 0 end
local function evaluate(e, rank, tier, share, want)
    local r = e.r
    local ch = R.Chance(r, rank)
    if ch <= 0 or not usable(e, rank, tier) then return nil end
    if ch < R.MIN_CHANCE then return nil, "low" end
    share = share or none
    local pts, crafts, unpriced, priced, worth, pre, preOnce, latent = ch, 1, 0, 0, 0, nil, 0, nil
    -- a piece made here, its own materials at what they are worth to the player
    local function made(m)
        local sum = 0
        for _, q in ipairs(m.parts) do
            local own = share(q.item, rank)
            sum = sum + q.n * q.worth * (1 - own + own * R.OWN)
        end
        return sum / math.max(1, m.r.count)
    end
    local function add(p, n)
        local own = share(p.item, rank)
        worth = worth + n * p.worth * (1 - own + own * R.OWN)
        local price = p.price or p.market
        if price then priced = priced + n * price else unpriced = unpriced + n end
    end
    for _, p in ipairs(e.parts) do
        local maker
        -- one intermediate per recipe: the first reagent without a price the profession makes here, when making it costs no more than getting it otherwise (bolts yes, leather from leather no)
        if not pre and not p.price and want ~= false then
            for _, m in ipairs(p.makers or {}) do
                local yes
                if want then yes = m.r.spell == want else yes = p.only or made(m) <= p.worth * 1.05 + 1 end
                if yes and usable(m, rank, tier) then
                    maker = m
                    break
                end
            end
            -- held whole it needs no craft: the next part may have its own maker
            if maker and share(p.item, rank) >= 1 then latent, maker = latent or maker, nil end
        end
        if maker then
            local k = p.n / math.max(1, maker.r.count)
            pts = pts + k * R.Chance(maker.r, rank)
            crafts = crafts + k
            for _, q in ipairs(maker.parts) do add(q, k * q.n) end
            preOnce = maker.oneTime
            pre = { e = maker, k = k, part = p }
        else
            add(p, p.n)
        end
    end
    return { e = e, pts = pts, pp = (worth + R.CRAFT_PENALTY * crafts) / pts, unpriced = unpriced,
        priced = priced, worth = worth, pre = pre, preOnce = preOnce, latent = not pre and latent or nil }
end

-- The cheapest way over the ranks start .. top - 1: { [rank] = the evaluation to use } and { [rank] = "low"/"none" } where nothing gives a point.
-- tierAt(rank): the trainer tier one has there. A shortest path: at each rank a recipe either goes on or starts after the best way so far (its
-- one-time cost and SWITCH on top); a change of the intermediate pays the new one's. Recipes with a station or that nobody has seen (guess) only join where no other can.
-- hold: the spell of the recipe the player is at: going on with it is no change. paid: { [e] = rank } the
-- recipes whose one-time cost is paid already behind that rank (see cheapest below). nil when list.stop() says so (a fight began between two slices).
local function path(list, start, top, tierAt, share, hold, paid)
    table.sort(list, function(a, b)
        if a.known ~= b.known then return a.known end
        if #a.parts ~= #b.parts then return #a.parts < #b.parts end
        return a.r.spell < b.r.spell
    end)
    local pick, why = {}, {}
    local costs, best, bestE = {}, 0, nil      -- the cheapest way that ends with recipe e at the rank before; the best of them
    for _, e in ipairs(list) do
        if hold and e.r.spell == hold then costs[e], bestE = { cost = 0 }, e end
    end
    local trail = {}                            -- [rank] = { [e] = { evaluation, went on (true) or came from recipe } }
    for rank = start, top - 1 do
        ns.Pause()
        if list.stop and list.stop() then return nil end
        local tier, now, low = tierAt(rank), {}, false
        local nCost, nBest, nBestE = {}, nil, nil
        for pass = 1, 2 do
            for _, e in ipairs(list) do
                if (e.station ~= nil or e.guess ~= nil) == (pass == 2) and rank < e.r.grey then
                    local v, w = evaluate(e, rank, tier, share)
                    if w == "low" then low = true end
                    if v then
                        local preE = v.pre and v.pre.e or nil
                        if paid and preE and paid[preE] and paid[preE] < rank then v.preOnce = 0 end
                        local once = (paid and paid[e] and paid[e] < rank) and 0 or e.oneTime
                        local from = best + (bestE and R.SWITCH or 0) + once + v.preOnce
                        local prev, stay = costs[e], false
                        if prev then
                            local on = prev.cost + ((preE and preE ~= prev.pre) and v.preOnce or 0)
                            if on <= from then from, stay = on, true end
                        end
                        local c = from + v.pp
                        nCost[e] = { cost = c, pre = preE or (stay and prev.pre) or nil }
                        now[e] = { v, stay and e or bestE }
                        if not nBest or c < nBest - 1e-9 then nBest, nBestE = c, e end
                    end
                end
            end
            if nBest then break end
        end
        if nBest then
            trail[rank] = now
            costs, best, bestE = nCost, nBest, nBestE
        else
            -- a gap: every way goes on behind it
            why[rank] = low and "low" or "none"
        end
    end
    local e = bestE
    for rank = top - 1, start, -1 do
        local t = trail[rank]
        if t and e then
            pick[rank] = t[e][1]
            e = t[e][2]
        end
    end
    return pick, why
end

-- What a way really costs in the same measure, each one-time cost once.
local function wayCost(pick, start, top)
    local sum, paid, last = 0, {}, nil
    for rank = start, top - 1 do
        local v = pick[rank]
        if v then
            sum = sum + v.pp
            if last and last ~= v.e then sum = sum + R.SWITCH end
            last = v.e
            for _, e in ipairs({ v.e, v.pre and v.pre.e }) do
                if not paid[e] then
                    paid[e] = true
                    sum = sum + e.oneTime
                end
            end
        end
    end
    return sum
end

-- The cheapest way with every one-time cost counted once. path knows only the recipe before, so what an earlier step learned (an intermediate, a
-- recipe that comes back) would be charged again. A second look with all that free behind the rank where the way pays it shows which of them
-- would be used again or left for a while; from those ranks on (at most R.LOOKS) the rest is looked for anew, and taken when the whole way costs less.
-- A page prepares it in slices (ns.Pause in path), so it stops nothing.
local function cheapest(list, start, top, tierAt, share, hold)
    local pick, why = path(list, start, top, tierAt, share, hold)
    if not pick then return nil end
    local function both(v) return v and { v.e, v.pre and v.pre.e } or {} end
    local at, any = {}, false
    for rank = start, top - 1 do
        for _, e in ipairs(both(pick[rank])) do
            if not at[e] then
                at[e] = rank
                any = any or e.oneTime > 0
            end
        end
    end
    if not any then return pick, why end
    local cost = wayCost(pick, start, top)
    local hint = path(list, start, top, tierAt, share, hold, at)
    if not hint then return nil end
    local uses = {}   -- [rank where it is paid] = for how many ranks it would be used again
    for rank = start, top - 1 do
        local on, h, now = {}, hint[rank], pick[rank]
        for _, e in ipairs(both(now)) do on[e] = true end
        for _, e in ipairs(both(h)) do
            if at[e] and rank > at[e] and e.oneTime > 0 and not on[e] then uses[at[e]] = (uses[at[e]] or 0) + 1 end
        end
        -- the way stays on a recipe only because leaving it would seem to cost its learning again
        if h and now and h.e ~= now.e then
            for _, e in ipairs(both(now)) do
                if rank > at[e] and e.oneTime > 0 then uses[at[e]] = (uses[at[e]] or 0) + 1 end
            end
        end
    end
    local order, look = {}, {}
    for rank in pairs(uses) do order[#order + 1] = rank end
    table.sort(order, function(a, b)
        if uses[a] ~= uses[b] then return uses[a] > uses[b] end
        return a < b
    end)
    for i = 1, math.min(R.LOOKS, #order) do look[order[i]] = true end
    for from = start, top - 2 do
        if look[from] then
            local paid = {}
            for rank = start, from do for _, e in ipairs(both(pick[rank])) do paid[e] = start - 1 end end
            local p, w = path(list, from + 1, top, tierAt, share, pick[from] and pick[from].e.r.spell, paid)
            if not p then return nil end
            for i = start, from do p[i], w[i] = pick[i], why[i] end
            local c = wayCost(p, start, top)
            if c < cost - 1e-6 then pick, why, cost = p, w, c end
        end
    end
    return pick, why
end

-- A recipe step in whole crafts (F-366): times and preTimes, what they take together (reagents: { [item] = pieces }, an intermediate by its base
-- reagents, the pieces of it that come from the bags as themselves), and luck, how many crafts more a bad run of skill-ups may need.
-- held(item, n): how many of n pieces the own ones cover, the earlier steps first. The walk counted average crafts: rounded up they take a few pieces
-- more, and those come from the bags as well while they last (else one craft of the intermediate stayed for ever, F-376).
local function whole(s, held)
    local function up(n) return math.max(0, math.ceil(n - 1e-6)) end
    s.times = up(s.crafts)
    s.preTimes, s.reagents = 0, {}
    local pre, need = s.preEntry, s.reagents
    for _, p in ipairs(s.entry.parts) do
        local n = p.n * s.times
        local own = held(p.item, n)
        if pre and p.item == pre.r.item then
            local per = math.max(1, pre.r.count)
            s.preTimes = up((n - math.max(s.direct, own)) / per)
            local direct = math.max(0, n - s.preTimes * per)
            if direct > 0 then need[p.item] = (need[p.item] or 0) + direct end
            for _, q in ipairs(pre.parts) do need[q.item] = (need[q.item] or 0) + q.n * s.preTimes end
        else
            need[p.item] = (need[p.item] or 0) + n
        end
    end
    s.unsure = s.luck > EPS
    s.luck = up(s.crafts + math.sqrt(s.luck)) - s.times
end

-- The crafts a step buys material for beyond the expected ones (F-377, prof.reserve in percent): only where a craft may give no point, there at least one. Without
-- it the material was enough in 70 to 86 of 100 such steps, with 10 percent in 96 to 100 (2026-12-25). What is left over is stock for the next step.
function R.Spare(s)
    local pct = tonumber(ns.Get("prof.reserve")) or 0
    if pct <= 0 or not s.unsure or (s.times or 0) <= 0 then return 0 end
    return math.max(1, math.ceil(s.times * pct / 100 - 1e-6))
end

-- The route of a skill line. o: rank (nil: not learned, a preview from 1), max (the own limit, nil unknown), vendor (also
-- vendor recipes), market (also recipes seen at the auction house lately), known (function(recipe) -> bool; default Pr.Known), stock (function(item) -> own pieces, bags and bank; nil: none
-- counted), skip ({ [spell] = true } recipes the player took out), hold (the spell being crafted), plan (an earlier route's plan: { [rank] =
-- spell, why = { [rank] = reason of a gap } }, kept as it is; the result is false when it no longer works). Returns { skill, start, top, learned, steps, total
-- (vendor copper), unknown (a step uses materials without a vendor price), recipes, maxKnown, levelCap (the own limit is no
-- trainer limit: the level holds it, the route ends there), overTop (rank above every known limit: top = rank) }.
-- Steps: { kind = "trainer", at, tier, name, cap, cost } | { kind = "buy", at, recipe, item, price, vendors } | { kind = "recipe",
-- from, to, recipe, entry, pre, preKnown, crafts, preCrafts (expected), times, preTimes, luck, reagents (whole crafts, see whole above),
-- station (the place it needs, nil), guess (a trainer presumably teaches it, no source says so), points, cost and unpriced (what the own pieces do not cover), worth, colorFrom, colorTo,
-- learnCost, chosenAt } | { kind = "gap", from, to, why = "none"/"noreagents"/"low" }. Every rank from start to top - 1 lies in exactly one recipe or gap step.
function R.Compute(skill, o)
    o = o or {}
    local knownFn = o.known or function(r) return Pr.Known(r.spell, skill) == true end
    local learned = o.rank ~= nil
    local start = math.max(1, tonumber(o.rank) or 1)
    local m = tonumber(o.max) or 0
    local noTiers = R.NO_TIERS[skill] == true
    local caps, top = R.Caps(skill, m)
    local keep = o.plan and {} or nil
    for _, spell in pairs(o.plan or {}) do if type(spell) == "number" then keep[spell] = true end end
    for _, spell in pairs(o.plan and o.plan.pre or {}) do if type(spell) == "number" then keep[spell] = true end end
    local list, noReagents = prepare(skill, { keep = keep, known = knownFn, vendor = o.vendor, market = o.market, skip = o.skip })
    local out = { skill = skill, start = start, top = top, learned = learned, steps = {}, total = 0, unknown = false,
        recipes = 0, maxKnown = m > 0 }
    local steps = out.steps

    if learned and m > 0 then
        local isCap = noTiers and m >= top and m >= R.DEFAULT_CAPS[#R.DEFAULT_CAPS]
        for _, c in ipairs(caps) do if c.cap == m then isCap = true end end
        if not isCap then
            out.levelCap = m
            top = m
        end
    end
    if start > top then
        top = start
        out.overTop = true
    end
    out.top = top

    local tier, cap, cur = 0, start, nil
    if noTiers then
        tier, cap = math.huge, top
    elseif learned then
        tier = #caps
        for i, c in ipairs(caps) do
            if (m > 0 and c.cap >= m) or (m <= 0 and c.cap >= start) then
                tier = i
                break
            end
        end
        cap = m > 0 and m or caps[tier].cap
    end
    local function trainer(at)
        if noTiers or out.levelCap then return false end
        local nextTier
        for i, c in ipairs(caps) do
            if c.cap > cap then
                nextTier = i
                break
            end
        end
        if not nextTier then return false end
        tier, cap = nextTier, caps[nextTier].cap
        local c = caps[nextTier]
        steps[#steps + 1] = { kind = "trainer", at = at, tier = nextTier, name = R.TIER_NAMES[nextTier], cap = c.cap, cost = c.cost }
        if c.cost then out.total = out.total + c.cost end
        cur = nil
        return true
    end
    if not learned and not noTiers then
        cap = 0
        trainer(1)
    end

    local function hasNoReagents(rank)
        for _, r in ipairs(noReagents) do
            if R.Chance(r, rank) > 0 and rank >= Pr.LearnRank(r) then return true end
        end
        return false
    end

    -- the tier one has at a rank: the trainer steps below come exactly at the limits
    local function tierAt(rank)
        if noTiers or out.levelCap then return tier end
        local t, c = tier, cap
        while rank >= c do
            local nextTier
            for i, x in ipairs(caps) do
                if x.cap > c then
                    nextTier = i
                    break
                end
            end
            if not nextTier then break end
            t, c = nextTier, caps[nextTier].cap
        end
        return t
    end
    -- the own pieces: for the choice the share of what a recipe would use over all its ranks on the way; in the walk they are used up
    local left = {}
    local function pool(item)
        if left[item] == nil then left[item] = o.stock and math.max(0, tonumber(o.stock(item)) or 0) or 0 end
        return left[item]
    end
    local share
    if o.stock then
        -- what one recipe would take over its ranks (the largest of them), an intermediate by its base reagents too. Up to the next trainer it is measured by
        -- itself (F-380): what is enough until there counts as enough, though the recipe would go on giving points behind it.
        local near, all, use = {}, {}, nil
        local function count(item, n) use[item] = math.max(use[item] or 0, n) end
        local function measure(from, to)
            for _, e in ipairs(list) do
                local crafts = 0
                for rank = math.max(from, e.learn), math.min(to, e.r.grey) - 1 do
                    local ch = R.Chance(e.r, rank)
                    if ch >= R.MIN_CHANCE then crafts = crafts + 1 / ch end
                end
                if crafts > 0 then
                    for _, p in ipairs(e.parts) do
                        count(p.item, crafts * p.n)
                        for _, maker in ipairs(p.makers or {}) do
                            for _, q in ipairs(maker.parts) do count(q.item, crafts * p.n / math.max(1, maker.r.count) * q.n) end
                        end
                    end
                end
            end
        end
        use = near
        measure(start, math.min(cap, top))
        use = all
        measure(start, top)
        local first = cap   -- (the walk below moves cap on)
        share = function(item, rank)
            local n = (rank < first and near or all)[item]
            return n and math.min(1, pool(item) / n) or 0
        end
    end
    -- a plan made before stays (R.Get): the same recipe for every rank, only the amounts new; false when it no longer works
    local pick, gapWhy
    if o.plan then
        pick, gapWhy = {}, o.plan.why
        local bySpell = {}
        for _, e in ipairs(list) do bySpell[e.r.spell] = e end
        for rank = start, top - 1 do
            local spell = o.plan[rank]
            if spell then
                local e = bySpell[spell]
                pick[rank] = e and evaluate(e, rank, tierAt(rank), share, o.plan.pre and o.plan.pre[rank]) or nil
                if not pick[rank] then return false end
            elseif not o.plan.why[rank] then
                return false
            end
        end
    else
        list.stop = o.stop
        pick, gapWhy = cheapest(list, start, top, tierAt, share, o.hold)
        if not pick then return nil end
    end
    out.plan = { why = gapWhy, pre = {} }
    out.measure = wayCost(pick, start, top)   -- what the choice went by: copper at worth, crafts and changes
    for rank, v in pairs(pick) do
        local maker = v.pre and v.pre.e or v.latent
        out.plan[rank] = v.e.r.spell
        out.plan.pre[rank] = maker and maker.r.spell or false
    end

    local paid = {}
    local function buyStep(e, rank)
        if e.buy and not paid[e] then
            steps[#steps + 1] = { kind = "buy", at = rank, recipe = e.r, item = e.buy.item, price = e.buy.price,
                vendors = e.buy.vendors, market = e.buy.market, age = e.buy.age, own = e.buy.own, gone = e.buy.gone }
            out.total = out.total + e.buy.price
        end
    end
    local rank = start
    while rank < top do
        if rank >= cap and not trainer(rank) then break end
        local best = pick[rank]
        if not best then
            local why = gapWhy[rank] == "low" and "low" or hasNoReagents(rank) and "noreagents" or "none"
            if cur and cur.kind == "gap" and cur.why == why then
                cur.to = rank + 1
            else
                cur = { kind = "gap", from = rank, to = rank + 1, why = why }
                steps[#steps + 1] = cur
            end
        else
            local e = best.e
            local preE = best.pre and best.pre.e or nil
            -- one step per recipe: an intermediate that starts later (the own pieces ran out) or ends earlier joins it, unless its recipe must be bought first
            local same = cur and cur.kind == "recipe" and cur.entry == e
                and (cur.preEntry == preE or not preE or (not cur.preEntry and not (preE.buy and not paid[preE])))
            if not same then
                if preE then buyStep(preE, rank) end
                buyStep(e, rank)
                cur = { kind = "recipe", from = rank, to = rank, recipe = e.r, entry = e, pre = preE and preE.r or nil,
                    preEntry = preE, preKnown = preE and preE.known or nil, crafts = 0, preCrafts = 0, cost = 0,
                    unpriced = 0, worth = 0, reagents = {}, direct = 0, asIs = {}, luck = 0, learnCost = 0, chosenAt = rank, known = e.known,
                    station = e.station, guess = (e.guess or e.presumed) and true or nil }
                if not paid[e] and e.learnCost > 0 then
                    cur.learnCost = e.learnCost
                    cur.cost = cur.cost + e.learnCost
                end
                if preE and not paid[preE] and preE.learnCost > 0 then
                    cur.learnCost = cur.learnCost + preE.learnCost
                    cur.cost = cur.cost + preE.learnCost
                end
                paid[e] = true
                if preE then paid[preE] = true end
                steps[#steps + 1] = cur
                out.recipes = out.recipes + 1
            elseif preE and not cur.preEntry then
                cur.pre, cur.preEntry, cur.preKnown = preE.r, preE, preE.known
                cur.direct = cur.asIs[preE.r.item] or 0   -- what the ranks before took without crafting it
                if not paid[preE] and preE.learnCost > 0 then
                    cur.learnCost = cur.learnCost + preE.learnCost
                    cur.cost = cur.cost + preE.learnCost
                end
                paid[preE] = true
            end
            -- the pieces of the intermediate the bags still hold go first: they need no craft, and give no point
            local pts, k, own = best.pts, best.pre and best.pre.k or 0, 0
            if best.pre then
                local n = best.pre.part.n
                own = math.min(1, pool(best.pre.part.item) * pts / n)
                pts = pts - own * k * R.Chance(preE.r, rank)
            end
            local units = 1 / pts
            if own > 0 then own = math.min(own, pool(best.pre.part.item) / (best.pre.part.n * units)) end
            local function take(p, n)
                local have = math.min(n, pool(p.item))
                left[p.item] = left[p.item] - have
                cur.worth = cur.worth + n * p.worth
                local price = p.price or p.market
                if price then cur.cost = cur.cost + (n - have) * price else cur.unpriced = cur.unpriced + n - have end
                if p.market and n > have then cur.marketAge = math.max(cur.marketAge or 0, p.marketAge) end
            end
            for _, p in ipairs(e.parts) do
                if best.pre and p == best.pre.part then
                    local n = p.n * units
                    left[p.item] = math.max(0, pool(p.item) - own * n)
                    cur.direct = cur.direct + own * n
                    for _, q in ipairs(preE.parts) do take(q, q.n * k * units * (1 - own)) end
                else
                    take(p, p.n * units)
                    cur.asIs[p.item] = (cur.asIs[p.item] or 0) + p.n * units
                    if cur.preEntry and p.item == cur.preEntry.r.item then cur.direct = cur.direct + p.n * units end
                end
            end
            cur.to = rank + 1
            cur.crafts = cur.crafts + units
            cur.preCrafts = cur.preCrafts + k * units * (1 - own)
            local ch = math.min(1, pts)
            cur.luck = cur.luck + (1 - ch) / (ch * ch)
        end
        rank = rank + 1
    end
    out.sell = 0
    local rest = {}
    local function held(item, n)
        if rest[item] == nil then rest[item] = o.stock and math.max(0, tonumber(o.stock(item)) or 0) or 0 end
        local k = math.min(n, rest[item])
        rest[item] = rest[item] - k
        return k
    end
    for _, s in ipairs(steps) do
        if s.kind == "recipe" then
            whole(s, held)
            s.points = s.to - s.from
            local sp = s.recipe.item and s.recipe.item > 0 and R.SellPrice(s.recipe.item)
            if sp then
                s.made = s.crafts * math.max(1, s.recipe.count or 1)
                s.sell = math.floor(s.made * sp + 0.5)
                out.sell = out.sell + s.sell
            end
            s.colorFrom = Pr.Difficulty(s.recipe, s.from, true)
            s.colorTo = Pr.Difficulty(s.recipe, s.to - 1, true)
            out.total = out.total + s.cost
            if s.unpriced > EPS then out.unknown = true end
            if s.marketAge then out.marketAge = math.max(out.marketAge or 0, s.marketAge) end
        end
    end
    out.total = math.floor(out.total + 0.5)
    return out
end

-- The page's route: cached per rank, the steps already done kept
local routes, plans = {}, 0
local savings = {}   -- { [skill line] = what R.Compare found beside the kept plan: { save, closes, stamp, id } }

local function blocked()
    if InCombatLockdown and ns.Plain(InCombatLockdown()) == true then return true end
    return ns.ChatLocked and ns.ChatLocked() and true or false
end

local function knownSig(skill)
    local c = AmisiaDB and AmisiaDB.prof and AmisiaDB.prof.chars
    c = type(c) == "table" and c[ns.UnitFullName and ns.UnitFullName("player") or "?"]
    local s = type(c) == "table" and c[skill]
    local n = 0
    if type(s) == "table" and type(s.known) == "table" then for _ in pairs(s.known) do n = n + 1 end end
    return n
end

local function carryDone(old, rank, newCap)
    local out = {}
    for _, s in ipairs(old and old.steps or {}) do
        -- a rank that fell (the profession dropped and learned again) leaves no tick ahead of it
        local done = s.done and (s.to or s.at) <= rank
        if s.kind == "recipe" or s.kind == "gap" then
            done = done or s.to <= rank
        elseif s.kind == "trainer" then
            done = done or s.at < rank or (s.at == rank and newCap >= s.cap)
        elseif s.kind == "buy" then
            -- passed without buying: no tick, the plan names it again where it still needs it
            done = done or (s.at <= rank and Pr.Known(s.recipe.spell, s.recipe.skill) == true)
        end
        if done then
            s.done = true
            out[#out + 1] = s
        end
    end
    return out
end

-- The first recipe step still to do, when nothing stands before it but what is done or learned at its rank.
local function openStep(route)
    for _, s in ipairs(route and route.steps or {}) do
        if not s.done and s.kind == "recipe" then return s end
        if not s.done and s.kind == "gap" then return nil end
    end
end

-- The own pieces of what a route's recipes take, as one text: when it changes, amounts and costs are worked out again.
local function stockSig(route)
    local items, seen = {}, {}
    local function add(parts)
        for _, p in ipairs(parts or {}) do
            if not seen[p.item] then
                seen[p.item] = true
                items[#items + 1] = p.item
            end
        end
    end
    for _, s in ipairs(route.steps) do
        if s.kind == "recipe" and not s.done then
            add(s.entry.parts)
            add(s.preEntry and s.preEntry.parts)
        elseif s.kind == "buy" and not s.done and not seen[s.item] then   -- a bought recipe, in the bags or in the mail, costs nothing more
            seen[s.item] = true
            items[#items + 1] = s.item
        end
    end
    table.sort(items)
    local mail = ns.ProfTour and ns.ProfTour.Mail
    for i, item in ipairs(items) do items[i] = item .. "=" .. R.Have(item) .. (mail and mail(item) > 0 and "+" or "") end
    items[#items + 1] = "ah" .. marketStamp()     -- another price changes the costs
    items[#items + 1] = "tr" .. tostring(ns.ProfTrainers and ns.ProfTrainers.reads or 0)     -- so does a trainer's word
    return table.concat(items, ",")
end

-- The route the page shows for a skill line: the own rank and limit, the switch "auch Händler". Its plan (which recipe at which rank) stays while the
-- player crafts: a new rank or other things in the bags only change amounts and costs, so no material is bought for nothing. A new plan
-- comes with another limit, switch, known recipe, data or recipe taken out, and after R.Renew ("Neu rechnen"); it goes on with the recipe the player
-- is at unless a change saves something. Never in combat or the lockdown (then the last route, and true as the second value). nil without a
-- route. Steps behind the rank stay ticked, also across the switch.
function R.Get(skill, vendor, quiet)
    if not R.Has(skill) then return nil end
    if not quiet then R.Mark(skill, "page", true) end
    local rank, max = Pr.Rank(skill)
    local skip = Pr.RouteSkip()
    local market = R.MarketOn()
    local base = table.concat({ (vendor and "v" or "t") .. (market and "m" or ""), tostring(data()), Pr.RouteSkipKey() }, "|")
    local key = table.concat({ tostring(max), knownSig(skill), base }, "|")
    local st = routes[skill]
    local fresh = st and st.renew
    if st and not fresh and st.key == key and st.rank == rank and st.stock == stockSig(st.route) then return st.route, false end
    if blocked() then return st and st.route or nil, true end
    local o = { rank = rank, max = max, vendor = vendor, market = market, stock = R.Have, skip = skip, stop = blocked }
    local route, kept = false, false
    -- the recipe the player is at, once it is learned: a new plan goes on with it where that costs no more
    local at = st and st.route.plan and st.route.plan[rank or 1]
    if at and Pr.Known(at, skill) == true then o.hold = at end
    -- on the shopping tour what the trainer taught changes nothing: he went shopping for this plan
    local touring = st and st.base == base and ns.ProfTour ~= nil and ns.ProfTour.Active() == skill
    if st and not fresh and (st.key == key or touring) and (rank or 1) >= st.route.start then
        o.plan = st.route.plan
        route = R.Compute(skill, o)
        o.plan = nil
        kept = route ~= nil and route ~= false
    end
    if not route then
        route = R.Compute(skill, o)
        if not route then return st and st.route or nil, true end   -- a fight began: planned after it
    end
    -- the step the player is in keeps the rank it began at, for its tick
    local was, now = st and openStep(st.route), openStep(route)
    if was and now and was.recipe == now.recipe and was.from <= now.from then now.since = was.since or was.from end
    local cap = (rank and max) or 0
    local done = st and carryDone(st.route, route.start, cap) or {}
    if #done > 0 then
        local all = {}
        for _, s in ipairs(done) do all[#all + 1] = s end
        for _, s in ipairs(route.steps) do all[#all + 1] = s end
        route.steps = all
    end
    routes[skill] = { key = key, base = base, rank = rank, stock = stockSig(route), route = route, vendor = vendor, market = market }
    plans = plans + (kept and 0 or 1)
    routes[skill].id = kept and st.id or plans   -- the same plan with other amounts keeps its number
    -- another plan while someone else may show what it would save
    if not kept and savings[skill] then
        savings[skill] = nil
        C_Timer.After(0, function() ns.Fire("PROF_LISTS_CHANGED") end)
    end
    R.CountBags()
    return route, false
end

-- The kept way of a skill line as it was last worked out, nil without one.
function R.Kept(skill) return routes[skill] and routes[skill].route or nil end

-- Who shows the way of a skill line: "page" (Berufe) or "window" (UI/LevelWindow.lua, F-376). Only a way someone shows counts at the merchant and in
-- the tooltips (R.Opened): a profession window opened for a moment is no wish to level.
local marks, lastShown = {}, nil
function R.Mark(skill, who, on)
    marks[skill] = marks[skill] or {}
    if on then lastShown = skill end
    if (marks[skill][who] or false) == (on and true or false) then return end
    marks[skill][who] = on and true or nil
    if routes[skill] then ns.Fire("PROF_LISTS_CHANGED") end
end

-- The switch "auch Händler" of the way: recipes a vendor sells too.
function R.VendorOn()
    local p = AmisiaDB and AmisiaDB.settings and AmisiaDB.settings.professions
    return type(p) == "table" and p.routeVendor and true or false
end

-- The switch "Auktionshaus" of the way: on until the player turns it off; without prices it changes nothing.
function R.MarketOn()
    local p = AmisiaDB and AmisiaDB.settings and AmisiaDB.settings.professions
    return not (type(p) == "table" and p.routeMarket == false) and ns.AhPrices ~= nil and ns.AhPrices.On()
end

-- The nearest auctioneer ("A"), banker ("B") or mailbox ("M") of the own side or a neutral one (F-377, PROFESSIONS.SVC): { name, point }, nil without one.
local SERVICE = { A = L["Auktionshaus"], B = L["Bank"], M = L["Briefkasten"] }
local serviceCache
local function capital(map) return map >= 1453 and map <= 1458 end   -- Stormwind to Undercity
function R.Service(kind)
    local d, side = data(), myFaction()
    if not serviceCache or serviceCache.data ~= d or serviceCache.side ~= side then serviceCache = { data = d, side = side } end
    local points = serviceCache[kind]
    if not points then
        points = {}
        serviceCache[kind] = points
        for map, x, y, of in tostring(d and d.SVC and d.SVC[kind] or ""):gmatch("(%d+):(%d+):(%d+):(%a?)") do
            if of == "" or not side or of == side then points[#points + 1] = { map = num(map), x = num(x) / 10000, y = num(y) / 10000, of = of } end
        end
        -- where the own place is unknown the first one is taken: rather one of the own side than anywhere
        table.sort(points, function(a, b)
            if (a.of == side) ~= (b.of == side) then return a.of == side end
            if capital(a.map) ~= capital(b.map) then return capital(a.map) end
            if a.map ~= b.map then return a.map < b.map end
            return a.x < b.x
        end)
    end
    local point = ns.MapNearest and ns.MapNearest(points) or points[1]
    return point and { name = SERVICE[kind], point = point } or nil
end

-- The steps still to do, cut at each visit to the trainer for the next tier: { { step, ... }, ... } (F-377: one shops for one part at a time).
function R.Stages(route)
    local out, cur = {}, {}
    for _, s in ipairs(route and route.steps or {}) do
        if s.kind == "trainer" and not s.done then
            if #cur > 0 then out[#out + 1] = cur end
            cur = {}
        elseif not s.done then
            cur[#cur + 1] = s
        end
    end
    if #cur > 0 then out[#out + 1] = cur end
    return out
end

-- A way worked out anew beside the kept one, with the prices of now (F-377): new prices never change a plan by themselves (D-277), so the page says what it
-- would save. R.Compare does the work (in slices, never in a fight) and gives the new way and the kept one. R.Saving(skill): the copper it is cheaper, or nil and the rank from which it
-- closes a gap of the kept way (that costs more, but goes on); nil when neither is known for the plan of now. Other prices since: looked at again in a while.
R.SAVE = 1000              -- copper a new way must save to be named
function R.Compare(skill, vendor)
    local rank, max = Pr.Rank(skill)
    if not R.Has(skill) or blocked() then return nil end
    local kept = routes[skill] and R.Get(skill, vendor, true) or nil
    local fresh = R.Compute(skill, { rank = rank, max = max, vendor = vendor, market = R.MarketOn(), stock = R.Have, skip = Pr.RouteSkip(), stop = blocked })
    if not fresh then return nil end
    local function open(route)
        local n, gap = 0, {}
        for _, s in ipairs(route.steps) do
            if s.kind == "recipe" and not s.done then n = n + s.unpriced end
            if s.kind == "gap" and not s.done then for i = s.from, s.to - 1 do gap[i] = true end end
        end
        return n, gap
    end
    local x = { save = 0, stamp = marketStamp(), id = routes[skill] and routes[skill].id }
    if kept then
        local n, gap = open(kept)
        local m, left = open(fresh)
        local closed, opened
        for i in pairs(gap) do if not left[i] then closed = math.min(closed or i, i) end end
        for i in pairs(left) do if not gap[i] then opened = true end end
        if closed and not opened then
            x.closes = closed
        elseif not opened and m <= n + EPS then
            x.save = kept.total - fresh.total
        end
    end
    savings[skill] = x
    return fresh, kept
end
function R.Saving(skill)
    local x, st = savings[skill], routes[skill]
    if not x or not st or not x.id or x.id ~= st.id then return nil end
    if x.closes then return nil, x.closes end
    return x.save >= R.SAVE and x.save or nil
end
local again = false
ns.Listen("AH_PRICES", function()
    if again or not next(savings) then return end
    again = true
    C_Timer.After(3, function()
        again = false
        if blocked() or (ns.AhPrices and ns.AhPrices.Busy()) then return end
        for skill, x in pairs(savings) do
            local st = routes[skill]
            if st and x.id == st.id and x.stamp ~= marketStamp() then
                local before = R.Saving(skill)
                local function done() if R.Saving(skill) ~= before then ns.Fire("PROF_LISTS_CHANGED") end end
                if ns.Slices.Run("ahsaving", skill, function() R.Compare(skill, st.vendor) end, done) then done() end
                return
            end
        end
    end)
end)

-- What to read the offers for: the materials of a way no vendor sells with the largest amount one part of it takes, the dearest first. { { item, n }, ... }
function R.Amounts(route)
    local most = {}
    for _, steps in ipairs(R.Stages(route)) do
        for _, e in ipairs(R.Shopping({ skill = route.skill, steps = steps })) do
            if not e.price and e.missing > 0 then most[e.item] = math.max(most[e.item] or 0, e.missing) end
        end
    end
    local out = {}
    for item, n in pairs(most) do out[#out + 1] = { item, n, n * (R.Market(item) or 0) } end
    table.sort(out, function(a, b)
        if a[3] ~= b[3] then return a[3] > b[3] end
        return a[1] < b[1]
    end)
    return out
end

-- The own professions with a way that stand below their top, the one shown last first: { skill, ... }.
function R.Levelling()
    local out, first = {}, nil
    for _, p in ipairs(Pr.Own()) do
        if R.Has(p.skill) and p.rank < select(2, R.Caps(p.skill, p.max)) then
            if p.skill == lastShown then first = p.skill else out[#out + 1] = p.skill end
        end
    end
    if first then table.insert(out, 1, first) end
    return out
end

-- The next R.Get plans anew with what the bags hold now.
function R.Renew(skill)
    if routes[skill] then routes[skill].renew = true end
end

-- What the step one is at still takes, for each route of an own profession opened this session: { { skill, need = { [item] = pieces } } }. No way is
-- looked for: at another rank the kept plan gives the amounts (once per rank and stock, not in a fight), and where it does not fit any more (a gap) the
-- step that holds the rank now, by the ranks left of it.
function R.Opened()
    local out = {}
    for skill, st in pairs(routes) do
        local rank, max
        if marks[skill] and next(marks[skill]) then rank, max = Pr.Rank(skill) end
        local route = st.route
        if rank and rank ~= st.rank and route.plan and rank >= route.start and not blocked() then
            if not st.now or st.now.rank ~= rank or (st.now.route and st.now.stock ~= stockSig(st.now.route)) then
                st.now = { rank = rank, route = R.Compute(skill, { rank = rank, max = max, vendor = st.vendor, market = st.market, stock = R.Have, skip = Pr.RouteSkip(),
                    plan = route.plan }) or nil }
                st.now.stock = st.now.route and stockSig(st.now.route) or nil
            end
            route = st.now.route or route
        end
        for _, s in ipairs(rank and route.steps or {}) do
            if s.kind == "recipe" and not s.done and s.from <= rank and rank < s.to then
                -- the part of the step still ahead first, then what is held of it: the other way round a held bolt would count only in part
                local need, part = {}, (s.to - rank) / math.max(1, s.to - s.from)
                local ahead = { kind = "recipe", recipe = s.recipe, preEntry = s.preEntry, preTimes = (s.preTimes or 0) * part, reagents = {},
                    entry = s.entry, times = (s.times or 0) * part, unsure = s.unsure }
                for item, n in pairs(s.reagents) do ahead.reagents[item] = n * part end
                for _, e in ipairs(R.Shopping({ skill = skill, steps = { ahead } })) do need[e.item] = e.need end
                out[#out + 1] = { skill = skill, need = need }
                break
            end
        end
    end
    table.sort(out, function(a, b) return a.skill < b.skill end)
    return out
end

function R._reset() routes, marks = {}, {} end
function R._put(skill, route) routes[skill], marks[skill] = { route = route }, { page = true } end   -- tests

function R.Current(route)
    for i, s in ipairs(route and route.steps or {}) do
        if not s.done then return i end
    end
    return nil
end

-- Where a material comes from
local srcIndex
local function sources()
    if srcIndex and srcIndex.data == data() then return srcIndex end
    srcIndex = { data = data(), made = {}, first = {}, used = {}, recipes = {} }
    local d = data()
    for _, skill in ipairs(Pr.Skills()) do
        for _, r in ipairs(Pr.Recipes(skill)) do
            if r.item > 0 then
                srcIndex.made[r.item] = srcIndex.made[r.item] or {}
                srcIndex.made[r.item][skill] = true
                local list = srcIndex.recipes[r.item] or {}
                srcIndex.recipes[r.item] = list
                list[#list + 1] = r
                srcIndex.first[r.item] = srcIndex.first[r.item] or skill
            end
            local g = d and d.G and d.G[r.spell]
            if type(g) == "string" then
                for item in g:gmatch("(%d+):%d+") do
                    item = num(item)
                    local u = srcIndex.used[item] or {}
                    srcIndex.used[item] = u
                    u[skill] = true
                end
            end
        end
    end
    return srcIndex
end

local function reagentTokens(item)
    local d = data()
    local s = d and d.RS and d.RS[tonumber(item)]
    local out = {}
    if type(s) ~= "string" then return out end
    for tok in s:gmatch("[^,]+") do out[#out + 1] = tok end
    return out
end

-- The source of a material for the shopping list: kind ("vendor" with a vendor of a known place, "vendorx" a vendor price without such a vendor, "smelt", "craft", "gather", "mine", "disenchant", "drop", "world", "quest", "farm") and, for "craft" and "gather", the skill line (for "craft" the route's own first).
function R.Source(item, skill)
    local price, vendors = R.Price(item)
    if price then
        for _, npc in ipairs(vendors or {}) do
            if npc.point then return "vendor" end
        end
        return "vendorx"
    end
    local s = sources()
    local made = s.made[item]
    if made and made[skill] then return "craft", skill end
    if made and made[MINING] then return "smelt" end
    if made then return "craft", s.first[item] end
    local toks = reagentTokens(item)
    for _, tok in ipairs(toks) do
        local gather = tok:match("^H(%d+)")
        if gather then return "gather", num(gather) end
    end
    local used = s.used[item] or {}
    if used[MINING] then return "mine" end
    if skill == ENCHANTING or skill == nil then
        local other, any = false, false
        for k in pairs(used) do
            any = true
            if k ~= ENCHANTING then other = true end
        end
        if any and not other then return "disenchant" end
    end
    local first = toks[1] and toks[1]:sub(1, 1)
    if first == "D" or first == "Z" then return "drop" end
    if first == "W" then return "world" end
    if first == "Q" then return "quest" end
    return "farm"
end

-- Where a reagent comes from (F-160): the lines of the menu "Woher?"
local WHERE_VENDORS, WHERE_RECIPES, WHERE_ZONES, WHERE_MOBS = 3, 3, 4, 3

local function zoneName(map) return Pr.ZoneName(map) or ("Zone " .. tostring(map)) end

local function placeText(point, zone)
    if point then
        return ("%s %d, %d"):format(zoneName(point.map), math.floor(point.x * 100 + 0.5), math.floor(point.y * 100 + 0.5))
    end
    return zone and zoneName(zone) or nil
end

local function seenPoint(pos)
    local m, x, y = tostring(pos or ""):match("^(%d+):(%d+):(%d+)$")
    if not m then return nil end
    return { map = num(m), x = num(x) / 10000, y = num(y) / 10000 }
end

local function byDistance(list, me)
    local Map = ns.Map
    for _, e in ipairs(list) do
        e.dist = e.point and Map and Map.Distance and Map.Distance(e.point, me) or nil
    end
    table.sort(list, function(a, b)
        if (a.dist ~= nil) ~= (b.dist ~= nil) then return a.dist ~= nil end
        if a.dist and b.dist and a.dist ~= b.dist then return a.dist < b.dist end
        if (a.point ~= nil) ~= (b.point ~= nil) then return a.point ~= nil end
        return (a.name or "") < (b.name or "")
    end)
end

-- The sources of a reagent: { { kind, text, point (a waypoint), map (a zone for the world map), recipe, tip } } in this order: vendors (nearest first), recipes that make it (own professions first), gathering zones (own zone first), mobs (nearest first), zone drops, quests, world drop, disenchanting; nothing known: one line without action. Vendors and mobs: the data's and this client's collector (D-62: only an own sighting's place is a waypoint).
function R.ReagentSources(item)
    item = tonumber(item)
    local out = {}
    if not item then return out end
    local Map = ns.Map
    local me = Map and Map.PlayerPosition and Map.PlayerPosition() or nil
    local function add(e)
        out[#out + 1] = e
        return e
    end
    local price, vendors = R.Price(item)
    local list, seen = {}, {}
    for _, npc in ipairs(vendors or {}) do
        if npc.id and not seen[npc.id] then
            seen[npc.id] = true
            list[#list + 1] = { name = npc.name or ("NPC " .. npc.id), point = npc.point, zone = npc.zone, price = price }
        end
    end
    local obs = Pr.Observed(item)
    for _, v in ipairs(obs and obs.vendors or {}) do
        if not seen[v.npc] then
            seen[v.npc] = true
            list[#list + 1] = { name = v.name ~= "" and v.name or ("NPC " .. v.npc), point = v.ownPos and seenPoint(v.pos) or nil,
                zone = tonumber(tostring(v.pos or ""):match("^(%d+)")), price = v.price }
        end
    end
    byDistance(list, me)
    for i = 1, math.min(#list, WHERE_VENDORS) do
        local v = list[i]
        local where = placeText(v.point, v.zone)
        add({ kind = "vendor", point = v.point, name = v.name,
            text = L["Händler: %s"]:format(v.name) .. (where and (", " .. where) or "")
                .. (v.price and (" · " .. Pr.Money(v.price)) or ""),
            tip = v.point and L["Klick: Wegpunkt zum Händler."] or L["Ort des Händlers unbekannt"] })
    end
    if #list > WHERE_VENDORS then
        add({ kind = "more", text = L["... und %d weitere Händler"]:format(#list - WHERE_VENDORS) })
    end
    local recipes = {}
    for _, r in ipairs(sources().recipes[item] or {}) do
        if not R.Cooldown(r.spell) or Pr.Known(r.spell, r.skill) == true then recipes[#recipes + 1] = r end
    end
    local function rank(r)
        if Pr.Known(r.spell, r.skill) == true then return 0 end
        return Pr.Rank(r.skill) and 1 or 2
    end
    table.sort(recipes, function(a, b)
        local ra, rb = rank(a), rank(b)
        if ra ~= rb then return ra < rb end
        return a.spell < b.spell
    end)
    for i = 1, math.min(#recipes, WHERE_RECIPES) do
        local r = recipes[i]
        add({ kind = "craft", recipe = r, text = L["Herstellen: %s (%s)"]:format(Pr.RecipeName(r), Pr.Name(r.skill)),
            tip = L["Klick: das Rezept."] })
    end
    local mobs, zones, quests, world = {}, {}, {}, false
    for _, tok in ipairs(reagentTokens(item)) do
        local k, rest = tok:sub(1, 1), tok:sub(2)
        if k == "H" then
            local skill, maps = rest:match("^(%d+)@?(.*)$")
            skill = num(skill)
            local own = me and me.map
            local zl = {}
            for m in (maps or ""):gmatch("%d+") do
                if num(m) == own then table.insert(zl, 1, num(m)) else zl[#zl + 1] = num(m) end
            end
            if #zl == 0 then
                add({ kind = "gather", text = L["Sammeln: %s"]:format(Pr.Name(skill)), tip = L["Wo genau, sagen die Daten nicht."] })
            end
            for i = 1, math.min(#zl, WHERE_ZONES) do
                add({ kind = "gather", map = zl[i], text = L["Sammeln (%s): %s"]:format(Pr.Name(skill), zoneName(zl[i])),
                    tip = L["Klick: die Weltkarte dieser Zone."] })
            end
            if #zl > WHERE_ZONES then
                add({ kind = "more", text = L["... und %d weitere Zonen"]:format(#zl - WHERE_ZONES) })
            end
        elseif k == "D" then
            local npc = Pr.Npc(rest)
            mobs[#mobs + 1] = { name = npc and npc.name or ("NPC " .. rest), point = npc and npc.point, zone = npc and npc.zone,
                npc = num(rest) }
        elseif k == "Z" then
            zones[#zones + 1] = num(rest)
        elseif k == "Q" then
            quests[#quests + 1] = Pr.QuestName(num(rest))
        elseif k == "W" then
            world = true
        end
    end
    local listed = {}
    for _, m in ipairs(mobs) do listed[m.npc] = true end
    for _, v in ipairs(obs and obs.drops or {}) do
        if not listed[v.npc] then
            listed[v.npc] = true
            mobs[#mobs + 1] = { name = v.name ~= "" and v.name or ("NPC " .. v.npc), point = v.ownPos and seenPoint(v.pos) or nil,
                zone = tonumber(tostring(v.pos or ""):match("^(%d+)")) }
        end
    end
    byDistance(mobs, me)
    for i = 1, math.min(#mobs, WHERE_MOBS) do
        local m = mobs[i]
        local where = placeText(m.point, m.zone)
        add({ kind = "drop", point = m.point, map = not m.point and m.zone or nil, name = m.name,
            text = L["Drop: %s"]:format(m.name) .. (where and (", " .. where) or ""),
            tip = m.point and L["Klick: Wegpunkt zu dem Mob."] or (m.zone and L["Klick: die Weltkarte dieser Zone."]) or nil })
    end
    if #mobs > WHERE_MOBS then
        add({ kind = "more", text = L["... und %d weitere Mobs"]:format(#mobs - WHERE_MOBS) })
    end
    for _, z in ipairs(zones) do
        add({ kind = "zone", map = z, text = L["Zonendrop: %s"]:format(zoneName(z)), tip = L["Klick: die Weltkarte dieser Zone."] })
    end
    for _, q in ipairs(quests) do add({ kind = "quest", text = L["Questbelohnung: %s"]:format(q) }) end
    if world then add({ kind = "world", text = L["Weltdrop (viele Mobs)"] }) end
    if R.Source(item, nil) == "disenchant" then add({ kind = "disenchant", text = L["Entzaubern (Verzauberkunst)"] }) end
    if #out == 0 then
        add({ kind = "none", text = L["Quelle unbekannt: Auktionshaus, Handel oder ein Drop"] })
    end
    return out
end

-- The bags of the own characters (AmisiaDB.prof.bags)
local function charKey() return ns.UnitFullName and ns.UnitFullName("player") or "?" end

local function bagsRoot(create)
    if not AmisiaDB then return nil end
    local p = AmisiaDB.prof
    if type(p) ~= "table" then
        if not create then return nil end
        p = { chars = {} }
        AmisiaDB.prof = p
    end
    if type(p.bags) ~= "table" then
        if not create then return nil end
        p.bags = {}
    end
    return p.bags
end

local function posInt(v, max) return type(v) == "number" and v > 0 and v == math.floor(v) and (not max or v <= max) end

local function cleanCounts(t)
    local out, n = {}, 0
    if type(t) ~= "table" then return out end
    for item, c in pairs(t) do
        if posInt(item) and posInt(c, 100000) and n < BAGS_ITEMS then
            out[item] = c
            n = n + 1
        end
    end
    return out
end

local function cleanList(t)
    local out, seen = {}, {}
    if type(t) ~= "table" then return nil end
    for _, item in ipairs(t) do
        if posInt(item) and not seen[item] and #out < BAGS_ITEMS then
            seen[item] = true
            out[#out + 1] = item
        end
    end
    return #out > 0 and out or nil
end

local function cleanText(v, max)
    return type(v) == "string" and v ~= "" and #v <= max and not v:find("|", 1, true) and v or nil
end

-- Called on ADDON_LOADED: AmisiaDB.prof.bags checked (names without codes, day, realm, faction A/H, positive whole counts, the reagent list; the newest BAGS_CHARS characters), other fields dropped.
function ns.ProfBagsLoaded(root)
    local p = type(root) == "table" and root.prof
    if type(p) ~= "table" or p.bags == nil then return end
    if type(p.bags) ~= "table" then
        p.bags = nil
        return
    end
    local list = {}
    for name, e in pairs(p.bags) do
        if type(name) == "string" and name ~= "" and #name <= 80 and not name:find("|", 1, true) and type(e) == "table" then
            list[#list + 1] = { name = name, e = { day = type(e.day) == "number" and e.day >= 0 and math.floor(e.day) or 0,
                realm = cleanText(e.realm, 64), faction = (e.faction == "A" or e.faction == "H") and e.faction or nil,
                items = cleanCounts(e.items), bank = cleanCounts(e.bank), track = cleanList(e.track) } }
        end
    end
    table.sort(list, function(a, b)
        if a.e.day ~= b.e.day then return a.e.day > b.e.day end
        return a.name < b.name
    end)
    local out = {}
    for i = 1, math.min(#list, BAGS_CHARS) do out[list[i].name] = list[i].e end
    p.bags = out
end

ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.ProfBagsLoaded(AmisiaDB) end
end)

-- The reagents worth counting: every reagent of the data (PROFESSIONS.G), so an alt counts what the main crafts with (F-159), as a sorted list. Only while the profession data is built (ns.DataLoaded): nil otherwise, so no event builds it (D-28).
local trackCache
local function trackedFromData()
    if not ns.DataLoaded("PROFESSIONS") then return nil end
    local d = data()
    if trackCache and trackCache.data == d then return trackCache.list end
    local set, list = {}, {}
    for _, g in pairs(d and type(d.G) == "table" and d.G or {}) do
        if type(g) == "string" then
            for item in g:gmatch("(%d+):%d+") do
                item = num(item)
                if not set[item] then
                    set[item] = true
                    list[#list + 1] = item
                end
            end
        end
    end
    table.sort(list)
    while #list > BAGS_ITEMS do table.remove(list) end
    trackCache = { data = d, list = list }
    return list
end

local function trackedFromOthers(root, me)
    local best
    for name, e in pairs(root or {}) do
        if name ~= me and type(e) == "table" and type(e.track) == "table" and (not best or #e.track > #best) then
            best = e.track
        end
    end
    return best
end

local bankOpen = false
local changes, counted = 1, 0
local countedData = false   -- the last count went by the data's own list, not a saved one
local job
local PER_FRAME = 40

-- Counts this character's profession reagents into AmisiaDB.prof.bags: the bags always, the bank part while the bank is open or the client tells it (else the last one stays). Items: from the data while built, else the list saved last time (never builds the data). Returns a function that counts the next n items and tells whether it is done (then saved), or nil.
local function newCount()
    if not AmisiaDB then return nil end
    local f = C_Item and C_Item.GetItemCount
    if type(f) ~= "function" then return nil end
    local key = charKey()
    local root = bagsRoot(false)
    local old = root and type(root[key]) == "table" and root[key] or {}
    local list = trackedFromData()
    local own = list ~= nil
    if not list then
        local other = trackedFromOthers(root, key)
        list = type(old.track) == "table" and (not other or #old.track >= #other) and old.track or other
    end
    if type(list) == "table" and #list > 0 and type(ns.PROF_BOP) == "table" and next(ns.PROF_BOP) then
        local have, extra = {}, {}
        for _, item in ipairs(list) do have[item] = true end
        for item in pairs(ns.PROF_BOP) do if not have[item] then extra[#extra + 1] = item end end
        if #extra > 0 then
            table.sort(extra)
            local copy = {}
            for i, item in ipairs(list) do copy[i] = item end
            for _, item in ipairs(extra) do copy[#copy + 1] = item end
            list = copy
        end
    end
    if type(list) ~= "table" or #list == 0 then return nil end
    local bank = {}
    for item, k in pairs(type(old.bank) == "table" and old.bank or {}) do bank[item] = k end
    local counts, n, at, seen = {}, 0, 0, changes
    return function(many)
        local last = math.min(#list, at + many)
        for i = at + 1, last do
            local item = list[i]
            local bags = tonumber((plainCall(f, item, false))) or 0
            local all = tonumber((plainCall(f, item, true))) or bags
            local part = math.max(0, all - bags)
            if bankOpen or part > 0 then bank[item] = part > 0 and part or nil end
            local total = bags + (bank[item] or 0)
            if total > 0 and n < BAGS_ITEMS then
                counts[item] = total
                n = n + 1
            end
        end
        at = last
        if at < #list then return false end
        bagsRoot(true)[key] = { day = ns.DropsToday and ns.DropsToday() or 0, realm = myRealm(), faction = myFaction(),
            items = counts, bank = bank, track = list }
        counted, countedData = seen, own
        return true
    end
end

function R.SaveBags()
    job = nil
    local count = newCount()
    return count ~= nil and count(math.huge)
end

-- Counts a few items per frame: all at once was a 14 ms hitch after every bag change (measured). A change meanwhile begins anew; the fight stops it (the next change or the logout counts).
local function startCount()
    local count = newCount()
    if not count then return end
    if not (C_Timer and C_Timer.After) then
        count(math.huge)
        return
    end
    local mine = {}
    job = mine
    local step
    step = function()
        if job ~= mine then return end
        if InCombatLockdown and ns.Plain(InCombatLockdown()) == true then
            job = nil
            return
        end
        if count(PER_FRAME) then job = nil else C_Timer.After(0, step) end
    end
    step = ns.Perf.Wrap("Timer Reagent count", step)
    step()
end

-- The count for a route just planned, a few items per frame: when something changed since the last one, or that one had only a saved list.
function R.CountBags()
    if (counted ~= changes or not countedData) and not job then startCount() end
end

-- How many of an item the other own characters hold (bags and bank, as last seen): only the same realm and faction (an alt of the other faction cannot mail it); an entry saved before realm and faction were kept counts again once that character logged in.
function R.Twinks(item)
    local _, n = R.TwinksBy(item)
    return n
end

function R.TwinksBy(item)
    local out, sum = {}, 0
    local root = bagsRoot(false)
    local me, realm, fac = charKey(), myRealm(), myFaction()
    if not root or not realm or not fac then return out, 0 end
    item = tonumber(item)
    for name, e in pairs(root) do
        if name ~= me and type(e) == "table" and e.realm == realm and e.faction == fac and type(e.items) == "table" then
            local n = tonumber(e.items[item]) or 0
            if n > 0 then
                out[#out + 1] = { name = name, n = n, bank = type(e.bank) == "table" and tonumber(e.bank[item]) or 0 }
                sum = sum + n
            end
        end
    end
    table.sort(out, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.name < b.name
    end)
    return out, sum
end

function R.Have(item)
    local have = Pr.Count(item)
    local f = C_Item and C_Item.GetItemCount
    local root = bagsRoot(false)
    local own = root and root[charKey()]
    local bank = type(own) == "table" and type(own.bank) == "table" and own.bank[item] or 0
    if bank > 0 and type(f) == "function" then
        local bags = tonumber((plainCall(f, item, false))) or 0
        have = math.max(have, bags + bank)
    end
    return have
end

-- How often this character can craft a recipe now (F-159): from the bags and with the bank; nil when its reagents are unknown or it has none.
function R.Craftable(spell)
    local list = Pr.Reagents(spell)
    if not list or #list == 0 then return nil end
    local f = C_Item and C_Item.GetItemCount
    if type(f) ~= "function" then return nil end
    local bags, all = math.huge, math.huge
    for _, g in ipairs(list) do
        local n = math.max(1, g[2])
        bags = math.min(bags, math.floor((tonumber((plainCall(f, g[1], false))) or 0) / n))
        all = math.min(all, math.floor(R.Have(g[1]) / n))
    end
    return bags, math.max(bags, all)
end

local saveDue = false
local function saveSoon()
    if saveDue then return end
    saveDue = true
    local run = function()
        saveDue = false
        if InCombatLockdown and ns.Plain(InCombatLockdown()) == true then return end
        startCount()
    end
    if C_Timer and C_Timer.After then C_Timer.After(5, run) else run() end
end
ns.OnEvent("BAG_UPDATE_DELAYED", function()
    changes = changes + 1
    saveSoon()
end)
ns.OnEvent("PLAYER_LOGOUT", function() R.SaveBags() end)
-- The client tells the bank twice (its own event and the interaction manager's): counted once. At its closing only what changed since the last count is worth one, at once, as the client may not tell the bank's part afterwards.
local openedAt
local function bankOpened()
    if bankOpen and openedAt == GetTime() then return end
    bankOpen, openedAt, changes = true, GetTime(), changes + 1
    startCount()
end
local function bankClosed()
    if bankOpen and counted ~= changes then R.SaveBags() end
    bankOpen = false
end
ns.OnEvent("BANKFRAME_OPENED", bankOpened)
ns.OnEvent("BANKFRAME_CLOSED", bankClosed)
local banker = ns.IsBanker
ns.OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind)
    if banker(kind) then bankOpened() end
end)
ns.OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind)
    if banker(kind) then bankClosed() end
end)

-- The shopping list
-- The materials of the steps not done: { { item, need, have, twinks, missing, price, kind, from, vendors, enough } } by need. A step lists the base reagents of its intermediate; intermediates already held (own bags, bank, twinks) are used first: their base reagents leave the list and the intermediate stands in it with the pieces used (enough).
function R.Shopping(route)
    local need, inter, extra = {}, {}, {}
    for _, s in ipairs(route and route.steps or {}) do
        if s.kind == "recipe" and not s.done then
            local pe = s.preEntry
            local item = pe and pe.r and tonumber(pe.r.item)
            for id, n in pairs(s.reagents) do need[id] = (need[id] or 0) + n end
            -- the reserve: its intermediate by its base reagents too
            local spare, preSpare = s.entry and R.Spare(s) or 0, 0
            local function more(id, n) need[id], extra[id] = (need[id] or 0) + n, (extra[id] or 0) + n end
            if spare > 0 then
                for _, p in ipairs(s.entry.parts) do
                    if item and p.item == item then
                        preSpare = math.ceil(p.n * spare / math.max(1, tonumber(pe.r.count) or 1) - 1e-6)
                        for _, q in ipairs(pe.parts or {}) do more(q.item, q.n * preSpare) end
                    else
                        more(p.item, p.n * spare)
                    end
                end
            end
            if item and item > 0 and (s.preTimes or 0) + preSpare > 0 then
                local per = math.max(1, tonumber(pe.r.count) or 1)
                local x = inter[item] or { pieces = 0, base = {} }
                x.pieces = x.pieces + ((s.preTimes or 0) + preSpare) * per
                for _, q in ipairs(pe.parts or {}) do x.base[q.item] = q.n / per end
                inter[item] = x
            end
        end
    end
    for item, x in pairs(inter) do
        -- what a step already takes from the bags as it is does not count twice
        local held = math.max(0, R.Have(item) + R.Twinks(item) - (need[item] or 0))
        local used = math.min(held, math.floor(x.pieces + 1e-6))
        if used > 0 then
            for b, per in pairs(x.base) do need[b] = math.max(0, (need[b] or 0) - used * per) end
            need[item] = (need[item] or 0) + used
        end
    end
    local out = R.ShoppingFor(need, route and route.skill)
    for _, e in ipairs(out) do e.spare = extra[e.item] and math.min(e.need, math.ceil(extra[e.item] - 1e-6)) or nil end
    return out
end

-- The same list for any need ({ [item] = count }; the crafting list of the professions page, D-82); skill: the profession whose own crafts count as a source (nil: none).
function R.ShoppingFor(need, skill)
    local out = {}
    for item, n in pairs(need) do
        local count = math.ceil(n - 1e-6)
        if count > 0 then
            local have, twinks = R.Have(item), R.Twinks(item)
            local price, vendors = R.Price(item)
            local kind, from = R.Source(item, skill)
            out[#out + 1] = { item = item, need = count, have = have, twinks = twinks,
                missing = math.max(0, count - have - twinks), price = price, vendors = vendors, kind = kind, from = from,
                enough = have >= count, market = not price and R.Market(item) or nil }
        end
    end
    table.sort(out, function(a, b)
        if a.need ~= b.need then return a.need > b.need end
        return a.item < b.item
    end)
    return out
end
end)
