--[[preload
-- a client that paints a creature's round picture from its display id (D-193)
function SetPortraitTextureFromCreatureDisplayID(tex, id) tex.display = id end
]]
-- The map view (F-291, UI/DungeonMapView.lua): usable twice at once; the bosses' round portraits, killed ones grey,
-- the next open one of the order gold, a click opens the boss and a drag over one does not; marks keep their size
-- and never cover each other; the entrance with its word; the skull without portraits; the hook points for the own
-- position (the point with its circle, centring, the status line, follow).
local V, T = NS.DungeonMapView, NS.Theme
local S = T.DMAP
local create = CreateFrame
_G.CreateFrame = function(kind, ...)
    local f = create(kind, ...)
    if kind == "PlayerModel" then
        f.SetCreature = function(self, id) self.creature = id end
        f.ClearModel = function(self) self.creature = nil end
        f.GetDisplayInfo = function(self) return self.creature or 0 end
    end
    return f
end

local thanes
for _, e in ipairs(NS.DUNGEON_FACTS.list) do if e.key == "thanes" then thanes = e end end
local keep = { maps = thanes.maps, enc = thanes.enc, lv = thanes.lv, data = NS.Data("DUNGEON_MAPS"), killed = NS.Runs.Killed, show = NS.ShowDungeonBoss }
thanes.maps, thanes.enc = nil, { 11, 12, 13, 14 }
-- the bosses' levels (F-351): boss 2 three above the own level 20 (orange), boss 3 a skull, boss 4 unknown
thanes.lv = { 18, 23, -1, 0 }
STUB.level = 20
assert(#thanes.order >= 4)
-- bosses 2 and 3 all but at one place, boss 4 alone, one without a name; boss 1 has no spot
NS.DUNGEON_MAPS = { [3065] = {
    f = { { "Upper Hall", 1000, 500, "500:0:0:1000:500:0", 2, 100, 200, -5, 40, a = -21.5, de = "Obere Halle" }, { "", 400, 400, "501:0:0:400:400:0" } },
    b = { { 1, 25, 50, "thanes", 2 }, { 1, 25.2, 50, "thanes", 3 }, { 1, 60, 50, "thanes", 4, "f" }, { 1, 80, 20 } },
    e = { 1, 98, 80 },
} }
local KILLED = {}
NS.Runs.Killed = function(k, i) return k == "thanes" and KILLED[i] == true end
local opened
NS.ShowDungeonBoss = function(key, i) opened = key .. ":" .. i return true end

local function view(opts, w, h)
    local v = V.New(UIParent, opts)
    v:SetPoint("CENTER")
    v:Show()
    v.clip.GetWidth, v.clip.GetHeight = function() return w end, function() return h end
    v.clip._left, v.clip._top = 0, h
    return v
end
local function mark(v, n)   -- the mark of boss n, "entrance" or "none"
    for _, p in ipairs(v.spots) do
        if p:IsShown() and (p.boss and p.boss[2] == n or n == "entrance" and p.kind == n or n == "none" and p.kind == "boss" and not p.boss) then return p end
    end
end
local function at(p) return p.points.CENTER.x, -p.points.CENTER.y end
local function color(t) local c = t.vertexColor return c[1], c[2], c[3] end

local v = view({ bar = true }, 600, 300)
V.Show(v, "thanes")
assert(v.floor == 1 and v.scale == 0.6 and v.ground:IsShown(), "the floor fits the room, on the ground")
local fl = v.tileMap.floors[1]
assert(fl.s == 2 and fl.fx == 100 and fl.fy == 200 and fl.z0 == -5 and fl.z1 == 40 and fl.a == -21.5, "the world frame is handed on")
assert(v.tileMap.floors[2].s == nil, "a floor without one")
assert(v.label:GetText():find("Obere Halle", 1, true), "the German name")

-- the portraits
local b2, b3, b4, un, ent = mark(v, 2), mark(v, 3), mark(v, 4), mark(v, "none"), mark(v, "entrance")
assert(b2 and b3 and b4 and un and ent)
assert(b2.port:IsShown() and b2.port.face:IsShown() and b2.port.face.display == NS.Dungeons.BossNpc("thanes", thanes.order[2]), "its round picture")
assert(un.port:IsShown() and un.port.skull:IsShown() and not un.port.face:IsShown(), "a nameless one: the skull in the ring")
-- the next one is the dungeon bar's, strictly in order: boss 1 has no spot, so none glows
assert(not b2.isNext and not b3.isNext and V.NextBoss("thanes").i == 1 and V.NextBoss("thanes").name == thanes.order[1])
KILLED = { [1] = true }
V.Show(v, "thanes")
-- larger, bright gold
assert(b2.isNext and not b3.isNext and b2.size == S.NEXT and b3.size == S.BOSS)
assert(color(b2.port.ring) == S.NEXT_COLOR[1] and select(2, color(b2.back)) == S.NEXT_COLOR[2])
assert(select(2, color(b3.port.ring)) == T.GOLD[2], "the others in the plain gold ring")
assert(b2:GetFrameLevel() > b3:GetFrameLevel(), "over the others")
assert(b2.tip:find("Nächster Boss", 1, true) and not b3.tip:find("Nächster Boss", 1, true) and b3.tip:find("Classic", 1, true))
assert(b4.tip:find("Hier begann der Kampf", 1, true) and not b4.tip:find("Classic", 1, true), "a place seen in Forever says so")
-- each boss its number in the game's order at the lower right corner, its level above it in its colour (F-351)
local function badge(p) return p.over end
assert(badge(b2):IsShown() and badge(b2).num:GetText() == "2" and badge(b3).num:GetText() == "3" and badge(b4).num:GetText() == "4")
assert(badge(b2).bg:IsShown() and badge(b2).bg.points.CENTER.rel == b2 and badge(b2).bg.points.CENTER.relPoint == "BOTTOMRIGHT")
assert(badge(b2).bg._w == S.BADGE and badge(b2).bg._h == S.BADGE, "one digit: a round bubble")
assert(badge(b2).level:GetText() == "St. 23" and badge(b2).level:IsShown() and badge(b2).plate:IsShown())
assert(badge(b2).level.points.BOTTOM.rel == b2 and badge(b2).level.points.BOTTOM.relPoint == "TOP", "above the portrait")
local LV = T.GIVER_PIN.LEVEL
assert(badge(b2).level.textColor[1] == LV.orange[1] and badge(b2).level.textColor[2] == LV.orange[2], "three above: orange")
assert(badge(b3).level:GetText() == "St. ??" and badge(b3).level.textColor[2] == LV.red[2], "a skull boss: ?? in red")
assert(not badge(b4).level:IsShown() and not badge(b4).plate:IsShown() and badge(b4).num:IsShown(), "an unknown level: none")
assert(b2.tip:find("Stufe 23", 1, true) and b3.tip:find("Stufe ??", 1, true) and not b4.tip:find("Stufe", 1, true))
assert(not badge(un):IsShown() or not badge(un).num:IsShown(), "a nameless spot: no number")
assert(not ent.over or not ent.over:IsShown(), "the entrance: no badges")
assert(not badge(b2).done:IsShown(), "alive: no check")
assert(badge(b2):GetFrameLevel() > b2.port.top:GetFrameLevel(), "over the ring")
STUB.level = 26
V.Show(v, "thanes")
assert(badge(b2).level.textColor[2] == LV.green[2], "three below: green")
STUB.level = 20
-- killed: grey, under the others, the next one moves on; the green check at the lower left corner
KILLED = { [1] = true, [2] = true }
V.Show(v, "thanes")
assert(b2.killed and b2.port.dim and b2.port.face.desaturated and not b2.isNext and b2.size == S.BOSS, "killed: grey")
assert(badge(b2).done:IsShown() and badge(b2).done.texture == S.DONE_TEX and badge(b2).done.points.CENTER.relPoint == "BOTTOMLEFT"
    and not badge(b3).done:IsShown(), "killed: the green check")
assert(badge(b2).num:GetText() == "2" and badge(b2).level:IsShown(), "number and level stay")
assert(b2.tip:find("In diesem Lauf getötet", 1, true) and b3.isNext and b2:GetFrameLevel() < b4:GetFrameLevel())
b2.scripts.OnEnter(b2)
assert(color(b2.port.ring) == S.OVER[1], "bright under the mouse")
b2.scripts.OnLeave(b2)
assert(color(b2.port.ring) == T.DBOSS.RING_DIM[1], "and grey again")
KILLED = { true, true, true, true }
V.Show(v, "thanes")
for _, p in ipairs(v.spots) do assert(not p.isNext, "all killed: no next one") end
-- without the run's order none is called the next
KILLED = {}
thanes.enc = nil
V.Show(v, "thanes")
assert(not b2.isNext, "no encounters, no next boss")
thanes.enc = { 11, 12, 13, 14 }
KILLED = { [1] = true }
V.Show(v, "thanes")

-- the marks' places: neighbours pushed apart, each near its own place, the size the same at every zoom
local x2, y2 = at(b2)
local x3, y3 = at(b3)
local function dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
assert(dist(x2, y2, x3, y3) > 0.9 * (b2.size + b3.size) / 2, "apart: " .. dist(x2, y2, x3, y3))
assert(dist(x2, y2, 150, 150) <= b2.size * S.SHIFT + 1e-6 and dist(x3, y3, 151.2, 150) <= b3.size * S.SHIFT + 1e-6, "near their places")
local x4, y4 = at(b4)
assert(math.abs(x4 - 360) < 1e-6 and math.abs(y4 - 150) < 1e-6, "one alone stands where it is")
v.zoom, v.ox, v.oy = 6, 0, 0
V.Layout(v)
assert(math.abs(v.canvas:GetWidth() - 3600) < 1e-6 and b2:GetWidth() == S.NEXT and b4:GetWidth() == S.BOSS, "the size stays")
assert(math.abs(at(b4) - 2160) < 1e-6)
v.zoom = 1
V.Layout(v)
-- two at exactly one place
NS.DUNGEON_MAPS[3065].b[2][2] = 25
NS.DUNGEON_MAPS = { [3065] = NS.DUNGEON_MAPS[3065] }
V.Show(v, "thanes")
x2, y2 = at(b2)
x3, y3 = at(b3)
assert(dist(x2, y2, x3, y3) > 0.9 * (b2.size + b3.size) / 2, "one place: side by side")

-- the entrance: the dungeon mark and its word, left of it at the map's right edge
assert(ent.icon:IsShown() and ent.icon.atlas == "Dungeon" and ent.word:IsShown() and ent.word:GetText() == "Eingang")
assert(ent.word.points.RIGHT and ent.word.points.RIGHT.relPoint == "LEFT" and not ent.word.points.LEFT, "no room at the right")
assert(at(ent) <= 600 - ent.size / 2, "whole in the room")

-- a click opens the boss, a drag from a boss moves the map instead and ends following
local px, py = 0, 0
local keepCursor = GetCursorPosition
GetCursorPosition = function() return px, py end
b4.scripts.OnMouseDown(b4, "LeftButton")
b4.scripts.OnMouseUp(b4, "LeftButton")
assert(opened == "thanes:4", tostring(opened))
opened = nil
un.scripts.OnMouseDown(un, "LeftButton")
un.scripts.OnMouseUp(un, "LeftButton")
assert(opened == nil, "a nameless one opens nothing")
v.zoom = 3
V.Layout(v)
local heard = {}
v.OnFollow = function(_, on) heard[#heard + 1] = on end
V.SetFollow(v, true)
V.SetFollow(v, true)
b4.scripts.OnMouseDown(b4, "LeftButton")
px = -2
v.clip.scripts.OnUpdate(v.clip, 0.1)
assert(v.ox == 0 and v.follow, "a click's tremble moves nothing")
px = -50
v.clip.scripts.OnUpdate(v.clip, 0.1)
b4.scripts.OnMouseUp(b4, "LeftButton")
assert(v.ox == -50 and opened == nil and v.clip.scripts.OnUpdate == nil, "dragged, not clicked")
assert(not v.follow and #heard == 2 and heard[1] == true and heard[2] == false, "the drag ends following")
GetCursorPosition = keepCursor

-- the own point: in floor pixels, the circle as wide as the uncertainty, pale when old
V.SetPlayer(v, { x = 500, y = 250, r = 20, color = { 0.2, 0.4, 0.6 } })
local s = v.scale
assert(v.me:IsShown() and v.me.points.CENTER.x == 500 * s and v.me.points.CENTER.y == -250 * s)
assert(v.me.circle:GetWidth() == 40 * s and color(v.me.dot) == 0.2 and v.me:GetAlpha() == 1)
V.SetPlayer(v, { x = 500, y = 250, r = 0, live = false })
assert(v.me.circle:GetWidth() == S.DOT + 2 * S.DOT_RIM and v.me:GetAlpha() == S.PALE, "never smaller than the dot; pale")
-- the wedge: only with a direction
assert(not v.me.wedge:IsShown())
V.SetPlayer(v, { x = 500, y = 250, r = 0, turn = 1.5 })
assert(v.me.wedge:IsShown() and v.me.wedge.rotation == 1.5 and v.me:GetAlpha() == 1)
-- centring: the place in the room's middle, at the edge as far as the map goes
V.Center(v, 500, 250)
assert(math.abs(v.ox + 500 * s - 300) < 1e-6 and math.abs(v.oy + 250 * s - 150) < 1e-6 and v.scale == s)
V.Center(v, 0, 0)
assert(v.ox == 0 and v.oy == 0)
V.SetPlayer(v, nil)
assert(not v.me:IsShown())
-- the status line
V.SetStatus(v, "Position: an")
V.Show(v, "thanes")
assert(v.hint:GetText() == "Position: an")
V.SetStatus(v, nil)
assert(v.hint:GetText():find("Mausrad", 1, true))
-- the arrows: the floor, following ended, the owner told
V.SetFollow(v, true)
local told = 0
v.OnShowFloor = function() told = told + 1 end
v.next:Click()
assert(v.floor == 2 and not v.follow and told == 1 and v.label:GetText():find("Ebene 2 von 2", 1, true))
assert(not mark(v, 2) and not mark(v, "entrance"), "no marks on the other floor")
V.Show(v, "thanes", 1)
assert(v.floor == 1 and mark(v, 2))

-- following keeps the zoom over a change of floor
v.zoom = 2
V.SetFollow(v, true)
V.Show(v, "thanes", 2)
assert(v.zoom == 2, "the zoom stays")
V.SetFollow(v, false)
V.Show(v, "thanes", 1)
assert(v.zoom == 1 and v.floor == 1, "zoomed out without it")

-- a second, small one beside it: its own floor, zoom and sizes
v.zoom = 3
V.Layout(v)
local m = view({ bar = true, small = true }, 300, 150)
V.Show(m, "thanes", 2)
assert(m.floor == 2 and v.floor == 1 and m.zoom == 1 and v.zoom == 3 and v.tileMap == m.tileMap, "two views, one map")
V.Show(m, "thanes", 1)
assert(mark(m, 2).size == S.SMALL.NEXT and mark(m, 4).size == S.SMALL.BOSS and mark(v, 4).size == S.BOSS)
assert(mark(m, 3).over.bg._h == S.SMALL.BADGE and mark(m, 3).over.num:GetText() == "3", "the small map: the smaller bubble")
-- a kill: the small one hears of it by itself
KILLED = { [1] = true, [2] = true }
NS.Fire("RUN")
assert(mark(m, 2).killed and mark(m, 3).isNext)

-- the setting off: the skulls as before, no portrait; on again by the setting's own event
AmisiaDB.settings.dungeonmap = { portraits = false }
NS.Fire("SETTING", "dungeonmap.portraits", false)
local sk = mark(v, 2)
assert(not sk.port:IsShown() and not sk.back:IsShown() and sk.icon:IsShown() and sk.icon.desaturated
    and sk.icon.texture:find("Skull", 1, true) and sk.size == T.DPART.MAP.SPOT)
assert(sk.over:IsShown() and sk.over.num:GetText() == "2" and sk.over.done:IsShown() and sk.over.level:GetText() == "St. 23",
    "the skulls keep number, level and check (F-351)")
AmisiaDB.settings.dungeonmap = nil
NS.Fire("SETTING", "dungeonmap.portraits", true)
assert(mark(v, 2).port:IsShown() and not mark(v, 2).icon:IsShown())

-- no map: the text, no marks, no ground; nothing to centre or drag
NS.DUNGEON_MAPS = {}
V.Show(v, "thanes")
assert(v.none:IsShown() and not v.ground:IsShown() and not mark(v, 2))
V.Center(v, 1, 1)
V.SetPlayer(v, { x = 1, y = 1, r = 1 })
assert(not v.me:IsShown(), "no point without a map")
V.Show(v, nil)

thanes.maps, thanes.enc, thanes.lv = keep.maps, keep.enc, keep.lv
NS.DUNGEON_MAPS = keep.data

-- the shipped data: every instance of the facts with a map shows on every floor, its marks whole in the room and
-- none on top of another; Shadowfang Keep, Ragefire Chasm and Blackmaw Hold have theirs
local seen, floors = {}, 0
V.SetFollow(v, false)
for _, style in ipairs({ "drawn", "game" }) do
NS.Set("dungeonmap.style", style)
for _, e in ipairs(NS.DUNGEON_FACTS.list) do
    local tm = V.TileMap(e.key)
    for i = 1, tm and #tm.floors or 0 do
        V.Show(v, e.key, i)
        floors = floors + 1
        seen[e.key] = true
        local list = {}
        for _, p in ipairs(v.spots) do if p:IsShown() then list[#list + 1] = p end end
        for a, p in ipairs(list) do
            local ax, ay = at(p)
            assert(ax + v.ox >= 0 and ax + v.ox <= 600 and ay + v.oy >= 0 and ay + v.oy <= 300, e.key .. ": a mark outside")
            for b = a + 1, #list do
                local bx, by = at(list[b])
                assert(dist(ax, ay, bx, by) > 0.35 * math.min(p.size, list[b].size), e.key .. " floor " .. i .. ": a mark hidden (" .. style .. ")")
            end
        end
    end
end
end
assert(seen.sfk and seen.rfc and seen.blackmaw and floors > 120, "the shipped maps: " .. floors)
V.Show(v, "sfk", 2)
assert(v.label:GetText():find("Speisesaal", 1, true) and v.tileMap.floors[2].a and not mark(v, "entrance"), "a slanted floor with its German name")
NS.DUNGEON_MAPS, NS.Runs.Killed, NS.ShowDungeonBoss = keep.data, keep.killed, keep.show
_G.CreateFrame = create
print("dungeon map view ok")
