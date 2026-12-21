-- The part Quests of the page Dungeons (F-350, UI/Pages/Dungeons.lua): over the whole width the XP head (the open
-- quests' XP, "Nach diesen Quests: Stufe X > Stufe Y", the share and the bar, "~" for an estimate, "Höchststufe" at
-- the cap), "Erledigte ausblenden" and "Quests abholen" (the givers of the quests not taken yet, the nearest first,
-- one per click, round again), the groups "Im Log", "Verfügbar", "Gesperrt" (with the reason) and "Erledigt" with
-- their counts ("Gesperrt" and "Erledigt" folded); a quest's row (mark on its disc, the stripe in the log, level and
-- title, "Teil 2 von 3", where its next step is, "Beute: <Item> (<Gegner>)", reward icons, the XP, arrow and diamond);
-- a click unfolds it under its row (Ort, Was zu tun ist, Schritte with done and optional steps and their arrows,
-- Sammeln, Belohnung as tiles), a second click folds it; ns.ShowDungeonQuest opens a quest unfolded and in view
-- (nothing saved); the command names each quest's next step.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local realQuests = NS.DUNGEON_QUESTS

STUB.class, STUB.level, STUB.faction = "WARRIOR", 16, "Alliance"
STUB.xp = { 1000, 16000 }
STUB.instance = { name = "Westfall", type = "none", id = 0 }
STUB.maps[1436] = { name = "Westfall", mapType = 3 }
NS.Map._reset()
NS.DUNGEON_QUESTS = {
    built = "test", source = "test",
    D = { deadmines = { 500, 530, 540, 550, 560, 570 } },
    Q = {
        [500] = { "Final Quest", 14, 18, "A", 0, "O", "Gryan", "1436:5630:4760", { 501 }, { 502, 503 }, "deadmines", { 9910 }, nil,
                  nil, nil, nil, 0, 0, "Gryan", "1436:5630:4760", "Kill Van Cleef." },
        [501] = { "Root", 10, 12, "A", 0, "O", "Root Giver", "1436:1000:1000", nil, nil, nil },
        [502] = { "Choice A", 12, 14, "A", 0, "O", "Choice Giver", "1436:2000:3000", nil, nil, nil },
        [503] = { "Choice B", 12, 14, "A", 0, "O", "Other Giver", nil, nil, nil, nil },
        [504] = { "A Hint", 10, 10, "", 0, "O", "Herald", "1436:6000:6000", nil, nil, nil, nil, { 500 }, true },
        -- XP only from the quest scan: an estimate
        [530] = { "Inside Job", 15, 18, "", 0, "I", "Inside Giver", nil, nil, nil, "deadmines", nil, nil, nil, nil, nil, 0, 0,
                  nil, nil, nil, nil, 900 },
        [540] = { "Too High", 20, 22, "", 0, "O", "High Giver", "1436:4000:4000", nil, nil, "deadmines" },
        [550] = { "Done Already", 10, 15, "", 0, "O", "Old Giver", "1436:4500:4500", nil, nil, "deadmines" },
        -- started by an item that drops in the dungeon
        [560] = { "Damp Note", 14, 18, "", 0, "X", nil, nil, nil, nil, "deadmines", nil, nil, nil, { { 9930, "Tide Priestess", nil, "deadmines" } } },
        [570] = { "Second Errand", 12, 17, "", 0, "O", "Errand Giver", "1436:3000:3000", nil, nil, "deadmines" },
    },
}
STUB.item(9910, "Defiashelm", 3)
local it = STUB.items[9910]
it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_HEAD", 4, 2, 15
it.stats = { ITEM_MOD_STRENGTH_SHORT = 20 }
STUB.item(9930, "Damp Note", 1)
STUB.item(9931, "Sapphire", 2)
NS.GEAR = { built = "test-path-page", Z = {}, I = {}, S = {} }
NS.Gear._reset()
STUB.questsDone[501], STUB.questsDone[550] = true, true
AmisiaDB.questxp = { [500] = { 1150, 16 } }
NS.BisBump()

