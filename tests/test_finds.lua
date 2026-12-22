--[[clients Vulo_Vultrox Kim_Eisherz Pug Lia_Weide]]
-- F-356, D-259: finds to the author. Kim (no guild) says yes and sends what she saw herself, Pug never said yes, Lia lives on another realm.
-- The author's client asks only for what it lacks, keeps it apart, takes nothing unasked; no name, recipe or soft-reserve goes along.
local VULO, KIM, PUG, LIA = "Vulo Vultrox", "Kim Eisherz", "Pug", "Lia Weide"
for _, n in ipairs(CLIENTS) do C(n, ([[STUB.unitGUIDs.player = "Player-%d-0000000%d"; STUB.faction = "Horde"; STUB.inGuild = %s
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.combat = false; NS.CRAFTERS_LIMITS.helloMin = 1e9; return true]])
    :format(n == LIA and 7000 or 6939, #n % 10, n == VULO and "nil" or "false")) end
BUS.setGuild({ { name = VULO, rank = 1 } })
for _, n in ipairs({ KIM, PUG, LIA }) do C(n, "STUB.guild = {}") end
local D = C(VULO, "NS.DropsToday()")
local Q = "%d;0;3344;1411:5234:4011;4455;1411:1000:2000;280604;5001;34;28;H;0;Sturmrufer;Grimm;Bringt den Schlüssel;Die Waffen des Sturms"
-- as an own observation: the collector counts its changes, by which the finds look again
for _, n in ipairs(CLIENTS) do C(n, "CHANGES = 0; NS.CollectOwnChanges = function() return CHANGES end") end
local function put(n, kind, id, s, how) assert(C(n, ("CHANGES = CHANGES + 1; return (NS.CollectPut(%q, %d, %q, %q))"):format(kind, id, s, how or "own"))) end
local function fill(n)
    put(n, "q", 2001, Q:format(D))
    put(n, "q", 2002, ("%d;0;100;1411:1:1;0;;;;0;10;H;0;Gryan;;;Gehört"):format(D), "heard")
    put(n, "s", 904, ("%d;0;1411:2500:7500;6001:1520::;Grimm"):format(D))
    put(n, "w", 299, ("%d;0;r;1411:2500:7500;0;7001:1;Wolf"):format(D))
    C(n, ([[AmisiaDB.drops.k["aabbccdd"] = { npc = 11502, inst = 409, diff = 9, day = %d, o = AmisiaDB.drops.me, enc = 672, src = "G",
            it = { [17182] = 1, [999] = 1 }, mine = true, oi = { [17182] = 1 } }
        AmisiaDB.drops.k["11223344"] = { npc = 11502, inst = 409, diff = 9, day = %d, o = "0badcafe", src = "G", it = { [17182] = 1 } }
        AmisiaDB.prof = { chars = { [STUB.player] = { [164] = { rank = 300, max = 300, day = %d, known = { [2663] = true } } } } }
        AmisiaDB.softres = { version = 3, byItem = { [17182] = { "Geheim" } }, count = 1 }]]):format(D, D, D))
end
for _, n in ipairs({ KIM, PUG, LIA }) do fill(n) end
local function finds(m) return m.kind == "UH" or m.kind == "UW" or (m.prefix == "AmisiaD" and m.text:find("^1BL\tUK\t") ~= nil) end
local function box(code) return C(VULO, "local b = AmisiaDB.finds and AmisiaDB.finds.box; if not b then return nil end " .. code) end
local function run(s) for _, n in ipairs(CLIENTS) do C(n, "NS.Finds._test.start()") end BUS.tick(s) end

-- 1. asked once, off until "Ja, gern"; the author and another realm are not asked
for _, n in ipairs(CLIENTS) do C(n, "STUB.fire('PLAYER_ENTERING_WORLD'); STUB.fire('PLAYER_LOGIN')") end
assert(C(KIM, "NS.Get('collect.author')") == false, "off by default")
assert(C(VULO, "NS.Finds.IsAuthor() and not NS.Finds.ShouldAsk()") and C(LIA, "NS.Finds.Author() == nil and not NS.Finds.ShouldAsk()"))
assert(C(KIM, "NS.Finds.ShouldAsk()") and C(PUG, "NS.Finds.ShouldAsk()"))
run(40)
assert(C(KIM, "AmisiaConfirmFrame:IsShown() and AmisiaDB.finds.asked == true"))
assert(BUS.count(finds) == 0, "nothing goes before the yes")
C(PUG, "AmisiaConfirmFrame.cancel:Click()")
C(KIM, "AmisiaConfirmFrame.ok:Click()")
assert(C(KIM, "NS.Get('collect.author')") == true and C(PUG, "NS.Get('collect.author')") == false)
assert(C(KIM, "NS.Finds.ShouldAsk()") == false and C(PUG, "NS.Finds.ShouldAsk()") == false, "never again")

C(KIM, "STUB.combat = true")   -- she stays quiet meanwhile
-- a guild mate of the author's is not asked (the guild exchange brings his finds); one of another guild is, once the roster is read
C(LIA, [[STUB.unitGUIDs.player = "Player-6939-00000009"; STUB.inGuild = nil; STUB.guild = {}; STUB.fire("GUILD_ROSTER_UPDATE")]])
assert(C(LIA, "NS.Finds.Ask()") == false and not C(LIA, "AmisiaDB.finds and AmisiaDB.finds.asked"), "the guild list is not there yet")
C(LIA, [[STUB.guild = { { name = "Lia Weide", rank = 3 }, { name = "Vulo Vultrox", rank = 1 } }; STUB.fire("GUILD_ROSTER_UPDATE")]])
BUS.tick(11)
assert(C(LIA, "NS.Finds.ShouldAsk()") == false, "his guild mate")
C(LIA, [[STUB.guild = { { name = "Lia Weide", rank = 3 } }; STUB.fire("GUILD_ROSTER_UPDATE")]])
BUS.tick(11)
assert(C(LIA, "NS.Finds.ShouldAsk()") == true, "another guild")
C(LIA, [[AmisiaDB.finds.asked = true; STUB.unitGUIDs.player = "Player-7000-00000009"; STUB.inGuild = false; STUB.guild = {}; STUB.fire("GUILD_ROSTER_UPDATE")]])

-- 2. never in combat, an instance or a raid
C(KIM, "STUB.combat = true") BUS.tick(60) C(KIM, "STUB.combat = false; STUB.instance = { type = 'party', name = 'X', id = 36 }") BUS.tick(60)
assert(BUS.count(finds) == 0, "quiet in combat and in an instance")
C(KIM, "STUB.instance = { name = 'Durotar', type = 'none', id = 0 }")

-- 3. what she saw herself arrives, and only that
BUS.tick(120)
assert(BUS.count(function(m) return finds(m) and (m.sender == PUG or m.sender == LIA) end) == 0, "no yes or another realm: nothing")
local got = box([[local out = {} for sid, s in pairs(b.t) do for k, v in pairs(s.r) do out[#out + 1] = k .. "=" .. v:gsub("^%d+;%x+;", "") end end table.sort(out) return out]])
assert(#got == 4, "four records: " .. table.concat(got, " | "))
assert(got[1] == ("daabbccdd=11502;409;9;%d;672;G;17182:1"):format(D), "only the own window's items: " .. got[1])
assert(got[2] == ("q2001=%d;0;3344;1411:5234:4011;4455;1411:1000:2000;280604;5001;34;0;H;0;Sturmrufer;Grimm;Bringt den Schlüssel;Die Waffen des Sturms"):format(D),
    "without her level: " .. got[2])
for _, m in ipairs(BUS.sent) do
    if finds(m) then
        assert(m.chan == "WHISPER" and (m.target == VULO or m.sender == VULO), "only between her and the author")
        assert(not m.text:find("Geheim", 1, true) and not m.text:find("Kim", 1, true) and not m.text:find("2663", 1, true))
    end
end
-- apart from everything the author has, and no name kept
assert(C(VULO, "NS.CollectQuest(2001) == nil and AmisiaDB.drops.k.aabbccdd == nil and AmisiaDB.softres == nil and AmisiaDB.crafters == nil"))
assert(C(VULO, "NS.FindsText = nil; local n, who = NS.Finds.Count(); return n == 4 and who == 1"))
assert(box([[for sid in pairs(b.t) do return sid:match("^%x%x%x%x%x%x%x%x$") ~= nil end]]) == true)
-- nothing twice
local before = BUS.count(finds)
BUS.tick(600)
assert(BUS.count(finds) == before, "sent is sent")

-- 4. the author asks only for what he lacks: his own same record is not wanted; Pug's now is a second witness for the rest
put(VULO, "s", 904, ("%d;0;1411:2600:7600;6001:1400::;Grimm"):format(D))
C(PUG, "NS.Set('collect.author', true)")
BUS.tick(120)
assert(box([[local n, v = 0, 0 for _, s in pairs(b.t) do n = n + 1 if s.r.s904 then v = v + 1 end end return n == 2 and v == 1]]), "his own vendor again is not asked for")

-- 5. unasked, forged, blocked
local function raw(prefix, text, from) C(VULO, ("STUB.fire('CHAT_MSG_ADDON', %q, %q, 'WHISPER', %q)"):format(prefix, text, from)) end
local n0 = C(VULO, "NS.Finds.Count()")
C(LIA, ([[assert(NS.CommSendBlob('UK', '0000-00-04:7', { v = 1, l = 'deDE', r = { 'q9', %q } }, 'WHISPER', 'Vulo Vultrox', { anyone = true }))]]):format(Q:format(D)))
BUS.tick(5)
assert(C(VULO, "NS.Finds.Count()") == n0, "a blob nobody asked for")
-- asked for q77 with a digest, another record comes: the whole blob goes
raw("Amisia", "1UH\t1\t0007\t9.9.9\t2\tq77:abcd,q78:abcd\t0000000f", LIA)
assert(C(VULO, "NS.Finds.Expects('Lia Weide', '0000-00-04:7') and not NS.Finds.Expects('Pug', '0000-00-04:7') and not NS.Finds.Expects('Lia Weide', '0000-00-04:8')"))
C(LIA, ([[assert(NS.CommSendBlob('UK', '0000-00-04:7', { v = 1, l = 'deDE', r = { 'q77', %q } }, 'WHISPER', 'Vulo Vultrox', { anyone = true }))]]):format(Q:format(D)))
BUS.tick(5)
assert(C(VULO, "NS.Finds.Count()") == n0 and C(VULO, "NS.Finds.Stats().bad") == 1, "a digest that does not fit")
-- another player's client takes neither question nor blob
C(PUG, "STUB.fire('CHAT_MSG_ADDON', 'Amisia', '1UH\\t1\\t0007\\t9.9.9\\t2\\tq77:abcd\\t0000000f', 'WHISPER', 'Kim Eisherz')")
BUS.tick(2)
assert(BUS.count({ kind = "UW", sender = PUG }) == 0, "only the author answers")
-- other art from a stranger stays shut
C(LIA, "NS.CommSendBlob('CK', '0000-00-00:101', { v = 2, k = 'q', r = {} }, 'WHISPER', 'Vulo Vultrox', { anyone = true })")
-- blocking takes a sender's finds away, for good
local sid = box("for sid, s in pairs(b.t) do if s.r.s904 then return sid end end")
assert(C(VULO, ("NS.Finds.Block(%q)"):format(sid)) == true and box(("return b.t[%q] == nil and b.blocked[%q] == true"):format(sid, sid)))
put(KIM, "q", 2050, Q:format(D))
local refusedAt = #BUS.sent
BUS.tick(700)
local asked, told = 0, 0
for i = refusedAt + 1, #BUS.sent do
    local m = BUS.sent[i]
    if m.kind == "UH" and m.sender == KIM then asked = asked + 1 end
    if m.kind == "UW" and m.target == KIM then told = told + 1 end
end
assert(asked == 1 and told == 0, "she asked again and heard nothing")
assert(box(("return b.t[%q] == nil"):format(sid)), "a blocked sender stays out")
assert(C(KIM, "NS.Finds.Block('abcdef01') == nil"), "only the author blocks")

-- one account is one witness: its mark goes along, salted at the author's; an empty record says nothing
assert(box("for _, s in pairs(b.t) do return s.c:match('^%x%x%x%x%x%x%x%x$') ~= nil end") == true)
assert(C(VULO, "NS.Finds.Digest('q', '0;0;0;;0;;;;0;0;;0;;;;') == nil and NS.Finds.Digest('s', '5;0;;;Grimm') == nil"))
-- a quest text that calls the player by his name stays at home
put(PUG, "q", 2060, ("%d;0;3344;1411:5234:4011;0;;;;34;28;H;0;Sturmrufer;;Pug, bringt es mir;Titel"):format(D))
assert(C(PUG, "NS.Finds.OwnText('q2060')") == ("%d;0;3344;1411:5234:4011;0;;;;34;0;H;0;;;;"):format(D))
-- in an instance or a raid the author answers nobody
C(VULO, "STUB.instance = { type = 'party', name = 'X', id = 36 }; IsInInstance = function() return true end")
raw("Amisia", "1UH\t1\t0005\t9.9.9\t1\tq76:abcd\t0000000f", LIA)
C(VULO, "STUB.instance = { name = 'Durotar', type = 'none', id = 0 }; IsInInstance = function() return false end")
BUS.tick(4)
assert(BUS.count(function(m) return m.kind == "UW" and m.text:find("\t0005\t", 1, true) end) == 0)

-- 6. the caps: a full box takes nothing; the N100's word empties it
C(VULO, "NS.Finds.LIMITS.boxMax = 1")
raw("Amisia", "1UH\t1\t0009\t9.9.9\t1\tq79:abcd\t0000000f", LIA)
BUS.tick(2)
assert(BUS.count(function(m) return m.kind == "UW" and m.target == LIA and m.text:find("\tN", 1, true) end) == 1, "full")
C(VULO, "NS.FINDS_DONE = time() + 10; NS.Finds.Loaded(AmisiaDB)")
assert(C(VULO, "NS.Finds.Count()") == 0, "what the N100 holds goes")

-- he takes fewer than were sent: nothing counts as sent, the rest comes with a later round
C(VULO, "NS.Finds.LIMITS.boxMax = 3000")
C(PUG, "AmisiaDB.finds.next = 0")
BUS.tick(60)   -- what still waited goes first
C(VULO, "NS.FINDS_DONE = time() + 10; NS.Finds.Loaded(AmisiaDB); NS.Finds.LIMITS.boxMax = 1; NS.FINDS_DONE = 0")
C(PUG, "AmisiaDB.finds.sent = {}; AmisiaDB.finds.next = 0; CHANGES = CHANGES + 1")
BUS.tick(60)
assert(C(VULO, "NS.Finds.Count()") == 1 and C(PUG, "next(AmisiaDB.finds.sent) == nil"), "one kept, none marked")
C(VULO, "NS.Finds.LIMITS.boxMax = 3000")
C(PUG, "AmisiaDB.finds.next = 0")
BUS.tick(60)
assert(C(VULO, "NS.Finds.Count()") >= 4 and C(PUG, "NS.Count(AmisiaDB.finds.sent)") >= 4, "then the rest")
C(VULO, "NS.FINDS_DONE = time() + 5 * 86400; NS.Finds.Loaded(AmisiaDB)")
assert(C(VULO, "NS.Finds.Count()") >= 4, "a marker of the far future takes nothing away")

-- 7. the author offline: a try, then an hour's pause
C(PUG, "AmisiaDB.finds.next = 0")
put(PUG, "q", 2099, Q:format(D))
BUS.drop(function(m) return m.kind == "UH" end)
local uh = BUS.count({ kind = "UH", sender = PUG })
BUS.tick(900)
assert(BUS.count({ kind = "UH", sender = PUG }) == uh + 1, "one try, not again within the hour")
