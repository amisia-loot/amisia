-- The collectors' records (audit 2026-12-30): no player name as the source of a chest or merchant, a vendor record that can
-- always be read back, and an NPC scan that loses no id at a /reload.
STUB.instance = { name = "Stratholme", type = "party", id = 329 }
local realName, realGUID, realIsPlayer = UnitName, UnitGUID, _G.UnitIsPlayer
local isPlayer = true
_G.UnitName = function(u) if u == "target" then return "Fremder", "Raider" end return realName(u) end
_G.UnitGUID = function(u)
    if u == "target" then return isPlayer and "Player-1-0000ABCD" or "Creature-0-1-1-1-22917-1" end
    if u == "npc" then return nil end
    return realGUID(u)
end
_G.UnitIsPlayer = function(u) return u == "target" and isPlayer end
local function sources(id) return AmisiaDB.scan.sources and AmisiaDB.scan.sources[id] end

-- a chest, whoever is the target: the item, no source
local chest = "GameObject-0-3110-329-47-176944-00002E7CF2"
for i, who in ipairs({ true, false }) do
    isPlayer = who
    STUB.loot = { { link = STUB.item(400 + i, "Chest Thing", 3), name = "Chest Thing", src = chest } }
    STUB.fire("LOOT_OPENED")
    assert(AmisiaDB.scan.items[400 + i] and not sources(400 + i), tostring(sources(400 + i) and sources(400 + i)[1]))
end
-- no source from the client: the target when it is a creature, never a player
local realSource = GetLootSourceInfo
_G.GetLootSourceInfo = function() return nil end
isPlayer = true
STUB.loot = { { link = STUB.item(403, "Loot", 3), name = "Loot" } }
STUB.fire("LOOT_OPENED")
assert(AmisiaDB.scan.items[403] and not sources(403))
isPlayer = false
STUB.loot = { { link = STUB.item(404, "Loot", 3), name = "Loot" } }
STUB.fire("LOOT_OPENED")
assert(sources(404)[1] == "Drop: Fremder @Stratholme #party:329", sources(404)[1])
_G.GetLootSourceInfo = realSource
-- a merchant without a name while a player is the target
isPlayer = true
_G.GetMerchantNumItems = function() return 1 end
_G.GetMerchantItemLink = function() return STUB.item(405, "Sold", 1) end
_G.UnitName = function(u) if u == "target" then return "Fremder" end if u == "npc" then return nil end return realName(u) end
STUB.fire("MERCHANT_SHOW")
assert(sources(405)[1]:find("^Haendler: %? ?@?") and not sources(405)[1]:find("Fremder", 1, true), sources(405)[1])
_G.UnitName, _G.UnitGUID, _G.UnitIsPlayer = realName, realGUID, realIsPlayer

-- a vendor with more goods than one record holds: the lowest ids stay, and it reads back
local function rec(from, n)
    local items = {}
    for i = 1, n do items[from + i] = { price = 123456, flags = "", rep = "6@Die Expedition des Cenarius" } end
    return NS.CollectFormat("s", { day = NS.DropsToday(), pos = "1454:4771:4692", items = items, name = "Fedryen Flinkspeer" })
end
local function check(id)
    local s = AmisiaDB.collect.s[id]
    local r = NS.CollectParse("s", s)
    assert(#s <= NS.COLLECT_LIMITS.maxLen and r and NS.CollectFormat("s", r) == s, #s .. " characters")
    return NS.SortedKeys(r.items)
end
assert(NS.CollectPut("s", 77, rec(20000, 24)) == "new" and #check(77) == 24)
assert(NS.CollectPut("s", 77, rec(30000, 24)) == "merged")
local ids = check(77)
assert(#ids > 40 and #ids < 48 and ids[1] == 20001 and ids[24] == 20024 and ids[25] == 30001, #ids .. " items")
assert(NS.CollectPut("s", 77, rec(30000, 24)) == "same", "and the merge comes to rest")
assert(NS.CollectPut("s", 78, rec(40000, 48), "own") == "new" and check(78)[1] == 40001)
NS.CollectMigrate(AmisiaDB)
assert(AmisiaDB.collect.s[77] and AmisiaDB.collect.s[78], "both are there after a reload")

-- /reload while an NPC waits for its second ask: the next start asks from there
local SB, NP = NS.ScanById, NS.NpcScan
STUB.instance = { name = "Elwynn", type = "none", id = 0 }
rawset(NS, "SCAN_LISTS", { Q = "", NA = "a,a,a,a,a,a,a,a,a,a", NB = { { 1000, 1019 } } })
SB.Reset()
local silent = { [40] = true, [1002] = true }
C_TooltipInfo.GetHyperlink = function(link)
    local id = tonumber(link:match("%-(%d+)%-0000000000$"))
    if silent[id] then return { lines = {} } end
    return { lines = { { leftText = "Npc " .. id }, { leftText = "Stufe 60" } } }
end
assert(NP.Start())
STUB.tick(0.9)
local q = AmisiaDB.scan.npcs
assert(q.a == 5 and not q.list[40], "a: " .. q.a)
STUB.fire("PLAYER_LOGOUT")
assert(q.a == 4 and q.empty == "", "a: " .. q.a)
