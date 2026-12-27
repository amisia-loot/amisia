--[[clients Vulo_Sturmwind Kim_Eisherz Pug]]
-- The SR round (F-309, spec 2026-12-15-sr-fenster, D-233): Vulo Sturmwind (officer, raid leader) starts a round for
-- Barrow Deeps; Kim Eisherz (guild raider) and Pug (outside the guild) reserve in the window's logic, Pug also by
-- whisper; limits, doubles, taking back, closing, a hidden round, the lockdown, a /reload and a raider who tries to
-- run a round of his own.
local VULO, KIM, PUG = "Vulo Sturmwind", "Kim Eisherz", "Pug"
local A, B, C3, D4 = 900001, 900002, 900003, 900004

BUS.setRaid({ VULO, KIM, PUG })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 4 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        if not STUB.officer then NS.Set("ui.view", "raider") end
        if STUB.player == "Pug" then STUB.inGuild = false end
        STUB.leader = STUB.player == "Vulo Sturmwind"
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        STUB.item(900001, "Kette des Frostes", 4)
        STUB.item(900002, "Ring der Tiefe", 4)
        STUB.item(900003, "Umhang der Gruft", 4)
        STUB.item(900004, "Stab des Grabes", 4)
        STUB.fire("GUILD_ROSTER_UPDATE")
        STUB.fire("PLAYER_LOGIN")
        STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(5)

-- the raid's loot from the core data: the nine bosses of Barrow Deeps in the game's order, some with items
assert(C(VULO, "#NS.SRRound.Loot('barrow').bosses") == 9, "nine bosses")
assert(C(VULO, "NS.SRRound.Loot('barrow').bosses[1].name") == "Chillhowl")
assert(C(VULO, "#NS.SRRound.Loot('barrow').bosses[1].items") > 0, "Chillhowl has loot")
assert(C(VULO, "#NS.SRRound.Loot('barrow').bosses[9].items") > 0, "Umbrinoth (no NPC id) has loot from the raid tables (F-319)")
assert(C(VULO, "NS.SRRound.Raids()[1] ~= nil"), "raids to choose")

-- only the officer or the raid's lead may start; a raider is refused
assert(C(KIM, "NS.SRRound.CanHost()") == false)
assert(C(KIM, "NS.SRRound.Start({ key = 'barrow', max = 2 })") == nil, "a raider starts nothing")

-- Vulo starts: the raid line, the state; Kim and Pug hear it, ask, and their windows open
assert(C(VULO, "NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(5)
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do
    if c.chan == "RAID" and c.text:find("SR-Runde für Barrow Deeps offen: 2 SRs je Raider", 1, true) then return true end end]]), "announced")
assert(BUS.count({ kind = "SS", sender = VULO, chan = "RAID" }) >= 1)
for _, who in ipairs({ KIM, PUG }) do
    assert(C(who, "NS.SRRound.View() and NS.SRRound.View().hostName") == VULO, who .. " heard the round")
    assert(C(who, "NS.SRRound.View().open") == true and C(who, "NS.SRRound.View().left") == 2, who .. " has 2 free")
    assert(C(who, "NS.SRRound.Window.Shown()") == true, who .. "'s window opened")
end
assert(C(VULO, "AmisiaDB.softres.src") == "round" and C(VULO, "AmisiaDB.softres.round.key") == "barrow")

-- Kim reserves A: his window, the host's list, Pug's view
assert(C(KIM, ("return NS.SRRound.Request('+', %d)"):format(A)) == true)
assert(C(KIM, ("return NS.SRRound.View().pending[%d] ~= nil"):format(A)), "waiting for the answer")
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View().left") == 1 and C(KIM, "NS.SRRound.View().mine[1]") == A, "Kim: reserved, 1 free")
assert(C(KIM, ("return NS.SRRound.View().pending[%d] == nil"):format(A)))
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "on the host's list: rolls see it")
assert(C(PUG, ("return NS.SRRound.View().items[%d][1]"):format(A)) == KIM, "Pug sees Kim's SR")

