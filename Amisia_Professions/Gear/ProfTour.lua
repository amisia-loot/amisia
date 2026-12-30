-- The shopping tour for the way of a profession (F-377, D-286, docs/specs/2026-12-25-guenstigster-weg.md): what one part of the way still needs, with its reserve,
-- as stops one after the other: from the alts, the bank, the auction house, the mailbox, the vendors, the trainer. A stop is done when its things are there; the
-- arrow goes on by itself. It starts with the player's click and ends by it, or when nothing is left. Nothing is sent.
-- At the stop "Auktionshaus" the levelling window's button reads the prices and buys a material per click (F-411, Gear/AhBuy.lua).
-- Without a tour the same stop stands in the levelling window while the auction house is open (F-420, prof.ahLevel, off by default): what a profession still
-- lacks from there, bought in the same way (TR.Visit, TR.Auction). Nothing of it is saved, the arrow stays where it is.
-- What was bought at the auction house counts as on its way until it is in the bags (the client tells each purchase), three days at most.
-- AmisiaDB.prof.lists[<character>].tour = { skill, at, skip = { [stop key or "item:<id>"] = true }, old = the waypoint before, point = the one the tour set last,
-- alts = { [item] = what the alts held at the last look } } and .mail = { [item] = { n, have, at } }.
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

-- The auction house without a tour: { skill, none = { [skill] = nothing to buy there }, plan = { skill, stops = { the stop } } }, nil while it is closed.
local visit
function TR.Visit() return not TR.Active() and visit and visit.plan and visit.plan.skill or nil end
-- The stop at the auction house the tour stands at, or that of the visit without a tour: stop, skill line, the look it is from.
function TR.Auction()
    if TR.Active() then
        local s, p = TR.Current(), TR.Plan()
        if s and s.kind == "auction" then return s, p.skill, p end
        return nil
    end
    local p = visit and visit.plan
    if p then return p.stops[1], p.skill, p end
end

-- What the running tour needs of each item ({ [item] = pieces }), for the merchant's and the auction house's window; nil without one for this skill line.
function TR.NeedFor(skill)
    local p = TR.Plan()
    return p and p.skill == skill and p.need or nil
end

-- The mail
local lastHave = {}    -- what was held when the auction house opened: a purchase may be in the bags before the client tells of it
local arrivals = 0     -- counts the openings of mailbox and auction house
local arriving = false -- the mailbox or the auction house is open: only then a fuller bag is mail that came (what a vendor sold or a mob dropped is none)
local function entry(item)
    local l = saved(false)
    if not l or type(l.mail) ~= "table" then return nil end
    local m = l.mail[item]
    if type(m) == "table" and type(m.n) == "number" and type(m.have) == "number" and type(m.at) == "number"
        and m.n > 0 and epoch() - m.at <= TR.MAIL_DAYS * 86400 then return m, l end
    l.mail[item] = nil
end
-- The pieces of an item bought (or sent by an alt) and not in the bags yet.
function TR.Mail(item)
    local m = entry(item)
    return m and m.n or 0
