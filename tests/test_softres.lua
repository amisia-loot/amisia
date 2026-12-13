-- Soft-reserve parsing, storage, tooltip line and loot marks.
assert(NS.Set("drops.tooltip", false))   -- the guild's drop rate of the looted items stays out of these tooltips
local csv = 'Item,ItemId,From,Name,Class,Spec,Note,Plus,Date\n'
    .. '"Cursed Vision of Sargeras",32235,Illidan,Fraktur,Shaman,Enhancement,,0,2026-09-19\n'
    .. '"Cursed Vision of Sargeras",32235,Illidan,fraktur,Shaman,,,0,2026-09-19\n'
    .. '"Blade, sharp",32837,Illidan,Chorf,Warrior,,"note, with comma",0,x\n'
    .. 'Broken,,Illidan,Nobody,Warrior,,,0,x\n'
local byItem, n, bad = NS.ParseSoftRes(csv)
assert(n == 2, "count " .. n)
assert(#bad == 1 and bad[1]:find("Broken", 1, true), "row without item id reported")
assert(#byItem[32235] == 1 and byItem[32235][1] == "Fraktur", "duplicate merged, capitalised")
assert(byItem[32837][1] == "Chorf")

-- header with a space in "Item ID"
byItem, n = NS.ParseSoftRes([[Item;Item ID;Name
X;32235;Vuloo
]])
assert(n == 1 and byItem[32235][1] == "Vuloo", "spaced header")

-- semicolon CSV
byItem, n = NS.ParseSoftRes("ID;Item;ItemId;Name\n1;X;32235;Vuloo\n")
assert(n == 1 and byItem[32235][1] == "Vuloo")

-- plain lines
local link = STUB.item(32235, "Cursed Vision of Sargeras", 4)
byItem, n, bad = NS.ParseSoftRes("Chorf " .. link .. "\nVuloo: 32837\nFraktur; 32235\nNobody\nAnna\t32837\n")
assert(n == 4 and #bad == 1 and bad[1] == "Nobody", "plain lines: " .. n .. " " .. #bad)
assert(#byItem[32235] == 2 and byItem[32235][1] == "Chorf" and byItem[32235][2] == "Fraktur", "sorted")
assert(byItem[32837][2] == "Vuloo" and byItem[32837][1] == "Anna")
assert(NS.ParseSoftRes("") and select(2, NS.ParseSoftRes("")) == 0)
-- two numbers on a line are no name with one item
byItem, n, bad = NS.ParseSoftRes("Amy 32235 32236\nBob: 30000, 30001\nAmy Smith 32235\n")
assert(n == 1 and #bad == 2 and byItem[32235][1] == "Amy Smith", "junk names: " .. n .. " " .. #bad)

-- storage
local count, badLines = NS.SetSoftRes("Chorf " .. link)
assert(count == 1 and #badLines == 0)
assert(NS.ReservedBy(32235)[1] == "Chorf" and #NS.ReservedBy(1) == 0 and #NS.ReservedBy("32235") == 1)
assert(AmisiaDB.softres.date == date("%Y-%m-%d"))
assert(AmisiaDB.softres.count == 1)

-- tooltip line
local lines = {}
GameTooltip.AddLine = function(_, t) lines[#lines + 1] = t end
GameTooltip.GetItem = function() return "Cursed Vision of Sargeras", link end
STUB.showTooltip(GameTooltip)
assert(lines[1] and lines[1]:find("Reserviert: Chorf", 1, true), lines[1] or "no line")
GameTooltip.GetItem = function() return "Other", STUB.item(1, "Other", 4) end
STUB.showTooltip(GameTooltip)
assert(#lines == 1, "no line for an unreserved item")

-- loot marks on the elements of the scrolling loot window, on their item icon
STUB.loot = { { link = link, name = "Cursed Vision of Sargeras" }, { link = STUB.item(2, "Plain", 4), name = "Plain" },
    { link = link, name = "Cursed Vision of Sargeras" } }
local box = LootFrame.ScrollBox
local b1, b2 = box.frames[1], box.frames[2]
box:ShowFrom(1)
STUB.fire("LOOT_OPENED"); STUB.tick(0)
NS.MarkSoftResLoot()
assert(NS.SoftResMarkShown(b1) == true and NS.SoftResMarkShown(b2) == false, "only the reserved item is marked")
assert(NS.SoftResMark(b1).parent == b1.Item, "on the element's item icon")
box:ShowFrom(2)   -- scrolled: the second element shows slot 3, the first slot 2
assert(NS.SoftResMarkShown(b1) == false and NS.SoftResMarkShown(b2) == true, "the marks follow the scrolling")
box:ShowFrom(1)
NS.ClearSoftRes()
NS.MarkSoftResLoot()
assert(NS.SoftResMarkShown(b1) == false and #NS.ReservedBy(32235) == 0)

-- window
NS.ToggleSoftResFrame()
assert(NS.SoftResFrame:IsShown())
NS.SoftResFrame.editBox:SetText("Chorf " .. link .. "\nJunk")
NS.SoftResFrame.applyBtn:Click()
assert(NS.SoftResFrame.resultText:GetText():find("1 Reservierungen", 1, true) and NS.SoftResFrame.resultText:GetText():find("1 Zeilen", 1, true), NS.SoftResFrame.resultText:GetText())
assert(#NS.ReservedBy(32235) == 1)
NS.SoftResFrame.clearBtn:Click()
assert(#NS.ReservedBy(32235) == 0)

-- tooltip in a group: only reservers from the group, the count, "du" for oneself, the rest counted
NS.SetSoftRes("Fraktur 32235\nVuloo 32235\nVuloo 32235\nAnna 32235\nBob 32235\n")
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur Berg", class = "SHAMAN" } }
-- the loot lead's key lines (F-299) have a test of their own
NS.Set("rolls.clickHints", false)
lines = {}
GameTooltip.GetItem = function() return "Cursed Vision of Sargeras", link end
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
STUB.showTooltip(GameTooltip)
assert(lines[1] == "Reserviert: |cff0070deFraktur|r, |cff4fbf7adu x2|r (+2 außerhalb: |cff8f86a3Anna|r, |cff8f86a3Bob|r)", tostring(lines[1]))
-- a second call for the same build adds nothing
STUB.showTooltip(GameTooltip)
assert(#lines == 1, "one line per tooltip build: " .. #lines)
-- a cleared tooltip gets it again
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
STUB.showTooltip(GameTooltip)
assert(#lines == 2)
-- the setting off: everyone
assert(NS.Set("softres.tooltipGroup", false))
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
STUB.showTooltip(GameTooltip)
assert(lines[3] == "Reserviert: |cff8f86a3Anna|r, |cff8f86a3Bob|r, |cff0070deFraktur|r, |cff4fbf7adu x2|r", tostring(lines[3]))
NS.Reset("softres.tooltipGroup")
-- alone: everyone
STUB.roster = {}
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
STUB.showTooltip(GameTooltip)
assert(lines[4] == "Reserviert: Anna, Bob, Fraktur, |cff4fbf7adu x2|r", tostring(lines[4]))
-- in a group without any reserver from it
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Chorf", class = "WARRIOR" } }
NS.SetSoftRes("Anna 32235\nBob 32235\n")
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
STUB.showTooltip(GameTooltip)
assert(lines[5] and lines[5]:find("+2 außerhalb: |cff8f86a3Anna|r, |cff8f86a3Bob|r", 1, true), tostring(lines[5]))
-- an error in the body goes to the error handler and breaks nothing
GameTooltip.AddLine = function() error("kaputt") end
local errh, caught = geterrorhandler, nil
geterrorhandler = function() return function(e) caught = e end end
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
local ok = pcall(STUB.showTooltip, GameTooltip)
geterrorhandler = errh
assert(ok, "the hook does not raise")
assert(caught and tostring(caught):find("kaputt", 1, true), tostring(caught))

-- softres.it's CSV of 2026: "Raider Name" holds the name (the old "Name" column is gone), lines end
-- in CRLF, quoted fields with commas
do
    local csv = "Item Name,Item ID,From,Raider Name,Raider Class,Raider Spec,Raider Note,Extra Reserves,Date\r\n"
        .. "\"Cursed Vision of Sargeras\",32235,\"Illidan Stormrage\",Fraktur,Warrior,Arms,\"bitte, danke\",0,2026-10-11 20:00:00\r\n"
        .. "Warglaive of Azzinoth,32837,Illidan Stormrage,Anna,Rogue,Combat,,0,2026-10-11 20:01:00\r\n"
    local byItem, count, bad = NS.ParseSoftRes(csv)
    assert(count == 2 and #bad == 0, "two reservations: " .. tostring(count) .. ", bad " .. #bad)
    assert(byItem[32235] and byItem[32235][1] == "Fraktur" and byItem[32837][1] == "Anna", "names from Raider Name")
end

-- security (2026-11-19): a crafted paste neither freezes the client nor fills the saved list
do
    local t0 = os.clock()
    local _, n = NS.ParseSoftRes("Anna" .. (" "):rep(100000) .. "32235")
    assert(os.clock() - t0 < 2, "a long line of spaces is read in linear time")
    assert(n == 0, "a line cut at 2000 bytes is no reservation")
    local big = {}
    for i = 1, 3000 do big[#big + 1] = "Anna" .. string.char(97 + i % 26) .. string.char(97 + math.floor(i / 26) % 26) .. " " .. (1000 + i) end
    local text = table.concat(big, "\n")
    local _, count = NS.ParseSoftRes(text)
    assert(count <= 2000, "at most 2000 reservations: " .. count)
    local _, _, _, _, _, _, extra = NS.ParseSoftRes(("Anna 32235\n"):rep(7000))
    assert(extra.err == "big", "a paste over 64 KB is refused")
    local _, c2 = NS.ParseSoftRes("An\1na 32235")
    assert(c2 == 0, "a name with a control character is refused")
end
