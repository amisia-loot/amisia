-- Dungeon quest marks (F-134): Dungeons.QuestState (done, gone, ready, active, locked by level or an open
-- pre-quest, open) and its marks in the client's quest icons; "complete" from C_QuestLog.IsComplete, else
-- the quest log's isComplete.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local Dn = NS.Dungeons

STUB.class, STUB.level, STUB.faction = "WARRIOR", 16, "Alliance"
STUB.instance = { name = "Westfall", type = "none", id = 0 }

---------------------------------------------------------------------------
-- the state
---------------------------------------------------------------------------
assert(Dn.QuestState({ qid = 1, done = true }) == "done")
assert(Dn.QuestState({ qid = 1, gone = true }) == "gone")
assert(Dn.QuestState({ qid = 1, minLevel = 20 }) == "locked", "the own level is too low")
assert(Dn.QuestState({ qid = 1, minLevel = 10, chain = { { done = true }, { done = false } } }) == "locked", "a pre-quest open")
assert(Dn.QuestState({ qid = 1, minLevel = 10, chain = { { done = true } } }) == "open")
assert(Dn.QuestState(nil) == "open")
STUB.questsActive[2] = true
assert(Dn.QuestState({ qid = 2, active = true }) == "active", "in the log, the client knows no IsComplete here")
STUB.questsReady = { [2] = true }
C_QuestLog.IsComplete = function(id) return STUB.questsReady[id] == true end
assert(Dn.QuestState({ qid = 2, active = true }) == "ready", "C_QuestLog.IsComplete")
-- without C_QuestLog.IsComplete: the quest log's isComplete (6th value)
C_QuestLog.IsComplete = nil
_G.GetQuestLogIndexByID = function(id) return id == 2 and 4 or 0 end
_G.GetQuestLogTitle = function(i) if i == 4 then return "T", 16, 0, false, false, 1, 0, 2 end end
assert(Dn.QuestState({ qid = 2, active = true }) == "ready", "the quest log's isComplete")
_G.GetQuestLogTitle = function(i) if i == 4 then return "T", 16, 0, false, false, nil, 0, 2 end end
assert(Dn.QuestState({ qid = 2, active = true }) == "active")
C_QuestLog.IsComplete = function(id) return STUB.questsReady[id] == true end

-- the marks: yellow "!" and "?", grey ones tinted, tick and cross
assert(has(Dn.QuestStateIcon("open"), "AvailableQuestIcon:14:14|t"))
assert(has(Dn.QuestStateIcon("locked"), "AvailableQuestIcon") and has(Dn.QuestStateIcon("locked"), ":110:110:110|t"))
assert(has(Dn.QuestStateIcon("ready"), "ActiveQuestIcon:14:14|t"))
assert(has(Dn.QuestStateIcon("active"), "ActiveQuestIcon") and has(Dn.QuestStateIcon("active"), ":110:110:110|t"))
assert(has(Dn.QuestStateIcon("done"), "ReadyCheck-Ready") and has(Dn.QuestStateIcon("gone"), "ReadyCheck-NotReady"))
assert(Dn.QuestStateIcon("nonsense") == "")

print("dungeon quest state ok")
