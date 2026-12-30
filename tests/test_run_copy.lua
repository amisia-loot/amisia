-- A reset the client did not tell (F-254): a boss of the run killed again in a later entry is another copy, the run and its
-- clock begin anew; ENCOUNTER_END and BOSS_KILL of one kill are one kill, a boss marked by hand may still die; the numbers in
-- the creatures' GUIDs say nothing (Forever scrambles them per fight, save file of 2026-12-30).
local R, RT = NS.Runs, NS.RunTimes
STUB.roster = {}
local THANES = { name = "Halle der Thane", type = "party", id = 3065 }
local OUT = { name = "", type = "none", id = 0 }
local E = { 3493, 3495, 3494, 3496 }
local function enter(i)
    STUB.instance = i
    STUB.fire("PLAYER_LEAVING_WORLD"); STUB.fire("PLAYER_ENTERING_WORLD")
end
local function fight() STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED") end
local function kill(enc)
    STUB.fire("ENCOUNTER_END", enc, "Boss", 1, 5, 1)
    STUB.fire("BOSS_KILL", enc, "Boss")
end
local function kills() return select(2, R.Of("thanes")) end

-- one run, every boss with other numbers in its GUID: one run
enter(THANES)
for i, enc in ipairs(E) do
    STUB.targetGUID, STUB.targetDead = ("Creature-0-%d-3065-%d-644-9581C8D02A"):format(11664 + i, 5716695 + i), false
    STUB.fire("PLAYER_TARGET_CHANGED")
    fight(); STUB.tick(60); kill(enc)
    assert(kills() == i, "boss " .. i .. ": " .. tostring(kills()))
end
local t = RT.Of("thanes")
assert(R.copies == 0 and #t.runs == 1 and t.runs[1].d and NS.Count(t.best.s) == 4 and t.best.t == 240, "one whole run")

-- out and in again, another member reset it: the first boss killed again begins a run, its clock counts from the entry's first fight
enter(OUT); STUB.tick(60); enter(THANES)
assert(kills() == 4, "nothing tells the reset yet")
fight(); STUB.tick(30); kill(E[1])
assert(R.copies == 1 and kills() == 1, "a new run with its first kill")
local l = RT.Live()
assert(l and l.s[E[1]] == 30, "its clock from the first fight")
-- the same entry: more kills go on in it; back in after a corpse run as well
kill(E[2])
enter(OUT); enter(THANES); kill(E[3])
assert(R.copies == 1 and kills() == 3, "the same copy goes on")

-- marked by hand, then really killed in a later entry: the same run
R.Mark("thanes", 4, true)
enter(OUT); enter(THANES); kill(E[4])
assert(R.copies == 1 and kills() == 4, "a mark by hand is no kill")

-- an old saved copy number falls away
NS.BisChar().run.zuid = 7996962
NS.BisMigrate(AmisiaDB)
assert(NS.BisChar().run.zuid == nil and kills() == 4)
print("run copy ok")
