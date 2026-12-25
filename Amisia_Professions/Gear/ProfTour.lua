-- The shopping tour for the way of a profession (F-377, D-286, docs/specs/2026-12-25-guenstigster-weg.md): what one part of the way still needs, with its reserve,
-- as stops one after the other: from the alts, the bank, the auction house, the mailbox, the vendors, the trainer. A stop is done when its things are there; the
-- arrow goes on by itself. It starts with the player's click and ends by it, or when nothing is left. Nothing is sent.
-- What was bought at the auction house counts as on its way until it is in the bags (the client tells each purchase), three days at most.
-- AmisiaDB.prof.lists[<character>].tour = { skill, at, skip = { [stop key] = true }, old = the waypoint before } and .mail = { [item] = { n, have, at } }.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Pr, Route, LS = ns.Prof, ns.ProfRoute, ns.LevelStep

local TR = {
    MAIL_DAYS = 3,
    WAIT = 0.3,        -- seconds before a refresh after a change
    LOGIN = 8,         -- seconds after the login before a saved tour goes on
}
ns.ProfTour = TR

local plan             -- the last look: { skill, stops, need = { [item] = pieces }, buy = { [item] = pieces at vendors }, total, first (the stops at the start) }
local current          -- the key of the stop the arrow points to

local function epoch() return type(time) == "function" and time() or 0 end
local function saved(create)
    local l = Pr.CharLists(create)
    return l
end
local function tour()
    local l = saved(false)
    return l and type(l.tour) == "table" and l.tour or nil
end

function TR.Active()
    local t = tour()
    return t and tonumber(t.skill) or nil
end
function TR.Plan() return TR.Active() and plan and plan.skill == TR.Active() and plan or nil end
-- What the running tour needs of each item ({ [item] = pieces }), for the merchant's and the auction house's window; nil without one for this skill line.
function TR.NeedFor(skill)
    local p = TR.Plan()
    return p and p.skill == skill and p.need or nil
end

-- The mail
local lastHave = {}    -- what was held when the auction house opened: a purchase may be in the bags before the client tells of it
-- The pieces of an item bought and not in the bags yet.
function TR.Mail(item)
    local l = saved(false)
    local m = l and type(l.mail) == "table" and l.mail[item]
    if type(m) ~= "table" then return 0 end
    local have = Route.Have(item)
    if have > (m.have or 0) then m.n = m.n - (have - m.have) end
    m.have = have
    if m.n <= 0 or epoch() - (m.at or 0) > TR.MAIL_DAYS * 86400 then
        l.mail[item] = nil
        return 0
    end
    return m.n
end
local function bought(item, n)
    item, n = tonumber(ns.Plain(item)), tonumber(ns.Plain(n))
    if not item or not n or n < 1 or n > 1e6 then return end
    if #Pr.UsedIn(item) == 0 and not Route.Tradable(item) then return end
    local have = Route.Have(item)
    if lastHave[item] and have >= lastHave[item] + n then   -- there already
        lastHave[item] = have
        return
    end
    local l = saved(true)
    l.mail = type(l.mail) == "table" and l.mail or {}
    l.mail[item] = { n = TR.Mail(item) + n, have = have, at = epoch() }
    ns.Fire("PROF_LISTS_CHANGED")
end
TR._bought = bought    -- tests

