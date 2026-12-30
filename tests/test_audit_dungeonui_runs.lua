-- Run times (audit 2026-12-30): what counts as a best run, the cleaning of saved times, the last boss of the Spire and
-- Stratholme, the last boss's loot, the window closed from the dungeon bar.
local RT, R, TW = NS.RunTimes, NS.Runs, NS.RunTimer
STUB.roster = {}
local THANES = { name = "Halle der Thane", type = "party", id = 3065 }
local OUT = { name = "", type = "none", id = 0 }
local function enter(i)
    STUB.instance = i
    STUB.fire("PLAYER_LEAVING_WORLD"); STUB.fire("PLAYER_ENTERING_WORLD")
end
local function fight() STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED") end
local function kill(enc) STUB.fire("ENCOUNTER_END", enc, "Boss", 1, 5, 1) end
local function run(key, encs)
    enter(OUT); STUB.tick(3600)
    enter({ name = R.Fact(key).name, type = "party", id = R.Fact(key).inst })
    fight()
    for _, enc in ipairs(encs) do STUB.tick(100); kill(enc) end
    return RT.Of(key) and RT.Of(key).runs[1], RT.Of(key)
end

-- joined at the last boss: in the history as not finished, no best, no segment
local r, rec = run("thanes", { 3496 })
assert(RT.Live() == nil and r and not r.d and not rec.best and next(rec.seg) == nil, "seconds are no best time")
r, rec = run("thanes", { 3493, 3496 })
assert(r.d and rec.best.t == 200 and rec.seg[3493].t == 100, "a run with skipped bosses counts")
-- one boss in all; the tribute run
assert(run("smarm", { 448 }).d, "Herod alone")
assert(run("dmnorth", { 368 }).d, "the guards may live")

-- the summoned bosses end no run
r = run("ubrs", { 3062, 3063, 3068, 3070, 3069 })
assert(r.d and r.t == 500, "Valthalak before Drakkisath: Drakkisath ends it")
assert(run("lbrs", { 267, 268, 275 }).d and run("strat", { 479, 484 }).d and run("dmeast", { 2792, 346 }).d)
assert(R.IsBonus("ubrs", 5) and select(3, R.Of("dmeast")) == 5, "not counted in n/m")

-- saved times: bad finished runs lose best and segments, made again from the good ones; other instances stay; twice is once
local function saved(at, t, s, d) return { at = at, t = t, s = s, n = 5, c = "Vulo", d = d } end
AmisiaDB.runTimes = { v = 1, live = {}, last = {}, inst = {
    thanes = { best = saved(50, 40, { [3496] = 40 }, true), seg = { [3496] = { t = 40, at = 50, c = "Vulo" } }, runs = {
        saved(50, 40, { [3496] = 40 }, true), saved(40, 90, { [3493] = 90 }), saved(30, 700, { [3493] = 300, [3496] = 700 }, true),
        saved(20, 600, { [3493] = 350, [3496] = 600 }, true) } },
    ubrs = { best = saved(10, 1900, { [3062] = 390, [3068] = 1713, [3070] = 1900 }, true), seg = {}, runs = {} },
    rfc = { best = saved(10, 900, { [2733] = 300, [2735] = 900 }, true), seg = { [2734] = { t = 7, at = 1, c = "Vulo" } }, runs = {} },
} }
RT.Loaded()
local function check()
    local i = AmisiaDB.runTimes.inst
    assert(i.thanes.best.t == 600 and i.thanes.best.at == 20 and i.thanes.best.d, "the best of the good ones")
    assert(i.thanes.seg[3493].t == 300 and i.thanes.seg[3496].t == 250, "their segments")
    assert(#i.thanes.runs == 4 and not i.thanes.runs[1].d and i.thanes.runs[3].d, "the history stays")
    assert(i.ubrs == nil or not i.ubrs.best, "ended at Valthalak")
    assert(i.rfc.best.t == 900 and i.rfc.seg[2734].t == 7, "an instance without a bad run stays as it is")
end
check(); RT.Loaded(); check()
AmisiaDB.runTimes = nil

-- the last boss's loot, rares and XP: counted into the finished run, for five minutes, in there only
local money = 100000
_G.GetMoney = function() return money end
enter(OUT); STUB.tick(3600); enter(THANES); fight()
STUB.tick(60); kill(3493); STUB.tick(60); kill(3496)
r = RT.Of("thanes").runs[1]
money = money + 50000; STUB.fire("PLAYER_MONEY")
assert(r.g == 50000 and RT.lastDone.run == r, "gold after the last boss: " .. tostring(r.g))
assert(RT.Of("thanes").best.g == nil and r.rk == nil)
STUB.tick(301); money = money + 700; STUB.fire("PLAYER_MONEY")
assert(r.g == 50000, "not later")
run("thanes", { 3493, 3496 }); r = RT.Of("thanes").runs[1]
enter(OUT); money = money + 700; STUB.fire("PLAYER_MONEY")
assert(r.g == 0, "not outside")

-- closed with the bar's "Zeit": stays closed for this run
enter(OUT); STUB.tick(3600); enter(THANES); fight()
assert(TW.Shown() == "thanes")
local time = AmisiaDungeonBar.seg.time
NS.DungeonBar.Refresh()
time.scripts.OnClick(time, "LeftButton")
STUB.fire("ZONE_CHANGED_NEW_AREA")
assert(TW.Shown() == nil, "no new area opens it")
time.scripts.OnClick(time, "LeftButton")
assert(TW.Shown() == "thanes", "a click does")

-- the bar's long route list: the last rows stay the two actions, the row over them opens the page
local stops, nexts, page = {}, 0, nil
for i = 1, 19 do stops[i] = { l = "S" .. i, m = 1, x = 0.5, y = 0.5 } end
NS.Routes.Following = function() return { i = 3, stops = stops } end
NS.Routes.Next = function() nexts = nexts + 1 return true end
NS.ShowDungeon = function(k) page = k end
NS.DungeonBar.Refresh(); NS.DungeonBar.Toggle("route")
local rows, max = AmisiaDungeonBarList.rows, NS.Theme.DUNGEONBAR.MAX_ROWS
rows[max - 2].run("LeftButton")
assert(page == "thanes" and nexts == 0 and rows[max - 2].text:GetText():find("mehr auf der Seite", 1, true), "more: the page")
rows[max - 1].run("LeftButton")
assert(nexts == 1 and rows[max].text:GetText():find("Folgen beenden", 1, true) and #rows == max, "the actions stay")
print("audit dungeonui runs ok")
