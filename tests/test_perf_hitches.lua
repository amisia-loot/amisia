-- The hitches found on 2026-12-20 stay away (F-184, D-246): the profession reagents are counted a few per frame
-- after a change of the bags and once per visit of the bank, at its closing only after a change; a wave of roster
-- changes asks for the leader once; the results thrown away while items load at most once a second; a quest record
-- is read without checking all of it again; the client's bank count asked once per item until the bags change.
STUB.class, STUB.level, STUB.faction = "WARRIOR", 60, "Alliance"
GetRealmName = function() return "Forever" end
local me = NS.UnitFullName("player")

-- what C_Timer.After(0) hands on, run one frame at a time
local calls, real = 0, C_Item.GetItemCount
C_Item.GetItemCount = function(...) calls = calls + 1 return real(...) end
local frames = {}
local after = C_Timer.After
C_Timer.After = function(s, fn) if s == 0 then frames[#frames + 1] = fn else after(s, fn) end end
local function frame()
    local list = frames
    frames, calls = {}, 0
    for _, fn in ipairs(list) do fn() end
    return calls
end
local function settle() while #frames > 0 do frame() end end

---------------------------------------------------------------------------
-- The reagents
---------------------------------------------------------------------------
local track = {}
for i = 1, 300 do track[i] = 2000 + i end
AmisiaDB.prof = { chars = {}, bags = { [me] = { day = 1, items = {}, track = track } } }
NS.ProfBagsLoaded(AmisiaDB)
STUB.bags[0] = { 2001, 2300, 2300 }
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(20)
settle()
local function items() return AmisiaDB.prof.bags[me].items end
STUB.bags[0] = { 2001, 2300, 2300, 2300 }
STUB.fire("BAG_UPDATE_DELAYED")
STUB.tick(4); settle()
calls = 0
STUB.tick(2)
assert(calls > 0 and calls <= 100, "the first few at once: " .. calls)
assert(items()[2300] ~= 3, "not saved before all are counted")
local most, n = 0, 0
while #frames > 0 do most, n = math.max(most, frame()), n + 1 end
assert(most <= 100 and n >= 5, "a few per frame: " .. most .. " in " .. n)
assert(items()[2300] == 3 and items()[2001] == 1, "the count is complete")

-- the bank: both of the client's events, one count; closing without a change counts nothing
STUB.bank = { [2100] = 7 }
calls = 0
STUB.fire("BANKFRAME_OPENED")
local once = calls
if Enum.PlayerInteractionType and Enum.PlayerInteractionType.Banker then
    STUB.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.Banker)
    assert(calls == once, "the second event counts nothing more")
end
settle()
assert(AmisiaDB.prof.bags[me].bank[2100] == 7 and items()[2100] == 7, "the bank's part")
local before = AmisiaDB.prof.bags[me]
STUB.fire("BANKFRAME_CLOSED")
assert(AmisiaDB.prof.bags[me] == before, "nothing changed: no count at the closing")
-- a change while it counts, then the bank closes at once: the newest state is saved
STUB.tick(1)
STUB.fire("BANKFRAME_OPENED")
STUB.bank = { [2100] = 4 }
STUB.fire("BAG_UPDATE_DELAYED")
STUB.fire("BANKFRAME_CLOSED")
assert(AmisiaDB.prof.bags[me].bank[2100] == 4, "closed after a change: counted at once")
settle()
assert(AmisiaDB.prof.bags[me].bank[2100] == 4, "the count it broke off changes nothing")
STUB.tick(10); settle()

---------------------------------------------------------------------------
-- The leader after a wave of roster changes
---------------------------------------------------------------------------
STUB.roster = { { name = me, class = "WARRIOR" }, { name = "Kim Eisherz", class = "MAGE" }, { name = "Lia Weide", class = "DRUID" } }
local asked, leader = 0, NS.GroupLeaderNow
NS.GroupLeaderNow = function() asked = asked + 1 return leader() end
for _ = 1, 10 do STUB.fire("GROUP_ROSTER_UPDATE"); STUB.tick(0.1) end
STUB.tick(3)
assert(asked <= 1, "one look after the wave: " .. asked)
NS.GroupLeaderNow = leader
for i = 1, 3 do
    UnitIsGroupLeader = function(u) return u == "raid" .. i end
    assert(NS.GroupLeaderNow() == NS.GroupRoster()[i], "the leader by his unit")
end
UnitIsGroupLeader = function() return false end
assert(NS.GroupLeaderNow() == nil, "none")

