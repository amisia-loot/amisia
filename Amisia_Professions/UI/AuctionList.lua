-- The window "Fehlt dir noch" beside the auction house (F-369, D-280; only when switched on, `prof.ahWindow`, D-287): what the crafting list, the route's next step and guild orders still need, with the
-- last price seen. "Preise holen" asks for all of them at once, a row's word shows its item in the client's own list. Amisia buys nothing here.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local W, T, N, Pr, A, R = ns.W, ns.Theme, ns.ProfNeeds, ns.Prof, ns.AhPrices, ns.ProfRoute
local M, S = T.MERCHANT, T.AUCTION

local F
local closed = false        -- the player closed ours for this visit
local due = false
local hint = 0              -- until then the window says why "Suchen" shows nothing
local refresh

local function soon()
    if due then return end
    due = true
    C_Timer.After(0, function()
        due = false
        refresh()
    end)
end

local function priceText(e)
    if e.shop then return L["beim Händler %s"]:format(Pr.Money(e.vendor)) end
    if e.gone then return L["nicht im Angebot (%s)"]:format(A.AgeText(e.look)) end
    if e.price then return L["~%s je Stück, %s"]:format(Pr.Money(e.price), A.AgeText(e.days)) end
    return L["Preis noch unbekannt"]
end

local function buildRow(r)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(M.ICON, M.ICON)
    r.icon:SetPoint("LEFT", 4, 0)
    local w = S.W - 2 * T.WINDOW_PAD - M.TEXT_X - S.BUY_W - 8 - T.SCROLL_ROOM
    r.name = W.Text(r, T.FONT.text, w)
    r.name:SetPoint("TOPLEFT", M.TEXT_X, M.LINE1_Y)
    r.sub = W.Text(r, T.FONT.hint, w)
    r.sub:SetPoint("TOPLEFT", M.TEXT_X, M.LINE2_Y)
    r.find = W.FramedLink(r, L["Suchen"], function()
        if not r.item or not A.Search(r.item.item) then return end
        -- the client changes from a purchase, the sell or the auctions tab to its list only by the player's own hand
        if A.Listed() == false then hint = GetTime() + S.HINT end
        soon()
    end)
    r.find.minW, r.find.maxW = S.BUY_W, S.BUY_W
    r.find:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnEnter", function(self)
        local e = self.item
        if not e or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, e.item)
        if not ok then GameTooltip:AddLine(W.ItemText(e.item)) end
        if not ns.Get("prof.needTooltip") then GameTooltip:AddLine(N.UsesText(e.uses), 1, 1, 1, true) end
        if e.vendor then GameTooltip:AddLine(L["Beim Händler: %s"]:format(Pr.Money(e.vendor)), 1, 1, 1) end
        GameTooltip:AddLine(L["%s im Auktionshaus suchen: der Treffer steht in der Liste des Spiels, kaufen tust du dort."]:format(W.ItemText(e.item)),
            0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function fillRow(r, e)
    r.item = e
    r.icon:SetTexture(ns.Plain((C_Item.GetItemIconByID(e.item))) or Pr.ICON_UNKNOWN)
    r.name:SetText(e.missing .. "x " .. W.ItemText(e.item))
    r.sub:SetText(priceText(e))
    r.find:SetEnabled(not A.Busy())
    r.find:Fit()
end

local function build()
    F = W.Window("AmisiaAuctionFrame", S.W, M.LIST_Y + S.ROWS * M.ROW_H + S.FOOT_H + M.BOTTOM,
        { title = L["Fehlt dir noch"], strata = "HIGH", escape = false, resize = false })
    F.CloseButton:SetScript("OnClick", function()
        closed = true
        F:Hide()
    end)
    F.list = W.List(F, S.ROWS, M.ROW_H, buildRow, fillRow)
    F.list:SetPoint("TOPLEFT", T.WINDOW_PAD, -M.LIST_Y)
    F.list:SetPoint("TOPRIGHT", -T.WINDOW_PAD - T.SCROLL_ROOM, -M.LIST_Y)
    F.sum = W.Text(F, T.FONT.text, S.W - 2 * T.WINDOW_PAD)
    F.sum:SetPoint("BOTTOM", 0, S.SUM_Y)
    F.sum:SetJustifyH("CENTER")
    F.say = W.Text(F, T.FONT.hint, S.W - 2 * T.WINDOW_PAD, true)
    F.say:SetPoint("BOTTOM", 0, S.SAY_Y)
    F.say:SetJustifyH("CENTER")
    -- F-377: everything the way of a profession could use; several professions: a menu
    F.prof = W.Button(F, "", S.PROF_W, function(self)
        local list = R.Levelling()
        if #list <= 1 then
            if list[1] then A.FetchProf(list[1]) end
            return
        end
        local entries = {}
        for i, skill in ipairs(list) do entries[i] = { Pr.Name(skill), function() A.FetchProf(skill) end } end
        W.Menu(self, entries)
    end)
    F.prof:SetPoint("BOTTOM", 0, S.PROF_Y)
    W.Tooltip(F.prof, L["Preise für einen Beruf"], L["Fragt alles ab, was der Weg zum Höchstrang gebrauchen könnte: Materialien und handelbare Rezepte, danach die Angebote für die nötigen Mengen. Das sind wenige gezielte Suchen, kein Scan des ganzen Auktionshauses. Danach weiß \"Leveln\", was am günstigsten ist."])
    F.ask = W.FramedLink(F, L["Nur diese Liste"], function()
        local items = {}
        for _, e in ipairs(N.Auction()) do items[#items + 1] = e.item end
        A.Fetch(items)
    end)
    F.ask:SetPoint("BOTTOM", 0, M.BOTTOM)
    W.Tooltip(F.ask, L["Nur diese Liste"], L["Fragt nur die Preise der Materialien ab, die hier stehen."])
end

-- What the last question for a profession gave: what stands under the button.
local function said(done)
    if done.failed == "answer" then return L["Das Auktionshaus hat nicht geantwortet. Versuch es gleich noch einmal."] end
    if done.failed then return L["Die Preise sind da, der Weg ließ sich aber gerade nicht rechnen. Versuch es gleich noch einmal."] end
    local name = Pr.Name(done.skill)
    local save, closes = R.Saving(done.skill)
    done.offered = done.offered or save ~= nil or closes ~= nil
    local text
    if closes then
        text = L["%s: neu gerechnet geht der Weg auch ab %d weiter (Berufe > Leveln)."]:format(name, closes)
    elseif save and done.kept then
        text = L["%s: neu gerechnet kostet der Weg etwa %s, das sind %s weniger (Berufe > Leveln)."]:format(name, Pr.Money(math.max(0, done.kept - save)), Pr.Money(save))
    else
        text = L["%s: der Weg kostet mit diesen Preisen etwa %s."]:format(name, Pr.Money(not done.offered and done.kept or done.total))
    end
    local x = done.short[1]
    if x then text = text .. " " .. T.ORANGE .. L["Zu wenig im Angebot: %d von %d %s."]:format(x.n, x.need, ns.ItemName and ns.ItemName(x.item) or tostring(x.item)) .. "|r" end
    return text
end

refresh = function()
    local on = A.Open() and not closed and A.On() and ns.Get("prof.ahWindow") == true
    local rows = on and N.Auction() or {}
    local profs = on and Pr.Available() and R.Levelling() or {}
    if #rows == 0 and #profs == 0 then
        if F then F:Hide() end
        return
    end
    if not F then build() end
    local sum = 0
    for _, e in ipairs(rows) do if not e.shop and not e.gone and e.price then sum = sum + e.price * e.missing end end
    local n = math.min(S.ROWS, #rows)
    F.list:Fit(n)
    F.list:SetItems(rows)
    -- without a profession to level its button and the result leave no hole
    local foot = #profs > 0 and 0 or S.SUM_Y - S.PROF_Y
    F.sum:SetPoint("BOTTOM", 0, S.SUM_Y - foot)
    F:SetHeight(M.LIST_Y + n * M.ROW_H + S.FOOT_H - foot + M.BOTTOM)
    -- it goes as soon as the player is back at the list
    local hinting = GetTime() < hint and A.Listed() == false
    if hinting then C_Timer.After(0.5, soon) else hint = 0 end
    F.sum:SetText(hinting and T.ORANGE .. L["Geh zurück zur Trefferliste des Spiels."] .. "|r" or sum > 0 and L["Zusammen etwa %s"]:format(Pr.Money(sum)) or "")
    F.ask:SetText(A.Busy() and L["Sucht ..."] or L["Nur diese Liste"])
    F.ask:Fit()
    F.ask:SetEnabled(not A.Busy())
    F.ask:SetShown(#rows > 0)
    local at, of = A.Progress()
    F.prof:SetText(A.Prof() and (at and L["%s: %d von %d ..."]:format(Pr.Name(A.Prof()), at, of) or L["Rechnet den Weg ..."])
        or #profs == 1 and L["Preise für %s holen"]:format(Pr.Name(profs[1])) or L["Preise für einen Beruf holen"])
    F.prof:SetShown(#profs > 0)
    F.prof:SetEnabled(not A.Busy())
    F.say:SetText(A.Result() and said(A.Result()) or "")
    if not F:IsShown() then
        F:ClearAllPoints()
        local beside = _G.AuctionHouseFrame
        if type(beside) == "table" and beside.IsShown and beside:IsShown() then
            F:SetPoint("TOPLEFT", beside, "TOPRIGHT", M.GAP, 0)
        else
            F:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
        end
        F:Show()
    end
end

ns.OnEvent("AUCTION_HOUSE_SHOW", function()
    closed = false
    soon()
end)
ns.OnEvent("AUCTION_HOUSE_CLOSED", function() if F then F:Hide() end end)
for _, event in ipairs({ "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED" }) do
    ns.OnEvent(event, function() if A.Open() then soon() end end)
end
for _, name in ipairs({ "AH_PRICES", "PROF_LISTS_CHANGED", "GUILD_ORDERS", "SETTING" }) do
    ns.Listen(name, function() if A.Open() then soon() end end)
end
end)
