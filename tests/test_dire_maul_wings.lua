-- Dire Maul as three dungeons (F-328, D-243): names, bosses, level ranges, keys, loot, quests, the cards and the drawn maps
-- per wing; a run ends with the wing's final boss, not with the summoned or rare one behind it; what was saved under the
-- old key "dire" goes to the wings (the user's two East runs of 2026-11-30 and -12-08, which the old dungeon never let end).
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local Dn, R, RT = NS.Dungeons, NS.Runs, NS.RunTimes
local WINGS = { "dmeast", "dmwest", "dmnorth" }
STUB.class, STUB.level, STUB.faction = "WARRIOR", 58, "Horde"
STUB.roster = {}
STUB.areas[2557] = "Düsterbruch"
STUB.maps[1414] = { name = "Kalimdor", mapType = 2 }
STUB.maps[1444] = { name = "Feralas", parent = 1414, mapType = 3, world = { 1, 0, 0, 1000, 1000 } }
STUB.maps[1420] = { name = "Tirisfal", parent = 1415, mapType = 3, world = { 0, 0, 0, 1000, 1000 } }

assert(R.Fact("dire") == nil, "the old key is gone")
local want = {
    dmeast = { 54, "Ost", 6, "Alzzin the Wildshaper", 346 },
    dmwest = { 56, "West", 7, "Prince Tortheldrin", 361 },
    dmnorth = { 56, "Nord", 7, "King Gordok", 368 },
}
for _, key in ipairs(WINGS) do
    local w, f, e = want[key], R.Fact(key), NS.DungeonInfo(key)
    assert(f and f.inst == 429 and f.part == "Dire Maul" and #f.order == w[3], key)
    assert(e.min == w[1] and e.max == 60 and e.name == "Düsterbruch: " .. w[2], e.name)
    assert(R.Final(key) == w[5], key .. " ends with " .. w[4])
end
assert(table.concat(R.KeysOf(429), ",") == "dmeast,dmwest,dmnorth")
-- an ordinary dungeon ends with the last of its order
assert(R.Final("scholo") == R.Fact("scholo").enc[#R.Fact("scholo").enc])

-- the keys: none for the East; the Crescent Key for the others, and where it comes from
local JP = NS.JournalParts
assert(JP.Keys("dmeast") == nil)
for key, n in pairs({ dmwest = 1, dmnorth = 3 }) do
    local keys = JP.Keys(key)
    assert(#keys == n and keys[1].item == 18249 and keys[1].need == "required" and keys[1].steps[1].inside == "dmeast", key)
end

-- each boss's loot in its wing only
for boss, home in pairs({ ["Alzzin the Wildshaper"] = "dmeast", ["Immol'thar"] = "dmwest", ["King Gordok"] = "dmnorth" }) do
    for _, key in ipairs(WINGS) do
        assert((Dn.KnownLoot(key, boss) > 0) == (key == home), boss .. " in " .. key)
    end
end
-- an item's source names the part and the wing in the client's language
assert(NS.Gear.SourceText({ "D", "Dire Maul: East", "Pusillin", nil, 429, nil, 14354 }) == "Düsterbruch Ost: Pusillin",
    NS.Gear.SourceText({ "D", "Dire Maul: East", "Pusillin", nil, 429, nil, 14354 }))
for _, rec in ipairs(NS.Data("GEAR").S) do
    assert(not (rec[1] == "D" and (rec[2] == "Dire Maul" or tostring(rec[3]):find("%((East)%)"))), tostring(rec[3]))
end
-- the quests: a wing's own, one of two wings in both
local function quests(key)
    local out = {}
    for _, q in ipairs((NS.DungeonQuests(key))) do out[q.qid] = true end
    return out
end
local east, west, north = quests("dmeast"), quests("dmwest"), quests("dmnorth")
assert(east[7441] and not west[7441] and not north[7441], "Pusillin in the East")
assert(west[7461] and not east[7461] and not north[7461], "The Madness Within in the West")
assert(north[5518] and not east[5518] and not west[5518], "The Gordok Ogre Suit in the North")

-- the way there: each wing its own door, the Monastery's wings still the one of the instance
local doors = {}
for _, key in ipairs(WINGS) do
    local p, k = NS.DungeonEntrance(key)
    assert(p and k == "N:" .. R.Fact(key).name, key .. " " .. tostring(k))
    doors[p.x .. ":" .. p.y] = true
end
local nDoors = 0
for _ in pairs(doors) do nDoors = nDoors + 1 end
assert(nDoors == 3, "three doors")
assert(select(2, NS.DungeonEntrance("smlib")) == "I:189")
-- the drawn maps: a wing opens on its own
local V = NS.DungeonMapView
local v = V.New(UIParent, { bar = true })
v:SetSize(900, 640)
v:Show()
v.clip:SetSize(900, 600)
for key, floor in pairs({ dmeast = 1, dmwest = 3, dmnorth = 6 }) do
    V.Show(v, key)
    assert(v.floor == floor, key .. " opens on map " .. tostring(v.floor))
end

-- the page: three cards, the instance over the wing's name
NS.ShowPage("dungeons")
NS.Refresh()
local B, seen = NS.PageFrame("dungeons"), {}
for _, e in ipairs(NS.DungeonList()) do seen[e.key] = e.name end
assert(seen.dmeast and seen.dmwest and seen.dmnorth and not seen.dire)
for _, key in ipairs(WINGS) do
    NS.ShowDungeon(key, "bosses")
    NS.Refresh()
    assert(B.chosen == key, tostring(B.chosen))
    NS.ShowDungeon(key, "map")
    NS.Refresh()
end

-- in the game: Alzzin ends the East, though Isalien stands behind him in the order
local function enter(i)
    STUB.instance = i
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD")
end
local DM, OUT = { name = "Düsterbruch", type = "party", id = 429 }, { name = "Feralas", type = "none", id = 0 }
local function kill(enc) STUB.fire("ENCOUNTER_END", enc, "Boss", 1, 5, 1) end
local function fight() STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED") end
enter(DM)
fight()
STUB.tick(60)
kill(344)
assert(RT.Live().k == "dmeast")
STUB.tick(60)
kill(346)
assert(RT.Live() == nil and math.abs(RT.Of("dmeast").best.t - 120) < 0.01, "the East finished in 2:00")
enter(OUT)
STUB.tick(5)
enter(DM)
fight()
STUB.tick(30)
kill(348)
assert(RT.Live().k == "dmwest" and R.Here() == "dmwest", "the first kill tells the wing")
kill(361)
assert(RT.Live() == nil and RT.Of("dmwest").best ~= nil, "the Prince ends the West")
-- a tribute run: only the King dies, the guards live; the North is done all the same
enter(OUT)
enter(DM)
fight()
STUB.tick(40)
kill(368)
assert(RT.Live() == nil and math.abs(RT.Of("dmnorth").best.t - 40) < 0.01 and R.Done("dmnorth"), "the tribute run counts")

-- the saved data of "dire"
local function saved()
    return { schema = 12, settings = { bis = { dungeon = "dire" } }, map = { quests = "dire" },
        runTimes = { v = 1, live = {}, last = {}, inst = { dire = { nm = "Düsterbruch", seg = {}, runs = {
            { s = { [346] = 1428, [2792] = 634, [343] = 1038, [344] = 951, [345] = 846 }, t = 1428, g = 17493, v = 87740, at = 1796065912, x = 0, f = 0, c = "Vulo Vultrox", n = 5 },
            { s = { [346] = 2301, [2792] = 1139, [343] = 1804, [344] = 1871, [345] = 1410 }, t = 2301, g = 23706, at = 1795343012, x = 0, c = "Vulo Vultrox", n = 5 },
            { s = { [350] = 100 }, t = 100, at = 1795000000, c = "Vulo Vultrox", n = 5 } } } } },
        dungeonNotes = { v = 1, list = { dire = { text = "Schlüssel mitnehmen", at = 5, boss = { ["346"] = "Adds", ["368"] = "Tribut" } } } },
        bossMarks = { v = 1, list = { ["Vulo Vultrox"] = { dire = { ["361"] = true, ["343"] = true }, strat = { ["1"] = true } } } },
        coins = { v = 1, list = { dire = { [3469] = { n = "Angelaufener Lorenhallreal", t = 9 } } } } }
end
local db = saved()
NS.Migrate(db)
assert(db.schema == #NS.MIGRATIONS and db.schema >= 13)
local t = db.runTimes.inst
assert(t.dire == nil and #t.dmeast.runs == 2 and #t.dmwest.runs == 1 and t.dmnorth == nil, "the runs to the wing of their kills")
assert(t.dmeast.runs[1].d and t.dmeast.runs[2].d and t.dmeast.best.t == 1428 and t.dmeast.best.g == 17493, "both finished, the faster one is the best")
assert(not t.dmwest.runs[1].d and t.dmwest.best == nil, "a run without the Prince stays unfinished")
assert(db.settings.bis.dungeon == "dmeast" and db.map.quests == "dmeast")
local n = db.dungeonNotes.list
assert(n.dire == nil and n.dmeast.text == "Schlüssel mitnehmen" and n.dmwest.text == n.dmeast.text and n.dmnorth.text == n.dmeast.text, "the note in every wing")
assert(n.dmeast.boss["346"] == "Adds" and n.dmnorth.boss["368"] == "Tribut" and not n.dmeast.boss["368"] and next(n.dmwest.boss) == nil, "a boss's line in his wing")
local m = db.bossMarks.list["Vulo Vultrox"]
assert(m.dire == nil and m.dmeast["343"] and m.dmwest["361"] and not m.dmnorth and m.strat["1"], "the marks in their wings")
assert(db.coins.list.dire == nil and db.coins.list.dmeast[3469].t == 9)
-- once more changes nothing; the moved data loads
NS.MIGRATIONS[13](db)
assert(#t.dmeast.runs == 2 and t.dmeast.best.t == 1428)
AmisiaDB.runTimes = db.runTimes
RT.Loaded()
assert(RT.Of("dmeast").best.t == 1428 and #RT.Lines("dmeast", RT.Of("dmeast").best) == 6)
-- nothing saved, nothing breaks
NS.MIGRATIONS[13]({})
print("dire maul wings ok")
