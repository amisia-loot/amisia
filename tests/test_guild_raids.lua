--[[clients Vulo_Vultrox Kim_Eisherz Lia_Weide Bob_Berg]]
-- F-357, D-260: two raid groups of one night in one instance. Vulo recorded group 1, Kim group 2; Lia is an officer who was in neither and
-- offline, Bob a member without the rank. After the raid every officer has both groups with number, winners and bosses, read only and counting
-- nowhere; Lia gets them later, also from an officer who only holds a copy; Bob gets and shows nothing.
local VULO, KIM, LIA, BOB = "Vulo Vultrox", "Kim Eisherz", "Lia Weide", "Bob Berg"
local OFF = { VULO, KIM, LIA }
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = LIA, rank = 2 }, { name = BOB, rank = 4 } })
C(BOB, "STUB.officer = false")
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.GuildRaids.LIMITS.guildMin = 0   -- the made-up groups do not stand in the roster (D-319: test_guild_raids_random.lua)
    STUB.item(278927, "Geläuterte Schleife", 4); STUB.item(278942, "Grabseidenmantelung", 4); STUB.item(278669, "Schwarzschlundhäcksler", 4)
    STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end
local T0 = C(VULO, "NS.ServerTime()") - 7200
-- a finished raid of that night: names of the players, awards { id, name, item, minutes, kind }
local function raid(n, id, start, lead, members, awards)
    C(n, ([[local s = { id = %q, date = date("%%Y-%%m-%%d", %d), zone = "Die Tiefengrabhügel", instanceID = 3052, start = %d, last = %d, lead = %q, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
        for _, x in ipairs(%s) do s.members[x] = { class = "MAGE", first = s.start, last = s.last } end
        for _, a in ipairs(%s) do s.awards[#s.awards + 1] = { id = a[1], name = a[2], item = a[3], t = s.start + 60 * a[4], kind = a[5], src = "Amethrax", to = "player", note = a[6] } end
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]]):format(id, start, start, start + 5400, lead, members, awards))
end
raid(VULO, "r1", T0, VULO, [[{ "Vulo Vultrox", "Shen Li", "Gz Uz", "Anna Berg" }]],
    [[{ { "aaaaaaaaaaa1", "Shen Li", 278927, 5, "MS" }, { "aaaaaaaaaaa2", "Gz Uz", 278942, 9, "OS", "geheim" } }]])
raid(KIM, "r2", T0 + 300, KIM, [[{ "Kim Eisherz", "Ole Dorn", "Mira Stein", "Gz Uz" }]],
    [[{ { "bbbbbbbbbbb1", "Ole Dorn", 278669, 7, "MS" }, { "bbbbbbbbbbb2", "Ole Dorn", 278927, 9, "MS" } }]])

local function mine(m) return m.kind == "HR" or m.kind == "HQ" or (m.prefix == "AmisiaD" and m.text:find("^1BL\tHO\t") ~= nil) end
local function shown(n) return C(n, [[local out = {}
    for _, r in ipairs(NS.GuildRaids.Raids()) do local a = {} for _, x in ipairs(r.awards) do a[#a + 1] = x.name .. ":" .. x.item end
        out[#out + 1] = (NS.GuildRaids.Number(r) or 0) .. "/" .. r.by .. "/" .. table.concat(a, ",") end
    return table.concat(out, " | ")]]) end
local function held(n) return C(n, "return NS.Count((AmisiaDB.guildRaids or { list = {} }).list)") end

-- Lia is offline
BUS.drop(function(m) return m.sender == LIA or m.target == LIA end)
C(LIA, "STUB.lia = true; NS.Set('sync.guildRaids', false)")
for _, n in ipairs({ VULO, KIM, BOB }) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(400)

-- 1. each officer has the other group, with the same numbers
assert(shown(VULO) == "2/Kim Eisherz/Ole Dorn:278669,Ole Dorn:278927", shown(VULO))
assert(shown(KIM) == "1/Vulo Vultrox/Shen Li:278927,Gz Uz:278942", shown(KIM))
assert(C(VULO, "NS.GuildRaids.Number(NS.Sessions()[1])") == 1 and C(KIM, "NS.GuildRaids.Number(NS.Sessions()[1])") == 2)
-- a member without the rank holds and shows nothing; names and items only ever go by whisper to officers
assert(held(BOB) == 0 and shown(BOB) == "")
for _, m in ipairs(BUS.sent) do
    if mine(m) then
        assert(m.sender ~= BOB and m.target ~= BOB, "not to or from a member")
        if m.chan == "GUILD" then assert(m.kind ~= "BL" and not m.text:find("%u%l+ %u%l+") and not m.text:find("2789", 1, true), m.text) end
    end
end

-- 2. it counts nowhere: neither plus-one nor the own raids
assert(C(VULO, "NS.PlusCount('Ole Dorn', 'week') == 0 and NS.PlusCount('Ole Dorn') == 0 and #NS.Sessions() == 1"))

-- 3. the page: both raids in the choice, the other one read only, the search over all
C(VULO, "NS.ShowPage('awards')")
local texts = C(VULO, "local O = NS.PageFrame('awards').officer; local out = {} for _, v in ipairs(O.raid.values) do out[#out + 1] = v.text end return out")
assert(#texts == 3 and texts[1]:find("Raid 2", 1, true) and texts[2]:find("Raid 1", 1, true) and texts[3] == "Alle Raids", table.concat(texts, " | "))
C(VULO, "local O = NS.PageFrame('awards').officer; O.raid.onPick = O.raid.onPick; NS.ShowAwards(O.raid.values[1].value); NS.Refresh()")
assert(C(VULO, "local O = NS.PageFrame('awards').officer; return O.list.rows[1].name:GetText():find('Ole Dorn', 1, true) ~= nil and O.list.rows[1].src:GetText() == 'Amethrax' and O.list.rows[1].plus:GetText() == ''"))
assert(C(VULO, "NS.PageFrame('awards').officer.sync:GetText()") == "von Kim Eisherz, nur ansehen")
C(VULO, "NS.PageFrame('awards').officer.list.rows[1]:Click()")
assert(C(VULO, "not NS.PageFrame('awards').officer.edit:IsShown() and not NS.PageFrame('awards').officer.add:IsEnabled()"), "looked at, not changed")

-- 4. a change of the recorder reaches the others, once the raid is over
C(KIM, "NS.EditAward(NS.Sessions()[1], 'bbbbbbbbbbb1', { name = 'Mira Stein' })")
C(KIM, "NS.DeleteAward(NS.Sessions()[1], 'bbbbbbbbbbb2')")
BUS.tick(400)
assert(shown(VULO) == "2/Kim Eisherz/Mira Stein:278669", shown(VULO))
local before = BUS.count(mine)
BUS.tick(600)
assert(BUS.count(mine) == before, "nothing changed, nothing sent")

-- 5. Lia logs in while Kim is away: Vulo hands on Kim's group too
BUS.drop(function(m) return m.sender == KIM or m.target == KIM end)
C(LIA, "NS.Set('sync.guildRaids', true); STUB.fire('PLAYER_LOGIN')")
BUS.tick(500)
assert(shown(LIA) == "2/Kim Eisherz/Mira Stein:278669 | 1/Vulo Vultrox/Shen Li:278927,Gz Uz:278942", shown(LIA))
BUS.drop(nil)

-- 6. two officers of one group: one raid; what only the other recorded stands with the own ones, read only
raid(LIA, "r3", T0 + 60, VULO, [[{ "Vulo Vultrox", "Shen Li", "Gz Uz", "Lia Weide" }]],
    [[{ { "aaaaaaaaaaa1", "Shen Li", 278927, 4, "MS" }, { "ccccccccccc1", "Lia Weide", 278669, 30, "MS" }, { "ccccccccccc2", "Gz Uz", 278942, 9, "OS" } }]])
BUS.tick(500)
assert(C(VULO, "#NS.GuildRaids.Raids()") == 1, "still two groups")
assert(C(VULO, "local m = NS.GuildRaids.More(NS.Sessions()[1]); return #m.awards == 1 and m.awards[1].name == 'Lia Weide'"), "only what Vulo lacks")
assert(shown(KIM) == "1/Lia Weide/Shen Li:278927,Gz Uz:278942,Lia Weide:278669", shown(KIM))

-- 7. forged: a member's offer, an unasked recording, a broken one, one that claims to be an own one
local function fire(n, prefix, text, chan, from) C(n, ("STUB.fire('CHAT_MSG_ADDON', %q, %q, %q, %q)"):format(prefix, text, chan, from)) end
local n0, hq = held(VULO), BUS.count({ kind = "HQ", sender = VULO })
fire(VULO, "Amisia", ("1HR\t1234567:89abcdef:%d"):format(T0), "GUILD", BOB)
BUS.tick(10)
assert(BUS.count({ kind = "HQ", sender = VULO }) == hq, "a member offers nothing")
C(KIM, [[NS.CommSendBlob("HO", "0000-00-05:7", { id = "0000007", at = 5, by = "Kim Eisherz", r = {} }, "WHISPER", "Vulo Vultrox")]])
BUS.tick(10)
assert(held(VULO) == n0 and C(VULO, "NS.GuildRaids.Stats().unasked") == 1, "unasked")
fire(BOB, "Amisia", "1HQ\t0000007", "WHISPER", KIM)
assert(C(KIM, "local r = NS.GuildRaids._test.build(NS.Sessions()[1]); local ok = NS.GuildRaids._test.check(r); r.a[1][2] = '|cffKim|r'; return ok and not NS.GuildRaids._test.check(r)"))
assert(C(KIM, "local r = NS.GuildRaids._test.build(NS.Sessions()[1]); r.a[1][9] = '|TX|t'; local a = NS.GuildRaids._test.check(r); r = NS.GuildRaids._test.build(NS.Sessions()[1]); r.m[1] = { 5 }; return not a and not NS.GuildRaids._test.check(r)"))
-- somebody who is no officer asks: no answer
C(BOB, "NS.CommSend('HQ', { '?', '00000000' }, 'GUILD')")
local hr = BUS.count({ kind = "HR", target = BOB })
BUS.tick(60)
assert(BUS.count({ kind = "HR", target = BOB }) == hr and hr == 0)

-- 8. the rank lost, sharing off: the others' raids are not shown; a guild of its own keeps its own (D-258)
C(LIA, "NS.Set('sync.guildRaids', false)")
assert(shown(LIA) == "")
C(LIA, "NS.Set('sync.guildRaids', true)")
C(VULO, "_G.GetGuildInfo = function() return 'Andere' end; STUB.fire('PLAYER_GUILD_UPDATE')")
assert(shown(VULO) == "" and C(VULO, "AmisiaDB.guildData.parked.Amisia.data.guildRaids ~= nil"))
C(VULO, "_G.GetGuildInfo = function() return 'Amisia' end; STUB.fire('PLAYER_GUILD_UPDATE')")
assert(shown(VULO) ~= "")
-- a /reload keeps them, a broken entry goes
C(VULO, "AmisiaDB.guildRaids.list.kaputt = { a = 1 }; NS.GuildRaidsLoaded(AmisiaDB)")
assert(C(VULO, "AmisiaDB.guildRaids.list.kaputt == nil") and shown(VULO) ~= "")
