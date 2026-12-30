-- Edit boxes (W.LineEdit and its kin): leaving one untouched commits nothing, so an old text cannot undo what changed
-- while it had the focus; typed text, Enter and a text the code wrote into the box commit as before.
STUB.class, STUB.level = "MAGE", 60
local W, T = NS.W, NS.Talents
local function typed(box, text) box:SetText(text); box:GetScript("OnTextChanged")(box, true) end

---------------------------------------------------------------------------
-- The box itself
---------------------------------------------------------------------------
local got = {}
for _, make in ipairs({ W.LineEdit, W.TimeBox, W.SearchBox }) do
    got = {}
    local e = make(UIParent, 100, function(t) got[#got + 1] = t end)
    e:SetText("one")
    e:SetFocus(); e:ClearFocus()
    assert(#got == 0, "untouched: no commit")
    e:SetFocus(); e:GetScript("OnEnterPressed")(e)
    assert(#got == 1 and got[1] == "one", "Enter always commits")
    e:SetFocus(); typed(e, "two"); e:ClearFocus()
    assert(#got == 2 and got[2] == "two", "typed: committed on leaving")
    e:SetFocus(); e:SetText("link"); e:ClearFocus()
    assert(#got == 3 and got[3] == "link", "written into it (a shift-clicked link): committed")
    e:SetFocus(); e:SetText("x"); typed(e, "link"); e:ClearFocus()
    assert(#got == 4, "typed back to the text of before: still typed")
end
-- the stepper's box: arrows write it while it has the focus, then the old number is typed again
local st = W.NumberStepper(UIParent, 100)
st:Configure(0, 100, 1); st:SetValue(5)
st.edit:SetFocus()
st.plus:Click()
assert(st.current == 6 and st.edit:GetText() == "6")
typed(st.edit, "5"); st.edit:ClearFocus()
assert(st.current == 5, "the typed number counts: " .. tostring(st.current))

---------------------------------------------------------------------------
-- Settings: a reset while the row's box has the focus stays
---------------------------------------------------------------------------
NS.MayOfficerView = function() return true end
NS.IsOfficerView = function() return true end
local path, sec = "awards.bankName", nil
for _, s in ipairs(NS.schema) do for _, it in ipairs(s.items) do if it.key == path then sec = s.key end end end
for _, touch in ipairs({ false, true }) do
    NS.Set(path, "Kim Eisherz")
    NS.ShowSettingsSection(sec)
    local r = NS.SettingsRows()[path]
    r.control:SetFocus()
    if touch then typed(r.control, "Lia Weide") end
    r.reset:Click()
    r.control:ClearFocus()
    assert(NS.IsDefault(path) and r.control:GetText() == "", "reset stays: " .. tostring(NS.Get(path)) .. " / " .. r.control:GetText())
end

---------------------------------------------------------------------------
-- Talents: the untouched code of before does not bring its build back
---------------------------------------------------------------------------
NS.ShowPage("talents")
local v, p = NS.PageFrame("talents"), NS.Panel("talents")
local function plan() return NS.TalentsPlan() end
local function add()
    for _, b in pairs(v.buttons) do if b.state == "free" then b:GetScript("OnClick")(b, "LeftButton") return end end
end
for _, leave in ipairs({ function() v.code:ClearFocus() end, function() v.code:GetScript("OnEnterPressed")(v.code) end,
                         function() v.code:GetScript("OnEscapePressed")(v.code) end }) do
    p.jump(v, "class:MAGE"); p.jump(v, "reset")
    p.jump(v, "export"); add()
    p.jump(v, "export"); add()          -- marked again while the box still has the focus
    local n = T.Spent(plan())
    assert(n == 2 and v.code:HasFocus())
    leave()
    assert(T.Spent(plan()) == 2, "points kept: " .. T.Spent(plan()))
    assert(v.code:GetText() == T.Encode(plan()), "the box shows the plan again")
    p.jump(v, "export")
    p.jump(v, "class:WARRIOR")
    leave()
    assert(plan().class == "WARRIOR", "the class stays")
end
-- a code pasted on purpose counts, also the one that stood there before
p.jump(v, "class:MAGE"); p.jump(v, "reset"); add()
local code = T.Encode(plan())
v.code:SetFocus()
add()
typed(v.code, code); v.code:GetScript("OnEnterPressed")(v.code)
assert(T.Encode(plan()) == code, "pasted: taken")

---------------------------------------------------------------------------
-- Own weights: leaving the name unchanged ends the naming
---------------------------------------------------------------------------
NS.ShowWeights()
local F = _G.AmisiaWeightsFrame
assert(F, "the window")
F.newLink:Click()
assert(F.nameBox:IsShown() and F.nameBox:HasFocus())
F.nameBox:ClearFocus()
assert(not F.nameBox:IsShown(), "the naming ended")