-- The stops
local function span(route)
    local how = ns.Get("prof.tourSpan")
    local out, tier = {}, nil
    for _, s in ipairs(route.steps) do
        if not s.done then
            if s.kind == "trainer" then
                if #out > 0 and how ~= "all" then break end
                tier = tier or (#out == 0 and s) or nil
            elseif s.kind ~= "gap" then
                out[#out + 1] = s
                if how == "step" and s.kind == "recipe" then break end
            end
        end
    end
    return out, tier
end

local function vendorOf(npc) return npc and npc.point and "vendor:" .. tostring(npc.id) or "vendor:?" end

-- The fewest vendors for what is to be bought at vendors: always the one who sells the most of the rest, of those the nearest.
local function vendorStops(list)
    local out, rest = {}, {}
    for _, x in ipairs(list) do rest[#rest + 1] = x end
    while #rest > 0 do
        local sells, by = {}, {}
        for _, x in ipairs(rest) do
            for _, npc in ipairs(x.vendors or {}) do
                if npc.point then sells[npc.id], by[npc.id] = (sells[npc.id] or 0) + 1, npc end
            end
        end
        local most, points, owner = 0, {}, {}
        for _, n in pairs(sells) do most = math.max(most, n) end
        for id, n in pairs(sells) do
            if n == most then
                points[#points + 1] = by[id].point
                owner[by[id].point] = by[id]
            end
        end
        table.sort(points, function(a, b) return owner[a].id < owner[b].id end)
        local point = ns.MapNearest and ns.MapNearest(points) or points[1]
        local npc = point and owner[point]
        local stop, left = { key = vendorOf(npc), kind = "vendor", npc = npc, name = npc and npc.name or L["Händler (Ort unbekannt)"], point = npc and npc.point, items = {} }, {}
        for _, x in ipairs(rest) do
            local here = npc == nil
            for _, v in ipairs(x.vendors or {}) do here = here or (npc and v.id == npc.id) end
            if here then stop.items[#stop.items + 1] = x else left[#left + 1] = x end
        end
        out[#out + 1] = stop
        rest = left
    end
    return out
end

-- The nearest stop first, then the nearest to the player again once he is there.
local function byDistance(stops)
    local out, points, owner = {}, {}, {}
    for _, s in ipairs(stops) do
        if s.point then
            points[#points + 1] = s.point
            owner[s.point] = s
        end
    end
    while #points > 0 do
        local p = ns.MapNearest and ns.MapNearest(points) or points[1]
        out[#out + 1] = owner[p]
        for i, x in ipairs(points) do if x == p then table.remove(points, i) break end end
    end
    for _, s in ipairs(stops) do if not s.point then out[#out + 1] = s end end
    return out
end

-- The stops still to make for a way: { { key, kind, name, point, items = { { item, need, bags, bank, twinks, missing, price, recipe } }, learn = { recipe }, tier } }.
function TR.Work(route, skip)
    local steps, tier = span(route)
    local rank = Pr.Rank(route.skill) or 0
    local at = { twinks = {}, bank = {}, auction = {}, mail = {}, vendor = {} }
    local need, buy, total = {}, {}, 0
    local function want(item, n, e)
        need[item] = (need[item] or 0) + n
        local bags = LS.InBags(item)
        local have = math.max(bags, Route.Have(item))
        local mail = TR.Mail(item)
        local x = { item = item, need = n, bags = bags, bank = have - bags, twinks = Route.Twinks(item), recipe = e.recipe }
        local function put(where, missing, more)
            local copy = { missing = missing }
            for k, v in pairs(x) do copy[k] = v end
            for k, v in pairs(more or {}) do copy[k] = v end
            table.insert(at[where], copy)
        end
        if bags < n and x.bank > 0 and not skip.bank then put("bank", math.min(n - bags, x.bank)) end
        if mail > 0 and have < n and not skip.mail then put("mail", math.min(n - have, mail)) end
        local short = n - have - (skip.mail and 0 or mail)
        if x.twinks > 0 and short > 0 and not skip.twinks then
            put("twinks", math.min(short, x.twinks))
            short = short - x.twinks
        end
        if short <= 0 then return end
        local market = e.market
        if e.price and (not market or e.price <= market) then
            put("vendor", short, { price = e.price, vendors = e.vendors })
            buy[item] = (buy[item] or 0) + short
            total = total + e.price * short
        elseif type(ns.PROF_BOP) == "table" and ns.PROF_BOP[item] then
            return     -- bound: nobody sells it, "Woher?" names its places
        else
            put("auction", short, { price = market })
            total = total + (market or 0) * short
        end
    end
    local list = Route.Shopping({ skill = route.skill, steps = steps })
    for _, e in ipairs(list) do
        want(e.item, e.need, { price = e.price, vendors = e.vendors, market = Route.Market(e.item) })
    end
    local learn, seen = {}, {}
    local function teach(entry, known)
        if entry and not known and entry.tier and not seen[entry.r.spell] and (entry.learn or 0) <= rank then
            seen[entry.r.spell] = true
            learn[#learn + 1] = entry.r
        end
    end
    for _, s in ipairs(steps) do
        if s.kind == "buy" and not s.own then
            want(s.item, 1, { recipe = s.recipe, price = not s.market and s.price or nil, vendors = s.vendors, market = s.market and s.price or nil })
        elseif s.kind == "recipe" then
            if (s.preTimes or 0) > 0 then teach(s.preEntry, s.preKnown) end
            teach(s.entry, s.known)
        end
    end
    local stops = {}
    local function service(kind, letter, name)
        if #at[kind] == 0 then return end
        local where = letter and Route.Service(letter)
        stops[#stops + 1] = { key = kind, kind = kind, name = name, point = where and where.point, items = at[kind] }
    end
    service("twinks", nil, L["Von deinen Twinks schicken"])
    service("bank", "B", L["Bank"])
    service("auction", "A", L["Auktionshaus"])
    service("mail", "M", L["Briefkasten"])
    for _, s in ipairs(byDistance(vendorStops(at.vendor))) do stops[#stops + 1] = s end
    if #learn > 0 or tier then
        local npc = LS.TierTeacher(route.skill, tier and tier.tier)
        stops[#stops + 1] = { key = "trainer", kind = "trainer", name = npc and npc.name or L["Lehrer"], npc = npc, point = npc and npc.point, items = {}, learn = learn, tier = tier }
    end
    local open = {}
    for _, s in ipairs(stops) do if not skip[s.key] then open[#open + 1] = s end end
    return { skill = route.skill, stops = open, need = need, buy = buy, total = total }
end

function TR.Current()
    local p = TR.Plan()
    if not p then return nil end
    for i, s in ipairs(p.stops) do if s.key == current then return s, i end end
    return p.stops[1], 1
end

local function point()
    local s = TR.Current()
    local key = s and s.key or nil
    if key == current then return end
    current = key
    if s and s.point and ns.MapSetPoint then ns.MapSetPoint(s.point, s.name) end
end

local function vendorSwitch()
    local p = AmisiaDB and AmisiaDB.settings and AmisiaDB.settings.professions
    return type(p) == "table" and p.routeVendor and true or false
end

-- Looks again what is left; done(plan) at once or some frames later. Keeps the last look while a fight holds the way back.
function TR.Refresh(done)
    local skill = TR.Active()
    if not skill then return end
    local route
    local function work() route = Route.Get(skill, vendorSwitch(), true) end
    local function over()
        if TR.Active() ~= skill then return end
        route = Route.Get(skill, vendorSwitch(), true)
        if not route then return end
        local t = tour()
        local new = TR.Work(route, type(t.skip) == "table" and t.skip or {})
        new.first = math.max(plan and plan.skill == skill and plan.first or 0, #new.stops)
        plan = new
        Route.Mark(skill, "window", true)
        if #plan.stops == 0 then
            TR.Stop(true)
        else
            point()
        end
        ns.Fire("PROF_TOUR")
        if done then done(plan) end
    end
    if ns.Slices.Run("proftour", skill, work, over, function() return TR.Active() == skill end) then over() end
end

-- Begins a tour with the player's click. false when the profession has no way.
function TR.Start(skill)
    skill = tonumber(skill)
    if not skill or not Route.Has(skill) or not Pr.Rank(skill) then return false end
    local l = saved(true)
    local old = ns.MapTarget and ns.MapTarget()
    l.tour = { skill = skill, at = epoch(), skip = {}, old = type(old) == "table" and { map = old.map, x = old.x, y = old.y, label = old.label } or nil }
    plan, current = nil, nil
    TR.Refresh(function(p)
        if #p.stops > 0 then
            ns.msg(L["Einkaufstour für %s: %d Halte, etwa %s."]:format(Pr.Name(skill), #p.stops, Pr.Money(math.floor(p.total + 0.5))))
        end
    end)
    ns.Fire("PROF_LISTS_CHANGED")
    return true
end

-- Ends it: finished (nothing left) or by hand. The waypoint goes back to what it was before, unless the player set another one meanwhile.
function TR.Stop(finished)
    local t = tour()
    if not t then return end
    local s = TR.Current()
    saved(false).tour = nil
    local target = ns.MapTarget and ns.MapTarget()
    if type(target) == "table" and (finished or (s and s.point and target.map == s.point.map and target.x == s.point.x and target.y == s.point.y)) then
        if type(t.old) == "table" and type(t.old.map) == "number" then ns.MapSetPoint(t.old, t.old.label) else ns.MapClearTarget() end
    end
    if finished then ns.msg(L["Einkaufstour fertig: für %s ist alles da."]:format(Pr.Name(t.skill))) end
    plan, current = nil, nil
    ns.Slices.Stop("proftour")
    ns.Fire("PROF_LISTS_CHANGED")
    ns.Fire("PROF_TOUR")
end

-- Leaves the stop out; the things of the bank, the alts or the mail are bought then.
function TR.Skip()
    local t, s = tour(), TR.Current()
    if not t or not s then return end
    t.skip = type(t.skip) == "table" and t.skip or {}
    t.skip[s.key] = true
    current = nil
    TR.Refresh()
end

-- Whether the part of the way ahead still needs shopping (for the button that starts a tour): the number of stops, from the kept way only.
function TR.Open(skill, route)
    if TR.Active() then return 0 end
    return route and #TR.Work(route, {}).stops or 0
end

-- What a vendor should sell the player on the tour: { [item] = pieces }, nil when Amisia does not buy by itself.
function TR.Buying()
    local p = TR.Plan()
    return p and ns.Get("prof.tourBuy") and next(p.buy) and p.buy or nil
end

local due = false
function TR.Soon(wait)
    if due or not TR.Active() then return end
    due = true
    C_Timer.After(wait or TR.WAIT, ns.Perf.Wrap("ProfTour", function()
        due = false
        TR.Refresh()
    end))
end
local function soon() TR.Soon() end
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "MAIL_INBOX_UPDATE", "BANKFRAME_CLOSED" }) do ns.OnEvent(event, soon) end
for _, name in ipairs({ "PROF_CHANGED", "PROF_LISTS_CHANGED", "AH_PRICES", "SETTING" }) do ns.Listen(name, soon) end
ns.OnEvent("PLAYER_ENTERING_WORLD", function() TR.Soon(TR.LOGIN) end)

-- The purchases at the auction house: materials by item and number, single things (recipes) by their auction, whose item the list of offers told before.
local auctions = {}
ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    auctions, lastHave = {}, {}
    local p = TR.Plan()
    for item in pairs(p and p.need or {}) do lastHave[item] = Route.Have(item) end
end)
ns.OnEvent("COMMODITY_PURCHASED", function(item, n) bought(item, n) end)
ns.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", function(key)
    local C = _G.C_AuctionHouse
    if type(C) ~= "table" or type(key) ~= "table" or type(C.GetItemSearchResultInfo) ~= "function" or type(C.GetNumItemSearchResults) ~= "function" then return end
    local ok, count = pcall(C.GetNumItemSearchResults, key)
    for i = 1, math.min(ok and tonumber(ns.Plain(count)) or 0, 100) do
        local good, r = pcall(C.GetItemSearchResultInfo, key, i)
        local id = good and type(r) == "table" and tonumber(ns.Plain(r.auctionID))
        if id then auctions[id] = { tonumber(ns.Plain(key.itemID)), math.max(1, tonumber(ns.Plain(r.quantity)) or 1) } end
    end
end)
ns.OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", function(id)
    local x = auctions[tonumber(ns.Plain(id)) or 0]
    if not x then return end
    auctions[tonumber(ns.Plain(id))] = nil
    bought(x[1], x[2])
end)

-- The state for the levelling window (UI/LevelWindow.lua), in the shape of LevelStep's; nil without a tour or while it is worked out.
function TR.State()
    local p = TR.Plan()
    local s = TR.Current()
    if not p or not s then return nil end
    local zone = s.point and Pr.ZoneName(s.point.map)
    local out = { kind = "tour", skill = p.skill, mats = {}, stop = s, label = L["Einkaufstour, noch %d Halte"]:format(#p.stops), name = s.name,
        icon = {}, action = s.point and { kind = "way", point = s.point, name = s.name } or nil }
    if #p.stops == 1 then out.label = L["Einkaufstour, letzter Halt"] end
    out.sub = zone or ""
    if s.kind == "auction" then out.sub = out.sub .. (zone and " · " or "") .. L["dort kaufst du selbst"] end
    if s.kind == "vendor" and ns.Get("prof.tourBuy") then out.sub = out.sub .. (zone and " · " or "") .. L["Amisia kauft beim Ansprechen"] end
    for i, x in ipairs(s.items) do
        local more
        if s.kind == "auction" then more = x.price and L["gerechnet mit %s je Stück"]:format(Pr.Money(math.floor(x.price + 0.5))) or L["Preis noch unbekannt"]
        elseif s.kind == "vendor" and x.price then more = L["%s je Stück"]:format(Pr.Money(x.price)) end
        out.mats[i] = { item = x.item, need = x.missing, bags = 0, bank = 0, twinks = 0, more = more, count = x.missing }
    end
    if s.kind == "trainer" then
        local names = {}
        if s.tier then names[1] = s.tier.name end
        for _, r in ipairs(s.learn) do names[#names + 1] = Pr.RecipeName(r) end
        out.sub = (zone and (zone .. " · ") or "") .. L["lernen: %s"]:format(table.concat(names, ", "))
    end
    local after = p.stops[2]
    if after and after.key == s.key then after = p.stops[1] end
    out.next = after and L["Danach: %s"]:format(after.name) or nil
    return out
end
end)
