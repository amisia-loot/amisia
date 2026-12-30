-- The look of Forever's own windows: the stub knows the client's templates and atlases, and every
-- widget inherits the template the client draws it with.

-- every frame and region made from here on, with its parent: the head checks of the side windows
-- look at what a window holds directly
local made = {}
do
    local create = CreateFrame
    _G.CreateFrame = function(kind, name, parent, template)
        local f = create(kind, name, parent, template)
        made[#made + 1] = f
        local fs, tx = f.CreateFontString, f.CreateTexture
        f.CreateFontString = function(self, ...) local r = fs(self, ...); made[#made + 1] = r; return r end
        f.CreateTexture = function(self, ...) local r = tx(self, ...); made[#made + 1] = r; return r end
        return f
    end
end

---------------------------------------------------------------------------
-- the stub: templates, atlases, check buttons, scroll bars
---------------------------------------------------------------------------
local root = CreateFrame("Frame", nil, UIParent)
root:SetSize(300, 200)

-- an unknown template fails as in the client, a missing one too
assert(not pcall(CreateFrame, "Frame", nil, root, "NoSuchTemplate"), "an unknown template fails")
STUB.missingTemplates.SharedButtonSmallTemplate = true
assert(not pcall(CreateFrame, "Button", nil, root, "SharedButtonSmallTemplate"), "a missing template fails")
STUB.missingTemplates.SharedButtonSmallTemplate = nil
local rb = CreateFrame("Button", nil, root, "SharedButtonSmallTemplate")
assert(rb.inherits.SharedButtonSmallTemplate and rb.template == "SharedButtonSmallTemplate")
assert(rb.Left and rb.Right and rb.Center and rb.Text, "the three slices and the text")
assert(rb.scripts.OnEnable and rb.scripts.OnMouseDown and rb.scripts.OnSizeChanged, "the template's own scripts")
-- several templates at once, split at the commas
local hdr = CreateFrame("Button", nil, root, "ListHeaderVisualTemplate, ListHeaderCodeTemplate")
assert(hdr.inherits.ListHeaderVisualTemplate and hdr.inherits.ListHeaderCodeTemplate)
assert(hdr.ButtonText and hdr.CollapseButton and hdr.CollapseButton.Icon)
local clicks = 0
hdr:SetClickHandler(function(self, button) clicks = clicks + 1 end)
hdr:Click(); assert(clicks == 1, "the click handler runs")
hdr:SetHeaderText("Raid"); assert(hdr.ButtonText:GetText() == "Raid")
hdr:SetTitleColor(false, NORMAL_FONT_COLOR); assert(hdr.titleColors[false] == NORMAL_FONT_COLOR)
hdr:UpdateCollapsedState(true); assert(hdr.collapsed == true)
-- the portrait frame
local win = CreateFrame("Frame", "AmisiaStubWindow", UIParent, "PortraitFrameTemplate")
assert(win.NineSlice and win.Bg and win.TopTileStreaks and win.PortraitContainer.portrait and win.TitleContainer.TitleText and win.CloseButton)
assert(win.NineSlice:GetFrameLevel() == 500 and win.TitleContainer:GetFrameLevel() == 510 and win.CloseButton:GetFrameLevel() == 510)
assert(AmisiaStubWindowCloseButton == win.CloseButton, "named children get global names")
win:SetPortraitToAsset("x"); assert(win.portraitAsset == "x")
win:SetTitle("Titel"); assert(win:GetTitleText():GetText() == "Titel")
win:SetBorder("ButtonFrameTemplateNoPortrait"); assert(win.border == "ButtonFrameTemplateNoPortrait")
win:SetPortraitShown(false); assert(not win.PortraitContainer.portrait:IsShown())
-- the client's close button hides through HideUIPanel, which is blocked in combat
win:Show(); win.CloseButton:Click(); assert(not win:IsShown(), "the close button hides")
win:Show(); STUB.combat = true
assert(not pcall(win.CloseButton.Click, win.CloseButton), "HideUIPanel is blocked in combat")
STUB.combat = false
-- check buttons toggle themselves before OnClick
assert(not pcall(CreateFrame, "Button", nil, root, "MinimalCheckboxTemplate"), "the check box needs a CheckButton")
local cb = CreateFrame("CheckButton", nil, root, "MinimalCheckboxTemplate")
local seenChecked
cb:SetScript("OnClick", function(self) seenChecked = self:GetChecked() end)
cb:Click(); assert(seenChecked == true and cb:GetChecked() == true, "toggled before OnClick")
cb:SetChecked(nil); assert(cb:GetChecked() == false)
-- the addon's toggle: 18 x 18, its state textures pinned to the button (they come in atlas size)
local tg = NS.W.Toggle(root)
assert(tg._w == 18 and tg._h == 18)
for _, key in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "CheckedTexture", "DisabledCheckedTexture" }) do
    local t = tg[key]
    assert(t and t.points.TOPLEFT and t.points.TOPLEFT.rel == tg and t.points.BOTTOMRIGHT and t.points.BOTTOMRIGHT.rel == tg,
        key .. " fills the button")
end
-- edit boxes
local sb = CreateFrame("EditBox", nil, root, "SearchBoxTemplate")
assert(sb.Left and sb.Middle and sb.Right and sb.Instructions and sb.searchIcon and sb.clearButton)
assert(sb.Instructions:GetText() == SEARCH and SEARCH == "Suchen")
-- the addon's search box: the cap moves in by 5, the magnifier with it
local asb = NS.W.SearchBox(root, 150)
assert(asb.Left.points.LEFT.x == 0 and asb.searchIcon.points.LEFT.x == 6 and asb.searchIcon.points.LEFT.y == -1,
    "the magnifier sits inside the field")
local ib = CreateFrame("EditBox", nil, root, "InputBoxTemplate")
assert(ib.Left and ib.Middle and ib.Right and ib.Left.points.LEFT.x == -5, "the left edge sits 5 px outside")
-- the minimal scroll bar
local bar = CreateFrame("EventFrame", nil, root, "MinimalScrollBar")
assert(bar:GetWidth() == 8, "8 px wide")
local got
bar:RegisterCallback(BaseScrollBoxEvents.OnScroll, function(owner, pct) got = pct end, root)
bar:SetHideIfUnscrollable(true)
bar:SetVisibleExtentPercentage(0.5); bar:SetPanExtentPercentage(0.25)
assert(bar:IsShown() and bar.visible == 0.5 and bar.pan == 0.25)
STUB.scrollBar(bar, 1); assert(got == 1 and bar.scroll == 1)
bar:ScrollStepInDirection(-1); assert(got == 0.75)
bar:SetVisibleExtentPercentage(1); assert(not bar:IsShown(), "hidden while all fits")
-- ScrollUtil ties a scroll frame to a bar
local sf = CreateFrame("ScrollFrame", nil, root)
ScrollUtil.InitScrollFrameWithScrollBar(sf, bar)
assert(STUB.scrollPairs[#STUB.scrollPairs][1] == sf and STUB.scrollPairs[#STUB.scrollPairs][2] == bar)
assert(sf.scripts.OnMouseWheel, "the wheel goes through the bar")
-- the side tab
local tab = CreateFrame("Frame", nil, root, "LargeSideTabButtonTemplate")
assert(tab.Icon and tab.SelectedTexture and tab:GetWidth() == 43 and tab:GetHeight() == 50)
local tabbed
tab:SetCustomOnMouseUpHandler(function(self, button, upInside) tabbed = button == "LeftButton" and upInside end)
STUB.clickTab(tab); assert(tabbed == true)
tab:SetChecked(true); assert(tab.checked == true)
local tip = CreateFrame("Frame", nil, root, "TooltipBackdropTemplate")
assert(tip.NineSlice)
-- atlases: known ones answer their size, a missing one answers nothing and does not draw
assert(C_Texture.GetAtlasInfo("Professions_Recipe_Active").width > 0)
assert(C_Texture.GetAtlasInfo("no-such-atlas") == nil)
STUB.missingAtlases["common-insideframe"] = true
assert(C_Texture.GetAtlasInfo("common-insideframe") == nil)
local tx = root:CreateTexture()
assert(tx:SetAtlas("common-insideframe") == false and tx.atlas == nil, "a missing atlas draws nothing")
STUB.missingAtlases["common-insideframe"] = nil
assert(tx:SetAtlas("common-insideframe") == true and tx.atlas == "common-insideframe")
assert(STUB.atlasCalls["common-insideframe"] >= 2, "every SetAtlas is counted")
local r, g, b = NORMAL_FONT_COLOR:GetRGB()
assert(r == 1 and g > 0.8 and b == 0)

---------------------------------------------------------------------------
-- layout: inside the root, template widths
---------------------------------------------------------------------------
local L = dofile(ADDON_DIR .. "/../tests/layout.lua")(root, 300, 200)
local bar2 = CreateFrame("EventFrame", nil, root, "MinimalScrollBar")
bar2:SetPoint("TOPLEFT", 288, -10)
bar2:SetPoint("BOTTOMLEFT", 288, 10)
local l, r2 = L.span(bar2)
assert(l == 288 and r2 == 296, "the width of the template: " .. l .. ".." .. r2)
L.inside("bar", bar2)
bar2:SetPoint("TOPLEFT", 296, -10)
bar2:SetPoint("BOTTOMLEFT", 296, 10)
assert(not pcall(L.inside, "bar", bar2), "a bar past the edge is outside")

---------------------------------------------------------------------------
-- widgets: each one inherits the client's template
---------------------------------------------------------------------------
local W = NS.W
local page = CreateFrame("Frame", nil, UIParent)
page:SetSize(602, 478)

-- the red button: SharedButtonSmallTemplate, 22 high, 20 on request; the template's scripts stay
local clicked = 0
local btn = W.Button(page, "Los", 110, function() clicked = clicked + 1 end)
assert(btn.inherits.SharedButtonSmallTemplate and btn._w == 110 and btn._h == 22 and btn:GetText() == "Los")
btn:Click(); assert(clicked == 1)
btn:Disable(); btn:Enable(); btn:GetScript("OnMouseDown")(btn); btn:GetScript("OnSizeChanged")(btn)
assert(btn.tplRuns.OnDisable == 1 and btn.tplRuns.OnEnable == 1 and btn.tplRuns.OnMouseDown == 1 and btn.tplRuns.OnSizeChanged == 1,
    "the template's own scripts are kept")
local small = W.Button(page, "Vergeben", 64, nil, { height = 20 })
assert(small._h == 20 and small._w == 64)
-- a missing template: the client's old panel button
STUB.missingTemplates.SharedButtonSmallTemplate = true
local old = W.Button(page, "Alt", 80, function() clicked = clicked + 1 end)
STUB.missingTemplates.SharedButtonSmallTemplate = nil
assert(old.inherits.UIPanelButtonTemplate and old:GetText() == "Alt" and old._h == 22)
old:Click(); assert(clicked == 2)

-- the check box falls back to its own box
STUB.missingTemplates.MinimalCheckboxTemplate = true
local seen
local tog = W.Toggle(page, function(v) seen = v end)
STUB.missingTemplates.MinimalCheckboxTemplate = nil
assert(tog.inherits == nil and tog._w == 18)
tog:Click(); assert(seen == true and tog:GetChecked() and tog.checked == true, "the old box turns itself once")
tog:Click(); assert(seen == false and not tog:GetChecked())

-- edit boxes: the input box template, the border inside the field, the text indented
for _, e in ipairs({ W.LineEdit(page, 150), W.TimeBox(page, 60) }) do
    assert(e.inherits.InputBoxTemplate, "an input box")
    assert(e.Left.points.LEFT.x == 0, "the left edge inside the field")
    assert(e.insets and e.insets[1] == 6 and e.insets[2] == 4, "the text indented")
    assert(e.scripts.OnEditFocusGained and not (e.tplRuns or {}).OnEditFocusGained, "the template's own")
    e:SetFocus(); e:ClearFocus()
    assert(not (e.tplRuns or {}).OnEditFocusGained and not (e.tplRuns or {}).OnEditFocusLost, "the addon's focus scripts replace the template's")
end
local tb = W.TimeBox(page, 60)
tb:SetText("19:30"); tb:SetFocus(); assert(tb.scripts.OnEscapePressed)
tb.scripts.OnEscapePressed(tb); assert(not tb:HasFocus())

-- the search box: the client's search box, the same commits as a line edit
local got, commits = nil, 0
local sbox = W.SearchBox(page, 172, function(text) got = text; commits = commits + 1 end, "Name oder Item")
assert(sbox.inherits.SearchBoxTemplate and sbox._w == 172)
assert(sbox.Instructions:GetText() == "Name oder Item" and sbox.Left.points.LEFT.x == 0)
sbox:SetFocus(); sbox:SetText("Brust"); sbox.scripts.OnTextChanged(sbox, true)
assert(not sbox.Instructions:IsShown() and sbox.clearButton:IsShown(), "the template still runs")
sbox.scripts.OnEnterPressed(sbox)
assert(got == "Brust" and commits == 1 and not sbox:HasFocus(), "Enter commits once and leaves")
sbox:SetFocus(); sbox:SetText("Quatsch"); sbox.scripts.OnEscapePressed(sbox)
assert(sbox:GetText() == "Brust" and commits == 1 and not sbox:HasFocus(), "Escape restores without a commit")
sbox:SetFocus(); sbox:SetText("Helm"); sbox:ClearFocus()
assert(got == "Helm" and commits == 2, "leaving commits")
sbox.clearButton:Click()
assert(sbox:GetText() == "" and got == "" and commits == 3, "the clear button empties and commits")
sbox:SetFocus(); sbox:SetText("Ring"); sbox.scripts.OnTextChanged(sbox, true); sbox.clearButton:Click()
assert(got == "" and commits == 4 and not sbox:HasFocus(), "in the box: once, through the lost focus")
local plain = W.SearchBox(page, 100)
assert(plain.Instructions:GetText() == "Suchen", "the client's word for search")
STUB.missingTemplates.SearchBoxTemplate = true
local fb = W.SearchBox(page, 100, function(text) got = text end, "Name oder Item")
STUB.missingTemplates.SearchBoxTemplate = nil
assert(fb.inherits.InputBoxTemplate and fb.Instructions:GetText() == "Name oder Item", "a line edit with the hint")
fb:SetFocus(); fb:SetText("x"); fb.scripts.OnEnterPressed(fb); assert(got == "x")

-- the inset: Forever's inside frame, no ground of its own; a ground on request
local inset = W.Inset(page)
assert(inset.border.atlas == "common-insideframe" and inset.border.points.TOPLEFT and inset.border.points.BOTTOMRIGHT)
assert(inset.ground == nil)
inset.fill("Professions-background-summarylist"); assert(inset.ground.atlas == "Professions-background-summarylist")
local tinted = W.Inset(page); tinted.fill(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.16)
assert(tinted.ground.color[4] == 0.16)
STUB.missingAtlases["common-insideframe"] = true
local flatInset = W.Inset(page)
STUB.missingAtlases["common-insideframe"] = nil
assert(flatInset.edges and #flatInset.edges == 4, "without the atlas a thin frame of its own")

-- the selection bar: the recipe list's glow, a gold area without the atlas
local row = CreateFrame("Button", nil, page)
local sel = W.SelectBar(row)
assert(sel.atlas == "Professions_Recipe_Active" and not sel:IsShown() and sel.points.TOPLEFT and sel.points.BOTTOMRIGHT)
STUB.missingAtlases.Professions_Recipe_Active = true
local sel2 = W.SelectBar(row)
STUB.missingAtlases.Professions_Recipe_Active = nil
assert(sel2.atlas == nil and sel2.color and sel2.color[1] == W.GOLD[1] and sel2.color[4] > 0, "a gold area stays visible")
sel2:Show(); assert(sel2:IsShown())

-- the section header: the client's list header, 25 high, gold, collapsible on request
local toggled
local hdr2 = W.SectionHeader(page, "Ausrüstung", true, function(collapsed) toggled = collapsed end)
assert(hdr2.inherits.ListHeaderVisualTemplate and hdr2.inherits.ListHeaderCodeTemplate and hdr2._h == 25)
assert(hdr2.ButtonText:GetText() == "Ausrüstung" and hdr2.titleColors[false] == NORMAL_FONT_COLOR)
assert(hdr2.CollapseButton:IsShown() and hdr2.customClickHandler and hdr2.tplRuns == nil, "a click handler, not OnClick")
hdr2:Click(); assert(toggled == true and hdr2.collapsed == true, "a click collapses")
hdr2:Click(); assert(toggled == false and hdr2.collapsed == false)
hdr2:SetCollapsed(true); assert(hdr2.CollapseButton.collapsed == true)
local fixed = W.SectionHeader(page, "Oberfläche", false)
assert(not fixed.CollapseButton:IsShown(), "no minus without collapsing")
fixed:Click(); assert(not fixed.collapsed)
-- a plain bar takes no mouse: no hover, no call into the shared tooltip
assert(fixed.mouseEnabled == false, "a non-collapsible bar ignores the mouse")
fixed.scripts.OnEnter(fixed); fixed.scripts.OnLeave(fixed)
assert(fixed.tplRuns == nil or (not fixed.tplRuns.OnEnter and not fixed.tplRuns.OnLeave), "the template's hover scripts are gone")
assert(hdr2.mouseEnabled ~= false and hdr2.scripts.OnEnter, "a collapsible bar keeps its hover")
STUB.missingTemplates.ListHeaderVisualTemplate = true
local hdr3 = W.SectionHeader(page, "Gilde", true, function(c) toggled = c end)
STUB.missingTemplates.ListHeaderVisualTemplate = nil
assert(hdr3.inherits == nil and hdr3._h == 25 and hdr3.ButtonText:GetText() == "Gilde")
hdr3:Click(); assert(toggled == true and hdr3.collapsed == true)

-- a scroll frame gets the minimal bar 4 px to its right; without ScrollUtil the wheel stays
local sf = CreateFrame("ScrollFrame", nil, page)
sf:SetPoint("TOPLEFT", 10, -10)
sf:SetPoint("BOTTOMRIGHT", -26, 10)
local sbar = W.Scroll(sf, page)
assert(sbar and sbar.inherits.MinimalScrollBar and sf.bar == sbar and sbar.hideIfUnscrollable)
local PL = dofile(ADDON_DIR .. "/../tests/layout.lua")(page, 602, 478)
local sl, sr = PL.span(sbar)
assert(sl == 602 - 26 + 4 and sr == sl + 8, "4 px to the right, 8 wide: " .. sl .. ".." .. sr)
PL.inside("scroll bar", sbar)
local keep = ScrollUtil.InitScrollFrameWithScrollBar
ScrollUtil.InitScrollFrameWithScrollBar = nil
local sf2 = CreateFrame("ScrollFrame", nil, page)
assert(W.Scroll(sf2, page) == nil and sf2.scripts.OnMouseWheel, "only the wheel")
sf2.vrange = 100
sf2.scripts.OnMouseWheel(sf2, -1); assert(sf2:GetVerticalScroll() > 0)
sf2.scripts.OnMouseWheel(sf2, 5); assert(sf2:GetVerticalScroll() == 0)
ScrollUtil.InitScrollFrameWithScrollBar = keep

-- a list with the bar: outside the list on the right, hidden while all fits
local list = W.List(page, 12, 20, function(r) r.text = W.Text(r) end, function(r, item) r.text:SetText(item) end)
list:SetPoint("TOPLEFT", 0, 0)
list:SetPoint("TOPRIGHT", -12, 0)
local bar = list.bar
assert(bar and bar.inherits.MinimalScrollBar, "the list's bar")
assert(bar.points.TOPLEFT.rel == list and bar.points.TOPLEFT.relPoint == "TOPRIGHT" and bar.points.TOPLEFT.x == 4)
assert(bar.points.BOTTOMLEFT.rel == list and bar.points.BOTTOMLEFT.relPoint == "BOTTOMRIGHT" and bar.points.BOTTOMLEFT.x == 4)
PL.row("list", list, bar)
PL.inside("list bar", bar)
local items = {}
for i = 1, 30 do items[i] = "Eintrag " .. i end
list:SetItems(items)
assert(math.abs(bar.visible - 12 / 30) < 1e-9 and bar:IsShown(), "visible 12 of 30")
assert(math.abs(bar.pan - 1 / 18) < 1e-9 and bar.scroll == 0)
list.scripts.OnMouseWheel(list, -1)
assert(list.offset == 1 and math.abs(bar.scroll - 1 / 18) < 1e-9 and list.rows[1].text:GetText() == "Eintrag 2", "the wheel moves the bar")
STUB.scrollBar(bar, 1)
assert(list.offset == 18 and list.rows[1].text:GetText() == "Eintrag 19" and list.rows[12].text:GetText() == "Eintrag 30", "the bar shows the end")
STUB.scrollBar(bar, 0.5)
assert(list.offset == 9, "rounded: " .. list.offset)
-- one wheel notch is one row over the list and over its bar alike (the controller's scalar is 2.0)
STUB.scrollBar(bar, 0)
assert(list.offset == 0)
bar.scripts.OnMouseWheel(bar, -1)
assert(list.offset == 1, "the bar's wheel steps one row, not two: " .. list.offset)
list.scripts.OnMouseWheel(list, -1)
assert(list.offset == 2, "the list's wheel steps one row")
bar.scripts.OnMouseWheel(bar, 1)
assert(list.offset == 1, "and back one row")
list:SetItems({ "a", "b", "c", "d", "e" })
assert(not bar:IsShown() and list.offset == 0 and list.rows[1].text:GetText() == "a", "all fits: no bar")
list:SetItems({})
assert(not bar:IsShown())
local still = W.List(page, 3, 20, function() end, function() end, { bar = false })
assert(still.bar == nil, "no bar for a list that never scrolls")
-- the hover on rows falls back to a light area without the atlas
STUB.missingAtlases.Professions_Recipe_Hover = true
local flatList = W.List(page, 2, 20, function() end, function() end)
STUB.missingAtlases.Professions_Recipe_Hover = nil
assert(flatList.rows[1].hover.atlas == nil and flatList.rows[1].hover.color[4] == 0.08)

-- the chip without the red button template: the flat look of before
STUB.missingTemplates.SharedButtonSmallTemplate = true
local flatChip = W.Chip(page, "MS", 30)
STUB.missingTemplates.SharedButtonSmallTemplate = nil
assert(flatChip.edges and flatChip.bg.color and flatChip.bg.atlas == nil)
flatChip:SetOn(false); assert(flatChip.bg.color[4] == 0.04)

---------------------------------------------------------------------------
-- the window factory
---------------------------------------------------------------------------
assert(W.TITLE_H == 24)
local shownCount, vis = 0, 0
local win2 = W.Window("AmisiaStyleWindow", 806, 560, { portrait = "Interface\\AddOns\\Amisia\\Media\\Icons\\Amisia",
    title = "Amisia", strata = "FULLSCREEN", background = "Profession-Background-Overview",
    onShow = function() shownCount = shownCount + 1 end, onVisibility = function() vis = vis + 1 end })
assert(win2 == AmisiaStyleWindow and win2.inherits.PortraitFrameTemplate and win2._w == 806 and win2._h == 560)
assert(win2.portraitAsset == "Interface\\AddOns\\Amisia\\Media\\Icons\\Amisia" and win2.border == nil)
assert(win2:GetTitleText():GetText() == "Amisia" and win2.strata == "FULLSCREEN")
assert(win2.Bg.atlas == "Profession-Background-Overview" and not win2.TopTileStreaks:IsShown(), "Forever's profession ground")
assert(win2.toplevel and not win2:IsShown())
local found
for _, n in ipairs(UISpecialFrames) do if n == "AmisiaStyleWindow" then found = true end end
assert(found, "Escape closes it")
assert(win2.scripts.OnDragStart and win2.scripts.OnDragStop)
local v0 = vis
win2:Show(); assert(shownCount == 1 and vis == v0 + 1)
-- the close button hides directly, in combat too
STUB.combat = true
win2.CloseButton:Click()
STUB.combat = false
assert(not win2:IsShown() and vis == v0 + 2, "closed in combat")
-- a dialog: no portrait, the border without one, the title in the middle
local dlg = W.Window("AmisiaStyleDialog", 380, 248, { title = "Vergabe", strata = "FULLSCREEN_DIALOG" })
assert(dlg.border == "ButtonFrameTemplateNoPortrait" and not dlg.PortraitContainer.portrait:IsShown())
assert(dlg.TitleContainer.points.TOPLEFT.x == 0 and dlg.TitleContainer.points.TOPRIGHT.x == 0, "the title over the whole bar")
assert(dlg.Bg.atlas == nil and dlg.TopTileStreaks:IsShown(), "the template's rock ground stays")
-- D-242: the left metal where the client's portrait window has it, the ground and the shade under the bar from one line
local TH = NS.Theme
assert(dlg.NineSlice.points.TOPLEFT.x == -5 and dlg.NineSlice.points.BOTTOMRIGHT.x == 0, "the metal seated: " .. dlg.NineSlice.points.TOPLEFT.x)
assert(dlg.Bg.points.TOPLEFT.x == TH.GROUND_LEFT and dlg.TopTileStreaks.points.TOPLEFT.x == TH.GROUND_LEFT, "no lighter strip at the left edge")
assert(win2.TopTileStreaks.points.TOPLEFT.x == TH.GROUND_LEFT)
-- a missing atlas keeps the rock
STUB.missingAtlases["Profession-Background-Overview"] = true
local rock = W.Window("AmisiaStyleRock", 300, 200, { background = "Profession-Background-Overview" })
STUB.missingAtlases["Profession-Background-Overview"] = nil
assert(rock.Bg.atlas == nil and rock.Bg.texture == "Interface\\FrameGeneral\\UI-Background-Rock")
-- without the template: the flat window of before, with the same fields
STUB.missingTemplates.PortraitFrameTemplate = true
local flat = W.Window("AmisiaStyleFlat", 360, 300, { title = "Amisia Rolls", portrait = "x" })
STUB.missingTemplates.PortraitFrameTemplate = nil
assert(flat == AmisiaStyleFlat and flat.inherits == nil and flat.edges, "a flat window")
assert(flat:GetTitleText():GetText() == "Amisia Rolls" and flat.TitleContainer.TitleText == flat:GetTitleText())
flat:SetTitle("Neu"); assert(flat:GetTitleText():GetText() == "Neu")
flat:SetPortraitToAsset("y")
flat:Show(); STUB.combat = true; flat.CloseButton:Click(); STUB.combat = false
assert(not flat:IsShown(), "the close button works in combat")

-- the picker's panel opens above a dialog's frame (level 500) and title (510)
local inner = CreateFrame("Frame", nil, dlg)
local pk = W.Picker(inner, 150, function() end)
pk:SetValues({ { value = 1, text = "Eins" } })
dlg:Show()
pk:Click()
assert(AmisiaPicker:IsShown() and AmisiaPicker:GetFrameLevel() > dlg.TitleContainer:GetFrameLevel()
    and AmisiaPicker:GetFrameLevel() > dlg.NineSlice:GetFrameLevel(), "above the frame: " .. AmisiaPicker:GetFrameLevel())
assert(AmisiaPicker:GetFrameLevel() <= 9000)
assert(AmisiaPicker.filter.inherits.SearchBoxTemplate and AmisiaPicker.filter.Instructions:GetText() == "Suchen", "the filter is a search box")
assert(AmisiaPicker.bg.atlas == "common-dropdown-bg" and AmisiaPicker.edges == nil)
assert(AmisiaPicker.list.points.TOPRIGHT.x == -18 and AmisiaPicker.list.bar, "the rows end before the bar")
local PP = dofile(ADDON_DIR .. "/../tests/layout.lua")(AmisiaPicker, AmisiaPicker:GetWidth(), AmisiaPicker:GetHeight())
PP.row("picker list", AmisiaPicker.list, AmisiaPicker.list.bar)
PP.inside("picker bar", AmisiaPicker.list.bar)
pk:Click()
-- the menu as well, when its owner sits in a window of its strata
local mo = W.Button(CreateFrame("Frame", nil, dlg), "Menü", 60)
W.Menu(mo, { { "Eins", function() end } })
assert(AmisiaMenu:GetFrameLevel() > 510, "the menu above the dialog's frame: " .. AmisiaMenu:GetFrameLevel())
AmisiaMenu:Hide()

---------------------------------------------------------------------------
-- the main window as a hub (D-73): the head, the tabs, the side bar of the open tab, the page, the footer
---------------------------------------------------------------------------
STUB.officer = true
NS.ShowPage("overview")
local MF = AmisiaFrame
local M, HB = NS.Theme.MAIN, NS.Theme.HUB
-- the client's own window frame (D-84): its border, title bar "Amisia" and red X
assert(MF and MF:IsShown() and MF.inherits.PortraitFrameTemplate and MF._w == 806 and MF._h == 667)
assert(MF.strata == "FULLSCREEN")
assert(MF.ground and MF.ground.color[1] == HB.BG[1] and MF.ground.points.TOPLEFT.y == -M.FRAME_TOP, "the hub's dark ground inside the frame")
assert(MF:GetTitleText():GetText() == "Amisia" and MF.CloseButton:IsShown() and MF.NineSlice, "the frame's title, border and red X")
local ML = dofile(ADDON_DIR .. "/../tests/layout.lua")(MF, 806, 667)
-- the head: the logo round in a thin gold ring without a black disc, the name, its line, the client's picture
local head = MF.head
assert(head.ring and head.ring.texture == NS.Theme.DBOSS.RING, "a hollow ring, no filled disc behind the logo")
assert(head._h == M.HEAD_H - 1 and head.logo._w == M.LOGO and head.logo.texture == "Interface\\AddOns\\Amisia\\Media\\Icons\\Amisia")
assert(head.name:GetText() == "Amisia" and head.name.font == M.NAME_FONT and head.sub:GetText() == "LOOT · RAID · GEAR")
assert(head.banner and head.banner.texture == HB.BANNER.file and head.banner.points.TOPLEFT.x == M.BANNER_X + M.FRAME_X - MF.groundLeft, "the client's picture (where it was before the head reached the metal)")
assert(MF.groundLeft == NS.Theme.GROUND_LEFT and MF.ground.points.TOPLEFT.x == MF.groundLeft, "the ground up to the metal on the left")
assert(MF.homeBtn and MF.homeBtn.parent == head, "the logo is the home button")
-- the head under the frame's title bar; at its right end the search box and the feedback button; close
-- and minimize are the client's in the title bar
assert(head.points.TOPLEFT.y == -M.FRAME_TOP and head.points.TOPLEFT.x == MF.groundLeft, "the head up to the metal as the ground")
assert(head.close == MF.CloseButton and head.min.inherits.UIPanelHideButtonNoScripts and head.min.points.TOPRIGHT.rel == MF.CloseButton)
assert(head.feedback.points.TOPRIGHT.x == -M.HBTN_R and head.feedback._w == M.HBTN)
ML.row("head buttons", MF.search, head.feedback)
assert(MF.search.inherits.SearchBoxTemplate and MF.search._w == M.SEARCH_W, "the search box in the head")
-- the tabs under the head, left to right, the gear at the right end; inside the window
local order = {}
for _, b in ipairs(MF.tabOrder) do order[#order + 1] = b.key end
assert(table.concat(order, " ") == "gear dungeons prof talents raid guild characters auras amisia", table.concat(order, " "))
local left = {}
for _, b in ipairs(MF.tabOrder) do if b.key ~= "amisia" then left[#left + 1] = b end end
ML.row("tabs", unpack(left))
for _, b in ipairs(MF.tabOrder) do
    ML.inside("tab " .. b.key, b)
    assert(b._h == M.TAB_H, b.key)
    if b.label then assert(b.label:GetStringWidth() <= b:GetWidth() - 2 * M.TAB_PAD, "the name fits: " .. b.key) end
end
local _, lastRight = ML.span(left[#left])
local gearLeft = ML.span(MF.tabs.amisia)
assert(lastRight < gearLeft, "the tabs clear of the gear tab")
assert(MF.tabs.raid.on and MF.tabs.raid.line:IsShown() and MF.tabs.raid.label.font == "GameFontHighlight", "the open tab")
assert(not MF.tabs.gear.on and MF.tabs.gear.label.font == "GameFontNormal", "the others gold")
-- the footer: the state (its arrow opens the menu), the view and the version at the right end
local status = MF.statusBar
assert(status._h == M.FOOT_H and status.points.BOTTOMLEFT.x == M.FOOT_X and status.points.BOTTOMLEFT.y == M.FRAME_BOTTOM, "the footer over the frame's bottom")
assert(MF.menuBtn.points.LEFT.rel == MF.statusText, "the arrow right of the state")
assert(MF.viewText:GetText():find(NS.VERSION, 1, true) and MF.viewText.points.BOTTOMRIGHT, "the version at the right")
assert(MF.pauseBtn == nil and MF.viewBtn == nil, "no red buttons")
NS.ShowPage("map")
local gear, help = MF.settingsBtn, MF.helpBtn
assert(gear:IsShown() and gear._w == 22 and gear.points.TOPRIGHT.rel == MF.pageHead and gear.points.TOPRIGHT.x == 0
    and gear.points.TOPRIGHT.y == -4, "the gear at the page head's right end")
assert(gear.icon.atlas == "questlog-icon-setting", "the quest log's gear")
assert(help:IsShown() and help.points.RIGHT.rel == gear and help.icon.texture == "Interface\\common\\help-i", "the ? left of the gear")
ML.row("page head icons", help, gear)
-- the page head (D-69, D-73): the page's symbol, its name gold and large, its line grey under it, the
-- gold line fading to both ends under them, all over the page area
assert(MF.pageIcon:IsShown() and MF.pageIcon._w == M.PAGE_ICON and MF.pageIcon.texture == NS.Theme.NAV_ICONS.map.file, "the page's symbol")
assert(MF.pageTitle:GetText() == "Karte" and MF.pageTitle.font == "GameFontNormalLarge", tostring(MF.pageTitle:GetText()))
assert(MF.pageTitle.points.TOPLEFT.x == NS.Theme.LAYOUT.TEXT_X + M.PAGE_ICON + M.PAGE_ICON_GAP, "the name right of the symbol")
assert(MF.pageSub:IsShown() and MF.pageSub.font == "GameFontDisableSmall" and MF.pageSub:GetText() == NS.Panel("map").sub)
assert(MF.pageHead._h == 38 and MF.pageHead.rule and MF.pageHead.rule.points.TOPLEFT.y == -35, "the line under them")
local hl, hr = ML.span(MF.pageHead)
local ht, hb = ML.vspan(MF.pageHead)
assert(hl == 191 and hr == 793 and ht == -119 and hb == -157, ("the page head: %d..%d, %d..%d"):format(hl, hr, ht, hb))
NS.ShowPage("dungeons")   -- the tab remembers its first page again (the checks below)
NS.ShowPage("overview")
assert(not help:IsShown(), "the overview explains nothing: no ?")
NS.SetEnabled(false); STUB.tick(0); assert(MF.statusText:GetText():find("pausiert", 1, true) and MF.headMenu()[1][1] == "Aufnahme fortsetzen")
MF.headMenu()[1][2](); assert(NS.IsEnabled())
-- the side bar and the page's field side by side, the page area exactly 602 x 478 at (191, -157)
local listIn, contentIn = MF.listInset, MF.contentInset
assert(listIn.ground.color[1] == HB.SIDE_BG[1] and listIn.edge, "the side bar's ground and its line")
ML.row("columns", listIn, contentIn)
local ll, lr = ML.span(listIn)
local lt, lb = ML.vspan(listIn)
assert(ll == 6 and lr == 182 and lt == -112 and lb == -642, ("the list 176 x 530: %d..%d, %d..%d"):format(ll, lr, lt, lb))
local il, ir = ML.span(contentIn)
local it, ib = ML.vspan(contentIn)
assert(il == 184 and ir == 800 and it == -112 and ib == -642, ("the field 616 x 530: %d..%d, %d..%d"):format(il, ir, it, ib))
local cl, cr = ML.span(MF.content)
local ct, cb = ML.vspan(MF.content)
assert(cl == 191 and ct == -157 and cr - cl == 602 and ct - cb == 478, ("the page area: %d, %d, %d x %d"):format(cl, ct, cr - cl, ct - cb))
ML.inside("content", MF.content)

-- the side bar (D-73): the open tab's symbol and name, its pages and side windows as rows
local function navAll()
    local out = {}
    for _, e in ipairs(MF.nav.items) do out[#out + 1] = e.key end
    return table.concat(out, " ")
end
local function navRow(kind, key)
    for _, e in ipairs(MF.navOrder) do
        if e.entry.kind == kind and e.entry.key == key then return e end
    end
end
assert(MF.sideTabs == nil and MF.clampInsets == nil, "nothing hangs out of the frame")
NS.Set("ui.view", "raider")
NS.ShowPage("overview")
assert(navAll() == "overview softres raidnote awards raidlog stats lootlog", navAll())
assert(MF.navHead.name:GetText() == "Raid" and MF.navHead.icon:IsShown() and MF.navHead.name.font == "GameFontNormalLarge")
local tabsOf = {}
for _, g in ipairs({ "gear", "dungeons", "prof", "talents", "guild", "amisia" }) do NS.ShowTab(g); tabsOf[#tabsOf + 1] = navAll() end
-- (Dungeons: its level ranges as marks under the pages, D-74; the planner its set categories, D-77;
-- Berufe: the overview, the professions by their skill lines, camp, favor, orders and cooldowns, D-78; Talente: the
-- classes, the plans and the actions, D-76)
local talentMarks = table.concat(tabsOf, " | "):match("| talents talents( [^|]*) |")
assert(talentMarks == " class:WARRIOR class:PALADIN class:HUNTER class:ROGUE class:PRIEST class:SHAMAN class:MAGE class:WARLOCK"
    .. " class:DRUID slot:1 slot:2 live reset import export", tostring(talentMarks))
local seen = table.concat(tabsOf, " | "):gsub(talentMarks, "", 1):gsub(" L%d+", ""):gsub(" %d+", "")
-- (the settings' tabs A to Z by name, the first one, Allgemein, open with its sections, D-189)
local settingsPart = seen:match(" | settings amisia [^|]-( gear prof characters dungeons guild raid talents about feedback)$")
assert(seen:match("^(.-) | settings ") == "planner gear sim raid dungeon pvp craft world rep"
    .. " | dungeons raidjournal quests map | professions overview orders cooldowns favor camp | talents talents"
    .. " | members calls calendar bank duels versions" .. " bgqueue"
    and settingsPart ~= nil, seen)
NS.Set("ui.view", "officer")
NS.ShowPage("overview")
-- (DKP/EPGP: the page Punkte for officers; the roll window and the soft-reserve import under their pages)
assert(navAll() == "overview softres softres raidnote rolls rolls awards raidlog points stats lootlog lootgrid raids", navAll())
NS.Set("ui.expert", true)
NS.ShowTab("guild")
assert(navAll() == "members calls calendar bank duels versions tools" .. " bgqueue", navAll())
-- ShowTab opens a tab's last page
NS.ShowPage("map")
NS.ShowTab("raid"); assert(NS.CurrentPage() == "overview", NS.CurrentPage())
NS.ShowTab("dungeons"); assert(NS.CurrentPage() == "map", "the tab remembers its last page: " .. NS.CurrentPage())
assert(AmisiaDB.settings.window.tab == "dungeons" and AmisiaDB.settings.window.pages.dungeons == "map")
NS.Dispatch("statistik"); assert(NS.CurrentPage() == "stats" and navRow("page", "stats").entry.on and MF.tabs.raid.on, NS.CurrentPage())
-- every page is in its tab's side bar
for _, p in ipairs(NS.panels) do
    if NS.Visible(p) then
        NS.ShowPage(p.key)
        assert(navRow("page", p.key) and navRow("page", p.key).entry.on, "the row of " .. p.key)
    end
end
NS.ShowPage("overview")
-- the rows packed from the list's top, NAV_ROW_H apart, not indented; the list under the side bar's head
local RH = M.NAV_ROW_H
assert(MF.nav.rowCount == math.floor(M.NAV_LIST_H / RH), "rows: " .. MF.nav.rowCount)
local NL = dofile(ADDON_DIR .. "/../tests/layout.lua")(MF.nav, 152, MF.nav.rowCount * RH)
for i, e in ipairs(MF.navOrder) do
    NL.inside("nav part", e.button)
    assert(e.button._h == RH - 1 and e.button.points.TOPLEFT.x == 0 and e.button.points.TOPLEFT.y == -(i - 1) * RH,
        "rows " .. RH .. " apart, not indented")
end
assert(MF.nav.points.TOPLEFT.y == -(M.INNER + M.NAV_HEAD + M.NAV_GAP) and MF.navHead.points.TOPLEFT.y == -M.INNER, "the list under the head")
-- a page: its symbol at NAV_ICON_X, its gold name from NAV_SUB_X; the chosen one lighter with the
-- gold bar; the name white under the mouse
local ovRow, raidsRow = navRow("page", "overview").button, navRow("page", "raids").button
assert(ovRow.symbol:IsShown() and ovRow.symbol._w == M.NAV_ICON and ovRow.symbol.points.LEFT.x == M.NAV_ICON_X, "the page's symbol")
assert(ovRow.label.points.LEFT.x == M.NAV_SUB_X and ovRow.label.font == "GameFontNormal", "the gold name")
assert(ovRow.sel:IsShown() and ovRow.bar:IsShown() and ovRow.bar._w == M.SEL_W and not raidsRow.bar:IsShown(), "the chosen row")
ovRow.scripts.OnEnter(ovRow); assert(ovRow.label.font == "GameFontHighlight", "white under the mouse")
ovRow.scripts.OnLeave(ovRow); assert(ovRow.label.font == "GameFontNormal", "gold again")
-- every page of the addon has its symbol, and only the client's marks: no spell or item icons
for _, p in ipairs(NS.panels) do
    local def = NS.Theme.NAV_ICONS[p.key]
    assert(def, "a symbol for " .. p.key)
    assert(def.atlas or not def.file:lower():find("^interface\\icons\\"), "no item icon for " .. p.key)
end
for key, def in pairs(NS.Theme.TAB_ICONS) do
    assert(def.atlas or not def.file:lower():find("^interface\\icons\\"), "no item icon for the tab " .. key)
end
-- a click on a row shows its page
raidsRow:Click()
assert(NS.CurrentPage() == "raids" and navRow("page", "raids").button.bar:IsShown() and not navRow("page", "overview").button.bar:IsShown())
-- the collapsed sections of before 2.27.0 are dropped
AmisiaDB.settings.window.collapsed = { raid = true }
NS.ShowPage("overview")
assert(AmisiaDB.settings.window.collapsed == nil)
NS.Reset("ui.expert")
NS.Reset("ui.view")

-- the side windows: a row of their tab right under their page, the chat window's maximize sign at
-- the right; none under Ausrüstung (D-80), the talent window under Talente, the roll
-- window and the soft-reserve import under Raid (officers)
local WIN_TAB = { talents = "talents", rolls = "raid", softres = "raid" }
local function winsShown()
    local out = {}
    for _, g in ipairs({ "gear", "talents", "raid" }) do
        local keep = MF.tabs[g]:IsShown()
        if keep then
            NS.ShowTab(g)
            for _, e in ipairs(MF.nav.items) do if e.kind == "win" then out[#out + 1] = e.key end end
        end
    end
    return table.concat(out, " ")
end
local function win(key)
    NS.ShowTab(WIN_TAB[key])
    return navRow("win", key)
end
NS.Set("ui.view", "officer")
assert(winsShown() == "talents softres rolls", winsShown())
for _, k in ipairs({ "talents", "rolls", "softres" }) do
    local w = win(k)
    assert(w.button.sign:IsShown() and w.button.sign.texture == "Interface\\ChatFrame\\UI-ChatIcon-Maximize-Up", "the window sign: " .. k)
    assert(w.button.label.points.LEFT.x == M.NAV_SUB_X and w.button.symbol:IsShown(), "with its symbol: " .. k)
end
assert(win("rolls").button.label:GetText() == "Würfelfenster"
    and win("softres").button.label:GetText() == "Importieren" and win("talents").button.label:GetText() == "Talentrechner")
-- every row's name fits its row (the sign takes the right end)
for _, k in ipairs({ "talents", "rolls", "softres" }) do
    local l = win(k).button.label
    assert(l:GetStringWidth() <= l:GetWidth(), k .. ": " .. l:GetStringWidth() .. " > " .. l:GetWidth())
end
-- right under their pages
NS.ShowTab("raid")
assert(navAll():find("softres softres raidnote rolls rolls ", 1, true), navAll())
-- a raider sees the talent window; without gear data still (no gear windows in the side bar, D-80)
NS.Set("ui.view", "raider"); STUB.tick(0)
assert(winsShown() == "talents", winsShown())
NS.ShowPage("professions")
local keepGear = NS.GEAR
NS.GEAR = nil
NS.UpdateSideTabs()
assert(winsShown() == "talents", winsShown())
-- without talent data either: none
local talentsAvailable = NS.Talents.Available
NS.Talents.Available = function() return false end
NS.UpdateSideTabs()
assert(winsShown() == "", winsShown())
NS.Talents.Available = talentsAvailable
NS.Set("ui.view", "officer"); STUB.tick(0)
assert(winsShown() == "talents softres rolls", winsShown())
NS.GEAR = keepGear
NS.UpdateSideTabs()
-- a click opens and closes the window, the page stays; the row of an open window is on
NS.ShowPage("awards")
assert(not win("rolls").entry.on)
win("rolls").button:Click()
assert(AmisiaRollFrame and AmisiaRollFrame:IsShown() and win("rolls").entry.on == true and NS.CurrentPage() == "awards", "open and on")
assert(win("rolls").button.bar:IsShown(), "the open window's row is chosen")
win("rolls").button:Click()
assert(not AmisiaRollFrame:IsShown() and win("rolls").entry.on == false, "closed and off")
win("softres").button:Click()
assert(AmisiaSoftResFrame:IsShown() and win("softres").entry.on == true)
-- the row follows the window when it is closed elsewhere
AmisiaSoftResFrame:Hide(); assert(navRow("win", "softres").entry.on == false, "off on hide")
AmisiaSoftResFrame:Show(); assert(navRow("win", "softres").entry.on == true, "on on show")
AmisiaSoftResFrame:Hide()
NS.Reset("ui.view")

-- the close button hides the main window in combat, without HideUIPanel
MF:Show()
STUB.combat = true
MF.head.close:Click()
STUB.combat = false
assert(not MF:IsShown(), "closed in combat")

---------------------------------------------------------------------------
-- the side windows: the client's frame, the gear table with the portrait, the dialogs without
---------------------------------------------------------------------------
-- nothing a window holds directly starts in its title bar (above W.TITLE_H), but the template's
-- own parts (title, close button, frame, ground, portrait)
local function headClear(label, win, w, h)
    local WL = dofile(ADDON_DIR .. "/../tests/layout.lua")(win, w, h)
    local own = { [win.TitleContainer] = true, [win.CloseButton] = true, [win.NineSlice or 0] = true,
                  [win.Bg or 0] = true, [win.TopTileStreaks or 0] = true, [win.PortraitContainer or 0] = true }
    local n = 0
    for _, m in ipairs(made) do
        if m.parent == win and not own[m] and m.points and next(m.points) then
            n = n + 1
            local t = WL.vspan(m)
            assert(t <= -W.TITLE_H, ("%s: '%s' starts in the title bar at %d"):format(label, tostring(m.text ~= "" and m.text or m.name), t))
        end
    end
    assert(n > 3, label .. ": the window's parts were seen")
    return WL
end
local function special(name)
    for _, n in ipairs(UISpecialFrames) do if n == name then return true end end
    return false
end
-- the row of a side window in the main window's side bar (D-68): whether it is on; the main window is
-- shown for it with the window's group unfolded and hidden again when it was hidden
local function winRowOn(key)
    local hidden = not MF:IsShown()
    if hidden then MF:Show() end
    NS.ShowTab(WIN_TAB[key])
    local on
    for _, e in ipairs(MF.navOrder) do
        if e.entry.kind == "win" and e.entry.key == key then on = e.entry.on end
    end
    if hidden then MF:Hide() end
    return on
end
local function closesInCombat(label, win)
    win:Show()
    STUB.combat = true
    win.CloseButton:Click()
    STUB.combat = false
    assert(not win:IsShown(), label .. " closes in combat")
end
local function dialogFrame(label, win, title)
    assert(win.inherits.PortraitFrameTemplate and win.border == "ButtonFrameTemplateNoPortrait", label .. ": the frame without a portrait")
    assert(not win.PortraitContainer.portrait:IsShown() and win.portraitAsset == nil, label .. ": no portrait")
    assert(win.TitleContainer.points.TOPLEFT.x == 0 and win.TitleContainer.points.TOPRIGHT.x == 0, label .. ": the title over the whole bar")
    assert(win:GetTitleText():GetText() == title, label .. ": " .. tostring(win:GetTitleText():GetText()))
    assert(win.strata == "FULLSCREEN_DIALOG", label .. " keeps its strata")
end
STUB.officer = true
NS.Set("ui.view", "officer")

-- the gear table: portrait, the profession ground, the class row right of the portrait
if not AmisiaGearFrame or not AmisiaGearFrame:IsShown() then NS.ToggleGearFrame() end
local GF = AmisiaGearFrame
assert(GF:IsShown() and GF.inherits.PortraitFrameTemplate and GF._w == 820 and GF._h == 640 and GF.strata == "FULLSCREEN")
assert(GF.portraitAsset == "Interface\\AddOns\\Amisia\\Media\\Icons\\Amisia" and GF.border == nil, "the Amisia portrait")
assert(GF.Bg.atlas == "Profession-Background-Overview" and not GF.TopTileStreaks:IsShown())
assert(GF:GetTitleText():GetText():find("^Ausrüstung |c"), "the class in the title: " .. GF:GetTitleText():GetText())
assert(special("AmisiaGearFrame"), "Escape closes the gear table")
local GL = headClear("gear table", GF, 820, 640)
local classes = {}
for _, token in ipairs(NS.GEAR_WEIGHTS.order) do classes[#classes + 1] = GF.classButtons[token] end
assert(#classes == 9 and classes[1].points.TOPLEFT.x == 64 and classes[1].points.TOPLEFT.y == -42, "the class row from x 64")
local cl1 = GL.span(classes[1])
assert(cl1 >= 58, "right of the portrait: " .. cl1)
local _, clr = GL.span(classes[9])
-- 9 steps of 36 from 64 reach 388; the last button is 30 wide and ends 6 px before that
assert(clr == 382, "8 x 36 + 30 from 64: " .. clr)
for _, b in ipairs(classes) do assert(b.edges and #b.edges == 4, "class buttons keep their class-coloured frame") end
-- every class: the class row and its spec chips side by side, inside the frame's border
local keepClass = AmisiaDB.settings.gear.class
for _, token in ipairs(NS.GEAR_WEIGHTS.order) do
    AmisiaDB.settings.gear.class = token
    NS.GearRefresh(true)
    local parts = {}
    for _, b in ipairs(classes) do parts[#parts + 1] = b end
    for _, b in ipairs(GF.specButtons) do if b:IsShown() then parts[#parts + 1] = b end end
    GL.row("class and spec row " .. token, unpack(parts))
    local _, sr = GL.span(parts[#parts])
    assert(sr <= 806, token .. ": the spec chips end inside the frame: " .. sr)
end
AmisiaDB.settings.gear.class = keepClass
NS.GearRefresh(true)
local row2 = { GF.kindButton, GF.factionButton }
for _, b in ipairs(GF.filterButtons) do row2[#row2 + 1] = b end
GL.row("gear second row", unpack(row2))
for _, b in ipairs(row2) do assert(b.isTab and b.inherits == nil, "quiet text tabs and links, no red chips (D-67)") end
local _, r2 = GL.span(row2[#row2])
assert(r2 <= 806, "the second row ends inside the frame: " .. r2)
AmisiaDB.settings.gear.view = "list"
NS.GearRefresh(true)
GL.row("gear third row", GF.viewButtons.overview, GF.viewButtons.list, GF.prevCol, GF.colLabel, GF.nextCol, GF.mine)
-- the link that offers the weighting "Raid" to a level 60 character on Speedrun (F-225): a quiet link
-- between the range steps and "Mein Charakter"
do
    local keepLevel, keepKind = STUB.level, NS.Get("bis.kind")
    STUB.level = 60
    NS.Set("bis.kind", "Speedrun")
    NS._gearFrame.resetRaidHint()
    NS.GearRefresh(true)
    assert(GF.raidHint:IsShown() and GF.raidHint.isTab and GF.raidHint.inherits == nil, "a quiet link, no red chip (D-67)")
    GL.row("gear third row with the raid link", GF.viewButtons.overview, GF.viewButtons.list, GF.prevCol, GF.colLabel, GF.nextCol,
        GF.raidHint, GF.mine)
    STUB.level = keepLevel
    NS.Set("bis.kind", keepKind)
    NS.GearRefresh(true)
    assert(not GF.raidHint:IsShown())
end
assert(GF.listRows[1].sel.atlas == "Professions_Recipe_Active", "the chosen slot glows like a recipe")
assert(GF.altPanel.border and GF.altPanel.border.atlas == "common-insideframe", "the alternatives in Forever's inset")
GL.row("gear list and alternatives", GF.listRows[1], GF.altPanel)
GL.inside("gear alternatives", GF.altPanel)
GL.column("gear list view", GF.viewButtons.overview, GF.listRows[1], GF.listRows[17], GF.statusText)
AmisiaDB.settings.gear.view = "overview"
NS.GearRefresh(true)
assert(GF.colHeads[1].mark.atlas == "Professions_Recipe_Active", "the own level range glows")
GL.column("gear overview", GF.viewButtons.overview, GF.colHeads[1], GF.statusText)
-- the own copies of the widgets are gone
do
    local fh2 = assert(io.open(ADDON_FILE("Gear/GearFrame.lua"), "rb"))
    local gsrc = fh2:read("*a")
    fh2:close()
    for _, fn in ipairs({ "text", "flat", "border", "setBorderColor", "chip" }) do
        assert(not gsrc:find("local function " .. fn .. "%("), "no own copy of " .. fn)
    end
    assert(not gsrc:find("UIPanelCloseButton", 1, true), "the frame's own close button")
end
NS.ShowTab("gear")
for _, e in ipairs(MF.navOrder) do assert(e.entry.kind ~= "win", "the gear table has no row in the side bar (D-80)") end
closesInCombat("the gear table", GF)

-- the roll window: a dialog, the time beside the item under the bar, red buttons
NS.ToggleRollFrame()
local RF = AmisiaRollFrame
assert(RF:IsShown())
dialogFrame("roll window", RF, "Amisia Rolls")
assert(RF._w == 452 and not special("AmisiaRollFrame"), "Escape leaves the roll window open, as before")
local RL = headClear("roll window", RF, 452, RF._h)
assert(RF.header._w == 220 and RF.header.points.TOPLEFT.x == 18 and RF.header.points.TOPLEFT.y == -30)
assert(RF.timer.points.TOPRIGHT.x == -18 and RF.timer.points.TOPRIGHT.y == -28 and RF.timer._w == 144, "the corner: right of the prio button (452 - 18 - 290)")
RL.row("roll head", RF.header, RF.timer)
local rr1 = RF.rows[1]
assert(rr1.award.inherits.SharedButtonSmallTemplate and rr1.award._w >= 64 and rr1.award._h == 18 and rr1.award:GetText() == "Vergeben")
RL.row("roll row", rr1.name, rr1.kind, rr1.value, rr1.up, rr1.prio, rr1.hand, rr1.why, rr1.award)
assert(RF.addBtn.inherits.SharedButtonSmallTemplate and RF.addBtn._h == 20 and RF.addBtn:GetText() == "Eintragen")
RL.row("roll entry", RF.namePick, RF.valueEdit, RF.msChip, RF.osChip, RF.addBtn)
assert(RF.stopBtn.inherits.SharedButtonSmallTemplate and RF.stopBtn._h == 22 and RF.againBtn.isLink and RF.resultBtn.isLink, "Stopp red, the rest links (D-67)")
RL.row("roll buttons", RF.stopBtn, RF.againBtn, RF.resultBtn)
RL.column("roll window", RF.header, rr1, RF.addBtn, RF.note, RF.stopBtn)
assert(winRowOn("rolls") == true, "the roll window's row is on while the window shows")
closesInCombat("the roll window", RF)
assert(winRowOn("rolls") == false, "the roll window's row follows the hide")

-- the award dialog: a dialog, everything under the bar as before
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local AD = NS.ShowAwardDialog(STUB.item(32235, "Cursed Vision of Sargeras", 4), NS.Active() or NS.Sessions()[#NS.Sessions()])
assert(AD and AD == AmisiaAwardDialog and AD:IsShown(), "the award dialog opens")
dialogFrame("award dialog", AD, "Vergabe")
assert(AD._w == 392 and AD._h == 294 and special("AmisiaAwardDialog"))
headClear("award dialog", AD, 392, 294)
-- its winner picker opens above the dialog's frame and title
AD.winner:SetValues({ { value = "Fraktur", text = "Fraktur" } })
AD.winner:Click()
assert(AmisiaPicker:IsShown() and AmisiaPicker:GetFrameLevel() > AD.TitleContainer:GetFrameLevel(), "the picker above the dialog")
AD.winner:Click()
closesInCombat("the award dialog", AD)

-- the soft-reserve import: a dialog, the shared edit area, red buttons
NS.ToggleSoftResFrame()
local SF = AmisiaSoftResFrame
assert(SF:IsShown())
dialogFrame("soft-reserve import", SF, "Soft-Reserves")
local SR = NS.Theme.SRIMPORT   -- the window of 2.41 (F-108) with its preview
assert(SF._w == SR.W and SF._h == SR.H and special("AmisiaSoftResFrame"))
local SL = headClear("soft-reserve import", SF, SR.W, SR.H)
assert(SF.box.border and SF.box.border.atlas == "common-insideframe" and SF.box.ground.color[4] == 0.35, "an edit area: inset, dark ground")
assert(SF.editBox == SF.box.box and SF.box.scroll.inherits == nil, "the edit area's own box, no old scroll template")
assert(SF.box.bar and SF.box.bar.inherits.MinimalScrollBar, "the thin bar")
assert(_G.AmisiaSoftResScroll == nil, "the global scroll name is gone")
local bl, bt = SF.box.points.TOPLEFT.x, SF.box.points.TOPLEFT.y
assert(bl == NS.Theme.WINDOW_PAD and bt == SR.EMPTY_BOX_Y and SF.box._h == SR.EMPTY_BOX_H and SF.box._w == SR.W - 2 * NS.Theme.WINDOW_PAD, "under the date line, the window's pad")
SL.inside("soft-reserve box", SF.box)
SL.inside("soft-reserve bar", SF.box.bar)
assert(SF.applyBtn.inherits.SharedButtonSmallTemplate and SF.applyBtn._h == 22 and SF.clearBtn.isLink, "apply red, clear a quiet link (D-67)")
SL.row("soft-reserve buttons", SF.applyBtn, SF.clearBtn)
SL.column("soft-reserve import", SF.dateText, SF.box, SF.previewText, SF.resultText, SF.applyBtn)
-- typing still schedules the preview
SF.editBox:SetText("Vuloo 32235")
SF.editBox.scripts.OnTextChanged(SF.editBox, true)
STUB.tick(1)
assert(SF.previewText:GetText():find("Vorschau", 1, true), "the preview follows the text: " .. tostring(SF.previewText:GetText()))
assert(SF.box.points.TOPLEFT.y == SR.BOX_Y and SF.box._h == SR.BOX_H, "with a preview the box is small")
SL.column("soft-reserve import with a preview", SF.dateText, SF.box, SF.previewText, SF.miss, SF.list, SF.resultText, SF.applyBtn)
SF.editBox:SetText("")
assert(winRowOn("softres") == true, "the soft-reserve import's row is on while the import shows")
closesInCombat("the soft-reserve import", SF)
assert(winRowOn("softres") == false, "the soft-reserve import's row follows the hide")

-- the upgrade toast: without the template the flat ground of before
STUB.missingTemplates.TooltipBackdropTemplate = true
NS.BisToast(32235, "wish", STUB.items[32235].link, "Test")
STUB.missingTemplates.TooltipBackdropTemplate = nil
local toast = AmisiaBisToast
assert(toast and toast:IsShown() and toast.inherits == nil and toast.NineSlice == nil, "a flat toast")
assert(toast._w == 320 and toast._h == 58 and toast.strata == "FULLSCREEN_DIALOG")
assert(toast.title:GetText() == "Wunsch droppt!" and toast.source:GetText() == "Test")
toast.scripts.OnClick(toast, "RightButton")
NS.Reset("ui.view")

-- the new texts are Latin-1
local MainFrameFile = ADDON_FILE("UI/MainFrame.lua")
for _, file in ipairs({ MainFrameFile, ADDON_FILE("Gear/GearFrame.lua"), ADDON_FILE("Raid/RollFrame.lua"), ADDON_FILE("Raid/AwardDialog.lua"),
                        ADDON_FILE("Raid/SoftRes.lua"), ADDON_FILE("Gear/Bis.lua"), ADDON_FILE("UI/Pages/Settings.lua"),
                        ADDON_FILE("UI/Pages/Gear.lua"), ADDON_FILE("UI/Pages/Map.lua"), ADDON_FILE("UI/Pages/Bank.lua"),
                        ADDON_FILE("UI/Pages/About.lua"), ADDON_FILE("UI/Pages/Tools.lua") }) do
    local fh2 = assert(io.open(file, "rb"))
    local s = fh2:read("*a")
    fh2:close()
    for lead in s:gmatch("[\192-\255]") do assert(lead:byte() <= 195, "beyond Latin-1 in " .. file) end
end
local rfh = assert(io.open(ADDON_FILE("Core/Registry.lua"), "rb"))
local rsrc = rfh:read("*a")
rfh:close()
for lead in rsrc:gmatch("[\192-\255]") do assert(lead:byte() <= 195, "beyond Latin-1 in Registry.lua") end
-- the tabs of the window (D-73)
local groupKeys, groupNames, known = {}, {}, {}
for _, g in ipairs(NS.PANEL_GROUPS) do groupKeys[#groupKeys + 1], groupNames[#groupNames + 1], known[g.key] = g.key, g.label, true end
assert(table.concat(groupKeys, " ") == "gear dungeons prof talents raid guild characters auras amisia"
    and table.concat(groupNames, ",") == "Ausrüstung,Dungeons & Raids,Berufe,Talente,Raid,Gilde,Charaktere,Auras,Amisia", table.concat(groupNames, ","))
-- every page names its tab
for _, p in ipairs(NS.panels) do
    assert(known[p.group],
        "a group for " .. p.key)
end

---------------------------------------------------------------------------
-- every atlas Amisia sets is one of the design's
---------------------------------------------------------------------------
local ALLOWED = {
    ["Profession-Background-Overview"] = true, ["Professions-background-summarylist"] = true,
    ["Professions_Recipe_Active"] = true, ["Professions_Recipe_Hover"] = true, ["common-insideframe"] = true,
    ["Professions-skillbar-bg"] = true, ["Professions-skillbar-frame"] = true, ["common-dropdown-bg"] = true,
    -- the input border of InputBoxTemplate, drawn by the stepper's and the picker's fields
    ["common-search-border-left"] = true, ["common-search-border-middle"] = true, ["common-search-border-right"] = true,
}
for _, base in ipairs({ "common-dropdown-a-button", "common-dropdown-b-button" }) do
    ALLOWED[base] = true
    for _, s in ipairs({ "hover", "pressed", "pressedhover", "open", "disabled" }) do
        ALLOWED[base .. "-" .. s] = true
        if base == "common-dropdown-a-button" then ALLOWED[base .. "-" .. s .. "-shadowless"] = true end
    end
end
ALLOWED["common-dropdown-a-button-shadowless"] = true
-- the client's reset button (UIResetButtonTemplate)
ALLOWED["auctionhouse-ui-filter-redx"] = true
-- the head's gear (UIPanelIconDropdownButtonTemplate, D-67)
ALLOWED["questlog-icon-setting"] = true
-- the side bar's symbols (T.NAV_ICONS; since D-81 Amisia's own files, an atlas only where one is left)
for name, def in pairs(NS.Theme.NAV_ICONS) do if def.atlas then ALLOWED[def.atlas] = true end end
-- the map's dungeon and raid marks (the journal's and the map's pins, D-72) and the favourite star
ALLOWED["Dungeon"], ALLOWED["Raid"], ALLOWED["auctionhouse-icon-favorite"] = true, true, true
-- the map legend's diamond on the world-map button of an access step (F-266, T.DPART.ACCESS, T.ATLASES)
ALLOWED["QuestNormal"] = true
-- the money mark of the professions' Händlergunst (D-78)
ALLOWED["coin-gold"] = true
-- the auction house's category bars (W.NavBar: the side bar, the search results)
for _, part in ipairs({ "", "-select", "-highlight", "-secondary", "-secondary-select", "-secondary-highlight" }) do
    ALLOWED["auctionhouse-nav-button" .. part] = true
end
-- the talent page's own (its arrows and frames, tests/test_talents_page.lua), opened by the tab checks
-- above (D-73)
for name in pairs(STUB.atlasCalls) do
    assert(ALLOWED[name] or name:find("^talents?%-"), "an atlas outside the design: " .. name)
end

---------------------------------------------------------------------------
-- new texts are Latin-1
---------------------------------------------------------------------------
local fh = assert(io.open(ADDON_FILE("UI/Widgets.lua"), "rb"))
local src = fh:read("*a")
fh:close()
for lead in src:gmatch("[\192-\255]") do assert(lead:byte() <= 195, "beyond Latin-1 in Widgets.lua") end
