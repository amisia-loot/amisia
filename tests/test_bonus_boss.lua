-- Bonus bosses (F-343, D-250): Umbrinoth is the Barrow Deeps' bonus boss (DungeonEncounter Flags 0x40; the raid's
-- achievement leaves him out). A clear needs the other eight: Sonya Darkhallow ends the run and its clock, the
-- counts say 8/8, "next" never points at him; the journal, the dungeon bar, the source lines and the SR list name him
-- "Bonus-Boss".
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local R, RT, DBar = NS.Runs, NS.RunTimes, NS.DungeonBar
STUB.class, STUB.level, STUB.faction = "PRIEST", 60, "Alliance"

-- the facts
local f = R.Fact("barrow")
assert(f and f.inst == 3052 and #f.order == 9 and f.order[9] == "Umbrinoth", "the Barrow Deeps' order")
assert(type(f.bonus) == "table" and #f.bonus == 1 and f.bonus[1] == 3488, "Umbrinoth's encounter is the one bonus")
assert(R.IsBonus("barrow", 9) and not R.IsBonus("barrow", 8), "only the 9th boss is a bonus boss")
assert(R.Final("barrow") == 3490, "Sonya Darkhallow ends a run, not Umbrinoth behind her")
for _, e in ipairs(NS.DUNGEON_FACTS.list) do
    if e.kind == "raid" and e.key ~= "barrow" then assert(e.bonus == nil, e.key .. " has no bonus boss") end
end
-- the summoned bosses of four dungeons, after the one who ends the run (audit 2026-12-30)
for key, last in pairs({ lbrs = 275, ubrs = 3069, strat = 484, dmeast = 346 }) do
    assert(#R.Fact(key).bonus == 1 and R.Final(key) == last, key .. " ends before its summoned boss")
end
-- an ordinary raid still ends with the last of its order
local hy = R.Encounters("hyjal")
assert(hy and R.Final("hyjal") == hy[#hy] and next(R.Bonus("hyjal")) == nil)

-- the source lines name him a bonus boss, the other bosses not
local G = NS.Gear
assert(G.IsBonusBoss("Barrow Deeps", "Umbrinoth") and not G.IsBonusBoss("Barrow Deeps", "Sonya Darkhallow"))
assert(not G.IsBonusBoss("Hyjal Summit", "The Wild King") and not G.IsBonusBoss("Nowhere", "Umbrinoth"))
assert(has(G.SourceText({ "X", "Barrow Deeps", "Umbrinoth", 3052, 16871, 1, 0 }), "(Bonus-Boss)"))
assert(not has(G.SourceText({ "X", "Barrow Deeps", "Sonya Darkhallow", 3052, 16871, 1, 0 }), "Bonus"))
-- an Umbrinoth drop of the item data (Skullforged Shoulders): its source line
local row = G.Item(278925)
assert(row and row[1] == "SHOULDER", "an Umbrinoth drop has its row")
local named = false
for i = 11, #row do
    local rec = G.Source(row[i])
    if rec and rec[1] == "X" and rec[3] == "Umbrinoth" then named = has(G.SourceText(rec), "Umbrinoth (Bonus-Boss)") end
end
assert(named, "278925: Umbrinoth (Bonus-Boss)")

-- the SR window's boss list
local loot = NS.SRRound.Loot("barrow")
assert(#loot.bosses == 9 and loot.bosses[9].bonus and not loot.bosses[8].bonus, "the SR list marks the 9th boss")

-- in the raid: eight kills clear it, Sonya stops the clock, Umbrinoth after her changes nothing
local function enter(i)
    STUB.instance = i
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD")
end
local BD = { name = "Barrow Deeps", type = "raid", id = 3052 }
local function kill(enc) STUB.fire("ENCOUNTER_END", enc, "Boss", 9, 10, 1) end
local function fight() STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED") end
enter(BD)
fight()
assert(R.Here() == "barrow")
local _, n, m = R.Of("barrow")
assert(n == 0 and m == 8, "a clear counts eight bosses: " .. tostring(m))
for i = 1, 7 do
    STUB.tick(60)
    kill(f.enc[i])
end
assert(not R.Done("barrow") and RT.Live() and RT.Live().k == "barrow", "seven of eight: the run goes on")
local lines = RT.Lines("barrow", RT.Live())
assert(lines[8].next and not lines[9].next and lines[9].bonus, "Sonya is next, Umbrinoth a bonus boss")
local bosses, bn, bm = DBar.Bosses("barrow")
assert(bn == 7 and bm == 8 and bosses[8].next and bosses[9].bonus and not bosses[9].next, "the dungeon bar: 7/8, Sonya next")
assert(has(DBar.BossEntry("barrow", bosses[9]).note, "Bonus-Boss"), "the bar's list tags him")
-- the run window folded to its bar counts as the dungeon bar does
NS.RunTimer.Show()
local F = _G.AmisiaRunTimer
assert(F and F.mini, "the run window")
F.minBtn:Click()
assert(has(F.mini.page:GetText(), "7/8 Bosse"), F.mini.page:GetText())
STUB.tick(60)
kill(3490)
_, n, m = R.Of("barrow")
assert(n == 8 and m == 8 and R.Done("barrow"), "Sonya dead: the Barrow Deeps are done")
assert(RT.Live() == nil and math.abs(RT.Of("barrow").best.t - 480) < 0.01, "the clock ends with Sonya at 8:00")
bosses = DBar.Bosses("barrow")
for _, b in ipairs(bosses) do assert(not b.next, "nothing is next once the eight are dead") end
STUB.tick(60)
kill(3488)
_, n, m = R.Of("barrow")
assert(n == 8 and m == 8 and R.Done("barrow"), "Umbrinoth's kill counts in neither number")
assert(R.Killed("barrow", 9), "but he is killed in the run")
assert(math.abs(RT.Of("barrow").best.t - 480) < 0.01, "and the best time stays Sonya's")

-- the journal: his row and his head say it
assert(NS.ShowPage("raidjournal") ~= false)
local P = NS.PageFrame("raidjournal")
if P.back:IsShown() then P.back:Click() end
P.table:RowOf("barrow"):Click()
P.parts.bosses:Click()
local items = P.bossView.list.items
local seen = {}
for i, it in ipairs(items) do seen[i] = tostring(it.text) .. (it.bonus and "*" or "") end
assert(#items == 9 and items[9].text == "Umbrinoth" and items[9].bonus and not items[8].bonus, "the journal's 9th row is the bonus boss: " .. table.concat(seen, ","))
