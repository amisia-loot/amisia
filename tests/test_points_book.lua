--[[clients Vulo_Vultrox Kim_Eisherz Lia_Weide Bob_Berg]]
-- F-372, D-283: the officers' points book. Vulo, Kim and Lia are officers, Bob a member without the rank. Corrections, raids recorded by several
-- officers, prices, deleted raids, alts, settings and a new start end up the same at every officer, in any order and after an absence; nothing
-- counts twice, nothing is sent while nothing changes, and Bob neither gets nor brings anything in.
local VULO, KIM, LIA, BOB = "Vulo Vultrox", "Kim Eisherz", "Lia Weide", "Bob Berg"
local OFF = { VULO, KIM, LIA }
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 }, { name = LIA, rank = 2 }, { name = BOB, rank = 4 } })
C(BOB, "STUB.officer = false")
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false
    if NS.CRAFTERS_LIMITS then NS.CRAFTERS_LIMITS.helloMin = 1e9 end
    NS.Set("sync.guildRaids", false)
    STUB.item(278927, "Geläuterte Schleife", 4)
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

-- 1. Vulo chooses DKP and books; the others take the system over and see the same
C(VULO, "NS.Set('points.system', 'dkp'); NS.Set('points.raid', 20); NS.Set('points.boss', 0); NS.Set('points.onTime', 0)")
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', 30, 'geheimer Grund'))")
BUS.tick(200)
assert(C(KIM, "return NS.PointsSystem() == 'dkp' and NS.Get('points.raid') == 20"), "the settings arrived")
assert(C(LIA, "return NS.PointsSystem() == 'dkp'"))
same(OFF, "one correction")
assert(dump(KIM) == "Mia Sturm=30", dump(KIM))
assert(C(KIM, "local h = NS.PointsHistory('Mia Sturm'); return h[1].text:find('geheimer Grund', 1, true) ~= nil and h[1].text:find('Vulo Vultrox', 1, true) ~= nil"), "who and why")

-- 2. three officers book at the same time
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', -5, 'a'))")
C(KIM, "assert(NS.PointsAdjust('Mia Sturm', 7, 'b')); assert(NS.PointsAdjust('Ole Dorn', 11, 'c'))")
C(LIA, "assert(NS.PointsAdjust('Ole Dorn', 1, 'd'))")
BUS.tick(300)
same(OFF, "three at once")
assert(dump(VULO) == "Mia Sturm=32,Ole Dorn=12", dump(VULO))

