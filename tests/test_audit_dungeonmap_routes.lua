-- The route bar's one text box (Gear/RouteMap.lua): naming a stop never touches the route's name nor another stop; an
-- emptied route on another map (Gear/Routes.lua) renames nothing there.
local R, RM = NS.Routes, NS.RouteMap
STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }
STUB.maps[1426] = { name = "Dun Morogh", mapType = 3, world = { 0, 0, 0, 1000, 800 } }
STUB.maps[1427] = { name = "Sengende Schlucht", mapType = 3, world = { 0, 2000, 0, 1000, 800 } }
STUB.place = { map = 1426 }
STUB.fire("PLAYER_LOGIN")
local bar = RM.Bar()
WorldMapFrame:Show()
R.SetMode(true)
STUB.tick(0)
local function enter(text)
    bar.name:SetText(text)
    bar.name.scripts.OnEnterPressed(bar.name)
end
local function fresh()
    R._reset()
    wipe(AmisiaDB.routes.list)
    R.SetMode(true)
end

-- "Speichern" while a stop is being named: the label is taken, the route keeps its name
R.AddStop(1426, 0.2, 0.2)
R.AddStop(1426, 0.3, 0.3)
assert(R.Save("Erzrunde"))
RM.LabelStop(1)
bar.name:SetText("Kupfer")
bar.save:Click()
assert(#R.Saved() == 1 and R.Saved()[1].n == "Erzrunde", R.Saved()[1].n)
assert(R.Saved()[1].s[1].l == "Kupfer", "the label is saved with it")
assert(bar.name:GetText() == "Erzrunde", bar.name:GetText())
-- without naming a stop the box is the route's name
bar.name:SetText("Neue Runde")
bar.save:Click()
assert(#R.Saved() == 1 and R.Saved()[1].n == "Neue Runde")

-- another stop deleted or moved meanwhile: the label goes to the stop it was meant for
fresh()
for i = 1, 3 do R.AddStop(1426, i / 10, i / 10) end
RM.LabelStop(2)
R.DeleteStop(1)
enter("Zwei")
local s = R.Current().stops
assert(s[1].x == 0.2 and s[1].l == "Zwei" and s[2].l == nil, "the second stop, now the first")
RM.LabelStop(1)
R.MoveStop(1, 1)
enter("Immer noch")
assert(s[2].x == 0.2 and s[2].l == "Immer noch" and s[1].l == nil)
-- the stop itself gone: the naming ends, the text names neither a stop nor the route
R.SetName("Runde")
RM.LabelStop(1)
bar.name:SetText("Weg")
R.DeleteStop(1)
bar.name.scripts.OnEnterPressed(bar.name)
assert(R.Current().name == "Runde" and R.Current().stops[1].l == "Immer noch", tostring(R.Current().name))

-- a saved route emptied and moved to another map: the route of the same name there stays
fresh()
R.AddStop(1427, 0.5, 0.5)
R.Save("Runde")
R._reset()
R.AddStop(1426, 0.1, 0.1)
R.Save("Runde")
R.Undo()
R.AddStop(1427, 0.9, 0.9)
R.Save("Neu")
assert(R.SavedEntry("Runde", 1427) and R.SavedEntry("Neu", 1427) and R.SavedEntry("Runde", 1426), "all three")
