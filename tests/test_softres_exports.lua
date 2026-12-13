-- The four exports of softres.it as the site writes them (read from a Forever raid on 2026-12-13, names
-- made up), what the list does with them, and the reservers' names on a drop (F-297, D-223).
assert(NS.Set("drops.tooltip", false))
NS.Set("ui.view", "officer")
local function fixture(name)
    local fh = assert(io.open(ADDON_DIR .. "/../tests/fixtures/" .. name, "rb"))
    local text = fh:read("*a")
    fh:close()
    return (text:gsub("%s+$", ""))
end
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local pack = STUB.item(17966, "Onyxia Hide Backpack", 2)
local headH, headA = STUB.item(18422, "Head of Onyxia", 4), STUB.item(18423, "Head of Onyxia", 4)
local token = STUB.item(279031, "Corrupted Helm of the Warden", 4)

---------------------------------------------------------------------------
-- every export gives the same list
---------------------------------------------------------------------------
local EXPORTS = {
    csv = 'Item,ItemId,From,Name,DiscordId,DiscordUsername,Class,Spec,Note,Date,Plus\n'
        .. '"Onyxia Hide Backpack",17966,Onyxia,"Vulo Sturmwind",216189676485210000,vulo01,Druid,Balance,"Tank, bitte","2026-12-13 10:12:46",2\n',
    window = 'Item Name,Item ID,From,Raider Name,Raider Class,Raider Spec,Raider Note,Extra Reserves,Date\r\n'
        .. 'Onyxia Hide Backpack,17966,Onyxia,Vulo Sturmwind,Druid,Balance,"Tank, bitte",0,2026-12-13 10:12:46\r\n',
    lootreserve = 'Player,Class,Spec,ExtraReserves,Item,From,Note,Date,Plus\n'
        .. '"Vulo Sturmwind",Druid,Balance,0,17966,Onyxia,"Tank, bitte","2026-12-13 10:12:46",2\n',
    weakaura = 'ItemId,Name,Class,Note\n17966,"Vulo Sturmwind",Druid,"Tank, bitte"\n',
}
for kind, text in pairs(EXPORTS) do
    for _, t in ipairs({ text, "\239\187\191" .. text, (text:gsub("\r?\n$", "")) }) do   -- plain, with a byte order mark, without the last line end
        local byItem, n, bad, _, _, _, extra = NS.ParseSoftRes(t)
        assert(extra.src == "csv" and not extra.err and n == 1 and #bad == 0, kind .. ": " .. n .. " / " .. #bad)
        assert(byItem[17966][1] == "Vulo Sturmwind", kind)
        assert(extra.classes["Vulo Sturmwind"] == "Druid" and extra.notes["Vulo Sturmwind"] == "Tank, bitte", kind .. ": class and note")
        assert(extra.plus["Vulo Sturmwind"] == ((kind == "csv" or kind == "lootreserve") and 2 or nil), kind .. ": +1")
    end
end

-- a note of several lines is one row, a doubled quote one quote, a tab separates too
local byItem, n, bad, _, _, _, extra = NS.ParseSoftRes('ItemId,Name,Class,Note\n17966,Anna,Mage,"erste ""Zeile""\nzweite, 12"\n17966,Bob,Rogue,\n')
assert(n == 2 and #bad == 0 and byItem[17966][2] == "Bob", "rows: " .. n .. " / " .. #bad)
assert(extra.notes.Anna == 'erste "Zeile" zweite, 12', tostring(extra.notes.Anna))
byItem, n = NS.ParseSoftRes("Item ID\tRaider Name\n17966\tAnna Stein\n")
assert(n == 1 and byItem[17966][1] == "Anna Stein", "tabs")
-- a quote that never closes takes no other row with it
_, n = NS.ParseSoftRes('ItemId,Name,Class,Note\n17966,Anna,Mage,"offen\n17966,Bob,Rogue,\n')
assert(n == 2, "an open quote: " .. n)
-- stray quotes: every raider stays (a quote closes only before a delimiter or a line end)
for _, text in ipairs({ 'ItemId,Name,Class,Note\n17966,Anna,Mage,"offen\n17966,Bob,Rogue,"hi"\n17966,Cora,Rogue,',
                        'ItemId,Name,Class,Note\n17966,Anna,Mage,"offen\n17966,Bob,Rogue,"x" y\n17966,Cora,Rogue,\n' }) do
    local _, k, b = NS.ParseSoftRes(text)
    assert(k == 3 and #b == 0, "stray quote: " .. k .. " / " .. #b)
end
-- quotes after a space, a blank first line, item links under "Item"
byItem, n = NS.ParseSoftRes(' \nItemId, Name, Class\n17966, "Anna Stein" , "Mage"\n')
assert(n == 1 and byItem[17966][1] == "Anna Stein", "spaces around quotes")
byItem, n, bad = NS.ParseSoftRes("Name,Item\nAnna," .. pack .. "\nBob,18422\n")
assert(n == 2 and #bad == 0 and byItem[17966][1] == "Anna" and byItem[18422][1] == "Bob", "links under Item")
-- a realm behind a name, two spellings of one raider
local names, _, _, t2 = NS.ParseSoftRes("ItemId,Name\n17966,Anna-Nebelwald\n17966,Firez Jr\n17966,firez jr\n")
assert(#names[17966] == 2 and names[17966][1] == "Anna" and names[17966][2] == "Firez Jr" and t2[17966]["Firez Jr"] == 2)
-- a column unticked on the site is said, nothing is stored
NS.SetSoftRes("Anna 17966")
for _, text in ipairs({ "Item Name,Item ID,From\nX,17966,Onyxia\n", "Item Name,From,Raider Name\nX,Onyxia,Anna\n" }) do
    local c, _, err = NS.SetSoftRes(text)
    assert(c == 0 and has(err, "fehlt die Spalte"), tostring(err))
end
-- a text without any reservation leaves the loaded list alone
local c, badLines, err = NS.SetSoftRes("irgendein Text")
assert(c == 0 and #badLines == 1 and has(err, "Die geladene Liste bleibt"), tostring(err))
assert(AmisiaDB.softres.count == 1 and NS.ReservedBy(17966)[1] == "Anna", "the list stays")
-- crafted quotes stay linear
local t0 = os.clock()
NS.ParseSoftRes('ItemId,Name\n' .. ('"a,'):rep(20000)); NS.ParseSoftRes('ItemId,Name\n' .. ('"",'):rep(20000)); NS.ParseSoftRes('ItemId,Name\n' .. ('"'):rep(60000))
assert(os.clock() - t0 < 2, "linear")

---------------------------------------------------------------------------
-- the Gargul code of today: updated_at, hidden, a name that cannot be read
---------------------------------------------------------------------------
local CODE = fixture("softres_2026.txt")
local head = NS.SoftResPreviewText(CODE)
assert(has(head, "Gargul-Code erkannt: 4 Reservierungen") and has(head, "Name nicht lesbar: Bob2") and has(head, "auf softres.it verdeckt"), head)
local count, _, e2, ex = NS.SetSoftRes(CODE)
local sr = AmisiaDB.softres
assert(count == 4 and not e2 and ex.updated == 1797156766 and sr.updated == 1797156766 and sr.hidden == true)
assert(#sr.byItem[17966] == 1 and sr.times[17966]["Vulo Sturmwind"] == 2, "two spellings are one raider with two reserves")
assert(sr.notes["Vulo Sturmwind"] == "Tank" and sr.classes["Vulo Sturmwind"] == "druid")
NS.MigrateSoftRes(AmisiaDB)
assert(AmisiaDB.softres.hidden == true, "kept over a reload")

---------------------------------------------------------------------------
-- a drop: the own list by item, the twin head, the set token
---------------------------------------------------------------------------
assert(NS.ReservedBy(18423)[1] == "Vulo Sturmwind" and #sr.byItem[18422] == 1 and not sr.byItem[18423], "the other faction's head")
if NS.TierTokens then
    local piece = NS.TierTokens.Pieces(279031)[1].id
    NS.SetSoftRes("Bob " .. piece .. "\nBob 279031\nAnna 279031")
    local who, times = NS.ReservedBy(279031)
    assert(#who == 2 and who[1] == "Anna" and who[2] == "Bob" and times.Bob == 2, "who reserved the piece means the token")
    assert(#NS.ReservedBy(piece) == 1, "a piece is not the token")
end

NS.SetSoftRes("Firez Jr 17966\nVuloo 17966\nVuloo 17966\nChorf 17966\nFremder 17966")
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Firez Jr", class = "SHAMAN" }, { name = "Chorf Berg", class = "WARRIOR" } }
STUB.fire("GROUP_ROSTER_UPDATE")
local line = NS.ReserversLine(17966)
assert(line == "|cff4fbf7adu x2|r, |cffc79c6eChorf Berg|r, |cff0070deFirez Jr|r, |cff8f86a3Fremder|r", tostring(line))
assert(NS.ReserversLine(1) == nil)
-- the tooltip: the same colours, who is not in the group grey behind the others
local tipText = NS.SoftResTooltipText(17966)
assert(tipText == "Reserviert: |cffc79c6eChorf|r, |cff0070deFirez Jr|r, |cff4fbf7adu x2|r (+1 außerhalb: |cff8f86a3Fremder|r)", tostring(tipText))

-- the loot window: the names at the foot of the element, gone with the slot and the setting
STUB.loot = { { link = pack, name = "Onyxia Hide Backpack" }, { link = STUB.item(2, "Plain", 4), name = "Plain" }, { link = pack, name = "x" } }
local box = LootFrame.ScrollBox
local b1, b2 = box.frames[1], box.frames[2]
box:ShowFrom(1); STUB.fire("LOOT_OPENED"); STUB.tick(0)
assert(NS.SoftResNamesShown(b1) == line and NS.SoftResNamesShown(b2) == nil, tostring(NS.SoftResNamesShown(b1)))
box:ShowFrom(2)
assert(NS.SoftResNamesShown(b1) == nil and NS.SoftResNamesShown(b2) == line, "the names follow the scrolling")
assert(NS.Set("softres.lootMark", false))
assert(NS.SoftResNamesShown(b2) == line and not NS.SoftResMarkShown(b2), "names without the SR")
assert(NS.Set("softres.lootMark", true) and NS.Set("softres.lootNames", false))
assert(NS.SoftResNamesShown(b2) == nil and NS.SoftResMarkShown(b2), "the SR without names")
NS.Reset("softres.lootNames"); NS.Reset("softres.lootMark")
NS.MarkSoftResLoot()
NS.RenameReserve("Fremder", "Anna Stein")
assert(has(NS.SoftResNamesShown(b2), "Anna Stein"), "a fixed name shows at once")

-- the client's roll frame: the names under it
_G.GetLootRollItemLink = function(id) return id == 7 and pack or nil end
GroupLootFrame1.rollID = 7; GroupLootFrame1:Hide(); GroupLootFrame1:Show()
assert(has(NS.RollNamesText(GroupLootFrame1), "Reserviert: ") and has(NS.RollNamesText(GroupLootFrame1), "Firez Jr"), tostring(NS.RollNamesText(GroupLootFrame1)))
GroupLootFrame1.rollID = 8; GroupLootFrame1:Hide(); GroupLootFrame1:Show()
assert(NS.RollNamesText(GroupLootFrame1) == nil, "gone with the reused frame")

-- two raiders with the first name of a list entry: there, but nobody guesses who
NS.SetSoftRes("Chorf 17966")
STUB.roster[4] = { name = "Chorf Stein", class = "PRIEST" }
STUB.fire("GROUP_ROSTER_UPDATE")
assert(NS.ReserversLine(17966) == "Chorf", tostring(NS.ReserversLine(17966)))
-- a boss in the own list's hard reserves comes first
AmisiaDB.softres.hard = { [17966] = { to = "Gilde", note = "" } }
assert(has(NS.ReserversLine(17966), "HR: Gilde") and NS.ReserversLine(17966):find("HR", 1, true) < NS.ReserversLine(17966):find("Chorf", 1, true))

-- "Firez" and "Firez Jr" on the list are one raider in the group
NS.SetSoftRes("Firez 17966\nFirez Jr 17966")
assert(NS.ReserversLine(17966) == "|cff0070deFirez Jr x2|r", tostring(NS.ReserversLine(17966)))
-- "/amisia sr <code>" says what it could not take and that the list is hidden
STUB.messages = {}
NS.Dispatch("sr " .. CODE)
local all = table.concat(STUB.messages, "\n")
assert(has(all, "4 Reservierungen") and has(all, "Name nicht lesbar: Bob2") and has(all, "verdeckt"), all)
