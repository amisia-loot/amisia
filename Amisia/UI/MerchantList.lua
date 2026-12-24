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
local waitUntil             -- a purchase is on its way until then, sooner once the bags hold it all
local expect = {}           -- [item] = how many one has when it has arrived

local function now() return GetTime and GetTime() or 0 end
local function money() return tonumber(ns.Plain(type(_G.GetMoney) == "function" and _G.GetMoney() or 0)) or 0 end
local refresh

local function soon()
    if C_Timer and C_Timer.After then C_Timer.After(0, function() if open then refresh() end end) else refresh() end
end

-- What a row's button buys now with the own money: pieces and cost; 0 when nothing.
local function buyable(e)
    if e.other or e.times <= 0 then return 0, 0 end
    local times = math.min(e.times, math.floor(money() / e.price))
    return times * e.batch, times * e.price
end

-- Several purchases arrive one by one: the buttons wait for all of them, or a second click would buy the rest twice.
local function arrived()
    for item, n in pairs(expect) do
        if ns.ProfRoute.Have(item) < n then return false end
    end
    return true
end

-- got: { [item] = pieces asked for }, had: what one held before.
local function bought(got, had)
    expect = {}
    for item, n in pairs(got) do expect[item] = had[item] + n end
    waitUntil = now() + M.WAIT
    refresh()
    if C_Timer and C_Timer.After then C_Timer.After(M.WAIT + 0.1, function() if open then refresh() end end) end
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
    r.buy = W.FramedLink(r, "", function()
        local e = r.item
        if not e or waitUntil then return end
        local had = { [e.item] = ns.ProfRoute.Have(e.item) }
        local n = N.Buy(e)
        if n > 0 then bought({ [e.item] = n }, had) end
    end)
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
        if e.other then
            GameTooltip:AddLine(L["Kostet nicht nur Gold: kaufe es beim Händler selbst."], 1, 0.6, 0.2, true)
        elseif e.batch > 1 then
            GameTooltip:AddLine(L["Der Händler verkauft es nur zu je %d Stück."]:format(e.batch), 0.7, 0.7, 0.7, true)
        end
        if e.left and e.left * e.batch < e.missing then
            GameTooltip:AddLine(L["Er hat nur noch %d Stück."]:format(e.left * e.batch), 1, 0.6, 0.2, true)
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function fillRow(r, e)
    r.item = e
    r.icon:SetTexture(ns.Plain((C_Item.GetItemIconByID(e.item))) or Pr.ICON_UNKNOWN)
    r.name:SetText(W.ItemText(e.item))
    local n, cost = buyable(e)
    r.sub:SetText(L["fehlt %d"]:format(e.missing) .. " · " .. (n > 0 and Pr.Money(cost) or N.UsesText(e.uses)))
    r.buy:SetShown(not e.other)
    r.buy:SetText(n > 0 and L["%d kaufen"]:format(n) or (e.times <= 0 and L["ausverkauft"] or L["zu teuer"]))
    r.buy:SetEnabled(n > 0 and not waitUntil)
    r.buy:Fit()
end

local function buyAll()
    local total = F.total
    if waitUntil or total <= 0 then return end
    local function go()
        -- the question may have stood a while: only what still is missing at the merchant still open
        if not open or waitUntil then return end
        local list, had = N.Merchant(), {}
        for _, e in ipairs(list) do had[e.item] = ns.ProfRoute.Have(e.item) end
        local got = N.BuyAll(list)
        if next(got) then bought(got, had) end
    end
    if total < N.ASK then return go() end
    W.Confirm(L["Fehlt dir noch"], L["%d Materialien für zusammen %s kaufen?"]:format(F.many, Pr.Money(total)), L["Alles kaufen"], go)
end

local function build()
    F = W.Window("AmisiaMerchantFrame", M.W, M.LIST_Y + M.ROWS * M.ROW_H + M.FOOT_H + M.BOTTOM,
        { title = L["Fehlt dir noch"], strata = "HIGH", escape = false, resize = false })
    F.CloseButton:SetScript("OnClick", function()
        closed = true
        F:Hide()
    end)
    F.list = W.List(F, M.ROWS, M.ROW_H, buildRow, fillRow)
    F.list:SetPoint("TOPLEFT", T.WINDOW_PAD, -M.LIST_Y)
    F.list:SetPoint("TOPRIGHT", -T.WINDOW_PAD - T.SCROLL_ROOM, -M.LIST_Y)
    F.all = W.Button(F, "", M.ALL_W, buyAll)
    F.all:SetPoint("BOTTOM", 0, M.BOTTOM)
end

refresh = function()
    if waitUntil and now() >= waitUntil then waitUntil = nil end
    local rows = open and not closed and ns.Get("prof.vendorList") and N.Merchant() or {}
    if #rows == 0 then
        if F then F:Hide() end
        return
    end
    if not F then build() end
    local total, many = 0, 0
    -- in the order N.BuyAll takes them, while the money lasts
    local left = money()
    for _, e in ipairs(rows) do
        if not e.other and e.times > 0 then
            local times = math.min(e.times, math.floor(left / e.price))
            total, left = total + times * e.price, left - times * e.price
            if times > 0 then many = many + 1 end
        end
    end
    F.total, F.many = total, many
    F.list:Fit(math.min(M.ROWS, #rows))
    F.list:SetItems(rows)
    F:SetHeight(M.LIST_Y + math.min(M.ROWS, #rows) * M.ROW_H + (many > 1 and M.FOOT_H or 0) + M.BOTTOM)
    F.all:SetShown(many > 1)
    F.all:SetText(L["Alles kaufen (%s)"]:format(Pr.Money(total)))
    F.all:SetEnabled(total > 0 and not waitUntil)
    if not F:IsShown() then
        F:ClearAllPoints()
        local host = _G.MerchantFrame
        if type(host) == "table" and host.IsShown and host:IsShown() then
            F:SetPoint("TOPLEFT", host, "TOPRIGHT", M.GAP, 0)
        else
            F:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
        end
        F:Show()
    end
end

ns.OnEvent("MERCHANT_SHOW", function()
    open, closed, waitUntil = true, false, nil
    soon()
end)
-- the merchant's goods load late, or his stock went down
ns.OnEvent("MERCHANT_UPDATE", function() if open then soon() end end)
ns.OnEvent("MERCHANT_CLOSED", function()
    open = false
    if F then F:Hide() end
end)
ns.OnEvent("BAG_UPDATE_DELAYED", function()
    if not open then return end
    if waitUntil and arrived() then waitUntil = nil end
    soon()
end)
ns.OnEvent("PLAYER_MONEY", function() if open then soon() end end)
ns.Listen("PROF_LISTS_CHANGED", function() if open then soon() end end)
ns.Listen("SETTING", function() if open then soon() end end)
end)
