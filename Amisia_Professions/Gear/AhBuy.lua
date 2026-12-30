-- Buying at the auction house on the shopping tour (F-411, D-312): at the tour's stop "Auktionshaus" the levelling window's button first reads the prices
-- ("Preise holen": everything the profession's way could use, then the offers for the stop's amounts, Gear/AhPrices.lua), then buys one material per click:
-- the cheapest offers for the amount the stop names. The client takes the start of a purchase only from a click (StartCommoditiesPurchase, PlaceBid); for a
-- material it then names the binding price, and only when that is what the button said (B.SLACK) Amisia confirms. Nothing is bought without a click, nothing
-- outside a started tour, never the player's own auctions, no offer far above the others (B.DEAR), no single thing dearer than the way reckoned with.
-- What was bought the tour hears by itself (Gear/ProfTour.lua). Nothing is saved, nothing is sent. Event AH_BUY: the button's state changed.
-- F-418: the same for one material by itself, with a tour or without: Shift-click on a material's row of the levelling window at the open auction house
-- shows it in the client's list and reads its offers, the next Shift-click buys the amount the row lacks at the price it named (B.ItemState, B.ItemClick).
-- F-420: fewer than what is missing, as the player set it for this purchase (B.Want); and the same stop without a tour, for the profession the levelling
-- window shows at the auction house (TR.Auction).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Pr, A, TR, R = ns.Prof, ns.AhPrices, ns.ProfTour, ns.ProfRoute

local B = {
    SLACK = 1.02,     -- the binding price may be so much above what the button said
    DEAR = 3,         -- offers above so many times the price of the amount's middle piece are left alone
    WAIT = 8,         -- seconds an answer may take
    ROWS = 500,       -- offers read of one material
}
ns.AhBuy = B

local open = false    -- the auction house is open
local offers = {}     -- this visit: [item] = { rows = { { price, pieces }, ... } } cheapest first, or { auction = id, price = buyout }, without the player's own
local fair = {}       -- this visit: [item] = the lowest price of the middle piece seen: what is left after a purchase does not become "the usual price"
local settling = {}   -- [item] = the tour's look a purchase was made at: not offered again before the tour counted it
local want = {}       -- [item] = fewer pieces than are missing, set by the player for the next purchase of it (F-420)
local partly = {}     -- this visit: [item] = bought with such an amount: its rest is offered after everything else
local pending         -- the running purchase: { item, n, total, single (its auction), state = "quote" | "buying", serial }
local word            -- what the last try came to, said in the window until the next click
local full            -- the skill line whose whole way was asked for at this visit
local chain = false   -- after that: read the offers of what the stop still lacks, without another click

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end
local function api(name) return type(_G.C_AuctionHouse) == "table" and _G.C_AuctionHouse[name] or nil end
local function num(v) return tonumber(ns.Plain(v)) end
local function changed() ns.Fire("AH_BUY") end
local function itemName(item) return ns.ItemName and ns.ItemName(item) or tostring(item) end

-- The stop at the auction house while it is open, of the tour or of the visit without one, its skill line and the look it is from; nil otherwise or with the
-- prices switched off.
local function stop()
    if not open or not A.On() then return nil end
    return TR.Auction()
end

-- A material or recipe item of a profession: only their offers are kept.
local function ours(item) return #Pr.UsedIn(item) > 0 or R.Tradable(item) end

