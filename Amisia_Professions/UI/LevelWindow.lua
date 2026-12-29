-- The levelling window beside the client's profession window (F-376, docs/specs/2026-12-25-levelfenster.md, D-285): the one thing to do now for the
-- open profession (Gear/LevelStep.lua out of Gear/ProfRoute.lua), its materials and what comes next. It opens and closes with an own profession
-- that has a way and stands below its top (prof.levelWindow). It reads only the client window's edge: no hook, no button in it. A plain frame.
-- Its button crafts the step (F-379, D-289): one click, one series of LS.Crafts pieces. The client takes a new series only from a click, but from any: once the
-- button was clicked, the next left click into the world goes on with the next step (going), until one moves, fights, or there is nothing to craft.
-- At the auction house it also comes without a tour and without the client's profession window (F-420, prof.ahLevel, off by default): what a profession still
-- lacks from there (TR.VisitState). Over the button that buys stands the amount, to buy fewer than are missing.
-- Place and folded in settings.levelWindow ({ point, x, y, folded }); without a place it stands right of the profession window's outer tabs.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T, Pr, Route, LS = ns.W, ns.Theme, ns.Prof, ns.ProfRoute, ns.LevelStep
local S = T.LEVELWIN
local GREY, GREEN = T.GREY, "|cff40bf40"

local LW = {}
ns.LevelWindow = LW

