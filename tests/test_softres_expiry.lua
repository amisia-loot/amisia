-- A fresh list for every raid (user 2026-12-16): a soft-reserve list counts 14 hours after its import or its round's
-- start; then it goes to the old raids (F-318), nothing reads it, the page says so and an officer loads it again.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
STUB.item(900001, "Kette des Frostes", 4)
local now = NS.ServerTime()
local function list(at)
    AmisiaDB.softres = { version = 3, date = "2026-12-15", byItem = { [900001] = { "Kim Eisherz" } }, times = {}, renamed = {},
        reminded = {}, raw = "", count = 1, src = "lines", notes = {}, classes = {}, plus = {}, hard = {}, at = at }
    NS.MigrateSoftRes(AmisiaDB)
end

-- 13 hours old: still the list
list(now - 13 * 3600)
assert(NS.SoftResExpireCheck() == false and AmisiaDB.softres ~= nil, "a raid over midnight keeps its list")
assert(NS.ReservedBy(900001)[1] == "Kim Eisherz")

-- 15 hours old: aside, nothing reads it
list(now - 15 * 3600)
assert(NS.SoftResExpireCheck() == true, "expired")
assert(AmisiaDB.softres == nil and NS.SoftResHistory()[1] and NS.SoftResHistory()[1].count == 1, "set aside")
assert(#NS.ReservedBy(900001) == 0, "no SR from an old list")

-- the page says it; "Alte Raids" shows it and loads it again on purpose; then it counts from now
NS.ShowPage("softres")
local f = NS.PageFrame("softres")
NS.Refresh()
assert(has(f.state:GetText(), "Alte Raids"), f.state:GetText())
NS.ShowSoftRes("old")
NS.Refresh()
local head = f.list.rows[1]
assert(head:IsShown() and head.item.kind == "oldhead" and head.load:IsShown(), "the old raid with its Laden")
-- the mouse over "Entfernen" (user 2026-12-20: "attempt to call a nil value" in UpdateChip, the link's text was the raid's name)
assert(type(head.drop.label) == "table" and head.drop.raidLabel ~= nil, "the link keeps its own text")
head.drop:GetScript("OnEnter")(head.drop)
head.drop:GetScript("OnLeave")(head.drop)
assert(f.list.rows[2].item.kind == "item" and has(f.list.rows[2].item.text, "Kim Eisherz"), "who reserved what")
-- a click shows the whole row in lines of four names, the "bekam" part in its own colour (user 2026-12-20)
do
    local lines, add = {}, GameTooltip.AddLine
    GameTooltip.AddLine = function(_, t) lines[#lines + 1] = t end
    local row = f.list.rows[2]
    row.item.text = "A1, A2, A3, A4, A5, A6" .. "|cff8f86a3 · |r" .. "|cff4fbf7abekam: B1, B2, B3, B4, B5|r"
    row:Click()
    GameTooltip.AddLine = add
    assert(#lines == 5, "title, two lines of names, two of bekam: " .. #lines)
    assert(lines[2] == "A1, A2, A3, A4," and lines[3] == "A5, A6", tostring(lines[2]) .. " / " .. tostring(lines[3]))
    assert(lines[4] == "|cff4fbf7abekam: B1, B2, B3, B4,|r" and lines[5] == "|cff4fbf7aB5|r", tostring(lines[4]) .. " / " .. tostring(lines[5]))
    assert(row.whole == true, "shown whole")
    row:Click()
    assert(not row.whole, "a second click: the usual tooltip")
    row:GetScript("OnLeave")(row)
end
head:Click()
NS.Refresh()
assert(not f.list.rows[2]:IsShown() or f.list.rows[2].item.kind ~= "item", "a click closes it")
head.load:Click()
assert(AmisiaDB.softres and #NS.SoftResHistory() == 0 and NS.ReservedBy(900001)[1] == "Kim Eisherz", "loaded again")
assert(NS.SoftResExpireCheck() == false, "it counts from now")
NS.ShowSoftRes("items")

-- a list without an import time: by its day
list(nil)
AmisiaDB.softres.at = nil
assert(NS.SoftResExpired(AmisiaDB.softres) == (date("%Y-%m-%d") ~= "2026-12-15"), "by the day")

-- an own running SR round is never set aside (it ends by itself after 12 h)
list(now - 20 * 3600)
AmisiaDB.softres.round = { id = now - 20 * 3600, key = "barrow", max = 2, open = true, none = {} }
assert(NS.SoftResExpired(AmisiaDB.softres) == false, "the own round stays")

-- the one place of before (softresOld) goes into the old raids at the next load
AmisiaDB.softres = nil
AmisiaDB.softresOld = { date = "2026-12-01", count = 1, list = { byItem = {}, at = now - 8 * 86400 } }
NS.MigrateSoftRes(AmisiaDB)
assert(AmisiaDB.softresOld == nil and NS.SoftResHistory()[1].date == "2026-12-01", "softresOld became an old raid")
