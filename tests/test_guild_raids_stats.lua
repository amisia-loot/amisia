--[[clients Vulo_Vultrox Kim_Eisherz Rolf_Tal]]
-- F-419, D-317: the raids of the guild's other groups count in an officer's statistics, two raids of one evening are one evening for attendance,
-- boss kills travel along, and a raider's recording fills in what happened after the group's officer had left; what the officer deleted in his
-- time stays away. Plus-one counts none of it.
local VULO, KIM, ROLF = "Vulo Vultrox", "Kim Eisherz", "Rolf Tal"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = ROLF, rank = 4 } })
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.GuildRaids.LIMITS.guildMin = 0   -- the made-up groups do not stand in the roster (D-319: test_guild_raids_random.lua)
    STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end
C(ROLF, "STUB.officer = false")
local T0 = C(VULO, "NS.ServerTime()") - 86400
-- group p on that night, recorded from start for len seconds; awards { id, name, item, seconds, kind }, kills { name, seconds }, gone { id }
local function raid(n, id, p, start, len, awards, kills, gone)
    C(n, ([[local t = %d; local s = { id = %q, date = date("%%Y-%%m-%%d", %d), zone = "X", instanceID = 3052, start = t, last = t + %d, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
        for i = 1, 10 do s.members[%q .. " " .. ("Aabcdefghijk"):sub(1, i + 1)] = { class = "MAGE", first = t, last = t } end
        for _, a in ipairs(%s) do s.awards[#s.awards + 1] = { id = a[1], name = a[2], item = a[3], t = t + a[4], kind = a[5], src = "Boss", to = "player" } end
        for _, k in ipairs(%s) do s.kills[#s.kills + 1] = { name = k[1], start = t + k[2] - 60, t = t + k[2], ok = true } end
        for _, g in ipairs(%s) do s.gone[#s.gone + 1] = { id = g } end
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]]):format(start, id, T0, len, p, awards, kills or "{}", gone or "{}"))
end
-- "items,ms,os,evenings there,evenings,bosses" of a player in the statistics of client n
local function stat(n, who)
    return C(n, ([[local res = NS.StatsBuild({ range = "all" })
        for _, p in ipairs(res.all) do
            if p.name == %q then return table.concat({ p.items, p.ms, p.os, p.raids, p.total, p.bosses }, ",") end
        end
        return "none"]]):format(who))
end

-- Vulo recorded group Anna. Kim recorded group Bert but left after half an hour and took one award back; Rolf, a raider of group Bert, has
-- the whole raid: the award Kim took back (under his own id), and an award and a boss after Kim had gone.
raid(VULO, "v1", "Anna", T0, 5400, '{ { "aaaaaaaaaaa1", "Anna Aa", 1, 300, "MS" } }', '{ { "Boss A", 200 } }')
raid(KIM, "k1", "Bert", T0 + 60, 1800, '{ { "bbbbbbbbbbb1", "Bert Aa", 2, 300, "MS" } }', '{ { "Boss A", 200 } }', '{ "bbbbbbbbbbb9" }')
raid(ROLF, "r1", "Bert", T0 + 90, 5400, '{ { "bbbbbbbbbbb1", "Bert Aa", 2, 270, "MS" }, { "cccccccccccc", "Bert Aab", 7, 600, "MS" }, { "bbbbbbbbbbb3", "Bert Aab", 3, 3600, "OS" } }',
    '{ { "Boss A", 140 }, { "Boss B", 3500 } }')
-- before anything is shared: each counts the own raid only
assert(stat(VULO, "Anna Aa") == "1,1,0,1,1,1" and stat(VULO, "Bert Aa") == "none")
for _, n in ipairs(CLIENTS) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(1500)

-- 1. Vulo sees group Bert as raid 2: Kim's recording, with Rolf's award and boss of the time after Kim
local seen = C(VULO, [[local r = NS.GuildRaids.Raids()[1]; local a = {}
    for _, x in ipairs(r.awards) do a[#a + 1] = x.item end
    return table.concat({ #NS.GuildRaids.Raids(), r.by, tostring(r.mem), table.concat(a, "+"), tostring(r.filled), tostring(r.filledBy), #r.kills, NS.GuildRaids.Number(r) }, "|")]])
assert(seen == "1|Kim Eisherz|nil|2+3|1|Rolf Tal|2|2", seen)

-- 2. the statistics of an officer count both raids, as one evening
assert(C(VULO, "local r = NS.StatsBuild({ range = 'all' }); return r.raids .. '/' .. r.runs") == "1/2")
assert(stat(VULO, "Anna Aa") == "1,1,0,1,1,1", stat(VULO, "Anna Aa"))
assert(stat(VULO, "Bert Aa") == "1,1,0,1,1,2", stat(VULO, "Bert Aa"))
-- the award Kim took back does not come back through Rolf; the late one counts, with its kind
assert(stat(VULO, "Bert Aab") == "1,0,1,1,1,2", stat(VULO, "Bert Aab"))
-- nobody "missed" the other group's raid, and plus-one counts no copy
assert(C(VULO, "return NS.PlusCount('Bert Aa')") == 0)

-- 3. Kim, who recorded the group: the late award and boss stand with her own raid
local more = C(KIM, [[local m = NS.GuildRaids.More(NS.Sessions()[1]); if not m then return "none" end
    local a = {} for _, x in ipairs(m.awards) do a[#a + 1] = x.item end
    return table.concat(a, "+") .. "|" .. #m.kills]])
assert(more == "3|1", more)
assert(stat(KIM, "Bert Aab") == "1,0,1,1,1,2", stat(KIM, "Bert Aab"))
assert(stat(KIM, "Anna Aa") == "1,1,0,1,1,1", stat(KIM, "Anna Aa"))
assert(C(KIM, "local r = NS.StatsBuild({ range = 'all' }); return r.raids .. '/' .. r.runs") == "1/2")

-- 4. a raider counts what he recorded himself
assert(C(ROLF, "local r = NS.StatsBuild({ range = 'all' }); return r.raids .. '/' .. r.runs") == "1/1")
assert(stat(ROLF, "Anna Aa") == "none" and stat(ROLF, "Bert Aab") == "2,1,1,1,1,2", stat(ROLF, "Bert Aab"))

-- 5. an older Amisia sends no kills: the copy is taken all the same
assert(C(VULO, [[local T = NS.GuildRaids._test; local s = NS.Sessions()[1]; local r = T.build(s)
    local h = T.digest(r); r.k = nil
    return T.check(r) and T.digest(r) == h]]) == true)
assert(C(VULO, [[local T = NS.GuildRaids._test; local r = T.build(NS.Sessions()[1]); r.k[1][2] = "x"; return T.check(r)]]) == false)

-- 6. the page says both numbers
C(VULO, "NS.ShowStats()")
local info = C(VULO, "return NS.PageFrame('stats').info:GetText()")
assert(info == "1 Raid · 2 mit allen Gruppen", tostring(info))
