-- The route bar's text box: left with the stop's label unchanged, the naming ends and the box holds the route's name
-- again; the route's name typed just before stays the route's.
local R, RM = NS.Routes, NS.RouteMap
STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }
STUB.maps[1426] = { name = "Dun Morogh", mapType = 3, world = { 0, 0, 0, 1000, 800 } }
STUB.place = { map = 1426 }
STUB.fire("PLAYER_LOGIN")
local bar = RM.Bar()
WorldMapFrame:Show()
R.SetMode(true)
STUB.tick(0)
R.AddStop(1426, 0.2, 0.2)
R.SetLabel(1, "Mine")
R.SetName("Runde")
RM.LabelStop(1)
assert(bar.name:GetText() == "Mine" and bar.labelStop)
bar.name:ClearFocus()
assert(not bar.labelStop and bar.name:GetText() == "Runde" and R.Current().stops[1].l == "Mine", "the naming ended")
bar.name:SetFocus()
bar.name:SetText("Weg")
RM.LabelStop(1)
assert(bar.name:GetText() == "Mine" and bar.name:HasFocus() and R.Current().name == "Weg", tostring(R.Current().name))
bar.name:SetText("Erz")
bar.name:ClearFocus()
assert(R.Current().stops[1].l == "Erz" and R.Current().name == "Weg" and bar.name:GetText() == "Weg")
