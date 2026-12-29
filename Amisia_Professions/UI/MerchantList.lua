-- The window "Fehlt dir noch" beside the merchant (F-368, D-279): what he sells of the things the crafting list, the route's next step and guild
-- orders still need (Gear/ProfNeeds.lua), a button per row and one for all. It buys only on a click.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local W, T, N, Pr = ns.W, ns.Theme, ns.ProfNeeds, ns.Prof
local M = T.MERCHANT

local F
local open = false          -- the merchant's window is open
local closed = false        -- the player closed ours at this merchant
local visit = 0             -- counts the merchants: an answer belongs to the one it was asked at
local question              -- the open question "... kaufen?" and its answer { win, go }
local due = false
local LATE = { serve = function() end }   -- set below: what a visit does by itself on the shopping tour
local refresh

local function soon()
    if due then return end
    due = true
    C_Timer.After(0, function()
        due = false
        if open then
            refresh()
            LATE.serve()
        end
    end)
end

-- While goods are on their way: look again, they may be given up.
local watching = false
local function watch()
    if watching then return end
    watching = true
    C_Timer.After(1, function()
        watching = false
        if open then refresh() end
    end)
end

local function run(plan, done, alive)
    if N.Run(plan, function(got, cost)
        if done then done(got, cost, plan) end
        soon()
    end, alive) then refresh() end
end

