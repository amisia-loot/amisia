-- Item row helpers shared by the gear page and the Dungeons & Raids pages (F-228, D-158): names in quality colour,
-- tooltip, modified click, owned/wished marks, gain text, the BiS page state (settings.bis), a memo per BiS state.
-- Without the module Ausrüstung the memo lives until the next data reload. Names the client lacks fill in
-- once item data arrives (ns.ItemKit.WatchNames).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local Gear = ns.Gear
local GREY, GREEN = T.GREY, "|cff4fd06a"
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t"
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12|t"
local QUALITY = T.QUALITY_HEX
local itemInfo = ns.ItemInfo

local K = {}
ns.ItemKit = K

K.CHECK, K.STAR = CHECK, STAR
K.OWNED_TEXT = { worn = L["angelegt"], bag = L["in der Tasche, nicht angelegt"], bank = L["in der Bank, nicht angelegt"] }

-- Window state of the gear and dungeon pages in settings.bis.
function K.state()
    local s = AmisiaDB.settings
    s.bis = type(s.bis) == "table" and s.bis or {}
    return s.bis
end

-- The options the item values are for: ns.BisOpts of the module Ausrüstung; without it own class, level, faction, every source (F-228).
local ALL_SOURCES = { X = true, Q = true, D = true, C = true, V = true, W = true, A = true, P = true }
function ns.ItemOpts()
    if ns.BisOpts then return ns.BisOpts() end
    local _, class = UnitClass("player")
    return {
        class = class, kind = "Speedrun", faction = ns.OwnFaction(),
        level = math.max(1, math.min(tonumber(ns.Plain(UnitLevel("player"))) or 1, Gear.Cap())),
        sources = ALL_SOURCES, prof = "all", plan = "auto",
    }
end

-- What a refresh keeps until the BiS state changes (ns.BisStamp). Without the module until the next DATA_CHANGED, so lists keyed by tables do not pile up.
local memo = { stamp = -1 }
local dataGen = 0
ns.Listen("DATA_CHANGED", function() dataGen = dataGen + 1 end)
function K.cached()
    local st = ns.BisStamp and ns.BisStamp() or ("d" .. dataGen)
    if memo.stamp ~= st then memo = { stamp = st, src = {}, explain = {} } end
    return memo
end

local nameMissing = false -- a shown row had no item name yet
function K.nameMissing() return nameMissing end
-- a refresh starts with no missing item name; GET_ITEM_INFO_RECEIVED fills its rows again
function K.namesFresh() nameMissing = false end

function K.itemText(id)
    local name, _, q = itemInfo(id)
    local row = Gear.Item(id)
    q = q or (row and (row[5] or 0) > 0 and row[5]) or 1
    if not name then nameMissing = true end
    return ("|c%s%s|r"):format(QUALITY[q] or QUALITY[1], name or Gear.ScanName(id) or (row and row.name) or ("Item " .. id))
end

-- A worn item's name in the colour of its link.
function K.linkText(link)
    -- the client may name the colour (|cnIQ4:): then the quality's
    local color = link:match("^|c(%x%x%x%x%x%x%x%x)") or QUALITY[ns.LinkQuality(link) or -1]
    local name = link:match("|h%[(.-)%]|h")
    if name then return color and ("|c%s%s|r"):format(color, name) or name end
    local id = ns.ItemID(link)
    return id and K.itemText(id) or "?"
end

function K.linkOf(id)
    local _, link = itemInfo(id)
    return link or ("item:" .. id)
end

-- A gain as percent of what is worn; capped as ">999 %" so the column does not cut it.
function K.pctText(gain, mine)
    local pct = math.floor(gain / mine * 100 + 0.5)
    if pct > 999 then return ">999 %" end
    return ("%+d %%"):format(pct)
end

function K.marks(e)
    return (e.owned and (CHECK .. " ") or "") .. (e.wished and (STAR .. " ") or "")
end

function K.gainText(e)
    if e.worn or e.owned == "worn" then return CHECK end
    if e.switch then return L["Wechsel"] end
    if type(e.gain) ~= "number" then return "" end
    return (e.upgrade and GREEN or GREY) .. ("%+d"):format(math.floor(e.gain + 0.5)) .. "|r"
end

-- Shift or Ctrl on an item: the client's modified click (link, dressing room); a Ctrl it does not take opens the dressing room itself.
function K.modifiedClick(id)
    if not id then return false end
    local ctrl = IsControlKeyDown and IsControlKeyDown() or false
    if not ((IsShiftKeyDown and IsShiftKeyDown()) or ctrl) then return false end
    local link = K.linkOf(id)
    local handled = HandleModifiedItemClick and HandleModifiedItemClick(link)
    if not handled and ctrl and type(DressUpLink) == "function" then pcall(DressUpLink, link) end
    return true
end

-- F-427: whether the dressing room shows item id (a ring, a token or a recipe it does not).
function K.dressable(id)
    if not id or type(DressUpLink) ~= "function" then return false end
    local f = C_Item and C_Item.IsDressableItemByID
    if type(f) ~= "function" then return true end
    local ok, yes = pcall(f, id)
    return ok and ns.Plain(yes) == true
