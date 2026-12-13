--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- The loot council addon (ForeignCouncil.lua), the faults found on 2026-12-13: an old session's clock never answers
-- the next one; a reroll can be answered; finished messages of many raiders do not push out the lead's half one;
-- after the lead's /reload the answers still count.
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


-- a closed window, the session's end and a new session: only the answer goes out, no late TIMEOUT
send(VULO, "mldb", [[{ { ["|8"] = { ["|14"] = { ["|5"] = 2, { ["|15"] = "BiS" }, { ["|15"] = "Upgrade" } } }, ["|12"] = 40 } }]])
send(VULO, "lootTable", [[{ { { string = "32235" } } }]])
BUS.tick(5)
C(KIM, "AmisiaRollWindow:Hide()")
send(VULO, "session_end", "{}")
BUS.tick(10)
local from = #BUS.sent + 1
send(VULO, "lootTable", [[{ { { string = "32235" } } }]])
C(KIM, [[for _, row in ipairs(AmisiaRollWindow.rows) do if row.r then row.opts[1]:Click() end end]])
BUS.tick(60)
local answers = {}
for _, m in ipairs(decoded(KIM, from)) do if m[1] == "response" then answers[#answers + 1] = m[2][2].response end end
assert(#answers == 1 and answers[1] == 1, "one answer: " .. #answers)
-- without an answer the TIMEOUT still goes out
from = #BUS.sent + 1
send(VULO, "lootTable", [[{ { { string = "32235" } } }]])
BUS.tick(60)
answers = {}
for _, m in ipairs(decoded(KIM, from)) do if m[1] == "response" then answers[#answers + 1] = m[2][2].response end end
assert(#answers == 1 and answers[1] == "TIMEOUT", "no answer: TIMEOUT once, " .. #answers)

-- a reroll while the answered row still stands
send(VULO, "lootTable", [[{ { { string = "32235", isRoll = true } } }]])
C(KIM, [[AmisiaRollWindow.rows[1].ms:Click(); STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format("Kim Eisherz", 50, 1, 100))]])
BUS.tick(1)
from = #BUS.sent + 1
send(VULO, "reroll", [[{ { { string = "32235", session = 1, isRoll = true } } }]])
assert(C(KIM, "return AmisiaRollWindow.rows[1].ms:IsEnabled()") and C(KIM, "return #NS._rollWindow.rounds()") == 1, "the same row, open again")
C(KIM, [[AmisiaRollWindow.rows[1].ms:Click(); STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format("Kim Eisherz", 88, 1, 100))]])
BUS.tick(1)
local value
for _, m in ipairs(decoded(KIM, from)) do if m[1] == "roll" then value = m[2][2] end end
assert(value == 88, "the new roll goes out")
send(VULO, "session_end", "{}")
BUS.tick(60)
send(VULO, "lootTable", [[{ { { string = "32235" } } }]])
C(KIM, "AmisiaRollWindow.rows[1].pass:Click()")
BUS.tick(1)
send(VULO, "reroll", [[{ { { string = "32235", session = 1 } } }]])
assert(C(KIM, "return AmisiaRollWindow.rows[1].opts[1]:IsEnabled()"), "after a pass too")
send(VULO, "session_end", "{}")
BUS.tick(60)

-- the lead's table in parts between the finished messages of 21 others
assert(C(KIM, [[
    local roster = {}
    for _, x in ipairs(STUB.roster) do roster[#roster + 1] = x end
    for i = 1, 24 do roster[#roster + 1] = { name = "Raider" .. string.char(64 + i), class = "MAGE" } end
    STUB.roster = roster
    STUB.fire("GROUP_ROSTER_UPDATE")
    local big = {}
    for i = 1, 6 do big[i] = { string = "32235::::::::70:::::", isRoll = true } end
    local parts, one = NS.Wire.PackAce("lootTable", { big }), NS.Wire.PackAce("lootAck", { 0, 0, {} })
    local function msg(t, s) STUB.fire("CHAT_MSG_ADDON", "RCLC", t, "RAID", s) end
    for i = 1, 21 do msg(one[1], "Raider" .. string.char(64 + i)) end
    for i = 1, #parts do
        msg(parts[i], "Vulo Sturmwind")
        if i == 1 then msg(one[1], "RaiderW") end
    end
    local n = 0
    for _, r in ipairs(NS._rollWindow.rounds()) do if not r.done then n = n + 1 end end
    return #parts >= 2 and n]]) == 3, "the lead's items open")

-- the lead's /reload in a running round: a raider's roll through the other addon still counts
C(KIM, "if AmisiaRollWindow then AmisiaRollWindow:Hide() end")
assert(C(VULO, ("return NS.StartRoll(%q, 60) == true"):format(LINK)))
BUS.tick(2)
C(VULO, [[STUB.fire("PLAYER_LOGOUT")]])
BUS.reload(VULO)
C(VULO, [[STUB.item(32235, "Cursed Vision of Sargeras", 4)
    STUB.rankFlags = { [1] = { [22] = true } }
    STUB.officer = true
    STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 2, 1, 1
    STUB.instance = { name = "Naxxramas", type = "raid", id = 533 }
    STUB.fire("GUILD_ROSTER_UPDATE")
    STUB.fire("PLAYER_LOGIN")
    STUB.fire("PLAYER_ENTERING_WORLD", false, true)
    STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(3)
assert(C(VULO, "return NS.CurrentRoll() ~= nil and not NS.CurrentRoll().done"), "the round goes on")
send(PUG, "roll", [[{ "Pug", 77, { 1 } }]])
assert(C(VULO, "return NS.CurrentRoll().rolls.Pug ~= nil"), "Pug's roll counts after the reload")