-- Only what the shopping tour wants of these rows (F-377): the crafting list and orders are bought by the player's own click.
-- A thing dearer than the tour reckoned with is left to him too, and said once a visit. asked: he said yes to it just now.
local tried, dear, spent = {}, {}, 0   -- this visit: how often an item was bought by itself, what was named as too dear, the copper spent by itself
local function onlyTour(rows, asked)
    local want = ns.ProfTour and ns.ProfTour.Buying()
    local out = {}
    for _, e in ipairs(want and rows or {}) do
        local w = want[e.item]
        local n = w and (asked or (tried[e.item] or 0) < 5) and math.min(e.missing, ns.ProfTour.Short(e.item)) or 0
        if n > 0 and not e.other and not e.shut and e.price / e.batch > w.price + 1 then
            if not dear[e.item] then
                dear[e.item] = true
                ns.msg(L["%s kostet hier %s statt %s je Stück: das kaufst du selbst, wenn du willst."]:format(W.ItemText(e.item), Pr.Money(math.ceil(e.price / e.batch)), Pr.Money(w.price)))
            end
        elseif n > 0 and not e.other and not e.shut then
            e.missing = n
            e.times = math.min(e.left or math.huge, math.ceil(n / e.batch))
            out[#out + 1] = e
        end
    end
    return out
end
local function onTour()
    if type(InCombatLockdown) == "function" and ns.Plain(InCombatLockdown()) == true then return false end
    return ns.ProfTour ~= nil and ns.ProfTour.Buying() ~= nil
end
local function said(got, cost, plan)
    spent = spent + cost
    -- one that came short (refused, sold out) is not tried again at this visit
    for item, n in pairs(plan.pieces) do tried[item] = (got[item] or 0) < n and 99 or (tried[item] or 0) + 1 end
    local names = {}
    for item, n in pairs(got) do names[#names + 1] = n .. "x " .. W.ItemText(item) end
    table.sort(names)
    if #names > 0 then ns.msg(L["Einkaufstour: %s für %s gekauft."]:format(table.concat(names, ", "), Pr.Money(cost))) end
end

-- Buys what the player saw: seen = the plan his button named, only = one item, nil for all. The merchant is read anew; when it would cost more than
-- seen, nothing is bought and the window shows the new state. From N.ASK on it asks first, and the answer only counts at this merchant.
local function buy(seen, only, tour)
    if not open or N.Running() or not seen or seen.cost <= 0 then return end
    local asked = false
    local function fresh()
        local rows = {}
        for _, e in ipairs(N.Merchant()) do if not only or e.item == only then rows[#rows + 1] = e end end
        return N.Plan(tour and onlyTour(rows, asked) or rows)
    end
    local here = visit
    local function go()
        question = nil
        if not open or here ~= visit then return end
        local plan = fresh()
        if plan.cost > seen.cost then return refresh() end
        if tour and not onTour() then return end
        run(plan, tour and said or nil, tour and onTour or nil)
    end
    if seen.cost + (tour and spent or 0) < N.ASK then return go() end
    asked = true
    if tour then for item in pairs(seen.pieces) do tried[item] = 99 end end   -- asked once a visit, whatever the answer
    local one = only or (seen.kinds == 1 and next(seen.pieces)) or nil
    local text = one and L["%dx %s für %s kaufen?"]:format(seen.pieces[one], W.ItemText(one), Pr.Money(seen.cost))
        or L["%d Materialien für zusammen %s kaufen?"]:format(seen.kinds, Pr.Money(seen.cost))
    local win = W.Confirm(L["Fehlt dir noch"], text, L["Kaufen"], go)
    question = { win = win, go = go }
end

-- The merchant is gone: his question too, and what was not bought yet is not bought.
local function leave()
    open = false
    N.Stop()
    if question and question.win:IsShown() and question.win.onOk == question.go then question.win:Hide() end
    question = nil
    if F then F:Hide() end
end

local function buildRow(r)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(M.ICON, M.ICON)
    r.icon:SetPoint("LEFT", 4, 0)
    local w = M.W - 2 * T.WINDOW_PAD - M.TEXT_X - M.BUY_W - 8 - T.SCROLL_ROOM
    r.name = W.Text(r, T.FONT.text, w)
    r.name:SetPoint("TOPLEFT", M.TEXT_X, M.LINE1_Y)
    r.sub = W.Text(r, T.FONT.hint, w)
    r.sub:SetPoint("TOPLEFT", M.TEXT_X, M.LINE2_Y)
    r.buy = W.FramedLink(r, "", function() if r.item then buy(r.plan, r.item.item) end end)
    r.buy.minW, r.buy.maxW = M.BUY_W, M.BUY_W
    r.buy:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnEnter", function(self)
        local e = self.item
        if not e or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        -- the item's own tooltip carries what it is needed for (prof.needTooltip); the price stands below
        local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, e.item)
        if not ok then GameTooltip:AddLine(W.ItemText(e.item)) end
        if not ns.Get("prof.needTooltip") then GameTooltip:AddLine(N.UsesText(e.uses), 1, 1, 1, true) end
        if e.shut then
            GameTooltip:AddLine(L["Der Händler verkauft es dir nicht (Ruf oder Klasse)."], 1, 0.6, 0.2, true)
        elseif e.other then
            GameTooltip:AddLine(L["Kostet nicht nur Gold: kaufe es beim Händler selbst."], 1, 0.6, 0.2, true)
        elseif e.batch > 1 then
            GameTooltip:AddLine(L["Der Händler verkauft es nur zu je %d Stück."]:format(e.batch), 0.7, 0.7, 0.7, true)
        end
        if e.left and e.left * e.batch < e.missing then
            GameTooltip:AddLine(L["Er hat nur noch %d Stück."]:format(e.left * e.batch), 1, 0.6, 0.2, true)
        end
        if e.coming > 0 then GameTooltip:AddLine(L["%d Stück sind gekauft und noch unterwegs."]:format(e.coming), 0.7, 0.7, 0.7, true) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function fillRow(r, e)
    r.item = e
    r.plan = N.Plan({ e })
    r.icon:SetTexture(ns.Plain((C_Item.GetItemIconByID(e.item))) or Pr.ICON_UNKNOWN)
    r.name:SetText(W.ItemText(e.item))
    local n = r.plan.pieces[e.item] or 0
    if e.missing <= 0 then
        r.sub:SetText(L["%d unterwegs"]:format(e.coming))
    else
        r.sub:SetText(L["fehlt %d"]:format(e.missing) .. " · " .. (n > 0 and Pr.Money(r.plan.cost) or N.UsesText(e.uses)))
    end
    r.buy:SetShown(not e.other and not e.shut and e.missing > 0)
    r.buy:SetText(n > 0 and L["%d kaufen"]:format(n) or (e.times <= 0 and L["ausverkauft"] or L["zu teuer"]))
    r.buy:SetEnabled(n > 0 and not N.Running())
    r.buy:Fit()
end

local function build()
    F = W.Window("AmisiaMerchantFrame", M.W, M.LIST_Y + M.ROWS * M.ROW_H + M.FOOT_H + M.BOTTOM,
        { title = L["Fehlt dir noch"], strata = "HIGH", escape = false, resize = false })
    F.CloseButton:SetScript("OnClick", function()
        closed = true
        N.Stop()
        F:Hide()
    end)
    F.list = W.List(F, M.ROWS, M.ROW_H, buildRow, fillRow)
    F.list:SetPoint("TOPLEFT", T.WINDOW_PAD, -M.LIST_Y)
    F.list:SetPoint("TOPRIGHT", -T.WINDOW_PAD - T.SCROLL_ROOM, -M.LIST_Y)
    F.all = W.Button(F, "", M.ALL_W, function() buy(F.plan) end)
    F.all:SetPoint("BOTTOM", 0, M.BOTTOM)
end

refresh = function()
    local on = ns.Get("prof.vendorList")
    if not on and not (ns.ProfTour and ns.ProfTour.Buying()) and N.Running() then N.Stop() end
    local rows = open and not closed and on and N.Merchant() or {}
    if #rows == 0 then
        if F then F:Hide() end
        return
    end
    if not F then build() end
    -- what one click on "Alles kaufen" buys, in the order of the rows, while the money lasts
    F.plan = N.Plan(rows)
    local n = 0
    for _, e in ipairs(rows) do
        if N.Plan({ e }).cost > 0 then n = n + 1 end
        if e.coming > 0 then watch() end
    end
    local several = n > 1
    F.list:Fit(math.min(M.ROWS, #rows))
    F.list:SetItems(rows)
    local h = M.LIST_Y + math.min(M.ROWS, #rows) * M.ROW_H + (several and M.FOOT_H or 0) + M.BOTTOM
    F:SetHeight(h)
    -- one row alone is lower than the window's metal lets it be (W.MetalMinHeight): the row stands in the middle of what is left
    local room = math.max(0, math.floor(((F:GetHeight() or h) - h) / 2))
    F.list:ClearAllPoints()
    F.list:SetPoint("TOPLEFT", T.WINDOW_PAD, -M.LIST_Y - room)
    F.list:SetPoint("TOPRIGHT", -T.WINDOW_PAD - T.SCROLL_ROOM, -M.LIST_Y - room)
    F.all:SetShown(several)
    F.all:SetText(L["Alles kaufen (%s)"]:format(Pr.Money(F.plan.cost)))
    F.all:SetEnabled(not N.Running())
    if not F:IsShown() then
        F:ClearAllPoints()
        local beside = _G.MerchantFrame
        if type(beside) == "table" and beside.IsShown and beside:IsShown() then
            F:SetPoint("TOPLEFT", beside, "TOPRIGHT", M.GAP, 0)
        else
            F:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
        end
        F:Show()
    end
end

-- On the tour the merchant sells what stands for him by himself: the click on "Einkaufen gehen" was the word for it. From N.ASK on, all of the visit together, it asks.
local function serve()
    if not open or N.Running() or (question and question.win and question.win:IsShown()) or not onTour() then return end
    local rows = onlyTour(N.Merchant())
    if #rows > 0 then buy(N.Plan(rows), nil, true) end
end

LATE.serve = serve

local host                  -- the merchant's GUID: the event may come twice for one visit
ns.OnEvent("MERCHANT_SHOW", function()
    local who = type(_G.UnitGUID) == "function" and ns.Plain(_G.UnitGUID("npc")) or nil
    if open and who and who == host then return soon() end
    host = who
    leave()
    open, closed, visit = true, false, visit + 1
    tried, dear, spent = {}, {}, 0
    soon()
end)
ns.OnEvent("MERCHANT_CLOSED", leave)
-- the merchant's goods and the names load late, his stock goes down, bags, money, list, orders and the switch change
for _, event in ipairs({ "MERCHANT_UPDATE", "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "PLAYER_MONEY" }) do
    ns.OnEvent(event, function() if open then soon() end end)
end
for _, name in ipairs({ "PROF_LISTS_CHANGED", "GUILD_ORDERS", "SETTING", "PROF_TOUR" }) do
    ns.Listen(name, function() if open then soon() end end)
end
end)
