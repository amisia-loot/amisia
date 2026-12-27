--[[clients Vulo_Sturmwind Raideraa_Langname Raiderab_Langname Raiderac_Langname Raiderad_Langname Raiderae_Langname Raideraf_Langname Raiderag_Langname Raiderah_Langname Raiderai_Langname Raideraj_Langname Raiderak_Langname Raideral_Langname Raideram_Langname Raideran_Langname Raiderao_Langname Raiderap_Langname Raideraq_Langname Raiderar_Langname Raideras_Langname Raiderat_Langname Raiderau_Langname Raiderav_Langname Raideraw_Langname Raiderax_Langname]]
-- The SR round under load, the cases of the review of 2026-12-27 (F-385, D-295): a roll's start never waits behind the round's messages; a hidden round
-- confirms the clicks of a full raid; a round started with a kept list gives it to the raid once; a click that never went out says so.
local HOST = CLIENTS[1]
local KIM = CLIENTS[2]
BUS.setRaid(CLIENTS)
local g = {}
for i, name in ipairs(CLIENTS) do g[i] = { name = name, rank = i == 1 and 1 or 4 } end
BUS.setGuild(g)
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        STUB.leader = STUB.officer
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        for i = 1, 40 do STUB.item(900000 + i, "Stueck " .. i, 4) end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(60)
local function request(who, op, n) return C(who, ("return NS.SRRound.Request(%q, %d)"):format(op, 900000 + n)) end
local function pending() local n = 0 for i = 2, #CLIENTS do n = n + C(CLIENTS[i], "local n = 0 for _ in pairs(NS.SRRound.View().pending) do n = n + 1 end return n") end return n end

---------------------------------------------------------------------------
-- hidden: nobody asks at the start of an empty round; three clicks each within 6 s are confirmed soon
---------------------------------------------------------------------------
assert(C(HOST, "return NS.SRRound.Start({ key = 'barrow', max = 2, hidden = true })") == true)
BUS.tick(20)
assert(BUS.count({ kind = "SA", sender = HOST }) == 0, "nothing to ask for")
for k, step in ipairs({ { "+", 0 }, { "+", 10 }, { "-", 0 } }) do
    for i = 2, #CLIENTS do assert(request(CLIENTS[i], step[1], step[2] + i % 7 + 1) == true, CLIENTS[i] .. " " .. k) end
    BUS.tick(2)
end
BUS.tick(12)
assert(pending() == 0, "all confirmed: " .. pending())
assert(BUS.count({ kind = "SC", sender = HOST, chan = "RAID" }) <= 14, "many in one message: " .. BUS.count({ kind = "SC" }))
for _, m in ipairs(BUS.sent) do if m.kind == "SC" then assert(not m.text:gsub("^1SC\t%d+", ""):find("9000", 1, true), "no item to the raid") end end
for i = 2, #CLIENTS do
    assert(C(CLIENTS[i], "#NS.SRRound.View().mine") == 1 and C(CLIENTS[i], "NS.SRRound.View().mine[1]") == 900000 + 10 + i % 7 + 1, CLIENTS[i])
end
assert(C(HOST, "AmisiaDB.softres.count") == #CLIENTS - 1, "the lead has one of each")
C(HOST, "NS.SRRound.Finish()")
BUS.tick(3)

---------------------------------------------------------------------------
-- a kept list: to the raid once, right from the start on, and no list breaks again
---------------------------------------------------------------------------
C(HOST, "AmisiaDB.softres = nil")
BUS.tick(3)
assert(C(HOST, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(20)
for k = 0, 1 do for i = 2, #CLIENTS do request(CLIENTS[i], "+", k * 20 + i % 19 + 1) end BUS.tick(1) end
BUS.tick(30)
C(HOST, "NS.SRRound.Finish()")
BUS.tick(15)
local before = BUS.count({ kind = "SI", sender = HOST })
assert(C(HOST, "return NS.SRRound.Start({ key = 'barrow', max = 2, keep = true })") == true)
local function wrong()
    local n = 0
    for i = 2, #CLIENTS do
        if C(CLIENTS[i], "local v = NS.SRRound.View(); local n = 0; for _, l in pairs(v and v.items or {}) do n = n + #l end return n") ~= 2 * (#CLIENTS - 1) then n = n + 1 end
    end
    return n
end
local rightAt
for t = 1, 40 do
    BUS.tick(1)
    local w = wrong()
    if w == 0 then rightAt = rightAt or t end
    assert(not rightAt or w == 0, ("right at %s s, wrong again at %d s"):format(tostring(rightAt), t))
end
assert(rightAt and rightAt <= 20, "the kept list arrived: " .. tostring(rightAt))
assert(BUS.count({ kind = "SI", sender = HOST }) - before <= 8, "sent once: " .. BUS.count({ kind = "SI", sender = HOST }) - before)

---------------------------------------------------------------------------
-- a roll's start goes before all of it, however much waits
---------------------------------------------------------------------------
C(HOST, "for _ = 1, 3 do NS.SRRound.TellWhole() end")
BUS.tick(1)
C(HOST, "NS.CommSend('HI', { '1.0.0', '1', '-', '-' }, 'RAID', nil, { ttl = 5, key = 'x', first = true })")
BUS.tick(2.5)
local function sent(test) return BUS.count(function(m) return m.sender == HOST and test(m) end) end
assert(sent(function(m) return m.kind == "HI" and m.text:find("1.0.0", 1, true) ~= nil end) == 1, "out within 2.5 s")
local si = sent(function(m) return m.kind == "SI" end)
BUS.tick(40)
assert(sent(function(m) return m.kind == "SI" end) > si, "while the round's messages still waited")

---------------------------------------------------------------------------
-- a click that never left: the row goes back and says so
---------------------------------------------------------------------------
C(KIM, "NS.SRRound.Request('-', NS.SRRound.View().mine[1])")
BUS.tick(3)
BUS.lock(true)
C(KIM, "local held = NS.CommHeld; NS.CommHeld = function() return false end; KIMOK = NS.SRRound.Request('+', 900040); NS.CommHeld = held")
assert(C(KIM, "NS.SRRound.MineCount(NS.SRRound.View(), 900040)") == 1, "shown at once")
BUS.tick(25)
assert(C(KIM, "NS.SRRound.MineCount(NS.SRRound.View(), 900040)") == 0, "gone again")
assert(C(KIM, "NS.SRRound.View().result.res") == C(KIM, "NS.SRRound.RESULT.LOST"), "and says why")
BUS.lock(false)
print("sr round busy ok")
