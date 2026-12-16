-- The loot lead's clicks on an item (F-299, D-224): Alt-click on an item in the own bags starts a
-- round for it (the loot window's Alt-click is RollFrame.lua's, Alt+Shift the award dialog's),
-- Ctrl+Shift-click on an item in the open loot window or the own bags gives it to the disenchanter
-- after a question (ns.DisenchantItem), and the tooltip of such an item names the keys. The client
-- hands a click in the bags its place (ItemLocation); a link in the chat has none, so a click there
-- never starts anything.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local MIN_QUALITY = 2            -- a round from the bags: uncommon and better
local ICON = "|T%s:14:14:0:0|t "
local DICE = ICON:format("Interface\\Buttons\\UI-GroupLoot-Dice-Up")
local COIN = ICON:format("Interface\\Icons\\INV_Misc_Coin_01")
local SHARD = ICON:format("Interface\\Icons\\INV_Enchant_Disenchant")

-- Who hands out the loot here: the loot lead of a raid; in a party every officer view, as for the
-- loot window's Alt-click.
local function leads()
    if IsInRaid() then return ns.IsLootLead() end
    return IsInGroup() and ns.IsOfficerView() and true or false
end

-- The bag and slot of a click's place, nil for anything but the carried bags.
local function bagOf(loc)
    if type(loc) ~= "table" or type(loc.GetBagAndSlot) ~= "function" then return nil end
    local ok, bag, slot = pcall(loc.GetBagAndSlot, loc)
    bag, slot = ok and tonumber(ns.Plain(bag)) or nil, ok and tonumber(ns.Plain(slot)) or nil
    if not bag or not slot or bag < 0 or bag > (tonumber(_G.NUM_BAG_SLOTS) or 4) then return nil end
    return bag, slot
end

-- The bag and slot of the bag button under the mouse when it holds item id, else nil: a click whose place the client
-- did not hand over (Forever, user 2026-12-16: "ich wollte so alt draufdrücken, ging nicht"), read off the button as
-- the tooltip's hint does. A link in the chat is no bag button, so a click there still starts nothing.
local function focusBag(id)
    local f
    if type(_G.GetMouseFoci) == "function" then
        local t = _G.GetMouseFoci()
        f = type(t) == "table" and t[1] or nil
    end
    if not f and type(_G.GetMouseFocus) == "function" then f = _G.GetMouseFocus() end
    if type(f) ~= "table" or type(f.GetBagID) ~= "function" or type(f.GetID) ~= "function" then return nil end
    local okB, bag = pcall(f.GetBagID, f)
    local okS, slot = pcall(f.GetID, f)
    bag, slot = okB and tonumber(ns.Plain(bag)) or nil, okS and tonumber(ns.Plain(slot)) or nil
    if not bag or not slot or bag < 0 or bag > (tonumber(_G.NUM_BAG_SLOTS) or 4) then return nil end
    local at = C_Container and C_Container.GetContainerItemID and tonumber(ns.Plain(C_Container.GetContainerItemID(bag, slot)))
    if at ~= id then return nil end
    return bag, slot
end

-- Whether the copy in bag, slot can still go to someone else (Handover.lua, Forever; elsewhere the
-- client does not say it, so the click decides).
local function tradeable(bag, slot)
    if not ns.BagTradeable then return true end
    return ns.BagTradeable(bag, slot)
end

-- Whether every copy of an item in the bags waits for the player it was awarded to (said then).
local function given(link, id)
    if not ns.BagRollCopies or ns.BagRollCopies(id) > 0 then return false end
    ns.msg(L["%s ist schon vergeben und wartet auf die Übergabe. Erst die Vergabe zurücknehmen."]:format(link))
    return true
end

local function inLoot(id) return ns.LootWindowCount and (ns.LootWindowCount(id) or 0) > 0 or false end

local function rollFromBag(link, id, bag, slot)
    -- the same item in the open loot window: RollFrame.lua starts that round
    if ns.Get("rolls.altClick") and inLoot(id) then return end
    if (ns.LinkQuality(link) or MIN_QUALITY) < MIN_QUALITY then
        ns.msg(L["Alt-Klick in den Taschen startet Runden nur für grüne und bessere Items. Sonst: /amisia roll <Item-Link>."])
        return
    end
    if not tradeable(bag, slot) then
        ns.msg(L["%s ist nicht mehr handelbar: keine Runde."]:format(link))
        return
    end
    if given(link, id) then return end
    -- two free copies make a round with two winners, as in the loot window; never with points
    local copies = not (ns.PointsRoundMode and ns.PointsRoundMode()) and ns.BagRollCopies and ns.BagRollCopies(id) or nil
    local ok, why = ns.StartRoll(link, nil, nil, copies and copies > 1 and { copies = copies } or nil)
    if ok then ns.ShowRollFrame() elseif why then ns.msg(why) end
end

-- A round for the item in bag, slot (the roll window's list and an item dropped on it, F-310): the loot lead only,
-- the same checks as the Alt-click in the bags. Returns true when it started.
function ns.RollFromBag(link, id, bag, slot)
    if not leads() then
        ns.msg(L["Runden startet die Lootleitung (Offiziersansicht)."])
        return false
    end
    rollFromBag(link, id, bag, slot)
    local r = ns.CurrentRoll and ns.CurrentRoll()
    return r ~= nil and not r.done and r.item == id
end
ns.RollBagOf = bagOf

local function leftButton()
    if type(GetMouseButtonClicked) ~= "function" then return true end
    local b = ns.Plain(GetMouseButtonClicked())
    return b == nil or b == "" or b == "LeftButton"
end

if type(HandleModifiedItemClick) == "function" then
    hooksecurefunc("HandleModifiedItemClick", ns.Perf.Wrap("Hook HandleModifiedItemClick ItemClicks", function(link, loc)
        local alt, shift, ctrl = IsAltKeyDown(), IsShiftKeyDown(), IsControlKeyDown()
        local roll, shard = alt and not shift and not ctrl, ctrl and shift and not alt
        if not (roll or shard) or not leftButton() or not leads() then return end
        link = ns.Plain(link)
        local id = ns.ItemID(link)
        if not id then return end
        local bag, slot = bagOf(loc)
        if not bag then bag, slot = focusBag(id) end
        if roll then
            if bag and ns.Get("rolls.bagClick") then rollFromBag(link, id, bag, slot) end
        elseif ns.Get("awards.deClick") and (bag or inLoot(id)) then
            if bag and not inLoot(id) and not tradeable(bag, slot) then
                ns.msg(L["%s ist nicht mehr handelbar."]:format(link))
                return
            end
            if bag and not inLoot(id) and given(link, id) then return end
            ns.DisenchantItem(link)
        end
    end))
end

-- The keys in the tooltip of an item they work on: one in the open loot window, or a tradeable one
-- under the mouse in the own bags.
ns.OnItemTooltip("itemclicks", function(tip, link, id)
    if tip ~= GameTooltip or not ns.Get("rolls.clickHints") or not leads() then return false end
    local loot = inLoot(id)
    if not loot then
        local owner = tip.GetOwner and tip:GetOwner()
        if type(owner) ~= "table" or type(owner.GetBagID) ~= "function" or type(owner.GetID) ~= "function" then return false end
        local bag, slot = tonumber(ns.Plain(owner:GetBagID())), tonumber(ns.Plain(owner:GetID()))
        if not bag or not slot or bag < 0 or bag > (tonumber(_G.NUM_BAG_SLOTS) or 4) then return false end
        if (ns.LinkQuality(link) or MIN_QUALITY) < MIN_QUALITY or not tradeable(bag, slot) then return false end
    end
    local n = 0
    local function line(icon, text)
        tip:AddLine(icon .. text, 0.85, 0.85, 0.85)
        n = n + 1
    end
    if ns.Get(loot and "rolls.altClick" or "rolls.bagClick") then line(DICE, L["Alt-Klick: Würfeln"]) end
    if ns.Get("awards.modClick") then line(COIN, L["Alt+Shift-Klick: Beute vergeben"]) end
    if ns.Get("awards.deClick") then line(SHARD, L["Strg+Shift-Klick: Entzaubern"]) end
    return n > 0
end)
end)
