--[[clients Vulo_Sturmwind Kim_Eisherz Otto_Anders Pug]]
-- Taking an SR round over (F-428, D-327), when things go wrong around it: unreadable names in a boss fight drop no round; the new host crashes
-- without a save and the old one is back; a forged word costs a live host no raider; who joined late hears that the old round is over.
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

-- a boss fight hides the names; who dies leaves the fight alone: the round stays in his window, nobody may take it
begin()
for _, n in ipairs(ALL) do
    C(n, [[local S = setmetatable({}, { __tostring = function() return "secret" end })
        HIDE, OLD_SECRET, OLD_ROSTER = true, issecretvalue, GetRaidRosterInfo
        issecretvalue = function(v) return v == S end
        GetRaidRosterInfo = function(i)
            local t = { OLD_ROSTER(i) }
            if HIDE and t[1] ~= STUB.player then t[1] = S end
            return unpack(t, 1, 8)
        end
        STUB.fire("ENCOUNTER_START")]])
end
BUS.lock(true); BUS.tick(3)
for _, n in ipairs({ PUG, OTTO }) do C(n, [[STUB.fire("PLAYER_REGEN_ENABLED"); STUB.fire("GROUP_ROSTER_UPDATE")]]) end
BUS.tick(8)
assert(C(PUG, "return NS.SRRound.View() ~= nil") and C(OTTO, "return NS.SRRound.View() ~= nil and NS.SRRound.Lost() == nil"), "the round stays")
for _, n in ipairs(ALL) do C(n, [[HIDE = false; GetRaidRosterInfo, issecretvalue = OLD_ROSTER, OLD_SECRET; STUB.fire("ENCOUNTER_END")]]) end
BUS.lock(false); BUS.tick(6)
assert(sees(PUG) == VULO and sees(OTTO) == VULO and hosts() == VULO)
clean()

-- Kim took the round over and crashed without a save, Vulo is back with his: once Kim's is gone everybody follows him
begin(); gone(VULO); take(KIM)
C(KIM, "AmisiaDB.softres, AmisiaDB.srTook = nil, nil")
offline(KIM, false); offline(VULO, false)
BUS.reload(KIM); BUS.reload(VULO); BUS.reload(PUG); assistants()
BUS.tick(20)
assert(hosts() == VULO and sees(PUG) == VULO and sees(KIM) == VULO, "who holds no round follows him at once")
BUS.tick(500)
assert(sees(OTTO) == VULO, "the others once Kim's round went silent")
clean()

-- a forged word of a takeover: the host keeps his round and his raiders
begin()
for _, n in ipairs(ALL) do C(n, [[for _, m in ipairs(STUB.roster) do m.rank = 1 end]]) end
local id = hostId(VULO)
C(PUG, ("NS.CommSend('SU', { '%d', 't', '%d', 'Pug', '0' }, 'RAID', nil, {})"):format(id + 5, id))
BUS.tick(65)
BUS.reload(OTTO); assistants(); BUS.tick(65)
assert(hosts() == VULO and sees(KIM) == VULO and sees(OTTO) == VULO, "nobody leaves him")
C(KIM, ("NS.SRRound.Request('+', %d)"):format(C3)); BUS.tick(4)
assert(total(VULO) == 3, "and reserves with him")
clean()

-- Kim ended it and is gone, Pug knows nothing of it: Vulo's round shows no longer than it takes Otto to answer
begin(); gone(VULO); take(KIM)
C(KIM, "NS.SRRound.Finish()"); BUS.tick(3)
offline(KIM, true); offline(VULO, false)
BUS.raid = { VULO, OTTO, PUG }
C(PUG, "AmisiaDB.srTook, AmisiaDB.softres = nil, nil"); BUS.reload(PUG); BUS.reload(VULO); assistants()
for _, n in ipairs({ VULO, OTTO, PUG }) do C(n, [[for _, m in ipairs(STUB.roster) do if m.name == "Kim Eisherz" then m.online = false end end]]) end
BUS.tick(25)
assert(hostId(VULO) == nil and sees(PUG) == nil, "the window goes with it")
