--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- Two raids in one evening (F-318, D-238): the used list of the first goes to the old raids when the next round's list takes its place, for the
-- host, a raider and who takes a round over; not for a round that goes on with the list, and "Abbrechen" takes it out again. Taking a round
-- over says that the own loaded list goes. A name corrected in the own round goes out to the raid.
local VULO, KIM, PUG = "Vulo Sturmwind", "Kim Eisherz", "Pug"
local A, B, D = 900001, 900002, 900003
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
BUS.setRaid({ VULO, KIM, PUG })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Pug"
        if not STUB.officer then NS.Set("ui.view", "raider"); STUB.inGuild = false end
        STUB.leader = STUB.player == "Vulo Sturmwind"
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        for id = 900001, 900003 do STUB.item(id, "Item " .. id, 4) end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(30)
-- "item:names" of the old raids, newest first
local function old(who)
    return C(who, [[local out = {}
        for _, e in ipairs(NS.SoftResHistory()) do
            for _, id in ipairs(NS.SortedKeys(e.list.byItem)) do out[#out + 1] = id .. ":" .. table.concat(e.list.byItem[id], ",") end
        end
        return table.concat(out, " ")]])
end
local function start(who, raid, more)
    assert(C(who, ("return NS.SRRound.Start({ key = '%s', max = 2 %s })"):format(raid, more or "")) == true)
    BUS.tick(15)
end
local function reserve(who, item) C(who, ("NS.SRRound.Request('+', %d)"):format(item)) BUS.tick(5) end

start(VULO, "onyxia")
reserve(PUG, A)
BUS.tick(35)
C(VULO, "NS.SRRound.Finish()")
BUS.tick(5)
assert(old(VULO) == "" and old(PUG) == "", "the round over, still the current list")

-- a wrong raid: the list comes back, no old raid
start(VULO, "hyjal")
assert(old(VULO) == A .. ":Pug", old(VULO))
C(VULO, "NS.SRRound.Cancel()")
assert(old(VULO) == "" and C(VULO, ("return NS.ReservedBy(%d)[1]"):format(A)) == PUG, "Abbrechen takes it out again")
BUS.tick(200)

-- the round goes on with the loaded list: nothing is over
start(VULO, "onyxia", ", keep = true")
reserve(PUG, D)
BUS.tick(40)
assert(old(VULO) == "" and C(VULO, "AmisiaDB.softres.count") == 2)
C(PUG, "AmisiaDB.softresHistory = {}")
C(VULO, "NS.SRRound.Finish()")
BUS.tick(5)

-- the second raid
start(VULO, "hyjal")
local both = A .. ":Pug " .. D .. ":Pug"
assert(old(VULO) == both, "the host's: " .. old(VULO))
assert(old(PUG) == both, "the raider's: " .. old(PUG))
reserve(PUG, B)
BUS.tick(60)
assert(old(VULO) == both and old(PUG) == both, "newer states of the running round file nothing: " .. old(PUG))

-- a corrected name goes out at once
C(VULO, [[events = 0; NS.Listen("SRROUND", function() events = events + 1 end); NS.RenameReserve("Pug", "Pug Stein", false)]])
assert(C(VULO, "return events") > 0, "the window hears it")
BUS.tick(3)
assert(C(KIM, ("return NS.SRRound.View().items[%d][1]"):format(B)) == "Pug Stein", "and the raid")

-- Kim, with an own list that was in a raid, takes the round over
C(KIM, [[NS.SetSoftRes("Anna 900001\nBert 900003"); AmisiaDB.softres.used = true; AmisiaDB.softres.at = AmisiaDB.softres.at - 7200]])
local before = old(KIM)
C(VULO, "assert(NS.SRRound.Handover('Kim Eisherz'))")
BUS.tick(5)
local text = C(KIM, "return AmisiaConfirmFrame.text:GetText()")
assert(has(text, "übergibt dir die SR-Runde") and has(text, "Deine geladene Liste (2 Reservierungen) wird dabei ersetzt."), text)
C(KIM, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(10)
assert(C(KIM, "NS.SRRound.Hosted() ~= nil"), "Kim leads it")
assert(old(KIM) == (A .. ":Anna " .. D .. ":Bert " .. before):gsub(" $", ""), old(KIM))
assert(old(VULO) == both, "the old host keeps the round as it is")

-- back to Vulo, who has only the copy of this round: no such sentence, nothing filed
BUS.tick(40)
C(KIM, "assert(NS.SRRound.Handover('Vulo Sturmwind'))")
BUS.tick(5)
text = C(VULO, "return AmisiaConfirmFrame.text:GetText()")
assert(has(text, "übergibt dir") and not has(text, "wird dabei ersetzt"), text)
C(VULO, "AmisiaConfirmFrame.ok:Click()")
BUS.tick(10)
assert(C(VULO, "NS.SRRound.Hosted() ~= nil") and old(VULO) == both, old(VULO))
print("softres lists ok")
