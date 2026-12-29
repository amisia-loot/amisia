-- What the review of the bigger Auras found (F-396), each as the player would meet it: typed text stays with its aura, conditions look at
-- the group of now, a dragged text and its handle never hang on each other, rows close up for a fight and keep places when dissolved, a
-- long name in "fehlt", sounds and "Im Kampf", one message for many changes, no sound registered twice, the boss clock and a second cast.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
local party
_G.IsInRaid = function() return party == "raid" end
_G.IsInGroup = function() return party ~= nil end
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S, B = NS.Auras, NS.AuraShow, NS.AuraBoss
NS.ReportError = function(e) error(e) end
UIParent.GetCenter = function() return 960, 540 end
local function at(x) local p = S.PlaceOf(x.id) return p and p[1] .. "," .. p[2] end

-- typed without Enter, then another aura or group chosen
local a, b = A.Add("buff", 139), A.Add("buff", 1244)
local g1, g2 = A.AddGroup("Eins"), A.AddGroup("Zwei")
NS.ToggleMain()
NS.ShowPage("auras")
local f = NS.PageFrame("auras")
local function click(id, group)
    for _, r in ipairs(f.list.rows) do
        local x = r.item
        if x and (group and x.g and x.g.id == id or not group and x.a and x.a.id == id) then return r:GetScript("OnClick")(r, "LeftButton") end
    end
    error("no row")
end
click(a.id)
f.edit.tabs.text:Click()
f.edit.fields.say:SetFocus()
f.edit.fields.say:SetText("Meiner")
click(b.id)
assert(A.Get(a.id).say == "Meiner" and A.Get(b.id).say == nil, "with the aura it was typed for")
f.edit.fields.say:SetFocus()
f.edit.fields.say:SetText("Zweiter")
click(g1.id, true)
assert(A.Get(b.id).say == "Zweiter", "not lost on the way to a group")
f.group.fields.name:SetFocus()
f.group.fields.name:SetText("Neu")
click(g2.id, true)
assert(A.Group(g1.id).name == "Neu" and A.Group(g2.id).name == "Zwei")

-- the first aura that asks for the group sees the group of now
party = "group"
A.Set(a.id, "party", "group")
assert(A.Loaded(A.Get(a.id)) and S.Region(a.id), "joined before anybody asked")
A.Set(a.id, "party", "any")

-- a text dropped where it was, and one still held while the pattern is looked at again
click(a.id)
f.edit.tabs.text:Click()
local c = S.Region(a.id).cover
local h, fs = c.handles.time, c.art.time
local function onEachOther()
    local _, x = h:GetPoint(1)
    local _, y = fs:GetPoint(1)
    return x == fs and y == h
end
h.GetCenter = function() return 500, 500 end
h:GetScript("OnDragStart")(h)
S.Refresh()
assert(not onEachOther(), "looked at while dragged")
h:GetScript("OnDragStop")(h)
assert(not onEachOther() and A.Look(A.Get(a.id), "timeX") == 0, "dropped where it was")
h:GetScript("OnDragStart")(h)
F.fight(true)
F.fight(false)
assert(not h.dragging and not onEachOther(), "a fight cuts the drag")
h:GetScript("OnDragStop")(h)
A.Set(a.id, "say", nil)
A.Set(b.id, "say", nil)

-- a row closes up when the fight takes the patterns away
local row = A.AddGroup("Reihe", { way = "right", x = 0, y = 0 })
local r1, r2, r3 = A.Add("buff", 139, { group = row.id }), A.Add("buff", 139, { group = row.id, off = true }), A.Add("buff", 139, { group = row.id })
S.Move(true)
assert(at(r3) == "88,0")
F.fight(true)
assert(at(r3) == "44,0", at(r3))
F.fight(false)

-- out of a row, by any way, it stays where the row had it
A.MoveGroup(row.id, 100, 50)
A.Set(r3.id, "group", nil)
assert(at(r3) == "144,50" and A.Get(r3.id).x == 144, at(r3))
A.Set(r3.id, "group", row.id)
A.SetGroup(row.id, "way", "free")
assert(at(r1) == "100,50" and at(r3) == "144,50")
A.SetGroup(row.id, "way", "right")
A.RemoveGroup(row.id, false)
assert(at(r1) == "100,50" and at(r3) == "144,50")
A.Remove(r1.id) A.Remove(r2.id) A.Remove(r3.id)

