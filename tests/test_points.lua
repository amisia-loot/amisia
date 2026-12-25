-- DKP and EPGP (Raid/Points.lua): the models (rounding, PR, the GP formula and the slot weights), the hostile "!bid" text, the
-- earnings of a raid (raid, boss, on time, bench; alts for their main), the cost of an award (undo, delete, rename follow it),
-- corrections with a reason, and the points book (D-282, D-283): a raid that leaves the archive for age keeps its points.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function lastMsg() return STUB.messages[#STUB.messages] or "" end

STUB.now = 1791400000
STUB.instance = { name = "Naxxramas", type = "raid", id = 533 }
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf", class = "WARRIOR" },
                { name = "Kim Eisherz", class = "MAGE" } }

---------------------------------------------------------------------------
-- the system and its settings
---------------------------------------------------------------------------
assert(NS.PointsSystem() == "roll", "rolling stays the default")
local it = NS.SettingItem("points.system")
assert(it and it.type == "choice" and it.default == "roll" and it.section.officer, "an officers' setting")
local cfg = NS.PointsConfig()
assert(cfg.sys == "roll" and cfg.raid == 10 and cfg.min == 10 and cfg.step == 5 and cfg.base == 100 and cfg.os == 50 and cfg.mode == "bid")

---------------------------------------------------------------------------
-- the models
---------------------------------------------------------------------------
assert(NS.PointsRound(2.5) == 3 and NS.PointsRound(-2.5) == -3 and NS.PointsRound(2.49) == 2 and NS.PointsRound(-0.4) == 0, "half away from zero")
assert(NS.PointsPR(200, 0, 100) == 2 and NS.PointsPR(0, 50, 100) == 0, "PR = EP / (GP + base)")
assert(NS.PointsPR(10, -200, 100) > 0, "a GP below zero never divides by zero or turns PR round")
assert(NS.PointsCompare({ e = 300, g = 50 }, { e = 200, g = 0 }, { base = 100 }) == 0, "2 against 2: equal (cross product)")
assert(NS.PointsCompare({ e = 301, g = 50 }, { e = 200, g = 0 }, { base = 100 }) > 0)
assert(NS.PointsPRText(1.2345) == NS.Num(1.23, 2) and NS.PointsPRText(12.345) == NS.Num(12.3, 1), NS.PointsPRText(1.2345))
assert(NS.PointsSlotWeight("INVTYPE_HEAD") == 1 and NS.PointsSlotWeight("INVTYPE_2HWEAPON") == 2 and NS.PointsSlotWeight("INVTYPE_FINGER") == 0.5)
assert(NS.PointsSlotWeight("INVTYPE_WEAPONMAINHAND") == 1.5 and NS.PointsSlotWeight("INVTYPE_SHIELD") == 0.5 and NS.PointsSlotWeight("INVTYPE_ROBE") == 1)
assert(NS.PointsSlotWeight(nil) == 1 and NS.PointsSlotWeight("") == 1 and NS.PointsSlotWeight("INVTYPE_NON_EQUIP_IGNORE") == 1, "a token weighs 1")
-- GP = scale * 2^((ilvl - ref)/26) * weight * 2^(quality - 4)
local E = { scale = 100, ref = 66, os = 50, price = 50 }
assert(NS.PointsFormula(66, "INVTYPE_CHEST", 4, 100, 66) == 100)
assert(NS.PointsFormula(92, "INVTYPE_CHEST", 4, 100, 66) == 200, "26 levels double it")
assert(NS.PointsFormula(92, "INVTYPE_2HWEAPON", 4, 100, 66) == 400)
assert(NS.PointsFormula(66, "INVTYPE_HEAD", 3, 100, 66) == 50, "a blue item half")
assert(NS.PointsFormula(66, "INVTYPE_FINGER", 5, 100, 66) == 100, "a legendary ring")
local link = STUB.item(30000, "Brustplatte", 4)
STUB.items[30000].ilvl, STUB.items[30000].equipLoc = 92, "INVTYPE_CHEST"
assert(NS.PointsItemCost(30000, "MS", E) == 200 and NS.PointsItemCost(link, "OS", E) == 100 and NS.PointsItemCost(30000, "SR", E) == 200)
assert(NS.PointsItemCost(30000, "-", E) == 0, "bank and disenchant cost nothing")
assert(NS.PointsItemCost(99999, "MS", E) == nil, "an item the client does not know: no cost")

