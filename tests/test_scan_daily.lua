-- The daily check of the item values (F-359, D-266, Collect/ScanDaily.lua): only lines that differ from the marker's
-- hashes are kept; it waits in combat, in an instance and beside another scan; once a day; expert mode, German client,
-- switchable; the clean-up hands it the marker before letting it go; silent unless something changed.
local SD = NS.ScanDaily
assert(SD, "the check loads")
local function has(part)
    for _, m in ipairs(STUB.messages) do if m:find(part, 1, true) then return true end end
    return false
end
local OUT, IN = { name = "Elwynn", type = "none", id = 0 }, { name = "Deadmines", type = "party", id = 36 }
STUB.instance = OUT
NS.Set("ui.expert", true)

local function b36(n)
    local d, out = "0123456789abcdefghijklmnopqrstuvwxyz", ""
    repeat out = d:sub(n % 36 + 1, n % 36 + 1) .. out; n = math.floor(n / 36) until n == 0
    return out
end
local function marker(lines)
    local ids, out, before = {}, {}, 0
    for id in pairs(lines) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do out[#out + 1] = b36(id - before) .. "." .. b36(NS.ScanTrimHash(lines[id])); before = id end
    return { built = "test", I = table.concat(out, ","), S = "", C = "", cmax = 0 }
end

-- five items: 700 as the archive has it, 701 changed, 702 unknown to the archive, 703 without its stats yet, 704 never answers
for id = 700, 703 do
    STUB.item(id, "Teil " .. id, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.stats = "INVTYPE_HEAD", 4, 4, { ITEM_MOD_STRENGTH_SHORT = id }
end
local stats = C_Item.GetItemStats
C_Item.GetItemStats = function(link) if tostring(link):find("703") then return nil end return stats(link) end
NS.GearScanIDs = function() return { 700, 701, 702, 703, 704 } end
rawset(NS, "GEAR", NS.GEAR or { I = {}, S = {} })
local LINES = { [699] = "x", [700] = NS.ScanItemLine(700), [701] = "Teil 701 alt", [703] = "Teil 703 voll", [900] = "y" }
assert(LINES[700] and LINES[700]:find("STRENGTH_SHORT=700", 1, true), LINES[700])
local function fresh(daily)
    AmisiaDB.scan = { items = {}, retry = {}, count = 0, daily = daily }
    NS.SCAN_DONE = marker(LINES)
    STUB.messages, STUB.requested = {}, {}
end
local function answer() for id = 700, 703 do STUB.fire("ITEM_DATA_LOAD_RESULT", id, true) end end

---------------------------------------------------------------------------
-- a run: the changed and the new line are kept, nothing else, one chat line
---------------------------------------------------------------------------
fresh()
assert(SD.Due() and SD.Start(false) and SD.Running())
STUB.tick(1)
assert(#STUB.requested == 5, "asked once each: " .. #STUB.requested)
answer()
local s = AmisiaDB.scan
assert(s.items[700] == nil, "as the archive has it: not kept")
assert(s.items[701] and s.items[702] and s.count == 2, STUB.dump(s.items))
assert(s.items[703] == nil, "without its stats a line only looks changed")
assert(SD.Running() and #STUB.messages == 0, "704 still waits, silently")
STUB.tick(20)
assert(not SD.Running() and s.items[704] == nil and #s.retry == 0, "an item without an answer goes to no list")
assert(s.daily.changed == 2 and s.daily.n == 5 and s.daily.build == NS.ScanById.Build(), STUB.dump(s.daily))
assert(#STUB.messages == 1 and has("2 Items sind neu oder geändert"), STUB.messages[1])
assert(s.done == nil and s.gear == nil, "the scans of the tools page know nothing of it")
assert(SD.Status():find("2 neu oder geändert", 1, true), SD.Status())

-- once a day: not again, by hand yes; what an earlier run noted is no news
STUB.messages = {}
assert(not SD.Due() and SD.Start(false) == nil)
NS.ScanCommand("prüfen")
assert(SD.Running() and has("Item-Werte werden im Hintergrund geprüft (5 Items)"), STUB.messages[1])
STUB.tick(1); answer(); STUB.tick(20)
assert(s.daily.changed == 0 and has("nichts hat sich geändert") and s.count == 2)
s.daily.at = time() - SD.EVERY
assert(SD.Due(), "the next day")
s.daily.at, s.daily.build = time(), "1.60.1.1"
assert(SD.Due(), "another client build")

---------------------------------------------------------------------------
-- it waits: combat, an instance, another scan (which starts at once); /amisia scan stop ends it
---------------------------------------------------------------------------
fresh()
STUB.instance = IN
assert(SD.Start(false))
STUB.tick(5)
assert(#STUB.requested == 0, "nothing in an instance")
STUB.instance = OUT
local combat = InCombatLockdown
_G.InCombatLockdown = function() return true end
STUB.tick(5)
assert(#STUB.requested == 0, "nothing in combat")
_G.InCombatLockdown = combat
assert(NS.ScanStart(1, 50) and NS.ScanRunning(), "a scan by hand is not refused")
STUB.tick(1)
local mine = 0
for _, id in ipairs(STUB.requested) do if id >= 700 then mine = mine + 1 end end
assert(mine == 0 and SD.Running(), "the check waits beside it")
NS.ScanCommand("stop")
assert(not SD.Running() and not NS.ScanRunning() and AmisiaDB.scan.daily == nil, "stopped: the next login tries again")

---------------------------------------------------------------------------
-- who gets it: the setting, expert mode, the German client
---------------------------------------------------------------------------
fresh()
assert(NS.Get("tools.scanDaily") == true)
NS.Set("tools.scanDaily", false)
assert(SD.Start(false) == nil and not SD.Running())
NS.Set("tools.scanDaily", true)
NS.Set("ui.expert", false)
assert(SD.Start(false) == nil and not SD.Running())
NS.Set("ui.expert", true)
STUB.locale = "enUS"
assert(SD.Start(false) == nil)
local ok, why = SD.Start(true)
assert(ok == nil and why == "Die Nachprüfung geht nur im deutschen Client.", tostring(why))
STUB.locale = "deDE"

---------------------------------------------------------------------------
-- the clean-up at login lets the marker go: the check still has its hashes
---------------------------------------------------------------------------
fresh()
AmisiaDB.scan.items[700] = LINES[700]
assert(NS.ScanTrimNow() and not NS.HasData("SCAN_DONE") and AmisiaDB.scan.items[700] == nil)
assert(SD.Start(false), "the marker was kept for it")
STUB.tick(1); answer(); STUB.tick(20)
assert(AmisiaDB.scan.items[700] == nil and AmisiaDB.scan.daily.changed == 2, STUB.dump(AmisiaDB.scan))
STUB.messages = {}
NS.ScanCommand("check")
assert(not SD.Running() and has("Erst /reload"), "the marker is gone now")

-- at login: a while after the clean-up, by itself
fresh()
STUB.fire("PLAYER_LOGIN")
STUB.tick(SD.DELAY - 5)
assert(not SD.Running())
STUB.tick(10)
assert(SD.Running(), "starts by itself")
SD.Stop()
C_Item.GetItemStats = stats
print("scan daily ok")
