-- The page Raids (F-122, group Welt right after Dungeons): every raid at any level as a card
-- (F-143) with size, fit (opening day, level), values and the own raid ID; a click opens the chosen
-- raid's detail: the image, bosses with their loot from the guild's records, the waypoint; the command; the page Dungeons without raids; a
-- click on a raid entrance opens it here; the layout at the main window's size.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- the hand facts of DungeonData.lua: Barrow Deeps (10), Hyjal Summit (20), Onyxia's Lair (40)
NS.BIS = nil
STUB.class, STUB.level, STUB.faction = "WARRIOR", 16, "Alliance"
STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }
NS.GEAR = { built = "test-raid-journal", Z = {}, I = {}, S = {} }
STUB.item(520, "Onyxias Zahn", 4)
local it = STUB.items[520]
it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_NECK", 4, 0, 60
it.stats = { ITEM_MOD_STRENGTH_SHORT = 30 }
NS.Gear._reset()
STUB.fire("PLAYER_EQUIPMENT_CHANGED")

-- the rows of the start view by key
local function rowsOf(P)
    local out = {}
    for _, c in ipairs(P.table:Rows()) do out[c.item.key] = c end
    return out
end
-- a raid chosen on the start view (from the detail view through its link back)
local function pick(P, key)
    if P.back:IsShown() then P.back:Click() end
    P.table:RowOf(key):Click()
end

