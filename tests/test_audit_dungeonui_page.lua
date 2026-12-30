-- Page Dungeons (audit 2026-12-30): the hidden cards are not filled while a dungeon's detail shows, the way back fills them;
-- the table sorted by quests works each value out once.
STUB.class, STUB.level, STUB.faction = "WARRIOR", 60, "Alliance"
NS.ShowPage("dungeons"); STUB.tick(5)
local st = AmisiaDB.settings.bis
local states, coins = 0, 0
local state0, coins0 = NS.Dungeons.QuestState, NS.RunGains.Coins
NS.Dungeons.QuestState = function(...) states = states + 1 return state0(...) end
NS.RunGains.Coins = function(...) coins = coins + 1 return coins0(...) end
NS.Refresh()
local all = coins
assert(all > 20, "the start fills every card: " .. all)
NS.ShowDungeon("deadmines", "note"); STUB.tick(5)
coins = 0; NS.Refresh()
assert(coins == 0, "none in the detail: " .. coins)
local B = NS.PageFrame("dungeons")
B.back:Click()
assert(coins >= all and B.cards:IsShown(), "back at the start they are filled")
NS.ShowPage("overview"); st.dview = "table"
NS.ShowPage("raidjournal"); STUB.tick(5); st.rcol = "quests"; NS.Refresh()
-- the table by quests against the table by level
local function count(col) st.rcol = col; states = 0; NS.Refresh(); return states end
assert(count("quests") <= 2 * count("size") + 200, "each value once")
print("audit dungeonui page ok")
