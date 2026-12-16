-- The loot lead's clicks on an item (ItemClicks.lua, F-299): Alt-click in the bags starts a round for a
-- tradeable item, only as loot lead and never from a chat link; its "Vergeben" opens the award dialog
-- with the winner; Ctrl+Shift-click asks, then writes the award to the disenchanter; the tooltip names
-- the keys that are on.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function said(part)
    for _, m in ipairs(STUB.messages) do if has(m, part) then return true end end
    return false
end
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Anna Bergmann", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = NS.Active()
assert(s, "a recording")
NS.Set("loot.lead", "me")
assert(NS.IsLootLead(), "the loot lead")

local link = STUB.item(30000, "Brustplatte", 4)
local bound = STUB.item(30001, "Eigene Hose", 4)
local water = STUB.item(30002, "Wasser", 1)
local two = STUB.item(30003, "Set-Marke", 4)
STUB.bags[0] = { 30000, 30001, 30002, 30003, 30003 }
local TWO_HOURS = BIND_TRADE_TIME_REMAINING:format("1 Std. 12 Min.")
STUB.bagInfo[0] = { { guid = "Item-1", trade = TWO_HOURS, bound = true }, { guid = "Item-2", bound = true },
                    { guid = "Item-3", bound = false }, { guid = "Item-4", trade = TWO_HOURS, bound = true },
                    { guid = "Item-5", trade = TWO_HOURS, bound = true } }
local ctrl = false
_G.IsControlKeyDown = function() return ctrl end
local function loc(slot) return { GetBagAndSlot = function() return 0, slot end } end
local function click(l, place, keys)
    STUB.alt, STUB.shift, ctrl = keys:find("a") ~= nil, keys:find("s") ~= nil, keys:find("c") ~= nil
    HandleModifiedItemClick(l, place)
    STUB.alt, STUB.shift, ctrl = false, false, false
end

-- a chat link, a bound item, a white one, another key: no round
click(link, nil, "a")
assert(not NS.CurrentRoll(), "a chat link starts nothing")
click(bound, loc(2), "a")
assert(not NS.CurrentRoll() and said("nicht mehr handelbar: keine Runde"), "a bound item starts nothing")
click(water, loc(3), "a")
assert(not NS.CurrentRoll() and said("nur für grüne und bessere"), "white items start nothing")
NS.Set("rolls.bagClick", false)
click(link, loc(1), "a")
assert(not NS.CurrentRoll(), "switched off")
NS.Set("rolls.bagClick", true)
-- not the loot lead
NS.Set("ui.view", "raider")
click(link, loc(1), "a")
assert(not NS.CurrentRoll(), "a raider starts nothing")
NS.Set("ui.view", "officer")

