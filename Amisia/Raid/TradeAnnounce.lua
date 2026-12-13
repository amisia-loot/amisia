-- Trades said in the group chat (F-300, D-225): after a finished trade with someone of the group one
-- line for what went over and one for what came back (items from trade.sayQuality on, gold, the
-- enchantment of the seventh slot). Off, only as loot lead (the default) or always
-- (trade.announce); enchantments always with trade.sayEnchant. What the slots held is read when a
-- side accepts: the client takes both acceptances back on every change, so the last reading is what
-- was traded. Said only on the client's "trade complete"; a secret message (a boss fight) or a
-- partner outside the group says nothing.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local MAX_SLOTS, ENCHANT_SLOT = 6, 7     -- MAX_TRADABLE_ITEMS, TRADE_ENCHANT_SLOT
local LATE = 2                           -- s after the trade window closed its message still counts

local cur                                -- { partner, give, get, closed }

-- "5g 20s" in plain letters (the chat takes no coin icons); nil for nothing.
local function money(copper)
    copper = tonumber(copper) or 0
    if copper <= 0 then return nil end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local out = {}
    if g > 0 then out[#out + 1] = g .. "g" end
    if s > 0 then out[#out + 1] = s .. "s" end
    if c > 0 then out[#out + 1] = c .. "c" end
    return table.concat(out, " ")
end

local function call(fn, i)
    if type(fn) ~= "function" then return nil end
    return fn(i)
end

-- What one side put in: { items = { { text, n, q } }, money, enchant }. own: the player's side.
local function read(own)
    local info = own and _G.GetTradePlayerItemInfo or _G.GetTradeTargetItemInfo
    local links = own and _G.GetTradePlayerItemLink or _G.GetTradeTargetItemLink
    local out = { items = {}, money = tonumber(ns.Plain(call(own and _G.GetPlayerTradeMoney or _G.GetTargetTradeMoney))) or 0 }
    if type(info) ~= "function" then return out end
    local function slot(i)
        local name, _, count, quality, a, b = info(i)
        name = ns.Plain(name)
        if type(name) ~= "string" or name == "" then return nil end
        local link = ns.Plain(call(links, i))
        -- the target's side names "usable" before the enchantment
        local enchant = a
        if not own then enchant = b end
        return type(link) == "string" and link or ("[" .. name .. "]"), tonumber(ns.Plain(count)) or 1,
            tonumber(ns.Plain(quality)) or ns.LinkQuality(link) or 1, ns.Plain(enchant)
    end
    for i = 1, MAX_SLOTS do
        local text, n, q = slot(i)
        if text then out.items[#out.items + 1] = { text = text, n = n, q = q } end
    end
    local text, _, _, enchant = slot(ENCHANT_SLOT)
    if text and type(enchant) == "string" and enchant ~= "" then out.enchant = { text = text, name = enchant } end
    return out
end

-- The parts of one line. all: the setting of the trades covers this one; else only the enchantment.
local function parts(side, enchant, all, keys)
    local out = {}
    if all and ns.Get(keys.items) then
        local min = tonumber(ns.Get("trade.sayQuality")) or 0
        for _, it in ipairs(side.items) do
            if it.q >= min then out[#out + 1] = it.n > 1 and ("%s x%d"):format(it.text, it.n) or it.text end
        end
    end
    local gold = all and ns.Get(keys.gold) and money(side.money)
    if gold then out[#out + 1] = gold end
    if enchant and (all and ns.Get(keys.enchant) or ns.Get("trade.sayEnchant")) then
        out[#out + 1] = L["%s verzaubert mit %s"]:format(enchant.text, enchant.name)
    end
    return out
end

local GIVE = { items = "trade.sayItemsOut", gold = "trade.sayGoldOut", enchant = "trade.sayEnchantOut" }
local GET = { items = "trade.sayItemsIn", gold = "trade.sayGoldIn", enchant = "trade.sayEnchantIn" }

local function announce(t)
    if not IsInGroup() or not t.give or not t.partner or not ns.InGroup(t.partner) then return end
    local mode = ns.Get("trade.announce")
    local all = mode == "all" or (mode == "lead" and ns.IsLootLead())
    local chan = IsInRaid() and "RAID" or "PARTY"
    -- an enchantment the player gave lies on the partner's item, and the other way round
    for _, way in ipairs({ { L["Handel mit %s, gegeben: "], parts(t.give, t.get.enchant, all, GIVE) },
                           { L["Handel mit %s, erhalten: "], parts(t.get, t.give.enchant, all, GET) } }) do
        if #way[2] > 0 then
            for _, line in ipairs(ns.ChatLines(way[1]:format(t.partner), way[2])) do ns.Say(line, chan, nil, { ttl = 120 }) end
        end
    end
end

ns.OnEvent("TRADE_SHOW", function()
    cur = { partner = ns.TradePartner() }
end)

ns.OnEvent("TRADE_ACCEPT_UPDATE", function(mine, theirs)
    if not cur or cur.closed or (ns.Plain(mine) ~= 1 and ns.Plain(theirs) ~= 1) then return end
    cur.give, cur.get = read(true), read(false)
end)

ns.OnEvent("TRADE_CLOSED", function()
    if cur then cur.closed = cur.closed or GetTime() end
end)

ns.OnEvent("UI_INFO_MESSAGE", function(kind, text)
    local t = cur
    if not t then return end
    local result = ns.TradeResult(kind, text)
    if not result then return end
    cur = nil
    if result == "done" and not (t.closed and GetTime() - t.closed > LATE) then announce(t) end
end)
end)