---------------------------------------------------------------------------
-- Items that load, the bank count, a quest record
---------------------------------------------------------------------------
local told = 0
NS.Gear.OnData(function() told = told + 1 end)
local known = {}
C_Item.IsItemDataCachedByID = function(id) return known[id] == true end
C_Item.RequestLoadItemDataByID = function() end
for i = 1, 40 do NS.Gear.Stats(990000 + i) end
for i = 1, 40 do known[990000 + i] = true; STUB.tick(0.1) end
STUB.tick(1)
assert(told >= 1 and told <= 6, "told at most once a second and at the end: " .. told)

calls = 0
for _ = 1, 5 do NS.BisOwned(2222) end
assert(calls <= 2, "the bank count once: " .. calls)
STUB.bank = { [2222] = 1 }
STUB.fire("BAG_UPDATE_DELAYED")
assert(NS.BisOwned(2222) == "bank", "asked again after a change")

local day = NS.DropsToday()
local function record(who, point) return NS.CollectMark("q", ("%d;0;5;%s;0;;;;10;8;;0;%s;;Bring mir Erz;Titel"):format(day, point, who), "own") end
AmisiaDB.collect.q[77001] = record("Hilda", "1440:10:20")
local parsed, parse = 0, NS.CollectParse
NS.CollectParse = function(...) parsed = parsed + 1 return parse(...) end
for _ = 1, 4 do
    local who, point = NS.CollectQuestOwnStart(77001)
    assert(who == "Hilda" and point == "1440:10:20" and NS.CollectQuestOwnEnd(77001) == nil)
    assert(NS.CollectQuestObjective(77001) == "Bring mir Erz")
end
assert(parsed == 0, "read without the full check, the record passed it when it was saved: " .. parsed)
AmisiaDB.collect.q[77001] = record("Bruno", "1440:30:40")
assert(select(2, NS.CollectQuestOwnStart(77001)) == "1440:30:40", "a new record is read anew")
AmisiaDB.collect.q[77001] = NS.CollectMark("q", AmisiaDB.collect.q[77001], "heard")
assert(NS.CollectQuestOwnStart(77001) == nil and NS.CollectQuestObjective(77001) == nil, "only heard: nothing")
assert(NS.CollectQuestOwnStart(77002) == nil, "no record")
-- the short way reads what the full one does, whichever fields are the client's own
local FULL = "20000;%d;5;1440:10:20;6;1441:30:40;;;10;8;H;0;Hilda;Bruno;Bring mir Erz;Titel"
for _, m in ipairs({ 0, 1, 2, 3, 8, 10, 1024, 1026, 2048, 2056, 4096, 8192, 7178, 15370 }) do
    local text = FULL:format(m)
    local r = parse("q", text)
    assert(r, "a valid record: " .. m)
    AmisiaDB.collect.q[77003] = text
    local function own(f) return NS.CollectOwn("q", r, f) and r[f] or nil end
    local who, at = NS.CollectQuestOwnStart(77003)
    local ender, there = NS.CollectQuestOwnEnd(77003)
    assert(who == own("gname") and at == own("gpos") and ender == own("ename") and there == own("epos")
        and NS.CollectQuestObjective(77003) == own("obj"), "the same either way: " .. m)
end

-- one quest's record is read on its own, without the index of all quests (D-246), and is the same either way
local function text(r)
    local keys, out = {}, {}
    for k in pairs(r) do keys[#keys + 1] = k end
    table.sort(keys)
    for i, k in ipairs(keys) do out[i] = k .. "=" .. (type(r[k]) == "table" and table.concat(r[k], ",") or tostring(r[k])) end
    return table.concat(out, ";")
end
local Q, quests = NS.Data("QUEST_DATA").Q, {}
collectgarbage()
collectgarbage("stop")
local kb = collectgarbage("count")
assert(NS.Quests.Record(176).name == 'Wanted: "Hogger"')
kb = collectgarbage("count") - kb
collectgarbage("restart")
assert(kb < 200, "one quest, not all of them: " .. kb .. " KB")
for q in pairs(Q) do quests[q] = text(NS.Quests.Record(q)) end
assert(NS.QuestIndex().byId[176], "the index")
for q, t in pairs(quests) do assert(text(NS.Quests.Record(q)) == t, "quest " .. q) end
assert(NS.Quests.Record(99999999) == nil and NS.Quests.Record("x") == nil)

-- names: the quick look at plain ASCII gives what the full one gave
assert(NS.DropsUtf8Ok("Rasselnder Skorpid") and NS.DropsUtf8Ok("Händlerin") and not NS.DropsUtf8Ok("H\228ndler"))
assert(NS.CollectCleanObjective(("x"):rep(400)) == ("x"):rep(300) and #NS.CollectCleanObjective(("ä"):rep(400)) == 600
    and NS.CollectCleanObjective(("ä"):rep(290)) == ("ä"):rep(290), "the cut at 300 characters")
print("perf hitches ok")