---------------------------------------------------------------------------
-- "!bid 50": hostile text
---------------------------------------------------------------------------
local good = { ["50"] = 50, [" 50 "] = 50, ["50 dkp"] = 50, ["50DKP"] = 50, ["0050"] = 50, ["1"] = 1, ["999999"] = 999999 }
for text, n in pairs(good) do assert(NS.PointsParseBid(text) == n, text) end
local bad = { "", "-5", "+5", "5.5", "5,5", "1e3", "0x10", "1000000", "12345678901234567890", "fifty", "50 60", "50 os",
              "|cffff0000|Hitem:1|h[x]|h|r 50", "50|r", "\0" .. "50", "５０", "inf", "nan", "50" .. ("a"):rep(40), "0" }
for _, text in ipairs(bad) do
    local n, why = NS.PointsParseBid(text)
    assert(n == nil and type(why) == "string", "refused: " .. text)
end
assert(NS.PointsParseBid(nil) == nil and NS.PointsParseBid(50) == nil)

---------------------------------------------------------------------------
-- the officers' settings and a start standing
---------------------------------------------------------------------------
assert(STUB.points("dkp\nCFG raid=20 boss=5 time=5 bench=10 mode=bid seal=1 min=20 step=10 price=50 base=100 minep=0 scale=100 ref=66 os=50 pub=1"
    .. "\nP Vuloo 120\nP Fraktur 80\nP Kim_Eisherz 300\nP Chorf -15"))
assert(NS.PointsSystem() == "dkp" and NS.PointsConfig().pub == 1 and NS.PointsConfig().seal == 1)

