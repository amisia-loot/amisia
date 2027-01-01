--[[clients Vulo_Sturmwind Kim_Eisherz Otto_Anders Pug]]
-- Taking an SR round over (F-428, D-327), the cases around it: the round before never starts again, however the new one went (deleted, another
-- started, its host gone); a host who answers in time or was here all the time keeps his; a round ended elsewhere is nobody's; one entry among
-- the old raids, with the awards from before; a save from before a handover does not win; a host who leaves in a fight; outside the guild.
local VULO, KIM, OTTO, PUG = "Vulo Sturmwind", "Kim Eisherz", "Otto Anders", "Pug"
local ALL = { VULO, KIM, OTTO, PUG }
local A, B, C3, D4 = 900001, 900002, 900003, 900004
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

BUS.setRaid(ALL)
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 }, { name = OTTO, rank = 1 } })
local function dress(name)
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Pug"
        if not STUB.officer then NS.Set("ui.view", "raider"); STUB.inGuild = false end
        STUB.leader = false
        for id = 900001, 900005 do STUB.item(id, "Item " .. id, 4) end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
-- Everybody is raid assistant, so Pug, out of the guild, can check them too.
local function assistants()
    for _, name in ipairs(CLIENTS) do
        C(name, [[for _, m in ipairs(STUB.roster) do if m.name ~= "Pug" then m.rank = 1 end end; STUB.fire("GROUP_ROSTER_UPDATE")]])
    end
end
for _, name in ipairs(CLIENTS) do dress(name) end
assistants()
BUS.tick(30)

