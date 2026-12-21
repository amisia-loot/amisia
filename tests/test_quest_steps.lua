-- The quest path (Gear/QuestSteps.lua, F-349, D-255): every quest stands once even when two pre-quests need
-- it, a group "one of" asks for one (the one in the log, else one open to take), a breadcrumb and what only
-- it needs are optional and get no number, the numbers never pass the total, a quest left out counts, a
-- quest whose data has no goals has no placeholder step, one in the log without objectives is done but the
-- hand-in, and "ready" comes from the quest log where the client has no C_QuestLog.IsComplete.
STUB.class, STUB.level, STUB.faction = "WARRIOR", 30, "Alliance"
NS.QUEST_DATA = { built = "test", source = "test", count = 9, Z = { [1429] = "Elwynn Forest" },
    N = { [197] = "Marshal McBride;1429:4810:4180" },
    Q = {
        [1] = "1429;Root;1;A;0;0;0;197;;O;;;;",
        [2] = "1429;Middle;1;A;0;0;0;197;;O;1;;;",
        [3] = "1429;Twin Need;1;A;0;0;0;197;;O;2,1;;;",
        [10] = "1429;Choice High;40;A;0;0;0;197;;O;;;;",
        [11] = "1429;Choice Open;1;A;0;0;0;197;;O;;;;",
        [12] = "1429;Choice Other;1;A;0;0;0;197;;O;;;;",
        [13] = "1429;One Of Three;1;A;0;0;0;197;;O;10,11,12;;;N1",
        [20] = "1429;Crumb;1;A;0;0;0;197;;O;;;;B",
        [21] = "1429;After Crumb;1;A;0;0;0;197;;O;20;;;",
    },
    S = { [2] = "n197;", [3] = "n197;" },
}
NS.Quests._reset()
local QS = NS.QuestSteps

local function ids(path)
    local out = {}
    for _, q in ipairs(path.quests) do out[#out + 1] = q.qid .. "#" .. tostring(q.no or "-") end
    return table.concat(out, " ")
end

-- 3 needs 2 and 1, 2 needs 1: 1 stands once
local p = assert(QS.Path(3))
assert(ids(p) == "1#1 2#2 3#3" and p.total == 3, ids(p) .. " / " .. p.total)
-- 2 and 3 have a row without goals: take it, hand it in; 1 has no row: the placeholder
local kinds = {}
for _, st in ipairs(p.quests[2].steps) do kinds[#kinds + 1] = st.kind end
assert(table.concat(kinds, ",") == "accept,turnin", table.concat(kinds, ","))
assert(p.quests[1].steps[2].kind == "goal" and p.quests[1].steps[2].plain, "no data: the placeholder")
-- the shared pre-quest done: folded once
STUB.questsDone[1] = true
NS.Quests._reset()
p = QS.Path(3)
assert(p.doneBefore == 1 and #p.doneList == 1 and ids(p) == "2#2 3#3" and p.total == 3 and p.done == 1, ids(p))
STUB.questsDone[1] = nil

-- one of three: the one open to take, not the one locked by level; the others not asked for
NS.Quests._reset()
p = QS.Path(13)
assert(ids(p) == "11#1 13#2" and p.total == 2 and p.quests[1].oneOf and #p.quests[1].oneOf.list == 3, ids(p))
-- the one in the log wins
STUB.questsActive[12] = true
NS.Quests._reset()
p = QS.Path(13)
assert(ids(p) == "12#1 13#2", ids(p))
STUB.questsActive[12] = nil
-- one of them done: none asked for
STUB.questsDone[10] = true
NS.Quests._reset()
p = QS.Path(13)
assert(ids(p) == "13#2" and p.doneBefore == 1, ids(p))
STUB.questsDone[10] = nil

-- a breadcrumb: optional, no number, not counted
NS.Quests._reset()
p = QS.Path(21)
assert(ids(p) == "20#- 21#1" and p.total == 1 and p.quests[1].optional, ids(p) .. " / " .. p.total)
assert(p.next and p.next.quest.qid == 21, "the next step is the quest's own, not the breadcrumb's")

-- in the log without objectives and no IsComplete: the log's "complete" decides
STUB.questsActive[2] = true
local keep = C_QuestLog.IsComplete
C_QuestLog.IsComplete = nil
_G.GetQuestLogIndexByID = function(q) return q == 2 and 4 or 0 end
_G.GetQuestLogTitle = function(i) if i == 4 then return "Middle", 1, nil, false, false, 1 end end
STUB.questsDone[1] = true
NS.Quests._reset()
p = QS.Path(3)
local q2 = p.quests[1]
assert(q2.qid == 2 and q2.ready and q2.steps[1].done and not q2.steps[2].done and q2.steps[2].now, "ready: the hand-in is next")
_G.GetQuestLogTitle = function(i) if i == 4 then return "Middle", 1, nil, false, false, nil end end
NS.Quests._reset()
p = QS.Path(3)
assert(not p.quests[1].ready and p.next.kind == "turnin", "nothing to do but hand it in")
C_QuestLog.IsComplete = keep
STUB.questsActive[2], STUB.questsDone[1] = nil, nil

-- the planner's click on a quest the list does not know: a reason, no silence
local said
local keepMsg = NS.msg
NS.msg = function(t) said = t end
local ok, why = NS.ShowQuest(999)
assert(not ok and why and why:find("kennt die Questliste", 1, true), tostring(why))
NS.msg = keepMsg
print("quest steps: shared pre-quests once, one of n, breadcrumbs, numbers, ready from the log")