-- "fehlt" with a long name: the window holds it, and the aura pushes all of it out
local gone = A.Add("buff", 1244, { show = "off", say = ("Lang "):rep(12), st = { nameAt = "left", nameX = -100 } })
local G = S.Region(gone.id).gone
local room = NS.AuraArt.Room(A.Get(gone.id))
assert(room > NS.Theme.AURAS.ROOM and room >= G.icon.art.words:GetStringWidth() + 100, room)
assert(G.c.parts.gone.layout.elementWidth > 40 + 2 * room, "further than the name reaches")
A.SetLook(gone.id, "nameAt", "none")
assert(NS.AuraArt.Room(A.Get(gone.id)) == NS.Theme.AURAS.ROOM and G.c.parts.gone.layout.elementWidth < 40 + 2 * room)
A.Remove(gone.id)

-- sounds: only while "Im Kampf" fits, not again for a new size, asked again when the client refused
local snd = A.Add("buff", 139, { sound = "bell", fight = "in" })
assert(F.soundCount() == 0, "outside it is silent")
F.fight(true)
local n = F.soundCount()
assert(n > 0)
F.fight(false)
assert(F.soundCount() == 0)
A.Set(snd.id, "fight", "always")
local made = #F.sounds
for i = 41, 45 do A.Set(snd.id, "size", i) end
A.SetLook(snd.id, "barColor", "ff0000")
assert(#F.sounds == made and F.soundCount() == n, "registered once")
local add = C_UnitAuras.AddAuraSound
C_UnitAuras.AddAuraSound = function() return nil end
A.Set(snd.id, "sound", "alarm")
assert(F.soundCount() == 0)
C_UnitAuras.AddAuraSound = add
F.fight(true)
F.fight(false)
assert(F.soundCount() == n, "after the fight again")
A.Remove(snd.id)
assert(F.soundCount() == 0)

-- a bar's cut words are whole again as a text
local boss = A.Add("boss", 0, { boss = 3488, look = "bar", say = "Weg von der Gruppe, sofort alle", first = 20, every = 20, sign = "any" })
click(boss.id)
assert(S.Region(boss.id).cover.art.words:GetWidth() < 200)
A.Set(boss.id, "look", "text")
local w = S.Region(boss.id).cover.art.words
assert(w._w == 0, "0: as wide as the text")

-- the way in: only on what comes and goes by itself, up to the opacity of now
A.SetLook(boss.id, "enter", "fade")
local art = S.Region(boss.id).art
local to
art.fade.SetToAlpha = function(_, v) to = v end
A.SetLook(boss.id, "alpha", 50)
assert(to == 1 and S.Region(boss.id).body:GetAlpha() == 0.5, "inside the frame that carries the opacity")
local under = A.Add("buff", 139, { show = "always", st = { enter = "fade" } })
assert(S.Region(under.id).slot.art.enters and not S.Region(under.id).underArt.enters, "the faint one under it just stands")
local cd = A.Add("cd", 8092, { st = { enter = "fade" } })
assert(not S.Region(cd.id).art.enters)

-- the boss casts twice around the expected time: one use
F.fight(true)
F.target, F.level.target = { enemy = true }, -1
STUB.fire("ENCOUNTER_START", 3488)
local from = STUB.clock
STUB.tick(18)
F.cast({ "target" }, {}) F.castEnd({ "target" })
local due = B.Running(boss.id).due
assert(math.abs(due - from - 38) < 0.01, due - from)
STUB.tick(2.5)
F.cast({ "target" }, {}) F.castEnd({ "target" })
assert(B.Running(boss.id).due == due, "the second cast is not the next use")
STUB.fire("ENCOUNTER_END", 3488)
F.fight(false)

-- many at once: one message
local big = A.AddGroup("Viele")
for i = 1, 15 do A.Add("buff", 139, { group = big.id }) end
local told = 0
NS.Listen("AURAS_CHANGED", function() told = told + 1 end)
local copy = A.CopyGroup(big.id)
assert(#A.Members(copy.id) == 15 and told == 1, told)
A.RemoveGroup(copy.id, true)
told = 0
local count = A.Import(A.Export("group", big.id))
assert(count == 15 and told == 1, told)
assert(not pcall(A.Batch, function() error("x") end))
told = 0
A.Set(a.id, "size", 77)
assert(told == 1, "an error in a batch does not mute the rest")
print("auras review ok")