-- What n pieces cost from the cheapest offers, and how many of them there are: pieces, copper. part: only so many of the n; what is far too dear is still
-- told by the whole amount (a bait of one cheap piece would make every other offer look dear).
local function pick(item, n, limit, part)
    local o = offers[item]
    if not o then return 0, 0 end
    if o.auction then
        -- a single thing: the way was reckoned with a price; a dearer one may make another way the cheaper
        if limit and o.price > limit * B.SLACK then return 0, 0, o.price end
        return 1, o.price
    end
    -- (fewer on offer than needed: the middle piece of those)
    local all, seen, mid = 0, 0, nil
    for _, r in ipairs(o.rows) do all = all + r[2] end
    for _, r in ipairs(o.rows) do
        seen = seen + r[2]
        if seen * 2 >= math.min(n, all) then
            mid = r[1]
            break
        end
    end
    if not mid then return 0, 0 end
    fair[item] = math.min(fair[item] or mid, mid)
    n = math.min(n, part or n)
    local got, sum = 0, 0
    for _, r in ipairs(o.rows) do
        if r[1] > fair[item] * B.DEAR then break end
        local k = math.min(r[2], n - got)
        got, sum = got + k, sum + k * r[1]
        if got >= n then break end
    end
    return got, sum
end

-- The amount the next purchase takes of the n missing: pieces, copper, the price of a single thing that is too dear, how many it could be at most.
local function take(item, n, limit)
    local got, total, dear = pick(item, n, limit)
    if want[item] and want[item] < got then
        local fewer, sum = pick(item, n, limit, want[item])
        return fewer, sum, nil, got
    end
    return got, total, dear, got
end

-- Sets how many pieces of a material the next purchase takes (F-420): 1 .. what is missing and on offer; that or nil takes all again. The amount goes with
-- the purchase and with the auction house.
function B.Want(item, n, max)
    item, n = tonumber(item), tonumber(n)
    if not open or not item or (pending and pending.item == item) then return end
    n = n and math.max(1, math.floor(n)) or nil
    if n and max and n >= max then n = nil end
    if want[item] == n then return end
    want[item] = n
    changed()
end