---------------------------------------------------------------------------
-- below the level cap: every raid, out of reach
---------------------------------------------------------------------------
assert(NS.ShowPage("raidjournal") ~= false)
local P = NS.PageFrame("raidjournal")
assert(P and P:IsShown() and NS.CurrentPage() == "raidjournal", "the page Raids")
assert(P.table:IsShown() and not P.bossView:IsShown() and not P.art:IsShown() and not P.back:IsShown(), "the table first")
local rows = rowsOf(P)
assert(rows.barrow and rows.hyjal and rows.onyxia and #P.table.entries == 3, "three raids at level 16")
assert(plain(rows.onyxia.cells.size:GetText()) == "40" and plain(rows.barrow.cells.size:GetText()) == "10"
    and plain(rows.hyjal.cells.size:GetText()) == "20", plain(rows.onyxia.cells.size:GetText()))
assert(plain(rows.onyxia.cells.level:GetText()) == "60" and has(P.next:GetText(), "Raids öffnen ab")
    and not has(P.next:GetText(), ".."), P.next:GetText())
-- F-251: the sizes in their group's colour, the plaques behind the name, the access, the quests
assert(has(rows.barrow.cells.size:GetText(), "|cff1eff00") and has(rows.hyjal.cells.size:GetText(), "|cff3f99ff")
    and has(rows.onyxia.cells.size:GetText(), "|cffba66ff"), rows.hyjal.cells.size:GetText())
for _, it in ipairs(P.table.items) do
    if it.group == "S10" then assert(it.color == NS.Theme.DTABLE.SIZE[10], "the group of 10 green") end
end
local function badges(r)
    local out = {}
    for _, b in ipairs(r.badges) do if b:IsShown() then out[#out + 1] = plain(b.text:GetText()) end end
    return table.concat(out, ",")
end
assert(badges(rows.hyjal) == "NEU,ab 09.12." and badges(rows.barrow) == "NEU,ab 09.12." and badges(rows.onyxia) == "ab 09.12.",
    badges(rows.hyjal) .. " / " .. badges(rows.onyxia))
assert(rows.onyxia.cells.access.texture == NS.Theme.DTABLE.ACCESS_TEX.missing
    and rows.hyjal.cells.access.texture == NS.Theme.DTABLE.ACCESS_TEX.unknown, "Onyxia's amulet missing, Hyjal unknown")
assert(plain(rows.barrow.cells.quests:GetText()) == "-" and plain(rows.hyjal.cells.zone:GetText()) == "-", "no quests (Barrow), no entrance (Hyjal)")
-- no line under the name: the name in the middle with the plaques behind it, or, where both do not fit
-- side by side, the name on top and the plaques under it (the name keeps its room)
do
    local DT, r = NS.Theme.DTABLE, rows.barrow
    local nameY, b = select(5, r.name:GetPoint(1)), r.badges[1].points.LEFT
    assert(plain(r.sub:GetText()) == "" and ((nameY == 0 and b.y == 0 and b.x > DT.NAME_X)
        or (nameY == DT.NAME_Y and b.y == DT.SUB_Y and b.x == DT.NAME_X and r.name._w == r.nameW)),
        "the name and its plaques: " .. tostring(nameY) .. " " .. tostring(b.x) .. "," .. tostring(b.y))
end
assert(rows.onyxia.name.textColor[1] < 0.6 and rows.onyxia.art.desaturated == true, "out of reach: dim")
assert(rows.barrow.artFrame.edges[1].color[4] == 0.95 and not has(rows.barrow.sub:GetText(), "Empfohlen"), "the first raid chosen without a recommendation")
-- the raids by size, the smaller first, each a group row before its raids
local order = {}
for _, it in ipairs(P.table.items) do order[#order + 1] = it.group or it.key end
assert(table.concat(order, " ") == "S10 barrow S20 hyjal S40 onyxia", table.concat(order, " "))

---------------------------------------------------------------------------
-- at 60: a kill of Onyxia with its item, the boss list, the waypoint
---------------------------------------------------------------------------
STUB.level = 60
STUB.fire("PLAYER_LEVEL_UP")
NS.DropsLearnNames({ [10184] = "Onyxia" }, { [249] = { "raid", "Onyxias Hort" } })
assert(NS.DropsMerge({ h = "0e000001", npc = 10184, inst = 249, diff = 9, day = NS.DropsToday(), o = "aaaaaaaa", src = "G", it = { [520] = 1 } }) == "new")
NS.Refresh()
rows = rowsOf(P)
assert(NS.RaidNext() == nil and not has(rows.onyxia.sub:GetText(), "Empfohlen")
    and (rows.onyxia.name.textColor[1] < 0.6) == (rows.onyxia.item.fit ~= "fit"),
    "no recommendation while the raids open later; dim unless it fits now")
-- the values in the row's tooltip (F-251), the access and the plaque's day there too
assert(not has(rows.onyxia.sub:GetText(), "Upgrades"), rows.onyxia.sub:GetText())
do
    local lines, realAdd = {}, GameTooltip.AddLine
    GameTooltip.AddLine = function(_, text) lines[#lines + 1] = plain(text) end
    rows.onyxia:GetScript("OnEnter")(rows.onyxia)
    GameTooltip.AddLine = realAdd
    local all = table.concat(lines, "|")
    assert(all:find("%d+ Upgrades, je Lauf .-, Wert %d+") and has(all, "Zugang: es fehlt"), all)
end
pick(P, "onyxia")
assert(P.bossView:IsShown() and P.back:IsShown() and P.art:IsShown() and not P.table:IsShown() and not P.next:IsShown(), "the detail view")
assert(AmisiaDB.settings.bis.raid == "onyxia")
P.back:Click()
rows = rowsOf(P)
assert(rows.onyxia.artFrame.edges[1].color[4] == 0.95 and rows.barrow.artFrame.edges[1].color[4] < 0.9, "the chosen row")
pick(P, "onyxia")
assert(P.header.ButtonText:GetText() == "Bosse", P.header.ButtonText:GetText())
assert(P.art.title:GetText() == "Onyxia's Lair" and has(P.art.info:GetText(), "Raid 40"), P.art.info:GetText())
local names = {}
for _, h in ipairs(P.bossView.list.items) do
    names[#names + 1] = h.text
    for _, x in ipairs(h.items) do names[#names + 1] = tostring(x.id) end
end
assert(names[1] == "Onyxia" and names[2] == "520", table.concat(names, ","))
assert(not has(P.hint:GetText(), "noch keine Beute"), P.hint:GetText())
-- Zugang (F-266): the attunement every member needs, not attuned yet, the chain of the own faction with places
P.parts.access:Click()
local AV = P.accessView
assert(AV:IsShown() and AV.items[1].kind == "key" and AV.items[1].k.item == 16309, "the Drakefire Amulet")
assert(AV.rows[1].lines[3]:GetText() == "Jeder braucht sie selbst." and AV.rows[1].state.text:GetText() == "Nicht eingestimmt",
    tostring(AV.rows[1].state.text:GetText()))
assert(AV.items[2].kind == "head" and AV.items[2].total == 16 and AV.items[3].qid == 4182, "the Alliance's 16 steps")
assert(AV.rows[3].lines[2]:GetText():find("Helendis Riverhorn", 1, true), AV.rows[3].lines[2]:GetText())
P.parts.bosses:Click()
pick(P, "barrow")
-- its bosses from the client (F-249; DungeonEncounter since build 1.60.1.71427), without loot: the hint stays
assert(#P.bossView.list.items == 9 and P.bossView.list.items[1].text == "Chillhowl"
    and P.bossView.list.items[9].text == "Umbrinoth", tostring(#P.bossView.list.items))
for _, h in ipairs(P.bossView.list.items) do assert(#(h.items or {}) == 0, h.text) end
assert(has(P.hint:GetText(), "Für diesen Raid kennt Amisia noch keine Beute."), P.hint:GetText())
assert(not P.way:IsEnabled(), "no entrance known for the Barrow Deeps")

-- the page Dungeons holds no raid, even at 60
NS.ShowPage("dungeons")
for _, x in ipairs(NS.PageFrame("dungeons").table.entries) do assert(x.kind ~= "raid", "a raid on the page Dungeons: " .. x.key) end

---------------------------------------------------------------------------
-- the own raid ID
---------------------------------------------------------------------------
local me = NS.UnitFullName("player")
AmisiaDB.raidcheck.own[me] = { at = time(), ids = { { m = 249, d = 9, r = time() + 86400, k = 1, t = 1 } } }
NS.Fire("RAIDIDS")
NS.ShowPage("raidjournal")
P.back:Click()
rows = rowsOf(P)
assert(has(plain(rows.onyxia.sub:GetText()), "ID bis ") and not has(rows.barrow.sub:GetText(), "ID bis"), tostring(rows.onyxia.sub:GetText()))

---------------------------------------------------------------------------
-- the command, the search's and the map's way in
---------------------------------------------------------------------------
NS.ShowPage("dungeons")
NS.Dispatch("raids")
assert(NS.CurrentPage() == "raidjournal")
NS.ShowPage("dungeons")
assert(NS.ShowDungeon("hyjal") ~= nil and NS.CurrentPage() == "raidjournal" and AmisiaDB.settings.bis.raid == "hyjal")
assert(P.bossView:IsShown() and P.header.ButtonText:GetText() == "Bosse" and not P.table:IsShown(), "the map's way in opens the detail")
P.back:Click()
assert(rowsOf(P).hyjal.artFrame.edges[1].color[4] == 0.95, "the chosen row")

---------------------------------------------------------------------------
-- layout at the main window's size, officer and raider view
---------------------------------------------------------------------------
local Lay = dofile(ADDON_DIR .. "/../tests/layout.lua")(P, 602, 478)
for _, view in ipairs({ "officer", "raider" }) do
    NS.Set("ui.view", view)
    NS.ShowPage("raidjournal")
    -- the start: the column heads and the table in the list's width
    Lay.column(view .. " body", P.spec, P.next, P.why, P.table.head, P.table)
    for _, c in ipairs(P.table:Rows()) do
        local _, right = Lay.span(c.cells.act)
        assert(right <= 590, "the row ends in the list: " .. right)
    end
    assert(P.hint.isHelp)
    Lay.fits(P.next)
    -- the detail: the back link before the spec, the image, the header, the bosses
    pick(P, "onyxia")
    Lay.row(view .. " detail head row", P.back, P.spec)
    Lay.row(view .. " detail tabs", P.parts.bosses, P.parts.map, P.parts.wish, P.way)
    Lay.row(view .. " detail", P.bossView.list, P.bossView.loot)
    Lay.column(view .. " detail body", P.spec, P.art, P.header, P.bossView)
    P.back:Click()
end
NS.Reset("ui.view")
print("test_raid_journal ok")
