--[[clients Vulo_Sturmwind Kim_Eisherz Anna_Falk]]
-- The SR round's host whispers the list to a raider who goes offline meanwhile: the count of its waiting messages comes back to 0, so the
-- raid hears the next reservation at once again (Core/Comm.lua drops those whispers, audit of 2026-12-30).
local HOST, KIM, ANNA = CLIENTS[1], CLIENTS[2], CLIENTS[3]
BUS.setRaid(CLIENTS)
BUS.setGuild({ { name = HOST, rank = 1 }, { name = KIM, rank = 4 }, { name = ANNA, rank = 4 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        STUB.leader = STUB.officer
        ERR_FRIEND_OFFLINE_S = "%s ist jetzt offline."
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(60)
assert(C(HOST, "return NS.SRRound.Start({ key = 'barrow', max = 5 })") == true)
BUS.tick(20)
-- a long list, more messages than go at once: the raiders' lists differ from the host's now, so they ask for it
C(HOST, [[for i = 1, 200 do AmisiaDB.softres.byItem[900000 + i] = { "Jemand Anders", "Noch Jemand", "Dritte Person" } end; AmisiaDB.softres.count = 600]])
local function whispered() return BUS.count({ kind = "SI", sender = HOST, target = KIM }) end
local before = whispered()
for _ = 1, 400 do
    BUS.tick(0.5)
    if whispered() > before then break end
end
assert(whispered() > before and C(HOST, "return NS.CommQueueSize()") > 5, "some went, some wait: " .. whispered())
C(HOST, [[STUB.fire("CHAT_MSG_SYSTEM", "Kim Eisherz ist jetzt offline.")]])
BUS.tick(150)   -- Anna's copy of the list is out too
-- three reservations, 4 s apart: each reaches the raid as an entry within 3 s
for i = 1, 3 do
    local n = BUS.count({ kind = "SI", sender = HOST, chan = "RAID" })
    assert(C(ANNA, ("return NS.SRRound.Request('+', %d)"):format(900300 + i)) == true)
    BUS.tick(3)
    assert(BUS.count({ kind = "SI", sender = HOST, chan = "RAID" }) > n, "reservation " .. i .. " reached the raid")
    BUS.tick(1)
end
print("audit core softres offline ok")
