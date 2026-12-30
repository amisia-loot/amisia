-- The dungeons page (the gear page's view "Dungeons" until it got a page of its own): the next
-- dungeon with its reason on top, the cards with level range, fit, upgrades, gain per run and value
-- (F-143), a click opens the chosen dungeon's bosses with their upgrades (gain, rate with kills, owned, wished) and
-- its quests with the best reward, the waypoint to the entrance; the page, the command, the overview
-- card, no facts; the layout at the main window's size (602 x 478) for officers and raiders.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- the hand facts of DungeonData.lua (the build's ns.BIS.DG: test_bis_data.lua)
NS.BIS = nil
STUB.class, STUB.level, STUB.faction = "WARRIOR", 16, "Alliance"
STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }
STUB.questsDone[96397] = true
NS.GEAR = { built = "test-dungeons-page", Z = {}, I = {}, S = {
    { "D", "Hall of Thanes", "Faldrim Anvilmar", "20%" },                                  -- 1
    { "D", "Hall of Thanes", "Magmatus", nil },                                            -- 2
    { "Q", "An Ancient Grudge", 18, 15, "A", 1437, 96395, 0, "Hall of Thanes" },           -- 3
    { "Q", "Done Already", 18, 15, nil, 1437, 96397, 0, "Hall of Thanes" },                -- 4
    { "D", "Ruins of Lordaeron", "The Baron", nil },                                       -- 5
    { "D", "The Deadmines", "Cookie", nil },                                               -- 6
} }
local function gear(id, name, loc, strength, level, sources)
    STUB.item(id, name, 3)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_" .. loc, 4, 2, level
    it.stats = { ITEM_MOD_STRENGTH_SHORT = strength }
    if sources then
        local row = { loc, 4, 2, level, 3, 1, 20, 0, 0, 0 }
        for _, n in ipairs(sources) do row[#row + 1] = n end
        NS.GEAR.I[id] = row
    end
end
gear(501, "Ambosshelm", "HEAD", 20, 16, { 1 })
gear(502, "Magmabrust", "CHEST", 10, 17, { 2 })
gear(503, "Magmabeine", "LEGS", 8, 18, { 2 })
gear(505, "Grollhandschuhe", "HAND", 12, 15, { 3 })
gear(507, "Alter Gürtel", "WAIST", 9, 15, { 4 })
gear(509, "Baronsschultern", "SHOULDER", 10, 17, { 5 })
gear(511, "Kekshut", "HEAD", 25, 18, { 6 })
gear(510, "Alter Helm", "HEAD", 10, 10)
STUB.worn[1] = STUB.items[510].link
NS.Gear._reset()
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
assert(NS.WishAdd(503))

AmisiaDB.settings.bis = AmisiaDB.settings.bis or {}
AmisiaDB.settings.bis.dview = "table"   -- the table (F-265: the cards are the start)
NS.ShowGear("dungeons")
local D = NS.PageFrame("dungeons")
assert(NS.CurrentPage() == "dungeons" and D:IsShown(), "the dungeons page")
local nextE = NS.DungeonNext()
assert(nextE and nextE.key == "thanes")
assert(D.next:GetText() == "Nächster Dungeon: Hall of Thanes · Level 13-18", D.next:GetText())
assert(D.why:GetText() == nextE.why, D.why:GetText())

-- the start view (F-148): one row per dungeon, the recommended one chosen and tagged at first
assert(D.table:IsShown() and D.table.head:IsShown() and not D.art:IsShown() and not D.detail:IsShown() and not D.back:IsShown(), "the table first")
local function cardsOf()
    local out = {}
    for _, c in ipairs(D.table:Rows()) do out[c.item.key] = c end
    return out
end
local rows = cardsOf()
local r = rows.thanes
assert(r and plain(r.name:GetText()) == "Hall of Thanes" and plain(r.cells.level:GetText()) == "13-18", "the thanes row")
assert(r.cells.level:GetText():find("|cffffff00", 1, true), "fitting: yellow")
assert(r.artFrame.edges[1].color[4] == 0.95 and has(r.sub:GetText(), "Empfohlen") and r.name.textColor[1] > 0.6, "chosen and recommended")
local runText = ("%+d"):format(math.floor(nextE.perRun + 0.5))
-- the values in the row's tooltip (F-251), not in its line
assert(not has(plain(r.sub:GetText()), "Upgrades"), r.sub:GetText())
do
    local lines, realAdd = {}, GameTooltip.AddLine
    GameTooltip.AddLine = function(_, text) lines[#lines + 1] = plain(text) end
    r:GetScript("OnEnter")(r)
    GameTooltip.AddLine = realAdd
    local all = table.concat(lines, "|")
    assert(has(all, ("3 Upgrades, je Lauf %s, Quests"):format(runText)) and has(all, ("Wert %d"):format(math.floor(nextE.value + 0.5)))
        and has(all, "Zugang: unbekannt"), all)
end
-- F-251: Forever's own dungeon with "NEU", the quests done of all, the access
assert(r.badges[1]:IsShown() and plain(r.badges[1].text:GetText()) == "NEU" and not r.badges[2]:IsShown(), "thanes: NEU")
assert(plain(r.cells.quests:GetText()):match("^%d+ / %d+$"), r.cells.quests:GetText())
assert(r.cells.access.texture == NS.Theme.DTABLE.ACCESS_TEX.unknown, "Forever's own without known keys: unknown")
assert(not rows.deadmines.badges[1]:IsShown() and rows.deadmines.cells.access.texture == NS.Theme.DTABLE.ACCESS_TEX.ok, "the Deadmines: old, open")
assert(nextE.once > 0, "the quests count into the value")
r:GetScript("OnEnter")(r)
r:GetScript("OnLeave")(r)
assert(rows.deadmines and plain(rows.deadmines.cells.level:GetText()) == "~16-18" and rows.deadmines.artFrame.edges[1].color[4] < 0.9
    and not has(rows.deadmines.sub:GetText(), "Empfohlen"), "the client's level, the high end from the items")
-- a dungeon above the level (Blackfathom Deeps at the client's level 22, no items in this data set),
-- further down the table: scrolled to, dim, no values, red
local bfd = D.table:RowOf("bfd")
assert(bfd and plain(bfd.cells.level:GetText()) == "~22" and bfd.cells.level:GetText():find("|cffff2020", 1, true)
    and not has(bfd.sub:GetText(), "Upgrades") and bfd.art.desaturated == true and bfd.name.textColor[1] < 0.6, "not computed, dim")
-- the level ranges as group rows, foldable; the side bar lists them (D-74)
local groups = {}
for _, g in ipairs(D.table.groups) do groups[#groups + 1] = g.label .. "=" .. g.count end
assert(#groups >= 2 and groups[1]:match("^Stufe 10 %- 19="), table.concat(groups, ","))
local marks = {}
for _, e in ipairs(AmisiaFrame.nav.items) do if e.kind == "jump" then marks[#marks + 1] = e.label end end
assert(#marks == #groups and marks[1] == D.table.groups[1].label, "the side bar's marks: " .. table.concat(marks, ","))
D.table.offset = 0
D.table:Redraw()
local g1 = D.table.rows[1]
assert(g1.item.group and g1.groupName:IsShown() and not g1.name:IsShown() and g1.sign.texture == "Interface\\Buttons\\UI-MinusButton-Up", "a group row")
local before = #D.table.items
g1:Click()
assert(#D.table.items < before and D.table.rows[1].sign.texture == "Interface\\Buttons\\UI-PlusButton-Up", "folded")
D.table.rows[1]:Click()
assert(#D.table.items == before, "unfolded")
-- a mark of the side bar shows its range at the top
local last = D.table.groups[#D.table.groups].key
for _, e in ipairs(AmisiaFrame.navOrder) do
    if e.entry.kind == "jump" and e.entry.key == last then e.button:Click() end
end
assert(D.table.items[D.table.offset + 1].group == last or D.table.offset == #D.table.items - D.table.rowCount, "jumped")
-- a click on a column head sorts inside the ranges; again: the other way
D.table.heads.name:Click()
assert(AmisiaDB.settings.bis.dcol == "name" and not AmisiaDB.settings.bis.dcolDesc and D.table.heads.name.label:GetText():find("Arrow-Up", 1, true))
D.table.heads.name:Click()
assert(AmisiaDB.settings.bis.dcolDesc == true and D.table.heads.name.label:GetText():find("Arrow-Down", 1, true))
AmisiaDB.settings.bis.dcol, AmisiaDB.settings.bis.dcolDesc = nil, nil
D.table.offset = 0
NS.Refresh()
rows = cardsOf()
-- a click on a row opens its detail view
rows.thanes:Click()
assert(D.bossView:IsShown() and D.art:IsShown() and D.back:IsShown() and not D.table:IsShown() and not D.sorts.level:IsShown(), "the detail")

-- the chosen dungeon: header, bosses with their items, quests
assert(D.header.ButtonText:GetText() == "Bosse", D.header.ButtonText:GetText())
assert(D.parts.bosses.on and not D.parts.quests.on and D.sorts.level.on, "bosses, by level at first")
-- the bosses on the left (F-154), the chosen one's loot on the right
local V = D.bossView
local texts = {}
for _, lr in ipairs(V.loot.rows) do
    if lr.item then texts[#texts + 1] = plain(lr.name:GetText()) .. "|" .. plain(lr.sub:GetText()) .. "|" .. plain(lr.rate:GetText()) end
end
local all = {}
for _, h in ipairs(V.list.items) do
    all[#all + 1] = h.kind .. ":" .. h.text
    for _, e in ipairs(h.items) do all[#all + 1] = e.kind .. ":" .. e.id end
end
all = table.concat(all, ",")
assert(has(all, "boss:Faldrim Anvilmar") and has(all, "item:501") and has(all, "boss:Magmatus") and has(all, "item:503"), all)
assert(not has(all, "quest:"), "the quests have their own part: " .. all)
assert(V.list.items[1].text == "Faldrim Anvilmar" and V.list.items[1].on, "Faldrim chosen")
-- F-250: "Platz, Typ" under the name from the client's strings, the chance as "20 %" at the right (the rows by drop
-- chance, F-271: the helm need not be first)
assert(has(table.concat(texts, ","), "Ambosshelm|iLvl 20 · Kopf, Cloth|20 %"), table.concat(texts, ","))
-- the quests part: the item data's dungeon quests joined with the quest data's
D.parts.quests:Click()
assert(D.header.ButtonText:GetText() == "Quests" and D.parts.quests.on)
-- the part's own list (F-350): the groups, one row per quest, the done one folded under "Erledigt"
local qall = {}
for _, e in ipairs(D.qlist.items) do qall[#qall + 1] = e.kind .. ":" .. (e.kind == "group" and e.key or e.text or e.id or "") end
qall = table.concat(qall, ",")
assert(has(qall, "quest:An Ancient Grudge") and has(qall, "group:done") and not has(qall, "quest:Done Already"), qall)
-- one row per quest (F-135): the rewards show unfolded and in the tooltip
assert(not has(qall, "reward:") and not has(qall, "pre:"), qall)
local grudgeRow
for _, e in ipairs(D.qlist.items) do if e.text == "An Ancient Grudge" then grudgeRow = e end end
local hasHelm = false
for _, it in ipairs(grudgeRow.q.rewards) do if it.id == 505 then hasHelm = true end end
assert(hasHelm and grudgeRow.path, "the reward stays with the quest")
assert(not has(D.hint:GetText(), "fehlen"), "the quest data knows the thanes: " .. D.hint:GetText())
-- "Erledigte ausblenden" (F-134, quests.hideDone): off at first, the switch under the XP head (F-350)
assert(NS.Get("quests.hideDone") == false and D.hideDone:IsShown() and not D.hideDone.on and not D.doneEmpty:IsShown(), "off at first")
local function questTexts()
    local out = {}
    for _, e in ipairs(D.qlist.items) do out[#out + 1] = e.kind == "group" and ("[" .. e.key .. "]") or e.text end
    return table.concat(out, ",")
end
local allBefore, hintBefore = #(NS.DungeonQuests("thanes")), D.hint:GetText()
D.hideDone:Click()
assert(AmisiaDB.settings.quests.hideDone == true and D.hideDone.on, "the setting is saved")
assert(has(questTexts(), "An Ancient Grudge") and not has(questTexts(), "[done]"), questTexts())
-- the counts stay over all quests
assert(#(NS.DungeonQuests("thanes")) == allBefore and D.hint:GetText() == hintBefore, D.hint:GetText())
assert(not D.doneEmpty:IsShown(), "an open quest is left")
-- the chat list leaves it out too
STUB.messages = {}
NS.Dispatch("dungeon quests thanes")
local said = table.concat(STUB.messages, "\n")
assert(has(said, "An Ancient Grudge") and not has(said, "Done Already"), said)
-- every quest done: one line where the list was, no "no quests"
local doneNow = {}
for _, q in ipairs(NS.DungeonQuests("thanes")) do
    if q.qid and not STUB.questsDone[q.qid] then
        doneNow[#doneNow + 1] = q.qid
        STUB.questsDone[q.qid] = true
    end
end
STUB.fire("QUEST_TURNED_IN", 96395)
NS.Refresh()
assert(#D.qlist.items == 0 and D.doneEmpty:IsShown() and D.doneEmpty.title:GetText() == "Alle Quests erledigt (ausgeblendet).",
    tostring(D.doneEmpty.title:GetText()) .. "|" .. questTexts())
assert(not has(D.hint:GetText(), "keine Quests") and #(NS.DungeonQuests("thanes")) == allBefore, D.hint:GetText())
-- a quest that is no longer possible is not done: it stays
local goneQ = NS.DungeonQuests("thanes")[1]
goneQ.done, goneQ.gone = false, true
NS.Refresh()
-- (it waits under "Gesperrt", folded)
assert(questTexts() == "[locked]" and not D.doneEmpty:IsShown(), questTexts())
goneQ.done, goneQ.gone = true, nil
NS.Refresh()
assert(#D.qlist.items == 0 and D.doneEmpty:IsShown(), questTexts())
-- another part: chip and line go
D.parts.bosses:Click()
assert(not D.hideDone:IsShown() and not D.doneEmpty:IsShown(), "only in the quest part")
D.parts.quests:Click()
-- off again: the done ones show again, marked
D.hideDone:Click()
assert(AmisiaDB.settings.quests.hideDone == false and not D.hideDone.on and not D.doneEmpty:IsShown())
assert(questTexts() == "[done]", "the done ones under \"Erledigt\", folded: " .. questTexts())
for _, id in ipairs(doneNow) do STUB.questsDone[id] = nil end
STUB.fire("QUEST_REMOVED", 96395)
NS.Refresh()
D.parts.bosses:Click()
-- the wished legs carry the star
local legs
for _, h in ipairs(V.list.items) do
    for _, e in ipairs(h.items) do if e.id == 503 then legs = e end end
end
assert(legs and legs.wished, "the wish is marked")

-- the waypoint: none for the thanes, the entrance of the deadmines
assert(not D.way:IsEnabled(), "no entrance known")
STUB.maps[1436] = { name = "Westfall", mapType = 3 }
NS.Map._reset()
D.back:Click()
assert(D.table:IsShown() and not D.detail:IsShown(), "back to the table")
rows = cardsOf()
rows.deadmines:Click()
D.back:Click()   -- the rows are filled only while they show
rows = cardsOf()
assert(AmisiaDB.settings.bis.dungeon == "deadmines" and rows.deadmines.artFrame.edges[1].color[4] == 0.95
    and rows.thanes.artFrame.edges[1].color[4] < 0.9)
rows.deadmines:Click()
assert(D.header.ButtonText:GetText() == "Bosse" and D.way:IsEnabled())
D.way:Click()
assert(STUB.waypoint.point and STUB.waypoint.point.uiMapID == 1436, "the waypoint to the entrance")
NS.MapClearTarget()
D.back:Click()
rows.thanes:Click()

-- the overview card names the next dungeon
local card
for _, c in ipairs(NS.cards) do if c.key == "gear" then card = c end end
local c = NS.W.Card(UIParent, 296, 112)
card.fill(c)
assert(has(c.line2:GetText(), "Bestes: ") and has(c.line2:GetText(), "Nächster Dungeon: Hall of Thanes"), c.line2:GetText())

-- layout at the main window's size, officer and raider view
local Lay = dofile(ADDON_DIR .. "/../tests/layout.lua")(D, 602, 478)
for _, view in ipairs({ "officer", "raider" }) do
    NS.Set("ui.view", view)
    NS.ShowGear("dungeons")
    -- the detail view: the back link before the spec, the image, the header, the bosses
    local V = D.bossView
    assert(V:IsShown(), "the view stays")
    Lay.row(view .. " detail head row", D.back, D.spec)
    Lay.row(view .. " detail tabs", D.parts.bosses, D.parts.map, D.parts.quests, D.parts.wish, D.way)
    -- the bosses left (F-154): portrait and name; the chosen one's loot right: icon, name, rate, star
    local br = V.list.rows[1]
    assert(br.item.kind == "boss" and br.item.on and br.sel:IsShown(), "the thanes' first boss has an upgrade: chosen")
    Lay.row(view .. " boss row", br.port, br.name)
    -- its loot (under the line "Noch keine Fähigkeiten bekannt.", F-352)
    local lr
    for _, r in ipairs(V.loot.rows) do if not lr and r:IsShown() and r.item and r.item.kind == "item" then lr = r end end
    assert(lr, "its loot")
    Lay.row(view .. " loot row", lr.frame, lr.name, lr.rate, lr.star)
    Lay.row(view .. " boss view", V.list, V.loot)
    Lay.inside(view .. " boss bar", V.list.bar)
    Lay.inside(view .. " loot bar", V.loot.bar)
    Lay.column(view .. " detail body", D.spec, D.art, D.header, V)
    assert(D.hint.isHelp and not D.hint:IsShown(), "the hint is behind the window's ?")
    for _, row in ipairs(V.loot.rows) do
        if row:IsShown() then Lay.fits(row.rate) end
    end
    -- the start view: the order tabs, the recommendation, the column heads, the table
    D.back:Click()
    Lay.row(view .. " head", D.spec, D.sorts.level, D.sorts.value, D.sorts.chain)
    Lay.row(view .. " table", D.table, D.table.bar)
    Lay.inside(view .. " table bar", D.table.bar)
    Lay.column(view .. " body", D.spec, D.next, D.why, D.table.head, D.table)
    Lay.fits(D.next); Lay.fits(D.why)
    for _, c in ipairs(D.table:Rows()) do
        Lay.row(view .. " cells", c.art, c.cells.level, c.cells.zone, c.cells.access, c.cells.quests)
        local _, right = Lay.span(c.cells.act)
        assert(right <= 590, "the action in the list's width: " .. right)
    end
    rows = cardsOf()
    rows.thanes:Click()
end
NS.Reset("ui.view")
-- the gear page keeps its chips
NS.ShowGear("goals")
local f = NS.PageFrame("gear")
assert(f.src.Q:IsShown() and not D:IsShown() and f.goals:IsShown())

-- without facts the view says so
local facts = NS.DUNGEON_FACTS
NS.DUNGEON_FACTS = nil
NS.ShowGear("dungeons")
assert(D.next:GetText() == "Keine Dungeon-Daten." and #D.table.entries == 0 and #D.bossView.list.items == 0 and not D.way:IsEnabled())
assert(D.table:IsShown() and not D.bossView:IsShown(), "no dungeon: the (empty) start")
NS.DUNGEON_FACTS = facts
NS.ShowGear("goals")
