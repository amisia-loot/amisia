-- The SR window's raid loot (F-337): Onyxia's head is two items of one name, 18422 for the Horde's quest and
-- 18423 for the Alliance's, as is Nefarian's (19002, 19003). The list shows only the own faction's; with the
-- faction unknown both stay. A reservation of either still means the drop (TWINS, D-223).
local R = NS.SRRound

local function heads()
    local loot = R.Loot("onyxia")
    local n = { [18422] = 0, [18423] = 0 }
    for _, b in ipairs(loot.bosses) do
        for _, id in ipairs(b.items) do if n[id] then n[id] = n[id] + 1 end end
    end
    return n[18422], n[18423], loot.all[18422] == true, loot.all[18423] == true
end

STUB.faction = "Horde"
local h, a, inH, inA = heads()
assert(h == 1 and a == 0, "the Horde sees its own head once")
assert(inH and not inA, "and the search finds only that one")

STUB.faction = "Alliance"
h, a, inH, inA = heads()
assert(h == 0 and a == 1 and inA and not inH, "the Alliance sees its own, the list is built again for it")

STUB.faction = nil
h, a = heads()
assert(h == 1 and a == 1, "faction unknown: both stay")

STUB.faction = "Horde"
assert(NS.OtherSideHead(19003) and not NS.OtherSideHead(19002), "Nefarian's heads by the same rule")
assert(not NS.OtherSideHead(18705), "other items never")
assert(R.Allowed("onyxia", 18423), "a raider may still bring the other head as a link")
STUB.faction = "Alliance"
