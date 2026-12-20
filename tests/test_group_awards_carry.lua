-- F-342 (user 2026-12-20, Onyxia: "bekam: Pentum Gremium, Firez Jr"): the raid leader won Todesbringer by need under group
-- loot only to hand it out, then gave it to the raider who had reserved it; both counted as awards. An own award of an
-- item this player won by group loot in the last two hours takes the place of that group-loot award; "Rückgängig" brings
-- it back. Another player's group-loot win stays, and so does one older than two hours.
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

-- Fraktur's own win stays when the player gives another copy of it away
NS.AddAwardTo(s, { name = "Chorf Eisenfaust", item = 32236, kind = "MS", manual = true })
local n = 0
for _, x in ipairs(s.awards) do if x.item == 32236 then n = n + 1 end end
assert(n == 2, "another player's group loot is no carrier")

-- older than two hours: kept
carry.t = time() - 3 * 3600
NS.AddAwardTo(s, { name = "Fraktur", item = 32235, kind = "MS", manual = true })
assert(select(3, NS.FindAward(s, carry.id)) == false, "an old win stays")
print("group awards carry ok")