-- the tradeable item: a round, then the dialog with the chosen winner
click(link, loc(1), "a")
local r = NS.CurrentRoll()
assert(r and r.item == 30000 and not r.copies, "the round runs")
NS.StopRoll()
NS.AddRollText("Anna Bergmann 77", "")
local F = NS.RollFrame
local row
for _, x in ipairs(F.rows) do if x:IsShown() and x.who == "Anna Bergmann" then row = x end end
assert(row, "Anna's row")
row.award:Click()
assert(AmisiaAwardDialog:IsShown(), "the award dialog opens")
assert(has(AmisiaAwardDialog.winner:GetValue() or "", "Anna Bergmann"), "with Anna")
AmisiaAwardDialog.give:Click()
local a = s.awards[#s.awards]
assert(a and a.item == 30000 and a.name == "Anna Bergmann" and a.kind == "MS", "the award is written")
assert(NS.HandoverList()[1].item == 30000, "and waits for the trade")

-- the copy waits for Anna: no new round and no second award for it
STUB.messages = {}
local before = NS.CurrentRoll()
click(link, loc(1), "a")
assert(NS.CurrentRoll() == before and said("schon vergeben"), "an awarded copy starts no round")
NS.Set("awards.deName", "Fraktur"); STUB.messages = {}
click(link, loc(1), "cs")
assert(said("schon vergeben") and #s.awards == 1, "nor goes to the disenchanter")
NS.Reset("awards.deName")

-- a stack: one copy, and its round ends in the dialog too
local mat = STUB.item(30009, "Urfeuer", 2)
STUB.bags[0][6] = 30009; STUB.bagInfo[0][6] = { guid = "Item-9", bound = false, count = 5 }
click(mat, loc(6), "a")
assert(NS.CurrentRoll().item == 30009 and not NS.CurrentRoll().copies, "a stack is one copy")
NS.StopRoll(); NS.AddRollText("Fraktur 50", "")
AmisiaAwardDialog:Hide()
for _, x in ipairs(F.rows) do if x:IsShown() and x.who == "Fraktur" then x.award:Click() end end
assert(AmisiaAwardDialog:IsShown(), "the dialog for a stack")
AmisiaAwardDialog:Hide()

-- two free copies: two winners
click(two, loc(4), "a")
assert(NS.CurrentRoll().item == 30003 and NS.CurrentRoll().copies == 2, "two copies")
NS.StopRoll()

-- one of them is the lead's own win: one copy is left to roll for
local own = NS.AddAwardTo(s, { name = "Vuloo", item = 30003, kind = "MS", t = time(), manual = true })
click(two, loc(4), "a")
assert(not NS.CurrentRoll().copies, "the own copy is no prize")
NS.StopRoll(); NS.DeleteAward(s, own.id)
-- the question before a hard reserve keeps the copies
AmisiaDB.softres = { version = 3, byItem = {}, times = {}, hard = { [30003] = { to = "Gilde", note = "" } }, count = 0, date = "2026-01-01",
                     notes = {}, classes = {}, plus = {}, renamed = {}, reminded = {} }
local asked
local popup = StaticPopup_Show
_G.StaticPopup_Show = function(which, _, _, data) asked = which == "AMISIA_HR_ROLL" and data or asked end
click(two, loc(4), "a")
_G.StaticPopup_Show = popup
StaticPopupDialogs.AMISIA_HR_ROLL.OnAccept(nil, asked)
assert(NS.CurrentRoll().item == 30003 and NS.CurrentRoll().copies == 2, "two copies after the question")
NS.StopRoll(); AmisiaDB.softres = nil

-- disenchant: no name, then the question
local n = #s.awards
click(two, loc(4), "cs")
assert(said("Kein Entzauberer eingetragen"), "the setting is named")
NS.Set("awards.deName", "Fraktur")
local shown
local real = StaticPopup_Show
_G.StaticPopup_Show = function(which, t1, t2, data) shown = { which = which, t2 = t2, data = data } return real(which, t1, t2, data) end
click(two, nil, "cs")
assert(not shown, "a chat link asks nothing")
click(two, loc(4), "cs")
assert(shown and shown.which == "AMISIA_DISENCHANT" and shown.t2 == "Fraktur", "asks first")
assert(#s.awards == n, "nothing before the answer")
StaticPopupDialogs.AMISIA_DISENCHANT.OnAccept(nil, shown.data)
assert(#s.awards == n + 1 and s.awards[n + 1].to == "de" and s.awards[n + 1].item == 30003, "the award to the disenchanter")

-- the tooltip
local function tip(l, slot)
    local lines = {}
    GameTooltip.GetOwner = function() return slot and { GetBagID = function() return 0 end, GetID = function() return slot end } or nil end
    local add = GameTooltip.AddLine
    GameTooltip.AddLine = function(_, t) lines[#lines + 1] = t end
    GameTooltip:Hide()
    local cleared = GameTooltip:GetScript("OnTooltipCleared")
    if cleared then cleared(GameTooltip) end
    STUB.showTooltip(GameTooltip, l)
    GameTooltip.AddLine = add
    return table.concat(lines, "\n")
end
local t = tip(two, 4)
assert(has(t, "Alt-Klick: Würfeln") and has(t, "Alt+Shift-Klick: Beute vergeben") and has(t, "Strg+Shift-Klick: Entzaubern"), t)
assert(not has(tip(bound, 2), "Alt-Klick"), "not on a bound item")
assert(not has(tip(link), "Alt-Klick"), "not on a chat link")
NS.Set("rolls.bagClick", false)
t = tip(link, 1)
assert(not has(t, "Alt-Klick: Würfeln") and has(t, "Entzaubern"), "only the keys that are on: " .. t)
NS.Set("rolls.clickHints", false)
assert(not has(tip(two, 4), "Strg+Shift-Klick"), "switched off")

-- the client hands no place over (Forever, user 2026-12-16: "ich wollte so alt draufdrücken, ging nicht"): the bag
-- button under the mouse is the place; a chat link under the mouse is none
NS.StopRoll()
NS.Set("rolls.bagClick", true)
local cape = STUB.item(30010, "Umhang der Probe", 4)
STUB.bags[0][7] = 30010
STUB.bagInfo[0][7] = { guid = "Item-7", trade = TWO_HOURS, bound = true }
local bagButton = { GetBagID = function() return 0 end, GetID = function() return 7 end }
_G.GetMouseFoci = function() return { bagButton } end
click(cape, nil, "a")
local r2 = NS.CurrentRoll()
assert(r2 and r2.item == 30010 and not r2.done, "a round from the bag button under the mouse")
NS.StopRoll()
NS.CurrentRoll().done = true
_G.GetMouseFoci = function() return { { GetName = function() return "ChatFrame1" end } } end
local before = NS.CurrentRoll()
click(cape, nil, "a")
assert(NS.CurrentRoll() == before, "a chat link still starts nothing")
-- another item in the button's slot: not this click's place
_G.GetMouseFoci = function() return { { GetBagID = function() return 0 end, GetID = function() return 3 end } } end
click(cape, nil, "a")
assert(NS.CurrentRoll() == before, "the slot under the mouse holds another item")
_G.GetMouseFoci = nil
