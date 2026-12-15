-- F-283: an award without a known source takes the boss that drops the item (the gear data's raid and
-- dungeon sources); an award of the sync keeps its own; the page shows the boss for an old "?",
-- the raid where none is known (F-304).
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = NS.Active()
assert(s, "recording")
s.instanceID = 2981

-- the lookup: one boss, the instance first, nothing for an item without a boss
assert(NS.ItemBoss(278215, 2981) == "Bandalar, Summit Guardian", tostring(NS.ItemBoss(278215, 2981)))
assert(NS.ItemBoss(278426) == "Old Gloomlurker", tostring(NS.ItemBoss(278426)))
assert(NS.ItemBoss(279486, 2981) == "Ancient of Decay", tostring(NS.ItemBoss(279486, 2981)))
assert(NS.ItemBoss(278215, 999999) == "Bandalar, Summit Guardian", "another instance falls back to every source")
assert(NS.ItemBoss(nil) == nil and NS.ItemBoss("x") == nil and NS.ItemBoss(1) == nil)

-- a new award without a source takes the boss; a known source stays; the sync's award keeps "?"
local a = NS.AddAwardTo(s, { name = "Fraktur", item = 278215, kind = "MS" })
assert(a.src == "Bandalar, Summit Guardian", a.src)
local b = NS.AddAwardTo(s, { name = "Fraktur", item = 278426, kind = "MS", src = "Ein Boss" })
assert(b.src == "Ein Boss", b.src)
local c = NS.AddAwardTo(s, { id = "0123456789ab", name = "Vuloo", item = 278417, kind = "OS", src = "?" })
assert(c.src == "?", "an award with its id (the sync) keeps its source")
local d = NS.AddAwardTo(s, { name = "Vuloo", item = 1, kind = "OS" })
assert(d.src == "?", "no boss known: ?")

-- shown: the own source, else the boss for "?"
assert(NS.AwardSource(s, b) == "Ein Boss")
assert(NS.AwardSource(s, c) == "Old Gloomlurker", NS.AwardSource(s, c))
assert(NS.AwardSource(s, d) == s.zone and NS.AwardSource(s, nil) == s.zone, "no boss known: the raid (F-304)")
print("award boss source ok")
