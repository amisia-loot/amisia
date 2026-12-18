-- The grip of every window (F-322, D-242): a fixed layout is scaled, a list or text window sized; the top left corner
-- stays, the size is kept, a right click gives the own size back, the window closed mid-drag ends it.
local W, T = NS.W, NS.Theme
local function near(a, b) return math.abs(a - b) < 0.01 end
local function drag(F, dx, dy)
    STUB.cursorX, STUB.cursorY = 500, 300
    F.grip.scripts.OnMouseDown(F.grip, "LeftButton")
    assert(F.grip.scripts.OnUpdate, "dragging")
    STUB.cursorX, STUB.cursorY = 500 + dx, 300 - dy
    F.grip.scripts.OnUpdate(F.grip, 0.1)
end
local function drop(F) F.grip.scripts.OnMouseUp(F.grip, "LeftButton") end

-- scaled: a question
local saved = 0
local F = W.Window("AmisiaGripA", 400, 300, { title = "A", onDragStop = function() saved = saved + 1 end })
F:SetPoint("CENTER"); F:Show()
F._left, F._top = 100, 700
assert(F.grip and F.grip._w == T.GRIP.SIZE and F.grip:GetFrameLevel() > F.NineSlice:GetFrameLevel(), "over the metal")
assert(F.grip.points.BOTTOMRIGHT.x == T.GRIP.X and F.grip.points.BOTTOMRIGHT.y == T.GRIP.Y, "inside the metal")
drag(F, 40, 30)
assert(near(F:GetScale(), 1.1) and F:GetWidth() == 400, "the whole window: " .. F:GetScale())
assert(near(F.points.TOPLEFT.x * F:GetScale(), 100), "the top left corner stays")
drop(F)
assert(not F.grip.scripts.OnUpdate and saved == 1 and near(AmisiaDB.settings.windowSize.AmisiaGripA.s, 1.1), "kept")
drag(F, 4000, 3000); assert(near(F:GetScale(), T.GRIP.SCALE_MAX)); drop(F)
drag(F, -4000, -3000); assert(near(F:GetScale(), T.GRIP.SCALE_MIN))
F.grip.scripts.OnHide(F.grip)   -- closed mid-drag
assert(not F.grip.scripts.OnUpdate and near(AmisiaDB.settings.windowSize.AmisiaGripA.s, T.GRIP.SCALE_MIN))
local again = W.Window("AmisiaGripA", 400, 300, {})
assert(near(again:GetScale(), T.GRIP.SCALE_MIN), "comes back after a reload")
F.grip.scripts.OnMouseUp(F.grip, "RightButton")
assert(F:GetScale() == 1 and AmisiaDB.settings.windowSize.AmisiaGripA == nil, "right click: its own size")

-- sized: the content follows, within the limits
local fits = {}
local R = { minW = 300, minH = 200, maxW = 600, maxH = 500, fit = function(_, w, h) fits[#fits + 1] = { w, h } end }
local B = W.Window("AmisiaGripB", 400, 300, { resize = R })
B:Show()
B._left, B._top = 100, 700
assert(#fits == 1 and fits[1][1] == 400, "laid out when it opens")
drag(B, 50, 60)
assert(B:GetWidth() == 450 and B:GetHeight() == 360 and B:GetScale() == 1 and fits[#fits][2] == 360)
drag(B, 5000, 5000); assert(B:GetWidth() == 600 and B:GetHeight() == 500, "the largest")
drop(B)
assert(AmisiaDB.settings.windowSize.AmisiaGripB.w == 600 and AmisiaDB.settings.windowSize.AmisiaGripB.h == 500)
local B2 = W.Window("AmisiaGripB", 400, 300, { resize = R })
assert(B2:GetWidth() == 600 and B2:GetHeight() == 500, "comes back")
B.grip.scripts.OnMouseUp(B.grip, "RightButton")
assert(B:GetWidth() == 400 and B:GetHeight() == 300 and AmisiaDB.settings.windowSize.AmisiaGripB == nil)
-- broken saved values
AmisiaDB.settings.windowSize = { AmisiaGripB = { w = 9999, h = "x" }, AmisiaGripA = 5 }
assert(W.Window("AmisiaGripB", 400, 300, { resize = R }):GetWidth() == 400)
assert(W.Window("AmisiaGripA", 400, 300, {}):GetScale() == 1)
AmisiaDB.settings.windowSize = nil

-- none on demand
assert(W.Window("AmisiaGripC", 400, 300, { resize = false }).grip == nil)

-- the soft-reserve import: more rows, the box fills the taller window without a list
NS.ToggleSoftResFrame()
local SF, S = AmisiaSoftResFrame, T.SRIMPORT
SF.grip.SizeTo(700, 814)
assert(SF.box._w == 700 - 2 * T.WINDOW_PAD and SF.box._h == S.EMPTY_BOX_H + 200, "the box takes the room: " .. SF.box._h)
SF.editBox:SetText("Vuloo 32235"); NS.SoftResImportPreview()
assert(SF.box._h == S.BOX_H and SF.list.rowCount == S.ROWS + 5, "five more rows: " .. SF.list.rowCount)
SF.grip.SizeTo(S.W, S.H)
assert(SF.list.rowCount == S.ROWS, "its own size, its own rows: " .. SF.list.rowCount)

-- the roll window: the grip and the slider "Größe des Würfel-Fensters" are one value
local RS = W.ScaleSetting("rollwin.scale")
assert(RS.min == 0.7 and RS.max == 1.5 and RS.get() == 1)
RS.set(1.234); assert(NS.Get("rollwin.scale") == 125, "the slider's steps"); NS.Reset("rollwin.scale")
print("window grip ok")
