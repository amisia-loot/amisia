--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- The other roll addon (ForeignRoll.lua), the faults found on 2026-12-13: a stop while the item of the start still
-- loads opens no window afterwards; an award taken back with "Rückgängig" leaves the raiders' list too.
local VULO, KIM, PUG = "Vulo Sturmwind", "Kim Eisherz", "Pug"
local LINK = "|cffa335ee|Hitem:32235::::::::70:::::|h[Cursed Vision of Sargeras]|h|r"
local PREFIX = "GargulComm2"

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

-- the messages a sender put on the prefix since index from, joined and unpacked in Kim's runtime
local function decoded(sender, from)
    local out = {}
    local parts = {}
    for i = from or 1, #BUS.sent do
        local m = BUS.sent[i]
        if m.prefix == PREFIX and m.sender == sender then parts[#parts + 1] = m.text end
    end
    for _, text in ipairs(parts) do
        -- binary text crosses the runtimes as hex
        local hex = text:gsub(".", function(c) return ("%02x"):format(c:byte()) end)
        local msg = C(KIM, ([[STUB.join = STUB.join or {}
            local text = (%q):gsub("%%x%%x", function(x) return string.char(tonumber(x, 16)) end)
            local whole = NS.Wire.Join(STUB.join, text)
            return whole and NS.Wire.UnpackSerial(whole) or nil]]):format(hex))
        if msg then out[#out + 1] = msg end
    end
    return out
end

local function send(sender, tbl)
    C(sender, ([[NS.CommForeign(%q, true)
        NS.CommSendForeign(%q, NS.Wire.PackSerial(%s), "RAID")]]):format(PREFIX, PREFIX, tbl))
    BUS.tick(0.5)
end
C(KIM, "STUB.realInfo = NS.ItemInfo; NS.ItemInfo = function() end")
send(VULO, [[{ a = 10, b = { item = "item:32235", time = 30, SupportedRolls = { { "MS", 1, 100, 2, false, false } } } }]])
send(VULO, "{ a = 11 }")
BUS.tick(1)
C(KIM, "NS.ItemInfo = STUB.realInfo")
BUS.tick(2)
assert(C(KIM, "return #NS._rollWindow.rounds()") == 0, "the round is over already")

C(VULO, ("return NS.StartRoll(%q, 5) == true"):format(LINK))
BUS.tick(8)
assert(C(VULO, [[local a = NS.AddAwardTo(NS.Active(), { name = "Pug", item = 32235, kind = "MS", t = time() }) return a and a.id]]))
BUS.tick(2)
local from = #BUS.sent + 1
assert(C(VULO, "return NS.UndoAward()"))
BUS.tick(2)
local op
for _, m in ipairs(decoded(VULO, from)) do if m.a == 35 then op = m.b[1].op end end
assert(op == 3, "the undo takes the award back over there: " .. tostring(op))
