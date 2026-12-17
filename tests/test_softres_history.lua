--[[clients Vulo_Sturmwind Pug]]
-- The old raids (F-318, spec 2026-12-17-alte-raids): a raider's copy of a round goes to "Alte Raids" once the round is
-- over and he left the group (after two minutes), nothing reads it then; a list that never was in a raid stays; ten at
-- most; the same round once.
local VULO, PUG = "Vulo Sturmwind", "Pug"
local A = 900001
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

BUS.setRaid({ VULO, PUG })
BUS.setGuild({ { name = VULO, rank = 1 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Pug"
        if not STUB.officer then NS.Set("ui.view", "raider"); STUB.inGuild = false end
        STUB.leader = STUB.player == "Vulo Sturmwind"
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        STUB.item(900001, "Item 900001", 4)
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(30)

-- a round: Pug reserves, the round ends, Pug's copy stays while he is in the group
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
C(PUG, ("NS.SRRound.Request('+', %d)"):format(A))
BUS.tick(10)
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == PUG, "the live list")
C(VULO, "NS.SRRound.Finish()")
BUS.tick(40)
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == PUG, "in the group the list stays")
assert(C(PUG, "#NS.SoftResHistory()") == 0)

-- Pug leaves the group: two minutes later the list is an old raid
BUS.setRaid({ VULO })
C(PUG, [[STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(60)
assert(C(PUG, "AmisiaDB.softres ~= nil"), "not at once")
BUS.tick(100)
assert(C(PUG, "AmisiaDB.softres") == nil, "the list went")
assert(C(PUG, ("return #NS.ReservedBy(%d)"):format(A)) == 0, "nothing reads it any more")
assert(C(PUG, "local h = NS.SoftResHistory()[1]; return h and h.count == 1 and h.from == 'Vulo Sturmwind' and h.raid") ~= nil,
    "an old raid with its raid and host")

-- the page: "Alte Raids" shows it; a raider has no "Laden"
C(PUG, [[NS.ShowPage("softres"); NS.ShowSoftRes("old"); NS.Refresh()]])
assert(C(PUG, [[local r = NS.PageFrame("softres").list.rows[1]; return r.item.kind == "oldhead" and not r.load:IsShown()]]),
    "the head row, no Laden for a raider")
assert(has(C(PUG, [[return NS.PageFrame("softres").list.rows[2].item.text]]), PUG), "who reserved it")

-- the same round kept again (joined once more) stands once
C(PUG, [[local e = NS.SoftResHistory()[1]; AmisiaDB.softres = e.list; NS.SoftResArchive()]])
assert(C(PUG, "#NS.SoftResHistory()") == 1, "the same round once")

-- a list imported alone, never in a raid, stays
BUS.setRaid({})
C(VULO, [[STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(5)
C(VULO, [[NS.ClearSoftRes()
    AmisiaDB.softres = { version = 3, date = date("%Y-%m-%d"), byItem = { [900001] = { "Kim Eisherz" } }, times = {}, renamed = {},
        reminded = {}, raw = "", count = 1, src = "lines", notes = {}, classes = {}, plus = {}, hard = {}, at = NS.ServerTime() }
    NS.MigrateSoftRes(AmisiaDB)]])
BUS.tick(200)
assert(C(VULO, "AmisiaDB.softres ~= nil and #NS.SoftResHistory() == 0"), "a list before the raid stays")

-- ten at most
C(PUG, [[for i = 1, 12 do
    AmisiaDB.softres = { version = 3, date = "2026-12-01", byItem = {}, times = {}, renamed = {}, reminded = {}, raw = "",
        count = i, notes = {}, classes = {}, plus = {}, hard = {}, at = 1000 + i }
    NS.SoftResArchive()
end]])
assert(C(PUG, "#NS.SoftResHistory()") == 10 and C(PUG, "NS.SoftResHistory()[1].count") == 12, "the newest ten")
