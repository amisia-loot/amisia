-- Trades said in the group chat (TradeAnnounce.lua, F-300): what was accepted last, only when the trade
-- is complete, only with someone of the group; the loot lead by default; quality, gold, enchantments.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Anna Bergmann", class = "PRIEST" } }
STUB.leader = true
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local chest, water, staff = STUB.item(30000, "Brustplatte", 4), STUB.item(30002, "Wasser", 1), STUB.item(30003, "Stab", 3)
local mine, theirs, gold, their = {}, {}, 0, 0
_G.GetTradePlayerItemInfo = function(i) local t = mine[i]; if t then return t.name, 134, t.n or 1, t.q, t.ench end end
_G.GetTradeTargetItemInfo = function(i) local t = theirs[i]; if t then return t.name, 134, t.n or 1, t.q, true, t.ench end end
_G.GetTradePlayerItemLink = function(i) return mine[i] and mine[i].link end
_G.GetTradeTargetItemLink = function(i) return theirs[i] and theirs[i].link end
_G.GetPlayerTradeMoney = function() return gold end
_G.GetTargetTradeMoney = function() return their end
local function trade(who, how, closeFirst)
    STUB.chat = {}
    STUB.npc = who
    STUB.fire("TRADE_SHOW")
    STUB.fire("TRADE_ACCEPT_UPDATE", 1, 0)
    STUB.fire("TRADE_ACCEPT_UPDATE", 1, 1)
    local m, t = mine, theirs
    mine, theirs = {}, {}
    STUB.fire("TRADE_ACCEPT_UPDATE", 0, 0)
    if closeFirst then STUB.fire("TRADE_CLOSED") end
    STUB.fire("UI_INFO_MESSAGE", 60, how)
    if not closeFirst then STUB.fire("TRADE_CLOSED") end
    STUB.tick(3)
    mine, theirs = m, t
    return STUB.chat
end
mine = { { name = "Brustplatte", link = chest, q = 4 }, { name = "Wasser", link = water, q = 1, n = 20 } }
theirs = { [7] = { name = "Stab", link = staff, q = 3, ench = "Kreuzfahrer" } }
gold, their = 0, 52000

-- not the loot lead: nothing
NS.Set("ui.view", "raider")
assert(#trade("Anna Bergmann", ERR_TRADE_COMPLETE) == 0, "only the loot lead by default")
-- enchantments always
NS.Set("trade.sayEnchant", true)
local c = trade("Anna Bergmann", ERR_TRADE_COMPLETE)
assert(#c == 1 and c[1].chan == "RAID" and has(c[1].text, "gegeben: ") and has(c[1].text, "verzaubert mit Kreuzfahrer") and not has(c[1].text, "Brustplatte"), c[1] and c[1].text)
NS.Set("trade.sayEnchant", false)
NS.Set("ui.view", "officer"); NS.Set("loot.lead", "me")

for _, first in ipairs({ true, false }) do
    c = trade("Anna Bergmann", ERR_TRADE_COMPLETE, first)
    assert(#c == 2, "given and received: " .. #c)
    assert(has(c[1].text, "Handel mit Anna Bergmann, gegeben: ") and has(c[1].text, chest) and has(c[1].text, "Kreuzfahrer"), c[1].text)
    assert(not has(c[1].text, "Wasser"), "white items are below the quality")
    assert(has(c[2].text, "erhalten: 5g 20s"), c[2].text)
end
NS.Set("trade.sayQuality", 0); NS.Set("trade.sayGoldIn", false); NS.Set("trade.sayEnchantOut", false)
c = trade("Anna Bergmann", ERR_TRADE_COMPLETE)
assert(#c == 1 and has(c[1].text, "Wasser") and has(c[1].text, "x20") and not has(c[1].text, "Kreuzfahrer"), "quality and the single switches")
assert(#trade("Anna Bergmann", ERR_TRADE_CANCELLED) == 0, "a cancelled trade")
assert(#trade("Fremder", ERR_TRADE_COMPLETE) == 0, "a stranger's trade stays private")
STUB.secret[ERR_TRADE_COMPLETE] = true
assert(#trade("Anna Bergmann", ERR_TRADE_COMPLETE) == 0, "a secret message says nothing")
STUB.secret[ERR_TRADE_COMPLETE] = nil
NS.Set("trade.announce", "off")
assert(#trade("Anna Bergmann", ERR_TRADE_COMPLETE) == 0, "off")
