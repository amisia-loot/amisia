-- Audit 2026-12-30, group loot: one drop is one entry and one award, whichever of chat line, LOOT_ROLLS_COMPLETE and loot history comes
-- first; a hand-out never takes the group-loot award of a raider whose copy it was not (Raid/GroupRolls.lua, Raid/Awards.lua).
local GR = NS.GroupRolls
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf Eisenfaust", class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(20)
local s = assert(NS.Active(), "recording runs")
local me = NS.UnitFullName("player")
local drops = {}
_G.C_LootHistory = { GetSortedInfoForDrop = function(enc, key) return drops[enc .. ":" .. key] end }
local function drop(enc, key, link, win, rolls)
    local d = { lootListKey = key, itemHyperlink = link, allPassed = win == nil, rollInfos = {} }
    for i, r in ipairs(rolls) do
        d.rollInfos[i] = { playerName = r[1], playerClass = "MAGE", state = r[2], roll = r[3], isWinner = r[1] == win }
        if r[1] == win then d.winner = d.rollInfos[i] end
    end
    drops[enc .. ":" .. key] = d
    STUB.fire("LOOT_HISTORY_UPDATE_DROP", enc, key)
end
local function start(roll, link, handle)
    STUB.rolls[roll] = link
    STUB.fire("START_LOOT_ROLL", roll, 60000, handle)
