-- The module Auras, what the audit of 2026-12-30 found: the swipe and bar of a frame used again, moving an aura among those the page shows beside it,
-- a target that dies with its first health event, a spell's range once the spellbook came, "Farbe unter %" beside a gradient.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
local played = {}
_G.PlaySound = function(id) played[#played + 1] = id end
local book = F.book
F.book = {}
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S = NS.Auras, NS.AuraShow
NS.ReportError = function(e) error(e) end
local function reg(a) return S.Region(a.id) end

-- the range is watched once the book came, without a fight or an open page
local far = assert(A.Add("spell", 8092, { what = "range" }))
assert(not F.watched[8102])
F.book = book
STUB.fire("SPELLS_CHANGED"); STUB.tick(1)
assert(F.watched[8102], "watched with the book")
A.Remove(far.id)

-- a frame used again: neither the swipe nor the bar of the aura before; a client that counts clearing as an end makes no sound
F.cooldowns[8102] = STUB.clock + 180
local cd = assert(A.Add("cd", 8092, { show = "always", sound = "bell" }))
local frame = reg(cd)
local swipe, bar = frame.art.swipe, frame.art.bar
assert(swipe.duration)
local cleared, clear = 0, swipe.Clear
swipe.Clear = function(self) cleared = cleared + 1 clear(self) self:GetScript("OnCooldownDone")(self) end
A.Set(cd.id, "size", 50)
assert(reg(cd) == frame and swipe.duration and cleared == 0, "a cooldown drawn anew runs on")
A.Remove(cd.id)
local swing = assert(A.Add("swing", 0, { sound = "bell" }))
assert(reg(swing) == frame and swipe.duration == nil and cleared == 1)
STUB.tick(1)
assert(#played == 0)
STUB.fire("PLAYER_SWING", 2, 0)
assert(swipe.duration)
STUB.tick(2.1)
swipe:GetScript("OnCooldownDone")(swipe) STUB.tick(0.1)
assert(#played == 1, "a real end is heard")
A.Remove(swing.id)
local text = assert(A.Add("state", 0, { what = "always" }))
assert(reg(text) == frame and frame.live:IsShown() and swipe.duration == nil)
A.Remove(text.id)
local life = assert(A.Add("power", 0, { look = "bar" }))
assert(reg(life) == frame and F.open(bar.value) == 80)
A.Remove(life.id)
local state = assert(A.Add("state", 0, { what = "always", look = "bar" }))
assert(reg(state) == frame and bar.value == 0)
A.Remove(state.id)
-- a running cast drawn anew is not over because its swipe was cleared
F.setTarget({ enemy = true })
local cast = assert(A.Add("cast", 0, { unit = "target" }))
F.cast({ "target" }, { len = 5 })
assert(reg(cast) == frame and swipe.duration and frame.live:IsShown())
A.Set(cast.id, "size", 60)
STUB.tick(0.1)
assert(frame.live:IsShown() and swipe.duration, "goes on")
F.castEnd({ "target" })
A.Remove(cast.id)

-- "fehlt" goes with a target that dies at once, though the one before died too
local miss = assert(A.Add("debuff", 589, { show = "off" }))
for _ = 1, 2 do
    F.setTarget({ enemy = true })
    assert(reg(miss).live:IsShown())
    F.target.dead = true
    STUB.fire("UNIT_HEALTH", "target")
    assert(not reg(miss).live:IsShown())
end
A.Remove(miss.id)

-- one step up passes what stands in the other part of the page's list; what is passed keeps its order
local a, off1, off2, b = A.Add("buff", 139), A.Add("buff", 1244, { off = true }), A.Add("buff", 1244, { off = true }), A.Add("cd", 8092)
local function order(list) local out = {} for i, x in ipairs(list) do out[i] = x.id end return table.concat(out, " ") end
local function ids(...) local out = {} for i, x in ipairs({ ... }) do out[i] = x.id end return table.concat(out, " ") end
assert(A.Shift(b.id, -1) and order(A.List()) == ids(b, a, off1, off2))
assert(not A.Shift(b.id, -1) and A.Shift(b.id, 1) and order(A.List()) == ids(a, b, off1, off2))
assert(A.Shift(off2.id, -1) and order(A.List()) == ids(a, b, off2, off1))
assert(not A.Shift(off2.id, -1), "the first of its part")
-- groups alike; in a group its auras stand together, loaded or not
local g, h, i = A.AddGroup("G"), A.AddGroup("H", { off = true }), A.AddGroup("I")
assert(A.Shift(i.id, -1, true) and order(A.Groups()) == ids(i, g, h))
for _, x in ipairs({ a, off1, b }) do A.Set(x.id, "group", g.id) end
assert(order(A.Members(g.id)) == ids(a, b, off1))
assert(A.Shift(off1.id, -1) and order(A.Members(g.id)) == ids(a, off1, b))

-- the colour under some percent has no place in a gradient: not offered, but kept
local when
for _, x in ipairs(NS.AuraEdit.FIELDS) do if x[1] == "warn" then when = x.when end end
local mana = assert(A.Add("power", 0, { what = "mana", look = "bar", st = { warn = 30 } }))
assert(when(mana, "bar"))
A.SetLook(mana.id, "barFade", true)
mana = A.Get(mana.id)
assert(not when(mana, "bar") and A.Look(mana, "warn") == 30)
