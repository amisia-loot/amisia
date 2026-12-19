-- The dungeon cards, the dungeon picker and the currencies learned in dungeons (F-265): AmisiaDB.coins shaped on
-- load (keys, ids, names, caps); a currency gained inside a 5-player dungeon (CURRENCY_DISPLAY_UPDATE with a
-- rise, or the own CHAT_MSG_CURRENCY line) is kept for it after a few seconds, not outside, not a loss, not a
-- quest's reward (a quest turned in shortly before or after); RG.Coins joins the data's and the learned ones;
-- the page Dungeons starts with the cards (the table on "Tabelle"), a card shows the keys (grey while missing,
-- the tooltip: who needs it, have or the next step; a click opens the part Zugang), the open quests and the
-- currencies; the detail's picker opens three level columns, the own one orange, the open dungeon marked, a
-- row with a currency its icon; a pick opens that dungeon.
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function has(t, s) return tostring(t or ""):find(s, 1, true) ~= nil end
local RG = NS.RunGains

STUB.class, STUB.level, STUB.faction = "WARRIOR", 42, "Alliance"
local REAL = 3001
_G.C_CurrencyInfo = { GetCurrencyInfo = function(id)
    if id == REAL then return { name = "Angelaufener Lorenhallreal", iconFileID = 5555, quantity = 33, maxQuantity = 165 } end
    if id == 3004 then return { name = "Zeitsplitter", iconFileID = 6666, quantity = 1 } end
    return { name = "Währung " .. id, iconFileID = 7000 + id % 100, quantity = 1 }
end }

---------------------------------------------------------------------------
-- the saved list is shaped on load
---------------------------------------------------------------------------
AmisiaDB.coins = { v = 1, list = {
    deadmines = { [REAL] = { n = "Angelaufener Lorenhallreal", t = 100 }, [0] = { n = "x", t = 1 }, [12] = { n = "|cffbad|r", t = 5 },
        [13] = { n = "Ohne Zeit" } },
    ["bad key!"] = { [14] = { n = "Weg", t = 1 } },
    wc = "kaputt",
} }
RG.CoinsLoaded()
local L = AmisiaDB.coins.list
assert(L.deadmines[REAL] and L.deadmines[0] == nil and L.deadmines[12] == nil and L.deadmines[13] == nil, "bad ids, names, times dropped")
assert(L["bad key!"] == nil and L.wc == nil, "bad keys and sets dropped")
AmisiaDB.coins = { v = 1, list = { x = {} } }
for i = 1, 12 do AmisiaDB.coins.list.x[100 + i] = { n = "W" .. i, t = 1000 + i } end
RG.CoinsLoaded()
local n = 0
for id in pairs(AmisiaDB.coins.list.x) do n = n + 1; assert(id > 104, "the newest stay: " .. id) end
assert(n == 8, "8 per dungeon: " .. n)
AmisiaDB.coins = nil
RG.CoinsLoaded()
assert(type(AmisiaDB.coins) == "table" and AmisiaDB.coins.v == 1 and next(AmisiaDB.coins.list) == nil, "an empty list")

---------------------------------------------------------------------------
-- learning: inside a dungeon, a rise, not a quest's
---------------------------------------------------------------------------
STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }
STUB.fire("CURRENCY_DISPLAY_UPDATE", REAL, 34, 1)
STUB.tick(5)
assert(next(AmisiaDB.coins.list) == nil, "nothing outside a dungeon")

STUB.instance = { name = "Die Todesminen", type = "party", id = 36 }
STUB.fire("CURRENCY_DISPLAY_UPDATE", REAL, 33, -1)
STUB.tick(5)
assert(next(AmisiaDB.coins.list) == nil, "a loss is no gain")
STUB.fire("CURRENCY_DISPLAY_UPDATE", REAL, 35, 2)
assert(next(AmisiaDB.coins.list) == nil, "kept only a moment later (a quest may name itself after)")
STUB.tick(5)
local got = AmisiaDB.coins.list.deadmines
assert(got and got[REAL] and got[REAL].n == "Angelaufener Lorenhallreal" and got[REAL].t > 0, "kept for the Deadmines")

-- a quest's reward: turned in just after or just before the gain
STUB.fire("CURRENCY_DISPLAY_UPDATE", 3002, 1, 1)
STUB.tick(1)
STUB.fire("QUEST_TURNED_IN", 123, 0, 0)
STUB.tick(5)
assert(got[3002] == nil, "a quest turned in right after: the quest's")
STUB.fire("QUEST_TURNED_IN", 124, 0, 0)
STUB.tick(1)
STUB.fire("CURRENCY_DISPLAY_UPDATE", 3003, 1, 1)
STUB.tick(5)
assert(got[3003] == nil, "a quest turned in right before: the quest's")
STUB.tick(10)

-- the own chat line with the currency's link
STUB.fire("CHAT_MSG_CURRENCY", "Ihr erhaltet: |cffffffff|Hcurrency:3004:1|h[Zeitsplitter]|h|r")
STUB.tick(5)
assert(got[3004] and got[3004].n == "Zeitsplitter", "the chat line's link")
STUB.fire("CHAT_MSG_CURRENCY", "Ihr erhaltet: nichts")
STUB.tick(5)

-- the data's and the learned ones
local coins = RG.Coins("deadmines")
assert(#coins == 2 and coins[1][1] == REAL and coins[1][2] == "Angelaufener Lorenhallreal" and coins[1][3] == 5555
    and coins[2][1] == 3004, "the learned ones in the order first seen, with name and icon")
