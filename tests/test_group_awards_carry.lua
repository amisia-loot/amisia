-- F-342 (user 2026-12-20, Onyxia: "bekam: Pentum Gremium, Firez Jr"): the raid leader won Todesbringer by need under group
-- loot only to hand it out, then gave it to the raider who had reserved it; both counted as awards. An award of an item
-- won by group loot in the two hours before takes the place of that group-loot award, whoever records it; "Rückgängig"
-- brings it back; one older stays; of two copies the one who looted everything handed his on; the raids of before are
-- mended once at the login.
local GR = NS.GroupRolls
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf Eisenfaust", class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(20)
local s = assert(NS.Active(), "recording runs")
local me = NS.UnitFullName("player")
local epic, other = STUB.item(32235, "Cursed Vision", 4), STUB.item(32236, "Other Thing", 4)
local drops = {}
_G.C_LootHistory = { GetSortedInfoForDrop = function(enc, key) return drops[enc .. ":" .. key] end }
local function drop(enc, key, link, win, rolls)
    local d = { lootListKey = key, itemHyperlink = link, allPassed = false, rollInfos = {} }
    for i, r in ipairs(rolls) do
        d.rollInfos[i] = { playerName = r[1], playerClass = "MAGE", state = r[2], roll = r[3], isWinner = r[1] == win }
        if r[1] == win then d.winner = d.rollInfos[i] end
    end
    drops[enc .. ":" .. key] = d
    STUB.fire("LOOT_HISTORY_UPDATE_DROP", enc, key)
end
s.kills[#s.kills + 1] = { enc = 1084, name = "Onyxia", start = time() - 100, t = time() - 5, ok = true, src = "E", who = {} }
local deleted = {}
NS.SyncNote = function(op, _, info) if op == "delete" then deleted[#deleted + 1] = info.id end end

-- the player wins by need, Fraktur wins the other item
drop(1084, 1, epic, me, { { me, 0, 7 }, { "Fraktur", 5 } })
drop(1084, 2, other, "Fraktur", { { "Fraktur", 0, 50 }, { me, 5 } })
STUB.tick(4)
assert(#s.awards == 2, "two group-loot awards: " .. #s.awards)
local carry
for _, a in ipairs(s.awards) do if a.item == 32235 then carry = a end end
assert(carry and NS.GroupAward(carry) and NS.SameName(carry.name, me))

-- the player hands it to Chorf (the SR): one award of it, Chorf's
local a = assert(NS.AddAwardTo(s, { name = "Chorf Eisenfaust", item = 32235, kind = "SR", manual = true }))
local of = {}
for _, x in ipairs(s.awards) do if x.item == 32235 then of[#of + 1] = x.name end end
assert(#of == 1 and of[1] == "Chorf Eisenfaust", "only Chorf got it: " .. table.concat(of, ", "))
assert(NS.FindAward(s, carry.id) and select(3, NS.FindAward(s, carry.id)) == true, "the group-loot award lies among the tombstones")
assert(deleted[1] == carry.id, "the sync hears the deletion")
assert(#NS.AwardsOfItem(32235) == 1, "the history names one")

-- taken back: Chorf's goes, the player's group loot comes back
NS.UndoAward()
assert(NS.FindAward(s, a.id) and select(3, NS.FindAward(s, a.id)) == true, "Chorf's award taken back")
assert(select(3, NS.FindAward(s, carry.id)) == false, "the group loot is back")

-- recorded by someone who did not loot it (an officer writes down who got Fraktur's item): it replaces Fraktur's win too
NS.AddAwardTo(s, { name = "Chorf Eisenfaust", item = 32236, kind = "MS", manual = true })
local n = 0
for _, x in ipairs(s.awards) do if x.item == 32236 then n = n + 1 end end
assert(n == 1, "whoever looted it, it counts for the one who got it")

-- older than two hours: kept
carry.t = time() - 3 * 3600
NS.AddAwardTo(s, { name = "Fraktur", item = 32235, kind = "MS", manual = true })
assert(select(3, NS.FindAward(s, carry.id)) == false, "an old win stays")

-- two copies: Anna won one for herself, the raid leader won the other and everything else to hand out; his goes
local function ga(id, name, item, t) NS.AwardsQuiet(NS.AddAwardTo, s, { id = id, name = name, item = item, kind = "-", src = "Onyxia", t = t, note = "Gruppenbeute: Bedarf 5" }) end
local t0 = time()
ga("f00700000001", "Firez Jr", 40001, t0 - 600)
ga("f00700000002", "Firez Jr", 40002, t0 - 600)
ga("f00700000003", "Anna", 40001, t0 - 590)
NS.AddAwardTo(s, { name = "Pentum Gremium", item = 40001, kind = "SR", manual = true })
assert(select(3, NS.FindAward(s, "f00700000001")) == true and select(3, NS.FindAward(s, "f00700000003")) == false,
    "the one who looted everything handed it on, Anna keeps hers")

-- the raids of before (2.161.1 and older): once at the login, quietly; a second pass changes nothing
local old = { awards = {}, gone = {}, start = t0 - 3600, last = t0 - 1800, kills = {} }
old.awards[1] = { id = "f00711111111", name = "Firez Jr", item = 17068, t = t0 - 3000, kind = "-", to = "player", note = "Gruppenbeute: Bedarf 7" }
old.awards[2] = { id = "f00722222222", name = "Firez Jr", item = 279032, t = t0 - 3000, kind = "-", to = "player", note = "Gruppenbeute: Bedarf 99" }
old.awards[3] = { id = "6b283beccad3", name = "Pentum Gremium", item = 17068, t = t0 - 2700, kind = "SR", to = "player", manual = true }
old.awards[4] = { id = "6b283c1dafff", name = "Valerian Aurell", item = 279032, t = t0 - 2650, kind = "SR", to = "player", manual = true }
assert(NS.CarryFix(old) == 2, "both of Firez Jr's go")
assert(#old.awards == 2 and old.awards[1].name == "Pentum Gremium" and old.awards[2].name == "Valerian Aurell")
assert(old.gone[1].carriedBy == "6b283beccad3")
assert(NS.CarryFix(old) == 0, "nothing twice")
print("group awards carry ok")
