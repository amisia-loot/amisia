--[[preload
-- the client of a played character (STUB.me, changed by the test)
STUB.me = { inbox = {}, dur = {}, bankBags = {} }
GetMoney = function() return 100 end
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetInventoryItemDurability = function(slot) local d = STUB.me.dur[slot]; if d then return d[1], d[2] end end
GetInboxNumItems = function() return #STUB.me.inbox, #STUB.me.inbox end
GetInboxHeaderInfo = function(i)
    local m = STUB.me.inbox[i]
    return nil, nil, "Wer", "Betreff", m.money or 0, 0, m.days or 20, m.count or (m.items and #m.items) or nil
end
GetInboxItem = function(i, a)
    local x = (STUB.me.inbox[i].items or {})[a]
    if x then return "Ding", x[1], 134, x[2], 1, true, x.currency or false end
end
Enum.BagIndex = { Characterbanktab = -2, Keyring = -1, ReagentBag = 5 }
do
    local item = C_Container.GetContainerItemID
    C_Container.GetContainerItemID = function(bag, slot)
        if bag == -2 then return STUB.me.bankBags[slot] end
        return item(bag, slot)
    end
end
STUB.level = 60
STUB.bags = { [0] = { 2589, 6948 } }
STUB.worn = { [1] = "|cffffffff|Hitem:1001::::|h[Helm]|h|r" }
STUB.bankTabs = { 6, 7 }
AmisiaDB = { chars = { v = 1, list = {
    ["Vulo Lager"] = { at = 1000, class = "WARRIOR", level = 10, xp = -1, xpMax = 400, rested = 5, bank = "14047:40" } } } }
]]
-- What the review of the module Charaktere found (F-292, F-293): readings refused in combat or of a window half loaded,
-- currencies and letters whose items are not loaded, a character that wears nothing, the bag for reagents, ranks of
-- professions at once on the page, the line of bound reagents, days across the change to summer time, where lists start,
-- names that come later, texts for one.
local C, I = NS.Chars, NS.CharItems
local ME = STUB.player
local function e() return AmisiaDB.chars.list[ME] end
local function settle() STUB.tick(6) end
STUB.fire("PLAYER_ENTERING_WORLD", true, false); settle()
assert(e().bags == "2589:1,6948:1" and e().worn == "1001:1")

-- a saved entry with half an experience does not break the pages
NS.ShowCharacter("Vulo Lager")
assert(AmisiaDB.chars.list["Vulo Lager"].xpMax == nil and NS.PageFrame("characters").detail:IsShown(), "xp and its maximum only together")
NS.ShowCharacter()

-- the bank and the mailbox changed in a fight: read after it while their windows are open
STUB.bags[6], STUB.bags[7] = { 14047 }, { 14047 }
STUB.fire("BANKFRAME_OPENED"); STUB.tick(1)
assert(e().bank == "14047:2")
STUB.combat = true
STUB.bags[7] = { false }
STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().bank == "14047:2", "not in combat")
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED"); settle()
assert(e().bank == "14047:1", "the bank after the fight: " .. e().bank)
-- a tab whose bag the client has not loaded (no places yet, but a bag lies in it) says nothing about the bank
STUB.bags[7], STUB.me.bankBags = nil, { [2] = 4500 }
STUB.fire("PLAYERBANKSLOTS_CHANGED"); STUB.tick(1)
assert(e().bank == "14047:1" and C.ReadBank() == false, "half a bank is not read")
STUB.me.bankBags = {}
STUB.bags[6] = { 14047, 2589 }
STUB.fire("PLAYERBANKSLOTS_CHANGED"); STUB.tick(1)
assert(e().bank == "14047:1,2589:1", "a bought tab without a bag is empty")
-- a loading screen closes both windows, also when the client does not say so
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
STUB.bags[6] = { false }
STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().bank == "14047:1,2589:1", "no bank after a loading screen")
STUB.bags[6] = nil

