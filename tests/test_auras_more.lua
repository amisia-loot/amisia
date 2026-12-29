-- Auras with more to them (F-396, D-304): groups and rows, what an aura loads under, several spells, the focus, items, weapon enchantments,
-- the client's sounds, the colour of the last seconds, texts dragged in the pattern, sharing by text, the list with search, folds and eyes;
-- and what it must not cost: nothing is drawn again for a new place, an unloaded aura has no frame.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
local where, party, role = "none", nil, "NONE"
_G.GetInstanceInfo = function() return "x", where end
_G.IsInRaid = function() return party == "raid" end
_G.IsInGroup = function() return party ~= nil end
_G.UnitGroupRolesAssigned = function() return role end
local played = {}
_G.PlaySound = function(id) played[#played + 1] = id end
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S = NS.Auras, NS.AuraShow
NS.ReportError = function(e) error(e) end
UIParent.GetCenter = function() return 960, 540 end

-- a row: 40 wide each, 4 apart, from the group's place; an unloaded one leaves no gap
local g = assert(A.AddGroup("Heilung"))
local a, b, c = A.Add("buff", 139, { group = g.id, x = 100, y = 50 }), A.Add("buff", 1244, { group = g.id }), A.Add("cd", 8092, { group = g.id })
assert(S.PlaceOf(b.id)[1] == 0, "free: each its own place")
A.SetGroup(g.id, "way", "right")
local function at(x) local p = S.PlaceOf(x.id) return p and p[1] .. "," .. p[2] end
assert(at(a) == "100,50" and at(b) == "144,50" and at(c) == "188,50", at(a) .. " " .. at(b) .. " " .. at(c))
A.Set(b.id, "size", 60)
assert(at(b) == "154,50" and at(c) == "208,50", "by its size: " .. at(b) .. " " .. at(c))
A.Set(b.id, "off", true)
assert(at(b) == nil and at(c) == "144,50" and S.Region(b.id) == nil, "closed up, no frame")
A.Set(b.id, "off", false)
A.SetGroup(g.id, "way", "up")
assert(at(b) == "100,104")
A.Shift(b.id, -1)
assert(at(b) == "100,50" and A.List()[1].id == b.id, "first now")
-- a drag in a row moves the row; the group switched off unloads all
local r = S.Region(a.id)
S.Move(true)
r.frame.GetCenter = function() return 960 + S.PlaceOf(a.id)[1] + 30, 540 + S.PlaceOf(a.id)[2] - 10 end
r.cover:GetScript("OnDragStart")(r.cover)
r.cover:GetScript("OnDragStop")(r.cover)
r.frame.GetCenter = nil
assert(A.Group(g.id).x == 130 and A.Group(g.id).y == 40 and at(b) == "130,40", at(b))
S.Move(false)
A.SetGroup(g.id, "off", true)
assert(S.Region(a.id) == nil and S.Region(c.id) == nil and not A.Loaded(a))
A.SetGroup(g.id, "off", false)

-- a new place draws nothing again
local art = S.Region(a.id).slot.art
local fonts = 0
local set = art.time.SetFont
art.time.SetFont = function(...) fonts = fonts + 1 return set(...) end
A.MoveGroup(g.id, 5, 5)
A.Set(a.id, "where", "all")
assert(fonts == 0 and at(b) == "135,45")
A.SetLook(a.id, "text", 120)
assert(fonts > 0)
A.SetLook(a.id, "text", 100)

-- loading: place, group and role; by itself when one changes, in a fight too
local raid = assert(A.Add("buff", 14751, { where = "raid" }))
assert(not A.Loaded(raid) and S.Region(raid.id) == nil and S.Listening().GROUP_ROSTER_UPDATE)
where, party = "raid", "raid"
STUB.fire("PLAYER_ENTERING_WORLD")
assert(A.Loaded(raid) and S.Region(raid.id))
A.Set(raid.id, "party", "solo")
assert(not A.Loaded(A.Get(raid.id)))
F.fight(true)
party = nil
STUB.fire("GROUP_ROSTER_UPDATE")
assert(A.Loaded(A.Get(raid.id)) and S.Region(raid.id), "left the raid in the fight")
F.fight(false)
A.Set(raid.id, "party", "any")
A.Set(raid.id, "role", "healer")
assert(A.Loaded(A.Get(raid.id)), "no role set: counts")
role = "DAMAGER"
STUB.fire("PLAYER_ROLES_ASSIGNED")
assert(not A.Loaded(A.Get(raid.id)))
A.Remove(raid.id)
assert(not S.Listening().GROUP_ROSTER_UPDATE, "nobody asks any more")
where, role = "none", "NONE"
STUB.fire("PLAYER_ENTERING_WORLD")

-- several spells in one; the focus
A.Set(a.id, "more", { 1244, 139, "x", 14751 })
assert(#A.Get(a.id).more == 2 and A.Spells(A.Get(a.id))[14751])
F.auras("player", { { id = 14751 } })
assert(F.sees(a.id))
F.auras("player", {})
local foc = assert(A.Add("debuff", 589, { unit = "focus", mine = false }))
F.setTarget({ enemy = true }, { { id = 589, harmful = true } }, "focus")
assert(F.sees(foc.id) and S.Listening().PLAYER_FOCUS_CHANGED)
F.setTarget(nil, nil, "focus")
assert(not F.sees(foc.id))

-- sounds: the client plays them, for every rank, only while the aura is loaded
assert(F.soundCount() == 0)
A.Set(foc.id, "sound", "alarm")
A.Set(foc.id, "soundEnd", "bell")
local n = F.soundCount()
local _, order = A.Spells(A.Get(foc.id))
assert(n == 2 * math.min(#order, 40) and order[1] == 589, n)
local s = F.sounds[#F.sounds]
assert(s.unit == "focus" and (s.file == 567458 or s.file == 567399))
A.SetLook(foc.id, "alpha", 50)
assert(F.soundCount() == n, "not twice")
A.Set(foc.id, "off", true)
assert(F.soundCount() == 0, "gone with the aura")
A.Remove(foc.id)

-- an item: a trinket ready, used, ready again with a sound; a potion with its number
local tr = assert(A.Add("item", 0, { item = 13, sound = "ping" }))
assert(F.sees(tr.id) and S.Listening().BAG_UPDATE_COOLDOWN and A.Title(tr) == "Schmuckstück 1")
F.items[13] = { STUB.clock, 1.4 }
STUB.fire("BAG_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(F.sees(tr.id), "the global cooldown is none")
F.items[13] = { STUB.clock, 120 }
STUB.fire("BAG_UPDATE_COOLDOWN"); STUB.tick(0.1)
assert(not F.sees(tr.id))
STUB.tick(121)
S.Region(tr.id).art.swipe:GetScript("OnCooldownDone")()
STUB.tick(0.1)
assert(F.sees(tr.id) and #played == 1 and played[1] == 3175)
local pot = assert(A.Add("item", 0, { item = 13444, show = "always" }))
assert(S.Region(pot.id).art.count:GetText() == "5")
F.items[13444].count = 4
STUB.fire("BAG_UPDATE_DELAYED")
assert(S.Region(pot.id).art.count:GetText() == "4")
local found = A.FindItems("")
assert(#found == 3 and found[3].id == 13444 and found[3].from == "bag", "both trinkets and what can be used")
A.Remove(pot.id)
A.Remove(tr.id)

-- a weapon without its enchantment, also in a fight; the other hand is another matter
local wp = assert(A.Add("weapon", 0, { show = "off" }))
STUB.enchants = {}
STUB.fire("PLAYER_ENTERING_WORLD")
assert(F.sees(wp.id), "none on it")
F.fight(true)
STUB.enchants[0] = true
S.Region(wp.id).hands.maingone.c:UpdateAllAuras()
assert(not F.sees(wp.id))
F.fight(false)
A.Set(wp.id, "show", "on")
assert(F.sees(wp.id))
A.Set(wp.id, "hand", "off")
assert(not F.sees(wp.id))
A.Remove(wp.id)

-- the last seconds in another colour: the client compares
A.SetLook(c.id, "warn", 5)
local curve = S.Region(c.id).binding.curve
assert(curve and #curve.points == 2 and curve.points[1][1] == 0 and curve.points[2][1] == 5 and curve.points[1][2].r == 1)

-- a text dragged in the pattern of the chosen aura
S.Choose(a.id, nil, true)
local h = S.Region(a.id).cover.handles.time
assert(h:IsShown() and not S.Region(a.id).cover.handles.name, "only the texts there are")
h.GetCenter = function() return 500, 500 end
h:GetScript("OnDragStart")(h)
h.GetCenter = function() return 512, 480 end
h:GetScript("OnDragStop")(h)
assert(A.Look(A.Get(a.id), "timeX") == 12 and A.Look(A.Get(a.id), "timeY") == -20)
local p = S.Region(a.id).slot.art.time.points
S.Choose(nil)

-- shapes: a wide icon is cropped, a standing bar stands, a name of one's own beside the icon
A.SetLook(a.id, "wide", 200)
local w, hi = S.Size(A.Get(a.id))
assert(w == 80 and hi == 40)
A.SetLook(a.id, "nameAt", "below")
A.Set(a.id, "say", "Heilt|cffff0000!")
assert(S.Region(a.id).slot.art.words:GetText() == A.Get(a.id).say and not A.Get(a.id).say:find("|", 1, true))
A.Set(a.id, "look", "bar")
A.SetLook(a.id, "barUp", true)
w, hi = S.Size(A.Get(a.id))
assert(w == 22 and hi == 160 and S.Region(a.id).slot.art.bar.orientation == "VERTICAL")

-- sharing: a group as text and back as new auras of this character; nonsense and foreign fields stay out
local before = #A.List()
local text = assert(A.Export("group", g.id))
assert(text:find("^AMISIA%-AURAS1:"))
local count, id = A.Import("  " .. text:sub(1, 30) .. "\n" .. text:sub(31) .. " ")
assert(count == 3 and #A.List() == before + 3 and A.Group(id).name == "Heilung" and A.Group(id).way == "up")
local copy = A.Members(id)
assert(#copy == 3 and copy[1].spell == 1244 and copy[1].who == "me" and copy[2].say == A.Get(a.id).say and A.Look(copy[2], "barUp") == true)
assert(A.Import("hallo") == nil and A.Import("AMISIA-AURAS1:quatsch") == nil and A.Import(text:sub(1, 60)) == nil)
local evil = "AMISIA-AURAS1:" .. NS.CommPack({ v = 1, a = { { kind = "buff", spell = 139, size = 1e9, script = "print(1)", say = "|Hx|hKlick|h", st = { font = {}, alpha = "7", x = 1 } }, 5, { kind = "x" } }, g = "x" })
count, id = A.Import(evil)
local e = A.Members(id)[1]
assert(count == 1 and e.size == 400 and e.script == nil and not e.say:find("|", 1, true) and e.st.alpha == 10 and e.st.font == nil and e.st.x == nil)
A.RemoveGroup(id, true)

-- groups: copied, taken apart, deleted with all in it
local g2 = assert(A.CopyGroup(g.id))
assert(#A.Members(g2.id) == 3)
A.RemoveGroup(g2.id, false)
assert(#A.Members(g2.id) == 0 and #A.Members(nil) >= 3)
for _, x in ipairs(A.Members(nil)) do A.Remove(x.id) end

-- the list: headings, a fold, the search opens it, an eye keeps a pattern, a click on a pattern chooses
NS.ToggleMain()
NS.ShowPage("auras")
local f = NS.PageFrame("auras")
local function list()
    local o = {}
    for i, x in ipairs(f.list.items) do o[i] = x.head or x.g and "G:" .. x.g.name or (x.deep and "-" or "") .. A.Title(x.a) end
    return table.concat(o, "|")
end
assert(list():find("^Geladen %(6%)|G:Heilung|%-Machtwort: Seelenstärke|%-Heilt"), list())
A.SetGroup(g.id, "shut", true)
assert(not list():find("^Geladen %(6%)|G:Heilung|%-Machtwort"), list())
f.search:SetText("seelen")
f.search:GetScript("OnTextChanged")(f.search)
local _, hits = list():gsub("%-Machtwort", "")
assert(hits == 2, "found in the folded one too: " .. list())
f.search:SetText("")
f.search:GetScript("OnTextChanged")(f.search)
A.SetGroup(g.id, "shut", false)
f.list.rows[2]:GetScript("OnClick")(f.list.rows[2], "LeftButton")
assert(f.group:IsShown() and not f.edit:IsShown() and f.group.title:GetText() == "Heilung" and S.Region(b.id).cover:IsShown() and S.Region(c.id).cover:IsShown(), "the whole group as patterns")
f.list.rows[3]:GetScript("OnClick")(f.list.rows[3], "LeftButton")
assert(f.edit:IsShown() and S.Chosen() == b.id and not S.Region(c.id).cover:IsShown())
for _, row in ipairs(f.list.rows) do if row.item and row.item.a and row.item.a.id == c.id then row.eye:Click() end end
assert(S.HasEye(c.id) and S.Region(c.id).cover:IsShown() and S.Region(b.id).cover:IsShown())
S.Region(c.id).cover:GetScript("OnClick")(S.Region(c.id).cover, "LeftButton")
assert(S.Chosen() == c.id)
F.fight(true)
assert(not S.HasEye(c.id) and not S.Region(c.id).cover:IsShown(), "a fight puts the patterns away")
F.fight(false)
local win = NS.AuraEdit.Share("group", g.id)
assert(win:IsShown() and win.area.box:GetText():find("^AMISIA%-AURAS1:"))
win:Hide()
win = NS.AuraEdit.Paste(function() end)
win.area.box:SetText(text)
before = #A.List()
win.ok:Click()
assert(#A.List() == before + 3 and not win:IsShown())

-- light: sixty auras, a new place for one of them takes a moment; nothing listens to targets for own buffs
while #A.List() < A.LIM.max do A.Add("buff", 139, { x = #A.List() }) end
local t0 = os.clock()
for i = 1, 20 do A.Set(A.List()[60].id, "x", i) end
local ms = (os.clock() - t0) * 1000 / 20
assert(ms < 25, "one move with sixty auras: " .. ms .. " ms")
local looks = 0
for _, x in ipairs(A.List()) do local z = S.Region(x.id) if z and z.slot then looks = math.max(looks, z.slot.g.n) end end
assert(looks > 40, "one container for them")
print(("auras more ok (%.1f ms)"):format(ms))