-- a second one, then a third is refused (2 of 2)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View().left") == 0)
assert(select(2, C(KIM, ("return NS.SRRound.Request('+', %d)"):format(C3))) == C(KIM, "NS.SRRound.RESULT.FULL"), "full: said at once")
C(KIM, ("NS.CommSend('SW', { '%d', '+', '%d' }, 'WHISPER', %q)"):format(C(VULO, "AmisiaDB.softres.round.id"), C3, VULO))
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View().result.res") == C(KIM, "NS.SRRound.RESULT.FULL"), "the host refuses it too")
assert(C(VULO, "AmisiaDB.softres.count") == 2, "nothing more taken")
-- back with B, then A again is a double (not allowed in this round)
C(KIM, ("NS.SRRound.Request('-', %d)"):format(B))
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View().left") == 1 and C(VULO, "AmisiaDB.softres.count") == 1, "taken back")
assert(select(2, C(KIM, ("return NS.SRRound.Request('+', %d)"):format(A))) == C(KIM, "NS.SRRound.RESULT.DUP"), "no doubles")
-- F-385: a click shows at once, and the next ones do not wait for the answer: B, taken back, D4 instead
C(KIM, ("local R = NS.SRRound; R.Request('+', %d); R.Request('-', %d); R.Request('+', %d)"):format(B, B, D4))
assert(C(KIM, "NS.SRRound.View().left") == 0 and C(KIM, ("return NS.SRRound.View().items[%d][1]"):format(D4)) == KIM, "shown before the answer")
assert(C(KIM, ("return NS.SRRound.View().items[%d] == nil"):format(B)) and C(KIM, "#NS.SRRound.View().mine") == 2)
BUS.tick(3)
assert(C(KIM, "next(NS.SRRound.View().pending) == nil") and C(VULO, ("return NS.ReservedBy(%d)[1]"):format(D4)) == KIM, "and the lead has the same")
assert(C(VULO, ("return #NS.ReservedBy(%d)"):format(B)) == 0)
C(KIM, ("NS.SRRound.Request('-', %d)"):format(D4))
BUS.tick(3)

-- Pug without the window: a whisper reserves and takes back
C(VULO, [[STUB.chat = {}
    STUB.fire("CHAT_MSG_WHISPER", "!sr |cffa335ee|Hitem:900003::::::::60:::::|h[Umhang der Gruft]|h|r", "Pug")]])
BUS.tick(2)
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do
    if c.chan == "WHISPER" and c.target == "Pug" and c.text:find("Reserviert:", 1, true) and c.text:find("(1 von 2)", 1, true) then return true end end]]),
    "the whispered answer")
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(C3)) == PUG, "Pug on the list")
assert(C(KIM, ("return NS.SRRound.View().items[%d][1]"):format(C3)) == PUG, "Kim sees Pug's")
C(VULO, [[STUB.fire("CHAT_MSG_WHISPER", "!sr weg |cffa335ee|Hitem:900003::::::::60:::::|h[Umhang der Gruft]|h|r", "Pug")]])
BUS.tick(2)
assert(C(VULO, ("return #NS.ReservedBy(%d)"):format(C3)) == 0, "taken back by whisper")
assert(C(KIM, ("return NS.SRRound.View().items[%d] == nil"):format(C3)), "and gone for Kim")

-- the raid's views and the host's list are the same
C(PUG, ("NS.SRRound.Request('+', %d)"):format(D4))
BUS.tick(3)
assert(C(PUG, "NS.SRRound.View().items[900004][1]") == PUG and C(KIM, "NS.SRRound.View().items[900004][1]") == PUG)

