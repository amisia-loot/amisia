-- What the review of the fully adjustable Auras found (F-405), each as the player would meet it: a blinking warning stays hidden, a round border
-- in the type's colour, "ready" only after the spell's own cooldown, shared groups keep their fields, no new frames at a border walked over in a
-- fight, a nameplate that goes, frames that refuse, conditions of boss timers, states nobody listened to, times at the edge of two rules.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
local played = {}
_G.PlaySound = function(id) played[#played + 1] = id end
local zone = "Elwynn"
_G.GetRealZoneText = function() return zone end
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S, V, R = NS.Auras, NS.AuraShow, NS.AuraState, NS.AuraArt
NS.ReportError = function(e) error(e) end
UIParent.GetCenter = function() return 960, 540 end
local function reg(a) return S.Region(a.id) end

-- what moves is not the frame whose alpha hides the display
local low = assert(A.Add("power", 0, { cut = "below", limit = 30, look = "text", say = "Wenig Leben!", st = { move = "blink", enter = "fade" } }))
assert(reg(low).body:GetAlpha() == 0 and reg(low).art.p ~= reg(low).body and reg(low).art.moves.blink.playing and reg(low).art.enters == nil)
A.Remove(low.id)

-- round, in the colour of the type, styled twice; the client keeps secret whether its textures show
local dot = assert(A.Add("debuff", 589, { st = { round = true, dispel = true, border = 2 } }))
local art = reg(dot).slot.art
art.typed.ring.IsShown = function() error("a secret answer was tested") end
A.SetLook(dot.id, "border", 3)
assert(reg(dot).built and #reg(dot).slot.button.typed == 1)
-- the faint one under "immer" knows no type
A.Set(dot.id, "show", "always")
assert(reg(dot).underArt.typed == nil)
A.Remove(dot.id)

-- ready only after the spell's own cooldown
local cd = assert(A.Add("cd", 8092, { gcd = true, sound = "bell" }))
local function done() reg(cd).art.swipe:GetScript("OnCooldownDone")() STUB.tick(0.1) end
F.gcd = STUB.clock + 1.5
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(1.6)
done()
assert(#played == 0, "only the global one ran")
F.cooldowns[8102], F.gcd = STUB.clock + 8, STUB.clock + 1.5
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(8.1)
done()
assert(#played == 1)
A.Remove(cd.id)

-- sharing keeps what a group has, and a debuff that counts everybody's
local g = assert(A.AddGroup("G", { way = "right", wrap = 3, scale = 150, fade = 50, anchor = "player", x = 5 }))
assert(A.Add("debuff", 589, { group = g.id, mine = false }))
local n, id = A.Import(assert(A.Export("group", g.id)))
local h = A.Group(id)
assert(n == 1 and h.wrap == 3 and h.scale == 150 and h.fade == 50 and h.anchor == "player" and h.x == 5 and not A.Members(id)[1].mine)
A.RemoveGroup(g.id, true)
A.RemoveGroup(id, true)

-- over a border and back in a fight: the same frames; after it they are free for others
local buff, list = assert(A.Add("buff", 139, { zone = "Elwynn", sound = "ping" })), assert(A.Add("list", 0, { harm = true, zone = "Elwynn" }))
local made, create = 0, _G.CreateFrame
_G.CreateFrame = function(...) made = made + 1 return create(...) end
F.auras("player", { { id = 139 } })
F.fight(true)
for _ = 1, 5 do
    zone = "Westfall"
    STUB.fire("ZONE_CHANGED")
    assert(reg(buff) == nil and F.soundCount() == 0)
    zone = "Elwynn"
    STUB.fire("ZONE_CHANGED")
    assert(F.sees(buff.id) and reg(list).live:IsShown())
end
assert(made == 0, made .. " new frames")
zone = "Westfall"
STUB.fire("ZONE_CHANGED")
F.fight(false)
S.Apply()
assert(A.Add("buff", 1244) and made == 0, "taken over by another one")
_G.CreateFrame = create
while #A.List() > 0 do A.Remove(A.List()[1].id) end

-- a nameplate the client still names while it tells that it goes
local plate = CreateFrame("Frame")
_G.C_NamePlate = { GetNamePlateForUnit = function() return plate end }
F.setTarget({ enemy = true })
local st = assert(A.Add("state", 0, { what = "always", anchor = "plate" }))
assert(reg(st).live:IsShown())
STUB.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
plate = nil
STUB.tick(0.1)
assert(not reg(st).live:IsShown())
-- a frame that refuses ours: on the screen instead, and the next aura is drawn all the same
_G.Refuses = CreateFrame("Frame", "Refuses", UIParent)
_G.Refuses.GetObjectType, _G.Refuses.GetCenter = function() return "Frame" end, function() return 1, 1 end
local f = reg(st).frame
local set, on = f.SetPoint, nil
f.SetPoint = function(self, p, rel, ...) if rel == Refuses then error("refused") end on = rel return set(self, p, rel, ...) end
A.SetAnchor(st.id, "Refuses")
assert(on == UIParent and reg(st).live:IsShown())
f.SetPoint = set
A.Set(st.id, "anchor", nil)

-- a state heard when it begins, not when its pattern goes; the auto attack asked for when it was not listened to
local mounted = true
_G.IsMounted = function() return mounted end
A.Set(st.id, "what", "mount")
A.Set(st.id, "sound", "ping")
played = {}
S.Choose(st.id)
S.Choose(nil)
assert(reg(st).live:IsShown() and #played == 0)
A.Set(st.id, "what", "attack")
STUB.fire("PLAYER_ENTER_COMBAT")
assert(reg(st).live:IsShown())
A.Set(st.id, "off", true)
A.Set(st.id, "off", false)
assert(not reg(st).live:IsShown(), "it ended meanwhile")
F.current[6603] = true
A.Set(st.id, "off", true)
A.Set(st.id, "off", false)
assert(reg(st).live:IsShown(), "still on")
-- another state has its own usual limit
A.Set(st.id, "what", "repair")
assert(A.Get(st.id).limit == 30)
A.Set(st.id, "what", "bags")
assert(A.Get(st.id).limit == 4)
A.Remove(st.id)

-- the global cooldown over without an event is over
local gc = assert(A.Add("gcd", 0, { fight = "in" }))
F.gcd = STUB.clock + 1.5
STUB.fire("SPELL_UPDATE_COOLDOWN")
STUB.tick(60)
F.fight(true)
assert(not reg(gc).live:IsShown())
F.fight(false)
A.Remove(gc.id)

-- combo points: a druid turns into a cat; the fields are drawn once, not with every point
F.unit.player[4] = { 0, 0 }
local cp = assert(A.Add("combo", 0, { look = "bar" }))
assert(not reg(cp).live:IsShown())
F.unit.player[4] = { 0, 5 }
STUB.fire("UNIT_MAXPOWER", "player")
assert(reg(cp).live:IsShown())
local drawn, fields = 0, R.Fields
R.Fields = function(...) drawn = drawn + 1 return fields(...) end
for i = 1, 5 do F.points = i STUB.fire("UNIT_POWER_FREQUENT", "player") end
assert(drawn == 0 and reg(cp).art.fields[5].value == 5)
R.Fields = fields
A.Remove(cp.id)

-- the conditions of a boss timer; its test shows all the same
_G.IsInRaid, _G.IsInGroup = function() return true end, function() return true end
local boss = assert(A.Add("boss", 0, { boss = 3488, first = 20, every = 20, lead = 0, mount = "no" }))
F.fight(true)
STUB.fire("ENCOUNTER_START", 3488, "x", 3, 10); STUB.tick(1)
assert(not reg(boss).live:IsShown(), "mounted")
mounted = false
STUB.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(reg(boss).live:IsShown())
STUB.fire("ENCOUNTER_END", 3488, "x", 3, 10, 1)
F.fight(false)
mounted = true
assert(NS.AuraBoss.Test(boss.id))
STUB.tick(2)
assert(reg(boss).live:IsShown())
A.Remove(boss.id)

-- a name in the middle of an icon; lists offer only what there is for them; two rules from the same second on
local b = assert(A.Add("buff", 139))
assert(A.SetLook(b.id, "nameAt", "mid") and reg(b).slot.art.words:IsShown())
local li = assert(A.Add("list", 0, { what = "steal", unit = "target" }))
assert(li.what == "steal")
A.Set(li.id, "harm", true)
assert(A.Get(li.id).what == "all")
local function written(looks, s) return R.Formatter({ kind = "buff", show = "on", look = "icon", size = 40, st = looks }):write(s) end
assert(written({ timeAs = "clock", timeTenths = 60 }, 91) == "1:31" and written({ timeTenths = 60 }, 4000) == "2h" and written({ timeTenths = 60 }, 59.94) == "59.9")
-- from some stacks on it shines, for the client starts an animation with the button
A.Set(b.id, "stacks", 3)
A.SetLook(b.id, "glow", "pulse")
assert(next(reg(b).slot.button.anims) == nil and reg(b).slot.art.glow:IsShown())
print("auras full review ok")