end
local function of(item)
    local out = {}
    for _, a in ipairs(s.awards) do if a.item == item then out[#out + 1] = a.name end end
    table.sort(out)
    return table.concat(out, ",")
end
local function fresh() s.rolls, s.awards, s.gone = {}, {}, {} end

-- the won line before the history: one entry, one award
local epic = STUB.item(32235, "Cursed Vision", 4)
start(1, epic, 7001)
STUB.fire("LOOT_ITEM_ROLL_WON", epic, 1, 1, 77)
drop(480, 7001, epic, me, { { me, 0, 77 }, { "Fraktur", 5 } })
STUB.tick(10)
assert(#s.rolls == 1 and s.rolls[1].hk == "480:7001" and s.rolls[1].by.Fraktur.c == "P", "one entry: " .. #s.rolls)
assert(#s.awards == 1, "one award: " .. #s.awards)

-- LOOT_ROLLS_COMPLETE first: no empty entry beside the real one
fresh()
start(2, epic, 7002)
STUB.fire("LOOT_ROLLS_COMPLETE", 7002)
drop(480, 7002, epic, "Fraktur", { { "Fraktur", 0, 50 }, { me, 5 } })
STUB.tick(10)
assert(#s.rolls == 1 and s.rolls[1].win == "Fraktur" and #s.awards == 1, "closed first: " .. #s.rolls)

-- everyone passed, told by the chat first
fresh()
start(3, epic, 7003)
_G.LOOT_ROLL_ALL_PASSED = "Everyone passed on: %s"
GR._resetMatchers()
STUB.fire("CHAT_MSG_LOOT", "Everyone passed on: " .. epic)
STUB.fire("LOOT_ROLLS_COMPLETE", 7003)
drop(480, 7003, epic, nil, { { "Fraktur", 5 }, { me, 5 } })
STUB.tick(10)
assert(#s.rolls == 1 and s.rolls[1].all and #s.awards == 0, "all passed: " .. #s.rolls)

-- two pairs of the same item, the history in the other order: each drop to its own roll
fresh()
for pair = 0, 1 do
    local a, b = 10 + pair * 2, 11 + pair * 2
    start(a, epic, 8000 + a); start(b, epic, 8000 + b)
    drop(0, 8000 + a, epic, "Fraktur", { { "Fraktur", 0, 60 } })
    drop(0, 8000 + b, epic, me, { { me, 0, 61 } })
end
STUB.tick(10)
assert(#s.rolls == 4 and #s.awards == 4, #s.rolls .. " entries, " .. #s.awards .. " awards")
for _, e in ipairs(s.rolls) do assert(e.hk == "0:" .. e.handle, e.hk .. " at handle " .. e.handle) end

-- two items under one key stay two entries
fresh()
local other = STUB.item(32236, "Other Thing", 4)
start(20, epic, 9000); start(21, other, 9000)
drop(0, 9000, epic, "Fraktur", { { "Fraktur", 0, 60 } })
drop(0, 9000, other, me, { { me, 0, 61 } })
assert(#s.rolls == 2 and s.rolls[1].win == "Fraktur" and s.rolls[2].win == me, "each its winner")

---------------------------------------------------------------------------
-- The master looter over group loot hands his copy on: the raider who won another keeps his
---------------------------------------------------------------------------
fresh()
drop(1084, 1, epic, "Fraktur", { { "Fraktur", 0, 50 }, { me, 5 } })
STUB.tick(4)
local master = NS.GroupLoot.Master
NS.GroupLoot.Master = function() return me end
drop(1084, 2, epic, me, { { me, 0, 7 }, { "Fraktur", 5 } })
STUB.tick(4)
NS.GroupLoot.Master = master
assert(of(32235) == "Fraktur")
NS.AddAwardTo(s, { name = "Chorf Eisenfaust", item = 32235, kind = "SR", manual = true })
assert(of(32235) == "Chorf Eisenfaust,Fraktur", of(32235))
assert(NS.CarryFix(s) == 0 and of(32235) == "Chorf Eisenfaust,Fraktur", "nor at the next login")
-- a second hand-out has no copy of the master looter left: as before Fraktur's goes on
NS.AddAwardTo(s, { name = "Vuloo", item = 32235, kind = "MS", manual = true })
assert(of(32235) == "Chorf Eisenfaust,Vuloo", of(32235))
-- a follower who never heard of the master looter leaves the keeper's book alone
fresh()
local t0 = time()
local function put(id, name, item, t) s.awards[#s.awards + 1] = { id = id, name = name, item = item, t = t, kind = "-", to = "player", src = "?" } end
put("f00700000001", "Fraktur", 40001, t0 - 600)
put("6b283beccad3", "Chorf Eisenfaust", 40001, t0 - 300)
local sync = s.sync
s.sync = { keeper = "Fraktur" }
assert(NS.CarryFix(s) == 0 and of(40001) == "Chorf Eisenfaust,Fraktur", "the keeper's book")
s.sync = { keeper = me }
assert(NS.CarryFix(s) == 1, "the own one is mended")

---------------------------------------------------------------------------
-- The mark on the tombstone lost in the sync: the hand-out counts as settled, Anna keeps hers
---------------------------------------------------------------------------
fresh()
s.sync = sync
put("f00700000003", "Anna", 40001, t0 - 590)
put("6b283beccad3", "Penta Gramm", 40001, t0 - 300)
s.gone = { { id = "f00700000001", name = "Flori Jr", item = 40001, t = t0 - 600, deleted = t0 - 300, kind = "-", to = "player" } }
assert(NS.CarryFix(s) == 0 and of(40001) == "Anna,Penta Gramm", of(40001))
-- one tombstone settles one hand-out only
put("6b283c1dafff", "Valentin", 40001, t0 - 200)
assert(NS.CarryFix(s) == 1 and of(40001) == "Penta Gramm,Valentin", of(40001))
assert(NS.CarryFix(s) == 0, "nothing twice")

---------------------------------------------------------------------------
-- A group-loot award brought back by hand stays; one brought back by "Rückgängig" can be handed on again
---------------------------------------------------------------------------
fresh()
put("f00700000001", "Fraktur", 40001, t0 - 600)
put("f00700000002", "Anna", 40001, t0 - 590)
local a = NS.AddAwardTo(s, { name = "Penta Gramm", item = 40001, kind = "SR", manual = true })
assert(#s.gone == 1)
NS.UndoAward()
assert(of(40001) == "Anna,Fraktur")
for _, x in ipairs(s.awards) do assert(x.carriedBy == nil, "no mark left") end
NS.AddAwardTo(s, { name = "Penta Gramm", item = 40001, kind = "SR", manual = true })
assert(#s.awards == 2, "handed on again")
assert(NS.RestoreAward(s, s.gone[#s.gone].carriedBy and s.gone[#s.gone].id))
assert(#s.awards == 3 and NS.CarryFix(s) == 0 and #s.awards == 3, "all three stay")
print("audit loot group ok")