local F
local open = false          -- an own trade skill is open (TRADE_SKILL_SHOW .. _CLOSE)
local since = 0             -- when it opened
local closed = false        -- the player closed the window by its x: it stays away until the profession window opens anew
local away = false          -- the same for this visit to the auction house (F-420)
local shown                 -- the skill line on show
local showing               -- what of it: "tour", "craft" or "auction" (wanted)
local state                 -- what LS.State said of it
local nameMissing = false
local began = {}            -- skill -> the recipe one crafts from its intermediate already (LS.State's main)
local refresh

local function windowState()
    if not (AmisiaDB and AmisiaDB.settings) then return nil end
    if type(AmisiaDB.settings.levelWindow) ~= "table" then AmisiaDB.settings.levelWindow = {} end
    return AmisiaDB.settings.levelWindow
end

local function vendorOn()
    local p = AmisiaDB and AmisiaDB.settings and AmisiaDB.settings.professions
    return type(p) == "table" and p.routeVendor and true or false
end

-- The client's window while it is on the screen.
local function host()
    local f = _G.ProfessionsFrame
    return type(f) == "table" and type(f.IsShown) == "function" and f:IsShown() and f or nil
end

-- The client's overview of all professions: the same window; whether it closes the open trade skill is the client's business.
local function overview()
    local f = host()
    local page = f and f.BookPage
    return type(page) == "table" and type(page.IsShown) == "function" and page:IsShown() and true or false
end

-- How far the tabs at its right edge reach over that edge (the overview's and the professions' own), in its scale.
local function tabsRoom(f)
    local edge = f:GetRight()
    local room = 0
    local function look(tab)
        if type(tab) ~= "table" or type(tab.IsShown) ~= "function" or not tab:IsShown() then return end
        local r = tab:GetRight()
        if edge and r and r > edge then room = math.max(room, r - edge) end
    end
    look(f.ProfessionsOverviewTab)
    for _, tab in ipairs(type(f.rightProfessionTabs) == "table" and f.rightProfessionTabs or {}) do look(tab) end
    return room
end

local function place()
    local f = host()
    if f then
        local own, its = F:GetEffectiveScale() or 1, f:GetEffectiveScale() or 1
        W.PlaceWindow(F, windowState(), "TOPLEFT", f, "TOPRIGHT", tabsRoom(f) * its / (own > 0 and own or 1) + S.GAP, 0)
        return
    end
    local ah = _G.AuctionHouseFrame
    if type(ah) == "table" and ah.IsShown and ah:IsShown() then
        -- right of "Fehlt dir noch", where that is switched on
        W.PlaceWindow(F, windowState(), "TOPLEFT", ah, "TOPRIGHT", S.GAP + (ns.Get("prof.ahWindow") == true and T.AUCTION.W + S.GAP or 0), 0)
    else
        W.PlaceWindow(F, windowState(), "CENTER", UIParent, "CENTER", S.FAR_X, 0)
    end
end

function ns.ResetLevelWindowPosition()
    local st = windowState()
    if st then st.point, st.x, st.y = nil, nil, nil end
    if F then place() end
end

local function itemName(id)
    local name = Pr.ItemInfo(id)
    if not name then nameMissing = true end
    return name or L["lädt ..."]
end

local function tradeSkill(name)
    local C = _G.C_TradeSkillUI
    return type(C) == "table" and type(C[name]) == "function" and C[name] or nil
end

-- The pieces of a series after the one being cast.
local function remaining()
    local ask = tradeSkill("GetRemainingRecasts")
    local ok, n = pcall(ask or function() end)
    return ok and tonumber(ns.Plain(n)) or 0
end

-- Whether a series is being crafted, and how many pieces it still makes. Between two pieces nothing is cast for a moment: castAt bridges it.
local castAt = -10
local function crafting()
    local now = GetTime()
    local name, trade
    if UnitCastingInfo then
        local _
        name, _, _, _, _, trade = UnitCastingInfo("player")
    end
    local on = ns.Plain(name) ~= nil and ns.Plain(trade) and true or false
    if on then castAt = now end
    if now - castAt >= S.CAST_GAP then return nil end
    return remaining() + (on and 1 or 0)
end

-- What a recipe needs around one or in the bags and has not (anvil, fire, hammer), as the client says it; nil: nothing.
local function lacking(spell)
    local ask = tradeSkill("GetRecipeRequirements")
    local ok, list = pcall(ask or function() end, spell)
    if not ok or type(list) ~= "table" then return nil end
    local out = {}
    for _, q in ipairs(list) do
        if ns.Plain(q.met) == false then out[#out + 1] = ns.Plain(q.name) or "?" end
    end
    return #out > 0 and table.concat(out, ", ") or nil
end

-- Ending a series after the piece being cast. The call is not in the client's documentation, so what it does decides: refused once, it is not asked again.
local target               -- { skill, to } the rank the series is made for
local noStop = false
local function canStop() return not noStop and tradeSkill("StopRecipeRepeat") ~= nil end
local function stopAtRank()
    if not target then return end
    local rank = Pr.Rank(target.skill)
    if not rank or rank < target.to then return end
    target = nil
    if not canStop() or remaining() == 0 then return end
    if not pcall(tradeSkill("StopRecipeRepeat")) or remaining() > 0 then noStop = true end
end

local going = false        -- the player crafts step after step: a click into the world goes on
local ended = false        -- a series ended and the step on show is still the one before
-- One click, one series: counted anew at the click, the window may be a moment behind. The recipe is not opened first: that can close the client's window,
-- and without it nothing is crafted.
local function craft(a)
    if InCombatLockdown and InCombatLockdown() then return ns.msg(L["Im Kampf stellt Amisia nichts her."]) end
    if not open or Pr.OpenSkill() ~= shown or ended or crafting() or lacking(a.spell) then return LW.Soon() end
    local n = LS.Crafts(state, canStop())
    if n <= 0 then return LW.Soon() end
    castAt, going = GetTime(), true
    target = state.to and { skill = shown, to = state.to } or nil
    local ok, err = pcall(tradeSkill("CraftRecipe"), a.spell, n)
    if not ok then
        castAt, going, target = -10, false, nil
        ns.msg(L["Das Herstellen ging nicht: %s"]:format(tostring(err)))
    end
    LW.Soon()
end

local function run(a)
    if not a then return end
    if a.kind == "craft" and tradeSkill("CraftRecipe") then
        craft(a)
    elseif a.kind == "open" or a.kind == "craft" then
        local fn = tradeSkill("OpenRecipe")
        if fn then pcall(fn, a.spell) end
    elseif a.kind == "way" then
        if ns.MapSetPoint then
            local ok, why = ns.MapSetPoint(a.point, a.name or L["Zum Lehrer"])
            if not ok and why then ns.msg(why) end
        end
    elseif a.kind == "tour" then
        ns.ProfTour.Start(shown)
    -- the tour's stop at the open auction house (F-411): the click itself reads or buys, the client takes a purchase from nothing else
    elseif a.kind == "ahread" then
        ns.AhBuy.Read()
    elseif a.kind == "ahbuy" then
        F.amount.step.edit:ClearFocus()   -- a click elsewhere leaves no box: the number typed counts, the keys are the player's again
        ns.AhBuy.Buy(a)
    elseif a.kind == "vendor" then
        AmisiaDB.settings.professions = type(AmisiaDB.settings.professions) == "table" and AmisiaDB.settings.professions or {}
        AmisiaDB.settings.professions.routeVendor = true
        ns.Fire("PROF_LISTS_CHANGED")
    end
end

-- { word, tooltip } of the button for an action; nil where nothing can be clicked.
local function actionText(a)
    if not a then return nil end
    if a.kind == "craft" and tradeSkill("CraftRecipe") then
        local left = crafting()
        if left then return left > 0 and L["Stellt her, noch %d"]:format(left) or L["Stellt her ..."], L["Bewegen bricht ab."] end
        return L["%d herstellen"]:format(LS.Crafts(state, canStop())),
            L["Ein Klick stellt die ganze Reihe her: so viele, wie dein Material hergibt und der Rang noch braucht. Danach macht jeder Linksklick in die Spielwelt mit dem nächsten Schritt weiter, bis du dich bewegst. Ganz ohne Klick lässt das Spiel keine neue Reihe zu."]
    elseif a.kind == "open" or a.kind == "craft" then
        if not tradeSkill("OpenRecipe") then return nil end
        return L["Im Berufsfenster zeigen"], L["Wählt das Rezept im Berufsfenster aus. Herstellen klickst du dort selbst."]
    elseif a.kind == "way" then
        if not ns.MapSetPoint then return nil end
        return L["Wegpunkt"], L["Setzt den Wegpunkt dorthin."]
    elseif a.kind == "tour" then
        return L["Einkaufen gehen"], L["Führt dich mit dem Pfeil von Halt zu Halt: Bank, Auktionshaus, Briefkasten, Händler, Lehrer. An jedem steht, was und wie viel du brauchst."]
    elseif a.kind == "ahread" then
        return a.text, L["Fragt ab, was dein Beruf im Auktionshaus kostet: alles, was der Weg gebrauchen könnte, dann die Angebote für die Mengen, die hier stehen. Das sind wenige gezielte Suchen, kein Scan des ganzen Auktionshauses. Danach steht an jedem Material, was es kostet, und der Knopf kauft."]
    elseif a.kind == "ahbuy" then
        return a.text, L["Ein Klick kauft dieses eine Material: die billigsten Angebote für die Menge, die hier steht, zum genannten Preis. Wird es bis zum Kauf teurer, kauft Amisia nicht. Eigene Auktionen und Angebote weit über dem üblichen Preis bleiben liegen. Ohne Klick wird nichts gekauft."]
    elseif a.kind == "vendor" then
        return L["Auch Händlerrezepte"], L["Der Weg nimmt dann auch Rezepte, die ein Händler verkauft. Umstellen kannst du es unter Berufe > Leveln."]
    end
end

local function matRow(i)
    local r = F.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, F)
    r:SetSize(S.W - 2 * T.WINDOW_PAD, S.MAT_H)
    r:RegisterForClicks("LeftButtonUp")
    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, S.HOVER)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(S.MAT_ICON, S.MAT_ICON)
    r.icon:SetPoint("TOPLEFT", 0, -1)
    r.have = W.Text(r, T.FONT.text, S.HAVE_W)
    r.have:SetJustifyH("RIGHT")
    r.have:SetPoint("TOPRIGHT", 0, -3)
    r.name = W.Text(r, T.FONT.text, S.W - 2 * T.WINDOW_PAD - S.MAT_ICON - S.HAVE_W - 8)
    r.name:SetPoint("TOPLEFT", S.MAT_ICON + 4, -3)
    r.sub = W.Text(r, T.FONT.hint, S.W - 2 * T.WINDOW_PAD - S.MAT_ICON - 4)
    r.sub:SetPoint("TOPLEFT", S.MAT_ICON + 4, -S.MAT_SUB_Y)
    r:SetScript("OnClick", function(self)
        if not self.item then return end
        -- Shift at the open auction house (F-418): the price of what is missing, then the purchase; the click itself begins it, the client takes no other
        if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() and ns.AhBuy.ItemState(self.item, self.lack) then
            ns.AhBuy.ItemClick(self.item, self.lack, self.offer)
            return
        end
        if ns.ProfWhereMenu then ns.ProfWhereMenu(self, self.item) end
    end)
    r:SetScript("OnEnter", function(self)
        if not (self.item and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, self.item)
        if not ok then GameTooltip:AddLine(itemName(self.item)) end
        GameTooltip:AddLine(L["Klick: woher es kommt (Händler, Sammeln, Drop, Rezept)."], 0.6, 0.6, 0.6, true)
        local ah = ns.AhBuy.ItemState(self.item, self.lack)
        if ah and ah.tip then
            GameTooltip:AddLine(ah.tip, 0.25, 0.75, 0.25, true)
        elseif (self.lack or 0) > 0 and ns.AhPrices.On() then
            GameTooltip:AddLine(L["Am offenen Auktionshaus: Umschalt-Klick holt den Preis, der nächste kauft das Fehlende."], 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    F.rows[i] = r
    return r
end

-- The height of a wrapped text: the client's, or what its width and line height give before it was drawn.
local function height(fs, width, line)
    local full = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth() or 0
    return math.max(math.ceil(fs:GetStringHeight() or 0), math.ceil(full / width) * line)
end

local function setFolded(on)
    local st = windowState()
    if st then st.folded = on and true or nil end
end

local function byHand()
    away = true
    if ns.ProfTour.Active() then return ns.ProfTour.Stop() end
    if showing ~= "auction" then closed = true end   -- the profession window, opened later, brings it again
    if shown then Route.Mark(shown, "window", false) end
end

-- The amount to buy (F-420): "Menge  < 64 >  von 64". What is typed counts at once, so the button names it before it is clicked; Escape takes it back.
local function amountRow(inner)
    local m = CreateFrame("Frame", nil, F)
    m:SetSize(inner, T.FIELD_H)
    m.label = W.Text(m, T.FONT.text)
    m.label:SetPoint("LEFT", 0, 0)
    m.label:SetText(L["Menge"])
    local function give(n) if m.item and n then ns.AhBuy.Want(m.item, n, m.max) end end
    m.step = W.NumberStepper(m, S.AMOUNT_W, give)
    m.step:SetPoint("LEFT", S.AMOUNT_X, 0)
    m.of = W.Text(m, T.FONT.text)
    m.of:SetPoint("LEFT", m.step, "RIGHT", 6, 0)
    local e = m.step.edit
    e:HookScript("OnTextChanged", function(self, byPlayer) if byPlayer then give(tonumber(self:GetText())) end end)
    e:HookScript("OnEscapePressed", function(self) give(tonumber(self.before)) end)
    e:HookScript("OnEditFocusLost", function() LW.Soon() end)
    W.Tooltip(e, L["Menge"], L["So viele Stück kauft der nächste Klick. Tipp eine Zahl ein, nimm die Pfeile (mit Umschalt in Zehnerschritten) oder das Mausrad. Der Rest bleibt auf der Liste und kommt nach den anderen Materialien wieder dran."])
    return m
end

-- Shows it for the purchase a; nil: there is nothing to choose.
local function drawAmount(a, y)
    local m = F.amount
    local on = a and a.kind == "ahbuy" and not a.busy and not a.auction and (a.max or 0) > 1 or false
    local item = on and a.item or nil
    if m.item ~= item then
        m.item = nil   -- what was typed for the one before is no amount of this one
        m.step.edit:ClearFocus()
        m.item = item
    end
    m:SetShown(on)
    if not on then return y end
    m.max = a.max
    m.step:Configure(1, a.max, 1)
    if m.step.edit:HasFocus() then m.step.current = a.n else m.step:SetValue(a.n) end
    m.of:SetText(GREY .. L["von %d"]:format(a.max) .. "|r")
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", F, "TOPLEFT", T.WINDOW_PAD, y)
    return y - T.FIELD_H - S.SEC
end

local function build()
    local inner = S.W - 2 * T.WINDOW_PAD
    F = W.Window("AmisiaLevelFrame", S.W, S.H, { title = L["Beruf leveln"], strata = "HIGH", escape = false, resize = false,
        onDragStop = function(self) W.SaveWindowPlace(self, windowState()) end })
    F.rows = {}
    F.bar = W.ProgressBar(F, inner)
    F.bar:SetPoint("TOPLEFT", T.WINDOW_PAD, -S.BAR_Y)
    F.rank = W.Text(F.bar, T.FONT.text)
    F.rank:SetPoint("CENTER", 0, 0)
    F.icon = F:CreateTexture(nil, "ARTWORK")
    F.icon:SetSize(S.ICON, S.ICON)
    F.icon:SetPoint("TOPLEFT", T.WINDOW_PAD, -S.NOW_Y)
    F.label = W.Text(F, T.FONT.head, inner - S.TEXT_X)
    F.name = W.Text(F, T.FONT.body, inner - S.TEXT_X, true)
    F.sub = W.Text(F, T.FONT.text, inner - S.TEXT_X, true)
    F.note = W.Text(F, T.FONT.text, inner, true)
    F.next = W.Text(F, T.FONT.hint, inner, true)
    F.act = W.Button(F, "", S.ACT_W, function() run(state and state.action) end)
    F.amount = amountRow(inner)
    W.Tooltip(F.act, L["Nächster Schritt"], function() return select(2, actionText(state and state.action)) or "" end)
    F.other = W.Link(F, L["Anderes Rezept"], function()
        if not shown then return end
        if state and state.recipe then
            Pr.SetRouteSkip(state.recipe.spell, true)
        else
            for _, r in ipairs(Pr.RouteSkipped(shown)) do Pr.SetRouteSkip(r.spell, false) end
        end
        ns.Fire("PROF_LISTS_CHANGED")
    end)
    W.Tooltip(F.other, L["Anderes Rezept"], function()
        return state and state.recipe and L["Plant ohne dieses Rezept. Zurückholen kannst du es unter Berufe > Leveln, ganz oben."]
            or L["Plant wieder mit allen Rezepten, die du herausgenommen hast."]
    end)
    F.whole = W.Link(F, L["Ganzer Weg"], function() ns.ShowProfRoute(shown, "steps") end)
    W.FitChip(F.whole)
    F.switch = W.Link(F, L["Anderer Beruf"], function() ns.ProfTour.Switch() end)
    W.FitChip(F.switch)
    W.Tooltip(F.switch, L["Anderer Beruf"], L["Zeigt, was dir für deinen nächsten Beruf aus dem Auktionshaus fehlt."])
    -- the shopping tour (F-377): begun here while a craft is possible too, left stop by stop or as a whole
    F.shop = W.Link(F, L["Einkaufen gehen"], function() ns.ProfTour.Start(shown) end)
    W.FitChip(F.shop)
    W.Tooltip(F.shop, L["Einkaufen gehen"], L["Führt dich mit dem Pfeil von Halt zu Halt: Bank, Auktionshaus, Briefkasten, Händler, Lehrer. An jedem steht, was und wie viel du brauchst."])
    F.skip = W.Link(F, L["Überspringen"], function() ns.ProfTour.Skip() end)
    W.FitChip(F.skip)
    W.Tooltip(F.skip, L["Überspringen"], L["Lässt diesen Halt aus. Was in der Bank, bei Twinks oder in der Post liegt, wird dann gekauft."])
    F.quit = W.Link(F, L["Tour beenden"], function() ns.ProfTour.Stop() end)
    W.FitChip(F.quit)
    W.Tooltip(F.quit, L["Tour beenden"], L["Beendet die Einkaufstour. Der Pfeil zeigt wieder dorthin, wohin er vorher zeigte."])
    W.Tooltip(F.whole, L["Ganzer Weg"], L["Öffnet Berufe > Leveln: alle Schritte bis zum Höchstrang."])
    F.CloseButton:HookScript("OnClick", byHand)
    F.minBtn = W.MinButton(F, function()
        setFolded(true)
        F.mini:Fold()
    end)
    F.mini = W.MiniBar(F, "AmisiaLevelMiniBar", { title = L["Beruf leveln"],
        moved = function(right, top)
            F:ClearAllPoints()
            F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", right - F:GetWidth(), top - (UIParent:GetHeight() or 0))
            W.SaveWindowPlace(F, windowState())
        end,
        closeTip = L["Schließt die Leiste, bis du das Berufsfenster neu öffnest. Ganz aus: Einstellungen, Berufe."],
        back = function()
            setFolded(false)
            F:Show()
        end })
    F.mini.close:HookScript("OnClick", byHand)
    F:HookScript("OnShow", function() F.mini:Hide() end)
end

local ACT_NONE = { top = true, level = true }

-- Whether a click into the world goes on now: begun with the button, a step to craft on show, nothing being cast, nothing missing.
function LW.CanGoOn()
    local a = state and state.action
    return going and open and ns.Get("prof.levelGo") and F and F:IsShown() and a and a.kind == "craft" and not crafting() and not lacking(a.spell) or false
end

local function goOn(_, button)
    if not going or button ~= "LeftButton" or (InCombatLockdown and InCombatLockdown()) then return end
    if LW.CanGoOn() then craft(state.action) end
end
if WorldFrame and WorldFrame.HookScript then WorldFrame:HookScript("OnMouseDown", ns.Perf.Wrap("LevelWindow", goOn)) end

-- Draws state; wait: the way is being worked out (nothing known yet); stale: a fight holds the plan back.
local function draw(skill, wait, stale)
    local st = state
    local inner = S.W - 2 * T.WINDOW_PAD
    nameMissing = false
    F:SetTitle(L["%s leveln"]:format(Pr.Name(skill)))
    local rank, max = Pr.Rank(skill)
    rank, max = rank or 0, max or 0
    F.rank:SetText(max > 0 and L["Rang %d / %d"]:format(rank, max) or L["Rang %d"]:format(rank))
    F.bar:SetValue(max > 0 and rank / max or 0)
    F.mini.name:SetText(L["%s leveln"]:format(Pr.Name(skill)))
    local icon
    if wait or not st then
        F.label:SetText("")
        F.name:SetText(wait == "fight" and L["Amisia rechnet nach dem Kampf."] or L["Amisia rechnet ..."])
        F.sub:SetText("")
    else
        icon = st.icon
        F.label:SetText(T.LABEL .. (st.label or "") .. "|r")
        F.name:SetText(st.name or "")
        F.sub:SetText(st.tone and ("|c" .. Pr.COLORS[st.tone] .. (st.sub or "") .. "|r") or (GREY .. (st.sub or "") .. "|r"))
    end
    local tex = icon and icon.item and icon.item > 0 and C_Item and C_Item.GetItemIconByID and ns.Plain((C_Item.GetItemIconByID(icon.item)))
        or icon and icon.spell and C_Spell and C_Spell.GetSpellTexture and ns.Plain((C_Spell.GetSpellTexture(icon.spell)))
    F.icon:SetTexture(tex or Pr.ICONS[Pr.Key(skill) or ""] or Pr.ICON_UNKNOWN)
    F.mini.page:SetText((max > 0 and ("%d / %d"):format(rank, max) or tostring(rank)) .. ((st and not wait) and (" · " .. (st.label or "")) or ""))
    -- label, name, sub beside the icon
    local x, w = T.WINDOW_PAD + S.TEXT_X, inner - S.TEXT_X
    local y = -S.NOW_Y
    local function put(fs, left, width, line, gap)
        local on = (fs:GetText() or "") ~= ""
        fs:SetShown(on)
        if not on then return end
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", F, "TOPLEFT", left, y)
        y = y - height(fs, width, line) - gap
    end
    put(F.label, x, w, S.LINE, 1)
    put(F.name, x, w, S.LINE, 2)
    put(F.sub, x, w, S.LINE, 0)
    y = math.min(y, -S.NOW_Y - S.ICON) - S.SEC
    local n = 0
    for i, m in ipairs(not wait and st and st.mats or {}) do
        if i > S.MATS then break end
        n = i
        local r = matRow(i)
        r.item = m.item
        r.icon:SetTexture(C_Item and C_Item.GetItemIconByID and ns.Plain((C_Item.GetItemIconByID(m.item))) or Pr.ICON_UNKNOWN)
        r.name:SetText(itemName(m.item))
        r.have:SetText(m.count and L["%d Stück"]:format(m.count) or (m.bags >= m.need and GREEN or T.RED) .. ("%d / %d"):format(m.bags, m.need) .. "|r")
        local more = { m.more }
        if m.bags < m.need then
            if m.bank > 0 then more[#more + 1] = L["%d in der Bank"]:format(m.bank) end
            if m.twinks > 0 then more[#more + 1] = L["Twinks: %d"]:format(m.twinks) end
        end
        -- what a Shift-click at the auction house would buy (F-418): the pieces one has nowhere and that are not on their way
        r.lack = m.count or math.max(0, m.need - m.bags - m.bank - ns.ProfTour.Mail(m.item))
        local ah = ns.AhBuy.ItemState(m.item, r.lack)
        r.offer = ah and ah.buy or nil
        if ah and ah.more and not m.more then more[#more + 1] = ah.more end
        r.sub:SetText(#more > 0 and (GREY .. table.concat(more, " · ") .. "|r") or "")
        r.sub:SetShown(#more > 0)
        local h = S.MAT_H + (#more > 0 and S.MAT_SUB_H or 0)
        r:SetHeight(h)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", F, "TOPLEFT", T.WINDOW_PAD, y)
        r:Show()
        y = y - h
    end
    for i = n + 1, #F.rows do F.rows[i]:Hide() end
    if n > 0 then y = y - S.SEC end
    local notes = {}
    if stale then notes[1] = GREY .. L["Rechnet nach dem Kampf weiter."] .. "|r" end
    local over = not wait and st and st.mats and #st.mats - S.MATS or 0
    if over > 0 then notes[#notes + 1] = GREY .. L["... und %d weitere"]:format(over) .. "|r" end
    -- a station the client itself reports as missing is named once
    local needs = not wait and st and st.action and st.action.kind == "craft" and lacking(st.action.spell) or nil
    F.needs, F.left = needs, crafting()
    if needs then notes[#notes + 1] = T.ORANGE .. L["Dir fehlt noch: %s"]:format(needs) .. "|r" end
    if not wait and st and st.note and not (needs and st.station) then notes[#notes + 1] = T.ORANGE .. st.note .. "|r" end
    if LW.CanGoOn() then notes[#notes + 1] = GREEN .. L["Klick in die Spielwelt: es geht weiter."] .. "|r" end
    F.note:SetText(table.concat(notes, " "))
    put(F.note, T.WINDOW_PAD, inner, S.LINE, S.SEC)
    F.next:SetText(not wait and st and st.next or "")
    put(F.next, T.WINDOW_PAD, inner, S.LINE, S.SEC)
    y = drawAmount(not wait and st and st.action or nil, y)
    -- the button that fits, then the two links
    local word = not wait and st and actionText(st.action)
    F.act:SetShown(word ~= nil and word ~= false)
    if word then
        F.act:SetText(word)
        F.act:SetEnabled(not (st.action.kind == "craft" and (F.left or needs)) and not st.action.busy)
        W.FitChip(F.act, S.ACT_W, inner)
        F.act:ClearAllPoints()
        F.act:SetPoint("TOPLEFT", F, "TOPLEFT", T.WINDOW_PAD, y)
        y = y - T.CHIP_H - S.SEC
    end
    local links = {}
    local gone = not wait and st and not st.recipe and st.kind == "gap" and #Pr.RouteSkipped(skill) > 0
    local swap = not wait and st and (st.recipe ~= nil and not ACT_NONE[st.kind] or gone)
    F.other:SetShown(swap and true or false)
    if swap then
        F.other.label:SetText(gone and L["Herausgenommene zurück"] or L["Anderes Rezept"])
        W.FitChip(F.other)
        links[1] = F.other
    end
    local switch = not wait and st and st.switch and true or false
    F.switch:SetShown(switch)
    if switch then links[#links + 1] = F.switch end
    local touring = not wait and st and st.kind == "tour"
    local shopping = not wait and st and st.shop and true or false
    F.shop:SetShown(shopping)
    F.skip:SetShown(touring and true or false)
    F.quit:SetShown(touring and true or false)
    F.whole:SetShown(not touring)
    if shopping then links[#links + 1] = F.shop end
    if touring then links = { F.skip, F.quit } else links[#links + 1] = F.whole end
    W.Row(F, links, T.TAB_GAP, T.WINDOW_PAD - T.TAB_PAD, y)
    y = y - T.CHIP_H - S.BOTTOM
    F:SetHeight(-y)
end

local function hide()
    shown, state, going, target, ended = nil, nil, false, nil, false
    ns.Slices.Stop("levelwindow")
    if F then
        F:Hide()
        F.mini:Hide()
    end
end

local function show(skill)
    if F:IsShown() or F.mini:IsShown() then return end
    place()
    local st = windowState()
    if st and st.folded then F.mini:Fold() else F:Show() end
end

-- The profession whose way the window shows now, or nil: an own one with a way, below its top, the switch on, not closed by hand.
local function crafted()
    if not open or closed or overview() or not ns.Get("prof.levelWindow") or not Pr.Available() then return nil end
    local skill = Pr.OpenSkill()
    local rank, max = Pr.Rank(skill or 0)
    if not skill or not rank or not Route.Has(skill) then return nil end
    -- at the top already: nothing to show, not even that it is worked out; reached while the window is open it is said until that closes
    if shown ~= skill and rank >= select(2, Route.Caps(skill, max)) then return nil end
    return skill
end
-- That profession and what of it is on show: "tour", "craft" or "auction" (the auction house without either).
local function wanted()
    -- a shopping tour needs no profession window
    local tour = ns.ProfTour.Active()
    if tour and Pr.Available() and Pr.Rank(tour) then return tour, "tour" end
    local skill = crafted()
    if skill then return skill, "craft" end
    skill = not away and ns.ProfTour.Visit() or nil
    if skill and Pr.Rank(skill) then return skill, "auction" end
end

refresh = function()
    local skill, what = wanted()
    if not skill then return hide() end
    -- the client's list of known recipes is read half a second after the opening: a plan made before would keep to a recipe that no longer fits
    local early = not Pr.HasSnapshot(skill) and GetTime() - since < S.READ
    if not F then build() end
    if shown ~= skill then
        state = nil
        F.mini:Hide()
        F:Hide()
    end
    if what ~= "craft" then early = false end
    shown, showing = skill, what
    if early then
        draw(skill, "calc")
        show(skill)
        return LW.Soon(S.READ)
    end
    local route, stale
    local function work() route, stale = Route.Get(skill, vendorOn(), true) end
    local function done()
        local now, how = wanted()
        if shown ~= skill or now ~= skill or how ~= what then return LW.Soon() end
        route, stale = Route.Get(skill, vendorOn(), true)
        if not route then
            state = nil
            draw(skill, stale and "fight" or "calc")
            return show(skill)
        end
        if what ~= "craft" then
            if what == "tour" then state = ns.ProfTour.State() else state = ns.ProfTour.VisitState() end
            if not state then
                draw(skill, "calc")
                return show(skill)
            end
            draw(skill, nil, stale)
            nameMissing = nameMissing or false
            return show(skill)
        end
        state = LS.State(skill, route, vendorOn(), began[skill])
        -- the button of a missing material starts the tour; else a link does, while something of this part is still to be had
        state.shop = not (state.action and state.action.kind == "tour") and ns.ProfTour.Open(skill, route) > 0 or nil
        began[skill] = state.main
        ended = false
        if not (state.action and state.action.kind == "craft") then going = false end
        if state.kind == "none" then return hide() end
        draw(skill, nil, stale)
        nameMissing = nameMissing or state.unnamed or false
        show(skill)
        Route.Mark(skill, "window", true)
    end
    if ns.Slices.Run("levelwindow", skill, work, done, function() return shown == skill end) then
        done()
    elseif not state then
        draw(skill, "calc")
        show(skill)
    end
end

-- A refresh soon, never more often than every S.EVERY seconds (crafting many changes the bags with each piece).
local due, last, seq = nil, -10, 0
function LW.Soon(wait)
    local now = GetTime()
    local at = math.max(now + (wait or S.WAIT), last + S.EVERY)
    if due and due <= at then return end
    seq = seq + 1
    local mine = seq   -- an earlier one takes the place of a later one still waiting
    due = at
    C_Timer.After(at - now, ns.Perf.Wrap("LevelWindow", function()
        if mine ~= seq then return end
        due, last = nil, GetTime()
        refresh()
    end))
end
local soon = LW.Soon
local function whileOpen() if open or ns.ProfTour.Active() or ns.ProfTour.Visit() then soon() end end

-- While the client's window is there: the overview comes and goes without an event of its own, and closing the window from it tells nothing either.
-- Only when the window itself is gone the visit is over, and one closed by its x may come again.
local watching, book = false, false
local function watch()
    if not open and not host() then
        watching, closed = false, false
        return
    end
    if overview() ~= book then
        book = not book
        soon()
    end
    -- the way to an anvil and the end of a series: the client says neither for certain
    local a = F and F:IsShown() and state and state.action
    if a and a.kind == "craft" and (lacking(a.spell) ~= F.needs or crafting() ~= F.left) then soon() end
    C_Timer.After(S.WATCH, watch)
end

ns.OnEvent("TRADE_SKILL_SHOW", function()
    open, since = true, GetTime()
    if not watching then
        watching, book = true, overview()
        C_Timer.After(S.WATCH, watch)
    end
    soon()
end)
-- Another profession closes the first and opens the next at once: hidden only when none is open a moment later.
ns.OnEvent("TRADE_SKILL_CLOSE", function()
    open = false
    C_Timer.After(S.WAIT, function()
        if open then return end
        if not host() then closed = false end
        began = {}
        if ns.ProfTour.Active() or ns.ProfTour.Visit() then return soon() end
        hide()
    end)
end)
for _, event in ipairs({ "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_LIST_UPDATE", "BAG_UPDATE_DELAYED", "TRADE_SKILL_CRAFT_BEGIN", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED" }) do
    ns.OnEvent(event, whileOpen)
end
-- A series over, done or broken off: the next click may come at once.
ns.OnEvent("UPDATE_TRADESKILL_CAST_STOPPED", function()
    if remaining() == 0 then castAt, target, ended = -10, nil, open end
    whileOpen()
end)
-- Moving, a broken off cast or a fight ends the going on.
local function halt()
    if not going then return end
    going, target = false, nil
    whileOpen()
end
ns.OnEvent("PLAYER_STARTED_MOVING", halt)
ns.OnEvent("PLAYER_REGEN_DISABLED", halt)
ns.OnEvent("UNIT_SPELLCAST_INTERRUPTED", function(unit) if going and ns.Plain(unit) == "player" then halt() end end)
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function(_, success)
    if nameMissing and ns.Plain(success) ~= false then whileOpen() end
end)
ns.Listen("PROF_SPELL_LOADED", function() if nameMissing then whileOpen() end end)
ns.OnEvent("AUCTION_HOUSE_SHOW", function() away = false end)
-- the tour has its own look at things, and so has the auction house without one; its end closes the window where no profession is open
ns.Listen("PROF_TOUR", function() soon() end)
ns.Listen("AH_BUY", whileOpen)
ns.Listen("PROF_CHANGED", stopAtRank)
for _, name in ipairs({ "PROF_CHANGED", "PROF_LISTS_CHANGED", "AH_PRICES", "SETTING" }) do ns.Listen(name, whileOpen) end

-- tests and pictures
function LW.Frame() return F end
function LW.StateNow() return state end
end)
