-- The page Auras (F-393): a new aura by the menu and the spell list, its fields, another spell, copy and delete with the question, the
-- pattern of the chosen one, "Verschieben", the page in a fight, the command.
local F = dofile(ADDON_DIR .. "/../tests/aura_fixture.lua")
STUB.class = "PRIEST"
STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(1)
local A, S = NS.Auras, NS.AuraShow
NS.ToggleMain()
SlashCmdList.AMISIA("auras")
assert(NS.CurrentPage() == "auras")
local f = NS.PageFrame("auras")
assert(f.empty:IsShown() and f.empty.title:GetText() == "Noch keine Auren" and not f.edit:IsShown() and not f.pick:IsShown())

local function menu(text)
    for _, b in ipairs(AmisiaMenu.buttons) do
        if b:IsShown() and (b.text and b.text.GetText and b.text:GetText() or b.label and b.label:GetText() or b:GetText()) == text then return b:Click() end
    end
    error("no menu entry " .. text)
end
local function spell(name)
    for _, r in ipairs(f.pick.list.rows) do if r:IsShown() and r.item and r.item.name == name then return r:Click() end end
    error("no spell " .. name)
end
local function search(text)
    f.pick.search:SetText(text)
    f.pick.search:GetScript("OnTextChanged")(f.pick.search)
end

f.new:Click()
menu("Schwächungszauber")
assert(f.pick:IsShown() and f.pick.title:GetText() == "Schwächungszauber wählen")
search("quatsch")
assert(f.pick.none:IsShown() and #f.pick.list.items == 0)
search("schmerz")
spell("Schattenwort: Schmerz")
local a = A.List()[1]
assert(#A.List() == 1 and a.kind == "debuff" and a.spell == 589 and f.edit:IsShown() and not f.pick:IsShown())
assert(f.edit.title:GetText() == "Schattenwort: Schmerz" and f.edit.fields.mine:GetChecked() and f.edit.fields.unit:IsShown() and not f.edit.fields.width:IsShown())
assert(S.Chosen() == a.id and S.Region(a.id).cover:IsShown(), "its pattern stands on the screen")

-- the fields, in three parts
assert(f.edit.fields.show:IsShown() and not f.edit.fields.look:IsShown() and not f.edit.forAll:IsShown())
f.edit.tabs.look:Click()
assert(f.edit.fields.look:IsShown() and not f.edit.fields.show:IsShown() and not f.edit.fields.barTex:IsShown() and f.edit.colors.border:IsShown())
f.edit.fields.look:Cycle()
assert(A.List()[1].look == "bar" and A.List()[1].size == 22 and f.edit.fields.width:IsShown(), "a bar has a width")
assert(f.edit.fields.barTex:IsShown() and not f.edit.fields.swipe:IsShown())
f.edit.fields.border.plus:Click()
assert(A.Look(A.List()[1], "border") == 1)
-- a colour: the client's picker gives it, cancel takes it back
local info
_G.ColorPickerFrame = { SetupColorPickerAndShow = function(_, i) info = i end, GetColorRGB = function() return 1, 0, 0.5 end }
f.edit.colors.border:Click()
assert(info.r == 0)
info.swatchFunc()
assert(A.Look(A.List()[1], "borderColor") == "ff0080" and f.edit.colors.border.hex == "ff0080")
info.cancelFunc()
assert(A.Look(A.List()[1], "borderColor") == "000000")
f.edit.colors.barTex:Click()
info.swatchFunc()
assert(A.List()[1].st.barColor == "ff0080")
info.cancelFunc()
assert(A.List()[1].st.barColor == nil, "back to the kind's own colour, not saved")
ColorPickerFrame.Hide = function() info = nil end
f.edit.tabs.text:Click()
f.edit.fields.font:Cycle()
f.edit.fields.shadow:Cycle()
assert(A.Look(A.List()[1], "font") == "arial" and A.Look(A.List()[1], "shadow") == "soft" and f.edit.colors.font:IsShown())
f.edit.tabs.trigger:Click()
f.edit.tabs.trigger:Click()
f.edit.fields.show:Cycle()
assert(A.List()[1].show == "off" and S.Look(A.List()[1]) == "icon", "missing is always an icon")
f.edit.tabs.look:Click()
f.edit.fields.x.plus:Click()
f.edit.seconds.x.minus:Click()
assert(A.List()[1].x == 1 and A.List()[1].y == -1)
f.edit.tabs.load:Click()
f.edit.fields.on:Click()
assert(A.List()[1].off and f.list.rows[1].item.head == "Nicht geladen (1)" and f.list.rows[2].sub:GetText():find("^ausgeschaltet"))
f.edit.fields.on:Click()
f.edit.fields.who:Cycle()
assert(A.List()[1].who == "class")

-- another spell keeps the rest; cancel changes nothing
f.edit.spell:Click()
f.pick.cancel:Click()
assert(A.List()[1].spell == 589 and f.edit:IsShown())
f.edit.spell:Click()
search("verw")
spell("Verwunden")
assert(#A.List() == 1 and A.List()[1].spell == 772 and A.List()[1].show == "off")

-- copy, delete with the question
f.edit.copy:Click()
assert(#A.List() == 2 and S.Chosen() == A.List()[2].id)
f.edit.tabs.text:Click()
STUB.messages = {}
f.edit.forAll:Click()
assert(#STUB.messages == 1 and STUB.messages[1]:find("0 Auren", 1, true), "the copy looks the same already")
f.edit.tabs.trigger:Click()
f.edit.remove:Click()
AmisiaConfirmFrame.cancel:Click()
assert(#A.List() == 2)
f.edit.remove:Click()
AmisiaConfirmFrame.ok:Click()
assert(#A.List() == 1 and S.Region(2) == nil)

-- moving: over the main window, off by a right click on a pattern
f.move:Click()
local r = S.Region(A.List()[1].id)
assert(S.Moving() and f.move.on and r.frame:GetFrameStrata() == "FULLSCREEN")
r.cover:GetScript("OnClick")(r.cover, "RightButton")
assert(not S.Moving() and not f.move.on and r.frame:GetFrameStrata() == "MEDIUM")

-- a fight: the pattern goes, moving is refused, a change says when it applies; afterwards the pattern is back
F.fight(true)
STUB.tick(1)
assert(not r.cover:IsShown())
STUB.messages = {}
f.move:Click()
SlashCmdList.AMISIA("auras verschieben")
assert(not S.Moving() and #STUB.messages == 2, "said why")
f.edit.tabs.look:Click()
f.edit.fields.size.plus:Click()
assert(f.note:GetText():find("Das Spiel sperrt Auren gerade", 1, true), tostring(f.note:GetText()))
F.fight(false)
STUB.tick(1)
assert(S.Chosen() == A.List()[1].id and r.frame:GetWidth() == A.List()[1].size)
NS.ShowPage("settings")
assert(S.Chosen() == nil or not f:IsVisible())
print("auras page ok")
