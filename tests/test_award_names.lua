-- The awards page (user, 2026-12-24, a picture with "Item 14867"): an item the client has not loaded yet shows the saved name, else the
-- scan's, and the page fills again once the client answers; bosses in the player's language; the list uses the whole height and gives
-- the edit panel its room.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
STUB.locale = "deDE"
STUB.scanNames = { L = { deDE = { Q = {}, N = { [250070] = "Alter Finsterlauerer" }, R = {} } } }
STUB.player = "Vuloo"
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.Set("ui.view", "officer")
local s = { id = "t1", zone = "Hyjalgipfel", instanceID = 2981, date = "2026-12-23", start = time() - 7200, members = { Vuloo = { class = "PRIEST" } },
    loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
for i = 1, 38 do
    s.awards[i] = { id = "a" .. i, name = "Vuloo", item = 700000 + i, kind = "MS", to = "player", src = "Old Gloomlurker", t = time() - 7000 + i }
end
AmisiaDB.sessions = { s }
AmisiaDB.itemNames[700001] = { n = "Unterarmschienen des Geists", q = 4 }
AmisiaDB.itemNames[700002] = { n = "Item 700002", q = 3 }

-- names: saved, an old "Item N" is none, the scan's once its data is there
assert(NS.ItemName(700001) == "Unterarmschienen des Geists", NS.ItemName(700001))
assert(NS.ItemName(700002) == "Item 700002")
local scan = NS.Gear.ScanName
NS.Data("GEAR")
NS.Gear.ScanName = function(id) return id == 700003 and "Kampfrauschrundschild" or nil end
assert(NS.ItemName(700003) == "Kampfrauschrundschild")
NS.Gear.ScanName = scan

NS.ShowPage("awards")
local O = NS.PageFrame("awards").officer
assert(O and O.list, "the officer's view")
local function textOf(id)
    for i, r in ipairs(O.list.rows) do if r:IsShown() and r.item and r.item.a.item == id then return r.itemText:GetText(), r end end
end
-- the page writes "Item N" first and fills itself once the client has the name
O.list.offset = 0
NS.Refresh()
local at = O.list.items[1].a.item
assert(NS.ItemNameMissed[at] ~= nil, "asked for")
STUB.item(at, "Kriegsanführer-Gamaschen", 2)
if at == 700001 then AmisiaDB.itemNames[at] = nil end
STUB.fire("GET_ITEM_INFO_RECEIVED", at, true); STUB.tick(1)
assert(has(textOf(at), "Kriegsanführer-Gamaschen"), tostring(textOf(at)))
-- an answer without a name asks nothing again
local miss = O.list.items[2].a.item
local n, refresh = 0, NS.RefreshSoon
NS.RefreshSoon = function() n = n + 1 end
STUB.fire("GET_ITEM_INFO_RECEIVED", miss, false); STUB.tick(1)
STUB.fire("GET_ITEM_INFO_RECEIVED", miss, true); STUB.tick(1)
STUB.fire("GET_ITEM_INFO_RECEIVED", 1, true); STUB.tick(1)
NS.RefreshSoon = refresh
assert(n == 0, "once per item, and only for items a page missed")

-- the boss in the player's language; the search finds both names, the record keeps the client's
local npc
for _, e in ipairs(NS.DUNGEON_FACTS.list) do for i, b in ipairs(e.order or {}) do if b == "Old Gloomlurker" then npc = e.npcs[i] end end end
local scanned = NS.ScannedNpcName(npc)
assert(npc and scanned and scanned ~= "Old Gloomlurker", "the scan knows the boss: " .. tostring(npc) .. " " .. tostring(scanned) .. " " .. tostring(GetLocale()))
assert(NS.BossShown("Old Gloomlurker", 2981) == scanned and NS.BossShown("Irgendwer") == "Irgendwer" and NS.BossShown("?") == "?")
assert(O.list.rows[1].src:GetText() == scanned, O.list.rows[1].src:GetText())
assert(s.awards[1].src == "Old Gloomlurker", "stored as it came")

-- the list down to the page's end; an open award takes its room and stays in sight
local full = O.list.rowCount
assert(full > 12, "more than the twelve rows of before: " .. full)
O.list.rows[full]:Click()
assert(O.edit:IsShown() and O.list.rowCount < full and O.list.rowCount >= 12, "room for the panel: " .. O.list.rowCount)
local sel
for i, r in ipairs(O.list.rows) do if r:IsShown() and r.sel:IsShown() then sel = i end end
assert(sel, "the chosen award is still in sight")
print("award names ok")