-- The window's part for the stop s (Gear/ProfTour.lua TR.State): { action = { kind = "ahread" | "ahbuy", busy, text, item, n, total, max = the most n can
-- be }, more = { [item] = the grey line under a material }, note }; nil while the auction house is closed.
function B.State(s)
    local now, skill, plan = stop()
    if not s or s ~= now then return nil end
    for item, at in pairs(settling) do if at ~= plan then settling[item] = nil end end
    local out = { more = {}, unread = {} }
    local offer, rest, lacking = nil, nil, {}
    for _, x in ipairs(s.items) do
        if settling[x.item] then
            out.more[x.item] = L["gekauft"]
        elseif not offers[x.item] then
            out.unread[#out.unread + 1] = x
        else
            local n, total, dear, max = take(x.item, x.missing, x.recipe and x.price or nil)
            if dear then
                out.more[x.item] = L["kostet jetzt %s: das kaufst du selbst, wenn du willst"]:format(Pr.Money(dear))
            elseif n <= 0 then
                out.more[x.item] = L["nicht im Angebot"]
                lacking[#lacking + 1] = itemName(x.item)
            else
                out.more[x.item] = B._line(n, total, max, x.missing)
                local o = { kind = "ahbuy", item = x.item, n = n, total = total, max = max, auction = offers[x.item].auction }
                if partly[x.item] then rest = rest or o else offer = offer or o end
            end
        end
    end
    offer = offer or rest
    local notes = {}
    if word then notes[1] = word end
    if pending then
        out.action = { kind = "ahbuy", busy = true, text = L["Kauft ..."] }
    elseif A.Busy() then
        local at, of = A.Progress()
        out.action = { kind = "ahread", busy = true,
            text = A.Prof() and (at and L["%s: %d von %d ..."]:format(Pr.Name(A.Prof()), at, of) or L["Rechnet den Weg ..."]) or L["Sucht ..."] }
    elseif offer then
        offer.text = L["%dx %s für %s kaufen"]:format(offer.n, itemName(offer.item), Pr.Money(offer.total))
        out.action = offer
    else
        out.action = { kind = "ahread", text = L["Preise holen"] }
        if #out.unread == 0 and #lacking > 0 then
            notes[#notes + 1] = (TR.Active() and L["Nicht im Angebot: %s. \"Überspringen\" geht ohne das weiter."] or L["Nicht im Angebot: %s."]):format(table.concat(lacking, ", "))
        end
    end
    -- the whole way was asked for: with the new prices another one may be cheaper; the plan never changes by itself (D-277)
    local done = A.Result()
    local save = done and done.skill == skill and not done.failed and R.Saving(done.skill) or nil
    if save then notes[#notes + 1] = L["Neu gerechnet wäre der Weg %s billiger: Berufe > Leveln, \"Neu rechnen\"."]:format(Pr.Money(save)) end
    out.note = #notes > 0 and table.concat(notes, " ") or nil
    return out
end

local function amounts(list)
    local needs = {}
    for _, x in ipairs(list) do needs[#needs + 1] = { x.item, x.missing } end
    return needs
end

-- "Preise holen", with the player's click: the first time of a visit everything the profession's way could use (so the window can say whether the way is
-- still the cheapest), then the offers of what the stop still lacks; later only those.
function B.Read()
    local s, skill = stop()
    if not s or A.Busy() or pending then return false end
    word = nil
    if full ~= skill and A.FetchProf(skill) then
        full, chain = skill, true
        changed()
        return true
    end
    local st = B.State(s)
    local ok = A.FetchAmounts(amounts(#st.unread > 0 and st.unread or s.items), changed)
    changed()
    return ok
end

local function later(mine, fn)
    mine.serial = (mine.serial or 0) + 1
    local serial = mine.serial
    C_Timer.After(B.WAIT, function() if pending == mine and mine.serial == serial then fn() end end)
end

-- Ends the running purchase without one: the client's offer is given back, the item's offers are read anew before it is offered again.
local function drop(text)
    local mine = pending
    if not mine then return end
    if mine.state == "quote" then pcall(api("CancelCommoditiesPurchase")) end
    pending, offers[mine.item], word = nil, nil, text
    if text and not stop() then ns.msg(text) end   -- no stop's note to say it in
    changed()
end

-- "... kaufen", with the player's click: one material (or one single thing) of the stop, as the button named it (seen: the action the window showed; what is
-- on offer now must be that, and not dearer, else the window is drawn anew and nothing is bought). false when nothing was begun.
function B.Buy(seen)
    local s = stop()
    local st = s and B.State(s)
    local o = st and st.action
    if not o or o.kind ~= "ahbuy" or o.busy or pending or A.Busy() then return false end
    if seen and (seen.item ~= o.item or seen.n ~= o.n or o.total > (seen.total or 0)) then
        changed()
        return false
    end
    if not B._purchase(o) then return false end
    pending.tour = true
    return true
end

-- Begins the purchase o = { item, n, total, auction } from the click that runs this. false when the client took none.
function B._purchase(o)
    local function no(text)
        word = text
        if not stop() then ns.msg(text) end
        changed()
        return false
    end
    word = nil
    local money = num(call(_G.GetMoney))
    if money and o.total > money then return no(L["Dafür fehlen dir %s."]:format(Pr.Money(o.total - money))) end
    local ok
    if o.auction then ok = pcall(api("PlaceBid"), o.auction, o.total) else ok = pcall(api("StartCommoditiesPurchase"), o.item, o.n) end
    if not ok then return no(L["Das Auktionshaus hat den Kauf nicht angenommen."]) end
    pending = { item = o.item, n = o.n, total = o.total, single = o.auction, state = o.auction and "buying" or "quote" }
    local mine = pending
    later(mine, function()
        if mine.state == "quote" then return drop(L["Das Auktionshaus hat keinen Preis genannt. Hol die Preise neu."]) end
        drop(L["Auf den Kauf von %s kam keine Antwort. Sieh in deine Post, bevor du es noch einmal kaufst."]:format(itemName(mine.item)))
    end)
    changed()
    return true
end

local function done()
    local mine = pending
    if not mine or mine.state ~= "buying" then return end
    pending, offers[mine.item] = nil, nil
    if want[mine.item] then want[mine.item], partly[mine.item] = nil, true end
    settling[mine.item] = select(3, TR.Auction())
    ns.msg((TR.Active() and L["Einkaufstour: %s für %s gekauft."] or L["Gekauft: %s für %s."]):format(mine.n .. "x " .. itemName(mine.item), Pr.Money(mine.paid or mine.total)))
    TR.Soon()
    changed()
end

-- The binding price of a material, after the click: as the button said, it is bought; dearer, it is not.
ns.OnEvent("COMMODITY_PRICE_UPDATED", function(_, total)
    local mine = pending
    if not mine or mine.state ~= "quote" then return end
    total = num(total)
    if not total or total <= 0 or total > mine.total * B.SLACK or (mine.tour and not stop()) then
        return drop(total and total > 0 and L["%s kostet jetzt %s statt %s: nicht gekauft. Hol die Preise neu."]:format(itemName(mine.item), Pr.Money(total), Pr.Money(mine.total))
            or L["Das Auktionshaus hat keinen Preis genannt. Hol die Preise neu."])
    end
    if not pcall(api("ConfirmCommoditiesPurchase"), mine.item, mine.n) then return drop(L["Das Auktionshaus hat den Kauf nicht angenommen."]) end
    mine.state, mine.paid = "buying", total
    later(mine, function() drop(L["Auf den Kauf von %s kam keine Antwort. Sieh in deine Post, bevor du es noch einmal kaufst."]:format(itemName(mine.item))) end)
    changed()
end)
ns.OnEvent("COMMODITY_PRICE_UNAVAILABLE", function()
    if pending and pending.state == "quote" then drop(L["%s ist gerade nicht zu haben. Hol die Preise neu."]:format(itemName(pending.item))) end
end)
ns.OnEvent("COMMODITY_PURCHASE_SUCCEEDED", function() if pending and not pending.single then done() end end)
ns.OnEvent("COMMODITY_PURCHASED", function(item) if pending and not pending.single and num(item) == pending.item then done() end end)
ns.OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", function(id) if pending and pending.single and num(id) == pending.single then done() end end)
local function failed()
    if pending then drop(L["Der Kauf von %s ging nicht. Hol die Preise neu."]:format(itemName(pending.item))) end
end
ns.OnEvent("COMMODITY_PURCHASE_FAILED", failed)
-- (this one does not say what it belongs to: it counts only while a purchase waits for its answer)
ns.OnEvent("AUCTION_HOUSE_SHOW_ERROR", failed)

-- The offers, from Amisia's questions and the player's own searches alike.
local function commodity(id)
    local item = num(id)
    if not open or not item or (pending and pending.item == item) or not ours(item) then return end
    local rows = {}
    for i = 1, math.min(num(call(api("GetNumCommoditySearchResults"), item)) or 0, B.ROWS) do
        local r = call(api("GetCommoditySearchResultInfo"), item, i)
        if type(r) == "table" then
            local price, count, own = num(r.unitPrice), num(r.quantity), num(r.numOwnerItems) or 0
            if own == 0 and ns.Plain(r.containsOwnerItem) == true then own = count or 0 end
            if price and price > 0 and count and count > own then rows[#rows + 1] = { price, count - own } end
        end
    end
    table.sort(rows, function(a, b) return a[1] < b[1] end)
    offers[item] = { rows = rows }
    changed()
end
ns.OnEvent("COMMODITY_SEARCH_RESULTS_UPDATED", commodity)
ns.OnEvent("COMMODITY_SEARCH_RESULTS_ADDED", commodity)
ns.OnEvent("ITEM_SEARCH_RESULTS_UPDATED", function(key)
    local item = type(key) == "table" and num(key.itemID)
    if not open or not item or (pending and pending.item == item) or not ours(item) then return end
    local best
    for i = 1, math.min(num(call(api("GetNumItemSearchResults"), key)) or 0, 100) do
        local r = call(api("GetItemSearchResultInfo"), key, i)
        if type(r) == "table" then
            local id, price = num(r.auctionID), num(r.buyoutAmount)
            local own = ns.Plain(r.containsOwnerItem) == true or ns.Plain(r.containsAccountItem) == true
            if id and price and price > 0 and not own and (not best or price < best.price) then best = { auction = id, price = price } end
        end
    end
    offers[item] = best or { rows = {} }
    changed()
end)

ns.Listen("AH_PRICES", function()
    -- the whole way is asked: now the offers of what the stop names and nobody read yet (recipes, and amounts beyond the way's own questions)
    if chain and not A.Busy() then
        chain = false
        local s = stop()
        local st = s and B.State(s)
        if st and #st.unread > 0 then A.FetchAmounts(amounts(st.unread), changed) end
    end
end)
-- the tour ended or went on: an offer of the client still open is given back
ns.Listen("PROF_TOUR", function() if pending and pending.tour and pending.state == "quote" and not stop() then drop(nil) end end)
ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    open, offers, fair, settling, pending, word, full, chain = true, {}, {}, {}, nil, nil, nil, false
    want, partly = {}, {}
end)
ns.OnEvent("AUCTION_HOUSE_CLOSED", function()
    if pending and pending.state == "quote" then pcall(api("CancelCommoditiesPurchase")) end
    open, offers, fair, settling, pending, word, full, chain = false, {}, {}, {}, nil, nil, nil, false
    want, partly = {}, {}
    changed()
end)

-- The grey line under a material: what the purchase of n pieces costs, of max on offer and missing ones needed.
function B._line(n, total, max, missing)
    if n < max then return L["davon %d für %s"]:format(n, Pr.Money(total)) end
    return n < missing and L["nur %d im Angebot, zusammen %s"]:format(n, Pr.Money(total)) or L["zusammen %s"]:format(Pr.Money(total))
end

-- One material by itself (F-418): what the levelling window's row says and does for item, of which n pieces are missing. nil while the auction house is
-- closed, the prices are switched off or nothing is missing. { more (the row's grey line), tip (the tooltip's), buy = { item, n, total, auction }, busy }.
function B.ItemState(item, n)
    item, n = tonumber(item), tonumber(n) or 0
    if not open or not A.On() or not item or n <= 0 then return nil end
    if pending and pending.item == item then return { busy = true, more = L["Kauft ..."], tip = L["Kauft ..."] } end
    if not offers[item] then
        return { tip = L["Umschalt-Klick: im Auktionshaus suchen und den Preis für %d Stück holen."]:format(n), busy = pending ~= nil or A.Busy() }
    end
    local got, total, _, max = take(item, n)
    if got <= 0 then return { more = L["nicht im Angebot"], tip = L["Gerade nicht im Angebot. Umschalt-Klick: noch einmal suchen."], busy = pending ~= nil or A.Busy() } end
    return { more = B._line(got, total, max, n),
        tip = L["Umschalt-Klick: %d Stück für %s kaufen. Wird es bis zum Kauf teurer, kauft Amisia nicht."]:format(got, Pr.Money(total)),
        buy = { item = item, n = got, total = total, auction = offers[item].auction }, busy = pending ~= nil or A.Busy() }
end

-- The Shift-click: without the offers of this visit it shows the item in the client's list and reads them; with them it buys what the row named (seen: the
-- row's buy as drawn; dearer or another amount now buys nothing). true when something was begun.
function B.ItemClick(item, n, seen)
    local st = B.ItemState(item, n)
    if not st or st.busy then return false end
    if st.buy then
        if seen and (seen.n ~= st.buy.n or st.buy.total > (seen.total or 0)) then
            changed()
            return false
        end
        return B._purchase(st.buy)
    end
    offers[tonumber(item)] = nil
    A.Search(item)   -- the client's own list shows it too: the player may as well buy there
    local ok = A.FetchAmounts({ { tonumber(item), tonumber(n) } }, changed)
    changed()
    return ok
end

-- Whether a purchase waits for its answer: nothing else is asked of the client meanwhile (Amisia_Characters Gear/CharAuctions.lua).
function B.Buying() return pending ~= nil end

-- tests
function B._pending() return pending end
end)
