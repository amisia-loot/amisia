--[[locale enUS]]
-- The part Quests (F-350) and the quest path (F-135) on an English client: the head, the group, the row's marks,
-- the unfolded quest's labels, steps and marks, the step's tooltip, the command, all from Locales/enUS_*.lua.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local realQuests = NS.DUNGEON_QUESTS

STUB.class, STUB.level, STUB.faction = "WARRIOR", 16, "Alliance"
STUB.instance = { name = "Westfall", type = "none", id = 0 }
STUB.maps[1436] = { name = "Westfall", mapType = 3 }
NS.Map._reset()
NS.DUNGEON_QUESTS = {
    built = "test", source = "test",
    D = { deadmines = { 500 } },
    Q = {
        [500] = { "Final Quest", 14, 18, "A", 0, "O", "Gryan", "1436:5630:4760", { 501 }, { 502, 503 }, "deadmines", nil, nil,
                  nil, nil, nil, 0, 0, nil, nil, "Kill Van Cleef.", { { "Hinter dem Schiff", "Behind the ship" } } },
        [501] = { "Root", 10, 12, "A", 0, "O", "Root Giver", "1436:1000:1000", nil, nil, nil },
        [502] = { "Choice A", 12, 14, "A", 0, "O", "Choice Giver", "1436:2000:3000", nil, nil, nil },
        [503] = { "Choice B", 12, 14, "A", 0, "O", "Other Giver", nil, nil, nil, nil },
        [504] = { "A Hint", 10, 10, "", 0, "O", "Herald", "1436:6000:6000", nil, nil, nil, nil, { 500 }, true },
    },
}
NS.GEAR = { built = "test-path-en", Z = {}, I = {}, S = {} }
NS.Gear._reset()
STUB.questsDone[501] = true
NS.BisBump()
AmisiaDB.settings.bis = AmisiaDB.settings.bis or {}
AmisiaDB.settings.bis.dpart = "quests"
AmisiaDB.settings.bis = AmisiaDB.settings.bis or {}
AmisiaDB.settings.bis.dview = "table"   -- the table (F-265: the cards are the start)
NS.ShowDungeon("deadmines")
local B = NS.PageFrame("dungeons")
-- the part Quests (F-350) in English: the head, the group, the row's marks, the unfolded quest's labels and steps
assert(B.qhead.big:GetText() == "? XP", B.qhead.big:GetText())
assert(plain(B.qhead.count:GetText()) == "1 quest · 1 without an XP value", plain(B.qhead.count:GetText()))
assert(B.fetch:GetText() == "Fetch quests" and B.hideDone:GetText() ~= nil, B.fetch:GetText())
local row, head
for _, r in ipairs(B.qlist.rows) do
    if r:IsShown() and r.item and r.item.qid == 500 then row = r end
    if r:IsShown() and r.item and r.item.kind == "group" then head = r end
end
assert(plain(head.head:GetText()) == "Available  1", plain(head.head:GetText()))
assert(plain(row.sub:GetText()) == "Part 2 of 3 · Outside · Westfall · Choice Giver", plain(row.sub:GetText()))
row:Click()
B.qlist:Fit(20)
local labels, steps = {}, {}
local stepRows = {}
for _, r in ipairs(B.qlist.rows) do
    if r:IsShown() and r.item and r.item.kind ~= "quest" and r.item.kind ~= "group" and r.label:GetText() ~= "" then labels[#labels + 1] = plain(r.label:GetText()) end
    if r:IsShown() and r.item and r.item.kind == "step" then
        steps[#steps + 1] = plain(r.s1:GetText()) .. " / " .. plain(r.s2:GetText())
        stepRows[#stepRows + 1] = r
    end
end
assert(has(table.concat(labels, "|"), "Place:|What to do:|Steps:"), table.concat(labels, "|"))
assert(steps[1] == "1. Root  Done / " and steps[2] == "2. Choice A / at Choice Giver, Westfall 20, 30 · one of them is enough · also possible: Choice B",
    table.concat(steps, "\n"))
assert(has(steps[3], "(optional)") and has(steps[3], "optional: only leads to the next quest"), steps[3])
-- the spots (hand-kept hints, D-65) in English in the step's tooltip
local tipLines, addLine0, addDouble0 = {}, GameTooltip.AddLine, GameTooltip.AddDoubleLine
GameTooltip.AddLine = function(_, t) tipLines[#tipLines + 1] = t end
GameTooltip.AddDoubleLine = function(_, a, b) tipLines[#tipLines + 1] = tostring(a) .. " " .. tostring(b) end
stepRows[4].scripts.OnEnter(stepRows[4])
GameTooltip.AddLine, GameTooltip.AddDoubleLine = addLine0, addDouble0
local tip = table.concat(tipLines, "\n")
assert(has(tip, "Where to find: Behind the ship") and has(tip, "from player reports, not seen by Amisia itself"), tip)
assert(has(tip, "Hand in: not known yet") and has(tip, "Objective: Kill Van Cleef.") and has(tip, "Requires: "), tip)
row:Click()
-- the detail view's link back and the start view's cards in English (F-143)
assert(B.back:GetText() == "< All dungeons", B.back:GetText())
B.back:Click()
local card = B.table:RowOf("deadmines")
assert(B.table:IsShown() and card and has(card.name:GetText(), "Deadmines"), "the row")
assert(has(B.table.heads.level.label:GetText(), "Level") and has(B.table.heads.side.label:GetText(), "Territory"), "the heads in English")
assert(not has(card.sub:GetText(), "Upgrades") or has(card.sub:GetText(), " per run · value "), card.sub:GetText())
STUB.messages = {}
NS.Dispatch("dungeon quests deadmines")
local said = table.concat(STUB.messages, "\n")
assert(has(said, "  Next step: 2. Choice A at Choice Giver, Westfall 20, 30") and has(said, " · path 1/3"), said)

STUB.questsDone[501] = nil
NS.DUNGEON_QUESTS = realQuests
NS.BisBump()
