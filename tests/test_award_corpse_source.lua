-- F-304: an award's source comes from the corpse (the NPC in its GUID, the target's name is often secret in a raid),
-- else the boss of this raid that drops the item, else the last kill; never a boss of another instance, never "?".
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local ONY = "Creature-0-21808-249-12114765-10184-DDC334E028"
local CHEST = "GameObject-0-21808-249-12114765-999999-DDC334E029"
local T0 = STUB.now

-- the Onyxia raid of 2026-12-13 as it was saved: the corpse "?", most awards "?", one guessed from Blackrock Spire
local s = { id = "x", date = "2026-12-13", start = T0 - 4000, last = T0, zone = "Onyxias Hort", instanceID = 249, members = {}, loot = {}, items = {}, gone = {},
    kills = { { enc = 1084, name = "Onyxia", ok = false, start = T0 - 3000, t = T0 - 2900, src = "enc" },
              { enc = 1084, name = "Onyxia", ok = true, start = T0 - 1000, t = T0 - 300, src = "enc" } },
    drops = { [ONY] = { src = "?", t = T0 - 290, items = { [13116] = 1, [17682] = 1, [18422] = 1, [279031] = 2 } } },
    awards = {} }
local function source(item, src, t) return NS.AwardSource(s, { item = item, src = src or "?", t = t or T0 - 200 }) end
for _, id in ipairs({ 18422, 279031, 13116, 17682 }) do assert(source(id) == "Onyxia", id .. " " .. source(id)) end
assert(source(17966) == "Onyxia" and source(10274) == "Onyxia", "a green item the recorder did not keep: the last kill")
assert(NS.ItemBoss(10248) == "General Drakkisath" and NS.ItemBoss(10248, 249, true) == nil, "only this raid's bosses on request")
assert(source(10248, "General Drakkisath") == "Onyxia", "a stored guess of another instance does not count")
assert(source(10248, "Ein Boss") == "Ein Boss", "a source somebody saw stays")
assert(source(1, "?", T0 - 2000) == "Onyxias Hort", "before every kill: the raid, not ?")
assert(source(1, "?", T0 + 900) == "Onyxias Hort", "long after the kill: the raid")
assert(NS.AwardBoss(s, { item = 1, src = "?", t = T0 + 900 }) == nil)

-- the names behind a GUID (without scanned names, as on an English client, the last kill stood in above)
STUB.scanNames = { L = { [NS.ScanById.Locale()] = { N = { [10184] = "Onyxia", [250070] = "Alter Finsterlauerer" } } } }
assert(NS.DropSource(s, ONY, s.drops[ONY]) == "Onyxia")
assert(NS.DropSource(s, "Creature-0-1-249-1-250070-AA", { src = "?", t = T0 - 290 }) == "Alter Finsterlauerer", "the corpse wins over the last kill")
assert(NS.DropSource(s, CHEST, { src = "?", t = T0 - 280 }) == "Onyxia", "a chest belongs to the boss killed before")
assert(NS.DropSource(s, CHEST, { src = "?", t = T0 - 2000 }) == nil)
assert(NS.DropSource(s, "?Onyxia") == "Onyxia" and NS.DropSource(s, nil) == nil)
s.kills[3] = { enc = 2, name = "Neu", ok = false, start = T0 - 250, t = T0 - 240, src = "enc" }
assert(NS.KillBefore(s, T0 - 260).name == "Onyxia" and NS.KillBefore(s, T0 - 200) == nil, "a new pull ends the hand-out of the last kill")

s.kills[3] = nil

local live = NS.Active()
live.instanceID = 249

-- recorded now without a readable target: the corpse is named at once, and so is the hand-out
local link = STUB.item(18422, "Head of Onyxia", 4)
STUB.loot = { { link = link, name = "Head of Onyxia", src = ONY } }
STUB.target, STUB.targetGUID = nil, nil
STUB.fire("LOOT_OPENED")
assert(live.drops[ONY].src == "Onyxia", live.drops[ONY].src)
assert(NS.LootSourceName(1) == "Onyxia", NS.LootSourceName(1))
local a = NS.AddAwardTo(live, { name = "Fraktur", item = 18422, kind = "SR" })
assert(a.src == "Onyxia", a.src)
-- a targeted raider is no source
STUB.target, STUB.targetGUID = "Fraktur", "Player-1-00000001"
assert(NS.LootSourceName(0) == "?", NS.LootSourceName(0))
print("award corpse source ok")