end

-- Item id in the client's dressing room, for a click in the window win: the dressing room comes into win's layer (it would open under it),
-- win moves beside it when they meet and goes back (back()) once it closes. False when the item cannot be tried on.
local dressStrata, dressBack
function K.tryOn(id, win, back)
    if not K.dressable(id) then return false end
    pcall(DressUpLink, K.linkOf(id))
    local d = _G.DressUpFrame
    if type(d) ~= "table" or not win or not d.IsShown or not d:IsShown() then return true end
    if not d.amisiaDressHooked then
        d.amisiaDressHooked = true
        d:HookScript("OnHide", function(self)
            if self:IsShown() then return end   -- only the interface is hidden (Alt+Z)
            if dressStrata then self:SetFrameStrata(dressStrata) end
            local home = dressBack
            dressStrata, dressBack = nil, nil
            if home then home() end
        end)
    end
    dressStrata = dressStrata or d:GetFrameStrata()
    d:SetFrameStrata(win:GetFrameStrata())
    if d.Raise then d:Raise() end
    if W.MoveAside(win, d) then dressBack = back end
    return true
end

-- An item's tooltip at owner; true when Amisia wrote it from its scan because the client has nothing yet.
-- Once the item loads, the owner's OnEnter rebuilds the tooltip with the page's lines (F-334).
function K.itemTooltip(owner, id)
    if not id then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local _, link = itemInfo(id)
    if link then
        GameTooltip:SetHyperlink(link)
    elseif GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(id)
        -- an item the client has not loaded: what the scan saw (D-59)
        if Gear.ScanTooltip(GameTooltip, id, owner, function()
            local enter = owner.GetScript and owner:GetScript("OnEnter")
            if enter then enter(owner) else K.itemTooltip(owner, id) end
        end) then return true end
    end
    GameTooltip:Show()
end
function K.hideTip() GameTooltip:Hide() end

function K.say(ok, why)
    if not ok and why then ns.msg(why) end
end

function K.col(parent, x, w, label, template)
    local fs = W.Text(parent, template or T.FONT.head, w)
    fs:SetPoint("LEFT", x, 0)
    if label then fs:SetText(label) end
    return fs
end

-- Item row menu without the module Ausrüstung: only the link.
function K.menuEntries(e)
    local id = e and e.id
    if not id then return {} end
    return { { L["Link in den Chat"], function() W.InsertLink(K.linkOf(id)) end } }
end

-- Item names that arrive late
-- Pages whose rows show item names (key: true); ITEM_NAMES fires before the refresh so a page can drop name-sorted data.
local watched = {}
function K.WatchNames(page) watched[page] = true end

local namesDue = false
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function(_, success)
    -- success false: the server cannot describe it, a refresh would ask again in a loop
    if not nameMissing or namesDue or ns.Plain(success) == false then return end
    namesDue = true
    C_Timer.After(0.3, function()
        namesDue = false
        local cur = ns.CurrentPage and ns.CurrentPage()
        if not nameMissing or not watched[cur] then return end
        ns.Fire("ITEM_NAMES")
        ns.Refresh()
    end)
end)

-- F-245 (D-176): "Ausziehen" in the client's dressing room (DressUpFrame; older clients DressUpModel). Sits above
-- "Zurücksetzen" (the row would cover the link button of the narrow window); touches nothing else of the frame.
local function undressModel()
    local f = _G.DressUpFrame
    local scene = f and f.ModelScene
    local actor = scene and type(scene.GetPlayerActor) == "function" and scene:GetPlayerActor() or nil
    if actor and type(actor.Undress) == "function" then
        pcall(actor.Undress, actor)
        return true
    end
    local model = _G.DressUpModelFrame or _G.DressUpModel
    if model and type(model.Undress) == "function" then
        pcall(model.Undress, model)
        return true
    end
    return false
end
K.UndressModel = undressModel

function K.DressUpButton()
    local f = _G.DressUpFrame
    if type(f) ~= "table" or type(f.CreateFontString) ~= "function" or K.undressButton then return K.undressButton end
    local reset = f.ResetButton or _G.DressUpFrameResetButton
    if not reset then return nil end
    local ok, b = pcall(CreateFrame, "Button", nil, f, "UIPanelButtonTemplate")
    if not ok or not b then return nil end
    b:SetSize(reset:GetWidth() and reset:GetWidth() > 0 and reset:GetWidth() or 80, 22)
    b:SetPoint("BOTTOM", reset, "TOP", 0, 2)
    b:SetText(L["Ausziehen"])
    b:SetScript("OnClick", function() undressModel() end)
    W.Tooltip(b, L["Ausziehen"], L["Zieht das Modell der Anprobe ganz aus, damit du einzelne Teile ohne den Rest siehst. \"Zurücksetzen\" zieht es wieder an."])
    K.undressButton = b
    return b
end
ns.OnEvent("PLAYER_LOGIN", function() K.DressUpButton() end)
K.DressUpButton()
end)
