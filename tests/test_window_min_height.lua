-- A window in the client's metal is never lower than its corners take (W.MetalMinHeight): lower, the side edges turn over and stand out above it, as the
-- merchant's "Fehlt dir noch" did with a single row. A folded window (metal put away) and a flat one keep any height.
local W, T = NS.W, NS.Theme
local f = W.Window("AmisiaTestLow", 300, 40, { resize = false })
assert(f.NineSlice and f:GetHeight() == T.WINDOW_MIN_H, "not lower than the fallback: " .. tostring(f:GetHeight()))
f:SetHeight(300)
assert(f:GetHeight() == 300)
f:SetSize(200, 10)
assert(f:GetHeight() == T.WINDOW_MIN_H and f:GetWidth() == 200)
-- the corners' own measures count where the client tells them
local top, bottom = f.NineSlice:CreateTexture(), f.NineSlice:CreateTexture()
top:SetSize(75, 74)
top:SetPoint("TOPLEFT", f.NineSlice, "TOPLEFT", -8, 16)
bottom:SetSize(32, 40)
bottom:SetPoint("BOTTOMLEFT", f.NineSlice, "BOTTOMLEFT", -8, -3)
f.NineSlice.TopLeftCorner, f.NineSlice.BottomLeftCorner = top, bottom
assert(W.MetalMinHeight(f) == 74 - 16 + 40 - 3, tostring(W.MetalMinHeight(f)))
f:SetHeight(20)
assert(f:GetHeight() == 95)
-- folded: the metal is away, the bar is as low as it likes
f.NineSlice:Hide()
f:SetHeight(30)
assert(f:GetHeight() == 30)
local flat = W.Window("AmisiaTestFlat", 300, 40, { flat = true, resize = false })
assert(flat:GetHeight() == 40, "a flat window has no metal")

-- the merchant's window with one row: as high as the metal needs, the row in the middle of what is left
local N, M = NS.ProfNeeds, T.MERCHANT
N.Merchant = function()
    return { { item = 3371, missing = 5, price = 500, batch = 1, left = nil, times = 5, coming = 0, uses = { { kind = "list", n = 5 } } } }
end
GetMoney = function() return 100000 end
STUB.fire("MERCHANT_SHOW")
STUB.tick(0.2)
local m = _G.AmisiaMerchantFrame
assert(m and m:IsShown() and #m.list.items == 1, "one row")
local plain = M.LIST_Y + M.ROW_H + M.BOTTOM
assert(plain < T.WINDOW_MIN_H and m:GetHeight() == T.WINDOW_MIN_H, tostring(m:GetHeight()))
local _, _, _, _, y = m.list:GetPoint(1)
assert(y == -M.LIST_Y - math.floor((T.WINDOW_MIN_H - plain) / 2), "the row stands in the middle: " .. tostring(y))
print("window min height ok")