STUB.me.inbox = { { items = { { 2589, 20 } } } }
STUB.fire("MAIL_SHOW"); STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
assert(e().mail[1][3] == "2589:20")
STUB.combat = true
STUB.me.inbox = {}
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
assert(#e().mail == 1, "not in combat")
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED"); settle()
assert(#e().mail == 0, "the letters after the fight")
-- a currency is no item (its number would be another item's)
STUB.me.inbox = { { items = { { 392, 50, currency = true }, { 4306, 2 } } } }
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
assert(e().mail[1][3] == "4306:2", "no currency: " .. e().mail[1][3])
-- a letter whose items the client has not loaded: the old letters stay, asked again on its own, in the end taken as it is
STUB.me.inbox = { { count = 2, items = { { 4306, 2 } } } }
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(0.6)
assert(e().mail[1][3] == "4306:2" and #e().mail == 1)
STUB.me.inbox[1].items[2] = { 2589, 7 }
STUB.tick(1)
assert(e().mail[1][3] == "4306:2,2589:7", "asked again: " .. e().mail[1][3])
STUB.me.inbox = { { count = 3, items = { { 4306, 1 } } } }
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(10)
assert(e().mail[1][3] == "4306:1", "never loaded: what is there counts in the end")
local asked, header = 0, GetInboxNumItems
GetInboxNumItems = function() asked = asked + 1 return header() end
STUB.tick(30)
GetInboxNumItems = header
assert(asked == 0, "and it does not ask for ever")
STUB.me.inbox = {}
STUB.fire("MAIL_INBOX_UPDATE"); STUB.fire("MAIL_CLOSED")

-- everything taken off: worn nowhere, not counted twice (bags and body); nothing at the logout or login is not believed
STUB.me.dur = { [1] = { 5, 50 } }
STUB.fire("UPDATE_INVENTORY_DURABILITY"); settle()
assert(e().dur == 10)
local worn = STUB.worn
STUB.worn, STUB.me.dur = {}, {}
STUB.bags[0] = { 2589, 6948, 1001 }
STUB.fire("PLAYER_EQUIPMENT_CHANGED", 1); STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().worn == "" and e().dur == nil and e().durAvg == nil, "nothing worn")
assert(select(2, I.Owners(1001)) == 1, "once, in the bags: " .. select(2, I.Owners(1001)))
NS.ShowCharacter(ME)
local info = NS.PageFrame("characters").detail.info
assert(info.unknown:GetText() == "" and not info.worn[1]:IsShown(), "known: nothing")
NS.ShowCharacter()
STUB.worn, STUB.bags[0] = worn, { 2589, 6948 }
STUB.fire("PLAYER_EQUIPMENT_CHANGED", 1); STUB.fire("BAG_UPDATE_DELAYED"); settle()
STUB.worn = {}
STUB.fire("PLAYER_EQUIPMENT_CHANGED", 1); STUB.fire("PLAYER_LOGOUT")
assert(e().worn == "1001:1", "an empty answer at the logout keeps the gear")
STUB.worn = worn

-- the bag for reagents not loaded: its items are not dropped
STUB.bags[5] = { 2589, 2589 }
STUB.freeSlots = { [0] = 0, [5] = 0 }
STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().bags == "2589:3,6948:1", e().bags)
STUB.bags[5] = { 2589, false }
STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().bags == "2589:3,6948:1", "half loaded: " .. e().bags)
STUB.bags[5], STUB.freeSlots = nil, nil

-- the ranks of the professions stand on the page at once
GetProfessions = function() return 1 end
local rank = 88
GetProfessionInfo = function() return "Bergbau", 1, rank, 150, 0, 0, 186 end
STUB.fire("SKILL_LINES_CHANGED"); settle()
assert(C.Find(ME).profs[1].rank == 88)
rank = 89
STUB.fire("SKILL_LINES_CHANGED"); STUB.tick(5)
assert(C.Find(ME).profs[1].rank == 89, "not the old one for up to a minute: " .. C.Find(ME).profs[1].rank)

-- bound reagents: only the own characters our lines name leave the guild's line, and the setting counts at once
local B = NS.ProfBound
local isBound, holders = B.IsBound, B.Holders
B.IsBound = function() return true end
B.Holders = function() return { { name = "Vulo Lager", n = 40, own = true }, { name = "Vulo Neu", n = 2, own = true }, { name = "Anna", n = 3 } } end
assert(B.TooltipLine(14047) == "Gebunden in der Gilde: Vulo Neu 2 (Twink), Anna 3", B.TooltipLine(14047))
NS.Set("chars.tooltip", false)
assert(B.TooltipLine(14047):find("Vulo Lager 40 (Twink)", 1, true), "without our lines: " .. B.TooltipLine(14047))
NS.Set("chars.tooltip", true)
B.IsBound, B.Holders = isBound, holders

-- days by the calendar, also where a day has 23 or 25 hours (the test's clock zone has such days or not)
local now = STUB.now
local function at(m, d, h, min) return time({ year = 2026, month = m, day = d, hour = h, min = min or 0 }) end
for _, x in ipairs({ { 3, 30 }, { 10, 26 }, { 6, 15 } }) do
    STUB.now = at(x[1], x[2], 0, 10)
    assert(C.SeenText(at(x[1], x[2], 0, 5)) == "heute")
    assert(C.SeenText(at(x[1], x[2] - 1, 0, 5)) == "gestern" and C.SeenText(at(x[1], x[2] - 1, 23, 55)) == "gestern", x[1] .. ": " .. C.SeenText(at(x[1], x[2] - 1, 0, 5)))
    assert(C.SeenText(at(x[1], x[2] - 2, 23, 55)) == "vor 2 Tagen", x[1] .. ": " .. C.SeenText(at(x[1], x[2] - 2, 23, 55)))
    assert(C.SeenText(at(x[1], x[2] - 7, 0, 5)) == "vor 7 Tagen")
end
STUB.now = now

-- a hidden character: no "Gegenstände zeigen" (the page does not know it and would show everyone's)
local function entry(name, text)
    for _, x in ipairs(C.Menu(C.Find(name))) do if x[1] == text then return x end end
end
assert(entry("Vulo Lager", "Gegenstände zeigen"))
C.SetHidden("Vulo Lager", true)
assert(not entry("Vulo Lager", "Gegenstände zeigen"))
NS.ShowCharacter("Vulo Lager")
assert(not NS.PageFrame("characters").detail.items:IsShown())

C.SetHidden("Vulo Lager", false)

-- the items page: another search or choice starts at the top, the same one again keeps its place
local many = {}
for i = 1, 60 do
    many[i] = (20000 + i) .. ":1"
    STUB.item(20000 + i, ("Ding %02d"):format(i), 1)
end
AmisiaDB.chars.list["Vulo Lager"].bags = table.concat(many, ",")
NS.CharsLoaded(AmisiaDB)
-- (the list stands there with a search text, F-414)
NS.ShowCharItems("ding", "Vulo Lager")
local p = NS.PageFrame("charitems")
assert(p.list:IsShown() and #p.list.items == 60)
p.list:GetScript("OnMouseWheel")(p.list, -30)
assert(p.list.offset == 30)
NS.Refresh()
assert(p.list.offset == 30, "a refresh keeps the place")
p.search:SetText("ding 0")
p.search:GetScript("OnTextChanged")(p.search, true)
assert(p.list.offset == 0, "another search: " .. p.list.offset)

-- the details: the names of the items in the mail come later, another character or part starts at its top
AmisiaDB.chars.list["Vulo Lager"].mail = { { math.floor(time()) + 86400, 0, "30001:2" } }
NS.ShowCharacter("Vulo Lager")
local d = NS.PageFrame("characters").detail
d.tabs.buttons.mail:Click()
assert(d.lines.rows[1].text:GetText():find("Item 30001", 1, true))
STUB.tick(5)   -- whatever else refreshes the page is done
STUB.item(30001, "Spätes Ding", 2)
STUB.fire("GET_ITEM_INFO_RECEIVED", 30001, true); STUB.tick(1)
assert(d.lines.rows[1].text:GetText():find("Spätes Ding", 1, true), "the name once it is there")
local letters = {}
for i = 1, 40 do letters[i] = { math.floor(time()) + 86400 + i, i, "" } end
AmisiaDB.chars.list["Vulo Lager"].mail = letters
C.Touch()
NS.Refresh()
d.lines:GetScript("OnMouseWheel")(d.lines, -9)
assert(d.lines.offset == 9)
NS.Refresh()
assert(d.lines.offset == 9, "a refresh keeps the place")
d.tabs.buttons.items:Click()
d.tabs.buttons.mail:Click()
assert(d.lines.offset == 0, "at the top")
d.tabs.buttons.info:Click()
C.SetHidden("Vulo Lager", true)

-- the card with one character
NS.ShowPage("overview")
local line
for _, c in ipairs(NS.PageFrame("overview").cards) do if c:IsShown() and c.title:GetText() == "Charaktere" then line = c.line1:GetText() end end
assert(line and line:find("auf 1 Charakter$"), tostring(line))

-- the self-test's report is copied to others: no amount of gold in it
assert(C.ProbeText():find("GetMoney ok", 1, true) and not C.ProbeText():find("100", 1, true), C.ProbeText())
print("chars review ok")
