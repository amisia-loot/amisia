-- The caches of the performance pass (2.35.0): the version list sorts a short chat name
-- into the raid by its first name and keeps two of one first name apart; the lineup's people are built
-- once per frame.
STUB.roster = { { name = "Vulo Sturmwind", class = "WARRIOR" }, { name = "Mira Eisherz", class = "MAGE" },
                { name = "Mira Stein", class = "PRIEST" } }
NS.Set("ui.view", "officer")
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local DB = AmisiaDB
-- the version list: "Vulo" is the raid's Vulo Sturmwind, "Mira" is two people: guild
DB.sync = DB.sync or {}
DB.sync.seen = { Vulo = { v = "2.30.0", flags = "", at = 1 }, Mira = { v = "2.30.0", flags = "", at = 2 },
                 ["Mira Stein"] = { v = "2.30.0", flags = "", at = 3 }, ["Kim Fern"] = { v = "2.30.0", flags = "", at = 4 } }
local where = {}
for _, e in ipairs(NS.VersionSeen()) do where[e.name] = e.where end
assert(where.Vulo == "raid" and where["Mira Stein"] == "raid", "by first name and exactly")
assert(where.Mira == "guild" and where["Kim Fern"] == "guild", "two Miras: no one; not in the group: guild")

-- the lineup's people: one build per frame
if NS.LineupPeople then
    local a = NS.LineupPeople()
    assert(NS.LineupPeople() == a, "the same frame: kept")
    STUB.tick(0.1)
    assert(NS.LineupPeople() ~= a, "the next frame: built again")
end
