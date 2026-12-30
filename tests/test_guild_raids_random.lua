--[[clients Vulo_Vultrox Rolf_Tal Rita_Tal]]
-- F-421, D-319: a raider's random run is not handed to the officers, nor taken from an older Amisia that offers it; with five guild members it is the
-- guild's raid, also after some of them left.
local VULO, ROLF, RITA = "Vulo Vultrox", "Rolf Tal", "Rita Tal"
local function guild(n)
    local list = { { name = VULO, rank = 1 }, { name = ROLF, rank = 4 }, { name = RITA, rank = 4 } }
    for i = 1, n do list[#list + 1] = { name = "Gil " .. ("abcdefgh"):sub(i, i), rank = 4 } end
    BUS.setGuild(list)
    for _, c in ipairs(CLIENTS) do C(c, "STUB.fire('GUILD_ROSTER_UPDATE'); return true") end
end
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    return true]]) end
for _, n in ipairs({ ROLF, RITA }) do C(n, "STUB.officer = false") end
guild(8)
local T0 = C(VULO, "NS.ServerTime()") - 86400
-- ten players: the recorder, inside members of the guild, strangers
local function raid(n, id, inside, start)
    C(n, ([[local t = %d; local s = { id = %q, date = date("%%Y-%%m-%%d", t), zone = "X", instanceID = 3052, start = t, last = t + 5400, guild = "Amisia",
            members = { [%q] = { class = "MAGE", first = t, last = t } }, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
        for i = 1, 9 do s.members[(i <= %d and "Gil " or "Fremd ") .. ("abcdefghi"):sub(i, i)] = { class = "MAGE", first = t, last = t } end
        s.awards[1] = { id = %q, name = %q, item = 1, t = t + 60, kind = "MS", src = "Boss", to = "player" }
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]]):format(start, id, n, inside, id, n))
end
local function shown() return C(VULO, [[local out = {} for _, r in ipairs(NS.GuildRaids.Raids()) do out[#out + 1] = r.by end table.sort(out) return table.concat(out, ",")]]) end

-- 1. Rolf with three of the guild (four with him): nothing leaves his client
raid(ROLF, "aaaaaaaaaaa1", 3, T0)
for _, n in ipairs(CLIENTS) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(1200)
assert(shown() == "" and BUS.count({ kind = "HM", sender = ROLF }) == 0 and C(ROLF, "next(AmisiaDB.guildRaids.own) == nil"))

-- 2. Rita's Amisia is older and offers hers: the officer reads it once, does not take it and does not ask again
C(RITA, "NS.GuildRaids.LIMITS.guildMin = 0")
raid(RITA, "bbbbbbbbbbb1", 3, T0 + 60)
BUS.tick(1500)
assert(BUS.count({ kind = "HM", sender = RITA }) >= 1, "she offered it")
assert(shown() == "" and C(VULO, "NS.Count(AmisiaDB.guildRaids.list)") == 0, shown())
local asked = BUS.count({ kind = "HQ", sender = VULO, target = RITA })
C(RITA, "for _, o in pairs(AmisiaDB.guildRaids.own) do o.told = nil end; NS.Fire('DATA_CHANGED')")
BUS.tick(1500)
assert(asked >= 1 and BUS.count({ kind = "HQ", sender = VULO, target = RITA }) == asked, "not asked for again")
-- what an update finds of an earlier offer goes
C(RITA, "NS.GuildRaids.LIMITS.guildMin = 5; AmisiaDB.sessions[1].ours = nil; NS.Fire('DATA_CHANGED')")
BUS.tick(900)
assert(C(RITA, "next(AmisiaDB.guildRaids.own) == nil"))

-- 3. a fifth of the guild: the guild's raid, for good
raid(ROLF, "ccccccccccc1", 4, T0 + 7200)
BUS.tick(1500)
assert(shown() == ROLF, shown())
guild(1)
C(VULO, "NS.Fire('DATA_CHANGED')")
assert(shown() == ROLF, "still there when players left the guild")
print("random runs ok")
