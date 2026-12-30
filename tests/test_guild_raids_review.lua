--[[clients Vulo_Vultrox Kim_Eisherz Lia_Weide]]
-- F-357, what the review of 2026-12-22 found: many raids at once, a deletion and a change against another officer's copy, the last award deleted,
-- an award entered weeks later, a holder who went offline, two own recordings of one group, groups nobody shares, the cap, an own raid deleted.
local VULO, KIM, LIA = "Vulo Vultrox", "Kim Eisherz", "Lia Weide"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = LIA, rank = 2 } })
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.GuildRaids.LIMITS.guildMin = 0   -- the made-up groups do not stand in the roster (D-319: test_guild_raids_random.lua)
    NS.GuildRaids.LIMITS.perSender = 100; STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end
local T0 = C(VULO, "NS.ServerTime()") - 40 * 86400
-- raid k (a day each) of the players starting with p; awards { id, name, item, seconds }
local function raid(n, id, start, p, awards)
    C(n, ([[local s = { id = %q, date = date("%%Y-%%m-%%d", %d), zone = "X", instanceID = 3052, start = %d, last = %d, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
        for _, x in ipairs({ "Eins", "Zwei", "Drei", "Vier" }) do s.members[%q .. " " .. x] = { class = "MAGE", first = s.start, last = s.last } end
        for _, a in ipairs(%s) do s.awards[#s.awards + 1] = { id = a[1], name = a[2], item = a[3], t = s.start + a[4], kind = "MS", src = "Boss", to = "player" } end
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]]):format(id, start, start, start + 5400, p, awards))
end
local function awards(n) return C(n, [[local out = {} for _, r in ipairs(NS.GuildRaids.Raids()) do for _, a in ipairs(r.awards) do out[#out + 1] = a.name .. ":" .. a.item end end
    table.sort(out) return table.concat(out, ",")]]) end
local function count(n) return C(n, "#NS.GuildRaids.Raids()") end
local function own(n, id) return ("NS.RaidById(%q)"):format(id) end

-- 1. twelve raids at once all arrive
for k = 1, 12 do raid(VULO, "v" .. k, T0 + k * 86400, "Anna", ('{ { "%012x", "Anna Eins", %d, 60 } }'):format(k, 1000 + k)) end
for _, n in ipairs(CLIENTS) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(500)
assert(count(KIM) == 12 and count(LIA) == 12, count(KIM) .. " " .. count(LIA))

-- 2. two officers of one group: what one deleted is gone for the third, the later change of a winner counts
local G = T0 + 20 * 86400
raid(VULO, "g1", G, "Bert", '{ { "aaaaaaaaaaa1", "Bert Eins", 1, 60 }, { "aaaaaaaaaaa2", "Bert Zwei", 2, 900 } }')
raid(KIM, "g2", G + 30, "Bert", '{ { "aaaaaaaaaaa1", "Bert Eins", 1, 30 }, { "aaaaaaaaaaa2", "Bert Zwei", 2, 870 } }')
BUS.tick(400)
assert(count(LIA) == 13 and awards(LIA):find("Bert Eins:1,Bert Zwei:2", 1, true), awards(LIA))
C(VULO, "NS.DeleteAward(" .. own(VULO, "g1") .. ", 'aaaaaaaaaaa1'); NS.EditAward(" .. own(VULO, "g1") .. ", 'aaaaaaaaaaa2', { name = 'Bert Drei' })")
BUS.tick(400)
assert(not awards(LIA):find("Bert Eins", 1, true) and awards(LIA):find("Bert Drei:2", 1, true) and not awards(LIA):find("Bert Zwei", 1, true), awards(LIA))

-- 3. an award entered long after the raid, then the last one deleted
C(VULO, "assert(NS.AddAwardTo(" .. own(VULO, "v3") .. ", { name = 'Anna Zwei', item = 77, kind = 'OS', t = time() }))")
BUS.tick(400)
assert(awards(LIA):find("Anna Zwei:77", 1, true), "weeks later")
C(VULO, "NS.DeleteAward(" .. own(VULO, "v4") .. ", ('%012x'):format(4))")
BUS.tick(400)
assert(not awards(LIA):find(":1004", 1, true) and count(LIA) == 12, "the last award deleted: the raid is empty and goes")

-- 4. a holder who is offline does not cost what another holds
C(LIA, "AmisiaDB.guildRaids = nil; NS.GuildRaidsLoaded(AmisiaDB); NS.Fire('GUILD_DATA')")
BUS.drop(function(m) return m.target == KIM or m.sender == KIM end)
C(LIA, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(100)
C(LIA, "for id, w in pairs(NS.GuildRaids._test.want()) do table.insert(w.from, 1, 'Niemand Da') end")
BUS.tick(700)
assert(count(LIA) == 12, "all of Vulo's: " .. count(LIA))
BUS.drop(nil)

-- 5. two own recordings of one group (a long break): nothing stands twice
raid(VULO, "b1", G + 86400, "Cleo", '{ { "bbbbbbbbbbb1", "Cleo Eins", 5, 60 } }')
raid(VULO, "b2", G + 86400 + 9000, "Cleo", '{ { "bbbbbbbbbbb2", "Cleo Zwei", 6, 60 } }')
raid(KIM, "b3", G + 86400, "Cleo", '{ { "bbbbbbbbbbb1", "Cleo Eins", 5, 60 }, { "bbbbbbbbbbb2", "Cleo Zwei", 6, 9060 } }')
BUS.tick(500)
assert(C(VULO, "NS.GuildRaids.More(NS.RaidById('b1')) == nil and NS.GuildRaids.More(NS.RaidById('b2')) == nil"))
assert(C(VULO, "NS.GuildRaids.Number(NS.RaidById('b1'))") == nil, "one group")

-- 6. a raid without an award is no group: the numbers are the same everywhere
raid(VULO, "n0", G + 2 * 86400, "Dora", "{}")
raid(VULO, "n1", G + 2 * 86400 + 60, "Emil", '{ { "ccccccccccc1", "Emil Eins", 7, 60 } }')
raid(KIM, "n2", G + 2 * 86400 + 120, "Fritz", '{ { "ccccccccccc2", "Fritz Eins", 8, 60 } }')
BUS.tick(500)
assert(C(VULO, "NS.GuildRaids.Number(NS.RaidById('n1'))") == 1 and C(KIM, "NS.GuildRaids.Number(NS.RaidById('n2'))") == 2 and C(VULO, "NS.GuildRaids.Number(NS.RaidById('n0'))") == nil)

-- 7. above the cap the oldest go and are not fetched again
C(LIA, "NS.GuildRaids.LIMITS.keepMax = 5; NS.GuildRaids.Prune()")
local taken = C(LIA, "NS.GuildRaids.Stats().taken")
C(LIA, "AmisiaDB.guildRaids.asked = nil; STUB.tick(700); STUB.fire('PLAYER_LOGIN')")
BUS.tick(900)
assert(C(LIA, "NS.GuildRaids.Stats().taken") == taken, "let go is let go")

-- 8. an own raid deleted here does not come back as a copy
C(VULO, "for i, s in ipairs(AmisiaDB.sessions) do if s.id == 'v1' then table.remove(AmisiaDB.sessions, i) break end end; NS.GuildRaids.Prune(); AmisiaDB.guildRaids.asked = nil")
C(VULO, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(900)
assert(not awards(VULO):find(":1001", 1, true), awards(VULO))