-- "nothing wanted": Pug takes his back and says so; he is no longer missing on the host's check
C(PUG, ("NS.SRRound.Request('-', %d)"):format(D4))
BUS.tick(3)
C(PUG, "NS.SRRound.Request('n', 0)")
BUS.tick(3)
assert(C(VULO, "AmisiaDB.softres.round.none['Pug']") == true)
assert(C(PUG, "NS.SRRound.View().none") == true)
assert(C(VULO, [[local c = NS.SoftResCheck(AmisiaDB.softres, { "Vulo Sturmwind", "Kim Eisherz", "Pug" })
    for _, m in ipairs(c.missing) do if m == "Pug" then return false end end return true]]), "Pug is not missing")

-- a long list of one item goes over several SI messages; the raiders end with the host's whole list
C(VULO, [[local sr = AmisiaDB.softres
    for i = 1, 30 do
        local n = "Raider " .. string.char(64 + i) .. "bcdefghijklmnop"
        sr.byItem[900001][#sr.byItem[900001] + 1] = n
        sr.count = sr.count + 1
    end
    table.sort(sr.byItem[900001])]])
BUS.tick(75)
assert(C(PUG, "#NS.SRRound.View().items[900001]") == 31, "all 31 names arrived")
assert(BUS.count(function(m) return m.kind == "SI" and m.text:find("\ta\t", 1, true) ~= nil end) > 0, "in parts")
assert(#C(PUG, "return NS.SRRound.View().items[900001][31]") > 0)
C(VULO, [[local sr = AmisiaDB.softres
    local keep = {}
    for _, n in ipairs(sr.byItem[900001]) do if not n:find("^Raider ") then keep[#keep + 1] = n end end
    sr.byItem[900001], sr.count = keep, sr.count - 30]])
BUS.tick(75)
assert(C(PUG, "#NS.SRRound.View().items[900001]") == 1, "back to one")

-- a raider (no lead, no officer) announcing a round of his own is not taken
C(KIM, [[NS.CommSend("SS", { tostring(NS.ServerTime() + 5), "barrow", "3", "-", "-", "o", "-", "0" }, "RAID")]])
BUS.tick(3)
assert(C(PUG, "NS.SRRound.View().hostName") == VULO, "still Vulo's round")

-- the lockdown: no request goes, the window says why
BUS.lock(true)
assert(select(2, C(KIM, ("return NS.SRRound.Request('+', %d)"):format(C3))) == "Im Bosskampf nicht möglich.")
BUS.lock(false)

-- closing: the raid line, the windows show it, requests are refused
C(VULO, "STUB.chat = {}; NS.SRRound.Close()")
BUS.tick(3)
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do if c.chan == "RAID" and c.text:find("SR-Runde geschlossen: 1 Reservierungen von 1 Raidern.", 1, true) then return true end end]]),
    "closed line")
assert(C(KIM, "NS.SRRound.View().open") == false)
assert(select(2, C(KIM, ("return NS.SRRound.Request('+', %d)"):format(C3))) == "Die SR-Runde ist geschlossen.")
-- the whisper of a closed round falls through to the normal "!sr" answer
C(VULO, [[STUB.chat = {}; STUB.fire("CHAT_MSG_WHISPER", "!sr |cffa335ee|Hitem:900001::::::::60:::::|h[Kette des Frostes]|h|r", "Pug")]])
BUS.tick(2)
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do if c.target == "Pug" and c.text:find("reserviert von Kim Eisherz", 1, true) then return true end end]]),
    "the question is answered as before")

