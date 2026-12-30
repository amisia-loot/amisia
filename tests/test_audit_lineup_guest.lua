-- The calendar import (Raid/Lineup.lua LineupCalendar): an invited guest whose name is one letter off a guild member who is invited too stays a
-- guest, and the member's own answer counts; without an invite of the member the similar name is matched as before (part G).
STUB.guild = { { name = "Vuloo", rank = 2, class = "PRIEST" }, { name = "Anne", rank = 3, class = "PRIEST" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.Set("ui.view", "officer")
local ANNA, ANNE = { name = "Anna", class = "MAGE", code = "X" }, { name = "Anne", class = "PRIEST", code = "A" }
local function import(day, invites)
    local at = time() + day * 86400
    local night = NS.NightOf(at)
    NS.LineupCalendar({ id = day, at = at, night = night, title = "Molten Core" }, invites, true)
    local by = {}
    for _, e in ipairs(NS.LineupNight(night).list) do by[e.n] = e end
    return by, #NS.LineupNight(night).list
end
for day, invites in ipairs({ { ANNA, ANNE }, { ANNE, ANNA } }) do
    local by, n = import(day, invites)
    assert(n == 2 and by.Anna and by.Anne, "two people, two rows")
    assert(by.Anne.ks == "A" and not by.Anne.a, "Anne's own answer")
    assert(by.Anna.ks == "X" and by.Anna.x == "g" and by.Anna.c == "MAGE", "Anna is a guest")
end
local by, n = import(3, { ANNA })
assert(n == 1 and by.Anne and by.Anne.x == "l", "alone: likely the member")
