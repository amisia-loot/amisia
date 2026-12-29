-- Recognising a boss's ability (F-397, D-305) against a client that hides number, name and times of every cast: by its target, its channel and
-- its length; one cast on several units; a cast seen midway; the list of the last fight; the display "Boss wirkt gerade" that hands name, icon
-- and time on unread; the timers of BigWigs and DBM; and nothing listened to that nobody needs.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "WARRIOR"
F.spells[1295687], F.spells[1295903], F.spells[1295719] = "Höllenhieb", "Höllenhieb", "Chaosregen"
STUB.instance = { name = "x", type = "raid", id = 3052 }
_G.IsInRaid = function() return true end
_G.IsInGroup = function() return true end
local played = {}
_G.PlaySound = function(id) played[#played + 1] = id end
-- both boss mods as other addons see them
local bw, dbm = {}, {}
_G.BigWigsLoader = { RegisterMessage = function(who, event, fn) assert(type(who) == "table" and who ~= BigWigsLoader) bw[event] = fn end,
    UnregisterMessage = function(_, event) bw[event] = nil end }
_G.DBM = { RegisterCallback = function(self, event, fn) assert(self == DBM) dbm[event] = fn end, UnregisterCallback = function(_, event, fn) assert(dbm[event] == fn) dbm[event] = nil end }
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(60)
local A, S, B, C, M = NS.Auras, NS.AuraShow, NS.AuraBoss, NS.BossCast, NS.BossMods
NS.ReportError = function(e) error(e) end
local U = 3488
local function quiet() for e, on in pairs(C.Listening()) do if on then return false, e end end return true end
assert(quiet() and next(bw) == nil and next(dbm) == nil, "nothing without a boss timer")

F.target, F.level.target = { enemy = true }, -1
F.nameplate3, F.level.nameplate3 = { enemy = true }, -1
F.nameplate7, F.level.nameplate7 = { enemy = true }, 61
local t0
local function pull(enc) F.fight(true) STUB.fire("ENCOUNTER_START", enc or U, "Umbrinoth", 3, 10) t0 = STUB.clock end
local function over() F.casts = {} STUB.fire("ENCOUNTER_END", U, "Umbrinoth", 3, 10, 0) F.fight(false) end
local both = { "nameplate3", "target" }

local a = assert(A.Add("boss", 1295687, { boss = U, first = 10, every = 20, src = "own" }))
assert(next(bw) == nil and a.sign == "none" and a.long == 0)
local function due(id) local r = B.Running(id or a.id) return r and r.due - t0 end
local function near(x, y, why) assert(x and math.abs(x - y) < 0.35, (why or "") .. ": " .. tostring(x) .. ", not " .. y) end

-- by its target: the aimed one counts whenever it comes, others do not; on two units it is one cast
A.Set(a.id, "sign", "target")
assert(quiet() and B.Listening().ENCOUNTER_START, "before a fight only its start")
pull()
assert(C.Listening().UNIT_SPELLCAST_START == "all")
STUB.tick(3)
F.cast(both, { name = "Regen" })
near(due(), 10, "without a target")
STUB.tick(2) F.castEnd(both)
F.cast({ "nameplate7" }, { on = "Alex" }) near(due(), 10, "an add") F.castEnd({ "nameplate7" })
STUB.tick(1)
F.cast(both, { name = "Hieb", on = "Alex", len = 1.5 })
near(due(), 26, "early: 20 s from its beginning")
STUB.tick(1.5) F.castEnd(both)
near(due(), 26, "its end is no second one")
-- late, far beyond the three seconds of "any"
STUB.tick(24.5)
F.cast(both, { name = "Hieb", on = "Alex", len = 1.5 })
near(due(), 52, "late by six seconds")
STUB.tick(1) F.castEnd(both, true)
over()
-- the list of the fight, with names nobody read
local seen = C.Seen()
assert(#seen == 3 and seen.enc == U and seen[1].name == "secret Regen" and not seen[1].target and seen[2].target and seen[2].done and not seen[3].done)
near(seen[1].sec, 3) near(seen[1].len, 2) near(seen[2].sec, 6) near(seen[2].len, 1.5)
assert(C.Listening().UNIT_SPELLCAST_START == nil, "over")

-- by its length: known at the end, counted from the beginning; broken off or seen only midway it says nothing
A.Set(a.id, "sign", "free")
A.Set(a.id, "long", 30)
pull()
STUB.tick(5)
F.cast(both, { len = 2 }) STUB.tick(2) F.castEnd(both) near(due(), 10, "two seconds")
STUB.tick(1)
F.cast(both, { len = 3 }) near(due(), 10, "not yet known") STUB.tick(3) F.castEnd(both) near(due(), 28, "three seconds, begun at 8")
STUB.tick(10)
F.cast(both, { len = 3 }) STUB.tick(3) F.castEnd(both, true) near(due(), 28, "broken off")
over()
pull()
STUB.tick(1)
F.cast(both, { len = 3 }, true) STUB.tick(3) F.castEnd(both) near(due(), 10, "seen midway")
over()

-- a channel; the number it gets again midway does not make it two
A.Set(a.id, "sign", "channel")
A.Set(a.id, "long", 0)
pull()
STUB.tick(6)
F.cast(both, { channel = true, len = 6 }) near(due(), 26, "channel")
STUB.tick(2) F.cast(both, { channel = true, len = 4 }, true) near(due(), 26, "the same again")
STUB.tick(4) F.castEnd(both)
assert(#C.Seen() == 1)
over()

-- in a dungeon a boss has a level: the highest elite met
local small
for _, b in ipairs(A.FindBosses("")) do if not b.raid then small = b break end end
local d = assert(A.Add("boss", 1295719, { boss = small.id, first = 10, every = 20, sign = "any", src = "own" }))
F.level.target, F.level.nameplate3 = 22, 20
pull(small.id)
STUB.tick(8) F.cast({ "target" }, {}) F.castEnd({ "target" }) near(due(d.id), 28)
STUB.tick(19) F.cast({ "nameplate3" }, {}) F.castEnd({ "nameplate3" }) near(due(d.id), 28, "a lower one beside him")
over()
A.Remove(d.id)
F.level.target, F.level.nameplate3 = -1, -1

-- BigWigs: its timer for a spell of the same name takes over, the own clock and casts are out
A.Set(a.id, "sign", "target")
A.Set(a.id, "src", "auto")
A.Set(a.id, "sound", "warning")
assert(bw.BigWigs_Timer and dbm.DBM_TimerBegin)
local function shown(id) local r = S.Region(id or a.id) return r ~= nil and r.live:IsShown() end
local mod = {}
F.fight(true)
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 7, 7, "Soak (1)", 1, 1, true, true)   -- it heard of the fight first
STUB.fire("ENCOUNTER_START", U, "Umbrinoth", 3, 10) t0 = STUB.clock
near(due(), 7, "BigWigs")
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295719, 30, 30, "Raid Damage (1)", 1, 1, true, true)
near(due(), 7, "another ability")
F.cast(both, { on = "Alex" }) F.castEnd(both) near(due(), 7, "the mod knows better")
played = {}
STUB.tick(3)
assert(shown() and #played == 1)
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 6, 7, "Soak (1)", 1, 1, true, true)
near(due(), 9, "it moved its bar") assert(shown() and #played == 1, "no second warning")
bw.BigWigs_StopBar("BigWigs_StopBar", mod, "Raid Damage (1)") assert(shown())
bw.BigWigs_StopBar("BigWigs_StopBar", mod, "Soak (1)") assert(not shown())
bw.BigWigs_CastTimer("BigWigs_CastTimer", mod, 1295903, 1.5, 1.5, "Cast: Soak", 0, 1, "Soak", true)
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 16, 16, "Soak (2)", 2, 1, true, true)
near(due(), 19) assert(not shown())
dbm.DBM_TimerBegin("DBM_TimerBegin", "Timer1", "Höllenhieb CD", 3, 1, "cd", 1295687)
near(due(), 19, "the first mod that spoke counts")
STUB.tick(17) assert(not shown() and B.Running(a.id).idle, "waits for the next")
bw.BigWigs_Timer("BigWigs_Timer", mod, "berserk", "secret", 1, "secret", 0, 1, false, true)
over()

-- DBM: its timers have names; a cast is no timer; stop and update
pull()
dbm.DBM_TimerBegin("DBM_TimerBegin", "TimerX", "Höllenhieb", 2, 1, "active", 1295687)
near(due(), 10, "how long something lasts is no timer")
dbm.DBM_TimerBegin("DBM_TimerBegin", "Timer1", "Höllenhieb CD", 15, 1, "cd", "1295687")
near(due(), 15, "DBM")
dbm.DBM_TimerUpdate("DBM_TimerUpdate", "Timer1", 5, 18) near(due(), 13)
dbm.DBM_TimerStop("DBM_TimerStop", "Timer1") assert(B.Running(a.id).idle)
over()
-- what the review found, the mods: the same bar again is the next use, not a moved one; another ability whose name holds this one;
-- the sound of the use once, however late it comes; timers from outside a fight do not crowd out the first one of it
pull()
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 20, 20, "Soak", 0, 1, true, true)
played = {}
STUB.tick(19.5) assert(shown() and #played == 1)
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 20, 20, "Soak", 0, 1, true, true)
assert(not shown(), "the next use")
STUB.tick(15.5) assert(shown() and #played == 2, "warned again")
F.spells[1295999] = "Höllenhiebsalve"
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295999, 90, 90, "Höllenhiebsalve", 0, 1, true, true)
near(due(), 39.5, "another ability with a longer name")
over()
A.Set(a.id, "soundAt", "due")
pull()
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 10, 10, "Soak (1)", 1, 1, true, true)
played = {}
STUB.tick(10.5) assert(#played == 1)
STUB.tick(3)
bw.BigWigs_CastTimer("BigWigs_CastTimer", mod, 1295903, 1.5, 1.5, "Cast: Soak", 0, 1, "Soak", true) assert(#played == 1, "used later than the bar said: rang already")
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 16, 16, "Soak (2)", 2, 1, true, true)
STUB.tick(8)
bw.BigWigs_StopBar("BigWigs_StopBar", mod, "Soak (2)")
bw.BigWigs_CastTimer("BigWigs_CastTimer", mod, 1295903, 1.5, 1.5, "Cast: Soak", 0, 1, "Soak", true) assert(#played == 2, "used earlier")
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 16, 16, "Soak (3)", 3, 1, true, true) assert(#played == 2)
over()
A.Set(a.id, "soundAt", "lead")
for i = 1, 60 do bw.BigWigs_Timer("BigWigs_Timer", mod, 7000 + i, 30, 30, "Trash " .. i, 0, 1, true, true) end
STUB.tick(5)
F.fight(true)
bw.BigWigs_Timer("BigWigs_Timer", mod, 1295903, 7, 7, "Soak (1)", 1, 1, true, true)
STUB.fire("ENCOUNTER_START", U, "Umbrinoth", 3, 10) t0 = STUB.clock
near(due(), 7, "the first timer of the fight")
over()

-- the casts: with only the target one that gets a new number midway still ends; a channel seen from its middle sets no clock, stays one
-- however long, and broken off is not gone through
A.Set(a.id, "src", "own")
A.Set(a.id, "sign", "free")
A.Set(a.id, "long", 30)
F.nameplate3 = nil
pull()
STUB.tick(5)
F.cast({ "target" }, { len = 3 }) STUB.tick(2.6) F.cast({ "target" }, { len = 0.4 }, true) STUB.tick(0.4) F.castEnd({ "target" })
near(due(), 25, "restarted midway") assert(C.Now("boss") == nil and #C.Seen() == 1 and C.Seen()[1].done)
over()
A.Set(a.id, "sign", "channel")
A.Set(a.id, "long", 0)
pull()
STUB.tick(6)
F.cast({ "target" }, { channel = true, len = 8 }, true) near(due(), 10, "began before one looked") STUB.tick(2) F.castEnd({ "target" })
STUB.tick(6)
F.cast({ "target" }, { channel = true, len = 12 }) STUB.tick(7) F.cast({ "target" }, { channel = true, len = 5 }, true)
assert(#C.Seen() == 2, "one long channel") STUB.tick(1) F.castEnd({ "target" }, true)
assert(C.Seen()[2].done == false, "broken off")
over()
F.nameplate3 = { enemy = true }

-- only the mod's: nothing before it speaks; an own timer by its text
A.Set(a.id, "src", "mods")
local own = assert(A.Add("boss", 0, { boss = U, src = "mods", say = "berserk" }))
pull()
STUB.tick(12) assert(not shown() and B.Running(a.id).idle)
bw.BigWigs_Timer("BigWigs_Timer", mod, "berserk", 500, 500, "Berserker", 0, 1, false, true)
assert(B.Running(own.id).idle == nil and B.Running(a.id).idle)
A.Set(own.id, "x", 50) assert(B.Running(own.id).mod and B.Running(own.id).due - t0 > 400, "moved on the screen, the time stays")
over()
A.Remove(own.id)
A.Set(a.id, "src", "own")
assert(next(bw) == nil and next(dbm) == nil, "nobody listens any more")
A.Remove(a.id)
assert(quiet())

-- the running cast: name, icon and time unread into the display; only what fits; gone with its end or when its swipe ran out
local c = assert(A.Add("cast", 0, { look = "bar", sound = "ping" }))
assert(c.unit == "boss" and c.sign == "any" and A.Title(c) == "Boss wirkt gerade" and not shown(c.id))
played = {}
pull()
F.cast(both, { name = "Hieb", on = "Alex", len = 1.5 })
local r = S.Region(c.id)
assert(shown(c.id) and r.art.words:GetText() == "secret Hieb" and #played == 1)
F.castEnd(both) assert(not shown(c.id))
A.Set(c.id, "aim", true)
A.Set(c.id, "sign", "target")
F.cast(both, { name = "Regen" }) assert(not shown(c.id) and #played == 1) F.castEnd(both)
STUB.tick(1)
F.cast(both, { name = "Hieb", on = "Alex" }) assert(shown(c.id) and r.art.words:GetText() == "secret Hieb: secret Alex")
F.casts = {}   -- nobody looks at him any more
r.art.swipe:GetScript("OnCooldownDone")() STUB.tick(0.1)
assert(not shown(c.id) and C.Now("boss") == nil)
A.Set(c.id, "onme", true)
STUB.tick(1)
F.cast(both, { on = "Alex" }) assert(shown(c.id) and r.body:GetAlpha() == 0, "at another") F.castEnd(both)
STUB.tick(1)
F.cast(both, { on = "ich" }) assert(r.body:GetAlpha() == 1) F.castEnd(both)
over()
assert(C.Listening().UNIT_SPELLCAST_START == nil)
-- the target: outside boss fights too, and only its own events
A.Set(c.id, "onme", false)
A.Set(c.id, "sign", "any")
A.Set(c.id, "unit", "target")
assert(C.Listening().UNIT_SPELLCAST_START == "units" and C.Listening().PLAYER_TARGET_CHANGED and not C.Listening().ENCOUNTER_START)
F.cast({ "target" }, { name = "Blitz" }) assert(shown(c.id))
F.casts = {} STUB.fire("PLAYER_TARGET_CHANGED") assert(not shown(c.id))
-- a channel begins before the end of the cast in front of it is told
F.cast({ "target" }, { name = "Blitz" })
local before = F.casts.target.bar
F.casts.target = nil
F.cast({ "target" }, { name = "Strahl", channel = true })
STUB.fire("UNIT_SPELLCAST_STOP", "target", "secret guid", "secret id", before)
assert(shown(c.id) and S.Region(c.id).art.words:GetText() == "secret Strahl", "the channel stays")
F.castEnd({ "target" }) assert(not shown(c.id))
A.Set(c.id, "say", "Achtung")
A.Set(c.id, "aim", true)
F.cast({ "target" }, { on = "Alex" }) assert(S.Region(c.id).art.words:GetText() == "Achtung: secret Alex") F.castEnd({ "target" })
A.Set(c.id, "say", nil)
A.Set(c.id, "look", "text")
local w = S.Size(A.Get(c.id)) assert(w == A.Get(c.id).width)

-- the page: fields that fit the kind, the list of the last fight, a shared text
NS.ToggleMain()
NS.ShowPage("auras")
local f = NS.PageFrame("auras")
local function click(id) for _, row in ipairs(f.list.rows) do if row.item and row.item.a and row.item.a.id == id then return row:GetScript("OnClick")(row, "LeftButton") end end end
click(c.id)
local e = f.edit.fields
assert(e.unit:IsShown() and e.onme:IsShown() and e.sign:IsShown() and not e.src:IsShown() and not e.show:IsShown() and not e.long:IsShown())
local n = assert(A.Add("boss", 1295687, { boss = U }))
click(n.id)
assert(e.src:IsShown() and e.first:IsShown() and e.sign:IsShown() and not e.long:IsShown() and not f.edit.seen[1]:IsShown() == (C.Seen().enc ~= U))
A.Set(n.id, "sign", "target") assert(e.long:IsShown())
pull() STUB.tick(65) F.cast(both, { name = "Hieb", on = "Alex", len = 1.5 }) STUB.tick(1.5) F.castEnd(both) over()
NS.Refresh()
assert(f.edit.seen[2]:GetText():find("^1:05  secret Hieb  %(1,[456] s, mit Ziel%)$"), f.edit.seen[2]:GetText())
A.Set(n.id, "src", "mods") assert(not e.first:IsShown() and not e.sign:IsShown() and not f.edit.seen[1]:IsShown())
local count, id = A.Import(A.Export("all"))
assert(count == 2 and #A.Members(id) == 2)
print("auras cast ok")
