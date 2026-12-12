--[[preload
-- a client that paints a creature's round picture from its display id (D-193)
function SetPortraitTextureFromCreatureDisplayID(tex, id) tex.display = id end
]]
-- The bosses marked to kill (F-294, D-220, Gear/BossMarks.lua): a right click on a boss of the instance map or in the
-- dungeon bar's list marks it, another one takes it away; the skull at its portrait; the next boss is the next marked
-- one alive and none once all are dead; the line under the map; the small map opened again shows what changed
-- meanwhile; "Markierungen löschen"; per character, shaped on load.
local B, V, MW, DBar, R = NS.BossMarks, NS.DungeonMapView, NS.DungeonMapWindow, NS.DungeonBar, NS.Runs
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local RFC = { name = "Der Flammenschlund", type = "party", id = 389 }
local ME = NS.UnitFullName("player")
local fact = R.Fact("rfc")
assert(fact and #fact.order >= 3 and R.Encounters("rfc"))

STUB.instance = RFC
STUB.fire("PLAYER_LEAVING_WORLD")
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
local KILLED = {}
local keep = { killed = R.Killed, show = NS.ShowDungeonBoss }
R.Killed = function(k, i) return k == "rfc" and KILLED[i] == true end
local opened
NS.ShowDungeonBoss = function(_, i) opened = i return true end

MW.Show()
local F = _G.AmisiaDungeonMap
local function mark(n)
    for _, p in ipairs(F.map.spots) do if p:IsShown() and p.boss and p.boss[2] == n then return p end end
end
local function click(p, button)
    p.scripts.OnMouseDown(p, button)
    p.scripts.OnMouseUp(p, button)
end
local function nextOne()
    local b = V.NextBoss("rfc")
    return b and b.i
end
-- the last boss with a spot on the map's first floor
local last
for i = 2, #fact.order do if mark(i) then last = i end end
assert(last, "a boss to mark")

-- without marks: the game's order, no skull
assert(nextOne() == 1 and not mark(last).skull and has(mark(last).tip, "Rechtsklick: als Ziel markieren"))
assert(select(2, B.Count("rfc")) == 0 and not has(F.map.hint:GetText(), "Markierte"))

-- a right click marks and opens nothing; the skull, the next boss, the line, the saved data
click(mark(last), "RightButton")
local p = mark(last)
assert(opened == nil and B.Has("rfc", last) and p.wanted and p.skull:IsShown() and has(p.skull.tex.texture, "RaidTargetingIcon_8"))
assert(p.isNext and not mark(1).isNext and nextOne() == last, "the next one is the marked one")
assert(has(p.tip, "Markiert: diesen Boss") and has(p.tip, "Markierung entfernen"))
local status = F.map.status
V.SetStatus(F.map, nil)
assert(has(F.map.hint:GetText(), "Markierte Bosse: 0/1") and has(F.map.hint:GetText(), fact.order[last]), F.map.hint:GetText())
V.SetStatus(F.map, "Position: an")
assert(F.map.hint:GetText() == "Position: an", "the position's status goes first")
V.SetStatus(F.map, status)
assert(AmisiaDB.bossMarks.list[ME].rfc[tostring(R.Encounters("rfc")[last])] == true)
click(p, "LeftButton")
assert(opened == last, "a left click still opens it")

-- the bar's list: the skull, the right click, the row that clears
DBar.Toggle("bosses")
local function rows()
    local out = {}
    for _, r in ipairs(_G.AmisiaDungeonBarList.rows) do if r:IsShown() then out[#out + 1] = r end end
    return out
end
assert(has(rows()[last].text:GetText(), "RaidTargetingIcon_8") and has(rows()[last].note:GetText(), "als Nächstes"))
assert(#rows() == #fact.order + 1 and has(rows()[#rows()].text:GetText(), "Markierungen löschen"))
opened = nil
rows()[1].scripts.OnClick(rows()[1], "RightButton")
assert(opened == nil and B.Has("rfc", 1) and mark(1).wanted and nextOne() == 1 and has(rows()[1].text:GetText(), "RaidTargetingIcon_8"))

-- killed ones count; all dead: no next boss, the line says so
KILLED = { [1] = true }
NS.Fire("RUN")
assert(nextOne() == last and mark(1).skull.tex.desaturated and select(1, B.Count("rfc")) == 1)
KILLED[last] = true
NS.Fire("RUN")
V.SetStatus(F.map, nil)
assert(nextOne() == nil and has(F.map.hint:GetText(), "Alle markierten Bosse besiegt (2)"), F.map.hint:GetText())
V.SetStatus(F.map, status)
KILLED = {}

-- changed while the small map is closed: opened again it shows it
MW.Hide()
rows()[#rows()].scripts.OnClick(rows()[#rows()], "LeftButton")
assert(not B.Has("rfc", 1) and not B.Has("rfc", last) and AmisiaDB.bossMarks.list[ME] == nil and #rows() == #fact.order)
MW.Show()
assert(not mark(last).skull:IsShown() and not mark(last).wanted and nextOne() == 1)

-- no such boss or dungeon: nothing
assert(B.Toggle("rfc", 99) == nil and B.Toggle("nope", 1) == nil and B.Toggle(nil, 1) == nil and not B.Has(nil, 1))

-- per character, shaped on load, twice without change
AmisiaDB.bossMarks = { list = { Other = { rfc = { ["11"] = true, ["|x"] = true, ["12"] = "no" }, ["bad key"] = { ["1"] = true }, sfk = {} },
    Empty = { rfc = {} }, [5] = {} } }
for _ = 1, 2 do
    B.Loaded()
    local l = AmisiaDB.bossMarks.list
    assert(AmisiaDB.bossMarks.v == 1 and l.Other.rfc["11"] and l.Other.rfc["|x"] == nil and l.Other.rfc["12"] == nil)
    assert(l.Other["bad key"] == nil and l.Other.sfk == nil and l.Empty == nil and l[5] == nil)
end
assert(not B.Has("rfc", 1), "another character's marks are not mine")
AmisiaDB.bossMarks = "broken"
assert(B.Toggle("rfc", 1) == true and B.Toggle("rfc", 1) == false)

R.Killed, NS.ShowDungeonBoss = keep.killed, keep.show
print("boss marks ok")