end
-- Looks what came of it, for every item on its way.
function TR.CountMail()
    local l = saved(false)
    if not l or type(l.mail) ~= "table" then return end
    local items = {}
    for item in pairs(l.mail) do items[#items + 1] = item end
    for _, item in ipairs(items) do
        local m = entry(item)
        if m then
            local have = Route.Have(item)
            if arriving and have > m.have then m.n = m.n - (have - m.have) end
            m.have = have
            if m.n <= 0 then l.mail[item] = nil end
        end
    end
    if next(l.mail) == nil then l.mail = nil end
end
local function onItsWay(item, n)
    local l = saved(true)
    local before = TR.Mail(item)
    l.mail = type(l.mail) == "table" and l.mail or {}
    l.mail[item] = { n = before + n, have = Route.Have(item), at = epoch() }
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
    onItsWay(item, n)
    ns.Fire("PROF_LISTS_CHANGED")
end
TR._bought = bought    -- tests

-- The stops
local function span(route, rank)
    local how = ns.Get("prof.tourSpan")
    local out, tier = {}, nil
    for _, s in ipairs(route.steps) do
        if not s.done then
            if s.kind == "trainer" then
                if #out > 0 and how ~= "all" then break end
                -- only a tier he teaches at this rank (behind a gap it is not to be had yet)
                tier = tier or (#out == 0 and (s.at or 0) <= rank and s) or nil
            elseif s.kind ~= "gap" then
                out[#out + 1] = s
                if how == "step" and s.kind == "recipe" then break end
            end
        end
    end
    return out, tier
end

local function vendorOf(npc) return npc and npc.point and "vendor:" .. tostring(npc.id) or "vendor:?" end

-- The fewest vendors for what is to be bought at vendors: always the one who sells the most of the rest, of those the one the arrow points to already, else the nearest.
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
        for _, p in ipairs(points) do if vendorOf(owner[p]) == current then point = p end end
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

-- need: what the merchant's and the auction house's windows go by: what is left out of bank and mail by a skip is asked for on top, as they count both.
-- buy: { [item] = { n, price, alts = pieces the alts send } } at vendors. left: { [item] = pieces } nobody will bring: bound, or its stop skipped.
-- The stops still to make for a way: { { key, kind, name, point, items = { { item, need, bags, bank, twinks, missing, price, recipe } }, learn = { recipe }, tier } }.
function TR.Work(route, skip)
    local rank = Pr.Rank(route.skill) or 0
    local steps, tier = span(route, rank)
    local at = { twinks = {}, bank = {}, auction = {}, mail = {}, vendor = {} }
    local need, buy, left, total = {}, {}, {}, 0
    local function want(item, n, e)
        local bags = LS.InBags(item)
        local have = math.max(bags, Route.Have(item))
        local mail = TR.Mail(item)
        local out = (skip.bank and have - bags or 0) + (skip.mail and mail or 0)
        need[item] = n + out
        local x = { item = item, need = n, bags = bags, bank = have - bags, twinks = Route.Twinks(item), recipe = e.recipe }
        local function put(where, missing, more)
            local copy = { missing = missing }
            for k, v in pairs(x) do copy[k] = v end
            for k, v in pairs(more or {}) do copy[k] = v end
            table.insert(at[where], copy)
        end
        if bags < n and x.bank > 0 and not skip.bank then put("bank", math.min(n - bags, x.bank)) end
        if mail > 0 and have < n and not skip.mail then put("mail", math.min(n - have, mail)) end
        local short = n - (skip.bank and bags or have) - (skip.mail and 0 or mail)
        local alts = 0
        if x.twinks > 0 and short > 0 and not skip.twinks then
            alts = x.twinks
            put("twinks", math.min(short, alts))
            short = short - alts
        end
        if short <= 0 then return end
        local market = e.market
        if skip["item:" .. item] then
            left[item] = short
            need[item] = n + out - short
            return
        end
        if e.price and (not market or e.price <= market) then
            put("vendor", short, { price = e.price, vendors = e.vendors })
            buy[item] = { n = short, price = e.price, alts = alts }
            total = total + e.price * short
        elseif type(ns.PROF_BOP) == "table" and ns.PROF_BOP[item] then
            left[item] = short   -- bound: nobody sells it, "Woher?" names its places
        elseif skip.auction then
            left[item] = short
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
    local function teach(e, known)
        if e and not known and e.tier and not seen[e.r.spell] and (e.learn or 0) <= rank then
            seen[e.r.spell] = true
            learn[#learn + 1] = e.r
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
        -- who teaches it (F-412): the tier to learn, else the highest tier of the recipes to learn
        local ask = tier and tier.tier
        if not ask then
            for _, r in ipairs(learn) do ask = math.max(ask or 0, LS.RecipeTier(r) or 0) end
        end
        local where = LS.TierWhere(route.skill, ask and ask > 0 and ask or nil)
        local npc = where and where.npc
        stops[#stops + 1] = { key = "trainer", kind = "trainer", name = npc and npc.name or L["Lehrer"], npc = npc, point = npc and npc.point, items = {}, learn = learn, tier = tier }
    end
    local open = {}
    for _, s in ipairs(stops) do if not skip[s.key] then open[#open + 1] = s end end
    return { skill = route.skill, stops = open, need = need, buy = buy, left = left, total = total }
end

function TR.Current()
    local p = TR.Plan()
    if not p then return nil end
    for i, s in ipairs(p.stops) do if s.key == current then return s, i end end
    return p.stops[1], 1
end

-- Whether the waypoint is still the one the tour set last.
local function ours(t)
    local target = ns.MapTarget and ns.MapTarget()
    return type(target) == "table" and type(t.point) == "table" and target.map == t.point.map and target.x == t.point.x and target.y == t.point.y
end
local function point()
    local s, t = TR.Current(), tour()
    local key = s and s.key or nil
    if key == current or not t then return end
    current = key
    if s and s.point and ns.MapSetPoint then
        t.point = { map = s.point.map, x = s.point.x, y = s.point.y }
        ns.MapSetPoint(s.point, s.name)
    elseif ours(t) and ns.MapClearTarget then   -- a stop without a place: the arrow does not go on pointing to the last one
        ns.MapClearTarget()
    end
end

-- What the alts held at the last look and hold no more was sent: on its way like a purchase.
local function altsSent(t)
    for item, was in pairs(type(t.alts) == "table" and t.alts or {}) do
        local n = Route.Twinks(item)
        if type(was) == "number" and n < was then onItsWay(item, was - n) end
    end
end
local function altsHold(t, list)
    t.alts = {}
    for item in pairs(list) do t.alts[item] = Route.Twinks(item) end
end

-- "5x Dämonische Rune, 2x ...": what the tour does not bring.
local function leftText(list)
    local out = {}
    for item, n in pairs(list) do out[#out + 1] = n .. "x " .. (ns.ItemName and ns.ItemName(item) or tostring(item)) end
    table.sort(out)
    return table.concat(out, ", ")
end

-- The visit without a tour: the first profession to level that still lacks something from the auction house, the one shown last first; it stays with the one
-- it shows as long as that lacks something.
local function look()
    local v = visit
    local skill
    local list = ns.Get("prof.ahLevel") == true and ns.AhPrices.On() and Pr.Available() and Route.Levelling() or {}
    for _, s in ipairs(list) do
        if not v.none[s] and (not skill or s == v.skill) then skill = s end
    end
    if not skill then
        if v.plan then
            v.plan = nil
            ns.Fire("PROF_TOUR")
        end
        return
    end
    v.skill = skill
    local function work() Route.Get(skill, Route.VendorOn(), true) end
    local function over()
        if visit ~= v or v.skill ~= skill or TR.Active() then return end
        local route = Route.Get(skill, Route.VendorOn(), true)
        if not route then return end
        TR.CountMail()
        local at
        for _, s in ipairs(TR.Work(route, {}).stops) do if s.kind == "auction" then at = s end end
        if not at then
            v.none[skill] = true
            return look()
        end
        v.plan = { skill = skill, stops = { at } }
        ns.Fire("PROF_TOUR")
    end
    if ns.Slices.Run("profvisit", skill, work, over, function() return visit == v and v.skill == skill and not TR.Active() end) then over() end
end

-- Whether another profession may lack something from the auction house too, and the change to it (the player's click).
local function others()
    local out, mine = {}, visit.skill
    for _, s in ipairs(Route.Levelling()) do
        if s ~= mine and not visit.none[s] then out[#out + 1] = s end
    end
    -- round by their numbers: Levelling puts the one shown last first, by that order two would take turns and a third never come
    table.sort(out, function(a, b)
        if (a > mine) ~= (b > mine) then return a > mine end
        return a < b
    end)
    return out
end
function TR.CanSwitch() return TR.Visit() ~= nil and #others() > 0 end
function TR.Switch()
    if not TR.CanSwitch() then return end
    visit.skill = others()[1]
    look()
end

local announce         -- the done of a look still under way: a later look that takes its place calls it
-- Looks again what is left; done(plan) at once or some frames later. Keeps the last look while a fight holds the way back.
function TR.Refresh(done)
    local skill = TR.Active()
    announce = done or announce
    if not skill then
        if visit then look() end
        return
    end
    local route
    local function work() route = Route.Get(skill, Route.VendorOn(), true) end
    local function over()
        if TR.Active() ~= skill then return end
        -- the profession was dropped (an empty book only means it is not loaded yet)
        if not Pr.Rank(skill) then
            if #Pr.Own() > 0 then TR.Stop() end
            return
        end
        route = Route.Get(skill, Route.VendorOn(), true)
        if not route then return end
        local t = tour()
        TR.CountMail()
        altsSent(t)
        local new = TR.Work(route, type(t.skip) == "table" and t.skip or {})
        altsHold(t, new.need)
        plan = new
        Route.Mark(skill, "window", true)
        local say = announce
        announce = nil
        if say then say(new) end
        if #new.stops == 0 then return TR.Stop(new) end
        point()
        ns.Fire("PROF_TOUR")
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

-- Ends it: finished (the last look, no stop left) or by hand. The waypoint goes back to what it was before, unless the player set another one meanwhile (it is
-- gone when he arrived and map.autoClear took it).
function TR.Stop(finished)
    local t = tour()
    if not t then return end
    saved(false).tour = nil
    if ns.MapTarget and ns.MapSetPoint and ns.MapClearTarget and type(t.point) == "table" then
        local mine = ours(t)
        if (mine or ns.MapTarget() == nil) and type(t.old) == "table" and type(t.old.map) == "number" then
            ns.MapSetPoint(t.old, t.old.label)
        elseif mine then
            ns.MapClearTarget()
        end
    end
    if type(finished) == "table" then
        if next(finished.left) then
            ns.msg(L["Einkaufstour für %s zu Ende. Es fehlt noch: %s."]:format(Pr.Name(t.skill), leftText(finished.left)))
        else
            ns.msg(L["Einkaufstour fertig: für %s ist alles da."]:format(Pr.Name(t.skill)))
        end
    end
    plan, current, announce = nil, nil, nil
    ns.Slices.Stop("proftour")
    if visit then visit.plan, visit.none = nil, {} end   -- worked out before the tour
    ns.Fire("PROF_LISTS_CHANGED")
    ns.Fire("PROF_TOUR")
end

-- Leaves the stop out; the things of the bank, the alts or the mail are bought then.
function TR.Skip()
    local t, s = tour(), TR.Current()
    if not t or not s then return end
    t.skip = type(t.skip) == "table" and t.skip or {}
    -- a vendor's things by themselves: another vendor is no way round
    if s.kind == "vendor" then
        for _, x in ipairs(s.items) do t.skip["item:" .. x.item] = true end
    else
        t.skip[s.key] = true
    end
    current = nil
    TR.Refresh()
end

-- Whether the part of the way ahead still needs shopping (for the button that starts a tour): the number of stops, from the kept way only.
function TR.Open(skill, route)
    if TR.Active() then return 0 end
    return route and #TR.Work(route, {}).stops or 0
end

-- What a vendor should sell the player on the tour: { [item] = { n, price } } as last planned, nil when Amisia does not buy by itself. How many are really missing is
-- asked right before a purchase (TR.Short): the last look may be older than the last purchase.
function TR.Short(item)
    local p = TR.Plan()
    local n = p and p.buy[item] and p.need[item]
    return n and math.max(0, n - p.buy[item].alts - Route.Have(item) - ns.ProfNeeds.Coming(item)) or 0
end
function TR.Buying()
    local p = TR.Plan()
    return p and ns.Get("prof.tourBuy") and next(p.buy) and p.buy or nil
end

local due, seq = nil, 0
function TR.Soon(wait)
    if not TR.Active() and not visit then return end
    local at = GetTime() + (wait or TR.WAIT)
    if due and due <= at then return end
    due, seq = at, seq + 1
    local mine = seq   -- an earlier one takes the place of a later one still waiting
    C_Timer.After(at - GetTime(), ns.Perf.Wrap("ProfTour", function()
        if mine ~= seq then return end
        due = nil
        TR.Refresh()
    end))
end
local function soon() TR.Soon() end
-- (the mail before the tour's look, and without a tour too: what came must not count as on its way for days)
ns.OnEvent("BAG_UPDATE_DELAYED", function() TR.CountMail() end)
ns.OnEvent("MAIL_SHOW", function()
    TR.CountMail()
    arriving, arrivals = true, arrivals + 1
end)
ns.OnEvent("MAIL_CLOSED", function()
    local mine = arrivals
    C_Timer.After(1, function()   -- the last pieces may still be on their way into the bags
        TR.CountMail()
        if mine ~= arrivals then return end   -- opened again meanwhile
        arriving = false
    end)
end)
-- An empty mailbox: nothing is on its way that was not taken, sent back or deleted.
ns.OnEvent("MAIL_INBOX_UPDATE", function()
    local l = saved(false)
    if not arriving or not l or not l.mail or type(_G.GetInboxNumItems) ~= "function" then return end
    local ok, n, all = pcall(_G.GetInboxNumItems)
    n, all = ok and tonumber(ns.Plain(n)), ok and tonumber(ns.Plain(all))
    if n ~= 0 or (all or 0) ~= 0 then return end
    local fresh = {}   -- a purchase of the last minutes may not have arrived yet
    for item, m in pairs(l.mail) do if type(m) == "table" and epoch() - (tonumber(m.at) or 0) < 300 then fresh[item] = m end end
    l.mail = next(fresh) and fresh or nil
    ns.Fire("PROF_LISTS_CHANGED")
end)
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "MAIL_INBOX_UPDATE", "BANKFRAME_CLOSED" }) do ns.OnEvent(event, soon) end
for _, name in ipairs({ "PROF_CHANGED", "PROF_LISTS_CHANGED", "AH_PRICES", "SETTING" }) do ns.Listen(name, soon) end
ns.OnEvent("PLAYER_ENTERING_WORLD", function() TR.Soon(TR.LOGIN) end)

-- The purchases at the auction house: materials by item and number, single things (recipes) by their auction, whose item the list of offers told before.
local auctions = {}
ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    TR.CountMail()
    auctions, lastHave, arriving, arrivals = {}, {}, true, arrivals + 1
    local p = TR.Plan()
    for item in pairs(p and p.need or {}) do lastHave[item] = Route.Have(item) end
    visit = { none = {} }
    TR.Soon()
end)
ns.OnEvent("AUCTION_HOUSE_CLOSED", function()
    TR.CountMail()
    arriving = false
    visit = nil
    ns.Slices.Stop("profvisit")
    ns.Fire("PROF_TOUR")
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

-- The rows of a stop's things; lack: what is still to be bought of it (nothing of what lies in the bank, at the alts or in the mail); buy: what Gear/AhBuy.lua says of the stop at the open auction house.
local function rows(s, buy)
    local out, shop = {}, s.kind == "auction" or s.kind == "vendor"
    for i, x in ipairs(s.items) do
        local more
        if buy and buy.more[x.item] then more = buy.more[x.item]
        elseif s.kind == "auction" then more = x.price and L["gerechnet mit %s je Stück"]:format(Pr.Money(math.floor(x.price + 0.5))) or L["Preis noch unbekannt"]
        elseif s.kind == "vendor" and x.price then more = L["%s je Stück"]:format(Pr.Money(x.price)) end
        out[i] = { item = x.item, need = x.missing, bags = 0, bank = 0, twinks = 0, more = more, count = x.missing,
            lack = shop and x.missing or 0 }
    end
    return out
end

-- The same for the auction house without a tour (F-420); nil when nothing is on show there.
local SPAN = { step = L["für den nächsten Schritt"], trainer = L["bis zum nächsten Lehrer"], all = L["für den ganzen Weg"] }
function TR.VisitState()
    local skill = TR.Visit()
    local s = skill and TR.Auction()
    if not s then return nil end
    local buy = ns.AhBuy.State(s)
    return { kind = "auction", skill = skill, stop = s, label = L["Auktionshaus"], name = L["Das fehlt dir noch"], sub = SPAN[ns.Get("prof.tourSpan")] or "",
        icon = {}, mats = rows(s, buy), action = buy and buy.action, note = buy and buy.note, shop = true, switch = TR.CanSwitch() }
end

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
    -- at the open auction house the button reads the prices and buys (F-411); with the prices switched off the player buys himself
    local buy = s.kind == "auction" and ns.AhBuy and ns.AhBuy.State(s) or nil
    if s.kind == "auction" and not buy then
        out.sub = out.sub .. (zone and " · " or "") .. (ns.AhPrices.On() and L["dort Preise holen und per Klick kaufen"] or L["dort kaufst du selbst"])
    end
    if s.kind == "vendor" and ns.Get("prof.tourBuy") then out.sub = out.sub .. (zone and " · " or "") .. L["Amisia kauft beim Ansprechen"] end
    out.mats = rows(s, buy)
    if s.kind == "trainer" then
        local names = {}
        if s.tier then names[1] = s.tier.name end
        for _, r in ipairs(s.learn) do names[#names + 1] = Pr.RecipeName(r) end
        out.sub = (zone and (zone .. " · ") or "") .. L["lernen: %s"]:format(table.concat(names, ", "))
    end
    if buy then out.action, out.note = buy.action, buy.note end
    local after = p.stops[2]
    if after and after.key == s.key then after = p.stops[1] end
    out.next = after and L["Danach: %s"]:format(after.name) or nil
    return out
end
end)