---------------------------------------------------------------------------
-- standings
---------------------------------------------------------------------------
assert(NS.PointsOf("Vuloo").a == 120 and NS.PointsOf("Kim Eisherz").a == 300 and NS.PointsOf("Chorf").a == -15)
assert(NS.PointsOf("Niemand").a == 0, "nobody has 0")
local st = NS.PointsStandings()
assert(st[1].name == "Kim Eisherz" and st[#st].name == "Chorf", "highest first")

-- alts count for their main
assert(STUB.alts("Kimtwink Kim_Eisherz"))
assert(NS.PointsOf("Kimtwink").a == 300 and NS.PointsOf("Kimtwink").name == "Kim Eisherz", "an alt bids with the main's points")

---------------------------------------------------------------------------
-- a raid: earnings
---------------------------------------------------------------------------
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = NS.Active()
assert(s and s.points and s.points.sys == "dkp" and s.points.cfg.raid == 20, "a new raid freezes the system")
-- Chorf came late, Kimtwink (an alt) was there, Gast sat on the bench, two kills
s.members["Chorf"].late = true
s.members["Kim Eisherz"] = nil
STUB.roster[4] = { name = "Kimtwink", class = "MAGE" }
NS.NoteMember(s, "Kimtwink", "MAGE", STUB.now)
s.members["Kimtwink"].late = nil
s.bench = { Gast = { t = STUB.now, class = "ROGUE", by = "Vuloo" }, Fraktur = { t = STUB.now } }
s.kills = {
    { enc = 1107, name = "Anub'Rekhan", start = STUB.now, t = STUB.now + 60, ok = true, who = { "Vuloo", "Fraktur", "Kimtwink" } },
    { enc = 1108, name = "Faerlina", start = STUB.now + 100, t = STUB.now + 160, ok = false, who = { "Vuloo" } },
    { enc = 1109, name = "Maexxna", start = STUB.now + 200, t = STUB.now + 260, ok = true, who = { "Vuloo", "Chorf" } },
    { enc = 1110, name = "Noth", start = STUB.now + 300, t = STUB.now + 360, ok = true, wait = true },
}
local earn = NS.PointsRaidEarnings(s)
local sum = {}
for _, e in ipairs(earn) do
    sum[e.char] = (sum[e.char] or 0) + e.n
    assert(type(e.id) == "string" and #e.id == 12 and e.id:match("^%x+$"), "a 12 hex id")
end
assert(sum.Vuloo == 20 + 5 + 5 + 5, "raid, two kills, on time: " .. tostring(sum.Vuloo))
assert(sum.Chorf == 20 + 5, "late: no bonus, one kill")
assert(sum.Kimtwink == 20 + 5 + 5)
assert(sum.Gast == 10, "the bench")
assert(sum.Fraktur == 20 + 5 + 5, "on the bench and in the raid: the raid counts")
local again = NS.PointsRaidEarnings(s)
assert(again[1].id == earn[1].id, "the same ids on every call")
assert(NS.PointsOf("Kim Eisherz").a == 300 + 30, "the alt's earnings for the main, live")
assert(NS.PointsOf("Vuloo").a == 120 + 35)

-- a raid out of the count, and back
assert(NS.PointsRaidOff(s, true))
assert(NS.PointsOf("Vuloo").a == 120 and #NS.PointsRaidEarnings(s) == 0)
NS.PointsRaidOff(s, false)
assert(NS.PointsOf("Vuloo").a == 155)

---------------------------------------------------------------------------
-- the cost of an award: undo, delete, rename and restore follow it
---------------------------------------------------------------------------
local a = NS.AddAwardTo(s, { name = "Kimtwink", item = 30000, kind = "MS", src = "Anub'Rekhan", t = STUB.now + 70 })
assert(NS.SetAwardPoints(s, a.id, 60))
assert(NS.AwardPoints(s, a.id).n == 60 and NS.AwardPoints(s, a.id).p == "D")
assert(NS.PointsOf("Kim Eisherz").a == 330 - 60, "the main pays")
assert(NS.SetAwardPoints(s, a.id, -1) == nil and NS.SetAwardPoints(s, a.id, 1e9) == nil and NS.SetAwardPoints(s, "nope", 5) == nil)
NS.EditAward(s, a.id, { name = "Fraktur" })
assert(NS.PointsOf("Kim Eisherz").a == 330 and NS.PointsOf("Fraktur").a == 80 + 30 - 60, "a new winner pays instead")
NS.UndoAward()
assert(NS.PointsOf("Kim Eisherz").a == 270)
NS.UndoAward()   -- the add itself
assert(NS.PointsOf("Kim Eisherz").a == 330, "an award taken back costs nothing")
NS.UndoAward()
assert(NS.PointsOf("Kim Eisherz").a == 330, "nothing left to undo")
a = NS.AddAwardTo(s, { name = "Kimtwink", item = 30000, kind = "MS", src = "Anub'Rekhan", t = STUB.now + 70 })
NS.SetAwardPoints(s, a.id, 60)
NS.DeleteAward(s, a.id)
assert(NS.PointsOf("Kim Eisherz").a == 330)
NS.RestoreAward(s, a.id)
assert(NS.PointsOf("Kim Eisherz").a == 270)
-- a bank award never costs
local bankA = NS.AddAwardTo(s, { name = "-", item = 30000, to = "bank", t = STUB.now + 80 })
assert(NS.SetAwardPoints(s, bankA.id, 10) == nil, "no cost for the bank")
-- the history names the item and the boss
local hist = NS.PointsHistory("Kim Eisherz")
local seen = {}
for _, h in ipairs(hist) do seen[h.code] = (seen[h.code] or 0) + h.n end
assert(seen.R == 20 and seen.B == 5 and seen.T == 5 and seen.A == -60, "history per kind")
assert(seen.S == 300, "the start standing")

---------------------------------------------------------------------------
-- corrections: an officer, a reason, a number
---------------------------------------------------------------------------
local c, cwhy = NS.PointsAdjust("Kim Eisherz", 25, "")
assert(c == nil and cwhy == "Ein Grund fehlt.", tostring(cwhy))
assert(NS.PointsAdjust("Kim Eisherz", 0, "nichts") == nil and NS.PointsAdjust("Kim Eisherz", 1e7, "zu viel") == nil)
assert(NS.PointsAdjust("X1", 5, "Ziffer") == nil)
c = NS.PointsAdjust("Kimtwink", -25, "Zu spät abgemeldet |cffff0000rot|r")
assert(c and c.name == "Kim Eisherz" and c.n == -25 and c.pool == "D" and c.reason == "Zu spät abgemeldet rot" and c.by == "Vuloo")
assert(NS.PointsOf("Kim Eisherz").a == 245)
NS.Set("ui.view", "raider")
assert(NS.PointsAdjust("Vuloo", 5, "Raider") == nil, "raiders correct nothing")
NS.Set("ui.view", "auto")

---------------------------------------------------------------------------
-- the raid leaves the archive for age, its points stay in the book
---------------------------------------------------------------------------
do
    local before = {}
    for _, e in ipairs(NS.PointsStandings()) do before[e.name] = e.a end
    NS.PointsBook.Keep(s)
    for i, o in ipairs(AmisiaDB.sessions) do if o == s then table.remove(AmisiaDB.sessions, i) break end end
    NS.Fire("DATA_CHANGED")
    local n = 0
    for _, e in ipairs(NS.PointsStandings()) do
        n = n + 1
        assert(before[e.name] == e.a, e.name .. ": " .. tostring(before[e.name]) .. " / " .. e.a)
    end
    assert(n >= 4 and NS.PointsOf("Kim Eisherz").a == 245, "the alt's raid, the cost and the correction")
    -- a raid of another guild: its points go to that guild's data, whoever plays now
    AmisiaDB.guildData = { v = 1, cur = "Amisia", parked = {} }
    NS.PointsBook.Keep({ id = "x", guild = "Andere", date = "2026-10-08", instanceID = 533, start = STUB.now, members = { Vuloo = { class = "PRIEST" } }, points = { sys = "dkp", cfg = { raid = 10, time = 0 }, charges = {} } })
    do
        local id, r = next(AmisiaDB.guildData.parked.Andere.data.points.raids)
        assert(r.m[1][1] == "Vuloo" and r.m[1][2] == 10 and next(AmisiaDB.guildData.parked.Andere.data.points.raids, id) == nil and NS.PointsOf("Vuloo").a == before.Vuloo)
    end
    -- a raid without points goes without a trace
    NS.PointsBook.Keep({ id = "y", members = {} })
    assert(NS.PointsOf("Kim Eisherz").a == 245)
    -- the book keeps the characters: a list without the alt, and with it again
    NS.ClearAlt("Kimtwink")
    assert(NS.PointsOf("Kimtwink").a ~= 0 and NS.PointsOf("Kim Eisherz").a + NS.PointsOf("Kimtwink").a == 245, "taken apart")
    NS.SetAlt("Kimtwink", "Kim Eisherz")
    assert(NS.PointsOf("Kim Eisherz").a == 245, "an alt set later brings its old points along")
    -- names alike: each keeps its own, a list of alts decides at reading
    NS.ClearAlts()
    for i, c in ipairs({ "Mia", "Mia Sturm" }) do
        NS.PointsBook.Keep({ id = "z" .. i, date = "2026-10-0" .. i, instanceID = 1, start = STUB.now + i, members = { [c] = { class = "PRIEST" } }, points = { sys = "dkp", cfg = { raid = 10, time = 0 }, charges = {} } })
    end
    STUB.alts("Mia Anna\nMia_Sturm Bob\nKimtwink Kim_Eisherz")
    assert(NS.PointsOf("Anna").a == 10 and NS.PointsOf("Bob").a == 10, NS.PointsOf("Anna").a .. "/" .. NS.PointsOf("Bob").a)
    -- the officer's own raider view shows what this client holds
    NS.Set("ui.view", "raider")
    assert(NS.PointsOf("Kim Eisherz").a == 245, tostring(NS.PointsOf("Kim Eisherz").a))
    NS.Set("ui.view", "auto")
end
-- a very long book: the oldest quarter goes into the start standing, the standing stays
do
    local a0, keep, lim = NS.PointsOf("Chorf").a, AmisiaDB.points.adj, NS.PointsBook.LIMITS
    AmisiaDB.points.adj, lim.adj = {}, 40
    a0 = NS.PointsOf("Chorf").a
    for i = 1, 41 do STUB.now = STUB.now + 1; assert(NS.PointsAdjust("Chorf", 1, "Nr " .. i)) end
    NS.PointsBook._test.fold(NS.PointsBook.Book())
    assert(#AmisiaDB.points.adj == 30 and AmisiaDB.points.base.dkp.asOf > 0, #AmisiaDB.points.adj)
    assert(NS.PointsOf("Chorf").a == a0 + 41, "still counts: " .. NS.PointsOf("Chorf").a)
    lim.adj = 3000
end
local vuloo = NS.PointsOf("Vuloo").a
-- a later correction still counts
NS.PointsAdjust("Vuloo", 5, "Bonus")
assert(NS.PointsOf("Vuloo").a == vuloo + 5)

---------------------------------------------------------------------------
-- EPGP
---------------------------------------------------------------------------
assert(STUB.points("epgp\nCFG raid=10 boss=10 time=5 bench=10 base=100 minep=50 scale=100 ref=66 os=50\nP Vuloo 500 100\nP Fraktur 300 50\nP Chorf 40 0"))
assert(NS.PointsSystem() == "epgp")
local v = NS.PointsOf("Vuloo")
assert(v.a == 500 and v.b == 100 and v.pr == 2.5, tostring(v.pr))
assert(NS.PointsOf("Fraktur").pr == 2)
assert(NS.PointsOf("Chorf").low, "under the minimum EP")
st = NS.PointsStandings()
assert(st[1].name == "Vuloo" and st[#st].name == "Chorf", "by PR, below the minimum last")
-- the running raid was DKP: its earnings do not count as EP
assert(NS.PointsOf("Vuloo").a == 500)
-- an award in an EPGP raid costs GP
STUB.instance = { name = "Shattrath", type = "none", id = 0 }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
assert(NS.Active() == nil)
STUB.now = STUB.now + 3 * 3600
STUB.instance = { name = "Naxxramas", type = "raid", id = 533 }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s2 = NS.Active()
assert(s2 and s2 ~= s and s2.points.sys == "epgp")
local b = NS.AddAwardTo(s2, { name = "Fraktur", item = 30000, kind = "OS", src = "Noth", t = time() })
assert(NS.SetAwardPoints(s2, b.id, 100) and NS.AwardPoints(s2, b.id).p == "G")
assert(NS.PointsOf("Fraktur").b == 150 and NS.PointsOf("Fraktur").a >= 300 + 10, "GP up, the raid's EP in")
local corr = NS.PointsAdjust("Fraktur", 20, "Nachtrag", "gp")
assert(corr and corr.pool == "G" and NS.PointsOf("Fraktur").b == 170)

---------------------------------------------------------------------------
-- slash commands and the raider's view
---------------------------------------------------------------------------
NS.Dispatch("punkte Fraktur")
assert(has(lastMsg(), "Fraktur") and has(lastMsg(), "EP"), lastMsg())
NS.Dispatch("points Vuloo")
assert(has(lastMsg(), "Vuloo"), lastMsg())
NS.Dispatch("korrektur Chorf +15 Pünktlich nachgetragen")
assert(NS.PointsOf("Chorf").a == 40 + 15 + 0 or NS.PointsOf("Chorf").a >= 55, lastMsg())
NS.Dispatch("adjust Chorf 5 gp Fehler")
assert(has(lastMsg(), "Chorf"), lastMsg())
NS.Dispatch("korrektur Chorf 5")
assert(has(lastMsg(), "Aufruf"), lastMsg())
NS.Dispatch("punkteraid aus")
assert(s2.points.off == true)
NS.Dispatch("raidpoints on")
assert(not s2.points.off)

-- a raider sees the own row, the list only when the officers show it
NS.Set("ui.view", "raider")
STUB.player = "Chorf"
assert(#NS.PointsStandings() > 1, "points.pub: everyone")
NS.Set("points.pub", false)
assert(#NS.PointsStandings() == 1 and NS.PointsStandings()[1].name == "Chorf", "own row only (pub off)")
NS.Set("ui.view", "auto")
STUB.player = "Vuloo"

-- clearing
NS.ClearPoints()
AmisiaDB.sessions = {}
assert(not NS.PointsStored())
