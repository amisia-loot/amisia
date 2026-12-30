--[[clients Vulo_Vultrox Kim_Eisherz Lia_Weide]]
-- F-416, D-315: the other group's raid also comes when its officer logs in after the asker, when a /reload cut the first question off, and by an
-- officer who sees that another one lacks it.
local VULO, KIM, LIA = "Vulo Vultrox", "Kim Eisherz", "Lia Weide"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = LIA, rank = 2 } })
local function world(n) C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.GuildRaids.LIMITS.guildMin = 0   -- the made-up groups do not stand in the roster (D-319: test_guild_raids_random.lua)
    STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end
for _, n in ipairs(CLIENTS) do world(n) end
local T0 = C(VULO, "NS.ServerTime()") - 86400
local function raid(n, id, p, award)
    C(n, ([[local s = { id = %q, date = date("%%Y-%%m-%%d", %d), zone = "X", instanceID = 3052, start = %d, last = %d, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
        for _, x in ipairs({ "Eins", "Zwei", "Drei", "Vier" }) do s.members[%q .. " " .. x] = { class = "MAGE", first = s.start, last = s.last } end
        s.awards[1] = { id = %q, name = %q .. " Eins", item = 278927, t = s.start + 60, kind = "MS", src = "Boss", to = "player" }
        table.insert(AmisiaDB.sessions, s); return true]]):format(id, T0, T0, T0 + 5400, p, award, p))
end
local function count(n) return C(n, "#NS.GuildRaids.Raids()") end
raid(VULO, "v1", "Anna", "aaaaaaaaaaa1")
raid(KIM, "k1", "Bert", "bbbbbbbbbbb1")
-- Kim told the guild of it while nobody else was there
local away = { [VULO] = true, [LIA] = true }
BUS.drop(function(m) return away[m.sender] or away[m.target] or (m.chan == "GUILD" and m.sender == KIM and next(away) ~= nil) end)
C(KIM, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(200)

-- 1. Vulo is on, nobody answers; Kim comes back an hour later without a login of Vulo's: the question goes out again
away = { [KIM] = true, [LIA] = true }
BUS.drop(function(m) return away[m.sender] or away[m.target] end)
C(VULO, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(200)
assert(count(VULO) == 0 and BUS.count({ kind = "HQ", sender = VULO }) == 1)
away = { [LIA] = true }
BUS.tick(2000)
assert(count(VULO) == 1, "asked again until an officer answers")
local asked = BUS.count({ kind = "HQ", sender = VULO, chan = "GUILD" })
BUS.tick(4000)
assert(BUS.count({ kind = "HQ", sender = VULO, chan = "GUILD" }) <= asked + 3, "one question in half an hour at most")

-- 2. a /reload right after the question: asked again once the half hour is over
-- (Kim asks nothing herself, or her question would bring it)
BUS.drop(function(m) return away[m.sender] or away[m.target] or (m.sender == KIM and m.kind == "HQ") end)
C(VULO, "AmisiaDB.guildRaids.list = {}; AmisiaDB.guildRaids.asked = time() - 60")
BUS.reload(VULO); world(VULO)
C(VULO, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(300)
assert(count(VULO) == 0, "not twice within half an hour")
BUS.tick(1900)
assert(count(VULO) == 1, "the question a /reload cut off is asked later")

-- 3. Lia logs in last and lacks nothing of hers: what the others lack she offers by herself, without a question of theirs
raid(LIA, "l1", "Cleo", "ccccccccccc1")
C(VULO, "AmisiaDB.guildRaids.asked = time()"); C(KIM, "AmisiaDB.guildRaids.asked = time()")
away = { [VULO] = true, [KIM] = true }
BUS.drop(function(m) return m.sender == LIA and m.chan == "GUILD" and m.kind == "HR" end)   -- her announcement went before
C(LIA, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(400)
assert(count(LIA) == 2, "Lia has both others")
assert(count(VULO) == 2 and count(KIM) == 2, "and gave hers: " .. count(VULO) .. " " .. count(KIM))
local n = #BUS.sent
BUS.tick(300)
local function mine(m) return m.kind == "HR" or m.kind == "HQ" end
local rest = 0
for i = n + 1, #BUS.sent do if mine(BUS.sent[i]) then rest = rest + 1 end end
assert(rest == 0, "then it is quiet: " .. rest)
