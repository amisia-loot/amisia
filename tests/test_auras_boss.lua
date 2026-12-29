-- Boss timers (F-395, D-303): the clock from the start of the fight, the time before it shows, the sound, the end by a wipe, the role, an own
-- text, the look "text", a change in the fight, a cast that sets the clock, the test without a boss; no event without a timer; the page.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "WARRIOR"
F.spells[1295687] = "Höllenhieb"
_G.C_UnitAuras = nil
local role = "TANK"
_G.UnitGroupRolesAssigned = function() return role end
local played = {}
_G.SOUNDKIT = { RAID_WARNING = 8959, READY_CHECK = 8960, ALARM_CLOCK_WARNING_2 = 1, ALARM_CLOCK_WARNING_3 = 2, UI_RAID_BOSS_WHISPER_WARNING = 3, MAP_PING = 4 }
_G.PlaySound = function(id) played[#played + 1] = id end
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S, B = NS.Auras, NS.AuraShow, NS.AuraBoss
NS.ReportError = function(e) error(e) end
for event, on in pairs(B.Listening()) do assert(not on, "listens without a timer: " .. event) end
local UMBRINOTH = 3488

-- the bosses: raids first, found by name or place; the ability of the picture with its time
local found = A.FindBosses("umbri")
assert(#found == 1 and found[1].id == UMBRINOTH and A.FindBosses("")[1].raid, "found by name")
local ab = A.FindAbilities(UMBRINOTH, "")
assert(ab[1].id == 1295687 and ab[1].from == "boss" and ab[#ab].id == 0, "Infernal Slash first, the own timer last")
assert(A.Add("boss", 1295687) == nil, "no timer without a boss")
local a = assert(A.Add("boss", 1295687, { boss = UMBRINOTH }))
assert(a.every == 20 and a.first == 20 and a.lead == 5 and a.role == "all" and a.sound == "none" and a.fight == "always")
assert(B.Listening().ENCOUNTER_START and not NS.BossCast.Listening().UNIT_SPELLCAST_START)
A.Set(a.id, "sound", "warning")
A.Set(a.id, "first", 12)

local function shown() local r = S.Region(a.id) return r ~= nil and r.frame:IsShown() and r.live:IsShown() end
local function pull(enc) F.fight(true) STUB.fire("ENCOUNTER_START", enc or UMBRINOTH, "Umbrinoth", 3, 10) end
local function over() STUB.fire("ENCOUNTER_END", UMBRINOTH, "Umbrinoth", 3, 10, 0) F.fight(false) end

-- 12 s to the first, then every 20; five seconds before each it shows, with one sound
pull()
STUB.tick(6.5)
assert(not shown() and #played == 0)
STUB.tick(1)
assert(shown() and #played == 1 and played[1] == 8959)
local span = S.Region(a.id).span
assert(math.abs(span.len - 5) < 0.3, "the swipe runs over the warning: " .. span.len)
STUB.tick(5)
assert(not shown(), "due, gone")
STUB.tick(14)
assert(not shown() and #played == 1)
STUB.tick(1.5)
assert(shown() and #played == 2, "the second one, 32 s in")
over()
assert(not shown(), "the fight is over")
STUB.tick(60)
assert(not shown() and #played == 2, "nothing goes on after a wipe")

-- another boss, another role, switched off: nothing; no role set counts
pull(3490) STUB.tick(10) assert(not shown()) over()
A.Set(a.id, "role", "tank")
role = "HEALER"
pull() STUB.tick(10) assert(not shown() and #played == 2, "a healer") over()
role = "NONE"
pull() STUB.tick(10) assert(shown()) over()
role = "TANK"
pull() STUB.tick(10) assert(shown()) over()

-- lead 0: the whole fight, the sound when it is due; every 0: once
played = {}
A.Set(a.id, "lead", 0)
pull()
assert(shown() and S.Region(a.id).span.len == 12)
STUB.tick(12.2)
assert(shown() and #played == 1 and math.abs(S.Region(a.id).span.len - 20) < 0.3)
over()
A.Set(a.id, "every", 0)
pull() STUB.tick(13) assert(not shown() and #played == 2) STUB.tick(60) assert(#played == 2) over()
A.Set(a.id, "every", 20)
A.Set(a.id, "lead", 5)

-- a change in the fight applies at once; a new look keeps the clock and plays no second sound
played = {}
pull()
STUB.tick(8)
assert(shown() and #played == 1)
A.Set(a.id, "look", "text")
A.Set(a.id, "say", "Weg von der Gruppe!")
assert(shown() and #played == 1 and S.Region(a.id).art.words:GetText() == "Weg von der Gruppe!" and not S.Region(a.id).art.icon:IsShown())
A.Set(a.id, "off", true)
assert(not shown())
over()
A.Set(a.id, "off", false)
A.Set(a.id, "look", "bar")
assert(A.Title(A.Get(a.id)) == "Weg von der Gruppe!" and A.Get(a.id).size == 22)

-- just any cast sets the clock near the expected time, one far off does not
A.Set(a.id, "sign", "any")
F.target, F.level.target = { enemy = true }, -1
pull()
local t0 = STUB.clock
local function castNow(c) F.cast({ "target" }, c or {}) F.castEnd({ "target" }) end
local function dueIn(s) local d = B.Running(a.id).due - t0 assert(math.abs(d - s) < 0.4, "due after " .. d .. ", not " .. s) end
STUB.tick(4) castNow() dueIn(12)
STUB.tick(6) castNow() dueIn(30)
STUB.tick(22) castNow() dueIn(52)
over()
A.Set(a.id, "sign", "none")

-- the test without a boss, on the page: the timer itself instead of its pattern, once
played = {}
NS.ToggleMain()
NS.ShowPage("auras")
local f = NS.PageFrame("auras")
assert(f.edit.fields.every:IsShown() and not f.edit.test:IsShown())
f.edit.tabs.action:Click()
assert(S.Region(a.id).cover:IsShown() and f.edit.test:IsShown() and f.edit.fields.sound:IsShown() and not f.edit.fields.show:IsShown())
f.edit.test:Click()
STUB.tick(1.2)
assert(shown() and not S.Region(a.id).cover:IsShown() and #played == 1)
STUB.tick(5.2)
assert(not shown() and S.Region(a.id).cover:IsShown())
STUB.tick(30)
assert(#played == 1 and not B.Testing(a.id), "once")

-- a new one by the menu: boss, then ability; choosing a sound plays it; the own text
f.new:Click()
for _, b in ipairs(AmisiaMenu.buttons) do
    if b:IsShown() and (b.text and b.text.GetText and b.text:GetText() or b.label and b.label:GetText() or b:GetText()) == "Boss-Timer" then b:Click() break end
end
assert(f.pick.title:GetText() == "Boss wählen")
f.pick.search:SetText("umbri")
f.pick.search:GetScript("OnTextChanged")(f.pick.search)
f.pick.list.rows[1]:Click()
assert(f.pick:IsShown() and f.pick.title:GetText():find("Fähigkeit wählen", 1, true))
f.pick.list.rows[#f.pick.list.items]:Click()
local own = A.List()[#A.List()]
assert(own.kind == "boss" and own.spell == 0 and own.boss == UMBRINOTH and A.Title(own) == "Eigener Timer")
f.edit.fields.sound:Cycle()
assert(A.Get(own.id).sound == "warning" and #played == 2, "heard while choosing")
f.edit.fields.say:SetText("Raus!")
f.edit.fields.say:GetScript("OnEnterPressed")(f.edit.fields.say)
assert(A.Get(own.id).say == "Raus!" and f.edit.title:GetText() == "Raus!")

-- gone with the last timer
A.Remove(own.id)
A.Remove(a.id)
assert(not B.Listening().ENCOUNTER_START)
print("auras boss ok")
