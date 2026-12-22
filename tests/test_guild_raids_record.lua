-- F-357: another raid group of the same night in the same instance is a raid of its own; the same group after a break continues the old one.
_G.UnitIsGroupLeader = function(u) return u == "raid1" or u == "player" end
local function group(names)
    STUB.roster = {}
    for i, n in ipairs(names) do STUB.roster[i] = { name = n, class = "MAGE" } end
    STUB.fire("GROUP_ROSTER_UPDATE")
end
local A = { "Vuloo", "Anna Berg", "Bob Berg", "Cleo Berg", "Dora Berg", "Emil Berg" }
local B = { "Vuloo", "Fritz Tal", "Gerd Tal", "Hans Tal", "Ines Tal", "Emil Berg" }
group(A)
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local first = NS.Active()
assert(first and NS.MemberCount(first) == 6 and first.lead ~= nil, "recorded, with the leader")
local function leave()
    local inst = STUB.instance
    STUB.instance = { name = "Durotar", type = "none", id = 0 }
    STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
    assert(NS.Active() == nil)
    STUB.tick(600)
    return inst
end
local inst = leave()
STUB.instance = inst
group({ "Vuloo", "Anna Berg", "Bob Berg", "Cleo Berg", "Neu Tal", "Noch Tal" })
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
assert(NS.Active() == first, "four of six again: the same raid goes on")
inst = leave()
STUB.instance = inst
group(B)
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
assert(NS.Active() ~= first and NS.Active().instanceID == first.instanceID and NS.Active().date == first.date, "another group: another raid")
STUB.guild = { { name = "Vuloo", rank = 1, self = true } }; STUB.rankFlags = { [1] = { [22] = true } }
STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(12); NS.GuildMember("Vuloo")
local second = NS.Active()
NS.AddAwardTo(first, { name = "Anna Berg", item = 32235, kind = "MS" })
assert(NS.GuildRaids.Number(first) == nil, "one finished raid with awards: no number")
NS.AddAwardTo(second, { name = "Fritz Tal", item = 32235, kind = "MS" })
leave()
NS.Fire("DATA_CHANGED")
assert(NS.GuildRaids.Number(first) == 1 and NS.GuildRaids.Number(second) == 2, "numbered by their start")
