-- Audit 2026-12-30: the recording ends after the recorder left the instance. Who stands where he comes out was never in the raid: no member,
-- no late mark, no points.
STUB.roster = { { name = "Vuloo", class = "PRIEST", zone = "Black Temple" }, { name = "Fraktur", class = "SHAMAN", zone = "Black Temple" },
    { name = "Draussen", class = "MAGE", zone = "Shadowmoon Valley" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(3)
local s = assert(NS.Active(), "recording")
assert(s.members.Fraktur and not s.members.Draussen and s.outside.Draussen, "the one outside is no member")
STUB.instance = { name = "Shadowmoon Valley", type = "none", id = 530 }
STUB.roster[1].zone = "Shadowmoon Valley"
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(3)
assert(not NS.Active(), "stopped")
assert(not s.members.Draussen and not s.outside.Fraktur, "leaving changes nobody")

-- switched off inside, the last snapshot still counts
STUB.instance = { name = "Black Temple", type = "raid", id = 564 }
STUB.roster[1].zone = "Black Temple"
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(3)
s = assert(NS.Active(), "recording again")
STUB.roster[3].zone = "Black Temple"
NS.Set("record.enabled", false)
assert(not NS.Active() and s.members.Draussen, "he came in just before")
