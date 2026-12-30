--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- The loot council addon over its addon messages (F-281, D-209, ForeignCouncil.lua). As the lead (master
-- looter): a roll round goes out as mldb (marked Amisia) + lootTable (isRoll), its end as session_end, an award as
-- history; a raider's roll and pass come back into the round. As a raider: the lead's mldb (short keys too) and
-- lootTable become rows with its buttons, a click answers "response", awarded shows the winner, session_end ends
-- the rest; a table from a non-lead or from an Amisia lead opens nothing.
local VULO, KIM, PUG = "Vulo Sturmwind", "Kim Eisherz", "Pug"
local LINK = "|cffa335ee|Hitem:32235::::::::70:::::|h[Cursed Vision of Sargeras]|h|r"
local PREFIX = "RCLC"

BUS.setRaid({ VULO, KIM, PUG })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 4 } })
for i, name in ipairs(CLIENTS) do
    C(name, ([[STUB.item(32235, "Cursed Vision of Sargeras", 4)
        STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 2, 1, %d
        STUB.instance = { name = "Naxxramas", type = "raid", id = 533 }
        if STUB.player == "Pug" then STUB.inGuild = false end
        RandomRoll = function(lo, hi) STUB.lastRoll = { lo, hi } end
        STUB.fire("GUILD_ROSTER_UPDATE")
        STUB.fire("PLAYER_LOGIN")
        STUB.fire("PLAYER_ENTERING_WORLD")
        STUB.fire("GROUP_ROSTER_UPDATE")]]):format(i))
end
BUS.tick(30)
assert(C(VULO, "NS.IsLootLead()") == true)

