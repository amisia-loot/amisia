--[[clients Vulo_Vultrox Kim_Eisherz Lia_Weide Bob_Berg]]
-- The hard cases of the points book (F-372, D-283), each found by a review of 2026-12-25: taken back twice, a booking made while away, the cap between
-- two recordings of one raid, a client that crashed, no points table yet, marks of an old standing, raids without a guild's name, a raid cut in
-- two, two guilds, settings, a week too big for a message.
local VULO, KIM, LIA, BOB = "Vulo Vultrox", "Kim Eisherz", "Lia Weide", "Bob Berg"
local OFF = { VULO, KIM, LIA }
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = LIA, rank = 2 }, { name = BOB, rank = 4 } })
C(BOB, "STUB.officer = false")
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.Set("sync.guildRaids", false)
    STUB.item(278927, "Geläuterte Schleife", 4)
    STUB.guildName = "Amisia"; _G.GetGuildInfo = function() return STUB.guildName end
    STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end

local function mine(m) return m.kind == "KD" or (m.prefix == "AmisiaD" and m.text:find("^1BL\tK[BG]\t") ~= nil) end
local function dump(n) return C(n, [[local out = {}
    for _, e in ipairs(NS.PointsStandings({ sys = "dkp" })) do if e.a ~= 0 then out[#out + 1] = e.name .. "=" .. e.a end end
    return table.concat(out, ",")]]) end
local function digest(n) return C(n, "return NS.PointsBook.Digest() or ''") end
local function same(list, what)
    for _, n in ipairs(list) do
        assert(dump(n) == dump(list[1]), what .. ": " .. list[1] .. " " .. dump(list[1]) .. " | " .. n .. " " .. dump(n))
        assert(digest(n) == digest(list[1]), what .. ": the books differ, " .. n)
    end
end

local function raid(n, id, start, members, awards, inst)
    return C(n, ([=[local s = { id = %q, date = date("%%Y-%%m-%%d", %d), zone = "Grabhügel", instanceID = %d, start = %d, last = %d, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {},
            points = { sys = "dkp", cfg = { raid = 20, boss = 3, time = 0, bench = 0 }, charges = {} } }
        for _, x in ipairs(%s) do s.members[x] = { class = "MAGE", first = s.start, last = s.last } end
        for _, a in ipairs(%s) do s.awards[#s.awards + 1] = { id = a[1], name = a[2], item = 278927, t = s.start + 60 * a[3], kind = "MS", src = "Amethrax", to = "player" }
            s.points.charges[a[1]] = { p = "D", n = a[4], at = s.start + 60 * a[3], by = "Vulo Vultrox" } end
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]=]):format(id, start, inst or 3052, start, start + 5400, members, awards or "{}"))
end

local T0 = C(VULO, "return math.floor(NS.ServerTime())") - 7200
local P4 = [[{ "Mia Sturm", "Ole Dorn", "Anna Berg", "Gz Uz" }]]
local gone = {}
BUS.drop(function(m) return gone[m.sender] or gone[m.target or ""] or false end)
-- every client as new: no points, no raids, no alts, the defaults; then DKP with 20 per raid from Vulo unless raw
local function fresh(raw)
    gone = {}
    BUS.tick(130)
    for _, n in ipairs(CLIENTS) do C(n, [[AmisiaDB.points, AmisiaDB.alts, AmisiaDB.sessions = nil, nil, {}
        AmisiaDB.guildData.parked = {}
        NS.Fire("GUILD_DATA"); NS.Fire("DATA_CHANGED"); return true]]) end
    BUS.tick(130)
    for _, n in ipairs(OFF) do C(n, "AmisiaDB.points = nil; NS.Fire('GUILD_DATA'); STUB.fire('PLAYER_LOGIN')") end
    BUS.tick(100)
    assert(C(VULO, "return NS.PointsSystem()") == "roll" and dump(KIM) == "", "fresh")
    if raw then return end
    C(VULO, "NS.Set('points.system', 'dkp'); NS.Set('points.raid', 20)")
    BUS.tick(20)
    assert(C(LIA, "return NS.PointsSystem()") == "dkp", "settings")
end
local function of(n, who) return C(n, ("return NS.PointsOf(%q).a"):format(who)) end
local LAST = "NS.Sessions()[#NS.Sessions()]"

-- 1. taken back by two officers: once
fresh()
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', 30, 'a'))"); BUS.tick(20)
C(VULO, "NS.PointsBook.NewStart()"); BUS.tick(20)
same(OFF, "anew"); assert(dump(KIM) == "", dump(KIM))
C(KIM, "assert(NS.PointsBook.NewStart(true))"); BUS.tick(20)
same(OFF, "back"); assert(of(LIA, "Mia Sturm") == 30)
for _, n in ipairs(OFF) do assert(C(n, "return NS.PointsBook.CanUndo() == false and NS.PointsBook.NewStart(true) == false"), "nothing left to take back, " .. n) end
-- a second new start, taken back, leads to the state after the first
C(VULO, "NS.PointsBook.NewStart()"); BUS.tick(20)
C(LIA, "assert(NS.PointsAdjust('Ole Dorn', 4, 'b'))"); BUS.tick(20)
C(KIM, "NS.PointsBook.NewStart()"); BUS.tick(20)
C(LIA, "assert(NS.PointsBook.NewStart(true))"); BUS.tick(20)
same(OFF, "the last one only"); assert(dump(VULO) == "Ole Dorn=4", dump(VULO))

-- 2. booked while nobody was there, a new start and its undoing meanwhile: the booking stays
fresh()
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', 30, 'a'))"); BUS.tick(20)
gone = { [KIM] = true }
C(KIM, "assert(NS.PointsAdjust('Ole Dorn', 10, 'allein'))"); BUS.tick(20)
C(VULO, "NS.PointsBook.NewStart()"); BUS.tick(60)
C(VULO, "assert(NS.PointsBook.NewStart(true))"); BUS.tick(60)
gone = {}
C(KIM, "STUB.fire('PLAYER_LOGIN')"); BUS.tick(300)
same(OFF, "Kim back"); assert(of(VULO, "Ole Dorn") == 10 and of(KIM, "Mia Sturm") == 30, dump(VULO))
-- the 30 days are over: nothing to take back, the old entries go, the standing stays
C(VULO, "NS.PointsBook.NewStart()"); BUS.tick(60)
for _, n in ipairs(CLIENTS) do C(n, "STUB.now = STUB.now + 32 * 86400") end
for _, n in ipairs(OFF) do C(n, "STUB.fire('PLAYER_LOGIN'); NS.PointsAdjust('Anna Berg', 1, 'x')") end
BUS.tick(300)
same(OFF, "a month later"); assert(dump(KIM) == "Anna Berg=3" and C(KIM, "return NS.PointsBook.CanUndo()") == false, dump(KIM))
assert(C(KIM, "NS.PointsBook.Loaded(AmisiaDB.points); return #AmisiaDB.points.adj") == 3)
T0 = C(VULO, "return math.floor(NS.ServerTime())") - 7200

-- 3. the cap falls between two recordings of one raid: still once
fresh()
for k = 1, 5 do raid(VULO, "r" .. k, T0 - 86400 * (20 - 3 * k), P4) raid(KIM, "r" .. k, T0 - 86400 * (20 - 3 * k) + 900, P4) end
BUS.tick(400)
same(OFF, "five raids"); assert(of(LIA, "Mia Sturm") == 100, dump(LIA))
for _, n in ipairs(OFF) do C(n, "NS.PointsBook.LIMITS.raids = 9") end
C(LIA, "assert(NS.PointsAdjust('Zz Top', 1, 'x'))"); BUS.tick(300)
same(OFF, "folded"); assert(of(LIA, "Mia Sturm") == 100 and C(LIA, "return NS.PointsBook.Start('dkp') ~= nil"), dump(LIA))
for _, n in ipairs(OFF) do C(n, "NS.PointsBook.LIMITS.raids = 400") end

-- 4. a crash: Vulo's file is from before a new price, then from before a deletion
fresh()
raid(VULO, "r1", T0, P4, [[{ { "aaaaaaaaaaa1", "Mia Sturm", 9, 15 } }]]); BUS.tick(60)
C(VULO, "SNAP, SNAPS = STUB.dump(AmisiaDB.points), STUB.dump(" .. LAST .. ")")
C(VULO, "assert(NS.SetAwardPoints(" .. LAST .. ", 'aaaaaaaaaaa1', 5))"); BUS.tick(60)
assert(of(KIM, "Mia Sturm") == 15, dump(KIM))
C(VULO, "AmisiaDB.points = loadstring('return ' .. SNAP)(); AmisiaDB.sessions = { loadstring('return ' .. SNAPS)() }; NS.PointsBook.Loaded(AmisiaDB.points); NS.Fire('DATA_CHANGED'); STUB.fire('PLAYER_LOGIN')")
BUS.tick(400)
same(OFF, "after the crash"); assert(of(VULO, "Mia Sturm") == 15, dump(VULO))
C(VULO, "NS.DeleteSessions({ r1 = true })"); BUS.tick(60)
assert(dump(KIM) == "", dump(KIM))
C(VULO, "AmisiaDB.points = loadstring('return ' .. SNAP)(); AmisiaDB.sessions = { loadstring('return ' .. SNAPS)() }; NS.PointsBook.Loaded(AmisiaDB.points); NS.Fire('DATA_CHANGED'); STUB.fire('PLAYER_LOGIN')")
BUS.tick(400)
same(OFF, "a deleted raid after the crash"); assert(dump(VULO) == "", "deleted stays deleted: " .. dump(VULO))
-- the file of the crash holds only the first boss, the others the whole raid: the whole one counts, a price of afterwards too
fresh()
C(VULO, "NS.Set('points.boss', 3)"); BUS.tick(20)
raid(VULO, "r1", T0, P4)
C(VULO, ([[local s = NS.Sessions()[1]; s.last = %d; s.kills = { { enc = 1, name = "Eins", t = %d, ok = true, who = { "Mia Sturm" } } }
    SNAPS = STUB.dump(s); SNAP = STUB.dump(AmisiaDB.points)
    for i = 2, 5 do s.kills[i] = { enc = i, name = "B" .. i, t = %d + i, ok = true, who = { "Mia Sturm" } } end
    s.last = %d; NS.Fire("DATA_CHANGED")]]):format(T0 + 600, T0 + 500, T0 + 700, T0 + 5400))
BUS.tick(60)
assert(of(KIM, "Mia Sturm") == 35, dump(KIM))
C(VULO, "AmisiaDB.points = loadstring('return ' .. SNAP)(); AmisiaDB.sessions = { loadstring('return ' .. SNAPS)() }; NS.PointsBook.Loaded(AmisiaDB.points); NS.Fire('DATA_CHANGED'); STUB.fire('PLAYER_LOGIN')")
BUS.tick(400)
same(OFF, "half a recording after the crash"); assert(of(KIM, "Mia Sturm") == 35 and of(VULO, "Ole Dorn") == 20, dump(KIM))
C(VULO, "NS.DeleteSessions({ r1 = true })"); BUS.tick(60)
same(OFF, "and deleted"); assert(dump(LIA) == "", dump(LIA))

-- a crash while the raid runs: back in it with the file of the first boss, the raid goes on; every boss counts, also after a second crash
local function boss(k) return ([[local s = %s; s.kills[#s.kills + 1] = { enc = %d, name = "B%d", t = s.start + %d, ok = true, who = { "Mia Sturm", "Ole Dorn" } }
    s.last = s.start + %d; NS.Fire("DATA_CHANGED")]]):format(LAST, k, k, k * 600, k * 600) end
local function crash() C(VULO, "AmisiaDB.points = loadstring('return ' .. SNAP)(); AmisiaDB.sessions = { loadstring('return ' .. SNAPS)() }; NS.PointsBook.Loaded(AmisiaDB.points); NS.Active = function() return "
    .. LAST .. " end; NS.Fire('DATA_CHANGED'); NS.Fire('RECORDING', NS.Active()); STUB.fire('PLAYER_LOGIN')") end
local function over() C(VULO, "NS.Active = ACTIVE; NS.Fire('DATA_CHANGED'); NS.Fire('RECORDING', nil, " .. LAST .. ")") end
C(VULO, "ACTIVE = NS.Active")
fresh()
C(VULO, "NS.Set('points.boss', 3)"); BUS.tick(20)
C(VULO, "NS.Active = function() return " .. LAST .. " end")
raid(VULO, "r1", T0, P4); C(VULO, boss(1))
C(VULO, "SNAP, SNAPS = STUB.dump(AmisiaDB.points), STUB.dump(" .. LAST .. ")")
for k = 2, 5 do C(VULO, boss(k)) end
over(); BUS.tick(60)
same(OFF, "the raid stopped"); assert(of(KIM, "Mia Sturm") == 35, dump(KIM))
crash(); BUS.tick(200)
assert(of(KIM, "Mia Sturm") == 35 and of(VULO, "Mia Sturm") == 35, "back in the raid: " .. dump(VULO))
C(VULO, boss(6)); over(); BUS.tick(200)
same(OFF, "one boss more"); assert(of(KIM, "Mia Sturm") == 38 and of(VULO, "Ole Dorn") == 38 and of(LIA, "Anna Berg") == 20, dump(KIM))
assert(C(VULO, "local n = 0; for _, h in ipairs(NS.PointsHistory('Mia Sturm')) do n = n + h.n end; return n") == 38, "the history adds up")
crash(); BUS.tick(200)
C(VULO, boss(7)); over(); BUS.tick(200)
same(OFF, "a second crash"); assert(of(KIM, "Mia Sturm") == 41 and of(VULO, "Mia Sturm") == 41, dump(KIM))
-- taken out of the points: every part of it, and back in
C(VULO, "NS.PointsRaidOff(" .. LAST .. ", true)"); BUS.tick(60)
same(OFF, "taken out"); assert(dump(KIM) == "", dump(KIM))
C(VULO, "NS.PointsRaidOff(" .. LAST .. ", false)"); BUS.tick(60)
same(OFF, "back in"); assert(of(KIM, "Mia Sturm") == 41, dump(KIM))
C(VULO, "NS.DeleteSessions({ r1 = true })"); BUS.tick(60)
same(OFF, "every part deleted"); assert(dump(LIA) == "", dump(LIA))
-- resumed without a crash: one record
fresh()
C(VULO, "NS.Set('points.boss', 3)"); BUS.tick(20)
raid(VULO, "r1", T0, P4); C(VULO, boss(1)); BUS.tick(60)
C(VULO, "NS.Active = function() return " .. LAST .. " end; NS.Fire('RECORDING', NS.Active()); STUB.fire('PLAYER_LOGIN')"); BUS.tick(200)
C(VULO, boss(2)); over(); BUS.tick(200)
same(OFF, "resumed"); assert(of(KIM, "Mia Sturm") == 26 and C(VULO, "return " .. LAST .. ".points.cut") == nil and C(KIM, "return NS.Count(AmisiaDB.points.raids)") == 1, dump(KIM))

-- 5. raids only, no points table yet
fresh(true)
for _, n in ipairs(OFF) do C(n, "AmisiaDB.points = nil") end
raid(VULO, "r1", T0, P4); raid(LIA, "r2", T0 - 86400 * 3, [[{ "Kuno Klar", "Lena Lang", "Tom Tal" }]])
for _, n in ipairs(OFF) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(300)
same(OFF, "raids only"); assert(dump(KIM):find("Mia Sturm=20", 1, true) and dump(VULO):find("Kuno Klar=20", 1, true), dump(KIM))

-- 6. a raid the old standing did not hold, deleted: gone everywhere, and then silence
fresh()
for _, n in ipairs(OFF) do C(n, ("NS.PointsBook.Book(true).base.dkp = { asOf = %d, by = '?', list = { ['mia sturm'] = { name = 'Mia Sturm', a = 100, b = 0 } } }; NS.Fire('POINTS')"):format(T0 + 3600)) end
raid(VULO, "r1", T0, P4); C(VULO, (LAST .. ".points.x = %d; NS.Fire('DATA_CHANGED')"):format(T0 + 3600)); BUS.tick(60)
same(OFF, "beside the old standing"); assert(of(KIM, "Mia Sturm") == 120, dump(KIM))
C(VULO, "NS.DeleteSessions({ r1 = true })"); BUS.tick(200)
same(OFF, "deleted"); assert(of(LIA, "Mia Sturm") == 100, dump(LIA))
local before = BUS.count(mine); BUS.tick(900)
assert(BUS.count(mine) - before <= 3, "silence: " .. (BUS.count(mine) - before))

-- 7. a raid that names no guild
fresh()
raid(VULO, "r1", T0, [[{ "Vulo Vultrox", "Kim Eisherz", "Ole Dorn", "Anna Berg" }]]); C(VULO, LAST .. ".guild = nil; NS.Fire('DATA_CHANGED')"); BUS.tick(60)
same(OFF, "no guild's name"); assert(of(KIM, "Ole Dorn") == 20 and C(VULO, "return " .. LAST .. ".guild") == "Amisia", dump(KIM))
-- hardly anybody of the guild: another group's raid, it counts nowhere, not at its recorder either
raid(VULO, "r2", T0 - 9000, P4, nil, 77); C(VULO, LAST .. ".guild = nil; NS.Fire('DATA_CHANGED')"); BUS.tick(60)
same(OFF, "somebody else's raid"); assert(of(VULO, "Ole Dorn") == 20 and of(VULO, "Mia Sturm") == 0, dump(VULO))

-- looked at before it was set aside: gone from the page at once
raid(VULO, "r3", T0 - 20000, [[{ "Fremd Eins", "Fremd Zwei" }]], nil, 78); C(VULO, LAST .. ".guild = nil; NS.Fire('DATA_CHANGED')")
assert(of(VULO, "Fremd Eins") == 20); BUS.tick(60)
assert(C(VULO, "return " .. LAST .. ".points.out") and of(VULO, "Fremd Eins") == 0, dump(VULO))
-- looked at before the client named the guild: the other guild's raid goes with the name
fresh()
raid(VULO, "r1", T0, P4)
C(VULO, LAST .. ".guild = 'Andere'; STUB.guildName, STUB.inGuild = nil, false; NS.GuildDataReady(); STUB.inGuild = nil; NS.Fire('DATA_CHANGED')")
local early = dump(VULO)
C(VULO, "STUB.guildName = 'Amisia'; STUB.fire('GUILD_ROSTER_UPDATE')")
assert(early ~= "" and dump(VULO) == "", early .. " | " .. dump(VULO))

-- 8. a new start while Kim's raid runs: her raid counts whole
fresh()
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', 30, 'a'))"); BUS.tick(20)
local n0 = C(KIM, "return math.floor(NS.ServerTime())")
C(VULO, "NS.PointsBook.NewStart()"); BUS.tick(20)
raid(KIM, "r1", n0 - 1800, P4); C(KIM, LAST .. ".last = math.floor(NS.ServerTime()); NS.Fire('DATA_CHANGED')"); BUS.tick(60)
same(OFF, "a raid ran on"); assert(dump(VULO):find("Mia Sturm=20", 1, true) and of(LIA, "Ole Dorn") == 20, dump(VULO))

-- over before the new start: it stays out, also when the clock ran ahead, and entering again begins a new recording
fresh()
raid(VULO, "r1", T0, P4); C(VULO, LAST .. ".last = math.floor(NS.ServerTime()) + 90; NS.Fire('DATA_CHANGED')"); BUS.tick(20)
C(VULO, "NS.PointsBook.NewStart()"); BUS.tick(120)
same(OFF, "over"); assert(dump(KIM) == "" and C(VULO, "return NS.PointsBook.Closed(" .. LAST .. ")"), dump(KIM))

-- 9. Vulo's recording cut in two: the bonus once, every boss
fresh()
raid(KIM, "k1", T0, P4); raid(VULO, "v1", T0, P4); raid(VULO, "v2", T0 + 3600, P4)
C(VULO, ([[local a, b = NS.Sessions()[1], NS.Sessions()[2]
    a.kills = { { enc = 1, name = "Eins", t = %d, ok = true, who = { "Mia Sturm" } } }
    b.kills = { { enc = 2, name = "Zwei", t = %d, ok = true, who = { "Mia Sturm", "Ole Dorn" } } }
    NS.Fire("DATA_CHANGED")]]):format(T0 + 60, T0 + 3700))
BUS.tick(60)
same(OFF, "cut in two"); assert(of(KIM, "Mia Sturm") == 26 and of(KIM, "Ole Dorn") == 23 and of(VULO, "Anna Berg") == 20, dump(KIM))
assert(C(VULO, "local n = 0; for _, h in ipairs(NS.PointsHistory('Mia Sturm')) do n = n + h.n end; return n") == 26, "the history adds up")

-- 10. an officer in two guilds: the settings and alts of one never reach the other
fresh()
C(VULO, "assert(NS.SetAlt('Geheim Twink', 'Geheim Main'))"); BUS.tick(20)
gone = { [VULO] = true }
for _, n in ipairs({ KIM, LIA }) do C(n, "AmisiaDB.points, AmisiaDB.alts = nil, nil; NS.Fire('GUILD_DATA'); STUB.guildName = 'Andere'; STUB.fire('PLAYER_GUILD_UPDATE')") end
C(VULO, "STUB.guildName = 'Andere'; STUB.fire('PLAYER_GUILD_UPDATE')"); BUS.tick(20)
gone = {}
assert(C(VULO, "return NS.PointsSystem() == 'roll' and NS.Get('points.raid') == 10 and NS.MainOf('Geheim Twink') == 'Geheim Twink'"), "the defaults there")
for _, n in ipairs(OFF) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(300)
assert(C(KIM, "return NS.PointsSystem() == 'roll' and NS.MainOf('Geheim Twink') == 'Geheim Twink'"), "nothing came over")
C(VULO, "STUB.guildName = 'Amisia'; STUB.fire('PLAYER_GUILD_UPDATE')")
assert(C(VULO, "return NS.PointsSystem() == 'dkp' and NS.Get('points.raid') == 20 and NS.MainOf('Geheim Twink') == 'Geheim Main'"), "and back")
for _, n in ipairs(OFF) do C(n, "STUB.guildName = 'Amisia'; STUB.fire('PLAYER_GUILD_UPDATE')") end

-- 11. settings: only what somebody set, the last word per setting; a general reset leaves them; a dragged slider goes once
fresh()
C(VULO, "NS.Set('points.boss', 7)"); BUS.tick(20)
C(LIA, "AmisiaDB.points = nil; NS.Fire('GUILD_DATA')")
C(LIA, "NS.Set('points.system', 'dkp')"); BUS.tick(200)
for _, n in ipairs(OFF) do assert(C(n, "return NS.PointsSystem() .. NS.Get('points.raid') .. '/' .. NS.Get('points.boss')") == "dkp20/7", n) end
C(LIA, "NS.ResetSections(NS.schema, true)"); BUS.tick(60)
for _, n in ipairs(OFF) do assert(C(n, "return NS.PointsSystem() .. NS.Get('points.raid') .. '/' .. NS.Get('points.boss')") == "dkp20/7", "after a reset, " .. n) end
C(KIM, "for i = 1, 900 do NS.Set('points.price', i) end"); BUS.tick(20)
assert(C(VULO, "return NS.Get('points.price')") == 900 and C(KIM, "return AmisiaDB.points.cfg.price.at <= NS.ServerTime() + 1"), "the slider")

-- two settings within a second at two officers: both stay
C(LIA, "NS.Set('points.bench', 3)"); BUS.tick(1.1)
C(VULO, "NS.Set('points.boss', 9)"); BUS.tick(30)
for _, n in ipairs(OFF) do assert(C(n, "return NS.Get('points.boss') .. '/' .. NS.Get('points.bench')") == "9/3", n) end
-- a book first filled in this session: a booking lost for a minute comes with the half-hourly comparison
fresh()
gone = { [KIM] = true }
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', 30, 'a'))"); BUS.tick(60)
gone = {}
BUS.tick(2100)
same(OFF, "half an hour later"); assert(of(KIM, "Mia Sturm") == 30, dump(KIM))

-- 12. a week too big for one message, and one raid too big for any: the others come all the same
fresh()
for _, n in ipairs(OFF) do C(n, [[local send = NS.CommSendBlob
    REAL_SEND = REAL_SEND or send
    NS.CommSendBlob = function(art, key, tbl, ...)
        local r = art == "KB" and tbl.r or {}
        local big = #r > 1
        for _, x in ipairs(r) do if x.i == 666 then big = true end end
        if big then return nil, "Daten zu groß." end
        return REAL_SEND(art, key, tbl, ...)
    end]]) end
for k = 1, 5 do raid(VULO, "b" .. k, T0 - k * 60, P4, nil, 3000 + k) end
raid(VULO, "huge", T0 - 400, P4, nil, 666)
raid(VULO, "old", T0 - 86400 * 30, [[{ "Kuno Klar", "Lena Lang", "Tom Tal" }]])
BUS.tick(900)
assert(of(KIM, "Mia Sturm") == 100 and of(LIA, "Mia Sturm") == 100 and of(KIM, "Kuno Klar") == 20, dump(KIM))
for _, n in ipairs(OFF) do C(n, "NS.CommSendBlob = REAL_SEND") end
print("points book cases ok")