-- 2b. a booking is there in a moment, not after a round of questions; three in a row go together
for _, n in ipairs(OFF) do C(n, "STUB.fire('PLAYER_LOGIN')") end
BUS.tick(200)
local sent = BUS.count(mine)
C(KIM, "assert(NS.PointsAdjust('Ole Dorn', 4, 'schnell')); assert(NS.PointsAdjust('Ole Dorn', -4, 'schnell')); assert(NS.PointsAdjust('Ole Dorn', 1, 'schnell'))")
local waited = 0
while waited < 30 and (dump(VULO) ~= dump(KIM) or dump(LIA) ~= dump(KIM)) do BUS.tick(0.5) waited = waited + 0.5 end
assert(waited <= 3, "at every officer within three seconds: " .. waited)
assert(C(KIM, "return NS.PointsOf('Ole Dorn').a") == 13)
BUS.tick(60)
local out = {}
for _, m in ipairs(BUS.sent) do if mine(m) then out[#out + 1] = m.sender:sub(1, 3) .. ">" .. (m.target or m.chan):sub(1, 5) .. " " .. m.text:sub(1, 24):gsub("%c", " ") end end
assert(#out - sent <= 7 and not table.concat(out, "|", sent + 1):find("KG", 1, true), "a blob to each and one checksum, no questions: " .. table.concat(out, " | ", sent + 1))
C(VULO, "assert(NS.PointsAdjust('Ole Dorn', -1, 'zurück'))")
BUS.tick(20)
same(OFF, "at once")

-- 3. nothing changed: silence but for the half-hourly checksum
BUS.tick(200)
local before = BUS.count(mine)
BUS.tick(900)
assert(BUS.count(mine) - before <= 3, "at most one checksum each: " .. (BUS.count(mine) - before))

-- 4. one raid recorded by two: Kim came later and missed Ole; a second group of that night at Lia
local T0 = C(VULO, "return math.floor(NS.ServerTime())") - 7200
local function raid(n, id, start, members, awards, inst)
    return C(n, ([=[local s = { id = %q, date = date("%%Y-%%m-%%d", %d), zone = "Grabhügel", instanceID = %d, start = %d, last = %d, guild = "Amisia",
            members = {}, loot = {}, items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {},
            points = { sys = "dkp", cfg = { raid = 20, boss = 0, time = 0, bench = 0 }, charges = {} } }
        for _, x in ipairs(%s) do s.members[x] = { class = "MAGE", first = s.start, last = s.last } end
        for _, a in ipairs(%s) do s.awards[#s.awards + 1] = { id = a[1], name = a[2], item = 278927, t = s.start + 60 * a[3], kind = "MS", src = "Amethrax", to = "player" }
            s.points.charges[a[1]] = { p = "D", n = a[4], at = s.start + 60 * a[3], by = "Vulo Vultrox" } end
        table.insert(AmisiaDB.sessions, s); NS.Fire("DATA_CHANGED"); return true]=]):format(id, start, inst or 3052, start, start + 5400, members, awards or "{}"))
end
raid(VULO, "r1", T0, [[{ "Mia Sturm", "Ole Dorn", "Anna Berg", "Gz Uz" }]], [[{ { "aaaaaaaaaaa1", "Mia Sturm", 9, 15 } }]])
raid(KIM, "r1", T0 + 900, [[{ "Mia Sturm", "Anna Berg", "Gz Uz", "Spaet Dazu" }]], [[{ { "aaaaaaaaaaa1", "Mia Sturm", 9, 15 } }]])
raid(LIA, "r2", T0 + 60, [[{ "Kuno Klar", "Lena Lang", "Tom Tal" }]])
BUS.tick(400)
same(OFF, "one raid of two, and another group")
assert(C(LIA, "return NS.PointsOf('Mia Sturm').a") == 32 + 20 - 15, dump(LIA))
assert(C(LIA, "return NS.PointsOf('Ole Dorn').a") == 12 + 20 and C(LIA, "return NS.PointsOf('Spaet Dazu').a") == 20, "each from the fuller recording")
assert(C(VULO, "return NS.PointsOf('Kuno Klar').a") == 20)

-- 5. Kim corrects the price in her recording: the newer price counts at all, Vulo's page shows it too
C(KIM, "assert(NS.SetAwardPoints(NS.Sessions()[#NS.Sessions()], 'aaaaaaaaaaa1', 5))")
BUS.tick(300)
same(OFF, "a new price")
assert(C(VULO, "return NS.PointsOf('Mia Sturm').a") == 47 and C(VULO, "return NS.AwardPoints(NS.Sessions()[#NS.Sessions()], 'aaaaaaaaaaa1').n") == 5)
-- Vulo deletes the award: it costs nothing any more
C(VULO, "assert(NS.DeleteAward(NS.Sessions()[#NS.Sessions()], 'aaaaaaaaaaa1'))")
BUS.tick(300)
same(OFF, "a deleted award")
assert(C(KIM, "return NS.PointsOf('Mia Sturm').a") == 52, dump(KIM))

-- 6. "Zählt für Punkte" off at one, on again at the other: the last word counts
C(KIM, "NS.PointsRaidOff(NS.Sessions()[#NS.Sessions()], true)")
BUS.tick(300)
same(OFF, "out of the count")
assert(C(VULO, "return NS.PointsOf('Ole Dorn').a") == 12, dump(VULO))
C(VULO, "NS.PointsRaidOff(NS.Sessions()[#NS.Sessions()], false)")
BUS.tick(300)
same(OFF, "in again")
assert(C(KIM, "return NS.PointsOf('Ole Dorn').a") == 32, dump(KIM))

-- 7. a raid that leaves the archive for age stays in the book, one deleted by hand goes (the other recording stays)
C(LIA, "NS.PointsBook.Keep(NS.Sessions()[#NS.Sessions()]); table.remove(AmisiaDB.sessions); NS.Fire('DATA_CHANGED')")
BUS.tick(200)
same(OFF, "trimmed")
assert(C(LIA, "return NS.PointsOf('Kuno Klar').a") == 20)
C(VULO, "NS.DeleteSessions({ r1 = true })")
BUS.tick(300)
same(OFF, "deleted at one")
assert(C(VULO, "return NS.PointsOf('Ole Dorn').a") == 12 and C(VULO, "return NS.PointsOf('Anna Berg').a") == 20, dump(VULO))

-- 8. alts: set by one, counted by all; taken off again
C(LIA, "assert(NS.SetAlt('Spaet Dazu', 'Ole Dorn'))")
BUS.tick(300)
same(OFF, "an alt")
assert(C(KIM, "return NS.MainOf('Spaet Dazu')") == "Ole Dorn" and C(KIM, "return NS.PointsOf('Ole Dorn').a") == 32, dump(KIM))
C(KIM, "assert(NS.ClearAlt('Spaet Dazu'))")
BUS.tick(300)
same(OFF, "an alt less")
assert(C(VULO, "return NS.MainOf('Spaet Dazu')") == "Spaet Dazu")

-- 9. Lia is away; meanwhile both others book, and she does too. Later she hears it all, although Vulo is offline then
local gone = { [LIA] = true }
BUS.drop(function(m) return gone[m.sender] or gone[m.target or ""] or false end)
C(VULO, "assert(NS.PointsAdjust('Anna Berg', 100, 'weit'))")
C(KIM, "assert(NS.PointsAdjust('Anna Berg', 10, 'weiter'))")
C(LIA, "assert(NS.PointsAdjust('Anna Berg', 1, 'allein'))")
BUS.tick(400)
same({ VULO, KIM }, "without Lia")
gone = { [VULO] = true }
C(LIA, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(500)
same({ KIM, LIA }, "Lia back, Vulo away")
assert(C(LIA, "return NS.PointsOf('Anna Berg').a") == 131, dump(LIA))
gone = {}
C(VULO, "STUB.fire('PLAYER_LOGIN')")
BUS.tick(500)
same(OFF, "all back")

-- 10. a new start: everyone at 0, nothing old comes back; /amisia punkte zurück brings it back with what came since
local old = dump(VULO)
C(KIM, "NS.PointsBook.NewStart(); NS.Fire('POINTS')")
BUS.tick(400)
same(OFF, "a new start")
assert(dump(VULO) == "", dump(VULO))
C(VULO, "assert(NS.PointsAdjust('Mia Sturm', 3, 'neu'))")
BUS.tick(300)
same(OFF, "after the new start")
assert(dump(LIA) == "Mia Sturm=3", dump(LIA))
C(LIA, "assert(NS.PointsBook.CanUndo()); assert(NS.PointsBook.NewStart(true)); NS.Fire('POINTS')")
BUS.tick(400)
same(OFF, "taken back")
assert(C(KIM, "return NS.PointsOf('Mia Sturm').a") == C(KIM, "return tonumber((" .. ("%q"):format(old) .. "):match('Mia Sturm=(%-?%d+)'))") + 3, dump(KIM) .. " / " .. old)

-- 11. Bob: nothing came to him, nothing of his counts; names and reasons never went to the guild
assert(dump(BOB) == "" and C(BOB, "return #(AmisiaDB.points and AmisiaDB.points.adj or {})") == 0, dump(BOB))
for _, m in ipairs(BUS.sent) do
    if mine(m) then
        assert(m.sender ~= BOB and m.target ~= BOB, "not to or from a member")
        if m.chan == "GUILD" then assert(m.kind == "KD" and m.text:find("%?\t%x%x%x%x%x%x%x%x"), m.text) end
    end
end
C(BOB, "NS.SelfIsOfficer = function() return true end; NS.IsOfficerView = function() return true end; NS.MayOfficerView = NS.IsOfficerView; NS.Set('points.system', 'dkp')")
C(BOB, "assert(NS.PointsAdjust('Bob Berg', 5000, 'gefälscht'))")
BUS.tick(400)
assert(C(VULO, "return NS.PointsOf('Bob Berg').a") == 0 and C(KIM, "return NS.PointsOf('Bob Berg').a") == 0, "a member's book is not heard")
same(OFF, "after Bob")
print("points book ok")