-- opened again; a /reload of Kim finds the round again within a minute
C(VULO, "NS.SRRound.Reopen()")
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View().open") == true)
BUS.reload(KIM)
C(KIM, [[STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(65)
assert(C(KIM, "NS.SRRound.View() and NS.SRRound.View().mine[1]") == A, "after a /reload")

-- the end of its time closes it by itself
C(VULO, "NS.SRRound.Finish()")
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View() == nil") and C(PUG, "NS.SRRound.View() == nil"), "ended: no round any more")
assert(C(VULO, "AmisiaDB.softres.round == nil and NS.ReservedBy(900001)[1] == 'Kim Eisherz'"), "the list stays")
assert(C(VULO, "NS.SRRound.Start({ key = 'barrow', max = 1, minutes = 1 })") == true)
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View().ends ~= nil and NS.SRRound.View().open") == true)
BUS.tick(62)
assert(C(VULO, "AmisiaDB.softres.round.open") == nil, "closed when its time ran out")
assert(C(KIM, "NS.SRRound.View().open") == false)
C(VULO, "NS.SRRound.Finish()")
BUS.tick(3)

-- a hidden round with doubles: Pug sees nothing of Kim's, Kim sees his own; nothing is shared
local siRaid = BUS.count({ kind = "SI", chan = "RAID" })
assert(C(VULO, "NS.SRRound.Start({ key = 'barrow', max = 3, dup = true, hidden = true })") == true)
BUS.tick(5)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(3)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(3)
assert(C(KIM, "#NS.SRRound.View().mine") == 2 and C(KIM, "NS.SRRound.MineCount(NS.SRRound.View(), 900002)") == 2, "twice")
assert(C(VULO, "NS.SoftResTimes(AmisiaDB.softres, 900002, 'Kim Eisherz')") == 2)
assert(C(PUG, "next(NS.SRRound.View().items) == nil"), "hidden from Pug")
assert(BUS.count({ kind = "SI", chan = "RAID" }) == siRaid, "no entries into the raid")
assert(C(VULO, "AmisiaDB.softres.hidden") == true, "a hidden list is never shared")
-- the host takes one back by hand
assert(C(VULO, "NS.SRRound.Remove(900002, 'Kim Eisherz')") == true)
BUS.tick(3)
assert(C(VULO, "NS.SoftResTimes(AmisiaDB.softres, 900002, 'Kim Eisherz')") == 1)

-- the saved round survives the migration; a damaged one goes, the list stays
assert(C(VULO, "NS.MigrateSoftRes(AmisiaDB); return AmisiaDB.softres.round.max") == 3)
assert(C(VULO, "AmisiaDB.softres.round.max = 99; NS.MigrateSoftRes(AmisiaDB); return AmisiaDB.softres.round == nil and AmisiaDB.softres.count == 1"))

-- a round of an earlier day ends by itself
assert(C(VULO, "NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(5)
C(VULO, "AmisiaDB.softres.round.id = AmisiaDB.softres.round.id - 13 * 3600")
BUS.tick(3)
assert(C(VULO, "AmisiaDB.softres.round == nil") and C(KIM, "NS.SRRound.View() == nil"), "an old round ended")

-- a list hidden on softres.it stays hidden in a round that keeps it
C(VULO, "AmisiaDB.softres.hidden = true")
assert(C(VULO, "NS.SRRound.Start({ key = 'barrow', max = 2, keep = true })") == true)
assert(C(VULO, "AmisiaDB.softres.round.hidden") == true, "kept hidden")

-- a new import ends the round: the raid's windows close
BUS.tick(5)
assert(C(KIM, "NS.SRRound.View() ~= nil"))
C(VULO, "NS.SetSoftRes('Anna 18814')")
BUS.tick(3)
assert(C(KIM, "NS.SRRound.View() == nil"), "the import ended the round")

-- the host unheard: first "nicht erreichbar", later the round is gone
assert(C(VULO, "NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(5)
BUS.drop(function(m) return m.sender == VULO end)
BUS.tick(160)
assert(C(KIM, "NS.SRRound.View().stale") == true, "unreachable")
BUS.tick(330)
assert(C(KIM, "NS.SRRound.View() == nil"), "gone")
BUS.drop(nil)

-- in a group that is no raid yet: the round runs in the group channel and moves on to the raid
C(VULO, "NS.SRRound.Finish()")
for _, name in ipairs(CLIENTS) do C(name, [[STUB.party = true; STUB.fire("GROUP_ROSTER_UPDATE")]]) end
BUS.tick(3)
assert(C(VULO, "NS.SRRound.CanHost()") == true, "the group's leader may host")
local partySS = BUS.count({ kind = "SS", chan = "PARTY" })
assert(C(VULO, "STUB.chat = {}; return NS.SRRound.Start({ key = 'hyjal', max = 2 })") == true)
BUS.tick(15)
assert(BUS.count({ kind = "SS", chan = "PARTY" }) > partySS, "announced to the group")
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do
    if c.chan == "PARTY" and c.text:find("SR-Runde für Hyjal Summit offen", 1, true) then return true end end]]), "the line in the group chat")
assert(C(KIM, "NS.SRRound.View() and NS.SRRound.View().hostName") == VULO, "heard in the group")
C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
BUS.tick(3)
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "reserved in the group")
assert(C(PUG, ("return NS.SRRound.View().items[%d][1]"):format(A)) == KIM)
for _, name in ipairs(CLIENTS) do C(name, [[STUB.party = false; STUB.fire("GROUP_ROSTER_UPDATE")]]) end
local raidSS = BUS.count({ kind = "SS", chan = "RAID" })
BUS.tick(65)
assert(BUS.count({ kind = "SS", chan = "RAID" }) > raidSS, "now in the raid")
assert(C(KIM, "NS.SRRound.View() and NS.SRRound.View().mine[1]") == A, "the round went on")
C(PUG, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(3)
assert(C(VULO, ("return NS.ReservedBy(%d)[1]"):format(B)) == PUG, "reserved in the raid")

-- hard reserves: the raid hears them, nobody reserves them (window or whisper)
C(VULO, "NS.SRRound.Finish()")
BUS.tick(3)
assert(C(VULO, ("return NS.SRRound.Start({ key = 'barrow', max = 2, hard = { %d } })"):format(C3)) == true)
BUS.tick(15)
assert(C(KIM, ("return NS.SRRound.View().hard[%d]"):format(C3)) == true, "Kim knows the HR")
assert(select(2, C(KIM, ("return NS.SRRound.Request('+', %d)"):format(C3))) == C(KIM, "NS.SRRound.RESULT.HARD"), "refused at home")
C(VULO, [[STUB.chat = {}; STUB.fire("CHAT_MSG_WHISPER", "!sr |cffa335ee|Hitem:900003::::::::60:::::|h[Umhang der Gruft]|h|r", "Pug")]])
BUS.tick(2)
assert(C(VULO, [[for _, c in ipairs(STUB.chat) do if c.target == "Pug" and c.text:find("Hard-Reserve", 1, true) then return true end end]]), "refused by whisper")
assert(C(VULO, ("return #NS.ReservedBy(%d)"):format(C3)) == 0)
-- a raider who joins later (or reloads) gets the HR with the whole state
BUS.reload(PUG)
C(PUG, [[STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(75)
assert(C(PUG, ("return NS.SRRound.View() and NS.SRRound.View().hard[%d]"):format(C3)) == true, "after a /reload")

-- F-311: the loot lead's own items (an item the data lacks, as a new recipe): the raid sees them, they are reservable,
-- a change while the round runs reaches everyone, and a raider who reloads gets them with the whole state
C(VULO, "NS.SRRound.Finish()")
BUS.tick(3)
C(VULO, [[STUB.item(900005, "Muster: Eigenes", 4)]])
C(KIM, [[STUB.item(900005, "Muster: Eigenes", 4)]])
C(PUG, [[STUB.item(900005, "Muster: Eigenes", 4)]])
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2, extra = { 900005, 900005, 'x' } })") == true)
BUS.tick(15)
assert(C(VULO, "#AmisiaDB.softres.round.extra") == 1, "each once, only ids")
assert(C(KIM, "NS.SRRound.View().extra[1]") == 900005, "Kim sees the own item")
assert(BUS.count({ kind = "SX", sender = VULO, chan = "RAID" }) >= 1)
assert(C(KIM, "return NS.SRRound.Request('+', 900005)") == true)
BUS.tick(3)
assert(C(VULO, "return NS.ReservedBy(900005)[1]") == KIM, "reserved like any other item")
C(VULO, ("NS.SRRound.SetExtra({ 900005, %d })"):format(D4))
BUS.tick(3)
assert(C(PUG, "#NS.SRRound.View().extra") == 2 and C(PUG, "NS.SRRound.View().extra[2]") == D4, "a change reaches the raid")
C(VULO, "NS.SRRound.SetExtra({})")
BUS.tick(3)
assert(C(KIM, "#NS.SRRound.View().extra") == 0, "and taking them all out too")
C(VULO, "NS.SRRound.SetExtra({ 900005 })")
BUS.tick(3)
BUS.reload(PUG)
C(PUG, [[STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(75)
assert(C(PUG, "return NS.SRRound.View() and NS.SRRound.View().extra[1]") == 900005, "after a /reload")
-- the own items survive a /reload of the host (MigrateSoftRes keeps them)
BUS.reload(VULO)
C(VULO, [[STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(5)
assert(C(VULO, "AmisiaDB.softres.round and AmisiaDB.softres.round.extra[1]") == 900005, "kept over the host's /reload")

-- a raider who joins late gets everyone's SRs, also when the client writes a whisper's sender another way than the
-- raid's (the realm on it; user 2026-12-16: "ich bin frisch im Raid gejoint und ich sehe nur meins")
BUS.whisperRealm = "-Realm"
BUS.reload(PUG)
C(PUG, [[STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
BUS.tick(75)
assert(C(PUG, "local v = NS.SRRound.View(); return v and v.items[900005] and v.items[900005][1]") == KIM,
    "the late raider sees Kim's SR")
assert(C(PUG, "NS.SRRound.View().extra[1]") == 900005, "and the own items, from the whispered state")
BUS.whisperRealm = nil

-- only who started a round ends it: an assistant (Kim) cannot start a second one while Vulo's runs, and can once it ended
C(KIM, [[_G.UnitIsGroupAssistant = function(u) return u == "player" end]])
assert(C(KIM, "NS.SRRound.CanHost()") == true, "Kim may host")
assert(C(KIM, "NS.SRRound.OtherHost()") == VULO, "Vulo's round is held")
local ok, why = C(KIM, "return NS.SRRound.Start({ key = 'barrow', max = 2 })")
assert(ok == nil and type(why) == "string" and why:find("läuft noch", 1, true), tostring(why))
C(VULO, "NS.SRRound.Finish()")
BUS.tick(5)
assert(C(KIM, "NS.SRRound.OtherHost()") == nil, "ended: free to start")
assert(C(KIM, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true, "Kim starts now")
C(KIM, "NS.SRRound.Finish()")
BUS.tick(3)

-- many raiders at once (user 2026-12-16: "ob das Add-on überlastet ist, wenn mehrere gleichzeitig"): the changes of a
-- moment go out in one SI, a reservation that worked gets no answer of its own, and the raiders' "wartet" clears by
-- the entries
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
local siBefore, saBefore = BUS.count({ kind = "SI", sender = VULO }), BUS.count({ kind = "SA", sender = VULO })
C(KIM, ("NS.SRRound.Request('+', %d); NS.SRRound.Request('+', %d)"):format(A, B))
C(PUG, ("NS.SRRound.Request('+', %d)"):format(C3))
BUS.tick(3)
assert(BUS.count({ kind = "SI", sender = VULO }) - siBefore == 1, "one SI for the three changes")
assert(BUS.count({ kind = "SA", sender = VULO }) - saBefore == 0, "no answer for reservations that worked")
assert(C(KIM, "next(NS.SRRound.View().pending) == nil and NS.SRRound.View().left == 0"), "Kim: done, nothing waits")
assert(C(PUG, ("return NS.SRRound.View().items[%d][1]"):format(B)) == KIM, "Pug sees Kim's second")
-- a refusal still gets its answer (a client that does not know the limit)
C(KIM, ("NS.CommSend('SW', { '%d', '+', '%d' }, 'WHISPER', %q)"):format(C(VULO, "AmisiaDB.softres.round.id"), D4, VULO))
BUS.tick(3)
assert(BUS.count({ kind = "SA", sender = VULO }) - saBefore == 1, "the refusal (2 of 2) answered")
assert(C(KIM, "NS.SRRound.View().result.res") == C(KIM, "NS.SRRound.RESULT.FULL"))
C(VULO, "NS.SRRound.Finish()")
BUS.tick(3)

-- the live list (user 2026-12-16: whoever takes over the loot sees everything): while Vulo's round is open, Kim and Pug
-- keep its entries as their soft-reserve list, so tooltips and rolls know them; it goes with the round
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
C(PUG, ("NS.SRRound.Request('+', %d)"):format(B))
BUS.tick(4)
assert(C(PUG, "AmisiaDB.softres and AmisiaDB.softres.live") == true, "Pug holds the live list")
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "Pug's rolls would know Kim's SR")
assert(C(KIM, "AmisiaDB.softres.from") == VULO, "from the round's host")

-- one who left the raid: grey in the window, and the host may take his SRs out when closing
BUS.setRaid({ VULO, KIM })
C(VULO, [[STUB.fire("GROUP_ROSTER_UPDATE")]])
local gone, n = C(VULO, "return NS.SRRound.Absent()")
assert(n == 1, "Pug's one SR")
assert(C(VULO, "return (NS.SRRound.Absent())[1]") == PUG)
assert(C(VULO, "NS.SRRound.RemoveAbsent()") == 1 and C(VULO, ("return #NS.ReservedBy(%d)"):format(B)) == 0, "taken out")
BUS.setRaid({ VULO, KIM, PUG })
for _, name in ipairs(CLIENTS) do
    C(name, [[for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(3)

-- the round ends: the live copies go
C(VULO, "NS.SRRound.Finish()")
BUS.tick(5)
assert(C(PUG, "AmisiaDB.softres ~= nil and not AmisiaDB.softres.live"), "Pug keeps the round's list as Vulo's plain list")
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "the rolls after the round still know Kim's SR")
assert(C(KIM, "AmisiaDB.softres == nil or not AmisiaDB.softres.live"), "Kim's copy is live no more")

-- the host deletes his list (user 2026-12-18: ended, deleted, and the raider still had the items): the copies go at once,
-- right after the end, later, with the round still open, and from a host who is no officer and leads no more
local function holdRound()
    assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
    BUS.tick(15)
    C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
    BUS.tick(4)
    assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM, "Pug holds a copy")
end
local function goneAll(why)
    for _, who in ipairs({ VULO, KIM, PUG }) do
        assert(C(who, "AmisiaDB.softres == nil"), why .. ": " .. who .. "'s list is gone")
        assert(C(who, "NS.SRRound.View() == nil"), why .. ": no round left for " .. who)
    end
end
holdRound()
C(VULO, "NS.SRRound.Finish(); NS.ClearSoftRes()")
BUS.tick(3)
goneAll("ended and deleted")
BUS.tick(30)
goneAll("and it stays gone")
holdRound()
C(VULO, "NS.ClearSoftRes()")
BUS.tick(3)
goneAll("deleted while open")
holdRound()
C(VULO, "NS.SRRound.Finish()")
BUS.tick(20)
assert(C(PUG, "AmisiaDB.softres ~= nil"), "ending alone keeps the copy")
-- somebody else cannot delete Vulo's list
C(KIM, ("NS.CommSend('SS', { '%d', 'deleted', '1', '-', '-', 'x', '-', '0', 'd' }, 'RAID')"):format(C(VULO, "AmisiaDB.softres.at")))
BUS.tick(3)
assert(C(PUG, "AmisiaDB.softres ~= nil"), "only its host deletes a list")
C(PUG, "for _, m in ipairs(STUB.roster) do m.rank = 0 end; STUB.fire('GROUP_ROSTER_UPDATE')")
C(VULO, "NS.ClearSoftRes()")
BUS.tick(3)
goneAll("deleted later by a host who leads no more")
C(PUG, [[for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
    STUB.fire("GROUP_ROSTER_UPDATE")]])
-- the same in a group that is no raid, where no shared list (SV) ever goes
for _, name in ipairs(CLIENTS) do C(name, [[STUB.party = true; STUB.fire("GROUP_ROSTER_UPDATE")]]) end
holdRound()
C(VULO, "NS.SRRound.Finish()")
BUS.tick(5)
assert(C(PUG, "AmisiaDB.softres ~= nil"), "the copy stays after the end in a group")
C(VULO, "NS.ClearSoftRes()")
BUS.tick(3)
goneAll("deleted in a group")
-- "Abbrechen" takes the round's copies away too (user 2026-12-18)
holdRound()
C(VULO, "NS.SRRound.Cancel()")
BUS.tick(3)
goneAll("cancelled in a group")
for _, name in ipairs(CLIENTS) do C(name, [[STUB.party = false; STUB.fire("GROUP_ROSTER_UPDATE")]]) end

-- cancelled in a raid: the list from before the round comes back, for the host and soon for the guild's raiders
C(VULO, ("NS.SetSoftRes('Anna %d'); NS.SoftResShareNow()"):format(D4))
BUS.tick(20)
assert(C(KIM, ("return NS.ReservedBy(%d)[1]"):format(D4)) == "Anna", "Kim has the imported list")
holdRound()
C(VULO, "NS.SRRound.Cancel()")
BUS.tick(3)
assert(C(PUG, "AmisiaDB.softres == nil"), "the cancelled round's copy is gone")
BUS.tick(25)
for _, who in ipairs({ VULO, KIM }) do
    assert(C(who, ("return NS.ReservedBy(%d)[1]"):format(D4)) == "Anna", who .. " has the list from before again")
    assert(C(who, ("return #NS.ReservedBy(%d)"):format(A)) == 0, who .. ": nothing of the cancelled round")
end
-- the same for a round that went on with that list: what the raiders get is the host's list, not the round's copy
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2, keep = true })") == true)
BUS.tick(15)
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(D4)) == "Anna", "Pug holds the round's copy")
C(VULO, "NS.SRRound.Cancel()")
BUS.tick(3)
assert(C(PUG, "AmisiaDB.softres == nil"), "gone for Pug")
BUS.tick(25)
assert(C(VULO, "AmisiaDB.softres.at") == C(KIM, "AmisiaDB.softres.at"), "Kim has the kept list as it was")
C(VULO, "NS.ClearSoftRes()")
BUS.tick(15)
goneAll("cleared")

-- review 2026-12-16: the live list keeps its entries over a /reload until the whole state is back, holds off other
-- shared lists while the round is open, and a hidden round drops the copy of the round before
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
C(KIM, ("NS.SRRound.Request('+', %d)"):format(A))
BUS.tick(5)
assert(C(PUG, "NS.SRRound.LiveHeld()") == true, "Pug holds the live list")
BUS.reload(PUG)
C(PUG, [[STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
for _ = 1, 80 do
    BUS.tick(1)
    assert(C(PUG, "AmisiaDB.softres and AmisiaDB.softres.count") >= 1, "never empty while the state comes")
end
assert(C(PUG, ("return NS.ReservedBy(%d)[1]"):format(A)) == KIM)
C(VULO, "NS.SRRound.Cancel()")
BUS.tick(3)
assert(C(VULO, "return NS.SRRound.Start({ key = 'barrow', max = 2, hidden = true })") == true)
BUS.tick(15)
assert(C(PUG, "AmisiaDB.softres == nil or not AmisiaDB.softres.live"), "a hidden round: no live copy")
C(VULO, "NS.SRRound.Finish()")
BUS.tick(3)
