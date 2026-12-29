--[[preload
-- a broken list from the saved variables: checked on loading
AmisiaDB = { auras = { v = 1, next = 1, list = { "x",
    { id = 3, kind = "buff", spell = 139, who = "all", size = 9999, x = 0 / 0, unit = "boss1", show = "?" },
    { id = 3, kind = "cd", spell = 5, who = "all" }, { id = 4, kind = "?", spell = 5, who = "all" }, { id = 5, kind = "cd", spell = 5 } } } }
]]
-- The module Auras (F-393, D-300): the list (made, changed, checked on loading), the spells to choose from, and what shows on the screen
-- in and out of a fight: a buff, a missing buff, a debuff over a change of target, a cooldown; nothing secret is ever read or compared.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
local l = AmisiaDB.auras.list
assert(#l == 1 and l[1].size == 400 and l[1].x == 0 and l[1].unit == "player" and l[1].show == "on" and AmisiaDB.auras.next == 4, "checked on loading")
AmisiaDB.auras = nil
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S = NS.Auras, NS.AuraShow
local errors = 0
NS.ReportError = function(e) errors = errors + 1 print(e) end
assert(S.Supported() and #A.List() == 0 and AmisiaDB.auras == nil, "nothing saved before the first aura")

-- a buff: all ranks count, also in a fight
local buff = assert(A.Add("buff", 139))
local ids = A.Spells(buff)
assert(ids[139] and ids[6074] and ids[25315] and not ids[589], "every rank")
assert(buff.unit == "player" and buff.show == "on" and buff.size == 40 and buff.who == "me" and buff.owner == NS.UnitFullName("player"))
assert(not F.sees(buff.id))
F.auras("player", { { id = 6074, mine = true } })
assert(F.sees(buff.id), "a lower rank shows it")
F.fight(true)
F.auras("player", {})
assert(not F.sees(buff.id))
F.auras("player", { { id = 25315 } })
assert(F.sees(buff.id), "in the fight too")

-- changed in the fight: the old display stays, the new one comes after it
assert(A.Set(buff.id, "size", 64) and S.Waiting())
assert(S.Region(buff.id).frame:GetWidth() == 40, "waits")
F.fight(false)
assert(not S.Waiting() and S.Region(buff.id).frame:GetWidth() == 64, "after the fight")
A.Set(buff.id, "mine", true)
F.auras("player", { { id = 25315 } })
assert(not F.sees(buff.id), "somebody else's does not count")
A.Set(buff.id, "mine", false)
assert(F.sees(buff.id))

-- missing: seen while it is not there, never asked for
A.Set(buff.id, "show", "off")
assert(not F.sees(buff.id), "it is there")
F.fight(true)
F.auras("player", {})
assert(F.sees(buff.id), "gone in the fight: shown")
F.auras("player", { { id = 139 } })
assert(not F.sees(buff.id), "back: hidden")
F.fight(false)
local r = S.Region(buff.id)
assert(r.gone.c.parts.gone.layout.elementWidth > 64 + 2 * NS.Theme.AURAS.ROOM and r.gone.icon.layoutScriptsOff, "pushed out of the window, on the allowed template")

-- a debuff on the target: the target changes in the fight; none, dead or a friend shows nothing, also not "missing"
local dot = assert(A.Add("debuff", 589))
assert(dot.unit == "target" and dot.mine == true)
F.setTarget({ enemy = true }, { { id = 594, harmful = true, mine = true } })
assert(F.sees(dot.id))
F.fight(true)
F.setTarget({ enemy = true }, {})
assert(not F.sees(dot.id), "the new target has none")
F.setTarget({ enemy = true }, { { id = 10894, harmful = true, mine = true } })
assert(F.sees(dot.id))
F.fight(false)
A.Set(dot.id, "show", "off")
F.setTarget({ enemy = true }, {})
assert(F.sees(dot.id), "missing on an enemy")
F.setTarget(nil)
assert(not F.sees(dot.id), "no target")
F.setTarget({ enemy = true, dead = true }, {})
assert(not F.sees(dot.id), "a dead one")
F.setTarget({ enemy = true }, {})
assert(F.sees(dot.id) and S.Listening().UNIT_HEALTH)
F.target.dead = true
STUB.fire("UNIT_HEALTH", "target")
assert(not F.sees(dot.id), "it dies: no missing icon on a corpse")
F.setTarget({}, {})
assert(not F.sees(dot.id), "a friend")

-- a cooldown: the rank of the book; ready and running, over its end without an event; in a fight the answer is secret
local cd = assert(A.Add("cd", 8092))
assert(A.CastSpell(cd) == 8102, "the highest known rank")
assert(F.sees(cd.id), "ready")
F.fight(true)
F.cooldowns[8102] = STUB.clock + 8
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(not F.sees(cd.id), "used")
STUB.tick(9)
assert(F.sees(cd.id), "ready again, no event needed")
F.cooldowns[8102] = STUB.clock + 8
A.Set(cd.id, "show", "off")   -- a cooldown is drawn by our own frames: at once
assert(F.sees(cd.id) and not S.Waiting())
STUB.tick(9)
assert(not F.sees(cd.id))
F.fight(false)
A.Set(cd.id, "show", "always")
assert(F.sees(cd.id))
local other = assert(A.Add("cd", 14751))
assert(not F.sees(other.id), "a spell not in the book")
A.Remove(other.id)

-- when: only in a fight, only outside
A.Set(cd.id, "fight", "in")
assert(not F.sees(cd.id))
F.fight(true)
assert(F.sees(cd.id))
F.fight(false)
A.Set(cd.id, "fight", "out")
assert(F.sees(cd.id))
F.fight(true)
assert(not F.sees(cd.id))
-- a new aura in a fight is drawn at once, a deleted one goes
local late = assert(A.Add("buff", 1244))
F.auras("player", { { id = 1244 } })
assert(F.sees(late.id), "new frames are not locked")
A.Remove(late.id)
assert(S.Region(late.id) == nil)
-- the frame of the deleted one is locked: another aura in the fight gets a new one
late = assert(A.Add("buff", 1244))
assert(S.Region(late.id) and not S.Waiting())
F.fight(false)
A.Remove(late.id)

-- moving: patterns of all, also of the hidden ones; a drag is saved; a fight ends it
A.Set(cd.id, "off", true)
assert(S.Region(cd.id) == nil, "switched off")
S.Move(true)
local p = S.Region(cd.id)
assert(S.Moving() and p.cover:IsShown() and not p.live:IsShown(), "the pattern of a switched off one too")
UIParent.GetCenter = function() return 960, 540 end
p.frame.GetCenter = function() return 1060.4, 440 end
p.cover:GetScript("OnDragStart")(p.cover)
p.cover:GetScript("OnDragStop")(p.cover)
assert(A.Get(cd.id).x == 100 and A.Get(cd.id).y == -100)
assert(p.cover.art.bar.value == 0.6, "a bar's pattern is partly full")
-- a fight in the middle of a drag: the frame leaves the mouse, nothing is saved
local stopped = 0
p.frame.StopMovingOrSizing = function() stopped = stopped + 1 end
p.cover:GetScript("OnDragStart")(p.cover)
F.fight(true)
assert(stopped == 1 and p.dragging == nil and A.Get(cd.id).x == 100)
assert(not S.Moving() and not S.Region(buff.id).cover:IsShown(), "a fight ends it")
S.Move(true)
assert(not S.Moving(), "not in a fight")
F.fight(false)

-- for whom
A.Set(cd.id, "off", false)
A.Set(cd.id, "who", "class")
assert(A.Get(cd.id).owner == "PRIEST" and A.Mine(A.Get(cd.id)))
A.Get(cd.id).owner = "MAGE"
S.Apply()
assert(not A.Mine(A.Get(cd.id)) and S.Region(cd.id) == nil, "another class's")
A.Set(cd.id, "who", "all")
assert(A.Get(cd.id).owner == nil and S.Region(cd.id))
local copy = assert(A.Copy(dot.id))
assert(copy.id ~= dot.id and copy.spell == 589 and copy.show == "off" and copy.mine and copy.x == 20)

-- the spells to choose from
local function names(list) local o = {} for i, x in ipairs(list) do o[i] = x.name .. ":" .. x.from end return table.concat(o, ",") end
F.auras("player", { { id = 99999 }, { id = 25315 } })
assert(names(A.Find("buff", "player", "")) == "Trank der Tests:now,Erneuerung:now,Machtwort: Seelenstärke:book", names(A.Find("buff", "player", "")))
assert(names(A.Find("debuff", "target", "")) == "Schattenwort: Schmerz:book", names(A.Find("debuff", "target", "")))
assert(names(A.Find("debuff", "target", "verw")) == "Verwunden:class", "a class spell nobody here knows")
assert(names(A.Find("cd", "player", "GEDANK")) == "Gedankenschlag:book")
assert(names(A.Find("buff", "player", "14751")) == "Innerer Fokus:id" and #A.Find("buff", "player", "123456") == 0)
F.fight(true)
assert(names(A.Find("buff", "player", "")) == "Erneuerung:book,Machtwort: Seelenstärke:book", "secret auras are left out")
F.fight(false)

-- light: nothing listens without an aura that needs it; auras of one unit share one container, looked through once per change
AmisiaDB.auras = nil
S.Apply()
local on, ticks = S.Listening()
for event, v in pairs(on) do assert(not v, "listens for nobody: " .. event) end
assert(not ticks, "no clock runs")
local many = {}
for i, id in ipairs({ 139, 1244, 14751, 99999 }) do many[i] = assert(A.Add("buff", id, { x = i * 50 })) end
local c = S.Region(many[1].id).slot.g.c
for _, a in ipairs(many) do assert(S.Region(a.id).slot.g.c == c, "one container for all") end
assert(not S.Listening().PLAYER_TARGET_CHANGED and not S.Listening().SPELL_UPDATE_COOLDOWN, "own buffs need no event of ours")
F.auras("player", { { id = 1244 }, { id = 99999 } })
assert(F.sees(many[2].id) and F.sees(many[4].id) and not F.sees(many[1].id) and not F.sees(many[3].id), "each its own")
local target = assert(A.Add("debuff", 589))
assert(S.Listening().PLAYER_TARGET_CHANGED and S.Listening().UNIT_FLAGS)
local looks = c.looks
F.setTarget({ enemy = true }, {})
assert(c.looks == looks, "a new target does not touch the own buffs")
A.Remove(target.id)
assert(not S.Listening().PLAYER_TARGET_CHANGED, "gone with the last one that needed it")
-- a change of one aura leaves the others alone; a deleted one's slot is used again
local built = S.Region(many[1].id).slot.art
A.Set(many[2].id, "size", 30)
assert(S.Region(many[1].id).slot.art == built)
local n = S.Region(many[1].id).slot.g.n
-- the spellbook tells of a change that is none for the auras: nothing is drawn again, also not after a fight
local looked = c.looks
STUB.fire("SPELLS_CHANGED"); STUB.tick(1)
assert(c.looks == looked)
F.fight(true)
STUB.fire("SPELLS_CHANGED"); STUB.tick(1)
assert(not S.Waiting())
F.fight(false)
A.Remove(many[3].id)
F.auras("player", { { id = 14751 } })
local again = assert(A.Add("buff", 14751))
assert(S.Region(again.id).slot.g.n == n and F.sees(again.id), "no new frames")
-- a burst of cooldown events is one look; the end comes from the client's swipe
local asked = 0
local ask = C_Spell.GetSpellCooldownDuration
C_Spell.GetSpellCooldownDuration = function(...) asked = asked + 1 return ask(...) end
local kick = assert(A.Add("cd", 8092))
asked = 0
for _ = 1, 50 do STUB.fire("SPELL_UPDATE_COOLDOWN") end
STUB.tick(0.1)
assert(asked == 1, asked)
F.cooldowns[8102] = STUB.clock + 0.3
STUB.fire("SPELL_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(not F.sees(kick.id))
STUB.tick(0.3)
S.Region(kick.id).art.swipe:GetScript("OnCooldownDone")()
STUB.tick(0.1)
assert(F.sees(kick.id), "ready the moment the swipe ends")
C_Spell.GetSpellCooldownDuration = ask

-- the looks: only what differs is saved, wrong values fall back, each reaches the screen
local id = many[1].id
assert(A.Get(id).st == nil and A.Look(A.Get(id), "font") == "friz")
for k, v in pairs({ font = "skurri", outline = "thick", shadow = "strong", text = 150, textColor = "FF8000", border = 2, borderColor = "00ff00", glow = "pulse",
    alpha = 60, zoom = 0, swipe = false, timeAt = "below" }) do assert(A.SetLook(id, k, v), k) end
assert(not A.SetLook(id, "font", "comic") or A.Look(A.Get(id), "font") == "friz")
A.SetLook(id, "font", "skurri")
assert(not A.SetLook(id, "nonsense", 1) and not A.SetLook(id, "alpha", 60), "nothing changed")
local t = S.Region(id).slot.art
assert(t.time.fontFile:find("SKURRI") and t.time.fontFlags == "THICKOUTLINE" and t.time.shadowX == 2 and t.time.fontSize == math.floor(40 * 0.42 * 1.5 + 0.5))
assert(#t.edges == 4 and t.edges[1]:IsShown() and t.glow:IsShown() and S.Region(id).slot.button.anims[t.glow.pulse], "border and glow; the client starts the pulse")
assert(S.Region(id).slot.button.alpha == 0.6 and t.swipe:GetAlpha() == 0)
assert(S.Region(many[2].id).slot.art.edges == nil and S.Region(many[2].id).slot.art.glow == nil, "nobody else pays for them")
A.SetLook(id, "glow", "still")
assert(t.glow:IsShown() and not S.Region(id).slot.button.anims[t.glow.pulse] and not t.glow.pulse.playing)
A.SetLook(id, "text", 100)
assert(A.Get(id).st.text == nil, "the usual value is not saved")
A.Set(id, "look", "bar")
for k, v in pairs({ barTex = "flat", barIcon = "right", barColor = "112233", barTurn = true, barBack = 0 }) do A.SetLook(id, k, v) end
assert(t.bar:IsShown() and t.fill.texture:find("WHITE8X8") and t.bar.reverseFill == true and math.abs(t.bar.barColor[1] - 17 / 255) < 1e-6)
A.SetLook(id, "barIcon", "none")
assert(not t.icon:IsShown())
assert(A.LookForAll(id) == #A.List() - 1 and A.Look(A.Get(kick.id), "font") == "skurri" and A.Get(kick.id).size == 40, "the looks for all, no sizes")
A.SetLook(kick.id, "font", "arial")
assert(A.Look(A.Get(id), "font") == "skurri", "no shared table")
F.fight(true)
F.auras("player", { { id = 139 } })
assert(F.sees(id))
F.fight(false)

for _ = 1, A.LIM.max do A.Add("cd", 8092) end
assert(#A.List() == A.LIM.max, "at most")
assert(errors == 0, "no error")
print("auras ok")
