--[[clients Vulo_Vultrox Kim_Eisherz Rolf_Tal Rita_Tal Fremd_Ling]]
-- F-416, D-315: raiders without the officer rank hand their recordings to the officers: a group without an officer is there too, one officer hands
-- it on, an officer's own recording goes before a raider's, and a raider gets and shows nothing.
local VULO, KIM, ROLF, RITA, FREMD = "Vulo Vultrox", "Kim Eisherz", "Rolf Tal", "Rita Tal", "Fremd Ling"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = ROLF, rank = 4 }, { name = RITA, rank = 4 } })
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.GuildRaids.LIMITS.guildMin = 0   -- the made-up groups do not stand in the roster (D-319: test_guild_raids_random.lua)
    STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end
for _, n in ipairs({ ROLF, RITA, FREMD }) do C(n, "STUB.officer = false") end
local T0 = C(VULO, "NS.ServerTime()") - 86400
-- group p on that night; the awards { id, name, item }
local function raid(n, id, p, awards, start)
    C(n, ([[local t = %d; local s = { id = %q, date = date("%%Y-%%m-%%d", t), zone = "X", instanceID = 3052, start = t, last = t + 5400, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
        for i = 1, 10 do s.members[%q .. " " .. ("Aabcdefghijk"):sub(1, i + 1)] = { class = "MAGE", first = t, last = t } end
        for _, a in ipairs(%s) do s.awards[#s.awards + 1] = { id = a[1], name = a[2], item = a[3], t = t + 60, kind = "MS", src = "Boss", to = "player" } end
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]]):format(start or T0, id, p, awards))
end
local function shown(n) return C(n, [[local out = {}
    for _, r in ipairs(NS.GuildRaids.Raids()) do local a = {} for _, x in ipairs(r.awards) do a[#a + 1] = x.item end
        out[#out + 1] = r.by .. (r.mem and "*" or "") .. ":" .. table.concat(a, ",") end
    table.sort(out) return table.concat(out, " | ")]]) end

-- 1. group Bert had no officer: Rolf and Rita recorded it, Rita one award more; Vulo has group Anna, as Rolf's twin of it shows
raid(VULO, "v1", "Anna", '{ { "aaaaaaaaaaa1", "Anna Aa", 1 } }')
raid(ROLF, "r1", "Bert", '{ { "bbbbbbbbbbb1", "Bert Aa", 2 } }', T0 + 60)
raid(RITA, "r2", "Bert", '{ { "bbbbbbbbbbb1", "Bert Aa", 2 }, { "bbbbbbbbbbb2", "Bert Aab", 3 } }', T0 + 90)
raid(RITA, "r3", "Anna", '{ { "aaaaaaaaaaa1", "Anna Aa", 1 }, { "aaaaaaaaaaa9", "Rita Tal", 9 } }', T0 + 30)
for _, n in ipairs({ VULO, ROLF, RITA }) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(1200)
assert(shown(VULO) == "Rita Tal*:2,3", "the fuller recording of the group without an officer: " .. shown(VULO))
assert(C(VULO, "NS.GuildRaids.Number(NS.Sessions()[1])") == 1 and C(VULO, "NS.GuildRaids.Number(NS.GuildRaids.Raids()[1])") == 2)
assert(C(VULO, "NS.GuildRaids.More(NS.Sessions()[1]) == nil"), "a raider adds nothing to an officer's raid")
-- Rita's recording of Vulo's own group holds one award more, so it is fetched (D-317); the award fell in Vulo's time, so it adds nothing
assert(C(VULO, "NS.Count(AmisiaDB.guildRaids.list)") == 2, "the fullest of each group, not every raider's")
-- names and items by whisper to an officer only
for _, m in ipairs(BUS.sent) do
    if m.kind == "HM" and m.chan == "GUILD" then assert(not m.text:find("Bert") and not m.text:find("Anna")) end
    if m.prefix == "AmisiaD" and m.text:find("^1BL\tHO\t") then assert(m.chan == "WHISPER" and (m.target == VULO or m.target == KIM)) end
end
-- a raider holds and shows nothing, also when asked and offered
for _, n in ipairs({ ROLF, RITA }) do assert(shown(n) == "" and C(n, "next(AmisiaDB.guildRaids.list) == nil")) end

-- 2. Kim comes later, the raiders are gone: Vulo hands it on, still as a raider's
BUS.drop(function(m) return m.sender == ROLF or m.sender == RITA or m.target == ROLF or m.target == RITA end)
C(KIM, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(500)
assert(shown(KIM) == "Rita Tal*:2,3 | Vulo Vultrox:1", shown(KIM))

-- 3. an officer turns out to have recorded that group: his counts, the raider's steps back
raid(KIM, "k1", "Bert", '{ { "bbbbbbbbbbb1", "Bert Ab", 2 } }', T0 + 70)
BUS.tick(500)
assert(shown(VULO) == "Kim Eisherz:2", shown(VULO))
BUS.drop(nil)

-- 4. a stranger is not heard, a raider answers no raider, sharing off sends nothing
local id = "1234567:89abcdef:" .. T0 .. ":20260101:3052:5:" .. ("f"):rep(32)
C(VULO, ("STUB.fire('CHAT_MSG_ADDON', 'Amisia', %q, 'GUILD', %q)"):format("1HM\t" .. id, FREMD))
BUS.tick(5)
assert(C(VULO, "NS.Count(NS.GuildRaids._test.offers())") == 0)
C(ROLF, ("STUB.fire('CHAT_MSG_ADDON', 'Amisia', %q, 'WHISPER', %q)"):format("1HQ\t" .. C(ROLF, "select(2, next(AmisiaDB.guildRaids.own)).id"), RITA))
local blobs = BUS.count({ sender = ROLF, target = RITA })
BUS.tick(20)
assert(BUS.count({ sender = ROLF, target = RITA }) == blobs, "only an officer gets a recording")
C(RITA, "NS.Set('sync.guildRaids', false)")
raid(RITA, "r4", "Cleo", '{ { "ccccccccccc1", "Cleo Aa", 4 } }', T0 + 7200)
local hm = BUS.count({ kind = "HM", sender = RITA })
BUS.tick(900)
assert(BUS.count({ kind = "HM", sender = RITA }) == hm)
C(RITA, "NS.Set('sync.guildRaids', true); NS.Fire('DATA_CHANGED')")
BUS.tick(1200)
assert(shown(VULO):find("Rita Tal*:4", 1, true), shown(VULO))

-- 5. the marks: ten of one group against ten others, and forty with five changed
assert(C(VULO, [[local M, S = NS.GuildRaids._test.markOf, NS.GuildRaids._test.sameMark
    local function set(p, a, b) local t = {} for i = a, b do t[p .. " " .. i] = true end return t end
    local bad = 0
    for k = 1, 40 do
        if S(M(set("a" .. k, 1, 10)), M(set("b" .. k, 1, 10))) or S(M(set("a" .. k, 1, 40)), M(set("b" .. k, 1, 40))) then bad = bad + 1 end
        if not S(M(set("a" .. k, 1, 10)), M(set("a" .. k, 3, 12))) or not S(M(set("a" .. k, 1, 40)), M(set("a" .. k, 6, 45))) then bad = bad + 1 end
    end
    return bad]]) == 0)
