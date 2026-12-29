-- Auras fully adjustable (F-405, D-309): health and power, combo points, swing timer, global cooldown, totems, states, lists of auras; what is
-- secret in a fight goes unread into the widgets (the fixture's secrets raise when compared); the new conditions, anchors, rows, looks, undo.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
local played, spoken = {}, {}
_G.PlaySound = function(id) played[#played + 1] = id end
_G.C_VoiceChat = { SpeakText = function(voice, text, rate, volume) assert(type(voice) == "number" and type(rate) == "number" and type(volume) == "number") spoken[#spoken + 1] = text end }
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S, V, R = NS.Auras, NS.AuraShow, NS.AuraState, NS.AuraArt
NS.ReportError = function(e) error(e) end
UIParent.GetCenter = function() return 960, 540 end
local function art(a) return S.Region(a.id).art end
local function alpha(a) return F.open(S.Region(a.id).body:GetAlpha()) end
local function listens(event) for key in pairs(V.Listening()) do if key:find("^" .. event .. " ") then return true end end return false end
assert(next(V.Listening()) == nil, "nothing to listen to without auras")

-- health as a bar: out of a fight and in one, where the client hides the numbers
local hp = assert(A.Add("power", 0, { look = "bar" }))
assert(hp.what == "health" and hp.unit == "player" and hp.cut == "none" and hp.sound == nil and A.Title(hp) == "Ich: Leben")
assert(art(hp).bar.value == 80 and art(hp).bar.max == 100 and listens("UNIT_HEALTH") and not listens("UNIT_POWER_FREQUENT"))
F.fight(true)
F.unit.player.health[1] = 40
STUB.fire("UNIT_HEALTH", "player")
assert(issecretvalue(art(hp).bar.value) and F.open(art(hp).bar.value) == 40, "handed on unread")
-- only under 30 %: the client's curve decides
A.Set(hp.id, "cut", "below")
A.Set(hp.id, "limit", 30)
assert(alpha(hp) == 0 and not S.Waiting(), "at once, in the fight too")
F.unit.player.health[1] = 20
STUB.fire("UNIT_HEALTH", "player")
assert(alpha(hp) == 1)
A.Set(hp.id, "cut", "above")
assert(alpha(hp) == 0)
A.Set(hp.id, "cut", "none")
A.SetLook(hp.id, "warn", 50)
A.SetLook(hp.id, "warnColor", "ff0000")
assert(F.open(art(hp).bar.barColor[1]) == 1 and F.open(art(hp).bar.barColor[2]) == 0, "red under the half")
for _, as in ipairs({ "number", "both", "percent" }) do A.SetLook(hp.id, "valueAs", as) end
F.fight(false)
-- the target: goes with it, not on a corpse; a power it does not have
A.Set(hp.id, "unit", "target")
assert(not S.Region(hp.id).live:IsShown() and listens("PLAYER_TARGET_CHANGED"))
F.unit.target = { health = { 10, 100 }, [0] = { 0, 0 }, kind = 0 }
F.setTarget({ enemy = true })
assert(S.Region(hp.id).live:IsShown() and F.open(art(hp).bar.value) == 10)
F.target.dead = true
STUB.fire("UNIT_HEALTH", "target")
assert(not S.Region(hp.id).live:IsShown())
F.setTarget(nil)
A.Set(hp.id, "unit", "player")
A.Set(hp.id, "what", "rage")
assert(not S.Region(hp.id).live:IsShown(), "a priest has no rage")
A.Set(hp.id, "what", "mana")
assert(S.Region(hp.id).live:IsShown() and listens("UNIT_POWER_FREQUENT") and not listens("UNIT_HEALTH"))
A.Remove(hp.id)
assert(next(V.Listening()) == nil, "and nothing after the last")

-- combo points: a field each, from three on
local cp = assert(A.Add("combo", 0, { look = "bar" }))
local fields = art(cp).fields
assert(#fields == 5 and fields[3].min == 2 and fields[3].max == 3)
F.fight(true)
F.points = 3
STUB.fire("UNIT_POWER_UPDATE", "player")
assert(F.open(fields[5].value) == 3)
A.Set(cp.id, "from", 4)
F.unit.player[4] = { 3, 5 }
STUB.fire("UNIT_POWER_UPDATE", "player")
assert(alpha(cp) == 0)
F.unit.player[4], F.points = { 4, 5 }, 4
STUB.fire("UNIT_POWER_UPDATE", "player")
assert(alpha(cp) == 1)
F.fight(false)
F.points = 1
STUB.fire("PLAYER_TARGET_CHANGED")
assert(alpha(cp) == 0, "open outside: compared")
A.Remove(cp.id)

-- the swing timer runs with the swing of its hand and tells when the next is ready
local sw = assert(A.Add("swing", 0, { look = "bar", sound = "ping" }))
assert(not S.Region(sw.id).live:IsShown())
STUB.fire("PLAYER_SWING", 1.8, 1)
assert(not S.Region(sw.id).live:IsShown(), "the other hand")
STUB.fire("PLAYER_SWING", 2.6, 0)
assert(S.Region(sw.id).live:IsShown() and art(sw).bar.duration.len == 2.6 and art(sw).bar.direction == 1)
A.SetLook(sw.id, "barFill", true)
assert(art(sw).bar.direction == 0, "fills")
STUB.tick(2.7)
played = {}
art(sw).swipe:GetScript("OnCooldownDone")(); STUB.tick(0.1)
assert(not S.Region(sw.id).live:IsShown() and #played == 1)
A.Remove(sw.id)

-- the global cooldown, read from a spell of the book without a cooldown of its own
local gc = assert(A.Add("gcd", 0))
F.cooldowns[139], F.gcd = STUB.clock + 30, STUB.clock + 1.5
STUB.fire("SPELL_UPDATE_COOLDOWN")
assert(S.Region(gc.id).live:IsShown() and art(gc).swipe.duration.global)
STUB.tick(1.6)
art(gc).swipe:GetScript("OnCooldownDone")(); STUB.tick(0.1)
assert(not S.Region(gc.id).live:IsShown())
STUB.fire("SPELL_UPDATE_COOLDOWN")
assert(not S.Region(gc.id).live:IsShown(), "another spell's cooldown is none")
A.Remove(gc.id)
F.cooldowns[139] = nil

-- a totem: stands, is missing
local tot = assert(A.Add("totem", 0, { slot = 3 }))
F.fight(true)
assert(alpha(tot) == 0)
F.totems[3] = { name = "Totem der Tests", icon = 7, at = STUB.clock, len = 60 }
STUB.fire("PLAYER_TOTEM_UPDATE", 3)
assert(alpha(tot) == 1 and F.open(art(tot).icon.texture) == 7)
A.Set(tot.id, "show", "off")
assert(alpha(tot) == 0)
F.totems[3] = nil
STUB.fire("PLAYER_TOTEM_UPDATE", 3)
assert(alpha(tot) == 1)
F.fight(false)
A.Remove(tot.id)

-- states of a spell: heard when they begin, not when the aura is made; a range check only while one is wanted
F.lit[8102] = true
local lit = assert(A.Add("spell", 8092, { what = "glow", sound = "bell", talk = true, say = "Los" }))
played = {}
assert(S.Region(lit.id).live:IsShown() and #played == 0)
F.lit[8102] = false
STUB.fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 8102)
assert(not S.Region(lit.id).live:IsShown())
F.lit[8102] = true
STUB.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 8102)
assert(S.Region(lit.id).live:IsShown() and #played == 1 and spoken[1] == "Los")
A.Set(lit.id, "what", "range")
assert(F.watched[8102] and not S.Region(lit.id).live:IsShown(), "no target: neither near nor far")
F.setTarget({ enemy = true })
assert(not S.Region(lit.id).live:IsShown())
F.far[8102] = true
STUB.fire("SPELL_RANGE_CHECK_UPDATE", 8102, false, true)
assert(S.Region(lit.id).live:IsShown())
A.Remove(lit.id)
assert(F.watched[8102] == nil)
F.setTarget(nil)

-- the player's states and a fixed text
local mounted, dur = false, 80
_G.IsMounted = function() return mounted end
_G.GetInventoryItemDurability = function(slot) if slot == 5 then return dur, 100 end end
local st = assert(A.Add("state", 0, { what = "repair", limit = 30, show = "always" }))
assert(st.show == "on" and not S.Region(st.id).live:IsShown())
dur = 20
STUB.fire("UPDATE_INVENTORY_DURABILITY")
assert(S.Region(st.id).live:IsShown() and art(st).time:GetText() == "20 %")
A.Set(st.id, "what", "mount")
A.Set(st.id, "show", "off")
assert(S.Region(st.id).live:IsShown())
mounted = true
STUB.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(not S.Region(st.id).live:IsShown())
A.Set(st.id, "what", "always")
A.Set(st.id, "look", "text")
A.Set(st.id, "say", "Hallo")
assert(A.Get(st.id).show == "on" and S.Region(st.id).live:IsShown() and art(st).words:GetText() == "Hallo" and not art(st).time:IsShown())
-- conditions of any aura: a target, mounted, a stance, a boss
A.Set(st.id, "foe", "enemy")
assert(not S.Region(st.id).live:IsShown())
F.setTarget({ enemy = true })
assert(S.Region(st.id).live:IsShown())
F.setTarget({})
assert(not S.Region(st.id).live:IsShown())
A.Set(st.id, "foe", nil)
A.Set(st.id, "mount", "no")
assert(not S.Region(st.id).live:IsShown())
mounted = false
STUB.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(S.Region(st.id).live:IsShown())
A.Set(st.id, "enc", 3488)
assert(not S.Region(st.id).live:IsShown())
STUB.fire("ENCOUNTER_START", 3488)
assert(S.Region(st.id).live:IsShown())
STUB.fire("ENCOUNTER_END", 3488)
assert(not S.Region(st.id).live:IsShown())
A.Set(st.id, "enc", nil)
local stance = 1
_G.GetShapeshiftForm = function() return stance end
A.Set(st.id, "form", 2)
assert(not S.Region(st.id).live:IsShown())
stance = 2
STUB.fire("UPDATE_SHAPESHIFT_FORM")
assert(S.Region(st.id).live:IsShown())
A.Set(st.id, "form", 0)
assert(A.Get(st.id).form == nil)
-- a buff takes them too: its slot is off meanwhile, in a fight as well
local buff = assert(A.Add("buff", 139, { mount = "no" }))
F.auras("player", { { id = 139 } })
assert(F.sees(buff.id))
F.fight(true)
mounted = true
STUB.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(not F.sees(buff.id))
mounted = false
STUB.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(F.sees(buff.id))
F.fight(false)
A.Set(buff.id, "mount", nil)

-- loading by zone, level and a known spell
local zone, level = "Sturmwind", 60
_G.GetRealZoneText = function() return zone end
_G.GetSubZoneText = function() return "Kathedralenplatz" end
_G.UnitLevel = function() return level end
A.Set(buff.id, "zone", "Eisenschmiede, kathedralenplatz")
assert(A.Loaded(A.Get(buff.id)) and S.Listening().ZONE_CHANGED)
A.Set(buff.id, "zone", "Eisenschmiede")
assert(not A.Loaded(A.Get(buff.id)) and S.Region(buff.id) == nil)
zone = "Eisenschmiede"
STUB.fire("ZONE_CHANGED_NEW_AREA")
assert(A.Loaded(A.Get(buff.id)) and S.Region(buff.id))
A.Set(buff.id, "zone", nil)
A.Set(buff.id, "lvMax", 59)
assert(not A.Loaded(A.Get(buff.id)))
level = 59
STUB.fire("PLAYER_LEVEL_UP", 59); STUB.tick(1.2)
assert(A.Loaded(A.Get(buff.id)))
A.Set(buff.id, "lvMax", nil)
A.Set(buff.id, "needs", 14751)
assert(not A.Loaded(A.Get(buff.id)))
F.book[#F.book + 1] = { 14751 }
STUB.fire("SPELLS_CHANGED"); STUB.tick(1)
assert(A.Loaded(A.Get(buff.id)) and S.Region(buff.id))
A.Set(buff.id, "needs", nil)

-- a list: the client's group, its words and conditions, its lines
local li = assert(A.Add("list", 0, { harm = true, unit = "target", what = "mine", max = 6, line = 4, gap = 2, size = 20 }))
local r = S.Region(li.id)
local part = r.list.parts.list
assert(part.filter == "HARMFUL|PLAYER" and part.max == 6 and part.layout.elementWidth == 20 and part.layout.elementSpacing == 2)
assert(r.list.corner == "TOPLEFT" and r.list.axis == 0 and r.list.lineSize == 4 * 22 - 2 + 0.5 and r.frame:GetWidth() == 86 and r.frame:GetHeight() == 42)
F.setTarget({ enemy = true }, { { id = 589, harmful = true, mine = true }, { id = 772, harmful = true }, { id = 594, harmful = true, mine = true } })
assert(#part.list == 2 and r.live:IsShown())
A.Set(li.id, "way", "up")
A.Set(li.id, "turn", true)
assert(r.list.corner == "BOTTOMRIGHT" and r.list.axis == 1 and r.list.grow[1] == -1 and r.list.grow[2] == 1 and r.frame:GetHeight() == 86)
A.Set(li.id, "what", "all")
A.Set(li.id, "more", { 589 })
assert(#part.list == 2 and part.ids[594] and not part.ids[772], "all ranks of the chosen one")
A.Set(li.id, "without", true)
assert(#part.list == 1 and part.want.excludeSpellIDs[589] and part.want.includeSpellIDs == nil)
A.Set(li.id, "order", "new")
assert(part.sort == 8 and part.back == 1)
A.Set(li.id, "what", "boss")
assert(part.want.isBossAura == true)
A.SetLook(li.id, "dispel", true)
assert(#r.buttons[1].button.typed == 4)
A.SetLook(li.id, "round", true)
assert(#r.buttons[1].button.typed == 1, "a disc behind a round one")
A.SetLook(li.id, "dispel", false)
assert(#r.buttons[1].button.typed == 0)
F.setTarget(nil)
assert(not r.live:IsShown())
F.fight(true)
A.Set(li.id, "size", 40)
assert(S.Waiting() and r.frame:GetWidth() ~= 82)
F.fight(false)
assert(not S.Waiting())
A.Remove(li.id)

-- more on a cooldown: charges, the global cooldown, colours, grey, only while usable; an item only when few are left
local cd = assert(A.Add("cd", 8092, { show = "always", gcd = true }))
F.charges[8102] = { 1, 2, 9 }
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(art(cd).count.text == 1 and art(cd).swipe.duration.global)
A.Set(cd.id, "gcd", false)
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(art(cd).swipe.duration.charge, "the next charge")
F.fight(true)
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(F.open(art(cd).count.text) == 1)
F.fight(false)
F.charges[8102] = nil
A.SetLook(cd.id, "tintRange", true)
A.SetLook(cd.id, "tintPoor", true)
A.SetLook(cd.id, "greyRun", true)
F.setTarget({ enemy = true })
assert(art(cd).icon.vertexColor[2] == 0.25, "too far")
F.far[8102], F.poor[8102] = nil, true
STUB.fire("SPELL_UPDATE_USABLE")
assert(art(cd).icon.vertexColor[3] == 1 and art(cd).icon.vertexColor[1] == 0.35)
F.poor[8102] = nil
STUB.fire("SPELL_UPDATE_USABLE")
assert(art(cd).icon.vertexColor[1] == 1)
F.cooldowns[8102] = STUB.clock + 5
local grey
art(cd).icon.SetDesaturation = function(_, v) grey = v end
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(grey == 1)
STUB.tick(6)
assert(grey == 0 or (art(cd).swipe:GetScript("OnCooldownDone")() or STUB.tick(0.1) or true) and grey == 0)
A.Set(cd.id, "useOnly", true)
F.usable[8102] = false
STUB.fire("SPELL_UPDATE_USABLE")
assert(not S.Region(cd.id).live:IsShown())
F.usable[8102] = nil
STUB.fire("SPELL_UPDATE_USABLE")
assert(S.Region(cd.id).live:IsShown())
A.Remove(cd.id)
F.setTarget(nil)
local potion = assert(A.Add("item", 0, { item = 13444, few = 3 }))
assert(not S.Region(potion.id).live:IsShown())
F.items[13444].count = 2
STUB.fire("BAG_UPDATE_DELAYED"); STUB.tick(0.1)
assert(S.Region(potion.id).live:IsShown() and art(potion).count.text == "2")
A.Remove(potion.id)

-- stacks, an own icon and the mouse on the client's button
local b = S.Region(buff.id).slot.button
A.Set(buff.id, "stacks", 3)
A.SetLook(buff.id, "glow", "pulse")
assert(b.stackFrom == 3 and S.Region(buff.id).slot.art.glow.parent == b.stackBar and S.Region(buff.id).slot.art.glow:IsShown())
A.Set(buff.id, "stacks", 0)
assert(S.Region(buff.id).slot.art.glow.parent == b)
A.Set(buff.id, "pic", "Interface/Icons/Test_01")
assert(A.Get(buff.id).pic == "Interface\\Icons\\Test_01" and b.Icon == nil and S.Region(buff.id).slot.art.icon.texture == "Interface\\Icons\\Test_01")
A.Set(buff.id, "pic", "C:\\x.exe")
assert(A.Get(buff.id).pic == nil and b.Icon ~= nil, "only the game's files; the client's icon again")
A.Set(buff.id, "mouse", true)
assert(b.mouseEnabled and b.cancel == "RightButtonUp")
A.Set(buff.id, "mouse", false)
assert(not b.mouseEnabled and b.cancel == nil)
A.Set(buff.id, "soundMore", "ping")
local n = 0
for _, s in ipairs(F.sounds) do if s and s.trigger == 1 then n = n + 1 end end
assert(n > 0)

-- how a time is written: the client's rules, read here as the client would
local function written(looks, seconds)
    local a = { kind = "buff", spell = 139, show = "on", look = "icon", size = 40, st = looks }
    return R.Formatter(a):write(seconds)
end
assert(R.Formatter({ kind = "buff", st = {} }) == nil, "the usual way is the client's own")
assert(written({ timeAs = "clock" }, 91) == "1:31" and written({ timeAs = "clock" }, 125.5) == "2:05" and written({ timeAs = "clock" }, 9.2) == "10")
assert(written({ timeAs = "secs" }, 91) == "91" and written({ timeTenths = 3 }, 2.44) == "2.4" and written({ timeTenths = 3 }, 5.2) == "6" and written({ timeTenths = 3 }, 119) == "2m")
assert(written({ timeFrom = 10 }, 30) == "" and written({ timeFrom = 10 }, 7) == "7" and written({ timeFrom = 10, timeTenths = 3 }, 1) == "1.0" and written({ timeAs = "clock", timeFrom = 60 }, 61) == "")

-- where a place counts from: the target's nameplate, the mouse, a frame; its pattern stands on the screen
local plate
_G.C_NamePlate = { GetNamePlateForUnit = function(u) assert(u == "target") return plate end }
A.Set(st.id, "anchor", "plate")
assert(not S.Region(st.id).live:IsShown(), "no nameplate, no aura")
plate = CreateFrame("Frame")
F.setTarget({ enemy = true })
assert(S.Region(st.id).live:IsShown() and S.Region(st.id).rel == plate)
S.Move(true)
assert(S.Region(st.id).rel == UIParent)
S.Move(false)
assert(S.Region(st.id).rel == plate)
plate = nil
STUB.fire("NAME_PLATE_UNIT_REMOVED", "nameplate1"); STUB.tick(0.1)
assert(not S.Region(st.id).live:IsShown())
A.Set(st.id, "anchor", "mouse")
assert(S.Region(st.id).live:IsShown() and S.Region(st.id).rel ~= UIParent)
_G.TestFrame1 = CreateFrame("Frame", "TestFrame1", UIParent)
_G.TestFrame1.GetObjectType = function() return "Frame" end
_G.TestFrame1.GetCenter = function() return 100, 100 end
assert(not A.Set(st.id, "anchor", "frame") or A.Get(st.id).anchor == nil, "a frame needs a name")
A.SetAnchor(st.id, "TestFrame1")
assert(S.Region(st.id).rel == TestFrame1 and A.Get(st.id).anchorTo == "TestFrame1")
A.SetAnchor(st.id, "os.exit()")
assert(A.Get(st.id).anchor == nil, "only a name")
local got
_G.GetMouseFoci = function() return { TestFrame1 } end
local sheet = S.PickFrame(function(name) got = name or "none" end)
sheet:GetScript("OnUpdate")(sheet, 0.2)
sheet:GetScript("OnClick")(sheet, "LeftButton")
assert(got == "TestFrame1" and not sheet:IsShown())
S.PickFrame(function(name) got = name or "none" end)
F.fight(true)
assert(got == "none" and not sheet:IsShown(), "a fight ends the choice")
F.fight(false)
A.Set(st.id, "anchor", nil)

-- rows: several lines, from the middle, all of one size
local g = assert(A.AddGroup("Reihe"))
local row = {}
for i = 1, 5 do row[i] = assert(A.Add("cd", 8092, { group = g.id, x = 0, y = 0 })) end
A.SetGroup(g.id, "way", "right")
A.SetGroup(g.id, "wrap", 2)
local function at(i) local p = S.PlaceOf(row[i].id) return p[1] .. "," .. p[2] end
assert(at(1) == "0,0" and at(2) == "44,0" and at(3) == "0,-44" and at(5) == "0,-88", at(3))
A.SetGroup(g.id, "way", "midH")
assert(at(1) == "-22,0" and at(2) == "22,0" and at(5) == "0,-88", at(1) .. " " .. at(5))
A.SetGroup(g.id, "scale", 50)
A.SetGroup(g.id, "fade", 50)
assert(S.Region(row[1].id).frame:GetWidth() == 20 and A.Get(row[1].id).size == 40 and at(2) == "12,0" and alpha(row[1]) == 0.5)
A.SetGroup(g.id, "anchor", "mouse")
assert(S.PlaceOf(row[1].id)[3] == "mouse")

-- snapping: near an edge of another one, to the middle of the screen
A.RemoveGroup(g.id, true)
A.Set(buff.id, "x", 100)
A.Set(buff.id, "y", 0)
A.SetSnap(true)
S.Move(true)
local q = S.Region(st.id)
q.frame.GetCenter = function() return 960 + 97, 540 + 60 end
q.cover:GetScript("OnDragStart")(q.cover)
q.cover:GetScript("OnDragStop")(q.cover)
assert(A.Get(st.id).x == 100, "in line with the other: " .. A.Get(st.id).x)
S.Move(false)
q.frame.GetCenter = nil

-- undo, one step at a time; steps within a moment are one
STUB.tick(2)
A.Set(buff.id, "size", 50)
A.Set(buff.id, "size", 51)
STUB.tick(2)
A.Remove(st.id)
assert(A.Undo() and A.Get(st.id) and A.Get(buff.id).size == 51)
assert(A.Undo() and A.Get(buff.id).size == 40)
-- the look of one for another
A.SetLook(buff.id, "glow", "still")
A.CopyLook(buff.id)
assert(A.PasteLook(st.id) and A.Look(A.Get(st.id), "glow") == "still" and A.Get(st.id).look == "icon" and A.Get(st.id).say == "Hallo")

while #A.List() > 0 do A.Remove(A.List()[1].id) end
STUB.fire("PLAYER_TARGET_CHANGED")
assert(next(V.Listening()) == nil and not S.Listening().PLAYER_TARGET_CHANGED, "quiet again")

-- every kind in every shape with every look at its ends, out of a fight and in one: nothing breaks, nothing secret is read
local KINDS = { { "buff", 139 }, { "buff", 139, { show = "off" } }, { "debuff", 589 }, { "cd", 8092 }, { "item", 0, { item = 13 } }, { "weapon", 0 }, { "cast", 0 }, { "power", 0 }, { "combo", 0 },
    { "swing", 0 }, { "gcd", 0 }, { "totem", 0 }, { "spell", 8092 }, { "state", 0, { what = "bags" } }, { "list", 0, { harm = true, unit = "player" } } }
local function ends(d) if type(d[2]) == "table" and not d.set then return d[2] elseif d[2] == "bool" then return { true } elseif d[2] == "color" then return { "123456" } end return NS.SortedKeys(d[2]) end
local tried = 0
for _, k in ipairs(KINDS) do
    for _, shape in ipairs({ "icon", "bar", "text" }) do
        local more = { look = shape, note = "Notiz" }
        for x, v in pairs(k[3] or {}) do more[x] = v end
        local a = assert(A.Add(k[1], k[2], more), k[1])
        for key, d in pairs(A.STYLE) do
            for _, v in ipairs(ends(d)) do
                A.SetLook(a.id, key, v)
                tried = tried + 1
            end
        end
        S.Choose(a.id, nil, true)
        S.Choose(nil)
        F.fight(true)
        for _, e in ipairs({ "UNIT_HEALTH", "UNIT_POWER_UPDATE", "SPELL_UPDATE_COOLDOWN", "PLAYER_TOTEM_UPDATE" }) do STUB.fire(e, "player") end
        STUB.tick(0.1)
        F.fight(false)
        A.Remove(a.id)
    end
end
-- the ready made ones
for _, p in ipairs(A.Presets()) do assert(p[3](), p[1]) end
assert(A.Import(assert(A.Export("all"))) == #A.Presets(), "and shared as a text")
print(("auras full ok (%d looks)"):format(tried))