AmisiaDB.settings.bis = AmisiaDB.settings.bis or {}
AmisiaDB.settings.bis.dpart = "quests"
NS.ShowDungeon("deadmines")
local B = NS.PageFrame("dungeons")
assert(B.parts.quests.on and B.header.ButtonText:GetText() == "Quests", B.header.ButtonText:GetText())
assert(B.qhead:IsShown() and B.qlist:IsShown() and B.hideDone:IsShown() and B.fetch:IsShown() and not B.detail:IsShown(),
    "the part: the head, the switch, the button, the list")
assert(B.fetch:GetText() == "Quests abholen")

---------------------------------------------------------------------------
-- the XP head
---------------------------------------------------------------------------
local H = B.qhead
-- 1150 + ~900 of the open quests that have a value (the scan's 900 is an estimate)
assert(H.big:GetText() == "~+2050 EP", H.big:GetText())
assert(has(plain(H.count:GetText()), "5 Quests") and has(plain(H.count:GetText()), "3 ohne EP-Wert"), plain(H.count:GetText()))
assert(H.after:GetText() == "Nach diesen Quests: Stufe 16 > Stufe 16", H.after:GetText())
assert(H.pct:GetText() == "19 % in Stufe 16" and H.bar:IsShown() and H.bar.text:GetText() == "3050 / 16000", H.bar.text:GetText())
local barW = NS.Theme.DQUESTS.BAR_W - NS.Theme.DQUESTS.PCT_W
assert(math.abs(H.bar.cur:GetWidth() - barW * 1000 / 16000) < 0.5 and math.abs(H.bar.gain:GetWidth() - barW * 2050 / 16000) < 0.5,
    H.bar.cur:GetWidth() .. " " .. H.bar.gain:GetWidth())
-- its tooltip: the split, the level now, what does not count
local tipLines, addLine0 = {}, GameTooltip.AddLine
GameTooltip.AddLine = function(_, t) tipLines[#tipLines + 1] = t end
H.scripts.OnEnter(H)
GameTooltip.AddLine = addLine0
local tip = table.concat(tipLines, "\n")
assert(has(tip, "Jetzt: Stufe 16, 6 %") and has(tip, "zählen nicht: 3") and has(tip, "geschätzt"), tip)
-- across a level: the next level's need from the classic table, the client's grouping of big numbers
_G.BreakUpLargeNumbers = function(v)
    local s = tostring(v)
    while true do
        local n
        s, n = s:gsub("^(%d+)(%d%d%d)", "%1.%2")
        if n == 0 then return s end
    end
end
STUB.xp = { 15000, 16000 }
NS.Refresh()
assert(H.big:GetText() == "~+2.050 EP", H.big:GetText())
assert(H.after:GetText() == "Nach diesen Quests: Stufe 16 > Stufe 17" and H.pct:GetText() == "5 % in Stufe 17", H.pct:GetText())
assert(H.bar.text:GetText() == "1.050 / 17.700" and H.bar.cur:GetWidth() < 1, H.bar.text:GetText())
_G.BreakUpLargeNumbers = nil
-- at the cap: "Höchststufe", only the XP
STUB.level, STUB.xp = 60, { 0, 0 }
NS.Refresh()
assert(H.after:GetText() == "Höchststufe" and not H.bar:IsShown() and has(H.big:GetText(), "EP"), H.after:GetText())
STUB.level, STUB.xp = 16, { 1000, 16000 }
NS.Refresh()

---------------------------------------------------------------------------
-- the groups and the rows
---------------------------------------------------------------------------
local function shown()
    local out = {}
    for _, e in ipairs(B.qlist.items) do
        out[#out + 1] = e.kind == "group" and ("[" .. e.key .. " " .. e.n .. "]") or e.kind == "quest" and tostring(e.qid) or e.kind
    end
    return table.concat(out, ",")
end
local function rowOf(qid)
    for _, r in ipairs(B.qlist.rows) do if r:IsShown() and r.item and r.item.kind == "quest" and r.item.qid == qid then return r end end
end
-- open by level; Gesperrt (the level) and Erledigt folded
assert(shown() == "[open 4],500,560,530,570,[locked 1],[done 1]" or shown() == "[open 4],570,500,560,530,[locked 1],[done 1]"
    or has(shown(), "[open 4]") and has(shown(), "[locked 1],[done 1]"), shown())
local function groupRow(key)
    for _, r in ipairs(B.qlist.rows) do if r:IsShown() and r.item and r.item.kind == "group" and r.item.key == key then return r end end
end
assert(plain(groupRow("open").head:GetText()) == "Verfügbar  4" and groupRow("open").fold.texture:find("Minus"), plain(groupRow("open").head:GetText()))
assert(plain(groupRow("locked").head:GetText()) == "Gesperrt  1" and groupRow("locked").fold.texture:find("Plus"))
-- a click on a group's head unfolds it: the reason in the row
groupRow("locked"):Click()
assert(has(shown(), "[locked 1],540,[done 1]"), shown())
assert(has(plain(rowOf(540).sub:GetText()), "ab Stufe 20"), plain(rowOf(540).sub:GetText()))
groupRow("locked"):Click()
assert(has(shown(), "[locked 1],[done 1]"), shown())
groupRow("done"):Click()
assert(has(shown(), "[done 1],550"), shown())
assert(has(plain(rowOf(550).sub:GetText()), "erledigt"), plain(rowOf(550).sub:GetText()))
groupRow("done"):Click()
-- a quest's row: the mark on its disc, level and title, "Teil 2 von 3" and where the next step is, the reward, the XP
local r500 = rowOf(500)
assert(r500.disc:IsShown() and has(r500.mark.texture, "AvailableQuestIcon") and not r500.stripe:IsShown(), tostring(r500.mark.texture))
assert(plain(r500.title:GetText()) == "18  Final Quest", plain(r500.title:GetText()))
assert(plain(r500.sub:GetText()) == "Teil 2 von 3 · Draußen · Westfall · Choice Giver", plain(r500.sub:GetText()))
assert(r500.rewards[1]:IsShown() and r500.rewards[1].id == 9910 and not r500.rewards[2]:IsShown(), "one reward icon")
assert(plain(r500.xp:GetText()) == "1150" and has(r500.xp:GetText(), NS.Theme.DQUESTS.XP), r500.xp:GetText())
assert(r500.way:IsShown() and r500.map:IsShown() and r500.way:GetAlpha() == 1 and not r500.grp:IsShown(), "arrow and diamond; no group")
assert(plain(rowOf(560).sub:GetText()) == "Beute: Damp Note (Tide Priestess)", plain(rowOf(560).sub:GetText()))
assert(plain(rowOf(530).sub:GetText()) == "Im Dungeon · Inside Giver" and plain(rowOf(530).xp:GetText()) == "~900", plain(rowOf(530).sub:GetText()))
-- the row's tooltip: the progress, the next step, the rewards, the click
tipLines = {}
GameTooltip.AddLine = function(_, t) tipLines[#tipLines + 1] = t end
r500.scripts.OnEnter(r500)
GameTooltip.AddLine = addLine0
tip = table.concat(tipLines, "\n")
assert(has(tip, "Weg: 1 von 3 Schritten erledigt") and has(tip, "Nächster Schritt: 2. Choice A bei Choice Giver, Westfall 20, 30"), tip)
assert(has(tip, "Defiashelm") and has(tip, "Klick: aufklappen"), tip)
r500.scripts.OnLeave(r500)
-- arrow: the next step's giver; diamond: the world map too
WorldMapFrame:Hide()
NS.MapClearTarget()
r500.way:Click()
assert(NS.MapTarget().label == "Questgeber Choice Giver" and not WorldMapFrame:IsShown(), NS.MapTarget().label)
r500.map:Click()
assert(WorldMapFrame:IsShown(), "the diamond opens the world map")
WorldMapFrame:Hide()
NS.MapClearTarget()
-- a quest in the log: its own group, the stripe, the "?"
STUB.questsActive[530] = true
STUB.fire("QUEST_ACCEPTED", 530)
NS.BisBump()
NS.Refresh()
assert(has(shown(), "[log 1],530,[open 3]"), shown())
assert(rowOf(530).stripe:IsShown() and has(rowOf(530).mark.texture, "ActiveQuestIcon"), "in the log")
assert(plain(groupRow("log").head:GetText()) == "Im Log  1")
STUB.questsActive[530] = nil
STUB.fire("QUEST_REMOVED", 530)
NS.BisBump()
NS.Refresh()

---------------------------------------------------------------------------
-- unfolding a quest
---------------------------------------------------------------------------
local goals0 = NS.QuestSteps and NS.QuestSteps.Goals
local lines0 = NS.QuestSteps and NS.QuestSteps.GoalLines
if NS.QuestSteps then
    NS.QuestSteps.Goals = function(qid) if qid == 500 then return { list = { { kind = "item", id = 9931 } } } end return goals0(qid) end
    NS.QuestSteps.GoalLines = function(qid) if qid == 500 then return { "Sapphire · Westfall 40, 40" } end return lines0(qid) end
end
rowOf(500):Click()
local after = {}
local seen = false
for _, e in ipairs(B.qlist.items) do
    if e.kind == "quest" then seen = e.qid == 500 elseif seen and e.kind ~= "group" then after[#after + 1] = e end
end
local kinds = {}
for _, e in ipairs(after) do kinds[#kinds + 1] = e.kind end
local expect = NS.QuestSteps and "info,info,info,step,step,step,step,collect,tiles" or "info,info,step,step,step,step,tiles"
assert(table.concat(kinds, ",") == expect, table.concat(kinds, ","))
assert(rowOf(500).sel:IsShown(), "the unfolded quest is marked")
B.qlist.offset = 0
B.qlist:Fit(20)
local function rowFor(e)
    for _, r in ipairs(B.qlist.rows) do if r:IsShown() and r.item == e then return r end end
end
local place = rowFor(after[1])
assert(plain(place.label:GetText()) == "Ort:" and plain(place.text:GetText()) == "Westfall 56, 48 · Gryan", plain(place.text:GetText()))
assert(place.way:IsShown() and place.map:IsShown(), "the place's arrow")
local todo = rowFor(after[2])
assert(plain(todo.label:GetText()) == "Was zu tun ist:" and todo.text:GetText() == "Kill Van Cleef.", todo.text:GetText())
if NS.QuestSteps then assert(rowFor(after[3]).text:GetText() == "· Sapphire · Westfall 40, 40" and rowFor(after[3]).label:GetText() == "") end
local s1 = NS.QuestSteps and 4 or 3
local st1, st2, st3, st4 = rowFor(after[s1]), rowFor(after[s1 + 1]), rowFor(after[s1 + 2]), rowFor(after[s1 + 3])
assert(plain(st1.label:GetText()) == "Schritte:" and plain(st1.s1:GetText()) == "1. Root  Erledigt" and not st1.way:IsShown(), plain(st1.s1:GetText()))
assert(plain(st2.s1:GetText()) == "2. Choice A" and plain(st2.s2:GetText()) == "bei Choice Giver, Westfall 20, 30 · eine davon reicht · auch möglich: Choice B",
    plain(st2.s2:GetText()))
assert(plain(st3.s1:GetText()) == "3. A Hint (optional)" and has(plain(st3.s2:GetText()), "optional: nur Hinweis auf die nächste Quest"), plain(st3.s2:GetText()))
assert(plain(st4.s1:GetText()) == "4. Final Quest", plain(st4.s1:GetText()))
-- a step's tooltip: its fields
tipLines = {}
local addDouble0 = GameTooltip.AddDoubleLine
GameTooltip.AddLine = function(_, t) tipLines[#tipLines + 1] = t end
GameTooltip.AddDoubleLine = function(_, a, b) tipLines[#tipLines + 1] = tostring(a) .. " " .. tostring(b) end
st4.scripts.OnEnter(st4)
GameTooltip.AddLine, GameTooltip.AddDoubleLine = addLine0, addDouble0
tip = table.concat(tipLines, "\n")
assert(has(tip, "Abgeben: bei Gryan, Westfall 56, 48") and has(tip, "Ziel: Kill Van Cleef.") and has(tip, "Voraussetzung: ab Stufe 14"), tip)
-- the step's arrow and a click on the step's row set the waypoint
st2.way:Click()
assert(NS.MapTarget().label == "Questgeber Choice Giver", NS.MapTarget().label)
NS.MapClearTarget()
st4:Click()
assert(NS.MapTarget() and NS.MapTarget().label == "Questgeber Gryan", NS.MapTarget() and NS.MapTarget().label)
NS.MapClearTarget()
if NS.QuestSteps then
    local col = rowFor(after[s1 + 4])
    assert(plain(col.label:GetText()) == "Sammeln:" and col.collect[1]:IsShown() and col.collect[1].id == 9931 and not col.collect[2]:IsShown())
end
local tiles = rowFor(after[#after])
assert(plain(tiles.label:GetText()) == "Belohnung:" and tiles.tiles[1]:IsShown() and not tiles.tiles[2]:IsShown(), "one reward tile")
assert(has(tiles.tiles[1].text:GetText(), "Defiashelm") and tiles.tiles[1].icon.texture ~= nil, "the reward tile")
-- a second click folds it; the unfolded quest is not saved
rowOf(500):Click()
assert(not has(shown(), "info") and not has(shown(), "step"), shown())
for k, v in pairs(AmisiaDB.settings.bis) do assert(not has(tostring(k), "open") and v ~= 500, "saved: " .. tostring(k)) end
if NS.QuestSteps then NS.QuestSteps.Goals, NS.QuestSteps.GoalLines = goals0, lines0 end

---------------------------------------------------------------------------
-- "Quests abholen": the givers of the quests not taken yet, the nearest first, round again
---------------------------------------------------------------------------
STUB.maps[1436].world = { 0, 0, 0, 1000, 1000 }
STUB.place.map = 1436
STUB.map.pos = { 0.31, 0.31 }
NS.Map._reset()
STUB.messages = {}
B.fetch:Click()
assert(NS.MapTarget().label == "Questgeber Errand Giver", NS.MapTarget().label)
assert(has(STUB.messages[#STUB.messages], "Wegpunkt: Questgeber Errand Giver für \"Second Errand\" (1 von 2)"), STUB.messages[#STUB.messages])
B.fetch:Click()
assert(NS.MapTarget().label == "Questgeber Choice Giver" and has(STUB.messages[#STUB.messages], "(2 von 2)"), STUB.messages[#STUB.messages])
B.fetch:Click()
assert(NS.MapTarget().label == "Questgeber Errand Giver" and has(STUB.messages[#STUB.messages], "(1 von 2)"), "round again")
NS.MapClearTarget()
STUB.map.pos = nil
NS.Map._reset()

---------------------------------------------------------------------------
-- ns.ShowDungeonQuest: the quest unfolded and in view, a folded group opened; the run planner
---------------------------------------------------------------------------
AmisiaDB.settings.bis.dungeon = "thanes"
B.qlist:Fit(4)
NS.Refresh()
assert(NS.ShowDungeonQuest("deadmines", 550) ~= nil)
assert(B.qlist:IsShown() and has(shown(), "[done 1],550,info"), shown())
assert(rowOf(550) and B.qlist.offset == 6, "the quest in view (the list as far down as it goes): " .. B.qlist.offset)
NS.ShowDungeonQuest("deadmines", 500)
assert(has(shown(), "500,info") and not has(shown(), "550,info"), shown())
NS.ShowDungeonQuest("deadmines", "run")
assert(B.pathView:IsShown() and not B.qlist:IsShown() and B.pathView.title:GetText() == "Dein Lauf", "the run planner")
B.pathView.back:Click()
assert(not B.pathView:IsShown() and B.qlist:IsShown(), "back to the quests")
-- the layout of the controls
local Lay = dofile(ADDON_DIR .. "/../tests/layout.lua")(B, 602, 478)
Lay.row("quests controls", B.hideDone, B.fetch)
B.parts.bosses:Click()
assert(not B.qlist:IsShown() and not B.qhead:IsShown() and not B.fetch:IsShown(), "only in the part Quests")

-- the command names each quest's next step
STUB.messages = {}
NS.Dispatch("dungeon quests deadmines")
local said = table.concat(STUB.messages, "\n")
assert(has(said, "Final Quest · Level 18 (ab 14) · Weg 1/3") and has(said, "  Nächster Schritt: 2. Choice A bei Choice Giver, Westfall 20, 30"), said)

STUB.questsDone[501], STUB.questsDone[550] = nil, nil
STUB.xp = nil
AmisiaDB.questxp = {}
NS.DUNGEON_QUESTS = realQuests
NS.BisBump()
AmisiaDB.settings.bis.dpart = "bosses"
print("quest part: XP head, groups, rows, unfolding, Quests abholen, ShowDungeonQuest")