-- gone: offline in everybody's raid, and nothing reaches him
local function offline(who, off)
    local there = {}
    for _, n in ipairs(ALL) do if not (off and n == who) then there[#there + 1] = n end end
    BUS.raid = there
    for _, name in ipairs(CLIENTS) do
        C(name, ([[for _, m in ipairs(STUB.roster) do if m.name == %q then m.online = %s end end
            STUB.fire("GROUP_ROSTER_UPDATE")]]):format(who, tostring(not off)))
    end
end
-- back after a lost connection: a new client with the saved round
local function back(who)
    offline(who, false)
    BUS.reload(who)
    assistants()
end
local function hosts()
    local out = {}
    for _, n in ipairs(ALL) do if C(n, "return NS.SRRound.Hosted() ~= nil") then out[#out + 1] = n end end
    return table.concat(out, ",")
end
local function hostId(n) return C(n, "return NS.SRRound.Hosted() and NS.SRRound.Hosted().id") end
local function lost(n) return C(n, "return NS.SRRound.Lost() ~= nil") end
local function sees(n) return C(n, "return NS.SRRound.View() and NS.SRRound.View().hostName") end
local function total(n) return C(n, "return AmisiaDB.softres and AmisiaDB.softres.count or 0") end
local function said(n, part)
    return C(n, ("local k = 0; for _, m in ipairs(STUB.messages) do if m:find(%q, 1, true) then k = k + 1 end end; return k"):format(part))
end
local function raidLines(n, part)
    return C(n, ("local k = 0; for _, c in ipairs(STUB.chat) do if c.text:find(%q, 1, true) then k = k + 1 end end; return k"):format(part))
end


local function begin(o)
    assert(C(VULO, "return NS.SRRound.Start(" .. (o or "{ key = 'barrow', max = 2 }") .. ")") == true)
    BUS.tick(15)
    C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
    C(PUG, ("NS.SRRound.Request('+', %d)"):format(B))
    BUS.tick(6)
end
local function gone(who) offline(who, true); BUS.tick(6) end
local function take(who)
    assert(C(who, "return NS.SRRound.TakeOver()") == true)
    BUS.tick(14)
    assert(hostId(who), who .. " leads it")
end
-- everybody in the raid again, nothing left of the case before
local function clean()
    BUS.setRaid(ALL)
    for _, n in ipairs(ALL) do
        C(n, "if NS.SRRound.Hosted() then NS.SRRound.Finish() end; AmisiaDB.softres, AmisiaDB.srTook, AmisiaDB.softresHistory = nil, nil, {}")
        BUS.reload(n)
    end
    assistants()
    BUS.tick(12)
end

-- Kim deletes the list she took over: Vulo's round stays away, also from who reloaded
begin(); gone(VULO); take(KIM)
C(KIM, "NS.ClearSoftRes()")
BUS.tick(5)
BUS.reload(PUG); assistants()
back(VULO); BUS.tick(20)
assert(hosts() == "" and sees(KIM) == nil and sees(PUG) == nil and sees(OTTO) == nil, "the deleted round is over: " .. hosts())
assert(said(VULO, "und inzwischen beendet") == 1)
clean()

-- Kim ends it and starts another one
begin(); gone(VULO); take(KIM)
C(KIM, "NS.SRRound.Finish()"); BUS.tick(3)
assert(C(KIM, "return NS.SRRound.Start({ key = 'barrow', max = 1 })") == true); BUS.tick(8)
back(VULO); BUS.tick(20)
assert(hosts() == KIM and sees(VULO) == KIM and sees(PUG) == KIM, "only the new round: " .. hosts())
clean()

-- Kim ends it and is gone herself: another officer tells Vulo
begin(); gone(VULO); take(KIM)
C(KIM, "NS.SRRound.Finish()"); BUS.tick(3)
offline(KIM, true)
back(VULO)
BUS.raid = { VULO, OTTO, PUG }
C(OTTO, [[for _, m in ipairs(STUB.roster) do if m.name == "Kim Eisherz" then m.online = false end end]])
BUS.tick(30)
assert(hosts() == KIM or hosts() == "", hosts())
assert(hostId(VULO) == nil and sees(PUG) == nil and said(VULO, "Kim Eisherz hat sie übernommen") == 1, "Otto said it, with Kim's name")
clean()

-- the roster is late: Vulo answers within the three seconds and keeps his round
begin()
for _, n in ipairs({ KIM, OTTO, PUG }) do
    C(n, [[for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.online = false end end; STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(6)
C(KIM, "NS.SRRound.TakeOver()"); BUS.tick(15)
assert(hosts() == VULO and said(KIM, "nicht übernommen: Vulo Sturmwind führt sie") == 1, "his answer counts: " .. hosts())
-- and one forged word does not take it from a host who was here all the time
local id = hostId(VULO)
C(PUG, ("NS.CommSend('SU', { '%d', 't', '%d', 'Pug', '0' }, 'RAID', nil, {})"):format(id + 5, id))
for _, n in ipairs(ALL) do C(n, [[for _, m in ipairs(STUB.roster) do m.rank = 1 end]]) end
C(PUG, ("NS.CommSend('SU', { '%d', 't', '%d', 'Pug', '0' }, 'RAID', nil, {})"):format(id + 6, id))
C(PUG, ("NS.CommSend('SU', { '%d', 'x', '%d', 'Pug', '0' }, 'RAID', nil, {})"):format(id, id - 1))
BUS.tick(6)
assert(hostId(VULO) == id, "Vulo was never away")
clean()

-- Vulo leaves, ends his round where nobody hears it, comes back and logs off later: nothing to take over
begin()
BUS.setRaid({ KIM, OTTO, PUG }); assistants(); BUS.tick(6)
assert(lost(KIM), "while he is out")
C(VULO, "NS.SRRound.Finish()")
BUS.setRaid(ALL); assistants(); BUS.tick(110)
gone(VULO)
assert(not lost(KIM) and not lost(OTTO), "he was back and had none")
clean()

-- a change right after the takeover: one entry among the old raids, and the awards since the first round's start count
begin()
C(KIM, [[AWARDED = NS.ServerTime(); NS.AwardsOfItem = function() return { { t = AWARDED, to = "player", name = "Pug" } } end]])
C(OTTO, [[AWARDED = NS.ServerTime(); NS.AwardsOfItem = function() return { { t = AWARDED, to = "player", name = "Pug" } } end]])
for _, n in ipairs(ALL) do C(n, "STUB.now = STUB.now + 3900") end
BUS.tick(65)
gone(VULO)
C(KIM, ([[NS.Listen("SRROUND", function(w) if w == "start" then C_Timer.After(0.3, function() NS.SRRound.Remove(%d, "Pug") end) end end)]]):format(B))
take(KIM); BUS.tick(15)
assert(C(OTTO, "return #AmisiaDB.softresHistory") == 0, "the same raid goes on")
C(KIM, "NS.SRRound.Finish()"); BUS.tick(4)
for _, n in ipairs({ KIM, OTTO }) do
    C(n, "NS.SoftResArchive()")
    assert(C(n, "return #AmisiaDB.softresHistory") == 1, "one entry for " .. n)
    assert(C(n, "return NS.SoftResHistoryGot(AmisiaDB.softresHistory[1], 900001)[1]") == PUG, "the award before the takeover for " .. n)
end
clean()

-- Kim hands the round on to Otto, crashes and is back with the save from before: Otto keeps it
begin(); gone(VULO); take(KIM); back(VULO); BUS.tick(15)
C(KIM, [[local function copy(t) if type(t) ~= "table" then return t end; local o = {}; for k, v in pairs(t) do o[k] = copy(v) end; return o end
    SAVED = { copy(AmisiaDB.softres), copy(AmisiaDB.srTook) }]])
C(KIM, ("NS.SRRound.Handover(%q)"):format(OTTO)); BUS.tick(5)
C(OTTO, "AmisiaConfirmFrame.ok:Click()"); BUS.tick(10)
C(PUG, ("NS.SRRound.Request('+', %d)"):format(C3)); BUS.tick(4)
C(KIM, "AmisiaDB.softres, AmisiaDB.srTook = SAVED[1], SAVED[2]")
BUS.reload(KIM); assistants(); BUS.tick(75)
assert(hosts() == OTTO and total(OTTO) == 3 and sees(KIM) == OTTO and sees(PUG) == OTTO, "Otto has it last: " .. hosts())
clean()

-- a host who leaves in a fight: to take as soon as it is over
begin()
for _, n in ipairs(ALL) do C(n, "FIGHT = InCombatLockdown; InCombatLockdown = function() return true end") end
BUS.setRaid({ KIM, OTTO, PUG }); assistants(); BUS.tick(6)
for _, n in ipairs(ALL) do C(n, [[InCombatLockdown = FIGHT; STUB.fire("PLAYER_REGEN_ENABLED")]]) end
BUS.tick(2)
assert(lost(KIM), "after the fight")
clean()

-- an officer without assistant: who is not in the guild does not take him, and he is told
begin()
for _, n in ipairs(CLIENTS) do C(n, [[for _, m in ipairs(STUB.roster) do m.rank = m.name == "Vulo Sturmwind" and 2 or 0 end; STUB.fire("GROUP_ROSTER_UPDATE")]]) end
gone(VULO); take(KIM)
assert(said(KIM, "erst, wenn du Assistent bist") == 1)
assistants(); BUS.tick(65)
assert(sees(PUG) == KIM, "an assistant he follows")
