-- The winners of group loot as awards (F-307, D-231, Raid/GroupAwards.lua): made a few seconds after the result with the
-- boss, the note and the same id everywhere; no plus-one; green items, everyone passed and the master looter's own win
-- left out; a secret choice waits; a deleted one stays deleted; two of one item; the kind shown and exported; the
-- catch-up after a login; the setting.
local GR, GA = NS.GroupRolls, NS.GroupAwards
local function has(s, part) return type(s) == "string" and s:find(part, 1, true) ~= nil end
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf Eisenfaust", class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(20)
local s = assert(NS.Active(), "recording runs")
local epic, blue, green = STUB.item(32235, "Cursed Vision", 4), STUB.item(30000, "Blue Thing", 3), STUB.item(30001, "Green Thing", 2)
local drops = {}
_G.C_LootHistory = { GetSortedInfoForDrop = function(enc, key) return drops[enc .. ":" .. key] end }
-- one drop of the client's loot history: { name, state, roll } ..., the winner's name
local function drop(enc, key, link, win, rolls, all)
    local d = { lootListKey = key, itemHyperlink = link, allPassed = all or false, rollInfos = {} }
    for i, r in ipairs(rolls) do
        d.rollInfos[i] = { playerName = r[1], playerClass = "MAGE", state = r[2], roll = r[3], isWinner = r[1] == win }
        if r[1] == win then d.winner = d.rollInfos[i] end
    end
    drops[enc .. ":" .. key] = d
    STUB.fire("LOOT_HISTORY_UPDATE_DROP", enc, key)