local function hex(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end
-- the messages sender put on the prefix since index from: { { command, data } }, decoded in Pug's runtime
local function decoded(sender, from)
    local out = {}
    for i = from or 1, #BUS.sent do
        local m = BUS.sent[i]
        if m.prefix == PREFIX and m.sender == sender then
            local cmd, data = C(PUG, ([[STUB.joins = STUB.joins or {}
                STUB.joins[%q] = STUB.joins[%q] or {}
                local text = (%q):gsub("%%x%%x", function(x) return string.char(tonumber(x, 16)) end)
                local whole = NS.Wire.Join(STUB.joins[%q], text)
                if not whole then return nil end
                return NS.Wire.UnpackAce(whole)]]):format(sender, sender, hex(m.text), sender))
            if cmd then out[#out + 1] = { cmd, data } end
        end
    end
    return out
end
-- sender sends a message of the other addon on the group channel
local function send(sender, cmd, data)
    C(sender, ([[NS.CommForeign(%q, true)
        NS.CommSendForeign(%q, NS.Wire.PackAce(%q, %s), "RAID")]]):format(PREFIX, PREFIX, cmd, data))
    BUS.tick(0.5)
end

---------------------------------------------------------------------------
-- the lead: an own roll round
---------------------------------------------------------------------------
local from = #BUS.sent + 1
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(1)
local msgs = decoded(VULO, from)
assert(#msgs == 2 and msgs[1][1] == "mldb" and msgs[2][1] == "lootTable", "mldb, then the table")
local mldb = msgs[1][2][1]
assert(mldb.timeout == 20 and mldb.autoGroupLoot == false and mldb.amisia == true, "timeout, no group-loot passing, the mark")
local entry = msgs[2][2][1][1]
assert(entry.string == "32235::::::::70" and entry.isRoll == true, "the item as a roll")
assert(C(KIM, "return #NS._rollWindow.rounds()") == 1, "Kim: only the Amisia row")
-- Pug (the other addon only) rolls and reports it; Kim passes through the other addon
send(PUG, "roll", [[{ "Pug", 77, { 1 } }]])
send(KIM, "response", [[{ 1, { response = "PASS" } }]])
local r = C(VULO, [[local r = NS.CurrentRoll()
    return { pug = r.rolls.Pug and r.rolls.Pug.value, kind = r.rolls.Pug and r.rolls.Pug.kind, kim = r.passed["Kim Eisherz"] }]])
assert(r.pug == 77 and r.kind == "MS" and r.kim == true, "the roll and the pass are in the round")
-- "-" is a pass from the other addon's roll window
send(PUG, "roll", [[{ "Pug", "-", { 1 } }]])
assert(C(VULO, [[return NS.CurrentRoll().passed["Pug"] == true]]), "a pass")
-- a roll outside 1-100 counts nothing
send(KIM, "roll", [[{ "Kim Eisherz", 101, { 1 } }]])
assert(C(VULO, [[return NS.CurrentRoll().rolls["Kim Eisherz"] == nil]]), "101 does not count")
from = #BUS.sent + 1
C(VULO, "NS.StopRoll()")
BUS.tick(1)
msgs = decoded(VULO, from)
assert(#msgs == 1 and msgs[1][1] == "session_end", "the end")
from = #BUS.sent + 1
C(VULO, [[NS.CouncilAwarded({ id = "0123456789ab", name = "Pug", item = 32235, to = "player", kind = "MS" })]])
BUS.tick(1)
msgs = decoded(VULO, from)
assert(#msgs == 1 and msgs[1][1] == "history" and msgs[1][2][1] == PUG and msgs[1][2][2].lootWon == LINK, "the history entry")
BUS.tick(25)

---------------------------------------------------------------------------
-- a raider: the other addon's lead (as that addon sends it, short keys)
---------------------------------------------------------------------------
send(VULO, "mldb", [[{ { ["|8"] = { ["|14"] = { ["|5"] = 2, { ["|15"] = "BiS" }, { ["|15"] = "Upgrade" } } }, ["|12"] = 40 } }]])
from = #BUS.sent + 1
send(VULO, "lootTable", [[{ { { string = "32235" }, { string = "32235", isRoll = true } } }]])
local rows = C(KIM, [[local out = {}
    for _, r in ipairs(NS._rollWindow.rounds()) do
        out[#out + 1] = { key = r.key, art = r.art, o1 = r.options and r.options[1], o2 = r.options and r.options[2],
                          roll = r.ranges and r.ranges.MS.label, secs = r.secs, addon = r.foreignAddon }
    end
    return out]])
assert(#rows == 2, "two rows")
local byKey = {}
for _, x in ipairs(rows) do byKey[x.key:match("(%d+)$")] = x end
assert(byKey["1"].art == "C" and byKey["1"].o1 == "BiS" and byKey["1"].o2 == "Upgrade" and byKey["1"].secs == 40, "session 1: its buttons")
assert(byKey["2"].roll and byKey["2"].addon == "rclc", "session 2: a roll")
msgs = decoded(KIM, from)
assert(msgs[1] and msgs[1][1] == "lootAck", "Kim acknowledges the table")
-- Kim answers session 1 with "BiS" (the buttons rest a moment after the second row came, F-425)
BUS.tick(0.6)
from = #BUS.sent + 1
C(KIM, [[for i, row in ipairs(AmisiaRollWindow.rows) do
    if row.r and row.r.key and row.r.key:match(":1$") then row.opts[1]:Click() end
end]])
BUS.tick(0.5)
msgs = decoded(KIM, from)
assert(#msgs == 1 and msgs[1][1] == "response" and msgs[1][2][1] == 1 and msgs[1][2][2].response == 1, "response 1 to session 1")
-- the award of session 1, then the end
send(VULO, "awarded", [[{ 1, "Kim Eisherz" }]])
assert(C(KIM, [[for _, r in ipairs(NS._rollWindow.rounds()) do
    if r.key:match(":1$") then return r.result end
end]]):find("Kim Eisherz", 1, true), "the winner shows")
send(VULO, "session_end", "{}")
assert(C(KIM, [[for _, r in ipairs(NS._rollWindow.rounds()) do
    if r.key:match(":2$") then return r.done end
end]]) == true, "the session's other row ended")

-- a table from someone who is not the lead opens nothing
BUS.tick(10)
send(PUG, "lootTable", [[{ { { string = "32235" } } }]])
assert(C(KIM, [[local n = 0
    for _, r in ipairs(NS._rollWindow.rounds()) do if not r.done then n = n + 1 end end
    return n]]) == 0, "a raider's table opens nothing")
