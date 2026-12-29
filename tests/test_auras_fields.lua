-- The page Auras with everything of F-405: each entry of "Neue Aura", every part of the fields for every kind and shape (what shows fits the
-- aura, a heading only over fields, no two fields on one line), each control changes what it says, the choices from the list on the right,
-- ready made displays, undo, snapping, the look of one aura for another, the fields of a group.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S, E = NS.Auras, NS.AuraShow, NS.AuraEdit
NS.ReportError = function(e) error(e) end
UIParent.GetCenter = function() return 960, 540 end
NS.ToggleMain()
NS.ShowPage("auras")
local f = NS.PageFrame("auras")
local function entries()
    local out = {}
    for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() then out[#out + 1] = b end end
    return out
end
local function menu(text)
    for _, b in ipairs(entries()) do if b.label:GetText() == text then return b:Click() end end
    error("no menu entry " .. text)
end
local function pickRow(name)
    for _, r in ipairs(f.pick.list.rows) do if r:IsShown() and r.item and (name == nil or r.item.name == name) then return r:Click() end end
    error("nothing to pick " .. tostring(name))
end

-- every kind by the menu
for text, kind in pairs({ ["Aurenreihe"] = "list", ["Leben und Ressource"] = "power", ["Combopunkte"] = "combo", ["Schwungtimer"] = "swing", ["Globale Abklingzeit"] = "gcd", ["Totem"] = "totem",
    ["Zustand"] = "state", ["Waffenverzauberung"] = "weapon", ["Boss wirkt gerade"] = "cast" }) do
    f.new:Click()
    menu(text)
    local a = A.Get(S.Chosen())
    assert(a and a.kind == kind and f.edit:IsShown(), text)
end
f.new:Click()
menu("Zauber-Zustand")
pickRow("Gedankenschlag")
assert(A.Get(S.Chosen()).kind == "spell")
f.new:Click()
menu("Gegenstand")
pickRow("Schmuckstück 1")
f.new:Click()
menu("Boss-Timer")
pickRow()
pickRow()
for kind, spell in pairs({ buff = 139, debuff = 589, cd = 8092 }) do assert(A.Add(kind, spell)) end
f.new:Click()
menu("Fertige Anzeigen ...")
assert(#entries() == #A.Presets() + 1)
menu("Hinrichten: Ziel unter 20 %")
local exec = A.Get(S.Chosen())
assert(exec.kind == "power" and exec.unit == "target" and exec.cut == "below" and exec.look == "text" and exec.say == "Hinrichten!")

local function choose(id)
    for _, x in ipairs(f.list.items) do if x.a and x.a.id == id then f.list.rows[1].item = x return f.list.rows[1]:GetScript("OnClick")(f.list.rows[1], "LeftButton") end end
    error("not in the list")
end
-- the page's fields for a: what stands where
local shown = 0
local function lines(a)
    for _, tab in ipairs({ "trigger", "look", "text", "action", "load" }) do
        f.edit.tabs[tab]:Click()
        local at, order = {}, {}
        local function put(fs, what)
            local _, _, _, _, y = fs:GetPoint(1)
            assert(at[y] == nil, tab .. ": " .. what .. " on " .. tostring(at[y]))
            at[y] = what
            order[#order + 1] = { y, what }
        end
        for key, h in pairs(f.edit.heads) do if h:IsShown() then put(h, "head " .. key) end end
        for _, x in ipairs(E.FIELDS) do
            local c = f.edit.fields[x[1]]
            if c and c:IsShown() then
                assert(x[2] == tab and f.edit.labels[x[1]]:GetText() ~= "", x[1])
                put(f.edit.labels[x[1]], x[1])
                shown = shown + 1
                -- a choice stands on something it offers
                if x[4] == "choice" or x[4] == "pick" or x[4] == "spells" then
                    local ok = false
                    for _, v in ipairs(c.choices) do ok = ok or v[1] == c.current end
                    assert(ok, a.kind .. " " .. x[1] .. " stands on " .. tostring(c.current))
                end
            end
        end
        table.sort(order, function(p, q) return p[1] > q[1] end)
        for i, o in ipairs(order) do if o[2]:find("^head") then assert(order[i + 1] and not order[i + 1][2]:find("^head"), tab .. ": a heading over nothing: " .. o[2]) end end
        assert(f.edit.body:GetHeight() >= #order * 20)
    end
end
for _, a in ipairs(NS.SortedKeys(A.List())) do
    local id = A.List()[a].id
    choose(id)
    for _, shape in ipairs({ "icon", "bar", "text" }) do
        A.Set(id, "look", shape)
        lines(A.Get(id))
    end
end
assert(shown > 1500, shown)

-- each control works: turned once, the aura is another one (or the control stood at its end)
local still = {}
for _, a in ipairs({ A.List()[1], A.List()[2], A.List()[#A.List() - 1] }) do
    choose(a.id)
    for _, tab in ipairs({ "trigger", "look", "text", "action", "load" }) do
        f.edit.tabs[tab]:Click()
        for _, x in ipairs(E.FIELDS) do
            local c = f.edit.fields[x[1]]
            if c and x[2] == tab and c:IsShown() and x[4] ~= "pick" and x[4] ~= "spells" and x[4] ~= "line" and x[1] ~= "anchor" and x[1] ~= "on" and x[1] ~= "who" and x[1] ~= "group" and x[1] ~= "unit" then
                local before = A.Get(a.id)
                if x[4] == "toggle" then c:Click() elseif x[4] == "choice" then c:Cycle() elseif c.plus then c.plus:Click() end
                if A.Get(a.id) == before and x[4] ~= "number" then still[#still + 1] = x[1] end
            end
        end
    end
end
assert(#still == 0, "did nothing: " .. table.concat(still, " "))

-- the choices from the list on the right: an own picture, a spell to know, a boss; taken back again
local id = assert(A.Add("buff", 139)).id
choose(id)
f.edit.tabs.look:Click()
local function choice(key, value) f.edit.fields[key].onPick(value) end
choice("pic", "add")
assert(f.pick:IsShown() and f.pick.title:GetText():find("Symbol wählen", 1, true))
pickRow("Gedankenschlag")
assert(A.Get(id).pic == 108102 and f.edit:IsShown() and f.edit.fields.pic.current == "now")
choice("pic", "add")
f.pick.search:SetText("Interface\\Icons\\Spell_Test")
f.pick.search:GetScript("OnTextChanged")(f.pick.search)
pickRow()
assert(A.Get(id).pic == "Interface\\Icons\\Spell_Test")
choice("pic", "none")
assert(A.Get(id).pic == nil)
f.edit.tabs.load:Click()
choice("needs", "add")
pickRow("Gedankenschlag")
assert(A.Get(id).needs == 8102 and A.Loaded(A.Get(id)))
choice("enc", "add")
pickRow()
assert(A.Boss(A.Get(id).enc) ~= nil)
choice("enc", "none")
choice("needs", "none")
assert(A.Get(id).enc == nil and A.Get(id).needs == nil)
-- the bezugspunkt: a frame that is clicked
_G.TestFrame2 = CreateFrame("Frame", "TestFrame2", UIParent)
_G.TestFrame2.GetObjectType, _G.TestFrame2.GetCenter = function() return "Frame" end, function() return 10, 10 end
_G.GetMouseFoci = function() return { TestFrame2 } end
f.edit.tabs.look:Click()
local pick, sheet = S.PickFrame, nil
S.PickFrame = function(fn) sheet = pick(fn) return sheet end
choice("anchor", "frame")
sheet:GetScript("OnUpdate")(sheet, 0.2)
sheet:GetScript("OnClick")(sheet, "LeftButton")
assert(A.Get(id).anchor == "frame" and A.Get(id).anchorTo == "TestFrame2" and f.edit.fields.anchor.current == "frame")
choice("anchor", "screen")
assert(A.Get(id).anchor == nil)
-- undo and snapping stand in the bar; the look of one for another in the menu of a row
STUB.tick(2)
f.edit.tabs.look:Click()
A.SetLook(id, "border", 3)
assert(f.undo:IsShown())
f.undo:Click()
assert(A.Look(A.Get(id), "border") == 0)
f.snap:Click()
assert(A.Snap())
f.snap:Click()
assert(not A.Snap())
A.SetLook(id, "glow", "proc")
local function rowMenu(which, text)
    for _, x in ipairs(f.list.items) do if x.a and x.a.id == which then f.list.rows[1].item = x f.list.rows[1]:GetScript("OnClick")(f.list.rows[1], "RightButton") return menu(text) end end
end
rowMenu(id, "Aussehen kopieren")
rowMenu(exec.id, "Aussehen einfügen")
assert(A.Look(A.Get(exec.id), "glow") == "proc" and A.Get(exec.id).say == "Hinrichten!")

-- a group: all its fields in a row, few when free
local g = assert(A.AddGroup("G"))
for _, x in ipairs(f.list.items) do if x.g then f.list.rows[1].item = x f.list.rows[1]:GetScript("OnClick")(f.list.rows[1], "LeftButton") end end
assert(f.group:IsShown() and not f.group.fields.wrap:IsShown() and f.group.fields.scale:IsShown())
f.group.fields.way.onPick("midH")
assert(f.group.fields.wrap:IsShown() and f.group.fields.anchor:IsShown())
f.group.fields.wrap.plus:Click()
f.group.fields.scale.plus:Click()
f.group.fields.fade.minus:Click()
g = A.Group(g.id)
assert(g.way == "midH" and g.wrap == 1 and g.scale == 101 and g.fade == 99)
print(("auras fields ok (%d fields)"):format(shown))