assert(#RG.Coins("wc") == 0 and #RG.Coins(nil) == 0, "none elsewhere")
STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }

---------------------------------------------------------------------------
-- the page: the cards first
---------------------------------------------------------------------------
NS.ShowPage("dungeons")
local B = NS.PageFrame("dungeons")
assert(B.cards:IsShown() and not B.table:IsShown() and not B.table.head:IsShown(), "the cards first")
assert(B.viewTabs.cards.on and not B.viewTabs.table.on, "the tab Karten on")
local function cardOf(key)
    for _, c in ipairs(B.cards.cards) do
        if c:IsShown() and c.item and c.item.key == key then return c end
    end
end
local dm = cardOf("deadmines")
assert(dm and dm.coinFrame:IsShown() and dm.coins[1]:IsShown() and dm.coins[2]:IsShown(), "the Deadmines' currencies")
assert(not cardOf("wc").coinFrame:IsShown(), "none on another card")
-- every dungeon a card, a head per level range
local all = NS.DungeonList()
local shown = 0
for _, c in ipairs(B.cards.cards) do if c:IsShown() then shown = shown + 1 end end
assert(shown == #all, "every dungeon a card: " .. shown .. "/" .. #all)
local heads = 0
for _, h in ipairs(B.cards.heads) do if h:IsShown() then heads = heads + 1 end end
assert(heads >= 4, "a head per level range: " .. heads)

-- a wing: its whole instance over its name
local gy = cardOf("smgy")
assert(gy and gy.label:IsShown() and plain(gy.label:GetText()) == plain(gy.label:GetText()):upper() and plain(gy.label:GetText()) ~= "",
    "the wing's instance over it: " .. tostring(gy and gy.label:GetText()))
assert(not cardOf("wc").label:IsShown(), "no line over a dungeon of its own")

-- the keys: Dire Maul West's, grey while missing; the tooltip; a click opens the part Zugang
local dire = cardOf("dmwest")
assert(dire and dire.keys[1]:IsShown() and dire.keys[1].icon.desaturated, "the missing key grey")
assert(dire.keys[1].k.item == 18249, "the Crescent Key first")
local lines = {}
local keep = GameTooltip.AddLine
GameTooltip.AddLine = function(_, t) lines[#lines + 1] = plain(t) end
dire.keys[1]:GetScript("OnEnter")(dire.keys[1])
GameTooltip.AddLine = keep
local tip = table.concat(lines, "\n")
assert(has(tip, "Einer der Gruppe reicht.") and has(tip, "Du hast ihn nicht.") and has(tip, "Reiter Zugang"), tip)
-- the next step names an action too (F-266): the Crescent Key's way is a step without a quest
assert(has(tip, "Nächster Schritt: Pusillin jagen"), tip)
STUB.bags[0] = { 18249 }
NS.Refresh()
dire = cardOf("dmwest")
assert(not dire.keys[1].icon.desaturated, "the key there: in colour")
lines = {}
GameTooltip.AddLine = function(_, t) lines[#lines + 1] = plain(t) end
dire.keys[1]:GetScript("OnEnter")(dire.keys[1])
GameTooltip.AddLine = keep
assert(has(table.concat(lines, "\n"), "Du hast ihn."), "have it")
STUB.bags[0] = nil
dire.keys[1]:Click()
assert(B.chosen == "dmwest" and B.accessView:IsShown() and AmisiaDB.settings.bis.dpart == "access", "the part Zugang")

-- the picker of the detail: three columns, the own level orange, the open dungeon marked
assert(B.pick:IsShown() and B.back:IsShown(), "the picker next to the link back")
assert(has(B.pick.label:GetText(), "Dire Maul") or has(B.pick.label:GetText(), "Düsterbruch"), B.pick.label:GetText())
B.pick:Click()
local P = _G.AmisiaDungeonPick
assert(P and P:IsShown(), "the panel opens")
assert(not P.cols[1].tag:IsShown() and P.cols[2].tag:IsShown() and not P.cols[3].tag:IsShown(), "level 42: the middle column is yours")
local chosenRow, dmRow
for _, r in ipairs(P.rows) do
    if r:IsShown() and r.item.key == "dmwest" then chosenRow = r end
    if r:IsShown() and r.item.key == "deadmines" then dmRow = r end
end
assert(chosenRow and chosenRow.ground:IsShown(), "the open dungeon marked")
assert(dmRow and dmRow.coin:IsShown() and not chosenRow.coin:IsShown(), "the currency's icon on its row")
assert(P.legend:IsShown() and has(P.legend:GetText(), "Angelaufener Lorenhallreal"), "the legend names it")
dmRow:Click()
assert(not P:IsShown() and B.chosen == "deadmines" and B.art:IsShown(), "a pick opens that dungeon")
B.pick:Click()
B.pick:Click()
assert(not P:IsShown(), "a second click closes it")

-- back to the start, the table on "Tabelle"
B.back:Click()
B.viewTabs.table:Click()
assert(B.table:IsShown() and not B.cards:IsShown() and AmisiaDB.settings.bis.dview == "table", "the table")
B.viewTabs.cards:Click()
assert(B.cards:IsShown() and AmisiaDB.settings.bis.dview == nil, "the cards again")
print("dungeon cards: coins shaped, learned (not outside, no loss, no quest), chat link, cards, wings, keys, picker, views")