end
s.kills[#s.kills + 1] = { enc = 601, name = "High Warlord Naj'entus", start = time() - 100, t = time() - 5, ok = true, src = "E", who = {} }
local said = 0
local note = NS.SyncNote
NS.SyncNote = function(op) if op == "add" then said = said + 1 end end

drop(601, 1, epic, "Fraktur", { { "Fraktur", 0, 87 }, { "Vuloo", 5 }, { "Chorf Eisenfaust", 3, 12 } })
assert(#s.awards == 0, "not at once")
local undoBefore = NS.UndoLabel()
STUB.tick(4)
assert(#s.awards == 1 and said == 1, "one award: " .. #s.awards)
local a = s.awards[1]
assert(a.name == "Fraktur" and a.item == 32235 and a.kind == "-" and a.to == "player" and a.note == "Gruppenbeute: Bedarf 87", tostring(a.note))
assert(a.src == "High Warlord Naj'entus" and a.t == GR.Entries(s)[1].t and #a.id == 12 and a.id:find("^f007"), a.src .. " " .. a.id)
assert(NS.GroupAward(a) and not NS.GroupAward({ id = "6b1f00001234" }))
assert(NS.UndoLabel() == undoBefore, "no undo step of the player's")
-- the kind is shown, but counts nowhere
local kind, group = NS.AwardKind(s, a)
assert(kind == "MS" and group == true and not NS.PlusAward(a) and NS.PlusCount("Fraktur") == 0)
assert(NS.AwardHistoryOf("Fraktur").ms == 1)
-- without the own roll (a raider, another officer): by the note; without the note: "-"
assert(NS.AwardKind({}, a) == "MS" and NS.AwardKind({}, { id = a.id, kind = "-", to = "player" }) == "-")
assert(NS.AwardKind({}, { id = a.id, kind = "-", note = "Gruppenbeute: Bedarf (Zweitspec) 9" }) == "OS")
assert(NS.AwardKind({}, { id = a.id, kind = "-", note = "Gruppenbeute: Gier 9" }) == "OS")

-- the result told again changes nothing
STUB.fire("LOOT_HISTORY_UPDATE_DROP", 601, 1); STUB.tick(10)
assert(#s.awards == 1)
-- the same item again to the same player: a second award; greed is OS
drop(601, 2, epic, "Fraktur", { { "Fraktur", 3, 40 }, { "Vuloo", 5 } })
STUB.tick(4)
assert(#s.awards == 2 and s.awards[2].id ~= a.id and NS.AwardKind(s, s.awards[2]) == "OS")
-- green, everyone passed: nothing
drop(601, 3, green, "Vuloo", { { "Vuloo", 0, 50 } })
drop(601, 4, blue, nil, { { "Vuloo", 5 }, { "Fraktur", 5 } }, true)
STUB.tick(90)
assert(#s.awards == 2)

-- the export and the Discord text
local text = NS.ExportText({ s })
assert(has(text, "A Fraktur 32235 " .. a.t .. " MS High Warlord Naj'entus") and has(text, "AX " .. a.id .. " 0 - Gruppenbeute: Bedarf 87"), text)

-- a secret choice waits for the end of the fight; never readable: the winner alone
STUB.secret[0.5] = true
drop(601, 5, blue, "Vuloo", { { "Vuloo", 0.5, 70 } })
STUB.tick(20)
assert(#s.awards == 2, "waits")
drops["601:5"].rollInfos[1].state = 0
STUB.tick(10)
assert(#s.awards == 3 and s.awards[3].note == "Gruppenbeute: Bedarf 70", tostring(s.awards[3] and s.awards[3].note))

-- deleted by an officer: gone for good, also after the next look and the next login
local id = s.awards[3].id
assert(NS.DeleteAward(s, id))
GR.Entries(s)[1].award = nil
STUB.fire("LOOT_HISTORY_UPDATE_DROP", 601, 5); STUB.tick(10)
GA.CatchUp()
assert(#s.awards == 2 and select(3, NS.FindAward(s, id)) == true, "the tombstone counts")

-- an officer makes it count: then it is an award as any other
NS.EditAward(s, a.id, { kind = "MS" })
assert(NS.PlusAward(a) and NS.PlusCount("Fraktur") == 1 and select(2, NS.AwardKind(s, a)) == false)
NS.EditAward(s, a.id, { kind = "-" })

-- the master looter over group loot wins for the raid: no award
local master = NS.GroupLoot and NS.GroupLoot.Master
if master then
    NS.GroupLoot.Master = function() return "Vuloo" end
    drop(601, 6, epic, "Vuloo", { { "Vuloo", 0, 99 }, { "Fraktur", 5 } })
    drop(601, 7, epic, "Chorf Eisenfaust", { { "Chorf Eisenfaust", 0, 99 } })
    STUB.tick(5)
    NS.GroupLoot.Master = master
    GA.CatchUp()
    assert(#s.awards == 3 and s.awards[3].name == "Chorf Eisenfaust", "only who is not the master looter: " .. #s.awards)
end

-- the hand-over list and the rounds leave group loot alone
local r = { done = true, item = 32235, ended = 0, winner = "Fraktur" }
assert(NS.RollNextWinner(r) == "Fraktur", "a round's winner still gets his")

-- switched off: nothing; on again: the next login fetches it
NS.Set("raidlog.groupAwards", false)
drop(601, 8, blue, "Fraktur", { { "Fraktur", 0, 11 } })
STUB.tick(10)
local n = #s.awards
assert(GA.CatchUp() == 0 and #s.awards == n)
NS.Set("raidlog.groupAwards", true)
assert(GA.CatchUp() == 1 and #s.awards == n + 1 and GA.CatchUp() == 0)

-- a raid an older version recorded: rolls without a quality, nobody handed anything out; one with awards stays as it is
local function old(id2, awards, start)
    local x = { id = id2, date = date("%Y-%m-%d", time()), zone = "Z", instanceID = 3052, start = start or time() - 5000, last = time(), members = {}, loot = {}, items = {},
        drops = {}, awards = awards, gone = {}, kills = {}, bench = {},
        rolls = { { item = 32235, t = time() - 100, done = true, win = "Fraktur", by = { Fraktur = { c = "N", r = 5 } } },
            { item = 30001, t = time() - 100, done = true, win = "Fraktur", by = {} }, { item = 30000, t = time() - 90, by = {} } } }
    table.insert(NS.Sessions(), 1, x)
    return x
end
local o1, o2, o3 = old("o1", {}), old("o2", { { id = "6b1f00001234", name = "X", item = 1, t = 1, kind = "MS", to = "player" } }), old("o3", {}, time() - 20 * 86400)
GA.CatchUp()
assert(#o1.awards == 1 and o1.awards[1].note == "Gruppenbeute: Bedarf 5" and #o2.awards == 1 and #o3.awards == 0, #o1.awards .. " " .. #o2.awards .. " " .. #o3.awards)
NS.SyncNote = note
print("group awards ok")
